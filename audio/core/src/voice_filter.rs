//! A synth voice's filter (iteration 16, package A): the low pass every
//! synth track always had, joined by a high pass, a band pass and a notch,
//! each at 12 or 24 dB an octave, and a formant filter that makes the voice
//! say a vowel.
//!
//! Every kind is made of the state variable filter in `filter.rs`
//! (Zavalishin's trapezoidal form, "The Art of VA Filter Design"). At 12 dB
//! it is one of them, its low, high or band output, or the input less the
//! band (the notch). At 24 dB it is two in a row: for the low and the high
//! pass a fourth-order Butterworth split into its two second-order halves
//! (the textbook pole pair of Q 0.54 and 1.31), the second half carrying the
//! resonance; for the band pass and the notch the same one twice.
//!
//! The vowel filter is four band passes side by side, one per formant, each
//! as loud as the vowel has it, in the way of Klatt's parallel formant
//! synthesizer (D. H. Klatt, "Software for a cascade/parallel formant
//! synthesizer", JASA 1980). Where the formants are, and how loud each is,
//! comes from Peterson and Barney's measurements of men's vowels ("Control
//! methods used in a study of the vowels", JASA 1952): A is their /ɑ/, I
//! their /i/, U their /u/; E and O, which English says only as glides, are
//! halfway between their /ɛ/ and /ɪ/, and their /ɔ/ and /ʊ/. Their levels are
//! of a voice, whose source falls 6 dB an octave once it has left the mouth,
//! as a saw does: so each formant's gain here is their level with that fall
//! taken back out, and a saw through the filter comes out about as a voice's
//! spectrum. The fourth formant, which they did not measure, is put a
//! little under the third. The bandwidths are typical of a voice's (B1 under
//! B2 under B3...), made wider or narrower by the resonance.
//!
//! The formants stay where they are whatever note is played: that is what
//! keeps a vowel a vowel up and down the keyboard. The key tracking moves
//! them with the note instead, as far as it is turned.

use std::f32::consts::PI;

use crate::filter::{Svf, SvfCoefs, warp};
use crate::params::VOWEL_FILTER;

/// What kind of filter a voice has.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Low,
    High,
    Band,
    Notch,
    Vowel,
}

/// The kind, and whether it is the steeper one (24 dB an octave).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Mode {
    pub kind: Kind,
    pub steep: bool,
}

impl Mode {
    /// The synth's filter as it always was: a low pass of 12 dB an octave.
    pub const CLASSIC: Mode = Mode {
        kind: Kind::Low,
        steep: false,
    };

    /// From the values of `filter_type` and `filter_slope`.
    pub fn new(filter_type: f32, slope: f32) -> Self {
        let kind = match filter_type as u8 {
            1 => Kind::High,
            2 => Kind::Band,
            3 => Kind::Notch,
            VOWEL_FILTER => Kind::Vowel,
            _ => Kind::Low,
        };
        Self {
            kind,
            steep: kind != Kind::Vowel && slope >= 0.5,
        }
    }
}

/// How many formants the vowel filter has, and so how many filters a voice
/// may need at once.
pub const FORMANTS: usize = 4;
/// How many vowels the cutoff's knob goes through, in this order.
pub const VOWELS: usize = 5;
pub const VOWEL_NAMES: [&str; VOWELS] = ["A", "E", "I", "O", "U"];

/// One formant: where it is, how wide (both in Hz) and how loud (in dB,
/// against the vowel's first).
#[derive(Clone, Copy, Debug)]
struct Formant {
    hz: f32,
    width: f32,
    db: f32,
}

const fn formant(hz: f32, width: f32, db: f32) -> Formant {
    Formant { hz, width, db }
}

