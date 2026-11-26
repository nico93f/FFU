//! The polyphonic synth every melodic track is an instance of.
//!
//! A voice is two oscillators (the second can bend the phase of the first,
//! which is two-operator FM), a low-pass filter with its own envelope, and a
//! loudness envelope. The track has one LFO shared by its voices.
//!
//! Anything costly that moves slowly (the filter's coefficients, the LFO, the
//! pitch) is worked out every few samples rather than every sample. That
//! clock counts samples since the engine was made, so the result does not
//! depend on how the output is chopped into blocks.

use std::f32::consts::TAU;

use crate::drums::SILENCE;
use crate::filter::{Noise, Svf, SvfCoefs, decay_per_sample, flush, glide, pan_gains};
use crate::params::{LFO_SYNC_STEPS, SynthParam, mix};

/// How many notes one track can sound at once. One more steals a voice.
pub const VOICES: usize = 12;

/// Samples between updates of the slow-moving parts of a voice.
const CONTROL_INTERVAL: u32 = 8;
/// How quickly a turned cutoff knob is followed.
const CUTOFF_GLIDE_SECONDS: f32 = 0.01;
/// How quickly tremolo may move the volume, so a square LFO does not click.
const TREMOLO_GLIDE_SECONDS: f32 = 0.002;
/// How far the softest note closes the filter at full `vel_tone`, in octaves.
const VELOCITY_OCTAVES: f32 = 3.0;
/// Anything below this is removed from the track's output. FM can leave the
/// waveform lopsided, which would otherwise sit in the mix as a slow, silent
/// push on the speakers and eat headroom.
const RUMBLE_BELOW_HZ: f32 = 18.0;
/// How far apart, in cycles, neighbouring voices start: the golden ratio,
/// which never brings two of them close together.
const PHASE_SPREAD: f32 = 0.618_034;
/// Where each voice sits from left (-1) to right (1) at full spread. The
/// first voice is in the middle, so a line of single notes stays there, and
/// the rest alternate sides, so a chord opens out evenly.
const VOICE_PLACES: [f32; VOICES] = [
    0.0, -1.0, 1.0, -0.5, 0.5, -0.75, 0.75, -0.25, 0.25, -0.9, 0.9, 0.6,
];
/// The tine is left out when it would land this close to the highest
/// frequency the sample rate can carry, where it would fold back down.
const TINE_LIMIT: f32 = 0.45;
/// The chorus reads this far behind the sound on the left and on the right,
/// give or take its sweep. Different distances, so the two sides are never
/// the same.
const CHORUS_SECONDS: [f32; 2] = [0.012, 0.017];
/// How far the chorus bends the pitch at the top of its sweep: about a
/// sixth of a semitone, whatever its rate.
const CHORUS_DETUNE: f32 = 0.009;
/// The sweep never reaches further than this either side.
const CHORUS_MAX_SWEEP_SECONDS: f32 = 0.006;
/// How much of the plain sound gives way to the copy at full chorus.
const CHORUS_DRY_LOSS: f32 = 0.3;
/// How quickly a turned chorus knob is followed.
const CHORUS_GLIDE_SECONDS: f32 = 0.02;
/// The note the filter's key tracking pivots around (middle C).
const KEY_CENTRE: f32 = 60.0;
/// A slide is an exponential approach to the new note. `glide` is the time
/// it takes to get this much of the way: 95%, three time constants.
const GLIDE_TIME_CONSTANTS: f32 = 3.0;
/// A slide closer than this to its note, in octaves, has arrived.
const GLIDE_DONE_OCTAVES: f32 = 1.0e-4;

const SINE: u8 = 0;
const TRIANGLE: u8 = 1;
const SAW: u8 = 2;
const RANDOM: u8 = 4;

fn note_to_hz(note: u8) -> f32 {
    440.0 * ((f32::from(note) - 69.0) / 12.0).exp2()
}

fn wrap(phase: f32) -> f32 {
    phase - phase.floor()
}

/// Rounds off a jump in a waveform so it does not alias. `t` is the phase and
/// `dt` the phase step, both in cycles.
fn poly_blep(t: f32, dt: f32) -> f32 {
    if dt <= 0.0 {
        0.0
    } else if t < dt {
        let x = t / dt;
        2.0 * x - x * x - 1.0
    } else if t > 1.0 - dt {
        let x = (t - 1.0) / dt;
        x * x + 2.0 * x + 1.0
    } else {
        0.0
    }
}

