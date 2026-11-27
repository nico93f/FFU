//! The wavetable oscillator: the tables themselves, what is heard of them
//! through the engine, and what the engine reports of them.

use std::f64::consts::TAU;
use std::sync::Arc;
use std::time::Instant;

use groovebox_core::params::{WAVETABLES, mix};
use groovebox_core::wavetable::{self, LEVEL_SIZES, LEVELS, MAX_FRAMES, harmonics};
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

/// The keys alone, dry and in the middle, playing the wavetable on the
/// first oscillator, with `settings` on top.
fn wave_keys(settings: &[(&str, f32)]) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    let keys = keys();
    for track in 0..TRACKS {
        if track != keys {
            controls.set_track_param(track, mix::LEVEL, 0.0);
        }
    }
    let plain = [
        ("osc1_shape", 4.0),
        ("osc2_level", 0.0),
        ("fm", 0.0),
        ("tine", 0.0),
        ("chorus", 0.0),
        ("spread", 0.0),
        ("lfo_pan", 0.0),
        ("reverb", 0.0),
        ("echo", 0.0),
        ("duck", 0.0),
        ("cutoff", 18_000.0),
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

fn peak(frames: &[[f32; 2]]) -> f32 {
    frames
        .iter()
        .flatten()
        .map(|sample| sample.abs())
        .fold(0.0, f32::max)
}

fn rms(frames: &[[f32; 2]]) -> f32 {
    let sum: f32 = frames.iter().flatten().map(|sample| sample * sample).sum();
    (sum / (frames.len() * 2) as f32).sqrt()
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

/// Power in each bin of the left channel, through a Blackman-Harris
/// window, whose side lobes are 92 dB down.
fn power(frames: &[[f32; 2]]) -> Vec<f64> {
    let n = frames.len();
    let mut re: Vec<f64> = frames
        .iter()
        .enumerate()
        .map(|(index, frame)| {
            let x = TAU * index as f64 / n as f64;
            let window = 0.358_75 - 0.488_29 * x.cos() + 0.141_28 * (2.0 * x).cos()
                - 0.011_68 * (3.0 * x).cos();
            f64::from(frame[0]) * window
        })
        .collect();
    let mut im = vec![0.0; n];
    fft(&mut re, &mut im);
    (0..n / 2)
        .map(|bin| re[bin] * re[bin] + im[bin] * im[bin])
        .collect()
}

/// How much of a held note's energy is not at its harmonics, in dB: an
/// alias, or anything else that does not belong.
fn inharmonic_db(frames: &[[f32; 2]], hz: f64) -> f64 {
    let power = power(frames);
    let per_bin = f64::from(RATE) / frames.len() as f64;
    let near_harmonic = |bin: usize| {
        let place = bin as f64 * per_bin / hz;
        (place - place.round()).abs() * hz / per_bin <= 10.0 && place.round() >= 1.0
    };
    let (mut harmonic, mut other) = (0.0, 0.0);
    for (bin, energy) in power.iter().enumerate() {
        if (bin as f64) * per_bin < 40.0 {
            continue;
        }
        if near_harmonic(bin) {
            harmonic += energy;
        } else {
            other += energy;
        }
    }
    10.0 * (other / harmonic).log10()
}

fn note_hz(pitch: u8) -> f64 {
    440.0 * ((f64::from(pitch) - 69.0) / 12.0).exp2()
}

#[test]
fn the_tables_are_the_ones_the_knob_names() {
    let tables = wavetable::bank().tables();
    let names: Vec<&str> = tables.iter().map(|table| table.name()).collect();
    assert_eq!(names, WAVETABLES);
    assert_eq!(SynthParam::WaveTable.spec().choices, WAVETABLES);
    for table in tables {
        assert!(
            (1..=MAX_FRAMES).contains(&table.frames()),
            "{}",
            table.name()
        );
    }
    assert_eq!(
        SynthParam::Osc1Shape.spec().choices.last(),
        Some(&"wavetable")
    );
}

#[test]
fn every_frame_is_band_limited_scaled_to_one_and_centred() {
    for table in wavetable::bank().tables() {
        let name = table.name();
        let last = table.frames() - 1;
        for frame in 0..table.frames() {
            for (level, size) in LEVEL_SIZES.iter().enumerate() {
                let wave = table.frame(level, frame);
                assert_eq!(wave.len(), *size);
                assert!(wave.iter().all(|value| value.is_finite()), "{name}");
                let size = wave.len() as f32;
                let mean = wave.iter().sum::<f32>() / size;
                assert!(mean.abs() < 1.0e-4, "{name} {frame}/{level}: mean {mean}");
                let loudest = wave
                    .iter()
                    .fold(0.0_f32, |most, value| most.max(value.abs()));
                if level == 0 {
                    assert!(
                        (loudest - 1.0).abs() < 1.0e-5,
                        "{name} {frame}: peak {loudest}"
                    );
                } else {
                    // Fewer harmonics can only push the peak up so much.
                    // (They can take a lot away: a thin pulse is mostly
                    // high harmonics, and up high it is a quiet sine.)
                    assert!(loudest < 1.5, "{name} {frame}/{level}: peak {loudest}");
                }
                // The harmonics above what the level keeps are not there.
                // (Every frame of the small levels, the first, middle and
                // last of the big ones, to keep the test quick.)
                let checked = level >= 4 || frame == 0 || frame == last / 2 || frame == last;
                if !checked {
                    continue;
                }
                let n = wave.len();
                let cosines: Vec<f32> = (0..n)
                    .map(|index| (TAU * index as f64 / n as f64).cos() as f32)
                    .collect();
                let sines: Vec<f32> = (0..n)
                    .map(|index| (TAU * index as f64 / n as f64).sin() as f32)
                    .collect();
                let strength = |harmonic: usize| {
                    let (mut re, mut im) = (0.0_f32, 0.0_f32);
                    for (index, value) in wave.iter().enumerate() {
                        let turn = harmonic * index % n;
                        re += value * cosines[turn];
                        im += value * sines[turn];
                    }
                    2.0 * (re * re + im * im).sqrt() / n as f32
                };
                let kept = harmonics(level);
                for harmonic in kept + 1..(2 * kept + 8).min(n / 2) {
                    let amount = strength(harmonic);
                    assert!(
                        amount < 2.0e-5,
                        "{name} frame {frame} level {level}: harmonic {harmonic} is {amount}"
                    );
                }
            }
        }
    }
}

#[test]
fn level_for_keeps_every_harmonic_under_half_the_sample_rate() {
    for pitch in 0..=127_u8 {
        for semitones in [0.0, 24.0, 48.0] {
            let hz = note_hz(pitch) * (semitones / 12.0_f64).exp2();
            let step = (hz / f64::from(RATE)) as f32;
            let level = wavetable::level_for(step);
            if level == LEVELS {
                assert!(hz >= f64::from(RATE) * 0.5, "{hz} Hz is silent");
                continue;
            }
            let top = harmonics(level) as f64 * hz;
            assert!(top < f64::from(RATE) * 0.5, "{hz} Hz reads level {level}");
            // And it is the richest that does.
            if level > 0 {
                assert!(harmonics(level - 1) as f64 * hz >= f64::from(RATE) * 0.5);
            }
        }
    }
}

#[test]
fn the_basic_table_is_the_four_shapes() {
    let basic = &wavetable::bank().tables()[0];
    assert_eq!(basic.frames(), 4);
    let sine = basic.frame(0, 0);
    for (index, value) in sine.iter().enumerate() {
        let wanted = (TAU * index as f64 / sine.len() as f64).sin() as f32;
        assert!((value - wanted).abs() < 1.0e-4);
    }
    // The saw rises from zero, and the square is high in its first half.
    let n = sine.len();
    let saw = basic.frame(0, 2);
    assert!(saw[0].abs() < 0.02 && saw[n / 20] > 0.0 && saw[n / 2 + n / 20] < 0.0);
    let square = basic.frame(0, 3);
    assert!(square[n / 4] > 0.8 && square[3 * n / 4] < -0.8);
    // Half way between frames is the blend of the two.
    let between = basic.shape(0.5, n);
    let triangle = basic.frame(0, 1);
    for index in (0..n).step_by(97) {
        let wanted = 0.5 * (triangle[index] + saw[index]);
        assert!((between[index] - wanted).abs() < 1.0e-5);
    }
}

#[test]
fn high_notes_do_not_alias_where_the_plain_saw_does() {
    // Quietly, so that the soft ceiling on the master adds nothing of its
    // own.
    let take = |shape: f32, pitch: u8| {
        let controls = wave_keys(&[
            ("osc1_shape", shape),
            ("wave_table", 0.0),
            ("wave_position", 2.0 / 3.0),
        ]);
        controls.set_global(GlobalParam::Volume, 0.05);
        controls.note_on(keys(), pitch, 100);
        let sound = render(&controls, 16_384 + 12_000);
        inharmonic_db(&sound[12_000..], note_hz(pitch))
    };
    for pitch in [84, 96, 103, 110, 117] {
        let wave = take(4.0, pitch);
        let classic = take(2.0, pitch);
        println!("MIDI {pitch}: wavetable {wave:.1} dB, plain saw {classic:.1} dB");
        assert!(
            wave < -68.0,
            "MIDI {pitch}: {wave:.1} dB is not on a harmonic"
        );
        assert!(
            wave < classic - 15.0,
            "MIDI {pitch}: {wave:.1} against {classic:.1}"
        );
    }
}

/// Everything the wavetable has, turned up at once.
const EVERYTHING: &[(&str, f32)] = &[
    ("wave_table", 2.0),
    ("wave_position", 0.3),
    ("wave_vel", 0.4),
    ("wave_env", 0.5),
    ("wave_attack", 0.05),
    ("wave_decay", 0.4),
    ("wave_sustain", 0.3),
    ("wave_release", 0.6),
    ("wave_lfo", -0.4),
    ("wave_lfo_shape", 4.0),
    ("wave_lfo_sync", 7.0),
    ("wave_unison", 5.0),
    ("wave_detune", 35.0),
    ("wave_width", 0.9),
    ("osc2_shape", 4.0),
    ("osc2_level", 0.3),
    ("osc2_semi", 12.0),
    ("fm", 0.8),
    ("glide", 0.05),
    ("release", 0.4),
    ("cutoff", 3_000.0),
    ("filter_env", 2.0),
    ("chorus", 0.5),
];

fn phrase(controls: &Controls) {
    let keys = keys();
    controls.set_global(GlobalParam::Tempo, 140.0);
    controls.set_global(GlobalParam::Swing, 0.2);
    controls.set_step_notes(
        keys,
        0,
        &[
            Note::new(48, 120, 4),
            Note::new(55, 70, 4),
            Note::new(63, 40, 3),
        ],
    );
    controls.set_step_notes(keys, 6, &[Note::new(60, 100, 3)]);
    controls.set_step_notes(keys, 8, &[Note::new(67, 90, 2)]);
    controls.set_step_notes(keys, 12, &[Note::new(103, 127, 2)]);
}

#[test]
fn the_wavetable_does_not_depend_on_how_the_output_is_chopped() {
    let take = |sizes: &[usize]| {
        let controls = wave_keys(EVERYTHING);
        phrase(&controls);
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut out = vec![[0.0; 2]; 96_000];
        let mut done = 0;
        for size in sizes.iter().cycle() {
            if done == out.len() {
                break;
            }
            let end = (done + size).min(out.len());
            engine.render(&mut out[done..end]);
            done = end;
        }
        out
    };
    let even = take(&[512]);
    assert!(peak(&even) > 0.05);
    assert!(even == take(&[1, 7, 64, 333, 4_096, 13]));
}

#[test]
fn a_wavetable_voice_fades_to_exact_silence() {
    let controls = wave_keys(EVERYTHING);
    phrase(&controls);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 48_000];
    engine.render(&mut out);
    assert!(peak(&out) > 0.05);
    controls.set_playing(false);
    // The release, the rumble filter settling and the chorus's memory.
    let mut tail = vec![[0.0; 2]; 96_000];
    engine.render(&mut tail);
    assert!(
        tail[48_000..].iter().flatten().all(|sample| *sample == 0.0),
        "silence is exact"
    );
}

#[test]
fn unison_is_one_voice_in_the_middle_until_it_is_spread() {
    let take = |unison: f32, width: f32| {
        let controls = wave_keys(&[
            ("wave_table", 0.0),
            ("wave_position", 2.0 / 3.0),
            ("wave_unison", unison),
            ("wave_detune", 30.0),
            ("wave_width", width),
        ]);
        controls.note_on(keys(), 48, 100);
        render(&controls, 48_000)
    };
    let one = take(1.0, 1.0);
    assert!(one.iter().all(|frame| frame[0] == frame[1]), "one is mono");
    let narrow = take(7.0, 0.0);
    assert!(
        narrow.iter().all(|frame| frame[0] == frame[1]),
        "with no width, a stack is mono"
    );
    assert!(narrow != one, "and it is heard");
    let wide = take(7.0, 1.0);
    let (mut both, mut left, mut right) = (0.0_f64, 0.0_f64, 0.0_f64);
    for frame in &wide[4_800..] {
        both += f64::from(frame[0] * frame[1]);
        left += f64::from(frame[0] * frame[0]);
        right += f64::from(frame[1] * frame[1]);
    }
    let correlation = both / (left * right).sqrt();
    assert!(correlation < 0.8, "spread, it is wide: {correlation}");
    // About as loud as one voice, however many there are.
    for unison in [2.0, 4.0, 8.0] {
        let ratio = rms(&take(unison, 0.5)[4_800..]) / rms(&one[4_800..]);
        assert!((0.6..1.5).contains(&ratio), "{unison} voices: {ratio}");
    }
}

/// Where the keys' wavetable is reported to read, after each block.
fn positions(controls: &Arc<Controls>, blocks: usize) -> Vec<Option<(u8, f32)>> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = [[0.0; 2]; 480];
    (0..blocks)
        .map(|_| {
            engine.render(&mut out);
            controls.snapshot().waves[keys()]
        })
        .collect()
}

