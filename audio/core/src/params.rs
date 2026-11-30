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
                Mute => ParamSpec::choice("mute", "Mute", "mix", ON_OFF, 0),
                Swing => ParamSpec::lin("swing", "Swing", "feel", (-1.0, 1.0, 0.0), ""),
                Offset => ParamSpec::lin("offset", "Offset", "feel", (-0.5, 0.5, 0.0), "steps"),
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
    /// 1 silences the track: its output and its sends, and whatever it does
    /// to other tracks (the kick's ducking, the closed hat's choke).
    pub const MUTE: usize = 6;
    /// Added to the song's swing for this track. The sum is kept between 0
    /// and 1, so -1 always plays the track straight.
    pub const SWING: usize = 7;
    /// Moves everything the track plays from the pattern, in steps: below
    /// zero is early ("rushed"), above is late ("lazy").
    pub const OFFSET: usize = 8;
    /// How many parameters every kind of track starts with.
    pub const COUNT: usize = 9;

    /// The parameters that say where a track sits in the song rather than
    /// what it sounds like. A patch leaves them alone.
    pub const SONG_OWNED: [&str; 5] = ["pan", "duck", "mute", "swing", "offset"];
}

/// The values of a switch.
pub const ON_OFF: &[&str] = &["off", "on"];

/// The stepped values of [`GlobalParam::Fx`].
pub const FX_CHOICES: &[&str] = &["off", "stutter"];

