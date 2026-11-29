//! Loops of up to eight bars (iteration 15, package A): a track of eight
//! bars plays its eighth bar and goes round, beside a track of one bar that
//! goes round eight times meanwhile.

use std::sync::Arc;

use groovebox_core::params::{HAT, KICK};
use groovebox_core::{Controls, Engine, GlobalParam, MAX_STEPS, Note};

const BLOCK: usize = 512;
const RATE: f32 = 48_000.0;
/// At 120 beats a minute a step is an eighth of a second.
const STEP: usize = 6_000;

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

fn render(engine: &mut Engine, frames: usize) -> Vec<f32> {
    let mut out = [[0.0; 2]; BLOCK];
    let mut heard = Vec::with_capacity(frames);
    let mut left = frames;
    while left > 0 {
        let now = left.min(BLOCK);
        engine.render(&mut out[..now]);
        heard.extend(out[..now].iter().map(|frame| frame[0]));
        left -= now;
    }
    heard
}

#[test]
fn a_track_eight_bars_long_plays_its_last_bar_and_goes_round() {
    assert_eq!(MAX_STEPS, 128, "eight bars of sixteen steps");
    let controls = Arc::new(Controls::new());
    controls.set_tempo(120.0);
    controls.set_global(GlobalParam::Length, 16.0);
    for track in [KICK, HAT] {
        assert!(controls.set_track_param_named(track, "decay", 0.01));
    }
    let hit = [Note::new(60, 127, 1)];
    // The kick: one bar, on its one. The hat: eight bars, on the second beat
    // of the first bar and the second beat of the eighth.
    controls.set_step_notes(KICK, 0, &hit);
    controls.set_track_length(KICK, 16);
    controls.set_step_notes(HAT, 4, &hit);
    controls.set_step_notes(HAT, 116, &hit);
    controls.set_track_length(HAT, 128);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Two times round the eight bars, and a step more.
    let heard = render(&mut engine, (2 * 128 + 1) * STEP);
    // The kick's sixteen bars, and its first of the third time round.
    let mut expected: Vec<usize> = (0..=16).map(|bar| bar * 16 * STEP).collect();
    expected.extend([4, 116, 128 + 4, 128 + 116].map(|step| step * STEP));
    expected.sort_unstable();
    let got = onsets(&heard);
    assert_eq!(got.len(), expected.len(), "every hit, and no more: {got:?}");
    for (at, wanted) in got.iter().zip(&expected) {
        assert!(
            at.abs_diff(*wanted) <= 2,
            "a hit at {at}, wanted at {wanted}"
        );
    }
}

#[test]
fn the_song_s_step_counts_through_eight_bars() {
    let controls = Arc::new(Controls::new());
    controls.set_tempo(120.0);
    controls.set_global(GlobalParam::Length, 128.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into the eighth bar: step 120 is heard.
    render(&mut engine, 120 * STEP + STEP / 2);
    let step = controls.snapshot().step.expect("playing");
    assert!(
        (119..=121).contains(&step),
        "the eighth bar is counted: step {step}"
    );
    // And round again to the top.
    render(&mut engine, 10 * STEP);
    let step = controls.snapshot().step.expect("playing");
    assert!(step < 8, "round to the top: step {step}");
}
