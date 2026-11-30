//! The audio-thread half: a sample-counting sequencer driving the tracks,
//! then the mix and its effects.
//!
//! The sequencer keeps the song's place in steps, and a tempo map (an anchor
//! in samples plus the length of a step) that turns a place into a sample.
//! One step ahead of the music it reads what the pattern has for the coming
//! step and puts each note on its track's list with the exact place it is to
//! sound: the step, plus the swing, plus the track's own offset, plus the
//! note's nudge, and again for each of its repeats. The lists are emptied
//! sample by sample. Reading ahead is what lets a note be early.
//!
//! Each track loops a pattern of its own length: it plays the song's step
//! modulo that length, so a one-bar drum loop plays four times under a
//! four-bar chord progression. The song is as long as its longest track.
//! A loop that is not a whole number of bars (iteration 16, package D: a
//! clave of three sixteenths) runs free instead, from the song's top (or its
//! section's), so that it never lines up again with the bar where the
//! song's loop goes round (`loop_step`). While a track's lane is held
//! (`Controls::hold_lane`) the track reads its lane instead of its pattern,
//! the same way.
//!
//! A handover (see `Controls::begin_handover`) lands in two moments. Its
//! notes and lengths come in when the engine reads the bar line's step, a
//! step ahead like every step, so that notes of the new part that are early
//! are early. Its sound, every parameter, and the song's parameters it
//! brings, the tempo among them, come in on the sample of the bar line.
//!
//! An engine that follows another's clock takes the leader's tempo map and
//! transport from the record the leader publishes after every block,
//! translated by how many frames the leader is ahead, and reads its own
//! pattern on the leader's steps.
//!
//! A song of sections (see `arrangement.rs`) is played from the same step
//! count: the song's place is the count less the step its top is on, and
//! every step read is looked up in the arrangement (the entry, its section,
//! how far into it), so that a section starts exactly on its bar line. Its
//! changes over time and its mutes are worked out on the transport's own
//! samples, at every boundary and on a fixed tick while something sweeps,
//! and held over the controls' values (an overlay) until the section ends.

use std::sync::Arc;

use crate::arrangement::{Automation, Overlay, Place, Plan, TICK, Target};
use crate::clock::{Reading, Record, UNKNOWN};
use crate::controls::{
    Controls, LiveEvent, MAX_STEPS, NOTES_PER_STEP, Published, SONG_LENGTH, STEPS_PER_BAR,
    STEPS_PER_BEAT, drum_tune,
};
use crate::deck::Deck;
use crate::drums::{Clap, Cymbal, Hat, Kick, Pair, Snare};
use crate::fill::{self, FillHit};
use crate::filter::{Noise, Svf, SvfCoefs, flush, glide, pan_gains};
use crate::fx::{Delay, Stutter};
use crate::handover::{HANDOVERS, NOT_ON_A_BAR, Stage, bits};
use crate::params::{
    CYMBAL_B, GlobalParam, Kind, MAX_TRACK_PARAMS, MOTION_COUNT, RIGHT, ROLL_RATE_STEPS, SIDES, STRIPS,
    SynthParam, TRACK_TABLE, TRACKS, mix, set_of, side_of, strip, strip_of, strip_param,
    track_index,
};
use crate::reverb::Reverb;
use crate::riser::Riser;
use crate::speed::{self, Speed};
use crate::synth::{Ends, Synth, VOICES};
use crate::tape::{Tape, TapeAmounts};

/// How quickly a parameter glides to a new value, so a knob never zippers.
const SMOOTHING_SECONDS: f32 = 0.01;
/// How long a ducked track takes to come back up after a kick, and how
/// quickly it goes down: at once would click.
const DUCK_SECONDS: f32 = 0.11;
const DUCK_ATTACK_SECONDS: f32 = 0.003;
/// Longest stretch the echo and the stutter can hold.
const BUFFER_SECONDS: f32 = 4.0;
/// The right echo repeats less than the left.
const ECHO_RIGHT_FEEDBACK: f32 = 2.0 / 3.0;
const ECHO_LEVEL: f32 = 0.8;
/// The stutter starts on a loop this many steps long.
const STUTTER_STEPS: f64 = 2.0;
/// At full swing every second sixteenth is this much of a step late, which
/// puts it on the last triplet of the pair.
const FULL_SWING: f64 = 1.0 / 3.0;
/// How many things a track can have waiting to happen. A step of a synth
/// track is at most six notes and the step itself, and the last repeat of a
/// late note sounds a little over three steps after it was read, so this is
/// more than can pile up.
const WAITING: usize = 40;
/// How much of the time between two hits of a roll a synth holds its note.
const ROLL_GATE: f64 = 0.5;
/// How far, in samples of its leader's, an engine that follows may find
/// itself from where the leader says before it joins afresh rather than
/// simply taking the leader's word. While the leader's speed changes (a
/// slowdown), each block is a few samples out.
const JOIN_TOLERANCE: f64 = 256.0;
/// The stage mixer's filter on a strip (see `params::STRIPS`): it fades in
/// over the first stretch of its knob, so that turning it from nothing does
/// not click; its cutoff is worked out again every few samples while it
/// moves, on the engine's own clock; turned down it is a low-pass closing
/// from 20 kHz to 110 Hz, turned up a high-pass opening from 20 Hz to 6 kHz,
/// with a little resonance, as a DJ mixer's.
const STRIP_FILTER_FADE: f32 = 0.08;
const STRIP_FILTER_EVERY: u64 = 16;
const STRIP_LOW_TOP: f32 = 20_000.0;
const STRIP_LOW_BOTTOM: f32 = 110.0;
const STRIP_HIGH_BOTTOM: f32 = 20.0;
const STRIP_HIGH_TOP: f32 = 6_000.0;
const STRIP_RESONANCE: f32 = 0.35;
/// How many samples a side of the stage takes to fade in or out when the
/// side heard changes (iteration 7, package J): enough not to click on a
/// held note, short enough that the bar line's kick still hits.
const SIDE_FADE: f32 = 96.0;
/// A beat of silence (iteration 14, package C): the master's output fades
/// out over this many seconds as it starts, so as not to click, and comes
/// back in this many at its end, which leaves the drop's downbeat its edge.
const HUSH_SECONDS: f32 = 0.004;
const UNHUSH_SECONDS: f32 = 0.001;
/// How much of the riser goes into the song's room, for a tail.
const RISER_ROOM: f32 = 0.35;
/// A track coming back from a muted bar or beat while what it played
/// before rings on under this (its envelope) is back at full at once; over
/// it, it glides back, so as not to click.
const RINGS_ON: f32 = 0.05;

fn samples_per_step(sample_rate: f32, tempo: f32) -> f64 {
    f64::from(sample_rate) * 60.0 / f64::from(tempo) / STEPS_PER_BEAT as f64
}

/// Where a track whose loop is `length` steps is in it on a step: `step` is
/// the step of the song's loop (or its section's) and `free` how many steps
/// since the song's top (or its section's). A loop of whole bars goes round
/// with the song's loop, as it always has; one of steps (a clave of three
/// sixteenths, iteration 16's package D) runs free, so that it never lines
/// up with the bar again where the song's loop goes round.
fn loop_step(step: usize, free: u64, length: usize) -> usize {
    if length.is_multiple_of(STEPS_PER_BAR) {
        step % length
    } else {
        (free % length as u64) as usize
    }
}

/// How loud a drum hit of this velocity is, 0 to 1.
fn hit_gain(velocity: u8, vel_amp: f32) -> f32 {
    let touch = f32::from(velocity.clamp(1, 127)) / 127.0;
    1.0 - vel_amp + vel_amp * touch * touch
}

/// A strip of the stage's mixer as it is this sample: what its tracks are
/// multiplied by (the fader squared, and nothing while muted), and its
/// filter.
#[derive(Clone, Copy)]
struct StripNow {
    gain: f32,
    /// How much of the filtered sound is heard: 0 while the filter is not
    /// there at all, which leaves the tracks exactly as they are.
    wet: f32,
    low: bool,
    coefs: SvfCoefs,
    /// The knob `coefs` were worked out for (0 for none yet).
    set: f32,
}

impl StripNow {
    const REST: Self = Self {
        gain: 1.0,
        wet: 0.0,
        low: false,
        coefs: SvfCoefs::UNSET,
        set: 0.0,
    };

    /// Where the knob, `filter` (-1 to 1, not 0), puts the cutoff.
    fn coefs_for(filter: f32, sample_rate: f32) -> SvfCoefs {
        let turned = filter.abs().min(1.0);
        let cutoff = if filter < 0.0 {
            STRIP_LOW_TOP * (STRIP_LOW_BOTTOM / STRIP_LOW_TOP).powf(turned)
        } else {
            STRIP_HIGH_BOTTOM * (STRIP_HIGH_TOP / STRIP_HIGH_BOTTOM).powf(turned)
        };
        SvfCoefs::new(cutoff, STRIP_RESONANCE, sample_rate)
    }
}

/// What a track does when its turn comes.
#[derive(Clone, Copy)]
enum Action {
    /// The track's own clock reaches this step, counted from the transport's
    /// start: the notes that end here let go.
    StepStarts(u64),
    Hit {
        pitch: u8,
        velocity: u8,
        /// The step the note ends on, counted the same way.
        ends: u64,
        /// Semitones up or down from the track's own tuning (drums only).
        tune: i8,
    },
}

/// Something a track is going to do at an exact place in the song.
#[derive(Clone, Copy)]
struct Waiting {
    /// Where, in steps since the transport started.
    place: f64,
    /// How far apart its repeats are, in steps.
    spacing: f64,
    /// How many times it happens, and how many of those are done.
    times: u8,
    done: u8,
    action: Action,
}

impl Waiting {
    const NOTHING: Waiting = Waiting {
        place: 0.0,
        spacing: 0.0,
        times: 0,
        done: 0,
        action: Action::StepStarts(0),
    };

    fn once(place: f64, action: Action) -> Self {
        Waiting {
            place,
            spacing: 0.0,
            times: 1,
            done: 0,
            action,
        }
    }

    /// Where its next turn is.
    fn next(&self) -> f64 {
        self.place + f64::from(self.done) * self.spacing
    }
}

/// What one track has coming, in the order it was read from the pattern.
/// Things due on the same sample happen in that order.
struct Line {
    items: [Waiting; WAITING],
    len: usize,
}

impl Line {
    fn new() -> Self {
        Self {
            items: [Waiting::NOTHING; WAITING],
            len: 0,
        }
    }

    /// One more than fits is dropped. That cannot happen with what a
    /// pattern holds.
    fn push(&mut self, item: Waiting) {
        if self.len < WAITING {
            self.items[self.len] = item;
            self.len += 1;
        }
    }

    fn remove(&mut self, index: usize) {
        self.items.copy_within(index + 1..self.len, index);
        self.len -= 1;
    }

    fn earliest(&self) -> f64 {
        self.items[..self.len]
            .iter()
            .map(Waiting::next)
            .fold(f64::INFINITY, f64::min)
    }
}

/// A pad held with repeat on.
#[derive(Clone, Copy)]
struct Roll {
    on: bool,
    pitch: u8,
    velocity: u8,
    /// Steps between two hits, as it was when the roll was last lined up.
    spacing: f64,
    /// While the transport runs: which line of the song's grid is next.
    line: i64,
    /// While it is stopped: when the next hit is, on the engine's own clock.
    free_at: f64,
    /// It has yet to be lined up with the song.
    fresh: bool,
}

impl Roll {
    const OFF: Roll = Roll {
        on: false,
        pitch: 60,
        velocity: 100,
        spacing: 1.0,
        line: 0,
        free_at: 0.0,
        fresh: true,
    };
}