params! {
    /// Parameters of the whole song: transport, master bus, effects.
    pub enum GlobalParam {
        Tempo => ParamSpec::lin("tempo", "Tempo", "song", (20.0, 300.0, 120.0), "BPM"),
        // 0 is straight, 1 delays every second sixteenth to the last triplet.
        Swing => ParamSpec::lin("swing", "Swing", "song", (0.0, 1.0, 0.0), ""),
        // Pattern length in sixteenths, up to `MAX_STEPS` (eight bars). The
        // engine loops any length; the game offers whole bars.
        Length => ParamSpec::steps("length", "Length", "song", (1.0, 128.0, 16.0), "steps"),
        Volume => ParamSpec::lin("volume", "Volume", "master", (0.0, 1.0, 0.85), ""),
        // The low-pass filter over the whole mix.
        Cutoff => ParamSpec::exp("cutoff", "Filter", "master", (60.0, 18_000.0, 18_000.0), "Hz"),
        Resonance => ParamSpec::lin("resonance", "Reso", "master", (0.0, 1.0, 0.2), ""),
        // The held effect. While on, the output stutters on a short loop of
        // what was just playing.
        Fx => ParamSpec::choice("fx", "FX", "perform", FX_CHOICES, 0),
        // Held as well. While on, the end of every bar is played as a drum
        // fill instead of what the pattern has there.
        Fill => ParamSpec::choice("fill", "Fill", "perform", ON_OFF, 0),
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
        // How many steps before the bar line a held fill takes over.
        FillLength => ParamSpec::steps("fill_length", "Fill len", "live", (1.0, 16.0, 8.0), "steps"),
        // How fast a held roll repeats.
        RollRate => ParamSpec::choice("roll_rate", "Roll", "live", ROLL_RATES, 3),
        // The whole-song effects the laptop holds (see `deck.rs` and
        // `speed.rs`), played like `fx` and never saved with a song. Bass
        // only, highs only and the crusher go as far as they are turned.
        Lows => ParamSpec::lin("lows", "Lows", "perform", (0.0, 1.0, 0.0), ""),
        Highs => ParamSpec::lin("highs", "Highs", "perform", (0.0, 1.0, 0.0), ""),
        Crush => ParamSpec::lin("crush", "Crush", "perform", (0.0, 1.0, 0.0), ""),
        // The music chopped into sixteenths, on and off on a sixteenth.
        Gate => ParamSpec::choice("gate", "Gate", "perform", ON_OFF, 0),
        // What plays while it is held is thrown into a ping-pong echo.
        Throw => ParamSpec::choice("throw", "Echo", "perform", ON_OFF, 0),
        // A beat of the music caught in a cloud that holds still.
        Freeze => ParamSpec::choice("freeze", "Freeze", "perform", ON_OFF, 0),
        // The record flung backwards; the music is back on the next beat.
        Rewind => ParamSpec::choice("rewind", "Rewind", "perform", ON_OFF, 0),
        // The whole song slower, pitch and tempo, down to half speed.
        Slow => ParamSpec::lin("slow", "Slow", "perform", (0.0, 1.0, 0.0), ""),
        // The tape stops, and gets going again.
        Stop => ParamSpec::choice("stop", "Stop", "perform", ON_OFF, 0),
        // The riser (see `riser.rs`): a sweep of noise, with a pitch under
        // it, as far up as this is turned; 0 is none. A section sweeps it up
        // over the bars before a drop (iteration 14, package C). Played, as
        // the laptop's effects are, and never saved as the song's own.
        Riser => ParamSpec::lin("riser", "Riser", "perform", (0.0, 1.0, 0.0), ""),
        // The stage's strips: one for each part of each set of tracks (see
        // [`STRIPS`] and [`strip_of`]), so one for each instrument on the
        // stage (iteration 7, packages C and J), played like the laptop's
        // effects and never saved with a song. Each is a fader (1 is as the
        // song has it, the gain is its square), a mute, a filter (below 0 a
        // low-pass closing, above 0 a high-pass opening, 0 not there at all),
        // and sends to the echo and to the reverb on top of the tracks' own.
        Drums1Fader => ParamSpec::lin("drums1_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Drums1Mute => ParamSpec::choice("drums1_mute", "Mute", "strip", ON_OFF, 0),
        Drums1Filter => ParamSpec::lin("drums1_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Drums1Echo => ParamSpec::lin("drums1_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Drums1Space => ParamSpec::lin("drums1_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Drums2Fader => ParamSpec::lin("drums2_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Drums2Mute => ParamSpec::choice("drums2_mute", "Mute", "strip", ON_OFF, 0),
        Drums2Filter => ParamSpec::lin("drums2_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Drums2Echo => ParamSpec::lin("drums2_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Drums2Space => ParamSpec::lin("drums2_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Drums3Fader => ParamSpec::lin("drums3_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Drums3Mute => ParamSpec::choice("drums3_mute", "Mute", "strip", ON_OFF, 0),
        Drums3Filter => ParamSpec::lin("drums3_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Drums3Echo => ParamSpec::lin("drums3_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Drums3Space => ParamSpec::lin("drums3_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Drums4Fader => ParamSpec::lin("drums4_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Drums4Mute => ParamSpec::choice("drums4_mute", "Mute", "strip", ON_OFF, 0),
        Drums4Filter => ParamSpec::lin("drums4_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Drums4Echo => ParamSpec::lin("drums4_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Drums4Space => ParamSpec::lin("drums4_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Bass1Fader => ParamSpec::lin("bass1_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Bass1Mute => ParamSpec::choice("bass1_mute", "Mute", "strip", ON_OFF, 0),
        Bass1Filter => ParamSpec::lin("bass1_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Bass1Echo => ParamSpec::lin("bass1_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Bass1Space => ParamSpec::lin("bass1_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Bass2Fader => ParamSpec::lin("bass2_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Bass2Mute => ParamSpec::choice("bass2_mute", "Mute", "strip", ON_OFF, 0),
        Bass2Filter => ParamSpec::lin("bass2_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Bass2Echo => ParamSpec::lin("bass2_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Bass2Space => ParamSpec::lin("bass2_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Bass3Fader => ParamSpec::lin("bass3_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Bass3Mute => ParamSpec::choice("bass3_mute", "Mute", "strip", ON_OFF, 0),
        Bass3Filter => ParamSpec::lin("bass3_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Bass3Echo => ParamSpec::lin("bass3_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Bass3Space => ParamSpec::lin("bass3_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Bass4Fader => ParamSpec::lin("bass4_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Bass4Mute => ParamSpec::choice("bass4_mute", "Mute", "strip", ON_OFF, 0),
        Bass4Filter => ParamSpec::lin("bass4_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Bass4Echo => ParamSpec::lin("bass4_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Bass4Space => ParamSpec::lin("bass4_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Keys1Fader => ParamSpec::lin("keys1_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Keys1Mute => ParamSpec::choice("keys1_mute", "Mute", "strip", ON_OFF, 0),
        Keys1Filter => ParamSpec::lin("keys1_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Keys1Echo => ParamSpec::lin("keys1_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Keys1Space => ParamSpec::lin("keys1_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Keys2Fader => ParamSpec::lin("keys2_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Keys2Mute => ParamSpec::choice("keys2_mute", "Mute", "strip", ON_OFF, 0),
        Keys2Filter => ParamSpec::lin("keys2_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Keys2Echo => ParamSpec::lin("keys2_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Keys2Space => ParamSpec::lin("keys2_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Keys3Fader => ParamSpec::lin("keys3_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Keys3Mute => ParamSpec::choice("keys3_mute", "Mute", "strip", ON_OFF, 0),
        Keys3Filter => ParamSpec::lin("keys3_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Keys3Echo => ParamSpec::lin("keys3_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Keys3Space => ParamSpec::lin("keys3_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Keys4Fader => ParamSpec::lin("keys4_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Keys4Mute => ParamSpec::choice("keys4_mute", "Mute", "strip", ON_OFF, 0),
        Keys4Filter => ParamSpec::lin("keys4_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Keys4Echo => ParamSpec::lin("keys4_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Keys4Space => ParamSpec::lin("keys4_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Lead1Fader => ParamSpec::lin("lead1_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Lead1Mute => ParamSpec::choice("lead1_mute", "Mute", "strip", ON_OFF, 0),
        Lead1Filter => ParamSpec::lin("lead1_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Lead1Echo => ParamSpec::lin("lead1_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Lead1Space => ParamSpec::lin("lead1_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Lead2Fader => ParamSpec::lin("lead2_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Lead2Mute => ParamSpec::choice("lead2_mute", "Mute", "strip", ON_OFF, 0),
        Lead2Filter => ParamSpec::lin("lead2_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Lead2Echo => ParamSpec::lin("lead2_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Lead2Space => ParamSpec::lin("lead2_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Lead3Fader => ParamSpec::lin("lead3_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Lead3Mute => ParamSpec::choice("lead3_mute", "Mute", "strip", ON_OFF, 0),
        Lead3Filter => ParamSpec::lin("lead3_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Lead3Echo => ParamSpec::lin("lead3_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Lead3Space => ParamSpec::lin("lead3_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        Lead4Fader => ParamSpec::lin("lead4_fader", "Fader", "strip", (0.0, 1.0, 1.0), ""),
        Lead4Mute => ParamSpec::choice("lead4_mute", "Mute", "strip", ON_OFF, 0),
        Lead4Filter => ParamSpec::lin("lead4_filter", "Filter", "strip", (-1.0, 1.0, 0.0), ""),
        Lead4Echo => ParamSpec::lin("lead4_echo", "Echo", "strip", (0.0, 1.0, 0.0), ""),
        Lead4Space => ParamSpec::lin("lead4_space", "Space", "strip", (0.0, 1.0, 0.0), ""),
        // Which side of the stage is heard (iteration 7, package J): the
        // tracks of the other side play in time all along, silent. A change
        // lands on the next bar line, or at once while `side_lands` is "now"
        // or the transport is stopped. Played, never saved with a song.
        Side => ParamSpec::choice("side", "Side heard", "strip", SIDES, 1),
        SideLands => ParamSpec::choice("side_lands", "Side lands", "strip", SIDE_LANDINGS, 0),
    }
}

/// The stage has a strip for each part of each set of tracks, in this
/// order: the drums of every set, then the bass of every set, the keys, the
/// lead. A strip's parameters are the five `{name}_fader`, `_mute`,
/// `_filter`, `_echo` and `_space` above, in that order, from
/// [`GlobalParam::Drums1Fader`] on.
pub const STRIPS: [&str; 16] = [
    "drums1", "drums2", "drums3", "drums4", "bass1", "bass2", "bass3", "bass4", "keys1", "keys2",
    "keys3", "keys4", "lead1", "lead2", "lead3", "lead4",
];
/// The sides of the stage, as [`GlobalParam::Side`] names them: a track is on
/// the right if its set is even (the first set, which every song plays, and
/// the third), on the left if it is odd ([`side_of`]).
pub const SIDES: &[&str] = &["left", "right"];
pub const LEFT: usize = 0;
pub const RIGHT: usize = 1;
/// How a change of [`GlobalParam::Side`] lands: on the next bar line, or at
/// once.
pub const SIDE_LANDINGS: &[&str] = &["bar", "now"];
/// How many parameters each strip has, and where each is among them.
pub mod strip {
    pub const FADER: usize = 0;
    pub const MUTE: usize = 1;
    pub const FILTER: usize = 2;
    pub const ECHO: usize = 3;
    pub const SPACE: usize = 4;
    pub const COUNT: usize = 5;
}

/// The global parameter `which` (one of [`strip`]'s) of a strip.
pub const fn strip_param(strip: usize, which: usize) -> usize {
    GlobalParam::Drums1Fader.index() + strip * strip::COUNT + which
}

/// The stepped values of [`GlobalParam::RollRate`].
pub const ROLL_RATES: &[&str] = &[
    "1/4", "1/8", "1/8T", "1/16", "1/16T", "1/32", "1/32T", "1/64",
];
/// The time between two hits of a roll, in sixteenths, for each of
/// [`ROLL_RATES`].
pub const ROLL_RATE_STEPS: [f64; 8] = [4.0, 2.0, 4.0 / 3.0, 1.0, 2.0 / 3.0, 0.5, 1.0 / 3.0, 0.25];

track_params! {
    /// A sine that drops in pitch, with an optional click and saturation.
    /// Tuned low it is a kick, higher a tom.
    pub enum KickParam {
        // The pitch the kick settles on.
        Pitch => ParamSpec::exp("pitch", "Pitch", "pitch", (25.0, 400.0, 46.0), "Hz"),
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
    /// A pitched body under a burst of filtered noise: a snare, or with
    /// other settings a rim, a conga, a clave or a shaker.
    pub enum SnareParam {
        Pitch => ParamSpec::exp("pitch", "Pitch", "body", (80.0, 3_000.0, 185.0), "Hz"),
        Sweep => ParamSpec::lin("sweep", "Sweep", "body", (0.0, 24.0, 10.0), "st"),
        SweepTime => ParamSpec::exp("sweep_time", "Sweep T", "body", (0.005, 0.5, 0.14), "s"),
        Body => ParamSpec::lin("body", "Body", "body", (0.0, 1.0, 0.6), ""),
        BodyDecay => ParamSpec::exp("body_decay", "Body D", "body", (0.02, 1.0, 0.35), "s"),
        Noise => ParamSpec::lin("noise", "Noise", "noise", (0.0, 1.0, 0.7), ""),
        NoiseDecay => ParamSpec::exp("noise_decay", "Noise D", "noise", (0.02, 2.0, 0.6), "s"),
        // The noise is kept between these two.
        NoiseLow => ParamSpec::exp("noise_low", "Low cut", "noise", (200.0, 10_000.0, 1_800.0), "Hz"),
        NoiseHigh => ParamSpec::exp("noise_high", "High cut", "noise", (1_000.0, 18_000.0, 18_000.0), "Hz"),
        // How much of the noise is jingles instead (iteration 16, package
        // D): resonances the noise rings each time they clash, a tambourine
        // or sleigh bells. At 0 the noise is as it always was.
        Jingle => ParamSpec::lin("jingle", "Jingle", "jingle", (0.0, 1.0, 0.0), ""),
        // Where the jingles ring: the larger of two sizes of jingle; the
        // other rings higher, the frame lower.
        JingleHz => ParamSpec::exp("jingle_hz", "Jingle Hz", "jingle", (1_500.0, 12_000.0, 5_600.0), "Hz"),
        // How long the jingles go on clashing after the strike, fewer and
        // softer (0: only the strike).
        Shake => ParamSpec::lin("shake", "Shake", "jingle", (0.0, 0.4, 0.0), "s"),
    }
}

track_params! {
    /// A tick of noise, or of a metallic cluster of square waves. Short it
    /// is a closed hat, longer an open one, long and metallic a cymbal.
    pub enum HatParam {
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.01, 6.0, 0.2), "s"),
        // Everything below this is removed.
        Tone => ParamSpec::exp("tone", "Tone", "tone", (1_000.0, 14_000.0, 7_500.0), "Hz"),
        HighCut => ParamSpec::exp("high_cut", "High cut", "tone", (2_000.0, 18_000.0, 18_000.0), "Hz"),
        // 0 is pure noise, 1 is pure metal.
        Metal => ParamSpec::lin("metal", "Metal", "tone", (0.0, 1.0, 0.0), ""),
    }
}

track_params! {
    /// The hat's sound left to ring (its four knobs first, in the same
    /// places: at the defaults of the rest it is exactly the hat), and what a
    /// ride or a crash has beyond it: the ring of the struck metal, the
    /// stick's tick, a wash that blooms after the stick and darkens as it
    /// fades. See `drums::Cymbal`.
    pub enum CymbalParam {
        // The wash: how long it rings, and the band it is kept to.
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.01, 6.0, 0.2), "s"),
        Tone => ParamSpec::exp("tone", "Tone", "tone", (1_000.0, 14_000.0, 7_500.0), "Hz"),
        HighCut => ParamSpec::exp("high_cut", "High cut", "tone", (2_000.0, 18_000.0, 18_000.0), "Hz"),
        Metal => ParamSpec::lin("metal", "Metal", "tone", (0.0, 1.0, 0.0), ""),
        // The ring of the struck metal: a cluster of partials that do not
        // line up, each beating slowly against a twin, the higher ones
        // dying sooner. Low it is a bell, high a ride's ping.
        Ping => ParamSpec::lin("ping", "Ping", "ping", (0.0, 1.0, 0.0), ""),
        // Where the ping's main partial sits; the others spread from under
        // half of it to three times it.
        PingPitch => ParamSpec::exp("ping_pitch", "Ping Hz", "ping", (300.0, 8_000.0, 3_000.0), "Hz"),
        // How long the main partial rings, to fall by 60 dB.
        PingDecay => ParamSpec::exp("ping_decay", "Ping D", "ping", (0.1, 10.0, 3.0), "s"),
        // The stick: a short click of noise on the front.
        Tick => ParamSpec::lin("tick", "Tick", "strike", (0.0, 1.0, 0.0), ""),
        // How long the wash takes to bloom after the strike (0 is at once),
        // and the tick is spread over as long: a brush's bristles land over
        // a moment, a stick's all at once.
        Swell => ParamSpec::lin("swell", "Swell", "strike", (0.0, 0.25, 0.0), "s"),
        // How much darker the wash grows as it fades: its highs die first.
        Darken => ParamSpec::lin("darken", "Darken", "strike", (0.0, 1.0, 0.0), ""),
    }
}

track_params! {
    /// A hand clap: a few quick bursts of noise through a band-pass filter,
    /// the last one ringing out.
    pub enum ClapParam {
        // The middle of the band the noise is kept to.
        Tone => ParamSpec::exp("tone", "Tone", "tone", (400.0, 6_000.0, 1_200.0), "Hz"),
        // How narrow that band is.
        Sharp => ParamSpec::lin("sharp", "Sharp", "tone", (0.0, 1.0, 0.45), ""),
        // How many bursts there are, the tail included.
        Bursts => ParamSpec::steps("bursts", "Bursts", "amp", (1.0, 6.0, 4.0), ""),
        // The time from one burst to the next.
        Spread => ParamSpec::exp("spread", "Spread", "amp", (0.003, 0.04, 0.011), "s"),
        // How long the last burst rings.
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.03, 2.0, 0.3), "s"),
    }
}

/// The stepped values of the oscillator shape parameters. The last reads
/// the track's wavetable (see [`SynthParam::WaveTable`]).
pub const OSC_SHAPES: &[&str] = &["sine", "triangle", "saw", "square", "wavetable"];
/// The value of an oscillator shape parameter that plays the wavetable.
pub const WAVETABLE_SHAPE: u8 = 4;
/// The stepped values of [`SynthParam::WaveTable`]: the wavetables the
/// engine makes for itself (see `wavetable.rs`, which builds them in this
/// order). Each is a row of single-cycle frames that `wave_position` moves
/// through, from 0 at the first to 1 at the last.
pub const WAVETABLES: &[&str] = &[
    "basic", "pulse", "sync", "bend", "reso", "fold", "fm", "growl", "vowels", "organ", "chip",
    "crush", "comb", "drift",
];
/// The stepped values of [`SynthParam::Osc2Table`] (iteration 16, package
/// C): the table the second oscillator reads when its wave is the
/// wavetable, "same" (the track's, `wave_table`) or one of [`WAVETABLES`].
pub const OSC2_TABLES: &[&str] = &[
    "same", "basic", "pulse", "sync", "bend", "reso", "fold", "fm", "growl", "vowels", "organ",
    "chip", "crush", "comb", "drift",
];
/// The stepped values of [`SynthParam::SubOctave`] and
/// [`SynthParam::SubShape`]: how far under the note the sub oscillator
/// sounds, and its wave.
pub const SUB_OCTAVES: &[&str] = &["1 down", "2 down"];
pub const SUB_SHAPES: &[&str] = &["sine", "square"];
/// The most copies a unison stacks on one note: the first oscillator's
/// (`wave_unison`, any wave since iteration 16's package C) and the
/// second's (`osc2_unison`).
pub const MAX_UNISON: usize = 8;
/// The stepped values of [`SynthParam::LfoShape`] (and of the wavetable's
/// LFO and the second LFO): the random one holds a value a cycle, the smooth
/// random one (iteration 16, package B) glides from one to the next.
pub const LFO_SHAPES: &[&str] = &[
    "sine",
    "triangle",
    "saw",
    "square",
    "random",
    "smooth random",
];
/// The stepped values of [`SynthParam::LfoSync`]: "off" runs at `lfo_rate`,
/// the others lock one cycle to that stretch of the song. The slow ones
/// came last (iteration 16, package B), so that a song file's numbers for
/// the others still mean what they did.
pub const LFO_SYNCS: &[&str] = &[
    "off", "4 bars", "2 bars", "1 bar", "1/2", "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T",
    "1/32", "8 bars", "16 bars", "32 bars",
];
/// The stepped values of [`SynthParam::LfoTrigger`] and `lfo2_trigger`: an
/// LFO that runs on by itself, one for the track (and, locked to the song,
/// in step with its bars), or one for each voice that starts again, at its
/// phase, with every note.
pub const LFO_TRIGGERS: &[&str] = &["free", "each note"];
/// How many routes the modulation matrix has (`mod1_source` ...).
pub const MOD_SLOTS: usize = 4;
/// What a route of the modulation matrix takes its movement from
/// (`mod1_source` ...): nothing; the two LFOs (-1 to 1, after their delay
/// and fade); the second envelope and the filter's (0 to 1); the note's
/// velocity (0 to 1); its key (0 at middle C, 1 four octaves up); a random
/// number drawn for each note (-1 to 1).
pub const MOD_SOURCES: &[&str] = &[
    "off",
    "lfo 1",
    "lfo 2",
    "env 2",
    "filter env",
    "velocity",
    "key",
    "random",
];
/// What a route moves (`mod1_target` ...), each voice by itself, and how
/// far it moves it at an amount of 1 with its source at 1 (`MOD_SPANS`, in
/// `MOD_UNITS`): the pitch of both oscillators, the second's alone, the
/// cutoff (the vowel on the vowel filter), the resonance, the voice's level
/// (by its share: 1 doubles it, -1 silences it), its place left to right,
/// the wavetable's position, and how far LFO 1 moves what it moves (its four
/// TO knobs; by its share, like the level).
///
/// Iteration 16, package C added three at the end (so a song file's numbers
/// keep their meaning): the first oscillator's pitch alone (24 semitones),
/// the sub oscillator's level (added to its knob, the whole of it at 1), and
/// how far apart the copies of both unisons are (added to their DETUNE
/// knobs, 50 cents at 1).
pub const MOD_TARGETS: &[&str] = &[
    "pitch",
    "osc 2 pitch",
    "cutoff",
    "resonance",
    "level",
    "pan",
    "wave position",
    "lfo 1 depth",
    "osc 1 pitch",
    "sub level",
    "unison detune",
];
pub const MOD_SPANS: [f32; 11] = [24.0, 24.0, 8.0, 1.0, 1.0, 1.0, 1.0, 1.0, 24.0, 1.0, 50.0];
pub const MOD_UNITS: [&str; 11] = ["st", "st", "oct", "", "", "", "", "", "st", "", "ct"];
/// What a synth track reports of the newest voice's modulation, in order
/// (`Synth::motion`, `get_state()["motion"]`): where each LFO is in its
/// cycle (0 to 1, its start phase in it) and how far its delay and fade let
/// it reach (0 to 1); the second envelope; and what the matrix adds to each
/// of [`MOD_TARGETS`], in its units, the LFO's own routes not counted.
pub const MOTION_VALUES: &[&str] = &[
    "lfo1_phase",
    "lfo1_reach",
    "lfo2_phase",
    "lfo2_reach",
    "env2",
    "pitch",
    "osc2_pitch",
    "cutoff",
    "resonance",
    "level",
    "pan",
    "wave_position",
    "lfo1_depth",
    "osc1_pitch",
    "sub_level",
    "unison_detune",
];
pub const MOTION_COUNT: usize = 16;
/// The stepped values of [`SynthParam::FilterType`]: the low pass every
/// synth track always had, a high pass, a band pass, a notch, and a formant
/// filter that makes the voice say a vowel (see `voice_filter.rs`).
pub const FILTER_TYPES: &[&str] = &["low pass", "high pass", "band pass", "notch", "vowel"];
/// The value of [`SynthParam::FilterType`] that is the vowel filter.
pub const VOWEL_FILTER: u8 = 4;
/// The stepped values of [`SynthParam::FilterSlope`].
pub const FILTER_SLOPES: &[&str] = &["12 dB", "24 dB"];
/// The stepped values of [`SynthParam::DriveShape`] (see `drive.rs`).
pub const DRIVE_SHAPES: &[&str] = &["soft", "hard", "fold"];
/// The stepped values of [`SynthParam::DrivePlace`].
pub const DRIVE_PLACES: &[&str] = &["before filter", "after filter"];
/// Length of one LFO cycle in sixteenths for each of [`LFO_SYNCS`] after "off".
pub const LFO_SYNC_STEPS: [f64; 14] = [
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
    128.0,
    256.0,
    512.0,
];

track_params! {
    /// The polyphonic synth: two oscillators (the second can modulate the
    /// first), a low-pass filter with its own envelope, a loudness envelope
    /// and one LFO.
    pub enum SynthParam {
        Osc1Shape => ParamSpec::choice("osc1_shape", "Osc 1", "osc", OSC_SHAPES, 2),
        Osc1Level => ParamSpec::lin("osc1_level", "Osc 1 lvl", "osc", (0.0, 1.0, 1.0), ""),
        // The first oscillator's own pitch relative to the note, as the
        // second has (iteration 16, package C): in semitones, and finely in
        // cents. The sub and the tine stay with the note.
        Osc1Semi => ParamSpec::steps("osc1_semi", "Osc 1 semi", "osc", (-24.0, 48.0, 0.0), "st"),
        Osc1Detune => ParamSpec::lin("osc1_detune", "Osc 1 fine", "osc", (-50.0, 50.0, 0.0), "ct"),
        Osc2Shape => ParamSpec::choice("osc2_shape", "Osc 2", "osc", OSC_SHAPES, 0),
        Osc2Level => ParamSpec::lin("osc2_level", "Osc 2 lvl", "osc", (0.0, 1.0, 0.0), ""),
        // The second oscillator's pitch relative to the note.
        Osc2Semi => ParamSpec::steps("osc2_semi", "Osc 2 semi", "osc", (-24.0, 48.0, 0.0), "st"),
        Osc2Detune => ParamSpec::lin("osc2_detune", "Detune", "osc", (-50.0, 50.0, 0.0), "ct"),
        // Copies of the second oscillator stacked on each note, whatever its
        // wave, detuned apart and spread across the stereo field, as the
        // first's (`wave_unison`, `wave_detune`, `wave_width`). Iteration
        // 16, package C.
        Osc2Unison => ParamSpec::steps("osc2_unison", "Osc 2 uni", "osc", (1.0, 8.0, 1.0), ""),
        Osc2UnisonDetune => ParamSpec::lin("osc2_unison_detune", "Uni detune", "osc", (0.0, 100.0, 20.0), "ct"),
        Osc2UnisonWidth => ParamSpec::lin("osc2_unison_width", "Uni width", "osc", (0.0, 1.0, 0.6), ""),
        // The table the second oscillator reads when its wave is the
        // wavetable: the track's (`wave_table`), or one of its own, at the
        // same position.
        Osc2Table => ParamSpec::choice("osc2_table", "Osc 2 table", "osc", OSC2_TABLES, 0),
        // A sub oscillator under every note: a sine or a square an octave or
        // two down, at this level (0 is none), into the filter with the two
        // oscillators. It follows the note, not the first oscillator's own
        // pitch, and is never stacked.
        SubLevel => ParamSpec::lin("sub_level", "Sub", "osc", (0.0, 1.0, 0.0), ""),
        SubOctave => ParamSpec::choice("sub_octave", "Sub oct", "osc", SUB_OCTAVES, 0),
        SubShape => ParamSpec::choice("sub_shape", "Sub wave", "osc", SUB_SHAPES, 0),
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
        // How long a note takes to slide from the note before it, when it
        // starts while that one is still held (a tie in the pattern, or
        // keys played legato). 0 never slides. For lines, not chords.
        Glide => ParamSpec::lin("glide", "Glide", "osc", (0.0, 1.0, 0.0), "s"),

        // The wavetable: heard where `osc1_shape` or `osc2_shape` is
        // "wavetable", and nothing at all otherwise. Both oscillators read
        // the same table at the same position.
        WaveTable => ParamSpec::choice("wave_table", "Table", "wave", WAVETABLES, 0),
        // Where in the table the frame is read: 0 the first, 1 the last.
        // The four amounts below are added to it, and the sum is kept
        // between 0 and 1.
        WavePosition => ParamSpec::lin("wave_position", "Position", "wave", (0.0, 1.0, 0.0), ""),
        // How much further into the table a harder note reaches: at the
        // hardest the position is as set, softer notes sit back by up to
        // this much (or forward, below zero).
        WaveVel => ParamSpec::lin("wave_vel", "Vel>Pos", "wave", (-1.0, 1.0, 0.0), ""),
        // How far the position's own envelope moves it at its peak.
        WaveEnv => ParamSpec::lin("wave_env", "Env>Pos", "wave", (-1.0, 1.0, 0.0), ""),
        // How far the position's own LFO moves it: from where it is up by
        // this much (down, below zero) and back, every cycle.
        WaveLfo => ParamSpec::lin("wave_lfo", "LFO>Pos", "wave", (-1.0, 1.0, 0.0), ""),
        // Iteration 16, package C: how far the position follows the key,
        // added to it as the matrix's key source would be (0 at middle C, all
        // of this four octaves up: below zero a higher note reads further
        // back, so a bright table does not turn shrill up the keyboard); and
        // whether the position snaps to the nearest of the table's frames
        // (a chip's duty jumping from one pulse width to the next, never a
        // blend of two).
        WaveKey => ParamSpec::lin("wave_key", "Key>Pos", "wave", (-1.0, 1.0, 0.0), ""),
        WaveSnap => ParamSpec::choice("wave_snap", "Snap", "wave", ON_OFF, 0),
        // Copies of the first oscillator stacked on each note, detuned
        // apart: 1 is a single one. Its wave the wavetable (as since N3) or,
        // since iteration 16's package C, any wave: a supersaw from a saw.
        WaveUnison => ParamSpec::steps("wave_unison", "Unison", "wave", (1.0, 8.0, 1.0), ""),
        // How far the outermost copies are from the note, either way.
        WaveDetune => ParamSpec::lin("wave_detune", "Detune", "wave", (0.0, 100.0, 20.0), "ct"),
        // How far the copies are spread from left to right: 0 keeps them
        // all in the middle.
        WaveWidth => ParamSpec::lin("wave_width", "Width", "wave", (0.0, 1.0, 0.6), ""),
        // The position's envelope, started by each note like the others.
        // Every envelope waits `..._delay` before it rises, and holds at its
        // top for `..._hold` before it falls (iteration 16, package B; 0,
        // as they always were, is neither).
        WaveDelay => ParamSpec::lin("wave_delay", "Delay", "wave env", (0.0, 4.0, 0.0), "s"),
        WaveAttack => ParamSpec::exp("wave_attack", "Attack", "wave env", (0.001, 5.0, 0.001), "s"),
        WaveHold => ParamSpec::lin("wave_hold", "Hold", "wave env", (0.0, 4.0, 0.0), "s"),
        WaveDecay => ParamSpec::exp("wave_decay", "Decay", "wave env", (0.005, 10.0, 0.8), "s"),
        WaveSustain => ParamSpec::lin("wave_sustain", "Sustain", "wave env", (0.0, 1.0, 0.0), ""),
        WaveRelease => ParamSpec::exp("wave_release", "Release", "wave env", (0.005, 10.0, 0.5), "s"),
        // The position's LFO: one for the track, locked to the song by
        // `wave_lfo_sync` like the other.
        WaveLfoShape => ParamSpec::choice("wave_lfo_shape", "Shape", "wave lfo", LFO_SHAPES, 0),
        WaveLfoRate => ParamSpec::exp("wave_lfo_rate", "Rate", "wave lfo", (0.02, 40.0, 0.5), "Hz"),
        WaveLfoSync => ParamSpec::choice("wave_lfo_sync", "Sync", "wave lfo", LFO_SYNCS, 0),

        Cutoff => ParamSpec::exp("cutoff", "Cutoff", "filter", (30.0, 18_000.0, 18_000.0), "Hz"),
        Resonance => ParamSpec::lin("resonance", "Reso", "filter", (0.0, 1.0, 0.1), ""),
        // How far the envelope moves the cutoff.
        FilterEnv => ParamSpec::lin("filter_env", "Env", "filter", (-4.0, 8.0, 0.0), "oct"),
        FilterDelay => ParamSpec::lin("filter_delay", "F delay", "filter", (0.0, 4.0, 0.0), "s"),
        FilterAttack => ParamSpec::exp("filter_attack", "F attack", "filter", (0.001, 5.0, 0.001), "s"),
        FilterHold => ParamSpec::lin("filter_hold", "F hold", "filter", (0.0, 4.0, 0.0), "s"),
        FilterDecay => ParamSpec::exp("filter_decay", "F decay", "filter", (0.005, 10.0, 0.5), "s"),
        FilterSustain => ParamSpec::lin("filter_sustain", "F sustain", "filter", (0.0, 1.0, 0.0), ""),
        FilterRelease => ParamSpec::exp("filter_release", "F release", "filter", (0.005, 10.0, 0.5), "s"),
        // How much the cutoff follows the note: 1 keeps the tone the same
        // up and down the keyboard.
        FilterKey => ParamSpec::lin("filter_key", "Key", "filter", (0.0, 1.0, 0.0), ""),
        // How much the envelope's reach follows the note's velocity
        // (iteration 16, package B): at 1 the hardest note's envelope goes
        // as far as `filter_env` says and the softest's hardly at all; 0
        // the same for all.
        FilterVel => ParamSpec::lin("filter_vel", "Vel>Env", "filter", (0.0, 1.0, 0.0), ""),
        // The 303's accent: a note at least as hard as `accent_from` hits
        // the filter's envelope harder (by up to three octaves more) and
        // shorter (its decay down to a quarter), as far as this is turned.
        // 0 is no accent.
        Accent => ParamSpec::lin("accent", "Accent", "filter", (0.0, 1.0, 0.0), ""),
        AccentFrom => ParamSpec::steps("accent_from", "Accent at", "filter", (1.0, 127.0, 100.0), ""),
        // What kind of filter it is (`FILTER_TYPES`). The low pass at 12 dB
        // is the synth as it always was. On the vowel filter the cutoff's
        // knob goes through the vowels, A at its foot to U at its top,
        // evenly along its travel (the envelope, the LFO and the velocity
        // move it as they move a cutoff); the resonance makes the formants
        // narrower; and the key tracking moves the formants with the note
        // (at 0 they stay where a voice's are, whatever note is played).
        FilterType => ParamSpec::choice("filter_type", "Type", "filter", FILTER_TYPES, 0),
        // How steep the low, high and band pass and the notch are: 12 or
        // 24 dB an octave. The vowel filter has no slope.
        FilterSlope => ParamSpec::choice("filter_slope", "Slope", "filter", FILTER_SLOPES, 0),

        // A voice driven into a curve that bends it (`DRIVE_SHAPES`), on its
        // way into the filter or out of it: 0 leaves it alone; turned up, it
        // is pushed harder into the curve, from all but clean to +30 dB
        // into it, and brought back to about the level it went in at, so the
        // knob changes how dirty it is more than how loud.
        Drive => ParamSpec::lin("drive", "Drive", "drive", (0.0, 1.0, 0.0), ""),
        DriveShape => ParamSpec::choice("drive_shape", "Shape", "drive", DRIVE_SHAPES, 0),
        DrivePlace => ParamSpec::choice("drive_place", "Place", "drive", DRIVE_PLACES, 1),

        AmpDelay => ParamSpec::lin("amp_delay", "Delay", "amp", (0.0, 4.0, 0.0), "s"),
        Attack => ParamSpec::exp("attack", "Attack", "amp", (0.001, 5.0, 0.003), "s"),
        AmpHold => ParamSpec::lin("amp_hold", "Hold", "amp", (0.0, 4.0, 0.0), "s"),
        Decay => ParamSpec::exp("decay", "Decay", "amp", (0.005, 10.0, 0.5), "s"),
        Sustain => ParamSpec::lin("sustain", "Sustain", "amp", (0.0, 1.0, 0.8), ""),
        Release => ParamSpec::exp("release", "Release", "amp", (0.005, 10.0, 0.2), "s"),
        // How much a note's velocity changes its brightness.
        VelTone => ParamSpec::lin("vel_tone", "Vel>Tone", "amp", (0.0, 1.0, 0.3), ""),

        LfoShape => ParamSpec::choice("lfo_shape", "Shape", "lfo", LFO_SHAPES, 0),
        LfoRate => ParamSpec::exp("lfo_rate", "Rate", "lfo", (0.02, 40.0, 5.0), "Hz"),
        LfoSync => ParamSpec::choice("lfo_sync", "Sync", "lfo", LFO_SYNCS, 0),
        // Iteration 16, package B: one LFO for the track, or one for each
        // voice that starts again with each note (`LFO_TRIGGERS`); where in
        // its cycle it starts (with the song's bars, locked to them and
        // free), in degrees; and, with each note, how long it waits before
        // it moves anything and how long it then takes to reach as far as
        // its knobs say (a vibrato that comes in). With a delay or a fade
        // each voice has its own reach, even of a free LFO.
        LfoTrigger => ParamSpec::choice("lfo_trigger", "Trigger", "lfo", LFO_TRIGGERS, 0),
        LfoPhase => ParamSpec::lin("lfo_phase", "Phase", "lfo", (0.0, 360.0, 0.0), "deg"),
        LfoDelay => ParamSpec::lin("lfo_delay", "Delay", "lfo", (0.0, 4.0, 0.0), "s"),
        LfoFade => ParamSpec::lin("lfo_fade", "Fade in", "lfo", (0.0, 8.0, 0.0), "s"),
        LfoPitch => ParamSpec::lin("lfo_pitch", "Pitch", "lfo", (0.0, 12.0, 0.0), "st"),
        LfoFilter => ParamSpec::lin("lfo_filter", "Filter", "lfo", (-4.0, 4.0, 0.0), "oct"),
        LfoAmp => ParamSpec::lin("lfo_amp", "Amp", "lfo", (0.0, 1.0, 0.0), ""),
        LfoPan => ParamSpec::lin("lfo_pan", "Pan", "lfo", (0.0, 1.0, 0.0), ""),

        // The second LFO (iteration 16, package B): the first's knobs but for
        // what it moves, which is whatever the matrix routes it to.
        Lfo2Shape => ParamSpec::choice("lfo2_shape", "Shape", "lfo 2", LFO_SHAPES, 0),
        Lfo2Rate => ParamSpec::exp("lfo2_rate", "Rate", "lfo 2", (0.02, 40.0, 1.0), "Hz"),
        Lfo2Sync => ParamSpec::choice("lfo2_sync", "Sync", "lfo 2", LFO_SYNCS, 0),
        Lfo2Trigger => ParamSpec::choice("lfo2_trigger", "Trigger", "lfo 2", LFO_TRIGGERS, 0),
        Lfo2Phase => ParamSpec::lin("lfo2_phase", "Phase", "lfo 2", (0.0, 360.0, 0.0), "deg"),
        Lfo2Delay => ParamSpec::lin("lfo2_delay", "Delay", "lfo 2", (0.0, 4.0, 0.0), "s"),
        Lfo2Fade => ParamSpec::lin("lfo2_fade", "Fade in", "lfo 2", (0.0, 8.0, 0.0), "s"),

        // The second envelope, started by each note like the others, moving
        // whatever the matrix routes it to.
        Env2Delay => ParamSpec::lin("env2_delay", "Delay", "env 2", (0.0, 4.0, 0.0), "s"),
        Env2Attack => ParamSpec::exp("env2_attack", "Attack", "env 2", (0.001, 10.0, 0.001), "s"),
        Env2Hold => ParamSpec::lin("env2_hold", "Hold", "env 2", (0.0, 4.0, 0.0), "s"),
        Env2Decay => ParamSpec::exp("env2_decay", "Decay", "env 2", (0.005, 10.0, 0.8), "s"),
        Env2Sustain => ParamSpec::lin("env2_sustain", "Sustain", "env 2", (0.0, 1.0, 0.0), ""),
        Env2Release => ParamSpec::exp("env2_release", "Release", "env 2", (0.005, 10.0, 0.5), "s"),

        // The modulation matrix: `MOD_SLOTS` routes, each from a source
        // (`MOD_SOURCES`) to something of each voice (`MOD_TARGETS`) by an
        // amount, -1 to 1 of that target's span (`MOD_SPANS`). A route with
        // no source or no amount does nothing.
        Mod1Source => ParamSpec::choice("mod1_source", "Source", "mod", MOD_SOURCES, 0),
        Mod1Target => ParamSpec::choice("mod1_target", "To", "mod", MOD_TARGETS, 2),
        Mod1Amount => ParamSpec::lin("mod1_amount", "Amount", "mod", (-1.0, 1.0, 0.0), ""),
        Mod2Source => ParamSpec::choice("mod2_source", "Source", "mod", MOD_SOURCES, 0),
        Mod2Target => ParamSpec::choice("mod2_target", "To", "mod", MOD_TARGETS, 2),
        Mod2Amount => ParamSpec::lin("mod2_amount", "Amount", "mod", (-1.0, 1.0, 0.0), ""),
        Mod3Source => ParamSpec::choice("mod3_source", "Source", "mod", MOD_SOURCES, 0),
        Mod3Target => ParamSpec::choice("mod3_target", "To", "mod", MOD_TARGETS, 2),
        Mod3Amount => ParamSpec::lin("mod3_amount", "Amount", "mod", (-1.0, 1.0, 0.0), ""),
        Mod4Source => ParamSpec::choice("mod4_source", "Source", "mod", MOD_SOURCES, 0),
        Mod4Target => ParamSpec::choice("mod4_target", "To", "mod", MOD_TARGETS, 2),
        Mod4Amount => ParamSpec::lin("mod4_amount", "Amount", "mod", (-1.0, 1.0, 0.0), ""),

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
    assert!(CymbalParam::COUNT <= MAX_TRACK_PARAMS);
    assert!(ClapParam::COUNT <= MAX_TRACK_PARAMS);
    assert!(KickParam::Pitch.index() == mix::COUNT);
    // The cymbal is the hat with more: the hat reads its four from the same
    // places.
    assert!(CymbalParam::Decay.index() == HatParam::Decay.index());
    assert!(CymbalParam::Tone.index() == HatParam::Tone.index());
    assert!(CymbalParam::HighCut.index() == HatParam::HighCut.index());
    assert!(CymbalParam::Metal.index() == HatParam::Metal.index());
    // The matrix: a span and a unit for every target, the slots' knobs in
    // threes from the first's, and a name for every value reported.
    assert!(MOD_SPANS.len() == MOD_TARGETS.len());
    assert!(MOD_UNITS.len() == MOD_TARGETS.len());
    assert!(MOTION_VALUES.len() == MOTION_COUNT);
    assert!(SynthParam::Mod4Amount.index() == SynthParam::Mod1Source.index() + 3 * MOD_SLOTS - 1);
};

/// The `mod{N}_source` knob of slot `slot` (0 to `MOD_SLOTS - 1`); its
/// target and amount follow it.
pub const fn mod_source(slot: usize) -> usize {
    SynthParam::Mod1Source.index() + 3 * slot
}

/// What a track is: the family its patches belong to. Every drum voice is
/// a kind of its own, so a tom is offered tom sounds; several of them are
/// made by the same generator (see [`Kind::specs`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Kick,
    Snare,
    Clap,
    Hat,
    OpenHat,
    Tom,
    Perc,
    Cymbal,
    Synth,
}

impl Kind {
    pub const ALL: [Kind; 9] = [
        Kind::Kick,
        Kind::Snare,
        Kind::Clap,
        Kind::Hat,
        Kind::OpenHat,
        Kind::Tom,
        Kind::Perc,
        Kind::Cymbal,
        Kind::Synth,
    ];

    /// The name used in patch files (`"for"`) and in `describe()`.
    pub fn name(self) -> &'static str {
        match self {
            Kind::Kick => "kick",
            Kind::Snare => "snare",
            Kind::Clap => "clap",
            Kind::Hat => "hat",
            Kind::OpenHat => "open_hat",
            Kind::Tom => "tom",
            Kind::Perc => "perc",
            Kind::Cymbal => "cymbal",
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

    /// The parameters of the kind. A tom is the kick's generator tuned
    /// higher, an open hat is the hat's left to ring, and the percussion
    /// voice is the snare's, so those share a table. The cymbal is the hat's
    /// with more (its ping, tick, swell and darkening).
    pub fn specs(self) -> &'static [ParamSpec] {
        match self {
            Kind::Kick | Kind::Tom => KickParam::SPECS,
            Kind::Snare | Kind::Perc => SnareParam::SPECS,
            Kind::Clap => ClapParam::SPECS,
            Kind::Hat | Kind::OpenHat => HatParam::SPECS,
            Kind::Cymbal => CymbalParam::SPECS,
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
    /// A colour for the track's lights, as red, green and blue from 0 to 1.
    /// The engine does nothing with it: it is here so that whatever shows
    /// the tracks needs no list of its own.
    pub color: [f32; 3],
    /// The C at the bottom of the two octaves a synth track mostly plays
    /// in: where a view of it should start. Drums ignore pitch and say 60.
    pub home_pitch: u8,
    /// Starts the track's noise. Each track has its own, written out here
    /// so that a track sounds the same whatever is added around it.
    pub seed: u32,
    /// The track this one cuts off whenever it plays, by id.
    pub chokes: Option<&'static str>,
    /// Whether its hits push down the tracks that have `duck` turned up.
    pub ducks: bool,
    /// Where this track's defaults differ from its kind's: the sound it has
    /// before a song or a patch sets anything.
    pub defaults: &'static [(&'static str, f32)],
}

impl TrackInfo {
    const fn drum(
        id: &'static str,
        label: &'static str,
        kind: Kind,
        color: [f32; 3],
        seed: u32,
        defaults: &'static [(&'static str, f32)],
    ) -> Self {
        Self {
            id,
            label,
            kind,
            color,
            home_pitch: 60,
            seed,
            chokes: None,
            ducks: false,
            defaults,
        }
    }

    const fn synth(
        id: &'static str,
        label: &'static str,
        color: [f32; 3],
        home_pitch: u8,
        seed: u32,
        defaults: &'static [(&'static str, f32)],
    ) -> Self {
        Self {
            id,
            label,
            kind: Kind::Synth,
            color,
            home_pitch,
            seed,
            chokes: None,
            ducks: false,
            defaults,
        }
    }
}

/// The seed of the `number`th synth track. (The three synths were tracks 3
/// to 5 before the drums grew to eight, and keep the noise they had.)
const fn synth_seed(number: u32) -> u32 {
    0x6C8E_9CF5 ^ (number + 1).wrapping_mul(0x9E37_79B9)
}

/// The tracks come in sets: nine drums, then the bass, the keys and the
/// lead. A song of the studio's, and every song file there was before the
/// stage, plays the first set. The stage has two sides (iteration 7, package
/// J), each with a drum machine, a bass, a keys and a lead keyboard, a second
/// drum machine and a second keyboard: the right side plays the first set
/// and the third set's drums and keys, the left the second set and the
/// fourth's. The other sets are twins of the first. (The drums were eight
/// until iteration 16's package D gave every set a second cymbal.)
pub const SET: usize = 12;
pub const SETS: usize = 4;
/// How many tracks there are. A track's position in [`TRACK_TABLE`] is its
/// index everywhere.
pub const TRACKS: usize = SET * SETS;
/// The drums come first in each set.
pub const DRUM_TRACKS: usize = 9;

/// Which set a track is in, from 0.
pub const fn set_of(track: usize) -> usize {
    track / SET
}

/// The same track in the next set (round to the first after the last): the
/// kick's is the second kick. Going round them all from any track visits
/// every set's.
pub const fn twin(track: usize) -> usize {
    (track + SET) % TRACKS
}

/// The side of the stage a track is on ([`LEFT`] or [`RIGHT`]): the first
/// and third sets are the right's, the second and fourth the left's.
pub const fn side_of(track: usize) -> usize {
    if set_of(track).is_multiple_of(2) {
        RIGHT
    } else {
        LEFT
    }
}

/// The strip a track plays through (see [`STRIPS`]): the eight drums of a
/// set together, each synth on its own.
pub const fn strip_of(track: usize) -> usize {
    let at = track % SET;
    let part = if at < DRUM_TRACKS {
        0
    } else {
        at - DRUM_TRACKS + 1
    };
    part * SETS + set_of(track)
}

pub const KICK: usize = 0;
pub const SNARE: usize = 1;
pub const CLAP: usize = 2;
pub const HAT: usize = 3;
pub const OPEN_HAT: usize = 4;
pub const TOM: usize = 5;
pub const PERC: usize = 6;
pub const CYMBAL: usize = 7;
/// The second cymbal (iteration 16, package D): a ride beside a crash.
pub const CYMBAL_B: usize = 8;
pub const BASS: usize = 9;
pub const KEYS: usize = 10;
pub const LEAD: usize = 11;

/// The tracks, in order: the first set, then its twins. To add one to a
/// set, add a row to [`FIRST_SET`] and its twins to [`TRACK_TABLE`] (and
/// raise [`SET`]).
pub const TRACK_TABLE: [TrackInfo; TRACKS] = [
    FIRST_SET[0],
    FIRST_SET[1],
    FIRST_SET[2],
    FIRST_SET[3],
    FIRST_SET[4],
    FIRST_SET[5],
    FIRST_SET[6],
    FIRST_SET[7],
    FIRST_SET[8],
    FIRST_SET[9],
    FIRST_SET[10],
    FIRST_SET[11],
    of_set(FIRST_SET[0], 1, "kick_2", "Kick 2", None),
    of_set(FIRST_SET[1], 1, "snare_2", "Snare 2", None),
    of_set(FIRST_SET[2], 1, "clap_2", "Clap 2", None),
    of_set(FIRST_SET[3], 1, "hat_2", "Hat 2", Some("open_hat_2")),
    of_set(FIRST_SET[4], 1, "open_hat_2", "Open hat 2", None),
    of_set(FIRST_SET[5], 1, "tom_2", "Tom 2", None),
    of_set(FIRST_SET[6], 1, "perc_2", "Perc 2", None),
    of_set(FIRST_SET[7], 1, "cymbal_2", "Cymbal 2", None),
    of_set(FIRST_SET[8], 1, "cymbal_b_2", "Cymbal B 2", None),
    of_set(FIRST_SET[9], 1, "bass_2", "Bass 2", None),
    of_set(FIRST_SET[10], 1, "keys_2", "Keys 2", None),
    of_set(FIRST_SET[11], 1, "lead_2", "Lead 2", None),
    of_set(FIRST_SET[0], 2, "kick_3", "Kick 3", None),
    of_set(FIRST_SET[1], 2, "snare_3", "Snare 3", None),
    of_set(FIRST_SET[2], 2, "clap_3", "Clap 3", None),
    of_set(FIRST_SET[3], 2, "hat_3", "Hat 3", Some("open_hat_3")),
    of_set(FIRST_SET[4], 2, "open_hat_3", "Open hat 3", None),
    of_set(FIRST_SET[5], 2, "tom_3", "Tom 3", None),
    of_set(FIRST_SET[6], 2, "perc_3", "Perc 3", None),
    of_set(FIRST_SET[7], 2, "cymbal_3", "Cymbal 3", None),
    of_set(FIRST_SET[8], 2, "cymbal_b_3", "Cymbal B 3", None),
    of_set(FIRST_SET[9], 2, "bass_3", "Bass 3", None),
    of_set(SECOND_KEYS, 2, "keys_3", "Keys 3", None),
    of_set(FIRST_SET[11], 2, "lead_3", "Lead 3", None),
    of_set(FIRST_SET[0], 3, "kick_4", "Kick 4", None),
    of_set(FIRST_SET[1], 3, "snare_4", "Snare 4", None),
    of_set(FIRST_SET[2], 3, "clap_4", "Clap 4", None),
    of_set(FIRST_SET[3], 3, "hat_4", "Hat 4", Some("open_hat_4")),
    of_set(FIRST_SET[4], 3, "open_hat_4", "Open hat 4", None),
    of_set(FIRST_SET[5], 3, "tom_4", "Tom 4", None),
    of_set(FIRST_SET[6], 3, "perc_4", "Perc 4", None),
    of_set(FIRST_SET[7], 3, "cymbal_4", "Cymbal 4", None),
    of_set(FIRST_SET[8], 3, "cymbal_b_4", "Cymbal B 4", None),
    of_set(FIRST_SET[9], 3, "bass_4", "Bass 4", None),
    of_set(SECOND_KEYS, 3, "keys_4", "Keys 4", None),
    of_set(FIRST_SET[11], 3, "lead_4", "Lead 4", None),
];

/// A track of another set than the first: the same sound to begin with as
/// its twin in the first (and the same kick ducking, the hat choking its own
/// set's open hat), a noise of its own, and a lighter colour of the same.
/// The second set's are as they were before there were more.
const fn of_set(
    first: TrackInfo,
    set: u32,
    id: &'static str,
    label: &'static str,
    chokes: Option<&'static str>,
) -> TrackInfo {
    let [red, green, blue] = first.color;
    let light = match set {
        1 => 0.35,
        2 => 0.18,
        _ => 0.55,
    };
    let seed = if set == 1 {
        first.seed.rotate_left(11) ^ 0x7F4A_7C15
    } else {
        first.seed.rotate_left(11 * set) ^ 0x7F4A_7C15_u32.wrapping_mul(set)
    };
    TrackInfo {
        id,
        label,
        chokes,
        color: [
            red + (1.0 - red) * light,
            green + (1.0 - green) * light,
            blue + (1.0 - blue) * light,
        ],
        seed,
        ..first
    }
}

/// The first set of tracks, in order.
///
/// The default sounds of the kick, snare, hat, bass and lead are the first
/// prototype's: a punchy kick, a snappy snare, a short hat, a plucked bass
/// and a bright plucked lead. The keys default to an electric piano. The
/// other drums default to the sounds that go with those: together the first
/// eight are the "Punchy" kit, and the second cymbal is a ride.
pub const FIRST_SET: [TrackInfo; SET] = [
    TrackInfo {
        ducks: true,
        ..TrackInfo::drum(
            "kick",
            "Kick",
            Kind::Kick,
            [1.0, 0.36, 0.3],
            0x51ED_270B,
            &[("level", 0.9), ("vel_amp", 0.6)],
        )
    },
    TrackInfo::drum(
        "snare",
        "Snare",
        Kind::Snare,
        [1.0, 0.75, 0.25],
        0x9E37_79B9,
        &[("level", 0.5)],
    ),
    TrackInfo::drum(
        "clap",
        "Clap",
        Kind::Clap,
        [1.0, 0.45, 0.75],
        0x3C6E_F372,
        &[("level", 0.32), ("reverb", 0.1)],
    ),
    TrackInfo {
        chokes: Some("open_hat"),
        ..TrackInfo::drum(
            "hat",
            "Hat",
            Kind::Hat,
            [0.95, 0.95, 0.6],
            0x2545_F491,
            &[("level", 0.3), ("vel_amp", 0.9)],
        )
    },
    TrackInfo::drum(
        "open_hat",
        "Open hat",
        Kind::OpenHat,
        [0.7, 0.95, 0.35],
        0xA54F_F53A,
        &[
            ("level", 0.3),
            ("vel_amp", 0.9),
            ("decay", 0.9),
            ("tone", 6_800.0),
            ("metal", 0.25),
        ],
    ),
    TrackInfo::drum(
        "tom",
        "Tom",
        Kind::Tom,
        [1.0, 0.55, 0.2],
        0x510E_527F,
        &[
            ("level", 0.6),
            ("pitch", 110.0),
            ("sweep", 9.0),
            ("sweep_time", 0.09),
            ("decay", 0.55),
            ("drive", 0.1),
            ("click", 0.15),
            ("tone", 6_000.0),
        ],
    ),
    TrackInfo::drum(
        "perc",
        "Perc",
        Kind::Perc,
        [0.35, 0.9, 0.45],
        0x1F83_D9AB,
        &[
            ("level", 0.4),
            ("pitch", 320.0),
            ("sweep", 4.0),
            ("sweep_time", 0.03),
            ("body", 0.9),
            ("body_decay", 0.22),
            ("noise", 0.12),
            ("noise_decay", 0.04),
            ("noise_low", 1_500.0),
            ("noise_high", 8_000.0),
        ],
    ),
    TrackInfo::drum(
        "cymbal",
        "Cymbal",
        Kind::Cymbal,
        [0.55, 0.85, 1.0],
        0x5BE0_CD19,
        &[
            ("level", 0.28),
            ("reverb", 0.1),
            ("decay", 2.2),
            ("tone", 4_500.0),
            ("high_cut", 16_000.0),
            ("metal", 0.6),
        ],
    ),
    // The second cymbal (iteration 16, package D): a ride to begin with, as
    // the first is a crash, so that a loop can have both. The same kind as
    // the first, so it is offered every cymbal sound.
    TrackInfo::drum(
        "cymbal_b",
        "Cymbal B",
        Kind::Cymbal,
        [0.75, 0.62, 1.0],
        0x1A2B_3C4D,
        &[
            ("level", 0.3),
            ("reverb", 0.1),
            ("decay", 1.2),
            ("tone", 5_000.0),
            ("high_cut", 14_000.0),
            ("metal", 0.85),
        ],
    ),
    TrackInfo::synth(
        "bass",
        "Bass",
        [0.35, 0.6, 1.0],
        24,
        synth_seed(3),
        &[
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
    ),
    TrackInfo::synth(
        "keys",
        "Keys",
        [0.3, 0.9, 0.75],
        48,
        synth_seed(4),
        &[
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
    ),
    TrackInfo::synth(
        "lead",
        "Lead",
        [0.85, 0.4, 1.0],
        60,
        synth_seed(5),
        &[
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
    ),
];

/// The keys of the third and fourth sets are the stage's second keyboards'
/// (iteration 7, package J: any synth part) and the studio's SYNTH 4's
/// (`keys_3`, iteration 15, package D2): the keys' sound to begin with and
/// a colour of their own, gold, so that SYNTH 4 does not look like SYNTH 2
/// (the keys) beside it, nor its row on the studio laptop's ARRANGE like
/// the keys' row. Only the colour differs from the keys': they sound as
/// they always did.
const SECOND_KEYS: TrackInfo = TrackInfo {
    color: [1.0, 0.76, 0.18],
    ..FIRST_SET[KEYS]
};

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
            let names: Vec<&str> = kind.specs()[..mix::COUNT]
                .iter()
                .map(|spec| spec.name)
                .collect();
            assert_eq!(
                names,
                [
                    "level", "pan", "echo", "reverb", "duck", "vel_amp", "mute", "swing", "offset"
                ],
                "{}",
                kind.name()
            );
            assert_eq!(kind.param_index("level"), Some(mix::LEVEL));
            assert_eq!(kind.param_index("pan"), Some(mix::PAN));
            assert_eq!(kind.param_index("echo"), Some(mix::ECHO));
            assert_eq!(kind.param_index("reverb"), Some(mix::REVERB));
            assert_eq!(kind.param_index("duck"), Some(mix::DUCK));
            assert_eq!(kind.param_index("vel_amp"), Some(mix::VEL_AMP));
            assert_eq!(kind.param_index("mute"), Some(mix::MUTE));
            assert_eq!(kind.param_index("swing"), Some(mix::SWING));
            assert_eq!(kind.param_index("offset"), Some(mix::OFFSET));
            for name in mix::SONG_OWNED {
                assert!(
                    kind.param_index(name)
                        .is_some_and(|index| index < mix::COUNT)
                );
            }
        }
    }

    #[test]
    fn enums_index_their_own_tables() {
        assert_eq!(GlobalParam::Cutoff.spec().name, "cutoff");
        assert_eq!(GlobalParam::Lead4Space.index(), GlobalParam::COUNT - 3);
        assert_eq!(GlobalParam::SideLands.index(), GlobalParam::COUNT - 1);
        for (strip, name) in STRIPS.iter().enumerate() {
            for (which, word) in ["fader", "mute", "filter", "echo", "space"]
                .iter()
                .enumerate()
            {
                let param = GlobalParam::ALL[strip_param(strip, which)];
                assert_eq!(param.spec().name, format!("{name}_{word}"));
                assert_eq!(param.spec().group, "strip");
            }
        }
        assert_eq!(GlobalParam::Fill.spec().name, "fill");
        assert_eq!(ClapParam::Decay.spec().name, "decay");
        assert_eq!(ROLL_RATE_STEPS.len(), ROLL_RATES.len());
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
        // The second oscillator's tables are "same" and then the tables.
        assert_eq!(OSC2_TABLES[0], "same");
        assert_eq!(&OSC2_TABLES[1..], WAVETABLES);
        // The targets of iteration 16's package C came after the first eight.
        assert_eq!(MOD_TARGETS[7], "lfo 1 depth");
        assert_eq!(MOTION_VALUES[5 + 8], "osc1_pitch");
    }

    #[test]
    fn track_defaults_name_real_parameters_and_stay_in_range() {
        assert_eq!(
            TRACK_TABLE[..SET]
                .iter()
                .map(|track| track.id)
                .collect::<Vec<_>>(),
            [
                "kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b",
                "bass", "keys", "lead"
            ]
        );
        // Then the other sets, each with its number: `kick_2`... `lead_4`.
        for (index, track) in TRACK_TABLE.iter().enumerate().skip(SET) {
            let named = format!("{}_{}", TRACK_TABLE[index % SET].id, index / SET + 1);
            assert_eq!(track.id, named);
        }
        for (index, track) in TRACK_TABLE.iter().enumerate() {
            assert_eq!(track_index(track.id), Some(index));
            assert_eq!(
                track.kind.is_synth(),
                index % SET >= DRUM_TRACKS,
                "{}",
                track.id
            );
            let other = &TRACK_TABLE[twin(index)];
            // Going round the sets comes back to the track.
            let round = (0..SETS).fold(index, |at, _| twin(at));
            assert_eq!(round, index);
            assert_eq!(other.kind, track.kind);
            assert_eq!(other.ducks, track.ducks);
            assert_eq!(other.defaults.len(), track.defaults.len());
            assert_eq!(strip_of(index) % SETS, set_of(index));
            assert_eq!(strip_of(index) / SETS, strip_of(twin(index)) / SETS);
            assert!(track.color.iter().all(|part| (0.0..=1.0).contains(part)));
            assert_ne!(track.seed, 0, "{}: a seed of zero makes no noise", track.id);
            let same_seed = TRACK_TABLE.iter().filter(|other| other.seed == track.seed);
            assert_eq!(same_seed.count(), 1, "{}: its own seed", track.id);
            if let Some(choked) = track.chokes {
                assert!(
                    track_index(choked).is_some(),
                    "{} chokes {choked}",
                    track.id
                );
            }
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
