//! The wavetables the synth's wavetable oscillator reads, made here in code.
//!
//! A table is a row of single-cycle frames. The oscillator reads one frame,
//! or a blend of the two either side of where its position falls, and a
//! position that moves (an envelope, an LFO, a hand on a knob) moves the
//! sound through the row. Nothing here is taken from anywhere: each table
//! is a formula below, either a wave over one cycle or the strength of each
//! of its harmonics, worked out for every frame.
//!
//! Band-limiting. Each frame is kept at nine levels, one per octave: the
//! first with harmonics up to the 256th, each next with half as many, the
//! last a plain sine. A voice reads the richest level whose top harmonic
//! stays under half the sample rate at the pitch it plays, so nothing folds
//! back down as an alias however high it goes. Levels are read with
//! straight-line interpolation, and stored finely enough for what that
//! leaves behind to stay faint (see [`LEVEL_SIZES`]).
//!
//! Every frame is scaled so that its loudest point is 1 (the same for all
//! its levels, so a note keeps its loudness up the keyboard), and has
//! nothing at 0 Hz, so a moving position never pushes the speaker.
//!
//! The tables are made once per process, on the first call to [`bank`],
//! in a few tens of milliseconds on several threads, and shared by every
//! engine after that. The engine makes sure of it when it is created, which
//! is never on the audio thread.

use std::f64::consts::{PI, TAU};
use std::sync::OnceLock;

use crate::params::WAVETABLES;

/// Levels of detail of every frame, one per octave.
pub const LEVELS: usize = 9;
/// The most harmonics a frame has: those of the first level. A note low
/// enough to read it (below 94 Hz at 48 kHz) keeps everything up to 256
/// times its pitch: 10.5 kHz for an E at 41 Hz.
pub const MAX_HARMONICS: usize = 256;
/// Samples per cycle at each level. Reading between two samples in a
/// straight line leaves faint images of each harmonic (the square of
/// harmonic over size, below it), which fold back the way an alias would.
/// Each level is stored finely enough that all of a saw's images together
/// stay at least 70 dB under the saw: 16 samples or more per cycle of its
/// top harmonic, 32 where that is cheap.
pub const LEVEL_SIZES: [usize; LEVELS] = [4096, 2048, 1024, 1024, 512, 256, 256, 128, 64];
/// The most frames a table has.
pub const MAX_FRAMES: usize = 64;
/// How finely a frame given as a wave is sampled before its harmonics are
/// worked out: 64 samples per cycle of the top harmonic, so that what folds
/// back onto the harmonics that are kept in doing so is small.
const ANALYSIS: usize = 16_384;

/// How many harmonics a level keeps.
pub const fn harmonics(level: usize) -> usize {
    MAX_HARMONICS >> level
}

/// The richest level a note can read without aliasing: `step` is how far
/// its phase moves per sample, in cycles. [`LEVELS`] for a note too high to
/// carry even its fundamental, which is then left silent.
pub fn level_for(step: f32) -> usize {
    // How many harmonics fit under half the sample rate.
    let room = 0.5 / step.abs();
    if room.is_nan() || room < 1.0 {
        return LEVELS;
    }
    if room >= MAX_HARMONICS as f32 {
        return 0;
    }
    let below = 31 - (room as u32).leading_zeros() as usize;
    MAX_HARMONICS.trailing_zeros() as usize - below
}

/// The frame of a table of `frames` nearest a position (0 to 1), and that
/// frame's own position: where a position snapped to the frames reads
/// (iteration 16, package C).
pub fn snapped(position: f32, frames: usize) -> (usize, f32) {
    let last = frames.max(1) - 1;
    if last == 0 {
        return (0, 0.0);
    }
    let frame = ((position.clamp(0.0, 1.0) * last as f32).round() as usize).min(last);
    (frame, frame as f32 / last as f32)
}

/// One table: its frames at every level.
pub struct Table {
    name: &'static str,
    frames: usize,
    /// For each level, every frame one after the other, each with its
    /// first sample again at its end, so a read never has to wrap.
    levels: [Vec<f32>; LEVELS],
}

