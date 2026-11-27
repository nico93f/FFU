//! The audio-thread half: a sample-counting sequencer driving the tracks,
//! then the mix and its effects.
//!
//! The sequencer keeps the song's place in steps, and a tempo map (an anchor
//! in samples plus the length of a step) that turns a place into a sample.
//! One step ahead of the music it reads what the pattern has for the coming
//! step and puts each note on its track's list with the exact place it is to
//! sound: the step, plus the swing, plus the track's own offset, plus the
//! note's nudge, and again for each of its repeats. The lists are emptied
//! sample by sample. Reading ahead is what lets a note be early.

use std::sync::Arc;

use crate::controls::{
    Controls, LiveEvent, MAX_STEPS, NOTES_PER_STEP, Published, STEPS_PER_BAR, STEPS_PER_BEAT,
};
use crate::deck::Deck;
use crate::drums::{Clap, Hat, Kick, Snare};
use crate::fill::{self, FillHit};
use crate::filter::{Noise, Svf, SvfCoefs, flush, glide, pan_gains};
use crate::fx::{Delay, Stutter};
use crate::params::{
    GlobalParam, Kind, MAX_TRACK_PARAMS, ROLL_RATE_STEPS, SynthParam, TRACK_TABLE, TRACKS, mix,
    track_index,
};
use crate::reverb::Reverb;
use crate::speed::{self, Speed};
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
/// How many things a track can have waiting to happen. A step of a synth
/// track is at most six notes and the step itself, and the last repeat of a
/// late note sounds a little over three steps after it was read, so this is
/// more than can pile up.
const WAITING: usize = 40;
/// How much of the time between two hits of a roll a synth holds its note.
const ROLL_GATE: f64 = 0.5;

fn samples_per_step(sample_rate: f32, tempo: f32) -> f64 {
    f64::from(sample_rate) * 60.0 / f64::from(tempo) / STEPS_PER_BEAT as f64
}

/// How loud a drum hit of this velocity is, 0 to 1.
fn hit_gain(velocity: u8, vel_amp: f32) -> f32 {
    let touch = f32::from(velocity.clamp(1, 127)) / 127.0;
    1.0 - vel_amp + vel_amp * touch * touch
}

/// What a track does when its turn comes.
#[derive(Clone, Copy)]
enum Action {
    /// The track's own clock reaches this step, counted from the transport's
    /// start: the notes that end here let go.
    StepStarts(u64),
    Hit {
        pitch: u8,
        velocity: u8,
        /// The step the note ends on, counted the same way.
        ends: u64,
        /// Semitones up or down from the track's own tuning (drums only).
        tune: i8,
    },
}

/// Something a track is going to do at an exact place in the song.
#[derive(Clone, Copy)]
struct Waiting {
    /// Where, in steps since the transport started.
    place: f64,
    /// How far apart its repeats are, in steps.
    spacing: f64,
    /// How many times it happens, and how many of those are done.
    times: u8,
    done: u8,
    action: Action,
}

impl Waiting {
    const NOTHING: Waiting = Waiting {
        place: 0.0,
        spacing: 0.0,
        times: 0,
        done: 0,
        action: Action::StepStarts(0),
    };

    fn once(place: f64, action: Action) -> Self {
        Waiting {
            place,
            spacing: 0.0,
            times: 1,
            done: 0,
            action,
        }
    }

    /// Where its next turn is.
    fn next(&self) -> f64 {
        self.place + f64::from(self.done) * self.spacing
    }
}

/// What one track has coming, in the order it was read from the pattern.
/// Things due on the same sample happen in that order.
struct Line {
    items: [Waiting; WAITING],
    len: usize,
}

impl Line {
    fn new() -> Self {
        Self {
            items: [Waiting::NOTHING; WAITING],
            len: 0,
        }
    }

    /// One more than fits is dropped. That cannot happen with what a
    /// pattern holds.
    fn push(&mut self, item: Waiting) {
        if self.len < WAITING {
            self.items[self.len] = item;
            self.len += 1;
        }
    }

    fn remove(&mut self, index: usize) {
        self.items.copy_within(index + 1..self.len, index);
        self.len -= 1;
    }

    fn earliest(&self) -> f64 {
        self.items[..self.len]
            .iter()
            .map(Waiting::next)
            .fold(f64::INFINITY, f64::min)
    }
}

