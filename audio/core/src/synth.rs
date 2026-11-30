//! The polyphonic synth every melodic track is an instance of.
//!
//! A voice is two oscillators (the second can bend the phase of the first,
//! which is two-operator FM), a low-pass filter with its own envelope, and a
//! loudness envelope. The track has one LFO shared by its voices.
//!
//! Anything costly that moves slowly (the filter's coefficients, the LFO, the
//! pitch) is worked out every few samples rather than every sample. That
//! clock counts samples since the engine was made, so the result does not
//! depend on how the output is chopped into blocks.
//!
//! Either oscillator can be the wavetable instead of a plain shape (see
//! `wavetable.rs`). Then both read the track's table at a position of their
//! voice's own, which an envelope, the velocity and a second LFO (the
//! track's, like the first) move, and the first can be a stack of detuned
//! copies spread across the stereo field (unison). A voice spread like that
//! is filtered on each side. A track whose oscillators are both plain
//! shapes goes the way it always went, and sounds exactly as it did.
//!
//! Since iteration 16 (package A) the filter can be of another kind (a high
//! pass, a band pass, a notch, at 12 or 24 dB, or a vowel: see
//! `voice_filter.rs`), and each voice can be driven into a curve before its
//! filter or after it (`drive.rs`). At the low pass of 12 dB and no drive, a
//! voice goes exactly the way it went before.
//!
//! Since package B every envelope can wait before it rises and hold at its
//! top, and each voice can be moved by itself (`motion.rs`): an LFO of its
//! own that starts with its note, a second LFO, a second envelope and a
//! matrix that routes them, the velocity, the key and a random number to its
//! pitch, cutoff, resonance, level, place and wavetable; the filter's
//! envelope reaching by velocity, and the 303's accent. All of that is
//! worked out on the slow clock, as the voices' pitch and filter always
//! were; with none of it turned on, the voices are worked out exactly as
//! before.
//!
//! Since package C the first oscillator has a pitch of its own, as the
//! second always had; either oscillator can be a stack of detuned copies
//! (unison) whatever its wave, the first by `wave_unison` (which was the
//! wavetable's alone), the second by `osc2_unison`; a sub oscillator sounds
//! an octave or two under the note; the second oscillator can read a table
//! of its own; the wavetable's position follows the key and can snap to its
//! frames. A voice with a stack of a plain wave or of the second
//! oscillator, the sub or the second table goes a way of its own
//! (`Voice::tick_rich`, its state beside the voices in `Synth::stacks`);
//! without them the voices go the ways they went. The first's pitch and the
//! position's key tracking and snap are worked out on the slow clock.

use std::f32::consts::TAU;

use crate::drive::{Drive, DriveConfig, Gains};
use crate::drums::SILENCE;
use crate::filter::{Noise, decay_per_sample, flush, glide, pan_gains};
use crate::motion::{
    FROM_ENV2, FROM_FILTER_ENV, FROM_KEY, FROM_LFO1, FROM_LFO2, FROM_RANDOM, FROM_VELOCITY, LfoSet,
    Routes, SMOOTH, SOURCES, TARGETS, TO_CUTOFF, TO_DETUNE, TO_LEVEL, TO_LFO1_DEPTH, TO_OSC1,
    TO_OSC2, TO_PAN, TO_PITCH, TO_RESONANCE, TO_SUB, TO_WAVE, Wobble, key_of, lfo_timing,
    lfo_value,
};
use crate::params::{MAX_UNISON, MOTION_COUNT, SynthParam, WAVETABLE_SHAPE, mix, mod_source};
use crate::voice_filter::{Kind as FilterKind, Memory, Mode, Tuning};
use crate::wavetable::{Bank, LEVELS, Table, level_for, snapped};

/// How many notes one track can sound at once. One more steals a voice.
pub const VOICES: usize = 12;

/// Samples between updates of the slow-moving parts of a voice.
const CONTROL_INTERVAL: u32 = 8;
/// How quickly a turned cutoff knob is followed.
const CUTOFF_GLIDE_SECONDS: f32 = 0.01;
/// How quickly tremolo may move the volume, so a square LFO does not click.
const TREMOLO_GLIDE_SECONDS: f32 = 0.002;
/// How far the softest note closes the filter at full `vel_tone`, in octaves.
const VELOCITY_OCTAVES: f32 = 3.0;
/// Anything below this is removed from the track's output. FM can leave the
/// waveform lopsided, which would otherwise sit in the mix as a slow, silent
/// push on the speakers and eat headroom.
const RUMBLE_BELOW_HZ: f32 = 18.0;
/// How far apart, in cycles, neighbouring voices start: the golden ratio,
/// which never brings two of them close together.
const PHASE_SPREAD: f32 = 0.618_034;
/// The same for the copies of a unison stack: the fraction of the square
/// root of two, which keeps clear of the golden ratio's steps.
const UNISON_SPREAD: f32 = 0.414_213_56;
/// Where each voice sits from left (-1) to right (1) at full spread. The
/// first voice is in the middle, so a line of single notes stays there, and
/// the rest alternate sides, so a chord opens out evenly.
const VOICE_PLACES: [f32; VOICES] = [
    0.0, -1.0, 1.0, -0.5, 0.5, -0.75, 0.75, -0.25, 0.25, -0.9, 0.9, 0.6,
];
/// The tine is left out when it would land this close to the highest
/// frequency the sample rate can carry, where it would fold back down.
const TINE_LIMIT: f32 = 0.45;
/// The chorus reads this far behind the sound on the left and on the right,
/// give or take its sweep. Different distances, so the two sides are never
/// the same.
const CHORUS_SECONDS: [f32; 2] = [0.012, 0.017];
/// How far the chorus bends the pitch at the top of its sweep: about a
/// sixth of a semitone, whatever its rate.
const CHORUS_DETUNE: f32 = 0.009;
/// The sweep never reaches further than this either side.
const CHORUS_MAX_SWEEP_SECONDS: f32 = 0.006;
/// How much of the plain sound gives way to the copy at full chorus.
const CHORUS_DRY_LOSS: f32 = 0.3;
/// How quickly a turned chorus knob is followed.
const CHORUS_GLIDE_SECONDS: f32 = 0.02;
/// The note the filter's key tracking pivots around (middle C).
const KEY_CENTRE: f32 = 60.0;
/// A slide is an exponential approach to the new note. `glide` is the time
/// it takes to get this much of the way: 95%, three time constants.
const GLIDE_TIME_CONSTANTS: f32 = 3.0;
/// A slide closer than this to its note, in octaves, has arrived.
const GLIDE_DONE_OCTAVES: f32 = 1.0e-4;
/// How quickly a turned drive knob is followed.
const DRIVE_GLIDE_SECONDS: f32 = 0.01;
/// How long a wavetable's position snapped to its frames takes from one
/// frame to the next (iteration 16, package C): at once to the ear, slow
/// enough that the change of wave makes no click.
const SNAP_SECONDS: f32 = 0.001;
/// The accent at full (iteration 16, package B): how many octaves further an
/// accented note's filter envelope reaches, and how much of its decay it
/// takes away (three quarters: it falls four times as fast).
const ACCENT_OCTAVES: f32 = 3.0;
const ACCENT_SHORTER: f32 = 0.75;

const SINE: u8 = 0;
const TRIANGLE: u8 = 1;
const SAW: u8 = 2;
const SQUARE: u8 = 3;

fn note_to_hz(note: u8) -> f32 {
    440.0 * ((f32::from(note) - 69.0) / 12.0).exp2()
}

fn wrap(phase: f32) -> f32 {
    phase - phase.floor()
}

/// The first oscillator's pitch as a multiple of the note's: its own (1 at
/// its knobs' defaults), and what the matrix adds to it (iteration 16,
/// package C).
#[inline]
fn first_ratio(config: &Config, moved: &[f32; TARGETS]) -> f32 {
    if moved[TO_OSC1] != 0.0 {
        config.ratio1 * (moved[TO_OSC1] / 12.0).exp2()
    } else {
        config.ratio1
    }
}

/// One sample of a stack of copies of a wave (`read`: the wave at a phase,
/// with the copy's phase step for its edges): each copy's phase moved on by
/// its step, read where the push (FM) puts it, and spread to its side.
/// Returns the two sides and the copies' plain sum.
#[inline(always)]
fn stack_of(
    read: impl Fn(f32, f32) -> f32,
    phases: &mut [f32],
    steps: &[f32],
    pans: &[[f32; 2]],
    push: f32,
) -> ([f32; 2], f32) {
    let mut sides = [0.0; 2];
    let mut sum = 0.0;
    for ((phase, step), pan) in phases.iter_mut().zip(steps).zip(pans) {
        *phase = wrap(*phase + step);
        let sample = read(wrap(*phase + push), *step);
        sides[0] += sample * pan[0];
        sides[1] += sample * pan[1];
        sum += sample;
    }
    (sides, sum)
}

/// A stack of a plain wave, its shape chosen once for all the copies.
#[inline(always)]
fn plain_stack(
    shape: u8,
    phases: &mut [f32],
    steps: &[f32],
    pans: &[[f32; 2]],
    push: f32,
) -> ([f32; 2], f32) {
    match shape {
        SINE => stack_of(|phase, _| (phase * TAU).sin(), phases, steps, pans, push),
        TRIANGLE => stack_of(
            |phase, step| oscillator(TRIANGLE, phase, step),
            phases,
            steps,
            pans,
            push,
        ),
        SAW => stack_of(
            |phase, step| oscillator(SAW, phase, step),
            phases,
            steps,
            pans,
            push,
        ),
        _ => stack_of(
            |phase, step| oscillator(SQUARE, phase, step),
            phases,
            steps,
            pans,
            push,
        ),
    }
}

/// Rounds off a jump in a waveform so it does not alias. `t` is the phase and
/// `dt` the phase step, both in cycles.
pub(crate) fn poly_blep(t: f32, dt: f32) -> f32 {
    if dt <= 0.0 {
        0.0
    } else if t < dt {
        let x = t / dt;
        2.0 * x - x * x - 1.0
    } else if t > 1.0 - dt {
        let x = (t - 1.0) / dt;
        x * x + 2.0 * x + 1.0
    } else {
        0.0
    }
}

/// One sample of an oscillator. Every shape starts at zero and rises, except
/// the square, which starts high.
fn oscillator(shape: u8, phase: f32, step: f32) -> f32 {
    match shape {
        SINE => (phase * TAU).sin(),
        TRIANGLE => 1.0 - 4.0 * (wrap(phase + 0.25) - 0.5).abs(),
        SAW => {
            // Shifted half a cycle so it starts at zero.
            let phase = wrap(phase + 0.5);
            2.0 * phase - 1.0 - poly_blep(phase, step)
        }
        _ => {
            let naive = if phase < 0.5 { 1.0 } else { -1.0 };
            naive + poly_blep(phase, step) - poly_blep(wrap(phase + 0.5), step)
        }
    }
}

/// When a sounding note lets go.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Ends {
    /// When the sequencer reaches this step, counted from the transport's start.
    AtStep(u64),
    /// When the synth's own sample clock reaches this.
    AtSample(u64),
    /// When its key comes back up.
    OnNoteOff,
}

/// The stages of an envelope. The waits of iteration 16's package B come
/// after the four it always had, which keep their places: an envelope with
/// no wait is worked out as before.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Stage {
    Idle,
    Attack,
    /// Falling to the sustain level, and then holding it.
    Decay,
    Release,
    /// Waiting to rise, where it was (iteration 16, package B).
    Delay,
    /// At the top, before it falls.
    Hold,
}

/// The timing of an attack-decay-sustain-release envelope, with a delay
/// before it and a hold at its top (in ticks: samples, or the slow clock's
/// for an envelope worked out on it).
#[derive(Clone, Copy, Debug)]
struct EnvShape {
    attack_step: f32,
    decay: f32,
    sustain: f32,
    release: f32,
    delay: u32,
    hold: u32,
}

