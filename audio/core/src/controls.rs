//! The thread-safe half of the engine: everything another thread may set or read.
//!
//! Four things live here, all made of atomics:
//!
//! - parameters, one value per entry of the tables in [`crate::params`];
//! - the pattern, a fixed grid of note slots (section × track × step ×
//!   slot), so an edit is a handful of stores and the engine reads whatever
//!   is there when a step starts, and each track's own pattern length in
//!   each section; and each track's lane, a second grid it plays instead
//!   while the lane is held (see [`Controls::hold_lane`]);
//! - the song's sections beyond their notes: the arrangement, each section's
//!   bars, mutes and changes over time (see [`crate::arrangement`]);
//! - a small queue of live events (a key going down or up), which unlike the
//!   pattern have to arrive in order;
//! - handovers: a pattern, a sound and some of the song's parameters that
//!   take over on a bar line (see [`Controls::begin_handover`]), and the
//!   clock this engine follows, if any (see [`Controls::follow`]).
//!
//! A handover is written into spares: each track has a spare pattern and
//! length, and a second half of its parameters, as the song's parameters
//! have. Each track says which half of its parameters the game writes to
//! and which half the engine plays from; the two are the same except while
//! a handover is on its way. When the handover's notes land, the engine
//! plays the track's spare pattern in the section it landed in (section 0
//! of a song of one loop); when its sound lands, the other half of the
//! parameters. The game finishes it when it has heard it land
//! (`finish_handover`): the spare is copied into that section, and the
//! game's half of the parameters switches too. An edit made in between goes
//! where the engine no longer plays from: it is never heard, and never
//! spoils what took over.

use std::sync::atomic::{
    AtomicBool, AtomicI8, AtomicI32, AtomicI64, AtomicU8, AtomicU32, AtomicU64, Ordering,
};

use crate::arrangement::{BEAT_WORDS, Change, SECTIONS, Shared};
use crate::clock::{ClockRef, Record, UNKNOWN};
use crate::deck::{DECK_AT_REST, DECK_VALUE_COUNT};
use crate::handover::{
    HANDOVERS, HandoverId, HandoverState, NEXT_BAR, NOT_ON_A_BAR, Slot, Stage, bits, generation,
    stage, word,
};
use crate::params::{
    GlobalParam, MAX_TRACK_PARAMS, MOTION_COUNT, TRACK_TABLE, TRACKS, track_default,
};
use crate::synth::VOICES;

/// The parameters a handover can replace are kept this many times.
const BANKS: usize = 2;
/// One section's notes: track × step × slot.
type SectionNotes = [[[AtomicU64; NOTES_PER_STEP]; MAX_STEPS]; TRACKS];
/// A track whose spare pattern is not playing anywhere.
const NO_SECTION: u8 = u8::MAX;
/// A track whose length is this follows the song's `length` parameter.
pub const SONG_LENGTH: usize = 0;

/// The longest pattern, in steps: eight bars (four until iteration 15's
/// package A). A step is a sixteenth note. A length is kept in a byte.
pub const MAX_STEPS: usize = 128;
pub const STEPS_PER_BEAT: usize = 4;
pub const STEPS_PER_BAR: usize = 16;
/// How many notes a synth track can start on one step.
pub const NOTES_PER_STEP: usize = 6;
/// How many live events can wait for the engine's next block.
pub const LIVE_QUEUE: usize = 64;
/// The furthest a note can be nudged off its step, either way, in hundredths
/// of a step: half way to the next one.
pub const MAX_NUDGE: i8 = 50;
/// The most hits a note can play inside its step.
pub const MAX_REPEAT: u8 = 8;
/// A drum note's pitch is its own tune (iteration 16, package D): at this
/// pitch a hit is where the drum's knobs put it, a semitone higher a
/// semitone up, and so on, up to [`MAX_TUNE`] either way.
pub const DRUM_PITCH: u8 = 60;
pub const MAX_TUNE: i8 = 24;

/// How many semitones a drum hit of this pitch is tuned, up or down.
pub fn drum_tune(pitch: u8) -> i8 {
    (i16::from(pitch) - i16::from(DRUM_PITCH)).clamp(-i16::from(MAX_TUNE), i16::from(MAX_TUNE))
        as i8
}

const NO_STEP: i32 = -1;
const NO_NOTE: i8 = -1;
const EMPTY_SLOT: u64 = 0;
/// The seed a new `Controls` starts with.
pub const DEFAULT_SEED: u32 = 0x00C0_FFEE;

// Nothing here needs ordering between fields: each value stands on its own.
const ORDER: Ordering = Ordering::Relaxed;

/// One note of a pattern, as stored on the step it starts on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Note {
    /// MIDI note number, 0 to 127 (69 is A 440 Hz). On a drum track the
    /// hit's tune: [`DRUM_PITCH`] is the drum as its knobs put it, each step
    /// above or below it a semitone ([`drum_tune`]).
    pub pitch: u8,
    /// 1 (softest) to 127.
    pub velocity: u8,
    /// How long the note is held, in steps, 1 to [`MAX_STEPS`]. Drum tracks
    /// ignore it.
    pub length: u8,
    /// How likely the note is to play each time the pattern comes round, in
    /// percent, 1 to 100.
    pub chance: u8,
    /// How far off its step the note starts, in hundredths of a step:
    /// negative is early, positive late, up to [`MAX_NUDGE`] either way.
    pub nudge: i8,
    /// How many times the note is hit inside its step, evenly spaced: 1 is a
    /// plain note, 2 a drag, more a roll. Up to [`MAX_REPEAT`].
    pub repeat: u8,
}

impl Note {
    /// A note that always plays, once, right on its step. Out-of-range
    /// values are brought into range.
    pub fn new(pitch: u8, velocity: u8, length: u8) -> Self {
        Self {
            pitch: pitch.min(127),
            velocity: velocity.clamp(1, 127),
            length: length.clamp(1, MAX_STEPS as u8),
            chance: 100,
            nudge: 0,
            repeat: 1,
        }
    }

    /// The same note, starting `hundredths` of a step early (negative) or
    /// late.
    pub fn with_nudge(self, hundredths: i8) -> Self {
        Self {
            nudge: hundredths.clamp(-MAX_NUDGE, MAX_NUDGE),
            ..self
        }
    }

    /// The same note, hit `times` inside its step.
    pub fn with_repeat(self, times: u8) -> Self {
        Self {
            repeat: times.clamp(1, MAX_REPEAT),
            ..self
        }
    }

    /// The same note, playing only `percent` of the time (1 to 100).
    pub fn with_chance(self, percent: u8) -> Self {
        Self {
            chance: percent.clamp(1, 100),
            ..self
        }
    }

    /// A slot is 64 bits: pitch, velocity, length and chance take a byte
    /// each in the lower half. Above them come the nudge and the repeats
    /// less one, a byte each, so a plain note leaves the upper half zero.
    /// The top two bytes are spare.
    fn pack(self) -> u64 {
        let note = Note::new(self.pitch, self.velocity, self.length)
            .with_chance(self.chance)
            .with_nudge(self.nudge)
            .with_repeat(self.repeat);
        u64::from(note.pitch)
            | u64::from(note.velocity) << 8
            | u64::from(note.length) << 16
            | u64::from(note.chance) << 24
            | u64::from(note.nudge as u8) << 32
            | u64::from(note.repeat - 1) << 40
    }

    /// A velocity of zero marks an empty slot.
    fn unpack(packed: u64) -> Option<Note> {
        let velocity = (packed >> 8 & 0xFF) as u8;
        (velocity != 0).then_some(Note {
            pitch: (packed & 0xFF) as u8,
            velocity,
            length: (packed >> 16 & 0xFF) as u8,
            chance: (packed >> 24 & 0xFF) as u8,
            nudge: ((packed >> 32 & 0xFF) as u8 as i8).clamp(-MAX_NUDGE, MAX_NUDGE),
            repeat: ((packed >> 40 & 0xFF) as u8).min(MAX_REPEAT - 1) + 1,
        })
    }
}

/// Something played by hand, outside the pattern.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum LiveEvent {
    /// A key went down. The note sounds until its `NoteOff`.
    NoteOn {
        track: usize,
        pitch: u8,
        velocity: u8,
    },
    NoteOff {
        track: usize,
        pitch: u8,
    },
    /// A note that lets go by itself after `steps` sixteenths.
    Timed {
        track: usize,
        pitch: u8,
        velocity: u8,
        steps: u8,
    },
    /// Let go of every note on every track.
    AllOff,
    /// A pad is held with repeat on: the track is hit again and again, in
    /// time, until its `RollOff`.
    RollOn {
        track: usize,
        pitch: u8,
        velocity: u8,
    },
    RollOff {
        track: usize,
    },
}

// A live event keeps its track in eight bits, and a handover, the tracks
// busy and the lanes held name tracks by the bits of one 64-bit word.
const _: () = assert!(TRACKS <= 64);

/// A handover names the song's parameters it brings in one word, so only
/// the first this many of them can be handed over: every one that is a
/// sound or a song's (the stage mixer's strips, after them, are played,
/// never handed over).
pub(crate) const HANDED_GLOBALS: usize = 64;
const _: () = assert!(GlobalParam::Drums1Fader.index() < HANDED_GLOBALS);

impl LiveEvent {
    /// Never zero, so zero can mean "nothing written here yet".
    const VALID: u64 = 1 << 63;

    fn pack(self) -> u64 {
        let (kind, track, pitch, velocity, steps) = match self {
            LiveEvent::NoteOn {
                track,
                pitch,
                velocity,
            } => (0, track, pitch, velocity, 0),
            LiveEvent::NoteOff { track, pitch } => (1, track, pitch, 0, 0),
            LiveEvent::Timed {
                track,
                pitch,
                velocity,
                steps,
            } => (2, track, pitch, velocity, steps),
            LiveEvent::AllOff => (3, 0, 0, 0, 0),
            LiveEvent::RollOn {
                track,
                pitch,
                velocity,
            } => (4, track, pitch, velocity, 0),
            LiveEvent::RollOff { track } => (5, track, 0, 0, 0),
        };
        // Pitches are MIDI's, 0 to 127: seven bits; the track has eight.
        Self::VALID
            | (kind as u64) << 40
            | (track as u64 & 0xFF) << 24
            | (u64::from(pitch) & 0x7F) << 16
            | u64::from(velocity) << 8
            | u64::from(steps)
    }

