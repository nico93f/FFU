//! Renders a song file to a WAV file without any audio device, and prints
//! numbers to judge the mix by. Use through `tools/render.sh`.

use std::f32::consts::TAU;
use std::fs::File;
use std::io::BufWriter;
use std::path::Path;
use std::process::ExitCode;
use std::sync::Arc;
use std::time::Instant;

use groovebox_core::song::{Kit, Patch, Section, Song, Structure};
use groovebox_core::{
    Controls, Engine, GlobalParam, HandoverId, HandoverState, Kind, ParamSpec, STEPS_PER_BAR,
    TRACK_TABLE, TRACKS, track_param_index, wav,
};

const USAGE: &str = "\
usage: groovebox-render --song FILE --out FILE [options]
       groovebox-render --describe

  --song FILE         the song to render (required). A song of sections
                      (format 2) plays from its top to its end; a song of
                      one loop may list \"sections\" of its own: see below
  --out FILE          where to write the WAV (required)
  --bars N            length in bars (default: the song's length, at least 4;
                      a song with sections: all of them, to its end)
  --tail SECONDS      then stop the song and keep rendering while it rings out
  --rate N            sample rate in Hz (default 48000)
  --seed N            seed for notes with a chance below 100 (default: the engine's)
  --bpm N             override the song's tempo
  --set NAME=VALUE    override a global parameter, or TRACK.NAME=VALUE for a
                      track's (repeatable), e.g. --set swing=0.6 --set keys.level=0.2
  --patch TRACK=FILE  put a patch file on a track (repeatable)
  --kit FILE          put a kit on the drums; its patches are looked for in the
                      patches folder next to the folder the kit is in
  --solo TRACK        silence every other track (repeatable)
  --mute TRACK        silence a track (repeatable)
  --cutoff HZ         master filter cutoff, same as --set cutoff=HZ
  --resonance N       master filter resonance, same as --set resonance=N
  --sweep             sweep the master filter from closed to open instead
  --hold BAR          hold the stutter effect for that bar (the first bar is 1)
  --press NAME=FROM:TO[:VALUE]
                      hold a global parameter at VALUE (default 1) from bar
                      FROM until bar TO, then put it back (repeatable; bars
                      count from 1 and may be fractions: 2.5 is half way
                      through the second), e.g. --press slow=2:3 --press gate=3:4
  --fill BAR          hold the fill through that bar (repeatable)
  --no-stats          skip the per-track numbers (they render the song once per track)
  --engines N         render N engines at once, the others following the first's
                      clock, each playing the song, to measure what they cost
                      together; says whether they came out the same
  --follower-first    with --engines, render the followers before the leader in
                      each block (the other order a host may mix them in)
  --describe          print every parameter of the engine as Markdown tables
  --describe-json     the same as JSON, in the shape of GrooveboxStream.describe()
  --wavetables DIR    draw every wavetable's frames as SVG pictures into DIR: one
                      per table (NAME.svg) and all of them on one sheet
                      (wavetables.svg), the first frame in front

A track entry may have a \"length\" of its own, in steps: it loops that many from
the top of the song, and the song is as long as its longest track.

A song of sections (\"format\": 2) is the game's: its top-level tracks have the
sound, and each of its \"sections\" its own patterns, bars, mutes and changes
over time, played in the order of its \"arrangement\" (see
docs/specs/11-song-structure.md). It is rendered from its top to its end,
and its sections are listed with the time each starts.

Sections of a song of one loop (\"format\": 1): it may list \"sections\", each
played for some bars, one after the other. The song's own tracks and settings are where it starts; each
section changes some of them on the bar line it starts on, as a cartridge
poured into an instrument would, and the rest plays on:

  \"sections\": [
    {\"bars\": 4},
    {\"bars\": 4, \"tracks\": [{\"id\": \"kick\", \"length\": 16, \"params\": {...},
                              \"notes\": [...]}],
     \"tempo\": 122, \"swing\": 0.1, \"params\": {\"cutoff\": 6000}},
    {\"bars\": 8, \"from\": \"house.json\", \"take\": [\"drums\", \"bass\", \"tempo\"],
     \"restart\": false}
  ]

A track a section lists is replaced whole, like a cartridge: its notes, its
length and every parameter (those it does not list are the engine's
defaults). \"from\" takes whole tracks from another song file in the same
folder, as \"take\" lists them: track ids, \"drums\", \"synths\", \"tempo\",
\"swing\". Every section starts the song from its top (each track's loop starts
again on its bar line) unless it says \"restart\": false.
";

/// Frames per render call. Godot hands the engine blocks of about this size.
const BLOCK: usize = 512;
const SWEEP_FROM_HZ: f32 = 150.0;
const SWEEP_TO_HZ: f32 = 16_000.0;
const FFT: usize = 4096;
/// Stereo width is also measured above this, where the bass no longer
/// decides it.
const WIDTH_ABOVE_HZ: f32 = 300.0;

struct Options {
    song: String,
    out: String,
    bars: Option<u32>,
    tail: f64,
    rate: u32,
    seed: Option<u32>,
    bpm: Option<f32>,
    sets: Vec<(String, f32)>,
    patches: Vec<(String, String)>,
    kit: Option<String>,
    solo: Vec<usize>,
    mute: Vec<usize>,
    sweep: bool,
    hold: Option<u32>,
    fills: Vec<u32>,
    presses: Vec<Press>,
    stats: bool,
    engines: usize,
    follower_first: bool,
    describe: bool,
    describe_json: bool,
    wavetables: Option<String>,
}

/// A parameter held for a stretch of the render (`--press`).
struct Press {
    param: GlobalParam,
    from: f64,
    to: f64,
    value: f32,
}

impl Press {
    fn parse(text: &str) -> Result<Press, String> {
        let bad = || format!("--press {text}: expected NAME=FROM:TO or NAME=FROM:TO:VALUE");
        let (name, range) = text.split_once('=').ok_or_else(bad)?;
        let param = GlobalParam::from_name(name).ok_or(format!(
            "--press {text}: there is no global parameter \"{name}\""
        ))?;
        let numbers: Vec<f64> = range
            .split(':')
            .map(|part| part.parse::<f64>().map_err(|_| bad()))
            .collect::<Result<_, _>>()?;
        let (from, to, value) = match numbers[..] {
            [from, to] => (from, to, 1.0),
            [from, to, value] => (from, to, value as f32),
            _ => return Err(bad()),
        };
        if from < 1.0 || to <= from {
            return Err(format!(
                "--press {text}: bars start at 1 and TO comes after FROM"
            ));
        }
        Ok(Press {
            param,
            from,
            to,
            value,
        })
    }
}

fn parse_args() -> Result<Options, String> {
    let mut options = Options {
        song: String::new(),
        out: String::new(),
        bars: None,
        tail: 0.0,
        rate: 48_000,
        seed: None,
        bpm: None,
        sets: Vec::new(),
        patches: Vec::new(),
        kit: None,
        solo: Vec::new(),
        mute: Vec::new(),
        sweep: false,
        hold: None,
        fills: Vec::new(),
        presses: Vec::new(),
        stats: true,
        engines: 1,
        follower_first: false,
        describe: false,
        describe_json: false,
        wavetables: None,
    };
    let mut args = std::env::args().skip(1);
    while let Some(flag) = args.next() {
        match flag.as_str() {
            "--sweep" => {
                options.sweep = true;
                continue;
            }
            "--follower-first" => {
                options.follower_first = true;
                continue;
            }
            "--no-stats" => {
                options.stats = false;
                continue;
            }
            "--describe" => {
                options.describe = true;
                continue;
            }
            "--describe-json" => {
                options.describe_json = true;
                continue;
            }
            "-h" | "--help" => {
                print!("{USAGE}");
                std::process::exit(0);
            }
            _ => {}
        }
        let value = args.next().ok_or(format!("{flag} needs a value"))?;
        let bad = |what: &str| format!("{flag} {value}: {what}");
        let number = || value.parse::<f32>().map_err(|_| bad("not a number"));
        let whole = || value.parse::<u32>().map_err(|_| bad("not a whole number"));
        let track = || {
            TRACK_TABLE
                .iter()
                .position(|track| track.id == value)
                .ok_or(bad("not a track"))
        };
        let pair = || {
            value
                .split_once('=')
                .map(|(name, value)| (name.to_string(), value.to_string()))
                .ok_or(bad("expected NAME=VALUE"))
        };
        match flag.as_str() {
            "--song" => options.song = value.clone(),
            "--out" => options.out = value.clone(),
            "--bars" => options.bars = Some(whole()?),
            "--tail" => options.tail = f64::from(number()?),
            "--rate" => options.rate = whole()?,
            "--seed" => options.seed = Some(whole()?),
            "--bpm" => options.bpm = Some(number()?),
            "--cutoff" => options.sets.push(("cutoff".into(), number()?)),
            "--resonance" => options.sets.push(("resonance".into(), number()?)),
            "--hold" => options.hold = Some(whole()?),
            "--fill" => options.fills.push(whole()?),
            "--engines" => options.engines = whole()?.clamp(1, 64) as usize,
            "--press" => options.presses.push(Press::parse(&value)?),
            "--kit" => options.kit = Some(value.clone()),
            "--solo" => options.solo.push(track()?),
            "--mute" => options.mute.push(track()?),
            "--patch" => options.patches.push(pair()?),
            "--wavetables" => options.wavetables = Some(value.clone()),
            "--set" => {
                let (name, number) = pair()?;
                let number = number.parse().map_err(|_| bad("not a number"))?;
                options.sets.push((name, number));
            }
            _ => return Err(format!("unknown option {flag}")),
        }
    }
    if options.describe || options.describe_json || options.wavetables.is_some() {
        return Ok(options);
    }
    if options.song.is_empty() || options.out.is_empty() {
        return Err("--song and --out are required".into());
    }
    if options.bars == Some(0) || options.rate < 8_000 || options.tail < 0.0 {
        return Err("--bars must be at least 1, --rate at least 8000, --tail not negative".into());
    }
    Ok(options)
}

/// Sets a parameter by the name used on the command line. Unlike the engine,
/// it refuses a value outside the range rather than clamping it.
fn set_param(controls: &Controls, name: &str, value: f32) -> Result<(), String> {
    let check = |spec: &ParamSpec| {
        if spec.clamp(value) == value {
            Ok(())
        } else {
            Err(format!(
                "{name}={value} is outside {} to {}",
                spec.min, spec.max
            ))
        }
    };
    if let Some((track_id, param)) = name.split_once('.') {
        let track = TRACK_TABLE
            .iter()
            .position(|track| track.id == track_id)
            .ok_or(format!("{name}: there is no track \"{track_id}\""))?;
        let index = track_param_index(track, param)
            .ok_or(format!("{name}: {track_id} has no parameter \"{param}\""))?;
        check(&TRACK_TABLE[track].kind.specs()[index])?;
        controls.set_track_param(track, index, value);
    } else {
        let param = GlobalParam::from_name(name)
            .ok_or(format!("there is no global parameter \"{name}\""))?;
        check(param.spec())?;
        controls.set_global(param, value);
    }
    Ok(())
}

/// The song as the options ask for it, loaded into fresh controls.
fn load(options: &Options) -> Result<(Song, Arc<Controls>), String> {
    let read =
        |path: &str| std::fs::read_to_string(path).map_err(|error| format!("{path}: {error}"));
    let mut song =
        Song::parse(&read(&options.song)?).map_err(|error| format!("{}: {error}", options.song))?;
    let folder = Path::new(&options.song).parent().unwrap_or(Path::new("."));
    for (number, section) in song.sections.iter_mut().enumerate() {
        if let Some(from) = section.from.clone() {
            let path = folder.join(&from);
            let path = path.to_string_lossy();
            let other = Song::parse(&read(&path)?).map_err(|error| format!("{path}: {error}"))?;
            section
                .take_from(&other)
                .map_err(|error| format!("section {}: {error}", number + 1))?;
        }
    }
    let controls = Arc::new(Controls::new());
    song.apply(&controls);
    if let Some(path) = &options.kit {
        let kit = Kit::parse(&read(path)?).map_err(|error| format!("{path}: {error}"))?;
        kit.apply(&controls, &patches_beside(Path::new(path))?)?;
    }
    for (track_id, path) in &options.patches {
        let track = TRACK_TABLE
            .iter()
            .position(|track| track.id == track_id)
            .ok_or(format!("--patch: there is no track \"{track_id}\""))?;
        let patch = Patch::parse(&read(path)?).map_err(|error| format!("{path}: {error}"))?;
        patch.apply(&controls, track)?;
    }
    if let Some(bpm) = options.bpm {
        set_param(&controls, "tempo", bpm)?;
    }
    for (name, value) in &options.sets {
        set_param(&controls, name, *value)?;
    }
    if let Some(seed) = options.seed {
        controls.set_seed(seed);
    }
    Ok((song, controls))
}

/// Every patch in the `patches` folder that sits next to the folder a kit
/// file is in.
fn patches_beside(kit: &Path) -> Result<Vec<Patch>, String> {
    let kits = kit.parent().unwrap_or(Path::new("."));
    let root = kits.join("..").join("patches");
    let list = |dir: &Path| {
        std::fs::read_dir(dir)
            .map_err(|error| format!("{}: {error}", dir.display()))
            .map(|entries| {
                entries
                    .flatten()
                    .map(|entry| entry.path())
                    .collect::<Vec<_>>()
            })
    };
    let mut patches = Vec::new();
    for dir in list(&root)? {
        if !dir.is_dir() {
            continue;
        }
        for file in list(&dir)? {
            if file
                .extension()
                .is_some_and(|extension| extension == "json")
            {
                let text = std::fs::read_to_string(&file)
                    .map_err(|error| format!("{}: {error}", file.display()))?;
                let patch =
                    Patch::parse(&text).map_err(|error| format!("{}: {error}", file.display()))?;
                patches.push(patch);
            }
        }
    }
    Ok(patches)
}

/// A copy of the controls' song with only some tracks audible and, for
/// measuring a track, without the tape noise that would drown a quiet one.
fn copy_for_stem(options: &Options, audible: &[bool; TRACKS]) -> Result<Arc<Controls>, String> {
    let (song, controls) = load(options)?;
    controls.set_ends(song.structure.is_some());
    for (track, audible) in audible.iter().enumerate() {
        if !audible {
            controls.set_track_param(track, groovebox_core::params::mix::LEVEL, 0.0);
        }
    }
    Ok(controls)
}

/// Lists a song of sections: each entry of its arrangement, with its bars
/// and the time it starts at the song's tempo.
fn print_structure(structure: &Structure, tempo: f64) {
    let starts = structure.starts();
    let seconds = |bars: f64| bars * 4.0 * 60.0 / tempo;
    let clock = |at: f64| format!("{}:{:05.2}", (at / 60.0) as u64, at % 60.0);
    let total = starts.last().copied().unwrap_or(0.0);
    println!(
        "sections: {} in {} entries, {total} bars, {} long",
        structure.sections.len(),
        structure.arrangement.len(),
        clock(seconds(total)),
    );
    for (entry, &section) in structure.arrangement.iter().enumerate() {
        let shown = &structure.sections[section];
        let (from, to) = (starts[entry], starts[entry + 1]);
        let changes = if shown.changes.is_empty() {
            String::new()
        } else {
            format!(", {} changes", shown.changes.len())
        };
        let mutes = shown.mutes.iter().filter(|(_, bars)| *bars != 0).count();
        let mutes = if mutes == 0 {
            String::new()
        } else {
            format!(", {mutes} tracks muted on some bars")
        };
        println!(
            "  {:>2}. {:<12} bars {:>3} to {:<3} at {}{changes}{mutes}",
            entry + 1,
            shown.name,
            from + 1.0,
            to,
            clock(seconds(from)),
        );
    }
}

struct Timeline {
    rate: u32,
    /// Frames the song plays for.
    playing: usize,
    /// Frames rendered after it stops.
    tail: usize,
    bars: u32,
}

impl Timeline {
    /// As long as `bars` bars, at the song's tempo and then each section's.
    fn new(options: &Options, tempo: f64, sections: &[Section], bars: u32) -> Self {
        let mut seconds = 0.0;
        let mut tempo = tempo;
        let mut left = f64::from(bars);
        for section in sections {
            if left <= 0.0 {
                break;
            }
            tempo = section.tempo.map_or(tempo, f64::from);
            let these = (section.bars as f64).min(left);
            seconds += these * 4.0 * 60.0 / tempo;
            left -= these;
        }
        seconds += left.max(0.0) * 4.0 * 60.0 / tempo;
        Timeline {
            rate: options.rate,
            playing: (seconds * f64::from(options.rate)).round() as usize,
            tail: (options.tail * f64::from(options.rate)).round() as usize,
            bars,
        }
    }
}

/// Plays a song's sections one after the other: each is handed over a
/// section ahead, to land on the bar line it starts on, and finished once
/// it has.
struct Arranger<'a> {
    sections: &'a [Section],
    /// The bar each starts on.
    starts: Vec<u64>,
    next: usize,
    waiting: Option<HandoverId>,
    silent: [bool; TRACKS],
    /// Whether to say what happens.
    tell: bool,
}

impl<'a> Arranger<'a> {
    fn new(sections: &'a [Section], silent: [bool; TRACKS], tell: bool) -> Self {
        let starts = sections
            .iter()
            .scan(0_u64, |bar, section| {
                let start = *bar;
                *bar += section.bars as u64;
                Some(start)
            })
            .collect();
        Self {
            sections,
            starts,
            next: 0,
            waiting: None,
            silent,
            tell,
        }
    }

    /// Before each block: finishes a section that has landed and sends the
    /// next on its way. (The first lands at once, as the transport starts.)
    fn before_block(&mut self, controls: &Controls) -> Result<(), String> {
        if let Some(id) = self.waiting {
            match controls.handover(id) {
                HandoverState::Landed { count, .. } => {
                    controls.finish_handover(id);
                    self.waiting = None;
                    if self.tell {
                        let bar = count.map_or(0, |count| count / STEPS_PER_BAR as u64);
                        println!("  section {} came in on bar {}", self.next, bar + 1);
                    }
                }
                HandoverState::Gone => return Err("a section was lost on its way".into()),
                _ => return Ok(()),
            }
        }
        if let Some(section) = self.sections.get(self.next) {
            let bar = self.starts[self.next];
            self.waiting = Some(section.hand_over(controls, bar, &self.silent)?);
            self.next += 1;
            if self.tell {
                let tracks: Vec<&str> = section
                    .tracks
                    .iter()
                    .map(|entry| TRACK_TABLE[entry.track].id)
                    .collect();
                println!(
                    "section {}: bars {} to {}{}{}{}: {}",
                    self.next,
                    bar + 1,
                    bar + section.bars as u64,
                    section
                        .tempo
                        .map_or(String::new(), |tempo| format!(", {tempo} BPM")),
                    section
                        .swing
                        .map_or(String::new(), |swing| format!(", swing {swing}")),
                    if section.restart {
                        ", from the top"
                    } else {
                        ""
                    },
                    if tracks.is_empty() {
                        "no tracks change".to_string()
                    } else {
                        tracks.join(" ")
                    },
                );
            }
        }
        Ok(())
    }
}

/// One engine of the render, and the sections it plays.
struct Player<'a> {
    controls: Arc<Controls>,
    engine: Engine,
    arranger: Arranger<'a>,
}

/// Renders the song: with `others`, those engines too, each following the
/// first one's clock, each block in the order asked for. Returns every
/// engine's output, the first one's first.
fn render_all(
    controls: &Arc<Controls>,
    others: Vec<Arc<Controls>>,
    sections: &[Section],
    silent: [bool; TRACKS],
    timeline: &Timeline,
    options: &Options,
    tell: bool,
) -> Result<Vec<Vec<[f32; 2]>>, String> {
    let total = timeline.playing + timeline.tail;
    let rate = timeline.rate as f32;
    let mut players: Vec<Player> = std::iter::once(Arc::clone(controls))
        .chain(others)
        .enumerate()
        .map(|(index, controls)| Player {
            engine: Engine::new(rate, Arc::clone(&controls)),
            arranger: Arranger::new(sections, silent, tell && index == 0),
            controls,
        })
        .collect();
    for player in &players[1..] {
        if !player.controls.follow(controls) {
            return Err("an engine could not follow the first".into());
        }
    }
    if options.follower_first {
        players.rotate_left(1);
    }
    let mut outputs = vec![vec![[0.0_f32; 2]; total]; players.len()];
    for player in &players {
        player.controls.set_playing(true);
    }
    let bar_frames = timeline.playing as f64 / f64::from(timeline.bars);
    let mut done = 0;
    while done < total {
        let size = BLOCK.min(total - done);
        // The bar a held effect or fill is asked for by: counted in frames
        // for a song of one tempo, as it always was, and by the engine's own
        // count where sections change the tempo.
        let (bar, place) = if sections.is_empty() {
            let into = done as f64 / bar_frames;
            (into as u32 + 1, into + 1.0)
        } else {
            let count = controls.snapshot().count.unwrap_or(0);
            let into = count as f64 / STEPS_PER_BAR as f64;
            ((count / STEPS_PER_BAR as u64) as u32 + 1, into + 1.0)
        };
        for (index, player) in players.iter_mut().enumerate() {
            let controls = &player.controls;
            if done >= timeline.playing {
                controls.set_playing(false);
            } else {
                player.arranger.before_block(controls)?;
            }
            if options.sweep {
                // Exponential, the way a cutoff knob feels even.
                let progress = done as f32 / total as f32;
                let hz = SWEEP_FROM_HZ * (SWEEP_TO_HZ / SWEEP_FROM_HZ).powf(progress);
                controls.set_global(GlobalParam::Cutoff, hz);
            }
            if let Some(held) = options.hold {
                controls.set_global(GlobalParam::Fx, if bar == held { 1.0 } else { 0.0 });
            }
            if !options.fills.is_empty() {
                let held = options.fills.contains(&bar);
                controls.set_global(GlobalParam::Fill, if held { 1.0 } else { 0.0 });
            }
            // Each pressed parameter is held while the render is inside its
            // stretch, and put back to its default outside it.
            for param in GlobalParam::ALL {
                let mut presses = options
                    .presses
                    .iter()
                    .filter(|press| press.param == *param)
                    .peekable();
                if presses.peek().is_none() {
                    continue;
                }
                let held = presses.find(|press| place >= press.from && place < press.to);
                controls.set_global(
                    *param,
                    held.map_or(param.spec().default, |press| press.value),
                );
            }
            let first = if options.follower_first {
                (index + 1) % outputs.len()
            } else {
                index
            };
            player.engine.render(&mut outputs[first][done..done + size]);
        }
        done += size;
    }
    for player in &players {
        player.controls.set_playing(false);
    }
    Ok(outputs)
}

fn render(
    controls: &Arc<Controls>,
    sections: &[Section],
    silent: [bool; TRACKS],
    timeline: &Timeline,
    options: &Options,
    tell: bool,
) -> Result<Vec<[f32; 2]>, String> {
    let mut outputs = render_all(
        controls,
        Vec::new(),
        sections,
        silent,
        timeline,
        options,
        tell,
    )?;
    Ok(outputs.remove(0))
}

fn db(value: f32) -> f32 {
    20.0 * value.max(1.0e-9).log10()
}

fn peak(frames: &[[f32; 2]]) -> f32 {
    frames
        .iter()
        .map(|frame| frame[0].abs().max(frame[1].abs()))
        .fold(0.0, f32::max)
}

/// Root mean square over both channels.
fn rms(frames: &[[f32; 2]]) -> f32 {
    let sum: f64 = frames
        .iter()
        .map(|frame| f64::from(frame[0] * frame[0] + frame[1] * frame[1]))
        .sum();
    (sum / (frames.len().max(1) * 2) as f64).sqrt() as f32
}

/// How alike left and right are: 1 is mono, 0 is unrelated.
fn correlation(frames: &[[f32; 2]]) -> f32 {
    let (mut both, mut left, mut right) = (0.0_f64, 0.0_f64, 0.0_f64);
    for frame in frames {
        both += f64::from(frame[0] * frame[1]);
        left += f64::from(frame[0] * frame[0]);
        right += f64::from(frame[1] * frame[1]);
    }
    (both / (left * right).sqrt().max(1.0e-12)) as f32
}

/// The same, listening only above `hz`. Bass is kept in the middle on
/// purpose and carries most of the energy, so the plain figure says little
/// about how wide the rest of the mix is.
fn correlation_above(frames: &[[f32; 2]], rate: u32, hz: f32) -> f32 {
    let step = 1.0 - (-TAU * hz / rate as f32).exp();
    // Two gentle high-passes in a row on each side.
    let mut low = [[0.0_f32; 2]; 2];
    let filtered: Vec<[f32; 2]> = frames
        .iter()
        .map(|frame| {
            let mut out = *frame;
            for side in 0..2 {
                for stage in &mut low {
                    stage[side] += (out[side] - stage[side]) * step;
                    out[side] -= stage[side];
                }
            }
            out
        })
        .collect();
    correlation(&filtered)
}

/// In-place radix-2 FFT. `re.len()` is a power of two.
fn fft(re: &mut [f32], im: &mut [f32]) {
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
        let angle = -TAU / len as f32;
        for start in (0..n).step_by(len) {
            for k in 0..len / 2 {
                let (sin, cos) = (angle * k as f32).sin_cos();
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

/// Average power in each FFT bin over the whole render (mono sum, Hann
/// windows half overlapping).
fn spectrum(frames: &[[f32; 2]]) -> Vec<f64> {
    let mut power = vec![0.0_f64; FFT / 2];
    let window: Vec<f32> = (0..FFT)
        .map(|index| 0.5 - 0.5 * (TAU * index as f32 / FFT as f32).cos())
        .collect();
    let mut start = 0;
    while start + FFT <= frames.len() {
        let mut re: Vec<f32> = (0..FFT)
            .map(|index| {
                (frames[start + index][0] + frames[start + index][1]) * 0.5 * window[index]
            })
            .collect();
        let mut im = vec![0.0; FFT];
        fft(&mut re, &mut im);
        for (bin, slot) in power.iter_mut().enumerate() {
            *slot += f64::from(re[bin] * re[bin] + im[bin] * im[bin]);
        }
        start += FFT / 2;
    }
    power
}

const BANDS: [(&str, f32, f32); 6] = [
    ("sub <60", 0.0, 60.0),
    ("bass 60-250", 60.0, 250.0),
    ("low-mid 250-1k", 250.0, 1_000.0),
    ("mid 1k-4k", 1_000.0, 4_000.0),
    ("high 4k-8k", 4_000.0, 8_000.0),
    ("air >8k", 8_000.0, f32::MAX),
];

/// How much the ear makes of a frequency at a moderate volume, as a gain:
/// the standard A-weighting curve. It is why a bass can carry most of a
/// mix's energy and still not be the loudest thing in it.
fn a_weight(hz: f64) -> f64 {
    let f2 = hz * hz;
    let top = 12_194.0_f64.powi(2) * f2 * f2;
    let bottom = (f2 + 20.6_f64.powi(2))
        * ((f2 + 107.7_f64.powi(2)) * (f2 + 737.9_f64.powi(2))).sqrt()
        * (f2 + 12_194.0_f64.powi(2));
    top / bottom * 1.2589
}

/// What the spectrum of a render says about it.
struct Tone {
    /// Share of the energy in each of [`BANDS`].
    shares: [f32; 6],
    /// The centre of gravity of the spectrum in Hz.
    centre: f32,
    /// How much quieter or louder it is to the ear than its plain level
    /// says, in dB: the A-weighted level minus the unweighted one.
    ear_offset: f32,
}

fn tone(frames: &[[f32; 2]], rate: u32) -> Tone {
    let power = spectrum(frames);
    let hz_per_bin = rate as f32 / FFT as f32;
    let total: f64 = power.iter().skip(1).sum::<f64>().max(1.0e-30);
    let mut shares = [0.0; 6];
    let mut weighted = 0.0;
    let mut heard = 0.0;
    for (bin, energy) in power.iter().enumerate().skip(1) {
        let hz = bin as f32 * hz_per_bin;
        weighted += f64::from(hz) * energy;
        heard += a_weight(f64::from(hz)).powi(2) * energy;
        if let Some(band) = BANDS
            .iter()
            .position(|(_, from, to)| hz >= *from && hz < *to)
        {
            shares[band] += (energy / total) as f32;
        }
    }
    Tone {
        shares,
        centre: (weighted / total) as f32,
        ear_offset: (10.0 * (heard / total).max(1.0e-30).log10()) as f32,
    }
}

fn print_bands(label: &str, tone: &Tone) {
    let parts: Vec<String> = BANDS
        .iter()
        .zip(tone.shares)
        .map(|((name, _, _), share)| format!("{name} {:.1}%", share * 100.0))
        .collect();
    println!(
        "{label}: {} | centre {:.0} Hz",
        parts.join(", "),
        tone.centre
    );
}

fn describe_table(title: &str, specs: &[ParamSpec], default: impl Fn(usize) -> f32) {
    println!("\n{title}\n");
    println!("| Name | Label | Group | Min | Max | Default | Curve | Unit | Choices |");
    println!("|---|---|---|---|---|---|---|---|---|");
    for (index, spec) in specs.iter().enumerate() {
        println!(
            "| `{}` | {} | {} | {} | {} | {} | {} | {} | {} |",
            spec.name,
            spec.label,
            spec.group,
            spec.min,
            spec.max,
            default(index),
            spec.curve.name(),
            spec.unit,
            spec.choices.join(", "),
        );
    }
}

/// Prints every parameter as Markdown: the same tables `describe()` gives
/// the game.
fn describe() {
    describe_table("#### Global parameters", GlobalParam::SPECS, |index| {
        GlobalParam::SPECS[index].default
    });
    for kind in Kind::ALL {
        let tracks: Vec<&str> = TRACK_TABLE
            .iter()
            .filter(|track| track.kind == kind)
            .map(|track| track.id)
            .collect();
        describe_table(
            &format!(
                "#### `{}` tracks ({})\n\nDefaults are the kind's; see below for each track's own.",
                kind.name(),
                tracks.join(", ")
            ),
            kind.specs(),
            |index| kind.specs()[index].default,
        );
    }
    println!("\n#### Tracks\n");
    println!("| Index | Id | Label | Kind | Chokes |");
    println!("|---|---|---|---|---|");
    for (index, track) in TRACK_TABLE.iter().enumerate() {
        println!(
            "| {index} | `{}` | {} | {} | {} |",
            track.id,
            track.label,
            track.kind.name(),
            track.chokes.unwrap_or("")
        );
    }
    println!("\n#### Where a track's defaults differ from its kind's\n");
    for track in TRACK_TABLE {
        let values: Vec<String> = track
            .defaults
            .iter()
            .map(|(name, value)| format!("`{name}` {value}"))
            .collect();
        println!("- `{}`: {}", track.id, values.join(", "));
    }
}

fn json_specs(specs: &[ParamSpec], default: impl Fn(usize) -> f32) -> String {
    let entries: Vec<String> = specs
        .iter()
        .enumerate()
        .map(|(index, spec)| {
            let choices: Vec<String> = spec
                .choices
                .iter()
                .map(|choice| format!("\"{choice}\""))
                .collect();
            format!(
                "{{\"name\": \"{}\", \"label\": \"{}\", \"group\": \"{}\", \"min\": {}, \"max\": {}, \
                 \"default\": {}, \"curve\": \"{}\", \"unit\": \"{}\", \"choices\": [{}]}}",
                spec.name,
                spec.label,
                spec.group,
                spec.min,
                spec.max,
                default(index),
                spec.curve.name(),
                spec.unit,
                choices.join(", "),
            )
        })
        .collect();
    format!("[\n      {}\n    ]", entries.join(",\n      "))
}

/// Prints what `GrooveboxStream.describe()` returns, plus each kind's own
/// defaults under "kinds" (what a patch file is measured against).
fn describe_json() {
    let globals = json_specs(GlobalParam::SPECS, |index| {
        GlobalParam::SPECS[index].default
    });
    let tracks: Vec<String> = TRACK_TABLE
        .iter()
        .enumerate()
        .map(|(track, info)| {
            format!(
                "{{\"index\": {track}, \"id\": \"{}\", \"label\": \"{}\", \"kind\": \"{}\", \
                 \"color\": [{}, {}, {}], \"home_pitch\": {}, \"chokes\": \"{}\", \"params\": {}}}",
                info.id,
                info.label,
                info.kind.name(),
                info.color[0],
                info.color[1],
                info.color[2],
                info.home_pitch,
                info.chokes.unwrap_or(""),
                json_specs(info.kind.specs(), |param| {
                    groovebox_core::params::track_default(track, param)
                }),
            )
        })
        .collect();
    let kinds: Vec<String> = Kind::ALL
        .iter()
        .map(|kind| {
            format!(
                "\"{}\": {}",
                kind.name(),
                json_specs(kind.specs(), |param| kind.specs()[param].default)
            )
        })
        .collect();
    println!(
        "{{\n  \"globals\": {globals},\n  \"tracks\": [\n    {}\n  ],\n  \"kinds\": {{\n    {}\n  }},\n  \
         \"max_steps\": {},\n  \"notes_per_step\": {},\n  \"steps_per_beat\": {},\n  \"voices\": {},\n  \
         \"max_nudge\": {},\n  \"max_repeat\": {}\n}}",
        tracks.join(",\n    "),
        kinds.join(",\n    "),
        groovebox_core::MAX_STEPS,
        groovebox_core::NOTES_PER_STEP,
        groovebox_core::STEPS_PER_BEAT,
        groovebox_core::VOICES,
        groovebox_core::MAX_NUDGE,
        groovebox_core::MAX_REPEAT,
    );
}

/// The most of a table's frames a picture draws.
const DRAWN_FRAMES: usize = 24;
/// Points along one drawn cycle.
const DRAWN_POINTS: usize = 256;
/// The size of one table's picture, and how many sit side by side on the
/// sheet of all of them.
const PANEL: (f32, f32) = (380.0, 240.0);
const SHEET_COLUMNS: usize = 4;

/// A colour between cyan (the first frame) and pink (the last).
fn frame_colour(along: f32) -> String {
    let mix = |from: f32, to: f32| (from + (to - from) * along).round() as u8;
    format!(
        "#{:02x}{:02x}{:02x}",
        mix(56.0, 255.0),
        mix(217.0, 90.0),
        mix(232.0, 208.0)
    )
}

/// One table's frames as SVG, in a panel whose top left corner is at
/// `left`, `top`: the first frame in front at the bottom left, each later
/// one further back, up and to the right, as a wavetable synth's screen
/// shows them.
fn wavetable_panel(table: &groovebox_core::wavetable::Table, left: f32, top: f32) -> String {
    let (width, height) = PANEL;
    let drawn = table.frames().min(DRAWN_FRAMES);
    let (depth_x, depth_y, amplitude) = (90.0, 86.0, 34.0);
    let wave_width = width - 40.0 - depth_x;
    let (base_x, base_y) = (left + 20.0, top + height - 26.0 - amplitude);
    let mut svg = format!(
        "<rect x=\"{left}\" y=\"{top}\" width=\"{width}\" height=\"{height}\" fill=\"#15151c\"/>\n\
         <text x=\"{}\" y=\"{}\" fill=\"#e8e8f0\" font-family=\"sans-serif\" font-size=\"18\">{}</text>\n\
         <text x=\"{}\" y=\"{}\" fill=\"#8a8a9a\" font-family=\"sans-serif\" font-size=\"12\">{} frames, position 0 in front, 1 at the back</text>\n",
        left + 14.0,
        top + 26.0,
        table.name(),
        left + 14.0,
        top + height - 8.0,
        table.frames(),
    );
    for index in (0..drawn).rev() {
        let along = if drawn > 1 {
            index as f32 / (drawn - 1) as f32
        } else {
            0.0
        };
        let (x, y) = (base_x + depth_x * along, base_y - depth_y * along);
        let points: Vec<String> = table
            .shape(along, DRAWN_POINTS)
            .iter()
            .chain(std::iter::once(&table.shape(along, 1)[0]))
            .enumerate()
            .map(|(point, value)| {
                format!(
                    "{:.1},{:.1}",
                    x + wave_width * point as f32 / DRAWN_POINTS as f32,
                    y - amplitude * value
                )
            })
            .collect();
        svg += &format!(
            "<polyline points=\"{}\" fill=\"none\" stroke=\"{}\" stroke-width=\"{}\" opacity=\"{}\"/>\n",
            points.join(" "),
            frame_colour(along),
            if index == 0 { 2.0 } else { 1.0 },
            if index == 0 { 1.0 } else { 0.75 },
        );
    }
    svg
}

fn svg_page(width: f32, height: f32, body: &str) -> String {
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"{width}\" height=\"{height}\" \
         viewBox=\"0 0 {width} {height}\">\n{body}</svg>\n"
    )
}

/// Draws every wavetable into `dir`: one picture each, and one sheet.
fn draw_wavetables(dir: &str) -> Result<(), String> {
    let dir = Path::new(dir);
    std::fs::create_dir_all(dir).map_err(|error| format!("{}: {error}", dir.display()))?;
    let write = |name: &str, text: String| {
        let path = dir.join(name);
        std::fs::write(&path, text).map_err(|error| format!("{}: {error}", path.display()))?;
        println!("{}", path.display());
        Ok::<(), String>(())
    };
    let tables = groovebox_core::wavetable::bank().tables();
    let (width, height) = PANEL;
    let mut sheet = "<rect width=\"100%\" height=\"100%\" fill=\"#15151c\"/>\n".to_string();
    for (index, table) in tables.iter().enumerate() {
        let (column, row) = (index % SHEET_COLUMNS, index / SHEET_COLUMNS);
        sheet += &wavetable_panel(table, column as f32 * width, row as f32 * height);
        write(
            &format!("{}.svg", table.name()),
            svg_page(width, height, &wavetable_panel(table, 0.0, 0.0)),
        )?;
    }
    let rows = tables.len().div_ceil(SHEET_COLUMNS);
    write(
        "wavetables.svg",
        svg_page(width * SHEET_COLUMNS as f32, height * rows as f32, &sheet),
    )
}

fn run(options: &Options) -> Result<(), String> {
    let (song, controls) = load(options)?;
    let muted = |track: usize| {
        options.mute.contains(&track)
            || (!options.solo.is_empty() && !options.solo.contains(&track))
    };
    for track in 0..TRACKS {
        if muted(track) {
            controls.set_track_param(track, groovebox_core::params::mix::LEVEL, 0.0);
        }
    }

    let silent: [bool; TRACKS] = std::array::from_fn(muted);
    let tempo = f64::from(controls.tempo());
    // The longest track's.
    let length = (0..TRACKS)
        .filter_map(|track| controls.track_length(track))
        .fold(controls.global(GlobalParam::Length) as usize, usize::max);
    let sections = &song.sections;
    let section_bars: usize = sections.iter().map(|section| section.bars).sum();
    let bars = options
        .bars
        .unwrap_or(if let Some(structure) = &song.structure {
            // All of it, to its end, which may be inside a bar.
            let whole = structure.starts().last().copied().unwrap_or(1.0);
            whole.ceil() as u32
        } else if sections.is_empty() {
            (song.bars() as u32).max(4)
        } else {
            section_bars as u32
        });
    if song.structure.is_some() {
        controls.set_ends(true);
    }
    let timeline = Timeline::new(options, tempo, sections, bars);
    if let Some(structure) = &song.structure {
        print_structure(structure, tempo);
    }

    let others = (1..options.engines)
        .map(|_| {
            let (_, other) = load(options)?;
            other.set_ends(controls.ends());
            for track in (0..TRACKS).filter(|track| silent[*track]) {
                other.set_track_param(track, groovebox_core::params::mix::LEVEL, 0.0);
            }
            Ok(other)
        })
        .collect::<Result<Vec<_>, String>>()?;
    // The wavetables are made once, before the first engine: not timed.
    let _ = groovebox_core::wavetable::bank();
    let started = Instant::now();
    let mut outputs = render_all(
        &controls, others, sections, silent, &timeline, options, true,
    )?;
    let elapsed = started.elapsed().as_secs_f64();
    let frames = outputs.remove(0);
    let total_seconds = frames.len() as f64 / f64::from(options.rate);

    File::create(&options.out)
        .and_then(|file| wav::write(BufWriter::new(file), options.rate, &frames))
        .map_err(|error| format!("could not write {}: {error}", options.out))?;

    let shape = match &song.structure {
        Some(structure) => format!(
            "{} sections in {} entries",
            structure.sections.len(),
            structure.arrangement.len()
        ),
        None => format!("{length} steps ({} bars)", length.div_ceil(STEPS_PER_BAR)),
    };
    println!(
        "song: {} | {tempo} BPM, swing {}, {shape} | rendered {bars} bars + {:.1} s tail = {total_seconds:.2} s at {} Hz",
        if song.name.is_empty() {
            "(unnamed)"
        } else {
            &song.name
        },
        controls.global(GlobalParam::Swing),
        options.tail,
        options.rate,
    );
    let (master_peak, master_rms) = (peak(&frames), rms(&frames));
    let master_tone = tone(&frames, options.rate);
    println!(
        "master: peak {master_peak:.3} ({:.1} dB), rms {:.1} dB, to the ear {:.1} dBA, crest {:.1} dB, left/right correlation {:.2} ({:.2} above {WIDTH_ABOVE_HZ} Hz)",
        db(master_peak),
        db(master_rms),
        db(master_rms) + master_tone.ear_offset,
        db(master_peak) - db(master_rms),
        correlation(&frames),
        correlation_above(&frames, options.rate, WIDTH_ABOVE_HZ),
    );
    print_bands("energy", &master_tone);

    if options.stats {
        // Each track alone, through the same effects, with the tape noise
        // off so that it does not hide a quiet track.
        println!("track    notes   peak   peak dB   rms dB   ear dBA   energy by band");
        for track in 0..TRACKS {
            let notes = song.note_count(track);
            if muted(track) {
                println!("{:<8} {notes:>5}   (muted)", TRACK_TABLE[track].id);
                continue;
            }
            let mut audible = [false; TRACKS];
            audible[track] = true;
            let stem_controls = copy_for_stem(options, &audible)?;
            stem_controls.set_global(GlobalParam::TapeHiss, 0.0);
            stem_controls.set_global(GlobalParam::TapeCrackle, 0.0);
            let quiet = audible.map(|audible| !audible);
            let stem = render(&stem_controls, sections, quiet, &timeline, options, false)?;
            if peak(&stem) == 0.0 {
                println!("{:<8} {notes:>5}   (silent)", TRACK_TABLE[track].id);
                continue;
            }
            let stem_tone = tone(&stem, options.rate);
            let shares: Vec<String> = stem_tone
                .shares
                .iter()
                .map(|share| format!("{:>3.0}", share * 100.0))
                .collect();
            println!(
                "{:<8} {notes:>5}  {:.3}   {:>6.1}   {:>6.1}   {:>6.1}   {} %",
                TRACK_TABLE[track].id,
                peak(&stem),
                db(peak(&stem)),
                db(rms(&stem)),
                db(rms(&stem)) + stem_tone.ear_offset,
                shares.join(" "),
            );
        }
        let nothing = copy_for_stem(options, &[false; TRACKS])?;
        let floor = render(
            &nothing,
            sections,
            [true; TRACKS],
            &timeline,
            options,
            false,
        )?;
        if peak(&floor) > 0.0 {
            println!(
                "noise floor (tape hiss and crackle alone): peak {:.4}, rms {:.1} dB",
                peak(&floor),
                db(rms(&floor))
            );
        }
    }

    if outputs.is_empty() {
        println!(
            "speed: {:.1} ms for {total_seconds:.2} s of audio ({:.0}x real time)",
            elapsed * 1000.0,
            total_seconds / elapsed,
        );
    } else {
        // Every engine played the same song, the others on the first one's
        // clock: they should have come out the same, sample for sample.
        let differs = outputs
            .iter()
            .map(|other| {
                other
                    .iter()
                    .zip(&frames)
                    .map(|(a, b)| (a[0] - b[0]).abs().max((a[1] - b[1]).abs()))
                    .fold(0.0_f32, f32::max)
            })
            .fold(0.0_f32, f32::max);
        let first = outputs
            .iter()
            .filter_map(|other| other.iter().zip(&frames).position(|(a, b)| a != b))
            .min();
        println!(
            "speed: {:.1} ms for {total_seconds:.2} s of audio by {} engines together ({:.0}x real time, {:.2} % of a core each)",
            elapsed * 1000.0,
            options.engines,
            total_seconds / elapsed,
            elapsed / total_seconds / options.engines as f64 * 100.0,
        );
        if differs == 0.0 {
            println!("followers: the same as the first engine, sample for sample");
        } else {
            println!(
                "followers: differ from the first engine from frame {}, by up to {differs}",
                first.unwrap_or(0)
            );
        }
    }
    Ok(())
}

fn main() -> ExitCode {
    let options = match parse_args() {
        Ok(options) => options,
        Err(message) => {
            eprintln!("{message}\n\n{USAGE}");
            return ExitCode::FAILURE;
        }
    };
    if options.describe {
        describe();
        return ExitCode::SUCCESS;
    }
    if options.describe_json {
        describe_json();
        return ExitCode::SUCCESS;
    }
    if let Some(dir) = &options.wavetables {
        return match draw_wavetables(dir) {
            Ok(()) => ExitCode::SUCCESS,
            Err(message) => {
                eprintln!("{message}");
                ExitCode::FAILURE
            }
        };
    }
    match run(&options) {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("{message}");
            ExitCode::FAILURE
        }
    }
}