/// A step on its way to being the one that is reported as sounding.
#[derive(Clone, Copy)]
struct Report {
    /// Where it starts by the song's swing, in steps since the transport
    /// started.
    place: f64,
    count: u64,
    /// Its place in the pattern, and that of the step after it.
    step: usize,
    next_step: usize,
    /// How many steps it is from the song's top (in a song of sections,
    /// from its section's): where a loop that runs free is (`loop_step`).
    free: u64,
    fill: bool,
    /// In a song of sections: where it is in the song (`None` for a song of
    /// one loop), and whether the song has ended there.
    at: Option<Place>,
    end: bool,
}

/// A handover the engine has taken on and not landed yet.
#[derive(Clone, Copy)]
struct Landing {
    /// The generation its slot had, to tell it from a later use of the slot.
    generation: u64,
    /// The bar line it lands on, as a step counted from the transport's
    /// start.
    count: u64,
    /// Its notes are in: the bar line's step has been read from them.
    read: bool,
    /// It starts the song again from the top on its bar line.
    restart: bool,
}

/// Where the engine this one follows is, at the frame a block of this one
/// begins.
#[derive(Clone, Copy, PartialEq)]
struct LeaderNow {
    /// Which leader, packed, and how many frames it is ahead: a change in
    /// either is a new link.
    clock: u64,
    offset: i64,
    playing: bool,
    run: u32,
    /// In the leader's own samples, which it makes `rate` of per frame of
    /// output.
    position: f64,
    rate: f64,
    anchor: f64,
    anchor_count: u64,
    per_step: f64,
    tempo: f32,
    top: u64,
    song_top: u64,
    change: Option<(u64, f32)>,
    restart: Option<u64>,
}

impl LeaderNow {
    fn advanced(self, frames: u64) -> Self {
        let moved = if self.playing {
            frames as f64 * self.rate
        } else {
            0.0
        };
        Self {
            position: self.position + moved,
            ..self
        }
    }
}

/// What a track plays: a drum's two voices (one for each tune heard at
/// once, iteration 16's package D), or a synth. The big ones are boxed, so
/// that a track's channel stays small (the mix walks every channel every
/// sample).
enum Sound {
    Kick(Pair<Kick>),
    Snare(Box<Pair<Snare>>),
    Clap(Pair<Clap>),
    Hat(Pair<Hat>),
    Cymbal(Box<Pair<Cymbal>>),
    Synth(Box<Synth>),
}

/// One track: its sound, its parameters as last read, and its place in the mix.
struct Channel {
    sound: Sound,
    /// As the controls have them, and with what a section holds over them.
    base: [f32; MAX_TRACK_PARAMS],
    params: [f32; MAX_TRACK_PARAMS],
    // Gliding toward the parameters.
    level: f32,
    pan: [f32; 2],
    echo: f32,
    reverb: f32,
    /// Whether the LFO moves this track across the stereo field.
    pans_by_lfo: bool,
    pan_target: [f32; 2],
    /// What `level` glides to: the track's level, or nothing while muted.
    level_target: f32,
    /// The loudest it has been this block, for visuals.
    heard: f32,
    last_note: i8,
    /// The stage mixer's filter on this track (see `StripNow`), and whether
    /// it has memory to forget once its strip lets go of it.
    strip_filter: [Svf; 2],
    strip_used: bool,
    /// A track of the second set (the stage's) that has not played a note
    /// since the engine was made: it is silent, so it is not worked out at
    /// all. Most songs never play the second set, and so cost what they did
    /// before it was there, sample for sample the same. (The first set is
    /// always worked out: its sounds' slow motions, an LFO, a chorus, go on
    /// while they are silent, as they always have. Its second cymbal, which
    /// came later (iteration 16, package D) and has no motion of its own
    /// while silent, starts pristine too: a song that never plays it costs
    /// what it did before.)
    pristine: bool,
}

impl Channel {
    fn new(track: usize, sample_rate: f32, controls: &Controls, samples_per_step: f64) -> Self {
        let params = read_params(track, controls);
        let info = &TRACK_TABLE[track];
        let sound = match info.kind {
            Kind::Kick | Kind::Tom => Sound::Kick(Pair::new(Kick::new, sample_rate, info.seed)),
            Kind::Snare | Kind::Perc => {
                Sound::Snare(Box::new(Pair::new(Snare::new, sample_rate, info.seed)))
            }
            Kind::Clap => Sound::Clap(Pair::new(Clap::new, sample_rate, info.seed)),
            Kind::Hat | Kind::OpenHat => Sound::Hat(Pair::new(Hat::new, sample_rate, info.seed)),
            Kind::Cymbal => {
                Sound::Cymbal(Box::new(Pair::new(Cymbal::new, sample_rate, info.seed)))
            }
            Kind::Synth => Sound::Synth(Box::new(Synth::new(
                sample_rate,
                &params,
                samples_per_step,
                info.seed,
            ))),
        };
        let mut channel = Self {
            sound,
            base: params,
            params,
            level: 0.0,
            pan: pan_gains(params[mix::PAN]),
            echo: params[mix::ECHO],
            reverb: params[mix::REVERB],
            pans_by_lfo: false,
            pan_target: pan_gains(params[mix::PAN]),
            level_target: 0.0,
            heard: 0.0,
            last_note: -1,
            strip_filter: [Svf::default(); 2],
            strip_used: false,
            pristine: set_of(track) > 0 || track == CYMBAL_B,
        };
        channel.configure(samples_per_step);
        channel.level = channel.level_target;
        channel
    }

    /// Hands the parameters to the sound. Once per block.
    fn configure(&mut self, samples_per_step: f64) {
        let params = &self.params;
        self.pan_target = pan_gains(params[mix::PAN]);
        self.level_target = if self.muted() {
            0.0
        } else {
            params[mix::LEVEL]
        };
        self.pans_by_lfo = false;
        match &mut self.sound {
            Sound::Kick(kick) => kick.configure(params),
            Sound::Snare(snare) => snare.configure(params),
            Sound::Clap(clap) => clap.configure(params),
            Sound::Hat(hat) => hat.configure(params),
            Sound::Cymbal(cymbal) => cymbal.configure(params),
            Sound::Synth(synth) => {
                synth.configure(params, samples_per_step);
                self.pans_by_lfo = params[SynthParam::LfoPan.index()] > 0.0;
            }
        }
    }

    fn muted(&self) -> bool {
        self.params[mix::MUTE] >= 0.5
    }

    /// How loud what still rings of the track is, before its level: an
    /// envelope's, 0 to about 1.
    fn ringing(&self) -> f32 {
        match &self.sound {
            Sound::Kick(kick) => kick.level(),
            Sound::Snare(snare) => snare.level(),
            Sound::Clap(clap) => clap.level(),
            Sound::Hat(hat) => hat.level(),
            Sound::Cymbal(cymbal) => cymbal.level(),
            Sound::Synth(synth) => synth.level(),
        }
    }

    fn voices(&self) -> u8 {
        match &self.sound {
            Sound::Kick(kick) => kick.sounding(),
            Sound::Snare(snare) => snare.sounding(),
            Sound::Clap(clap) => clap.sounding(),
            Sound::Hat(hat) => hat.sounding(),
            Sound::Cymbal(cymbal) => cymbal.sounding(),
            Sound::Synth(synth) => synth.voices(),
        }
    }
}

/// The parameters a track plays with: from the half of the storage the
/// engine plays from.
fn read_params(track: usize, controls: &Controls) -> [f32; MAX_TRACK_PARAMS] {
    let count = TRACK_TABLE[track].kind.specs().len();
    std::array::from_fn(|param| {
        if param < count {
            controls.playing_param(track, param)
        } else {
            0.0
        }
    })
}

pub struct Engine {
    controls: Arc<Controls>,
    sample_rate: f32,
    channels: [Channel; TRACKS],
    /// For each track, the track it cuts off when it plays.
    chokes: [Option<usize>; TRACKS],
    echo: [Delay; 2],
    reverb: Reverb,
    tape: Tape,
    stutter: Stutter,
    filter: [Svf; 2],
    filter_coefs: SvfCoefs,
    /// The cutoff and resonance `filter_coefs` was worked out for.
    filter_set: (f32, f32),
    /// The stage mixer's strips, this sample.
    strips: [StripNow; STRIPS.len()],
    /// The side of the stage heard (`params::SIDES`), a change of it waiting
    /// for its bar line (the side, and the step it lands on), the sample
    /// that is, and what each side's tracks are multiplied by this sample:
    /// 1 for the side heard, 0 for the other, fading between the two.
    side: usize,
    side_landing: Option<(usize, u64)>,
    side_due: f64,
    side_gains: [f32; SIDES.len()],
    /// The whole-song effects held from the laptop, and how fast the whole
    /// song runs (see `deck.rs` and `speed.rs`).
    deck: Deck,
    speed: Speed,
    /// 1 right after a kick, falling back to 0.
    duck_peak: f32,
    duck_decay: f32,
    /// The same with the corner of its start rounded off: what is applied.
    duck: f32,
    duck_attack: f32,
    /// The sweep of noise into a drop, played by the `riser` parameter.
    riser: Riser,
    /// What the master's output is multiplied by: 1, and 0 on a beat of
    /// silence (`Overlay::silent`), where it goes over a few milliseconds
    /// and comes back from in one; how far it moves a sample each way.
    hush: f32,
    hush_to: f32,
    hush_down: f32,
    hush_up: f32,

    /// Global parameters as currently applied, gliding toward what
    /// `controls` holds.
    smoothed: [f32; GlobalParam::COUNT],
    smoothing: f32,
    /// What `controls` held for the song's parameters when this block began,
    /// or when a handover last landed, and what is worked out from it.
    targets: [f32; GlobalParam::COUNT],
    roll_spacing: f64,
    echo_samples: [usize; 2],
    stutter_samples: usize,
    hold: bool,

    /// Samples rendered since the engine was made.
    clock: u64,
    starts_seen: u32,
    was_playing: bool,
    /// Samples since the transport started.
    position: u64,
    /// The tempo map: step `anchor_count` (counted from the transport's
    /// start) begins at sample `anchor`, and every step from there on is
    /// `samples_per_step` long. Fractional: a step is rarely a whole number
    /// of samples. A place is turned into a sample from the anchor rather
    /// than added up step by step, so the rounding error of one step never
    /// piles up over a song. The anchor moves when the tempo changes.
    anchor: f64,
    anchor_count: u64,
    anchor_tempo: f32,
    samples_per_step: f64,
    /// The next step to read from the pattern, counted from the transport's
    /// start, and its place in the pattern. It is read when the step before
    /// it begins (by the even clock, without swing), at `read_at`.
    read_count: u64,
    read_step: usize,
    read_at: f64,
    /// Steps that have been read and are yet to start sounding.
    reports: [Option<Report>; 2],
    /// What each track has coming.
    lines: [Line; TRACKS],
    rolls: [Roll; TRACKS],
    /// The sample at which something above is next due, on the transport's
    /// clock, so that most samples cost one comparison.
    due: f64,
    /// The same for rolls held while the transport is stopped, on the
    /// engine's own clock.
    free_due: f64,
    /// The step that is sounding, and the one after it.
    current: Option<Report>,
    swing: f64,
    /// Each track's pattern length in steps, as it plays now, and the
    /// song's: the longest of them.
    lengths: [usize; TRACKS],
    length: usize,
    /// The step, counted from the transport's start, on which the song last
    /// started again from its top, and for an engine that follows, the one
    /// its leader will start again on next.
    top: u64,
    next_top: Option<u64>,
    /// How many times the transport has started from the top, or joined its
    /// leader: what tells an engine that follows this one to join afresh.
    run: u32,
    fill_held: bool,
    fill_length: usize,
    /// Whether the last step read was played as a fill.
    was_filling: bool,
    /// Decides whether a note with a chance below 100 plays.
    dice: Noise,
    /// Handovers taken on and not landed yet, by slot.
    landings: [Option<Landing>; HANDOVERS],
    /// While a bar line's step is read for a handover: the swing and offset
    /// the tracks it brings will have, and the song's swing if it brings one.
    incoming: [Option<(f32, f32)>; TRACKS],
    incoming_swing: Option<f64>,
    /// A tempo that comes in on a bar line whose step has been read: from a
    /// handover, or for an engine that follows, from its leader.
    tempo_change: Option<(u64, f32)>,
    /// The leader this engine follows, as it was at the start of this block.
    lead: Option<LeaderNow>,
    /// The arrangement of a song of sections as it plays, and the changes
    /// over time of the section playing, and what they hold the song at.
    plan: Plan,
    automation: Automation,
    overlay: Overlay,
    /// The song's targets as the controls have them, this block.
    bases: [f32; GlobalParam::COUNT],
    /// The step count the song's top is on: its place is the count less
    /// this (wrapping). And, from when the top has moved on a step that
    /// has been read until that step begins, where it was: (step, top).
    song_top: u64,
    old_top: Option<(u64, u64)>,
    /// The entry the last step read was in, and a jump taken from the
    /// controls that has not landed yet.
    last_entry: Option<usize>,
    jump: Option<(usize, bool)>,
    /// The arrangement's resets seen: a jump taken before one is dropped.
    resets_seen: u32,
    /// When the changes over time are worked out next: a sample of the
    /// transport's clock, and the step count it stands for. And whether
    /// the song's targets go straight to what is held there (the transport
    /// has just started), rather than gliding.
    automation_due: f64,
    automation_count: f64,
    snap: bool,
    /// `controls`' frame count and this engine's own clock when the block
    /// began, how many frames of output the block makes and how many the
    /// engine renders for them (fewer while D's effects slow it down), and
    /// how much output the last block made.
    block_frames: u64,
    block_clock: u64,
    block_heard: u64,
    block_made: u64,
    last_block: u64,
    /// For an engine that follows: how many of its leader's samples go by
    /// per frame of this one's, and the part of one carried over.
    rate: f64,
    carry: f64,
}

