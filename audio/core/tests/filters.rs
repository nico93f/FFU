//! The synth's filters and drive (iteration 16, package A): the high pass,
//! band pass, notch and vowel beside the low pass, at 12 and 24 dB, and a
//! voice driven into a curve before its filter or after it. Measured from
//! what the engine plays, and from the response a screen draws.

use std::f64::consts::TAU;
use std::sync::Arc;
use std::time::Instant;

use groovebox_core::drive::{self, Drive, DriveConfig, Gains, Shape};
use groovebox_core::params::mix;
use groovebox_core::voice_filter;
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
/// unless `settings` says otherwise) and a flat envelope, with `settings`
/// on top.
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
        ("attack", 0.002),
        ("sustain", 1.0),
        ("release", 0.1),
    ];
    for (name, value) in plain.iter().chain(settings) {
        let param = track_param_index(keys, name).unwrap_or_else(|| panic!("no {name}"));
        controls.set_track_param(keys, param, *value);
    }
    controls
}

fn render(controls: &Arc<Controls>, frames: usize) -> Vec<[f32; 2]> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

/// A note held on the keys with these settings: what it sounds like once
/// it has settled (`frames` of it, after a fifth of a second).
fn held(settings: &[(&str, f32)], pitch: u8, frames: usize) -> Vec<[f32; 2]> {
    let controls = plain_keys(settings);
    controls.note_on(keys(), pitch, 127);
    let settle = 9_600;
    render(&controls, settle + frames)[settle..].to_vec()
}

fn rms(frames: &[[f32; 2]]) -> f64 {
    let sum: f64 = frames
        .iter()
        .flatten()
        .map(|sample| f64::from(*sample) * f64::from(*sample))
        .sum();
    (sum / (frames.len() * 2) as f64).sqrt()
}

fn db(ratio: f64) -> f64 {
    20.0 * ratio.max(1.0e-12).log10()
}

/// In-place radix-2 FFT, for measuring.
fn fft(re: &mut [f64], im: &mut [f64]) {
    let n = re.len();
    let mut j = 0;
    for i in 1..n {
        let mut bit = n >> 1;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j |= bit;
        if i < j {
            re.swap(i, j);
            im.swap(i, j);
        }
    }
    let mut len = 2;
    while len <= n {
        let angle = -TAU / len as f64;
        for start in (0..n).step_by(len) {
            for k in 0..len / 2 {
                let (sin, cos) = (angle * k as f64).sin_cos();
                let (a, b) = (start + k, start + k + len / 2);
                let (tr, ti) = (re[b] * cos - im[b] * sin, re[b] * sin + im[b] * cos);
                re[b] = re[a] - tr;
                im[b] = im[a] - ti;
                re[a] += tr;
                im[a] += ti;
            }
        }
        len <<= 1;
    }
}

/// Power in each bin of a signal, through a Blackman-Harris window, whose
/// side lobes are 92 dB down.
fn power(signal: &[f64]) -> Vec<f64> {
    let n = signal.len();
    let mut re: Vec<f64> = signal
        .iter()
        .enumerate()
        .map(|(index, sample)| {
            let x = TAU * index as f64 / n as f64;
            let window = 0.358_75 - 0.488_29 * x.cos() + 0.141_28 * (2.0 * x).cos()
                - 0.011_68 * (3.0 * x).cos();
            sample * window
        })
        .collect();
    let mut im = vec![0.0; n];
    fft(&mut re, &mut im);
    (0..n / 2)
        .map(|bin| re[bin] * re[bin] + im[bin] * im[bin])
        .collect()
}

fn left(frames: &[[f32; 2]]) -> Vec<f64> {
    frames.iter().map(|frame| f64::from(frame[0])).collect()
}

fn note_hz(pitch: u8) -> f64 {
    440.0 * ((f64::from(pitch) - 69.0) / 12.0).exp2()
}

