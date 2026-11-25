//! The audio-thread half: a sample-counting sequencer driving the voices,
//! then the mix and its effects.

use std::sync::Arc;

use crate::controls::{Controls, Param, Published, REST, STEPS, STEPS_PER_BEAT, Track};
use crate::filter::Svf;
use crate::fx::{Delay, Stutter};
use crate::voices::{Hat, Kick, MonoSynth, Shape, Snare};

/// How quickly a parameter glides to a new value, so a knob never zippers.
const SMOOTHING_SECONDS: f32 = 0.01;
/// How long the bass and lead take to come back up after a kick.
const DUCK_SECONDS: f32 = 0.11;
/// Longest stretch the echo and the stutter can hold.
const BUFFER_SECONDS: f32 = 2.0;
/// Echo times in steps, left and right, and how much each repeats.
const ECHO_STEPS: [f64; 2] = [3.0, 6.0];
const ECHO_FEEDBACK: [f32; 2] = [0.45, 0.3];
const ECHO_LEVEL: f32 = 0.8;
/// The stutter starts on a loop this many steps long.
const STUTTER_STEPS: f64 = 2.0;
/// Headroom before the soft ceiling, so a full mix only brushes it.
const MASTER_GAIN: f32 = 0.85;

pub struct Engine {
    controls: Arc<Controls>,
    sample_rate: f32,
    kick: Kick,
    snare: Snare,
    hat: Hat,
    bass: MonoSynth,
    lead: MonoSynth,
    echo: [Delay; 2],
    stutter: Stutter,
    filter: [Svf; 2],
    /// 1 right after a kick, falling back to 0.
    duck: f32,
    duck_decay: f32,
    /// The note each track last played, or [`REST`].
    notes: [i8; Track::COUNT],

    /// Parameters as currently applied, gliding toward what `controls` holds.
    smoothed: [f32; Param::ALL.len()],
    smoothing: f32,

    was_playing: bool,
    /// Samples since the transport started.
    position: u64,
    /// Where the next step begins, in samples since the transport started.
    /// Fractional: a step is rarely a whole number of samples long.
    next_step_at: f64,
    next_step: usize,
    current_step: Option<usize>,
    samples_per_step: f64,
}

impl Engine {
    pub fn new(sample_rate: f32, controls: Arc<Controls>) -> Self {
        let smoothed = Param::ALL.map(|param| controls.param(param));
        let buffer = (BUFFER_SECONDS * sample_rate) as usize;
        Self {
            controls,
            sample_rate,
            kick: Kick::new(sample_rate),
            snare: Snare::new(sample_rate),
            hat: Hat::new(sample_rate),
            bass: MonoSynth::new(sample_rate, Shape::BASS),
            lead: MonoSynth::new(sample_rate, Shape::LEAD),
            echo: [Delay::new(buffer), Delay::new(buffer)],
            stutter: Stutter::new(sample_rate, buffer),
            filter: [Svf::default(); 2],
            duck: 0.0,
            duck_decay: (-1.0 / (DUCK_SECONDS * sample_rate)).exp(),
            notes: [REST; Track::COUNT],
            smoothed,
            smoothing: 1.0 - (-1.0 / (SMOOTHING_SECONDS * sample_rate)).exp(),
            was_playing: false,
            position: 0,
            next_step_at: 0.0,
            next_step: 0,
            current_step: None,
            samples_per_step: 0.0,
        }
    }

    pub fn sample_rate(&self) -> f32 {
        self.sample_rate
    }

