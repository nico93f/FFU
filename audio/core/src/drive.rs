//! Drive (iteration 16, package A): a synth voice pushed into a curve that
//! bends it, on its way into its filter or out of it, and brought back to
//! about the level it went in at.
//!
//! Three curves: soft (x / sqrt(1 + x^2), a smooth saturation that rounds a
//! wave towards a square), hard (clipped at 1: buzzier) and fold (sin x: a
//! wave folded back on itself when it goes over the top, a West Coast
//! sound). How hard it is pushed (`drive`) is a gain into the curve, from
//! -12 dB (all but clean) up to +30 dB (+22 for the fold, whose folds pile
//! up quickly), evenly in dB along the knob; the gain after the curve puts a
//! sine of `REFERENCE` back at the loudness it went in at, worked out for
//! each setting by adding the curve up over a quarter of a cycle.
//!
//! A curve that bends makes harmonics above the highest frequency the sample
//! rate can carry, which fold back down as notes that go the wrong way
//! (aliases). Two things keep them down, both from the open literature:
//!
//! - It runs at twice the sample rate: each sample goes up through a
//!   half-band filter (a windowed sinc: the ideal half-band low pass, cut to
//!   35 taps by a Kaiser window, as in any DSP textbook), is bent, and comes
//!   back down through the same filter. Every other tap of a half-band
//!   filter is zero, so each way costs nine multiplications.
//! - The curve is bent by its antiderivative: the output is the curve's
//!   average between one input and the next, (F(b) - F(a)) / (b - a) where F
//!   is the curve's integral ("first-order antiderivative anti-aliasing":
//!   Parker, Zavalishin and Le Bivic, "Reducing the aliasing of nonlinear
//!   waveshaping using continuous-time convolution", DAFx 2016). In double
//!   precision, since that difference loses digits.
//!
//! Together they take 17 samples (0.35 ms at 48 kHz) and darken the very
//! top a little (the half-band filter passes up to about 18 kHz).

/// The curves, by the value of `drive_shape`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Shape {
    Soft,
    Hard,
    Fold,
}

impl Shape {
    pub fn new(value: f32) -> Self {
        match value as u8 {
            1 => Shape::Hard,
            2 => Shape::Fold,
            _ => Shape::Soft,
        }
    }

    /// The curve.
    fn bend(self, x: f64) -> f64 {
        match self {
            Shape::Soft => x / (1.0 + x * x).sqrt(),
            Shape::Hard => x.clamp(-1.0, 1.0),
            Shape::Fold => x.sin(),
        }
    }

    /// Its integral.
    fn integral(self, x: f64) -> f64 {
        match self {
            Shape::Soft => (1.0 + x * x).sqrt(),
            Shape::Hard => {
                if x.abs() <= 1.0 {
                    0.5 * x * x
                } else {
                    x.abs() - 0.5
                }
            }
            Shape::Fold => -x.cos(),
        }
    }
}

/// The gain into the curve at the knob's foot (just above 0), and how many
/// octaves it rises over the knob's travel: to 32 (+30 dB), or 12 (+22 dB)
/// for the fold, whose folds pile up (a sine of 0.7 is folded once from
/// about the middle of the knob, five times at its top).
const LEAST_GAIN: f32 = 0.25;
const OCTAVES: f32 = 7.0;
const FOLD_OCTAVES: f32 = 5.6;
/// The sine the level is kept for: about what a voice's oscillators give,
/// or a saw through a filter half closed.
const REFERENCE: f32 = 0.7;
/// How many points of a quarter cycle the level is worked out from.
const QUADRATURE: usize = 24;
/// Closer than this, two inputs are bent as their middle rather than by
/// the difference of the integral, which would be all rounding.
const CLOSE: f64 = 1.0e-5;

/// What the drive does this block, from the track's knobs.
#[derive(Clone, Copy, Debug)]
pub struct DriveConfig {
    /// Whether it is on at all: `drive` above 0.
    pub on: bool,
    /// Before the filter (else after it).
    pub before: bool,
    pub shape: Shape,
    /// The gain into the curve, and the one after it (which brings the
    /// level back).
    pub gain: f32,
    pub after: f32,
}

impl DriveConfig {
    pub const OFF: DriveConfig = DriveConfig {
        on: false,
        before: false,
        shape: Shape::Soft,
        gain: 1.0,
        after: 1.0,
    };

