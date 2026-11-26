//! Every knob the engine has, as data: the tracks, and for each a table of
//! named parameters with ranges and defaults.
//!
//! This is the single source of truth. `Controls` stores one value per entry,
//! the engine reads them by the enums below, and the Godot binding's
//! `describe()` hands the same tables to the game, which builds its knobs from
//! them. Adding a parameter means adding one line here and reading it where it
//! is used.
//!
//! Values are physical: Hz, seconds, semitones, or a plain 0 to 1. Times for
//! anything that fades (decay, release) are the time to fall by 60 dB.

/// How a knob should travel through a parameter's range.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Curve {
    /// Evenly from minimum to maximum.
    Linear,
    /// Evenly in ratio (the minimum is above zero): frequencies and times.
    Exponential,
    /// Whole numbers only. `choices` may name each one.
    Stepped,
}

impl Curve {
    pub fn name(self) -> &'static str {
        match self {
            Curve::Linear => "lin",
            Curve::Exponential => "exp",
            Curve::Stepped => "step",
        }
    }
}

/// One parameter: what it is called and what values it takes.
#[derive(Clone, Copy, Debug)]
pub struct ParamSpec {
    /// The name used in song files and by `set_global` / `set_track_param`.
    pub name: &'static str,
    /// A few characters for a knob's caption.
    pub label: &'static str,
    /// Which section of a sound page the knob belongs to.
    pub group: &'static str,
    pub min: f32,
    pub max: f32,
    /// The default for the kind of track. A track may override it; see
    /// [`track_default`].
    pub default: f32,
    pub curve: Curve,
    /// "Hz", "s", "st" (semitones), "ct" (cents), "oct", "BPM", "steps", or
    /// empty for a plain amount.
    pub unit: &'static str,
    /// For a stepped parameter whose values have names: one per value,
    /// starting at `min`. Empty otherwise.
    pub choices: &'static [&'static str],
}

impl ParamSpec {
    const fn new(
        name: &'static str,
        label: &'static str,
        group: &'static str,
        range: (f32, f32, f32),
        curve: Curve,
        unit: &'static str,
    ) -> Self {
        Self {
            name,
            label,
            group,
            min: range.0,
            max: range.1,
            default: range.2,
            curve,
            unit,
            choices: &[],
        }
    }

    /// `range` is (minimum, maximum, default).
    const fn lin(
        name: &'static str,
        label: &'static str,
        group: &'static str,
        range: (f32, f32, f32),
        unit: &'static str,
    ) -> Self {
        Self::new(name, label, group, range, Curve::Linear, unit)
    }

    const fn exp(
        name: &'static str,
        label: &'static str,
        group: &'static str,
        range: (f32, f32, f32),
        unit: &'static str,
    ) -> Self {
        Self::new(name, label, group, range, Curve::Exponential, unit)
    }

    const fn steps(
        name: &'static str,
        label: &'static str,
        group: &'static str,
        range: (f32, f32, f32),
        unit: &'static str,
    ) -> Self {
        Self::new(name, label, group, range, Curve::Stepped, unit)
    }

    /// A stepped parameter whose values 0, 1, 2... each have a name.
    const fn choice(
        name: &'static str,
        label: &'static str,
        group: &'static str,
        choices: &'static [&'static str],
        default: usize,
    ) -> Self {
        Self {
            name,
            label,
            group,
            min: 0.0,
            max: (choices.len() - 1) as f32,
            default: default as f32,
            curve: Curve::Stepped,
            unit: "",
            choices,
        }
    }

    /// The value as it will be stored: inside the range, and whole for a
    /// stepped parameter.
    pub fn clamp(&self, value: f32) -> f32 {
        let value = value.clamp(self.min, self.max);
        if self.curve == Curve::Stepped {
            value.round()
        } else {
            value
        }
    }
}