/// How loud each harmonic of a held note is, in dB, up to `highest` Hz:
/// the most power within a few bins of it.
fn harmonics(frames: &[[f32; 2]], hz: f64, highest: f64) -> Vec<(f64, f64)> {
    let power = power(&left(frames));
    let per_bin = f64::from(RATE) / frames.len() as f64;
    let mut found = Vec::new();
    let mut harmonic = 1.0;
    while harmonic * hz < highest {
        let centre = (harmonic * hz / per_bin).round() as usize;
        let most = power[centre.saturating_sub(3)..=centre + 3]
            .iter()
            .copied()
            .fold(0.0, f64::max);
        found.push((harmonic * hz, 10.0 * most.max(1.0e-30).log10()));
        harmonic += 1.0;
    }
    found
}

// --- the kinds of filter ---

/// A sine at `hz` through the filter set by `settings`, against the same
/// sine through the low pass wide open, in dB.
fn sine_through(settings: &[(&str, f32)], pitch: u8) -> f64 {
    let sine = [("osc1_shape", 0.0)];
    let open = held(&sine, pitch, 24_000);
    let mut all = sine.to_vec();
    all.extend_from_slice(settings);
    let through = held(&all, pitch, 24_000);
    db(rms(&through) / rms(&open))
}

#[test]
fn a_high_pass_lets_through_what_is_above_its_cutoff() {
    let pitch = 69;
    let hz = note_hz(pitch) as f32;
    // At its cutoff, a 12 dB high pass with no resonance is 6 dB down (its
    // two poles together), a 24 dB one 3 dB (a Butterworth).
    let at = |slope: f32, cutoff: f32| {
        sine_through(
            &[
                ("filter_type", 1.0),
                ("filter_slope", slope),
                ("cutoff", cutoff),
            ],
            pitch,
        )
    };
    let gentle = at(0.0, hz);
    let steep = at(1.0, hz);
    assert!(
        (gentle + 6.02).abs() < 0.3,
        "12 dB at its cutoff: {gentle:.2} dB"
    );
    assert!(
        (steep + 3.01).abs() < 0.3,
        "24 dB at its cutoff: {steep:.2} dB"
    );
    // Two octaves under the note, 12 and 24 dB an octave.
    let gentle_under = at(0.0, hz * 4.0);
    let steep_under = at(1.0, hz * 4.0);
    assert!((-27.0..-22.0).contains(&gentle_under), "{gentle_under:.1}");
    assert!((-51.0..-45.0).contains(&steep_under), "{steep_under:.1}");
    // Well above its cutoff it is all there.
    let over = at(0.0, hz / 8.0);
    assert!(over.abs() < 0.3, "{over:.2}");
    println!(
        "high pass at its cutoff: 12 dB {gentle:.2}, 24 dB {steep:.2}; two octaves under it: \
         {gentle_under:.1}, {steep_under:.1}"
    );
}

#[test]
fn the_band_pass_and_the_notch_are_at_the_cutoff() {
    let pitch = 69;
    let hz = note_hz(pitch) as f32;
    let through = |kind: f32, slope: f32, cutoff: f32| {
        sine_through(
            &[
                ("filter_type", kind),
                ("filter_slope", slope),
                ("cutoff", cutoff),
                ("resonance", 0.5),
            ],
            pitch,
        )
    };
    for slope in [0.0, 1.0] {
        // The band pass lets the cutoff through whole, and not an octave or
        // two away; the notch the other way round.
        let band_at = through(2.0, slope, hz);
        let band_off = through(2.0, slope, hz * 4.0);
        let notch_at = through(3.0, slope, hz);
        let notch_off = through(3.0, slope, hz * 4.0);
        println!(
            "slope {slope}: band {band_at:.1} / {band_off:.1}, notch {notch_at:.1} / {notch_off:.1}"
        );
        assert!(band_at.abs() < 0.3, "{band_at}");
        // 12 dB: the skirts of a band pass fall 6 dB an octave each side.
        assert!(
            band_off < if slope > 0.0 { -20.0 } else { -10.0 },
            "{band_off}"
        );
        assert!(notch_at < -40.0, "{notch_at}");
        assert!(notch_off > -1.0, "{notch_off}");
    }
}