/// The vowels: A E I O U, each its four formants (see the top of the file).
const VOWEL_TABLE: [[Formant; FORMANTS]; VOWELS] = [
    // A: /ɑ/, 730, 1090, 2440 Hz at -1, -5, -28 dB.
    [
        formant(730.0, 80.0, 0.0),
        formant(1_090.0, 90.0, -0.5),
        formant(2_440.0, 120.0, -16.6),
        formant(3_350.0, 180.0, -19.6),
    ],
    // E: between /ɛ/ (530, 1840, 2480) and /ɪ/ (390, 1990, 2550).
    [
        formant(460.0, 80.0, 0.0),
        formant(1_915.0, 90.0, -5.2),
        formant(2_515.0, 120.0, -8.3),
        formant(3_400.0, 180.0, -11.3),
    ],
    // I: /i/, 270, 2290, 3010 Hz at -4, -24, -28 dB.
    [
        formant(270.0, 80.0, 0.0),
        formant(2_290.0, 90.0, -1.5),
        formant(3_010.0, 120.0, -3.1),
        formant(3_550.0, 180.0, -6.1),
    ],
    // O: between /ɔ/ (570, 840, 2410) and /ʊ/ (440, 1020, 2240).
    [
        formant(505.0, 80.0, 0.0),
        formant(930.0, 90.0, -3.7),
        formant(2_325.0, 120.0, -20.3),
        formant(3_300.0, 180.0, -23.3),
    ],
    // U: /u/, 300, 870, 2240 Hz at -3, -19, -43 dB.
    [
        formant(300.0, 80.0, 0.0),
        formant(870.0, 90.0, -6.8),
        formant(2_240.0, 120.0, -22.6),
        formant(3_300.0, 180.0, -25.6),
    ],
];

/// The cutoff's knob goes from A at its lowest to U at its highest, evenly
/// along its travel (which is even in octaves): these are its ends, the
/// range of `cutoff` (a test holds them to it). So the vowel is where the
/// knob is: a screen shows it from the knob's travel.
pub const VOWEL_LOWEST_HZ: f32 = 30.0;
pub const VOWEL_HIGHEST_HZ: f32 = 18_000.0;

/// How the resonance widens or narrows the formants: their widths are
/// multiplied by `VOWEL_WIDTH_BASE` to the power of (`VOWEL_WIDTH_AT` less
/// the resonance). At the synth's default resonance (0.1) they are half as
/// wide again as a voice's; at 0.4 a voice's own; at 1 well under half.
const VOWEL_WIDTH_BASE: f32 = 4.0;
const VOWEL_WIDTH_AT: f32 = 0.4;
/// What the vowel filter's output is multiplied by, so that a saw through
/// it is about as loud as through a low pass at 1.5 kHz (by its RMS: from
/// 10 dB under it for a low note to 6 over for a high one, since the
/// formants take the low harmonics away, and the low pass the high ones),
/// and how much more as the formants narrow (they let less through).
const VOWEL_GAIN: f32 = 2.4;
const VOWEL_NARROW_GAIN: f32 = 0.25;
/// Each formant's sign, by turns, as in Klatt's parallel branch: band passes
/// side by side of one sign cancel each other between their peaks, cutting
/// deep notches a voice has not got; by turns they add up there instead and
/// cancel outside, under the first formant and over the last, which is what
/// a voice's throat does (the formants one after another, as in Klatt's
/// cascade branch).
const SIGNS: [f32; FORMANTS] = [1.0, -1.0, 1.0, -1.0];

/// The fourth-order Butterworth's two pole pairs, as dampings (1/Q): the
/// first half of a 24 dB filter, and the second's at no resonance. The
/// second goes down to `RESONANT_K` at full resonance, as the 12 dB one's
/// does.
const BUTTERWORTH_FIRST_K: f32 = 1.847_759;
const BUTTERWORTH_SECOND_K: f32 = 0.765_367;
const RESONANT_K: f32 = 0.1;

/// Where the vowel filter is between A (0) and U (1), for a cutoff.
pub fn vowel_position(cutoff_hz: f32) -> f32 {
    ((cutoff_hz.max(1.0) / VOWEL_LOWEST_HZ).log2() / (VOWEL_HIGHEST_HZ / VOWEL_LOWEST_HZ).log2())
        .clamp(0.0, 1.0)
}

/// How loud the filter that these knobs set lets each of `hertz` through,
/// in dB, with the formants where a voice's are: what a screen draws. It
/// is worked out from the same settings the voices use.
pub fn response(
    filter_type: f32,
    slope: f32,
    cutoff_hz: f32,
    resonance: f32,
    sample_rate: f32,
    hertz: &[f32],
) -> Vec<f32> {
    let mode = Mode::new(filter_type, slope);
    let tuning = Tuning::new(mode, cutoff_hz, resonance, sample_rate, 1.0);
    hertz
        .iter()
        .map(|hz| tuning.response_db(mode, *hz, sample_rate))
        .collect()
}

