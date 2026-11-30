//! Modulation that moves (iteration 16, package B): LFO 1 started with each
//! note at its phase, locked to 8, 16 and 32 bars, coming in after a delay
//! and a fade; the second LFO and envelope and the matrix's routes; the
//! envelopes' delay and hold; the filter envelope's reach by velocity and
//! the 303's accent. Measured from what the engine plays and what it
//! reports of its newest voice.

use std::sync::Arc;
use std::time::Instant;

use groovebox_core::params::{MOTION_VALUES, mix};
use groovebox_core::{
    Controls, Engine, GlobalParam, Note, SynthParam, TRACK_TABLE, TRACKS, track_param_index,
};

const RATE: f32 = 48_000.0;

fn keys() -> usize {
    TRACK_TABLE
        .iter()
        .position(|track| track.id == "keys")
        .unwrap()
}

/// The keys alone, dry and in the middle, one plain oscillator (a saw
/// unless `settings` says otherwise), a flat envelope and velocity doing
/// nothing, with `settings` on top.
fn plain_keys(settings: &[(&str, f32)]) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    let keys = keys();
    for track in 0..TRACKS {
        if track != keys {
            controls.set_track_param(track, mix::LEVEL, 0.0);
        }
    }
    let plain = [
        ("osc1_shape", 2.0),
        ("osc2_level", 0.0),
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

fn left(frames: &[[f32; 2]]) -> Vec<f64> {
    frames.iter().map(|frame| f64::from(frame[0])).collect()
}

fn rms(signal: &[f64]) -> f64 {
    (signal.iter().map(|sample| sample * sample).sum::<f64>() / signal.len().max(1) as f64).sqrt()
}

/// RMS in windows of `window` samples.
fn loudness(signal: &[f64], window: usize) -> Vec<f64> {
    signal.chunks(window).map(rms).collect()
}

/// How bright a stretch is: the RMS of its sample-to-sample differences (a
/// rising slope of 6 dB an octave) over its own RMS.
fn brightness(signal: &[f64]) -> f64 {
    let slope: Vec<f64> = signal.windows(2).map(|pair| pair[1] - pair[0]).collect();
    rms(&slope) / rms(signal).max(1.0e-12)
}

/// What the engine reports of the keys' newest voice, by name.
fn motion(controls: &Controls, name: &str) -> f32 {
    let index = MOTION_VALUES
        .iter()
        .position(|value| *value == name)
        .unwrap();
    controls.snapshot().motion[keys()][index]
}

/// A sine on the keys whose level LFO 1 moves all the way (TO LEVEL 1), so
/// that its loudness is where the LFO is.
fn trembling(settings: &[(&str, f32)]) -> Arc<Controls> {
    let mut all = vec![
        ("osc1_shape", 0.0),
        ("lfo_shape", 0.0),
        ("lfo_rate", 4.0),
        ("lfo_amp", 1.0),
    ];
    all.extend_from_slice(settings);
    plain_keys(&all)
}

/// A note played `at` samples into a render and held for `held`: its
/// loudness in windows of 5 ms from its start.
fn note_loudness(controls: &Arc<Controls>, at: usize, held: usize) -> Vec<f64> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    render_with(&mut engine, at);
    controls.note_on(keys(), 69, 100);
    let sound = left(&render_with(&mut engine, held));
    controls.note_off(keys(), 69);
    loudness(&sound, 240)
}

/// Two notes one after the other in one engine, the second started an odd
/// number of samples after the first has died away: each one's loudness in
/// windows of 5 ms from its start.
fn two_notes(controls: &Arc<Controls>) -> (Vec<f64>, Vec<f64>) {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    render_with(&mut engine, 4_800);
    controls.note_on(keys(), 69, 100);
    let first = left(&render_with(&mut engine, 24_000));
    controls.note_off(keys(), 69);
    render_with(&mut engine, 5_427);
    controls.note_on(keys(), 69, 100);
    let second = left(&render_with(&mut engine, 24_000));
    (loudness(&first, 240), loudness(&second, 240))
}