    fn unpack(packed: u64) -> LiveEvent {
        let track = (packed >> 24 & 0xFF) as usize;
        let pitch = (packed >> 16 & 0x7F) as u8;
        let velocity = (packed >> 8 & 0xFF) as u8;
        let steps = (packed & 0xFF) as u8;
        match packed >> 40 & 0x7 {
            0 => LiveEvent::NoteOn {
                track,
                pitch,
                velocity,
            },
            1 => LiveEvent::NoteOff { track, pitch },
            2 => LiveEvent::Timed {
                track,
                pitch,
                velocity,
                steps,
            },
            4 => LiveEvent::RollOn {
                track,
                pitch,
                velocity,
            },
            5 => LiveEvent::RollOff { track },
            _ => LiveEvent::AllOff,
        }
    }
}

/// What the engine was doing during the last block it rendered, and how loud
/// it has been since the snapshot before this one.
///
/// Fields are read one by one, so two of them may come from neighbouring
/// blocks. That is fine for visuals and not meant for anything stricter.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Snapshot {
    pub playing: bool,
    /// The step of the song currently sounding, or `None` while stopped. A
    /// track shorter than the song is at this step modulo its own length.
    pub step: Option<usize>,
    /// The bar that step is in, counted from 0.
    pub bar: usize,
    /// The same step counted from the transport's start, without going back
    /// at the loop point, or `None` while stopped. Divided by
    /// [`STEPS_PER_BAR`], it is the bar a handover is asked to land on.
    pub count: Option<u64>,
    /// How many steps that step is from the song's top (in a song of
    /// sections, from its section's), or `None` while stopped: a loop that
    /// is not a whole number of bars runs free from there (iteration 16,
    /// package D), and is at this modulo its length.
    pub free: Option<u64>,
    /// Whether the engine is playing to another engine's clock right now.
    pub following: bool,
    /// For a song of sections (one with an arrangement), where that step
    /// is: the entry of the arrangement and its section, how many steps
    /// into the entry, and how many from the song's top. `None` for a song
    /// of one loop, and while stopped. (`step` is then the step of the
    /// section's loop: what its patterns play.)
    pub entry: Option<usize>,
    pub section: Option<usize>,
    pub section_step: Option<usize>,
    pub place: Option<u64>,
    /// The song has ended: it played its last entry and was told to end
    /// there ([`Controls::set_ends`]). Nothing more is played until the
    /// transport starts again.
    pub ended: bool,
    /// Position inside the current beat, 0 up to (not including) 1. It runs
    /// evenly: swing moves the steps, not the beat.
    pub beat_phase: f32,
    /// The loudest each track has been since the previous snapshot, 0 to 1:
    /// its envelope times the note's velocity and the track's level. A host
    /// may render several blocks between two snapshots; a short hit in any
    /// of them is reported, once. With no block rendered in between, this is
    /// the level of the last block again.
    pub levels: [f32; TRACKS],
    /// The MIDI note each track last played. `None` until it has played one.
    pub notes: [Option<u8>; TRACKS],
    /// How many voices of each track are sounding.
    pub voices: [u8; TRACKS],
    /// The master cutoff actually applied, in Hz, after smoothing.
    pub cutoff: f32,
    /// How far the held effect has taken over the output, 0 to 1.
    pub fx: f32,
    /// Whether the step that is sounding is being played as a fill.
    pub fill: bool,
    /// The side of the stage heard (`params::SIDES`: 0 the left, 1 the
    /// right): a change of `side` is heard from the bar line it lands on.
    pub side: usize,
    /// The loudest output sample since the previous snapshot, 0 to 1, held
    /// the same way.
    pub peak: f32,
    /// Total stereo frames rendered since the engine was created.
    pub frames_rendered: u64,
    /// Size in frames of the last block the host asked for. Everything above
    /// is only as fresh as one block.
    pub block_frames: u32,
    /// What the whole-song effects are doing, in the order of
    /// [`crate::DECK_VALUES`].
    pub deck: [f32; DECK_VALUE_COUNT],
    /// For each track that plays a wavetable (either oscillator set to
    /// "wavetable"), which table (the value of `wave_table`, an index into
    /// [`crate::params::WAVETABLES`]) and where in it the newest voice was
    /// reading at the end of the last block, 0 to 1, with the envelope,
    /// the velocity and the LFO in it. While no voice sounds, where a new
    /// note would start (the knob and the LFO). `None` for the others.
    /// Enough to draw the frame being played: see
    /// [`crate::wavetable::Table::shape`].
    pub waves: [Option<(u8, f32)>; TRACKS],
    /// The same for every voice of every track, in the order of the
    /// voices (which is not the order of the notes): where it reads in the
    /// table, or -1 for a voice that is silent, a track with no table, and
    /// a drum.
    pub wave_voices: [[f32; VOICES]; TRACKS],
    /// For each synth track, what moves its newest voice at the end of the
    /// last block (iteration 16, package B), in the order of
    /// [`crate::params::MOTION_VALUES`]: where its LFOs are and how far they
    /// reach, its second envelope, and what the modulation matrix adds to
    /// each of its targets. All 0 for a drum.
    pub motion: [[f32; MOTION_COUNT]; TRACKS],
}

/// A level that remembers the loudest it has been until someone looks.
///
/// The engine writes one value per block. A reader that comes by less often
/// than that would only ever see the last block and miss a short hit in an
/// earlier one, so alongside the latest value this keeps the highest since
/// the last read. Both sides are a single atomic operation.
struct HeldPeak {
    /// The value of the last block, as bits.
    latest: AtomicU32,
    /// The highest value since the last read, as bits. Levels are never
    /// negative, and the bits of non-negative floats sort like the floats.
    held: AtomicU32,
}

impl HeldPeak {
    fn new() -> Self {
        Self {
            latest: AtomicU32::new(0),
            held: AtomicU32::new(0),
        }
    }

    /// The engine's side: the level of the block just rendered.
    fn write(&self, value: f32) {
        let bits = value.max(0.0).to_bits();
        self.latest.store(bits, ORDER);
        self.held.fetch_max(bits, ORDER);
    }

    /// The reader's side: the loudest since the last call, which is then
    /// forgotten. Never less than the last block's level, so reading twice
    /// between two blocks does not flicker to zero.
    fn take(&self) -> f32 {
        let held = self.held.swap(0, ORDER);
        f32::from_bits(held.max(self.latest.load(ORDER)))
    }
}

struct AtomicF32(AtomicU32);

impl AtomicF32 {
    fn new(value: f32) -> Self {
        Self(AtomicU32::new(value.to_bits()))
    }

    fn get(&self) -> f32 {
        f32::from_bits(self.0.load(ORDER))
    }

    fn set(&self, value: f32) {
        self.0.store(value.to_bits(), ORDER);
    }
}

pub struct Controls {
    playing: AtomicBool,
    /// Counts starts, so the engine restarts from step 0 even if a stop and
    /// a start both happen between two of its blocks.
    starts: AtomicU32,
    /// Frames of output the transport is to move on by, unheard, at the
    /// engine's next block (`skip`).
    skip: AtomicU64,
    /// Every parameter, note and length, twice over (see the module's
    /// documentation), and which half the game writes to and which the
    /// engine plays from: for each song parameter, and for each track its
    /// notes and length, and its parameters, which change at different
    /// moments of a handover.
    globals: [[AtomicF32; GlobalParam::COUNT]; BANKS],
    global_write: [AtomicU8; GlobalParam::COUNT],
    global_play: [AtomicU8; GlobalParam::COUNT],
    track_params: [[[AtomicF32; MAX_TRACK_PARAMS]; TRACKS]; BANKS],
    /// Every section's notes, and each track's pattern length in steps in
    /// each section, or [`SONG_LENGTH`].
    notes: Box<[SectionNotes]>,
    lengths: [[AtomicU8; TRACKS]; SECTIONS],
    /// What a handover brings each track, and the section it plays in once
    /// its notes have landed ([`NO_SECTION`] otherwise).
    spare_notes: Box<SectionNotes>,
    spare_lengths: [AtomicU8; TRACKS],
    spare_section: [AtomicU8; TRACKS],
    write: [AtomicU8; TRACKS],
    play_params: [AtomicU8; TRACKS],
    seed: AtomicU32,
    /// The arrangement, and each section's bars, mutes and changes.
    sections: Shared,

    handovers: [Slot; HANDOVERS],
    /// Tracks and song parameters that a handover on its way has claimed:
    /// their spare half is taken.
    busy_tracks: AtomicU64,
    busy_globals: AtomicU64,

    /// The clock this engine publishes for others to follow, claimed the
    /// first time one does (0 for none), and the clock it follows (0 for its
    /// own), with how many frames its leader is ahead of it.
    clock: AtomicU64,
    leader: AtomicU64,
    lead_offset: AtomicI64,

    // The live queue. Any thread may push; only the engine pops.
    live: [AtomicU64; LIVE_QUEUE],
    live_head: AtomicU32,
    live_tail: AtomicU32,

    // Written by the engine, read by everyone else.
    step: AtomicI32,
    count: AtomicU64,
    free: AtomicU64,
    /// Where the step sounding is in a song of sections: its entry, its
    /// section, how far into the entry, and how far from the song's top
    /// (-1 or `u64::MAX` for none); and whether the song has ended.
    entry: AtomicI32,
    section: AtomicI32,
    section_step: AtomicI32,
    place: AtomicU64,
    ended: AtomicBool,
    following: AtomicBool,
    beat_phase: AtomicF32,
    levels: [HeldPeak; TRACKS],
    last_notes: [AtomicI8; TRACKS],
    voices: [AtomicU8; TRACKS],
    cutoff: AtomicF32,
    fx: AtomicF32,
    fill: AtomicBool,
    side: AtomicU8,
    peak: HeldPeak,
    frames_rendered: AtomicU64,
    block_frames: AtomicU32,
    deck: [AtomicF32; DECK_VALUE_COUNT],
    /// For each track, the wavetable it is playing (or `NO_NOTE`, -1, for
    /// none) and where in it.
    wave_tables: [AtomicI8; TRACKS],
    wave_positions: [AtomicF32; TRACKS],
    wave_voices: [[AtomicF32; VOICES]; TRACKS],
    /// What moves each track's newest voice (`MOTION_VALUES`).
    motion: [[AtomicF32; MOTION_COUNT]; TRACKS],