/// Where a voice reads a table this sample: the two frames either side of
/// its position at one level, and how far between them it is.
#[derive(Clone, Copy)]
pub struct Reading<'a> {
    first: &'a [f32],
    second: &'a [f32],
    blend: f32,
    size: f32,
}

impl Reading<'_> {
    /// The wave at `phase` (0 to 1).
    #[inline]
    pub fn at(&self, phase: f32) -> f32 {
        let place = phase * self.size;
        let index = (place as usize).min(self.first.len() - 2);
        let part = place - index as f32;
        let one = self.first[index] + (self.first[index + 1] - self.first[index]) * part;
        let two = self.second[index] + (self.second[index + 1] - self.second[index]) * part;
        one + (two - one) * self.blend
    }
}

impl Table {
    pub fn name(&self) -> &'static str {
        self.name
    }

    /// How many frames it has: a table that blends a few shapes needs no
    /// more than those, since a blend is what is played between frames
    /// anyway.
    pub fn frames(&self) -> usize {
        self.frames
    }

    /// One frame at one level, a cycle of [`LEVEL_SIZES`] samples.
    pub fn frame(&self, level: usize, frame: usize) -> &[f32] {
        let stride = LEVEL_SIZES[level] + 1;
        &self.levels[level][frame * stride..frame * stride + LEVEL_SIZES[level]]
    }

    /// Ready to read at `position` (0 to 1) on `level`.
    #[inline]
    pub fn reading(&self, level: usize, position: f32) -> Reading<'_> {
        let size = LEVEL_SIZES[level];
        let stride = size + 1;
        let last = self.frames - 1;
        let place = position.clamp(0.0, 1.0) * last as f32;
        let frame = (place as usize).min(last);
        let next = (frame + 1).min(last);
        let data = &self.levels[level];
        Reading {
            first: &data[frame * stride..(frame + 1) * stride],
            second: &data[next * stride..(next + 1) * stride],
            blend: place - frame as f32,
            size: size as f32,
        }
    }

    /// The wave at `position` as `points` evenly spaced values over one
    /// cycle, from the richest level: what a screen draws. Allocates, so
    /// never on the audio thread.
    pub fn shape(&self, position: f32, points: usize) -> Vec<f32> {
        let reading = self.reading(0, position);
        (0..points)
            .map(|point| reading.at(point as f32 / points.max(1) as f32))
            .collect()
    }
}

/// Every table, in the order of [`WAVETABLES`].
pub struct Bank {
    tables: Vec<Table>,
}

impl Bank {
    pub fn tables(&self) -> &[Table] {
        &self.tables
    }

    /// The table a `wave_table` value names; the first for one out of range.
    pub fn table(&self, index: usize) -> &Table {
        self.tables.get(index).unwrap_or(&self.tables[0])
    }

    fn build() -> Bank {
        let tables = std::thread::scope(|scope| {
            let workers: Vec<_> = DESIGNS
                .iter()
                .zip(WAVETABLES)
                .map(|(design, name)| scope.spawn(move || design.build(name)))
                .collect();
            workers
                .into_iter()
                .map(|worker| worker.join().expect("a wavetable could not be made"))
                .collect()
        });
        Bank { tables }
    }
}

static BANK: OnceLock<Bank> = OnceLock::new();

/// The tables, made on the first call.
pub fn bank() -> &'static Bank {
    BANK.get_or_init(Bank::build)
}

// --- making them ---

/// What a frame is, at a position from 0 (the first frame) to 1 (the last).
#[derive(Clone, Copy)]
enum Make {
    /// The strength of harmonic `h` (from 1): how much of a cosine and how
    /// much of a sine of it, over one cycle.
    Harmonics(fn(f64, usize) -> (f64, f64)),
    /// The wave itself at `phase`, 0 to 1.
    Wave(fn(f64, f64) -> f64),
}

struct Design {
    frames: usize,
    make: Make,
}

