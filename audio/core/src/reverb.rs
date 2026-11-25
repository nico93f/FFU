//! A room for the mix to sit in.
//!
//! The classic Schroeder design: the input rings in a bank of parallel comb
//! filters of different lengths (each a delay line feeding back into itself
//! through a low-pass, so the treble dies first, as in a real room), and the
//! sum is smeared by a chain of all-pass filters. Left and right use slightly
//! different lengths, which is what makes it wide.
//!
//! All buffers are allocated up front.

use crate::filter::flush;

const COMBS: usize = 8;
const ALLPASSES: usize = 4;
/// Comb lengths in milliseconds. Chosen to share no simple ratios, so their
/// echoes do not pile up on the same moments.
const COMB_MS: [f32; COMBS] = [29.3, 31.7, 34.1, 36.7, 39.1, 41.9, 44.3, 47.9];
const ALLPASS_MS: [f32; ALLPASSES] = [12.7, 9.1, 5.3, 3.1];
/// How much longer the right side's delays are.
const SPREAD_MS: f32 = 0.53;
const ALLPASS_GAIN: f32 = 0.5;
/// Brings the sum of the combs back to about the level of what went in.
const OUTPUT_GAIN: f32 = 0.15;
/// Bass below this is kept out of the room, where it would only be mud.
const INPUT_ABOVE_HZ: f32 = 180.0;

struct Comb {
    buffer: Vec<f32>,
    position: usize,
    damped: f32,
    feedback: f32,
}

impl Comb {
    fn new(samples: usize) -> Self {
        Self {
            buffer: vec![0.0; samples.max(1)],
            position: 0,
            damped: 0.0,
            feedback: 0.0,
        }
    }

    fn tick(&mut self, input: f32, damp: f32) -> f32 {
        let out = self.buffer[self.position];
        self.damped = flush(out + (self.damped - out) * damp);
        self.buffer[self.position] = flush(input + self.damped * self.feedback);
        self.position += 1;
        if self.position == self.buffer.len() {
            self.position = 0;
        }
        out
    }
}

struct Allpass {
    buffer: Vec<f32>,
    position: usize,
}

impl Allpass {
    fn new(samples: usize) -> Self {
        Self {
            buffer: vec![0.0; samples.max(1)],
            position: 0,
        }
    }

    fn tick(&mut self, input: f32) -> f32 {
        let delayed = self.buffer[self.position];
        let out = delayed - ALLPASS_GAIN * input;
        self.buffer[self.position] = flush(input + ALLPASS_GAIN * out);
        self.position += 1;
        if self.position == self.buffer.len() {
            self.position = 0;
        }
        out
    }
}

struct Side {
    combs: [Comb; COMBS],
    allpasses: [Allpass; ALLPASSES],
}

impl Side {
    fn new(sample_rate: f32, extra_ms: f32) -> Self {
        let samples = |ms: f32| ((ms + extra_ms) * sample_rate / 1000.0).round() as usize;
        Self {
            combs: COMB_MS.map(|ms| Comb::new(samples(ms))),
            allpasses: ALLPASS_MS.map(|ms| Allpass::new(samples(ms))),
        }
    }

    fn tick(&mut self, input: f32, damp: f32) -> f32 {
        let mut sum = 0.0;
        for comb in &mut self.combs {
            sum += comb.tick(input, damp);
        }
        for allpass in &mut self.allpasses {
            sum = allpass.tick(sum);
        }
        sum * OUTPUT_GAIN
    }
}

pub struct Reverb {
    sample_rate: f32,
    sides: [Side; 2],
    damp: f32,
    low: f32,
    low_rate: f32,
}

impl Reverb {
    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            sides: [
                Side::new(sample_rate, 0.0),
                Side::new(sample_rate, SPREAD_MS),
            ],
            damp: 0.0,
            low: 0.0,
            low_rate: 1.0 - (-std::f32::consts::TAU * INPUT_ABOVE_HZ / sample_rate).exp(),
        }
    }

    /// `seconds` is how long the tail takes to fade by 60 dB, `damp` (0 to 1)
    /// how much faster its treble goes. Called once per block.
    pub fn configure(&mut self, seconds: f32, damp: f32) {
        // Up to 0.8: beyond that the room turns into a dull hum.
        self.damp = damp.clamp(0.0, 1.0) * 0.8;
        for side in &mut self.sides {
            for comb in &mut side.combs {
                // Each trip round a comb must lose just enough that the whole
                // tail has lost 60 dB after `seconds`.
                let trip = comb.buffer.len() as f32 / self.sample_rate;
                comb.feedback = 10.0_f32.powf(-3.0 * trip / seconds.max(0.05));
            }
        }
    }

    /// One mono sample in, one stereo frame of room out.
    pub fn tick(&mut self, input: f32) -> [f32; 2] {
        self.low = flush(self.low + (input - self.low) * self.low_rate);
        let input = input - self.low;
        let damp = self.damp;
        [
            self.sides[0].tick(input, damp),
            self.sides[1].tick(input, damp),
        ]
    }
}
