//! The oscillators (iteration 16, package C): the first oscillator's own
//! pitch, the sub oscillator, unison on any wave of either oscillator, the
//! second's own table, the wavetable's position snapped to its frames and
//! following the key, and the matrix's three new targets. Measured from what
//! the engine plays and what it reports.

use std::f64::consts::TAU;
use std::sync::Arc;
use std::time::Instant;

use groovebox_core::params::{MOTION_VALUES, mix};
use groovebox_core::{
    Controls, Engine, GlobalParam, Note, SynthParam, TRACK_TABLE, TRACKS, track_param_index,
    wavetable,
};

const RATE: f32 = 48_000.0;

fn keys() -> usize {
    TRACK_TABLE
        .iter()
        .position(|track| track.id == "keys")
        .unwrap()
}

/// The keys alone, dry and in the middle: one plain oscillator (a sine
/// unless `settings` says otherwise), the filter open, a flat envelope and
/// velocity doing nothing, with `settings` on top.
fn plain_keys(settings: &[(&str, f32)]) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    let keys = keys();
    for track in 0..TRACKS {
        if track != keys {
            controls.set_track_param(track, mix::LEVEL, 0.0);
        }
    }
    let plain = [
        ("osc1_shape", 0.0),
        ("osc2_level", 0.0),
        ("osc2_detune", 0.0),
        ("fm", 0.0),
        ("tine", 0.0),
        ("chorus", 0.0),
        ("spread", 0.0),
        ("reverb", 0.0),
        ("echo", 0.0),
        ("cutoff", 18_000.0),
        ("resonance", 0.0),
        ("filter_key", 0.0),
        ("vel_tone", 0.0),
        ("vel_amp", 0.0),
        ("attack", 0.002),
        ("sustain", 1.0),
        ("release", 0.05),
        ("lfo_pan", 0.0),
    ];
    for (name, value) in plain.iter().chain(settings) {
        set(&controls, name, *value);
    }
    controls
}

fn set(controls: &Controls, name: &str, value: f32) {
    let param = track_param_index(keys(), name).unwrap_or_else(|| panic!("no {name}"));
    controls.set_track_param(keys(), param, value);
}

