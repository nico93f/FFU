//! Moving a transport on, unheard (`Controls::skip`): what the game does to
//! an engine that was not rendered for a while, so that it carries on where
//! its song would be by the clock. An engine that skips is compared with one
//! that rendered the whole time, hit for hit.

use std::sync::Arc;

use groovebox_core::params::{HAT, KICK, OPEN_HAT};
use groovebox_core::{Controls, Engine, GlobalParam, Note};

const BLOCK: usize = 512;

fn hit() -> [Note; 1] {
    [Note::new(60, 127, 1)]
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

/// Hits on these steps of the song, one short drum, nothing else; playing.
fn ticks(track: usize, steps: &[usize], tempo: f32, length: usize) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    assert!(controls.set_track_param_named(track, "decay", 0.01));
    controls.set_global(GlobalParam::Length, length as f32);
    for step in steps {
        controls.set_step_notes(track, *step, &hit());
    }
    controls.set_tempo(tempo);
    controls.set_playing(true);
    controls
}

/// Renders `frames` frames (whole blocks and a last short one).
fn render(engine: &mut Engine, frames: usize, into: &mut Vec<f32>) {
    let mut out = [[0.0; 2]; BLOCK];
    let mut left = frames;
    while left > 0 {
        let now = left.min(BLOCK);
        engine.render(&mut out[..now]);
        into.extend(out[..now].iter().map(|frame| frame[0]));
        left -= now;
    }
}

#[test]
fn a_skip_lands_where_the_song_would_have_been() {
    // A step is a fraction of a sample long at 97 BPM and 44.1 kHz, and the
    // skips are not whole steps or whole blocks.
    let rate = 44_100.0;
    let song = [0, 3, 4, 8, 11, 12];
    for skipped in [BLOCK * 40, BLOCK * 40 + 333, 1, 6_820 * 16 * 7 + 4_001] {
        let along = ticks(HAT, &song, 97.0, 16);
        let skipping = ticks(HAT, &song, 97.0, 16);
        let mut whole = Engine::new(rate, Arc::clone(&along));
        let mut jumpy = Engine::new(rate, Arc::clone(&skipping));
        let (before, after) = (BLOCK * 37 + 100, BLOCK * 900);
        let mut heard = Vec::new();
        render(&mut whole, before + skipped + after, &mut heard);
        let mut jumped = Vec::new();
        render(&mut jumpy, before, &mut jumped);
        skipping.skip(skipped as u64);
        render(&mut jumpy, after, &mut jumped);
        // What was heard after the skip is what the other heard after as
        // long, a few samples in (a hit ringing over the skip is cut).
        let tail = |samples: &[f32], from: usize| -> Vec<usize> {
            onsets(&samples[from..])
                .into_iter()
                .filter(|at| *at > 200)
                .collect()
        };
        let expected = tail(&heard, before + skipped);
        assert!(expected.len() > 20, "{} hits", expected.len());
        assert_eq!(tail(&jumped, before), expected, "skipped {skipped}");
        let (a, b) = (along.snapshot(), skipping.snapshot());
        assert_eq!(a.count, b.count, "the same step since the start");
        assert_eq!(a.step, b.step);
        assert_eq!(a.beat_phase, b.beat_phase);
    }
}

#[test]
fn a_skip_carries_the_songs_step_on_round_its_loop() {
    // A four-bar song with a one-bar track: the song's step goes on round
    // its four bars, the track round its one.
    let rate = 48_000.0;
    let make = || {
        let controls = ticks(KICK, &[0], 120.0, 64);
        controls.set_track_length(KICK, 16);
        for (bar, step) in [(0, 2), (1, 6), (2, 10), (3, 14)] {
            controls.set_step_notes(HAT, bar * 16 + step, &hit());
        }
        assert!(controls.set_track_param_named(HAT, "decay", 0.01));
        controls
    };
    let (along, skipping) = (make(), make());
    let mut whole = Engine::new(rate, Arc::clone(&along));
    let mut jumpy = Engine::new(rate, Arc::clone(&skipping));
    // Three and a half loops and a bit.
    let skipped = 96_000 * 4 * 3 + 96_000 * 2 + 7_777;
    let mut heard = Vec::new();
    render(&mut whole, BLOCK * 10 + skipped + 96_000 * 6, &mut heard);
    let mut jumped = Vec::new();
    render(&mut jumpy, BLOCK * 10, &mut jumped);
    skipping.skip(skipped as u64);
    render(&mut jumpy, 96_000 * 6, &mut jumped);
    let skip_from = BLOCK * 10;
    let expected: Vec<usize> = onsets(&heard[skip_from + skipped..])
        .into_iter()
        .filter(|at| *at > 200)
        .collect();
    let got: Vec<usize> = onsets(&jumped[skip_from..])
        .into_iter()
        .filter(|at| *at > 200)
        .collect();
    assert_eq!(got, expected);
    assert_eq!(along.snapshot().step, skipping.snapshot().step);
}