fn most_apart(one: &[f64], other: &[f64]) -> f64 {
    one.iter()
        .zip(other)
        .map(|(a, b)| (a - b).abs())
        .fold(0.0, f64::max)
}

#[test]
fn lfo_1_on_each_note_starts_every_note_the_same_way() {
    // Two notes 0.613 s apart (not a whole number of the LFO's cycles):
    // each note's tremolo starts as the other's.
    let (first, second) = two_notes(&trembling(&[("lfo_trigger", 1.0)]));
    let most = most_apart(&first, &second);
    assert!(most < 0.01, "each note the same: {most}");
    // Free, the two start at different places in the LFO's cycle.
    let (first, second) = two_notes(&trembling(&[]));
    let most = most_apart(&first, &second);
    assert!(most > 0.1, "free, they differ: {most}");
}

#[test]
fn lfo_1_starts_each_note_at_its_phase() {
    // A sine at 4 Hz on the level: the tremolo is quietest where the LFO is
    // at -1, a quarter cycle on from its phase of 90 degrees, three quarters
    // from 0: at 1/16 s and 3/16 s into the note.
    for (degrees, quietest) in [(90.0, 0.125), (0.0, 0.1875), (180.0, 0.0625)] {
        let controls = trembling(&[("lfo_trigger", 1.0), ("lfo_phase", degrees)]);
        let windows = note_loudness(&controls, 1_000, 12_000);
        // 5 ms windows over the first cycle (a quarter second).
        let (at, _) =
            windows[..50]
                .iter()
                .enumerate()
                .fold((0, f64::MAX), |best, (index, level)| {
                    if *level < best.1 {
                        (index, *level)
                    } else {
                        best
                    }
                });
        let seconds = (at as f64 + 0.5) * 0.005;
        assert!(
            (seconds - quietest).abs() < 0.008,
            "{degrees} degrees: quietest at {seconds} s, not {quietest}"
        );
    }
    // And the engine reports it there as the note starts: at 270 degrees and
    // as far on as 56 samples at 4 Hz take it (the slow clock's last tick in
    // the block of 64).
    let controls = trembling(&[("lfo_trigger", 1.0), ("lfo_phase", 270.0)]);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(keys(), 69, 100);
    render_with(&mut engine, 64);
    let phase = motion(&controls, "lfo1_phase");
    let wanted = 0.75 + 56.0 * 4.0 / RATE;
    assert!(
        (phase - wanted).abs() < 1.0e-5,
        "reported at its phase: {phase}, not {wanted}"
    );
}

#[test]
fn an_lfo_locked_to_sixteen_bars_takes_sixteen_bars_at_any_tempo() {
    // Where the track's LFO is, as the engine reports it block by block: it
    // goes round once every 64 beats.
    for tempo in [120.0_f32, 150.0] {
        // `lfo_sync` 13 is "16 bars".
        let controls = plain_keys(&[("lfo_sync", 13.0), ("lfo_filter", 3.0)]);
        controls.set_global(GlobalParam::Tempo, tempo);
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let seconds = 64.0 * 60.0 / f64::from(tempo);
        let blocks = ((seconds * 1.5) * f64::from(RATE) / 512.0) as usize;
        let mut out = vec![[0.0; 2]; 512];
        let mut wraps = Vec::new();
        let mut was = 0.0;
        for block in 0..blocks {
            engine.render(&mut out);
            let phase = motion(&controls, "lfo1_phase");
            if phase < was - 0.5 {
                wraps.push(block as f64 * 512.0 / f64::from(RATE));
            }
            was = phase;
        }
        assert_eq!(
            wraps.len(),
            1,
            "{tempo} BPM: once round in a bar and a half of it"
        );
        assert!(
            (wraps[0] - seconds).abs() < 0.05,
            "{tempo} BPM: round after {} s, not {seconds}",
            wraps[0]
        );
    }
    // 8 and 32 bars are there too.
    let choices = SynthParam::LfoSync.spec().choices;
    assert!(choices.contains(&"8 bars") && choices.contains(&"32 bars"));
}