    /// Each track's lane: a pattern of its own that the engine plays instead
    /// of the track's while the lane is held (see [`Controls::hold_lane`]),
    /// its length ([`SONG_LENGTH`]: the track's own), and which tracks have
    /// theirs held, a bit each. Played, never handed over: kept once, on the
    /// heap (300 KB: kept inline, it made the controls too big for a test
    /// thread's stack once the sets grew to twelve tracks).
    lanes: Box<SectionNotes>,
    lane_lengths: [AtomicU8; TRACKS],
    lanes_held: AtomicU64,
}

impl Drop for Controls {
    /// Gives back the clock others may follow: they find it gone and play on
    /// their own.
    fn drop(&mut self) {
        if let Some(clock) = ClockRef::unpack(*self.clock.get_mut()) {
            clock.release();
        }
    }
}

impl Default for Controls {
    fn default() -> Self {
        Self::new()
    }
}

impl Controls {
    /// Stopped, every parameter at its default, empty patterns.
    pub fn new() -> Self {
        Self {
            playing: AtomicBool::new(false),
            starts: AtomicU32::new(0),
            skip: AtomicU64::new(0),
            globals: std::array::from_fn(|_| {
                std::array::from_fn(|param| AtomicF32::new(GlobalParam::SPECS[param].default))
            }),
            global_write: std::array::from_fn(|_| AtomicU8::new(0)),
            global_play: std::array::from_fn(|_| AtomicU8::new(0)),
            track_params: std::array::from_fn(|_| {
                std::array::from_fn(|track| {
                    let count = TRACK_TABLE[track].kind.specs().len();
                    std::array::from_fn(|param| {
                        AtomicF32::new(if param < count {
                            track_default(track, param)
                        } else {
                            0.0
                        })
                    })
                })
            }),
            // Made one section at a time, on the heap: all of them at once
            // would not fit on a test thread's stack.
            notes: (0..SECTIONS).map(|_| empty_notes()).collect(),
            lengths: std::array::from_fn(|_| {
                std::array::from_fn(|_| AtomicU8::new(SONG_LENGTH as u8))
            }),
            spare_notes: Box::new(empty_notes()),
            spare_lengths: std::array::from_fn(|_| AtomicU8::new(SONG_LENGTH as u8)),
            spare_section: std::array::from_fn(|_| AtomicU8::new(NO_SECTION)),
            write: std::array::from_fn(|_| AtomicU8::new(0)),
            play_params: std::array::from_fn(|_| AtomicU8::new(0)),
            seed: AtomicU32::new(DEFAULT_SEED),
            sections: Shared::new(),
            handovers: std::array::from_fn(|_| Slot::new()),
            busy_tracks: AtomicU64::new(0),
            busy_globals: AtomicU64::new(0),
            clock: AtomicU64::new(0),
            leader: AtomicU64::new(0),
            lead_offset: AtomicI64::new(0),
            live: std::array::from_fn(|_| AtomicU64::new(0)),
            live_head: AtomicU32::new(0),
            live_tail: AtomicU32::new(0),
            step: AtomicI32::new(NO_STEP),
            count: AtomicU64::new(u64::MAX),
            free: AtomicU64::new(u64::MAX),
            entry: AtomicI32::new(NO_STEP),
            section: AtomicI32::new(NO_STEP),
            section_step: AtomicI32::new(NO_STEP),
            place: AtomicU64::new(u64::MAX),
            ended: AtomicBool::new(false),
            following: AtomicBool::new(false),
            beat_phase: AtomicF32::new(0.0),
            levels: std::array::from_fn(|_| HeldPeak::new()),
            last_notes: std::array::from_fn(|_| AtomicI8::new(NO_NOTE)),
            voices: std::array::from_fn(|_| AtomicU8::new(0)),
            cutoff: AtomicF32::new(GlobalParam::Cutoff.spec().default),
            fx: AtomicF32::new(0.0),
            fill: AtomicBool::new(false),
            side: AtomicU8::new(crate::params::RIGHT as u8),
            peak: HeldPeak::new(),
            frames_rendered: AtomicU64::new(0),
            block_frames: AtomicU32::new(0),
            deck: DECK_AT_REST.map(AtomicF32::new),
            wave_tables: std::array::from_fn(|_| AtomicI8::new(NO_NOTE)),
            wave_positions: std::array::from_fn(|_| AtomicF32::new(0.0)),
            wave_voices: std::array::from_fn(|_| std::array::from_fn(|_| AtomicF32::new(-1.0))),
            motion: std::array::from_fn(|_| std::array::from_fn(|_| AtomicF32::new(0.0))),
            lanes: Box::new(empty_notes()),
            lane_lengths: std::array::from_fn(|_| AtomicU8::new(SONG_LENGTH as u8)),
            lanes_held: AtomicU64::new(0),
        }
    }

    // --- transport ---

    /// Starting always begins at step 0. It takes effect at the engine's next
    /// block. Stopping lets go of every note the pattern was holding.
    pub fn set_playing(&self, playing: bool) {
        if playing && !self.playing.swap(true, ORDER) {
            self.starts.fetch_add(1, ORDER);
        } else if !playing {
            self.playing.store(false, ORDER);
        }
        // Whoever follows this engine learns that it starts or stops on its
        // next block, and does the same on the same frame.
        if let Some(clock) = ClockRef::unpack(self.clock.load(Ordering::Acquire)) {
            clock.ask(self.starts(), self.is_playing());
        }
    }

    pub fn is_playing(&self) -> bool {
        self.playing.load(ORDER)
    }

    pub(crate) fn starts(&self) -> u32 {
        self.starts.load(ORDER)
    }

    /// Moves the transport on by `frames` frames of output at the song's own
    /// speed, as if they had been played without being heard: from the
    /// engine's next block the song is where it would have been. For an
    /// engine that was not rendered for a while (its host paused it, nobody
    /// was listening) and is to carry on where its song would be by the
    /// clock. The steps skipped are not played; what was sounding lets go.
    /// It moves a transport that is running, or one starting on that block
    /// (on from the top); it does nothing to one that is stopped, or that
    /// follows another engine (that is where its leader is). Skips asked
    /// for before the engine's next block add up. Whoever follows this
    /// engine joins it afresh where it is now.
    pub fn skip(&self, frames: u64) {
        self.skip.fetch_add(frames, ORDER);
    }

    /// The skip asked for since the engine's last block, taken.
    pub(crate) fn take_skip(&self) -> u64 {
        self.skip.swap(0, ORDER)
    }

    // --- parameters ---

    /// Sets a parameter of the whole song. The value is clamped to the
    /// parameter's range; one that is not a number is ignored.
    pub fn set_global(&self, param: GlobalParam, value: f32) {
        if value.is_finite() {
            let bank = usize::from(self.global_write[param.index()].load(ORDER));
            self.globals[bank][param.index()].set(param.spec().clamp(value));
        }
    }

    /// The value as last set. While a handover that sets this parameter is
    /// on its way, it is the value that plays until the handover lands.
    pub fn global(&self, param: GlobalParam) -> f32 {
        let bank = usize::from(self.global_write[param.index()].load(ORDER));
        self.globals[bank][param.index()].get()
    }

    /// Tempo in beats per minute. Applies from the next step.
    pub fn set_tempo(&self, bpm: f32) {
        self.set_global(GlobalParam::Tempo, bpm);
    }

    pub fn tempo(&self) -> f32 {
        self.global(GlobalParam::Tempo)
    }

    /// Sets parameter `param` of a track: an index into the table for the
    /// track's kind (`KickParam::Decay.index()`, `SynthParam::Cutoff.index()`
    /// and so on). Returns false if the track has no such parameter.
    pub fn set_track_param(&self, track: usize, param: usize, value: f32) -> bool {
        let Some(spec) = track_spec(track, param) else {
            return false;
        };
        if value.is_finite() {
            self.track_params[self.bank(track)][track][param].set(spec.clamp(value));
        }
        true
    }

    pub fn track_param(&self, track: usize, param: usize) -> Option<f32> {
        track_spec(track, param).map(|_| self.track_params[self.bank(track)][track][param].get())
    }

    /// The half of a track's storage the game writes to.
    fn bank(&self, track: usize) -> usize {
        usize::from(self.write[track].load(ORDER))
    }

    /// The same by name, as song files and the game address parameters.
    pub fn set_track_param_named(&self, track: usize, name: &str, value: f32) -> bool {
        track_param_index(track, name)
            .is_some_and(|param| self.set_track_param(track, param, value))
    }

    pub fn track_param_named(&self, track: usize, name: &str) -> Option<f32> {
        track_param_index(track, name).and_then(|param| self.track_param(track, param))
    }