impl EnvShape {
    fn new(attack: f32, decay: f32, sustain: f32, release: f32, sample_rate: f32) -> Self {
        Self {
            attack_step: 1.0 / (attack * sample_rate).max(1.0),
            decay: decay_per_sample(decay, sample_rate),
            sustain,
            release: decay_per_sample(release, sample_rate),
            delay: 0,
            hold: 0,
        }
    }

    /// The same, waiting `delay` seconds before it rises and holding `hold`
    /// at its top.
    fn waiting(self, delay: f32, hold: f32, sample_rate: f32) -> Self {
        Self {
            delay: (delay.max(0.0) * sample_rate).round() as u32,
            hold: (hold.max(0.0) * sample_rate).round() as u32,
            ..self
        }
    }
}

#[derive(Clone, Copy, Debug)]
struct Envelope {
    level: f32,
    stage: Stage,
    /// Ticks left of its delay or its hold.
    wait: u32,
}

impl Envelope {
    const IDLE: Envelope = Envelope {
        level: 0.0,
        stage: Stage::Idle,
        wait: 0,
    };

    /// Rises from wherever it is, so retriggering a sounding voice does not
    /// click; after its delay, if it has one, holding where it was.
    fn gate_on(&mut self, shape: &EnvShape) {
        if shape.delay > 0 {
            self.stage = Stage::Delay;
            self.wait = shape.delay;
        } else {
            self.stage = Stage::Attack;
        }
    }

    fn gate_off(&mut self) {
        if self.stage != Stage::Idle {
            self.stage = Stage::Release;
        }
    }

    fn tick(&mut self, shape: &EnvShape) -> f32 {
        match self.stage {
            Stage::Idle => {}
            Stage::Attack => {
                self.level += shape.attack_step;
                if self.level >= 1.0 {
                    self.level = 1.0;
                    self.stage = Stage::Decay;
                    if shape.hold > 0 {
                        self.hold(shape);
                    }
                }
            }
            Stage::Delay | Stage::Hold => self.wait_on(),
            Stage::Decay => {
                self.level = shape.sustain + (self.level - shape.sustain) * shape.decay;
                if self.level < SILENCE {
                    // Nothing left to sustain: a pluck that has rung out.
                    *self = Self::IDLE;
                }
            }
            Stage::Release => {
                self.level *= shape.release;
                if self.level < SILENCE {
                    *self = Self::IDLE;
                }
            }
        }
        self.level
    }

    /// At the top: held there for the shape's hold before it falls.
    #[cold]
    #[inline(never)]
    fn hold(&mut self, shape: &EnvShape) {
        self.stage = Stage::Hold;
        self.wait = shape.hold;
    }

    /// A tick of a delay or a hold: on to the attack, or the decay, when it
    /// is over. Kept out of the way of the stages every note goes through.
    #[cold]
    #[inline(never)]
    fn wait_on(&mut self) {
        self.wait = self.wait.saturating_sub(1);
        if self.wait == 0 {
            self.stage = if self.stage == Stage::Delay {
                Stage::Attack
            } else {
                Stage::Decay
            };
        }
    }
}

/// The track's parameters, turned into what the voices compute with. Rebuilt
/// once per block.
#[derive(Clone, Copy, Debug)]
struct Config {
    vel_amp: f32,
    vel_tone: f32,
    shapes: [u8; 2],
    levels: [f32; 2],
    /// Pitch of the second oscillator as a multiple of the note's.
    ratio: f32,
    /// The first's (iteration 16, package C; 1 as it always was).
    ratio1: f32,
    fm: f32,
    fm_env: f32,
    fm_decay: f32,
    noise: f32,
    tine: f32,
    /// Pitch of the tine as a multiple of the note's.
    tine_ratio: f32,
    tine_decay: f32,
    /// How much of a slide is left after each slow tick, or 0 for none.
    glide: f32,
    spread: f32,
    chorus: f32,
    /// Chorus cycles per sample, and how far it sweeps, in samples.
    chorus_step: f32,
    chorus_sweep: f32,
    cutoff: f32,
    resonance: f32,
    filter_env: f32,
    filter_key: f32,
    /// What kind of filter (the low pass of 12 dB is the classic one).
    filter_mode: Mode,
    drive: DriveConfig,
    /// The low pass of 12 dB, no drive and no voice's level moved: the
    /// synth as it was before iteration 16, which its voices play by a path
    /// of its own.
    classic: bool,
    filter: EnvShape,
    amp: EnvShape,
    lfo_shape: u8,
    /// LFO cycles per sample.
    lfo_step: f32,
    /// Length of one LFO cycle in steps, when it is locked to the song.
    lfo_sync: Option<f64>,
    lfo_pitch: f32,
    lfo_filter: f32,
    lfo_amp: f32,
    lfo_pan: f32,
    /// What the LFO does to the whole track's level and place: its own
    /// knobs, unless it is worked out voice by voice (then each voice's
    /// level and place are moved, and the track's not at all).
    track_amp: f32,
    track_pan: f32,
    wave: WaveConfig,
    motion: MotionConfig,
    /// The stacks and the sub (iteration 16, package C).
    stacks: StackConfig,
}

/// A stack of copies of an oscillator (unison): how many, each one's pitch
/// as a multiple of the note's, its left and right gains, and where it is
/// from the flattest (-1) to the sharpest (1), for a detune that the matrix
/// moves voice by voice.
#[derive(Clone, Copy, Debug)]
struct Unison {
    count: usize,
    ratios: [f32; MAX_UNISON],
    pans: [[f32; 2]; MAX_UNISON],
    spreads: [f32; MAX_UNISON],
    /// How far the outermost copies are from the note, in cents.
    detune: f32,
    /// Keeps a stack about as loud as one copy.
    gain: f32,
    /// The highest of the ratios, which decides how rich a level a
    /// wavetable stack reads.
    highest: f32,
    /// Whether it comes out different on each side.
    stereo: bool,
}

impl Unison {
    /// `count` copies (1 is a single one), the outermost `detune` cents
    /// either side of the note, spread `width` across the stereo field: the
    /// wavetable's stack of N3, made the same way for any wave.
    fn new(count: usize, detune: f32, width: f32) -> Self {
        let mut ratios = [1.0; MAX_UNISON];
        let mut pans = [[1.0; 2]; MAX_UNISON];
        let mut spreads = [0.0; MAX_UNISON];
        if count > 1 {
            let last = (count - 1) as f32;
            for copy in 0..count {
                // Evenly from the flattest to the sharpest.
                let spread = 2.0 * copy as f32 / last - 1.0;
                spreads[copy] = spread;
                ratios[copy] = (detune * spread / 1_200.0).exp2();
                // Each pair of copies the same distance from the note goes
                // to opposite sides, the sharper one right in one pair and
                // left in the next, so that the sides are as rich as each
                // other and no side is the sharp one.
                let pair = (2 * copy).abs_diff(count - 1).saturating_sub(1) / 2;
                let side = if pair % 2 == 0 { 1.0 } else { -1.0 };
                pans[copy] = pan_gains(width * spread * side);
            }
        }
        Self {
            count,
            ratios,
            pans,
            spreads,
            detune,
            gain: 1.0 / (count as f32).sqrt(),
            highest: ratios[..count].iter().copied().fold(1.0, f32::max),
            stereo: count > 1 && width > 0.0,
        }
    }
}

/// The table the second oscillator reads when its wave is the wavetable
/// (`osc2_table`): the track's, `table`, or one of its own.
fn second_table(params: &[f32], table: usize) -> usize {
    match params[SynthParam::Osc2Table.index()] as usize {
        0 => table,
        chosen => chosen - 1,
    }
}

/// What iteration 16's package C gave the oscillators, as a track's voices
/// use it: the stacks of copies of both and the sub, the second's own
/// table. While any of it is on the voices go the rich way
/// (`Voice::tick_rich`); the first's own pitch and the position's key
/// tracking and snap are worked out on the slow clock whatever the way.
#[derive(Clone, Copy, Debug)]
struct StackConfig {
    on: bool,
    /// The first oscillator's copies (`wave_unison`, whatever its wave) and
    /// the second's (`osc2_unison`).
    first: Unison,
    second: Unison,
    /// The second oscillator is heard (its level, or the FM it makes): if
    /// not, it is not worked out.
    second_heard: bool,
    /// The table the second oscillator reads.
    second_table: usize,
    sub: f32,
    /// The sub's pitch as a share of the note's: a half, or a quarter.
    sub_ratio: f32,
    sub_square: bool,
    /// The sub is heard: a level, or a route that moves it.
    sub_on: bool,
    /// The voice comes out different on each side, and so needs a filter
    /// for each.
    stereo: bool,
    /// How far the wavetable's position follows the key, on the slow clock
    /// whatever the way (kept here rather than in `WaveConfig`, which the
    /// wavetable's sample loops read, so that it stays as it was).
    key: f32,
    /// While the position snaps to the frames: how many the table has (the
    /// first table read: the first oscillator's, or the second's own), and
    /// how far the position may move in a tick of the slow clock (a frame in
    /// `SNAP_SECONDS`).
    snap: Option<(usize, f32)>,
}

impl StackConfig {
    fn new(
        params: &[f32],
        wave: &WaveConfig,
        motion: &MotionConfig,
        bank: &Bank,
        sample_rate: f32,
    ) -> Self {
        let get = |param: SynthParam| params[param.index()];
        let count = |param: SynthParam| (get(param) as usize).clamp(1, MAX_UNISON);
        let first = Unison::new(
            count(SynthParam::WaveUnison),
            get(SynthParam::WaveDetune),
            get(SynthParam::WaveWidth),
        );
        let second = Unison::new(
            count(SynthParam::Osc2Unison),
            get(SynthParam::Osc2UnisonDetune),
            get(SynthParam::Osc2UnisonWidth),
        );
        let second_table = second_table(params, wave.table);
        let sub = get(SynthParam::SubLevel);
        let sub_on = sub > 0.0 || motion.routes.moves(TO_SUB);
        let own_table = wave.reads[1] && second_table != wave.table;
        let snap = (wave.on && get(SynthParam::WaveSnap) >= 0.5).then(|| {
            let read = if wave.reads[0] {
                wave.table
            } else {
                second_table
            };
            let frames = bank.table(read).frames();
            let ticks = (SNAP_SECONDS * sample_rate / CONTROL_INTERVAL as f32).max(1.0);
            (frames, 1.0 / ((frames.max(2) - 1) as f32 * ticks))
        });
        Self {
            key: get(SynthParam::WaveKey),
            snap,
            on: sub_on || (!wave.reads[0] && first.count > 1) || second.count > 1 || own_table,
            first,
            second,
            second_heard: get(SynthParam::Osc2Level) != 0.0 || get(SynthParam::Fm) != 0.0,
            second_table,
            sub,
            sub_ratio: if get(SynthParam::SubOctave) >= 0.5 {
                0.25
            } else {
                0.5
            },
            sub_square: get(SynthParam::SubShape) >= 0.5,
            sub_on,
            stereo: first.stereo || second.stereo,
        }
    }
}

/// What moves each voice by itself (iteration 16, package B; `motion.rs`).
#[derive(Clone, Copy, Debug)]
struct MotionConfig {
    /// Something here moves the voices; if not, they are worked out the way
    /// they always were.
    on: bool,
    /// LFO 1's new knobs (its shape and timing as the track's), and whether
    /// it is worked out voice by voice: started with each note, with a
    /// reach of its own (a delay or a fade), or its depth moved.
    lfo1: LfoSet,
    lfo1_voices: bool,
    lfo2: LfoSet,
    /// The second LFO is the track's (not each note's), and a route takes
    /// it.
    lfo2_track: bool,
    /// The second envelope, timed for the slow clock.
    env2: EnvShape,
    routes: Routes,
    /// Some voice's level is moved: the voices glide to it sample by
    /// sample, which they do on the shaped way.
    levels: bool,
    filter_vel: f32,
    accent: f32,
    accent_from: u8,
    /// How much further an accented note's filter envelope falls each tick
    /// of the slow clock while it decays (1 for not at all).
    accent_fall: f32,
}

