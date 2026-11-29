//! The whole-song effects of the laptop, rendered offline: each does what
//! it says, keeps time, leaves the music exactly as it was once it has died
//! away, does not care how the output is chopped up, and does not blow up
//! when everything is held at once.

use std::f32::consts::TAU;
use std::sync::Arc;

use groovebox_core::params::{BASS, HAT, KEYS, KICK, LEAD, SNARE};
use groovebox_core::{
    Controls, DECK_AT_REST, DECK_VALUES, Engine, GlobalParam, MAX_STEPS, Note, TRACKS,
};

const RATE: f32 = 48_000.0;
/// At 120 BPM a step is 6000 frames and a beat 24000.
const STEP: usize = 6_000;
const BEAT: usize = 24_000;
/// The effects that sit on the master bus and leave the song's clock alone.
const ON_THE_BUS: [&str; 7] = [
    "lows", "highs", "crush", "gate", "throw", "freeze", "rewind",
];

fn set(controls: &Controls, name: &str, value: f32) {
    let param = GlobalParam::from_name(name).unwrap_or_else(|| panic!("no parameter {name}"));
    controls.set_global(param, value);
}

fn set_track(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(controls.set_track_param_named(track, name, value), "{name}");
}

/// Renders in blocks of the size Godot uses.
fn render(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

fn left(frames: &[[f32; 2]]) -> Vec<f32> {
    frames.iter().map(|frame| frame[0]).collect()
}

fn rms(samples: &[f32]) -> f32 {
    (samples.iter().map(|sample| sample * sample).sum::<f32>() / samples.len().max(1) as f32).sqrt()
}

fn deck_value(controls: &Controls, name: &str) -> f32 {
    let index = DECK_VALUES.iter().position(|value| *value == name).unwrap();
    controls.snapshot().deck[index]
}

/// Every track busy, at 120 BPM, one bar long, with sends to the echo and
/// the reverb so there are tails to look after.
fn busy() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..16 {
        if step % 4 == 0 {
            controls.set_step_notes(KICK, step, &[Note::new(60, 127, 1)]);
        }
        if step % 8 == 4 {
            controls.set_step_notes(SNARE, step, &[Note::new(60, 110, 1)]);
        }
        if step % 2 == 1 {
            controls.set_step_notes(HAT, step, &[Note::new(60, 90, 1)]);
        }
        if step % 3 == 0 {
            controls.set_step_notes(BASS, step, &[Note::new(33 + (step % 5) as u8, 120, 2)]);
        }
        if step % 8 == 0 {
            let chord = [48, 55, 60, 64].map(|pitch| Note::new(pitch, 100, 6));
            controls.set_step_notes(KEYS, step, &chord);
        }
        if step % 5 != 4 {
            controls.set_step_notes(LEAD, step, &[Note::new(57 + (step * 7 % 12) as u8, 127, 1)]);
        }
    }
    for track in 0..TRACKS {
        set_track(&controls, track, "reverb", 0.2);
        set_track(&controls, track, "echo", 0.15);
    }
    controls.set_playing(true);
    controls
}

/// A hat on every beat and nothing else: exact silence between the hits.
fn beats() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in (0..16).step_by(4) {
        controls.set_step_notes(HAT, step, &[Note::new(60, 127, 1)]);
    }
    controls.set_playing(true);
    controls
}

/// One plain sine on the lead, held for the whole of a four-bar pattern.
fn held_tone(pitch: u8) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for (name, value) in [
        ("level", 0.5),
        ("echo", 0.0),
        ("reverb", 0.0),
        ("duck", 0.0),
        ("vel_amp", 0.0),
        ("osc1_shape", 0.0),
        ("osc1_level", 1.0),
        ("osc2_level", 0.0),
        ("fm", 0.0),
        ("cutoff", 18_000.0),
        ("filter_env", 0.0),
        ("attack", 0.001),
        ("sustain", 1.0),
        ("release", 0.005),
        ("vel_tone", 0.0),
        ("tine", 0.0),
        ("chorus", 0.0),
    ] {
        set_track(&controls, LEAD, name, value);
    }
    set(&controls, "length", MAX_STEPS as f32);
    controls.set_step_notes(LEAD, 0, &[Note::new(pitch, 127, MAX_STEPS as u8)]);
    controls.set_playing(true);
    controls
}