impl Design {
    fn build(&self, name: &'static str) -> Table {
        let analysis = Fft::new(ANALYSIS);
        let transforms: Vec<Fft> = LEVEL_SIZES.iter().map(|size| Fft::new(*size)).collect();
        let mut levels: [Vec<f32>; LEVELS] =
            std::array::from_fn(|level| Vec::with_capacity(self.frames * (LEVEL_SIZES[level] + 1)));
        for frame in 0..self.frames {
            let position = if self.frames > 1 {
                frame as f64 / (self.frames - 1) as f64
            } else {
                0.0
            };
            let (cosines, sines) = self.harmonics(position, &analysis);
            let mut gain = 0.0;
            for (level, transform) in transforms.iter().enumerate() {
                let size = LEVEL_SIZES[level];
                // A cycle made of the harmonics this level keeps: the real
                // part of an inverse transform, done as a forward one on
                // the conjugate.
                let kept = 1..=harmonics(level);
                let mut re = vec![0.0; size];
                let mut im = vec![0.0; size];
                re[kept.clone()].copy_from_slice(&cosines[kept.clone()]);
                im[kept.clone()].copy_from_slice(&sines[kept]);
                transform.run(&mut re, &mut im);
                if level == 0 {
                    let peak = re.iter().fold(0.0_f64, |most, value| most.max(value.abs()));
                    gain = if peak > 1.0e-9 { 1.0 / peak } else { 0.0 };
                }
                levels[level].extend(re.iter().map(|value| (value * gain) as f32));
                levels[level].push((re[0] * gain) as f32);
            }
        }
        Table {
            name,
            frames: self.frames,
            levels,
        }
    }

    /// The frame's harmonics, 1 to [`MAX_HARMONICS`], as cosine and sine
    /// amounts (index 0, the average, is left at nothing).
    fn harmonics(&self, position: f64, analysis: &Fft) -> (Vec<f64>, Vec<f64>) {
        let mut cosines = vec![0.0; MAX_HARMONICS + 1];
        let mut sines = vec![0.0; MAX_HARMONICS + 1];
        match self.make {
            Make::Harmonics(strength) => {
                for harmonic in 1..=MAX_HARMONICS {
                    (cosines[harmonic], sines[harmonic]) = strength(position, harmonic);
                }
            }
            Make::Wave(wave) => {
                let mut re: Vec<f64> = (0..ANALYSIS)
                    .map(|index| wave(position, index as f64 / ANALYSIS as f64))
                    .collect();
                let mut im = vec![0.0; ANALYSIS];
                analysis.run(&mut re, &mut im);
                let scale = 2.0 / ANALYSIS as f64;
                for harmonic in 1..=MAX_HARMONICS {
                    cosines[harmonic] = re[harmonic] * scale;
                    sines[harmonic] = -im[harmonic] * scale;
                }
            }
        }
        (cosines, sines)
    }
}

/// A radix-2 transform of one size, with its twiddles worked out once.
struct Fft {
    size: usize,
    twiddles: Vec<(f64, f64)>,
}

impl Fft {
    fn new(size: usize) -> Self {
        let twiddles = (0..size / 2)
            .map(|index| {
                let angle = -TAU * index as f64 / size as f64;
                (angle.cos(), angle.sin())
            })
            .collect();
        Self { size, twiddles }
    }

    /// In place: `re` and `im` become the forward transform.
    fn run(&self, re: &mut [f64], im: &mut [f64]) {
        let size = self.size;
        let mut swap = 0;
        for index in 1..size {
            let mut bit = size >> 1;
            while swap & bit != 0 {
                swap ^= bit;
                bit >>= 1;
            }
            swap |= bit;
            if index < swap {
                re.swap(index, swap);
                im.swap(index, swap);
            }
        }
        let mut length = 2;
        while length <= size {
            let stride = size / length;
            for start in (0..size).step_by(length) {
                for offset in 0..length / 2 {
                    let (cos, sin) = self.twiddles[offset * stride];
                    let (a, b) = (start + offset, start + offset + length / 2);
                    let (turned_re, turned_im) =
                        (re[b] * cos - im[b] * sin, re[b] * sin + im[b] * cos);
                    re[b] = re[a] - turned_re;
                    im[b] = im[a] - turned_im;
                    re[a] += turned_re;
                    im[a] += turned_im;
                }
            }
            length <<= 1;
        }
    }
}

// --- the tables ---