/// A pad held with repeat on.
#[derive(Clone, Copy)]
struct Roll {
    on: bool,
    pitch: u8,
    velocity: u8,
    /// Steps between two hits, as it was when the roll was last lined up.
    spacing: f64,
    /// While the transport runs: which line of the song's grid is next.
    line: i64,
    /// While it is stopped: when the next hit is, on the engine's own clock.
    free_at: f64,
    /// It has yet to be lined up with the song.
    fresh: bool,
}

impl Roll {
    const OFF: Roll = Roll {
        on: false,
        pitch: 60,
        velocity: 100,
        spacing: 1.0,
        line: 0,
        free_at: 0.0,
        fresh: true,
    };
}

/// A step on its way to being the one that is reported as sounding.
#[derive(Clone, Copy)]
struct Report {
    /// Where it starts by the song's swing, in steps since the transport
    /// started.
    place: f64,
    count: u64,
    /// Its place in the pattern, and that of the step after it.
    step: usize,
    next_step: usize,
    fill: bool,
}

enum Sound {
    Kick(Kick),
    Snare(Snare),
    Clap(Clap),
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
    /// What `level` glides to: the track's level, or nothing while muted.
    level_target: f32,
    /// The loudest it has been this block, for visuals.
    heard: f32,
    last_note: i8,
}

impl Channel {
    fn new(track: usize, sample_rate: f32, controls: &Controls, samples_per_step: f64) -> Self {
        let params = read_params(track, controls);
        let info = &TRACK_TABLE[track];
        let sound = match info.kind {
            Kind::Kick | Kind::Tom => Sound::Kick(Kick::new(sample_rate, info.seed)),
            Kind::Snare | Kind::Perc => Sound::Snare(Snare::new(sample_rate, info.seed)),
            Kind::Clap => Sound::Clap(Clap::new(sample_rate, info.seed)),
            Kind::Hat | Kind::OpenHat | Kind::Cymbal => {
                Sound::Hat(Hat::new(sample_rate, info.seed))
            }
            Kind::Synth => Sound::Synth(Box::new(Synth::new(
                sample_rate,
                &params,
                samples_per_step,
                info.seed,
            ))),
        };
        let mut channel = Self {
            sound,
            params,
            level: 0.0,
            pan: pan_gains(params[mix::PAN]),
            echo: params[mix::ECHO],
            reverb: params[mix::REVERB],
            pans_by_lfo: false,
            pan_target: pan_gains(params[mix::PAN]),
            level_target: 0.0,
            heard: 0.0,
            last_note: -1,
        };
        channel.configure(samples_per_step);
        channel.level = channel.level_target;
        channel
    }

    /// Hands the parameters to the sound. Once per block.
    fn configure(&mut self, samples_per_step: f64) {
        let params = &self.params;
        self.pan_target = pan_gains(params[mix::PAN]);
        self.level_target = if self.muted() {
            0.0
        } else {
            params[mix::LEVEL]
        };
        self.pans_by_lfo = false;
        match &mut self.sound {
            Sound::Kick(kick) => kick.configure(params),
            Sound::Snare(snare) => snare.configure(params),
            Sound::Clap(clap) => clap.configure(params),
            Sound::Hat(hat) => hat.configure(params),
            Sound::Synth(synth) => {
                synth.configure(params, samples_per_step);
                self.pans_by_lfo = params[SynthParam::LfoPan.index()] > 0.0;
            }
        }
    }

    fn muted(&self) -> bool {
        self.params[mix::MUTE] >= 0.5
    }