impl Engine {
    pub fn new(sample_rate: f32, controls: Arc<Controls>) -> Self {
        let smoothed =
            std::array::from_fn(|param| controls.playing_global(GlobalParam::ALL[param]));
        let buffer = (BUFFER_SECONDS * sample_rate) as usize;
        let per_step = samples_per_step(sample_rate, controls.playing_global(GlobalParam::Tempo));
        let channels =
            std::array::from_fn(|track| Channel::new(track, sample_rate, &controls, per_step));
        let starts_seen = controls.starts();
        let resets_seen = controls.sections().resets();
        controls.recover_handovers(controls.frames_rendered());
        let mut engine = Self {
            controls,
            sample_rate,
            channels,
            chokes: TRACK_TABLE.map(|track| track.chokes.and_then(track_index)),
            echo: [Delay::new(buffer), Delay::new(buffer)],
            reverb: Reverb::new(sample_rate),
            tape: Tape::new(sample_rate),
            stutter: Stutter::new(sample_rate, buffer),
            filter: [Svf::default(); 2],
            filter_coefs: SvfCoefs::default(),
            filter_set: (0.0, 0.0),
            strips: [StripNow::REST; STRIPS.len()],
            side: RIGHT,
            side_landing: None,
            side_due: f64::INFINITY,
            side_gains: [0.0, 1.0],
            deck: Deck::new(sample_rate),
            speed: Speed::new(sample_rate),
            duck_peak: 0.0,
            duck_decay: (-1.0 / (DUCK_SECONDS * sample_rate)).exp(),
            duck: 0.0,
            duck_attack: 1.0 - (-1.0 / (DUCK_ATTACK_SECONDS * sample_rate)).exp(),
            riser: Riser::new(sample_rate),
            hush: 1.0,
            hush_to: 1.0,
            hush_down: 1.0 / (HUSH_SECONDS * sample_rate),
            hush_up: 1.0 / (UNHUSH_SECONDS * sample_rate),
            smoothed,
            smoothing: 1.0 - (-1.0 / (SMOOTHING_SECONDS * sample_rate)).exp(),
            targets: smoothed,
            roll_spacing: 1.0,
            echo_samples: [0; 2],
            stutter_samples: 0,
            hold: false,
            clock: 0,
            starts_seen,
            was_playing: false,
            position: 0,
            anchor: 0.0,
            anchor_count: 0,
            anchor_tempo: 0.0,
            samples_per_step: per_step,
            read_count: 0,
            read_step: 0,
            read_at: 0.0,
            reports: [None; 2],
            lines: std::array::from_fn(|_| Line::new()),
            rolls: [Roll::OFF; TRACKS],
            due: f64::INFINITY,
            free_due: f64::INFINITY,
            current: None,
            swing: 0.0,
            lengths: [MAX_STEPS; TRACKS],
            length: MAX_STEPS,
            top: 0,
            next_top: None,
            run: 0,
            fill_held: false,
            fill_length: 1,
            was_filling: false,
            dice: Noise::new(1),
            landings: [None; HANDOVERS],
            incoming: [None; TRACKS],
            incoming_swing: None,
            tempo_change: None,
            lead: None,
            block_frames: 0,
            block_clock: 0,
            block_heard: 0,
            block_made: 0,
            last_block: 0,
            rate: 1.0,
            carry: 0.0,
            plan: Plan::new(),
            automation: Automation::new(),
            overlay: Overlay::EMPTY,
            bases: smoothed,
            song_top: 0,
            old_top: None,
            last_entry: None,
            jump: None,
            resets_seen,
            automation_due: f64::INFINITY,
            automation_count: 0.0,
            snap: false,
        };
        engine.read_lengths();
        engine.update_plan();
        engine
    }

    pub fn sample_rate(&self) -> f32 {
        self.sample_rate
    }

    /// Fills `out` with stereo frames. Safe to call from a real-time audio
    /// thread: no allocation, no locks, no system calls.
    ///
    /// Controls are sampled once per call, so a change made from another
    /// thread is heard from the next block on.
    pub fn render(&mut self, out: &mut [[f32; 2]]) {
        // Slowed down or stopped, the engine makes fewer frames than are
        // asked for and they are spread out over the output.
        let slow = self.controls.global(GlobalParam::Slow);
        let stop = self.controls.global(GlobalParam::Stop);
        if self.speed.configure(slow, stop, self.controls.tempo()) {
            self.render_block(out, out.len());
            self.speed.remember(out);
        } else {
            for chunk in out.chunks_mut(speed::CHUNK) {
                let made = self.speed.plan(chunk.len());
                let mut frames = std::mem::take(&mut self.speed.frames);
                self.render_block(&mut frames[..made], chunk.len());
                self.speed.frames = frames;
                self.speed.play(chunk);
            }
        }
        let report = self.deck.report(self.speed.report());
        self.controls.report_deck(&report);
    }

