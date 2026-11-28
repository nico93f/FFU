//! The stage's mixer (iteration 7, package C), rendered offline: a second
//! set of tracks that plays like the first, and a strip for each of its eight
//! tracks (a fader, a mute, a filter, sends to the echo and the reverb) that
//! leaves the music exactly as it was while it is at rest.

use std::sync::Arc;

use groovebox_core::params::{BASS, KEYS, KICK, SNARE};
use groovebox_core::{
    Controls, Engine, GlobalParam, LEFT, Note, SET, SETS, STRIPS, TRACKS, strip_of, strip_param,
    twin,
};

const RATE: f32 = 48_000.0;
/// At 120 BPM a step is 6000 frames, a bar 96000.
const BAR: usize = 96_000;

fn set(controls: &Controls, name: &str, value: f32) {
    let param = GlobalParam::from_name(name).unwrap_or_else(|| panic!("no parameter {name}"));
    controls.set_global(param, value);
}

fn set_track(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(controls.set_track_param_named(track, name, value), "{name}");
}

/// Renders in blocks of the size Godot uses.
fn render(controls: &Arc<Controls>, frames: usize) -> Vec<[f32; 2]> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

fn energy(frames: &[[f32; 2]]) -> f32 {
    frames.iter().map(|frame| frame[0] * frame[0]).sum()
}

/// A bar of kick, snare, bass and keys on a set of tracks, dry.
fn groove(controls: &Controls, set_of: usize) {
    let at = set_of * SET;
    for step in 0..16 {
        if step % 4 == 0 {
            controls.set_step_notes(at + KICK, step, &[Note::new(60, 120, 1)]);
        }
        if step % 8 == 4 {
            controls.set_step_notes(at + SNARE, step, &[Note::new(60, 110, 1)]);
        }
        if step % 2 == 0 {
            controls.set_step_notes(at + BASS, step, &[Note::new(33, 100, 2)]);
        }
    }
    controls.set_step_notes(
        at + KEYS,
        0,
        &[Note::new(60, 90, 12), Note::new(64, 90, 12)],
    );
    for track in at..at + SET {
        set_track(controls, track, "reverb", 0.0);
        set_track(controls, track, "echo", 0.0);
    }
}

#[test]
fn the_second_set_plays_like_the_first() {
    let first = Arc::new(Controls::new());
    groove(&first, 0);
    first.set_playing(true);
    let second = Arc::new(Controls::new());
    groove(&second, 1);
    // The second set is the stage's left side: heard when it is chosen.
    set(&second, "side", LEFT as f32);
    second.set_playing(true);
    let heard = [render(&first, BAR * 2), render(&second, BAR * 2)];
    assert!(energy(&heard[0]) > 1.0);
    // The same sounds to begin with (only the drums' noise is their own).
    let ratio = energy(&heard[1]) / energy(&heard[0]);
    assert!((0.7..1.4).contains(&ratio), "{ratio}");
    for track in 0..TRACKS {
        assert_eq!(strip_of(twin(track)) / SETS, strip_of(track) / SETS);
    }
}

#[test]
fn a_strip_at_rest_changes_nothing_and_its_mute_takes_its_tracks_away() {
    // Two sets of the side heard: the first and the third.
    let both = |change: &dyn Fn(&Controls)| {
        let controls = Arc::new(Controls::new());
        groove(&controls, 0);
        groove(&controls, 2);
        change(&controls);
        controls.set_playing(true);
        render(&controls, BAR * 2)
    };
    let plain = both(&|_| {});
    // Every strip's parameters set to what they are already: the same.
    let rest = both(&|controls| {
        for strip in 0..STRIPS.len() {
            for (which, value) in [1.0, 0.0, 0.0, 0.0, 0.0].into_iter().enumerate() {
                controls.set_global(GlobalParam::ALL[strip_param(strip, which)], value);
            }
        }
    });
    assert!(plain == rest);
    // The second drum machine's strip muted is the third set's drums gone,
    // and its kick no longer pushing anything down.
    let muted = both(&|controls| set(controls, "drums3_mute", 1.0));
    let without = both(&|controls| {
        for track in 2 * SET..2 * SET + 8 {
            controls.clear_track(track);
        }
    });
    let gap: f32 = muted
        .iter()
        .zip(&without)
        .skip(2_000)
        .map(|(a, b)| (a[0] - b[0]).abs())
        .fold(0.0, f32::max);
    assert!(gap < 1.0e-4, "muted is gone: {gap}");
    assert!(muted != plain);
}

#[test]
fn a_fader_turns_its_strip_down_and_the_filter_and_sends_change_the_sound() {
    let note = |length: u8, change: &dyn Fn(&Controls)| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(KEYS, 0, &[Note::new(60, 100, length)]);
        set_track(&controls, KEYS, "reverb", 0.0);
        set_track(&controls, KEYS, "echo", 0.0);
        change(&controls);
        controls.set_playing(true);
        render(&controls, BAR)
    };
    let keys = |change: &dyn Fn(&Controls)| note(16, change);
    let open = energy(&keys(&|_| {}));
    let half = energy(&keys(&|controls| set(controls, "keys1_fader", 0.5)));
    // The gain is the fader squared: a sixteenth of the energy.
    let ratio = half / open;
    assert!((0.05..0.08).contains(&ratio), "{ratio}");
    let closed = energy(&keys(&|controls| set(controls, "keys1_filter", -0.9)));
    assert!(closed < open * 0.6, "low-pass: {closed} of {open}");
    let thin = energy(&keys(&|controls| set(controls, "keys1_filter", 0.9)));
    assert!(thin < open * 0.5, "high-pass: {thin} of {open}");
    // Sends: a short note that was dry rings on after it.
    let tail = |frames: Vec<[f32; 2]>| energy(&frames[BAR * 3 / 4..]);
    let dry = tail(note(1, &|_| {}));
    let echoed = tail(note(1, &|controls| set(controls, "keys1_echo", 0.8)));
    let spaced = tail(note(1, &|controls| set(controls, "keys1_space", 0.8)));
    assert!(echoed > dry * 1.5 + 1.0e-6, "{echoed} against {dry}");
    assert!(spaced > dry * 1.5 + 1.0e-6, "{spaced} against {dry}");
    // Another strip's knobs do nothing to the keys.
    let other = keys(&|controls| set(controls, "keys2_fader", 0.0));
    assert!(other == keys(&|_| {}));
}

#[test]
fn the_strips_are_played_not_handed_over() {
    let controls = Controls::new();
    let id = controls.begin_handover().unwrap();
    assert!(!controls.handover_global(id, GlobalParam::Lead2Space, 0.5));
    assert!(controls.handover_global(id, GlobalParam::Swing, 0.2));
}