/// One sample of an oscillator. Every shape starts at zero and rises, except
/// the square, which starts high.
fn oscillator(shape: u8, phase: f32, step: f32) -> f32 {
    match shape {
        SINE => (phase * TAU).sin(),
        TRIANGLE => 1.0 - 4.0 * (wrap(phase + 0.25) - 0.5).abs(),
        SAW => {
            // Shifted half a cycle so it starts at zero.
            let phase = wrap(phase + 0.5);
            2.0 * phase - 1.0 - poly_blep(phase, step)
        }
        _ => {
            let naive = if phase < 0.5 { 1.0 } else { -1.0 };
            naive + poly_blep(phase, step) - poly_blep(wrap(phase + 0.5), step)
        }
    }
}

/// When a sounding note lets go.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Ends {
    /// When the sequencer reaches this step, counted from the transport's start.
    AtStep(u64),
    /// When the synth's own sample clock reaches this.
    AtSample(u64),
    /// When its key comes back up.
    OnNoteOff,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Stage {
    Idle,
    Attack,
    /// Falling to the sustain level, and then holding it.
    Decay,
    Release,
}

/// The timing of an attack-decay-sustain-release envelope.
#[derive(Clone, Copy, Debug)]
struct EnvShape {
    attack_step: f32,
    decay: f32,
    sustain: f32,
    release: f32,
}

impl EnvShape {
    fn new(attack: f32, decay: f32, sustain: f32, release: f32, sample_rate: f32) -> Self {
        Self {
            attack_step: 1.0 / (attack * sample_rate).max(1.0),
            decay: decay_per_sample(decay, sample_rate),
            sustain,
            release: decay_per_sample(release, sample_rate),
        }
    }
}

#[derive(Clone, Copy, Debug)]
struct Envelope {
    level: f32,
    stage: Stage,
}

impl Envelope {
    const IDLE: Envelope = Envelope {
        level: 0.0,
        stage: Stage::Idle,
    };

    /// Rises from wherever it is, so retriggering a sounding voice does not click.
    fn gate_on(&mut self) {
        self.stage = Stage::Attack;
    }

    fn gate_off(&mut self) {
        if self.stage != Stage::Idle {
            self.stage = Stage::Release;
        }
    }

    fn tick(&mut self, shape: &EnvShape) -> f32 {
        match self.stage {
            Stage::Idle => {}
            Stage::Attack => {
                self.level += shape.attack_step;
                if self.level >= 1.0 {
                    self.level = 1.0;
                    self.stage = Stage::Decay;
                }
            }
            Stage::Decay => {
                self.level = shape.sustain + (self.level - shape.sustain) * shape.decay;
                if self.level < SILENCE {
                    // Nothing left to sustain: a pluck that has rung out.
                    *self = Self::IDLE;
                }
            }
            Stage::Release => {
                self.level *= shape.release;
                if self.level < SILENCE {
                    *self = Self::IDLE;
                }
            }
        }
        self.level
    }
}

/// The track's parameters, turned into what the voices compute with. Rebuilt
/// once per block.
#[derive(Clone, Copy, Debug)]
struct Config {
    vel_amp: f32,
    vel_tone: f32,
    shapes: [u8; 2],
    levels: [f32; 2],
    /// Pitch of the second oscillator as a multiple of the note's.
    ratio: f32,
    fm: f32,
    fm_env: f32,
    fm_decay: f32,
    noise: f32,
    tine: f32,
    /// Pitch of the tine as a multiple of the note's.
    tine_ratio: f32,
    tine_decay: f32,
    /// How much of a slide is left after each slow tick, or 0 for none.
    glide: f32,
    spread: f32,
    chorus: f32,
    /// Chorus cycles per sample, and how far it sweeps, in samples.
    chorus_step: f32,
    chorus_sweep: f32,
    cutoff: f32,
    resonance: f32,
    filter_env: f32,
    filter_key: f32,
    filter: EnvShape,
    amp: EnvShape,
    lfo_shape: u8,
    /// LFO cycles per sample.
    lfo_step: f32,
    /// Length of one LFO cycle in steps, when it is locked to the song.
    lfo_sync: Option<f64>,
    lfo_pitch: f32,
    lfo_filter: f32,
    lfo_amp: f32,
    lfo_pan: f32,
}