    /// Renders `out` at the song's own speed. `heard` is how many frames of
    /// output they make, which is what is reported as rendered.
    fn render_block(&mut self, out: &mut [[f32; 2]], heard: usize) {
        self.block_frames = self.controls.frames_rendered();
        self.block_clock = self.clock;
        self.block_heard = heard as u64;
        self.block_made = out.len() as u64;
        let lead = self.read_leader();
        let starts = self.controls.starts();
        let restarted = starts != self.starts_seen;
        self.starts_seen = starts;
        // An engine that follows plays while its leader does.
        let playing = self.controls.is_playing() && lead.is_none_or(|now| now.playing);
        let joining = playing && lead.is_some_and(|now| self.must_join(&now));
        let starting = playing && (restarted || !self.was_playing || joining);
        // A skip moves a transport that plays alone on, unheard, to where its
        // song would be by now (`Controls::skip`); one that follows is where
        // its leader is.
        let skip = self.controls.take_skip();
        let skipping = skip > 0 && playing && lead.is_none();
        if self.was_playing && (!playing || starting || skipping) {
            self.release_pattern();
        }
        // Handovers: take on the ones that are new. While the transport is
        // stopped, and when it starts or stops, they land at once.
        self.adopt_handovers();
        if !playing || starting {
            self.land_at_once();
        }
        self.lead = lead;
        self.read_globals();
        self.keep_the_plan(playing);
        self.plan_side(playing && !starting);
        if starting {
            match lead {
                Some(now) => self.join(&now),
                None => self.start_from_top(),
            }
            self.run = self.run.wrapping_add(1);
            // The same seed gives the same song every time it is started.
            // Scrambled so that nearby seeds differ, and never zero.
            self.dice = Noise::new(self.controls.seed().wrapping_mul(0x9E37_79B9) | 1);
        } else if playing && let Some(now) = lead {
            self.keep_up(&now);
        }
        if skipping {
            self.skip_ahead(skip);
        }
        if !playing {
            self.current = None;
            self.clear_overlay();
        }
        if playing != self.was_playing || restarted || starting || skipping {
            // A held roll finds its place again on the new clock.
            for roll in &mut self.rolls {
                roll.fresh = true;
            }
        }
        self.was_playing = playing;
        self.retime();
        if playing && !starting {
            self.automate_rewritten();
        }

        for channel in &mut self.channels {
            channel.heard = 0.0;
        }
        while let Some(event) = self.controls.pop_live() {
            self.play_live(event);
        }
        self.aim_rolls(playing, self.roll_spacing);
        let rolling = self.rolls.iter().any(|roll| roll.on);
        self.find_due(playing);

        let mut peak = 0.0_f32;
        for frame in out.iter_mut() {
            if self.position as f64 >= self.side_due {
                self.land_side();
            }
            if self.side_gains[self.side] < 1.0 || self.side_gains[1 - self.side] > 0.0 {
                self.fade_sides();
            }
            if playing && self.position as f64 >= self.due {
                self.run_due();
            }
            // Where the song is at the sample being made, which the effects
            // on the master bus keep time by: before the transport moves on
            // to the next. (Read after it, a spin-back let go of as the song
            // starts again from its top found itself a sample past the one,
            // and waited for the next beat.)
            let here = self.place(playing);
            if playing {
                if self.lead.is_some() {
                    self.follow_on();
                } else {
                    self.position += 1;
                }
            } else if rolling && self.clock as f64 >= self.free_due {
                self.run_free_rolls();
            }
            self.clock += 1;
            for (value, target) in self.smoothed.iter_mut().zip(self.targets) {
                glide(value, target, self.smoothing);
            }
            self.update_strips();

            let mut mix = [0.0_f32; 2];
            let mut echo_send = 0.0;
            let mut reverb_send = 0.0;
            for (track, channel) in self.channels.iter_mut().enumerate() {
                if channel.pristine {
                    // Silent: only where it glides to is kept up with.
                    channel.level = channel.level_target;
                    channel.pan = channel.pan_target;
                    continue;
                }
                let strip_index = strip_of(track);
                let strip_now = self.strips[strip_index];
                let side_gain = self.side_gains[side_of(track)];
                // Drums are mono. A synth is already in stereo: its voices
                // can sit apart and its chorus differs from side to side.
                let (sample, level) = match &mut channel.sound {
                    Sound::Kick(kick) => ([kick.tick(); 2], kick.level()),
                    Sound::Snare(snare) => ([snare.tick(); 2], snare.level()),
                    Sound::Clap(clap) => ([clap.tick(); 2], clap.level()),
                    Sound::Hat(hat) => ([hat.tick(); 2], hat.level()),
                    Sound::Cymbal(cymbal) => ([cymbal.tick(); 2], cymbal.level()),
                    Sound::Synth(synth) => {
                        let sample = synth.tick();
                        if channel.pans_by_lfo {
                            channel.pan_target =
                                pan_gains(channel.params[mix::PAN] + synth.pan_offset());
                        }
                        (sample, synth.level())
                    }
                };
                let params = &channel.params;
                glide(&mut channel.level, channel.level_target, self.smoothing);
                glide(&mut channel.pan[0], channel.pan_target[0], self.smoothing);
                glide(&mut channel.pan[1], channel.pan_target[1], self.smoothing);
                // The mixer's sends go on top of the track's own.
                let sends = [
                    self.smoothed[strip_param(strip_index, strip::ECHO)],
                    self.smoothed[strip_param(strip_index, strip::SPACE)],
                ];
                glide(
                    &mut channel.echo,
                    (params[mix::ECHO] + sends[0]).min(1.0),
                    self.smoothing,
                );
                glide(
                    &mut channel.reverb,
                    (params[mix::REVERB] + sends[1]).min(1.0),
                    self.smoothing,
                );
                // What is reported is before the side: the side not heard
                // still shows what it plays (`SongPlayer` keeps it out of
                // what the room follows).
                channel.heard = channel.heard.max(level * channel.level * strip_now.gain);

                // The kick pushes other tracks down for a moment, which is
                // what makes a mix feel like it is breathing with the beat.
                let duck = 1.0 - params[mix::DUCK] * self.duck;
                let mut sample = [
                    sample[0] * channel.level * duck,
                    sample[1] * channel.level * duck,
                ];
                // Then the mixer's strip: its filter, if it is turned, and its
                // fader and mute. At rest neither touches a sample.
                if strip_now.wet > 0.0 {
                    channel.strip_used = true;
                    for (side, value) in sample.iter_mut().enumerate() {
                        let out = channel.strip_filter[side].tick(*value, &strip_now.coefs);
                        let filtered = if strip_now.low { out.low } else { out.high };
                        *value += (filtered - *value) * strip_now.wet;
                    }
                } else if channel.strip_used {
                    channel.strip_used = false;
                    channel.strip_filter = [Svf::default(); 2];
                }
                let gain = strip_now.gain * side_gain;
                let sample = [sample[0] * gain, sample[1] * gain];
                mix[0] += sample[0] * channel.pan[0];
                mix[1] += sample[1] * channel.pan[1];
                // The echo and the reverb take the middle of the track.
                let middle = (sample[0] + sample[1]) * 0.5;
                echo_send += middle * channel.echo;
                reverb_send += middle * channel.reverb;
            }
            self.duck_peak = flush(self.duck_peak * self.duck_decay);
            glide(&mut self.duck, self.duck_peak, self.duck_attack);
            // The riser, only while it makes something: a song without one
            // is left exactly as it was.
            let riser = self.global(GlobalParam::Riser);
            if let Some(rise) = self.riser.tick(riser, self.hush_to < 1.0) {
                mix[0] += rise[0];
                mix[1] += rise[1];
                reverb_send += (rise[0] + rise[1]) * 0.5 * RISER_ROOM;
            }

            let room = self.reverb.tick(reverb_send);
            let feedback = self.global(GlobalParam::EchoFeedback);
            let feedbacks = [feedback, feedback * ECHO_RIGHT_FEEDBACK];
            for side in 0..2 {
                let echo =
                    self.echo[side].tick(echo_send, self.echo_samples[side], feedbacks[side]);
                mix[side] += echo * ECHO_LEVEL + room[side] * self.global(GlobalParam::ReverbLevel);
            }

            let amounts = TapeAmounts {
                wow: self.global(GlobalParam::TapeWow),
                flutter: self.global(GlobalParam::TapeFlutter),
                drive: self.global(GlobalParam::TapeDrive),
                hiss: self.global(GlobalParam::TapeHiss),
                crackle: self.global(GlobalParam::TapeCrackle),
            };
            let mix = self.tape.tick(mix, &amounts);
            let mix = self.stutter.tick(mix, self.hold, self.stutter_samples);
            let mix = self.deck.tick(mix, here);

            let set = (
                self.global(GlobalParam::Cutoff),
                self.global(GlobalParam::Resonance),
            );
            if set != self.filter_set {
                self.filter_set = set;
                self.filter_coefs = SvfCoefs::new(set.0, set.1, self.sample_rate);
            }
            let volume = self.global(GlobalParam::Volume);
            if self.hush != self.hush_to {
                self.hush = if self.hush_to < self.hush {
                    (self.hush - self.hush_down).max(self.hush_to)
                } else {
                    (self.hush + self.hush_up).min(self.hush_to)
                };
            }
            for side in 0..2 {
                let filtered = self.filter[side].tick(mix[side], &self.filter_coefs).low;
                // A soft ceiling: a loud patch saturates instead of clipping
                // harshly. It stands in for a proper limiter. Then a beat of
                // silence, if there is one (at 1 it changes nothing).
                frame[side] = (filtered * volume).tanh() * self.hush;
                peak = peak.max(frame[side].abs());
            }
        }

        let at = self.current.and_then(|report| report.at);
        self.controls.publish(&Published {
            step: self.current.map(|report| report.step),
            count: self.current.map(|report| report.count),
            free: self.current.map(|report| report.free),
            entry: at.map(|at| at.entry),
            section: at.map(|at| at.section),
            section_step: at.map(|at| at.into as usize),
            place: at.map(|at| at.song),
            ended: self.current.is_some_and(|report| report.end),
            following: self.lead.is_some(),
            beat_phase: self.beat_phase(),
            levels: std::array::from_fn(|track| self.channels[track].heard),
            side: self.side,
            notes: std::array::from_fn(|track| self.channels[track].last_note),
            voices: std::array::from_fn(|track| self.channels[track].voices()),
            cutoff: self.global(GlobalParam::Cutoff),
            fx: self.stutter.amount(),
            fill: self.current.is_some_and(|report| report.fill),
            peak,
            frames: heard as u64,
            waves: std::array::from_fn(|track| match &self.channels[track].sound {
                Sound::Synth(synth) => synth.wave(),
                _ => None,
            }),
            wave_voices: std::array::from_fn(|track| match &self.channels[track].sound {
                Sound::Synth(synth) => synth.wave_voices(),
                _ => [-1.0; VOICES],
            }),
            motion: std::array::from_fn(|track| match &self.channels[track].sound {
                Sound::Synth(synth) => synth.motion(),
                _ => [0.0; MOTION_COUNT],
            }),
        });
        // For whoever follows this engine.
        if let Some(clock) = self.controls.published_clock() {
            clock.publish(&Record {
                frames: self.block_frames + self.block_heard,
                playing: self.was_playing,
                starts: self.starts_seen,
                run: self.run,
                position: self.position,
                rate: if self.block_heard == 0 {
                    1.0
                } else {
                    self.block_made as f64 / self.block_heard as f64
                },
                anchor: self.anchor,
                anchor_count: self.anchor_count,
                per_step: self.samples_per_step,
                tempo: if self.lead.is_some() {
                    self.anchor_tempo
                } else {
                    self.target(GlobalParam::Tempo)
                },
                // Those who follow a song of sections with a loop of their
                // own keep looping from where the transport started, through
                // its sections and jumps: on the same bar lines.
                top: self.top,
                song_top: if self.plan.arranged() {
                    self.song_top
                } else {
                    self.top
                },
                change: self.tempo_change,
                restart: if self.lead.is_some() {
                    self.next_top
                } else {
                    self.landings
                        .iter()
                        .flatten()
                        .filter(|landing| landing.restart && !landing.read)
                        .map(|landing| landing.count)
                        .min()
                },
            });
        }
        self.last_block = self.block_heard;
    }

    fn global(&self, param: GlobalParam) -> f32 {
        self.smoothed[param.index()]
    }

    fn target(&self, param: GlobalParam) -> f32 {
        self.targets[param.index()]
    }

    fn target_index(&self, param: usize) -> f32 {
        self.targets[param]
    }

    /// The side of the stage asked for (`side`), once a block: while the
    /// transport runs a change waits for the first bar line whose step has
    /// not been read (as a handover does), unless `side_lands` says now;
    /// stopped or starting, it is heard at once (stopped, without a fade).
    /// Asked back before it
    /// lands, it is called off.
    fn plan_side(&mut self, running: bool) {
        let asked = (self.target(GlobalParam::Side) as usize).min(SIDES.len() - 1);
        let now = self.target(GlobalParam::SideLands) >= 0.5;
        if asked == self.side {
            self.side_landing = None;
        } else if !running {
            // Nothing plays from the pattern: no need to fade.
            self.side = asked;
            self.side_landing = None;
            self.side_gains = std::array::from_fn(|side| if side == asked { 1.0 } else { 0.0 });
        } else if now {
            self.side_landing = Some((asked, 0));
            self.side_due = f64::NEG_INFINITY;
            return;
        } else if self.side_landing.is_none_or(|(side, _)| side != asked) {
            let bar = STEPS_PER_BAR as u64;
            self.side_landing = Some((asked, self.read_count.next_multiple_of(bar)));
        }
        self.side_due = match self.side_landing {
            Some((_, count)) => self.sample_of(count as f64),
            None => f64::INFINITY,
        };
    }

    /// The side asked for is heard from this sample.
    fn land_side(&mut self) {
        if let Some((side, _)) = self.side_landing.take() {
            self.side = side;
        }
        self.side_due = f64::INFINITY;
    }

    /// The side heard fades in and the other out, `SIDE_FADE` samples from
    /// one to the other, exactly to 1 and 0.
    fn fade_sides(&mut self) {
        let step = 1.0 / SIDE_FADE;
        for (side, gain) in self.side_gains.iter_mut().enumerate() {
            *gain = if side == self.side {
                (*gain + step).min(1.0)
            } else {
                (*gain - step).max(0.0)
            };
        }
    }

    /// The stage mixer's strips for this sample, from their parameters as
    /// they glide.
    fn update_strips(&mut self) {
        let tick = self.clock.is_multiple_of(STRIP_FILTER_EVERY);
        for (index, now) in self.strips.iter_mut().enumerate() {
            let fader = self.smoothed[strip_param(index, strip::FADER)];
            let mute = self.smoothed[strip_param(index, strip::MUTE)];
            now.gain = fader * fader * (1.0 - mute);
            let filter = self.smoothed[strip_param(index, strip::FILTER)];
            if filter == 0.0 {
                now.wet = 0.0;
                now.set = 0.0;
                continue;
            }
            now.wet = (filter.abs() / STRIP_FILTER_FADE).min(1.0);
            now.low = filter < 0.0;
            if filter != now.set && (tick || now.set == 0.0) {
                now.set = filter;
                now.coefs = StripNow::coefs_for(filter, self.sample_rate);
            }
        }
    }

    /// Where in `controls`' count of frames the sample being rendered is.
    fn frame(&self) -> u64 {
        let done = self.clock - self.block_clock;
        if self.block_made == self.block_heard || self.block_made == 0 {
            return self.block_frames + done;
        }
        self.block_frames + done * self.block_heard / self.block_made
    }

    /// An engine that follows moves on by its leader's rate: one sample of
    /// its leader's per frame at the leader's own speed, fewer while the
    /// leader is slowed down, none while its tape is stopped.
    fn follow_on(&mut self) {
        self.carry += self.rate;
        let whole = self.carry.floor();
        self.position += whole as u64;
        self.carry -= whole;
    }

    /// Reads the song's parameters as the engine plays them, and what
    /// follows from them. Once per block, and again when a handover lands.
    fn read_globals(&mut self) {
        for (index, target) in self.targets.iter_mut().enumerate() {
            *target = self.controls.playing_global(GlobalParam::ALL[index]);
        }
        self.bases = self.targets;
        for (index, value) in self.overlay.globals() {
            self.targets[index] = value;
        }
        // An engine that follows takes its tempo from its leader.
        if self.lead.is_none() {
            let tempo = self.target(GlobalParam::Tempo);
            if tempo != self.anchor_tempo {
                // A new tempo counts from the step that is about to be read:
                // what is already waiting keeps its place in the song, and
                // is found on the new map.
                self.anchor_tempo = tempo;
                self.anchor = self.read_at;
                self.anchor_count = self.read_count.saturating_sub(1);
            }
            self.samples_per_step = samples_per_step(self.sample_rate, tempo);
        }
        self.read_lengths();
        self.derive_globals();
    }

