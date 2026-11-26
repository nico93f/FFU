//! The thread-safe half of the engine: everything another thread may set or read.
//!
//! Three things live here, all made of atomics:
//!
//! - parameters, one value per entry of the tables in [`crate::params`];
//! - the pattern, a fixed grid of note slots (track × step × slot), so an
//!   edit is a handful of stores and the engine reads whatever is there when
//!   a step starts;
//! - a small queue of live events (a key going down or up), which unlike the
//!   pattern have to arrive in order.

use std::sync::atomic::{
    AtomicBool, AtomicI8, AtomicI32, AtomicU8, AtomicU32, AtomicU64, Ordering,
};

use crate::deck::{DECK_AT_REST, DECK_VALUE_COUNT};
use crate::params::{GlobalParam, MAX_TRACK_PARAMS, TRACK_TABLE, TRACKS, track_default};

/// The longest pattern, in steps. A step is a sixteenth note.
pub const MAX_STEPS: usize = 64;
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
    /// MIDI note number, 0 to 127 (69 is A 440 Hz). Drum tracks ignore it.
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

impl LiveEvent {
    /// Never zero, so zero can mean "nothing written here yet".
    const VALID: u32 = 1 << 31;

    fn pack(self) -> u32 {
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
        Self::VALID
            | kind << 28
            | (track as u32 & 0xF) << 24
            | u32::from(pitch) << 16
            | u32::from(velocity) << 8
            | u32::from(steps)
    }

    fn unpack(packed: u32) -> LiveEvent {
        let track = (packed >> 24 & 0xF) as usize;
        let pitch = (packed >> 16 & 0xFF) as u8;
        let velocity = (packed >> 8 & 0xFF) as u8;
        let steps = (packed & 0xFF) as u8;
        match packed >> 28 & 0x7 {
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
    /// The step of the pattern currently sounding, or `None` while stopped.
    pub step: Option<usize>,
    /// The bar that step is in, counted from 0.
    pub bar: usize,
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
    globals: [AtomicF32; GlobalParam::COUNT],
    track_params: [[AtomicF32; MAX_TRACK_PARAMS]; TRACKS],
    notes: [[[AtomicU64; NOTES_PER_STEP]; MAX_STEPS]; TRACKS],
    seed: AtomicU32,

    // The live queue. Any thread may push; only the engine pops.
    live: [AtomicU32; LIVE_QUEUE],
    live_head: AtomicU32,
    live_tail: AtomicU32,

    // Written by the engine, read by everyone else.
    step: AtomicI32,
    beat_phase: AtomicF32,
    levels: [HeldPeak; TRACKS],
    last_notes: [AtomicI8; TRACKS],
    voices: [AtomicU8; TRACKS],
    cutoff: AtomicF32,
    fx: AtomicF32,
    fill: AtomicBool,
    peak: HeldPeak,
    frames_rendered: AtomicU64,
    block_frames: AtomicU32,
    deck: [AtomicF32; DECK_VALUE_COUNT],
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
            globals: std::array::from_fn(|param| AtomicF32::new(GlobalParam::SPECS[param].default)),
            track_params: std::array::from_fn(|track| {
                let count = TRACK_TABLE[track].kind.specs().len();
                std::array::from_fn(|param| {
                    AtomicF32::new(if param < count {
                        track_default(track, param)
                    } else {
                        0.0
                    })
                })
            }),
            notes: std::array::from_fn(|_| {
                std::array::from_fn(|_| std::array::from_fn(|_| AtomicU64::new(EMPTY_SLOT)))
            }),
            seed: AtomicU32::new(DEFAULT_SEED),
            live: std::array::from_fn(|_| AtomicU32::new(0)),
            live_head: AtomicU32::new(0),
            live_tail: AtomicU32::new(0),
            step: AtomicI32::new(NO_STEP),
            beat_phase: AtomicF32::new(0.0),
            levels: std::array::from_fn(|_| HeldPeak::new()),
            last_notes: std::array::from_fn(|_| AtomicI8::new(NO_NOTE)),
            voices: std::array::from_fn(|_| AtomicU8::new(0)),
            cutoff: AtomicF32::new(GlobalParam::Cutoff.spec().default),
            fx: AtomicF32::new(0.0),
            fill: AtomicBool::new(false),
            peak: HeldPeak::new(),
            frames_rendered: AtomicU64::new(0),
            block_frames: AtomicU32::new(0),
            deck: DECK_AT_REST.map(AtomicF32::new),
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
    }

    pub fn is_playing(&self) -> bool {
        self.playing.load(ORDER)
    }

    pub(crate) fn starts(&self) -> u32 {
        self.starts.load(ORDER)
    }

    // --- parameters ---

    /// Sets a parameter of the whole song. The value is clamped to the
    /// parameter's range; one that is not a number is ignored.
    pub fn set_global(&self, param: GlobalParam, value: f32) {
        if value.is_finite() {
            self.globals[param.index()].set(param.spec().clamp(value));
        }
    }

    pub fn global(&self, param: GlobalParam) -> f32 {
        self.globals[param.index()].get()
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
            self.track_params[track][param].set(spec.clamp(value));
        }
        true
    }