#[test]
fn the_engine_reports_where_in_the_table_it_reads() {
    // Neither oscillator on the wavetable: nothing to show.
    let plain = Arc::new(Controls::new());
    assert!(positions(&plain, 3).iter().all(Option::is_none));
    for track in 0..TRACKS {
        assert!(plain.snapshot().waves[track].is_none());
    }

    // The envelope sweeps it down from the top as the note goes on.
    let swept = wave_keys(&[("wave_table", 8.0), ("wave_env", 1.0), ("wave_decay", 1.0)]);
    swept.note_on(keys(), 48, 127);
    let reported = positions(&swept, 60);
    assert_eq!(reported[0].map(|(table, _)| table), Some(8));
    let at = |block: usize| reported[block].unwrap().1;
    assert!(at(1) > 0.8, "{}", at(1));
    assert!(at(59) < 0.05, "{}", at(59));
    assert!((1..60).all(|block| at(block) <= at(block - 1) + 1.0e-6));

    // Softer notes sit further back.
    for (velocity, wanted) in [(127, 0.6), (64, 0.6 - 0.5 * (1.0 - 64.0 / 127.0))] {
        let soft = wave_keys(&[("wave_position", 0.6), ("wave_vel", 0.5)]);
        soft.note_on(keys(), 60, velocity);
        let (_, position) = positions(&soft, 2)[1].unwrap();
        assert!((position - wanted).abs() < 1.0e-4, "{velocity}: {position}");
    }

    // The LFO, locked to a bar, is in the same place every bar, and goes
    // from the knob up by its amount: here a saw, which falls.
    let locked = wave_keys(&[
        ("wave_position", 0.2),
        ("wave_lfo", 0.6),
        ("wave_lfo_shape", 2.0),
        ("wave_lfo_sync", 3.0),
    ]);
    locked.set_global(GlobalParam::Tempo, 120.0);
    locked.set_playing(true);
    // A bar at 120 BPM is two seconds: 200 blocks of 480.
    let reported = positions(&locked, 420);
    for block in [10, 70, 150] {
        let (one, two) = (reported[block].unwrap().1, reported[block + 200].unwrap().1);
        assert!(
            (one - two).abs() < 1.0e-3,
            "block {block}: {one} then {two}"
        );
    }
    let all: Vec<f32> = reported.iter().map(|wave| wave.unwrap().1).collect();
    let (lowest, highest) = all.iter().fold((1.0_f32, 0.0_f32), |(low, high), value| {
        (low.min(*value), high.max(*value))
    });
    assert!(lowest > 0.19 && lowest < 0.22, "{lowest}");
    assert!(highest > 0.78 && highest < 0.81, "{highest}");
}

