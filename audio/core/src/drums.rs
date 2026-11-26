//! The drum voices. Each plays one sound at a time and produces one sample
//! per `tick`. Their parameters are read once per block through `configure`.

use std::f32::consts::TAU;

use crate::filter::{Noise, Svf, SvfCoefs, decay_per_sample, flush};
use crate::params::{ClapParam, HatParam, KickParam, SnareParam};

/// Below this an envelope is treated as finished and the voice goes fully
/// silent (exact zeros), about -80 dB.
pub(crate) const SILENCE: f32 = 1.0e-4;

fn semitones(amount: f32) -> f32 {
    (amount / 12.0).exp2()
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
        // trigger lands on is already non-zero.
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
pub struct Snare {
    sample_rate: f32,
    active: bool,
    gain: f32,
    noise: Noise,
    low_cut: Svf,
    high_cut: Svf,
    phase: f32,
    body: f32,
    rattle: f32,
    pitch: f32,

    end_hz: f32,
    sweep_hz: f32,
    body_level: f32,
    noise_level: f32,
    body_decay: f32,
    rattle_decay: f32,
    pitch_decay: f32,
    low_coefs: SvfCoefs,
    high_coefs: SvfCoefs,
}

impl Snare {
    /// `seed` starts its noise.
    pub fn new(sample_rate: f32, seed: u32) -> Self {
        Self {
            sample_rate,
            active: false,
            gain: 0.0,
            noise: Noise::new(seed),
            low_cut: Svf::default(),
            high_cut: Svf::default(),
            phase: 0.0,
            body: 0.0,
            rattle: 0.0,
            pitch: 0.0,
            end_hz: 0.0,
            sweep_hz: 0.0,
            body_level: 0.0,
            noise_level: 0.0,
            body_decay: 0.0,
            rattle_decay: 0.0,
            pitch_decay: 0.0,
            low_coefs: SvfCoefs::default(),
            high_coefs: SvfCoefs::default(),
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
        self.low_coefs = SvfCoefs::new(get(SnareParam::NoiseLow), 0.15, self.sample_rate);
        self.high_coefs = SvfCoefs::new(get(SnareParam::NoiseHigh), 0.0, self.sample_rate);
    }

    pub fn trigger(&mut self, gain: f32) {
        self.active = true;
        self.gain = gain;
        self.phase = 0.0;
        self.body = 1.0;
        self.rattle = 1.0;
        self.pitch = 1.0;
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
        let hz = self.end_hz + self.sweep_hz * self.pitch;
        self.phase = (self.phase + hz / self.sample_rate).fract();
        let thud = (self.phase * TAU).sin() * self.body * self.body_level;
        let band = self.low_cut.tick(self.noise.tick(), &self.low_coefs).high;
        let hiss = self.high_cut.tick(band, &self.high_coefs).low * self.rattle * self.noise_level;
        self.body = flush(self.body * self.body_decay);
        self.rattle = flush(self.rattle * self.rattle_decay);
        self.pitch = flush(self.pitch * self.pitch_decay);
        if self.body * self.body_level < SILENCE && self.rattle * self.noise_level < SILENCE {
            self.active = false;
            self.low_cut.reset();
            self.high_cut.reset();
        }
        (thud + hiss) * self.gain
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
    noise: Noise,
    low_cut: Svf,
    high_cut: Svf,
    amp: f32,
    phases: [f32; 6],

    amp_decay: f32,
    choke_decay: f32,
    metal: f32,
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
        Self {
            sample_rate,
            active: false,
            choked: false,
            fresh: false,
            gain: 0.0,
            noise: Noise::new(seed),
            low_cut: Svf::default(),
            high_cut: Svf::default(),
            amp: 0.0,
            phases: [0.0; 6],
            amp_decay: 0.0,
            choke_decay: decay_per_sample(Self::CHOKE_SECONDS, sample_rate),
            metal: 0.0,
            low_coefs: SvfCoefs::default(),
            high_coefs: SvfCoefs::default(),
        }
    }

    pub fn configure(&mut self, params: &[f32]) {
        let get = |param: HatParam| params[param.index()];
        self.amp_decay = decay_per_sample(get(HatParam::Decay), self.sample_rate);
        self.metal = get(HatParam::Metal);
        self.low_coefs = SvfCoefs::new(get(HatParam::Tone), 0.3, self.sample_rate);
        self.high_coefs = SvfCoefs::new(get(HatParam::HighCut), 0.0, self.sample_rate);
    }

    pub fn trigger(&mut self, gain: f32) {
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
            for (phase, hz) in self.phases.iter_mut().zip(Self::METAL_HZ) {
                *phase = (*phase + hz / self.sample_rate).fract();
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
        let sharp = get(ClapParam::Sharp);
        self.coefs = SvfCoefs::new(get(ClapParam::Tone), 0.3 + 0.55 * sharp, self.sample_rate);
        // A narrower band lets less of the noise through.
        self.makeup = Self::MAKEUP * (1.0 + sharp);
    }

    pub fn trigger(&mut self, gain: f32) {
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