    /// What follows from the song's parameters as they are held now: read
    /// with them once a block, and again when a section's changes move one.
    fn derive_globals(&mut self) {
        self.swing = f64::from(self.target(GlobalParam::Swing));
        self.fill_held = self.target(GlobalParam::Fill) >= 0.5;
        self.fill_length = (self.target(GlobalParam::FillLength) as usize).clamp(1, STEPS_PER_BAR);
        let roll_rate =
            (self.target(GlobalParam::RollRate) as usize).min(ROLL_RATE_STEPS.len() - 1);
        self.roll_spacing = ROLL_RATE_STEPS[roll_rate];
        self.hold = self.target(GlobalParam::Fx) >= 0.5;
        self.reverb.configure(
            self.target(GlobalParam::ReverbTime),
            self.target(GlobalParam::ReverbDamp),
        );
    }

    /// What depends on the tempo, and every track's parameters.
    fn retime(&mut self) {
        self.retime_globals();
        for (track, channel) in self.channels.iter_mut().enumerate() {
            channel.base = read_params(track, &self.controls);
            channel.params = channel.base;
            for (param, value) in self.overlay.of_track(track) {
                channel.params[param] = value;
            }
            channel.configure(self.samples_per_step);
        }
    }

    /// What depends on the tempo and the song's parameters on the master
    /// bus.
    fn retime_globals(&mut self) {
        let echo_left = f64::from(self.target(GlobalParam::EchoTime)) * self.samples_per_step;
        self.echo_samples = [echo_left as usize, (echo_left * 2.0) as usize];
        self.stutter_samples = (STUTTER_STEPS * self.samples_per_step) as usize;
        self.deck.configure(&self.targets, self.samples_per_step);
    }

    /// Every track's own length, and the song's: the longest. (Of a song of
    /// one loop: section 0.)
    fn read_lengths(&mut self) {
        let song = self.song_length();
        for (track, length) in self.lengths.iter_mut().enumerate() {
            let own = self.controls.playing_length(0, track);
            *length = if own == SONG_LENGTH { song } else { own };
        }
        self.length = self.lengths.iter().copied().max().unwrap_or(song);
    }

    /// The song's `length` parameter: what a track without a length of its
    /// own is.
    fn song_length(&self) -> usize {
        (self.target(GlobalParam::Length) as usize).clamp(1, MAX_STEPS)
    }

    /// A track's loop in a section, in steps.
    fn track_loop(&self, section: usize, track: usize) -> usize {
        let own = self.controls.playing_length(section, track);
        if own == SONG_LENGTH {
            self.song_length()
        } else {
            own.max(1)
        }
    }

    /// The transport starts from the top on its own clock.
    fn start_from_top(&mut self) {
        self.position = 0;
        self.anchor = 0.0;
        self.anchor_count = 0;
        self.read_count = 0;
        self.read_step = 0;
        self.read_at = 0.0;
        self.top = 0;
        self.tempo_change = None;
        // A song of sections starts at its top, or where a jump asked for
        // while it was stopped says.
        let from = match self.jump.take() {
            Some((entry, _)) if entry < self.plan.count() => self.plan.start(entry),
            _ => 0,
        };
        self.song_top = 0_u64.wrapping_sub(from);
        self.restart_sections();
    }

    /// Forgets where the song of sections was, and works out its changes
    /// over time at once: it has just started, joined or moved.
    fn restart_sections(&mut self) {
        self.old_top = None;
        self.last_entry = None;
        self.automation_due = f64::NEG_INFINITY;
        self.automation_count = 0.0;
        self.snap = true;
    }

    // --- handovers ---

    /// Takes on the handovers that have been queued since the last block,
    /// working out which bar line each lands on, and lets go of any that
    /// were called off meanwhile.
    fn adopt_handovers(&mut self) {
        for slot in 0..HANDOVERS {
            if let Some(landing) = self.landings[slot] {
                let stage = if landing.read {
                    Stage::Read
                } else {
                    Stage::Adopted
                };
                if self
                    .controls
                    .handover_slot(slot)
                    .is(landing.generation, stage)
                {
                    continue;
                }
                // Called off. One whose notes are in gives them back.
                if landing.read {
                    let frame = self.frame();
                    self.controls
                        .land_sound(slot, landing.generation, NOT_ON_A_BAR, frame);
                }
                self.landings[slot] = None;
            }
            if let Some((generation, bar)) = self.controls.adopt_handover(slot) {
                // The first bar line whose step has not been read, or the
                // one asked for if that is no earlier.
                let bar_steps = STEPS_PER_BAR as u64;
                let next = self.read_count.next_multiple_of(bar_steps);
                let count = bar.map_or(next, |bar| bar.saturating_mul(bar_steps).max(next));
                self.landings[slot] = Some(Landing {
                    generation,
                    count,
                    read: false,
                    restart: self.controls.handover_restarts(slot),
                });
            }
        }
    }

    /// Lands every handover that has been taken on, whatever bar it waits
    /// for: the transport is stopped, or starts or stops on this block.
    fn land_at_once(&mut self) {
        let frame = self.frame();
        for slot in 0..HANDOVERS {
            let Some(landing) = self.landings[slot].take() else {
                continue;
            };
            if landing.read || self.controls.land_notes(slot, landing.generation, None) {
                self.controls
                    .land_sound(slot, landing.generation, NOT_ON_A_BAR, frame);
            }
        }
        if self.lead.is_none() {
            self.tempo_change = None;
        }
    }

    /// The bar line's step `count` is about to be read: handovers waiting
    /// for it bring their notes and lengths now. The old part's held notes
    /// end on the bar line, and the bar line's step is placed with the swing
    /// and offset of what comes in.
    fn land_notes(&mut self, count: u64, section: Option<usize>) -> bool {
        let mut landed = false;
        for slot in 0..HANDOVERS {
            let Some(landing) = self.landings[slot] else {
                continue;
            };
            if landing.read || landing.count > count {
                continue;
            }
            if !self.controls.land_notes(slot, landing.generation, section) {
                self.landings[slot] = None;
                continue;
            }
            self.landings[slot] = Some(Landing {
                count,
                read: true,
                ..landing
            });
            landed = true;
            let tracks = self.controls.handover_tracks(slot);
            for track in bits(tracks, TRACKS) {
                self.end_notes_by(track, count);
                self.incoming[track] = Some((
                    self.controls.incoming_param(track, mix::SWING),
                    self.controls.incoming_param(track, mix::OFFSET),
                ));
            }
            let globals = self.controls.handover_globals(slot);
            let brings = |param: GlobalParam| globals & 1 << param.index() != 0;
            if brings(GlobalParam::Swing) {
                let swing = self.controls.incoming_global(GlobalParam::Swing);
                self.incoming_swing = Some(f64::from(swing));
            }
            // An engine that follows keeps its leader's tempo and top.
            if self.lead.is_none() {
                if brings(GlobalParam::Tempo) {
                    let tempo = self.controls.incoming_global(GlobalParam::Tempo);
                    self.tempo_change = Some((count, tempo));
                }
                if landing.restart {
                    self.read_step = 0;
                    self.top = count;
                }
            }
        }
        if landed {
            self.read_lengths();
        }
        landed
    }

    /// Whether a handover that lands on step `count` starts the song again
    /// from its top there.
    fn restarts_on(&self, count: u64) -> bool {
        self.landings
            .iter()
            .flatten()
            .any(|landing| landing.restart && !landing.read && landing.count <= count)
    }

    /// A synth track's notes from the pattern, sounding or waiting to, end
    /// by step `count` at the latest.
    fn end_notes_by(&mut self, track: usize, count: u64) {
        if let Sound::Synth(synth) = &mut self.channels[track].sound {
            synth.end_pattern_by(count);
            let line = &mut self.lines[track];
            for item in &mut line.items[..line.len] {
                if let Action::Hit { ends, .. } = &mut item.action {
                    *ends = (*ends).min(count);
                }
            }
        }
    }

    /// The bar line of a handover whose notes are in has come: its sound
    /// and the song's parameters it brings take over on this sample.
    fn land_sounds(&mut self, now: f64) {
        let mut landed = false;
        for slot in 0..HANDOVERS {
            let Some(landing) = self.landings[slot] else {
                continue;
            };
            if !landing.read || now < self.sample_of(landing.count as f64) {
                continue;
            }
            self.landings[slot] = None;
            let frame = self.frame();
            self.controls
                .land_sound(slot, landing.generation, landing.count, frame);
            if self.lead.is_none()
                && self
                    .tempo_change
                    .is_some_and(|(count, _)| count == landing.count)
            {
                self.tempo_change = None;
            }
            landed = true;
        }
        if landed {
            // A new tempo is picked up here, from this very bar line: the
            // step on it has been read and is about to begin.
            self.read_globals();
            self.retime();
        }
    }

    /// Moves the transport on by `frames` of its own samples, unheard (see
    /// `Controls::skip`): every step that has yet to begin there is read,
    /// the first of them at once, and the song's step carries on by as many
    /// steps as went by. Whoever follows this engine joins it afresh.
    fn skip_ahead(&mut self, frames: u64) {
        let (count_was, step_was) = (self.read_count, self.read_step);
        self.position += frames;
        let position = self.position as f64;
        let place = self.anchor_count as f64 + (position - self.anchor) / self.samples_per_step;
        let mut first = place.ceil().max(0.0) as u64;
        while first > 0 && self.sample_of((first - 1) as f64) >= position {
            first -= 1;
        }
        while self.sample_of(first as f64) < position {
            first += 1;
        }
        let length = self.length.max(1) as i64;
        let moved = first as i64 - count_was as i64;
        let step = (step_was as i64 + moved).rem_euclid(length) as usize;
        self.read_count = first;
        self.read_step = step;
        self.read_at = position;
        self.reports = [None; 2];
        // The step sounding there, so its beat is reported at once.
        let sounding = (step as i64 - 1).rem_euclid(length) as usize;
        self.current = first.checked_sub(1).map(|count| {
            self.quiet_report(count).unwrap_or(Report {
                place: count as f64 + self.swing_delay(sounding, self.swing),
                count,
                step: sounding,
                next_step: step,
                free: count.saturating_sub(self.top),
                fill: false,
                at: None,
                end: false,
            })
        });
        self.run = self.run.wrapping_add(1);
        if self.plan.arranged() {
            self.restart_sections();
            self.snap = false;
        }
    }

    // --- following another engine ---