#[test]
fn a_sixteen_bar_lfo_opens_the_filter_over_the_bars() {
    // A saw held through a low pass that LFO 1 moves three octaves either
    // way over 16 bars at 120 (32 s): brightest a quarter of the way in, at
    // the sine's top, darkest three quarters in.
    let controls = plain_keys(&[("cutoff", 800.0), ("lfo_sync", 13.0), ("lfo_filter", 3.0)]);
    controls.set_global(GlobalParam::Tempo, 120.0);
    controls.set_playing(true);
    controls.note_on(keys(), 45, 100);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let sound = left(&render_with(&mut engine, 26 * 48_000));
    let at = |second: usize| brightness(&sound[second * 48_000..second * 48_000 + 9_600]);
    assert!(
        at(8) > at(1) * 1.5,
        "open at 8 s: {} against {}",
        at(8),
        at(1)
    );
    assert!(
        at(24) < at(16) * 0.7,
        "closed at 24 s: {} against {}",
        at(24),
        at(16)
    );
}

#[test]
fn a_vibrato_waits_and_fades_in() {
    // LFO 1 on each note, waiting 0.3 s and then coming in over 0.6 s: its
    // reach, as the engine reports it, along that straight line.
    let controls = plain_keys(&[
        ("osc1_shape", 0.0),
        ("lfo_trigger", 1.0),
        ("lfo_rate", 6.0),
        ("lfo_pitch", 1.0),
        ("lfo_delay", 0.3),
        ("lfo_fade", 0.6),
    ]);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(keys(), 69, 100);
    let mut reaches = Vec::new();
    let mut sound = Vec::new();
    for _ in 0..(48_000 * 13 / 10 / 512) {
        let block = render_with(&mut engine, 512);
        sound.extend(left(&block));
        reaches.push((sound.len() as f32 / RATE, motion(&controls, "lfo1_reach")));
    }
    for (seconds, reach) in &reaches {
        let wanted = ((seconds - 0.3) / 0.6).clamp(0.0, 1.0);
        assert!(
            (reach - wanted).abs() < 0.02,
            "at {seconds} s it reaches {reach}, not {wanted}"
        );
    }
    // And the pitch: steady through the delay, wavering once it is in.
    let wobble = |from: f64, to: f64| {
        let part = &sound[(from * 48_000.0) as usize..(to * 48_000.0) as usize];
        let crossings: Vec<f64> = part
            .windows(2)
            .enumerate()
            .filter(|(_, pair)| pair[0] < 0.0 && pair[1] >= 0.0)
            .map(|(index, pair)| index as f64 + pair[0] / (pair[0] - pair[1]))
            .collect();
        let periods: Vec<f64> = crossings.windows(2).map(|pair| pair[1] - pair[0]).collect();
        let mean = periods.iter().sum::<f64>() / periods.len() as f64;
        periods
            .iter()
            .map(|period| (period - mean).abs())
            .fold(0.0, f64::max)
            / mean
    };
    assert!(
        wobble(0.05, 0.28) < 0.001,
        "steady in the delay: {}",
        wobble(0.05, 0.28)
    );
    assert!(
        wobble(0.95, 1.25) > 0.03,
        "a semitone's vibrato after: {}",
        wobble(0.95, 1.25)
    );
}

/// A saw note held at full velocity through a low pass, its output.
fn filtered_note(settings: &[(&str, f32)], velocity: u8) -> Vec<f64> {
    let controls = plain_keys(settings);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(keys(), 45, velocity);
    left(&render_with(&mut engine, 24_000))
}