    fn voices(&self) -> u8 {
        match &self.sound {
            Sound::Kick(kick) => u8::from(kick.is_active()),
            Sound::Snare(snare) => u8::from(snare.is_active()),
            Sound::Clap(clap) => u8::from(clap.is_active()),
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
    /// For each track, the track it cuts off when it plays.
    chokes: [Option<usize>; TRACKS],
    echo: [Delay; 2],
    reverb: Reverb,
    tape: Tape,
    stutter: Stutter,
    filter: [Svf; 2],
    filter_coefs: SvfCoefs,
    /// The cutoff and resonance `filter_coefs` was worked out for.
    filter_set: (f32, f32),
    /// The whole-song effects held from the laptop, and how fast the whole
    /// song runs (see `deck.rs` and `speed.rs`).
    deck: Deck,
    speed: Speed,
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

    /// Samples rendered since the engine was made.
    clock: u64,
    starts_seen: u32,
    was_playing: bool,
    /// Samples since the transport started.
    position: u64,
    /// The tempo map: step `anchor_count` (counted from the transport's
    /// start) begins at sample `anchor`, and every step from there on is
    /// `samples_per_step` long. Fractional: a step is rarely a whole number
    /// of samples. A place is turned into a sample from the anchor rather
    /// than added up step by step, so the rounding error of one step never
    /// piles up over a song. The anchor moves when the tempo changes.
    anchor: f64,
    anchor_count: u64,
    anchor_tempo: f32,
    samples_per_step: f64,
    /// The next step to read from the pattern, counted from the transport's
    /// start, and its place in the pattern. It is read when the step before
    /// it begins (by the even clock, without swing), at `read_at`.
    read_count: u64,
    read_step: usize,
    read_at: f64,
    /// Steps that have been read and are yet to start sounding.
    reports: [Option<Report>; 2],
    /// What each track has coming.
    lines: [Line; TRACKS],
    rolls: [Roll; TRACKS],
    /// The sample at which something above is next due, on the transport's
    /// clock, so that most samples cost one comparison.
    due: f64,
    /// The same for rolls held while the transport is stopped, on the
    /// engine's own clock.
    free_due: f64,
    /// The step that is sounding, and the one after it.
    current: Option<Report>,
    swing: f64,
    length: usize,
    fill_held: bool,
    fill_length: usize,
    /// Whether the last step read was played as a fill.
    was_filling: bool,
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
            chokes: TRACK_TABLE.map(|track| track.chokes.and_then(track_index)),
            echo: [Delay::new(buffer), Delay::new(buffer)],
            reverb: Reverb::new(sample_rate),
            tape: Tape::new(sample_rate),
            stutter: Stutter::new(sample_rate, buffer),
            filter: [Svf::default(); 2],
            filter_coefs: SvfCoefs::default(),
            filter_set: (0.0, 0.0),
            deck: Deck::new(sample_rate),
            speed: Speed::new(sample_rate),
            duck_peak: 0.0,
            duck_decay: (-1.0 / (DUCK_SECONDS * sample_rate)).exp(),
            duck: 0.0,
            duck_attack: 1.0 - (-1.0 / (DUCK_ATTACK_SECONDS * sample_rate)).exp(),
            smoothed,
            smoothing: 1.0 - (-1.0 / (SMOOTHING_SECONDS * sample_rate)).exp(),
            clock: 0,
            starts_seen,
            was_playing: false,
            position: 0,
            anchor: 0.0,
            anchor_count: 0,
            anchor_tempo: 0.0,
            samples_per_step: per_step,
            read_count: 0,
            read_step: 0,
            read_at: 0.0,
            reports: [None; 2],
            lines: std::array::from_fn(|_| Line::new()),
            rolls: [Roll::OFF; TRACKS],
            due: f64::INFINITY,
            free_due: f64::INFINITY,
            current: None,
            swing: 0.0,
            length: MAX_STEPS,
            fill_held: false,
            fill_length: 1,
            was_filling: false,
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
        // Slowed down or stopped, the engine makes fewer frames than are
        // asked for and they are spread out over the output.
        let slow = self.controls.global(GlobalParam::Slow);
        let stop = self.controls.global(GlobalParam::Stop);
        if self.speed.configure(slow, stop, self.controls.tempo()) {
            self.render_block(out, out.len());
            self.speed.remember(out);
        } else {
            for chunk in out.chunks_mut(speed::CHUNK) {
                let made = self.speed.plan(chunk.len());
                let mut frames = std::mem::take(&mut self.speed.frames);
                self.render_block(&mut frames[..made], chunk.len());
                self.speed.frames = frames;
                self.speed.play(chunk);
            }
        }
        let report = self.deck.report(self.speed.report());
        self.controls.report_deck(&report);
    }

    /// Renders `out` at the song's own speed. `heard` is how many frames of
    /// output they make, which is what is reported as rendered.
    fn render_block(&mut self, out: &mut [[f32; 2]], heard: usize) {
        let playing = self.controls.is_playing();
        let starts = self.controls.starts();
        let restarted = starts != self.starts_seen;
        self.starts_seen = starts;
        if self.was_playing && (!playing || restarted) {
            self.release_pattern();
        }
        if playing && (restarted || !self.was_playing) {
            self.position = 0;
            self.anchor = 0.0;
            self.anchor_count = 0;
            self.read_count = 0;
            self.read_step = 0;
            self.read_at = 0.0;
            // The same seed gives the same song every time it is started.
            // Scrambled so that nearby seeds differ, and never zero.
            self.dice = Noise::new(self.controls.seed().wrapping_mul(0x9E37_79B9) | 1);
        }
        if !playing {
            self.current = None;
        }
        if playing != self.was_playing || restarted {
            // A held roll finds its place again on the new clock.
            for roll in &mut self.rolls {
                roll.fresh = true;
            }
        }
        self.was_playing = playing;

        let targets: [f32; GlobalParam::COUNT] =
            std::array::from_fn(|param| self.controls.global(GlobalParam::ALL[param]));
        let target = |param: GlobalParam| targets[param.index()];
        let tempo = target(GlobalParam::Tempo);
        if tempo != self.anchor_tempo {
            // A new tempo counts from the step that is about to be read:
            // what is already waiting keeps its place in the song, and is
            // found on the new map.
            self.anchor_tempo = tempo;
            self.anchor = self.read_at;
            self.anchor_count = self.read_count.saturating_sub(1);
        }
        self.samples_per_step = samples_per_step(self.sample_rate, tempo);
        self.swing = f64::from(target(GlobalParam::Swing));
        self.length = (target(GlobalParam::Length) as usize).clamp(1, MAX_STEPS);
        self.fill_held = target(GlobalParam::Fill) >= 0.5;
        self.fill_length = (target(GlobalParam::FillLength) as usize).clamp(1, STEPS_PER_BAR);
        let roll_rate = (target(GlobalParam::RollRate) as usize).min(ROLL_RATE_STEPS.len() - 1);
        let roll_spacing = ROLL_RATE_STEPS[roll_rate];
        let echo_left = f64::from(target(GlobalParam::EchoTime)) * self.samples_per_step;
        let echo_samples = [echo_left as usize, (echo_left * 2.0) as usize];
        let stutter_samples = (STUTTER_STEPS * self.samples_per_step) as usize;
        let hold = target(GlobalParam::Fx) >= 0.5;
        self.reverb.configure(
            target(GlobalParam::ReverbTime),
            target(GlobalParam::ReverbDamp),
        );
        self.deck.configure(&targets, self.samples_per_step);

        for (track, channel) in self.channels.iter_mut().enumerate() {
            channel.params = read_params(track, &self.controls);
            channel.configure(self.samples_per_step);
            channel.heard = 0.0;
        }
        while let Some(event) = self.controls.pop_live() {
            self.play_live(event);
        }
        self.aim_rolls(playing, roll_spacing);
        let rolling = self.rolls.iter().any(|roll| roll.on);
        self.find_due(playing);

        let mut peak = 0.0_f32;
        for frame in out.iter_mut() {
            if playing {
                if self.position as f64 >= self.due {
                    self.run_due();
                }
                self.position += 1;
            } else if rolling && self.clock as f64 >= self.free_due {
                self.run_free_rolls();
            }
            self.clock += 1;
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
                    Sound::Clap(clap) => ([clap.tick(); 2], clap.level()),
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
                glide(&mut channel.level, channel.level_target, self.smoothing);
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
            let mix = self.deck.tick(mix, self.place(playing));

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
            step: self.current.map(|report| report.step),
            beat_phase: self.beat_phase(),
            levels: std::array::from_fn(|track| self.channels[track].heard),
            notes: std::array::from_fn(|track| self.channels[track].last_note),
            voices: std::array::from_fn(|track| self.channels[track].voices()),
            cutoff: self.global(GlobalParam::Cutoff),
            fx: self.stutter.amount(),
            fill: self.current.is_some_and(|report| report.fill),
            peak,
            frames: heard as u64,
        });
    }