    /// Puts back what a new `Controls` has: every parameter at its default,
    /// every pattern of every section empty and as long as the song, no
    /// arrangement (a loop of section 0), and lets go of every sounding
    /// note. Every handover that has not landed is called
    /// off, and one that has is finished. The transport, the seed, whether
    /// the song ends, the clock this engine follows and the stage mixer's
    /// strips are left alone. For loading a song onto a clean slate.
    pub fn reset(&self) {
        for (index, slot) in self.handovers.iter().enumerate() {
            let current = slot.load();
            let id = HandoverId::new(generation(current), index);
            match stage(current) {
                Stage::Filling | Stage::Queued | Stage::Adopted => {
                    self.cancel_handover(id);
                }
                Stage::Landed => {
                    self.finish_handover(id);
                }
                // The engine has switched to its notes already: it goes
                // back to the old ones when it sees this.
                Stage::Read => {
                    slot.advance(generation(current), Stage::Read, Stage::Cancelled);
                }
                Stage::Empty | Stage::Cancelled => {}
            }
        }
        // The stage mixer's strips are the mixer's, not the song's: a new
        // song leaves its faders where they are.
        for param in GlobalParam::ALL
            .iter()
            .filter(|param| param.spec().group != "strip")
        {
            self.set_global(*param, param.spec().default);
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for param in 0..info.kind.specs().len() {
                self.set_track_param(track, param, track_default(track, param));
            }
            for section in 0..SECTIONS {
                self.clear_section_track(section, track);
                self.set_section_length(section, track, SONG_LENGTH);
            }
        }
        self.sections.reset();
        self.all_notes_off();
    }

    // --- the pattern ---
    //
    // A song has up to `SECTIONS` sections, each with its own pattern for
    // every track. A song of one loop is section 0: the functions without
    // "section" in their name are about that one.

    /// Replaces every note that starts on `step` of a track in section 0.
    /// Up to [`NOTES_PER_STEP`] notes are kept; an empty slice clears the
    /// step. Drum tracks play the first note only, and only its velocity
    /// matters. Unknown tracks and steps are ignored.
    pub fn set_step_notes(&self, track: usize, step: usize, notes: &[Note]) {
        self.set_section_notes(0, track, step, notes);
    }

    /// The same in any section.
    pub fn set_section_notes(&self, section: usize, track: usize, step: usize, notes: &[Note]) {
        if let Some(slots) = self
            .notes
            .get(section)
            .and_then(|tracks| tracks.get(track))
            .and_then(|steps| steps.get(step))
        {
            store_slots(slots, notes);
        }
    }

    /// The notes that start on `step` of a track in section 0, in slot
    /// order.
    pub fn step_notes(&self, track: usize, step: usize) -> [Option<Note>; NOTES_PER_STEP] {
        self.section_notes(0, track, step)
    }

    pub fn section_notes(
        &self,
        section: usize,
        track: usize,
        step: usize,
    ) -> [Option<Note>; NOTES_PER_STEP] {
        load_slots(
            self.notes
                .get(section)
                .and_then(|tracks| tracks.get(track))
                .and_then(|steps| steps.get(step)),
        )
    }

    /// Removes every note of a track in section 0.
    pub fn clear_track(&self, track: usize) {
        self.clear_section_track(0, track);
    }

    pub fn clear_section_track(&self, section: usize, track: usize) {
        for step in 0..MAX_STEPS {
            self.set_section_notes(section, track, step, &[]);
        }
    }

    /// How many steps long a track's pattern is in section 0, 1 to
    /// [`MAX_STEPS`], or [`SONG_LENGTH`] for as long as the song's `length`
    /// parameter says (what every track starts with). A track plays the
    /// song's step modulo its own length, so it loops on its own from the
    /// top of the song; the song is as long as its longest track. Unknown
    /// tracks are ignored.
    pub fn set_track_length(&self, track: usize, steps: usize) {
        self.set_section_length(0, track, steps);
    }

    pub fn track_length(&self, track: usize) -> Option<usize> {
        self.section_length(0, track)
    }

    /// The same in any section. A section's patterns loop together over it:
    /// the loop is as long as its longest pattern, and each track loops its
    /// own length inside the loop, as in a song of one loop.
    pub fn set_section_length(&self, section: usize, track: usize, steps: usize) {
        if section < SECTIONS && track < TRACKS {
            self.lengths[section][track].store(steps.min(MAX_STEPS) as u8, ORDER);
        }
    }

    pub fn section_length(&self, section: usize, track: usize) -> Option<usize> {
        (section < SECTIONS && track < TRACKS)
            .then(|| usize::from(self.lengths[section][track].load(ORDER)))
    }

    // --- the song's sections ---

    /// The sections in the order they play, by index (0 to `SECTIONS - 1`),
    /// a section as often as wanted, up to `ENTRIES`. Empty (what a new
    /// `Controls` has) plays section 0 as a loop, exactly as a song of one
    /// loop has always played. With entries, the song plays them one after
    /// the other from its top, each section's patterns from its first bar,
    /// exactly on the sample of every boundary, and at the end goes round
    /// from the top or ends ([`Controls::set_ends`]). The engine takes it on
    /// its next block, where it is: a song that was a loop carries on where
    /// it was in section 0's loop.
    pub fn set_arrangement(&self, entries: &[usize]) {
        self.sections.set_entries(entries);
    }

    pub fn arrangement(&self) -> Vec<usize> {
        self.sections.entries()
    }

    /// How many bars a section plays for: its loop repeats over them. 0 (what
    /// every section starts with) is as long as its loop.
    pub fn set_section_bars(&self, section: usize, bars: usize) {
        self.sections.set_bars(section, bars);
    }

    pub fn section_bars(&self, section: usize) -> usize {
        self.sections.bars(section)
    }

    /// The bars of a section a track is muted on, a bit each (bit 0 is the
    /// section's first bar). Muted there as by its `mute` parameter, from
    /// the sample of the bar line: no note that starts in the bar plays, and
    /// what still rings fades out at once.
    pub fn set_bar_mutes(&self, section: usize, track: usize, bars: u64) {
        self.sections.set_mutes(section, track, bars);
    }

    pub fn bar_mutes(&self, section: usize, track: usize) -> u64 {
        self.sections.mutes(section, track)
    }

    /// The beats of a section a track is muted on, a bit each from the
    /// section's first beat, in four words (64 bars of four beats): muted
    /// there as on a muted bar, from the sample of the beat line. With
    /// [`crate::arrangement::SILENCE`] for a track, the beats the whole song
    /// is silent on: every track muted, and the master's output, its echo
    /// and room included, held at nothing until the next beat line (the
    /// beat of silence before a drop).
    pub fn set_beat_mutes(&self, section: usize, track: usize, beats: [u64; BEAT_WORDS]) {
        self.sections.set_beat_mutes(section, track, beats);
    }

    pub fn beat_mutes(&self, section: usize, track: usize) -> [u64; BEAT_WORDS] {
        self.sections.beat_mutes(section, track)
    }

    /// Replaces a section's changes over time (see
    /// [`crate::arrangement::Change`]): while the section plays, each holds
    /// its parameter at its value from where it starts, sweeping first if it
    /// sweeps, over whatever the parameter is set to otherwise, until the
    /// section ends. False, and nothing changed, if there are more than
    /// `CHANGES` or no such section.
    pub fn set_changes(&self, section: usize, changes: &[Change]) -> bool {
        self.sections.set_changes(section, changes)
    }

    pub fn changes(&self, section: usize) -> Vec<Change> {
        self.sections.changes(section)
    }

    /// Whether the song ends after the last entry of its arrangement: it
    /// then plays nothing more (what rings rings on) and says so
    /// ([`Snapshot::ended`]). Otherwise (what a new `Controls` has) it goes
    /// round from its top. A song with no arrangement always goes round.
    pub fn set_ends(&self, ends: bool) {
        self.sections.set_ends(ends);
    }

    pub fn ends(&self) -> bool {
        self.sections.ends()
    }

    /// While this is on, the entry playing goes round by itself instead of
    /// moving on: for working on a section, or holding one at a party.
    pub fn set_holds(&self, holds: bool) {
        self.sections.set_holds(holds);
    }

    pub fn holds(&self) -> bool {
        self.sections.holds()
    }

    /// Moves the song to the top of an entry of its arrangement: on the next
    /// bar line of the section playing, or with `at_once` from the next step
    /// the engine reads, at the same place in the bar. A jump asked for
    /// while the transport is stopped is where it starts. A later jump asked
    /// for before the engine has taken this one replaces it. Nothing for a
    /// song without an arrangement, or an entry it does not have.
    pub fn jump(&self, entry: usize, at_once: bool) {
        self.sections.ask_jump(entry, at_once);
    }

    pub(crate) fn sections(&self) -> &Shared {
        &self.sections
    }

    // --- the lanes ---
    //
    // A track's lane is a second pattern of its own, played instead of the
    // track's pattern for as long as the lane is held: on the same grid as
    // the pattern, from the same reading a step ahead, so its notes land on
    // the exact sample, nudged, swung and repeated alike. It is what an
    // arpeggio played by hand needs: the game writes the arpeggio into the
    // lane once and holds it while a crank is turned. A lane is played,
    // never kept: no handover carries it and `reset` leaves it alone.

    /// Replaces every note that starts on `step` of a track's lane, as
    /// [`Controls::set_step_notes`] does on its pattern. Unknown tracks and
    /// steps are ignored.
    pub fn set_lane_notes(&self, track: usize, step: usize, notes: &[Note]) {
        if let Some(slots) = self.lanes.get(track).and_then(|steps| steps.get(step)) {
            store_slots(slots, notes);
        }
    }

    /// The notes that start on `step` of a track's lane, in slot order.
    pub fn lane_notes(&self, track: usize, step: usize) -> [Option<Note>; NOTES_PER_STEP] {
        load_slots(self.lanes.get(track).and_then(|steps| steps.get(step)))
    }

    /// Removes every note of a track's lane.
    pub fn clear_lane(&self, track: usize) {
        for step in 0..MAX_STEPS {
            self.set_lane_notes(track, step, &[]);
        }
    }

    /// How many steps long a track's lane is, 1 to [`MAX_STEPS`], or
    /// [`SONG_LENGTH`] for as long as the track's own pattern (what every
    /// lane starts with). Held, it plays the song's step modulo its length,
    /// as a track does. Unknown tracks are ignored.
    pub fn set_lane_length(&self, track: usize, steps: usize) {
        if let Some(length) = self.lane_lengths.get(track) {
            length.store(steps.min(MAX_STEPS) as u8, ORDER);
        }
    }

    pub fn lane_length(&self, track: usize) -> Option<usize> {
        self.lane_lengths
            .get(track)
            .map(|length| usize::from(length.load(ORDER)))
    }