impl Config {
    fn new(params: &[f32], sample_rate: f32, samples_per_step: f64) -> Self {
        let get = |param: SynthParam| params[param.index()];
        let sync = get(SynthParam::LfoSync) as usize;
        let lfo_sync = (sync > 0).then(|| LFO_SYNC_STEPS[(sync - 1).min(LFO_SYNC_STEPS.len() - 1)]);
        let lfo_step = match lfo_sync {
            Some(steps) => (1.0 / (steps * samples_per_step)) as f32,
            None => get(SynthParam::LfoRate) / sample_rate,
        };
        let semitones = get(SynthParam::Osc2Semi) + get(SynthParam::Osc2Detune) / 100.0;
        let chorus_rate = get(SynthParam::ChorusRate);
        let glide = get(SynthParam::Glide) / GLIDE_TIME_CONSTANTS;
        Self {
            vel_amp: params[mix::VEL_AMP],
            vel_tone: get(SynthParam::VelTone),
            shapes: [
                get(SynthParam::Osc1Shape) as u8,
                get(SynthParam::Osc2Shape) as u8,
            ],
            levels: [get(SynthParam::Osc1Level), get(SynthParam::Osc2Level)],
            ratio: (semitones / 12.0).exp2(),
            fm: get(SynthParam::Fm),
            fm_env: get(SynthParam::FmEnv),
            fm_decay: decay_per_sample(get(SynthParam::FmDecay), sample_rate),
            noise: get(SynthParam::Noise),
            tine: get(SynthParam::Tine),
            tine_ratio: (get(SynthParam::TineSemi) / 12.0).exp2(),
            tine_decay: decay_per_sample(get(SynthParam::TineDecay), sample_rate),
            glide: if glide > 0.0 {
                (-(CONTROL_INTERVAL as f32) / (glide * sample_rate)).exp()
            } else {
                0.0
            },
            spread: get(SynthParam::Spread),
            chorus: get(SynthParam::Chorus),
            chorus_step: chorus_rate / sample_rate,
            chorus_sweep: (CHORUS_DETUNE / (TAU * chorus_rate)).min(CHORUS_MAX_SWEEP_SECONDS)
                * sample_rate,
            cutoff: get(SynthParam::Cutoff),
            resonance: get(SynthParam::Resonance),
            filter_env: get(SynthParam::FilterEnv),
            filter_key: get(SynthParam::FilterKey),
            filter: EnvShape::new(
                get(SynthParam::FilterAttack),
                get(SynthParam::FilterDecay),
                get(SynthParam::FilterSustain),
                get(SynthParam::FilterRelease),
                sample_rate,
            ),
            amp: EnvShape::new(
                get(SynthParam::Attack),
                get(SynthParam::Decay),
                get(SynthParam::Sustain),
                get(SynthParam::Release),
                sample_rate,
            ),
            lfo_shape: get(SynthParam::LfoShape) as u8,
            lfo_step,
            lfo_sync,
            lfo_pitch: get(SynthParam::LfoPitch),
            lfo_filter: get(SynthParam::LfoFilter),
            lfo_amp: get(SynthParam::LfoAmp),
            lfo_pan: get(SynthParam::LfoPan),
        }
    }
}

/// What the slow clock hands every voice: where the LFO and the cutoff knob
/// are right now.
#[derive(Clone, Copy, Debug)]
struct Slow {
    lfo: f32,
    /// What the LFO does to pitch, as a multiplier.
    pitch: f32,
    cutoff: f32,
}

#[derive(Clone, Copy, Debug)]
struct Voice {
    active: bool,
    /// Still held: its key is down, or its step has not ended.
    held: bool,
    ends: Ends,
    /// Order of starting, for finding the oldest voice.
    started: u64,
    /// The synth's clock when it started, or last slid to a new note.
    born: u64,
    pitch: u8,
    hz: f32,
    /// How far it still is from its note while it slides there, in octaves
    /// (above it if positive).
    slide: f32,
    /// Loudness from velocity.
    gain: f32,
    /// Brightness from velocity, 0 (softest) to 1.
    touch: f32,
    phases: [f32; 2],
    steps: [f32; 2],
    fm_level: f32,
    tine_phase: f32,
    tine_step: f32,
    tine_level: f32,
    /// Left and right gains, from where the voice sits.
    pan: [f32; 2],
    amp: Envelope,
    filter_env: Envelope,
    filter: Svf,
    coefs: SvfCoefs,
}