    fn global(&self, param: GlobalParam) -> f32 {
        self.smoothed[param.index()]
    }

    /// Where the song is, in steps: since the transport started while it
    /// runs, on the engine's own clock while it is stopped. What the
    /// whole-song effects keep time by.
    fn place(&self, playing: bool) -> f64 {
        if playing {
            self.anchor_count as f64 + (self.position as f64 - self.anchor) / self.samples_per_step
        } else {
            self.clock as f64 / self.samples_per_step
        }
    }

    /// The sample a place in the song falls on, on the transport's clock.
    /// Something is due on the first sample at or after that.
    fn sample_of(&self, place: f64) -> f64 {
        self.anchor + (place - self.anchor_count as f64) * self.samples_per_step
    }

    /// Works out when anything is next due.
    fn find_due(&mut self, playing: bool) {
        let mut free = f64::INFINITY;
        let mut place = f64::INFINITY;
        for roll in self.rolls.iter().filter(|roll| roll.on) {
            free = free.min(roll.free_at);
            place = place.min(roll.line as f64 * roll.spacing);
        }
        self.free_due = free;
        if !playing {
            self.due = f64::INFINITY;
            return;
        }
        if let Some(report) = &self.reports[0] {
            place = place.min(report.place);
        }
        for line in &self.lines {
            place = place.min(line.earliest());
        }
        self.due = self.read_at.min(self.sample_of(place));
    }

