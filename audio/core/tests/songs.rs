//! The songs and patches that ship with the game: every file must load, stay
//! in range and make sound, and the renderer must give the same file twice.

use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::Arc;

use groovebox_core::params::{mix, track_default};
use groovebox_core::song::{Patch, Song};
use groovebox_core::{Controls, Engine, GlobalParam, Kind, Note, TRACK_TABLE, TRACKS};

const RATE: f32 = 48_000.0;

fn project() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn files(dir: &Path) -> Vec<PathBuf> {
    let mut found = Vec::new();
    for entry in std::fs::read_dir(dir).unwrap_or_else(|error| panic!("{}: {error}", dir.display()))
    {
        let path = entry.unwrap().path();
        if path.is_dir() {
            found.extend(files(&path));
        } else if path
            .extension()
            .is_some_and(|extension| extension == "json")
        {
            found.push(path);
        }
    }
    found.sort();
    found
}

fn read(path: &Path) -> String {
    std::fs::read_to_string(path).unwrap_or_else(|error| panic!("{}: {error}", path.display()))
}

fn render(controls: &Arc<Controls>, frames: usize) -> Vec<[f32; 2]> {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
    out
}

fn rms(frames: &[[f32; 2]]) -> f32 {
    let sum: f32 = frames
        .iter()
        .map(|frame| frame[0] * frame[0] + frame[1] * frame[1])
        .sum();
    (sum / (frames.len() * 2) as f32).sqrt()
}

fn peak(frames: &[[f32; 2]]) -> f32 {
    frames
        .iter()
        .flatten()
        .map(|sample| sample.abs())
        .fold(0.0, f32::max)
}

#[test]
fn every_song_renders_in_range_and_audibly_on_each_track_it_uses() {
    let songs = files(&project().join("songs"));
    let names: Vec<_> = songs
        .iter()
        .map(|path| path.file_name().unwrap().to_str().unwrap())
        .collect();
    for wanted in ["empty.json", "starter.json", "lofi.json"] {
        assert!(names.contains(&wanted), "songs/{wanted} is missing");
    }

    for path in &songs {
        let name = path.file_name().unwrap().to_str().unwrap();
        let song = Song::parse(&read(path)).unwrap_or_else(|error| panic!("{name}: {error}"));
        assert!(!song.name.is_empty(), "{name}: a song needs a name");
        let load = || {
            let controls = Arc::new(Controls::new());
            song.apply(&controls);
            controls.set_playing(true);
            controls
        };
        // Twice round the pattern.
        let step_frames = f64::from(RATE) * 60.0 / f64::from(song.tempo) / 4.0;
        let frames = (step_frames * song.length as f64 * 2.0) as usize;

        let mix = render(&load(), frames);
        assert!(
            mix.iter().flatten().all(|sample| sample.is_finite()),
            "{name}"
        );
        let loudest = peak(&mix);
        // Well clear of the soft ceiling, so the mix is not being squashed
        // by it.
        assert!(loudest <= 0.9, "{name}: the mix peaks at {loudest}");

        let mut used = 0;
        for entry in &song.tracks {
            let id = TRACK_TABLE[entry.track].id;
            if entry.notes.is_empty() {
                continue;
            }
            used += 1;
            let controls = load();
            controls.set_global(GlobalParam::TapeHiss, 0.0);
            controls.set_global(GlobalParam::TapeCrackle, 0.0);
            for track in 0..TRACKS {
                if track != entry.track {
                    controls.set_track_param(track, mix::LEVEL, 0.0);
                }
            }
            let stem = render(&controls, frames);
            let (level, loudest) = (rms(&stem), peak(&stem));
            assert!(
                level > 0.002,
                "{name}: {id} is too quiet to hear: rms {level}"
            );
            assert!(
                loudest > 0.02,
                "{name}: {id} is too quiet to hear: peak {loudest}"
            );
            assert!(loudest < 0.9, "{name}: {id} alone peaks at {loudest}");
        }
        if name == "empty.json" {
            assert_eq!(used, 0, "the empty song has no notes");
            assert_eq!(loudest, 0.0, "and is silent");
        } else {
            assert!(loudest > 0.2, "{name}: the mix is too quiet: {loudest}");
        }
        if name == "lofi.json" {
            assert_eq!(used, TRACKS, "the lo-fi song uses every track");
            assert_eq!(song.length, 64);
            assert!((70.0..=85.0).contains(&song.tempo));
            assert!(song.swing > 0.0);
        }
    }
}

