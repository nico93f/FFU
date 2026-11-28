//! The stage's two sides (iteration 7, package J), rendered offline: both
//! play in time all along, one is heard, and a change of the side heard
//! lands on the next bar line (or at once), cleanly.

use std::sync::Arc;

use groovebox_core::params::{BASS, KEYS, KICK, SNARE};
use groovebox_core::{Controls, Engine, GlobalParam, LEFT, Note, RIGHT, SET};

const RATE: f32 = 48_000.0;
/// At 120 BPM a step is 6000 frames, a bar 96000.
const BAR: usize = 96_000;

fn set_track(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(controls.set_track_param_named(track, name, value), "{name}");
}

fn render_more(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

fn energy(frames: &[[f32; 2]]) -> f32 {
    frames.iter().map(|frame| frame[0] * frame[0]).sum()
}

/// The right side plays a kick on every beat and a bass, the left a snare on
/// every beat and a held chord on the keys: dry, so that nothing rings over
/// a bar line. `right` and `left` say which sides have their notes.
fn stage(right: bool, left: bool) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..16 {
        if right && step % 4 == 0 {
            controls.set_step_notes(KICK, step, &[Note::new(60, 120, 1)]);
            controls.set_step_notes(BASS, step, &[Note::new(33, 100, 2)]);
        }
        if left && step % 4 == 2 {
            controls.set_step_notes(SET + SNARE, step, &[Note::new(60, 110, 1)]);
        }
    }
    if left {
        controls.set_step_notes(
            SET + KEYS,
            0,
            &[Note::new(60, 90, 16), Note::new(64, 90, 16)],
        );
    }
    for track in 0..2 * SET {
        set_track(&controls, track, "reverb", 0.0);
        set_track(&controls, track, "echo", 0.0);
    }
    controls
}

fn side(controls: &Controls, which: usize) {
    controls.set_global(GlobalParam::Side, which as f32);
}

#[test]
fn the_side_not_heard_plays_silent() {
    let heard = |right: bool, left: bool, on: usize| {
        let controls = stage(right, left);
        side(&controls, on);
        controls.set_playing(true);
        render_more(&mut Engine::new(RATE, Arc::clone(&controls)), BAR * 2)
    };
    // The right side by default, as if the left had nothing to play.
    let both = heard(true, true, RIGHT);
    let right = heard(true, false, RIGHT);
    let gap = both
        .iter()
        .zip(&right)
        .map(|(a, b)| (a[0] - b[0]).abs())
        .fold(0.0, f32::max);
    assert!(gap < 1.0e-6, "the left is not heard: {gap}");
    // The left side chosen: the right's not heard.
    let left = heard(false, true, LEFT);
    let both_left = heard(true, true, LEFT);
    let gap = both_left
        .iter()
        .zip(&left)
        .map(|(a, b)| (a[0] - b[0]).abs())
        .fold(0.0, f32::max);
    assert!(gap < 1.0e-6, "the right is not heard: {gap}");
    assert!(energy(&left) > 1.0 && energy(&right) > 1.0);
    // What is not heard is still reported: its track plays.
    let controls = stage(true, true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, BAR / 2);
    let state = controls.snapshot();
    assert_eq!(state.side, RIGHT);
    assert!(
        state.levels[SET + KEYS] > 0.01,
        "the left's keys play, unheard"
    );
}

#[test]
fn a_switch_lands_on_the_next_bar_line() {
    let controls = stage(true, true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let reference = |right: bool, left: bool, on: usize| {
        let controls = stage(right, left);
        side(&controls, on);
        controls.set_playing(true);
        render_more(&mut Engine::new(RATE, Arc::clone(&controls)), BAR * 3)
    };
    let right = reference(true, false, RIGHT);
    let left = reference(false, true, LEFT);
    // Half way through the second bar, the left is asked for.
    let mut heard = render_more(&mut engine, BAR + BAR / 2);
    side(&controls, LEFT);
    heard.extend(render_more(&mut engine, BAR + BAR / 2));
    assert_eq!(controls.snapshot().side, LEFT);
    // Up to the bar line, the right alone, sample for sample.
    let gap = heard[..BAR * 2]
        .iter()
        .zip(&right[..BAR * 2])
        .map(|(a, b)| (a[0] - b[0]).abs())
        .fold(0.0, f32::max);
    assert!(gap < 1.0e-6, "nothing changes before the bar line: {gap}");
    // A moment after it, the left alone.
    let after = BAR * 2 + 2_000..BAR * 3;
    let ratio = energy(&heard[after.clone()]) / energy(&left[after.clone()]);
    assert!(
        (0.98..1.02).contains(&ratio),
        "the left from the bar line: {ratio}"
    );
    assert!(energy(&right[after.clone()]) > 1.0);
    // No click: the held chord fades in over a couple of milliseconds.
    let jump = heard[BAR * 2 - 10..BAR * 2 + 400]
        .windows(2)
        .map(|pair| (pair[1][0] - pair[0][0]).abs())
        .fold(0.0, f32::max);
    assert!(jump < 0.2, "a jump of {jump}");
}

#[test]
fn a_switch_asked_back_before_its_bar_line_is_called_off() {
    let plain = {
        let controls = stage(true, true);
        controls.set_playing(true);
        render_more(&mut Engine::new(RATE, Arc::clone(&controls)), BAR * 2)
    };
    let controls = stage(true, true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut heard = render_more(&mut engine, BAR / 2);
    side(&controls, LEFT);
    heard.extend(render_more(&mut engine, BAR / 4));
    side(&controls, RIGHT);
    heard.extend(render_more(&mut engine, BAR + BAR / 4));
    assert!(heard == plain, "called off: as though never asked");
    assert_eq!(controls.snapshot().side, RIGHT);
}

#[test]
fn a_switch_now_or_while_stopped_is_heard_at_once() {
    let controls = stage(true, true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, BAR / 2);
    controls.set_global(GlobalParam::SideLands, 1.0);
    side(&controls, LEFT);
    render_more(&mut engine, 1_024);
    assert_eq!(controls.snapshot().side, LEFT, "at once");
    // Stopped, it is the side heard when the loop starts.
    controls.set_global(GlobalParam::SideLands, 0.0);
    controls.set_playing(false);
    render_more(&mut engine, 1_024);
    side(&controls, RIGHT);
    render_more(&mut engine, 1_024);
    assert_eq!(controls.snapshot().side, RIGHT);
}
