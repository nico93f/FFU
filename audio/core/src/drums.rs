//! The drum voices. Each plays one sound at a time and produces one sample
//! per `tick`. Their parameters are read once per block through `configure`.
//!
//! Every hit is tuned on its own (iteration 16, package D): `trigger` takes
//! how many semitones it is up or down from where the parameters put the
//! drum, and the whole drum moves by that, as a sample played faster would
//! (its body, its bands of noise, its metal), its times as they are. A drum
//! track has two of its voice (`Pair`): a hit at another tune than the one
//! ringing takes the other, so that a low tom rings on under the high one
//! that answers it, and a hit at the same tune strikes its own again, as a
//! drum always did.

use std::f32::consts::TAU;

use crate::filter::{Noise, Svf, SvfCoefs, decay_per_sample, flush, warp};
use crate::params::{ClapParam, CymbalParam, HatParam, KickParam, SnareParam};

/// Below this an envelope is treated as finished and the voice goes fully
/// silent (exact zeros), about -80 dB.
pub(crate) const SILENCE: f32 = 1.0e-4;

fn semitones(amount: f32) -> f32 {
    (amount / 12.0).exp2()
}

/// What the engine asks of every kind of drum voice.
pub trait Drum {
    fn configure(&mut self, params: &[f32]);
    /// `gain` is how hard it was hit, 0 to 1; `tune` how many semitones this
    /// one hit is up (or down) from where the parameters put the drum.
    fn trigger(&mut self, gain: f32, tune: f32);
    fn level(&self) -> f32;
    fn is_active(&self) -> bool;
    fn tick(&mut self) -> f32;
}

/// Two voices of one drum, for hits at two tunes. A hit goes to the voice
/// last struck at its tune; failing that to one that is silent, or the one
/// struck longer ago, retuned. Every hit at one tune is the first voice's,
/// so a drum played at one tune is exactly the one voice it always was, and
/// the second is never worked out.
pub struct Pair<D> {
    voices: [D; 2],
    tunes: [f32; 2],
    /// The voice struck last.
    last: usize,
}

impl<D: Drum> Pair<D> {
    /// `make` makes a voice from the sample rate and the seed of its noise:
    /// the first gets `seed`, the second one of its own.
    pub fn new(make: fn(f32, u32) -> D, sample_rate: f32, seed: u32) -> Self {
        Self {
            voices: [
                make(sample_rate, seed),
                make(sample_rate, seed.rotate_left(16) ^ 0x6A09_E667),
            ],
            tunes: [0.0; 2],
            last: 0,
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        for voice in &mut self.voices {
            voice.configure(params);
        }
    }

    pub fn trigger(&mut self, gain: f32, tune: f32) {
        let [first, second] = &self.voices;
        let which = if self.tunes[0] == tune {
            0
        } else if self.tunes[1] == tune && second.is_active() {
            1
        } else if !first.is_active() {
            0
        } else if !second.is_active() {
            1
        } else {
            1 - self.last
        };
        self.tunes[which] = tune;
        self.last = which;
        self.voices[which].trigger(gain, tune);
    }

    pub fn level(&self) -> f32 {
        let first = self.voices[0].level();
        if self.voices[1].is_active() {
            first.max(self.voices[1].level())
        } else {
            first
        }
    }

    /// How many of the two are sounding.
    pub fn sounding(&self) -> u8 {
        u8::from(self.voices[0].is_active()) + u8::from(self.voices[1].is_active())
    }

    pub fn tick(&mut self) -> f32 {
        let out = self.voices[0].tick();
        // The second only while it sounds: a drum of one tune adds nothing,
        // not even a zero.
        if self.voices[1].is_active() {
            out + self.voices[1].tick()
        } else {
            out
        }
    }
}

impl Pair<Hat> {
    /// Both voices of the open hat close with the pedal.
    pub fn choke(&mut self) {
        for voice in &mut self.voices {
            voice.choke();
        }
    }
}

/// A sine whose pitch drops quickly from a thump to a low tone, pushed into
/// saturation for punch, with an optional click on the front. Tuned higher
/// it is a tom.
pub struct Kick {
    sample_rate: f32,
    active: bool,
    gain: f32,
    /// This hit's pitch against the parameters', as a ratio.
    tune: f32,
    phase: f32,
    amp: f32,
    rise: f32,
    pitch: f32,
    click: f32,
    noise: Noise,
    tone: Svf,

    end_hz: f32,
    sweep_hz: f32,
    amp_decay: f32,
    pitch_decay: f32,
    click_decay: f32,
    rise_step: f32,
    drive: f32,
    drive_norm: f32,
    click_level: f32,
    tone_coefs: SvfCoefs,
}

impl Kick {
    /// How hard the sine is pushed at full drive.
    const MAX_DRIVE: f32 = 5.0;
    const CLICK_SECONDS: f32 = 0.012;