    /// Where the leader is at the frame this block begins, if this engine
    /// follows one.
    fn read_leader(&mut self) -> Option<LeaderNow> {
        let (clock, offset) = self.controls.leader()?;
        let record = match clock.read() {
            // The leader has not said where it is yet: wait for it, quietly.
            Reading::Record(record) if record.frames == UNKNOWN => {
                return Some(LeaderNow {
                    clock: clock.pack(),
                    offset,
                    playing: false,
                    run: record.run,
                    position: 0.0,
                    rate: 1.0,
                    anchor: 0.0,
                    anchor_count: 0,
                    per_step: 1.0,
                    tempo: record.tempo,
                    top: 0,
                    song_top: 0,
                    change: None,
                    restart: None,
                });
            }
            Reading::Record(record) => record,
            // Being written on another thread: carry on as before.
            Reading::Busy => return self.lead.map(|before| before.advanced(self.last_block)),
            Reading::Gone => {
                self.controls.lost_leader(clock);
                return None;
            }
        };
        let mut now = LeaderNow {
            clock: clock.pack(),
            offset,
            playing: record.playing,
            run: record.run,
            position: record.position as f64,
            rate: record.rate,
            anchor: record.anchor,
            anchor_count: record.anchor_count,
            per_step: record.per_step,
            tempo: record.tempo,
            top: record.top,
            song_top: record.song_top,
            change: record.change,
            restart: record.restart,
        };
        // How far the frame this block begins on is past the end of the
        // leader's latest block, in frames of output; the leader makes
        // `rate` of its own samples in each. Not negative: the leader has
        // yet to render this frame (it is mixed after this engine), and on
        // its next block it starts or stops as it has been asked.
        let ahead = self.block_frames as i64 + offset - record.frames as i64;
        let moved = ahead.unsigned_abs() as f64 * record.rate;
        if ahead >= 0 {
            let (starts, playing) = clock.asked();
            if playing && (!record.playing || starts != record.starts) {
                now = LeaderNow {
                    playing: true,
                    run: record.run.wrapping_add(1),
                    position: moved,
                    anchor: 0.0,
                    anchor_count: 0,
                    per_step: samples_per_step(self.sample_rate, record.tempo),
                    top: 0,
                    song_top: 0,
                    change: None,
                    restart: None,
                    ..now
                };
            } else if !playing {
                now.playing = false;
            } else if record.playing {
                now.position += moved;
            }
        } else if record.playing {
            if moved <= now.position {
                now.position -= moved;
            } else {
                // It started after this frame.
                now.playing = false;
            }
        }
        Some(now)
    }

    /// Whether to drop what this engine had coming and join its leader
    /// afresh: a new link, a new run of the leader's transport, or (which
    /// should not happen) a place that does not agree with the leader's.
    fn must_join(&self, now: &LeaderNow) -> bool {
        !self.was_playing
            || self.lead.is_none_or(|before| {
                before.clock != now.clock || before.offset != now.offset || before.run != now.run
            })
            || (self.position as f64 + self.carry - now.position).abs() > JOIN_TOLERANCE
    }

    /// Takes the leader's tempo map.
    fn adopt_map(&mut self, now: &LeaderNow) {
        self.anchor = now.anchor;
        self.anchor_count = now.anchor_count;
        self.samples_per_step = now.per_step;
        self.anchor_tempo = now.tempo;
    }

    /// Joins the leader where it is: every step that has yet to begin is
    /// read, the first of them at once.
    fn join(&mut self, now: &LeaderNow) {
        self.position = now.position.floor() as u64;
        self.carry = now.position.fract();
        self.rate = now.rate;
        self.adopt_map(now);
        self.top = now.top;
        self.song_top = now.song_top;
        self.next_top = now.restart;
        self.tempo_change = now.change;
        if self.plan.arranged() {
            self.restart_sections();
        }
        let position = self.position as f64;
        let place = self.anchor_count as f64 + (position - self.anchor) / self.samples_per_step;
        let mut first = place.ceil().max(0.0) as u64;
        while first > 0 && self.sample_of((first - 1) as f64) >= position {
            first -= 1;
        }
        while self.sample_of(first as f64) < position {
            first += 1;
        }
        self.read_count = first;
        self.read_at = position;
        self.reports = [None; 2];
        // The step sounding as it joins, so its beat is reported at once.
        self.current = first.checked_sub(1).map(|count| {
            let step = self.song_step(count);
            self.quiet_report(count).unwrap_or(Report {
                place: count as f64 + self.swing_delay(step, self.swing),
                count,
                step,
                next_step: self.song_step(first),
                free: count.saturating_sub(self.top),
                fill: false,
                at: None,
                end: false,
            })
        });
    }

    /// Keeps up with the leader from block to block: its tempo map, should
    /// it have changed, a tempo change it has coming on a bar line, and a
    /// bar line it starts again from the top on.
    fn keep_up(&mut self, now: &LeaderNow) {
        // Where the leader says it is. Exactly where this engine is, at the
        // leader's own speed; a few samples off while its speed changes.
        if self.position as f64 + self.carry != now.position {
            self.position = now.position.floor() as u64;
            self.carry = now.position.fract();
        }
        self.rate = now.rate;
        self.top = now.top;
        self.song_top = now.song_top;
        self.next_top = now.restart;
        self.tempo_change = now.change;
        let map = (self.anchor, self.anchor_count, self.samples_per_step);
        if map != (now.anchor, now.anchor_count, now.per_step) {
            if now.anchor > self.position as f64 {
                // A change on a step that has yet to begin here (the leader
                // has rendered past this block already): made there.
                self.tempo_change = Some((now.anchor_count, now.tempo));
            } else {
                // One that has begun: as soon as this engine hears of it.
                self.adopt_map(now);
                if self.read_count > 0 {
                    self.read_at = self.sample_of((self.read_count - 1) as f64);
                }
            }
        }
    }

    /// For an engine that follows: the leader's tempo changes on a bar line,
    /// and this one with it, on the same sample.
    fn change_tempo(&mut self, now: f64) {
        if self.lead.is_none() {
            return;
        }
        let Some((count, tempo)) = self.tempo_change else {
            return;
        };
        if now < self.sample_of(count as f64) {
            return;
        }
        self.tempo_change = None;
        self.anchor = self.sample_of(count as f64);
        self.anchor_count = count;
        self.anchor_tempo = tempo;
        self.samples_per_step = samples_per_step(self.sample_rate, tempo);
        if self.read_count > 0 {
            self.read_at = self.sample_of((self.read_count - 1) as f64);
        }
        self.retime();
    }

    /// The step of an engine that follows, for a count of steps: the
    /// leader's steps since its song's top, wrapped at this song's length.
    fn song_step(&self, count: u64) -> usize {
        (count.saturating_sub(self.top) % self.length as u64) as usize
    }

    /// Where the song is, in steps: since the transport started while it
    /// runs, on the engine's own clock while it is stopped. What the
    /// whole-song effects keep time by.
    fn place(&self, playing: bool) -> f64 {
        if playing {
            self.anchor_count as f64 + (self.position as f64 - self.anchor) / self.samples_per_step
        } else {
            self.clock as f64 / self.samples_per_step
        }
    }

    /// The sample a place in the song falls on, on the transport's clock.
    /// Something is due on the first sample at or after that.
    fn sample_of(&self, place: f64) -> f64 {
        self.anchor + (place - self.anchor_count as f64) * self.samples_per_step
    }

    /// Works out when anything is next due.
    fn find_due(&mut self, playing: bool) {
        let mut free = f64::INFINITY;
        let mut place = f64::INFINITY;
        for roll in self.rolls.iter().filter(|roll| roll.on) {
            free = free.min(roll.free_at);
            place = place.min(roll.line as f64 * roll.spacing);
        }
        self.free_due = free;
        if !playing {
            self.due = f64::INFINITY;
            return;
        }
        if let Some(report) = &self.reports[0] {
            place = place.min(report.place);
        }
        for line in &self.lines {
            place = place.min(line.earliest());
        }
        // The bar lines of handovers whose notes are in, and of a tempo
        // change from the leader.
        for landing in self.landings.iter().flatten() {
            if landing.read {
                place = place.min(landing.count as f64);
            }
        }
        if self.lead.is_some()
            && let Some((count, _)) = self.tempo_change
        {
            place = place.min(count as f64);
        }
        self.due = self
            .read_at
            .min(self.sample_of(place))
            .min(self.automation_due);
    }

    /// Does everything that is due on this sample: lands what comes in on a
    /// bar line, reads the pattern a step ahead, moves the step that is
    /// reported, and plays what the tracks have waiting.
    fn run_due(&mut self) {
        let now = self.position as f64;
        self.land_sounds(now);
        self.change_tempo(now);
        while now >= self.read_at {
            self.read_step();
        }
        // After the step is read: a section that starts on it has been
        // found, and its changes start on the same sample as its notes.
        while now >= self.automation_due {
            self.automate(now);
        }
        while let Some(report) = self.reports[0] {
            if now < self.sample_of(report.place) {
                break;
            }
            self.reports = [self.reports[1], None];
            self.start_step(report);
        }
        for track in 0..TRACKS {
            let mut index = 0;
            while index < self.lines[track].len {
                let item = self.lines[track].items[index];
                if now < self.sample_of(item.next()) {
                    index += 1;
                    continue;
                }
                // Finished ones leave the line; one with repeats to go
                // stays where it is and is looked at again.
                if item.done + 1 >= item.times {
                    self.lines[track].remove(index);
                } else {
                    self.lines[track].items[index].done += 1;
                }
                self.act(track, item.action);
            }
            let roll = self.rolls[track];
            if roll.on && now >= self.sample_of(roll.line as f64 * roll.spacing) {
                self.rolls[track].line += 1;
                self.play_roll(track);
            }
        }
        self.find_due(true);
    }

    /// The same for rolls held while the transport is stopped.
    fn run_free_rolls(&mut self) {
        let now = self.clock as f64;
        for track in 0..TRACKS {
            let roll = self.rolls[track];
            if roll.on && now >= roll.free_at {
                self.rolls[track].free_at = roll.free_at + roll.spacing * self.samples_per_step;
                self.play_roll(track);
            }
        }
        self.find_due(false);
    }

    /// How late a step of the song starts by the song's swing, in steps.
    fn swing_delay(&self, step: usize, swing: f64) -> f64 {
        if step % 2 == 1 {
            swing * FULL_SWING
        } else {
            0.0
        }
    }

    /// How late a step starts on one track, in steps: the song's swing and
    /// the track's own (together never less than none or more than full),
    /// plus the track's offset, which may make it early. On a bar line that
    /// a handover lands on, a track it brings is placed by its new swing and
    /// offset.
    fn track_delay(&self, track: usize, step: usize, swing: f64) -> f64 {
        let params = &self.channels[track].params;
        let (own, offset) =
            self.incoming[track].unwrap_or((params[mix::SWING], params[mix::OFFSET]));
        let swing = if step % 2 == 1 {
            (swing + f64::from(own)).clamp(0.0, 1.0) * FULL_SWING
        } else {
            0.0
        };
        swing + f64::from(offset)
    }

