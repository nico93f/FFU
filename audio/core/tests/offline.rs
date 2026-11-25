//! Renders the engine offline and checks properties of the audio itself.

use std::f32::consts::TAU;
use std::sync::Arc;

use groovebox_core::{Controls, Engine, Param, STEPS, STEPS_PER_BEAT, Track};

/// Renders from a fresh engine and returns the left channel.
fn render(controls: &Arc<Controls>, sample_rate: f32, frames: usize) -> Vec<f32> {
    let mut engine = Engine::new(sample_rate, Arc::clone(controls));
    left(&render_more(&mut engine, frames))
}

fn render_more(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out
}

fn left(frames: &[[f32; 2]]) -> Vec<f32> {
    frames.iter().map(|frame| frame[0]).collect()
}

/// Hat on every beat and nothing else. The hat is the shortest sound, so
/// there is exact silence between hits to find their starts by.
fn hat_only(bpm: f32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in (0..STEPS).step_by(STEPS_PER_BEAT) {
        controls.set_step(Track::Hat, step, Some(0));
    }
    controls.set_tempo(bpm);
    controls.set_playing(true);
    controls
}

/// The same lead note on every step, with nothing to colour it but the
/// master filter.
fn lead_only(cutoff_hz: f32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..STEPS {
        controls.set_step(Track::Lead, step, Some(57));
    }
    controls.set_param(Param::Cutoff, cutoff_hz);
    controls.set_param(Param::Delay, 0.0);
    controls.set_playing(true);
    controls
}

/// Every track busy, at 120 BPM.
fn full_pattern() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..STEPS {
        if step % 4 == 0 {
            controls.set_step(Track::Kick, step, Some(0));
        }
        if step % 8 == 4 {
            controls.set_step(Track::Snare, step, Some(0));
        }
        if step % 2 == 1 {
            controls.set_step(Track::Hat, step, Some(0));
        }
        if step % 3 == 0 {
            controls.set_step(Track::Bass, step, Some(33 + (step % 5) as u8));
        }
        if step % 5 != 4 {
            controls.set_step(Track::Lead, step, Some(57 + (step * 7 % 12) as u8));
        }
    }
    controls.set_playing(true);
    controls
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

/// Share of the signal's energy above `above_hz`, from a plain DFT.
fn high_frequency_share(samples: &[f32], sample_rate: f32, above_hz: f32) -> f32 {
    let n = samples.len();
    // A Hann window, so a loud low note cut off at the window's edges does
    // not smear into the high bins and pass for treble.
    let samples: Vec<f32> = samples
        .iter()
        .enumerate()
        .map(|(index, sample)| sample * (0.5 - 0.5 * (TAU * index as f32 / n as f32).cos()))
        .collect();
    let mut low = 0.0;
    let mut high = 0.0;
    for bin in 1..n / 2 {
        let (mut re, mut im) = (0.0_f32, 0.0_f32);
        for (index, sample) in samples.iter().enumerate() {
            let angle = TAU * (bin * index % n) as f32 / n as f32;
            re += sample * angle.cos();
            im -= sample * angle.sin();
        }
        let energy = re * re + im * im;
        if bin as f32 * sample_rate / n as f32 >= above_hz {
            high += energy;
        } else {
            low += energy;
        }
    }
    high / (high + low)
}

fn rms(samples: &[f32]) -> f32 {
    (samples.iter().map(|sample| sample * sample).sum::<f32>() / samples.len() as f32).sqrt()
}

fn largest_difference(a: &[f32], b: &[f32]) -> f32 {
    assert_eq!(a.len(), b.len());
    a.iter()
        .zip(b)
        .map(|(a, b)| (a - b).abs())
        .fold(0.0, f32::max)
}

fn assert_hits_land_on_the_beat(sample_rate: f32, bpm: f32) {
    let samples_per_step = f64::from(sample_rate) * 60.0 / f64::from(bpm) / 4.0;
    let bars = 2;
    let frames = (samples_per_step * (STEPS * bars) as f64) as usize;

    let found = onsets(&render(&hat_only(bpm), sample_rate, frames));

    // A step starts on the first sample at or after its exact position.
    let expected: Vec<usize> = (0..STEPS * bars)
        .step_by(STEPS_PER_BEAT)
        .map(|step| (step as f64 * samples_per_step).ceil() as usize)
        .collect();
    assert_eq!(found, expected, "{bpm} BPM at {sample_rate} Hz");
}

#[test]
fn hits_land_on_the_exact_sample_when_a_step_is_a_whole_number_of_samples() {
    assert_hits_land_on_the_beat(48_000.0, 120.0);
}