impl MotionConfig {
    fn new(params: &[f32], sample_rate: f32, samples_per_step: f64) -> Self {
        let get = |param: SynthParam| params[param.index()];
        let slow_rate = sample_rate / CONTROL_INTERVAL as f32;
        let routes = Routes::new(std::array::from_fn(|slot| {
            let at = mod_source(slot);
            [params[at], params[at + 1], params[at + 2]]
        }));
        let lfo1 = LfoSet::new(
            get(SynthParam::LfoShape),
            get(SynthParam::LfoRate),
            get(SynthParam::LfoSync),
            get(SynthParam::LfoTrigger),
            get(SynthParam::LfoPhase),
            get(SynthParam::LfoDelay),
            get(SynthParam::LfoFade),
            sample_rate,
            samples_per_step,
        );
        let lfo2 = LfoSet::new(
            get(SynthParam::Lfo2Shape),
            get(SynthParam::Lfo2Rate),
            get(SynthParam::Lfo2Sync),
            get(SynthParam::Lfo2Trigger),
            get(SynthParam::Lfo2Phase),
            get(SynthParam::Lfo2Delay),
            get(SynthParam::Lfo2Fade),
            sample_rate,
            samples_per_step,
        );
        let lfo1_voices = lfo1.each_note || lfo1.fades() || routes.moves(TO_LFO1_DEPTH);
        let filter_vel = get(SynthParam::FilterVel);
        let accent = get(SynthParam::Accent);
        // The accented decay: its time this share of the knob's.
        let shorter = 1.0 - ACCENT_SHORTER * accent.clamp(0.0, 1.0);
        let decay = get(SynthParam::FilterDecay).max(1.0e-4) * sample_rate;
        Self {
            on: routes.count > 0 || lfo1_voices || filter_vel > 0.0 || accent > 0.0,
            lfo1,
            lfo1_voices,
            lfo2,
            lfo2_track: !lfo2.each_note && routes.take(FROM_LFO2),
            env2: EnvShape::new(
                get(SynthParam::Env2Attack),
                get(SynthParam::Env2Decay),
                get(SynthParam::Env2Sustain),
                get(SynthParam::Env2Release),
                slow_rate,
            )
            .waiting(
                get(SynthParam::Env2Delay),
                get(SynthParam::Env2Hold),
                slow_rate,
            ),
            routes,
            levels: routes.moves(TO_LEVEL) || (lfo1_voices && get(SynthParam::LfoAmp) > 0.0),
            filter_vel,
            accent,
            accent_from: get(SynthParam::AccentFrom).clamp(1.0, 127.0) as u8,
            // ln(1000) a decay's time, the fall it takes besides the knob's.
            accent_fall: (-6.907_755 * CONTROL_INTERVAL as f32 * (1.0 / shorter - 1.0) / decay)
                .exp(),
        }
    }
}

/// The wavetable's part of a track's parameters.
#[derive(Clone, Copy, Debug)]
struct WaveConfig {
    /// Whether either oscillator reads the table, and which.
    on: bool,
    reads: [bool; 2],
    table: usize,
    position: f32,
    vel: f32,
    env: f32,
    lfo: f32,
    /// The position's envelope, timed for the slow clock.
    shape: EnvShape,
    lfo_shape: u8,
    /// How far the position's LFO moves per tick of the slow clock.
    lfo_step: f32,
    lfo_sync: Option<f64>,
    /// How many copies the first oscillator stacks, each one's pitch as a
    /// multiple of the note's, and its left and right gains.
    unison: usize,
    ratios: [f32; MAX_UNISON],
    pans: [[f32; 2]; MAX_UNISON],
    /// Keeps a stack about as loud as one copy.
    unison_gain: f32,
    /// The highest of the ratios, which decides how rich a level it reads.
    highest: f32,
    /// Whether a voice comes out different on each side, and so needs a
    /// filter for each.
    stereo: bool,
}

impl WaveConfig {
    fn new(params: &[f32], sample_rate: f32, samples_per_step: f64) -> Self {
        let get = |param: SynthParam| params[param.index()];
        let reads = [SynthParam::Osc1Shape, SynthParam::Osc2Shape]
            .map(|param| get(param) as u8 == WAVETABLE_SHAPE);
        let table = get(SynthParam::WaveTable) as usize;
        let slow_rate = sample_rate / CONTROL_INTERVAL as f32;
        let (lfo_step, lfo_sync) = lfo_timing(
            get(SynthParam::WaveLfoSync),
            get(SynthParam::WaveLfoRate),
            sample_rate,
            samples_per_step,
        );
        let unison = if reads[0] {
            (get(SynthParam::WaveUnison) as usize).clamp(1, MAX_UNISON)
        } else {
            1
        };
        let stack = Unison::new(
            unison,
            get(SynthParam::WaveDetune),
            get(SynthParam::WaveWidth),
        );
        Self {
            on: reads[0] || reads[1],
            reads,
            table,
            position: get(SynthParam::WavePosition),
            vel: get(SynthParam::WaveVel),
            env: get(SynthParam::WaveEnv),
            lfo: get(SynthParam::WaveLfo),
            shape: EnvShape::new(
                get(SynthParam::WaveAttack),
                get(SynthParam::WaveDecay),
                get(SynthParam::WaveSustain),
                get(SynthParam::WaveRelease),
                slow_rate,
            )
            .waiting(
                get(SynthParam::WaveDelay),
                get(SynthParam::WaveHold),
                slow_rate,
            ),
            lfo_shape: get(SynthParam::WaveLfoShape) as u8,
            lfo_step: lfo_step * CONTROL_INTERVAL as f32,
            lfo_sync,
            unison,
            ratios: stack.ratios,
            pans: stack.pans,
            unison_gain: stack.gain,
            highest: stack.highest,
            stereo: stack.stereo,
        }
    }
}

impl Config {
    fn new(params: &[f32], sample_rate: f32, samples_per_step: f64, bank: &Bank) -> Self {
        let get = |param: SynthParam| params[param.index()];
        let (lfo_step, lfo_sync) = lfo_timing(
            get(SynthParam::LfoSync),
            get(SynthParam::LfoRate),
            sample_rate,
            samples_per_step,
        );
        let semitones = get(SynthParam::Osc2Semi) + get(SynthParam::Osc2Detune) / 100.0;
        let first = get(SynthParam::Osc1Semi) + get(SynthParam::Osc1Detune) / 100.0;
        let chorus_rate = get(SynthParam::ChorusRate);
        let glide = get(SynthParam::Glide) / GLIDE_TIME_CONSTANTS;
        let filter_mode = Mode::new(get(SynthParam::FilterType), get(SynthParam::FilterSlope));
        let drive = DriveConfig::new(
            get(SynthParam::Drive),
            get(SynthParam::DriveShape),
            get(SynthParam::DrivePlace),
        );
        let motion = MotionConfig::new(params, sample_rate, samples_per_step);
        let wave = WaveConfig::new(params, sample_rate, samples_per_step);
        let stacks = StackConfig::new(params, &wave, &motion, bank, sample_rate);
        Self {
            vel_amp: params[mix::VEL_AMP],
            vel_tone: get(SynthParam::VelTone),
            shapes: [
                get(SynthParam::Osc1Shape) as u8,
                get(SynthParam::Osc2Shape) as u8,
            ],
            levels: [get(SynthParam::Osc1Level), get(SynthParam::Osc2Level)],
            ratio: (semitones / 12.0).exp2(),
            ratio1: (first / 12.0).exp2(),
            fm: get(SynthParam::Fm),
            fm_env: get(SynthParam::FmEnv),
            fm_decay: decay_per_sample(get(SynthParam::FmDecay), sample_rate),
            noise: get(SynthParam::Noise),
            tine: get(SynthParam::Tine),
            tine_ratio: (get(SynthParam::TineSemi) / 12.0).exp2(),
            tine_decay: decay_per_sample(get(SynthParam::TineDecay), sample_rate),
            glide: if glide > 0.0 {
                (-(CONTROL_INTERVAL as f32) / (glide * sample_rate)).exp()
            } else {
                0.0
            },
            spread: get(SynthParam::Spread),
            chorus: get(SynthParam::Chorus),
            chorus_step: chorus_rate / sample_rate,
            chorus_sweep: (CHORUS_DETUNE / (TAU * chorus_rate)).min(CHORUS_MAX_SWEEP_SECONDS)
                * sample_rate,
            cutoff: get(SynthParam::Cutoff),
            resonance: get(SynthParam::Resonance),
            filter_env: get(SynthParam::FilterEnv),
            filter_key: get(SynthParam::FilterKey),
            filter_mode,
            drive,
            classic: filter_mode == Mode::CLASSIC && !drive.on && !motion.levels,
            filter: EnvShape::new(
                get(SynthParam::FilterAttack),
                get(SynthParam::FilterDecay),
                get(SynthParam::FilterSustain),
                get(SynthParam::FilterRelease),
                sample_rate,
            )
            .waiting(
                get(SynthParam::FilterDelay),
                get(SynthParam::FilterHold),
                sample_rate,
            ),
            amp: EnvShape::new(
                get(SynthParam::Attack),
                get(SynthParam::Decay),
                get(SynthParam::Sustain),
                get(SynthParam::Release),
                sample_rate,
            )
            .waiting(
                get(SynthParam::AmpDelay),
                get(SynthParam::AmpHold),
                sample_rate,
            ),
            lfo_shape: get(SynthParam::LfoShape) as u8,
            lfo_step,
            lfo_sync,
            lfo_pitch: get(SynthParam::LfoPitch),
            lfo_filter: get(SynthParam::LfoFilter),
            lfo_amp: get(SynthParam::LfoAmp),
            lfo_pan: get(SynthParam::LfoPan),
            track_amp: if motion.lfo1_voices {
                0.0
            } else {
                get(SynthParam::LfoAmp)
            },
            track_pan: if motion.lfo1_voices {
                0.0
            } else {
                get(SynthParam::LfoPan)
            },
            wave,
            motion,
            stacks,
        }
    }
}

/// What the slow clock hands every voice: where the LFO and the cutoff knob
/// are right now.
#[derive(Clone, Copy, Debug)]
struct Slow {
    lfo: f32,
    /// What the LFO does to pitch, as a multiplier.
    pitch: f32,
    cutoff: f32,
    /// How far the position's LFO moves the wavetable's position.
    wave: f32,
    /// Where the track's second LFO is, -1 to 1 (while it is the track's).
    lfo2: f32,
}

/// What moves a voice by itself (iteration 16, package B), kept between the
/// ticks of the slow clock.
#[derive(Clone, Copy, Debug)]
struct VoiceMotion {
    /// The synth's clock when its note started (not when it last slid), and
    /// when its LFOs were last moved on.
    struck: u64,
    at: u64,
    /// Its own LFOs, while they start with each note.
    lfo1: Wobble,
    lfo2: Wobble,
    env2: Envelope,
    /// Drawn for its note, -1 to 1.
    random: f32,
    /// Its note was at least as hard as the accent's line.
    accented: bool,
    /// LFO 1 as this voice has it: where it is, -1 to 1, and how far it
    /// reaches (its delay and fade, and the matrix's depth, in it); the
    /// same reach of LFO 2.
    lfo1_value: f32,
    lfo1_reach: f32,
    lfo2_reach: f32,
    /// What the matrix adds to each of its targets, in their units.
    moved: [f32; TARGETS],
    /// It has just started: its level goes straight where it is aimed.
    fresh: bool,
}

