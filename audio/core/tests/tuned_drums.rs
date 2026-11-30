//! Iteration 16, package D, checked on rendered audio: a drum hit tuned by
//! its own pitch (and two voices a drum, so that two tunes ring together),
//! a second cymbal beside the first, the jingles of a tambourine, and a drum
//! looping a length of steps of its own, running free against the bar.

use std::sync::Arc;
use std::time::Instant;

use groovebox_core::params::{CLAP, CYMBAL, CYMBAL_B, HAT, KICK, PERC, SNARE, TOM};
use groovebox_core::{
    Controls, DRUM_PITCH, Engine, MAX_TUNE, Note, STEPS_PER_BAR, TRACK_TABLE, drum_tune,
};

const RATE: f32 = 48_000.0;
/// Samples in a step at the engine's 120 BPM.
const STEP: usize = 6_000;

fn set(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(
        controls.set_track_param_named(track, name, value),
        "{} has no parameter {name}",
        TRACK_TABLE[track].id
    );
}

/// A hit at a tune, as a drum note carries it: in its pitch.
fn tuned(tune: i8, velocity: u8) -> Note {
    Note::new((i16::from(DRUM_PITCH) + i16::from(tune)) as u8, velocity, 1)
}

/// Controls that play only these hits, on a loop of `steps`, every other
/// track's level at nothing but the tracks named.
fn playing(hits: &[(usize, usize, Note)], steps: usize) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for track in 0..TRACK_TABLE.len() {
        controls.clear_track(track);
    }
    for (track, step, note) in hits {
        controls.set_step_notes(*track, *step, &[*note]);
    }
    for track in 0..9 {
        controls.set_track_length(track, steps);
    }
    controls.set_playing(true);
    controls
}

/// The left channel of a fresh engine.
fn render(controls: &Arc<Controls>, frames: usize) -> Vec<f32> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out.iter().map(|frame| frame[0]).collect()
}

/// How often the signal rises through zero, a second: the pitch of a sine,
/// and twice the middle of a narrow band of noise, more or less.
fn crossings(samples: &[f32]) -> f32 {
    let rising = samples
        .windows(2)
        .filter(|pair| pair[0] <= 0.0 && pair[1] > 0.0)
        .count();
    rising as f32 * RATE / samples.len() as f32
}

/// The pitch of something close to a sine: rising zero crossings, the
/// first and the last placed between their samples.
fn pitch_of(samples: &[f32]) -> f32 {
    let mut places = Vec::new();
    for (index, pair) in samples.windows(2).enumerate() {
        if pair[0] <= 0.0 && pair[1] > 0.0 {
            places.push(index as f32 + pair[0] / (pair[0] - pair[1]));
        }
    }
    assert!(places.len() > 2, "no pitch to be heard");
    (places.len() - 1) as f32 * RATE / (places[places.len() - 1] - places[0])
}

/// How much of a frequency there is (Goertzel, through a Hann window so
/// that a loud note nearby leaks little into it), as an amplitude.
fn amount_at(samples: &[f32], hz: f32) -> f32 {
    let w = std::f32::consts::TAU * hz / RATE;
    let count = samples.len() as f32;
    let (mut s1, mut s2) = (0.0_f32, 0.0_f32);
    for (index, sample) in samples.iter().enumerate() {
        let hann = 0.5 - 0.5 * (std::f32::consts::TAU * index as f32 / count).cos();
        let s = sample * hann + 2.0 * w.cos() * s1 - s2;
        s2 = s1;
        s1 = s;
    }
    (s1 * s1 + s2 * s2 - 2.0 * w.cos() * s1 * s2).sqrt() / count
}

/// How much of the sound is in a narrow band (a band pass of Q 20 round
/// `hz`, the textbook biquad), against all of it, by RMS.
fn share_at(samples: &[f32], hz: f32) -> f32 {
    let w = std::f32::consts::TAU * hz / RATE;
    let alpha = w.sin() / (2.0 * 20.0);
    let a0 = 1.0 + alpha;
    let (b0, b2) = (alpha / a0, -alpha / a0);
    let (a1, a2) = (-2.0 * w.cos() / a0, (1.0 - alpha) / a0);
    let (mut x1, mut x2, mut y1, mut y2) = (0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32);
    let band: Vec<f32> = samples
        .iter()
        .map(|x| {
            let y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2;
            (x2, x1, y2, y1) = (x1, *x, y1, y);
            y
        })
        .collect();
    rms(&band) / rms(samples)
}