    /// Does everything that is due on this sample: reads the pattern a step
    /// ahead, moves the step that is reported, and plays what the tracks
    /// have waiting.
    fn run_due(&mut self) {
        let now = self.position as f64;
        while now >= self.read_at {
            self.read_step();
        }
        while let Some(report) = self.reports[0] {
            if now < self.sample_of(report.place) {
                break;
            }
            self.reports = [self.reports[1], None];
            self.start_step(report);
        }
        for track in 0..TRACKS {
            let mut index = 0;
            while index < self.lines[track].len {
                let item = self.lines[track].items[index];
                if now < self.sample_of(item.next()) {
                    index += 1;
                    continue;
                }
                // Finished ones leave the line; one with repeats to go
                // stays where it is and is looked at again.
                if item.done + 1 >= item.times {
                    self.lines[track].remove(index);
                } else {
                    self.lines[track].items[index].done += 1;
                }
                self.act(track, item.action);
            }
            let roll = self.rolls[track];
            if roll.on && now >= self.sample_of(roll.line as f64 * roll.spacing) {
                self.rolls[track].line += 1;
                self.play_roll(track);
            }
        }
        self.find_due(true);
    }

    /// The same for rolls held while the transport is stopped.
    fn run_free_rolls(&mut self) {
        let now = self.clock as f64;
        for track in 0..TRACKS {
            let roll = self.rolls[track];
            if roll.on && now >= roll.free_at {
                self.rolls[track].free_at = roll.free_at + roll.spacing * self.samples_per_step;
                self.play_roll(track);
            }
        }
        self.find_due(false);
    }

    /// How late a step of the pattern starts by the song's swing, in steps.
    fn swing_delay(&self, step: usize) -> f64 {
        if step % 2 == 1 {
            self.swing * FULL_SWING
        } else {
            0.0
        }
    }

    /// How late a step starts on one track, in steps: the song's swing and
    /// the track's own (together never less than none or more than full),
    /// plus the track's offset, which may make it early.
    fn track_delay(&self, track: usize, step: usize) -> f64 {
        let params = &self.channels[track].params;
        let swing = if step % 2 == 1 {
            (self.swing + f64::from(params[mix::SWING])).clamp(0.0, 1.0) * FULL_SWING
        } else {
            0.0
        };
        swing + f64::from(params[mix::OFFSET])
    }