#[test]
fn a_route_moves_its_target_by_its_amount_and_its_sign() {
    // The velocity at its hardest (1) to the cutoff: +0.25 of 8 octaves is
    // two octaves up, exactly as the cutoff's knob two octaves up; -0.25
    // two down; +0.125 one.
    let route = |amount: f32, cutoff: f32| {
        filtered_note(
            &[
                ("cutoff", cutoff),
                ("mod1_source", 5.0),
                ("mod1_target", 2.0),
                ("mod1_amount", amount),
            ],
            127,
        )
    };
    let knob = |cutoff: f32| filtered_note(&[("cutoff", cutoff)], 127);
    assert!(route(0.25, 500.0) == knob(2_000.0), "+0.25: two octaves up");
    assert!(
        route(-0.25, 2_000.0) == knob(500.0),
        "-0.25: two octaves down"
    );
    assert!(
        route(0.125, 500.0) == knob(1_000.0),
        "+0.125: one octave up"
    );
    assert!(route(0.25, 500.0) != knob(500.0), "and it does move it");
    // A softer note, half way: half as far, by its brightness.
    let soft = filtered_note(
        &[
            ("cutoff", 500.0),
            ("mod1_source", 5.0),
            ("mod1_target", 2.0),
            ("mod1_amount", 0.25),
        ],
        64,
    );
    let one_up = brightness(&knob(1_000.0)[4_800..]);
    let measured = brightness(&soft[4_800..]);
    assert!(
        (measured / one_up - 1.0).abs() < 0.05,
        "velocity 64 about an octave up: {measured} against {one_up}"
    );
    // A route with no amount, or no source, does nothing at all.
    let none = filtered_note(
        &[
            ("cutoff", 500.0),
            ("mod1_source", 5.0),
            ("mod1_amount", 0.0),
        ],
        127,
    );
    assert!(none == knob(500.0), "no amount: as without it");
}

#[test]
fn every_source_moves_a_route() {
    // Each source routed to the cutoff moves it, as the engine reports it,
    // within a second of a note (the second envelope after its delay).
    for source in 1..=7 {
        let controls = plain_keys(&[
            ("mod1_source", source as f32),
            ("mod1_target", 2.0),
            ("mod1_amount", 0.5),
            ("lfo_rate", 3.0),
            ("lfo2_rate", 3.0),
            ("env2_delay", 0.2),
            ("env2_attack", 0.3),
            ("env2_sustain", 1.0),
            ("filter_env", 1.0),
            ("filter_sustain", 1.0),
        ]);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        controls.note_on(keys(), 84, 90);
        let mut seen = Vec::new();
        for _ in 0..90 {
            render_with(&mut engine, 512);
            seen.push(motion(&controls, "cutoff"));
        }
        let most = seen
            .iter()
            .copied()
            .fold(0.0_f32, |most, value| most.max(value.abs()));
        assert!(most > 0.3, "source {source} moves the cutoff: {most}");
        if source == 3 {
            // The second envelope: nothing through its delay.
            assert!(seen[..15].iter().all(|value| *value == 0.0), "env 2 waits");
        }
    }
}

#[test]
fn the_smooth_random_glides_and_the_stepped_one_jumps() {
    // LFO 2 at 2 Hz to the cutoff (4 octaves either way), its value as the
    // engine reports it block by block (10.7 ms, a 47th of its cycle): the
    // stepped random jumps, the smooth one moves on no faster than its
    // smoothstep's steepest (1.5 of the way between two values in a cycle,
    // at most 8 octaves apart): a quarter of an octave a block.
    let biggest_step = |shape: f32| {
        let controls = plain_keys(&[
            ("lfo2_shape", shape),
            ("lfo2_rate", 2.0),
            ("mod1_source", 2.0),
            ("mod1_target", 2.0),
            ("mod1_amount", 0.5),
        ]);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        controls.note_on(keys(), 57, 100);
        let mut was: Option<f32> = None;
        let mut biggest = 0.0_f32;
        for _ in 0..400 {
            render_with(&mut engine, 512);
            let now = motion(&controls, "cutoff");
            if let Some(before) = was {
                biggest = biggest.max((now - before).abs());
            }
            was = Some(now);
        }
        biggest
    };
    let stepped = biggest_step(4.0);
    let smooth = biggest_step(5.0);
    let steepest = 1.5 * 8.0 * 2.0 * 512.0 / RATE;
    assert!(stepped > 1.5, "the stepped one jumps: {stepped} octaves");
    assert!(
        smooth <= steepest,
        "the smooth one glides: {smooth} octaves at most a block, not over {steepest}"
    );
}

