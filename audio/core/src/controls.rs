//! The thread-safe half of the engine: everything another thread may set or read.

use std::sync::atomic::{AtomicBool, AtomicI8, AtomicI32, AtomicU32, AtomicU64, Ordering};

/// Steps in a bar. A step is a sixteenth note.
pub const STEPS: usize = 16;
pub const STEPS_PER_BEAT: usize = 4;
/// Value of a step that plays nothing.
pub const REST: i8 = -1;

const MIN_TEMPO: f32 = 20.0;
const MAX_TEMPO: f32 = 300.0;
const DEFAULT_TEMPO: f32 = 120.0;
const NO_STEP: i32 = -1;
const NO_TRIGGER: i32 = -1;

// Nothing here needs ordering between fields: each value stands on its own.
const ORDER: Ordering = Ordering::Relaxed;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Track {
    Kick,
    Snare,
    Hat,
    Bass,
    Lead,
}

impl Track {
    pub const ALL: [Track; 5] = [
        Track::Kick,
        Track::Snare,
        Track::Hat,
        Track::Bass,
        Track::Lead,
    ];
    pub const COUNT: usize = Track::ALL.len();

    pub fn from_index(index: usize) -> Option<Track> {
        Track::ALL.get(index).copied()
    }

    /// Melodic tracks play the MIDI note stored in a step. Drum tracks play
    /// the same sound whatever the value.
    pub fn is_melodic(self) -> bool {
        matches!(self, Track::Bass | Track::Lead)
    }

    /// The parameter holding this track's volume.
    pub fn level_param(self) -> Param {
        match self {
            Track::Kick => Param::KickLevel,
            Track::Snare => Param::SnareLevel,
            Track::Hat => Param::HatLevel,
            Track::Bass => Param::BassLevel,
            Track::Lead => Param::LeadLevel,
        }
    }
}

/// A continuous parameter. Values are clamped to [`Param::range`] when set.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Param {
    /// Cutoff of the low-pass filter over the whole mix, in Hz.
    Cutoff,
    /// Resonance of that filter, 0 (none) to 1 (close to self-oscillation).
    Resonance,
    /// The held effect: at 0.5 and above the output stutters on a short loop
    /// of what was just playing.
    Fx,
    /// How much of the lead is sent into the echo, 0 to 1.
    Delay,
    /// How far the kick pushes the bass and lead down each time it hits.
    Duck,
    KickLevel,
    SnareLevel,
    HatLevel,
    BassLevel,
    LeadLevel,
}

impl Param {
    pub const ALL: [Param; 10] = [
        Param::Cutoff,
        Param::Resonance,
        Param::Fx,
        Param::Delay,
        Param::Duck,
        Param::KickLevel,
        Param::SnareLevel,
        Param::HatLevel,
        Param::BassLevel,
        Param::LeadLevel,
    ];

    pub fn name(self) -> &'static str {
        match self {
            Param::Cutoff => "cutoff",
            Param::Resonance => "resonance",
            Param::Fx => "fx",
            Param::Delay => "delay",
            Param::Duck => "duck",
            Param::KickLevel => "kick_level",
            Param::SnareLevel => "snare_level",
            Param::HatLevel => "hat_level",
            Param::BassLevel => "bass_level",
            Param::LeadLevel => "lead_level",
        }
    }

    pub fn from_name(name: &str) -> Option<Param> {
        Param::ALL.into_iter().find(|param| param.name() == name)
    }

    pub fn range(self) -> (f32, f32) {
        match self {
            Param::Cutoff => (60.0, 18_000.0),
            _ => (0.0, 1.0),
        }
    }

    pub fn default(self) -> f32 {
        match self {
            Param::Cutoff => 18_000.0,
            Param::Resonance => 0.2,
            Param::Fx => 0.0,
            Param::Delay => 0.35,
            Param::Duck => 0.5,
            Param::KickLevel => 0.9,
            Param::SnareLevel => 0.5,
            Param::HatLevel => 0.3,
            Param::BassLevel => 0.5,
            Param::LeadLevel => 0.36,
        }
    }
}

/// What the engine was doing at the end of the last block it rendered.
///
/// Fields are read one by one, so two of them may come from neighbouring
/// blocks. That is fine for visuals and not meant for anything stricter.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Snapshot {
    pub playing: bool,
    /// The step currently sounding, or `None` while stopped.
    pub step: Option<usize>,
    /// Position inside the current beat, 0 up to (not including) 1.
    pub beat_phase: f32,
    /// Envelope of each track after its level, 0 to 1, indexed by [`Track`].
    pub levels: [f32; Track::COUNT],
    /// The MIDI note each track last played, indexed by [`Track`]. `None`
    /// until it has played one.
    pub notes: [Option<u8>; Track::COUNT],
    /// The cutoff actually applied, in Hz, after smoothing.
    pub cutoff: f32,
    /// How far the held effect has taken over the output, 0 to 1.
    pub fx: f32,
    /// Total stereo frames rendered since the engine was created.
    pub frames_rendered: u64,
    /// Size in frames of the last block the host asked for. Everything above
    /// is only as fresh as one block.
    pub block_frames: u32,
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
    tempo: AtomicF32,
    params: [AtomicF32; Param::ALL.len()],
    steps: [[AtomicI8; STEPS]; Track::COUNT],
    /// A note to play at once, outside the pattern. Taken by the engine.
    triggers: [AtomicI32; Track::COUNT],

    // Written by the engine, read by everyone else.
    step: AtomicI32,
    beat_phase: AtomicF32,
    levels: [AtomicF32; Track::COUNT],
    notes: [AtomicI8; Track::COUNT],
    cutoff: AtomicF32,
    fx: AtomicF32,
    frames_rendered: AtomicU64,
    block_frames: AtomicU32,
}