impl Voice {
    fn silent() -> Self {
        Self {
            active: false,
            held: false,
            ends: Ends::OnNoteOff,
            started: 0,
            born: 0,
            pitch: 0,
            hz: 0.0,
            slide: 0.0,
            gain: 0.0,
            touch: 0.0,
            phases: [0.0; 2],
            steps: [0.0; 2],
            fm_level: 0.0,
            tine_phase: 0.0,
            tine_step: 0.0,
            tine_level: 0.0,
            pan: [1.0; 2],
            amp: Envelope::IDLE,
            filter_env: Envelope::IDLE,
            filter: Svf::default(),
            coefs: SvfCoefs::default(),
        }
    }

    fn level(&self) -> f32 {
        if self.active {
            self.amp.level * self.gain
        } else {
            0.0
        }
    }

    fn release(&mut self) {
        self.held = false;
        self.amp.gate_off();
        self.filter_env.gate_off();
    }

    /// Where it sounds right now, sliding included.
    fn sounding_hz(&self) -> f32 {
        if self.slide == 0.0 {
            self.hz
        } else {
            self.hz * self.slide.exp2()
        }
    }

    /// The slow part: pitch, filter and place.
    fn control(&mut self, config: &Config, slow: &Slow, sample_rate: f32, place: f32) {
        let step = self.sounding_hz() * slow.pitch / sample_rate;
        self.steps = [step, step * config.ratio];
        let tine_step = step * config.tine_ratio;
        self.tine_step = if tine_step < TINE_LIMIT {
            tine_step
        } else {
            0.0
        };
        self.pan = if config.spread > 0.0 {
            pan_gains(place * config.spread)
        } else {
            [1.0; 2]
        };
        let octaves = config.filter_env * self.filter_env.level
            + config.lfo_filter * slow.lfo
            + config.filter_key * (f32::from(self.pitch) - KEY_CENTRE) / 12.0
            + config.vel_tone * (self.touch - 1.0) * VELOCITY_OCTAVES;
        let cutoff = slow.cutoff * octaves.exp2();
        self.coefs = SvfCoefs::new(cutoff, config.resonance, sample_rate);
    }

    fn tick(&mut self, config: &Config, noise: f32) -> f32 {
        self.phases[1] = wrap(self.phases[1] + self.steps[1]);
        let second = oscillator(config.shapes[1], self.phases[1], self.steps[1]);

        // The first oscillator's phase is pushed around by the second. The
        // push fades with its own decay, which is what makes a struck note
        // start bright and mellow out.
        let fade = 1.0 - config.fm_env + config.fm_env * self.fm_level;
        let brightness = 1.0 - config.vel_tone + config.vel_tone * self.touch;
        let push = second * config.fm * fade * brightness / TAU;
        self.phases[0] = wrap(self.phases[0] + self.steps[0]);
        let first = oscillator(config.shapes[0], wrap(self.phases[0] + push), self.steps[0]);
        self.fm_level *= config.fm_decay;
        if self.fm_level < SILENCE {
            self.fm_level = 0.0;
        }

        let mut raw = first * config.levels[0] + second * config.levels[1] + noise * config.noise;
        if config.tine > 0.0 && self.tine_level > 0.0 && self.tine_step > 0.0 {
            // Struck harder, it rings brighter, like the rest of the voice.
            self.tine_phase = wrap(self.tine_phase + self.tine_step);
            raw += (self.tine_phase * TAU).sin() * config.tine * self.tine_level * brightness;
            self.tine_level *= config.tine_decay;
            if self.tine_level < SILENCE {
                self.tine_level = 0.0;
            }
        }
        let filtered = self.filter.tick(raw, &self.coefs).low;
        self.filter_env.tick(&config.filter);
        let amp = self.amp.tick(&config.amp);
        if self.amp.stage == Stage::Idle {
            self.active = false;
            self.held = false;
            self.filter.reset();
            self.filter_env = Envelope::IDLE;
        }
        filtered * amp * self.gain
    }
}

pub struct Synth {
    sample_rate: f32,
    voices: [Voice; VOICES],
    config: Config,
    slow: Slow,
    /// Samples rendered since the engine was made.
    clock: u64,
    started: u64,
    noise: Noise,
    lfo_phase: f32,
    lfo_held: f32,
    lfo_noise: Noise,
    tremolo: f32,
    /// The slow-moving part of the output, which is taken out of it.
    rumble: [f32; 2],
    rumble_rate: f32,
    /// What the chorus reads back: the last few milliseconds of the track.
    chorus_line: Vec<f32>,
    chorus_write: usize,
    chorus_phase: f32,
    chorus: f32,
    chorus_glide: f32,
    cutoff_glide: f32,
    tremolo_glide: f32,
    /// The loudest voice at the last slow tick, for visuals.
    level: f32,
}