fn rms(samples: &[f32]) -> f32 {
    (samples.iter().map(|sample| sample * sample).sum::<f32>() / samples.len() as f32).sqrt()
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

fn seconds(from: f32, to: f32) -> std::ops::Range<usize> {
    (from * RATE) as usize..(to * RATE) as usize
}

// --- a hit's own tune ---

#[test]
fn a_drum_notes_pitch_is_its_tune_up_to_two_octaves_either_way() {
    assert_eq!(drum_tune(DRUM_PITCH), 0);
    assert_eq!(drum_tune(72), 12);
    assert_eq!(drum_tune(53), -7);
    assert_eq!(drum_tune(127), MAX_TUNE);
    assert_eq!(drum_tune(0), -MAX_TUNE);
    assert_eq!(MAX_TUNE, 24);
}

#[test]
fn a_tom_hit_plays_at_its_own_tune() {
    // The tom's knobs put it at 110 Hz once its sweep has fallen.
    for (tune, hz) in [
        (0, 110.0),
        (12, 220.0),
        (-12, 55.0),
        (7, 164.81),
        (5, 146.83),
    ] {
        let controls = playing(&[(TOM, 0, tuned(tune, 110))], 16);
        let out = render(&controls, (0.45 * RATE) as usize);
        let heard = pitch_of(&out[seconds(0.15, 0.4)]);
        assert!(
            (heard / hz - 1.0).abs() < 0.02,
            "tuned {tune}: {heard:.1} Hz, not {hz}"
        );
    }
}

#[test]
fn a_conga_on_the_percussion_moves_its_body_by_its_tune() {
    let conga = |tune: i8| {
        let controls = playing(&[(PERC, 0, tuned(tune, 110))], 16);
        // The Conga's knobs (`patches/perc/conga.json`): the body at 320 Hz.
        set(&controls, PERC, "pitch", 320.0);
        set(&controls, PERC, "body", 0.9);
        set(&controls, PERC, "noise", 0.12);
        set(&controls, PERC, "noise_decay", 0.04);
        let out = render(&controls, (0.2 * RATE) as usize);
        pitch_of(&out[seconds(0.06, 0.16)])
    };
    let low = conga(0);
    assert!((low / 320.0 - 1.0).abs() < 0.02, "{low}");
    for (tune, ratio) in [(7, 1.4983), (12, 2.0), (-5, 0.7492)] {
        let heard = conga(tune) / low;
        assert!((heard / ratio - 1.0).abs() < 0.02, "tuned {tune}: {heard}");
    }
}

#[test]
fn the_noisy_drums_brighten_with_their_tune() {
    // The hat's, the clap's, the snare's and the cymbal's bands move with
    // the tune: an octave up, about twice as many crossings.
    for (track, end) in [(HAT, 0.05), (CLAP, 0.12), (SNARE, 0.1), (CYMBAL, 0.3)] {
        let brightness = |tune: i8| {
            let controls = playing(&[(track, 0, tuned(tune, 110))], 16);
            if track == SNARE {
                set(&controls, SNARE, "body", 0.0);
            }
            let out = render(&controls, (end * RATE) as usize + 100);
            crossings(&out[..(end * RATE) as usize])
        };
        let (plain, up, down) = (brightness(0), brightness(12), brightness(-12));
        let id = TRACK_TABLE[track].id;
        // (A hat's crossings near the top cannot double: at most one rise in
        // two samples.)
        assert!(
            up > plain * 1.15,
            "{id}: up an octave {up}, as tuned {plain}"
        );
        assert!(
            down < plain * 0.8,
            "{id}: down an octave {down}, as tuned {plain}"
        );
    }
}

#[test]
fn a_hit_at_another_tune_rings_on_under_the_one_that_answers_it() {
    // A low tom (55 Hz), then a high one a quarter of a second later.
    let low = tuned(-12, 110);
    let high = tuned(7, 110);
    let answered = render(&playing(&[(TOM, 0, low), (TOM, 2, high)], 16), 30_000);
    let high_alone = render(&playing(&[(TOM, 2, high)], 16), 30_000);
    let after = seconds(0.26, 0.46);
    let ringing = amount_at(&answered[after.clone()], 55.0);
    let without = amount_at(&high_alone[after], 55.0);
    assert!(
        ringing > without * 10.0,
        "the low tom rings on: {ringing} at 55 Hz, {without} with the high one alone"
    );

    // Hit at the same tune, the drum is struck again, as it always was.
    let again = playing(&[(TOM, 0, low), (TOM, 2, low)], 16);
    let mut engine = Engine::new(RATE, Arc::clone(&again));
    let mut most = 0;
    let mut out = vec![[0.0; 2]; 256];
    for _ in 0..120 {
        engine.render(&mut out);
        most = most.max(again.snapshot().voices[TOM]);
    }
    assert_eq!(most, 1, "one tune, one voice");
    let both = playing(&[(TOM, 0, low), (TOM, 2, high)], 16);
    let mut engine = Engine::new(RATE, Arc::clone(&both));
    let mut most = 0;
    for _ in 0..120 {
        engine.render(&mut out);
        most = most.max(both.snapshot().voices[TOM]);
    }
    assert_eq!(most, 2, "two tunes, two voices");
}

#[test]
fn a_third_tune_takes_the_voice_struck_longer_ago() {
    // Three toms down the kit, a step apart: three tunes, two voices.
    let controls = playing(
        &[
            (TOM, 0, tuned(7, 110)),
            (TOM, 1, tuned(0, 110)),
            (TOM, 2, tuned(-5, 110)),
        ],
        16,
    );
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut most = 0;
    let mut out = vec![[0.0; 2]; 256];
    for _ in 0..150 {
        engine.render(&mut out);
        most = most.max(controls.snapshot().voices[TOM]);
    }
    assert_eq!(most, 2);
    // The last two ring on after the third hit; the first was retuned.
    let out = render(&controls, (0.6 * RATE) as usize);
    let tail = &out[seconds(0.35, 0.55)];
    let floor = 110.0 * (-5.0_f32 / 12.0).exp2();
    let first = 110.0 * (7.0_f32 / 12.0).exp2();
    assert!(amount_at(tail, 110.0) > amount_at(tail, first) * 3.0);
    assert!(amount_at(tail, floor) > amount_at(tail, first) * 3.0);
}

#[test]
fn a_live_hit_and_a_roll_are_tuned_by_their_pitch_too() {
    let controls = playing(&[], 16);
    controls.set_playing(false);
    assert!(controls.note_on(TOM, 72, 110));
    let out = render(&controls, (0.45 * RATE) as usize);
    let heard = pitch_of(&out[seconds(0.15, 0.4)]);
    assert!((heard / 220.0 - 1.0).abs() < 0.02, "{heard}");
}

// --- the second cymbal ---

#[test]
fn the_second_cymbal_rings_beside_the_first() {
    assert_eq!(TRACK_TABLE[CYMBAL_B].id, "cymbal_b");
    assert_eq!(TRACK_TABLE[CYMBAL_B].kind, TRACK_TABLE[CYMBAL].kind);
    // A crash on the one, a ride on the eighths, in one loop.
    let mut hits = vec![(CYMBAL, 0, tuned(0, 120))];
    for step in (0..16).step_by(2) {
        hits.push((CYMBAL_B, step, tuned(0, 90)));
    }
    let controls = playing(&hits, 16);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];
    let (mut crash, mut ride) = (0.0_f32, 0.0_f32);
    let (mut crash_late, mut ride_late) = (0.0_f32, 0.0_f32);
    for block in 0..(16 * STEP / 512) {
        engine.render(&mut out);
        let state = controls.snapshot();
        crash = crash.max(state.levels[CYMBAL]);
        ride = ride.max(state.levels[CYMBAL_B]);
        if block * 512 > 8 * STEP {
            crash_late = crash_late.max(state.levels[CYMBAL]);
            ride_late = ride_late.max(state.levels[CYMBAL_B]);
        }
    }
    assert!(crash > 0.1 && ride > 0.1, "both are heard: {crash}, {ride}");
    // The crash rings on through half the bar while the ride keeps time.
    assert!(
        crash_late > 0.01 && ride_late > 0.1,
        "{crash_late}, {ride_late}"
    );
}