/// How much of a signal's energy is below `hz`, through an eighth-order
/// Butterworth low-pass (four biquads in a row).
fn share_below(samples: &[f32], hz: f32) -> f32 {
    let w = TAU * hz / RATE;
    let mut low = 0.0_f64;
    let mut all = 0.0_f64;
    // The Qs of an eighth-order Butterworth.
    let stages: Vec<[f32; 5]> = [0.5098, 0.6013, 0.9000, 2.5629]
        .iter()
        .map(|q| {
            let alpha = w.sin() / (2.0 * q);
            let a0 = 1.0 + alpha;
            let b1 = (1.0 - w.cos()) / a0;
            [
                b1 / 2.0,
                b1,
                b1 / 2.0,
                -2.0 * w.cos() / a0,
                (1.0 - alpha) / a0,
            ]
        })
        .collect();
    let mut memory = vec![[0.0_f32; 4]; stages.len()];
    for (index, sample) in samples.iter().enumerate() {
        let mut value = *sample;
        for (stage, past) in stages.iter().zip(&mut memory) {
            let [b0, b1, b2, a1, a2] = *stage;
            let out = b0 * value + b1 * past[0] + b2 * past[1] - a1 * past[2] - a2 * past[3];
            *past = [value, past[0], out, past[2]];
            value = out;
        }
        // The filter needs a moment to settle.
        if index >= 2_000 {
            low += f64::from(value * value);
            all += f64::from(sample * sample);
        }
    }
    (low / all.max(1.0e-30)) as f32
}

/// How strongly one frequency is present.
fn tone_level(samples: &[f32], hz: f32) -> f32 {
    let (mut re, mut im) = (0.0_f32, 0.0_f32);
    for (index, sample) in samples.iter().enumerate() {
        let angle = TAU * hz * index as f32 / RATE;
        re += sample * angle.cos();
        im += sample * angle.sin();
    }
    (re * re + im * im).sqrt() * 2.0 / samples.len() as f32
}

/// Indices where sound starts after a stretch of exact silence. A sound
/// already going at the start is not one.
fn onsets(samples: &[f32]) -> Vec<usize> {
    let mut found = Vec::new();
    let mut quiet = 0;
    for (index, sample) in samples.iter().enumerate() {
        if *sample == 0.0 {
            quiet += 1;
        } else {
            if quiet >= 64 {
                found.push(index);
            }
            quiet = 0;
        }
    }
    found
}

#[test]
fn each_effect_hands_the_music_back_untouched_once_it_has_died_away() {
    for name in ON_THE_BUS {
        let plain = busy();
        let held = busy();
        let mut untouched = Engine::new(RATE, Arc::clone(&plain));
        let mut played = Engine::new(RATE, Arc::clone(&held));
        let _ = render(&mut untouched, 48_000);
        let _ = render(&mut played, 48_000);
        set(&held, name, 1.0);
        let a = render(&mut untouched, 72_000);
        let b = render(&mut played, 72_000);
        assert!(a != b, "{name}: holding it changes the sound");
        set(&held, name, 0.0);
        // Long enough for the echo's and the cloud's tails to die away.
        let _ = render(&mut untouched, 12 * 48_000);
        let _ = render(&mut played, 12 * 48_000);
        let a = render(&mut untouched, 48_000);
        let b = render(&mut played, 48_000);
        assert!(a == b, "{name}: afterwards the music is exactly as it was");
        assert_eq!(
            held.snapshot().deck,
            DECK_AT_REST,
            "{name}: and it reports so"
        );
    }
}