#[test]
fn every_voice_says_where_it_reads() {
    // Three notes at three velocities: three positions, the rest silent.
    let controls = wave_keys(&[("wave_position", 0.9), ("wave_vel", 0.9)]);
    for (pitch, velocity) in [(48, 127), (55, 64), (60, 1)] {
        controls.note_on(keys(), pitch, velocity);
    }
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    engine.render(&mut [[0.0; 2]; 960]);
    let state = controls.snapshot();
    let mut heard: Vec<f32> = state.wave_voices[keys()]
        .iter()
        .copied()
        .filter(|position| *position >= 0.0)
        .collect();
    heard.sort_by(f32::total_cmp);
    let wanted = [127.0_f32, 64.0, 1.0].map(|velocity| 0.9 - 0.9 * (1.0 - velocity / 127.0));
    assert_eq!(heard.len(), 3, "{:?}", state.wave_voices[keys()]);
    for (position, wanted) in heard.iter().zip(wanted.iter().rev()) {
        assert!(
            (position - wanted).abs() < 1.0e-4,
            "{position} for {wanted}"
        );
    }
    // A drum, and a synth track with no table, report no voice.
    assert!(
        state.wave_voices[0]
            .iter()
            .all(|position| *position == -1.0)
    );
    let bass = TRACK_TABLE
        .iter()
        .position(|track| track.id == "bass")
        .unwrap();
    assert!(
        state.wave_voices[bass]
            .iter()
            .all(|position| *position == -1.0)
    );
}

