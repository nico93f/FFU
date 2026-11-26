//! The audio-thread half: a sample-counting sequencer driving the tracks,
//! then the mix and its effects.

use std::sync::Arc;

use crate::controls::{
    Controls, LiveEvent, MAX_STEPS, NOTES_PER_STEP, Note, Published, STEPS_PER_BEAT,
};
use crate::drums::{Hat, Kick, Snare};
use crate::filter::{Noise, Svf, SvfCoefs, flush, glide, pan_gains};
use crate::fx::{Delay, Stutter};
use crate::params::{GlobalParam, Kind, MAX_TRACK_PARAMS, SynthParam, TRACK_TABLE, TRACKS, mix};
use crate::reverb::Reverb;
use crate::synth::{Ends, Synth};
use crate::tape::{Tape, TapeAmounts};

/// How quickly a parameter glides to a new value, so a knob never zippers.
const SMOOTHING_SECONDS: f32 = 0.01;
/// How long a ducked track takes to come back up after a kick, and how
/// quickly it goes down: at once would click.
const DUCK_SECONDS: f32 = 0.11;
const DUCK_ATTACK_SECONDS: f32 = 0.003;
/// Longest stretch the echo and the stutter can hold.
const BUFFER_SECONDS: f32 = 4.0;
/// The right echo repeats less than the left.
const ECHO_RIGHT_FEEDBACK: f32 = 2.0 / 3.0;
const ECHO_LEVEL: f32 = 0.8;
/// The stutter starts on a loop this many steps long.
const STUTTER_STEPS: f64 = 2.0;
/// At full swing every second sixteenth is this much of a step late, which
/// puts it on the last triplet of the pair.
const FULL_SWING: f64 = 1.0 / 3.0;

fn samples_per_step(sample_rate: f32, tempo: f32) -> f64 {
    f64::from(sample_rate) * 60.0 / f64::from(tempo) / STEPS_PER_BEAT as f64
}

/// How loud a drum hit of this velocity is, 0 to 1.
fn hit_gain(velocity: u8, vel_amp: f32) -> f32 {
    let touch = f32::from(velocity.clamp(1, 127)) / 127.0;
    1.0 - vel_amp + vel_amp * touch * touch
}

enum Sound {
    Kick(Kick),
    Snare(Snare),
    Hat(Hat),
    Synth(Box<Synth>),
}

/// One track: its sound, its parameters as last read, and its place in the mix.
struct Channel {
    sound: Sound,
    params: [f32; MAX_TRACK_PARAMS],
    // Gliding toward the parameters.
    level: f32,
    pan: [f32; 2],
    echo: f32,
    reverb: f32,
    /// Whether the LFO moves this track across the stereo field.
    pans_by_lfo: bool,
    pan_target: [f32; 2],
    /// The loudest it has been this block, for visuals.
    heard: f32,
    last_note: i8,
}

impl Channel {
    fn new(track: usize, sample_rate: f32, controls: &Controls, samples_per_step: f64) -> Self {
        let params = read_params(track, controls);
        let sound = match TRACK_TABLE[track].kind {
            Kind::Kick => Sound::Kick(Kick::new(sample_rate)),
            Kind::Snare => Sound::Snare(Snare::new(sample_rate)),
            Kind::Hat => Sound::Hat(Hat::new(sample_rate)),
            Kind::Synth => {
                let seed = 0x6C8E_9CF5 ^ (track as u32 + 1).wrapping_mul(0x9E37_79B9);
                Sound::Synth(Box::new(Synth::new(
                    sample_rate,
                    &params,
                    samples_per_step,
                    seed,
                )))
            }
        };
        let mut channel = Self {
            sound,
            params,
            level: params[mix::LEVEL],
            pan: pan_gains(params[mix::PAN]),
            echo: params[mix::ECHO],
            reverb: params[mix::REVERB],
            pans_by_lfo: false,
            pan_target: pan_gains(params[mix::PAN]),
            heard: 0.0,
            last_note: -1,
        };
        channel.configure(samples_per_step);
        channel
    }

    /// Hands the parameters to the sound. Once per block.
    fn configure(&mut self, samples_per_step: f64) {
        let params = &self.params;
        self.pan_target = pan_gains(params[mix::PAN]);
        self.pans_by_lfo = false;
        match &mut self.sound {
            Sound::Kick(kick) => kick.configure(params),
            Sound::Snare(snare) => snare.configure(params),
            Sound::Hat(hat) => hat.configure(params),
            Sound::Synth(synth) => {
                synth.configure(params, samples_per_step);
                self.pans_by_lfo = params[SynthParam::LfoPan.index()] > 0.0;
            }
        }
    }