/// Defines an enum of parameters together with the table describing them, so
/// the two cannot drift apart: a variant's position is its index in `SPECS`.
macro_rules! params {
    (
        $(#[$meta:meta])*
        pub enum $name:ident {
            $($variant:ident => $spec:expr,)+
        }
    ) => {
        $(#[$meta])*
        #[derive(Clone, Copy, Debug, PartialEq, Eq)]
        pub enum $name {
            $($variant,)+
        }

        impl $name {
            pub const ALL: &'static [$name] = &[$($name::$variant,)+];
            pub const SPECS: &'static [ParamSpec] = &[$($spec,)+];
            pub const COUNT: usize = Self::SPECS.len();

            /// Where this parameter sits in a track's (or the global) values.
            pub const fn index(self) -> usize {
                self as usize
            }

            pub fn spec(self) -> &'static ParamSpec {
                &Self::SPECS[self as usize]
            }

            pub fn from_name(name: &str) -> Option<$name> {
                Self::ALL.iter().copied().find(|param| param.spec().name == name)
            }
        }
    };
}

/// The same, for a kind of track: every kind starts with the same mix
/// parameters, at the same indices (see [`mix`]).
macro_rules! track_params {
    (
        $(#[$meta:meta])*
        pub enum $name:ident {
            $($variant:ident => $spec:expr,)+
        }
    ) => {
        params! {
            $(#[$meta])*
            pub enum $name {
                Level => ParamSpec::lin("level", "Level", "mix", (0.0, 1.0, 0.5), ""),
                Pan => ParamSpec::lin("pan", "Pan", "mix", (-1.0, 1.0, 0.0), ""),
                Echo => ParamSpec::lin("echo", "Echo", "send", (0.0, 1.0, 0.0), ""),
                Reverb => ParamSpec::lin("reverb", "Reverb", "send", (0.0, 1.0, 0.0), ""),
                Duck => ParamSpec::lin("duck", "Duck", "mix", (0.0, 1.0, 0.0), ""),
                VelAmp => ParamSpec::lin("vel_amp", "Vel>Amp", "mix", (0.0, 1.0, 0.7), ""),
                $($variant => $spec,)+
            }
        }
    };
}

/// Indices of the parameters every track has, whatever its kind.
pub mod mix {
    /// Volume, 0 to 1.
    pub const LEVEL: usize = 0;
    /// -1 is left, 1 is right.
    pub const PAN: usize = 1;
    /// How much of the track is sent into the echo.
    pub const ECHO: usize = 2;
    /// How much of the track is sent into the reverb.
    pub const REVERB: usize = 3;
    /// How far each kick pushes this track down for a moment.
    pub const DUCK: usize = 4;
    /// How much a note's velocity changes its loudness: 0 not at all, 1 fully.
    pub const VEL_AMP: usize = 5;
}

/// The stepped values of [`GlobalParam::Fx`].
pub const FX_CHOICES: &[&str] = &["off", "stutter"];

params! {
    /// Parameters of the whole song: transport, master bus, effects.
    pub enum GlobalParam {
        Tempo => ParamSpec::lin("tempo", "Tempo", "song", (20.0, 300.0, 120.0), "BPM"),
        // 0 is straight, 1 delays every second sixteenth to the last triplet.
        Swing => ParamSpec::lin("swing", "Swing", "song", (0.0, 1.0, 0.0), ""),
        // Pattern length in sixteenths. The engine loops any length; the
        // game offers 16, 32 and 64.
        Length => ParamSpec::steps("length", "Length", "song", (1.0, 64.0, 16.0), "steps"),
        Volume => ParamSpec::lin("volume", "Volume", "master", (0.0, 1.0, 0.85), ""),
        // The low-pass filter over the whole mix.
        Cutoff => ParamSpec::exp("cutoff", "Filter", "master", (60.0, 18_000.0, 18_000.0), "Hz"),
        Resonance => ParamSpec::lin("resonance", "Reso", "master", (0.0, 1.0, 0.2), ""),
        // The held effect. While on, the output stutters on a short loop of
        // what was just playing.
        Fx => ParamSpec::choice("fx", "FX", "perform", FX_CHOICES, 0),
        // Echo time of the left side in sixteenths; the right side is twice it.
        EchoTime => ParamSpec::steps("echo_time", "Time", "echo", (1.0, 16.0, 3.0), "steps"),
        EchoFeedback => ParamSpec::lin("echo_feedback", "Repeat", "echo", (0.0, 0.9, 0.45), ""),
        // How long the reverb takes to fade by 60 dB.
        ReverbTime => ParamSpec::exp("reverb_time", "Time", "reverb", (0.2, 12.0, 1.8), "s"),
        // How quickly the reverb loses its treble.
        ReverbDamp => ParamSpec::lin("reverb_damp", "Damp", "reverb", (0.0, 1.0, 0.5), ""),
        ReverbLevel => ParamSpec::lin("reverb_level", "Level", "reverb", (0.0, 1.0, 0.7), ""),
        // Slow pitch drift, like a warped record.
        TapeWow => ParamSpec::lin("tape_wow", "Wow", "tape", (0.0, 1.0, 0.0), ""),
        // Fast pitch shiver, like a worn tape transport.
        TapeFlutter => ParamSpec::lin("tape_flutter", "Flutter", "tape", (0.0, 1.0, 0.0), ""),
        // Saturation.
        TapeDrive => ParamSpec::lin("tape_drive", "Drive", "tape", (0.0, 1.0, 0.0), ""),
        TapeHiss => ParamSpec::lin("tape_hiss", "Hiss", "tape", (0.0, 1.0, 0.0), ""),
        TapeCrackle => ParamSpec::lin("tape_crackle", "Crackle", "tape", (0.0, 1.0, 0.0), ""),
    }
}

track_params! {
    /// A sine that drops in pitch, with an optional click and saturation.
    pub enum KickParam {
        // The pitch the kick settles on.
        Pitch => ParamSpec::exp("pitch", "Pitch", "pitch", (25.0, 120.0, 46.0), "Hz"),
        // How far above that it starts.
        Sweep => ParamSpec::lin("sweep", "Sweep", "pitch", (0.0, 48.0, 21.0), "st"),
        SweepTime => ParamSpec::exp("sweep_time", "Sweep T", "pitch", (0.005, 0.5, 0.2), "s"),
        Attack => ParamSpec::lin("attack", "Attack", "amp", (0.0, 0.02, 0.0), "s"),
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.05, 2.0, 0.9), "s"),
        Drive => ParamSpec::lin("drive", "Drive", "tone", (0.0, 1.0, 0.18), ""),
        // A short burst of noise on the front.
        Click => ParamSpec::lin("click", "Click", "tone", (0.0, 1.0, 0.0), ""),
        // A low-pass over the whole drum.
        Tone => ParamSpec::exp("tone", "Tone", "tone", (200.0, 18_000.0, 18_000.0), "Hz"),
    }
}

track_params! {
    /// A pitched body under a burst of filtered noise.
    pub enum SnareParam {
        Pitch => ParamSpec::exp("pitch", "Pitch", "body", (80.0, 1_200.0, 185.0), "Hz"),
        Sweep => ParamSpec::lin("sweep", "Sweep", "body", (0.0, 24.0, 10.0), "st"),
        SweepTime => ParamSpec::exp("sweep_time", "Sweep T", "body", (0.005, 0.5, 0.14), "s"),
        Body => ParamSpec::lin("body", "Body", "body", (0.0, 1.0, 0.6), ""),
        BodyDecay => ParamSpec::exp("body_decay", "Body D", "body", (0.02, 1.0, 0.35), "s"),
        Noise => ParamSpec::lin("noise", "Noise", "noise", (0.0, 1.0, 0.7), ""),
        NoiseDecay => ParamSpec::exp("noise_decay", "Noise D", "noise", (0.02, 2.0, 0.6), "s"),
        // The noise is kept between these two.
        NoiseLow => ParamSpec::exp("noise_low", "Low cut", "noise", (200.0, 10_000.0, 1_800.0), "Hz"),
        NoiseHigh => ParamSpec::exp("noise_high", "High cut", "noise", (1_000.0, 18_000.0, 18_000.0), "Hz"),
    }
}

track_params! {
    /// A tick of noise, or of a metallic cluster of square waves.
    pub enum HatParam {
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.01, 2.0, 0.2), "s"),
        // Everything below this is removed.
        Tone => ParamSpec::exp("tone", "Tone", "tone", (1_000.0, 14_000.0, 7_500.0), "Hz"),
        HighCut => ParamSpec::exp("high_cut", "High cut", "tone", (2_000.0, 18_000.0, 18_000.0), "Hz"),
        // 0 is pure noise, 1 is pure metal.
        Metal => ParamSpec::lin("metal", "Metal", "tone", (0.0, 1.0, 0.0), ""),
    }
}

