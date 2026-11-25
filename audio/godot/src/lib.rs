//! Godot binding for the groovebox engine.
//!
//! `GrooveboxStream` is an `AudioStream` that game code creates, hands to an
//! `AudioStreamPlayer` and then controls. When the player starts, Godot asks
//! the stream for a playback object and calls its `mix` on the audio thread,
//! which is where the engine renders.
//!
//! The two sides share nothing but `groovebox_core::Controls` (all atomics),
//! so game code never waits on the audio thread and the audio thread never
//! waits on game code.

use std::sync::Arc;

use godot::classes::native::AudioFrame;
use godot::classes::{
    AudioServer, AudioStream, AudioStreamPlayback, IAudioStream, IAudioStreamPlayback,
};
use godot::meta::conv::RawPtr;
use godot::prelude::*;
use groovebox_core::{Controls, Engine, Param, REST, Track};

struct GrooveboxExtension;

#[gdextension]
unsafe impl ExtensionLibrary for GrooveboxExtension {}

#[derive(GodotClass)]
#[class(base=AudioStream)]
struct GrooveboxStream {
    controls: Arc<Controls>,
    base: Base<AudioStream>,
}

#[godot_api]
impl IAudioStream for GrooveboxStream {
    fn init(base: Base<AudioStream>) -> Self {
        Self {
            controls: Arc::new(Controls::new()),
            base,
        }
    }

    fn instantiate_playback(&self) -> Option<Gd<AudioStreamPlayback>> {
        let sample_rate = AudioServer::singleton().get_mix_rate();
        let engine = Engine::new(sample_rate, Arc::clone(&self.controls));
        let playback = Gd::from_init_fn(|base| GrooveboxPlayback {
            engine,
            active: false,
            base,
        });
        Some(playback.upcast())
    }

    fn get_stream_name(&self) -> GString {
        "Groovebox".into()
    }

    /// Zero means "no fixed length".
    fn get_length(&self) -> f64 {
        0.0
    }

    /// One engine, one voice: playing it twice at once makes no sense.
    fn is_monophonic(&self) -> bool {
        true
    }
}

#[godot_api]
impl GrooveboxStream {
    /// Starts or stops the sequencer. The `AudioStreamPlayer` must be playing
    /// too: it is what pulls audio out of the engine.
    #[func]
    fn set_playing(&self, playing: bool) {
        self.controls.set_playing(playing);
    }

    #[func]
    fn is_playing(&self) -> bool {
        self.controls.is_playing()
    }

    #[func]
    fn set_tempo(&self, bpm: f32) {
        self.controls.set_tempo(bpm);
    }

    #[func]
    fn get_tempo(&self) -> f32 {
        self.controls.tempo()
    }

    /// Sets one step of a track's pattern. Tracks are numbered 0 kick,
    /// 1 snare, 2 hat, 3 bass, 4 lead. `note` is -1 for a rest; drum tracks
    /// hit on any other value, bass and lead play it as a MIDI note number.
    /// Unknown tracks and steps are ignored.
    #[func]
    fn set_step(&self, track: i32, step: i32, note: i32) {
        if let (Some(track), Ok(step)) = (track_from(track), usize::try_from(step)) {
            self.controls.set_step(track, step, u8::try_from(note).ok());
        }
    }

    /// Plays a track once, now, whether or not the sequencer is running.
    #[func]
    fn trigger(&self, track: i32, note: i32) {
        if let (Some(track), Ok(note)) = (track_from(track), u8::try_from(note)) {
            self.controls.trigger(track, note);
        }
    }

    #[func]
    fn get_track_count(&self) -> i32 {
        Track::COUNT as i32
    }

    /// Returns false if there is no parameter with that name.
    #[func]
    fn set_param(&self, name: GString, value: f32) -> bool {
        match Param::from_name(&name.to_string()) {
            Some(param) => {
                self.controls.set_param(param, value);
                true
            }
            None => false,
        }
    }

    /// Returns NaN if there is no parameter with that name.
    #[func]
    fn get_param(&self, name: GString) -> f32 {
        Param::from_name(&name.to_string()).map_or(f32::NAN, |param| self.controls.param(param))
    }

    #[func]
    fn get_param_names(&self) -> PackedStringArray {
        Param::ALL
            .iter()
            .map(|param| GString::from(param.name()))
            .collect()
    }

    /// What the engine was doing at the end of the last block it mixed:
    /// `playing`, `step` (-1 while stopped), `beat_phase`, `levels` (one
    /// envelope per track, 0 to 1), `notes` (the MIDI note each track last
    /// played, -1 if none yet), `cutoff` in Hz, `fx` (0 to 1),
    /// `frames_rendered`, `block_frames`.
    #[func]
    fn get_state(&self) -> VarDictionary {
        let state = self.controls.snapshot();
        let step = state.step.map_or(i64::from(REST), |step| step as i64);
        let levels: PackedFloat32Array = state.levels.into_iter().collect();
        let notes: PackedInt32Array = state
            .notes
            .into_iter()
            .map(|note| note.map_or(i32::from(REST), i32::from))
            .collect();
        vdict! {
            "playing" => state.playing,
            "step" => step,
            "beat_phase" => state.beat_phase,
            "levels" => &levels.to_variant(),
            "notes" => &notes.to_variant(),
            "cutoff" => state.cutoff,
            "fx" => state.fx,
            "frames_rendered" => state.frames_rendered as i64,
            "block_frames" => state.block_frames,
        }
    }
}

fn track_from(index: i32) -> Option<Track> {
    usize::try_from(index).ok().and_then(Track::from_index)
}

#[derive(GodotClass)]
#[class(base=AudioStreamPlayback, no_init)]
struct GrooveboxPlayback {
    engine: Engine,
    active: bool,
    base: Base<AudioStreamPlayback>,
}

#[godot_api]
impl IAudioStreamPlayback for GrooveboxPlayback {
    /// Runs on Godot's audio thread. Must not call into Godot, allocate or block.
    unsafe fn mix_rawptr(
        &mut self,
        buffer: RawPtr<*mut AudioFrame>,
        _rate_scale: f32,
        frames: i32,
    ) -> i32 {
        let buffer = buffer.ptr();
        let Ok(count) = usize::try_from(frames) else {
            return 0;
        };
        if buffer.is_null() {
            return 0;
        }
        // SAFETY: Godot passes a buffer of `frames` frames that it does not
        // touch during this call, and `AudioFrame` is two `f32`s laid out like
        // `[f32; 2]` (checked at compile time below).
        let out = unsafe { std::slice::from_raw_parts_mut(buffer.cast::<[f32; 2]>(), count) };
        self.engine.render(out);
        frames
    }

    fn start(&mut self, _from_pos: f64) {
        self.active = true;
    }

    fn stop(&mut self) {
        self.active = false;
    }

    fn is_playing(&self) -> bool {
        self.active
    }

    fn get_loop_count(&self) -> i32 {
        0
    }

    fn get_playback_position(&self) -> f64 {
        0.0
    }

    fn seek(&mut self, _position: f64) {}
}

const _: () = {
    assert!(size_of::<AudioFrame>() == size_of::<[f32; 2]>());
    assert!(align_of::<AudioFrame>() == align_of::<[f32; 2]>());
    assert!(std::mem::offset_of!(AudioFrame, left) == 0);
    assert!(std::mem::offset_of!(AudioFrame, right) == size_of::<f32>());
};