    fn voices(&self) -> u8 {
        match &self.sound {
            Sound::Kick(kick) => u8::from(kick.is_active()),
            Sound::Snare(snare) => u8::from(snare.is_active()),
            Sound::Hat(hat) => u8::from(hat.is_active()),
            Sound::Synth(synth) => synth.voices(),
        }
    }
}

fn read_params(track: usize, controls: &Controls) -> [f32; MAX_TRACK_PARAMS] {
    std::array::from_fn(|param| controls.track_param(track, param).unwrap_or(0.0))
}

pub struct Engine {
    controls: Arc<Controls>,
    sample_rate: f32,
    channels: [Channel; TRACKS],
    echo: [Delay; 2],
    reverb: Reverb,
    tape: Tape,
    stutter: Stutter,
    filter: [Svf; 2],
    filter_coefs: SvfCoefs,
    /// The cutoff and resonance `filter_coefs` was worked out for.
    filter_set: (f32, f32),
    /// 1 right after a kick, falling back to 0.
    duck_peak: f32,
    duck_decay: f32,
    /// The same with the corner of its start rounded off: what is applied.
    duck: f32,
    duck_attack: f32,

    /// Global parameters as currently applied, gliding toward what
    /// `controls` holds.
    smoothed: [f32; GlobalParam::COUNT],
    smoothing: f32,

    starts_seen: u32,
    was_playing: bool,
    /// Samples since the transport started.
    position: u64,
    /// Where the next step would begin without swing, in samples since the
    /// transport started. Fractional: a step is rarely a whole number of
    /// samples long. It is worked out as `anchor + anchor_steps * step
    /// length` rather than added up step by step, so the rounding error of
    /// one step never piles up over a song.
    next_origin: f64,
    /// Where the tempo last changed (or the transport started), on the same
    /// clock, and the steps started since.
    anchor: f64,
    anchor_steps: u64,
    anchor_tempo: f32,
    /// Where it does begin: the same, plus its swing.
    next_step_at: f64,
    /// The next step's place in the pattern.
    next_step: usize,
    /// Steps started since the transport started.
    steps_played: u64,
    current_step: Option<usize>,
    samples_per_step: f64,
    swing: f64,
    length: usize,
    /// Decides whether a note with a chance below 100 plays.
    dice: Noise,
}