    /// `seed` starts the noise of its click.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        Self {
            sample_rate,
            active: false,
            gain: 0.0,
            tune: 1.0,
            phase: 0.0,
            amp: 0.0,
            rise: 0.0,
            pitch: 0.0,
            click: 0.0,
            noise: Noise::new(seed),
            tone: Svf::default(),
            end_hz: 0.0,
            sweep_hz: 0.0,
            amp_decay: 0.0,
            pitch_decay: 0.0,
            click_decay: decay_per_sample(Self::CLICK_SECONDS, sample_rate),
            rise_step: 1.0,
            drive: 1.0,
            drive_norm: 1.0,
            click_level: 0.0,
            tone_coefs: SvfCoefs::default(),
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: KickParam| params[param.index()];
        self.end_hz = get(KickParam::Pitch);
        self.sweep_hz = self.end_hz * (semitones(get(KickParam::Sweep)) - 1.0);
        self.amp_decay = decay_per_sample(get(KickParam::Decay), self.sample_rate);
        self.pitch_decay = decay_per_sample(get(KickParam::SweepTime), self.sample_rate);
        let attack = get(KickParam::Attack) * self.sample_rate;
        self.rise_step = if attack >= 1.0 { 1.0 / attack } else { 1.0 };
        self.drive = 1.0 + (Self::MAX_DRIVE - 1.0) * get(KickParam::Drive);
        // Keeps the loudest moment at full scale however hard it is driven.
        self.drive_norm = 1.0 / self.drive.tanh();
        self.click_level = get(KickParam::Click);
        self.tone_coefs = SvfCoefs::new(get(KickParam::Tone), 0.0, self.sample_rate);
    }

    /// `gain` is how hard it was hit, 0 to 1. `semitones` moves this one hit
    /// up or down from where the parameters put it.
    pub fn trigger(&mut self, gain: f32, tune_semitones: f32) {
        self.active = true;
        self.gain = gain;
        self.tune = semitones(tune_semitones);
        self.phase = 0.0;
        self.amp = 1.0;
        self.rise = 0.0;
        self.pitch = 1.0;
        self.click = 1.0;
    }

    pub fn level(&self) -> f32 {
        if self.active {
            self.amp * self.gain
        } else {
            0.0
        }
    }

    pub fn is_active(&self) -> bool {
        self.active
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        // The phase moves before the first sample is taken, so the sample a
        // trigger lands on is already non-zero. (The tune moves the body
        // alone: a tom tuned up keeps its tone and its click.)
        let hz = (self.end_hz + self.sweep_hz * self.pitch) * self.tune;
        self.phase = (self.phase + hz / self.sample_rate).fract();
        self.rise = (self.rise + self.rise_step).min(1.0);
        let body = ((self.phase * TAU).sin() * self.amp * self.drive).tanh() * self.drive_norm;
        let click = self.noise.tick() * self.click * self.click_level;
        let out = self.tone.tick(body + click, &self.tone_coefs).low * self.rise * self.gain;
        self.amp *= self.amp_decay;
        // The quick envelopes are long gone before the slow one ends: keep
        // them from sinking into denormal numbers meanwhile.
        self.pitch = flush(self.pitch * self.pitch_decay);
        self.click = flush(self.click * self.click_decay);
        if self.amp < SILENCE {
            self.active = false;
            self.tone.reset();
        }
        out
    }
}

/// A short pitched thud under a burst of filtered noise. With a high, short
/// body and little noise it is a rim click.
///
/// Since iteration 16's package D its noise can be jingles instead: a few
/// resonances (the frame and two sizes of jingle) struck by the noise each
/// time the jingles clash, which they go on doing at random, fewer and
/// softer, for as long as the shake lasts: a tambourine, a shaken one or
/// sleigh bells. After the "physically informed" shakers of P. R. Cook
/// ("Physically Informed Sonic Modeling (PhISM): Synthesis of Percussive
/// Sounds", Computer Music Journal 21:3, 1997): collisions whose chance and
/// strength fall with the shake's energy, each exciting resonant filters.
/// Worked out only while `jingle` is turned up.
pub struct Snare {
    sample_rate: f32,
    active: bool,
    gain: f32,
    /// This hit's pitch against the parameters', as a ratio: the body, the
    /// noise's band and the jingles move by it.
    tune: f32,
    noise: Noise,
    low_cut: Svf,
    high_cut: Svf,
    phase: f32,
    body: f32,
    rattle: f32,
    pitch: f32,
    /// The jingles' resonances, what strikes them now (a clash dying away),
    /// how much shake is left, and when they clash.
    rings: [Svf; Self::JINGLES],
    clatter: f32,
    shaking: f32,
    clashes: Noise,

    end_hz: f32,
    sweep_hz: f32,
    body_level: f32,
    noise_level: f32,
    body_decay: f32,
    rattle_decay: f32,
    pitch_decay: f32,
    /// The noise's band and the jingles' pitch as the knobs have them,
    /// before this hit's tune.
    low_hz: f32,
    high_hz: f32,
    jingle_hz: f32,
    low_coefs: SvfCoefs,
    high_coefs: SvfCoefs,
    jingle: f32,
    shake_decay: f32,
    clatter_decay: f32,
    ring_coefs: [SvfCoefs; Self::JINGLES],
}