    /// Reads the next step from the pattern and lines up what it holds, a
    /// whole step before it is due: a note may be up to that early.
    fn read_step(&mut self) {
        let count = self.read_count;
        if self.plan.arranged() {
            self.read_arranged(count);
            return;
        }
        self.land_notes(count, Some(0));
        if self.lead.is_some()
            && let Some(top) = self.next_top
            && count >= top
        {
            self.top = top;
            self.next_top = None;
        }
        // The song's step: carried on from the last one, or for an engine
        // that follows, its leader's steps since the top. Where the song has
        // just become shorter than the step, it keeps its place in the bar.
        let mut step = if self.lead.is_some() {
            self.song_step(count)
        } else {
            self.read_step
        };
        if step >= self.length {
            step %= self.length;
        }
        let next_step = if step + 1 >= self.length { 0 } else { step + 1 };
        let place = count as f64;
        let swing = self.incoming_swing.take().unwrap_or(self.swing);

        // A fill takes over the last steps before the bar line (or before
        // the pattern starts again, if that comes first).
        let bar_left = STEPS_PER_BAR - step % STEPS_PER_BAR;
        let to_downbeat = bar_left.min(self.length.saturating_sub(step).max(1));
        let filling = self.fill_held && to_downbeat <= self.fill_length;
        let landing = self.was_filling && step.is_multiple_of(STEPS_PER_BAR);
        self.was_filling = filling;

        let report = Report {
            place: place + self.swing_delay(step, swing),
            count,
            step,
            next_step,
            free: count.saturating_sub(self.top),
            fill: filling,
            at: None,
            end: false,
        };
        match &mut self.reports {
            [first @ None, _] => *first = Some(report),
            [_, second] => *second = Some(report),
        }

        for (track, info) in TRACK_TABLE.iter().enumerate() {
            let starts = place + self.track_delay(track, step, swing);
            let drum = !info.kind.is_synth();
            if !drum {
                // Notes ending here let go before new ones start, so a note
                // can follow another of the same pitch.
                self.lines[track].push(Waiting::once(starts, Action::StepStarts(count)));
            }
            // Each track loops its own length from the top of the song, and
            // so does its lane, which it plays instead while that is held.
            let notes = match self.controls.held_lane(track) {
                Some(lane) => {
                    let length = if lane == SONG_LENGTH {
                        self.lengths[track]
                    } else {
                        lane
                    };
                    self.controls.lane_notes(track, step % length)
                }
                None => {
                    let length = self.lengths[track];
                    let free = count.saturating_sub(self.top);
                    self.controls
                        .playing_notes(0, track, loop_step(step, free, length))
                }
            };
            let take = if drum { 1 } else { NOTES_PER_STEP };
            let replaced = filling && fill::replaces(track);
            let mut written = false;
            for note in notes.into_iter().flatten().take(take) {
                written = true;
                // Only notes that leave it to chance throw the dice, and
                // they throw them whether or not a fill has taken their
                // place, so holding a fill does not change the rest of the
                // take.
                let plays =
                    note.chance >= 100 || self.dice.unipolar() * 100.0 < f32::from(note.chance);
                if plays && !replaced {
                    self.lines[track].push(Waiting {
                        place: starts + f64::from(note.nudge) / 100.0,
                        spacing: 1.0 / f64::from(note.repeat.max(1)),
                        times: note.repeat.max(1),
                        done: 0,
                        action: Action::Hit {
                            pitch: note.pitch,
                            velocity: note.velocity,
                            ends: count + u64::from(note.length),
                            tune: 0,
                        },
                    });
                }
            }
            if landing
                && !written
                && let Some(velocity) = fill::landing(track)
            {
                self.push_fill(track, starts, count, FillHit::plain(track, velocity));
            }
        }
        if filling {
            // The fill is told which bar line it leads to, so that every
            // step of one fill agrees on its shape.
            let seed = self.controls.seed();
            let downbeat = count + to_downbeat as u64;
            for hit in fill::step(seed, downbeat, to_downbeat)
                .into_iter()
                .flatten()
            {
                let starts = place + self.track_delay(hit.track, step, swing);
                self.push_fill(hit.track, starts, count, hit);
            }
        }
        self.incoming = [None; TRACKS];

        self.read_count = count + 1;
        self.read_step = next_step;
        // The step after this one is read when this one begins.
        self.read_at = self.sample_of(place);
    }

    // --- a song of sections ---

    /// Once a block: takes the arrangement on again, and a jump asked for,
    /// and moves between a song of one loop and a song of sections where
    /// the song is.
    fn keep_the_plan(&mut self, playing: bool) {
        let was = self.plan.arranged();
        self.update_plan();
        let arranged = self.plan.arranged();
        // A new song (`Controls::reset`): a jump taken for the one before
        // does not move this one.
        let resets = self.controls.sections().resets();
        if resets != self.resets_seen {
            self.resets_seen = resets;
            self.jump = None;
        }
        if let Some(jump) = self.controls.sections().take_jump()
            && arranged
        {
            self.jump = Some(jump);
        }
        if !arranged {
            // Back to a loop (or never anything else): the loop carries on
            // from the step the last one read was going to.
            self.jump = None;
            self.clear_overlay();
            return;
        }
        if !was && playing && self.lead.is_none() {
            // A loop becomes a song of sections where it is: as far into
            // the song as it was into its loop.
            self.song_top = self.read_count.wrapping_sub(self.read_step as u64);
            self.restart_sections();
            self.snap = false;
        }
    }

    /// Works out where every entry of the arrangement starts, from each
    /// section's bars and its loop (its longest pattern, as it plays now).
    fn update_plan(&mut self) {
        let song = self.song_length() as u64;
        let controls = &*self.controls;
        self.plan.update(controls.sections(), |section| {
            (0..TRACKS)
                .map(|track| match controls.playing_length(section, track) {
                    SONG_LENGTH => song,
                    own => own as u64,
                })
                .max()
                .unwrap_or(song)
        });
    }

    /// Nothing held over the controls any more.
    fn clear_overlay(&mut self) {
        if self.overlay.len > 0 {
            self.set_overlay(Overlay::EMPTY);
        }
    }

    /// The song's top moves, from step `count` on (which has been read and
    /// has yet to begin): until then, the old one holds.
    fn move_top(&mut self, count: u64, top: u64) {
        if top == self.song_top {
            return;
        }
        if self.old_top.is_none_or(|(at, _)| at != count) {
            self.old_top = Some((count, self.song_top));
        }
        self.song_top = top;
        // The changes over time are worked out again on that step's sample.
        let at = count as f64;
        let sample = self.sample_of(at);
        if sample < self.automation_due {
            self.automation_due = sample;
            self.automation_count = at;
        }
    }

    /// Where step `count` is in the song: past the end of a song that ends,
    /// `None`.
    fn song_place(&self, count: u64) -> Option<u64> {
        let total = self.plan.total();
        let place = count.wrapping_sub(self.song_top);
        if total == 0 {
            None
        } else if place < total {
            Some(place)
        } else if self.controls.ends() {
            None
        } else {
            Some(place % total)
        }
    }

    /// Where step `count`, about to be read, is in the song, once a jump
    /// waiting for it, the entry going round by itself or the song going
    /// round from its top have moved the top. An engine that follows
    /// another is where its leader's top says.
    fn place_for_read(&mut self, count: u64) -> Option<Place> {
        if self.lead.is_none() {
            let mut jumped = false;
            if let Some((entry, at_once)) = self.jump {
                let here = self
                    .song_place(count)
                    .and_then(|song| self.plan.locate(song));
                let on_bar = here.is_none_or(|at| at.into % STEPS_PER_BAR as u64 == 0);
                if entry >= self.plan.count() {
                    self.jump = None;
                } else if at_once || on_bar {
                    let start = self.plan.start(entry);
                    let room = self.plan.start(entry + 1) - start;
                    let into = match here {
                        Some(at) if at_once => at.into % STEPS_PER_BAR as u64,
                        _ => 0,
                    };
                    self.move_top(count, count.wrapping_sub(start + into.min(room - 1)));
                    self.jump = None;
                    jumped = true;
                }
            }
            if self.controls.holds()
                && !jumped
                && let Some(last) = self.last_entry
                && last < self.plan.count()
                && count.wrapping_sub(self.song_top) >= self.plan.start(last + 1)
            {
                self.move_top(count, count.wrapping_sub(self.plan.start(last)));
            }
            let total = self.plan.total();
            let place = count.wrapping_sub(self.song_top);
            if total > 0 && place >= total && !self.controls.ends() {
                self.move_top(count, self.song_top.wrapping_add(total * (place / total)));
            }
        }
        self.song_place(count)
            .and_then(|song| self.plan.locate(song))
    }

    /// Reads step `count` of a song of sections: from the patterns of the
    /// section it falls in, at its place in the section's loop, and the
    /// bar's mutes. Past the end of a song that ends, nothing.
    fn read_arranged(&mut self, count: u64) {
        if self.lead.is_none() && self.restarts_on(count) {
            self.move_top(count, count);
            self.last_entry = None;
        }
        let mut here = self.place_for_read(count);
        if self.land_notes(count, here.map(|at| at.section)) {
            // What came in may have made a section's loop longer.
            self.update_plan();
            here = self
                .song_place(count)
                .and_then(|song| self.plan.locate(song));
        }
        let place = count as f64;
        let swing = self.incoming_swing.take().unwrap_or(self.swing);
        let Some(at) = here else {
            self.push_report(Report {
                place,
                count,
                step: 0,
                next_step: 0,
                free: 0,
                fill: false,
                at: None,
                end: true,
            });
            self.was_filling = false;
            self.incoming = [None; TRACKS];
            self.last_entry = None;
            self.read_count = count + 1;
            self.read_step = 0;
            self.read_at = self.sample_of(place);
            return;
        };
        let into = at.into as usize;
        let step = at.step();
        let next_step = (step + 1) % at.looped.max(1) as usize;
        // A fill takes over the last steps before the bar line, or before
        // the section ends if that comes first.
        let bar_left = STEPS_PER_BAR - into % STEPS_PER_BAR;
        let to_downbeat = bar_left.min(at.steps.saturating_sub(at.into).max(1) as usize);
        let filling = self.fill_held && to_downbeat <= self.fill_length;
        let landing = self.was_filling && into.is_multiple_of(STEPS_PER_BAR);
        self.was_filling = filling;
        self.push_report(Report {
            place: place + self.swing_delay(into, swing),
            count,
            step,
            next_step,
            free: at.into,
            fill: filling,
            at: Some(at),
            end: false,
        });
        // A new entry: what the one before was holding ends on its bar
        // line, as a part handed over does.
        if at.into == 0 && self.last_entry.is_some() {
            for track in 0..TRACKS {
                self.end_notes_by(track, count);
            }
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            let starts = place + self.track_delay(track, into, swing);
            let drum = !info.kind.is_synth();
            if !drum {
                self.lines[track].push(Waiting::once(starts, Action::StepStarts(count)));
            }
            let notes = match self.controls.held_lane(track) {
                Some(lane) => {
                    let length = if lane == SONG_LENGTH {
                        self.track_loop(at.section, track)
                    } else {
                        lane
                    };
                    self.controls.lane_notes(track, step % length)
                }
                None => {
                    let length = self.track_loop(at.section, track);
                    self.controls
                        .playing_notes(at.section, track, loop_step(step, at.into, length))
                }
            };
            // Muted on its bar or its beat, or the whole song silent there.
            let silent = self
                .controls
                .sections()
                .quiet_at(at.section, track, at.into);
            let take = if drum { 1 } else { NOTES_PER_STEP };
            let replaced = filling && fill::replaces(track);
            let mut written = false;
            for note in notes.into_iter().flatten().take(take) {
                written = true;
                // The dice are thrown whatever stops a note, so that a mute
                // or a fill does not change the rest of the take.
                let plays =
                    note.chance >= 100 || self.dice.unipolar() * 100.0 < f32::from(note.chance);
                if plays && !replaced && !silent {
                    self.lines[track].push(Waiting {
                        place: starts + f64::from(note.nudge) / 100.0,
                        spacing: 1.0 / f64::from(note.repeat.max(1)),
                        times: note.repeat.max(1),
                        done: 0,
                        action: Action::Hit {
                            pitch: note.pitch,
                            velocity: note.velocity,
                            ends: count + u64::from(note.length),
                            tune: 0,
                        },
                    });
                }
            }
            if landing
                && !written
                && !silent
                && let Some(velocity) = fill::landing(track)
            {
                self.push_fill(track, starts, count, FillHit::plain(track, velocity));
            }
        }
        if filling {
            let seed = self.controls.seed();
            let downbeat = count + to_downbeat as u64;
            for hit in fill::step(seed, downbeat, to_downbeat)
                .into_iter()
                .flatten()
            {
                if self
                    .controls
                    .sections()
                    .quiet_at(at.section, hit.track, at.into)
                {
                    continue;
                }
                let starts = place + self.track_delay(hit.track, into, swing);
                self.push_fill(hit.track, starts, count, hit);
            }
        }
        self.incoming = [None; TRACKS];
        self.last_entry = Some(at.entry);
        self.read_count = count + 1;
        self.read_step = next_step;
        self.read_at = self.sample_of(place);
    }

    fn push_report(&mut self, report: Report) {
        match &mut self.reports {
            [first @ None, _] => *first = Some(report),
            [_, second] => *second = Some(report),
        }
    }

