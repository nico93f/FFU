//! The songs, patches and kits that ship with the game: every file must
//! load, stay in range and make sound, and the renderer must give the same
//! file twice.

use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::Arc;

use groovebox_core::params::{mix, track_default};
use groovebox_core::song::{Kit, Patch, Song};
use groovebox_core::{
    Controls, DRUM_TRACKS, Engine, GlobalParam, Kind, Note, SETS, TRACK_TABLE, TRACKS,
};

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
            for id in ["kick", "snare", "hat", "bass", "keys", "lead"] {
                let entry = song
                    .tracks
                    .iter()
                    .find(|entry| TRACK_TABLE[entry.track].id == id);
                assert!(
                    entry.is_some_and(|entry| !entry.notes.is_empty()),
                    "the lo-fi song uses its {id}"
                );
            }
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
            let song_owned = mix::SONG_OWNED.contains(&spec.name);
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
        "clap/tight-clap.json",
        "hat/closed-hat.json",
        "open_hat/open-hat.json",
        "tom/punchy-tom.json",
        "perc/conga.json",
        "cymbal/crash.json",
        // The second cymbal (iteration 16, package D) is a ride.
        "cymbal/ride.json",
        "synth/pluck-bass.json",
        "synth/dusty-keys.json",
        "synth/bright-pluck.json",
    ];
    assert_eq!(starting.len() * SETS, TRACKS);
    // Every set: the other sets' tracks start as their twins in the first.
    for (track, file) in starting.iter().cycle().take(TRACKS).enumerate() {
        let patch = Patch::parse(&read(&project().join("patches").join(file))).unwrap();
        assert_eq!(patch.kind, TRACK_TABLE[track].kind, "{file}");
        for (param, value) in &patch.params {
            let name = patch.kind.specs()[*param].name;
            assert_eq!(*value, track_default(track, *param), "{file}: {name}");
        }
    }
}

fn library() -> Vec<Patch> {
    files(&project().join("patches"))
        .iter()
        .map(|path| Patch::parse(&read(path)).unwrap())
        .collect()
}

#[test]
fn every_kit_gives_all_nine_drums_a_sound_that_is_heard() {
    let library = library();
    let mut names = Vec::new();
    for path in files(&project().join("kits")) {
        let file = path.file_name().unwrap().to_str().unwrap().to_string();
        let kit = Kit::parse(&read(&path)).unwrap_or_else(|error| panic!("{file}: {error}"));
        names.push(kit.name.clone());
        // The nine drums, each once, in the tracks' own order.
        let tracks: Vec<usize> = kit.patches.iter().map(|(track, _)| *track).collect();
        assert_eq!(tracks, (0..DRUM_TRACKS).collect::<Vec<_>>(), "{file}");

        let controls = Arc::new(Controls::new());
        // Start from something else, to see that the kit sets everything.
        for (track, info) in TRACK_TABLE.iter().enumerate().take(DRUM_TRACKS) {
            let specs = info.kind.specs();
            for (param, spec) in specs.iter().enumerate().skip(mix::COUNT) {
                controls.set_track_param(track, param, spec.min);
            }
        }
        kit.apply(&controls, &library)
            .unwrap_or_else(|error| panic!("{file}: {error}"));
        for (track, wanted) in &kit.patches {
            let kind = TRACK_TABLE[*track].kind;
            let patch = library
                .iter()
                .find(|patch| patch.kind == kind && patch.name == *wanted)
                .unwrap();
            for (param, value) in &patch.params {
                assert_eq!(controls.track_param(*track, *param), Some(*value));
            }
        }

        // One drum after the other, two beats apart: each is heard.
        controls.set_global(GlobalParam::Length, 80.0);
        for track in 0..DRUM_TRACKS {
            controls.set_step_notes(track, track * 8, &[Note::new(60, 110, 1)]);
        }
        controls.set_playing(true);
        let sound = render(&controls, 80 * 6_000);
        for track in 0..DRUM_TRACKS {
            let hit = &sound[track * 48_000..track * 48_000 + 12_000];
            let id = TRACK_TABLE[track].id;
            assert!(peak(hit) > 0.04, "{file}: {id} peaks at {}", peak(hit));
            assert!(peak(hit) < 0.7, "{file}: {id} peaks at {}", peak(hit));
        }
        // Every drum at once, as hard as it can be hit: the soft ceiling
        // holds.
        for track in 0..DRUM_TRACKS {
            controls.set_step_notes(track, 0, &[Note::new(60, 127, 1)]);
        }
        let together = render(&controls, 24_000);
        assert!(peak(&together) < 1.0, "{file}: {}", peak(&together));
    }
    for wanted in ["Dusty", "Punchy"] {
        assert!(names.iter().any(|name| name == wanted), "the {wanted} kit");
    }

    // The punchy kit is the sounds the engine starts with.
    let punchy = Kit::parse(&read(&project().join("kits/punchy.json"))).unwrap();
    let controls = Controls::new();
    punchy.apply(&controls, &library).unwrap();
    let fresh = Controls::new();
    for (track, info) in TRACK_TABLE.iter().enumerate() {
        for param in 0..info.kind.specs().len() {
            assert_eq!(
                controls.track_param(track, param),
                fresh.track_param(track, param)
            );
        }
    }
}

