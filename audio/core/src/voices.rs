//! The sound sources. Each produces one sample per `tick`.

use std::f32::consts::TAU;

use crate::filter::Svf;

/// Below this an envelope is treated as finished and the voice goes fully
/// silent (exact zeros), about -80 dB.
const SILENCE: f32 = 1.0e-4;

/// Multiplier that makes a value fall to 1/e over `seconds`.
fn decay_per_sample(seconds: f32, sample_rate: f32) -> f32 {
    (-1.0 / (seconds * sample_rate)).exp()
}

fn note_to_hz(note: u8) -> f32 {
    440.0 * 2.0_f32.powf((f32::from(note) - 69.0) / 12.0)
}

/// White noise from a xorshift generator: cheap, and the same every run.
struct Noise(u32);

impl Noise {
    fn new(seed: u32) -> Self {
        Self(seed)
    }

    fn tick(&mut self) -> f32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 17;
        self.0 ^= self.0 << 5;
        self.0 as f32 / u32::MAX as f32 * 2.0 - 1.0
    }
}

/// A sine whose pitch drops quickly from a thump to a low tone, pushed into
/// saturation at the start for punch.
pub struct Kick {
    sample_rate: f32,
    active: bool,
    phase: f32,
    amp: f32,
    pitch: f32,
    amp_decay: f32,
    pitch_decay: f32,
}

impl Kick {
    const START_HZ: f32 = 155.0;
    const END_HZ: f32 = 46.0;
    const AMP_SECONDS: f32 = 0.13;
    const PITCH_SECONDS: f32 = 0.03;
    const DRIVE: f32 = 1.7;

    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            active: false,
            phase: 0.0,
            amp: 0.0,
            pitch: 0.0,
            amp_decay: decay_per_sample(Self::AMP_SECONDS, sample_rate),
            pitch_decay: decay_per_sample(Self::PITCH_SECONDS, sample_rate),
        }
    }

    pub fn trigger(&mut self) {
        self.active = true;
        self.phase = 0.0;
        self.amp = 1.0;
        self.pitch = 1.0;
    }

    pub fn level(&self) -> f32 {
        if self.active { self.amp } else { 0.0 }
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        // The phase moves before the first sample is taken, so the sample a
        // trigger lands on is already non-zero.
        let hz = Self::END_HZ + (Self::START_HZ - Self::END_HZ) * self.pitch;
        self.phase = (self.phase + hz / self.sample_rate).fract();
        let out = ((self.phase * TAU).sin() * self.amp * Self::DRIVE).tanh();
        self.amp *= self.amp_decay;
        self.pitch *= self.pitch_decay;
        if self.amp < SILENCE {
            self.active = false;
        }
        out
    }
}

/// A short pitched thud under a burst of filtered noise.
pub struct Snare {
    sample_rate: f32,
    active: bool,
    noise: Noise,
    filter: Svf,
    phase: f32,
    body: f32,
    rattle: f32,
    pitch: f32,
    body_decay: f32,
    rattle_decay: f32,
    pitch_decay: f32,
}

impl Snare {
    const START_HZ: f32 = 330.0;
    const END_HZ: f32 = 185.0;
    const BODY_SECONDS: f32 = 0.05;
    const RATTLE_SECONDS: f32 = 0.085;
    const PITCH_SECONDS: f32 = 0.02;
    const RATTLE_ABOVE_HZ: f32 = 1_800.0;

    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            active: false,
            noise: Noise::new(0x9E37_79B9),
            filter: Svf::default(),
            phase: 0.0,
            body: 0.0,
            rattle: 0.0,
            pitch: 0.0,
            body_decay: decay_per_sample(Self::BODY_SECONDS, sample_rate),
            rattle_decay: decay_per_sample(Self::RATTLE_SECONDS, sample_rate),
            pitch_decay: decay_per_sample(Self::PITCH_SECONDS, sample_rate),
        }
    }

    pub fn trigger(&mut self) {
        self.active = true;
        self.phase = 0.0;
        self.body = 1.0;
        self.rattle = 1.0;
        self.pitch = 1.0;
    }

    pub fn level(&self) -> f32 {
        if self.active { self.rattle } else { 0.0 }
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        let hz = Self::END_HZ + (Self::START_HZ - Self::END_HZ) * self.pitch;
        self.phase = (self.phase + hz / self.sample_rate).fract();
        let thud = (self.phase * TAU).sin() * self.body;
        let hiss = self
            .filter
            .tick(
                self.noise.tick(),
                Self::RATTLE_ABOVE_HZ,
                0.15,
                self.sample_rate,
            )
            .high
            * self.rattle;
        self.body *= self.body_decay;
        self.rattle *= self.rattle_decay;
        self.pitch *= self.pitch_decay;
        if self.rattle < SILENCE {
            self.active = false;
            self.filter.reset();
        }
        thud * 0.6 + hiss * 0.7
    }
}

/// A tick of high-passed noise.
pub struct Hat {
    sample_rate: f32,
    active: bool,
    noise: Noise,
    filter: Svf,
    amp: f32,
    amp_decay: f32,
}

