//! Modulation that moves (iteration 16, package B): what the synth's LFOs
//! are beyond the track's one LFO of before (one for each voice, started
//! with each note at a phase of its own, a delay and a fade before it
//! reaches as far as its knobs say), and the modulation matrix: a few
//! routes, each from a source (the LFOs, the second envelope, the filter's,
//! the velocity, the key, a random number for each note) to something of
//! each voice, by an amount.
//!
//! All of it is worked out on the synth's slow clock, voice by voice, and
//! handed to the voices as offsets of what they work out there anyway (the
//! pitch, the cutoff, the resonance, the place, the wavetable's position):
//! the voices' own sample loops do not change, but for the level, which a
//! voice moved by it glides to sample by sample (`synth.rs`). A synth with
//! nothing here turned on is not touched by it at all, and sounds exactly
//! as it did.
//!
//! The LFO's waves are the textbook ones; the smooth random glides from one
//! random value to the next along a smoothstep (3t^2 - 2t^3), as a sample
//! and hold through a slew does; the delay and fade are a straight ramp of
//! the LFO's depth, as hardware synthesizers' "LFO delay" is.

use crate::filter::Noise;
use crate::params::{LFO_SYNC_STEPS, MOD_SLOTS, MOD_SPANS, MOD_TARGETS};

/// The LFOs' shapes, as `LFO_SHAPES` names them.
pub(crate) const SINE: u8 = 0;
pub(crate) const TRIANGLE: u8 = 1;
pub(crate) const SAW: u8 = 2;
pub(crate) const RANDOM: u8 = 4;
pub(crate) const SMOOTH: u8 = 5;

/// The matrix's sources, as `MOD_SOURCES` names them.
pub(crate) const OFF: u8 = 0;
pub(crate) const FROM_LFO1: u8 = 1;
pub(crate) const FROM_LFO2: u8 = 2;
pub(crate) const FROM_ENV2: u8 = 3;
pub(crate) const FROM_FILTER_ENV: u8 = 4;
pub(crate) const FROM_VELOCITY: u8 = 5;
pub(crate) const FROM_KEY: u8 = 6;
pub(crate) const FROM_RANDOM: u8 = 7;
pub(crate) const SOURCES: usize = 8;

/// The matrix's targets, as `MOD_TARGETS` names them.
pub(crate) const TO_PITCH: usize = 0;
pub(crate) const TO_OSC2: usize = 1;
pub(crate) const TO_CUTOFF: usize = 2;
pub(crate) const TO_RESONANCE: usize = 3;
pub(crate) const TO_LEVEL: usize = 4;
pub(crate) const TO_PAN: usize = 5;
pub(crate) const TO_WAVE: usize = 6;
pub(crate) const TO_LFO1_DEPTH: usize = 7;
/// Iteration 16, package C: the first oscillator's pitch alone, the sub's
/// level, the unisons' detune.
pub(crate) const TO_OSC1: usize = 8;
pub(crate) const TO_SUB: usize = 9;
pub(crate) const TO_DETUNE: usize = 10;
pub(crate) const TARGETS: usize = MOD_TARGETS.len();

/// The note the key source is 0 at (middle C), and how many semitones make
/// it 1.
const KEY_CENTRE: f32 = 60.0;
const KEY_SPAN: f32 = 48.0;

fn wrap(phase: f32) -> f32 {
    phase - phase.floor()
}

/// Where an LFO of this shape is at `phase`, -1 to 1. `held` is what the
/// random shapes hold for this cycle, and `from` what the smooth one glides
/// from (the cycle before's).
#[inline]
pub(crate) fn lfo_value(shape: u8, phase: f32, held: f32, from: f32) -> f32 {
    match shape {
        SINE => (phase * std::f32::consts::TAU).sin(),
        TRIANGLE => 1.0 - 4.0 * (wrap(phase + 0.25) - 0.5).abs(),
        // Falls, so on a filter each cycle opens with a bite.
        SAW => 1.0 - 2.0 * phase,
        RANDOM => held,
        SMOOTH => from + (held - from) * phase * phase * (3.0 - 2.0 * phase),
        _ => {
            if phase < 0.5 {
                1.0
            } else {
                -1.0
            }
        }
    }
}