/// Frames enough for a table whose frames change smoothly from one to the
/// next, where a blend of two neighbours is as good as the frame between.
/// Tables where something moves along the harmonics (an edge, a formant, a
/// notch, a ringing) have [`MAX_FRAMES`]. A table that is a few shapes has
/// those.
const SMOOTH: usize = 32;

/// In the order of [`WAVETABLES`], which names them on a knob.
const DESIGNS: [Design; 14] = [
    Design {
        frames: 4,
        make: Make::Harmonics(basic),
    },
    Design {
        frames: MAX_FRAMES,
        make: Make::Harmonics(pulse),
    },
    Design {
        frames: MAX_FRAMES,
        make: Make::Wave(sync),
    },
    Design {
        frames: SMOOTH,
        make: Make::Wave(bend),
    },
    Design {
        frames: MAX_FRAMES,
        make: Make::Wave(reso),
    },
    Design {
        frames: SMOOTH,
        make: Make::Wave(fold),
    },
    Design {
        frames: SMOOTH,
        make: Make::Wave(fm),
    },
    Design {
        frames: SMOOTH,
        make: Make::Wave(growl),
    },
    Design {
        frames: MAX_FRAMES,
        make: Make::Harmonics(vowels),
    },
    Design {
        frames: ORGAN.len(),
        make: Make::Harmonics(organ),
    },
    Design {
        frames: 5,
        make: Make::Wave(chip),
    },
    Design {
        frames: SMOOTH,
        make: Make::Wave(crush),
    },
    Design {
        frames: MAX_FRAMES,
        make: Make::Harmonics(comb),
    },
    Design {
        frames: DRIFT_FRAMES,
        make: Make::Harmonics(drift),
    },
];

const _: () = assert!(DESIGNS.len() == WAVETABLES.len());

/// Which of `count` evenly spaced frames a position is.
fn nearest(position: f64, count: usize) -> usize {
    ((position * (count - 1) as f64).round() as usize).min(count - 1)
}

/// The rising saw every other table measures itself by: from 0, up to the
/// top, a jump to the bottom half way, and up to 0 again.
fn saw_harmonic(harmonic: usize) -> f64 {
    let sign = if harmonic % 2 == 1 { 1.0 } else { -1.0 };
    sign * 2.0 / (PI * harmonic as f64)
}

/// Sine, triangle, saw, square: the four shapes every synth starts from,
/// each blending into the next. All start at zero and rise.
fn basic(position: f64, harmonic: usize) -> (f64, f64) {
    let h = harmonic as f64;
    let odd = harmonic % 2 == 1;
    let sine = match nearest(position, 4) {
        0 => f64::from(u8::from(harmonic == 1)),
        1 if odd => {
            let sign = if (harmonic / 2).is_multiple_of(2) {
                1.0
            } else {
                -1.0
            };
            sign * 8.0 / (PI * PI * h * h)
        }
        2 => saw_harmonic(harmonic),
        3 if odd => 4.0 / (PI * h),
        _ => 0.0,
    };
    (0.0, sine)
}

/// A square that narrows to a thin pulse: high for the first `width` of
/// the cycle, from a half down to three hundredths.
fn pulse(position: f64, harmonic: usize) -> (f64, f64) {
    let width = 0.5 - 0.47 * position;
    let h = harmonic as f64;
    let angle = TAU * h * width;
    (
        2.0 * angle.sin() / (PI * h),
        2.0 * (1.0 - angle.cos()) / (PI * h),
    )
}

/// A saw restarted every cycle of the note while it runs faster and
/// faster, from the note's own pitch to three octaves above: the tearing
/// sound of an oscillator synced to another.
fn sync(position: f64, phase: f64) -> f64 {
    let ratio = 8.0_f64.powf(position);
    2.0 * (phase * ratio).fract() - 1.0
}

/// A cosine whose first half is squeezed into less and less of the cycle,
/// the second stretched over the rest: from a sine to something close to a
/// saw (phase distortion, as on the old Casio synths).
fn bend(position: f64, phase: f64) -> f64 {
    let knee = 0.5 - 0.48 * position;
    let bent = if phase < knee {
        0.5 * phase / knee
    } else {
        0.5 + 0.5 * (phase - knee) / (1.0 - knee)
    };
    -(TAU * bent).cos()
}