/// The stepped values of the oscillator shape parameters.
pub const OSC_SHAPES: &[&str] = &["sine", "triangle", "saw", "square"];
/// The stepped values of [`SynthParam::LfoShape`].
pub const LFO_SHAPES: &[&str] = &["sine", "triangle", "saw", "square", "random"];
/// The stepped values of [`SynthParam::LfoSync`]: "off" runs at `lfo_rate`,
/// the others lock one cycle to that stretch of the song.
pub const LFO_SYNCS: &[&str] = &[
    "off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T",
    "1/32",
];
/// Length of one LFO cycle in sixteenths for each of [`LFO_SYNCS`] after "off".
pub const LFO_SYNC_STEPS: [f64; 11] = [
    64.0,
    32.0,
    16.0,
    8.0,
    4.0,
    8.0 / 3.0,
    2.0,
    4.0 / 3.0,
    1.0,
    2.0 / 3.0,
    0.5,
];

track_params! {
    /// The polyphonic synth: two oscillators (the second can modulate the
    /// first), a low-pass filter with its own envelope, a loudness envelope
    /// and one LFO.
    pub enum SynthParam {
        Osc1Shape => ParamSpec::choice("osc1_shape", "Osc 1", "osc", OSC_SHAPES, 2),
        Osc1Level => ParamSpec::lin("osc1_level", "Osc 1 lvl", "osc", (0.0, 1.0, 1.0), ""),
        Osc2Shape => ParamSpec::choice("osc2_shape", "Osc 2", "osc", OSC_SHAPES, 0),
        Osc2Level => ParamSpec::lin("osc2_level", "Osc 2 lvl", "osc", (0.0, 1.0, 0.0), ""),
        // The second oscillator's pitch relative to the note.
        Osc2Semi => ParamSpec::steps("osc2_semi", "Osc 2 semi", "osc", (-24.0, 48.0, 0.0), "st"),
        Osc2Detune => ParamSpec::lin("osc2_detune", "Detune", "osc", (-50.0, 50.0, 0.0), "ct"),
        // How strongly the second oscillator bends the phase of the first.
        Fm => ParamSpec::lin("fm", "FM", "osc", (0.0, 12.0, 0.0), ""),
        // How much of that fades after each note starts: 0 none, 1 all of it.
        FmEnv => ParamSpec::lin("fm_env", "FM env", "osc", (0.0, 1.0, 0.0), ""),
        FmDecay => ParamSpec::exp("fm_decay", "FM decay", "osc", (0.01, 10.0, 1.0), "s"),
        Noise => ParamSpec::lin("noise", "Noise", "osc", (0.0, 1.0, 0.0), ""),
        // A struck partial: a sine well above the note that rings briefly
        // when it starts, like the tine of an electric piano or a bell.
        Tine => ParamSpec::lin("tine", "Tine", "osc", (0.0, 1.0, 0.0), ""),
        // How far above the note it sits. 36 is three octaves; a value that
        // is not an octave or a fifth sounds more like metal.
        TineSemi => ParamSpec::steps("tine_semi", "Tine semi", "osc", (0.0, 60.0, 36.0), "st"),
        TineDecay => ParamSpec::exp("tine_decay", "Tine decay", "osc", (0.01, 10.0, 0.6), "s"),

        Cutoff => ParamSpec::exp("cutoff", "Cutoff", "filter", (30.0, 18_000.0, 18_000.0), "Hz"),
        Resonance => ParamSpec::lin("resonance", "Reso", "filter", (0.0, 1.0, 0.1), ""),
        // How far the envelope moves the cutoff.
        FilterEnv => ParamSpec::lin("filter_env", "Env", "filter", (-4.0, 8.0, 0.0), "oct"),
        FilterAttack => ParamSpec::exp("filter_attack", "F attack", "filter", (0.001, 5.0, 0.001), "s"),
        FilterDecay => ParamSpec::exp("filter_decay", "F decay", "filter", (0.005, 10.0, 0.5), "s"),
        FilterSustain => ParamSpec::lin("filter_sustain", "F sustain", "filter", (0.0, 1.0, 0.0), ""),
        FilterRelease => ParamSpec::exp("filter_release", "F release", "filter", (0.005, 10.0, 0.5), "s"),
        // How much the cutoff follows the note: 1 keeps the tone the same
        // up and down the keyboard.
        FilterKey => ParamSpec::lin("filter_key", "Key", "filter", (0.0, 1.0, 0.0), ""),

        Attack => ParamSpec::exp("attack", "Attack", "amp", (0.001, 5.0, 0.003), "s"),
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.005, 10.0, 0.5), "s"),
        Sustain => ParamSpec::lin("sustain", "Sustain", "amp", (0.0, 1.0, 0.8), ""),
        Release => ParamSpec::exp("release", "Release", "amp", (0.005, 10.0, 0.2), "s"),
        // How much a note's velocity changes its brightness.
        VelTone => ParamSpec::lin("vel_tone", "Vel>Tone", "amp", (0.0, 1.0, 0.3), ""),

        LfoShape => ParamSpec::choice("lfo_shape", "Shape", "lfo", LFO_SHAPES, 0),
        LfoRate => ParamSpec::exp("lfo_rate", "Rate", "lfo", (0.02, 40.0, 5.0), "Hz"),
        LfoSync => ParamSpec::choice("lfo_sync", "Sync", "lfo", LFO_SYNCS, 0),
        LfoPitch => ParamSpec::lin("lfo_pitch", "Pitch", "lfo", (0.0, 12.0, 0.0), "st"),
        LfoFilter => ParamSpec::lin("lfo_filter", "Filter", "lfo", (-4.0, 4.0, 0.0), "oct"),
        LfoAmp => ParamSpec::lin("lfo_amp", "Amp", "lfo", (0.0, 1.0, 0.0), ""),
        LfoPan => ParamSpec::lin("lfo_pan", "Pan", "lfo", (0.0, 1.0, 0.0), ""),

        // How far the notes of a chord are placed apart from left to right.
        // The first note of a chord stays in the middle.
        Spread => ParamSpec::lin("spread", "Spread", "stereo", (0.0, 1.0, 0.0), ""),
        // A second, slowly wavering copy of the sound on each side: thicker
        // and wider.
        Chorus => ParamSpec::lin("chorus", "Chorus", "stereo", (0.0, 1.0, 0.0), ""),
        ChorusRate => ParamSpec::exp("chorus_rate", "Ch rate", "stereo", (0.1, 5.0, 0.6), "Hz"),
    }
}