    /// Holds a track's lane, or lets go of it. From the next step the engine
    /// reads (a step ahead of the music), the track plays its lane instead
    /// of its pattern, until it is let go of; the step already read plays
    /// what it was read with. Notes the pattern or the lane started ring on
    /// to their end either way. Unknown tracks are ignored.
    pub fn hold_lane(&self, track: usize, held: bool) {
        if track < TRACKS {
            let bit = 1_u64 << track;
            if held {
                self.lanes_held.fetch_or(bit, ORDER);
            } else {
                self.lanes_held.fetch_and(!bit, ORDER);
            }
        }
    }

    pub fn is_lane_held(&self, track: usize) -> bool {
        track < TRACKS && self.lanes_held.load(ORDER) & (1_u64 << track) != 0
    }

    /// The length of a track's lane if it is held: [`SONG_LENGTH`] for the
    /// track's own.
    pub(crate) fn held_lane(&self, track: usize) -> Option<usize> {
        self.is_lane_held(track)
            .then(|| usize::from(self.lane_lengths[track].load(ORDER)))
    }

    // --- what the engine plays ---
    //
    // The same, from the half the engine plays from. Only the engine reads
    // these.

    pub(crate) fn playing_global(&self, param: GlobalParam) -> f32 {
        let bank = usize::from(self.global_play[param.index()].load(ORDER));
        self.globals[bank][param.index()].get()
    }

    pub(crate) fn playing_param(&self, track: usize, param: usize) -> f32 {
        let bank = usize::from(self.play_params[track].load(ORDER));
        self.track_params[bank][track][param].get()
    }

    /// What a track plays on a step of a section: its spare pattern once a
    /// handover's notes have landed there, its own pattern in the section
    /// otherwise.
    pub(crate) fn playing_notes(
        &self,
        section: usize,
        track: usize,
        step: usize,
    ) -> [Option<Note>; NOTES_PER_STEP] {
        if self.plays_spare(section, track) {
            return load_slots(self.spare_notes[track].get(step));
        }
        self.section_notes(section, track, step)
    }

    pub(crate) fn playing_length(&self, section: usize, track: usize) -> usize {
        if self.plays_spare(section, track) {
            return usize::from(self.spare_lengths[track].load(ORDER));
        }
        usize::from(self.lengths[section][track].load(ORDER))
    }

    fn plays_spare(&self, section: usize, track: usize) -> bool {
        self.spare_section[track].load(Ordering::Acquire) == section as u8
    }

    /// What a handover that is landing brings: a track's parameter, or a
    /// song parameter, from the half it was written to. Only meaningful for
    /// tracks and parameters of a handover on its way.
    pub(crate) fn incoming_param(&self, track: usize, param: usize) -> f32 {
        self.track_params[1 - self.bank(track)][track][param].get()
    }

    pub(crate) fn incoming_global(&self, param: GlobalParam) -> f32 {
        let bank = 1 - usize::from(self.global_write[param.index()].load(ORDER));
        self.globals[bank][param.index()].get()
    }

    /// Seeds the dice that decide whether a note with a chance below 100
    /// plays. They are thrown afresh from this seed every time the transport
    /// starts, so the same song with the same seed always plays the same.
    pub fn set_seed(&self, seed: u32) {
        self.seed.store(seed, ORDER);
    }

    pub fn seed(&self) -> u32 {
        self.seed.load(ORDER)
    }

    // --- playing by hand ---

    /// A key goes down: the note sounds from the engine's next block until
    /// [`Controls::note_off`], whether or not the transport is running. On a
    /// drum track it is a hit. Returns false if the event was dropped because
    /// the track does not exist or too many events are already waiting.
    pub fn note_on(&self, track: usize, pitch: u8, velocity: u8) -> bool {
        track < TRACKS
            && self.push_live(LiveEvent::NoteOn {
                track,
                pitch: pitch.min(127),
                velocity: velocity.clamp(1, 127),
            })
    }

    /// The key comes back up. Notes the pattern is playing are not affected.
    pub fn note_off(&self, track: usize, pitch: u8) -> bool {
        track < TRACKS
            && self.push_live(LiveEvent::NoteOff {
                track,
                pitch: pitch.min(127),
            })
    }

    /// Plays a note that lets go by itself after `steps` sixteenths at the
    /// current tempo: the sound a pad or a freshly placed note makes.
    pub fn play_note(&self, track: usize, pitch: u8, velocity: u8, steps: u8) -> bool {
        track < TRACKS
            && self.push_live(LiveEvent::Timed {
                track,
                pitch: pitch.min(127),
                velocity: velocity.clamp(1, 127),
                steps: steps.max(1),
            })
    }

    /// Lets go of every sounding note on every track, held by hand or by the
    /// pattern, and ends every roll. Notes fade with their own release.
    pub fn all_notes_off(&self) -> bool {
        self.push_live(LiveEvent::AllOff)
    }

    /// A pad is held down with repeat on: the track is hit again and again
    /// until [`Controls::roll_off`], at the rate of the `roll_rate`
    /// parameter. While the transport runs the hits sit on that grid of the
    /// song, exact to the sample, beginning with the first grid line after
    /// this call; while it is stopped they begin at once and keep the tempo.
    /// A second call for the same track changes the velocity and the pitch
    /// without disturbing the timing. A track has one roll at a time.
    pub fn roll_on(&self, track: usize, pitch: u8, velocity: u8) -> bool {
        track < TRACKS
            && self.push_live(LiveEvent::RollOn {
                track,
                pitch: pitch.min(127),
                velocity: velocity.clamp(1, 127),
            })
    }

    /// The pad comes back up.
    pub fn roll_off(&self, track: usize) -> bool {
        track < TRACKS && self.push_live(LiveEvent::RollOff { track })
    }

    /// Any thread may call this. A producer first claims a place in line,
    /// then writes its event there; the engine stops at a claimed place that
    /// has not been written yet and picks it up a block later.
    fn push_live(&self, event: LiveEvent) -> bool {
        let mut head = self.live_head.load(Ordering::Acquire);
        loop {
            let waiting = head.wrapping_sub(self.live_tail.load(Ordering::Acquire));
            if waiting as usize >= LIVE_QUEUE {
                return false;
            }
            match self.live_head.compare_exchange_weak(
                head,
                head.wrapping_add(1),
                Ordering::AcqRel,
                Ordering::Acquire,
            ) {
                Ok(_) => break,
                Err(current) => head = current,
            }
        }
        self.live[head as usize % LIVE_QUEUE].store(event.pack(), Ordering::Release);
        true
    }

    /// Only the engine calls this.
    pub(crate) fn pop_live(&self) -> Option<LiveEvent> {
        let tail = self.live_tail.load(Ordering::Relaxed);
        if tail == self.live_head.load(Ordering::Acquire) {
            return None;
        }
        let packed = self.live[tail as usize % LIVE_QUEUE].swap(0, Ordering::AcqRel);
        if packed == 0 {
            return None;
        }
        self.live_tail
            .store(tail.wrapping_add(1), Ordering::Release);
        Some(LiveEvent::unpack(packed))
    }

    // --- handing over on a bar line ---

    /// Starts writing a handover: new notes, a new length and every
    /// parameter for some tracks, and new values for some of the song's
    /// parameters, all to take over together exactly on a bar line. Name
    /// each track with [`Controls::handover_track`] and fill it with
    /// `handover_step` and `handover_param`, add song parameters with
    /// `handover_global`, then [`Controls::queue_handover`].
    ///
    /// `None` if [`HANDOVERS`] are on their way already.
    ///
    /// A handover is written into the spare half of the storage, so filling
    /// one changes nothing that is heard. Until it lands, edits to its
    /// tracks are heard as usual; at the bar line they are replaced. Once it
    /// has landed, edits go to the half that no longer plays until
    /// [`Controls::finish_handover`]: a host finishes a handover when it has
    /// caught up with it. One thread at a time should hand over.
    pub fn begin_handover(&self) -> Option<HandoverId> {
        for (index, slot) in self.handovers.iter().enumerate() {
            let current = slot.load();
            if stage(current) != Stage::Empty {
                continue;
            }
            let taken = generation(current) + 1;
            if slot.advance_from(current, word(taken, Stage::Filling)) {
                slot.tracks.store(0, ORDER);
                slot.globals.store(0, ORDER);
                slot.bar.store(NEXT_BAR, ORDER);
                slot.restart.store(false, ORDER);
                slot.landed_count.store(NOT_ON_A_BAR, ORDER);
                slot.section.store(0, ORDER);
                return Some(HandoverId::new(taken, index));
            }
        }
        None
    }

    fn filling(&self, id: HandoverId) -> Option<&Slot> {
        let slot = self.handovers.get(id.slot())?;
        slot.is(id.generation(), Stage::Filling).then_some(slot)
    }

    /// Puts a track in a handover that is being written, starting it empty:
    /// no notes, every parameter at its default, `length` steps long (or
    /// [`SONG_LENGTH`]). False if the handover is not being written, or the
    /// track is in another handover that has not been finished.
    pub fn handover_track(&self, id: HandoverId, track: usize, length: usize) -> bool {
        let Some(slot) = self.filling(id) else {
            return false;
        };
        if track >= TRACKS {
            return false;
        }
        let bit = 1_u64 << track;
        let mine = slot.tracks.load(ORDER) & bit != 0;
        if !mine && self.busy_tracks.fetch_or(bit, Ordering::AcqRel) & bit != 0 {
            return false;
        }
        slot.tracks.fetch_or(bit, ORDER);
        for slots in &self.spare_notes[track] {
            store_slots(slots, &[]);
        }
        self.spare_lengths[track].store(length.min(MAX_STEPS) as u8, ORDER);
        let spare = 1 - self.bank(track);
        for param in 0..TRACK_TABLE[track].kind.specs().len() {
            self.track_params[spare][track][param].set(track_default(track, param));
        }
        true
    }

    /// Replaces the notes that start on `step` of a track in a handover,
    /// like [`Controls::set_step_notes`]. False if the track is not in it.
    pub fn handover_step(&self, id: HandoverId, track: usize, step: usize, notes: &[Note]) -> bool {
        if !self.in_handover(id, track) || step >= MAX_STEPS {
            return false;
        }
        store_slots(&self.spare_notes[track][step], notes);
        true
    }