/// Renders `total` frames, setting parameters at exact frames (`cues`), in
/// one piece between cues or chopped up into odd sizes.
fn render_with_cues(
    controls: &Arc<Controls>,
    total: usize,
    cues: &[(usize, &str, f32)],
    chopped: bool,
) -> Vec<[f32; 2]> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; total];
    let mut done = 0;
    let mut sizes = [1, 7, 64, 441, 512, 1_000].into_iter().cycle();
    while done < total {
        for (at, name, value) in cues {
            if *at == done {
                set(controls, name, *value);
            }
        }
        let next_cue = cues
            .iter()
            .map(|(at, _, _)| *at)
            .filter(|at| *at > done)
            .min()
            .unwrap_or(total);
        let size = if chopped {
            sizes.next().unwrap().min(next_cue - done)
        } else {
            next_cue - done
        };
        engine.render(&mut out[done..done + size]);
        done += size;
    }
    out
}

#[test]
fn output_does_not_depend_on_block_size_with_every_effect_going_in_and_out() {
    let cues: [(usize, &str, f32); 20] = [
        (0, "slow", 1.0),
        (0, "lows", 1.0),
        (30_000, "gate", 1.0),
        (30_000, "throw", 1.0),
        (30_000, "crush", 0.6),
        (60_000, "slow", 0.0),
        (60_000, "freeze", 1.0),
        (60_000, "highs", 1.0),
        (75_000, "throw", 0.0),
        (90_000, "lows", 0.0),
        (90_000, "rewind", 1.0),
        (90_000, "stop", 1.0),
        (130_000, "stop", 0.0),
        (130_000, "rewind", 0.0),
        (130_000, "freeze", 0.0),
        (150_000, "gate", 0.0),
        (150_000, "highs", 0.0),
        (150_000, "crush", 0.0),
        (150_000, "fx", 1.0),
        (170_000, "fx", 0.0),
    ];
    let whole = render_with_cues(&busy(), 220_000, &cues, false);
    let chopped = render_with_cues(&busy(), 220_000, &cues, true);
    assert!(whole.iter().any(|frame| frame[0].abs() > 0.1));
    assert!(whole == chopped, "block size changed the output");
}

#[test]
fn everything_held_at_once_stays_in_range_and_comes_back_to_silence() {
    let controls = busy();
    controls.set_tempo(140.0);
    set(&controls, "tape_drive", 0.6);
    set(&controls, "tape_wow", 0.8);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 24_000);
    for name in ON_THE_BUS.iter().chain(&["slow", "fx"]) {
        set(&controls, name, 1.0);
    }
    let held = render(&mut engine, 6 * 48_000);
    // And the tape stop on top, then let go of it again.
    set(&controls, "stop", 1.0);
    let stopped = render(&mut engine, 2 * 48_000);
    set(&controls, "stop", 0.0);
    let started = render(&mut engine, 2 * 48_000);
    for frames in [&held, &stopped, &started] {
        assert!(
            frames.iter().all(|frame| frame
                .iter()
                .all(|value| value.is_finite() && value.abs() <= 1.0)),
            "everything stays a number between -1 and 1"
        );
    }
    let loud = held.iter().filter(|frame| frame[0].abs() > 0.98).count();
    assert!(
        loud < held.len() / 50,
        "and does not pile up into a wall: {loud}"
    );

    for name in ON_THE_BUS.iter().chain(&["slow", "fx"]) {
        set(&controls, name, 0.0);
    }
    controls.set_playing(false);
    // The engine's own echo and reverb take as long as this to reach exact
    // silence (see `a_song_fades_to_exact_silence_after_it_stops`).
    let _ = render(&mut engine, 39 * 48_000);
    let end = render(&mut engine, 48_000);
    assert!(
        end.iter().all(|frame| *frame == [0.0; 2]),
        "let go and stopped, it all dies away to exact silence"
    );
    assert_eq!(controls.snapshot().deck, DECK_AT_REST);
}