impl VoiceMotion {
    const STILL: VoiceMotion = VoiceMotion {
        struck: 0,
        at: 0,
        lfo1: Wobble {
            phase: 0.0,
            held: 0.0,
            from: 0.0,
            cycle: 0,
        },
        lfo2: Wobble {
            phase: 0.0,
            held: 0.0,
            from: 0.0,
            cycle: 0,
        },
        env2: Envelope::IDLE,
        random: 0.0,
        accented: false,
        lfo1_value: 0.0,
        lfo1_reach: 0.0,
        lfo2_reach: 0.0,
        moved: [0.0; TARGETS],
        fresh: true,
    };

    /// A note starts on its voice: its own LFOs at their start, its second
    /// envelope rising (from where it was, on a voice still sounding), a
    /// random number of its own, and whether it is accented.
    fn strike(&mut self, config: &Config, clock: u64, velocity: u8, noise: &mut Noise) {
        let motion = &config.motion;
        self.struck = clock;
        self.at = clock;
        self.lfo1 = Wobble::starting(motion.lfo1.start, noise);
        self.lfo2 = Wobble::starting(motion.lfo2.start, noise);
        self.random = noise.tick();
        self.accented = velocity >= motion.accent_from;
        self.env2.gate_on(&motion.env2);
        self.fresh = true;
    }

    /// One tick of the slow clock of what moves its voice by itself: its
    /// LFOs moved on, its second envelope (let go of with its note), the
    /// accent's shorter fall of the voice's filter envelope; then where
    /// every source is, and what the routes add to each target.
    fn move_on(
        &mut self,
        voice: &mut Voice,
        config: &Config,
        slow: &Slow,
        clock: u64,
        noise: &mut Noise,
    ) {
        let motion = &config.motion;
        let elapsed = clock.saturating_sub(self.at) as f32;
        self.at = clock;
        if motion.lfo1.each_note {
            self.lfo1.advance(motion.lfo1.step * elapsed, noise);
        }
        if motion.lfo2.each_note {
            self.lfo2.advance(motion.lfo2.step * elapsed, noise);
        }
        if !voice.held && self.env2.stage != Stage::Release {
            self.env2.gate_off();
        }
        self.env2.tick(&motion.env2);
        if self.accented && motion.accent > 0.0 && voice.filter_env.stage == Stage::Decay {
            let sustain = config.filter.sustain;
            let level = &mut voice.filter_env.level;
            *level = sustain + (*level - sustain) * motion.accent_fall;
        }
        self.aim(voice, config, slow, clock);
    }

    /// Where every source of the matrix is for its voice, and what its
    /// routes add to each target.
    fn aim(&mut self, voice: &Voice, config: &Config, slow: &Slow, clock: u64) {
        let motion = &config.motion;
        let age = clock.saturating_sub(self.struck) as f32;
        let reach1 = motion.lfo1.reach(age);
        let reach2 = motion.lfo2.reach(age);
        let lfo1 = if motion.lfo1.each_note {
            self.lfo1.value(motion.lfo1.shape)
        } else {
            slow.lfo
        };
        let lfo2 = if motion.lfo2.each_note {
            self.lfo2.value(motion.lfo2.shape)
        } else {
            slow.lfo2
        };
        let mut sources = [0.0; SOURCES];
        sources[usize::from(FROM_LFO1)] = lfo1 * reach1;
        sources[usize::from(FROM_LFO2)] = lfo2 * reach2;
        sources[usize::from(FROM_ENV2)] = self.env2.level;
        sources[usize::from(FROM_FILTER_ENV)] = voice.filter_env.level;
        sources[usize::from(FROM_VELOCITY)] = voice.touch;
        sources[usize::from(FROM_KEY)] = key_of(voice.pitch);
        sources[usize::from(FROM_RANDOM)] = self.random;
        let moved = motion.routes.sum(&sources);
        self.lfo1_value = lfo1;
        self.lfo1_reach = reach1 * (1.0 + moved[TO_LFO1_DEPTH]).max(0.0);
        self.lfo2_reach = reach2;
        self.moved = moved;
    }
}

/// A voice's part of the wavetable.
#[derive(Clone, Copy, Debug)]
struct WaveVoice {
    /// Where each copy of the first oscillator is in its cycle.
    phases: [f32; MAX_UNISON],
    /// The level of detail each oscillator reads (`LEVELS` for none: the
    /// note is too high).
    levels: [usize; 2],
    /// The position now, 0 to 1, and how far it moves each sample until
    /// the slow clock works it out again.
    position: f32,
    position_step: f32,
    /// Where the slow clock last put it.
    aim: f32,
    /// A voice that has just started takes its position at once rather
    /// than moving there.
    fresh: bool,
    env: Envelope,
    /// The right side's filter, while the voice differs from side to side.
    filter: Memory,
    stereo: bool,
}

impl WaveVoice {
    fn silent() -> Self {
        Self {
            phases: [0.0; MAX_UNISON],
            levels: [0; 2],
            position: 0.0,
            position_step: 0.0,
            aim: 0.0,
            fresh: true,
            env: Envelope::IDLE,
            filter: Memory::default(),
            stereo: false,
        }
    }
}

/// The position's LFO: one for the track, like the first, moved on by the
/// slow clock.
#[derive(Clone, Copy, Debug)]
struct WaveLfo {
    phase: f32,
    held: f32,
    /// What the smooth random glides from (iteration 16, package B).
    from: f32,
    /// Which cycle of the song it is in, while locked to it: the song puts
    /// its phase right on every step, so it may never be seen to wrap, and
    /// a new cycle is told by this instead.
    cycle: u64,
}

/// How far apart a unison's outermost copies may be taken, in cents, the
/// matrix's detune and all (the DETUNE knobs' top).
const DETUNE_MOST: f32 = 100.0;

/// A voice's part of iteration 16's package C, kept beside the voices
/// (`Synth::stacks`) as the drives and the motions are, so that the voices'
/// own loops stay as they were: where each copy of the second oscillator is
/// in its cycle (the first's are the voice's own: its plain phase for one
/// copy, `WaveVoice::phases` for more), each copy's phase step, and the sub.
#[derive(Clone, Copy, Debug)]
struct Stack {
    phases: [f32; MAX_UNISON],
    /// Each copy's phase step: the first oscillator's, the second's.
    steps: [[f32; MAX_UNISON]; 2],
    sub_phase: f32,
    sub_step: f32,
    /// The sub's level now, and how far it moves each sample to where the
    /// slow clock aims it.
    sub_gain: f32,
    sub_glide: f32,
    /// Its note has just started: the sub's level goes straight where it is
    /// aimed.
    fresh: bool,
}

impl Stack {
    const STILL: Stack = Stack {
        phases: [0.0; MAX_UNISON],
        steps: [[0.0; MAX_UNISON]; 2],
        sub_phase: 0.0,
        sub_step: 0.0,
        sub_gain: 0.0,
        sub_glide: 0.0,
        fresh: true,
    };

    /// A note starts on a silent voice (the `index`th): the second's copies
    /// apart from each other as the first's are, the sub in line with where
    /// the first oscillator starts, as a divider's under it would be.
    fn start(&mut self, index: usize, config: &Config) {
        let from = (index as f32 * PHASE_SPREAD).fract();
        self.phases = std::array::from_fn(|copy| {
            (index as f32 * PHASE_SPREAD + copy as f32 * UNISON_SPREAD).fract()
        });
        self.sub_phase = from * config.stacks.sub_ratio;
        self.sub_gain = 0.0;
        self.sub_glide = 0.0;
    }

    /// Worked out on the slow clock, after its voice's `control`: each
    /// copy's phase step (with the matrix's detune), the sub's step and
    /// level, and how rich a level of the wavetable each oscillator reads.
    /// `moved`: what the matrix adds to each target, while it moves the
    /// voice.
    fn aim(&mut self, voice: &mut Voice, config: &Config, moved: Option<&[f32; TARGETS]>) {
        let stacks = &config.stacks;
        let still = [0.0; TARGETS];
        let moved = moved.unwrap_or(&still);
        let detune = moved[TO_DETUNE];
        for (which, unison) in [&stacks.first, &stacks.second].into_iter().enumerate() {
            let base = voice.steps[which];
            let steps = &mut self.steps[which][..unison.count];
            if detune != 0.0 && unison.count > 1 {
                let cents = (unison.detune + detune).clamp(0.0, DETUNE_MOST);
                for (step, spread) in steps.iter_mut().zip(&unison.spreads) {
                    *step = base * (cents * spread / 1_200.0).exp2();
                }
            } else {
                for (step, ratio) in steps.iter_mut().zip(&unison.ratios) {
                    *step = base * ratio;
                }
            }
        }
        // The sub follows the note: the first's own pitch taken back out.
        self.sub_step = voice.steps[0] / first_ratio(config, moved) * stacks.sub_ratio;
        let aim = if stacks.sub_on {
            (stacks.sub + moved[TO_SUB]).clamp(0.0, 1.0)
        } else {
            0.0
        };
        if self.fresh {
            self.sub_gain = aim;
            self.sub_glide = 0.0;
        } else if aim == 0.0 && self.sub_gain.abs() < SILENCE {
            self.sub_gain = 0.0;
            self.sub_glide = 0.0;
        } else {
            self.sub_glide = (aim - self.sub_gain) / CONTROL_INTERVAL as f32;
        }
        self.fresh = false;
        if config.wave.on {
            let highest = |steps: &[f32]| steps.iter().fold(0.0_f32, |most, step| most.max(*step));
            voice.wave.levels = [
                level_for(highest(&self.steps[0][..stacks.first.count])),
                level_for(highest(&self.steps[1][..stacks.second.count])),
            ];
        }
    }

    /// One sample of the sub, which then moves its level on.
    #[inline(always)]
    fn ring_sub(&mut self, square: bool) -> f32 {
        self.sub_phase = wrap(self.sub_phase + self.sub_step);
        let value = if square {
            oscillator(SQUARE, self.sub_phase, self.sub_step)
        } else {
            (self.sub_phase * TAU).sin()
        };
        let out = value * self.sub_gain;
        self.sub_gain += self.sub_glide;
        out
    }
}

#[derive(Clone, Copy, Debug)]
struct Voice {
    active: bool,
    /// Still held: its key is down, or its step has not ended.
    held: bool,
    ends: Ends,
    /// Order of starting, for finding the oldest voice.
    started: u64,
    /// The synth's clock when it started, or last slid to a new note.
    born: u64,
    pitch: u8,
    hz: f32,
    /// How far it still is from its note while it slides there, in octaves
    /// (above it if positive).
    slide: f32,
    /// Loudness now: from velocity, and what moves it (`motion`), gliding
    /// by `gain_step` a sample to where the slow clock aims it.
    gain: f32,
    gain_step: f32,
    /// Loudness from velocity alone.
    base_gain: f32,
    /// Brightness from velocity, 0 (softest) to 1.
    touch: f32,
    phases: [f32; 2],
    steps: [f32; 2],
    fm_level: f32,
    tine_phase: f32,
    tine_step: f32,
    tine_level: f32,
    /// Left and right gains, from where the voice sits.
    pan: [f32; 2],
    amp: Envelope,
    filter_env: Envelope,
    filter: Memory,
    tuning: Tuning,
    wave: WaveVoice,
}

impl Voice {
    fn silent() -> Self {
        Self {
            active: false,
            held: false,
            ends: Ends::OnNoteOff,
            started: 0,
            born: 0,
            pitch: 0,
            hz: 0.0,
            slide: 0.0,
            gain: 0.0,
            gain_step: 0.0,
            base_gain: 0.0,
            touch: 0.0,
            phases: [0.0; 2],
            steps: [0.0; 2],
            fm_level: 0.0,
            tine_phase: 0.0,
            tine_step: 0.0,
            tine_level: 0.0,
            pan: [1.0; 2],
            amp: Envelope::IDLE,
            filter_env: Envelope::IDLE,
            filter: Memory::default(),
            tuning: Tuning::default(),
            wave: WaveVoice::silent(),
        }
    }