#[test]
fn every_patch_is_complete_and_makes_a_sound() {
    let patches = files(&project().join("patches"));
    let mut kinds_seen = Vec::new();
    for path in &patches {
        let name = path
            .strip_prefix(project().join("patches"))
            .unwrap()
            .display()
            .to_string();
        let patch = Patch::parse(&read(path)).unwrap_or_else(|error| panic!("{name}: {error}"));
        assert_eq!(
            path.parent().unwrap().file_name().unwrap().to_str(),
            Some(patch.kind.name()),
            "{name}: a patch lives in the folder of its kind"
        );
        kinds_seen.push(patch.kind);

        // A patch sets everything about the sound, so choosing one never
        // leaves part of the last one behind. Where a track sits in the mix
        // (pan, ducking) is the song's business.
        for (index, spec) in patch.kind.specs().iter().enumerate() {
            let listed = patch.params.iter().any(|(param, _)| *param == index);
            let song_owned = index == mix::PAN || index == mix::DUCK;
            assert_eq!(listed, !song_owned, "{name}: {}", spec.name);
        }

        let track = TRACK_TABLE
            .iter()
            .position(|track| track.kind == patch.kind)
            .unwrap();
        let controls = Arc::new(Controls::new());
        patch.apply(&controls, track).unwrap();
        controls.set_step_notes(track, 0, &[Note::new(48, 100, 4), Note::new(55, 100, 4)]);
        controls.set_playing(true);
        let sound = render(&controls, RATE as usize);
        assert!(
            sound.iter().flatten().all(|sample| sample.is_finite()),
            "{name}"
        );
        let (level, loudest) = (rms(&sound[..12_000]), peak(&sound));
        assert!(level > 0.002, "{name} is too quiet: rms {level}");
        assert!(loudest > 0.05, "{name} is too quiet: peak {loudest}");
        assert!(loudest < 0.9, "{name} is too loud: peak {loudest}");
    }
    for kind in Kind::ALL {
        let count = kinds_seen.iter().filter(|seen| **seen == kind).count();
        assert!(
            count >= 2,
            "there should be at least two {} patches",
            kind.name()
        );
    }
}

#[test]
fn each_track_starts_with_the_sound_of_a_patch() {
    // The engine's own defaults are these patches, so a track that nothing
    // has been loaded onto already has a name for its sound.
    let starting = [
        "kick/punchy-kick.json",
        "snare/snappy-snare.json",
        "hat/closed-hat.json",
        "synth/pluck-bass.json",
        "synth/dusty-keys.json",
        "synth/bright-pluck.json",
    ];
    for (track, file) in starting.iter().enumerate() {
        let patch = Patch::parse(&read(&project().join("patches").join(file))).unwrap();
        assert_eq!(patch.kind, TRACK_TABLE[track].kind, "{file}");
        for (param, value) in &patch.params {
            let name = patch.kind.specs()[*param].name;
            assert_eq!(*value, track_default(track, *param), "{file}: {name}");
        }
    }
}

#[test]
fn the_renderer_gives_the_same_file_twice() {
    let out_dir = Path::new(env!("CARGO_TARGET_TMPDIR"));
    let song = out_dir.join("chancy.json");
    std::fs::write(
        &song,
        r#"{"format": 1, "name": "Chancy", "tempo": 140, "length": 16,
            "params": {"tape_hiss": 0.5, "tape_crackle": 1.0, "tape_wow": 0.5},
            "tracks": [
              {"id": "hat", "notes": [[0,60,100,1,50],[2,60,100,1,50],[4,60,100,1,50],[6,60,100,1,50],
                                      [8,60,100,1,50],[10,60,100,1,50],[12,60,100,1,50],[14,60,100,1,50]]},
              {"id": "keys", "notes": [[0,60,100,4,70],[0,64,100,4,30],[8,67,100,4,50]]}
            ]}"#,
    )
    .unwrap();
    let render = |name: &str, seed: Option<&str>| {
        let out = out_dir.join(name);
        let mut command = Command::new(env!("CARGO_BIN_EXE_groovebox-render"));
        command.arg("--song").arg(&song).arg("--out").arg(&out);
        command.args(["--rate", "16000", "--bars", "8", "--no-stats"]);
        if let Some(seed) = seed {
            command.args(["--seed", seed]);
        }
        let output = command.output().unwrap();
        assert!(
            output.status.success(),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        std::fs::read(&out).unwrap()
    };
    let first = render("first.wav", None);
    assert!(first.len() > 100_000);
    assert!(
        first == render("second.wav", None),
        "two renders of one song differ"
    );
    assert!(
        first == render("third.wav", Some("12648430")),
        "the default seed is 0xC0FFEE"
    );
    assert!(
        first != render("fourth.wav", Some("5")),
        "another seed plays it differently"
    );

    // An unknown parameter is an error, not something to ignore.
    let broken = out_dir.join("broken.json");
    std::fs::write(&broken, r#"{"format": 1, "params": {"cutof": 500}}"#).unwrap();
    let output = Command::new(env!("CARGO_BIN_EXE_groovebox-render"))
        .arg("--song")
        .arg(&broken)
        .arg("--out")
        .arg(out_dir.join("broken.wav"))
        .output()
        .unwrap();
    assert!(!output.status.success());
    assert!(String::from_utf8_lossy(&output.stderr).contains("cutof"));
}