// --- the jingles ---

/// The percussion as a tambourine: noise all jingles, no body.
fn tambourine(controls: &Controls, jingle: f32, shake: f32) {
    set(controls, PERC, "body", 0.0);
    set(controls, PERC, "noise", 1.0);
    set(controls, PERC, "noise_decay", 0.5);
    set(controls, PERC, "noise_low", 1_500.0);
    set(controls, PERC, "noise_high", 16_000.0);
    set(controls, PERC, "jingle", jingle);
    set(controls, PERC, "jingle_hz", 5_600.0);
    set(controls, PERC, "shake", shake);
}

#[test]
fn jingles_at_nothing_are_not_worked_out() {
    let plain = playing(&[(PERC, 0, tuned(0, 110)), (SNARE, 4, tuned(0, 110))], 16);
    let turned = playing(&[(PERC, 0, tuned(0, 110)), (SNARE, 4, tuned(0, 110))], 16);
    for track in [PERC, SNARE] {
        set(&turned, track, "jingle_hz", 2_000.0);
        set(&turned, track, "shake", 0.3);
    }
    let (one, two) = (render(&plain, 3 * STEP), render(&turned, 3 * STEP));
    assert!(
        one.iter()
            .zip(&two)
            .all(|(a, b)| a.to_bits() == b.to_bits())
    );
}