    fn level(&self) -> f32 {
        if self.active {
            self.amp.level * self.gain
        } else {
            0.0
        }
    }

    fn release(&mut self) {
        self.held = false;
        self.amp.gate_off();
        self.filter_env.gate_off();
        self.wave.env.gate_off();
    }

    /// Where it sounds right now, sliding included.
    fn sounding_hz(&self) -> f32 {
        if self.slide == 0.0 {
            self.hz
        } else {
            self.hz * self.slide.exp2()
        }
    }

    /// The slow part: pitch, filter and place (`mine`: what moves this
    /// voice by itself, kept beside it).
    fn control(
        &mut self,
        config: &Config,
        slow: &Slow,
        sample_rate: f32,
        place: f32,
        mine: &mut VoiceMotion,
    ) {
        if config.motion.on {
            self.control_moved(config, slow, sample_rate, place, mine);
            return;
        }
        let step = self.sounding_hz() * slow.pitch / sample_rate;
        self.steps = [step * config.ratio1, step * config.ratio];
        let tine_step = step * config.tine_ratio;
        self.tine_step = if tine_step < TINE_LIMIT {
            tine_step
        } else {
            0.0
        };
        self.pan = if config.spread > 0.0 {
            pan_gains(place * config.spread)
        } else {
            [1.0; 2]
        };
        let mode = config.filter_mode;
        if mode.kind == FilterKind::Vowel {
            // The vowel moves as a cutoff would but for the key, which
            // moves the formants themselves with the note instead.
            let octaves = config.filter_env * self.filter_env.level
                + config.lfo_filter * slow.lfo
                + config.vel_tone * (self.touch - 1.0) * VELOCITY_OCTAVES;
            let by = (config.filter_key * (f32::from(self.pitch) - KEY_CENTRE) / 12.0).exp2();
            let cutoff = slow.cutoff * octaves.exp2();
            self.tuning = Tuning::new(mode, cutoff, config.resonance, sample_rate, by);
        } else {
            let octaves = config.filter_env * self.filter_env.level
                + config.lfo_filter * slow.lfo
                + config.filter_key * (f32::from(self.pitch) - KEY_CENTRE) / 12.0
                + config.vel_tone * (self.touch - 1.0) * VELOCITY_OCTAVES;
            let cutoff = slow.cutoff * octaves.exp2();
            self.tuning = if mode.steep {
                Tuning::new(mode, cutoff, config.resonance, sample_rate, 1.0)
            } else {
                Tuning::one(cutoff, config.resonance, sample_rate)
            };
        }
        if config.wave.on {
            self.aim_wave(&config.wave, slow.wave, &config.stacks);
        }
    }

    /// The same with what moves the voice by itself in it (iteration 16,
    /// package B): its own LFO 1, the matrix's routes, the filter envelope's
    /// reach by velocity and the accent; and where its level is going.
    fn control_moved(
        &mut self,
        config: &Config,
        slow: &Slow,
        sample_rate: f32,
        place: f32,
        mine: &mut VoiceMotion,
    ) {
        let motion = &config.motion;
        let moved = mine.moved;
        // LFO 1 as this voice has it, or the track's.
        let (bend, reach) = if motion.lfo1_voices {
            let reach = mine.lfo1_reach;
            (mine.lfo1_value * reach, reach)
        } else {
            (slow.lfo, 1.0)
        };
        let pitch = if motion.lfo1_voices {
            ((config.lfo_pitch * bend + moved[TO_PITCH]) / 12.0).exp2()
        } else {
            slow.pitch * (moved[TO_PITCH] / 12.0).exp2()
        };
        let step = self.sounding_hz() * pitch / sample_rate;
        let ratio = config.ratio * (moved[TO_OSC2] / 12.0).exp2();
        self.steps = [step * first_ratio(config, &moved), step * ratio];
        let tine_step = step * config.tine_ratio;
        self.tine_step = if tine_step < TINE_LIMIT {
            tine_step
        } else {
            0.0
        };
        let lfo_pan = if motion.lfo1_voices {
            config.lfo_pan * bend
        } else {
            0.0
        };
        let pan = place * config.spread + lfo_pan + moved[TO_PAN];
        self.pan = if config.spread > 0.0 || pan != 0.0 {
            pan_gains(pan)
        } else {
            [1.0; 2]
        };
        let resonance = (config.resonance + moved[TO_RESONANCE]).clamp(0.0, 1.0);
        // The envelope reaches by velocity, and further and shorter on an
        // accent (the shorter fall is worked out as it is moved on).
        let mut env_reach = config.filter_env * (1.0 - motion.filter_vel * (1.0 - self.touch));
        if mine.accented {
            env_reach += motion.accent * ACCENT_OCTAVES;
        }
        let octaves = env_reach * self.filter_env.level
            + config.lfo_filter * bend
            + config.vel_tone * (self.touch - 1.0) * VELOCITY_OCTAVES
            + moved[TO_CUTOFF];
        let mode = config.filter_mode;
        if mode.kind == FilterKind::Vowel {
            let by = (config.filter_key * (f32::from(self.pitch) - KEY_CENTRE) / 12.0).exp2();
            let cutoff = slow.cutoff * octaves.exp2();
            self.tuning = Tuning::new(mode, cutoff, resonance, sample_rate, by);
        } else {
            let octaves = octaves + config.filter_key * (f32::from(self.pitch) - KEY_CENTRE) / 12.0;
            let cutoff = slow.cutoff * octaves.exp2();
            self.tuning = if mode.steep {
                Tuning::new(mode, cutoff, resonance, sample_rate, 1.0)
            } else {
                Tuning::one(cutoff, resonance, sample_rate)
            };
        }
        if config.wave.on {
            self.aim_wave(&config.wave, slow.wave + moved[TO_WAVE], &config.stacks);
        }
        // The level: LFO 1's tremolo of this voice, and the matrix's.
        let tremolo = if motion.lfo1_voices {
            1.0 - config.lfo_amp * reach * (0.5 - 0.5 * mine.lfo1_value)
        } else {
            1.0
        };
        let aim = self.base_gain * tremolo * (1.0 + moved[TO_LEVEL]).max(0.0);
        if mine.fresh || !motion.levels {
            self.gain = aim;
            self.gain_step = 0.0;
        } else {
            self.gain_step = (aim - self.gain) / CONTROL_INTERVAL as f32;
        }
        mine.fresh = false;
    }

    /// The slow part of the wavetable: where the position is going over
    /// the next few samples (`lfo`: what its LFO, and since iteration 16's
    /// package B the matrix, add to it; `more`: since package C its key
    /// tracking and its snap), and how rich a level each oscillator can read
    /// at the pitch it plays.
    fn aim_wave(&mut self, config: &WaveConfig, lfo: f32, more: &StackConfig) {
        let wave = &mut self.wave;
        let mut aim =
            config.position + config.env * wave.env.level + config.vel * (self.touch - 1.0) + lfo;
        if more.key != 0.0 {
            // The key's way (iteration 16, package C): as the matrix's key
            // source, 0 at middle C.
            aim += more.key * key_of(self.pitch);
        }
        let aim = aim.clamp(0.0, 1.0);
        wave.aim = aim;
        let fresh = wave.fresh;
        if wave.fresh {
            wave.fresh = false;
            wave.position = aim;
            wave.position_step = 0.0;
        } else {
            wave.position_step = (aim - wave.position) / CONTROL_INTERVAL as f32;
        }
        wave.levels = [
            level_for(self.steps[0] * config.highest),
            level_for(self.steps[1]),
        ];
        if let Some(snap) = more.snap {
            self.snap_wave(snap, fresh);
        }
    }

    /// The position aimed at the nearest frame instead (package C), and
    /// taken there from the frame before in a millisecond: at once to the
    /// ear, and no edge sharp enough to click. Kept out of the way of
    /// `aim_wave`, which every wavetable voice goes through.
    #[cold]
    #[inline(never)]
    fn snap_wave(&mut self, (frames, most): (usize, f32), fresh: bool) {
        let wave = &mut self.wave;
        let aim = snapped(wave.aim, frames).1;
        wave.aim = aim;
        if fresh {
            wave.position = aim;
            wave.position_step = 0.0;
        } else {
            wave.position_step = (aim - wave.position).clamp(-most, most) / CONTROL_INTERVAL as f32;
        }
    }

    /// One sample of the voice with the classic filter (the low pass of
    /// 12 dB) and no drive: as it always was.
    fn tick(&mut self, config: &Config, noise: f32) -> f32 {
        let raw = self.source(config, noise);
        let filtered = self.filter.low(raw, &self.tuning);
        let amp = self.envelopes(config);
        filtered * amp * self.gain
    }

    /// One sample of the voice through any filter, and its drive.
    fn tick_shaped(
        &mut self,
        config: &Config,
        noise: f32,
        gains: Gains,
        drives: &mut [Drive; 2],
    ) -> f32 {
        let raw = self.source(config, noise);
        let filtered = Self::side(
            &mut self.filter,
            &mut drives[0],
            &self.tuning,
            raw,
            config,
            gains,
        );
        let amp = self.envelopes(config);
        let out = filtered * amp * self.gain;
        // A level moved by itself glides (iteration 16, package B; a step
        // of 0 otherwise, which changes nothing).
        self.gain += self.gain_step;
        out
    }

    /// One sample of what goes into the filter: the two oscillators, the
    /// noise and the tine.
    #[inline(always)]
    fn source(&mut self, config: &Config, noise: f32) -> f32 {
        self.phases[1] = wrap(self.phases[1] + self.steps[1]);
        let second = oscillator(config.shapes[1], self.phases[1], self.steps[1]);

        // The first oscillator's phase is pushed around by the second. The
        // push fades with its own decay, which is what makes a struck note
        // start bright and mellow out.
        let fade = 1.0 - config.fm_env + config.fm_env * self.fm_level;
        let brightness = 1.0 - config.vel_tone + config.vel_tone * self.touch;
        let push = second * config.fm * fade * brightness / TAU;
        self.phases[0] = wrap(self.phases[0] + self.steps[0]);
        let first = oscillator(config.shapes[0], wrap(self.phases[0] + push), self.steps[0]);
        self.fm_level *= config.fm_decay;
        if self.fm_level < SILENCE {
            self.fm_level = 0.0;
        }

        let mut raw = first * config.levels[0] + second * config.levels[1] + noise * config.noise;
        if config.tine > 0.0 && self.tine_level > 0.0 && self.tine_step > 0.0 {
            raw += self.ring_tine(config, brightness);
        }
        raw
    }

    /// One sample of the tine, which then fades a little.
    fn ring_tine(&mut self, config: &Config, brightness: f32) -> f32 {
        // Struck harder, it rings brighter, like the rest of the voice.
        self.tine_phase = wrap(self.tine_phase + self.tine_step);
        let sample = (self.tine_phase * TAU).sin() * config.tine * self.tine_level * brightness;
        self.tine_level *= config.tine_decay;
        if self.tine_level < SILENCE {
            self.tine_level = 0.0;
        }
        sample
    }

    /// Moves the envelopes on by a sample, and returns the loudness. A
    /// voice whose loudness has died away is free again.
    fn envelopes(&mut self, config: &Config) -> f32 {
        self.filter_env.tick(&config.filter);
        let amp = self.amp.tick(&config.amp);
        if self.amp.stage == Stage::Idle {
            self.active = false;
            self.held = false;
            self.filter.reset();
            self.filter_env = Envelope::IDLE;
            self.wave.filter.reset();
            self.wave.env = Envelope::IDLE;
            self.wave.stereo = false;
        }
        amp
    }