    /// Fills `out` with stereo frames. Safe to call from a real-time audio
    /// thread: no allocation, no locks, no system calls.
    ///
    /// Controls are sampled once per call, so a change made from another
    /// thread is heard from the next block on.
    pub fn render(&mut self, out: &mut [[f32; 2]]) {
        let playing = self.controls.is_playing();
        if playing && !self.was_playing {
            self.position = 0;
            self.next_step_at = 0.0;
            self.next_step = 0;
        }
        if !playing {
            self.current_step = None;
        }
        self.was_playing = playing;

        let tempo = f64::from(self.controls.tempo());
        self.samples_per_step = f64::from(self.sample_rate) * 60.0 / tempo / STEPS_PER_BEAT as f64;
        let targets = Param::ALL.map(|param| self.controls.param(param));
        let echo_samples = ECHO_STEPS.map(|steps| (steps * self.samples_per_step) as usize);
        let stutter_samples = (STUTTER_STEPS * self.samples_per_step) as usize;
        let hold = targets[Param::Fx as usize] >= 0.5;

        for track in Track::ALL {
            if let Some(note) = self.controls.take_trigger(track) {
                self.play(track, note);
            }
        }

        for frame in out.iter_mut() {
            if playing {
                if self.position as f64 >= self.next_step_at {
                    self.start_step();
                }
                self.position += 1;
            }
            for (value, target) in self.smoothed.iter_mut().zip(targets) {
                *value += (target - *value) * self.smoothing;
            }

            // The kick pushes the bass and lead down for a moment, which is
            // what makes a mix feel like it is breathing with the beat.
            let ducked = 1.0 - self.param(Param::Duck) * self.duck;
            self.duck *= self.duck_decay;

            let kick = self.kick.tick() * self.param(Param::KickLevel);
            let snare = self.snare.tick() * self.param(Param::SnareLevel);
            let hat = self.hat.tick() * self.param(Param::HatLevel);
            let bass = self.bass.tick() * self.param(Param::BassLevel) * ducked;
            let lead = self.lead.tick() * self.param(Param::LeadLevel) * ducked;

            let send = lead * self.param(Param::Delay);
            let dry = kick + snare + hat + bass + lead;
            let mut mix = [dry; 2];
            for side in 0..2 {
                let echo = self.echo[side].tick(send, echo_samples[side], ECHO_FEEDBACK[side]);
                mix[side] += echo * ECHO_LEVEL;
            }

            let mix = self.stutter.tick(mix, hold, stutter_samples);
            for side in 0..2 {
                let filtered = self.filter[side]
                    .tick(
                        mix[side],
                        self.param(Param::Cutoff),
                        self.param(Param::Resonance),
                        self.sample_rate,
                    )
                    .low;
                // A soft ceiling: a loud patch saturates instead of clipping
                // harshly. It stands in for a proper limiter.
                frame[side] = (filtered * MASTER_GAIN).tanh();
            }
        }

        self.controls.publish(&Published {
            step: self.current_step,
            beat_phase: self.beat_phase(),
            levels: [
                self.kick.level() * self.param(Param::KickLevel),
                self.snare.level() * self.param(Param::SnareLevel),
                self.hat.level() * self.param(Param::HatLevel),
                self.bass.level() * self.param(Param::BassLevel),
                self.lead.level() * self.param(Param::LeadLevel),
            ],
            notes: self.notes,
            cutoff: self.param(Param::Cutoff),
            fx: self.stutter.amount(),
            frames: out.len() as u64,
        });
    }

    fn param(&self, param: Param) -> f32 {
        self.smoothed[param as usize]
    }

    fn start_step(&mut self) {
        let step = self.next_step;
        for track in Track::ALL {
            if let Some(note) = self.controls.step(track, step) {
                self.play(track, note);
            }
        }
        self.current_step = Some(step);
        self.next_step = (step + 1) % STEPS;
        self.next_step_at += self.samples_per_step;
    }

    fn play(&mut self, track: Track, note: u8) {
        match track {
            Track::Kick => {
                self.kick.trigger();
                self.duck = 1.0;
            }
            Track::Snare => self.snare.trigger(),
            Track::Hat => self.hat.trigger(),
            Track::Bass => self.bass.trigger(note),
            Track::Lead => self.lead.trigger(note),
        }
        self.notes[track as usize] = note.min(127) as i8;
    }

    fn beat_phase(&self) -> f32 {
        let Some(step) = self.current_step else {
            return 0.0;
        };
        let remaining = (self.next_step_at - self.position as f64) / self.samples_per_step;
        let into_step = (1.0 - remaining).clamp(0.0, 1.0);
        let beats = ((step % STEPS_PER_BEAT) as f64 + into_step) / STEPS_PER_BEAT as f64;
        // Rounding to f32 could land exactly on 1.
        (beats as f32).min(1.0 - f32::EPSILON)
    }
}