impl Synth {
    pub fn new(sample_rate: f32, params: &[f32], samples_per_step: f64, seed: u32) -> Self {
        let config = Config::new(params, sample_rate, samples_per_step);
        let slow_rate = sample_rate / CONTROL_INTERVAL as f32;
        Self {
            sample_rate,
            voices: [Voice::silent(); VOICES],
            config,
            slow: Slow {
                lfo: 0.0,
                pitch: 1.0,
                cutoff: config.cutoff,
            },
            clock: 0,
            started: 0,
            noise: Noise::new(seed),
            lfo_phase: 0.0,
            lfo_held: 0.0,
            lfo_noise: Noise::new(seed ^ 0x5DEE_CE66),
            tremolo: 1.0,
            rumble: [0.0; 2],
            rumble_rate: 1.0 - (-TAU * RUMBLE_BELOW_HZ / sample_rate).exp(),
            chorus_line: vec![
                0.0;
                ((CHORUS_SECONDS[1] + CHORUS_MAX_SWEEP_SECONDS) * sample_rate)
                    as usize
                    + 4
            ],
            chorus_write: 0,
            chorus_phase: 0.0,
            chorus: config.chorus,
            chorus_glide: 1.0 - (-1.0 / (CHORUS_GLIDE_SECONDS * sample_rate)).exp(),
            cutoff_glide: 1.0 - (-1.0 / (CUTOFF_GLIDE_SECONDS * slow_rate)).exp(),
            tremolo_glide: 1.0 - (-1.0 / (TREMOLO_GLIDE_SECONDS * sample_rate)).exp(),
            level: 0.0,
        }
    }

    /// Takes the track's current parameter values. Called once per block.
    pub fn configure(&mut self, params: &[f32], samples_per_step: f64) {
        self.config = Config::new(params, self.sample_rate, samples_per_step);
    }

    /// Starts a note. `velocity` is 1 to 127.
    ///
    /// With `glide` up, a note that starts while another is still held, at
    /// another pitch, does not start a voice of its own: the voice of the
    /// note before it slides to the new pitch and carries on, without a new
    /// attack, and lets go when the new note ends. That is a legato line,
    /// as on a mono synth. Notes that start together (a chord) never slide
    /// into each other.
    pub fn note_on(&mut self, pitch: u8, velocity: u8, ends: Ends) {
        if self.config.glide > 0.0
            && let Some(index) = self.legato_voice(pitch)
        {
            self.started += 1;
            let (config, slow, rate) = (self.config, self.slow, self.sample_rate);
            let voice = &mut self.voices[index];
            let from = voice.sounding_hz();
            voice.pitch = pitch;
            voice.hz = note_to_hz(pitch);
            voice.slide = (from / voice.hz).log2();
            voice.ends = ends;
            voice.started = self.started;
            voice.born = self.clock;
            voice.control(&config, &slow, rate, VOICE_PLACES[index]);
            return;
        }
        let index = self.pick_voice(pitch);
        let touch = f32::from(velocity.clamp(1, 127)) / 127.0;
        let config = self.config;
        self.started += 1;
        let voice = &mut self.voices[index];
        if !voice.active {
            // A voice that was silent starts clean, so the same note always
            // sounds the same. One that is still sounding keeps its phase and
            // rises from its current level instead, which avoids a click.
            //
            // Each voice starts at its own point in the cycle. If they all
            // started at zero, the notes of a chord would rise and peak
            // together and every chord would open with a thump.
            voice.phases = [(index as f32 * PHASE_SPREAD).fract(); 2];
            voice.tine_phase = 0.0;
            voice.filter.reset();
            voice.amp = Envelope::IDLE;
            voice.filter_env = Envelope::IDLE;
        }
        voice.active = true;
        voice.held = true;
        voice.ends = ends;
        voice.started = self.started;
        voice.born = self.clock;
        voice.pitch = pitch;
        voice.hz = note_to_hz(pitch);
        voice.slide = 0.0;
        voice.gain = 1.0 - config.vel_amp + config.vel_amp * touch * touch;
        voice.touch = touch;
        voice.fm_level = 1.0;
        voice.tine_level = 1.0;
        voice.amp.gate_on();
        voice.filter_env.gate_on();
        voice.control(&config, &self.slow, self.sample_rate, VOICE_PLACES[index]);
    }