#[test]
fn slowing_down_halves_the_tempo_and_the_pitch() {
    let controls = beats();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let plain = left(&render(&mut engine, 3 * BEAT));
    let spaced: Vec<usize> = onsets(&plain)
        .windows(2)
        .map(|pair| pair[1] - pair[0])
        .collect();
    assert_eq!(spaced, [BEAT], "a hit every beat to begin with");

    set(&controls, "slow", 1.0);
    // Two beats to get there; a little more for good measure.
    let _ = render(&mut engine, 3 * BEAT);
    assert_eq!(
        deck_value(&controls, "speed"),
        0.5,
        "then it runs at half speed"
    );
    let slowed = left(&render(&mut engine, 6 * 2 * BEAT));
    let hits = onsets(&slowed);
    assert!(hits.len() >= 4, "{hits:?}");
    for pair in hits.windows(2) {
        let gap = pair[1] - pair[0];
        assert!(gap.abs_diff(2 * BEAT) <= 2, "a hit every two beats: {gap}");
    }

    set(&controls, "slow", 0.0);
    let _ = render(&mut engine, 2 * BEAT);
    assert_eq!(controls.snapshot().deck, DECK_AT_REST, "back to full speed");
    let back = left(&render(&mut engine, 4 * BEAT));
    for pair in onsets(&back).windows(2) {
        assert_eq!(pair[1] - pair[0], BEAT, "and exactly in time again");
    }

    // A tone an octave down.
    let tone = held_tone(69);
    let mut engine = Engine::new(RATE, Arc::clone(&tone));
    let before = left(&render(&mut engine, 24_000));
    set(&tone, "slow", 1.0);
    let _ = render(&mut engine, 3 * BEAT);
    let after = left(&render(&mut engine, 24_000));
    assert!(tone_level(&before[4_000..], 440.0) > 0.2);
    assert!(
        tone_level(&after, 220.0) > 0.2,
        "{}",
        tone_level(&after, 220.0)
    );
    assert!(
        tone_level(&after, 440.0) < 0.02,
        "{}",
        tone_level(&after, 440.0)
    );
}

#[test]
fn a_stopped_tape_is_silent_and_the_song_waits_for_it() {
    let controls = beats();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, BEAT + STEP);
    set(&controls, "stop", 1.0);
    let braking = left(&render(&mut engine, BEAT + 2_000));
    assert!(
        rms(&braking[..6_000]) > 0.0,
        "it winds down rather than cutting out"
    );
    let step = controls.snapshot().step;
    let stopped = render(&mut engine, 48_000);
    assert!(
        stopped.iter().all(|frame| *frame == [0.0; 2]),
        "stopped, it is silent"
    );
    assert_eq!(
        controls.snapshot().step,
        step,
        "and the song does not move on"
    );
    assert_eq!(deck_value(&controls, "speed"), 0.0);

    set(&controls, "stop", 0.0);
    let _ = render(&mut engine, BEAT);
    assert_eq!(
        controls.snapshot().deck,
        DECK_AT_REST,
        "it gets going again"
    );
    let going = left(&render(&mut engine, 4 * BEAT));
    let hits = onsets(&going);
    assert!(hits.len() >= 3);
    for pair in hits.windows(2) {
        assert_eq!(pair[1] - pair[0], BEAT, "in time, from where it stopped");
    }
}

#[test]
fn bass_only_keeps_the_bass_and_highs_only_the_highs() {
    let measure = |name: &str| {
        let controls = busy();
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let _ = render(&mut engine, 24_000);
        set(&controls, name, 1.0);
        let _ = render(&mut engine, 2 * STEP + 100);
        assert!(
            deck_value(&controls, name) == 1.0,
            "{name} is all the way in"
        );
        share_below(&left(&render(&mut engine, 4 * BEAT)), 400.0)
    };
    let plain = {
        let controls = busy();
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let _ = render(&mut engine, 24_000);
        share_below(&left(&render(&mut engine, 4 * BEAT)), 400.0)
    };
    let lows = measure("lows");
    let highs = measure("highs");
    assert!(plain > 0.3 && plain < 0.97, "the song has both: {plain}");
    assert!(lows > 0.99, "bass only: {lows}");
    assert!(highs < 0.03, "highs only: {highs}");
}