#[test]
fn what_a_screen_draws_is_what_is_heard() {
    // The response the SHAPE page draws, against a sine through each kind.
    let pitch = 64;
    let hz = note_hz(pitch) as f32;
    for kind in 0..5 {
        for slope in [0.0, 1.0] {
            for (cutoff, resonance) in [(hz * 2.0, 0.0), (hz, 0.6), (hz / 3.0, 0.9)] {
                let heard = sine_through(
                    &[
                        ("filter_type", kind as f32),
                        ("filter_slope", slope),
                        ("cutoff", cutoff),
                        ("resonance", resonance),
                    ],
                    pitch,
                );
                let drawn =
                    voice_filter::response(kind as f32, slope, cutoff, resonance, RATE, &[hz])[0];
                let open = voice_filter::response(0.0, 0.0, 18_000.0, 0.0, RATE, &[hz])[0];
                let drawn = f64::from(drawn - open);
                assert!(
                    (heard - drawn).abs() < 0.3 || (heard < -40.0 && drawn < -40.0),
                    "type {kind} slope {slope} cutoff {cutoff} resonance {resonance}: \
                     heard {heard:.2}, drawn {drawn:.2}"
                );
            }
        }
    }
}

// --- the vowels ---

/// Where a vowel's first two formants are, by its place on the knob: A, I
/// and U, the corners of the vowels.
const VOWEL_FORMANTS: [(f32, f64, f64); 3] = [
    (0.0, 730.0, 1_090.0),
    (0.5, 270.0, 2_290.0),
    (1.0, 300.0, 870.0),
];

/// The cutoff that puts the vowel filter at a place between A (0) and U (1).
fn vowel_cutoff(place: f32) -> f32 {
    30.0 * 600.0_f32.powf(place)
}

#[test]
fn the_vowel_filter_peaks_at_the_formants() {
    for (place, first, second) in VOWEL_FORMANTS {
        let hertz: Vec<f32> = (0..400).map(|index| 100.0 * 1.01_f32.powi(index)).collect();
        let drawn = voice_filter::response(4.0, 0.0, vowel_cutoff(place), 0.1, RATE, &hertz);
        for (hz, level) in hertz.iter().zip(&drawn).step_by(10) {
            println!("vowel at {place}: {hz:.0} Hz {level:.1} dB");
        }
        // The loudest point within a quarter of an octave either side of
        // each formant is within 5% of it.
        for formant in [first, second] {
            let near: Vec<(f32, f32)> = hertz
                .iter()
                .zip(&drawn)
                .filter(|(hz, _)| (f64::from(**hz) / formant).log2().abs() < 0.25)
                .map(|(hz, level)| (*hz, *level))
                .collect();
            let (peak, _) = near.iter().copied().fold((0.0, f32::MIN), |best, each| {
                if each.1 > best.1 { each } else { best }
            });
            assert!(
                (f64::from(peak) / formant - 1.0).abs() < 0.05,
                "vowel at {place}: the peak near {formant} Hz is at {peak} Hz"
            );
        }
    }
}

#[test]
fn a_vowel_stays_where_it_is_whatever_note_is_played() {
    // A saw at three notes two octaves apart through each of A, I and U:
    // the loudest harmonic is always one by the vowel's first or second
    // formant, never the note's own (a saw's loudest is its first).
    for (place, first, second) in VOWEL_FORMANTS {
        for pitch in [36, 48, 60] {
            let hz = note_hz(pitch);
            let sound = held(
                &[("filter_type", 4.0), ("cutoff", vowel_cutoff(place))],
                pitch,
                32_768,
            );
            let found = harmonics(&sound, hz, 3_000.0);
            let (loudest, _) = found.iter().copied().fold((0.0, f64::MIN), |best, each| {
                if each.1 > best.1 { each } else { best }
            });
            let by = |formant: f64| (loudest - formant).abs() <= hz * 0.75;
            println!("vowel at {place}, note {pitch}: the loudest harmonic is at {loudest:.0} Hz");
            assert!(
                by(first) || by(second),
                "vowel at {place}, note {pitch} ({hz:.0} Hz): the loudest harmonic is at \
                 {loudest:.0} Hz, not by {first} or {second}"
            );
        }
    }
}

