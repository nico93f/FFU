//! A track's lane: a second pattern it plays instead of its own while the
//! lane is held, on the same grid, exact to the sample.

use std::sync::Arc;

use groovebox_core::params::{HAT, LEAD};
use groovebox_core::{Controls, Engine, GlobalParam, Note, SONG_LENGTH, TRACK_TABLE};

const RATE: f32 = 48_000.0;
/// 120 BPM at 48 kHz: a step is exactly 6000 samples.
const STEP: usize = 6_000;

fn render_more(engine: &mut Engine, frames: usize) -> Vec<f32> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out.iter().map(|frame| frame[0]).collect()
}

/// Indices where sound starts after a stretch of exact silence.
fn onsets(samples: &[f32]) -> Vec<usize> {
    const QUIET_RUN: usize = 64;
    let mut found = Vec::new();
    let mut quiet = QUIET_RUN;
    for (index, sample) in samples.iter().enumerate() {
        if *sample == 0.0 {
            quiet += 1;
        } else {
            if quiet >= QUIET_RUN {
                found.push(index);
            }
            quiet = 0;
        }
    }
    found
}

fn set(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(
        controls.set_track_param_named(track, name, value),
        "{} has no parameter {name}",
        TRACK_TABLE[track].id
    );
}

/// A short hat on the beats of the pattern, and a lane with hits between
/// them: on the second sixteenth of each beat, and one a third of a step
/// late on the fourth (a triplet's place), so the two can be told apart by
/// when they sound.
fn hats_with_a_lane() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.02);
    for step in (0..16).step_by(4) {
        controls.set_step_notes(HAT, step, &[Note::new(60, 127, 1)]);
        controls.set_lane_notes(HAT, step + 1, &[Note::new(60, 127, 1)]);
    }
    controls.set_lane_notes(HAT, 3, &[Note::new(60, 127, 1).with_nudge(33)]);
    controls.set_tempo(120.0);
    controls.set_playing(true);
    controls
}

/// The first sample at or after step 3 and a third, as the engine places a
/// note nudged 33 hundredths.
fn nudged_place() -> usize {
    ((3.0 + 33.0 / 100.0) * STEP as f64).ceil() as usize
}

#[test]
fn a_lane_that_is_not_held_is_not_heard() {
    let controls = hats_with_a_lane();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&render_more(&mut engine, 16 * STEP));
    assert_eq!(heard, [0, 4 * STEP, 8 * STEP, 12 * STEP]);
}

#[test]
fn a_held_lane_plays_instead_of_the_pattern_exact_to_the_sample() {
    let controls = hats_with_a_lane();
    controls.hold_lane(HAT, true);
    assert!(controls.is_lane_held(HAT));
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&render_more(&mut engine, 16 * STEP));
    // The pattern's beats are gone; the lane's steps, and the nudged one a
    // third of a step after its own.
    let nudged = nudged_place();
    assert_eq!(
        heard,
        [STEP, nudged, 5 * STEP, 9 * STEP, 13 * STEP],
        "the lane, and only the lane"
    );
}

#[test]
fn letting_go_plays_the_pattern_again_from_the_next_step_read() {
    let controls = hats_with_a_lane();
    controls.hold_lane(HAT, true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into step 6: step 7 has been read already, step 8 not yet.
    let mut heard = render_more(&mut engine, 6 * STEP + 100);
    controls.hold_lane(HAT, false);
    heard.extend(render_more(&mut engine, 10 * STEP - 100));
    assert_eq!(
        onsets(&heard),
        [STEP, nudged_place(), 5 * STEP, 8 * STEP, 12 * STEP],
        "the lane until it is let go, then the pattern from the next step read"
    );
    assert!(!controls.is_lane_held(HAT));
}

#[test]
fn held_in_the_middle_it_comes_in_on_the_next_step_read() {
    let controls = hats_with_a_lane();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into step 4, whose hit has sounded; step 5 was read when it began.
    let mut heard = render_more(&mut engine, 4 * STEP + 100);
    controls.hold_lane(HAT, true);
    heard.extend(render_more(&mut engine, 12 * STEP - 100));
    // Step 5 was read from the pattern, which has nothing there: the lane
    // comes in from step 6, so its next hit is step 9's.
    assert_eq!(onsets(&heard), [0, 4 * STEP, 9 * STEP, 13 * STEP]);
}

#[test]
fn a_lane_loops_its_own_length() {
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.02);
    controls.set_global(GlobalParam::Length, 16.0);
    controls.set_lane_notes(HAT, 0, &[Note::new(60, 127, 1)]);
    controls.set_lane_notes(HAT, 4, &[Note::new(60, 127, 1)]);
    controls.set_lane_length(HAT, 3);
    assert_eq!(controls.lane_length(HAT), Some(3));
    controls.hold_lane(HAT, true);
    controls.set_tempo(120.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&render_more(&mut engine, 16 * STEP));
    // Three steps round, from the top of the song: its step 4 is never
    // reached, and step 0 comes round every third step.
    let expected: Vec<usize> = (0..16).step_by(3).map(|step| step * STEP).collect();
    assert_eq!(heard, expected);

    controls.set_lane_length(HAT, SONG_LENGTH);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&render_more(&mut engine, 16 * STEP));
    assert_eq!(heard, [0, 4 * STEP], "as long as the track's own pattern");
}

#[test]
fn a_lane_on_a_synth_track_plays_its_pitches() {
    let controls = Arc::new(Controls::new());
    set(&controls, LEAD, "echo", 0.0);
    set(&controls, LEAD, "reverb", 0.0);
    controls.set_step_notes(LEAD, 0, &[Note::new(48, 120, 4)]);
    for step in (0..16).step_by(2) {
        controls.set_lane_notes(LEAD, step, &[Note::new(72 + step as u8, 120, 1)]);
    }
    controls.set_tempo(120.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.hold_lane(LEAD, true);
    render_more(&mut engine, 2 * STEP + 10);
    let snapshot = controls.snapshot();
    assert_eq!(snapshot.notes[LEAD], Some(74), "the lane's second note");
    render_more(&mut engine, 10 * STEP);
    assert_eq!(controls.snapshot().notes[LEAD], Some(84));
    controls.clear_lane(LEAD);
    assert!(controls.lane_notes(LEAD, 2).iter().all(Option::is_none));
}

#[test]
fn reset_leaves_the_lanes_alone() {
    let controls = hats_with_a_lane();
    controls.hold_lane(HAT, true);
    controls.set_lane_length(HAT, 8);
    controls.reset();
    assert!(controls.is_lane_held(HAT));
    assert_eq!(controls.lane_length(HAT), Some(8));
    assert!(controls.lane_notes(HAT, 1)[0].is_some());
    assert!(
        controls.step_notes(HAT, 0)[0].is_none(),
        "the pattern is emptied"
    );
}