impl Snare {
    const JINGLES: usize = 3;
    /// The frame, and two sizes of jingle, against `jingle_hz`; how sharp
    /// each is (its Q) and how loud. After the resonances Cook gives a
    /// tambourine (about 2.3, 5.6 and 8.1 kHz), not taken from any code.
    const RING_RATIOS: [f32; Self::JINGLES] = [0.41, 1.0, 1.45];
    const RING_Q: [f32; Self::JINGLES] = [12.0, 80.0, 80.0];
    const RING_LEVELS: [f32; Self::JINGLES] = [0.45, 1.0, 0.8];
    /// Brings the jingles up to about the loudness of the noise they stand
    /// in for (a narrow band of noise is quiet).
    const JINGLE_GAIN: f32 = 9.0;
    /// How long a clash strikes the jingles, to fall 60 dB.
    const CLATTER_SECONDS: f32 = 0.004;
    /// The chance of a clash in a sample at the shake's full energy (about
    /// fourteen hundred a second at 48 kHz), and how hard one is at the
    /// least, against that energy.
    const CLASHES: f32 = 0.03;
    const SOFTEST_CLASH: f32 = 0.3;

    /// `seed` starts its noise.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        Self {
            sample_rate,
            active: false,
            gain: 0.0,
            tune: 1.0,
            noise: Noise::new(seed),
            low_cut: Svf::default(),
            high_cut: Svf::default(),
            phase: 0.0,
            body: 0.0,
            rattle: 0.0,
            pitch: 0.0,
            rings: [Svf::default(); Self::JINGLES],
            clatter: 0.0,
            shaking: 0.0,
            clashes: Noise::new(seed.rotate_left(7) ^ 0x3C6E_F372),
            end_hz: 0.0,
            sweep_hz: 0.0,
            body_level: 0.0,
            noise_level: 0.0,
            body_decay: 0.0,
            rattle_decay: 0.0,
            pitch_decay: 0.0,
            low_hz: 0.0,
            high_hz: 0.0,
            jingle_hz: 0.0,
            low_coefs: SvfCoefs::default(),
            high_coefs: SvfCoefs::default(),
            jingle: 0.0,
            shake_decay: 0.0,
            clatter_decay: decay_per_sample(Self::CLATTER_SECONDS, sample_rate),
            ring_coefs: [SvfCoefs::default(); Self::JINGLES],
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: SnareParam| params[param.index()];
        self.end_hz = get(SnareParam::Pitch);
        self.sweep_hz = self.end_hz * (semitones(get(SnareParam::Sweep)) - 1.0);
        self.body_level = get(SnareParam::Body);
        self.noise_level = get(SnareParam::Noise);
        self.body_decay = decay_per_sample(get(SnareParam::BodyDecay), self.sample_rate);
        self.rattle_decay = decay_per_sample(get(SnareParam::NoiseDecay), self.sample_rate);
        self.pitch_decay = decay_per_sample(get(SnareParam::SweepTime), self.sample_rate);
        self.low_hz = get(SnareParam::NoiseLow);
        self.high_hz = get(SnareParam::NoiseHigh);
        self.jingle = get(SnareParam::Jingle);
        self.jingle_hz = get(SnareParam::JingleHz);
        let shake = get(SnareParam::Shake);
        self.shake_decay = if shake > 0.0 {
            decay_per_sample(shake, self.sample_rate)
        } else {
            0.0
        };
        self.tune_bands();
    }

    /// The noise's band, and the jingles, where this hit's tune puts them.
    fn tune_bands(&mut self) {
        self.low_coefs = SvfCoefs::new(self.low_hz * self.tune, 0.15, self.sample_rate);
        self.high_coefs = SvfCoefs::new(self.high_hz * self.tune, 0.0, self.sample_rate);
        if self.jingle > 0.0 {
            for (index, coefs) in self.ring_coefs.iter_mut().enumerate() {
                let hz = self.jingle_hz * Self::RING_RATIOS[index] * self.tune;
                *coefs = SvfCoefs::damped(warp(hz, self.sample_rate), 1.0 / Self::RING_Q[index]);
            }
        }
    }

    pub fn trigger(&mut self, gain: f32, tune: f32) {
        let ratio = semitones(tune);
        if ratio != self.tune {
            self.tune = ratio;
            self.tune_bands();
        }
        self.active = true;
        self.gain = gain;
        self.phase = 0.0;
        self.body = 1.0;
        self.rattle = 1.0;
        self.pitch = 1.0;
        if self.jingle > 0.0 {
            // The strike is the first clash; the shake brings the rest.
            self.clatter = 1.0;
            self.shaking = if self.shake_decay > 0.0 { 1.0 } else { 0.0 };
        }
    }

    pub fn level(&self) -> f32 {
        if self.active {
            self.body.max(self.rattle) * self.gain
        } else {
            0.0
        }
    }

    pub fn is_active(&self) -> bool {
        self.active
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        let hz = (self.end_hz + self.sweep_hz * self.pitch) * self.tune;
        self.phase = (self.phase + hz / self.sample_rate).fract();
        let thud = (self.phase * TAU).sin() * self.body * self.body_level;
        let mut source = self.noise.tick();
        if self.jingle > 0.0 {
            source = self.jingles(source);
        }
        let band = self.low_cut.tick(source, &self.low_coefs).high;
        let hiss = self.high_cut.tick(band, &self.high_coefs).low * self.rattle * self.noise_level;
        self.body = flush(self.body * self.body_decay);
        self.rattle = flush(self.rattle * self.rattle_decay);
        self.pitch = flush(self.pitch * self.pitch_decay);
        if self.body * self.body_level < SILENCE && self.rattle * self.noise_level < SILENCE {
            self.active = false;
            self.low_cut.reset();
            self.high_cut.reset();
            self.rings = [Svf::default(); Self::JINGLES];
            self.clatter = 0.0;
            self.shaking = 0.0;
        }
        (thud + hiss) * self.gain
    }

    /// The noise, with `jingle` of it the jingles: rung by the noise while a
    /// clash strikes them, a clash now and then while the shake lasts.
    fn jingles(&mut self, noise: f32) -> f32 {
        if self.shaking > 0.0 {
            if self.clashes.unipolar() < Self::CLASHES * self.shaking {
                let hard =
                    Self::SOFTEST_CLASH + (1.0 - Self::SOFTEST_CLASH) * self.clashes.unipolar();
                self.clatter = self.clatter.max(self.shaking * hard);
            }
            self.shaking *= self.shake_decay;
            if self.shaking < SILENCE {
                self.shaking = 0.0;
            }
        }
        let struck = noise * self.clatter;
        let mut ring = 0.0;
        for (index, filter) in self.rings.iter_mut().enumerate() {
            ring += filter.tick(struck, &self.ring_coefs[index]).band * Self::RING_LEVELS[index];
        }
        self.clatter = flush(self.clatter * self.clatter_decay);
        noise * (1.0 - self.jingle) + ring * Self::JINGLE_GAIN * self.jingle
    }
}