#[test]
fn a_random_lfo_locked_to_the_song_moves_every_cycle() {
    // A new place in the table every beat (the song puts the LFO's phase
    // right on every step, so a cycle is never seen to wrap by itself).
    let random = wave_keys(&[
        ("wave_position", 0.0),
        ("wave_lfo", 1.0),
        ("wave_lfo_shape", 4.0),
        ("wave_lfo_sync", 5.0),
    ]);
    random.set_global(GlobalParam::Tempo, 120.0);
    random.set_playing(true);
    // A beat at 120 BPM is half a second: 50 blocks of 480.
    let reported = positions(&random, 400);
    let mut beats: Vec<f32> = (0..8)
        .map(|beat| reported[beat * 50 + 25].unwrap().1)
        .collect();
    for beat in 0..8 {
        let (one, two) = (reported[beat * 50 + 10], reported[beat * 50 + 40]);
        assert_eq!(one, two, "it holds still through beat {beat}");
    }
    beats.sort_by(f32::total_cmp);
    beats.dedup();
    assert!(beats.len() >= 6, "{beats:?}");
}

#[test]
fn every_table_sounds_at_every_position() {
    for (index, name) in WAVETABLES.iter().enumerate() {
        for position in [0.0, 0.5, 1.0] {
            for pitch in [36, 60, 96] {
                let controls =
                    wave_keys(&[("wave_table", index as f32), ("wave_position", position)]);
                controls.note_on(keys(), pitch, 110);
                let sound = render(&controls, 24_000);
                assert!(sound.iter().flatten().all(|sample| sample.is_finite()));
                let loudest = peak(&sound);
                // A high note of a frame with no low harmonics may have
                // nothing left under half the sample rate (the top of
                // "sync" is a saw three octaves up): that is silence, not
                // a fault.
                let quiet_allowed = pitch == 96 && position > 0.9;
                assert!(
                    loudest < 0.9 && (loudest > 0.02 || quiet_allowed),
                    "{name} at {position}, MIDI {pitch}: peak {loudest}"
                );
            }
        }
    }
}

