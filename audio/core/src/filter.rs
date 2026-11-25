//! The filter every voice and the master bus share.

use std::f32::consts::PI;

/// Below this a filter's memory is snapped to zero. Without it a decaying
/// tail drifts into denormal numbers, which are very slow to compute with,
/// and never quite reaches silence.
const FLUSH: f32 = 1.0e-15;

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
    pub high: f32,
}

impl Svf {
    /// `resonance` runs from 0 (none) to 1 (close to self-oscillation).
    pub fn tick(&mut self, input: f32, cutoff_hz: f32, resonance: f32, sample_rate: f32) -> SvfOut {
        let cutoff = cutoff_hz.clamp(10.0, sample_rate * 0.45);
        let g = (PI * cutoff / sample_rate).tan();
        // Damping: 2 is no resonance, near 0 self-oscillates.
        let k = 2.0 - 1.9 * resonance.clamp(0.0, 1.0);
        let a1 = 1.0 / (1.0 + g * (g + k));
        let a2 = g * a1;
        let a3 = g * a2;
        let v3 = input - self.ic2;
        let v1 = a1 * self.ic1 + a2 * v3;
        let v2 = self.ic2 + a2 * self.ic1 + a3 * v3;
        self.ic1 = flush(2.0 * v1 - self.ic1);
        self.ic2 = flush(2.0 * v2 - self.ic2);
        SvfOut {
            low: v2,
            high: input - k * v1 - v2,
        }
    }

    pub fn reset(&mut self) {
        *self = Self::default();
    }
}

pub(crate) fn flush(value: f32) -> f32 {
    if value.abs() < FLUSH { 0.0 } else { value }
}