/// A tick of high-passed noise, or of six square waves that do not line up,
/// which is what gives a drum machine's hat its metal. With a long decay it
/// is an open hat or a cymbal.
pub struct Hat {
    sample_rate: f32,
    active: bool,
    /// Cut off by another track: it is dying away quickly instead of at its
    /// own pace.
    choked: bool,
    /// Hit on this very sample: nothing of it has sounded yet.
    fresh: bool,
    gain: f32,
    /// This hit's pitch against the parameters', as a ratio: the metal and
    /// both cuts move by it.
    tune: f32,
    noise: Noise,
    low_cut: Svf,
    high_cut: Svf,
    amp: f32,
    phases: [f32; 6],

    amp_decay: f32,
    choke_decay: f32,
    metal: f32,
    /// How far each of the metal's squares turns in a sample, at this tune.
    turns: [f32; 6],
    /// The cuts as the knobs have them, before the tune.
    tone_hz: f32,
    high_cut_hz: f32,
    low_coefs: SvfCoefs,
    high_coefs: SvfCoefs,
}

impl Hat {
    /// Pitches with no simple ratio between any two of them.
    const METAL_HZ: [f32; 6] = [263.0, 383.0, 431.0, 547.0, 659.0, 827.0];
    /// How long a choked hat takes to be gone: a pedal closing, not a cut.
    const CHOKE_SECONDS: f32 = 0.03;