/// A ringing that fades over each cycle and rings higher and higher, from
/// the note itself to its sixteenth harmonic: a resonant filter sweeping
/// up, but in the wave.
fn reso(position: f64, phase: f64) -> f64 {
    let ring = 16.0_f64.powf(position);
    (1.0 - phase) * (0.5 - 0.5 * (TAU * ring * phase).cos())
}

/// A sine pushed harder and harder into a fold that sends it back on
/// itself: from a soft sine to a bright, glassy fold.
fn fold(position: f64, phase: f64) -> f64 {
    let drive = 1.0 + 7.0 * position;
    (0.5 * PI * drive * (TAU * phase).sin()).sin()
}

/// A sine whose phase is bent by a sine at the same pitch, more and more:
/// two-operator FM, from a sine to bright and brassy.
fn fm(position: f64, phase: f64) -> f64 {
    let index = 5.0 * position;
    (TAU * phase + index * (TAU * phase).sin()).sin()
}

/// For basses: a sine bent by its second and third harmonics, harder and
/// harder, and then driven: from a round sine to a snarl.
fn growl(position: f64, phase: f64) -> f64 {
    let index = 3.5 * position;
    let bent =
        TAU * phase + index * ((TAU * 2.0 * phase).sin() + 0.5 * (TAU * 3.0 * phase + 0.4).sin());
    let drive = 1.0 + 2.0 * position;
    (drive * bent.sin()).tanh()
}

/// Where the first three formants of the vowels sit, in Hz, from dark to
/// bright: u, o, a, e, i (averages for a man's voice).
const VOWEL_FORMANTS: [[f64; 3]; 5] = [
    [300.0, 870.0, 2_240.0],
    [570.0, 840.0, 2_410.0],
    [730.0, 1_090.0, 2_440.0],
    [530.0, 1_840.0, 2_480.0],
    [270.0, 2_290.0, 3_010.0],
];
/// How wide each formant is, and how strong.
const FORMANT_WIDTHS: [f64; 3] = [130.0, 180.0, 260.0];
const FORMANT_GAINS: [f64; 3] = [1.0, 0.7, 0.35];
/// The note the vowels are true at: A2. Played higher, they move up with
/// it, as every wavetable does.
const VOWEL_NOTE_HZ: f64 = 110.0;

/// A voice singing u, o, a, e and i, gliding from each to the next: the
/// formants move, so a moving position talks.
fn vowels(position: f64, harmonic: usize) -> (f64, f64) {
    let place = position * (VOWEL_FORMANTS.len() - 1) as f64;
    let from = (place as usize).min(VOWEL_FORMANTS.len() - 2);
    let along = place - from as f64;
    let hz = harmonic as f64 * VOWEL_NOTE_HZ;
    let mut strength = 0.15;
    for formant in 0..3 {
        let centre = VOWEL_FORMANTS[from][formant]
            + (VOWEL_FORMANTS[from + 1][formant] - VOWEL_FORMANTS[from][formant]) * along;
        let off = (hz - centre) / (0.5 * FORMANT_WIDTHS[formant]);
        strength += FORMANT_GAINS[formant] / (1.0 + off * off).sqrt();
    }
    // The buzz the formants shape falls away with each harmonic.
    (0.0, strength / harmonic as f64)
}

/// Drawbar settings, 0 to 8 each, for the 8', 4', 2 2/3', 2', 1 3/5',
/// 1 1/3' and 1' pipes (the 1st, 2nd, 3rd, 4th, 5th, 6th and 8th
/// harmonics): a flute, then pipes pulled out one after the other.
const ORGAN: [[u8; 7]; 5] = [
    [8, 0, 0, 0, 0, 0, 0],
    [8, 8, 8, 0, 0, 0, 0],
    [8, 8, 8, 8, 0, 0, 0],
    [8, 8, 8, 8, 6, 4, 2],
    [8, 8, 8, 8, 8, 8, 8],
];
const DRAWBAR_HARMONICS: [usize; 7] = [1, 2, 3, 4, 5, 6, 8];