#[test]
fn jingles_ring_where_they_are_tuned_and_shake_on() {
    let take = |jingle: f32, shake: f32| {
        let controls = playing(&[(PERC, 0, tuned(0, 110))], 16);
        tambourine(&controls, jingle, shake);
        render(&controls, (0.6 * RATE) as usize)
    };
    let hiss = take(0.0, 0.0);
    let struck = take(1.0, 0.0);
    let shaken = take(1.0, 0.15);
    // The jingles ring at their pitch, the plain noise all over.
    let early = seconds(0.0, 0.03);
    let peaked = |out: &[f32]| {
        share_at(&out[early.clone()], 5_600.0) / share_at(&out[early.clone()], 4_000.0)
    };
    let (ring, flat) = (peaked(&struck), peaked(&hiss));
    assert!(
        ring > flat * 3.0,
        "jingles at 5.6 kHz against 4 kHz: {ring}, noise {flat}"
    );
    // Shaken, they go on clashing: far more of them after the strike.
    let later = seconds(0.05, 0.15);
    assert!(
        rms(&shaken[later.clone()]) > rms(&struck[later.clone()]) * 4.0,
        "shaken {} against struck {}",
        rms(&shaken[later.clone()]),
        rms(&struck[later])
    );
    // About as loud as the noise they stand in for, struck and shaken.
    let whole = seconds(0.0, 0.2);
    let level = rms(&shaken[whole.clone()]) / rms(&hiss[whole]);
    assert!((0.25..4.0).contains(&level), "{level}");
    // And every one ends in exact silence.
    for out in [struck, shaken] {
        assert!(out[seconds(0.55, 0.6)].iter().all(|sample| *sample == 0.0));
    }
}

#[test]
fn a_tambourine_moves_with_its_tune() {
    let take = |tune: i8| {
        let controls = playing(&[(PERC, 0, tuned(tune, 110))], 16);
        tambourine(&controls, 1.0, 0.0);
        render(&controls, (0.05 * RATE) as usize)
    };
    let up = take(7);
    let hz = 5_600.0 * (7.0_f32 / 12.0).exp2();
    assert!(share_at(&up, hz) > share_at(&up, 5_600.0) * 2.0);
}

// --- a drum's own length ---

#[test]
fn a_loop_of_three_steps_runs_free_against_the_bar() {
    let controls = playing(&[(PERC, 0, tuned(0, 110)), (KICK, 0, tuned(0, 110))], 16);
    controls.set_track_length(PERC, 3);
    set(&controls, KICK, "mute", 1.0);
    set(&controls, PERC, "body_decay", 0.05);
    set(&controls, PERC, "noise_decay", 0.04);
    let out = render(&controls, 3 * STEPS_PER_BAR * STEP);
    let steps: Vec<usize> = onsets(&out)
        .into_iter()
        .map(|at| (at as f32 / STEP as f32).round() as usize)
        .collect();
    let every_third: Vec<usize> = (0..3 * STEPS_PER_BAR).step_by(3).collect();
    assert_eq!(
        steps, every_third,
        "a hit every three steps, across the bar lines"
    );
    // The song is the kick's bar: it goes round every 16 steps.
    assert!(!steps.contains(&16) && steps.contains(&18));
}