    /// `seed` starts its noise.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        let mut hat = Self {
            sample_rate,
            active: false,
            choked: false,
            fresh: false,
            gain: 0.0,
            tune: 1.0,
            noise: Noise::new(seed),
            low_cut: Svf::default(),
            high_cut: Svf::default(),
            amp: 0.0,
            phases: [0.0; 6],
            amp_decay: 0.0,
            choke_decay: decay_per_sample(Self::CHOKE_SECONDS, sample_rate),
            metal: 0.0,
            turns: [0.0; 6],
            tone_hz: 0.0,
            high_cut_hz: 0.0,
            low_coefs: SvfCoefs::default(),
            high_coefs: SvfCoefs::default(),
        };
        hat.tune_metal();
        hat
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: HatParam| params[param.index()];
        self.amp_decay = decay_per_sample(get(HatParam::Decay), self.sample_rate);
        self.metal = get(HatParam::Metal);
        self.tone_hz = get(HatParam::Tone);
        self.high_cut_hz = get(HatParam::HighCut);
        self.tune_bands();
    }

    fn tune_bands(&mut self) {
        self.low_coefs = SvfCoefs::new(self.tone_hz * self.tune, 0.3, self.sample_rate);
        self.high_coefs = SvfCoefs::new(self.high_cut_hz * self.tune, 0.0, self.sample_rate);
    }

    fn tune_metal(&mut self) {
        for (turn, hz) in self.turns.iter_mut().zip(Self::METAL_HZ) {
            *turn = hz * self.tune / self.sample_rate;
        }
    }

    pub fn trigger(&mut self, gain: f32, tune: f32) {
        let ratio = semitones(tune);
        if ratio != self.tune {
            self.tune = ratio;
            self.tune_bands();
            self.tune_metal();
        }
        self.active = true;
        self.choked = false;
        self.fresh = true;
        self.gain = gain;
        self.amp = 1.0;
    }

    /// Cuts the sound short, the way closing the pedal silences an open hat.
    /// It fades over a few milliseconds and ends in exact silence. A hit
    /// that was struck at the same moment is left alone: played together,
    /// the open hat is the one that is heard, whichever came first.
    pub fn choke(&mut self) {
        self.choked = self.active && !self.fresh;
    }

    pub fn level(&self) -> f32 {
        if self.active {
            self.amp * self.gain
        } else {
            0.0
        }
    }

    pub fn is_active(&self) -> bool {
        self.active
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        self.fresh = false;
        let mut source = self.noise.tick() * (1.0 - self.metal);
        if self.metal > 0.0 {
            let mut cluster = 0.0;
            for (phase, turn) in self.phases.iter_mut().zip(self.turns) {
                *phase = (*phase + turn).fract();
                cluster += if *phase < 0.5 { 1.0 } else { -1.0 };
            }
            source += cluster / 3.0 * self.metal;
        }
        let band = self.low_cut.tick(source, &self.low_coefs).high;
        let out = self.high_cut.tick(band, &self.high_coefs).low * self.amp * self.gain;
        self.amp *= if self.choked {
            self.choke_decay
        } else {
            self.amp_decay
        };
        if self.amp < SILENCE {
            self.active = false;
            self.choked = false;
            self.low_cut.reset();
            self.high_cut.reset();
        }
        out
    }
}

/// A ride or a crash. Its wash is the hat's sound, left to ring (exactly the
/// hat while the knobs past its four are at zero), and beyond it:
///
/// - the ping: the ring of the struck metal, eighteen partials that do not
///   line up, each beating slowly against a twin a few hertz away, the
///   higher ones dying sooner, struck at once and left to ring (a hit while
///   they still ring adds to them, as a stick does to a ride);
/// - the tick: the stick's click, a few milliseconds of noise;
/// - the swell: the wash blooming over a moment after the strike instead of
///   starting at its loudest, and the tick spread over that moment too (a
///   brush is all swell);
/// - darkening: the wash losing its highs as it fades, as metal does.
///
/// Each is worked out only while it is turned up.
pub struct Cymbal {
    sample_rate: f32,
    /// This hit's pitch against the parameters', as a ratio: the wash, the
    /// ping, the tick and the darkening move by it.
    tune: f32,
    wash: Hat,
    /// The tick's own noise, so that the wash's runs as the hat's does.
    noise: Noise,
    /// Each partial as a point turning round and shrinking: (x, y), heard as y.
    modes: [[f32; 2]; Self::MODES],
    /// How far each turns and shrinks in a sample: r cos w, r sin w.
    turns: [[f32; 2]; Self::MODES],
    /// How loud each is struck.
    strikes: [f32; Self::MODES],
    /// How loud the partials could still be, together: when it is under
    /// silence they are put to rest.
    ring: f32,
    /// How fast the slowest partial dies, a sample.
    ring_decay: f32,
    tick: f32,
    tick_gain: f32,
    tick_band: Svf,
    rise: f32,
    /// What the hat's wash is darkened by, after it.
    dark: Svf,
    dark_coefs: SvfCoefs,
    /// Samples until the darkening is worked out again.
    dark_countdown: u32,

    ping_level: f32,
    ping_hz: f32,
    ping_seconds: f32,
    tick_level: f32,
    tick_decay: f32,
    tick_coefs: SvfCoefs,
    /// How much the wash rises in a sample while it swells, or 0 for none.
    rise_step: f32,
    darken: f32,
    high_cut: f32,
}