    /// Sets a parameter of a track in a handover, clamped like
    /// [`Controls::set_track_param`]. False if the track is not in it or
    /// has no such parameter.
    pub fn handover_param(&self, id: HandoverId, track: usize, param: usize, value: f32) -> bool {
        let Some(spec) = track_spec(track, param) else {
            return false;
        };
        if !self.in_handover(id, track) {
            return false;
        }
        if value.is_finite() {
            self.track_params[1 - self.bank(track)][track][param].set(spec.clamp(value));
        }
        true
    }

    fn in_handover(&self, id: HandoverId, track: usize) -> bool {
        track < TRACKS
            && self
                .filling(id)
                .is_some_and(|slot| slot.tracks.load(ORDER) & 1_u64 << track != 0)
    }

    /// Sets one of the song's parameters on the bar line too: `tempo` and
    /// `swing` for a drum machine, or any other. The tempo changes exactly
    /// there: the bar line is where it was going to be, and every step after
    /// it is at the new tempo. False if the handover is not being written,
    /// if another handover on its way sets the same parameter, and for
    /// `length`: lengths are handed over per track.
    pub fn handover_global(&self, id: HandoverId, param: GlobalParam, value: f32) -> bool {
        let Some(slot) = self.filling(id) else {
            return false;
        };
        if param == GlobalParam::Length || param.index() >= HANDED_GLOBALS {
            return false;
        }
        let bit = 1_u64 << param.index();
        let mine = slot.globals.load(ORDER) & bit != 0;
        if !mine && self.busy_globals.fetch_or(bit, Ordering::AcqRel) & bit != 0 {
            return false;
        }
        slot.globals.fetch_or(bit, ORDER);
        let spare = 1 - usize::from(self.global_write[param.index()].load(ORDER));
        let value = if value.is_finite() {
            value
        } else {
            self.global(param)
        };
        self.globals[spare][param.index()].set(param.spec().clamp(value));
        true
    }

    /// Sends a handover on its way: it lands on bar `bar`, counted from the
    /// transport's start (step `bar * STEPS_PER_BAR`, see
    /// [`Snapshot::count`]), or with `None` on the next bar line. With
    /// `restart`, the song starts again from its top there, as if the
    /// transport had been started on that bar line (an engine that follows
    /// another's clock ignores it).
    ///
    /// The engine reads the pattern one step ahead, and the bar line's step
    /// with it: a handover that reaches the engine after it has read that
    /// step, or that names a bar that has gone by, lands on the next bar
    /// line instead. While the transport is stopped, and when it starts or
    /// stops, a handover lands at once. False if the handover is not being
    /// written.
    pub fn queue_handover(&self, id: HandoverId, bar: Option<u64>, restart: bool) -> bool {
        self.queue_handover_in(id, bar, restart, 0)
    }

    /// The same for a song of sections: it lands in the section playing on
    /// its bar line, or in `section` (the one being worked on) if it lands
    /// at once, while the transport is stopped.
    pub fn queue_handover_in(
        &self,
        id: HandoverId,
        bar: Option<u64>,
        restart: bool,
        section: usize,
    ) -> bool {
        let Some(slot) = self.filling(id) else {
            return false;
        };
        let bar = bar.map_or(NEXT_BAR, |bar| i64::try_from(bar).unwrap_or(i64::MAX));
        slot.bar.store(bar, ORDER);
        slot.restart.store(restart, ORDER);
        slot.section.store(section.min(SECTIONS - 1) as u8, ORDER);
        slot.advance(id.generation(), Stage::Filling, Stage::Queued)
    }

    /// How far a handover has got.
    pub fn handover(&self, id: HandoverId) -> HandoverState {
        let Some(slot) = self.handovers.get(id.slot()) else {
            return HandoverState::Gone;
        };
        let current = slot.load();
        if generation(current) != id.generation() {
            return HandoverState::Gone;
        }
        match stage(current) {
            Stage::Filling => HandoverState::Filling,
            Stage::Queued | Stage::Adopted => HandoverState::Waiting,
            Stage::Read => HandoverState::Landing,
            Stage::Landed => {
                let count = slot.landed_count.load(ORDER);
                HandoverState::Landed {
                    count: (count != NOT_ON_A_BAR).then_some(count),
                    frame: slot.landed_frame.load(ORDER),
                    section: usize::from(slot.section.load(ORDER)),
                }
            }
            Stage::Empty | Stage::Cancelled => HandoverState::Gone,
        }
    }

    /// After a handover has landed: from now on edits go to what it brought,
    /// which is what plays, and its tracks and parameters may be handed over
    /// again. False if it has not landed.
    pub fn finish_handover(&self, id: HandoverId) -> bool {
        let Some(slot) = self.handovers.get(id.slot()) else {
            return false;
        };
        if !slot.is(id.generation(), Stage::Landed) {
            return false;
        }
        let tracks = slot.tracks.load(ORDER);
        let globals = slot.globals.load(ORDER);
        for track in bits(tracks, TRACKS) {
            // What it brought becomes the section's own pattern; the engine
            // plays the spare until it is all there.
            let section = usize::from(self.spare_section[track].load(Ordering::Acquire));
            if section < SECTIONS {
                let spare = &self.spare_notes[track];
                for (own, brought) in self.notes[section][track].iter().zip(spare) {
                    for (own, brought) in own.iter().zip(brought) {
                        own.store(brought.load(ORDER), ORDER);
                    }
                }
                let length = self.spare_lengths[track].load(ORDER);
                self.lengths[section][track].store(length, ORDER);
                self.spare_section[track].store(NO_SECTION, Ordering::Release);
            }
            self.write[track].store(1 - self.write[track].load(ORDER), ORDER);
        }
        for param in bits(globals, HANDED_GLOBALS) {
            let write = &self.global_write[param];
            write.store(1 - write.load(ORDER), ORDER);
        }
        self.free(tracks, globals);
        slot.advance(id.generation(), Stage::Landed, Stage::Empty)
    }

    /// Calls off a handover that is being written or waiting for its bar
    /// line. True if it will not land; false if it is landing or has landed
    /// (or is gone).
    pub fn cancel_handover(&self, id: HandoverId) -> bool {
        let Some(slot) = self.handovers.get(id.slot()) else {
            return false;
        };
        let current = slot.load();
        if generation(current) != id.generation()
            || !matches!(
                stage(current),
                Stage::Filling | Stage::Queued | Stage::Adopted
            )
        {
            return false;
        }
        // Read these first: the slot can be taken again as soon as it is
        // free.
        let tracks = slot.tracks.load(ORDER);
        let globals = slot.globals.load(ORDER);
        if !slot.advance_from(current, word(id.generation(), Stage::Empty)) {
            return false;
        }
        self.free(tracks, globals);
        true
    }

    fn free(&self, tracks: u64, globals: u64) {
        self.busy_tracks.fetch_and(!tracks, Ordering::AcqRel);
        self.busy_globals.fetch_and(!globals, Ordering::AcqRel);
    }

    // The engine's side of a handover.

    pub(crate) fn handover_slot(&self, slot: usize) -> &Slot {
        &self.handovers[slot]
    }

    /// Takes on a queued handover: its generation, the bar it asks for and
    /// whether it restarts the song.
    pub(crate) fn adopt_handover(&self, slot: usize) -> Option<(u64, Option<u64>)> {
        let handover = &self.handovers[slot];
        let current = handover.load();
        if stage(current) != Stage::Queued {
            return None;
        }
        let taken = generation(current);
        let bar = handover.bar.load(ORDER);
        handover
            .advance(taken, Stage::Queued, Stage::Adopted)
            .then(|| (taken, u64::try_from(bar).ok()))
    }

    /// The engine reads the bar line's step: the handover's notes and
    /// lengths play from now on, in `section` (`None`: the one it was asked
    /// for, as it lands at once). False if it was called off.
    pub(crate) fn land_notes(&self, slot: usize, taken: u64, section: Option<usize>) -> bool {
        let handover = &self.handovers[slot];
        if !handover.advance(taken, Stage::Adopted, Stage::Read) {
            return false;
        }
        let section = match section {
            Some(section) => {
                let section = section.min(SECTIONS - 1) as u8;
                handover.section.store(section, ORDER);
                section
            }
            None => handover.section.load(ORDER),
        };
        for track in bits(handover.tracks.load(ORDER), TRACKS) {
            self.spare_section[track].store(section, Ordering::Release);
        }
        true
    }

    /// The bar line itself: the handover's parameters, and the song's, play
    /// from now on. If it was called off while it was landing, its notes are
    /// taken back instead; false then.
    pub(crate) fn land_sound(&self, slot: usize, taken: u64, count: u64, frame: u64) -> bool {
        let handover = &self.handovers[slot];
        handover.landed_count.store(count, ORDER);
        handover.landed_frame.store(frame, ORDER);
        let tracks = handover.tracks.load(ORDER);
        let globals = handover.globals.load(ORDER);
        if handover.is(taken, Stage::Read) {
            for track in bits(tracks, TRACKS) {
                self.play_params[track].store(1 - self.write[track].load(ORDER), ORDER);
            }
            for param in bits(globals, HANDED_GLOBALS) {
                let spare = 1 - self.global_write[param].load(ORDER);
                self.global_play[param].store(spare, ORDER);
            }
            if handover.advance(taken, Stage::Read, Stage::Landed) {
                return true;
            }
        }
        // Called off: back to what played before it.
        for track in bits(tracks, TRACKS) {
            self.spare_section[track].store(NO_SECTION, Ordering::Release);
            self.play_params[track].store(self.write[track].load(ORDER), ORDER);
        }
        for param in bits(globals, HANDED_GLOBALS) {
            self.global_play[param].store(self.global_write[param].load(ORDER), ORDER);
        }
        if handover.advance(taken, Stage::Cancelled, Stage::Empty) {
            self.free(tracks, globals);
        }
        false
    }