/// The most parameters any kind of track has.
pub const MAX_TRACK_PARAMS: usize = SynthParam::COUNT;

const _: () = {
    assert!(KickParam::COUNT <= MAX_TRACK_PARAMS);
    assert!(SnareParam::COUNT <= MAX_TRACK_PARAMS);
    assert!(HatParam::COUNT <= MAX_TRACK_PARAMS);
};

/// What makes a track's sound.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Kick,
    Snare,
    Hat,
    Synth,
}

impl Kind {
    pub const ALL: [Kind; 4] = [Kind::Kick, Kind::Snare, Kind::Hat, Kind::Synth];

    /// The name used in patch files (`"for"`) and in `describe()`.
    pub fn name(self) -> &'static str {
        match self {
            Kind::Kick => "kick",
            Kind::Snare => "snare",
            Kind::Hat => "hat",
            Kind::Synth => "synth",
        }
    }

    pub fn from_name(name: &str) -> Option<Kind> {
        Self::ALL.into_iter().find(|kind| kind.name() == name)
    }

    /// Synth tracks play pitches and note lengths. The others are drums: one
    /// sound, played by velocity alone.
    pub fn is_synth(self) -> bool {
        self == Kind::Synth
    }

    pub fn specs(self) -> &'static [ParamSpec] {
        match self {
            Kind::Kick => KickParam::SPECS,
            Kind::Snare => SnareParam::SPECS,
            Kind::Hat => HatParam::SPECS,
            Kind::Synth => SynthParam::SPECS,
        }
    }

    pub fn param_index(self, name: &str) -> Option<usize> {
        self.specs().iter().position(|spec| spec.name == name)
    }
}