impl Cymbal {
    const PARTIALS: usize = 18;
    const MODES: usize = 2 * Self::PARTIALS;
    /// Each partial's pitch against `ping_pitch`, its level, and how far
    /// above it its twin sits (a fraction of its pitch: a few hertz of
    /// beating). Made up to sound like metal, not taken from a cymbal: two
    /// quiet ones low down for the hum, and a dense cluster round the ping.
    const RATIOS: [f32; Self::PARTIALS] = [
        0.17, 0.29, 0.78, 0.86, 1.0, 1.07, 1.16, 1.27, 1.35, 1.48, 1.61, 1.73, 1.89, 2.06, 2.27,
        2.51, 2.83, 3.2,
    ];
    const LEVELS: [f32; Self::PARTIALS] = [
        0.06, 0.1, 0.55, 0.62, 1.0, 0.7, 0.82, 0.66, 0.58, 0.62, 0.5, 0.46, 0.42, 0.36, 0.32, 0.27,
        0.22, 0.18,
    ];
    const TWINS: [f32; Self::PARTIALS] = [
        0.0036, 0.0029, 0.0023, 0.0031, 0.0012, 0.0027, 0.0016, 0.0034, 0.0021, 0.0013, 0.0029,
        0.0018, 0.0025, 0.0011, 0.0033, 0.0019, 0.0024, 0.0014,
    ];
    const TWIN_LEVEL: f32 = 0.7;
    /// A partial's ring is `ping_decay` times its ratio to this power, the
    /// high ones dying first, and the low ones no more than half as long
    /// again.
    const DECAY_TILT: f32 = -0.7;
    const LONGEST: f32 = 1.5;
    /// Brings `ping` 1 to about the loudness of the wash at its start.
    const PING_SCALE: f32 = 0.26;
    /// The tick: how loud at `tick` 1, how long at the least (to fall 60 dB;
    /// a swell makes it longer), and the middle of the band of noise it is.
    const TICK_SCALE: f32 = 2.5;
    const TICK_SECONDS: f32 = 0.025;
    const TICK_HZ: f32 = 4_000.0;
    /// How often the darkening is worked out, in samples.
    const DARK_EVERY: u32 = 32;
    /// The darkening's cut follows the wash's level to this power, times
    /// `darken`: at full `darken` it is an octave lower by the time the wash
    /// has fallen 20 dB, two by 40 dB. Never under the lowest.
    const DARK_POWER: f32 = 0.3;
    const DARK_LOWEST_HZ: f32 = 500.0;