#[test]
fn hits_land_on_the_exact_sample_when_a_step_is_a_fraction_of_a_sample() {
    // 6819.587... samples per step: the error must not pile up.
    assert_hits_land_on_the_beat(44_100.0, 97.0);
}

#[test]
fn closing_the_filter_removes_high_frequencies() {
    const RATE: f32 = 48_000.0;
    // Skip the first notes so the analysed window is steady playing.
    const SKIP: usize = 24_000;
    const WINDOW: usize = 2_048;
    let share = |cutoff_hz: f32| {
        let samples = render(&lead_only(cutoff_hz), RATE, SKIP + WINDOW);
        assert!(samples[SKIP..].iter().any(|sample| sample.abs() > 0.005));
        high_frequency_share(&samples[SKIP..], RATE, 2_000.0)
    };

    let open = share(18_000.0);
    let closed = share(300.0);

    assert!(
        open > 0.02,
        "an open filter should let highs through: {open}"
    );
    assert!(
        closed < open / 50.0,
        "closing the filter should cut highs: open {open}, closed {closed}"
    );
}

#[test]
fn output_does_not_depend_on_block_size() {
    const RATE: f32 = 44_100.0;
    const FRAMES: usize = 60_000;
    let pattern = || {
        let controls = full_pattern();
        controls.set_tempo(133.0);
        controls
    };

    let whole = render(&pattern(), RATE, FRAMES);

    let controls = pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut chopped = vec![[0.0; 2]; FRAMES];
    let mut rest = chopped.as_mut_slice();
    for size in [1, 7, 64, 441, 512, 1_000].into_iter().cycle() {
        if rest.is_empty() {
            break;
        }
        let (block, tail) = rest.split_at_mut(size.min(rest.len()));
        engine.render(block);
        rest = tail;
    }

    assert!(whole.iter().any(|sample| sample.abs() > 0.1));
    assert!(whole == left(&chopped), "block size changed the output");
}

#[test]
fn snapshot_follows_the_transport() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    assert_eq!(controls.snapshot().step, None);
    assert_eq!(controls.snapshot().notes, [None; Track::COUNT]);

    // 120 BPM at 48 kHz is 6000 samples per step: stop half way into step 5.
    let frames = 6_000 * 5 + 3_000;
    render_more(&mut engine, frames);

    let snapshot = controls.snapshot();
    assert_eq!(snapshot.step, Some(5));
    assert!((snapshot.beat_phase - 0.375).abs() < 1.0e-4);
    assert_eq!(snapshot.frames_rendered, frames as u64);
    assert_eq!(snapshot.block_frames, frames as u32);
    // The kick last hit on step 4 and is still ringing out.
    let kick = snapshot.levels[Track::Kick as usize];
    assert!(kick > 0.0 && kick < 0.5, "kick level {kick}");
    // The lead played on step 5: 57 + 5 * 7 % 12.
    assert_eq!(snapshot.notes[Track::Lead as usize], Some(68));
    assert_eq!(snapshot.notes[Track::Bass as usize], Some(36));

    controls.set_playing(false);
    render_more(&mut engine, frames);
    assert_eq!(controls.snapshot().step, None);
}

#[test]
fn stopped_engine_is_silent_and_restarts_from_step_zero() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    controls.set_playing(false);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let silence = render_more(&mut engine, 10_000);
    assert!(silence.iter().all(|frame| *frame == [0.0, 0.0]));

    controls.set_playing(true);
    let sound = render_more(&mut engine, 10_000);
    assert!(
        sound[0][0] != 0.0,
        "the first step should sound immediately"
    );
}

#[test]
fn a_trigger_plays_once_even_while_stopped() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    let mut engine = Engine::new(RATE, Arc::clone(&controls));

    controls.trigger(Track::Lead, 69);
    let first = left(&render_more(&mut engine, 4_800));
    assert!(
        rms(&first) > 0.01,
        "a triggered note should sound: {}",
        rms(&first)
    );
    assert_eq!(controls.snapshot().notes[Track::Lead as usize], Some(69));

    // Nothing retriggers it: the note and its echoes fade away.
    let later = left(&render_more(&mut engine, 96_000 * 4));
    let tail = rms(&later[later.len() - 4_800..]);
    assert!(tail < 1.0e-4, "it should have faded out: {tail}");
}

