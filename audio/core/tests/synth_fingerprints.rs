//! The classic synth, sample for sample: what every one of its parameters
//! sounds like, recorded as fingerprints of the exact output.
//!
//! Package N3 added a wavetable oscillator to the synth. A sound that does
//! not use it must come out bit for bit as it did before, and this is what
//! holds it to that. The fingerprints were recorded from the engine as it
//! was before the wavetable went in (`main` at 0ad7449).
//!
//! When the classic synth is changed on purpose, record them again and say
//! so: `RECORD_FINGERPRINTS=1 cargo test -p groovebox-core --test
//! synth_fingerprints -- --nocapture` prints the table to paste below.
//! They are exact floating-point results, so they hold on this machine's
//! platform (x86-64 Linux); another maths library could differ in the last
//! bit of a sine.

use std::sync::Arc;

use groovebox_core::{Controls, Engine, GlobalParam, Note, SET, TRACK_TABLE, track_param_index};

const RATE: f32 = 48_000.0;
/// Odd on purpose, so blocks do not line up with the synth's slow clock.
const BLOCK: usize = 500;

fn track(id: &str) -> usize {
    TRACK_TABLE.iter().position(|track| track.id == id).unwrap()
}

/// FNV-1a over the bits of every sample.
fn fingerprint(frames: &[[f32; 2]]) -> u64 {
    let mut hash = 0xCBF2_9CE4_8422_2325_u64;
    for sample in frames.iter().flatten() {
        for byte in sample.to_bits().to_le_bytes() {
            hash ^= u64::from(byte);
            hash = hash.wrapping_mul(0x0100_0000_01B3);
        }
    }
    hash
}

/// A phrase on one synth track: a chord, a legato line (so `glide` is
/// heard), soft and hard notes, a repeated note and a note held to the end,
/// at a tempo with swing so the LFO's sync and the steps move about.
fn phrase(controls: &Controls, on: usize) {
    controls.set_global(GlobalParam::Tempo, 132.0);
    controls.set_global(GlobalParam::Swing, 0.3);
    controls.set_global(GlobalParam::Length, 32.0);
    controls.set_step_notes(
        on,
        0,
        &[
            Note::new(48, 110, 6),
            Note::new(55, 80, 6),
            Note::new(64, 60, 5),
        ],
    );
    controls.set_step_notes(on, 6, &[Note::new(60, 127, 3)]);
    controls.set_step_notes(on, 8, &[Note::new(67, 40, 2)]);
    controls.set_step_notes(on, 9, &[Note::new(72, 90, 2)]);
    controls.set_step_notes(on, 12, &[Note::new(36, 100, 1).with_repeat(3)]);
    controls.set_step_notes(on, 16, &[Note::new(84, 100, 1).with_nudge(-20)]);
    controls.set_step_notes(on, 18, &[Note::new(96, 70, 1)]);
    controls.set_step_notes(on, 20, &[Note::new(43, 120, 12)]);
}

fn render(controls: &Arc<Controls>, seconds: f32) -> Vec<[f32; 2]> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; (seconds * RATE) as usize];
    for block in out.chunks_mut(BLOCK) {
        engine.render(block);
    }
    out
}

/// Settings that are turned together, each heard in its own scenario.
const COMBINATIONS: &[(&str, &[(&str, f32)])] = &[
    (
        "square into triangle",
        &[
            ("osc1_shape", 3.0),
            ("osc2_shape", 1.0),
            ("osc2_level", 0.4),
            ("fm", 3.0),
            ("fm_env", 0.5),
        ],
    ),
    (
        "random synced lfo",
        &[
            ("lfo_shape", 4.0),
            ("lfo_sync", 3.0),
            ("lfo_filter", -2.0),
            ("lfo_pitch", 1.0),
        ],
    ),
    (
        "saw lfo on pan",
        &[
            ("lfo_shape", 2.0),
            ("lfo_pan", 1.0),
            ("lfo_rate", 7.0),
            ("lfo_amp", 0.4),
        ],
    ),
    (
        "sine pluck with a tine",
        &[
            ("osc1_shape", 0.0),
            ("sustain", 0.0),
            ("decay", 0.3),
            ("tine", 1.0),
            ("tine_semi", 19.0),
        ],
    ),
    (
        "wide chorus pad",
        &[
            ("attack", 0.2),
            ("release", 1.5),
            ("chorus", 1.0),
            ("chorus_rate", 3.0),
            ("spread", 1.0),
            ("noise", 0.2),
        ],
    ),
];