/// Cycles per sample of an LFO at `rate` Hz, or locked to the song: one
/// cycle every so many steps, `sync` naming which (0 for not locked).
pub(crate) fn lfo_timing(
    sync: f32,
    rate: f32,
    sample_rate: f32,
    samples_per_step: f64,
) -> (f32, Option<f64>) {
    let sync = sync as usize;
    let locked = (sync > 0).then(|| LFO_SYNC_STEPS[(sync - 1).min(LFO_SYNC_STEPS.len() - 1)]);
    let step = match locked {
        Some(steps) => (1.0 / (steps * samples_per_step)) as f32,
        None => rate / sample_rate,
    };
    (step, locked)
}

/// An LFO's settings, as the voices use them.
#[derive(Clone, Copy, Debug)]
pub(crate) struct LfoSet {
    pub shape: u8,
    /// Cycles per sample.
    pub step: f32,
    /// The length of a cycle in steps, while it is locked to the song.
    pub sync: Option<f64>,
    /// One for each voice, started again with each note.
    pub each_note: bool,
    /// Where in its cycle it starts, 0 to 1.
    pub start: f32,
    /// How many samples after its note starts it moves nothing, and how many
    /// it then takes to reach as far as its knobs say.
    pub delay: f32,
    pub fade: f32,
}

impl LfoSet {
    /// From its knobs' values: the shape, rate, sync and trigger as the
    /// engine names them, the phase in degrees, the delay and fade in
    /// seconds.
    #[allow(clippy::too_many_arguments)]
    pub fn new(
        shape: f32,
        rate: f32,
        sync: f32,
        trigger: f32,
        degrees: f32,
        delay: f32,
        fade: f32,
        sample_rate: f32,
        samples_per_step: f64,
    ) -> Self {
        let (step, sync) = lfo_timing(sync, rate, sample_rate, samples_per_step);
        Self {
            shape: shape as u8,
            step,
            sync,
            each_note: trigger >= 0.5,
            start: (degrees / 360.0).clamp(0.0, 1.0).fract(),
            delay: delay.max(0.0) * sample_rate,
            fade: fade.max(0.0) * sample_rate,
        }
    }

    /// Whether each voice has a reach of its own: a delay or a fade.
    pub fn fades(&self) -> bool {
        self.delay > 0.0 || self.fade > 0.0
    }

    /// How far it reaches `age` samples after its note started, 0 to 1:
    /// nothing through the delay, then evenly up to all of it over the fade.
    #[inline]
    pub fn reach(&self, age: f32) -> f32 {
        if age < self.delay {
            0.0
        } else if self.fade <= 0.0 {
            1.0
        } else {
            ((age - self.delay) / self.fade).min(1.0)
        }
    }
}

/// Where an LFO is: in its cycle, and the random values its random shapes
/// hold and glide between. One for a track, or one for each voice.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct Wobble {
    pub phase: f32,
    pub held: f32,
    pub from: f32,
    /// Which cycle of the song it is in, while locked to it: the song puts
    /// its phase right on every step, so a new cycle is told by this.
    pub cycle: u64,
}

impl Wobble {
    /// At the start of a note: at its start phase, with random values of its
    /// own to hold and glide from.
    pub fn starting(start: f32, noise: &mut Noise) -> Self {
        let from = noise.tick();
        Self {
            phase: start,
            held: noise.tick(),
            from,
            cycle: 0,
        }
    }

    #[inline]
    pub fn value(&self, shape: u8) -> f32 {
        lfo_value(shape, self.phase, self.held, self.from)
    }

    /// Moves on by `cycles`, taking new random values at every new cycle.
    #[inline]
    pub fn advance(&mut self, cycles: f32, noise: &mut Noise) {
        self.phase += cycles;
        if self.phase >= 1.0 {
            self.phase -= self.phase.floor();
            self.next_random(noise);
        }
    }

    /// Lined up with the song, `position` steps from its start: at the same
    /// place in its cycle whenever the song is there.
    pub fn line_up(&mut self, set: &LfoSet, steps: f64, position: f64, noise: &mut Noise) {
        let cycles = (position / steps + f64::from(set.start)).max(0.0);
        self.phase = cycles.fract() as f32;
        if cycles as u64 != self.cycle {
            self.cycle = cycles as u64;
            self.next_random(noise);
        }
    }

    fn next_random(&mut self, noise: &mut Noise) {
        self.from = self.held;
        self.held = noise.tick();
    }
}

/// One route of the matrix that does something.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Route {
    pub source: u8,
    pub target: u8,
    /// The amount times its target's span: what a source at 1 adds, in the
    /// target's units.
    pub reach: f32,
}