#[test]
fn a_loop_of_whole_bars_goes_round_with_the_song_as_it_always_has() {
    // Three bars under four: bars 1, 2, 3 and 1 again, then from the top.
    let controls = playing(&[(PERC, 32, tuned(0, 110)), (KICK, 0, tuned(0, 110))], 64);
    controls.set_track_length(PERC, 48);
    set(&controls, KICK, "mute", 1.0);
    let out = render(&controls, 8 * STEPS_PER_BAR * STEP);
    let steps: Vec<usize> = onsets(&out)
        .into_iter()
        .map(|at| (at as f32 / STEP as f32).round() as usize)
        .collect();
    assert_eq!(steps, [32, 96]);
}

#[test]
fn where_a_loop_of_steps_is_is_reported() {
    let controls = playing(&[(KICK, 0, tuned(0, 110))], 16);
    controls.set_track_length(PERC, 3);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 64];
    let mut seen = Vec::new();
    for _ in 0..(20 * STEP / 64) {
        engine.render(&mut out);
        let state = controls.snapshot();
        if let (Some(step), Some(free)) = (state.step, state.free) {
            seen.push((step, free));
        }
    }
    assert!(
        seen.contains(&(2, 18)),
        "bar 2's third step is 18 from the top"
    );
    assert!(seen.iter().all(|(step, free)| free % 16 == *step as u64));
}

// --- what it costs ---

/// What a drum costs, a sample: one hit a step on the track for eight
/// seconds, against the same engine with nothing playing. Run by hand:
/// `cargo test --release -p groovebox-core --test tuned_drums -- --ignored
/// --nocapture`. The quickest of seven rounds.
#[test]
#[ignore]
fn cost_of_a_drum() {
    let seconds = 8.0;
    let frames = (seconds * RATE) as usize;
    let time = |hits: &[(usize, usize, Note)], settings: &dyn Fn(&Controls)| {
        let controls = playing(hits, 16);
        settings(&controls);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut out = vec![[0.0; 2]; 512];
        let started = Instant::now();
        for _ in 0..frames / 512 {
            engine.render(&mut out);
        }
        started.elapsed().as_secs_f64()
    };
    let every_step = |track: usize, tunes: &[i8]| -> Vec<(usize, usize, Note)> {
        (0..16)
            .map(|step| (track, step, tuned(tunes[step % tunes.len()], 110)))
            .collect()
    };
    let none = |_: &Controls| {};
    let tambourine_on = |controls: &Controls| tambourine(controls, 1.0, 0.0);
    let shaken = |controls: &Controls| tambourine(controls, 1.0, 0.15);
    type Case<'a> = (&'a str, Vec<(usize, usize, Note)>, &'a dyn Fn(&Controls));
    let cases: Vec<Case> = vec![
        ("tom, one tune (as always)", every_step(TOM, &[0]), &none),
        (
            "tom, two tunes (two voices)",
            every_step(TOM, &[0, 7]),
            &none,
        ),
        ("percussion, plain", every_step(PERC, &[0]), &none),
        (
            "percussion, tuned by turns",
            every_step(PERC, &[0, 5]),
            &none,
        ),
        ("tambourine, struck", every_step(PERC, &[0]), &tambourine_on),
        ("tambourine, shaken", every_step(PERC, &[0]), &shaken),
        ("cymbal, one tune", every_step(CYMBAL, &[0]), &none),
        ("second cymbal", every_step(CYMBAL_B, &[0]), &none),
    ];
    let mut idle = f64::MAX;
    for _ in 0..7 {
        idle = idle.min(time(&[], &none));
    }
    println!(
        "an engine playing nothing: {:.1} ns a sample",
        idle / frames as f64 * 1.0e9
    );
    for (name, hits, settings) in cases {
        let mut best = f64::MAX;
        for _ in 0..7 {
            best = best.min(time(&hits, settings));
        }
        let nanos = (best - idle) / frames as f64 * 1.0e9;
        println!(
            "{name}: {nanos:.1} ns a sample, {:.3} % of a core",
            nanos * f64::from(RATE) / 1.0e9 * 100.0
        );
    }
}