#[test]
fn a_song_with_feel_is_read_and_played_as_written() {
    // The same file the game's tests load and save: see
    // tests/test_song.gd. It uses everything iteration 3 added to a song
    // file: nudged and repeated notes, and a track's swing, offset and
    // mute.
    let text = read(&project().join("tests/data/feel.json"));
    let song = Song::parse(&text).unwrap();
    let notes = |id: &str| {
        let entry = song
            .tracks
            .iter()
            .find(|entry| TRACK_TABLE[entry.track].id == id)
            .unwrap_or_else(|| panic!("the song has no {id}"));
        entry.notes.clone()
    };
    assert!(notes("hat").iter().any(|note| note.note.nudge != 0));
    assert!(notes("snare").iter().any(|note| note.note.repeat > 1));
    assert!(
        notes("tom")
            .iter()
            .any(|note| note.note.nudge < 0 && note.note.repeat > 1)
    );
    assert!(notes("keys").iter().any(|note| note.note.nudge != 0));

    let load = || {
        let controls = Arc::new(Controls::new());
        song.apply(&controls);
        controls.set_playing(true);
        controls
    };
    let controls = load();
    let named = |id: &str, name: &str| {
        let track = TRACK_TABLE.iter().position(|track| track.id == id).unwrap();
        controls.track_param_named(track, name).unwrap()
    };
    assert!(named("hat", "swing") != 0.0);
    assert!(named("snare", "offset") > 0.0);
    assert_eq!(named("perc", "mute"), 1.0);

    let frames = 2 * 16 * 6_000;
    let first = render(&controls, frames);
    assert!(first == render(&load(), frames), "it plays the same twice");
    assert!(peak(&first) > 0.2 && peak(&first) < 0.9);

    // The feel is heard: the same song with its nudges, repeats and track
    // settings taken out plays differently.
    let plain = load();
    for entry in &song.tracks {
        for note in &entry.notes {
            let straight = note.note.with_nudge(0).with_repeat(1);
            plain.set_step_notes(entry.track, note.step, &[straight]);
        }
    }
    assert!(first != render(&plain, frames));
    let unmuted = load();
    let perc = TRACK_TABLE
        .iter()
        .position(|track| track.id == "perc")
        .unwrap();
    unmuted.set_track_param(perc, mix::MUTE, 0.0);
    assert!(first != render(&unmuted, frames));
    let level = load();
    level.set_track_param(perc, mix::LEVEL, 0.0);
    assert!(first == render(&level, frames), "the muted track is silent");
}

#[test]
fn the_renderer_plays_a_song_of_sections_the_same_every_time() {
    let out_dir = Path::new(env!("CARGO_TARGET_TMPDIR"));
    let song = project().join("tests/data/sections.json");
    let run = |name: &str, extra: &[&str]| {
        let out = out_dir.join(name);
        let output = Command::new(env!("CARGO_BIN_EXE_groovebox-render"))
            .arg("--song")
            .arg(&song)
            .arg("--out")
            .arg(&out)
            .args(["--rate", "16000", "--no-stats"])
            .args(extra)
            .output()
            .unwrap();
        let said = String::from_utf8_lossy(&output.stdout).to_string();
        assert!(
            output.status.success(),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        (std::fs::read(&out).unwrap(), said)
    };
    let (first, said) = run("sections.wav", &[]);
    for (section, bar) in [(1, 1), (2, 5), (3, 9), (4, 13)] {
        let line = format!("section {section} came in on bar {bar}");
        assert!(said.contains(&line), "{line}:\n{said}");
    }
    assert!(said.contains("rendered 14 bars"), "{said}");
    assert!(first == run("sections-again.wav", &[]).0);
    // Two more engines on its clock play it the same, whichever way round
    // they are mixed.
    for order in [
        &["--engines", "3"][..],
        &["--engines", "3", "--follower-first"],
    ] {
        let (output, said) = run("engines.wav", order);
        assert!(output == first, "{order:?}");
        assert!(said.contains("sample for sample"), "{order:?}: {said}");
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
              {"id": "keys", "notes": [[0,60,100,4,70],[0,64,100,4,30],[8,67,100,4,50]]},
              {"id": "tom", "params": {"offset": 0.2, "swing": 0.5},
               "notes": [[3,60,100,1,50,-30,3],[11,60,90,1,100,40]]}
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

    // A kit changes the drums, and a fill is played the same every time.
    let with = |name: &str, extra: &[&str]| {
        let out = out_dir.join(name);
        let mut command = Command::new(env!("CARGO_BIN_EXE_groovebox-render"));
        command.arg("--song").arg(&song).arg("--out").arg(&out);
        command.args(["--rate", "16000", "--bars", "8", "--no-stats"]);
        command.args(extra);
        let output = command.output().unwrap();
        assert!(
            output.status.success(),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        std::fs::read(&out).unwrap()
    };
    let kit = project().join("kits/dusty.json");
    let dusty = with("dusty.wav", &["--kit", kit.to_str().unwrap()]);
    assert!(dusty != first, "the kit is heard");
    assert!(dusty == with("dusty-again.wav", &["--kit", kit.to_str().unwrap()]));
    let filled = with("filled.wav", &["--fill", "2", "--fill", "7"]);
    assert!(filled != first, "the fill is heard");
    assert!(filled == with("filled-again.wav", &["--fill", "2", "--fill", "7"]));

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