    pub fn track_param(&self, track: usize, param: usize) -> Option<f32> {
        track_spec(track, param).map(|_| self.track_params[track][param].get())
    }

    /// The same by name, as song files and the game address parameters.
    pub fn set_track_param_named(&self, track: usize, name: &str, value: f32) -> bool {
        track_param_index(track, name)
            .is_some_and(|param| self.set_track_param(track, param, value))
    }

    pub fn track_param_named(&self, track: usize, name: &str) -> Option<f32> {
        track_param_index(track, name).and_then(|param| self.track_param(track, param))
    }

    /// Puts back what a new `Controls` has: every parameter at its default
    /// and every pattern empty, and lets go of every sounding note. The
    /// transport and the seed are left alone. For loading a song onto a
    /// clean slate.
    pub fn reset(&self) {
        for param in GlobalParam::ALL {
            self.set_global(*param, param.spec().default);
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for param in 0..info.kind.specs().len() {
                self.set_track_param(track, param, track_default(track, param));
            }
            self.clear_track(track);
        }
        self.all_notes_off();
    }

    // --- the pattern ---

    /// Replaces every note that starts on `step` of a track. Up to
    /// [`NOTES_PER_STEP`] notes are kept; an empty slice clears the step.
    /// Drum tracks play the first note only, and only its velocity matters.
    /// Unknown tracks and steps are ignored.
    pub fn set_step_notes(&self, track: usize, step: usize, notes: &[Note]) {
        let Some(slots) = self.notes.get(track).and_then(|steps| steps.get(step)) else {
            return;
        };
        for (index, slot) in slots.iter().enumerate() {
            slot.store(
                notes.get(index).map_or(EMPTY_SLOT, |note| note.pack()),
                ORDER,
            );
        }
    }

    /// The notes that start on `step` of a track, in slot order.
    pub fn step_notes(&self, track: usize, step: usize) -> [Option<Note>; NOTES_PER_STEP] {
        let slots = self.notes.get(track).and_then(|steps| steps.get(step));
        std::array::from_fn(|index| slots.and_then(|slots| Note::unpack(slots[index].load(ORDER))))
    }

    /// Removes every note of a track.
    pub fn clear_track(&self, track: usize) {
        for step in 0..MAX_STEPS {
            self.set_step_notes(track, step, &[]);
        }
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

    // --- what the engine reports ---

    /// Reads what the engine is doing. Taking a snapshot also takes the held
    /// peaks (`levels` and `peak`): the next one starts counting afresh. So
    /// one reader should own this; a second one would steal the first one's
    /// hits.
    pub fn snapshot(&self) -> Snapshot {
        let step = self.step.load(ORDER);
        let step = (step != NO_STEP).then_some(step as usize);
        Snapshot {
            playing: self.is_playing(),
            step,
            bar: step.unwrap_or(0) / STEPS_PER_BAR,
            beat_phase: self.beat_phase.get(),
            levels: std::array::from_fn(|track| self.levels[track].take()),
            notes: std::array::from_fn(|track| {
                u8::try_from(self.last_notes[track].load(ORDER)).ok()
            }),
            voices: std::array::from_fn(|track| self.voices[track].load(ORDER)),
            cutoff: self.cutoff.get(),
            fx: self.fx.get(),
            fill: self.fill.load(ORDER),
            peak: self.peak.take(),
            frames_rendered: self.frames_rendered.load(ORDER),
            block_frames: self.block_frames.load(ORDER),
            deck: self.deck(),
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
        self.beat_phase.set(state.beat_phase);
        for track in 0..TRACKS {
            self.levels[track].write(state.levels[track]);
            self.last_notes[track].store(state.notes[track], ORDER);
            self.voices[track].store(state.voices[track], ORDER);
        }
        self.cutoff.set(state.cutoff);
        self.fx.set(state.fx);
        self.fill.store(state.fill, ORDER);
        self.peak.write(state.peak);
        self.frames_rendered.fetch_add(state.frames, ORDER);
        self.block_frames
            .store(u32::try_from(state.frames).unwrap_or(u32::MAX), ORDER);
    }
}

fn track_spec(track: usize, param: usize) -> Option<&'static crate::params::ParamSpec> {
    TRACK_TABLE.get(track)?.kind.specs().get(param)
}

/// The index of a track's parameter by name.
pub fn track_param_index(track: usize, name: &str) -> Option<usize> {
    TRACK_TABLE.get(track)?.kind.param_index(name)
}

pub(crate) struct Published {
    pub step: Option<usize>,
    pub beat_phase: f32,
    pub levels: [f32; TRACKS],
    /// MIDI note, or -1 for none yet.
    pub notes: [i8; TRACKS],
    pub voices: [u8; TRACKS],
    pub cutoff: f32,
    pub fx: f32,
    pub fill: bool,
    pub peak: f32,
    pub frames: u64,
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
        assert_eq!(Note::new(60, 255, 255), Note::new(60, 127, 64));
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
            assert_eq!(controls.global(*param), fresh.global(*param));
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