impl Engine {
    pub fn new(sample_rate: f32, controls: Arc<Controls>) -> Self {
        let smoothed = std::array::from_fn(|param| controls.global(GlobalParam::ALL[param]));
        let buffer = (BUFFER_SECONDS * sample_rate) as usize;
        let per_step = samples_per_step(sample_rate, controls.tempo());
        let channels =
            std::array::from_fn(|track| Channel::new(track, sample_rate, &controls, per_step));
        let starts_seen = controls.starts();
        Self {
            controls,
            sample_rate,
            channels,
            echo: [Delay::new(buffer), Delay::new(buffer)],
            reverb: Reverb::new(sample_rate),
            tape: Tape::new(sample_rate),
            stutter: Stutter::new(sample_rate, buffer),
            filter: [Svf::default(); 2],
            filter_coefs: SvfCoefs::default(),
            filter_set: (0.0, 0.0),
            duck_peak: 0.0,
            duck_decay: (-1.0 / (DUCK_SECONDS * sample_rate)).exp(),
            duck: 0.0,
            duck_attack: 1.0 - (-1.0 / (DUCK_ATTACK_SECONDS * sample_rate)).exp(),
            smoothed,
            smoothing: 1.0 - (-1.0 / (SMOOTHING_SECONDS * sample_rate)).exp(),
            starts_seen,
            was_playing: false,
            position: 0,
            next_origin: 0.0,
            anchor: 0.0,
            anchor_steps: 0,
            anchor_tempo: 0.0,
            next_step_at: 0.0,
            next_step: 0,
            steps_played: 0,
            current_step: None,
            samples_per_step: per_step,
            swing: 0.0,
            length: MAX_STEPS,
            dice: Noise::new(1),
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
        let starts = self.controls.starts();
        let restarted = starts != self.starts_seen;
        self.starts_seen = starts;
        if self.was_playing && (!playing || restarted) {
            self.release_pattern();
        }
        if playing && (restarted || !self.was_playing) {
            self.position = 0;
            self.next_origin = 0.0;
            self.anchor = 0.0;
            self.anchor_steps = 0;
            self.next_step_at = 0.0;
            self.next_step = 0;
            self.steps_played = 0;
            // The same seed gives the same song every time it is started.
            // Scrambled so that nearby seeds differ, and never zero.
            self.dice = Noise::new(self.controls.seed().wrapping_mul(0x9E37_79B9) | 1);
        }
        if !playing {
            self.current_step = None;
        }
        self.was_playing = playing;

        let targets: [f32; GlobalParam::COUNT] =
            std::array::from_fn(|param| self.controls.global(GlobalParam::ALL[param]));
        let target = |param: GlobalParam| targets[param.index()];
        let tempo = target(GlobalParam::Tempo);
        if tempo != self.anchor_tempo {
            // A new tempo counts from the step that is about to start.
            self.anchor_tempo = tempo;
            self.anchor = self.next_origin;
            self.anchor_steps = 0;
        }
        self.samples_per_step = samples_per_step(self.sample_rate, tempo);
        self.swing = f64::from(target(GlobalParam::Swing));
        self.length = (target(GlobalParam::Length) as usize).clamp(1, MAX_STEPS);
        let echo_left = f64::from(target(GlobalParam::EchoTime)) * self.samples_per_step;
        let echo_samples = [echo_left as usize, (echo_left * 2.0) as usize];
        let stutter_samples = (STUTTER_STEPS * self.samples_per_step) as usize;
        let hold = target(GlobalParam::Fx) >= 0.5;
        self.reverb.configure(
            target(GlobalParam::ReverbTime),
            target(GlobalParam::ReverbDamp),
        );

        for (track, channel) in self.channels.iter_mut().enumerate() {
            channel.params = read_params(track, &self.controls);
            channel.configure(self.samples_per_step);
            channel.heard = 0.0;
        }
        while let Some(event) = self.controls.pop_live() {
            self.play_live(event);
        }

        let mut peak = 0.0_f32;
        for frame in out.iter_mut() {
            if playing {
                if self.position as f64 >= self.next_step_at {
                    self.start_step();
                }
                self.position += 1;
            }
            for (value, target) in self.smoothed.iter_mut().zip(targets) {
                glide(value, target, self.smoothing);
            }

            let mut mix = [0.0_f32; 2];
            let mut echo_send = 0.0;
            let mut reverb_send = 0.0;
            for channel in &mut self.channels {
                // Drums are mono. A synth is already in stereo: its voices
                // can sit apart and its chorus differs from side to side.
                let (sample, level) = match &mut channel.sound {
                    Sound::Kick(kick) => ([kick.tick(); 2], kick.level()),
                    Sound::Snare(snare) => ([snare.tick(); 2], snare.level()),
                    Sound::Hat(hat) => ([hat.tick(); 2], hat.level()),
                    Sound::Synth(synth) => {
                        let sample = synth.tick();
                        if channel.pans_by_lfo {
                            channel.pan_target =
                                pan_gains(channel.params[mix::PAN] + synth.pan_offset());
                        }
                        (sample, synth.level())
                    }
                };
                let params = &channel.params;
                glide(&mut channel.level, params[mix::LEVEL], self.smoothing);
                glide(&mut channel.pan[0], channel.pan_target[0], self.smoothing);
                glide(&mut channel.pan[1], channel.pan_target[1], self.smoothing);
                glide(&mut channel.echo, params[mix::ECHO], self.smoothing);
                glide(&mut channel.reverb, params[mix::REVERB], self.smoothing);
                channel.heard = channel.heard.max(level * channel.level);

                // The kick pushes other tracks down for a moment, which is
                // what makes a mix feel like it is breathing with the beat.
                let duck = 1.0 - params[mix::DUCK] * self.duck;
                let sample = [
                    sample[0] * channel.level * duck,
                    sample[1] * channel.level * duck,
                ];
                mix[0] += sample[0] * channel.pan[0];
                mix[1] += sample[1] * channel.pan[1];
                // The echo and the reverb take the middle of the track.
                let middle = (sample[0] + sample[1]) * 0.5;
                echo_send += middle * channel.echo;
                reverb_send += middle * channel.reverb;
            }
            self.duck_peak = flush(self.duck_peak * self.duck_decay);
            glide(&mut self.duck, self.duck_peak, self.duck_attack);

            let room = self.reverb.tick(reverb_send);
            let feedback = self.global(GlobalParam::EchoFeedback);
            let feedbacks = [feedback, feedback * ECHO_RIGHT_FEEDBACK];
            for side in 0..2 {
                let echo = self.echo[side].tick(echo_send, echo_samples[side], feedbacks[side]);
                mix[side] += echo * ECHO_LEVEL + room[side] * self.global(GlobalParam::ReverbLevel);
            }

            let amounts = TapeAmounts {
                wow: self.global(GlobalParam::TapeWow),
                flutter: self.global(GlobalParam::TapeFlutter),
                drive: self.global(GlobalParam::TapeDrive),
                hiss: self.global(GlobalParam::TapeHiss),
                crackle: self.global(GlobalParam::TapeCrackle),
            };
            let mix = self.tape.tick(mix, &amounts);
            let mix = self.stutter.tick(mix, hold, stutter_samples);

            let set = (
                self.global(GlobalParam::Cutoff),
                self.global(GlobalParam::Resonance),
            );
            if set != self.filter_set {
                self.filter_set = set;
                self.filter_coefs = SvfCoefs::new(set.0, set.1, self.sample_rate);
            }
            let volume = self.global(GlobalParam::Volume);
            for side in 0..2 {
                let filtered = self.filter[side].tick(mix[side], &self.filter_coefs).low;
                // A soft ceiling: a loud patch saturates instead of clipping
                // harshly. It stands in for a proper limiter.
                frame[side] = (filtered * volume).tanh();
                peak = peak.max(frame[side].abs());
            }
        }

        self.controls.publish(&Published {
            step: self.current_step,
            beat_phase: self.beat_phase(),
            levels: std::array::from_fn(|track| self.channels[track].heard),
            notes: std::array::from_fn(|track| self.channels[track].last_note),
            voices: std::array::from_fn(|track| self.channels[track].voices()),
            cutoff: self.global(GlobalParam::Cutoff),
            fx: self.stutter.amount(),
            peak,
            frames: out.len() as u64,
        });
    }

    fn global(&self, param: GlobalParam) -> f32 {
        self.smoothed[param.index()]
    }

    /// How late a step of the pattern starts, in steps.
    fn swing_delay(&self, step: usize) -> f64 {
        if step % 2 == 1 {
            self.swing * FULL_SWING
        } else {
            0.0
        }
    }

    fn start_step(&mut self) {
        let step = self.next_step;
        let count = self.steps_played;
        // Notes ending here let go before new ones start, so a note can
        // follow another of the same pitch.
        let position = count as f64 + self.swing_delay(step);
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.release_due(count);
                synth.sync_lfo(position);
            }
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            let notes = self.controls.step_notes(track, step);
            let drum = !info.kind.is_synth();
            let take = if drum { 1 } else { NOTES_PER_STEP };
            for note in notes.into_iter().flatten().take(take) {
                // Only notes that leave it to chance throw the dice.
                if note.chance >= 100 || self.dice.unipolar() * 100.0 < f32::from(note.chance) {
                    self.play(track, note, Ends::AtStep(count + u64::from(note.length)));
                }
            }
        }

