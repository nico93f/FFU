//! The filter every voice and the master bus share.

use std::f32::consts::PI;

/// Below this a filter's memory is snapped to zero. Without it a decaying
/// tail drifts into denormal numbers, which are very slow to compute with,
/// and never quite reaches silence.
const FLUSH: f32 = 1.0e-15;

/// Where a filter is set. Working this out costs a tangent, so anything that
/// moves its cutoff computes it once and shares it, or does so every few
/// samples rather than every sample.
#[derive(Clone, Copy, Debug)]
pub struct SvfCoefs {
    k: f32,
    a1: f32,
    a2: f32,
    a3: f32,
}

impl SvfCoefs {
    /// A filter that has not been set yet, for whatever works its own out
    /// before it uses one: it lets nothing through.
    pub const UNSET: Self = Self {
        k: 2.0,
        a1: 1.0,
        a2: 0.0,
        a3: 0.0,
    };

    /// `resonance` runs from 0 (none) to 1 (close to self-oscillation).
    pub fn new(cutoff_hz: f32, resonance: f32, sample_rate: f32) -> Self {
        let cutoff = cutoff_hz.clamp(10.0, sample_rate * 0.45);
        let g = (PI * cutoff / sample_rate).tan();
        // Damping: 2 is no resonance, near 0 self-oscillates.
        let k = 2.0 - 1.9 * resonance.clamp(0.0, 1.0);
        let a1 = 1.0 / (1.0 + g * (g + k));
        let a2 = g * a1;
        let a3 = g * a2;
        Self { k, a1, a2, a3 }
    }

    /// From the two numbers that make a filter: `g`, where its cutoff is
    /// once warped for the sample rate (`warp`), and `k`, its damping (2 is
    /// no resonance; it is 1/Q). For the filters of `voice_filter.rs`, which
    /// set several at one cutoff, or a damping of their own.
    pub fn damped(g: f32, k: f32) -> Self {
        let a1 = 1.0 / (1.0 + g * (g + k));
        let a2 = g * a1;
        let a3 = g * a2;
        Self { k, a1, a2, a3 }
    }

    /// The damping, 1/Q.
    pub fn k(&self) -> f32 {
        self.k
    }

    /// The warped cutoff, `g`, worked back from what is kept.
    pub fn g(&self) -> f32 {
        self.a2 / self.a1
    }
}

/// A cutoff warped for the sample rate, as `SvfCoefs::new` warps it: the
/// `g` of `SvfCoefs::damped`.
pub fn warp(cutoff_hz: f32, sample_rate: f32) -> f32 {
    let cutoff = cutoff_hz.clamp(10.0, sample_rate * 0.45);
    (PI * cutoff / sample_rate).tan()
}

impl Default for SvfCoefs {
    /// Wide open at any sample rate worth using.
    fn default() -> Self {
        Self::new(18_000.0, 0.0, 48_000.0)
    }
}

/// A state variable filter in its trapezoidal form (Zavalishin, "The Art of
/// VA Filter Design"). It stays stable while the cutoff is being swept.
#[derive(Clone, Copy, Debug, Default)]
pub struct Svf {
    ic1: f32,
    ic2: f32,
}

/// The outputs of one filter step.
#[derive(Clone, Copy, Debug)]
pub struct SvfOut {
    pub low: f32,
    /// What is around the cutoff, at the same level whatever the resonance.
    pub band: f32,
    pub high: f32,
}

impl Svf {
    pub fn tick(&mut self, input: f32, coefs: &SvfCoefs) -> SvfOut {
        let v3 = input - self.ic2;
        let v1 = coefs.a1 * self.ic1 + coefs.a2 * v3;
        let v2 = self.ic2 + coefs.a2 * self.ic1 + coefs.a3 * v3;
        self.ic1 = flush(2.0 * v1 - self.ic1);
        self.ic2 = flush(2.0 * v2 - self.ic2);
        SvfOut {
            low: v2,
            band: coefs.k * v1,
            high: input - coefs.k * v1 - v2,
        }
    }

    pub fn reset(&mut self) {
        *self = Self::default();
    }
}

pub(crate) fn flush(value: f32) -> f32 {
    if value.abs() < FLUSH { 0.0 } else { value }
}

/// Moves `value` a fraction `rate` of the way to `target`, and lands on it
/// exactly once close, so a parameter turned to zero really reaches zero.
pub(crate) fn glide(value: &mut f32, target: f32, rate: f32) {
    let gap = target - *value;
    if gap.abs() < 1.0e-6 {
        *value = target;
    } else {
        *value += gap * rate;
    }
}

/// Left and right gains for a pan position of -1 to 1. Loudness stays the
/// same across the field, and the centre plays both sides at full level.
pub(crate) fn pan_gains(pan: f32) -> [f32; 2] {
    let right = (pan.clamp(-1.0, 1.0) + 1.0) * 0.5;
    [(2.0 * (1.0 - right)).sqrt(), (2.0 * right).sqrt()]
}

/// Multiplier that makes a value fall by 60 dB over `seconds`.
pub(crate) fn decay_per_sample(seconds: f32, sample_rate: f32) -> f32 {
    // ln(1000)
    (-6.907_755 / (seconds.max(1.0e-4) * sample_rate)).exp()
}

/// White noise from a xorshift generator: cheap, and the same every run.
pub(crate) struct Noise(u32);

impl Noise {
    pub fn new(seed: u32) -> Self {
        Self(seed)
    }

    /// -1 to 1.
    pub fn tick(&mut self) -> f32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 17;
        self.0 ^= self.0 << 5;
        self.0 as f32 / u32::MAX as f32 * 2.0 - 1.0
    }

    /// 0 to 1.
    pub fn unipolar(&mut self) -> f32 {
        self.tick() * 0.5 + 0.5
    }
}