    /// `seed` starts its noise.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        Self {
            sample_rate,
            tune: 1.0,
            wash: Hat::new(sample_rate, seed),
            noise: Noise::new(seed ^ 0x9E37_79B9),
            modes: [[0.0; 2]; Self::MODES],
            turns: [[0.0; 2]; Self::MODES],
            strikes: [0.0; Self::MODES],
            ring: 0.0,
            ring_decay: 0.0,
            tick: 0.0,
            tick_gain: 0.0,
            tick_band: Svf::default(),
            rise: 1.0,
            dark: Svf::default(),
            dark_coefs: SvfCoefs::default(),
            dark_countdown: 0,
            ping_level: 0.0,
            ping_hz: 0.0,
            ping_seconds: 0.0,
            tick_level: 0.0,
            tick_decay: decay_per_sample(Self::TICK_SECONDS, sample_rate),
            tick_coefs: SvfCoefs::new(Self::TICK_HZ, 0.0, sample_rate),
            rise_step: 0.0,
            darken: 0.0,
            high_cut: 18_000.0,
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: CymbalParam| params[param.index()];
        self.wash.configure(params);
        self.ping_level = get(CymbalParam::Ping) * Self::PING_SCALE;
        let (hz, seconds) = (get(CymbalParam::PingPitch), get(CymbalParam::PingDecay));
        if hz != self.ping_hz || seconds != self.ping_seconds {
            self.ping_hz = hz;
            self.ping_seconds = seconds;
            self.tune_partials();
        }
        self.tick_level = get(CymbalParam::Tick) * Self::TICK_SCALE;
        let swell = get(CymbalParam::Swell);
        self.rise_step = if swell * self.sample_rate >= 1.0 {
            1.0 / (swell * self.sample_rate)
        } else {
            0.0
        };
        // A soft strike is a longer one: a brush's bristles land over the
        // whole of its swell.
        self.tick_decay = decay_per_sample(Self::TICK_SECONDS.max(swell), self.sample_rate);
        self.darken = get(CymbalParam::Darken);
        self.high_cut = get(CymbalParam::HighCut);
    }

    /// Works out how each partial turns and dies, and how hard it is struck.
    fn tune_partials(&mut self) {
        let nyquist = self.sample_rate * 0.5;
        self.ring_decay = 0.0;
        for partial in 0..Self::PARTIALS {
            let ratio = Self::RATIOS[partial];
            let seconds = self.ping_seconds * ratio.powf(Self::DECAY_TILT).min(Self::LONGEST);
            let shrink = decay_per_sample(seconds, self.sample_rate);
            for (twin, detune, level) in
                [(0, 0.0, 1.0), (1, Self::TWINS[partial], Self::TWIN_LEVEL)]
            {
                let mode = 2 * partial + twin;
                let hz = self.ping_hz * self.tune * ratio * (1.0 + detune);
                // Nothing above what the sample rate can carry.
                let heard = hz < nyquist * 0.9;
                let angle = TAU * hz / self.sample_rate;
                self.turns[mode] = [shrink * angle.cos(), shrink * angle.sin()];
                self.strikes[mode] = if heard {
                    Self::LEVELS[partial] * level
                } else {
                    0.0
                };
                if !heard {
                    self.modes[mode] = [0.0; 2];
                }
            }
            self.ring_decay = self.ring_decay.max(shrink);
        }
    }

    pub fn trigger(&mut self, gain: f32, tune: f32) {
        let ratio = semitones(tune);
        if ratio != self.tune {
            self.tune = ratio;
            self.tune_partials();
            self.tick_coefs = SvfCoefs::new(Self::TICK_HZ * ratio, 0.0, self.sample_rate);
        }
        // What the wash is at now, so that a swell starts from there and a
        // hit while it rings never dips.
        let before = self.wash.level();
        self.wash.trigger(gain, tune);
        self.rise = if gain > 0.0 {
            (before / gain).min(1.0)
        } else {
            1.0
        };
        if self.ping_level > 0.0 {
            // Each partial struck at a phase of its own (a golden angle
            // apart), so they do not all start together in one spike.
            for (mode, (state, strike)) in self.modes.iter_mut().zip(self.strikes).enumerate() {
                let phase = mode as f32 * 2.399_963;
                state[0] += strike * gain * phase.cos();
                state[1] += strike * gain * phase.sin();
                self.ring += strike * gain;
            }
        }
        if self.tick_level > 0.0 {
            self.tick = 1.0;
            self.tick_gain = gain;
        }
        self.dark_countdown = 0;
    }

    pub fn level(&self) -> f32 {
        let ping = self.ring * self.ping_level / Self::PARTIALS as f32;
        self.wash.level().max(ping)
    }

    pub fn is_active(&self) -> bool {
        self.wash.is_active() || self.ring > 0.0 || self.tick > 0.0
    }

    pub fn tick(&mut self) -> f32 {
        let mut out = self.wash.tick();
        if self.rise_step > 0.0 && self.rise < 1.0 {
            out *= self.rise;
            self.rise = (self.rise + self.rise_step).min(1.0);
        }
        if self.darken > 0.0 {
            if self.dark_countdown == 0 {
                let fallen = self
                    .wash
                    .amp
                    .max(SILENCE)
                    .powf(Self::DARK_POWER * self.darken);
                let cut = (self.high_cut * self.tune * fallen).max(Self::DARK_LOWEST_HZ);
                self.dark_coefs = SvfCoefs::new(cut, 0.0, self.sample_rate);
                self.dark_countdown = Self::DARK_EVERY;
            }
            self.dark_countdown -= 1;
            out = self.dark.tick(out, &self.dark_coefs).low;
        }
        if !self.wash.is_active() {
            self.dark.reset();
        }
        if self.ring > 0.0 {
            let mut sum = 0.0;
            for (state, turn) in self.modes.iter_mut().zip(self.turns) {
                let [x, y] = *state;
                *state = [x * turn[0] - y * turn[1], x * turn[1] + y * turn[0]];
                sum += state[1];
            }
            out += sum * self.ping_level;
            self.ring *= self.ring_decay;
            if self.ring < SILENCE {
                self.ring = 0.0;
                self.modes = [[0.0; 2]; Self::MODES];
            }
        }
        if self.tick > 0.0 {
            let click = self.noise.tick() * self.tick;
            out += self.tick_band.tick(click, &self.tick_coefs).band
                * self.tick_level
                * self.tick_gain;
            self.tick *= self.tick_decay;
            if self.tick < SILENCE {
                self.tick = 0.0;
                self.tick_band.reset();
            }
        }
        out
    }
}

/// A hand clap: several hands never land together, so it is a few quick
/// bursts of noise a hundredth of a second apart, the last one ringing out,
/// all through a band-pass filter.
pub struct Clap {
    sample_rate: f32,
    active: bool,
    gain: f32,
    noise: Noise,
    band: Svf,
    amp: f32,
    /// Bursts still to come after the one sounding.
    bursts_left: u8,
    /// Samples until the next burst.
    until_next: f32,

    bursts: u8,
    spread_samples: f32,
    burst_decay: f32,
    tail_decay: f32,
    /// The band's middle and its width, as the knobs have them; this hit's
    /// tune, as a ratio, moves the middle.
    tone_hz: f32,
    sharp: f32,
    tune: f32,
    coefs: SvfCoefs,
    makeup: f32,
}

impl Clap {
    /// How far a burst has died away when the next one comes.
    const BURST_FALL: f32 = 0.25;
    /// Brings the filtered noise back up to about the level of the other
    /// drums.
    const MAKEUP: f32 = 2.2;