/// An organ's drawbars pulled out one after the other, from a soft flute
/// to every pipe.
fn organ(position: f64, harmonic: usize) -> (f64, f64) {
    let setting = &ORGAN[nearest(position, ORGAN.len())];
    let bar = DRAWBAR_HARMONICS.iter().position(|pipe| *pipe == harmonic);
    let strength = bar.map_or(0.0, |bar| match setting[bar] {
        0 => 0.0,
        // Each step of a drawbar is about 3 dB.
        pulled => 10.0_f64.powf(f64::from(i32::from(pulled) - 8) * 3.0 / 20.0),
    });
    (0.0, strength)
}

/// The waves of an old game console: a triangle and a saw in sixteen
/// steps, then a square and pulses of a quarter and an eighth.
fn chip(position: f64, phase: f64) -> f64 {
    let step = (phase * 32.0).floor();
    match nearest(position, 5) {
        0 => {
            let level = if step < 16.0 {
                15.0 - step
            } else {
                step - 16.0
            };
            level / 7.5 - 1.0
        }
        1 => (phase * 16.0).floor() / 7.5 - 1.0,
        2 => pulse_wave(phase, 0.5),
        3 => pulse_wave(phase, 0.25),
        _ => pulse_wave(phase, 0.125),
    }
}

fn pulse_wave(phase: f64, width: f64) -> f64 {
    if phase < width { 1.0 } else { -1.0 }
}

/// A sine with fewer and fewer steps, in loudness and in time: from 64
/// levels and 128 steps a cycle to two levels and eight.
fn crush(position: f64, phase: f64) -> f64 {
    let rest = 1.0 - position;
    let levels = 2.0_f64.powf(1.0 + 5.0 * rest).round();
    let steps = 2.0_f64.powf(3.0 + 4.0 * rest).round();
    let held = (phase * steps).floor() / steps;
    let sine = (TAU * held).sin();
    ((sine + 1.0) * 0.5 * (levels - 1.0)).round() / (levels - 1.0) * 2.0 - 1.0
}

/// A saw through a comb: a copy of it a little later in the cycle is
/// added, which takes out evenly spaced harmonics, and the copy moves
/// later, from 1/64 of a cycle to half of one (the saw an octave up). A
/// moving position flanges.
fn comb(position: f64, harmonic: usize) -> (f64, f64) {
    let delay = 32.0_f64.powf(position) / 64.0;
    let comb = 0.5 + 0.5 * (TAU * harmonic as f64 * delay).cos();
    (0.0, saw_harmonic(harmonic) * comb)
}

const DRIFT_FRAMES: usize = 8;

/// Eight made-up voices, each a few humps over the harmonics, which a
/// moving position drifts from one to the next: for slow, changing pads.
/// The same eight every time (the dice are a hash of where they are).
fn drift(position: f64, harmonic: usize) -> (f64, f64) {
    let frame = nearest(position, DRIFT_FRAMES) as u32;
    let dice = |what: u32| f64::from(hash(frame * 977 + what) % 10_000) / 10_000.0;
    let mut strength = 0.05;
    for hump in 0..4 {
        let centre = 1.0 + 40.0 * dice(hump * 3).powi(2);
        let width = 0.6 + 4.0 * dice(hump * 3 + 1);
        let gain = 0.3 + 0.7 * dice(hump * 3 + 2);
        let off = (harmonic as f64 - centre) / width;
        strength += gain * (-0.5 * off * off).exp();
    }
    // Each harmonic keeps its own phase from frame to frame, so a blend of
    // two never cancels out.
    let phase = TAU * f64::from(hash(harmonic as u32 + 0x51_7CC1) % 10_000) / 10_000.0;
    let strength = strength / (harmonic as f64).powf(0.6);
    (strength * phase.cos(), strength * phase.sin())
}

/// A well-stirred number from another.
fn hash(value: u32) -> u32 {
    let mut value = value.wrapping_mul(0x9E37_79B9) ^ 0x85EB_CA6B;
    value ^= value >> 16;
    value = value.wrapping_mul(0x7FEB_352D);
    value ^= value >> 15;
    value = value.wrapping_mul(0x846C_A68B);
    value ^ (value >> 16)
}