    /// The tracks and song parameters a handover brings.
    pub(crate) fn handover_tracks(&self, slot: usize) -> u64 {
        self.handovers[slot].tracks.load(ORDER)
    }

    pub(crate) fn handover_globals(&self, slot: usize) -> u64 {
        self.handovers[slot].globals.load(ORDER)
    }

    pub(crate) fn handover_restarts(&self, slot: usize) -> bool {
        self.handovers[slot].restart.load(ORDER)
    }

    /// A new engine on these controls takes over from one that was dropped
    /// half way through a handover: one it had taken on waits to be taken
    /// on again, and one whose notes were in is finished at once.
    pub(crate) fn recover_handovers(&self, frame: u64) {
        for (index, slot) in self.handovers.iter().enumerate() {
            let current = slot.load();
            let taken = generation(current);
            match stage(current) {
                Stage::Adopted => {
                    slot.advance(taken, Stage::Adopted, Stage::Queued);
                }
                Stage::Read | Stage::Cancelled => {
                    self.land_sound(index, taken, NOT_ON_A_BAR, frame);
                }
                _ => {}
            }
        }
    }

    // --- following another engine's clock ---

    /// Plays to `leader`'s clock from now on: at its tempo, on its steps
    /// and bar lines, starting and stopping with it, to the sample and
    /// without drifting. This engine keeps its own notes and sounds (and
    /// swing); only its tempo and transport come from the leader, and it
    /// plays only while its own transport is started too. Its song step is
    /// the leader's count of steps since the leader's song last started
    /// from its top, modulo its own song length.
    ///
    /// The two engines must be rendered at the same sample rate, block by
    /// block, for the same host (both mixed by the same audio server, say).
    /// When this is called, the two must have rendered all the blocks they
    /// are going to render so far: with Godot, call it with the audio server
    /// locked, and again whenever either one's player has missed blocks
    /// (been stopped or paused). False if `leader` is this engine or follows
    /// this one, or there are no clocks to be had.
    pub fn follow(&self, leader: &Controls) -> bool {
        if std::ptr::eq(self, leader) {
            return false;
        }
        let Some(clock) = leader.own_clock() else {
            return false;
        };
        if self.clock.load(Ordering::Acquire) != 0
            && leader.leader.load(Ordering::Acquire) == self.clock.load(Ordering::Acquire)
        {
            return false;
        }
        let offset = leader.frames_rendered() as i64 - self.frames_rendered() as i64;
        self.lead_offset.store(offset, Ordering::Release);
        self.leader.store(clock.pack(), Ordering::Release);
        true
    }

    /// Plays on its own clock again, from where it is, at its own tempo.
    pub fn play_alone(&self) {
        self.leader.store(0, Ordering::Release);
    }

    /// Whether it has been told to follow another engine's clock. (Whether
    /// it does right now is in the snapshot: not if that engine is gone.)
    pub fn is_following(&self) -> bool {
        self.leader.load(Ordering::Acquire) != 0
    }

    /// The clock this engine publishes, claimed the first time it is asked
    /// for.
    fn own_clock(&self) -> Option<ClockRef> {
        if let Some(clock) = ClockRef::unpack(self.clock.load(Ordering::Acquire)) {
            return Some(clock);
        }
        let clock = ClockRef::claim()?;
        // What the clock says until the engine publishes: stopped, if no
        // engine has played these controls yet or they are stopped, which is
        // as good as true; otherwise nothing yet, and a follower waits a
        // block for the engine to say where it is. Written before the engine
        // can see the clock, so that only one thread ever writes it.
        let frames = self.frames_rendered();
        let known = frames == 0 || !self.is_playing();
        clock.publish(&Record {
            frames: if known { frames } else { UNKNOWN },
            playing: false,
            starts: self.starts(),
            run: 0,
            position: 0,
            rate: 1.0,
            anchor: 0.0,
            anchor_count: 0,
            per_step: 1.0,
            tempo: self.global(GlobalParam::Tempo),
            top: 0,
            song_top: 0,
            change: None,
            restart: None,
        });
        clock.ask(self.starts(), self.is_playing());
        match self
            .clock
            .compare_exchange(0, clock.pack(), Ordering::AcqRel, Ordering::Acquire)
        {
            Ok(_) => Some(clock),
            Err(theirs) => {
                clock.release();
                ClockRef::unpack(theirs)
            }
        }
    }

    pub(crate) fn published_clock(&self) -> Option<ClockRef> {
        ClockRef::unpack(self.clock.load(Ordering::Acquire))
    }

    /// The clock the engine follows, and how many frames its leader is
    /// ahead of it.
    pub(crate) fn leader(&self) -> Option<(ClockRef, i64)> {
        let clock = ClockRef::unpack(self.leader.load(Ordering::Acquire))?;
        Some((clock, self.lead_offset.load(Ordering::Acquire)))
    }

    /// The engine found its leader gone.
    pub(crate) fn lost_leader(&self, clock: ClockRef) {
        let _ = self
            .leader
            .compare_exchange(clock.pack(), 0, Ordering::AcqRel, Ordering::Acquire);
    }

    /// Total stereo frames rendered on these controls, by every engine that
    /// has played them.
    pub fn frames_rendered(&self) -> u64 {
        self.frames_rendered.load(ORDER)
    }

    // --- what the engine reports ---

    /// Reads what the engine is doing. Taking a snapshot also takes the held
    /// peaks (`levels` and `peak`): the next one starts counting afresh. So
    /// one reader should own this; a second one would steal the first one's
    /// hits.
    pub fn snapshot(&self) -> Snapshot {
        let step = self.step.load(ORDER);
        let step = (step != NO_STEP).then_some(step as usize);
        let count = self.count.load(ORDER);
        let free = self.free.load(ORDER);
        Snapshot {
            playing: self.is_playing(),
            step,
            bar: step.unwrap_or(0) / STEPS_PER_BAR,
            count: step.and((count != u64::MAX).then_some(count)),
            free: step.and((free != u64::MAX).then_some(free)),
            following: self.following.load(ORDER),
            entry: usize::try_from(self.entry.load(ORDER)).ok(),
            section: usize::try_from(self.section.load(ORDER)).ok(),
            section_step: usize::try_from(self.section_step.load(ORDER)).ok(),
            place: Some(self.place.load(ORDER)).filter(|place| *place != u64::MAX),
            ended: self.ended.load(ORDER),
            beat_phase: self.beat_phase.get(),
            levels: std::array::from_fn(|track| self.levels[track].take()),
            notes: std::array::from_fn(|track| {
                u8::try_from(self.last_notes[track].load(ORDER)).ok()
            }),
            voices: std::array::from_fn(|track| self.voices[track].load(ORDER)),
            cutoff: self.cutoff.get(),
            fx: self.fx.get(),
            fill: self.fill.load(ORDER),
            side: usize::from(self.side.load(ORDER)),
            peak: self.peak.take(),
            frames_rendered: self.frames_rendered.load(ORDER),
            block_frames: self.block_frames.load(ORDER),
            deck: self.deck(),
            waves: std::array::from_fn(|track| {
                u8::try_from(self.wave_tables[track].load(ORDER))
                    .ok()
                    .map(|table| (table, self.wave_positions[track].get()))
            }),
            wave_voices: std::array::from_fn(|track| {
                std::array::from_fn(|voice| self.wave_voices[track][voice].get())
            }),
            motion: std::array::from_fn(|track| {
                std::array::from_fn(|value| self.motion[track][value].get())
            }),
        }
    }

    /// What the whole-song effects are doing, in the order of
    /// [`crate::DECK_VALUES`]. Unlike the levels this takes nothing away:
    /// anyone may read it.
    pub fn deck(&self) -> [f32; DECK_VALUE_COUNT] {
        std::array::from_fn(|index| self.deck[index].get())
    }

    /// Called by the engine once per rendered block.
    pub(crate) fn report_deck(&self, values: &[f32; DECK_VALUE_COUNT]) {
        for (slot, value) in self.deck.iter().zip(values) {
            slot.set(*value);
        }
    }

    /// Called by the engine once per rendered block.
    pub(crate) fn publish(&self, state: &Published) {
        self.step
            .store(state.step.map_or(NO_STEP, |step| step as i32), ORDER);
        self.count.store(state.count.unwrap_or(u64::MAX), ORDER);
        self.free.store(state.free.unwrap_or(u64::MAX), ORDER);
        self.following.store(state.following, ORDER);
        let index = |value: Option<usize>| value.map_or(NO_STEP, |value| value as i32);
        self.entry.store(index(state.entry), ORDER);
        self.section.store(index(state.section), ORDER);
        self.section_step.store(index(state.section_step), ORDER);
        self.place.store(state.place.unwrap_or(u64::MAX), ORDER);
        self.ended.store(state.ended, ORDER);
        self.beat_phase.set(state.beat_phase);
        for track in 0..TRACKS {
            self.levels[track].write(state.levels[track]);
            self.last_notes[track].store(state.notes[track], ORDER);
            self.voices[track].store(state.voices[track], ORDER);
            let (table, position) = state.waves[track]
                .map_or((NO_NOTE, 0.0), |(table, position)| {
                    (i8::try_from(table).unwrap_or(0), position)
                });
            self.wave_positions[track].set(position);
            self.wave_tables[track].store(table, ORDER);
            for (slot, position) in self.wave_voices[track].iter().zip(state.wave_voices[track]) {
                slot.set(position);
            }
            for (slot, value) in self.motion[track].iter().zip(state.motion[track]) {
                slot.set(value);
            }
        }
        self.cutoff.set(state.cutoff);
        self.fx.set(state.fx);
        self.fill.store(state.fill, ORDER);
        self.side.store(state.side as u8, ORDER);
        self.peak.write(state.peak);
        self.frames_rendered.fetch_add(state.frames, ORDER);
        self.block_frames
            .store(u32::try_from(state.frames).unwrap_or(u32::MAX), ORDER);
    }
}

fn empty_notes() -> SectionNotes {
    std::array::from_fn(|_| {
        std::array::from_fn(|_| std::array::from_fn(|_| AtomicU64::new(EMPTY_SLOT)))
    })
}