    /// `seed` starts its noise.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        Self {
            sample_rate,
            active: false,
            gain: 0.0,
            noise: Noise::new(seed),
            band: Svf::default(),
            amp: 0.0,
            bursts_left: 0,
            until_next: 0.0,
            bursts: 1,
            spread_samples: 1.0,
            burst_decay: 0.0,
            tail_decay: 0.0,
            tone_hz: 0.0,
            sharp: 0.0,
            tune: 1.0,
            coefs: SvfCoefs::default(),
            makeup: Self::MAKEUP,
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: ClapParam| params[param.index()];
        self.bursts = (get(ClapParam::Bursts) as u8).clamp(1, 6);
        self.spread_samples = (get(ClapParam::Spread) * self.sample_rate).max(1.0);
        self.burst_decay = Self::BURST_FALL.powf(1.0 / self.spread_samples);
        self.tail_decay = decay_per_sample(get(ClapParam::Decay), self.sample_rate);
        self.tone_hz = get(ClapParam::Tone);
        self.sharp = get(ClapParam::Sharp);
        self.tune_band();
        // A narrower band lets less of the noise through.
        self.makeup = Self::MAKEUP * (1.0 + self.sharp);
    }

    fn tune_band(&mut self) {
        let resonance = 0.3 + 0.55 * self.sharp;
        self.coefs = SvfCoefs::new(self.tone_hz * self.tune, resonance, self.sample_rate);
    }

    pub fn trigger(&mut self, gain: f32, tune: f32) {
        let ratio = semitones(tune);
        if ratio != self.tune {
            self.tune = ratio;
            self.tune_band();
        }
        self.active = true;
        self.gain = gain;
        self.amp = 1.0;
        self.bursts_left = self.bursts - 1;
        self.until_next = self.spread_samples;
    }

    pub fn level(&self) -> f32 {
        if self.active {
            // The bursts are one clap: do not let them flicker.
            if self.bursts_left > 0 {
                self.gain
            } else {
                self.amp * self.gain
            }
        } else {
            0.0
        }
    }

    pub fn is_active(&self) -> bool {
        self.active
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        let band = self.band.tick(self.noise.tick(), &self.coefs).band;
        let out = band * self.amp * self.makeup * self.gain;
        if self.bursts_left > 0 {
            self.amp *= self.burst_decay;
            self.until_next -= 1.0;
            if self.until_next <= 0.0 {
                self.amp = 1.0;
                self.bursts_left -= 1;
                self.until_next += self.spread_samples;
            }
        } else {
            self.amp *= self.tail_decay;
            if self.amp < SILENCE {
                self.active = false;
                self.band.reset();
            }
        }
        out
    }
}

/// Every voice is a `Drum` by its own functions of the same names.
macro_rules! drum_voices {
    ($($voice:ident),+) => {
        $(impl Drum for $voice {
            fn configure(&mut self, params: &[f32]) {
                $voice::configure(self, params);
            }
            fn trigger(&mut self, gain: f32, tune: f32) {
                $voice::trigger(self, gain, tune);
            }
            fn level(&self) -> f32 {
                $voice::level(self)
            }
            fn is_active(&self) -> bool {
                $voice::is_active(self)
            }
            fn tick(&mut self) -> f32 {
                $voice::tick(self)
            }
        })+
    };
}

drum_voices!(Kick, Snare, Clap, Hat, Cymbal);

#[cfg(test)]
mod tests {
    use super::*;
    use crate::params::{Kind, MAX_TRACK_PARAMS};

    fn cymbal_params(changes: &[(CymbalParam, f32)]) -> [f32; MAX_TRACK_PARAMS] {
        let mut params = [0.0; MAX_TRACK_PARAMS];
        for (index, spec) in Kind::Cymbal.specs().iter().enumerate() {
            params[index] = spec.default;
        }
        for (param, value) in changes {
            params[param.index()] = *value;
        }
        params
    }

    #[test]
    fn a_cymbal_whose_new_knobs_are_at_rest_is_the_hat_to_the_bit() {
        let params = cymbal_params(&[
            (CymbalParam::Decay, 1.3),
            (CymbalParam::Tone, 5_200.0),
            (CymbalParam::HighCut, 9_500.0),
            (CymbalParam::Metal, 0.75),
        ]);
        let (mut hat, mut cymbal) = (Hat::new(48_000.0, 7), Cymbal::new(48_000.0, 7));
        hat.configure(&params);
        cymbal.configure(&params);
        for gain in [0.8, 0.3, 1.0] {
            hat.trigger(gain, 0.0);
            cymbal.trigger(gain, 0.0);
            for _ in 0..30_000 {
                assert_eq!(hat.tick().to_bits(), cymbal.tick().to_bits());
                assert_eq!(hat.level(), cymbal.level());
            }
        }
        assert_eq!(hat.is_active(), cymbal.is_active());
    }

    #[test]
    fn the_ping_is_only_struck_while_it_is_turned_up() {
        let mut cymbal = Cymbal::new(48_000.0, 7);
        cymbal.configure(&cymbal_params(&[(CymbalParam::Decay, 0.05)]));
        cymbal.trigger(1.0, 0.0);
        let mut ticks = 0;
        while cymbal.is_active() {
            cymbal.tick();
            ticks += 1;
        }
        // The wash alone is gone in about its decay; a ping would ring on.
        assert!(ticks < 48_000 / 10, "{ticks}");
        assert_eq!(cymbal.ring, 0.0);
    }
}