#[test]
fn an_envelope_waits_through_its_delay_and_holds_at_its_top() {
    // The amp's envelope waiting 0.1 s, rising in 1 ms, holding 0.2 s, then
    // falling in 0.3 s to nothing.
    let controls = plain_keys(&[
        ("osc1_shape", 0.0),
        ("amp_delay", 0.1),
        ("attack", 0.001),
        ("amp_hold", 0.2),
        ("decay", 0.3),
        ("sustain", 0.0),
    ]);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(keys(), 69, 127);
    let sound = left(&render_with(&mut engine, 30_000));
    assert!(
        sound[..4_790].iter().all(|sample| *sample == 0.0),
        "silent through the delay"
    );
    let windows = loudness(&sound, 480);
    // Held at the top from about 0.11 s to 0.3 s: as loud all along.
    let held = &windows[12..30];
    let (low, high) = held.iter().fold((f64::MAX, 0.0_f64), |(low, high), level| {
        (low.min(*level), high.max(*level))
    });
    assert!(high / low < 1.03, "held: {low} to {high}");
    // Then falling: 60 dB in 0.3 s, so 20 dB a tenth of a second.
    let fell = windows[41] / windows[31];
    assert!(
        (0.05..0.2).contains(&fell),
        "falling after the hold: {fell}"
    );
}

#[test]
fn the_filter_envelope_reaches_by_velocity() {
    // At VEL TO ENV 1 a soft note's envelope hardly opens the filter; at 0
    // as far as a hard one's.
    let settings = [
        ("cutoff", 200.0),
        ("filter_env", 4.0),
        ("filter_sustain", 1.0),
        ("filter_vel", 1.0),
    ];
    let soft = brightness(&filtered_note(&settings, 20)[4_800..]);
    let hard = brightness(&filtered_note(&settings, 127)[4_800..]);
    let without = brightness(&filtered_note(&settings[..3], 20)[4_800..]);
    assert!(
        hard > soft * 2.0,
        "a hard note opens it further: {hard} against {soft}"
    );
    assert!(
        (without / hard - 1.0).abs() < 0.05,
        "without, as far: {without} against {hard}"
    );
}

#[test]
fn an_accent_hits_the_filter_harder_and_shorter() {
    // The same note, just under the accent's line and over it (velocity
    // doing nothing else): accented, brighter as it starts and darker
    // sooner, its envelope reaching further and falling four times as fast.
    let settings = [
        ("cutoff", 300.0),
        ("resonance", 0.5),
        ("filter_env", 2.0),
        ("filter_decay", 1.0),
        ("filter_sustain", 0.0),
        ("accent", 1.0),
        ("accent_from", 100.0),
    ];
    let plain = filtered_note(&settings, 99);
    let accented = filtered_note(&settings, 100);
    let start = |sound: &[f64]| brightness(&sound[48..480]);
    let later = |sound: &[f64]| brightness(&sound[3_840..5_760]);
    assert!(
        start(&accented) > start(&plain) * 1.3,
        "harder: {} against {}",
        start(&accented),
        start(&plain)
    );
    assert!(
        later(&accented) < later(&plain) * 0.8,
        "shorter: {} against {}",
        later(&accented),
        later(&plain)
    );
    // With no accent the two notes are the same.
    let mut none = settings.to_vec();
    none[5].1 = 0.0;
    assert!(
        filtered_note(&none, 99) == filtered_note(&none, 100),
        "no accent: velocity changes nothing here"
    );
}