impl Hat {
    const AMP_SECONDS: f32 = 0.03;
    const ABOVE_HZ: f32 = 7_500.0;

    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            active: false,
            noise: Noise::new(0x2545_F491),
            filter: Svf::default(),
            amp: 0.0,
            amp_decay: decay_per_sample(Self::AMP_SECONDS, sample_rate),
        }
    }

    pub fn trigger(&mut self) {
        self.active = true;
        self.amp = 1.0;
    }

    pub fn level(&self) -> f32 {
        if self.active { self.amp } else { 0.0 }
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        let out = self
            .filter
            .tick(self.noise.tick(), Self::ABOVE_HZ, 0.3, self.sample_rate)
            .high
            * self.amp;
        self.amp *= self.amp_decay;
        if self.amp < SILENCE {
            self.active = false;
            self.filter.reset();
        }
        out
    }
}

/// How a [`MonoSynth`] sounds. One instrument is one of these.
#[derive(Clone, Copy, Debug)]
pub struct Shape {
    pub attack_seconds: f32,
    pub decay_seconds: f32,
    /// Where the voice's own filter rests, in Hz.
    pub filter_base_hz: f32,
    /// How far above that each note kicks the filter open before it falls back.
    pub filter_env_hz: f32,
    pub filter_decay_seconds: f32,
    pub resonance: f32,
    /// How far the second saw is tuned from the first, in cents. 0 leaves a
    /// single saw.
    pub detune_cents: f32,
    /// Level of a sine at the note's own pitch, for weight.
    pub sub: f32,
}

impl Shape {
    /// A round, plucky bass: one saw over a sine.
    pub const BASS: Shape = Shape {
        attack_seconds: 0.003,
        decay_seconds: 0.2,
        filter_base_hz: 160.0,
        filter_env_hz: 1_500.0,
        filter_decay_seconds: 0.09,
        resonance: 0.25,
        detune_cents: 0.0,
        sub: 0.7,
    };

    /// A bright pluck: two saws slightly apart.
    pub const LEAD: Shape = Shape {
        attack_seconds: 0.004,
        decay_seconds: 0.24,
        filter_base_hz: 700.0,
        filter_env_hz: 4_800.0,
        filter_decay_seconds: 0.16,
        resonance: 0.3,
        detune_cents: 11.0,
        sub: 0.0,
    };
}

/// One note at a time: saws into a low-pass filter into a plucked envelope.
pub struct MonoSynth {
    sample_rate: f32,
    shape: Shape,
    active: bool,
    phases: [f32; 2],
    phase_steps: [f32; 2],
    sub_phase: f32,
    env: f32,
    attacking: bool,
    attack_step: f32,
    env_decay: f32,
    filter_env: f32,
    filter_decay: f32,
    filter: Svf,
}

impl MonoSynth {
    pub fn new(sample_rate: f32, shape: Shape) -> Self {
        Self {
            sample_rate,
            shape,
            active: false,
            // The second saw starts out of step with the first, so the two
            // do not begin as one louder saw.
            phases: [0.0, 0.37],
            phase_steps: [0.0; 2],
            sub_phase: 0.0,
            env: 0.0,
            attacking: false,
            attack_step: 1.0 / (shape.attack_seconds * sample_rate),
            env_decay: decay_per_sample(shape.decay_seconds, sample_rate),
            filter_env: 0.0,
            filter_decay: decay_per_sample(shape.filter_decay_seconds, sample_rate),
            filter: Svf::default(),
        }
    }

    /// `note` is a MIDI note number. The oscillators keep their phase, so a
    /// retrigger does not click.
    pub fn trigger(&mut self, note: u8) {
        let hz = note_to_hz(note);
        let detune = 2.0_f32.powf(self.shape.detune_cents / 1200.0);
        self.phase_steps = [hz / self.sample_rate, hz * detune / self.sample_rate];
        self.active = true;
        self.attacking = true;
        self.filter_env = 1.0;
    }

    pub fn level(&self) -> f32 {
        if self.active { self.env } else { 0.0 }
    }

    pub fn tick(&mut self) -> f32 {
        if !self.active {
            return 0.0;
        }
        let mut saws = 0.0;
        let voices = if self.shape.detune_cents > 0.0 { 2 } else { 1 };
        for index in 0..voices {
            let step = self.phase_steps[index];
            let phase = (self.phases[index] + step).fract();
            self.phases[index] = phase;
            saws += 2.0 * phase - 1.0 - poly_blep(phase, step);
        }
        saws /= voices as f32;
        self.sub_phase = (self.sub_phase + self.phase_steps[0]).fract();
        let raw = saws + (self.sub_phase * TAU).sin() * self.shape.sub;

        let cutoff = self.shape.filter_base_hz + self.shape.filter_env_hz * self.filter_env;
        let filtered = self
            .filter
            .tick(raw, cutoff, self.shape.resonance, self.sample_rate)
            .low;
        self.filter_env *= self.filter_decay;

        if self.attacking {
            self.env += self.attack_step;
            if self.env >= 1.0 {
                self.env = 1.0;
                self.attacking = false;
            }
        } else {
            self.env *= self.env_decay;
            if self.env < SILENCE {
                self.active = false;
                self.env = 0.0;
                self.filter.reset();
            }
        }
        filtered * self.env
    }
}

/// Rounds off the saw's jump so it does not alias. `t` is the phase and `dt`
/// the phase step, both in cycles.
fn poly_blep(t: f32, dt: f32) -> f32 {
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
