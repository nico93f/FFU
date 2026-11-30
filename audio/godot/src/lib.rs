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
use groovebox_core::params::{MOD_SLOTS, MOD_SPANS, MOD_UNITS, MOTION_VALUES, track_default};
use groovebox_core::{
    BEAT_WORDS, CHANGES, CLOCKS, Change, Controls, DECK_VALUES, ENTRIES, Engine, FIXED_GLOBALS,
    GlobalParam, HANDOVERS, HandoverId, HandoverState, MAX_NUDGE, MAX_REPEAT, MAX_STEPS,
    NOTES_PER_STEP, Note, ParamSpec, SECTION_BARS, SECTIONS, SET, SILENCE, STEPS_PER_BAR,
    STEPS_PER_BEAT, STRIPS, TRACK_TABLE, TRACKS, Target, VOICES, set_of, side_of, strip_of,
    track_param_index, twin,
};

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
    /// Everything the engine has, so the game can build its controls from it:
    ///
    /// - `globals`: the parameters of the whole song, each a dictionary with
    ///   `name`, `label`, `group`, `min`, `max`, `default`, `curve` ("lin",
    ///   "exp" or "step"), `unit` and `choices` (names for the values of a
    ///   stepped parameter, or empty).
    /// - `tracks`: one dictionary per track, in engine order, with `index`,
    ///   `id`, `label`, `kind` ("synth", or for a drum the kind of drum:
    ///   "kick", "snare", "clap", "hat", "open_hat", "tom", "perc",
    ///   "cymbal"), `color` (a `Color` for the track's lights), `home_pitch`
    ///   (the C a view of a synth track starts on; 60 for a drum), `chokes`
    ///   (the id of the track this one cuts off when it plays, or "") and
    ///   `params`, the same shape as `globals`, with the track's own
    ///   defaults.
    /// - `max_steps`, `steps_per_beat`, `steps_per_bar`, `notes_per_step`,
    ///   `voices`, `max_nudge`, `max_repeat`: the engine's fixed sizes, and
    ///   `handovers` (how many can be on their way at once) and `clocks`
    ///   (how many engines can be followed at once, in the whole process).
    /// - `deck`: the names of what `get_state()["deck"]` reports, in order.
    /// - For a song of sections: `sections`, `entries`, `section_bars` and
    ///   `changes` (the most sections, entries of an arrangement, bars of a
    ///   section and changes over time of one), and `fixed` (the song's
    ///   parameters that cannot change over time; a track's `mute` cannot
    ///   either: its mutes are bars).
    /// - The synth's modulation matrix (iteration 16, package B):
    ///   `mod_slots` (how many routes), `mod_spans` and `mod_units` (how far
    ///   a route moves each of its targets, in the order of
    ///   `mod1_target`'s choices, at an amount of 1 with its source at 1),
    ///   and `motion`, the names of what `get_state()["motion"]` reports of
    ///   each track.
    #[func]
    fn describe(&self) -> VarDictionary {
        let globals: VarArray = GlobalParam::SPECS
            .iter()
            .map(|spec| describe_param(spec, spec.default).to_variant())
            .collect();
        let tracks: VarArray = TRACK_TABLE
            .iter()
            .enumerate()
            .map(|(track, info)| {
                let params: VarArray = info
                    .kind
                    .specs()
                    .iter()
                    .enumerate()
                    .map(|(param, spec)| {
                        describe_param(spec, track_default(track, param)).to_variant()
                    })
                    .collect();
                let [red, green, blue] = info.color;
                vdict! {
                    "index" => track as i64,
                    "id" => info.id,
                    "label" => info.label,
                    "kind" => info.kind.name(),
                    "color" => Color::from_rgb(red, green, blue),
                    "home_pitch" => i64::from(info.home_pitch),
                    "chokes" => info.chokes.unwrap_or(""),
                    "set" => set_of(track) as i64,
                    "twin" => twin(track) as i64,
                    "strip" => strip_of(track) as i64,
                    "side" => side_of(track) as i64,
                    "params" => &params,
                }
                .to_variant()
            })
            .collect();
        vdict! {
            "globals" => &globals,
            "tracks" => &tracks,
            "max_steps" => MAX_STEPS as i64,
            "steps_per_beat" => STEPS_PER_BEAT as i64,
            "steps_per_bar" => STEPS_PER_BAR as i64,
            "notes_per_step" => NOTES_PER_STEP as i64,
            "voices" => VOICES as i64,
            "max_nudge" => i64::from(MAX_NUDGE),
            "max_repeat" => i64::from(MAX_REPEAT),
            "handovers" => HANDOVERS as i64,
            "clocks" => CLOCKS as i64,
            "deck" => &DECK_VALUES.iter().map(|name| GString::from(*name)).collect::<PackedStringArray>(),
            "sections" => SECTIONS as i64,
            "entries" => ENTRIES as i64,
            "section_bars" => SECTION_BARS as i64,
            "changes" => CHANGES as i64,
            "fixed" => &FIXED_GLOBALS.iter().map(|param| GString::from(param.spec().name)).collect::<PackedStringArray>(),
            "set" => SET as i64,
            "strips" => &STRIPS.iter().map(|name| GString::from(*name)).collect::<PackedStringArray>(),
            "mod_slots" => MOD_SLOTS as i64,
            "mod_spans" => &MOD_SPANS.iter().copied().collect::<PackedFloat32Array>(),
            "mod_units" => &MOD_UNITS.iter().map(|unit| GString::from(*unit)).collect::<PackedStringArray>(),
            "motion" => &MOTION_VALUES.iter().map(|name| GString::from(*name)).collect::<PackedStringArray>(),
        }
    }

    #[func]
    fn get_track_count(&self) -> i32 {
        TRACKS as i32
    }

    /// Starts or stops the sequencer. The `AudioStreamPlayer` must be playing
    /// too: it is what pulls audio out of the engine. Starting always begins
    /// at step 0; stopping lets go of the notes the pattern was holding.
    #[func]
    fn set_playing(&self, playing: bool) {
        self.controls.set_playing(playing);
    }

    #[func]
    fn is_playing(&self) -> bool {
        self.controls.is_playing()
    }

    /// Moves the sequencer on by `frames` frames of output, as if they had
    /// been played without being heard: from the next mix block the song is
    /// where it would have been. For a stream whose player was paused (and
    /// so not mixed) and that is to carry on where its song would be by the
    /// clock. What was sounding lets go; the steps skipped are not played.
    /// Only a sequencer that is running (or starting, from the top) and not
    /// following another stream moves; skips asked for before the next
    /// block add up.
    #[func]
    fn skip(&self, frames: i64) {
        if let Ok(frames) = u64::try_from(frames) {
            self.controls.skip(frames);
        }
    }

    /// Sets a parameter of the whole song by name (see `describe`). The value
    /// is clamped to the parameter's range. Returns false if there is no
    /// parameter with that name.
    #[func]
    fn set_global(&self, name: GString, value: f32) -> bool {
        match GlobalParam::from_name(&name.to_string()) {
            Some(param) => {
                self.controls.set_global(param, value);
                true
            }
            None => false,
        }
    }

    /// Returns NaN if there is no parameter with that name.
    #[func]
    fn get_global(&self, name: GString) -> f32 {
        GlobalParam::from_name(&name.to_string())
            .map_or(f32::NAN, |param| self.controls.global(param))
    }

    /// Sets a parameter of one track by name. Returns false if the track does
    /// not exist or has no parameter with that name.
    #[func]
    fn set_track_param(&self, track: i32, name: GString, value: f32) -> bool {
        usize::try_from(track).is_ok_and(|track| {
            self.controls
                .set_track_param_named(track, &name.to_string(), value)
        })
    }

    /// Returns NaN if the track or the parameter does not exist.
    #[func]
    fn get_track_param(&self, track: i32, name: GString) -> f32 {
        usize::try_from(track)
            .ok()
            .and_then(|track| self.controls.track_param_named(track, &name.to_string()))
            .unwrap_or(f32::NAN)
    }

    /// Replaces every note that starts on `step` of a track. The six arrays
    /// run in parallel, one entry per note: MIDI pitch, velocity (1 to 127),
    /// length in steps, chance in percent (1 to 100), nudge in hundredths
    /// of a step (-50 early to 50 late) and how many times the note is hit
    /// inside its step (1 to 8). All but `pitches` may be shorter than it
    /// or empty: a missing velocity is 100, a missing length 1, a missing
    /// chance 100, a missing nudge 0 and a missing repeat 1. Empty
    /// `pitches` clears the step. At most six notes are kept; drum tracks
    /// play the first one and ignore its pitch and length. Unknown tracks
    /// and steps are ignored.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn set_step_notes(
        &self,
        track: i32,
        step: i32,
        pitches: PackedInt32Array,
        velocities: PackedInt32Array,
        lengths: PackedInt32Array,
        chances: PackedInt32Array,
        nudges: PackedInt32Array,
        repeats: PackedInt32Array,
    ) {
        let (Ok(track), Ok(step)) = (usize::try_from(track), usize::try_from(step)) else {
            return;
        };
        let (notes, count) = notes_from(&[pitches, velocities, lengths, chances, nudges, repeats]);
        self.controls.set_step_notes(track, step, &notes[..count]);
    }

    /// How many steps long a track's pattern is: 1 to 64, or 0 for as long
    /// as the song's `length` parameter says (what every track starts with,
    /// and what `reset` puts back). A track plays the song's step modulo its
    /// own length, so it loops from the top of the song; the song is as long
    /// as its longest track. False for an unknown track.
    #[func]
    fn set_track_length(&self, track: i32, steps: i32) -> bool {
        let Ok(track) = usize::try_from(track) else {
            return false;
        };
        self.controls
            .set_track_length(track, steps.clamp(0, MAX_STEPS as i32) as usize);
        track < TRACKS
    }

    /// -1 for an unknown track.
    #[func]
    fn get_track_length(&self, track: i32) -> i32 {
        usize::try_from(track)
            .ok()
            .and_then(|track| self.controls.track_length(track))
            .map_or(-1, |steps| steps as i32)
    }

    // --- a song of sections ---

    /// `set_step_notes` in any section (0 to 15) of a song of sections.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn set_section_notes(
        &self,
        section: i32,
        track: i32,
        step: i32,
        pitches: PackedInt32Array,
        velocities: PackedInt32Array,
        lengths: PackedInt32Array,
        chances: PackedInt32Array,
        nudges: PackedInt32Array,
        repeats: PackedInt32Array,
    ) {
        let (Ok(section), Ok(track), Ok(step)) = (
            usize::try_from(section),
            usize::try_from(track),
            usize::try_from(step),
        ) else {
            return;
        };
        let (notes, count) = notes_from(&[pitches, velocities, lengths, chances, nudges, repeats]);
        self.controls
            .set_section_notes(section, track, step, &notes[..count]);
    }

    /// Removes every note of a track in a section.
    #[func]
    fn clear_section_track(&self, section: i32, track: i32) {
        if let (Ok(section), Ok(track)) = (usize::try_from(section), usize::try_from(track)) {
            self.controls.clear_section_track(section, track);
        }
    }

    /// `set_track_length` in any section. False for an unknown section or
    /// track.
    #[func]
    fn set_section_length(&self, section: i32, track: i32, steps: i32) -> bool {
        let (Ok(section), Ok(track)) = (usize::try_from(section), usize::try_from(track)) else {
            return false;
        };
        self.controls
            .set_section_length(section, track, steps.clamp(0, MAX_STEPS as i32) as usize);
        section < SECTIONS && track < TRACKS
    }

    /// -1 for an unknown section or track.
    #[func]
    fn get_section_length(&self, section: i32, track: i32) -> i32 {
        match (usize::try_from(section), usize::try_from(track)) {
            (Ok(section), Ok(track)) => self
                .controls
                .section_length(section, track)
                .map_or(-1, |steps| steps as i32),
            _ => -1,
        }
    }

    /// The sections in the order they play (indices, a section as often as
    /// wanted, up to 128). Empty plays section 0 as a loop, as a song of one
    /// loop does. See `Controls::set_arrangement`.
    #[func]
    fn set_arrangement(&self, entries: PackedInt32Array) {
        let entries: Vec<usize> = entries
            .as_slice()
            .iter()
            .filter_map(|entry| usize::try_from(*entry).ok())
            .collect();
        self.controls.set_arrangement(&entries);
    }

    /// How many bars a section plays for (0: as long as its loop).
    #[func]
    fn set_section_bars(&self, section: i32, bars: i32) {
        if let Ok(section) = usize::try_from(section) {
            self.controls
                .set_section_bars(section, bars.clamp(0, SECTION_BARS as i32) as usize);
        }
    }

    /// The bars of a section a track is muted on, a bit each from its first.
    #[func]
    fn set_bar_mutes(&self, section: i32, track: i32, bars: i64) {
        if let (Ok(section), Ok(track)) = (usize::try_from(section), usize::try_from(track)) {
            self.controls.set_bar_mutes(section, track, bars as u64);
        }
    }

    /// The beats of a section a track is muted on, a bit each from its first,
    /// in four words (64 bars of four beats); with -1 for a track, the beats
    /// the whole song is silent on (every track, and the master's echo and
    /// room with them). Words missing are none.
    #[func]
    fn set_beat_mutes(&self, section: i32, track: i32, beats: PackedInt64Array) {
        let Ok(section) = usize::try_from(section) else {
            return;
        };
        let track = if track < 0 {
            SILENCE
        } else {
            match usize::try_from(track) {
                Ok(track) if track < SILENCE => track,
                _ => return,
            }
        };
        let words = beats.as_slice();
        let beats: [u64; BEAT_WORDS] =
            std::array::from_fn(|word| words.get(word).map_or(0, |bits| *bits as u64));
        self.controls.set_beat_mutes(section, track, beats);
    }

    /// Replaces a section's changes over time, one entry each in arrays
    /// side by side: the track (-1 for a parameter of the whole song), the
    /// parameter's name, where it starts and how long it sweeps for (in
    /// steps from the section's top; 0 sets it at once), and the values it
    /// sweeps from and to (a set takes `to`). False, and nothing changed,
    /// if a parameter cannot change over time, the arrays differ in length,
    /// or there are more than 64.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn set_changes(
        &self,
        section: i32,
        tracks: PackedInt32Array,
        params: PackedStringArray,
        at: PackedFloat32Array,
        spans: PackedFloat32Array,
        from: PackedFloat32Array,
        to: PackedFloat32Array,
    ) -> bool {
        let Ok(section) = usize::try_from(section) else {
            return false;
        };
        let count = tracks.len();
        if [params.len(), at.len(), spans.len(), from.len(), to.len()]
            .iter()
            .any(|len| *len != count)
        {
            return false;
        }
        let mut changes = Vec::with_capacity(count);
        for index in 0..count {
            let name = params.as_slice()[index].to_string();
            let target = match usize::try_from(tracks.as_slice()[index]) {
                Ok(track) => track_param_index(track, &name)
                    .and_then(|param| Target::new_track(track, param)),
                Err(_) => GlobalParam::from_name(&name).and_then(Target::new_global),
            };
            let Some(target) = target else {
                return false;
            };
            changes.push(Change::sweep(
                target,
                at.as_slice()[index],
                spans.as_slice()[index],
                from.as_slice()[index],
                to.as_slice()[index],
            ));
        }
        self.controls.set_changes(section, &changes)
    }

    /// Whether the song ends after its last entry (otherwise it goes round
    /// from its top). A song without an arrangement always goes round.
    #[func]
    fn set_ends(&self, ends: bool) {
        self.controls.set_ends(ends);
    }

    /// While on, the entry playing goes round by itself.
    #[func]
    fn set_holds(&self, holds: bool) {
        self.controls.set_holds(holds);
    }

    /// Moves the song to the top of an entry of its arrangement: on the
    /// next bar line of the section playing, or with `at_once` from the next
    /// step, at the same place in the bar. Asked while stopped, it is where
    /// the song starts.
    #[func]
    fn jump(&self, entry: i32, at_once: bool) {
        if let Ok(entry) = usize::try_from(entry) {
            self.controls.jump(entry, at_once);
        }
    }

    // --- a track's lane ---

    /// Replaces every note that starts on `step` of a track's lane, with the
    /// same six arrays as `set_step_notes`. A lane is a second pattern of
    /// the track's own that it plays instead of its pattern while the lane
    /// is held (`hold_lane`), on the same grid, exact to the sample: an
    /// arpeggio played by turning a crank. It is not part of the song:
    /// `reset` and handovers leave it alone.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn set_lane_notes(
        &self,
        track: i32,
        step: i32,
        pitches: PackedInt32Array,
        velocities: PackedInt32Array,
        lengths: PackedInt32Array,
        chances: PackedInt32Array,
        nudges: PackedInt32Array,
        repeats: PackedInt32Array,
    ) {
        let (Ok(track), Ok(step)) = (usize::try_from(track), usize::try_from(step)) else {
            return;
        };
        let (notes, count) = notes_from(&[pitches, velocities, lengths, chances, nudges, repeats]);
        self.controls.set_lane_notes(track, step, &notes[..count]);
    }

    /// Takes every note out of a track's lane.
    #[func]
    fn clear_lane(&self, track: i32) {
        if let Ok(track) = usize::try_from(track) {
            self.controls.clear_lane(track);
        }
    }

    /// How many steps long a track's lane is: 1 to 64, or 0 for as long as
    /// the track's own pattern. Held, it loops that length from the top of
    /// the song. False for an unknown track.
    #[func]
    fn set_lane_length(&self, track: i32, steps: i32) -> bool {
        let Ok(track) = usize::try_from(track) else {
            return false;
        };
        self.controls
            .set_lane_length(track, steps.clamp(0, MAX_STEPS as i32) as usize);
        track < TRACKS
    }

    /// Hold a track's lane, or let go of it: from the next step the engine
    /// reads (a step ahead of the music) the track plays its lane instead of
    /// its pattern, or its pattern again. False for an unknown track.
    #[func]
    fn hold_lane(&self, track: i32, held: bool) -> bool {
        let Ok(track) = usize::try_from(track) else {
            return false;
        };
        self.controls.hold_lane(track, held);
        track < TRACKS
    }

    #[func]
    fn is_lane_held(&self, track: i32) -> bool {
        usize::try_from(track).is_ok_and(|track| self.controls.is_lane_held(track))
    }

    // --- handing over on a bar line ---

    /// Starts writing a handover: new notes, length and every parameter for
    /// some tracks, and new values for some song parameters, that all take
    /// over together exactly on a bar line. Returns its id, or -1 if 8 are
    /// on their way already. Then `handover_track` for each track,
    /// `handover_step` and `handover_param` to fill it, `handover_global`
    /// for song parameters, and `queue_handover`. Writing one changes
    /// nothing that is heard: it goes to a spare copy of everything. Until
    /// it lands, edits to its tracks are heard as usual and then replaced;
    /// once it has landed, edits to them are lost until `finish_handover`.
    #[func]
    fn begin_handover(&self) -> i64 {
        self.controls
            .begin_handover()
            .map_or(-1, |id| id.to_bits() as i64)
    }

    /// Puts a track in a handover, starting it empty, every parameter at its
    /// default, `length` steps long (0 for the song's length). False if the
    /// handover is not being written, or the track is in another handover
    /// that has not been finished.
    #[func]
    fn handover_track(&self, id: i64, track: i32, length: i32) -> bool {
        let (Some(id), Ok(track)) = (handover_id(id), usize::try_from(track)) else {
            return false;
        };
        self.controls
            .handover_track(id, track, length.clamp(0, MAX_STEPS as i32) as usize)
    }

    /// Like `set_step_notes`, for a track in a handover.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn handover_step(
        &self,
        id: i64,
        track: i32,
        step: i32,
        pitches: PackedInt32Array,
        velocities: PackedInt32Array,
        lengths: PackedInt32Array,
        chances: PackedInt32Array,
        nudges: PackedInt32Array,
        repeats: PackedInt32Array,
    ) -> bool {
        let (Some(id), Ok(track), Ok(step)) = (
            handover_id(id),
            usize::try_from(track),
            usize::try_from(step),
        ) else {
            return false;
        };
        let (notes, count) = notes_from(&[pitches, velocities, lengths, chances, nudges, repeats]);
        self.controls
            .handover_step(id, track, step, &notes[..count])
    }

    /// Like `set_track_param`, for a track in a handover.
    #[func]
    fn handover_param(&self, id: i64, track: i32, name: GString, value: f32) -> bool {
        let (Some(id), Ok(track)) = (handover_id(id), usize::try_from(track)) else {
            return false;
        };
        track_param_index(track, &name.to_string())
            .is_some_and(|param| self.controls.handover_param(id, track, param, value))
    }

    /// A song parameter that changes on the bar line too: `tempo` and
    /// `swing` with a drum machine's pattern, or any other but `length`
    /// (lengths are per track). The tempo changes exactly there. False if
    /// there is no such parameter, or another handover on its way sets it.
    #[func]
    fn handover_global(&self, id: i64, name: GString, value: f32) -> bool {
        let (Some(id), Some(param)) = (handover_id(id), GlobalParam::from_name(&name.to_string()))
        else {
            return false;
        };
        self.controls.handover_global(id, param, value)
    }

    /// Sends a handover on its way: it lands on bar `bar`, counted from the
    /// sequencer's start (`get_state()["count"] / 16` is the bar that is
    /// playing), or with -1 on the next bar line. With `restart`, the song
    /// starts again from its top there. The engine reads one step ahead: one
    /// that reaches it after it has read the bar line's step, or that names
    /// a bar gone by, lands on the next bar line. While stopped, and when
    /// the sequencer starts or stops, it lands at once.
    #[func]
    fn queue_handover(&self, id: i64, bar: i64, restart: bool) -> bool {
        handover_id(id).is_some_and(|id| {
            self.controls
                .queue_handover(id, u64::try_from(bar).ok(), restart)
        })
    }

    /// The same in a song of sections: it lands in the section playing on
    /// its bar line, or in `section` (the one worked on) if it lands at
    /// once, while stopped.
    #[func]
    fn queue_handover_in(&self, id: i64, bar: i64, restart: bool, section: i32) -> bool {
        handover_id(id).is_some_and(|id| {
            self.controls.queue_handover_in(
                id,
                u64::try_from(bar).ok(),
                restart,
                usize::try_from(section).unwrap_or(0),
            )
        })
    }

    /// How far a handover has got: `state` is "filling", "waiting",
    /// "landing" (its notes are in: the bar line's step has been read),
    /// "landed" or "gone" (finished, cancelled or never there). Once landed,
    /// `count` is the step of the bar line it landed on, counted from the
    /// start (-1 if it landed while stopped), `bar` that divided by 16, and
    /// `frame` where it landed in the output, counted like
    /// `get_state()["frames_rendered"]`, and `section` the section its
    /// notes went into (0 for a song of one loop).
    #[func]
    fn handover_state(&self, id: i64) -> VarDictionary {
        let state = handover_id(id).map_or(HandoverState::Gone, |id| self.controls.handover(id));
        let (name, count, frame, section) = match state {
            HandoverState::Filling => ("filling", -1, -1, -1),
            HandoverState::Waiting => ("waiting", -1, -1, -1),
            HandoverState::Landing => ("landing", -1, -1, -1),
            HandoverState::Landed {
                count,
                frame,
                section,
            } => (
                "landed",
                count.map_or(-1, |count| count as i64),
                frame as i64,
                section as i64,
            ),
            HandoverState::Gone => ("gone", -1, -1, -1),
        };
        vdict! {
            "state" => name,
            "count" => count,
            "bar" => if count < 0 { -1 } else { count / STEPS_PER_BAR as i64 },
            "frame" => frame,
            "section" => section,
        }
    }

    /// After a handover has landed: edits go to what it brought, which is
    /// what plays, and its tracks may be handed over again. False if it has
    /// not landed.
    #[func]
    fn finish_handover(&self, id: i64) -> bool {
        handover_id(id).is_some_and(|id| self.controls.finish_handover(id))
    }

    /// Calls off a handover that has not started landing. True if it will
    /// not land.
    #[func]
    fn cancel_handover(&self, id: i64) -> bool {
        handover_id(id).is_some_and(|id| self.controls.cancel_handover(id))
    }

    // --- following another stream's clock ---

    /// Plays to `leader`'s clock from now on: at its tempo, on its steps and
    /// bar lines, starting and stopping with it, exact to the sample and
    /// without drifting, with this stream's own notes and sounds; it plays
    /// while its own sequencer is started too. `null` plays on its own clock
    /// again, from where it is. Both streams must be playing in
    /// `AudioStreamPlayer`s; call it with the audio server locked
    /// (`AudioServer.lock()`), and again whenever this one's player has been
    /// stopped or paused. False if `leader` is this stream or follows it, or
    /// too many streams are followed.
    #[func]
    fn follow(&self, leader: Option<Gd<GrooveboxStream>>) -> bool {
        match leader {
            Some(leader) => self.controls.follow(&leader.bind().controls),
            None => {
                self.controls.play_alone();
                true
            }
        }
    }

    #[func]
    fn is_following(&self) -> bool {
        self.controls.is_following()
    }

    /// Removes every note of a track.
    #[func]
    fn clear_track(&self, track: i32) {
        if let Ok(track) = usize::try_from(track) {
            self.controls.clear_track(track);
        }
    }

    /// A key goes down: the note sounds, from the next mix block, until
    /// `note_off`, whether or not the sequencer is running. On a drum track it
    /// is a hit. Returns false if the event was dropped (no such track, or
    /// more than 64 events since the last mix block).
    #[func]
    fn note_on(&self, track: i32, pitch: i32, velocity: i32) -> bool {
        usize::try_from(track).is_ok_and(|track| {
            self.controls.note_on(
                track,
                pitch.clamp(0, 127) as u8,
                velocity.clamp(1, 127) as u8,
            )
        })
    }

    /// The key comes back up. Notes the pattern is playing are not affected.
    #[func]
    fn note_off(&self, track: i32, pitch: i32) -> bool {
        usize::try_from(track)
            .is_ok_and(|track| self.controls.note_off(track, pitch.clamp(0, 127) as u8))
    }

    /// Plays a note that lets go by itself after `steps` sixteenths at the
    /// current tempo: the sound of a pad, or of a note just placed.
    #[func]
    fn play_note(&self, track: i32, pitch: i32, velocity: i32, steps: i32) -> bool {
        usize::try_from(track).is_ok_and(|track| {
            self.controls.play_note(
                track,
                pitch.clamp(0, 127) as u8,
                velocity.clamp(1, 127) as u8,
                steps.clamp(1, 255) as u8,
            )
        })
    }

    /// Lets go of every sounding note on every track, and ends every roll.
    #[func]
    fn all_notes_off(&self) -> bool {
        self.controls.all_notes_off()
    }

    /// A pad is held with repeat on: the track is hit again and again, at
    /// the rate of the `roll_rate` parameter, until `roll_off`. While the
    /// sequencer runs the hits are on that grid of the song, exact to the
    /// sample, from the first grid line after the call; while it is stopped
    /// they begin at once. Calling it again for a track that is rolling
    /// changes the velocity (and on a synth the pitch) and keeps the time.
    /// Returns false if the event was dropped, like `note_on`.
    #[func]
    fn roll_on(&self, track: i32, pitch: i32, velocity: i32) -> bool {
        usize::try_from(track).is_ok_and(|track| {
            self.controls.roll_on(
                track,
                pitch.clamp(0, 127) as u8,
                velocity.clamp(1, 127) as u8,
            )
        })
    }

    /// The pad comes back up.
    #[func]
    fn roll_off(&self, track: i32) -> bool {
        usize::try_from(track).is_ok_and(|track| self.controls.roll_off(track))
    }

    /// Puts every parameter back to its default, empties every pattern and
    /// lets go of every sounding note: a clean slate to load a song onto.
    /// The sequencer keeps running or not as it was.
    #[func]
    fn reset(&self) {
        self.controls.reset();
    }

    /// Seeds the dice for notes with a chance below 100. They are thrown
    /// afresh from the seed each time the sequencer starts, so the same seed
    /// plays the same song.
    #[func]
    fn set_seed(&self, seed: i64) {
        self.controls.set_seed(seed as u32);
    }

    #[func]
    fn get_seed(&self) -> i64 {
        i64::from(self.controls.seed())
    }

    /// What the engine was doing during the last block it mixed: `playing`,
    /// `step` (place in the song, -1 while stopped), `bar` (counted from
    /// 0), `count` (the same step counted from the sequencer's start, never
    /// going back; -1 while stopped), `free` (how many steps it is from the
    /// song's top, in a song of sections from its section's: a loop that is
    /// not a whole number of bars runs free from there, iteration 16's
    /// package D, and is at this modulo its length; -1 while stopped),
    /// `following` (whether it plays to
    /// another stream's clock right now), `beat_phase` (0 to 1, unswung),
    /// for a song of sections `entry` and `section` (where the step is in
    /// its arrangement), `section_step` (how far into the entry) and `place`
    /// (how far from the song's top), all -1 for a song of one loop and
    /// while stopped, and `ended` (it played its last entry and was told to
    /// end there; `step` is then the step of the section's loop), and per
    /// track, in engine order,
    /// `levels`, `notes` (the MIDI note last played, -1 if none yet) and
    /// `voices` (how many are sounding). Then `cutoff` (master filter, Hz),
    /// `fx` (0 to 1), `fill` (whether the step that is sounding is being
    /// played as a fill), `peak`, `frames_rendered` and `block_frames`, and
    /// `deck`: what each whole-song effect is doing, named in order by
    /// `describe()["deck"]`. And per track, for a screen that draws the
    /// wave being played: `wave_tables` (`PackedInt32Array`: the
    /// `wave_table` the track plays, or -1 where neither oscillator is set
    /// to "wavetable") and `wave_positions` (`PackedFloat32Array`: where in
    /// that table the newest sounding voice reads, 0 to 1, with its
    /// envelope, velocity and LFO in it; while none sounds, where a note
    /// would start; -1 where there is no table), and `wave_voices`
    /// (`PackedFloat32Array` of `get_track_count() * describe()["voices"]`:
    /// for track `t` and voice `v` at `t * voices + v`, where that voice
    /// reads, or -1 for a silent voice, a track with no table and a drum;
    /// for a screen that draws a line for every note that sounds).
    /// `wave_frame` turns a table and a position into the frame's shape.
    /// And `motion` (iteration 16, package B; `PackedFloat32Array` of
    /// `get_track_count()` times the size of `describe()["motion"]`, which
    /// names them: for track `t` value `i` at `t * size + i`): what moves
    /// each synth track's newest voice, for a screen that draws its LFOs
    /// where they are and a ring on each knob the matrix moves.
    ///
    /// `levels` (each track's envelope after velocity and level, 0 to 1) and
    /// `peak` (the output) are the loudest they have been since the previous
    /// call, however many blocks were mixed in between, so a short hit is
    /// reported exactly once. With no block mixed in between they repeat the
    /// last block's level. Reading takes those held peaks, so only one piece
    /// of code should call this (in the game, `Music`).
    #[func]
    fn get_state(&self) -> VarDictionary {
        let state = self.controls.snapshot();
        let step = state.step.map_or(-1, |step| step as i64);
        let levels: PackedFloat32Array = state.levels.into_iter().collect();
        let notes: PackedInt32Array = state
            .notes
            .into_iter()
            .map(|note| note.map_or(-1, i32::from))
            .collect();
        let voices: PackedInt32Array = state.voices.into_iter().map(i32::from).collect();
        let wave_tables: PackedInt32Array = state
            .waves
            .iter()
            .map(|wave| wave.map_or(-1, |(table, _)| i32::from(table)))
            .collect();
        let wave_positions: PackedFloat32Array = state
            .waves
            .iter()
            .map(|wave| wave.map_or(-1.0, |(_, position)| position))
            .collect();
        let wave_voices: PackedFloat32Array = state.wave_voices.into_iter().flatten().collect();
        let motion: PackedFloat32Array = state.motion.into_iter().flatten().collect();
        vdict! {
            "playing" => state.playing,
            "step" => step,
            "bar" => state.bar as i64,
            "count" => state.count.map_or(-1, |count| count as i64),
            "free" => state.free.map_or(-1, |free| free as i64),
            "following" => state.following,
            "entry" => state.entry.map_or(-1, |entry| entry as i64),
            "section" => state.section.map_or(-1, |section| section as i64),
            "section_step" => state.section_step.map_or(-1, |step| step as i64),
            "place" => state.place.map_or(-1, |place| place as i64),
            "ended" => state.ended,
            "beat_phase" => state.beat_phase,
            "levels" => &levels.to_variant(),
            "notes" => &notes.to_variant(),
            "voices" => &voices.to_variant(),
            "cutoff" => state.cutoff,
            "fx" => state.fx,
            "fill" => state.fill,
            "side" => state.side as i64,
            "peak" => state.peak,
            "frames_rendered" => state.frames_rendered as i64,
            "block_frames" => state.block_frames,
            "deck" => &state.deck.into_iter().collect::<PackedFloat32Array>(),
            "wave_tables" => &wave_tables.to_variant(),
            "wave_positions" => &wave_positions.to_variant(),
            "wave_voices" => &wave_voices.to_variant(),
            "motion" => &motion.to_variant(),
        }
    }

    /// The shape of a wavetable's frame: `points` values (2 to 4096) evenly
    /// spaced over one cycle, from about -1 to 1, of table `table` (the
    /// `wave_table` value; `describe()` names them) at `position` (0 to 1),
    /// blended between the two frames either side as the oscillator plays
    /// it. Worked out on the calling thread from tables every stream shares;
    /// it reads nothing of this stream and takes nothing from the engine, so
    /// anything may call it, as often as it draws. Empty for an unknown
    /// table.
    #[func]
    fn wave_frame(&self, table: i32, position: f32, points: i32) -> PackedFloat32Array {
        let tables = groovebox_core::wavetable::bank().tables();
        usize::try_from(table)
            .ok()
            .and_then(|table| tables.get(table))
            .map_or_else(PackedFloat32Array::new, |table| {
                let points = points.clamp(2, 4096) as usize;
                table
                    .shape(position.clamp(0.0, 1.0), points)
                    .into_iter()
                    .collect()
            })
    }

    /// How many frames table `table` has (0 for an unknown one): a screen
    /// that draws every frame of a table one behind the other asks
    /// `wave_frame` at `i / (frames - 1)` for each.
    #[func]
    fn wave_frames(&self, table: i32) -> i32 {
        usize::try_from(table)
            .ok()
            .and_then(|table| groovebox_core::wavetable::bank().tables().get(table))
            .map_or(0, |table| table.frames() as i32)
    }

    /// How loud a synth track's filter, set by these knobs (`filter_type`,
    /// `filter_slope`, `cutoff`, `resonance`), lets each frequency of `hertz`
    /// through, in dB, as the voices' filters are worked out (at 48 kHz, the
    /// formants of the vowel filter where a voice's are). Worked out on the
    /// calling thread; it reads nothing of the stream, so a screen may ask
    /// as often as it draws.
    #[func]
    fn filter_curve(
        &self,
        filter_type: f32,
        slope: f32,
        cutoff: f32,
        resonance: f32,
        hertz: PackedFloat32Array,
    ) -> PackedFloat32Array {
        groovebox_core::voice_filter::response(
            filter_type,
            slope,
            cutoff,
            resonance,
            48_000.0,
            hertz.as_slice(),
        )
        .into_iter()
        .collect()
    }

    /// The curve a synth track's drive bends a voice by, at `drive` and
    /// `shape` (`drive_shape`): what comes out for `points` inputs (2 to
    /// 1024) evenly from -1 to 1, the level brought back as the engine
    /// brings it back. A drive of 0 is the straight line.
    #[func]
    fn drive_curve(&self, drive: f32, shape: f32, points: i32) -> PackedFloat32Array {
        let points = points.clamp(2, 1024);
        (0..points)
            .map(|point| {
                let input = -1.0 + 2.0 * point as f32 / (points - 1) as f32;
                groovebox_core::drive::curve(drive, shape, input)
            })
            .collect()
    }
}