    /// The report of step `count` of a song of sections, as it would be
    /// read now, without reading it: for an engine that has just joined
    /// its leader or skipped ahead. `None` for a song of one loop.
    fn quiet_report(&self, count: u64) -> Option<Report> {
        if !self.plan.arranged() {
            return None;
        }
        let Some(at) = self
            .song_place(count)
            .and_then(|song| self.plan.locate(song))
        else {
            return Some(Report {
                place: count as f64,
                count,
                step: 0,
                next_step: 0,
                free: 0,
                fill: false,
                at: None,
                end: true,
            });
        };
        let step = at.step();
        Some(Report {
            place: count as f64 + self.swing_delay(at.into as usize, self.swing),
            count,
            step,
            next_step: (step + 1) % at.looped.max(1) as usize,
            free: at.into,
            fill: false,
            at: Some(at),
            end: false,
        })
    }

    /// Works out the section's changes over time and mutes at sample `now`
    /// (where the transport is), holds the song at them, and when to look
    /// again.
    fn automate(&mut self, now: f64) {
        let count = (self.anchor_count as f64 + (now - self.anchor) / self.samples_per_step)
            .max(self.automation_count)
            .max(0.0);
        // Before a step the top moved on, the old top holds.
        let top = match self.old_top {
            Some((at, old)) if count < at as f64 => old,
            _ => {
                self.old_top = None;
                self.song_top
            }
        };
        let whole = count.floor();
        let total = self.plan.total();
        let place = (whole as u64).wrapping_sub(top);
        let song = if total == 0 {
            None
        } else if place < total {
            Some(place)
        } else if self.controls.ends() {
            None
        } else {
            Some(place % total)
        };
        let Some(at) = song.and_then(|song| self.plan.locate(song)) else {
            self.set_overlay(Overlay::EMPTY);
            self.snap = false;
            self.automation_due = f64::INFINITY;
            return;
        };
        let into = at.into as f64 + (count - whole);
        let tick = TICK / self.samples_per_step;
        let worked =
            self.automation
                .work_out(self.controls.sections(), at.section, into, at.steps, tick);
        let mut next = count + (worked.next - into).max(f64::EPSILON);
        if let Some((at, _)) = self.old_top {
            next = next.min(at as f64);
        }
        self.set_overlay(worked.overlay);
        self.automation_count = next;
        self.automation_due = self.sample_of(next);
    }

    /// The section playing has had its changes written again while it plays
    /// (iteration 16, package E: a hand taking a knob over from its lane, or
    /// letting go of it): they are worked out again on this block's first
    /// sample, not wherever the old ones next had something to do (the next
    /// bar line, for a knob held still). A song file rendered offline never
    /// writes them while it plays, so no render changes.
    fn automate_rewritten(&mut self) {
        if !self.automation_due.is_finite() || !self.automation.rewritten(self.controls.sections())
        {
            return;
        }
        let now = self.position as f64;
        let count = self.anchor_count as f64 + (now - self.anchor) / self.samples_per_step;
        self.automation_count = count.max(0.0);
        self.automation_due = now;
    }

    /// Holds the song at what a section's changes and mutes say, putting
    /// back the controls' values for what they no longer touch.
    fn set_overlay(&mut self, new: Overlay) {
        let old = std::mem::replace(&mut self.overlay, new);
        let mut globals = false;
        let mut tracks = [false; TRACKS];
        let mut moved = |target: Target| match target {
            Target::Global(_) => globals = true,
            Target::Track { track, .. } => tracks[track] = true,
        };
        for &(target, value) in &old.items[..old.len] {
            if new.get(target) != Some(value) {
                moved(target);
            }
        }
        for &(target, value) in &new.items[..new.len] {
            if old.get(target) != Some(value) {
                moved(target);
            }
        }
        if globals {
            self.targets = self.bases;
            for (index, value) in self.overlay.globals() {
                self.targets[index] = value;
            }
            self.derive_globals();
            self.retime_globals();
        }
        // A beat of silence holds the master's output at nothing.
        self.hush_to = if self.overlay.silent { 0.0 } else { 1.0 };
        // On a start there was nothing to glide from: what a section holds
        // is there from its first sample.
        if std::mem::take(&mut self.snap) {
            self.hush = self.hush_to;
            for (index, _) in self.overlay.globals() {
                self.smoothed[index] = self.targets[index];
            }
        }
        for track in (0..TRACKS).filter(|track| tracks[*track]) {
            let channel = &mut self.channels[track];
            let was_muted = channel.muted();
            channel.params = channel.base;
            for (param, value) in self.overlay.of_track(track) {
                channel.params[param] = value;
            }
            channel.configure(self.samples_per_step);
            // Back from a muted bar with nothing ringing: at full at once,
            // so that the downbeat keeps its edge; in a section with mutes on
            // beats, over a faint tail too (a kick out for one beat, its
            // last hit a beat before; elsewhere as it always was). And back
            // from a beat of silence whatever rings: the master comes back
            // over a millisecond, which smooths any jump.
            let faint = old.by_beat && channel.ringing() < RINGS_ON;
            let quiet = channel.voices() == 0 || faint;
            if was_muted && !channel.muted() && (quiet || old.silent) {
                channel.level = channel.level_target;
            }
        }
    }

    fn push_fill(&mut self, track: usize, starts: f64, count: u64, hit: FillHit) {
        let times = hit.repeat.max(1);
        self.lines[track].push(Waiting {
            place: starts,
            spacing: 1.0 / f64::from(times),
            times,
            done: 0,
            action: Action::Hit {
                pitch: 60,
                velocity: hit.velocity,
                ends: count + 1,
                tune: hit.tune,
            },
        });
    }

    /// A step starts sounding, by the song's swing: it becomes the step that
    /// is reported, and the synths' tempo-locked LFOs are lined up with it.
    fn start_step(&mut self, report: Report) {
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.sync_lfo(report.place);
            }
        }
        self.current = Some(report);
    }

    fn act(&mut self, track: usize, action: Action) {
        match action {
            Action::StepStarts(count) => {
                if let Sound::Synth(synth) = &mut self.channels[track].sound {
                    synth.release_due(count);
                }
            }
            Action::Hit {
                pitch,
                velocity,
                ends,
                tune,
            } => self.play(track, pitch, velocity, Ends::AtStep(ends), f32::from(tune)),
        }
    }

    /// `tune` moves a drum hit up or down by that many semitones (the fill's
    /// toms), on top of what its pitch says (`drum_tune`: a note's own tune
    /// on a drum, iteration 16's package D).
    fn play(&mut self, track: usize, pitch: u8, velocity: u8, ends: Ends, tune: f32) {
        let tune = tune + f32::from(drum_tune(pitch));
        let channel = &mut self.channels[track];
        if channel.pristine {
            channel.pristine = false;
            channel.echo = channel.params[mix::ECHO];
            channel.reverb = channel.params[mix::REVERB];
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.wake();
            }
        }
        let gain = hit_gain(velocity, channel.params[mix::VEL_AMP]);
        match &mut channel.sound {
            Sound::Kick(kick) => kick.trigger(gain, tune),
            Sound::Snare(snare) => snare.trigger(gain, tune),
            Sound::Clap(clap) => clap.trigger(gain, tune),
            Sound::Hat(hat) => hat.trigger(gain, tune),
            Sound::Cymbal(cymbal) => cymbal.trigger(gain, tune),
            Sound::Synth(synth) => synth.note_on(pitch, velocity, ends),
        }
        channel.last_note = pitch.min(127) as i8;
        // A track that is muted is not heard, and neither is what it does
        // to the others.
        if channel.muted() {
            return;
        }
        // Nor does a kick the stage has muted, or a kick of the side not
        // heard, push the others down.
        let strip_muted = self.target_index(strip_param(strip_of(track), strip::MUTE)) >= 0.5;
        if TRACK_TABLE[track].ducks && !strip_muted && side_of(track) == self.side {
            self.duck_peak = self.duck_peak.max(gain);
        }
        if let Some(choked) = self.chokes[track]
            && let Sound::Hat(hat) = &mut self.channels[choked].sound
        {
            hat.choke();
        }
    }

    fn play_live(&mut self, event: LiveEvent) {
        match event {
            LiveEvent::NoteOn {
                track,
                pitch,
                velocity,
            } if track < TRACKS => {
                self.play(track, pitch, velocity, Ends::OnNoteOff, 0.0);
            }
            LiveEvent::NoteOff { track, pitch } if track < TRACKS => {
                if let Sound::Synth(synth) = &mut self.channels[track].sound {
                    synth.note_off(pitch);
                }
            }
            LiveEvent::Timed {
                track,
                pitch,
                velocity,
                steps,
            } if track < TRACKS => {
                let ends = match &self.channels[track].sound {
                    Sound::Synth(synth) => synth.after_steps(steps, self.samples_per_step),
                    _ => Ends::OnNoteOff,
                };
                self.play(track, pitch, velocity, ends, 0.0);
            }
            LiveEvent::RollOn {
                track,
                pitch,
                velocity,
            } if track < TRACKS => {
                let roll = &mut self.rolls[track];
                // A roll that is already going keeps its place in time.
                roll.fresh = roll.fresh || !roll.on;
                roll.on = true;
                roll.pitch = pitch;
                roll.velocity = velocity;
            }
            LiveEvent::RollOff { track } if track < TRACKS => {
                self.rolls[track].on = false;
            }
            LiveEvent::AllOff => {
                for channel in &mut self.channels {
                    if let Sound::Synth(synth) = &mut channel.sound {
                        synth.release_all();
                    }
                }
                for roll in &mut self.rolls {
                    roll.on = false;
                }
            }
            _ => {}
        }
    }

    /// Lines up rolls that have just begun, or whose rate has been turned,
    /// with the song. While the transport runs a roll plays on the lines of
    /// an even grid counted from the transport's start, beginning with the
    /// first line that is not already past. While it is stopped it begins
    /// at once.
    fn aim_rolls(&mut self, playing: bool, spacing: f64) {
        let now = self.position as f64;
        let place = self.anchor_count as f64 + (now - self.anchor) / self.samples_per_step;
        for track in 0..TRACKS {
            let roll = self.rolls[track];
            if !roll.on || (!roll.fresh && roll.spacing == spacing) {
                continue;
            }
            // Worked out roughly, then stepped to the exact line.
            let mut line = (place / spacing).floor() as i64 - 1;
            while playing && self.sample_of(line as f64 * spacing) < now {
                line += 1;
            }
            self.rolls[track] = Roll {
                spacing,
                line,
                free_at: if roll.fresh {
                    self.clock as f64
                } else {
                    roll.free_at
                },
                fresh: false,
                ..roll
            };
        }
    }

    fn play_roll(&mut self, track: usize) {
        let roll = self.rolls[track];
        let ends = match &self.channels[track].sound {
            Sound::Synth(synth) => {
                synth.after_samples(roll.spacing * ROLL_GATE * self.samples_per_step)
            }
            _ => Ends::OnNoteOff,
        };
        self.play(track, roll.pitch, roll.velocity, ends, 0.0);
    }

    /// The transport stopped or started again: every note the pattern was
    /// holding lets go, and what it had coming is forgotten.
    fn release_pattern(&mut self) {
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.release_pattern();
            }
        }
        for line in &mut self.lines {
            line.len = 0;
        }
        self.reports = [None; 2];
        self.was_filling = false;
    }

    /// Where the song is inside the current beat. It follows the even,
    /// unswung clock, so it runs smoothly however the steps are swung.
    fn beat_phase(&self) -> f32 {
        let Some(report) = &self.current else {
            return 0.0;
        };
        let next_origin = self.sample_of((report.count + 1) as f64);
        let to_next = (next_origin - self.position as f64) / self.samples_per_step;
        let steps = report.next_step as f64 - to_next;
        let beats = (steps / STEPS_PER_BEAT as f64).rem_euclid(1.0);
        // Rounding to f32 could land exactly on 1.
        (beats as f32).min(1.0 - f32::EPSILON)
    }
}