fn track_spec(track: usize, param: usize) -> Option<&'static crate::params::ParamSpec> {
    TRACK_TABLE.get(track)?.kind.specs().get(param)
}

/// Writes up to [`NOTES_PER_STEP`] notes into the slots of one step; the
/// slots left over are emptied.
fn store_slots(slots: &[AtomicU64; NOTES_PER_STEP], notes: &[Note]) {
    for (index, slot) in slots.iter().enumerate() {
        slot.store(
            notes.get(index).map_or(EMPTY_SLOT, |note| note.pack()),
            ORDER,
        );
    }
}

/// The notes in the slots of one step, if there is such a step.
fn load_slots(slots: Option<&[AtomicU64; NOTES_PER_STEP]>) -> [Option<Note>; NOTES_PER_STEP] {
    std::array::from_fn(|index| slots.and_then(|slots| Note::unpack(slots[index].load(ORDER))))
}

/// The index of a track's parameter by name.
pub fn track_param_index(track: usize, name: &str) -> Option<usize> {
    TRACK_TABLE.get(track)?.kind.param_index(name)
}

pub(crate) struct Published {
    pub step: Option<usize>,
    pub count: Option<u64>,
    pub free: Option<u64>,
    pub entry: Option<usize>,
    pub section: Option<usize>,
    pub section_step: Option<usize>,
    pub place: Option<u64>,
    pub ended: bool,
    pub following: bool,
    pub beat_phase: f32,
    pub levels: [f32; TRACKS],
    /// MIDI note, or -1 for none yet.
    pub notes: [i8; TRACKS],
    pub voices: [u8; TRACKS],
    pub cutoff: f32,
    pub fx: f32,
    pub fill: bool,
    pub side: usize,
    pub peak: f32,
    pub frames: u64,
    /// Which wavetable each track plays and where in it, if any, and where
    /// each voice reads (-1 for none).
    pub waves: [Option<(u8, f32)>; TRACKS],
    pub wave_voices: [[f32; VOICES]; TRACKS],
    /// What moves each synth track's newest voice (`MOTION_VALUES`).
    pub motion: [[f32; MOTION_COUNT]; TRACKS],
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn notes_survive_packing() {
        for note in [
            Note::new(0, 1, 1),
            Note::new(127, 127, 64),
            Note::new(60, 90, 14),
        ] {
            assert_eq!(Note::unpack(note.pack()), Some(note));
        }
        let rare = Note::new(60, 90, 14).with_chance(35);
        assert_eq!(Note::unpack(rare.pack()), Some(rare));
        assert_eq!(
            rare.pack() >> 32,
            0,
            "a plain note leaves the upper half clear"
        );
        for (nudge, repeat) in [(-50, 1), (50, 8), (-1, 2), (17, 3), (0, 4)] {
            let fancy = rare.with_nudge(nudge).with_repeat(repeat);
            assert_eq!((fancy.nudge, fancy.repeat), (nudge, repeat));
            assert_eq!(Note::unpack(fancy.pack()), Some(fancy));
            assert_eq!(fancy.pack() >> 48, 0, "the spare bits stay clear");
            assert_eq!(fancy.pack() as u32, rare.pack() as u32);
        }
        assert_eq!(rare.with_nudge(-128).nudge, -MAX_NUDGE);
        assert_eq!(rare.with_nudge(127).nudge, MAX_NUDGE);
        assert_eq!(rare.with_repeat(0).repeat, 1);
        assert_eq!(rare.with_repeat(200).repeat, MAX_REPEAT);
        assert_eq!(Note::new(60, 90, 1).chance, 100);
        assert_eq!(Note::new(60, 90, 1).with_chance(0).chance, 1);
        assert_eq!(Note::new(60, 90, 1).with_chance(200).chance, 100);
        assert_eq!(Note::unpack(EMPTY_SLOT), None);
        assert_eq!(Note::new(200, 0, 0), Note::new(127, 1, 1));
        assert_eq!(Note::new(60, 255, 255), Note::new(60, 127, MAX_STEPS as u8));
        // Eight bars of length still fit their byte, and come back whole.
        let long = Note::new(60, 90, 128);
        assert_eq!(long.length, 128);
        assert_eq!(Note::unpack(long.pack()), Some(long));
    }

    #[test]
    fn live_events_survive_packing() {
        let events = [
            LiveEvent::NoteOn {
                track: TRACKS - 1,
                pitch: 127,
                velocity: 127,
            },
            LiveEvent::NoteOff { track: 0, pitch: 0 },
            LiveEvent::Timed {
                track: 3,
                pitch: 40,
                velocity: 1,
                steps: 255,
            },
            LiveEvent::AllOff,
            LiveEvent::RollOn {
                track: TRACKS - 1,
                pitch: 60,
                velocity: 99,
            },
            LiveEvent::RollOff { track: TRACKS - 1 },
        ];
        for event in events {
            assert_ne!(event.pack(), 0);
            assert_eq!(LiveEvent::unpack(event.pack()), event);
        }
    }

    #[test]
    fn live_queue_keeps_order_and_refuses_when_full() {
        let controls = Controls::new();
        assert_eq!(controls.pop_live(), None);
        // Go round the ring more than once.
        for round in 0..3 {
            for pitch in 0..LIVE_QUEUE as u8 {
                assert!(controls.note_on(1, pitch, 100), "round {round}");
            }
            assert!(!controls.note_on(1, 0, 100), "a full queue drops the event");
            for pitch in 0..LIVE_QUEUE as u8 {
                assert_eq!(
                    controls.pop_live(),
                    Some(LiveEvent::NoteOn {
                        track: 1,
                        pitch,
                        velocity: 100
                    })
                );
            }
            assert_eq!(controls.pop_live(), None);
        }
        assert!(!controls.note_on(TRACKS, 60, 100), "no such track");
    }

    #[test]
    fn live_queue_loses_nothing_with_several_producers() {
        use std::sync::Arc;
        const PRODUCERS: u8 = 4;
        const EACH: u8 = 100;
        let controls = Arc::new(Controls::new());
        let producers: Vec<_> = (0..PRODUCERS)
            .map(|producer| {
                let controls = Arc::clone(&controls);
                std::thread::spawn(move || {
                    for pitch in 0..EACH {
                        while !controls.note_on(usize::from(producer), pitch, 100) {
                            std::thread::yield_now();
                        }
                    }
                })
            })
            .collect();

        // Each producer's events must come out in the order it pushed them.
        let mut next = [0_u8; PRODUCERS as usize];
        let mut seen = 0;
        while seen < usize::from(PRODUCERS) * usize::from(EACH) {
            match controls.pop_live() {
                Some(LiveEvent::NoteOn { track, pitch, .. }) => {
                    assert_eq!(pitch, next[track], "producer {track} out of order");
                    next[track] += 1;
                    seen += 1;
                }
                Some(other) => panic!("unexpected {other:?}"),
                None => std::thread::yield_now(),
            }
        }
        for producer in producers {
            producer.join().unwrap();
        }
        assert_eq!(controls.pop_live(), None);
    }

    #[test]
    fn a_held_peak_is_reported_once_and_never_flickers_to_zero() {
        let peak = HeldPeak::new();
        assert_eq!(peak.take(), 0.0);
        // A hit in an early block, then quieter blocks before anyone reads.
        for value in [0.1, 0.9, 0.4, 0.2] {
            peak.write(value);
        }
        assert_eq!(peak.take(), 0.9, "the loudest since the last read");
        assert_eq!(peak.take(), 0.2, "then the last block, not the old hit");
        assert_eq!(peak.take(), 0.2, "and the same until a new block comes");
        peak.write(0.0);
        assert_eq!(peak.take(), 0.0);
        peak.write(-1.0);
        assert_eq!(peak.take(), 0.0, "a level is never negative");
    }

    #[test]
    fn reset_puts_everything_back() {
        let fresh = Controls::new();
        let controls = Controls::new();
        for param in GlobalParam::ALL {
            controls.set_global(*param, param.spec().max);
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for param in 0..info.kind.specs().len() {
                controls.set_track_param(track, param, info.kind.specs()[param].min);
            }
            controls.set_step_notes(track, 9, &[Note::new(60, 100, 2)]);
        }
        controls.set_playing(true);
        controls.reset();
        for param in GlobalParam::ALL {
            // The stage mixer's strips are the mixer's: a new song leaves them.
            if param.spec().group == "strip" {
                assert_eq!(controls.global(*param), param.spec().max);
            } else {
                assert_eq!(controls.global(*param), fresh.global(*param));
            }
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for param in 0..info.kind.specs().len() {
                assert_eq!(
                    controls.track_param(track, param),
                    fresh.track_param(track, param)
                );
            }
            assert!(controls.step_notes(track, 9).iter().all(Option::is_none));
        }
        assert!(controls.is_playing(), "the transport is left alone");
        assert_eq!(controls.pop_live(), Some(LiveEvent::AllOff));
    }

    #[test]
    fn steps_hold_up_to_six_notes() {
        let controls = Controls::new();
        let chord: Vec<Note> = (0..8).map(|index| Note::new(60 + index, 100, 4)).collect();
        controls.set_step_notes(4, 63, &chord);
        let stored = controls.step_notes(4, 63);
        assert_eq!(
            stored.map(|note| note.map(|note| note.pitch)),
            [Some(60), Some(61), Some(62), Some(63), Some(64), Some(65)]
        );
        controls.set_step_notes(4, 63, &chord[..1]);
        assert_eq!(controls.step_notes(4, 63).iter().flatten().count(), 1);
        controls.set_step_notes(4, 0, &chord);
        controls.clear_track(4);
        assert!(controls.step_notes(4, 0).iter().all(Option::is_none));
        assert!(controls.step_notes(4, 63).iter().all(Option::is_none));
        // Out of range is ignored, not a panic.
        controls.set_step_notes(TRACKS, 0, &chord);
        controls.set_step_notes(0, MAX_STEPS, &chord);
        assert!(controls.step_notes(TRACKS, 0).iter().all(Option::is_none));
    }
}