#[test]
fn the_crusher_makes_a_pure_tone_rough() {
    let rough = |amount: f32| {
        let controls = held_tone(57);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        set(&controls, "crush", amount);
        let _ = render(&mut engine, BEAT);
        1.0 - share_below(&left(&render(&mut engine, BEAT)), 2_000.0)
    };
    let clean = rough(0.0);
    let crushed = rough(1.0);
    assert!(clean < 0.001, "a sine has nothing up high: {clean}");
    assert!(crushed > 0.01, "crushed, it buzzes: {crushed}");
}

#[test]
fn the_gate_chops_on_the_sixteenths() {
    let controls = held_tone(57);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 4 * STEP + 100);
    set(&controls, "gate", 1.0);
    let out = left(&render(&mut engine, 2 * 16 * STEP));
    let pattern = [
        true, false, true, true, true, false, true, true, true, false, true, false, true, true,
        true, true,
    ];
    // The output starts a hundred frames into step 4; the gate begins on
    // step 5.
    let start = |step: usize| step * STEP - (4 * STEP + 100);
    for step in 6..30 {
        let open = rms(&out[start(step) + 600..start(step) + 3_000]);
        let tail = rms(&out[start(step) + 4_200..start(step) + 5_800]);
        if pattern[step % 16] {
            assert!(open > 0.1, "step {step} is open: {open}");
        } else {
            assert!(open < 1.0e-3, "step {step} is shut: {open}");
        }
        assert!(tail < 1.0e-3, "and the end of every step is shut: {tail}");
    }
    let before = rms(&out[..start(5)]);
    assert!(before > 0.1, "it waits for the next sixteenth");
}

#[test]
fn a_thrown_hit_echoes_a_dotted_eighth_apart_and_rings_on() {
    let controls = Arc::new(Controls::new());
    set(&controls, "length", MAX_STEPS as f32);
    controls.set_step_notes(HAT, 4, &[Note::new(60, 127, 1)]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 4 * STEP - 1_024);
    set(&controls, "throw", 1.0);
    let _ = render(&mut engine, 2_048);
    // Let go long before the first repeat.
    set(&controls, "throw", 0.0);
    let start = 4 * STEP + 1_024;
    let out = render(&mut engine, 16 * STEP);
    let level = |side: usize, from: usize| {
        let samples: Vec<f32> = out[from - start..from - start + 2_000]
            .iter()
            .map(|frame| frame[side])
            .collect();
        rms(&samples)
    };
    let hit = 4 * STEP;
    let quiet = level(0, hit + 2 * STEP);
    let first = level(0, hit + 3 * STEP);
    let second = level(1, hit + 6 * STEP);
    let third = level(0, hit + 9 * STEP);
    assert!(
        quiet < 1.0e-3,
        "nothing between the hit and its echo: {quiet}"
    );
    assert!(first > 0.01, "the first repeat, on the left: {first}");
    assert!(
        second > 0.002 && second < first,
        "the second, on the right: {second}"
    );
    assert!(
        third > 0.0005 && third < second,
        "the third, left again: {third}"
    );
    assert!(level(1, hit + 3 * STEP) < first / 4.0, "ping-pong");
}