#[test]
fn key_tracking_moves_the_formants_with_the_note() {
    // At full key tracking the formants go up an octave with the note, so
    // the same harmonic stays the loudest.
    let loudest = |pitch: u8| {
        let sound = held(
            &[
                ("filter_type", 4.0),
                ("cutoff", vowel_cutoff(0.0)),
                ("filter_key", 1.0),
            ],
            pitch,
            32_768,
        );
        let found = harmonics(&sound, note_hz(pitch), 6_000.0);
        found
            .iter()
            .enumerate()
            .fold((0, f64::MIN), |best, (index, each)| {
                if each.1 > best.1 {
                    (index, each.1)
                } else {
                    best
                }
            })
            .0
    };
    assert_eq!(loudest(48), loudest(60));
}

#[test]
fn the_vowel_filter_is_about_as_loud_as_a_low_pass() {
    // A saw at a few notes through each vowel, against the same through a
    // low pass at 1.5 kHz.
    let mut worst: Vec<String> = Vec::new();
    for pitch in [36, 48, 60, 72] {
        let low = rms(&held(&[("cutoff", 1_500.0)], pitch, 24_000));
        for place in [0.0, 0.25, 0.5, 0.75, 1.0] {
            let vowel = rms(&held(
                &[("filter_type", 4.0), ("cutoff", vowel_cutoff(place))],
                pitch,
                24_000,
            ));
            let against = db(vowel / low);
            println!("note {pitch}, vowel at {place}: {against:+.1} dB against the low pass");
            // -9.9 (C2 on A) to +6.4 (C5 on O) when it was written.
            if !(-11.0..8.0).contains(&against) {
                worst.push(format!("note {pitch}, vowel at {place}: {against:+.1} dB"));
            }
        }
    }
    assert!(worst.is_empty(), "{worst:?}");
}

// --- drive ---

/// The keys playing a saw bass (A1) through a low pass at 600 Hz, driven.
fn driven_bass(drive: f32, shape: f32, place: f32) -> Vec<[f32; 2]> {
    held(
        &[
            ("cutoff", 600.0),
            ("resonance", 0.2),
            ("drive", drive),
            ("drive_shape", shape),
            ("drive_place", place),
        ],
        33,
        32_768,
    )
}

#[test]
fn drive_changes_the_sound_more_than_its_level() {
    let clean = rms(&driven_bass(0.0, 0.0, 1.0));
    for shape in [0.0, 1.0, 2.0] {
        for place in [0.0, 1.0] {
            for drive in [0.25, 0.5, 0.75, 1.0] {
                let sound = driven_bass(drive, shape, place);
                let against = db(rms(&sound) / clean);
                println!("shape {shape}, place {place}, drive {drive}: {against:+.1} dB");
                assert!(
                    against.abs() < 3.0,
                    "shape {shape} place {place} drive {drive}: {against:+.1} dB"
                );
            }
        }
    }
    // And it does change it: at full drive the harmonics over 2 kHz, which
    // the low pass took away, are back.
    let bright = |frames: &[[f32; 2]]| {
        let power = power(&left(frames));
        let per_bin = f64::from(RATE) / frames.len() as f64;
        let high: f64 = power
            .iter()
            .enumerate()
            .filter(|(bin, _)| *bin as f64 * per_bin > 2_000.0)
            .map(|(_, p)| p)
            .sum();
        let all: f64 = power.iter().sum();
        10.0 * (high / all).log10()
    };
    let before = bright(&driven_bass(0.0, 0.0, 1.0));
    let after = bright(&driven_bass(1.0, 0.0, 1.0));
    println!("over 2 kHz: {before:.1} dB clean, {after:.1} dB driven");
    assert!(after > before + 20.0, "{before} {after}");
}

/// What is not a harmonic of `hz` in `signal` up to `top` Hz, against all
/// its harmonics, in dB.
fn aliasing_db(signal: &[f64], hz: f64, top: f64) -> f64 {
    let power = power(signal);
    let per_bin = f64::from(RATE) / signal.len() as f64;
    let (mut harmonic, mut other) = (0.0, 0.0);
    for (bin, energy) in power.iter().enumerate() {
        let at = bin as f64 * per_bin;
        if at < 40.0 {
            continue;
        }
        let place = at / hz;
        if (place - place.round()).abs() * hz / per_bin <= 6.0 && place.round() >= 1.0 {
            harmonic += energy;
        } else if at <= top {
            other += energy;
        }
    }
    10.0 * (other / harmonic).log10()
}