    /// The voice a new note takes: the one already playing that pitch, else a
    /// free one, else the quietest one that has been let go, else the oldest.
    fn pick_voice(&self, pitch: u8) -> usize {
        let voices = &self.voices;
        let by_level = |a: &usize, b: &usize| voices[*a].level().total_cmp(&voices[*b].level());
        (0..VOICES)
            .find(|index| voices[*index].active && voices[*index].pitch == pitch)
            .or_else(|| (0..VOICES).find(|index| !voices[*index].active))
            .or_else(|| {
                (0..VOICES)
                    .filter(|index| !voices[*index].held)
                    .min_by(by_level)
            })
            .or_else(|| (0..VOICES).min_by_key(|index| voices[*index].started))
            .unwrap_or(0)
    }

    /// The voice a legato note slides from: the newest one still held that
    /// started before this moment, unless a voice is sounding the new pitch
    /// already (that one is struck again instead).
    fn legato_voice(&self, pitch: u8) -> Option<usize> {
        let voices = &self.voices;
        if voices
            .iter()
            .any(|voice| voice.active && voice.pitch == pitch)
        {
            return None;
        }
        (0..VOICES)
            .filter(|index| {
                let voice = &voices[*index];
                voice.active && voice.held && voice.born < self.clock
            })
            .max_by_key(|index| voices[*index].started)
    }

    /// A key played by hand comes back up.
    pub fn note_off(&mut self, pitch: u8) {
        for voice in &mut self.voices {
            if voice.held && voice.ends == Ends::OnNoteOff && voice.pitch == pitch {
                voice.release();
            }
        }
    }

    /// The sequencer has reached `step`: notes that end there let go.
    pub fn release_due(&mut self, step: u64) {
        for voice in &mut self.voices {
            if voice.held && matches!(voice.ends, Ends::AtStep(end) if end <= step) {
                voice.release();
            }
        }
    }

    /// The transport stopped: every note the pattern was holding lets go.
    pub fn release_pattern(&mut self) {
        for voice in &mut self.voices {
            if voice.held && matches!(voice.ends, Ends::AtStep(_)) {
                voice.release();
            }
        }
    }

    pub fn release_all(&mut self) {
        for voice in &mut self.voices {
            if voice.held {
                voice.release();
            }
        }
    }

    /// Notes of the pattern that would be held past `step` end there
    /// instead: a part that is handed over on a bar line takes its notes
    /// with it.
    pub fn end_pattern_by(&mut self, step: u64) {
        for voice in &mut self.voices {
            if voice.held
                && let Ends::AtStep(end) = voice.ends
                && end > step
            {
                voice.ends = Ends::AtStep(step);
            }
        }
    }

    /// When a note of `steps` sixteenths started now would end.
    pub fn after_steps(&self, steps: u8, samples_per_step: f64) -> Ends {
        Ends::AtSample(self.clock + (f64::from(steps) * samples_per_step) as u64)
    }

    /// When a note started now would end if it is held for `samples`.
    pub fn after_samples(&self, samples: f64) -> Ends {
        Ends::AtSample(self.clock + samples.max(0.0) as u64)
    }

    /// Lines the LFO up with the song, if it is set to follow it. `position`
    /// is how far the song has played, in steps.
    pub fn sync_lfo(&mut self, position: f64) {
        if let Some(steps) = self.config.lfo_sync {
            self.lfo_phase = (position / steps).fract() as f32;
        }
    }

    /// How loud the track is, 0 to 1, before its level.
    pub fn level(&self) -> f32 {
        self.level
    }

    pub fn voices(&self) -> u8 {
        self.voices.iter().filter(|voice| voice.active).count() as u8
    }

    /// Where the LFO has pushed the track across the stereo field, -1 to 1.
    pub fn pan_offset(&self) -> f32 {
        self.config.lfo_pan * self.slow.lfo
    }