    pub fn new(drive: f32, shape: f32, place: f32) -> Self {
        if drive <= 0.0 {
            return Self::OFF;
        }
        let shape = Shape::new(shape);
        let gain = gain_for(drive, shape);
        Self {
            on: true,
            before: place < 0.5,
            shape,
            gain,
            after: level_back(shape, gain) / gain,
        }
    }
}

/// The gain into the curve for a turn of the knob.
fn gain_for(drive: f32, shape: Shape) -> f32 {
    let octaves = if shape == Shape::Fold {
        FOLD_OCTAVES
    } else {
        OCTAVES
    };
    LEAST_GAIN * (drive.clamp(0.0, 1.0) * octaves).exp2()
}

/// How much a sine of `REFERENCE` bent at `gain` (and divided by it) must be
/// turned up to be as loud (by its RMS) as it went in.
fn level_back(shape: Shape, gain: f32) -> f32 {
    let gain = f64::from(gain);
    let reference = f64::from(REFERENCE);
    let mut power = 0.0;
    for point in 0..QUADRATURE {
        let angle = (point as f64 + 0.5) / QUADRATURE as f64 * std::f64::consts::FRAC_PI_2;
        let bent = shape.bend(gain * reference * angle.sin()) / gain;
        power += bent * bent;
    }
    let power = power / QUADRATURE as f64;
    ((reference * reference * 0.5) / power.max(1.0e-12)).sqrt() as f32
}

/// The curve as the drive bends it, level brought back and all: what comes
/// out for `input` (a screen draws it from -1 to 1).
pub fn curve(drive: f32, shape: f32, input: f32) -> f32 {
    let config = DriveConfig::new(drive, shape, 1.0);
    if !config.on {
        return input;
    }
    (config.shape.bend(f64::from(config.gain * input)) as f32) * config.after
}

/// The gains the drive works with now: the config's, glided to.
#[derive(Clone, Copy, Debug)]
pub struct Gains {
    pub into: f32,
    pub out: f32,
}

/// The Kaiser window's beta for 70 dB down (Kaiser's formula, 0.1102 (70 -
/// 8.7)).
pub const KAISER_BETA: f64 = 6.755_26;
/// The half-band filter's taps that are not zero, one side of its middle
/// (which is 0.5), from the outside in: tap `2 j` of 35, `j` from 0 to 8,
/// the same as tap `34 - 2 j`. A Kaiser window of `KAISER_BETA` on the ideal
/// half-band low pass, the side taps then scaled to add up to a half
/// (`the_half_band_taps_are_the_windowed_sinc` holds them to it).
#[allow(clippy::excessive_precision)]
pub const HALF_BAND: [f32; 9] = [
    0.000_139_256_729_280_129_92,
    -0.000_891_466_032_383_406_5,
    0.002_797_779_901_187_499_4,
    -0.006_707_711_180_545_09,
    0.013_843_659_042_885_093,
    -0.026_221_192_621_911_128,
    0.048_352_804_964_167_84,
    -0.096_229_214_250_790_99,
    0.314_916_083_448_110_06,
];
/// How many input samples each half of the filter reaches over.
const SPAN: usize = 18;
/// How far back the middle tap reads the odd samples on the way down.
const MIDDLE: usize = 9;

/// The ideal half-band taps under a Kaiser window, worked out: what
/// `HALF_BAND` was made from.
pub fn half_band_taps(beta: f64) -> [f64; 9] {
    let bessel = |x: f64| {
        // I0, by its series.
        let mut sum = 1.0;
        let mut term = 1.0;
        for m in 1..40 {
            term *= (x / 2.0) / m as f64;
            sum += term * term;
        }
        sum
    };
    let length = 35.0_f64;
    let middle = 17.0_f64;
    let mut taps = [0.0; 9];
    for (j, tap) in taps.iter_mut().enumerate() {
        let k = 2.0 * j as f64;
        let offset = k - middle;
        let ideal = (std::f64::consts::PI * offset / 2.0).sin() / (std::f64::consts::PI * offset);
        let ratio = 2.0 * k / (length - 1.0) - 1.0;
        let window = bessel(beta * (1.0 - ratio * ratio).max(0.0).sqrt()) / bessel(beta);
        *tap = ideal * window;
    }
    let side: f64 = taps.iter().sum::<f64>() * 2.0;
    for tap in &mut taps {
        *tap *= 0.5 / side;
    }
    taps
}