/// One track of the groovebox.
#[derive(Clone, Copy, Debug)]
pub struct TrackInfo {
    /// The name used in song files.
    pub id: &'static str,
    pub label: &'static str,
    pub kind: Kind,
    /// Where this track's defaults differ from its kind's: the sound it has
    /// before a song or a patch sets anything.
    pub defaults: &'static [(&'static str, f32)],
}

/// How many tracks there are. A track's position in [`TRACK_TABLE`] is its
/// index everywhere.
pub const TRACKS: usize = 6;

pub const KICK: usize = 0;
pub const SNARE: usize = 1;
pub const HAT: usize = 2;
pub const BASS: usize = 3;
pub const KEYS: usize = 4;
pub const LEAD: usize = 5;

/// The tracks, in order. To add one, add a row (and raise [`TRACKS`]).
///
/// The default sounds are the first prototype's: a punchy kick, a snappy
/// snare, a short hat, a plucked bass and a bright plucked lead. The keys
/// default to an electric piano.
pub const TRACK_TABLE: [TrackInfo; TRACKS] = [
    TrackInfo {
        id: "kick",
        label: "Kick",
        kind: Kind::Kick,
        defaults: &[("level", 0.9), ("vel_amp", 0.6)],
    },
    TrackInfo {
        id: "snare",
        label: "Snare",
        kind: Kind::Snare,
        defaults: &[("level", 0.5)],
    },
    TrackInfo {
        id: "hat",
        label: "Hat",
        kind: Kind::Hat,
        defaults: &[("level", 0.3), ("vel_amp", 0.9)],
    },
    TrackInfo {
        id: "bass",
        label: "Bass",
        kind: Kind::Synth,
        defaults: &[
            ("level", 0.5),
            ("duck", 0.5),
            ("osc2_level", 0.7),
            ("cutoff", 160.0),
            ("resonance", 0.25),
            ("filter_env", 3.4),
            ("filter_decay", 0.6),
            ("filter_release", 0.6),
            ("decay", 1.4),
            ("sustain", 0.0),
            ("release", 1.4),
        ],
    },
    TrackInfo {
        id: "keys",
        label: "Keys",
        kind: Kind::Synth,
        defaults: &[
            ("level", 0.3),
            ("duck", 0.2),
            ("reverb", 0.4),
            ("osc1_shape", 0.0),
            ("osc2_detune", 3.0),
            ("fm", 1.5),
            ("fm_env", 0.65),
            ("fm_decay", 2.0),
            ("tine", 0.5),
            ("tine_decay", 0.8),
            ("cutoff", 5_000.0),
            ("resonance", 0.0),
            ("filter_key", 0.4),
            ("attack", 0.002),
            ("decay", 3.5),
            ("sustain", 0.25),
            ("release", 0.4),
            ("vel_tone", 0.6),
            ("lfo_rate", 0.8),
            ("lfo_pan", 0.15),
            ("spread", 0.8),
            ("chorus", 0.45),
        ],
    },
    TrackInfo {
        id: "lead",
        label: "Lead",
        kind: Kind::Synth,
        defaults: &[
            ("level", 0.36),
            ("duck", 0.5),
            ("echo", 0.35),
            ("osc1_level", 0.5),
            ("osc2_shape", 2.0),
            ("osc2_level", 0.5),
            ("osc2_detune", 11.0),
            ("cutoff", 700.0),
            ("resonance", 0.3),
            ("filter_env", 3.0),
            ("filter_decay", 1.1),
            ("filter_release", 1.1),
            ("attack", 0.004),
            ("decay", 1.6),
            ("sustain", 0.0),
            ("release", 1.6),
        ],
    },
];