/// Where a voice's filter is set: worked out by the slow clock.
#[derive(Clone, Copy, Debug)]
pub struct Tuning {
    /// The filters' settings: the first (the only one at 12 dB), the second
    /// at 24 dB, and every formant's for the vowel.
    pub(crate) stages: [SvfCoefs; FORMANTS],
    /// Each formant's gain.
    gains: [f32; FORMANTS],
}

impl Default for Tuning {
    /// Set to nothing yet (it lets nothing through): a voice works its own
    /// out before it sounds.
    fn default() -> Self {
        Self {
            stages: [SvfCoefs::UNSET; FORMANTS],
            gains: [0.0; FORMANTS],
        }
    }
}

impl Tuning {
    /// The synth's filter as it always was (12 dB low pass, high pass, band
    /// pass and notch: one filter), worked out exactly as it always was.
    pub fn one(cutoff_hz: f32, resonance: f32, sample_rate: f32) -> Self {
        let mut tuning = Self::default();
        tuning.stages[0] = SvfCoefs::new(cutoff_hz, resonance, sample_rate);
        tuning
    }

    /// For any kind. `cutoff_hz` is where the cutoff is now, modulation and
    /// all; for the vowel it says the vowel, and `formants_by` moves every
    /// formant up (above 1) or down (the key tracking).
    pub fn new(
        mode: Mode,
        cutoff_hz: f32,
        resonance: f32,
        sample_rate: f32,
        formants_by: f32,
    ) -> Self {
        match (mode.kind, mode.steep) {
            (Kind::Vowel, _) => Self::vowel(
                vowel_position(cutoff_hz),
                resonance,
                sample_rate,
                formants_by,
            ),
            (_, false) => Self::one(cutoff_hz, resonance, sample_rate),
            (kind, true) => {
                let g = warp(cutoff_hz, sample_rate);
                let resonance = resonance.clamp(0.0, 1.0);
                let resonant = 2.0 - 1.9 * resonance;
                let ks = if matches!(kind, Kind::Low | Kind::High) {
                    [
                        BUTTERWORTH_FIRST_K,
                        BUTTERWORTH_SECOND_K - (BUTTERWORTH_SECOND_K - RESONANT_K) * resonance,
                    ]
                } else {
                    [resonant; 2]
                };
                let mut tuning = Self::default();
                tuning.stages[0] = SvfCoefs::damped(g, ks[0]);
                tuning.stages[1] = SvfCoefs::damped(g, ks[1]);
                tuning
            }
        }
    }

    /// The vowel filter at `position` (0 is A, 1 is U), between the two
    /// vowels either side: the formants' places and widths, and their
    /// levels in dB, each the share of the way between the two.
    fn vowel(position: f32, resonance: f32, sample_rate: f32, formants_by: f32) -> Self {
        let along = position.clamp(0.0, 1.0) * (VOWELS - 1) as f32;
        let low = (along.floor() as usize).min(VOWELS - 2);
        let share = along - low as f32;
        let widen = VOWEL_WIDTH_BASE.powf(VOWEL_WIDTH_AT - resonance.clamp(0.0, 1.0));
        let gain = VOWEL_GAIN * widen.powf(-VOWEL_NARROW_GAIN);
        let highest = sample_rate * 0.45;
        let mut tuning = Self::default();
        for index in 0..FORMANTS {
            let [from, to] = [VOWEL_TABLE[low][index], VOWEL_TABLE[low + 1][index]];
            let hz = (from.hz + (to.hz - from.hz) * share) * formants_by;
            let width = (from.width + (to.width - from.width) * share) * formants_by * widen;
            let db = from.db + (to.db - from.db) * share;
            let hz = hz.clamp(20.0, highest);
            let k = (width / hz).clamp(0.01, 2.0);
            tuning.stages[index] = SvfCoefs::damped(warp(hz, sample_rate), k);
            // A formant pushed up near the top of what the sample rate
            // carries fades out rather than ring there.
            let room = ((highest - hz) / (highest * 0.2)).clamp(0.0, 1.0);
            tuning.gains[index] =
                SIGNS[index] * gain * room * (db * (10.0_f32.log2() / 20.0)).exp2();
        }
        tuning
    }