/// A ring of the last `N` samples, each kept twice so that the last `N` are
/// always one run of the array.
#[derive(Clone, Copy, Debug)]
struct Ring<const N: usize, const TWICE: usize> {
    samples: [f32; TWICE],
    at: usize,
}

impl<const N: usize, const TWICE: usize> Ring<N, TWICE> {
    const EMPTY: Self = Self {
        samples: [0.0; TWICE],
        at: 0,
    };

    fn push(&mut self, value: f32) {
        self.at = if self.at + 1 == N { 0 } else { self.at + 1 };
        self.samples[self.at] = value;
        self.samples[self.at + N] = value;
    }

    /// The sample `ago` pushes back (0 the newest).
    fn back(&self, ago: usize) -> f32 {
        self.samples[self.at + N - ago]
    }
}

/// One side of a voice's drive: what the filters up and down and the
/// curve's integral remember.
#[derive(Clone, Copy, Debug)]
pub struct Drive {
    input: Ring<SPAN, { 2 * SPAN }>,
    even: Ring<SPAN, { 2 * SPAN }>,
    odd: Ring<{ MIDDLE + 1 }, { 2 * (MIDDLE + 1) }>,
    /// The last input to the curve (after the gain), its integral there,
    /// and the curve that was.
    last: f64,
    last_integral: f64,
    shape: Shape,
}

impl Default for Drive {
    fn default() -> Self {
        Self {
            input: Ring::EMPTY,
            even: Ring::EMPTY,
            odd: Ring::EMPTY,
            last: 0.0,
            last_integral: Shape::Soft.integral(0.0),
            shape: Shape::Soft,
        }
    }
}

impl Drive {
    pub fn reset(&mut self) {
        *self = Self::default();
    }

    /// One sample through the drive. Never inlined, twice into each of a
    /// voice's sample functions: it is big, and its call is a few
    /// nanoseconds of the hundred it costs.
    #[inline(never)]
    pub fn tick(&mut self, input: f32, shape: Shape, gains: Gains) -> f32 {
        if shape != self.shape {
            self.shape = shape;
            self.last_integral = shape.integral(self.last);
        }
        // Up: the even sample of the pair from the filter, the odd one is
        // the input from `SPAN / 2 - 1` samples ago.
        self.input.push(input);
        let mut between = 0.0;
        for (j, tap) in HALF_BAND.iter().enumerate() {
            between += tap * (self.input.back(j) + self.input.back(SPAN - 1 - j));
        }
        let on_time = self.input.back(SPAN / 2 - 1);
        // Bent, twice the factor of the half-band's middle tap back in.
        let even = self.bend(2.0 * between, gains);
        let odd = self.bend(on_time, gains);
        // Down.
        self.even.push(even);
        self.odd.push(odd);
        let mut out = 0.5 * self.odd.back(MIDDLE);
        for (j, tap) in HALF_BAND.iter().enumerate() {
            out += tap * (self.even.back(j) + self.even.back(SPAN - 1 - j));
        }
        crate::filter::flush(out)
    }

    /// One sample at the doubled rate through the curve, by its integral.
    fn bend(&mut self, input: f32, gains: Gains) -> f32 {
        let now = f64::from(input * gains.into);
        let integral = self.shape.integral(now);
        let step = now - self.last;
        let bent = if step.abs() < CLOSE {
            self.shape.bend(0.5 * (now + self.last))
        } else {
            (integral - self.last_integral) / step
        };
        self.last = now;
        self.last_integral = integral;
        bent as f32 * gains.out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_half_band_taps_are_the_windowed_sinc() {
        let worked = half_band_taps(KAISER_BETA);
        for (kept, worked) in HALF_BAND.iter().zip(worked) {
            assert_eq!(*kept, worked as f32, "{worked:?}");
        }
        // The half-band's own rule: the side taps add up to a half, the
        // middle being the other half.
        let side: f32 = HALF_BAND.iter().sum::<f32>() * 2.0;
        assert!((side - 0.5).abs() < 1.0e-6, "{side}");
    }
}