    /// One sample of a voice that reads the wavetable with either
    /// oscillator, left and right: the same as `tick` but for where the
    /// oscillators come from, and two filters when the voice is spread.
    /// The classic filter and no drive, as it always was.
    fn tick_wave(&mut self, config: &Config, table: &Table, noise: f32) -> [f32; 2] {
        let inputs = self.wave_sources(config, table, noise);
        if config.wave.stereo != self.wave.stereo {
            // The right side starts from where the left one is.
            self.wave.stereo = config.wave.stereo;
            self.wave.filter = self.filter;
        }
        let left = self.filter.low(inputs[0], &self.tuning);
        let right = if config.wave.stereo {
            self.wave.filter.low(inputs[1], &self.tuning)
        } else {
            left
        };
        let amp = self.envelopes(config);
        [left * amp * self.gain, right * amp * self.gain]
    }

    /// The same through any filter, and its drive.
    fn tick_wave_shaped(
        &mut self,
        config: &Config,
        table: &Table,
        noise: f32,
        gains: Gains,
        drives: &mut [Drive; 2],
    ) -> [f32; 2] {
        let inputs = self.wave_sources(config, table, noise);
        let stereo = config.wave.stereo;
        if stereo != self.wave.stereo {
            self.wave.stereo = stereo;
            self.wave.filter = self.filter;
            drives[1] = drives[0];
        }
        let [left_drive, right_drive] = drives;
        let left = Self::side(
            &mut self.filter,
            left_drive,
            &self.tuning,
            inputs[0],
            config,
            gains,
        );
        let right = if stereo {
            Self::side(
                &mut self.wave.filter,
                right_drive,
                &self.tuning,
                inputs[1],
                config,
                gains,
            )
        } else {
            left
        };
        let amp = self.envelopes(config);
        let out = [left * amp * self.gain, right * amp * self.gain];
        self.gain += self.gain_step;
        out
    }

    /// One sample of what goes into a wavetable voice's filters, left and
    /// right.
    #[inline(always)]
    fn wave_sources(&mut self, config: &Config, table: &Table, noise: f32) -> [f32; 2] {
        let wave = &config.wave;
        let position = self.wave.position;
        self.wave.position += self.wave.position_step;

        self.phases[1] = wrap(self.phases[1] + self.steps[1]);
        let second = if !wave.reads[1] {
            oscillator(config.shapes[1], self.phases[1], self.steps[1])
        } else if self.wave.levels[1] < LEVELS {
            table
                .reading(self.wave.levels[1], position)
                .at(self.phases[1])
        } else {
            0.0
        };

        let fade = 1.0 - config.fm_env + config.fm_env * self.fm_level;
        let brightness = 1.0 - config.vel_tone + config.vel_tone * self.touch;
        let push = second * config.fm * fade * brightness / TAU;
        let first = if !wave.reads[0] {
            self.phases[0] = wrap(self.phases[0] + self.steps[0]);
            [oscillator(config.shapes[0], wrap(self.phases[0] + push), self.steps[0]); 2]
        } else if self.wave.levels[0] < LEVELS {
            let reading = table.reading(self.wave.levels[0], position);
            let mut sides = [0.0; 2];
            for copy in 0..wave.unison {
                let phase = wrap(self.wave.phases[copy] + self.steps[0] * wave.ratios[copy]);
                self.wave.phases[copy] = phase;
                let sample = reading.at(wrap(phase + push));
                sides[0] += sample * wave.pans[copy][0];
                sides[1] += sample * wave.pans[copy][1];
            }
            [sides[0] * wave.unison_gain, sides[1] * wave.unison_gain]
        } else {
            [0.0; 2]
        };
        self.fm_level *= config.fm_decay;
        if self.fm_level < SILENCE {
            self.fm_level = 0.0;
        }

        let mut shared = second * config.levels[1] + noise * config.noise;
        if config.tine > 0.0 && self.tine_level > 0.0 && self.tine_step > 0.0 {
            shared += self.ring_tine(config, brightness);
        }
        [
            first[0] * config.levels[0] + shared,
            first[1] * config.levels[0] + shared,
        ]
    }

    /// One sample of a voice with any of iteration 16's package C on (a
    /// stack of either oscillator whatever its wave, the sub, the second's
    /// own table, the snapped position; `stack`, its part of it), left and
    /// right, through any filter and the drive, as `tick_wave_shaped`.
    fn tick_rich(
        &mut self,
        stack: &mut Stack,
        config: &Config,
        tables: [&Table; 2],
        noise: f32,
        gains: Gains,
        drives: &mut [Drive; 2],
    ) -> [f32; 2] {
        let inputs = self.rich_sources(stack, config, tables, noise);
        let stereo = config.stacks.stereo;
        if stereo != self.wave.stereo {
            // The right side starts from where the left one is.
            self.wave.stereo = stereo;
            self.wave.filter = self.filter;
            drives[1] = drives[0];
        }
        let [left_drive, right_drive] = drives;
        let left = Self::side(
            &mut self.filter,
            left_drive,
            &self.tuning,
            inputs[0],
            config,
            gains,
        );
        let right = if stereo {
            Self::side(
                &mut self.wave.filter,
                right_drive,
                &self.tuning,
                inputs[1],
                config,
                gains,
            )
        } else {
            left
        };
        let amp = self.envelopes(config);
        let out = [left * amp * self.gain, right * amp * self.gain];
        self.gain += self.gain_step;
        out
    }

    /// One sample of what goes into the rich way's filters, left and right:
    /// the second oscillator's copies (and their middle, which bends the
    /// first: FM), the first's copies, the sub, the noise and the tine. One
    /// copy of a plain wave moves on the voice's own phase, as the classic
    /// way does, so that a sub turned up under a held note does not click.
    #[inline(always)]
    fn rich_sources(
        &mut self,
        stack: &mut Stack,
        config: &Config,
        tables: [&Table; 2],
        noise: f32,
    ) -> [f32; 2] {
        let wave = &config.wave;
        let stacks = &config.stacks;
        let position = self.wave.position;
        if wave.on {
            self.wave.position += self.wave.position_step;
        }

        let mut second = [0.0; 2];
        let mut bend = 0.0;
        if stacks.second_heard {
            let unison = &stacks.second;
            let count = unison.count;
            let steps = &stack.steps[1][..count];
            let pans = &unison.pans[..count];
            let phases: &mut [f32] = if count == 1 {
                &mut self.phases[1..]
            } else {
                &mut stack.phases[..count]
            };
            let (sides, sum) = if !wave.reads[1] {
                plain_stack(config.shapes[1], phases, steps, pans, 0.0)
            } else if self.wave.levels[1] < LEVELS {
                let reading = tables[1].reading(self.wave.levels[1], position);
                stack_of(|phase, _| reading.at(phase), phases, steps, pans, 0.0)
            } else {
                ([0.0; 2], 0.0)
            };
            second = [sides[0] * unison.gain, sides[1] * unison.gain];
            bend = sum * unison.gain;
        }

        // The first oscillator's phase is pushed around by the second, as
        // in `source`.
        let fade = 1.0 - config.fm_env + config.fm_env * self.fm_level;
        let brightness = 1.0 - config.vel_tone + config.vel_tone * self.touch;
        let push = bend * config.fm * fade * brightness / TAU;
        let unison = &stacks.first;
        let count = unison.count;
        let steps = &stack.steps[0][..count];
        let pans = &unison.pans[..count];
        let (first, _) = if !wave.reads[0] {
            let phases: &mut [f32] = if count == 1 {
                &mut self.phases[..1]
            } else {
                &mut self.wave.phases[..count]
            };
            plain_stack(config.shapes[0], phases, steps, pans, push)
        } else if self.wave.levels[0] < LEVELS {
            let reading = tables[0].reading(self.wave.levels[0], position);
            stack_of(
                |phase, _| reading.at(phase),
                &mut self.wave.phases[..count],
                steps,
                pans,
                push,
            )
        } else {
            ([0.0; 2], 0.0)
        };
        self.fm_level *= config.fm_decay;
        if self.fm_level < SILENCE {
            self.fm_level = 0.0;
        }

        let mut shared = noise * config.noise;
        if stack.sub_gain != 0.0 || stack.sub_glide != 0.0 {
            shared += stack.ring_sub(stacks.sub_square);
        }
        if config.tine > 0.0 && self.tine_level > 0.0 && self.tine_step > 0.0 {
            shared += self.ring_tine(config, brightness);
        }
        let gain = unison.gain * config.levels[0];
        [
            first[0] * gain + second[0] * config.levels[1] + shared,
            first[1] * gain + second[1] * config.levels[1] + shared,
        ]
    }

    /// One side of a voice through its drive and its filter.
    fn side(
        filter: &mut Memory,
        drive_memory: &mut Drive,
        tuning: &Tuning,
        input: f32,
        config: &Config,
        gains: Gains,
    ) -> f32 {
        let drive = &config.drive;
        let mut sound = input;
        if drive.on && drive.before {
            sound = drive_memory.tick(sound, drive.shape, gains);
        }
        sound = filter.tick(sound, config.filter_mode, tuning);
        if drive.on && !drive.before {
            sound = drive_memory.tick(sound, drive.shape, gains);
        }
        sound
    }
}

pub struct Synth {
    sample_rate: f32,
    voices: [Voice; VOICES],
    config: Config,
    slow: Slow,
    /// Samples rendered since the engine was made.
    clock: u64,
    started: u64,
    noise: Noise,
    lfo_phase: f32,
    lfo_held: f32,
    /// What the smooth random glides from, and which cycle of the song it
    /// is in while locked to it (iteration 16, package B).
    lfo_from: f32,
    lfo_cycle: u64,
    lfo_noise: Noise,
    /// The track's second LFO, moved on by the slow clock.
    lfo2: Wobble,
    lfo2_noise: Noise,
    /// Draws each voice's own LFOs' random values, and its random number.
    motion_noise: Noise,
    tremolo: f32,
    /// The slow-moving part of the output, which is taken out of it.
    rumble: [f32; 2],
    rumble_rate: f32,
    /// What the chorus reads back: the last few milliseconds of the track.
    chorus_line: Vec<f32>,
    chorus_write: usize,
    chorus_phase: f32,
    chorus: f32,
    chorus_glide: f32,
    cutoff_glide: f32,
    tremolo_glide: f32,
    /// The loudest voice at the last slow tick, for visuals.
    level: f32,
    /// The wavetables, made before the first engine.
    bank: &'static Bank,
    wave_lfo: WaveLfo,
    wave_lfo_noise: Noise,
    /// Where in its table the newest voice is reading, for a screen to
    /// draw; where a new note would start, while none sounds.
    shown: f32,
    /// The drive's gains now, gliding to the knob's.
    drive_gains: Gains,
    drive_glide: f32,
    /// Each voice's drive's memory, left and right (the right while the
    /// voice differs from side to side): kept beside the voices rather than
    /// in them, so that the voices' own sample loops stay as compact as
    /// they were.
    drives: [[Drive; 2]; VOICES],
    /// What moves each voice by itself (iteration 16, package B), beside the
    /// voices for the same reason.
    motions: [VoiceMotion; VOICES],
    /// Each voice's stacks and sub (package C), beside them too.
    stacks: [Stack; VOICES],
}