#[test]
fn the_freeze_holds_the_music_still_until_it_is_let_go() {
    let controls = busy();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 2 * BEAT - 200);
    set(&controls, "freeze", 1.0);
    let _ = render(&mut engine, 2 * BEAT);
    assert!(
        deck_value(&controls, "freeze") == 1.0,
        "the cloud has taken over"
    );
    // The song stops: what is heard is the cloud alone.
    controls.set_playing(false);
    let held = left(&render(&mut engine, 4 * BEAT));
    let early = rms(&held[BEAT..2 * BEAT]);
    let late = rms(&held[3 * BEAT..]);
    assert!(early > 0.01, "something is held: {early}");
    assert!(
        late > early * 0.6 && late < early * 1.3,
        "and it holds still: {early} {late}"
    );

    set(&controls, "freeze", 0.0);
    let _ = render(&mut engine, 5 * 48_000);
    let after = left(&render(&mut engine, 24_000));
    assert!(
        rms(&after) < 1.0e-4,
        "let go, it fades away: {}",
        rms(&after)
    );
    assert_eq!(deck_value(&controls, "freeze"), 0.0);
}

#[test]
fn the_spin_back_plays_the_past_backwards_and_the_music_returns_on_the_beat() {
    let controls = beats();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 2 * BEAT + STEP);
    set(&controls, "rewind", 1.0);
    let spun = left(&render(&mut engine, 4 * BEAT));
    assert!(
        rms(&spun[..BEAT]) > 0.005,
        "what was played comes back past"
    );
    // A second and a quarter later it has stopped spinning: nothing at all.
    let after_spin = 60_000;
    assert!(spun[after_spin..].iter().all(|sample| *sample == 0.0));
    assert!(deck_value(&controls, "rewind") == 1.0);

    // Let go half way through step 25: the music is back on step 28.
    let now = 6 * BEAT + STEP;
    let _ = render(&mut engine, 25 * STEP + STEP / 2 - now);
    set(&controls, "rewind", 0.0);
    let start = 25 * STEP + STEP / 2;
    let back = left(&render(&mut engine, 2 * BEAT));
    let first = onsets(&back)[0] + start;
    assert_eq!(first, 28 * STEP, "on the next beat line, exactly");
}

#[test]
fn let_go_as_the_song_starts_again_the_spin_back_drops_it_in_on_the_one() {
    // What the laptop does: let go, and start the song again from its top,
    // at once. The music is back on the song's first beat: it is on a beat
    // line already.
    let controls = beats();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let _ = render(&mut engine, 2 * BEAT + STEP);
    set(&controls, "rewind", 1.0);
    let spun = left(&render(&mut engine, 4 * BEAT));
    assert!(
        spun[60_000..].iter().all(|sample| *sample == 0.0),
        "spun back to a stop"
    );
    set(&controls, "rewind", 0.0);
    controls.set_playing(false);
    controls.set_playing(true);
    let back = left(&render(&mut engine, 2 * BEAT));
    let one = rms(&back[..STEP]);
    assert!(one > 0.005, "the hit on the one is heard: {one}");
    assert!(back[0] != 0.0, "from its first sample");
}

#[test]
fn the_deck_reports_what_each_effect_is_doing() {
    for (name, value) in [
        ("lows", "lows"),
        ("highs", "highs"),
        ("crush", "crush"),
        ("gate", "gate"),
        ("throw", "throw"),
        ("freeze", "freeze"),
        ("rewind", "rewind"),
        ("slow", "slow"),
        ("stop", "stop"),
    ] {
        let controls = busy();
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let _ = render(&mut engine, 4_800);
        assert_eq!(
            controls.snapshot().deck,
            DECK_AT_REST,
            "{name}: nothing at first"
        );
        set(&controls, name, 1.0);
        let _ = render(&mut engine, 2 * BEAT);
        assert!(
            deck_value(&controls, value) > 0.9,
            "{name}: {value} reports it"
        );
        set(&controls, name, 0.0);
        let _ = render(&mut engine, 12 * 48_000);
        assert_eq!(
            controls.snapshot().deck,
            DECK_AT_REST,
            "{name}: and then nothing again"
        );
    }
}