impl Route {
    const NONE: Route = Route {
        source: OFF,
        target: 0,
        reach: 0.0,
    };
}

/// The matrix's routes that do something (a source and an amount), in the
/// order of their slots.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Routes {
    pub routes: [Route; MOD_SLOTS],
    pub count: usize,
}

impl Routes {
    /// From the slots' knobs: `slots[n]` is slot n's source, target and
    /// amount as the engine has them.
    pub fn new(slots: [[f32; 3]; MOD_SLOTS]) -> Self {
        let mut routes = [Route::NONE; MOD_SLOTS];
        let mut count = 0;
        for [source, target, amount] in slots {
            let source = source as u8;
            let target = (target as usize).min(TARGETS - 1);
            if source != OFF && usize::from(source) < SOURCES && amount != 0.0 {
                routes[count] = Route {
                    source,
                    target: target as u8,
                    reach: amount * MOD_SPANS[target],
                };
                count += 1;
            }
        }
        Self { routes, count }
    }

    pub fn active(&self) -> &[Route] {
        &self.routes[..self.count]
    }

    /// Whether a route takes this source.
    pub fn take(&self, source: u8) -> bool {
        self.active().iter().any(|route| route.source == source)
    }

    /// Whether a route moves this target.
    pub fn moves(&self, target: usize) -> bool {
        self.active()
            .iter()
            .any(|route| usize::from(route.target) == target)
    }

    /// What the routes add to each target, from where each source is.
    #[inline]
    pub fn sum(&self, sources: &[f32; SOURCES]) -> [f32; TARGETS] {
        let mut moved = [0.0; TARGETS];
        for route in self.active() {
            moved[usize::from(route.target)] += route.reach * sources[usize::from(route.source)];
        }
        moved
    }
}

/// The key source for a note: 0 at middle C, 1 four octaves up.
#[inline]
pub(crate) fn key_of(pitch: u8) -> f32 {
    (f32::from(pitch) - KEY_CENTRE) / KEY_SPAN
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_smooth_random_glides_from_one_value_to_the_next() {
        assert_eq!(lfo_value(SMOOTH, 0.0, 0.8, -0.4), -0.4);
        assert!((lfo_value(SMOOTH, 1.0, 0.8, -0.4) - 0.8).abs() < 1.0e-6);
        assert!((lfo_value(SMOOTH, 0.5, 0.8, -0.4) - 0.2).abs() < 1.0e-6);
        // Never past either end (but by a rounding).
        for index in 0..=100 {
            let value = lfo_value(SMOOTH, index as f32 / 100.0, 0.8, -0.4);
            assert!((-0.400_001..=0.800_001).contains(&value), "{value}");
        }
    }

    #[test]
    fn a_route_without_a_source_or_an_amount_is_not_one() {
        let routes = Routes::new([
            [0.0, 2.0, 0.5],
            [1.0, 2.0, 0.0],
            [2.0, 6.0, -0.5],
            [5.0, 99.0, 1.0],
        ]);
        assert_eq!(routes.count, 2);
        assert!(routes.take(FROM_LFO2) && !routes.take(FROM_LFO1));
        assert!(routes.moves(TO_WAVE) && routes.moves(TARGETS - 1));
        let mut sources = [0.0; SOURCES];
        sources[usize::from(FROM_LFO2)] = 1.0;
        sources[usize::from(FROM_VELOCITY)] = 0.5;
        let moved = routes.sum(&sources);
        assert_eq!(moved[TO_WAVE], -0.5 * MOD_SPANS[TO_WAVE]);
        assert_eq!(moved[TARGETS - 1], 0.5 * MOD_SPANS[TARGETS - 1]);
    }

    #[test]
    fn the_reach_waits_and_then_comes_in_evenly() {
        let set = LfoSet::new(0.0, 5.0, 0.0, 1.0, 90.0, 0.5, 1.0, 1_000.0, 100.0);
        assert!(set.each_note && set.fades());
        assert_eq!(set.start, 0.25);
        assert_eq!(set.reach(0.0), 0.0);
        assert_eq!(set.reach(499.0), 0.0);
        assert_eq!(set.reach(1_000.0), 0.5);
        assert_eq!(set.reach(1_500.0), 1.0);
        assert_eq!(set.reach(9_000.0), 1.0);
    }
}
