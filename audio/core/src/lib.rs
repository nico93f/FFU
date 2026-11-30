//! The groovebox audio engine.
//!
//! Two halves share one [`Controls`]:
//!
//! - [`Engine`] lives on the audio thread and turns the controls into sound.
//!   Its [`Engine::render`] never allocates, locks or blocks.
//! - [`Controls`] is what every other thread holds. Setting a parameter or a
//!   step is a handful of atomic stores, and [`Controls::snapshot`] reads back
//!   what the engine is doing so visuals can follow it.
//!
//! Time is counted in samples, never in wall-clock time or game frames, so a
//! step lands on the same sample however the output is chopped into blocks.
//!
//! The signal path: eleven tracks (eight drums and three instances of one
//! polyphonic synth, see [`params::TRACK_TABLE`]) are mixed, each with its
//! own level, pan and sends to a shared echo and reverb. Then the whole mix
//! goes through the tape section, the held stutter, the whole-song effects
//! of the laptop (`deck`), a low-pass filter and a soft ceiling; and all of
//! it can be slowed down or stopped like a tape (`speed`). The riser
//! (`riser`), a sweep of noise into a drop, joins the mix before the tape,
//! with some of it in the room.
//!
//! Every knob is a named parameter described in [`params`]. [`song`] reads
//! the song and patch files that set them; the engine itself never touches
//! files.
//!
//! Each track loops a pattern of its own length from the top of the song. A
//! group of tracks can be handed new notes and every parameter to take over
//! exactly on a bar line ([`Controls::begin_handover`]), and an engine can
//! play to another engine's clock ([`Controls::follow`]). A song can be
//! sections played in order, each with patterns of its own, its own length,
//! mutes on bars and changes over time ([`arrangement`],
//! [`Controls::set_arrangement`]).

pub mod arrangement;
mod clock;
mod controls;
mod deck;
pub mod drive;
mod drums;
mod engine;
mod fill;
mod filter;
mod fx;
mod handover;
mod motion;
pub mod params;
mod reverb;
mod riser;
pub mod song;
mod speed;
mod synth;
mod tape;
pub mod voice_filter;
pub mod wav;
pub mod wavetable;

pub use arrangement::{
    BEAT_WORDS, CHANGES, Change, ENTRIES, FIXED_GLOBALS, SECTION_BARS, SECTIONS, SILENCE, Target,
};
pub use clock::CLOCKS;
pub use controls::{
    Controls, DRUM_PITCH, LIVE_QUEUE, MAX_NUDGE, MAX_REPEAT, MAX_STEPS, MAX_TUNE, NOTES_PER_STEP,
    Note, SONG_LENGTH, STEPS_PER_BAR, STEPS_PER_BEAT, Snapshot, drum_tune, track_param_index,
};
pub use deck::{DECK_AT_REST, DECK_VALUE_COUNT, DECK_VALUES};
pub use engine::Engine;
pub use handover::{HANDOVERS, HandoverId, HandoverState};
pub use params::{
    ClapParam, Curve, CymbalParam, DRUM_TRACKS, FIRST_SET, GlobalParam, HatParam, KickParam, Kind,
    LEFT, ParamSpec, RIGHT, SET, SETS, SIDES, STRIPS, SnareParam, SynthParam, TRACK_TABLE, TRACKS,
    TrackInfo, set_of, side_of, strip_of, strip_param, twin,
};
pub use synth::VOICES;