fn render_with(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

/// A note held on the keys from the start of a render: the render after
/// its first fifth of a second, both sides.
fn held(settings: &[(&str, f32)], pitch: u8, velocity: u8, seconds: f32) -> Vec<[f32; 2]> {
    let controls = plain_keys(settings);
    controls.note_on(keys(), pitch, velocity);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let out = render_with(&mut engine, ((seconds + 0.2) * RATE) as usize);
    out[(0.2 * RATE) as usize..].to_vec()
}

fn side(frames: &[[f32; 2]], which: usize) -> Vec<f64> {
    frames.iter().map(|frame| f64::from(frame[which])).collect()
}

fn rms(signal: &[f64]) -> f64 {
    (signal.iter().map(|sample| sample * sample).sum::<f64>() / signal.len().max(1) as f64).sqrt()
}

/// The frequency of a signal from its rising zero crossings, each placed
/// between its two samples: (crossings - 1) cycles from the first to the
/// last.
fn frequency(signal: &[f64]) -> f64 {
    let mut crossings = Vec::new();
    for (index, pair) in signal.windows(2).enumerate() {
        if pair[0] < 0.0 && pair[1] >= 0.0 {
            crossings.push(index as f64 + pair[0] / (pair[0] - pair[1]));
        }
    }
    assert!(crossings.len() > 2, "it does not cross zero");
    let cycles = (crossings.len() - 1) as f64;
    cycles / (crossings[crossings.len() - 1] - crossings[0]) * f64::from(RATE)
}

/// How strong one frequency is in a signal: a Hann-windowed Goertzel, as an
/// amplitude (a sine of amplitude 1 at that frequency is about 1).
fn tone(signal: &[f64], hz: f64) -> f64 {
    let count = signal.len() as f64;
    let turn = TAU * hz / f64::from(RATE);
    let (mut re, mut im) = (0.0, 0.0);
    for (index, sample) in signal.iter().enumerate() {
        let window = 0.5 - 0.5 * (TAU * index as f64 / count).cos();
        re += sample * window * (turn * index as f64).cos();
        im -= sample * window * (turn * index as f64).sin();
    }
    2.0 * (re * re + im * im).sqrt() / (count * 0.5)
}

fn cents(hz: f64, offset: f64) -> f64 {
    hz * (offset / 1_200.0).exp2()
}

const A4: f64 = 440.0;

#[test]
fn the_first_oscillator_has_a_pitch_of_its_own() {
    // A fifth up, and a quarter of a semitone down: the sine where they say,
    // to a hundredth of a hertz.
    let fifth = frequency(&side(&held(&[("osc1_semi", 7.0)], 69, 100, 1.0), 0));
    let want = A4 * (7.0_f64 / 12.0).exp2();
    assert!((fifth - want).abs() < 0.01, "{fifth} Hz, not {want}");
    let flat = frequency(&side(&held(&[("osc1_detune", -25.0)], 69, 100, 1.0), 0));
    let want = cents(A4, -25.0);
    assert!((flat - want).abs() < 0.01, "{flat} Hz, not {want}");
    // At its defaults, the note.
    let note = frequency(&side(&held(&[], 69, 100, 1.0), 0));
    assert!((note - A4).abs() < 0.01, "{note}");
    // It moves the first alone: an octave up beside a second at the note.
    let both = side(
        &held(
            &[
                ("osc1_semi", 12.0),
                ("osc2_level", 1.0),
                ("osc2_shape", 0.0),
            ],
            69,
            100,
            1.0,
        ),
        0,
    );
    let (up, at, between) = (tone(&both, 880.0), tone(&both, 440.0), tone(&both, 660.0));
    assert!((up / at - 1.0).abs() < 0.05, "{up} at 880, {at} at 440");
    assert!(between < 0.01 * up, "{between} at 660");
}

#[test]
fn the_sub_sounds_an_octave_or_two_under_the_note() {
    // The oscillators silent, the sub alone, under an A3 (220 Hz).
    let alone = [("osc1_level", 0.0), ("sub_level", 1.0)];
    let one = frequency(&side(&held(&alone, 57, 100, 1.0), 0));
    assert!((one - 110.0).abs() < 0.01, "one down: {one}");
    let mut two_down = alone.to_vec();
    two_down.push(("sub_octave", 1.0));
    let two = frequency(&side(&held(&two_down, 57, 100, 1.0), 0));
    assert!((two - 55.0).abs() < 0.01, "two down: {two}");
    // It follows the note, not the first oscillator's own pitch.
    let mut moved = alone.to_vec();
    moved.push(("osc1_semi", 7.0));
    let still = frequency(&side(&held(&moved, 57, 100, 1.0), 0));
    assert!(
        (still - 110.0).abs() < 0.01,
        "with OSC 1 a fifth up: {still}"
    );
    // The square: odd harmonics, a third of the fundamental at the third.
    let mut square = alone.to_vec();
    square.push(("sub_shape", 1.0));
    let sound = side(&held(&square, 57, 100, 1.0), 0);
    let (first, third, second) = (
        tone(&sound, 110.0),
        tone(&sound, 330.0),
        tone(&sound, 220.0),
    );
    assert!(
        (third / first - 1.0 / 3.0).abs() < 0.03,
        "{third} / {first}"
    );
    assert!(second < 0.01 * first, "no even harmonic: {second}");
    // A sine sub at full is as loud as a sine oscillator at full.
    let sine = rms(&side(&held(&[], 57, 100, 1.0), 0));
    let sub = rms(&side(&held(&alone, 57, 100, 1.0), 0));
    assert!((sub / sine - 1.0).abs() < 0.02, "{sub} against {sine}");
}

#[test]
fn unison_stacks_any_wave_detuned_apart() {
    // Three sines 50 cents apart: a line at each, as strong as each other,
    // nothing between them.
    let stack = [
        ("wave_unison", 3.0),
        ("wave_detune", 50.0),
        ("wave_width", 0.0),
    ];
    let sound = side(&held(&stack, 69, 100, 2.0), 0);
    let lines = [-50.0, 0.0, 50.0].map(|offset| tone(&sound, cents(A4, offset)));
    // Each copy a third of one sine's power.
    let want = tone(&side(&held(&[], 69, 100, 2.0), 0), A4) / 3.0_f64.sqrt();
    for (line, offset) in lines.iter().zip([-50, 0, 50]) {
        assert!(
            (line / want - 1.0).abs() < 0.05,
            "{line} at {offset} cents, not {want}"
        );
    }
    let between = tone(&sound, cents(A4, 25.0));
    assert!(between < 0.02 * want, "{between} between the copies");
    // The second oscillator stacks the same way.
    let second = [
        ("osc1_level", 0.0),
        ("osc2_level", 1.0),
        ("osc2_shape", 0.0),
        ("osc2_unison", 3.0),
        ("osc2_unison_detune", 50.0),
        ("osc2_unison_width", 0.0),
    ];
    let sound = side(&held(&second, 69, 100, 2.0), 0);
    for offset in [-50.0, 0.0, 50.0] {
        let line = tone(&sound, cents(A4, offset));
        assert!(
            (line / want - 1.0).abs() < 0.05,
            "OSC 2: {line} at {offset}"
        );
    }
    // A supersaw from a saw is about as loud as the saw.
    let saw = rms(&side(&held(&[("osc1_shape", 2.0)], 57, 100, 1.0), 0));
    let supersaw = rms(&side(
        &held(
            &[
                ("osc1_shape", 2.0),
                ("wave_unison", 7.0),
                ("wave_detune", 30.0),
                ("wave_width", 0.0),
            ],
            57,
            100,
            1.0,
        ),
        0,
    ));
    let db = 20.0 * (supersaw / saw).log10();
    assert!(db.abs() < 2.0, "the supersaw is {db:.1} dB off the saw");
}

#[test]
fn unison_spreads_its_copies_across_the_field() {
    // Two copies, all the way apart: the flat one left, the sharp one right.
    let stack = [
        ("wave_unison", 2.0),
        ("wave_detune", 50.0),
        ("wave_width", 1.0),
    ];
    let sound = held(&stack, 69, 100, 2.0);
    let (left, right) = (side(&sound, 0), side(&sound, 1));
    let (flat, sharp) = (cents(A4, -50.0), cents(A4, 50.0));
    assert!(tone(&left, flat) > 30.0 * tone(&left, sharp), "left");
    assert!(tone(&right, sharp) > 30.0 * tone(&right, flat), "right");
    // No width: the two sides the same.
    let narrow = held(
        &[
            ("wave_unison", 2.0),
            ("wave_detune", 50.0),
            ("wave_width", 0.0),
        ],
        69,
        100,
        0.5,
    );
    assert!(narrow.iter().all(|frame| frame[0] == frame[1]), "mono");
    // The second oscillator's too.
    let second = held(
        &[
            ("osc1_level", 0.0),
            ("osc2_level", 1.0),
            ("osc2_shape", 0.0),
            ("osc2_unison", 2.0),
            ("osc2_unison_detune", 50.0),
            ("osc2_unison_width", 1.0),
        ],
        69,
        100,
        2.0,
    );
    let (left, right) = (side(&second, 0), side(&second, 1));
    assert!(tone(&left, flat) > 30.0 * tone(&left, sharp), "OSC 2 left");
    assert!(
        tone(&right, sharp) > 30.0 * tone(&right, flat),
        "OSC 2 right"
    );
}

/// The chip table on the first oscillator, at a position, snapped or not.
fn chip(position: f32, snap: bool) -> Vec<[f32; 2]> {
    let chip = wavetable::bank()
        .tables()
        .iter()
        .position(|table| table.name() == "chip")
        .unwrap();
    held(
        &[
            ("osc1_shape", 4.0),
            ("wave_table", chip as f32),
            ("wave_position", position),
            ("wave_snap", if snap { 1.0 } else { 0.0 }),
        ],
        57,
        100,
        0.5,
    )
}

/// How much of a cycle a wave spends over the middle of its swing.
fn duty(sound: &[[f32; 2]]) -> f64 {
    let signal = side(sound, 0);
    let period = (f64::from(RATE) / 220.0).round() as usize * 10;
    let cycles = &signal[..period];
    let most = cycles.iter().copied().fold(f64::MIN, f64::max);
    let least = cycles.iter().copied().fold(f64::MAX, f64::min);
    let middle = 0.5 * (most + least);
    cycles.iter().filter(|sample| **sample > middle).count() as f64 / cycles.len() as f64
}

#[test]
fn a_snapped_position_reads_its_frames_and_jumps_between_them() {
    // Anywhere near the fourth of the chip's five frames (a pulse of a
    // quarter) the snapped position reads that frame: the same to the bit
    // as the position exactly on it, unsnapped.
    let at = chip(0.75, false);
    assert!(at == chip(0.75, true), "on the frame");
    assert!(at == chip(0.7, true), "0.7 snaps to the quarter");
    assert!(at == chip(0.8, true), "0.8 snaps to the quarter");
    // Unsnapped between two frames it is a blend of a square and the
    // quarter: neither.
    assert!(chip(0.7, false) != at, "a blend");
    // The duties: a half, a quarter, an eighth.
    for (position, want) in [(0.5, 0.5), (0.7, 0.25), (0.95, 0.125)] {
        let found = duty(&chip(position, true));
        assert!(
            (found - want).abs() < 0.03,
            "{position}: {found}, not {want}"
        );
    }
    // What the engine reports is the frame's position.
    let reported = position_of(
        &[
            ("osc1_shape", 4.0),
            ("wave_table", 10.0),
            ("wave_position", 0.7),
            ("wave_snap", 1.0),
        ],
        57,
    );
    assert_eq!(reported, 0.75);
    // Moved by its envelope (from the thinnest pulse back to the square, as
    // the game's Chip lead, duty flip), a snapped position is only ever at a
    // frame, block after block; unsnapped it passes between them.
    let swept = |snap: f32| {
        let controls = plain_keys(&[
            ("osc1_shape", 4.0),
            ("wave_table", 10.0),
            ("wave_position", 0.5),
            ("wave_env", 0.5),
            ("wave_decay", 0.4),
            ("wave_snap", snap),
        ]);
        controls.note_on(keys(), 69, 100);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut seen = Vec::new();
        for _ in 0..400 {
            render_with(&mut engine, 64);
            seen.push(controls.snapshot().wave_voices[keys()][0]);
        }
        seen
    };
    let frames = [0.5, 0.75, 1.0];
    let snapped = swept(1.0);
    assert!(snapped.iter().all(|at| frames.contains(at)), "{snapped:?}");
    for frame in frames {
        assert!(snapped.contains(&frame), "it reaches {frame}");
    }
    assert!(
        swept(0.0).iter().any(|at| !frames.contains(at)),
        "unsnapped, blends"
    );
}

/// Where the keys' voices read the wavetable, as the engine reports it, for
/// a note.
fn position_of(settings: &[(&str, f32)], pitch: u8) -> f32 {
    let controls = plain_keys(settings);
    controls.note_on(keys(), pitch, 100);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_with(&mut engine, 4_800);
    controls.snapshot().wave_voices[keys()]
        .iter()
        .copied()
        .fold(-1.0_f32, f32::max)
}

#[test]
fn the_position_follows_the_key() {
    let following = [
        ("osc1_shape", 4.0),
        ("wave_position", 0.5),
        ("wave_key", -0.5),
    ];
    // As the matrix's key: nothing at middle C, all of it four octaves up.
    assert_eq!(position_of(&following, 60), 0.5);
    assert!(
        (position_of(&following, 84) - 0.25).abs() < 1.0e-6,
        "two octaves up"
    );
    assert!(
        (position_of(&following, 36) - 0.75).abs() < 1.0e-6,
        "two octaves down"
    );
    // Kept between the first frame and the last.
    assert_eq!(position_of(&following, 127), 0.0);
    // At no key tracking, the same everywhere.
    let still = [("osc1_shape", 4.0), ("wave_position", 0.5)];
    assert_eq!(position_of(&still, 84), 0.5);
    // A bright table read further back up the keyboard is darker there
    // than it would be.
    let bright = |key: f32| {
        let sound = side(
            &held(
                &[
                    ("osc1_shape", 4.0),
                    ("wave_table", 1.0),
                    ("wave_position", 0.8),
                    ("wave_key", key),
                ],
                84,
                100,
                0.5,
            ),
            0,
        );
        let slope: Vec<f64> = sound.windows(2).map(|pair| pair[1] - pair[0]).collect();
        rms(&slope) / rms(&sound)
    };
    assert!(
        bright(-1.0) < 0.8 * bright(0.0),
        "{} against {}",
        bright(-1.0),
        bright(0.0)
    );
}

#[test]
fn the_new_targets_move_what_they_say() {
    // The velocity at 127 to OSC 1's pitch, half of 24 semitones: an octave.
    let route = |target: f32, amount: f32| {
        vec![
            ("mod1_source", 5.0),
            ("mod1_target", target),
            ("mod1_amount", amount),
        ]
    };
    let up = frequency(&side(&held(&route(8.0, 0.5), 69, 127, 1.0), 0));
    assert!((up - 880.0).abs() < 0.02, "{up}");
    // The velocity to the sub's level: all of it at 127, as the knob at 1.
    let mut routed = route(9.0, 1.0);
    routed.push(("osc1_level", 0.0));
    let by_route = held(&routed, 57, 127, 0.5);
    let by_knob = held(&[("osc1_level", 0.0), ("sub_level", 1.0)], 57, 127, 0.5);
    let off = by_route
        .iter()
        .zip(&by_knob)
        .map(|(one, other)| (one[0] - other[0]).abs())
        .fold(0.0_f32, f32::max);
    assert!(off < 1.0e-6, "the sub by a route is {off} off the knob's");
    // The velocity to the unisons' detune: 25 cents more, as the knob there.
    let mut routed = route(10.0, 0.5);
    routed.extend([
        ("wave_unison", 3.0),
        ("wave_detune", 25.0),
        ("wave_width", 0.0),
    ]);
    let by_route = held(&routed, 69, 127, 0.5);
    let by_knob = held(
        &[
            ("wave_unison", 3.0),
            ("wave_detune", 50.0),
            ("wave_width", 0.0),
        ],
        69,
        127,
        0.5,
    );
    let off = by_route
        .iter()
        .zip(&by_knob)
        .map(|(one, other)| (one[0] - other[0]).abs())
        .fold(0.0_f32, f32::max);
    assert!(
        off < 1.0e-6,
        "the detune by a route is {off} off the knob's"
    );
    // The engine reports what they add.
    let controls = plain_keys(&route(8.0, 0.5));
    controls.note_on(keys(), 69, 127);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_with(&mut engine, 4_800);
    let at = MOTION_VALUES
        .iter()
        .position(|name| *name == "osc1_pitch")
        .unwrap();
    assert!((controls.snapshot().motion[keys()][at] - 12.0).abs() < 1.0e-4);
}

/// A phrase with every oscillator of package C on: a chip lead snapped and
/// following the key on the first oscillator, a stack of saws on the
/// second, a sub, a table of its own for nothing (the second is a saw), the
/// first's pitch, and routes to the three new targets.
fn rich_phrase() -> Arc<Controls> {
    let controls = plain_keys(&[
        ("osc1_shape", 4.0),
        ("wave_table", 10.0),
        ("wave_position", 0.6),
        ("wave_snap", 1.0),
        ("wave_key", -0.4),
        ("wave_unison", 3.0),
        ("wave_width", 0.7),
        ("osc1_semi", 12.0),
        ("osc1_detune", 7.0),
        ("osc2_shape", 2.0),
        ("osc2_level", 0.6),
        ("osc2_unison", 5.0),
        ("osc2_unison_detune", 35.0),
        ("osc2_unison_width", 1.0),
        ("osc2_table", 3.0),
        ("fm", 0.4),
        ("sub_level", 0.5),
        ("sub_shape", 1.0),
        ("sub_octave", 1.0),
        ("cutoff", 2_500.0),
        ("drive", 0.3),
        ("lfo2_shape", 0.0),
        ("lfo2_rate", 3.0),
        ("mod1_source", 2.0),
        ("mod1_target", 10.0),
        ("mod1_amount", 0.4),
        ("mod2_source", 3.0),
        ("mod2_target", 9.0),
        ("mod2_amount", 0.5),
        ("mod3_source", 7.0),
        ("mod3_target", 8.0),
        ("mod3_amount", 0.02),
        ("mod4_source", 1.0),
        ("mod4_target", 6.0),
        ("mod4_amount", 0.3),
        ("lfo_rate", 2.0),
    ]);
    controls.set_global(GlobalParam::Tempo, 128.0);
    controls.set_global(GlobalParam::Length, 32.0);
    let keys = keys();
    controls.set_step_notes(keys, 0, &[Note::new(45, 110, 6), Note::new(57, 80, 6)]);
    controls.set_step_notes(keys, 6, &[Note::new(64, 127, 3)]);
    controls.set_step_notes(keys, 10, &[Note::new(76, 60, 2)]);
    controls.set_step_notes(keys, 16, &[Note::new(33, 120, 12)]);
    controls.set_playing(true);
    controls
}

#[test]
fn the_oscillators_do_not_depend_on_how_the_output_is_chopped() {
    let render_in = |sizes: &[usize]| {
        let controls = rich_phrase();
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut out = vec![[0.0; 2]; 96_000];
        let mut at = 0;
        let mut turn = 0;
        while at < out.len() {
            let size = sizes[turn % sizes.len()].min(out.len() - at);
            engine.render(&mut out[at..at + size]);
            at += size;
            turn += 1;
        }
        out
    };
    let whole = render_in(&[512]);
    let chopped = render_in(&[1, 37, 500, 129, 3, 1024]);
    assert!(whole == chopped, "it depends on the blocks");
    assert!(rms(&side(&whole, 0)) > 0.001, "it is heard");
    assert!(whole.iter().any(|frame| frame[0] != frame[1]), "it is wide");
}

#[test]
fn a_rich_voice_fades_to_exact_silence() {
    let controls = rich_phrase();
    controls.set_playing(false);
    controls.play_note(keys(), 45, 120, 2);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let out = render_with(&mut engine, 72_000);
    assert!(rms(&side(&out[..12_000], 0)) > 0.001, "it sounds");
    assert!(
        out[60_000..].iter().flatten().all(|sample| *sample == 0.0),
        "it ends in exact silence"
    );
}

#[test]
fn turning_the_sub_up_under_a_held_note_does_not_click() {
    // A saw held, and the sub turned up a hair from nothing halfway: the
    // saw goes on as it was (the first oscillator's phase and the filter
    // carry on into the rich way), as if nothing had been turned.
    let held_on = |turned: bool| {
        let controls = plain_keys(&[("osc1_shape", 2.0), ("cutoff", 3_000.0)]);
        controls.note_on(keys(), 45, 100);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        render_with(&mut engine, 24_000);
        if turned {
            set(&controls, "sub_level", 0.0001);
        }
        render_with(&mut engine, 4_800)
    };
    let (still, turned) = (held_on(false), held_on(true));
    let off = still
        .iter()
        .zip(&turned)
        .map(|(one, other)| (one[0] - other[0]).abs())
        .fold(0.0_f32, f32::max);
    assert!(off < 1.0e-3, "{off} off the saw as it was");
    assert!(still != turned, "the sub is there");
}

/// What a voice costs with the oscillators of package C. Not a test: run it
/// on a quiet machine with `cargo test --release -p groovebox-core --test
/// oscillators -- --ignored --nocapture`. As `cost_per_voice` in
/// `tests/wavetable.rs`: twelve voices of a saw held on the keys through
/// 2 kHz, the engine timed with and without them, the quickest of seven
/// rounds.
#[test]
#[ignore]
fn cost_per_voice() {
    let sounds: &[(&str, &[(&str, f32)])] = &[
        ("plain saw, nothing new", &[]),
        ("OSC 1 a fifth up", &[("osc1_semi", 7.0)]),
        ("a sine sub", &[("sub_level", 0.6)]),
        ("a square sub", &[("sub_level", 0.6), ("sub_shape", 1.0)]),
        ("unison 3 on the saw", &[("wave_unison", 3.0)]),
        ("unison 7 on the saw", &[("wave_unison", 7.0)]),
        (
            "unison 7 on both saws",
            &[
                ("wave_unison", 7.0),
                ("osc2_shape", 2.0),
                ("osc2_level", 0.5),
                ("osc2_unison", 7.0),
            ],
        ),
        (
            "unison 7 and a sub",
            &[("wave_unison", 7.0), ("sub_level", 0.6)],
        ),
        ("wavetable, as N3", &[("osc1_shape", 4.0)]),
        (
            "wavetable, snapped",
            &[("osc1_shape", 4.0), ("wave_snap", 1.0)],
        ),
        (
            "wavetable, unison 7, OSC 2 a table of its own, unison 3",
            &[
                ("osc1_shape", 4.0),
                ("wave_unison", 7.0),
                ("osc2_shape", 4.0),
                ("osc2_level", 0.5),
                ("osc2_table", 3.0),
                ("osc2_unison", 3.0),
            ],
        ),
    ];
    let seconds = 4.0;
    let frames = (seconds * RATE) as usize;
    let time = |settings: &[(&str, f32)], voices: bool| {
        let controls = plain_keys(&[("osc1_shape", 2.0), ("cutoff", 2_000.0)]);
        controls.set_track_param(keys(), SynthParam::WavePosition.index(), 0.4);
        for (name, value) in settings {
            set(&controls, name, *value);
        }
        if voices {
            for pitch in 0..12 {
                controls.note_on(keys(), 40 + pitch * 3, 100);
            }
        }
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut out = vec![[0.0; 2]; 512];
        let started = Instant::now();
        for _ in 0..frames / 512 {
            engine.render(&mut out);
        }
        started.elapsed().as_secs_f64()
    };
    let _ = wavetable::bank();
    for (name, settings) in sounds {
        let (mut with, mut without) = (f64::MAX, f64::MAX);
        for _ in 0..7 {
            with = with.min(time(settings, true));
            without = without.min(time(settings, false));
        }
        let per_voice = (with - without) / 12.0 / f64::from(seconds) * 100.0;
        let nanos = (with - without) / 12.0 / frames as f64 * 1.0e9;
        println!("{name}: {nanos:.1} ns a sample, {per_voice:.3} % of a core per voice");
    }
}