    /// Reads the next step from the pattern and lines up what it holds, a
    /// whole step before it is due: a note may be up to that early.
    fn read_step(&mut self) {
        let count = self.read_count;
        let step = self.read_step;
        let next_step = if step + 1 >= self.length { 0 } else { step + 1 };
        let place = count as f64;

        // A fill takes over the last steps before the bar line (or before
        // the pattern starts again, if that comes first).
        let bar_left = STEPS_PER_BAR - step % STEPS_PER_BAR;
        let to_downbeat = bar_left.min(self.length.saturating_sub(step).max(1));
        let filling = self.fill_held && to_downbeat <= self.fill_length;
        let landing = self.was_filling && step.is_multiple_of(STEPS_PER_BAR);
        self.was_filling = filling;

        let report = Report {
            place: place + self.swing_delay(step),
            count,
            step,
            next_step,
            fill: filling,
        };
        match &mut self.reports {
            [first @ None, _] => *first = Some(report),
            [_, second] => *second = Some(report),
        }

        for (track, info) in TRACK_TABLE.iter().enumerate() {
            let starts = place + self.track_delay(track, step);
            let drum = !info.kind.is_synth();
            if !drum {
                // Notes ending here let go before new ones start, so a note
                // can follow another of the same pitch.
                self.lines[track].push(Waiting::once(starts, Action::StepStarts(count)));
            }
            let notes = self.controls.step_notes(track, step);
            let take = if drum { 1 } else { NOTES_PER_STEP };
            let replaced = filling && fill::replaces(track);
            let mut written = false;
            for note in notes.into_iter().flatten().take(take) {
                written = true;
                // Only notes that leave it to chance throw the dice, and
                // they throw them whether or not a fill has taken their
                // place, so holding a fill does not change the rest of the
                // take.
                let plays =
                    note.chance >= 100 || self.dice.unipolar() * 100.0 < f32::from(note.chance);
                if plays && !replaced {
                    self.lines[track].push(Waiting {
                        place: starts + f64::from(note.nudge) / 100.0,
                        spacing: 1.0 / f64::from(note.repeat.max(1)),
                        times: note.repeat.max(1),
                        done: 0,
                        action: Action::Hit {
                            pitch: note.pitch,
                            velocity: note.velocity,
                            ends: count + u64::from(note.length),
                            tune: 0,
                        },
                    });
                }
            }
            if landing
                && !written
                && let Some(velocity) = fill::landing(track)
            {
                self.push_fill(track, starts, count, FillHit::plain(track, velocity));
            }
        }
        if filling {
            // The fill is told which bar line it leads to, so that every
            // step of one fill agrees on its shape.
            let seed = self.controls.seed();
            let downbeat = count + to_downbeat as u64;
            for hit in fill::step(seed, downbeat, to_downbeat)
                .into_iter()
                .flatten()
            {
                let starts = place + self.track_delay(hit.track, step);
                self.push_fill(hit.track, starts, count, hit);
            }
        }

        self.read_count = count + 1;
        self.read_step = next_step;
        // The step after this one is read when this one begins.
        let steps = (count - self.anchor_count) as f64;
        self.read_at = self.anchor + steps * self.samples_per_step;
    }

    fn push_fill(&mut self, track: usize, starts: f64, count: u64, hit: FillHit) {
        let times = hit.repeat.max(1);
        self.lines[track].push(Waiting {
            place: starts,
            spacing: 1.0 / f64::from(times),
            times,
            done: 0,
            action: Action::Hit {
                pitch: 60,
                velocity: hit.velocity,
                ends: count + 1,
                tune: hit.tune,
            },
        });
    }

