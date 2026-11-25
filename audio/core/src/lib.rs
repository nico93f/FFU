//! The groovebox audio engine.
//!
//! Two halves share one [`Controls`]:
//!
//! - [`Engine`] lives on the audio thread and turns the controls into sound.
//!   Its [`Engine::render`] never allocates, locks or blocks.
//! - [`Controls`] is what every other thread holds. Setting a parameter or a
//!   step is a single atomic store, and [`Controls::snapshot`] reads back what
//!   the engine is doing so visuals can follow it.
//!
//! Time is counted in samples, never in wall-clock time or game frames, so a
//! step lands on the same sample however the output is chopped into blocks.
//!
//! The signal path: five voices (kick, snare, hat, bass, lead) are mixed, the
//! lead feeds a stereo echo, the held stutter can take over the mix, and a
//! low-pass filter and a soft ceiling sit over everything.

mod controls;
mod engine;
mod filter;
mod fx;
mod voices;
pub mod wav;

pub use controls::{Controls, Param, REST, STEPS, STEPS_PER_BEAT, Snapshot, Track};
pub use engine::Engine;