impl Default for Controls {
    fn default() -> Self {
        Self::new()
    }
}

impl Controls {
    /// Stopped, 120 BPM, default parameters, empty patterns.
    pub fn new() -> Self {
        Self {
            playing: AtomicBool::new(false),
            tempo: AtomicF32::new(DEFAULT_TEMPO),
            params: Param::ALL.map(|param| AtomicF32::new(param.default())),
            steps: std::array::from_fn(|_| std::array::from_fn(|_| AtomicI8::new(REST))),
            triggers: std::array::from_fn(|_| AtomicI32::new(NO_TRIGGER)),
            step: AtomicI32::new(NO_STEP),
            beat_phase: AtomicF32::new(0.0),
            levels: std::array::from_fn(|_| AtomicF32::new(0.0)),
            notes: std::array::from_fn(|_| AtomicI8::new(REST)),
            cutoff: AtomicF32::new(Param::Cutoff.default()),
            fx: AtomicF32::new(0.0),
            frames_rendered: AtomicU64::new(0),
            block_frames: AtomicU32::new(0),
        }
    }

    /// Starting always begins at step 0. It takes effect at the engine's next block.
    pub fn set_playing(&self, playing: bool) {
        self.playing.store(playing, ORDER);
    }

    pub fn is_playing(&self) -> bool {
        self.playing.load(ORDER)
    }

    /// Tempo in beats per minute, clamped to 20..=300. Applies from the next step.
    pub fn set_tempo(&self, bpm: f32) {
        if bpm.is_finite() {
            self.tempo.set(bpm.clamp(MIN_TEMPO, MAX_TEMPO));
        }
    }

    pub fn tempo(&self) -> f32 {
        self.tempo.get()
    }

    pub fn set_param(&self, param: Param, value: f32) {
        if value.is_finite() {
            let (min, max) = param.range();
            self.params[param as usize].set(value.clamp(min, max));
        }
    }

    pub fn param(&self, param: Param) -> f32 {
        self.params[param as usize].get()
    }

    /// Sets one step of a track's pattern. `None` is a rest. For melodic
    /// tracks the value is a MIDI note number (69 is A 440 Hz); drum tracks
    /// hit on any value. Steps outside the bar are ignored.
    pub fn set_step(&self, track: Track, step: usize, note: Option<u8>) {
        if let Some(slot) = self.steps[track as usize].get(step) {
            slot.store(note.map_or(REST, |note| note.min(127) as i8), ORDER);
        }
    }

    pub fn step(&self, track: Track, step: usize) -> Option<u8> {
        let value = self.steps[track as usize].get(step)?.load(ORDER);
        (value != REST).then_some(value as u8)
    }

    /// Plays a track once, now, whether or not the transport is running: the
    /// sound a pad makes when you tap it. Heard from the engine's next block.
    pub fn trigger(&self, track: Track, note: u8) {
        self.triggers[track as usize].store(i32::from(note.min(127)), ORDER);
    }

    pub(crate) fn take_trigger(&self, track: Track) -> Option<u8> {
        let note = self.triggers[track as usize].swap(NO_TRIGGER, ORDER);
        u8::try_from(note).ok()
    }

    pub fn snapshot(&self) -> Snapshot {
        let step = self.step.load(ORDER);
        Snapshot {
            playing: self.is_playing(),
            step: (step != NO_STEP).then_some(step as usize),
            beat_phase: self.beat_phase.get(),
            levels: std::array::from_fn(|track| self.levels[track].get()),
            notes: std::array::from_fn(|track| {
                let note = self.notes[track].load(ORDER);
                (note != REST).then_some(note as u8)
            }),
            cutoff: self.cutoff.get(),
            fx: self.fx.get(),
            frames_rendered: self.frames_rendered.load(ORDER),
            block_frames: self.block_frames.load(ORDER),
        }
    }

    /// Called by the engine once per rendered block.
    pub(crate) fn publish(&self, state: &Published) {
        self.step
            .store(state.step.map_or(NO_STEP, |step| step as i32), ORDER);
        self.beat_phase.set(state.beat_phase);
        for track in 0..Track::COUNT {
            self.levels[track].set(state.levels[track]);
            self.notes[track].store(state.notes[track], ORDER);
        }
        self.cutoff.set(state.cutoff);
        self.fx.set(state.fx);
        self.frames_rendered.fetch_add(state.frames, ORDER);
        self.block_frames
            .store(u32::try_from(state.frames).unwrap_or(u32::MAX), ORDER);
    }
}

pub(crate) struct Published {
    pub step: Option<usize>,
    pub beat_phase: f32,
    pub levels: [f32; Track::COUNT],
    /// MIDI note or [`REST`].
    pub notes: [i8; Track::COUNT],
    pub cutoff: f32,
    pub fx: f32,
    pub frames: u64,
}
