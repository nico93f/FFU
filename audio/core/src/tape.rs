//! What a worn tape or a dusty record does to a mix: the pitch drifts, loud
//! parts are squashed, and there is hiss and crackle on top.
//!
//! With every amount at zero the signal passes through untouched, sample for
//! sample.

use std::f32::consts::TAU;

use crate::filter::{Noise, flush};

/// Slow drift: two rates that never line up, so it does not sound like a
/// vibrato.
const WOW_HZ: [f32; 2] = [0.53, 0.91];
const WOW_MIX: [f32; 2] = [0.7, 0.3];
const FLUTTER_HZ: f32 = 6.7;
/// The pitch wobble is made by reading a little way behind the signal, and
/// moving that distance. These are the furthest it reaches at full amount:
/// about 1.2 % of pitch for wow and 0.35 % for flutter.
const WOW_SECONDS: f32 = 0.006;
const FLUTTER_SECONDS: f32 = 0.000_17;
/// How hard full drive pushes into the saturation curve.
const MAX_DRIVE: f32 = 4.0;
/// The level saturation leaves where it was.
const DRIVE_REFERENCE: f32 = 0.5;
/// Level of the hiss at full amount.
const HISS_LEVEL: f32 = 0.03;
const HISS_BELOW_HZ: f32 = 7_000.0;
/// Pops per second at full crackle. Most are too quiet to notice.
const POPS_PER_SECOND: f32 = 30.0;
const POP_LEVEL: f32 = 0.25;
const POP_SECONDS: f32 = 0.000_4;

pub struct Tape {
    sample_rate: f32,
    buffer: Vec<[f32; 2]>,
    write: usize,
    wow_phases: [f32; 2],
    flutter_phase: f32,
    hiss: [Noise; 2],
    hiss_low: [f32; 2],
    hiss_rate: f32,
    dice: Noise,
    pops: [f32; 2],
    pop_decay: f32,
}

/// How much of each part of the tape sound to apply, each 0 to 1.
#[derive(Clone, Copy, Debug, Default)]
pub struct TapeAmounts {
    pub wow: f32,
    pub flutter: f32,
    pub drive: f32,
    pub hiss: f32,
    pub crackle: f32,
}

impl Tape {
    pub fn new(sample_rate: f32) -> Self {
        let longest = (WOW_SECONDS + FLUTTER_SECONDS) * sample_rate;
        Self {
            sample_rate,
            buffer: vec![[0.0; 2]; longest as usize + 4],
            write: 0,
            wow_phases: [0.0; 2],
            flutter_phase: 0.0,
            hiss: [Noise::new(0x1F12_3BB5), Noise::new(0x7A3D_9E01)],
            hiss_low: [0.0; 2],
            hiss_rate: 1.0 - (-TAU * HISS_BELOW_HZ / sample_rate).exp(),
            dice: Noise::new(0x3C6E_F372),
            pops: [0.0; 2],
            pop_decay: (-1.0 / (POP_SECONDS * sample_rate)).exp(),
        }
    }

    pub fn tick(&mut self, input: [f32; 2], amounts: &TapeAmounts) -> [f32; 2] {
        let len = self.buffer.len();
        self.buffer[self.write] = input;

        // The drift keeps moving even when it is turned down, so turning it
        // up does not start from the same place every time.
        let mut wow = 0.0;
        for index in 0..2 {
            self.wow_phases[index] =
                (self.wow_phases[index] + WOW_HZ[index] / self.sample_rate).fract();
            wow += (1.0 - (self.wow_phases[index] * TAU).cos()) * 0.5 * WOW_MIX[index];
        }
        self.flutter_phase = (self.flutter_phase + FLUTTER_HZ / self.sample_rate).fract();
        let flutter = (1.0 - (self.flutter_phase * TAU).cos()) * 0.5;

        // How far behind to read, in samples. Zero when both amounts are
        // zero, which reads back exactly what was just written.
        let behind = (amounts.wow * wow * WOW_SECONDS
            + amounts.flutter * flutter * FLUTTER_SECONDS)
            * self.sample_rate;
        let whole = behind as usize;
        let part = behind - whole as f32;
        let near = self.buffer[(self.write + len - whole) % len];
        let far = self.buffer[(self.write + len - whole - 1) % len];
        self.write = (self.write + 1) % len;

        let pop = self.next_pop(amounts.crackle);
        let mut out = [0.0; 2];
        for side in 0..2 {
            let mut sample = near[side] + (far[side] - near[side]) * part;
            if amounts.drive > 0.0 {
                // A sound at the reference level stays there. Quieter ones
                // come up a little and louder ones are rounded off, more so
                // the harder the drive.
                let push = MAX_DRIVE * amounts.drive;
                sample = (sample * push).tanh() / (DRIVE_REFERENCE * push).tanh() * DRIVE_REFERENCE;
            }
            let noise = self.hiss[side].tick();
            self.hiss_low[side] += (noise - self.hiss_low[side]) * self.hiss_rate;
            self.pops[side] = flush(self.pops[side] * self.pop_decay + pop[side]);
            out[side] = sample
                + self.hiss_low[side] * amounts.hiss * HISS_LEVEL
                + self.pops[side] * POP_LEVEL;
        }
        out
    }

    /// Now and then, a pop: mostly quiet, somewhere between the speakers.
    fn next_pop(&mut self, crackle: f32) -> [f32; 2] {
        let chance = crackle * POPS_PER_SECOND / self.sample_rate;
        if self.dice.unipolar() >= chance {
            return [0.0; 2];
        }
        let size = self.dice.unipolar();
        let side = if self.dice.tick() < 0.0 { -1.0 } else { 1.0 };
        // The fifth power: a few pops stand out, most are dust.
        let level = size.powi(5) * crackle.sqrt() * side;
        let place = self.dice.unipolar();
        [level * (1.0 - place).sqrt(), level * place.sqrt()]
    }
}