/// A sine of `hz` through the drive at full, one way or the other.
fn sine_driven(hz: f64, shape: Shape, naive: bool) -> Vec<f64> {
    let config = DriveConfig::new(
        1.0,
        match shape {
            Shape::Soft => 0.0,
            Shape::Hard => 1.0,
            Shape::Fold => 2.0,
        },
        1.0,
    );
    let gains = Gains {
        into: config.gain,
        out: config.after,
    };
    let mut drive = Drive::default();
    let frames = 32_768 + 4_096;
    let mut out = Vec::with_capacity(frames);
    for index in 0..frames {
        let input = (0.7 * (TAU * hz * index as f64 / f64::from(RATE)).sin()) as f32;
        let sample = if naive {
            drive::curve(1.0, config_shape(shape), input)
        } else {
            drive.tick(input, shape, gains)
        };
        out.push(f64::from(sample));
    }
    out[4_096..].to_vec()
}

fn config_shape(shape: Shape) -> f32 {
    match shape {
        Shape::Soft => 0.0,
        Shape::Hard => 1.0,
        Shape::Fold => 2.0,
    }
}

#[test]
fn drive_keeps_its_aliases_down() {
    // A sine of 0.7 driven all the way (+30 dB into the soft and the hard
    // curve, +22 into the fold), against the same curve bent plainly at the
    // sample rate. What lands under 16 kHz that is no harmonic of the note
    // is what would be heard: the half-band filter leaves the folds above
    // 18 kHz to the top octave, where hardly anyone hears.
    let mut fails = Vec::new();
    for shape in [Shape::Soft, Shape::Hard, Shape::Fold] {
        for pitch in [45, 69, 84, 96] {
            let hz = note_hz(pitch);
            let kept = aliasing_db(&sine_driven(hz, shape, false), hz, 24_000.0);
            let naive = aliasing_db(&sine_driven(hz, shape, true), hz, 24_000.0);
            let heard = aliasing_db(&sine_driven(hz, shape, false), hz, 16_000.0);
            let heard_naive = aliasing_db(&sine_driven(hz, shape, true), hz, 16_000.0);
            println!(
                "{shape:?} at {hz:.0} Hz: aliases {kept:.1} dB ({naive:.1} bent plainly), \
                 under 16 kHz {heard:.1} ({heard_naive:.1})"
            );
            // Under 16 kHz: 48 dB down up to C7, and well under the plain
            // curve's wherever that has any to speak of.
            if heard > -48.0 || (heard_naive > -60.0 && heard > heard_naive - 25.0) {
                fails.push(format!(
                    "{shape:?} at {hz:.0} Hz: {heard:.1} ({heard_naive:.1})"
                ));
            }
            if kept > -35.0 {
                fails.push(format!("{shape:?} at {hz:.0} Hz, all of it: {kept:.1}"));
            }
        }
    }
    assert!(fails.is_empty(), "{fails:?}");
}

#[test]
fn drive_passes_a_quiet_sine_as_it_is() {
    // At the knob's foot the curve is all but straight: a quiet sine comes
    // out as it went in, 17 samples later.
    let config = DriveConfig::new(0.001, 0.0, 1.0);
    let gains = Gains {
        into: config.gain,
        out: config.after,
    };
    let mut drive = Drive::default();
    let hz = 1_000.0;
    let input: Vec<f32> = (0..4_800)
        .map(|index| (0.1 * (TAU * hz * index as f64 / f64::from(RATE)).sin()) as f32)
        .collect();
    let out: Vec<f32> = input
        .iter()
        .map(|sample| drive.tick(*sample, Shape::Soft, gains))
        .collect();
    // 17 samples through the filters up and down, and a quarter more: the
    // curve's integral takes the middle of two samples at the doubled rate.
    let late = |index: usize| {
        let at = index as f64 - 17.25;
        let whole = at.floor() as usize;
        let share = (at - at.floor()) as f32;
        input[whole] + (input[whole + 1] - input[whole]) * share
    };
    let worst = (100..4_800)
        .map(|index| (out[index] - late(index)).abs())
        .fold(0.0, f32::max);
    assert!(worst < 0.002, "{worst}");
}