/// What each scenario sounds like: one synth track alone, playing the
/// phrase with its own defaults, or with one parameter of the keys turned
/// (with what it needs to be heard: a filter envelope for the filter
/// envelope's times, a kick for the ducking), or a combination.
fn scenario(name: &str, value: f32) -> u64 {
    let controls = Arc::new(Controls::new());
    let on = match name {
        "bass" | "lead" => track(name),
        _ => track("keys"),
    };
    let set = |param: &str, value: f32| {
        let index = track_param_index(on, param).unwrap();
        controls.set_track_param(on, index, value);
    };
    for (index, info) in TRACK_TABLE.iter().enumerate() {
        let heard = index == on || name == "everything" || (name == "duck" && index == 0);
        if !heard {
            controls.set_track_param(index, 0, 0.0);
        }
        // The first set: what the classic synth played when these were
        // recorded (the second set, the stage's, is left silent).
        if info.kind.is_synth() && name == "everything" && index < SET {
            phrase(&controls, index);
        }
    }
    phrase(&controls, on);
    match name {
        "bass" | "lead" | "keys" => {}
        "everything" | "duck" => {
            // Drums, with a beat: every track at its defaults, or the kick
            // pushing the keys down.
            for drum in 0..8 {
                controls.set_step_notes(drum, drum * 3 % 16, &[Note::new(60, 100, 1)]);
            }
            controls.set_step_notes(0, 8, &[Note::new(60, 120, 1)]);
            if name == "duck" {
                set("duck", value);
            }
        }
        "playing by hand" => {
            controls.note_on(on, 62, 90);
            controls.play_note(on, 74, 100, 3);
        }
        "filter_attack" | "filter_decay" | "filter_sustain" | "filter_release" => {
            set("filter_env", 3.0);
            set("cutoff", 500.0);
            set(name, value);
        }
        _ => match COMBINATIONS.iter().find(|(label, _)| *label == name) {
            Some((_, settings)) => {
                for (param, value) in *settings {
                    set(param, *value);
                }
            }
            None => set(name, value),
        },
    }
    controls.set_playing(true);
    fingerprint(&render(&controls, 2.0))
}