impl Synth {
    pub fn new(sample_rate: f32, params: &[f32], samples_per_step: f64, seed: u32) -> Self {
        let bank = crate::wavetable::bank();
        let config = Config::new(params, sample_rate, samples_per_step, bank);
        let slow_rate = sample_rate / CONTROL_INTERVAL as f32;
        Self {
            sample_rate,
            voices: [Voice::silent(); VOICES],
            config,
            slow: Slow {
                lfo: 0.0,
                pitch: 1.0,
                cutoff: config.cutoff,
                wave: 0.0,
                lfo2: 0.0,
            },
            clock: 0,
            started: 0,
            noise: Noise::new(seed),
            lfo_phase: 0.0,
            lfo_held: 0.0,
            lfo_from: 0.0,
            lfo_cycle: 0,
            lfo_noise: Noise::new(seed ^ 0x5DEE_CE66),
            lfo2: Wobble::default(),
            lfo2_noise: Noise::new(seed ^ 0x1B87_3593),
            motion_noise: Noise::new(seed ^ 0x7C3A_9E51),
            tremolo: 1.0,
            rumble: [0.0; 2],
            rumble_rate: 1.0 - (-TAU * RUMBLE_BELOW_HZ / sample_rate).exp(),
            chorus_line: vec![
                0.0;
                ((CHORUS_SECONDS[1] + CHORUS_MAX_SWEEP_SECONDS) * sample_rate)
                    as usize
                    + 4
            ],
            chorus_write: 0,
            chorus_phase: 0.0,
            chorus: config.chorus,
            chorus_glide: 1.0 - (-1.0 / (CHORUS_GLIDE_SECONDS * sample_rate)).exp(),
            cutoff_glide: 1.0 - (-1.0 / (CUTOFF_GLIDE_SECONDS * slow_rate)).exp(),
            tremolo_glide: 1.0 - (-1.0 / (TREMOLO_GLIDE_SECONDS * sample_rate)).exp(),
            level: 0.0,
            bank,
            wave_lfo: WaveLfo {
                phase: 0.0,
                held: 0.0,
                from: 0.0,
                cycle: 0,
            },
            wave_lfo_noise: Noise::new(seed ^ 0x2F6B_A31D),
            shown: config.wave.position,
            drive_gains: Gains {
                into: config.drive.gain,
                out: config.drive.after,
            },
            drive_glide: 1.0 - (-1.0 / (DRIVE_GLIDE_SECONDS * sample_rate)).exp(),
            drives: [[Drive::default(); 2]; VOICES],
            motions: [VoiceMotion::STILL; VOICES],
            stacks: [Stack::STILL; VOICES],
        }
    }

    /// Takes the track's current parameter values. Called once per block.
    pub fn configure(&mut self, params: &[f32], samples_per_step: f64) {
        let was_driven = self.config.drive.on;
        let was_levelled = self.config.motion.levels;
        let was_stacked = self.config.stacks.on;
        self.config = Config::new(params, self.sample_rate, samples_per_step, self.bank);
        if self.config.stacks.on && !was_stacked {
            // The rich way from now on: the voices sounding take their
            // stacks' steps at once, the sub coming in from nothing.
            let config = self.config;
            for ((voice, stack), mine) in self
                .voices
                .iter_mut()
                .zip(&mut self.stacks)
                .zip(&self.motions)
            {
                if voice.active {
                    stack.fresh = false;
                    stack.sub_gain = 0.0;
                    stack.aim(voice, &config, config.motion.on.then_some(&mine.moved));
                }
            }
        }
        if self.config.drive.on && !was_driven {
            // Turned on from nothing: it starts where the knob is.
            self.drive_gains = Gains {
                into: self.config.drive.gain,
                out: self.config.drive.after,
            };
        }
        if was_levelled && !self.config.motion.levels {
            // Nothing moves the voices' levels any more: each is as loud as
            // its velocity again, and stays so.
            for voice in &mut self.voices {
                voice.gain = voice.base_gain;
                voice.gain_step = 0.0;
            }
        }
    }

    /// Starts a note. `velocity` is 1 to 127.
    ///
    /// With `glide` up, a note that starts while another is still held, at
    /// another pitch, does not start a voice of its own: the voice of the
    /// note before it slides to the new pitch and carries on, without a new
    /// attack, and lets go when the new note ends. That is a legato line,
    /// as on a mono synth. Notes that start together (a chord) never slide
    /// into each other.
    pub fn note_on(&mut self, pitch: u8, velocity: u8, ends: Ends) {
        if self.config.glide > 0.0
            && let Some(index) = self.legato_voice(pitch)
        {
            self.started += 1;
            let (config, slow, rate) = (self.config, self.slow, self.sample_rate);
            let voice = &mut self.voices[index];
            let from = voice.sounding_hz();
            voice.pitch = pitch;
            voice.hz = note_to_hz(pitch);
            voice.slide = (from / voice.hz).log2();
            voice.ends = ends;
            voice.started = self.started;
            voice.born = self.clock;
            voice.control(
                &config,
                &slow,
                rate,
                VOICE_PLACES[index],
                &mut self.motions[index],
            );
            if config.stacks.on {
                let moved = config.motion.on.then_some(&self.motions[index].moved);
                self.stacks[index].aim(voice, &config, moved);
            }
            return;
        }
        let index = self.pick_voice(pitch);
        let touch = f32::from(velocity.clamp(1, 127)) / 127.0;
        let config = self.config;
        self.started += 1;
        let voice = &mut self.voices[index];
        if !voice.active {
            // A voice that was silent starts clean, so the same note always
            // sounds the same. One that is still sounding keeps its phase and
            // rises from its current level instead, which avoids a click.
            //
            // Each voice starts at its own point in the cycle. If they all
            // started at zero, the notes of a chord would rise and peak
            // together and every chord would open with a thump.
            voice.phases = [(index as f32 * PHASE_SPREAD).fract(); 2];
            voice.tine_phase = 0.0;
            voice.filter.reset();
            self.drives[index] = [Drive::default(); 2];
            voice.amp = Envelope::IDLE;
            voice.filter_env = Envelope::IDLE;
            self.motions[index].env2 = Envelope::IDLE;
            // The copies of a unison stack start apart from each other too.
            voice.wave = WaveVoice {
                phases: std::array::from_fn(|copy| {
                    (index as f32 * PHASE_SPREAD + copy as f32 * UNISON_SPREAD).fract()
                }),
                ..WaveVoice::silent()
            };
            self.stacks[index].start(index, &config);
        }
        voice.active = true;
        voice.held = true;
        voice.ends = ends;
        voice.started = self.started;
        voice.born = self.clock;
        voice.pitch = pitch;
        voice.hz = note_to_hz(pitch);
        voice.slide = 0.0;
        voice.gain = 1.0 - config.vel_amp + config.vel_amp * touch * touch;
        voice.base_gain = voice.gain;
        voice.gain_step = 0.0;
        voice.touch = touch;
        voice.fm_level = 1.0;
        voice.tine_level = 1.0;
        voice.amp.gate_on(&config.amp);
        voice.filter_env.gate_on(&config.filter);
        voice.wave.env.gate_on(&config.wave.shape);
        let mine = &mut self.motions[index];
        mine.strike(&config, self.clock, velocity, &mut self.motion_noise);
        if config.motion.on {
            mine.aim(voice, &config, &self.slow, self.clock);
        }
        voice.control(
            &config,
            &self.slow,
            self.sample_rate,
            VOICE_PLACES[index],
            mine,
        );
        let stack = &mut self.stacks[index];
        stack.fresh = true;
        if config.stacks.on {
            stack.aim(voice, &config, config.motion.on.then_some(&mine.moved));
        }
    }

    /// The voice a new note takes: the one already playing that pitch, else a
    /// free one, else the quietest one that has been let go, else the oldest.
    fn pick_voice(&self, pitch: u8) -> usize {
        let voices = &self.voices;
        let by_level = |a: &usize, b: &usize| voices[*a].level().total_cmp(&voices[*b].level());
        (0..VOICES)
            .find(|index| voices[*index].active && voices[*index].pitch == pitch)
            .or_else(|| (0..VOICES).find(|index| !voices[*index].active))
            .or_else(|| {
                (0..VOICES)
                    .filter(|index| !voices[*index].held)
                    .min_by(by_level)
            })
            .or_else(|| (0..VOICES).min_by_key(|index| voices[*index].started))
            .unwrap_or(0)
    }

    /// The voice a legato note slides from: the newest one still held that
    /// started before this moment, unless a voice is sounding the new pitch
    /// already (that one is struck again instead).
    fn legato_voice(&self, pitch: u8) -> Option<usize> {
        let voices = &self.voices;
        if voices
            .iter()
            .any(|voice| voice.active && voice.pitch == pitch)
        {
            return None;
        }
        (0..VOICES)
            .filter(|index| {
                let voice = &voices[*index];
                voice.active && voice.held && voice.born < self.clock
            })
            .max_by_key(|index| voices[*index].started)
    }

    /// A key played by hand comes back up.
    pub fn note_off(&mut self, pitch: u8) {
        for voice in &mut self.voices {
            if voice.held && voice.ends == Ends::OnNoteOff && voice.pitch == pitch {
                voice.release();
            }
        }
    }

    /// The sequencer has reached `step`: notes that end there let go.
    pub fn release_due(&mut self, step: u64) {
        for voice in &mut self.voices {
            if voice.held && matches!(voice.ends, Ends::AtStep(end) if end <= step) {
                voice.release();
            }
        }
    }

    /// The transport stopped: every note the pattern was holding lets go.
    pub fn release_pattern(&mut self) {
        for voice in &mut self.voices {
            if voice.held && matches!(voice.ends, Ends::AtStep(_)) {
                voice.release();
            }
        }
    }

    pub fn release_all(&mut self) {
        for voice in &mut self.voices {
            if voice.held {
                voice.release();
            }
        }
    }

    /// Notes of the pattern that would be held past `step` end there
    /// instead: a part that is handed over on a bar line takes its notes
    /// with it.
    pub fn end_pattern_by(&mut self, step: u64) {
        for voice in &mut self.voices {
            if voice.held
                && let Ends::AtStep(end) = voice.ends
                && end > step
            {
                voice.ends = Ends::AtStep(step);
            }
        }
    }

    /// When a note of `steps` sixteenths started now would end.
    pub fn after_steps(&self, steps: u8, samples_per_step: f64) -> Ends {
        Ends::AtSample(self.clock + (f64::from(steps) * samples_per_step) as u64)
    }

    /// When a note started now would end if it is held for `samples`.
    pub fn after_samples(&self, samples: f64) -> Ends {
        Ends::AtSample(self.clock + samples.max(0.0) as u64)
    }

    /// Lines the LFO up with the song, if it is set to follow it. `position`
    /// is how far the song has played, in steps.
    pub fn sync_lfo(&mut self, position: f64) {
        if let Some(steps) = self.config.lfo_sync {
            let start = self.config.motion.lfo1.start;
            let cycles = if start > 0.0 {
                position / steps + f64::from(start)
            } else {
                position / steps
            };
            self.lfo_phase = cycles.fract() as f32;
            // The smooth random takes its next value on each new cycle of
            // the song (the stepped one, as it always did, never does).
            if self.config.lfo_shape == SMOOTH && cycles.max(0.0) as u64 != self.lfo_cycle {
                self.lfo_cycle = cycles.max(0.0) as u64;
                self.lfo_from = self.lfo_held;
                self.lfo_held = self.lfo_noise.tick();
            }
        }
        let lfo2 = &self.config.motion.lfo2;
        if self.config.motion.lfo2_track
            && let Some(steps) = lfo2.sync
        {
            self.lfo2
                .line_up(lfo2, steps, position, &mut self.lfo2_noise);
        }
        if let Some(steps) = self.config.wave.lfo_sync {
            let cycles = (position / steps).max(0.0);
            let lfo = &mut self.wave_lfo;
            lfo.phase = cycles.fract() as f32;
            if cycles as u64 != lfo.cycle {
                lfo.cycle = cycles as u64;
                lfo.from = lfo.held;
                lfo.held = self.wave_lfo_noise.tick();
            }
        }
    }

    /// What the wavetable is playing, for a screen to draw: which table,
    /// and where in it the newest voice reads (0 to 1), or where a note
    /// would start while none sounds. `None` while neither oscillator reads
    /// the table.
    pub fn wave(&self) -> Option<(u8, f32)> {
        self.config
            .wave
            .on
            .then_some((self.config.wave.table as u8, self.shown))
    }