    /// How loud the filter lets `hertz` through, in dB, worked out from its
    /// settings: each filter's response at that frequency (its analogue
    /// prototype, at the frequency warped as the filter warps it), for a
    /// screen to draw.
    pub fn response_db(&self, mode: Mode, hertz: f32, sample_rate: f32) -> f32 {
        let omega = (PI * hertz.clamp(1.0, sample_rate * 0.499) / sample_rate).tan();
        let at = |stage: &SvfCoefs| {
            // s = j omega / g, and H(s) over (s^2 + k s + 1).
            let s = Complex::new(0.0, omega / stage.g());
            let s2 = s.mul(s);
            let under = s2.add(s.scale(stage.k())).add(Complex::new(1.0, 0.0));
            (s, s2, under)
        };
        let one = |stage: &SvfCoefs, kind: Kind| {
            let (s, s2, under) = at(stage);
            let over = match kind {
                Kind::Low => Complex::new(1.0, 0.0),
                Kind::High => s2,
                Kind::Band | Kind::Vowel => s.scale(stage.k()),
                Kind::Notch => s2.add(Complex::new(1.0, 0.0)),
            };
            over.div(under)
        };
        let total = match (mode.kind, mode.steep) {
            (Kind::Vowel, _) => {
                let mut sum = Complex::new(0.0, 0.0);
                for (stage, gain) in self.stages.iter().zip(self.gains) {
                    sum = sum.add(one(stage, Kind::Band).scale(gain));
                }
                sum
            }
            (kind, false) => one(&self.stages[0], kind),
            (kind, true) => one(&self.stages[0], kind).mul(one(&self.stages[1], kind)),
        };
        20.0 * total.norm().max(1.0e-9).log10()
    }
}

/// A voice's filters' memory, for one side.
#[derive(Clone, Copy, Debug, Default)]
pub struct Memory {
    first: Svf,
    more: [Svf; FORMANTS - 1],
}

impl Memory {
    pub fn tick(&mut self, input: f32, mode: Mode, tuning: &Tuning) -> f32 {
        let stages = &tuning.stages;
        match (mode.kind, mode.steep) {
            (Kind::Low, false) => self.low(input, tuning),
            (Kind::High, false) => self.first.tick(input, &stages[0]).high,
            (Kind::Band, false) => self.first.tick(input, &stages[0]).band,
            (Kind::Notch, false) => input - self.first.tick(input, &stages[0]).band,
            (Kind::Low, true) => {
                let half = self.first.tick(input, &stages[0]).low;
                self.more[0].tick(half, &stages[1]).low
            }
            (Kind::High, true) => {
                let half = self.first.tick(input, &stages[0]).high;
                self.more[0].tick(half, &stages[1]).high
            }
            (Kind::Band, true) => {
                let half = self.first.tick(input, &stages[0]).band;
                self.more[0].tick(half, &stages[1]).band
            }
            (Kind::Notch, true) => {
                let half = input - self.first.tick(input, &stages[0]).band;
                half - self.more[0].tick(half, &stages[1]).band
            }
            (Kind::Vowel, _) => {
                let gains = &tuning.gains;
                let mut sum = self.first.tick(input, &stages[0]).band * gains[0];
                for (index, filter) in self.more.iter_mut().enumerate() {
                    sum += filter.tick(input, &stages[index + 1]).band * gains[index + 1];
                }
                sum
            }
        }
    }

    /// The classic low pass of 12 dB alone: what `tick` does for it, for a
    /// voice's sample loop to call when it knows that is all there is.
    #[inline(always)]
    pub fn low(&mut self, input: f32, tuning: &Tuning) -> f32 {
        self.first.tick(input, &tuning.stages[0]).low
    }

    pub fn reset(&mut self) {
        *self = Self::default();
    }
}

/// Just enough of complex numbers for a filter's response.
#[derive(Clone, Copy, Debug)]
struct Complex {
    re: f32,
    im: f32,
}

impl Complex {
    fn new(re: f32, im: f32) -> Self {
        Self { re, im }
    }

    fn add(self, other: Self) -> Self {
        Self::new(self.re + other.re, self.im + other.im)
    }

    fn mul(self, other: Self) -> Self {
        Self::new(
            self.re * other.re - self.im * other.im,
            self.re * other.im + self.im * other.re,
        )
    }

    fn scale(self, by: f32) -> Self {
        Self::new(self.re * by, self.im * by)
    }

    fn div(self, other: Self) -> Self {
        let under = other.re * other.re + other.im * other.im;
        Self::new(
            (self.re * other.re + self.im * other.im) / under,
            (self.im * other.re - self.re * other.im) / under,
        )
    }

    fn norm(self) -> f32 {
        (self.re * self.re + self.im * self.im).sqrt()
    }
}