/// Each of the classic synth's parameters, at a value away from its
/// default, and the fingerprint of the keys playing the phrase with it.
const RECORDED: &[(&str, f32, u64)] = &[
    ("bass", 0.0, 0xE38E40C64A078449),
    ("keys", 0.0, 0x5643732D76B608C3),
    ("lead", 0.0, 0xD1834584E96201CA),
    ("everything", 0.0, 0x47DE96E17A8BC861),
    ("playing by hand", 0.0, 0x1FFA965AA793A617),
    ("square into triangle", 0.0, 0xD15CD725B92970D9),
    ("random synced lfo", 0.0, 0xEFBBAB14E27D74FB),
    ("saw lfo on pan", 0.0, 0xDF0183504B3F1181),
    ("sine pluck with a tine", 0.0, 0x5208FBBBD98BE9D6),
    ("wide chorus pad", 0.0, 0x4CA08BD4E510D99C),
    ("level", 0.7, 0x0DBC3E679C2710C9),
    ("pan", 0.39999998, 0x99A877BAC9F794F2),
    ("echo", 0.7, 0x8AC798AAEAC029B9),
    ("reverb", 0.7, 0xC0E6447D644421F9),
    ("duck", 0.7, 0x31C7211737E1AE27),
    ("vel_amp", 0.3, 0xD3D8010137726B85),
    ("mute", 1.0, 0xB928F2D0E7A08325),
    ("swing", 0.39999998, 0x317AF743A0A8C2E5),
    ("offset", 0.19999999, 0x1A3173012EAF03CD),
    ("osc1_shape", 2.0, 0x18974FEB7A6D0503),
    ("osc1_level", 0.7, 0xE89755898B645F0A),
    ("osc2_shape", 2.0, 0x7475580BD7115BCB),
    ("osc2_level", 0.7, 0x60D609BAF4EB08B4),
    ("osc2_semi", 26.0, 0x6E3DDA0D60A87945),
    ("osc2_detune", 20.0, 0x6914E00B254D090E),
    ("fm", 8.4, 0x857C3D1AEF7472CB),
    ("fm_env", 0.7, 0x3B93D385213F843F),
    ("fm_decay", 1.2589253, 0x73A3B078640D875E),
    ("noise", 0.7, 0x73C04A70D4AD3BB4),
    ("tine", 0.7, 0x8195A66187D373D4),
    ("tine_semi", 42.0, 0x0BB60BFD5BA6AADA),
    ("tine_decay", 1.2589253, 0x87CD17B36239EE5A),
    ("glide", 0.7, 0x1B73333C84EAAC7F),
    ("cutoff", 2641.357, 0xC4178FDB1146A15E),
    ("resonance", 0.7, 0xE09F5958756679C6),
    ("filter_env", 4.3999996, 0x0907AB5E1A12267B),
    ("filter_attack", 0.3883998, 0x63424E56647BE497),
    ("filter_decay", 1.022565, 0xBF1F999999637D30),
    ("filter_sustain", 0.7, 0xF182FCFFBA5C56E0),
    ("filter_release", 1.022565, 0x38A6B74C68771501),
    ("filter_key", 0.7, 0xE6D93A81FC6555E2),
    ("attack", 0.3883998, 0x8EBDA076B1156BCA),
    ("decay", 1.022565, 0x15464605994BA82D),
    ("sustain", 0.7, 0xAFF346FAAE3B6F8D),
    ("release", 1.022565, 0x083792A542907FCC),
    ("vel_tone", 0.7, 0xD0041E80A897B50F),
    ("lfo_shape", 3.0, 0xDB0C6D2E4D2A15BB),
    ("lfo_rate", 4.09026, 0x94B6B4901156F2E2),
    ("lfo_sync", 8.0, 0x7FC8E13428750E93),
    ("lfo_pitch", 8.4, 0xD1A42C29C5F75469),
    ("lfo_filter", 1.5999999, 0x02BCBD7788E62DB9),
    ("lfo_amp", 0.7, 0x7D6A3A958701D7E9),
    ("lfo_pan", 0.7, 0x374680DAB305F467),
    ("spread", 0.7, 0x1132DD8DDFDDB5B4),
    ("chorus", 0.7, 0x21EABC710AFEEAF1),
    ("chorus_rate", 1.5462474, 0x12340C919DF94449),
];

/// The value each parameter is turned to: the same recipe for all, worked
/// out from the ranges as they were when the fingerprints were recorded
/// (seven tenths of the way along, or three tenths where that is the keys'
/// own default).
fn recipe() -> Vec<(&'static str, f32)> {
    let mut list = vec![
        ("bass", 0.0),
        ("keys", 0.0),
        ("lead", 0.0),
        ("everything", 0.0),
        ("playing by hand", 0.0),
    ];
    list.extend(COMBINATIONS.iter().map(|(label, _)| (*label, 0.0)));
    let keys = track("keys");
    for (index, spec) in TRACK_TABLE[keys].kind.specs().iter().enumerate() {
        let at = |along: f32| match spec.curve {
            groovebox_core::Curve::Stepped => spec.min + ((spec.max - spec.min) * along).round(),
            groovebox_core::Curve::Exponential => spec.min * (spec.max / spec.min).powf(along),
            groovebox_core::Curve::Linear => spec.min + (spec.max - spec.min) * along,
        };
        let default = groovebox_core::params::track_default(keys, index);
        let value = if at(0.7) == default { at(0.3) } else { at(0.7) };
        list.push((spec.name, value));
    }
    list
}

#[test]
fn the_classic_synth_sounds_exactly_as_it_did() {
    if std::env::var_os("RECORD_FINGERPRINTS").is_some() {
        println!("const RECORDED: &[(&str, f32, u64)] = &[");
        for (name, value) in recipe() {
            println!(
                "    ({name:?}, {value:?}, 0x{:016X}),",
                scenario(name, value)
            );
        }
        println!("];");
        return;
    }
    assert!(RECORDED.len() > 40, "every parameter has a fingerprint");
    let mut differ = Vec::new();
    for (name, value, wanted) in RECORDED {
        if scenario(name, *value) != *wanted {
            differ.push(format!("{name} = {value}"));
        }
    }
    assert!(
        differ.is_empty(),
        "these no longer sound as they did: {}",
        differ.join(", ")
    );
}