#[test]
fn the_position_is_heard() {
    // A sine at the front of the basic table, a square at the back: the
    // square is far brighter.
    let centre = |position: f32| {
        let controls = wave_keys(&[("wave_table", 0.0), ("wave_position", position)]);
        controls.note_on(keys(), 48, 100);
        let sound = render(&controls, 16_384 + 4_800);
        let power = power(&sound[4_800..]);
        let total: f64 = power.iter().sum();
        let weighted: f64 = power
            .iter()
            .enumerate()
            .map(|(bin, energy)| bin as f64 * energy)
            .sum();
        weighted / total * f64::from(RATE) / 16_384.0
    };
    let (sine, square) = (centre(0.0), centre(1.0));
    assert!(sine < 160.0, "{sine}");
    assert!(square > 2.0 * sine, "{square} against {sine}");
}

/// What a voice costs. Not a test: run it on a quiet machine with
/// `cargo test --release -p groovebox-core --test wavetable -- --ignored
/// --nocapture`. Twelve voices are held on the keys and the engine is timed
/// with and without them, in rounds, keeping the quickest of each.
#[test]
#[ignore]
fn cost_per_voice() {
    let sounds: &[(&str, &[(&str, f32)])] = &[
        ("plain saw, one oscillator", &[("osc1_shape", 2.0)]),
        (
            "the keys' default (FM, tine, chorus)",
            &[
                ("osc1_shape", 0.0),
                ("osc2_level", 0.0),
                ("fm", 1.5),
                ("tine", 0.5),
                ("chorus", 0.45),
            ],
        ),
        ("wavetable", &[]),
        (
            "wavetable, both oscillators",
            &[("osc2_shape", 4.0), ("osc2_level", 0.5)],
        ),
        ("wavetable, unison 4", &[("wave_unison", 4.0)]),
        ("wavetable, unison 8", &[("wave_unison", 8.0)]),
        (
            "wavetable, unison 8 moving (env, LFO)",
            &[
                ("wave_unison", 8.0),
                ("wave_env", 0.5),
                ("wave_lfo", 0.5),
                ("wave_lfo_rate", 3.0),
            ],
        ),
    ];
    let seconds = 4.0;
    let frames = (seconds * RATE) as usize;
    let time = |settings: &[(&str, f32)], voices: bool| {
        let controls = wave_keys(settings);
        controls.set_track_param(keys(), SynthParam::WavePosition.index(), 0.4);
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

#[test]
fn the_tables_are_made_quickly() {
    // Made once per process; this only says how long that took the first
    // time, if this test was first. It is printed for the spec.
    let started = Instant::now();
    let bank = wavetable::bank();
    let frames: usize = bank.tables().iter().map(|table| table.frames()).sum();
    let floats: usize = LEVEL_SIZES.iter().map(|size| size + 1).sum::<usize>() * frames;
    println!(
        "{} tables, {frames} frames, {:.1} MB, {:.0} ms",
        bank.tables().len(),
        floats as f64 * 4.0 / 1.0e6,
        started.elapsed().as_secs_f64() * 1000.0
    );
    assert!(frames > 0);
}