#[test]
fn the_kick_pushes_the_bass_down() {
    const RATE: f32 = 48_000.0;
    // A silent kick still ducks, which isolates the effect on the bass.
    let bass_under = |duck: f32| {
        let controls = Arc::new(Controls::new());
        controls.set_step(Track::Kick, 0, Some(0));
        controls.set_step(Track::Bass, 0, Some(33));
        controls.set_param(Param::KickLevel, 0.0);
        controls.set_param(Param::Duck, duck);
        controls.set_playing(true);
        rms(&render(&controls, RATE, 3_000))
    };

    let free = bass_under(0.0);
    let ducked = bass_under(1.0);

    assert!(free > 0.02, "the bass should be audible: {free}");
    assert!(
        ducked < free * 0.6,
        "ducking should lower the bass: {free} -> {ducked}"
    );
}

#[test]
fn holding_the_effect_loops_the_next_eighth_note_then_drops_back_in() {
    const RATE: f32 = 48_000.0;
    // 120 BPM: a step is 6000 samples, so the loop starts 12000 long.
    const LOOP: usize = 12_000;
    const BEFORE: usize = 48_000;
    const HELD: usize = LOOP * 3;
    const AFTER: usize = 24_000;
    // Stay clear of the faded edges of each pass and of the crossfades.
    const MARGIN: usize = 1_000;

    let untouched = render(&full_pattern(), RATE, BEFORE + HELD + AFTER);

    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let before = left(&render_more(&mut engine, BEFORE));
    controls.set_param(Param::Fx, 1.0);
    let held = left(&render_more(&mut engine, HELD));
    assert!(
        controls.snapshot().fx > 0.99,
        "the effect should be fully on"
    );
    controls.set_param(Param::Fx, 0.0);
    let after = left(&render_more(&mut engine, AFTER));
    assert!(
        controls.snapshot().fx < 0.01,
        "the effect should be fully off"
    );

    assert!(
        before == untouched[..BEFORE],
        "nothing changes before the hold"
    );
    // The first eighth note after the press plays through untouched...
    assert!(
        held[..LOOP] == untouched[BEFORE..BEFORE + LOOP],
        "the first pass is the song itself"
    );
    // ...and every pass after that replays it.
    let source = &untouched[BEFORE + MARGIN..BEFORE + LOOP - MARGIN];
    assert!(rms(source) > 0.02);
    for pass in 1..3 {
        let start = pass * LOOP + MARGIN;
        let replay = &held[start..start + LOOP - 2 * MARGIN];
        let off = largest_difference(source, replay);
        assert!(off < 0.02, "pass {pass} strays from the loop by {off}");
    }
    // It is a different sound from what the song would have played there.
    let live = &untouched[BEFORE + LOOP + MARGIN..BEFORE + 2 * LOOP - MARGIN];
    assert!(largest_difference(live, &held[LOOP + MARGIN..2 * LOOP - MARGIN]) > 0.1);

    // The song carried on underneath, so release lands back in time.
    let expected = &untouched[BEFORE + HELD + MARGIN..];
    let off = largest_difference(expected, &after[MARGIN..]);
    assert!(off < 0.02, "after release the song is off by {off}");
}

#[test]
fn held_loop_gets_shorter_the_longer_it_is_held() {
    const RATE: f32 = 48_000.0;
    const LOOP: usize = 12_000;
    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 48_000);
    controls.set_param(Param::Fx, 1.0);
    // Four passes at an eighth note (the first one live), then it halves to
    // a sixteenth.
    render_more(&mut engine, LOOP * 4);
    let halved = left(&render_more(&mut engine, LOOP));

    let (first, second) = halved.split_at(LOOP / 2);
    let off = largest_difference(&first[500..5_500], &second[500..5_500]);
    assert!(
        off < 0.02,
        "the loop should now repeat every sixteenth: {off}"
    );
}

#[test]
fn output_stays_finite_and_in_range_with_everything_turned_up() {
    const RATE: f32 = 44_100.0;
    let controls = full_pattern();
    for param in Param::ALL {
        controls.set_param(param, param.range().1);
    }
    controls.set_param(Param::Fx, 0.0);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));

    // Sweep the filter and jab the effect while everything is at full level.
    let mut peak = 0.0_f32;
    for block in 0..400 {
        let sweep = (block as f32 / 40.0).sin() * 0.5 + 0.5;
        controls.set_param(Param::Cutoff, 60.0 * 300.0_f32.powf(sweep));
        controls.set_param(Param::Fx, if block % 50 > 35 { 1.0 } else { 0.0 });
        for frame in render_more(&mut engine, 512) {
            for sample in frame {
                assert!(sample.is_finite(), "block {block} produced {sample}");
                peak = peak.max(sample.abs());
            }
        }
    }
    assert!(peak <= 1.0, "peak {peak}");
    assert!(peak > 0.5, "it should be loud: {peak}");
}