/// A phrase through the new filters and drive: chords, a line, a note held,
/// the vowel moving with its envelope and LFO.
fn shaped_phrase(settings: &[(&str, f32)]) -> Arc<Controls> {
    let controls = plain_keys(settings);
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

const SHAPED: &[(&str, &[(&str, f32)])] = &[
    (
        "a vowel moving, driven before it",
        &[
            ("filter_type", 4.0),
            ("filter_env", 3.0),
            ("lfo_filter", 1.5),
            ("drive", 0.6),
            ("drive_shape", 2.0),
            ("drive_place", 0.0),
        ],
    ),
    (
        "a 24 dB band pass, driven hard after it",
        &[
            ("filter_type", 2.0),
            ("filter_slope", 1.0),
            ("cutoff", 900.0),
            ("resonance", 0.7),
            ("drive", 0.8),
            ("drive_shape", 1.0),
        ],
    ),
    (
        "a wide unison through a notch, driven softly",
        &[
            ("osc1_shape", 4.0),
            ("wave_unison", 6.0),
            ("wave_width", 1.0),
            ("filter_type", 3.0),
            ("cutoff", 1_200.0),
            ("drive", 0.4),
        ],
    ),
];

#[test]
fn filters_and_drive_do_not_depend_on_how_the_output_is_chopped() {
    for (name, settings) in SHAPED {
        let render_in = |sizes: &[usize]| {
            let controls = shaped_phrase(settings);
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
        assert!(whole == chopped, "{name}: it depends on the blocks");
        assert!(rms(&whole) > 0.001, "{name}: it is heard");
    }
}

#[test]
fn a_driven_voice_through_any_filter_fades_to_exact_silence() {
    for (name, settings) in SHAPED {
        let controls = plain_keys(settings);
        controls.play_note(keys(), 45, 100, 2);
        let out = render(&controls, 72_000);
        assert!(rms(&out[..12_000]) > 0.001, "{name}: it sounds");
        assert!(
            out[60_000..].iter().flatten().all(|sample| *sample == 0.0),
            "{name}: it ends in exact silence"
        );
    }
}

#[test]
fn the_vowel_ends_match_the_cutoff_knob() {
    let spec = SynthParam::Cutoff.spec();
    assert_eq!(spec.min, voice_filter::VOWEL_LOWEST_HZ);
    assert_eq!(spec.max, voice_filter::VOWEL_HIGHEST_HZ);
}

/// What a voice costs with each filter and with drive. Not a test: run it
/// on a quiet machine with `cargo test --release -p groovebox-core --test
/// filters -- --ignored --nocapture`. Twelve voices are held on the keys and
/// the engine is timed with and without them, in rounds, keeping the
/// quickest of each.
#[test]
#[ignore]
fn cost_per_voice() {
    let sounds: &[(&str, &[(&str, f32)])] = &[
        ("low pass 12 dB (as always)", &[]),
        ("high pass 12 dB", &[("filter_type", 1.0)]),
        ("low pass 24 dB", &[("filter_slope", 1.0)]),
        (
            "band pass 24 dB",
            &[("filter_type", 2.0), ("filter_slope", 1.0)],
        ),
        ("vowel", &[("filter_type", 4.0)]),
        ("drive, soft", &[("drive", 0.5)]),
        ("drive, hard", &[("drive", 0.5), ("drive_shape", 1.0)]),
        ("drive, fold", &[("drive", 0.5), ("drive_shape", 2.0)]),
        ("vowel and drive", &[("filter_type", 4.0), ("drive", 0.5)]),
    ];
    let seconds = 4.0;
    let frames = (seconds * RATE) as usize;
    let time = |settings: &[(&str, f32)], voices: bool| {
        let controls = plain_keys(settings);
        controls.set_track_param(keys(), SynthParam::Cutoff.index(), 2_000.0);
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