pub fn track_index(id: &str) -> Option<usize> {
    TRACK_TABLE.iter().position(|track| track.id == id)
}

/// The value parameter `param` of track `track` starts with.
pub fn track_default(track: usize, param: usize) -> f32 {
    let info = &TRACK_TABLE[track];
    let spec = &info.kind.specs()[param];
    info.defaults
        .iter()
        .find(|(name, _)| *name == spec.name)
        .map_or(spec.default, |(_, value)| *value)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn every_table() -> Vec<(&'static str, &'static [ParamSpec])> {
        let mut tables = vec![("global", GlobalParam::SPECS)];
        tables.extend(Kind::ALL.map(|kind| (kind.name(), kind.specs())));
        tables
    }

    #[test]
    fn every_parameter_is_well_formed() {
        for (table, specs) in every_table() {
            for (index, spec) in specs.iter().enumerate() {
                let name = spec.name;
                assert!(spec.min < spec.max, "{table}.{name}: empty range");
                assert!(
                    (spec.min..=spec.max).contains(&spec.default),
                    "{table}.{name}: default outside its range"
                );
                assert!(!spec.label.is_empty() && !spec.group.is_empty());
                assert!(
                    name.chars()
                        .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_'),
                    "{table}.{name}: names are lower_snake_case"
                );
                assert_eq!(
                    specs.iter().position(|other| other.name == name),
                    Some(index),
                    "{table}.{name}: defined twice"
                );
                match spec.curve {
                    Curve::Exponential => {
                        assert!(spec.min > 0.0, "{table}.{name}: exponential from zero");
                    }
                    Curve::Stepped => {
                        assert_eq!(spec.min.fract(), 0.0);
                        assert_eq!(spec.max.fract(), 0.0);
                        assert_eq!(spec.default.fract(), 0.0);
                        let values = (spec.max - spec.min) as usize + 1;
                        assert!(
                            spec.choices.is_empty() || spec.choices.len() == values,
                            "{table}.{name}: one choice per value"
                        );
                    }
                    Curve::Linear => {}
                }
                assert!(spec.curve == Curve::Stepped || spec.choices.is_empty());
            }
        }
    }

    #[test]
    fn every_kind_of_track_starts_with_the_mix_parameters() {
        for kind in Kind::ALL {
            let names: Vec<&str> = kind.specs()[..6].iter().map(|spec| spec.name).collect();
            assert_eq!(
                names,
                ["level", "pan", "echo", "reverb", "duck", "vel_amp"],
                "{}",
                kind.name()
            );
            assert_eq!(kind.param_index("level"), Some(mix::LEVEL));
            assert_eq!(kind.param_index("pan"), Some(mix::PAN));
            assert_eq!(kind.param_index("echo"), Some(mix::ECHO));
            assert_eq!(kind.param_index("reverb"), Some(mix::REVERB));
            assert_eq!(kind.param_index("duck"), Some(mix::DUCK));
            assert_eq!(kind.param_index("vel_amp"), Some(mix::VEL_AMP));
        }
    }

    #[test]
    fn enums_index_their_own_tables() {
        assert_eq!(GlobalParam::Cutoff.spec().name, "cutoff");
        assert_eq!(GlobalParam::TapeCrackle.index(), GlobalParam::COUNT - 1);
        assert_eq!(KickParam::Tone.spec().name, "tone");
        assert_eq!(SnareParam::NoiseHigh.spec().name, "noise_high");
        assert_eq!(HatParam::Metal.spec().name, "metal");
        assert_eq!(SynthParam::ChorusRate.index(), SynthParam::COUNT - 1);
        assert_eq!(SynthParam::Tine.spec().name, "tine");
        assert_eq!(SynthParam::LfoPan.spec().name, "lfo_pan");
        for (index, param) in GlobalParam::ALL.iter().copied().enumerate() {
            assert_eq!(param.index(), index);
            assert_eq!(GlobalParam::from_name(param.spec().name), Some(param));
        }
        assert_eq!(LFO_SYNC_STEPS.len(), LFO_SYNCS.len() - 1);
    }

    #[test]
    fn track_defaults_name_real_parameters_and_stay_in_range() {
        assert_eq!(
            TRACK_TABLE.map(|track| track.id),
            ["kick", "snare", "hat", "bass", "keys", "lead"]
        );
        for (index, track) in TRACK_TABLE.iter().enumerate() {
            assert_eq!(track_index(track.id), Some(index));
            for (name, value) in track.defaults {
                let param = track
                    .kind
                    .param_index(name)
                    .unwrap_or_else(|| panic!("{}: no parameter {name}", track.id));
                let spec = &track.kind.specs()[param];
                assert_eq!(spec.clamp(*value), *value, "{}.{name}", track.id);
                assert_eq!(track_default(index, param), *value);
            }
        }
    }
}
