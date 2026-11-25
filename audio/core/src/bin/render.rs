//! Renders the engine to a WAV file without any audio device, so the result
//! can be inspected (or listened to) outside the game. Use through
//! `tools/render.sh`.

use std::fs::File;
use std::io::BufWriter;
use std::process::ExitCode;
use std::sync::Arc;
use std::time::Instant;

use groovebox_core::{Controls, Engine, Param, STEPS, Track, wav};

const USAGE: &str = "\
usage: groovebox-render --out FILE [options]

  --out FILE      where to write the WAV (required)
  --bars N        length in bars (default 4)
  --bpm N         tempo (default 120)
  --rate N        sample rate in Hz (default 48000)
  --cutoff HZ     master filter cutoff (default: fully open)
  --sweep         sweep the master filter from closed to open instead
  --resonance N   master filter resonance, 0 to 1 (default 0.2)
  --hold BAR      hold the stutter effect for that bar (the first bar is 1)
  --solo TRACK    silence every track but one: kick, snare, hat, bass or lead
";

/// Frames per render call. Godot hands the engine blocks of about this size.
const BLOCK: usize = 512;
const SWEEP_FROM_HZ: f32 = 150.0;
const SWEEP_TO_HZ: f32 = 16_000.0;

struct Options {
    out: String,
    bars: u32,
    bpm: f32,
    rate: u32,
    cutoff: Option<f32>,
    sweep: bool,
    resonance: f32,
    hold: Option<u32>,
    solo: Option<Track>,
}

fn parse_args() -> Result<Options, String> {
    let mut options = Options {
        out: String::new(),
        bars: 4,
        bpm: 120.0,
        rate: 48_000,
        cutoff: None,
        sweep: false,
        resonance: 0.2,
        hold: None,
        solo: None,
    };
    let mut args = std::env::args().skip(1);
    while let Some(flag) = args.next() {
        if flag == "--sweep" {
            options.sweep = true;
            continue;
        }
        let mut value = || args.next().ok_or(format!("{flag} needs a value"));
        let bad = |what: &str| format!("{flag}: {what}");
        match flag.as_str() {
            "--out" => options.out = value()?,
            "--bars" => options.bars = value()?.parse().map_err(|_| bad("not a whole number"))?,
            "--bpm" => options.bpm = value()?.parse().map_err(|_| bad("not a number"))?,
            "--rate" => options.rate = value()?.parse().map_err(|_| bad("not a whole number"))?,
            "--cutoff" => {
                options.cutoff = Some(value()?.parse().map_err(|_| bad("not a number"))?);
            }
            "--resonance" => {
                options.resonance = value()?.parse().map_err(|_| bad("not a number"))?;
            }
            "--hold" => {
                options.hold = Some(value()?.parse().map_err(|_| bad("not a whole number"))?);
            }
            "--solo" => {
                let name = value()?;
                let track = Track::ALL
                    .into_iter()
                    .find(|track| track.level_param().name() == format!("{name}_level"));
                options.solo = Some(track.ok_or(bad("not a track"))?);
            }
            _ => return Err(format!("unknown option {flag}")),
        }
    }
    if options.out.is_empty() {
        return Err("--out is required".into());
    }
    if options.bars == 0 || options.rate < 8_000 || !(20.0..=300.0).contains(&options.bpm) {
        return Err("--bars must be at least 1, --rate at least 8000, --bpm 20 to 300".into());
    }
    Ok(options)
}

/// The loop the game starts with (`Song.starter()` in `src/music/song.gd`),
/// so a render shows what a player hears first. Notes are MIDI numbers in
/// A minor pentatonic.
fn load_demo_pattern(controls: &Controls) {
    const BASS: [(usize, u8); 6] = [(0, 33), (3, 33), (6, 38), (8, 33), (11, 33), (14, 40)];
    const LEAD: [(usize, u8); 6] = [(0, 64), (2, 69), (5, 67), (8, 64), (10, 72), (13, 69)];
    for step in 0..STEPS {
        controls.set_step(Track::Kick, step, (step % 4 == 0).then_some(0));
        controls.set_step(Track::Snare, step, (step % 8 == 4).then_some(0));
        controls.set_step(Track::Hat, step, (step % 4 == 2).then_some(0));
    }
    for (step, note) in BASS {
        controls.set_step(Track::Bass, step, Some(note));
    }
    for (step, note) in LEAD {
        controls.set_step(Track::Lead, step, Some(note));
    }
}

fn main() -> ExitCode {
    let options = match parse_args() {
        Ok(options) => options,
        Err(message) => {
            eprintln!("{message}\n\n{USAGE}");
            return ExitCode::FAILURE;
        }
    };

    let controls = Arc::new(Controls::new());
    load_demo_pattern(&controls);
    controls.set_tempo(options.bpm);
    controls.set_param(Param::Resonance, options.resonance);
    if let Some(cutoff) = options.cutoff {
        controls.set_param(Param::Cutoff, cutoff);
    }
    if let Some(solo) = options.solo {
        for track in Track::ALL {
            if track != solo {
                controls.set_param(track.level_param(), 0.0);
            }
        }
    }
    controls.set_playing(true);

    let seconds = f64::from(options.bars) * 4.0 * 60.0 / f64::from(options.bpm);
    let total = (seconds * f64::from(options.rate)).round() as usize;
    let mut frames = vec![[0.0_f32; 2]; total];
    let mut engine = Engine::new(options.rate as f32, Arc::clone(&controls));

    let started = Instant::now();
    let mut done = 0;
    let bar_frames = total as f64 / f64::from(options.bars);
    for block in frames.chunks_mut(BLOCK) {
        if options.sweep {
            // Exponential, the way a cutoff knob feels even.
            let progress = done as f32 / total as f32;
            let hz = SWEEP_FROM_HZ * (SWEEP_TO_HZ / SWEEP_FROM_HZ).powf(progress);
            controls.set_param(Param::Cutoff, hz);
        }
        if let Some(bar) = options.hold {
            let now = (done as f64 / bar_frames) as u32 + 1;
            controls.set_param(Param::Fx, if now == bar { 1.0 } else { 0.0 });
        }
        engine.render(block);
        done += block.len();
    }
    let elapsed = started.elapsed().as_secs_f64();

    let written = File::create(&options.out)
        .and_then(|file| wav::write(BufWriter::new(file), options.rate, &frames));
    if let Err(error) = written {
        eprintln!("could not write {}: {error}", options.out);
        return ExitCode::FAILURE;
    }

    let peak = frames
        .iter()
        .map(|frame| frame[0].abs().max(frame[1].abs()))
        .fold(0.0, f32::max);
    println!(
        "rendered {seconds:.2} s of audio in {:.2} ms ({:.0}x real time, {:.3} ms per second of audio), peak {peak:.3}",
        elapsed * 1000.0,
        seconds / elapsed,
        elapsed * 1000.0 / seconds,
    );
    ExitCode::SUCCESS
}