/// Notes from the parallel arrays `set_step_notes` takes (pitches,
/// velocities, lengths, chances, nudges, repeats), and how many there are.
fn notes_from(arrays: &[PackedInt32Array; 6]) -> ([Note; NOTES_PER_STEP], usize) {
    let [pitches, velocities, lengths, chances, nudges, repeats] = arrays;
    let byte = |value: Option<i32>, missing: u8, most: i32| {
        value.map_or(missing, |value| value.clamp(0, most) as u8)
    };
    let mut notes = [Note::new(0, 1, 1); NOTES_PER_STEP];
    let count = pitches.len().min(NOTES_PER_STEP);
    for (index, note) in notes.iter_mut().enumerate().take(count) {
        *note = Note::new(
            byte(pitches.get(index), 60, 127),
            byte(velocities.get(index), 100, 127),
            byte(lengths.get(index), 1, MAX_STEPS as i32),
        )
        .with_chance(byte(chances.get(index), 100, 100))
        .with_nudge(nudges.get(index).map_or(0, |nudge| {
            nudge.clamp(-i32::from(MAX_NUDGE), i32::from(MAX_NUDGE)) as i8
        }))
        .with_repeat(byte(repeats.get(index), 1, i32::from(MAX_REPEAT)));
    }
    (notes, count)
}

fn handover_id(id: i64) -> Option<HandoverId> {
    u64::try_from(id).ok().map(HandoverId::from_bits)
}

fn describe_param(spec: &ParamSpec, default: f32) -> VarDictionary {
    let choices: PackedStringArray = spec
        .choices
        .iter()
        .map(|choice| GString::from(*choice))
        .collect();
    vdict! {
        "name" => spec.name,
        "label" => spec.label,
        "group" => spec.group,
        "min" => spec.min,
        "max" => spec.max,
        "default" => default,
        "curve" => spec.curve.name(),
        "unit" => spec.unit,
        "choices" => &choices.to_variant(),
    }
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