    /// Where in the table each voice reads, 0 to 1, in the order of the
    /// voices: -1 for a voice that is silent, and for all of them while
    /// neither oscillator reads the table. For a screen that draws a line
    /// for every note that sounds.
    pub fn wave_voices(&self) -> [f32; VOICES] {
        std::array::from_fn(|index| {
            let voice = &self.voices[index];
            if self.config.wave.on && voice.active {
                voice.wave.aim
            } else {
                -1.0
            }
        })
    }

    /// How loud the track is, 0 to 1, before its level.
    pub fn level(&self) -> f32 {
        self.level
    }

    pub fn voices(&self) -> u8 {
        self.voices.iter().filter(|voice| voice.active).count() as u8
    }

    /// Where the LFO has pushed the track across the stereo field, -1 to 1
    /// (nowhere while it moves each voice by itself instead).
    pub fn pan_offset(&self) -> f32 {
        self.config.track_pan * self.slow.lfo
    }

    /// One stereo frame of the track.
    pub fn tick(&mut self) -> [f32; 2] {
        if self.clock.is_multiple_of(u64::from(CONTROL_INTERVAL)) {
            self.slow_tick();
        }
        self.clock += 1;
        self.advance_lfo();

        let noise = self.noise.tick();
        if self.config.drive.on {
            let gains = &mut self.drive_gains;
            glide(&mut gains.into, self.config.drive.gain, self.drive_glide);
            glide(&mut gains.out, self.config.drive.after, self.drive_glide);
        }
        let gains = self.drive_gains;
        let config = &self.config;
        let mut sum = [0.0_f32; 2];
        if config.stacks.on {
            // Iteration 16, package C: the rich way, out of line.
            sum = Self::tick_rich_voices(
                &mut self.voices,
                &mut self.drives,
                &mut self.stacks,
                config,
                self.bank,
                noise,
                gains,
            );
        } else if config.wave.on && config.classic {
            let table = self.bank.table(config.wave.table);
            for voice in &mut self.voices {
                if voice.active {
                    let sample = voice.tick_wave(config, table, noise);
                    sum[0] += sample[0] * voice.pan[0];
                    sum[1] += sample[1] * voice.pan[1];
                }
            }
        } else if config.wave.on {
            let table = self.bank.table(config.wave.table);
            for (voice, drives) in self.voices.iter_mut().zip(&mut self.drives) {
                if voice.active {
                    let sample = voice.tick_wave_shaped(config, table, noise, gains, drives);
                    sum[0] += sample[0] * voice.pan[0];
                    sum[1] += sample[1] * voice.pan[1];
                }
            }
        } else if !config.classic {
            for (voice, drives) in self.voices.iter_mut().zip(&mut self.drives) {
                if voice.active {
                    let sample = voice.tick_shaped(config, noise, gains, drives);
                    sum[0] += sample * voice.pan[0];
                    sum[1] += sample * voice.pan[1];
                }
            }
        } else {
            for voice in &mut self.voices {
                if voice.active {
                    let sample = voice.tick(config, noise);
                    sum[0] += sample * voice.pan[0];
                    sum[1] += sample * voice.pan[1];
                }
            }
        }
        let tremolo = 1.0 - config.track_amp * (0.5 - 0.5 * self.slow.lfo);
        glide(&mut self.tremolo, tremolo, self.tremolo_glide);
        let mut out = [0.0; 2];
        for side in 0..2 {
            let rumble = &mut self.rumble[side];
            *rumble = flush(*rumble + (sum[side] - *rumble) * self.rumble_rate);
            out[side] = (sum[side] - *rumble) * self.tremolo;
        }
        self.add_chorus(out)
    }

    /// One sample of every voice the rich way (iteration 16, package C),
    /// placed.
    fn tick_rich_voices(
        voices: &mut [Voice; VOICES],
        drives: &mut [[Drive; 2]; VOICES],
        stacks: &mut [Stack; VOICES],
        config: &Config,
        bank: &Bank,
        noise: f32,
        gains: Gains,
    ) -> [f32; 2] {
        let tables = [
            bank.table(config.wave.table),
            bank.table(config.stacks.second_table),
        ];
        let mut sum = [0.0_f32; 2];
        for ((voice, drives), stack) in voices.iter_mut().zip(drives).zip(stacks) {
            if voice.active {
                let sample = voice.tick_rich(stack, config, tables, noise, gains, drives);
                sum[0] += sample[0] * voice.pan[0];
                sum[1] += sample[1] * voice.pan[1];
            }
        }
        sum
    }

    /// Mixes in two copies of the track from a few milliseconds ago, one for
    /// each side, read at a distance that sweeps slowly back and forth. The
    /// sweep bends their pitch a little, and the two sides sweep in opposite
    /// directions, which is what makes it wide.
    fn add_chorus(&mut self, dry: [f32; 2]) -> [f32; 2] {
        let len = self.chorus_line.len();
        self.chorus_line[self.chorus_write] = (dry[0] + dry[1]) * 0.5;
        self.chorus_phase = wrap(self.chorus_phase + self.config.chorus_step);
        glide(&mut self.chorus, self.config.chorus, self.chorus_glide);
        let mut out = dry;
        if self.chorus > 0.0 {
            let sweep = (self.chorus_phase * TAU).sin() * self.config.chorus_sweep;
            for (side, direction) in [1.0, -1.0].into_iter().enumerate() {
                let centre = CHORUS_SECONDS[side] * self.sample_rate;
                let behind = (centre + sweep * direction).clamp(1.0, (len - 2) as f32);
                let whole = behind as usize;
                let part = behind - whole as f32;
                let near = self.chorus_line[(self.chorus_write + len - whole) % len];
                let far = self.chorus_line[(self.chorus_write + len - whole - 1) % len];
                let wet = near + (far - near) * part;
                // At full amount the copy is as loud as the sound itself.
                // The two rarely line up, so this keeps the level about the
                // same all the way up the knob.
                let dry_gain = 1.0 - CHORUS_DRY_LOSS * self.chorus;
                let wet_gain = (1.0 - CHORUS_DRY_LOSS) * self.chorus;
                out[side] = dry[side] * dry_gain + wet * wet_gain;
            }
        }
        self.chorus_write = (self.chorus_write + 1) % len;
        out
    }

    fn advance_lfo(&mut self) {
        self.lfo_phase += self.config.lfo_step;
        if self.lfo_phase >= 1.0 {
            self.lfo_phase -= self.lfo_phase.floor();
            // Locked to the song, the smooth random takes its values on the
            // song's cycles instead (`sync_lfo`).
            if self.config.lfo_shape != SMOOTH || self.config.lfo_sync.is_none() {
                self.lfo_from = self.lfo_held;
                self.lfo_held = self.lfo_noise.tick();
            }
        }
    }

    /// The track's second LFO, one tick of the slow clock on: where it is
    /// (free; locked to the song it is put in place on every step).
    fn lfo2_tick(&mut self) -> f32 {
        let lfo2 = &self.config.motion.lfo2;
        if lfo2.sync.is_none() {
            self.lfo2
                .advance(lfo2.step * CONTROL_INTERVAL as f32, &mut self.lfo2_noise);
        }
        self.lfo2.value(lfo2.shape)
    }

    /// What moves the newest voice (`MOTION_VALUES`), for a screen: where
    /// each LFO is and how far it reaches, the second envelope, and what the
    /// matrix adds to each target. While none sounds, where the track's
    /// LFOs are (or a new note's would start), and nothing moved.
    pub fn motion(&self) -> [f32; MOTION_COUNT] {
        let motion = &self.config.motion;
        let newest = (0..VOICES)
            .filter(|index| self.voices[*index].active)
            .max_by_key(|index| self.voices[*index].started)
            .map(|index| &self.motions[index]);
        let mut report = [0.0; MOTION_COUNT];
        let free = |set: &LfoSet| if set.fades() { 0.0 } else { 1.0 };
        report[0] = if motion.lfo1.each_note {
            newest.map_or(motion.lfo1.start, |mine| mine.lfo1.phase)
        } else {
            self.lfo_phase
        };
        report[2] = if motion.lfo2.each_note {
            newest.map_or(motion.lfo2.start, |mine| mine.lfo2.phase)
        } else {
            self.lfo2.phase
        };
        match newest {
            Some(mine) if motion.on => {
                report[1] = if motion.lfo1_voices {
                    mine.lfo1_reach
                } else {
                    1.0
                };
                report[3] = mine.lfo2_reach;
                report[4] = mine.env2.level;
                report[5..5 + TARGETS].copy_from_slice(&mine.moved);
            }
            _ => {
                report[1] = free(&motion.lfo1);
                report[3] = free(&motion.lfo2);
            }
        }
        report
    }

    /// Puts it where it would be after a long silence, for a synth that has
    /// not been worked out while it was silent: its cutoff where it was
    /// gliding to, and its slow motions read.
    pub fn wake(&mut self) {
        self.slow.cutoff = self.config.cutoff;
        self.slow_tick();
    }

    fn slow_tick(&mut self) {
        let config = self.config;
        let lfo = lfo_value(
            config.lfo_shape,
            self.lfo_phase,
            self.lfo_held,
            self.lfo_from,
        );
        glide(&mut self.slow.cutoff, config.cutoff, self.cutoff_glide);
        self.slow.lfo = lfo;
        self.slow.pitch = if config.lfo_pitch > 0.0 {
            (config.lfo_pitch * lfo / 12.0).exp2()
        } else {
            1.0
        };
        if config.wave.on {
            self.slow.wave = self.wave_lfo_tick(&config.wave);
        }
        if config.motion.lfo2_track {
            self.slow.lfo2 = self.lfo2_tick();
        }

        let mut level = 0.0_f32;
        let mut newest = None;
        for (((voice, place), mine), stack) in self
            .voices
            .iter_mut()
            .zip(VOICE_PLACES)
            .zip(self.motions.iter_mut())
            .zip(self.stacks.iter_mut())
        {
            if !voice.active {
                continue;
            }
            if voice.held && matches!(voice.ends, Ends::AtSample(end) if end <= self.clock) {
                voice.release();
            }
            if voice.slide != 0.0 {
                voice.slide *= config.glide;
                if voice.slide.abs() < GLIDE_DONE_OCTAVES {
                    voice.slide = 0.0;
                }
            }
            if config.wave.on {
                voice.wave.env.tick(&config.wave.shape);
            }
            if config.motion.on {
                mine.move_on(
                    voice,
                    &config,
                    &self.slow,
                    self.clock,
                    &mut self.motion_noise,
                );
            }
            voice.control(&config, &self.slow, self.sample_rate, place, mine);
            if config.stacks.on {
                stack.aim(voice, &config, config.motion.on.then_some(&mine.moved));
            }
            level = level.max(voice.level());
            if newest.is_none_or(|(started, _)| voice.started > started) {
                newest = Some((voice.started, voice.wave.aim));
            }
        }
        self.level = level;
        if config.wave.on {
            self.shown = newest.map_or_else(
                || {
                    let at = (config.wave.position + self.slow.wave).clamp(0.0, 1.0);
                    config
                        .stacks
                        .snap
                        .map_or(at, |(frames, _)| snapped(at, frames).1)
                },
                |(_, aim)| aim,
            );
        }
    }

    /// Where the position's LFO is (as how far it moves the position), and
    /// one tick of the slow clock further on.
    fn wave_lfo_tick(&mut self, config: &WaveConfig) -> f32 {
        let lfo = &mut self.wave_lfo;
        let value = lfo_value(config.lfo_shape, lfo.phase, lfo.held, lfo.from);
        lfo.phase += config.lfo_step;
        if lfo.phase >= 1.0 {
            lfo.phase -= lfo.phase.floor();
            lfo.from = lfo.held;
            lfo.held = self.wave_lfo_noise.tick();
        }
        config.lfo * (0.5 + 0.5 * value)
    }
}