    /// One stereo frame of the track.
    pub fn tick(&mut self) -> [f32; 2] {
        if self.clock.is_multiple_of(u64::from(CONTROL_INTERVAL)) {
            self.slow_tick();
        }
        self.clock += 1;
        self.advance_lfo();

        let noise = self.noise.tick();
        let config = &self.config;
        let mut sum = [0.0_f32; 2];
        for voice in &mut self.voices {
            if voice.active {
                let sample = voice.tick(config, noise);
                sum[0] += sample * voice.pan[0];
                sum[1] += sample * voice.pan[1];
            }
        }
        let tremolo = 1.0 - config.lfo_amp * (0.5 - 0.5 * self.slow.lfo);
        glide(&mut self.tremolo, tremolo, self.tremolo_glide);
        let mut out = [0.0; 2];
        for side in 0..2 {
            let rumble = &mut self.rumble[side];
            *rumble = flush(*rumble + (sum[side] - *rumble) * self.rumble_rate);
            out[side] = (sum[side] - *rumble) * self.tremolo;
        }
        self.add_chorus(out)
    }

    /// Mixes in two copies of the track from a few milliseconds ago, one for
    /// each side, read at a distance that sweeps slowly back and forth. The
    /// sweep bends their pitch a little, and the two sides sweep in opposite
    /// directions, which is what makes it wide.
    fn add_chorus(&mut self, dry: [f32; 2]) -> [f32; 2] {
        let len = self.chorus_line.len();
        self.chorus_line[self.chorus_write] = (dry[0] + dry[1]) * 0.5;
        self.chorus_phase = wrap(self.chorus_phase + self.config.chorus_step);
        glide(&mut self.chorus, self.config.chorus, self.chorus_glide);
        let mut out = dry;
        if self.chorus > 0.0 {
            let sweep = (self.chorus_phase * TAU).sin() * self.config.chorus_sweep;
            for (side, direction) in [1.0, -1.0].into_iter().enumerate() {
                let centre = CHORUS_SECONDS[side] * self.sample_rate;
                let behind = (centre + sweep * direction).clamp(1.0, (len - 2) as f32);
                let whole = behind as usize;
                let part = behind - whole as f32;
                let near = self.chorus_line[(self.chorus_write + len - whole) % len];
                let far = self.chorus_line[(self.chorus_write + len - whole - 1) % len];
                let wet = near + (far - near) * part;
                // At full amount the copy is as loud as the sound itself.
                // The two rarely line up, so this keeps the level about the
                // same all the way up the knob.
                let dry_gain = 1.0 - CHORUS_DRY_LOSS * self.chorus;
                let wet_gain = (1.0 - CHORUS_DRY_LOSS) * self.chorus;
                out[side] = dry[side] * dry_gain + wet * wet_gain;
            }
        }
        self.chorus_write = (self.chorus_write + 1) % len;
        out
    }

    fn advance_lfo(&mut self) {
        self.lfo_phase += self.config.lfo_step;
        if self.lfo_phase >= 1.0 {
            self.lfo_phase -= self.lfo_phase.floor();
            self.lfo_held = self.lfo_noise.tick();
        }
    }

    fn slow_tick(&mut self) {
        let config = self.config;
        let phase = self.lfo_phase;
        let lfo = match config.lfo_shape {
            SINE => (phase * TAU).sin(),
            TRIANGLE => 1.0 - 4.0 * (wrap(phase + 0.25) - 0.5).abs(),
            // Falls, so on a filter each cycle opens with a bite.
            SAW => 1.0 - 2.0 * phase,
            RANDOM => self.lfo_held,
            _ => {
                if phase < 0.5 {
                    1.0
                } else {
                    -1.0
                }
            }
        };
        glide(&mut self.slow.cutoff, config.cutoff, self.cutoff_glide);
        self.slow.lfo = lfo;
        self.slow.pitch = if config.lfo_pitch > 0.0 {
            (config.lfo_pitch * lfo / 12.0).exp2()
        } else {
            1.0
        };

        let mut level = 0.0_f32;
        for (voice, place) in self.voices.iter_mut().zip(VOICE_PLACES) {
            if !voice.active {
                continue;
            }
            if voice.held && matches!(voice.ends, Ends::AtSample(end) if end <= self.clock) {
                voice.release();
            }
            if voice.slide != 0.0 {
                voice.slide *= config.glide;
                if voice.slide.abs() < GLIDE_DONE_OCTAVES {
                    voice.slide = 0.0;
                }
            }
            voice.control(&config, &self.slow, self.sample_rate, place);
            level = level.max(voice.level());
        }
        self.level = level;
    }
}