        self.current_step = Some(step);
        self.steps_played = count + 1;
        self.next_step = if step + 1 >= self.length { 0 } else { step + 1 };
        self.anchor_steps += 1;
        let steps = self.anchor_steps as f64;
        self.next_origin = self.anchor + steps * self.samples_per_step;
        self.next_step_at =
            self.anchor + (steps + self.swing_delay(self.next_step)) * self.samples_per_step;
    }

    fn play(&mut self, track: usize, note: Note, ends: Ends) {
        let channel = &mut self.channels[track];
        let gain = hit_gain(note.velocity, channel.params[mix::VEL_AMP]);
        match &mut channel.sound {
            Sound::Kick(kick) => {
                kick.trigger(gain);
                self.duck_peak = self.duck_peak.max(gain);
            }
            Sound::Snare(snare) => snare.trigger(gain),
            Sound::Hat(hat) => hat.trigger(gain),
            Sound::Synth(synth) => synth.note_on(note.pitch, note.velocity, ends),
        }
        channel.last_note = note.pitch.min(127) as i8;
    }

    fn play_live(&mut self, event: LiveEvent) {
        match event {
            LiveEvent::NoteOn {
                track,
                pitch,
                velocity,
            } if track < TRACKS => {
                self.play(track, Note::new(pitch, velocity, 1), Ends::OnNoteOff);
            }
            LiveEvent::NoteOff { track, pitch } if track < TRACKS => {
                if let Sound::Synth(synth) = &mut self.channels[track].sound {
                    synth.note_off(pitch);
                }
            }
            LiveEvent::Timed {
                track,
                pitch,
                velocity,
                steps,
            } if track < TRACKS => {
                let ends = match &self.channels[track].sound {
                    Sound::Synth(synth) => synth.after_steps(steps, self.samples_per_step),
                    _ => Ends::OnNoteOff,
                };
                self.play(track, Note::new(pitch, velocity, 1), ends);
            }
            LiveEvent::AllOff => {
                for channel in &mut self.channels {
                    if let Sound::Synth(synth) = &mut channel.sound {
                        synth.release_all();
                    }
                }
            }
            _ => {}
        }
    }

    fn release_pattern(&mut self) {
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.release_pattern();
            }
        }
    }

    /// Where the song is inside the current beat. It follows the even,
    /// unswung clock, so it runs smoothly however the steps are swung.
    fn beat_phase(&self) -> f32 {
        if self.current_step.is_none() {
            return 0.0;
        }
        let to_next = (self.next_origin - self.position as f64) / self.samples_per_step;
        let steps = self.next_step as f64 - to_next;
        let beats = (steps / STEPS_PER_BEAT as f64).rem_euclid(1.0);
        // Rounding to f32 could land exactly on 1.
        (beats as f32).min(1.0 - f32::EPSILON)
    }
}