/// A phrase with everything of this package on: LFO 1 on each note with a
/// phase, a delay and a fade on its pitch, filter and level; LFO 2 and the
/// second envelope in the matrix, every slot taken; delays and holds; the
/// accent and the filter envelope's reach by velocity; a wavetable moved.
fn moving_phrase() -> Arc<Controls> {
    let controls = plain_keys(&[
        ("osc1_shape", 4.0),
        ("wave_unison", 3.0),
        ("cutoff", 900.0),
        ("resonance", 0.4),
        ("filter_env", 2.0),
        ("filter_vel", 0.6),
        ("accent", 0.8),
        ("accent_from", 100.0),
        ("lfo_trigger", 1.0),
        ("lfo_phase", 45.0),
        ("lfo_delay", 0.05),
        ("lfo_fade", 0.2),
        ("lfo_pitch", 0.3),
        ("lfo_filter", 1.0),
        ("lfo_amp", 0.5),
        ("lfo2_shape", 5.0),
        ("lfo2_sync", 3.0),
        ("env2_delay", 0.02),
        ("env2_hold", 0.05),
        ("amp_delay", 0.01),
        ("amp_hold", 0.03),
        ("filter_hold", 0.02),
        ("wave_delay", 0.01),
        ("mod1_source", 2.0),
        ("mod1_target", 6.0),
        ("mod1_amount", 0.4),
        ("mod2_source", 3.0),
        ("mod2_target", 4.0),
        ("mod2_amount", -0.5),
        ("mod3_source", 7.0),
        ("mod3_target", 0.0),
        ("mod3_amount", 0.02),
        ("mod4_source", 6.0),
        ("mod4_target", 5.0),
        ("mod4_amount", 0.6),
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
fn modulation_does_not_depend_on_how_the_output_is_chopped() {
    let render_in = |sizes: &[usize]| {
        let controls = moving_phrase();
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
    assert!(rms(&left(&whole)) > 0.001, "it is heard");
}

#[test]
fn a_moved_voice_fades_to_exact_silence() {
    let controls = moving_phrase();
    controls.set_playing(false);
    controls.play_note(keys(), 45, 120, 2);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let out = render_with(&mut engine, 72_000);
    assert!(rms(&left(&out[..12_000])) > 0.001, "it sounds");
    assert!(
        out[60_000..].iter().flatten().all(|sample| *sample == 0.0),
        "it ends in exact silence"
    );
}

/// What a voice costs with LFOs on each note and the matrix full. Not a
/// test: run it on a quiet machine with `cargo test --release -p
/// groovebox-core --test modulation -- --ignored --nocapture`. As
/// `cost_per_voice` in `tests/filters.rs`: twelve voices held on the keys,
/// the engine timed with and without them, the quickest of seven rounds.
#[test]
#[ignore]
fn cost_per_voice() {
    let full: &[(&str, f32)] = &[
        ("mod1_source", 2.0),
        ("mod1_target", 2.0),
        ("mod1_amount", 0.3),
        ("mod2_source", 3.0),
        ("mod2_target", 4.0),
        ("mod2_amount", -0.3),
        ("mod3_source", 5.0),
        ("mod3_target", 0.0),
        ("mod3_amount", 0.01),
        ("mod4_source", 7.0),
        ("mod4_target", 5.0),
        ("mod4_amount", 0.4),
        ("lfo2_trigger", 1.0),
        ("env2_hold", 0.1),
    ];
    let synced: &[(&str, f32)] = &[
        ("lfo_trigger", 1.0),
        ("lfo_pitch", 0.2),
        ("lfo_filter", 1.0),
    ];
    let trembling: &[(&str, f32)] = &[
        ("lfo_trigger", 1.0),
        ("lfo_pitch", 0.2),
        ("lfo_filter", 1.0),
        ("lfo_amp", 0.5),
    ];
    let mut everything: Vec<(&str, f32)> = full.to_vec();
    everything.extend_from_slice(trembling);
    everything.extend_from_slice(&[("lfo_fade", 1.0), ("accent", 0.5), ("filter_vel", 0.5)]);
    let sounds: &[(&str, &[(&str, f32)])] = &[
        ("nothing new (as always)", &[]),
        (
            "envelopes' delays and holds",
            &[("amp_delay", 0.001), ("amp_hold", 0.5)],
        ),
        ("LFO 1 on each note, to pitch and filter", synced),
        ("the same and to the level", trembling),
        ("the matrix full", full),
        ("all of it", &everything),
    ];
    let seconds = 4.0;
    let frames = (seconds * RATE) as usize;
    let time = |settings: &[(&str, f32)], voices: bool| {
        let controls = plain_keys(settings);
        set(&controls, "cutoff", 2_000.0);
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