    /// A step starts sounding, by the song's swing: it becomes the step that
    /// is reported, and the synths' tempo-locked LFOs are lined up with it.
    fn start_step(&mut self, report: Report) {
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.sync_lfo(report.place);
            }
        }
        self.current = Some(report);
    }

    fn act(&mut self, track: usize, action: Action) {
        match action {
            Action::StepStarts(count) => {
                if let Sound::Synth(synth) = &mut self.channels[track].sound {
                    synth.release_due(count);
                }
            }
            Action::Hit {
                pitch,
                velocity,
                ends,
                tune,
            } => self.play(track, pitch, velocity, Ends::AtStep(ends), f32::from(tune)),
        }
    }

    /// `tune` moves a drum hit up or down by that many semitones (only the
    /// kick and the tom can follow).
    fn play(&mut self, track: usize, pitch: u8, velocity: u8, ends: Ends, tune: f32) {
        let channel = &mut self.channels[track];
        let gain = hit_gain(velocity, channel.params[mix::VEL_AMP]);
        match &mut channel.sound {
            Sound::Kick(kick) => kick.trigger(gain, tune),
            Sound::Snare(snare) => snare.trigger(gain),
            Sound::Clap(clap) => clap.trigger(gain),
            Sound::Hat(hat) => hat.trigger(gain),
            Sound::Synth(synth) => synth.note_on(pitch, velocity, ends),
        }
        channel.last_note = pitch.min(127) as i8;
        // A track that is muted is not heard, and neither is what it does
        // to the others.
        if channel.muted() {
            return;
        }
        if TRACK_TABLE[track].ducks {
            self.duck_peak = self.duck_peak.max(gain);
        }
        if let Some(choked) = self.chokes[track]
            && let Sound::Hat(hat) = &mut self.channels[choked].sound
        {
            hat.choke();
        }
    }

    fn play_live(&mut self, event: LiveEvent) {
        match event {
            LiveEvent::NoteOn {
                track,
                pitch,
                velocity,
            } if track < TRACKS => {
                self.play(track, pitch, velocity, Ends::OnNoteOff, 0.0);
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
                self.play(track, pitch, velocity, ends, 0.0);
            }
            LiveEvent::RollOn {
                track,
                pitch,
                velocity,
            } if track < TRACKS => {
                let roll = &mut self.rolls[track];
                // A roll that is already going keeps its place in time.
                roll.fresh = roll.fresh || !roll.on;
                roll.on = true;
                roll.pitch = pitch;
                roll.velocity = velocity;
            }
            LiveEvent::RollOff { track } if track < TRACKS => {
                self.rolls[track].on = false;
            }
            LiveEvent::AllOff => {
                for channel in &mut self.channels {
                    if let Sound::Synth(synth) = &mut channel.sound {
                        synth.release_all();
                    }
                }
                for roll in &mut self.rolls {
                    roll.on = false;
                }
            }
            _ => {}
        }
    }

    /// Lines up rolls that have just begun, or whose rate has been turned,
    /// with the song. While the transport runs a roll plays on the lines of
    /// an even grid counted from the transport's start, beginning with the
    /// first line that is not already past. While it is stopped it begins
    /// at once.
    fn aim_rolls(&mut self, playing: bool, spacing: f64) {
        let now = self.position as f64;
        let place = self.anchor_count as f64 + (now - self.anchor) / self.samples_per_step;
        for track in 0..TRACKS {
            let roll = self.rolls[track];
            if !roll.on || (!roll.fresh && roll.spacing == spacing) {
                continue;
            }
            // Worked out roughly, then stepped to the exact line.
            let mut line = (place / spacing).floor() as i64 - 1;
            while playing && self.sample_of(line as f64 * spacing) < now {
                line += 1;
            }
            self.rolls[track] = Roll {
                spacing,
                line,
                free_at: if roll.fresh {
                    self.clock as f64
                } else {
                    roll.free_at
                },
                fresh: false,
                ..roll
            };
        }
    }

    fn play_roll(&mut self, track: usize) {
        let roll = self.rolls[track];
        let ends = match &self.channels[track].sound {
            Sound::Synth(synth) => {
                synth.after_samples(roll.spacing * ROLL_GATE * self.samples_per_step)
            }
            _ => Ends::OnNoteOff,
        };
        self.play(track, roll.pitch, roll.velocity, ends, 0.0);
    }

    /// The transport stopped or started again: every note the pattern was
    /// holding lets go, and what it had coming is forgotten.
    fn release_pattern(&mut self) {
        for channel in &mut self.channels {
            if let Sound::Synth(synth) = &mut channel.sound {
                synth.release_pattern();
            }
        }
        for line in &mut self.lines {
            line.len = 0;
        }
        self.reports = [None; 2];
        self.was_filling = false;
    }

    /// Where the song is inside the current beat. It follows the even,
    /// unswung clock, so it runs smoothly however the steps are swung.
    fn beat_phase(&self) -> f32 {
        let Some(report) = &self.current else {
            return 0.0;
        };
        let next_origin = self.sample_of((report.count + 1) as f64);
        let to_next = (next_origin - self.position as f64) / self.samples_per_step;
        let steps = report.next_step as f64 - to_next;
        let beats = (steps / STEPS_PER_BEAT as f64).rem_euclid(1.0);
        // Rounding to f32 could land exactly on 1.
        (beats as f32).min(1.0 - f32::EPSILON)
    }
}