#[test]
fn a_skip_does_nothing_to_a_stopped_engine_and_moves_one_that_starts() {
    let rate = 48_000.0;
    // Stopped: the skip is dropped, and the song starts from its top later.
    let stopped = ticks(HAT, &[0, 4, 8, 12], 120.0, 16);
    stopped.set_playing(false);
    let mut engine = Engine::new(rate, Arc::clone(&stopped));
    let mut out = Vec::new();
    render(&mut engine, BLOCK * 4, &mut out);
    stopped.skip(10_000);
    render(&mut engine, BLOCK * 4, &mut out);
    stopped.set_playing(true);
    let started = out.len();
    render(&mut engine, 96_000, &mut out);
    assert_eq!(
        onsets(&out[started..]),
        [0, 6_000 * 4, 6_000 * 8, 6_000 * 12]
    );
    // Starting with a skip asked for: as if it had started that long ago.
    let starting = ticks(HAT, &[0, 4, 8, 12], 120.0, 16);
    starting.skip(6_000);
    let mut engine = Engine::new(rate, Arc::clone(&starting));
    let mut out = Vec::new();
    render(&mut engine, 48_000, &mut out);
    assert_eq!(onsets(&out), [18_000, 42_000]);
    // 54,000 samples in, step 9 is about to begin: step 8 sounds.
    assert_eq!(starting.snapshot().count, Some(8));
}

#[test]
fn whoever_follows_a_skipping_engine_joins_it_where_it_is() {
    let rate = 48_000.0;
    let leader = ticks(HAT, &[0, 4, 8, 12], 120.0, 16);
    let follower = ticks(OPEN_HAT, &[2, 6, 10, 14], 120.0, 16);
    let mut led = Engine::new(rate, Arc::clone(&leader));
    let mut following = Engine::new(rate, Arc::clone(&follower));
    let (mut lead_out, mut follow_out) = (Vec::new(), Vec::new());
    render(&mut led, BLOCK, &mut lead_out);
    render(&mut following, BLOCK, &mut follow_out);
    assert!(follower.follow(&leader));
    for block in 0..800 {
        if block == 50 {
            // Not a whole number of steps: the leader's grid moves.
            leader.skip(1_000);
        }
        render(&mut led, BLOCK, &mut lead_out);
        render(&mut following, BLOCK, &mut follow_out);
    }
    // The skip came 26,112 frames in: from there the leader's song is 1,000
    // samples ahead of its frames, its beats every 24,000 samples of song.
    let after = BLOCK * 52;
    let led_hits: Vec<usize> = onsets(&lead_out)
        .into_iter()
        .filter(|at| *at > after)
        .collect();
    let followed: Vec<usize> = onsets(&follow_out)
        .into_iter()
        .filter(|at| *at > after)
        .collect();
    assert!(led_hits.len() > 10 && followed.len() > 10);
    for at in &led_hits {
        assert_eq!((at + 1_000) % 24_000, 0, "the leader on its beats: {at}");
    }
    // The follower's offbeats half a beat after them, on the new grid.
    for at in &followed {
        assert_eq!((at + 1_000) % 24_000, 12_000, "the follower: {at}");
    }
    assert_eq!(leader.snapshot().count, follower.snapshot().count);
    // Its own skips are nothing while it follows.
    follower.skip(5_000);
    render(&mut led, BLOCK * 100, &mut lead_out);
    render(&mut following, BLOCK * 100, &mut follow_out);
    assert_eq!(leader.snapshot().count, follower.snapshot().count);
}
