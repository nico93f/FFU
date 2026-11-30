//! What iteration 3 gave the drums, checked on rendered audio: eight drum
//! tracks (nine since iteration 16's package D: a second cymbal), the hat's
//! choke, a note's nudge and repeats, each track's swing, offset and mute,
//! the fill, and the live roll.

use std::sync::Arc;

use groovebox_core::params::{
    BASS, CLAP, CYMBAL, CYMBAL_B, HAT, KEYS, KICK, LEAD, OPEN_HAT, PERC, ROLL_RATES, SNARE, TOM,
};
use groovebox_core::{
    Controls, DRUM_TRACKS, Engine, GlobalParam, Kind, MAX_NUDGE, MAX_REPEAT, Note, SET, SETS,
    STRIPS, TRACK_TABLE, TRACKS, side_of, strip_of, twin,
};

const RATE: f32 = 48_000.0;
/// Samples in a step at 120 BPM and 48 kHz.
const STEP: usize = 6_000;
const BAR: usize = 16 * STEP;

fn render_more(engine: &mut Engine, frames: usize) -> Vec<f32> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out.iter().map(|frame| frame[0]).collect()
}

/// Renders from a fresh engine and returns the left channel.
fn render(controls: &Arc<Controls>, sample_rate: f32, frames: usize) -> Vec<f32> {
    render_more(&mut Engine::new(sample_rate, Arc::clone(controls)), frames)
}

fn set(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(
        controls.set_track_param_named(track, name, value),
        "{} has no parameter {name}",
        TRACK_TABLE[track].id
    );
}

fn hit(velocity: u8) -> Note {
    Note::new(60, velocity, 1)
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

fn peak(samples: &[f32]) -> f32 {
    samples
        .iter()
        .map(|sample| sample.abs())
        .fold(0.0, f32::max)
}

/// Fresh controls whose hat is a tick: gone in under 700 samples, so hits
/// an eighth of a step apart still have exact silence between them.
fn ticking() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.01);
    controls
}

/// The sample a place in the song (in steps since the start) falls on: the
/// first one at or after it. Nothing can sound before the song starts.
fn sample_at(place: f64, samples_per_step: f64) -> usize {
    (place * samples_per_step).max(0.0).ceil() as usize
}

/// Renders one frame at a time and returns the frame on which a track's
/// last voice went silent.
fn voices_end(controls: &Arc<Controls>, track: usize, limit: usize) -> usize {
    let mut engine = Engine::new(RATE, Arc::clone(controls));
    let mut frame = [[0.0; 2]; 1];
    let mut sounding = false;
    for index in 0..limit {
        engine.render(&mut frame);
        let voices = controls.snapshot().voices[track];
        if voices > 0 {
            sounding = true;
        } else if sounding {
            return index;
        }
    }
    panic!(
        "the note never {}",
        if sounding { "ended" } else { "started" }
    );
}

// --- the tracks ---

#[test]
fn there_are_nine_drums_and_then_the_three_synths() {
    let ids: Vec<&str> = TRACK_TABLE[..SET].iter().map(|track| track.id).collect();
    assert_eq!(
        ids,
        [
            "kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b",
            "bass", "keys", "lead"
        ]
    );
    assert_eq!((SET, SETS, TRACKS, DRUM_TRACKS), (12, 4, 48, 9));
    assert_eq!([KICK, SNARE, CLAP, HAT], [0, 1, 2, 3]);
    assert_eq!([OPEN_HAT, TOM, PERC, CYMBAL, CYMBAL_B], [4, 5, 6, 7, 8]);
    assert_eq!([BASS, KEYS, LEAD], [9, 10, 11]);
    for (index, track) in TRACK_TABLE.iter().enumerate() {
        assert_eq!(track.kind == Kind::Synth, index % SET >= DRUM_TRACKS);
    }
    // Every drum is a kind of its own, so each has its own patches; the
    // second cymbal (iteration 16, package D) is another cymbal.
    for (index, track) in TRACK_TABLE[..CYMBAL_B].iter().enumerate() {
        assert_eq!(track.kind.name(), track.id);
        assert_eq!(Kind::ALL[index], track.kind);
    }
    assert_eq!(TRACK_TABLE[CYMBAL_B].kind, Kind::Cymbal);
    assert_eq!(TRACK_TABLE[HAT].chokes, Some("open_hat"));
    assert!(TRACK_TABLE[KICK].ducks);
    assert!(!TRACK_TABLE[TOM].ducks, "a tom is not a kick to the mix");
    // The other sets: the stage's other instruments of each kind, twins of
    // the first, named after it with the set's number.
    for (index, track) in TRACK_TABLE.iter().enumerate().skip(SET) {
        let first = &TRACK_TABLE[index % SET];
        assert_eq!(track.id, format!("{}_{}", first.id, index / SET + 1));
        assert_eq!(track.kind, first.kind);
        assert_eq!(twin(index - SET), index);
        assert_eq!(track.ducks, first.ducks);
    }
    for set in 1..SETS {
        let choked = format!("open_hat_{}", set + 1);
        assert_eq!(TRACK_TABLE[set * SET + HAT].chokes, Some(choked.as_str()));
    }
    // A strip for each part of each set: the drums of a set share one.
    for track in 0..TRACKS {
        let part = match track % SET {
            at if at < DRUM_TRACKS => "drums",
            BASS => "bass",
            KEYS => "keys",
            _ => "lead",
        };
        assert_eq!(
            STRIPS[strip_of(track)],
            format!("{part}{}", track / SET + 1)
        );
    }
    // The first and third sets are the stage's right side, the others its
    // left.
    let sides: Vec<usize> = (0..SETS).map(|set| side_of(set * SET)).collect();
    assert_eq!(sides, [1, 0, 1, 0]);
}

#[test]
fn every_drum_plays_alone_and_ends_in_exact_silence() {
    for (track, info) in TRACK_TABLE.iter().enumerate().take(DRUM_TRACKS) {
        let id = info.id;
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(track, 0, &[hit(110)]);
        set(&controls, track, "reverb", 0.0);
        controls.set_global(GlobalParam::Length, 32.0);
        controls.set_playing(true);
        let sound = render(&controls, RATE, BAR * 8);
        assert!(sound[0] != 0.0, "{id} starts on the sample it is due");
        assert!(peak(&sound[..STEP]) > 0.05, "{id} is audible");
        assert!(peak(&sound) < 0.9, "{id} is in range");
        let snapshot = controls.snapshot();
        assert!(snapshot.levels[track] > 0.05, "{id} reports a level");
        for other in (0..TRACKS).filter(|other| *other != track) {
            assert_eq!(snapshot.levels[other], 0.0, "{id} alone");
        }
        // One hit every two bars: each is long over before the next, even
        // the cymbal.
        assert_eq!(onsets(&sound), [0, 2 * BAR, 4 * BAR, 6 * BAR], "{id}");
    }
}

#[test]
fn the_tom_is_a_higher_drum_than_the_kick_and_the_cymbal_outlasts_the_hat() {
    let rings_for = |track: usize| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(track, 0, &[hit(127)]);
        controls.set_global(GlobalParam::Length, 64.0);
        controls.set_playing(true);
        voices_end(&controls, track, 64 * STEP)
    };
    let (hat, open, cymbal) = (rings_for(HAT), rings_for(OPEN_HAT), rings_for(CYMBAL));
    assert!(open > hat * 3, "open hat {open}, closed {hat}");
    assert!(cymbal > open * 2, "cymbal {cymbal}, open hat {open}");

    // Count the times the wave crosses zero in the body of the drum.
    let crossings = |track: usize| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(track, 0, &[hit(127)]);
        set(&controls, track, "click", 0.0);
        controls.set_playing(true);
        let sound = render(&controls, RATE, 12_000);
        sound[4_800..]
            .windows(2)
            .filter(|pair| pair[0] < 0.0 && pair[1] >= 0.0)
            .count()
    };
    let (kick, tom) = (crossings(KICK), crossings(TOM));
    assert!(tom > kick * 2, "tom {tom} cycles, kick {kick}");
}

#[test]
fn a_clap_is_several_bursts_and_then_a_tail() {
    let controls = Arc::new(Controls::new());
    controls.set_step_notes(CLAP, 0, &[hit(127)]);
    set(&controls, CLAP, "reverb", 0.0);
    set(&controls, CLAP, "bursts", 4.0);
    set(&controls, CLAP, "spread", 0.02);
    set(&controls, CLAP, "decay", 0.2);
    controls.set_playing(true);
    let sound = render(&controls, RATE, 24_000);
    // 20 ms is 960 samples. Each burst starts loud and has died down by
    // the time the next one comes.
    let loudness = |from: usize, to: usize| peak(&sound[from..to]);
    for burst in 0..4 {
        let start = burst * 960;
        let front = loudness(start + 20, start + 300);
        assert!(front > 0.1, "burst {burst} is there: {front}");
        if burst < 3 {
            let back = loudness(start + 760, start + 950);
            assert!(back < front * 0.6, "burst {burst} falls: {front} to {back}");
        }
    }
    // The last one rings on where the others were cut short.
    assert!(loudness(3 * 960 + 1_500, 3 * 960 + 2_500) > 0.01);
    assert!(sound[20_000..].iter().all(|sample| *sample == 0.0));

    // One burst is a single hit.
    set(&controls, CLAP, "bursts", 1.0);
    set(&controls, CLAP, "decay", 0.03);
    let single = render(&controls, RATE, 24_000);
    assert!(peak(&single[..300]) > 0.1);
    assert!(peak(&single[3_000..]) == 0.0);
}

// --- the choke ---

#[test]
fn the_closed_hat_cuts_off_the_open_hat() {
    let open_hat_ends = |setup: &dyn Fn(&Controls)| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(OPEN_HAT, 0, &[hit(127)]);
        setup(&controls);
        controls.set_playing(true);
        voices_end(&controls, OPEN_HAT, BAR)
    };
    let free = open_hat_ends(&|_| {});
    assert!(free > 4 * STEP, "left alone it rings: {free}");

    // A closed hat two steps later: the open one is gone within 50 ms.
    let choked = open_hat_ends(&|controls| controls.set_step_notes(HAT, 2, &[hit(60)]));
    assert!(choked > 2 * STEP, "it rings until the closed hat: {choked}");
    assert!(
        choked < 2 * STEP + 2_400,
        "and is cut off by it: {choked}, against {free}"
    );
    assert!(choked > 2 * STEP + 240, "by fading, not by a click");

    // Played together, the open hat is what is heard.
    let together = open_hat_ends(&|controls| controls.set_step_notes(HAT, 0, &[hit(127)]));
    assert_eq!(together, free);
    // A muted closed hat is not there to close anything.
    let muted = open_hat_ends(&|controls| {
        controls.set_step_notes(HAT, 2, &[hit(60)]);
        set(controls, HAT, "mute", 1.0);
    });
    assert_eq!(muted, free);
    // Nothing else closes it.
    let others = open_hat_ends(&|controls| {
        for track in [KICK, SNARE, CLAP, TOM, PERC, CYMBAL] {
            controls.set_step_notes(track, 2, &[hit(127)]);
        }
    });
    assert_eq!(others, free);

    // A hat played by hand closes it too, and the open hat does not close
    // the closed one.
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 1.0);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(OPEN_HAT, 60, 127);
    controls.note_on(HAT, 60, 127);
    render_more(&mut engine, 4_800);
    assert_eq!(controls.snapshot().voices[OPEN_HAT], 1);
    controls.note_on(HAT, 60, 127);
    render_more(&mut engine, 2_400);
    assert_eq!(controls.snapshot().voices[OPEN_HAT], 0, "closed by hand");
    controls.note_on(OPEN_HAT, 60, 127);
    render_more(&mut engine, 4_800);
    let snapshot = controls.snapshot();
    assert_eq!((snapshot.voices[HAT], snapshot.voices[OPEN_HAT]), (1, 1));
}

// --- nudge and repeat ---

/// Plays hat notes and compares where they start with where they should.
/// A note is (step, nudge, repeat); the pattern is `length` steps and is
/// played `rounds` times.
fn assert_hat_lands(
    sample_rate: f32,
    bpm: f32,
    length: usize,
    rounds: usize,
    notes: &[(usize, i8, u8)],
) {
    let controls = ticking();
    controls.set_tempo(bpm);
    controls.set_global(GlobalParam::Length, length as f32);
    for (step, nudge, repeat) in notes {
        let note = hit(127).with_nudge(*nudge).with_repeat(*repeat);
        controls.set_step_notes(HAT, *step, &[note]);
    }
    controls.set_playing(true);
    let samples_per_step = f64::from(sample_rate) * 60.0 / f64::from(bpm) / 4.0;
    let frames = (samples_per_step * (length * rounds) as f64) as usize;
    let found = onsets(&render(&controls, sample_rate, frames));

    let mut expected = Vec::new();
    for round in 0..rounds {
        for (step, nudge, repeat) in notes {
            for again in 0..*repeat {
                let starts = (round * length + step) as f64 + f64::from(*nudge) / 100.0;
                let place = starts + f64::from(again) * (1.0 / f64::from(*repeat));
                // A note of the first step that is early has nowhere to be
                // early to when the song starts: it plays at once.
                expected.push(sample_at(place, samples_per_step));
            }
        }
    }
    expected.sort_unstable();
    expected.retain(|sample| *sample < frames);
    // The early note of the round after the last one rendered is heard too.
    for (step, nudge, _) in notes {
        let place = (rounds * length + step) as f64 + f64::from(*nudge) / 100.0;
        let sample = sample_at(place, samples_per_step);
        if sample < frames {
            expected.push(sample);
        }
    }
    assert_eq!(
        found, expected,
        "{notes:?} at {bpm} BPM and {sample_rate} Hz"
    );
}

#[test]
fn a_nudged_note_lands_on_the_exact_sample() {
    // 6000 samples a step: a nudge of 25 is 1500 samples.
    assert_hat_lands(RATE, 120.0, 16, 2, &[(2, 25, 1), (4, -25, 1), (8, 0, 1)]);
    let controls = ticking();
    controls.set_step_notes(HAT, 2, &[hit(127).with_nudge(25)]);
    controls.set_step_notes(HAT, 4, &[hit(127).with_nudge(-25)]);
    controls.set_step_notes(HAT, 8, &[hit(127).with_nudge(1)]);
    controls.set_playing(true);
    assert_eq!(
        onsets(&render(&controls, RATE, BAR)),
        [13_500, 22_500, 48_060]
    );

    // As far as a nudge goes either way, and in fractions of a sample.
    assert_hat_lands(
        44_100.0,
        97.0,
        32,
        2,
        &[
            (1, MAX_NUDGE, 1),
            (5, -MAX_NUDGE, 1),
            (9, 33, 1),
            (20, -7, 1),
        ],
    );
}

#[test]
fn an_early_note_on_the_first_step_plays_before_the_pattern_comes_round() {
    let controls = ticking();
    controls.set_step_notes(HAT, 0, &[hit(127).with_nudge(-30)]);
    controls.set_playing(true);
    // At the start there is nowhere to be early to. After that it sits
    // 1800 samples before each bar line.
    assert_eq!(
        onsets(&render(&controls, RATE, 3 * BAR)),
        [0, BAR - 1_800, 2 * BAR - 1_800, 3 * BAR - 1_800]
    );
}

#[test]
fn a_repeated_note_is_spread_evenly_through_its_step() {
    // Two is a drag, three a triplet, four a roll of sixty-fourths.
    let controls = ticking();
    controls.set_step_notes(HAT, 0, &[hit(127).with_repeat(2)]);
    controls.set_step_notes(HAT, 4, &[hit(127).with_repeat(3)]);
    controls.set_step_notes(HAT, 8, &[hit(127).with_repeat(4)]);
    controls.set_step_notes(HAT, 12, &[hit(127).with_repeat(MAX_REPEAT)]);
    controls.set_playing(true);
    let mut expected = vec![0, 3_000];
    expected.extend([0, 2_000, 4_000].map(|late| 4 * STEP + late));
    expected.extend([0, 1_500, 3_000, 4_500].map(|late| 8 * STEP + late));
    expected.extend((0..8).map(|again| 12 * STEP + again * 750));
    assert_eq!(onsets(&render(&controls, RATE, BAR)), expected);

    // With a nudge, at a tempo where nothing is a whole number of samples.
    assert_hat_lands(
        44_100.0,
        97.0,
        16,
        3,
        &[(0, 0, 2), (3, 20, 3), (7, -40, 4), (12, 50, 5), (14, 0, 7)],
    );
    assert_hat_lands(RATE, 60.0, 16, 2, &[(15, 50, MAX_REPEAT), (5, -50, 6)]);
}

#[test]
fn a_repeated_synth_note_is_struck_again_and_ends_when_it_should() {
    let controls = Arc::new(Controls::new());
    // A pluck: each strike is a new attack that has faded before the next.
    for (name, value) in [
        ("decay", 0.02),
        ("sustain", 0.0),
        ("release", 0.005),
        ("echo", 0.0),
        ("reverb", 0.0),
    ] {
        set(&controls, LEAD, name, value);
    }
    controls.set_step_notes(LEAD, 2, &[Note::new(72, 120, 1).with_repeat(3)]);
    controls.set_playing(true);
    let sound = render(&controls, RATE, BAR);
    let loud = |from: usize| peak(&sound[from..from + 400]);
    for again in 0..3 {
        let start = 2 * STEP + again * 2_000;
        assert!(loud(start) > 0.05, "strike {again}");
        assert!(
            loud(start + 1_500) < loud(start) * 0.3,
            "strike {again} fades"
        );
    }
    assert!(peak(&sound[..2 * STEP]) == 0.0, "nothing before its step");
}

// --- per track: swing, offset, mute ---

/// Where a hat on every step of one bar lands, with these settings.
fn hat_steps(song_swing: f32, track_swing: f32, offset: f32) -> Vec<usize> {
    let controls = ticking();
    controls.set_global(GlobalParam::Swing, song_swing);
    set(&controls, HAT, "swing", track_swing);
    set(&controls, HAT, "offset", offset);
    for step in 0..16 {
        controls.set_step_notes(HAT, step, &[hit(127)]);
    }
    controls.set_playing(true);
    let found = onsets(&render(&controls, RATE, BAR));

    // The track's swing is added to the song's and the sum kept between
    // none and full; the offset moves every step.
    let swing = (f64::from(song_swing) + f64::from(track_swing)).clamp(0.0, 1.0);
    let offset = f64::from(controls.track_param_named(HAT, "offset").unwrap());
    let expected: Vec<usize> = (0..17)
        .map(|step| {
            let late = if step % 2 == 1 {
                swing * (1.0 / 3.0)
            } else {
                0.0
            };
            sample_at(step as f64 + (late + offset), STEP as f64)
        })
        .filter(|sample| *sample < BAR)
        .collect();
    assert_eq!(
        found, expected,
        "song swing {song_swing}, track swing {track_swing}, offset {offset}"
    );
    found
}

#[test]
fn a_track_has_a_swing_of_its_own_on_top_of_the_songs() {
    // Alone it swings the track: at 0.75, odd steps are a quarter of a step
    // late, 1500 samples.
    let alone = hat_steps(0.0, 0.75, 0.0);
    assert_eq!(alone[..4], [0, 7_500, 12_000, 19_500]);
    // It adds to the song's swing.
    assert_eq!(hat_steps(0.25, 0.5, 0.0), alone);
    // It can take the song's swing away, as far as straight and no further.
    let straight = hat_steps(0.0, 0.0, 0.0);
    assert_eq!(hat_steps(0.5, -0.5, 0.0), straight);
    assert_eq!(hat_steps(0.5, -1.0, 0.0), straight);
    // And it stops at full swing.
    assert_eq!(hat_steps(0.8, 0.9, 0.0), hat_steps(1.0, 0.0, 0.0));
    hat_steps(0.35, -0.2, 0.0);

    // The other tracks keep the song's swing.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Swing, 0.75);
    set(&controls, HAT, "swing", -1.0);
    set(&controls, HAT, "level", 0.0);
    controls.set_step_notes(HAT, 1, &[hit(127)]);
    controls.set_step_notes(PERC, 1, &[hit(127)]);
    set(&controls, PERC, "reverb", 0.0);
    controls.set_playing(true);
    assert_eq!(onsets(&render(&controls, RATE, BAR)), [STEP + 1_500]);
}

#[test]
fn a_track_can_sit_behind_or_ahead_of_the_beat() {
    // Lazy: every hit an eighth of a step late.
    assert_eq!(hat_steps(0.0, 0.0, 0.125)[..3], [750, 6_750, 12_750]);
    // Rushed: early. The first hit of the song cannot be, and the hit that
    // opens the next bar is heard at the end of this one.
    let rushed = hat_steps(0.0, 0.0, -0.125);
    assert_eq!(rushed[..3], [0, 5_250, 11_250]);
    assert_eq!(rushed.last(), Some(&(BAR - 750)));
    // As far as it goes, and together with swing.
    hat_steps(0.0, 0.0, 0.5);
    hat_steps(0.0, 0.0, -0.5);
    hat_steps(0.5, 0.25, -0.07);
    hat_steps(1.0, 0.0, 0.33);

    // A nudge is on top of the offset.
    let controls = ticking();
    set(&controls, HAT, "offset", 0.25);
    controls.set_step_notes(HAT, 4, &[hit(127).with_nudge(-50)]);
    controls.set_step_notes(HAT, 8, &[hit(127).with_nudge(25).with_repeat(2)]);
    controls.set_playing(true);
    assert_eq!(
        onsets(&render(&controls, RATE, BAR)),
        [4 * STEP - 1_500, 8 * STEP + 3_000, 8 * STEP + 6_000]
    );
}

#[test]
fn a_synth_notes_end_moves_with_its_track() {
    let ends = |swing: f32, offset: f32, step: usize, length: u8| {
        let controls = Arc::new(Controls::new());
        for (name, value) in [("sustain", 1.0), ("release", 0.005), ("echo", 0.0)] {
            set(&controls, LEAD, name, value);
        }
        set(&controls, LEAD, "swing", swing);
        set(&controls, LEAD, "offset", offset);
        controls.set_step_notes(LEAD, step, &[Note::new(69, 100, length)]);
        controls.set_playing(true);
        voices_end(&controls, LEAD, BAR)
    };
    let release = ends(0.0, 0.0, 0, 1) - STEP;
    assert!(release > 0 && release < 600, "release took {release}");
    // A lazy track is late at both ends of a note.
    assert_eq!(ends(0.0, 0.25, 0, 2), 2 * STEP + 1_500 + release);
    assert_eq!(ends(0.0, -0.25, 2, 2), 4 * STEP - 1_500 + release);
    // Its own swing moves the end of a note that ends on an odd step.
    assert_eq!(ends(0.75, 0.0, 0, 1), STEP + 1_500 + release);
    assert_eq!(ends(0.75, 0.0, 1, 1), 2 * STEP + release);
}

#[test]
fn a_muted_track_is_silent_and_does_nothing_to_the_others() {
    // Every track of a set busy, most of it left to chance. `change` is
    // what one render does differently. (One set at a time: the other set's
    // kick ducks the same tracks.)
    let busy = |of_set: usize, change: &dyn Fn(&Controls)| {
        let controls = Arc::new(Controls::new());
        controls.set_global(GlobalParam::Swing, 0.3);
        // The set's side of the stage is the one heard.
        controls.set_global(GlobalParam::Side, side_of(of_set * SET) as f32);
        for track in of_set * SET..(of_set + 1) * SET {
            for step in (track % 3..16).step_by(2 + track % 3) {
                let chance = if track % SET == HAT { 100 } else { 60 };
                let note = Note::new(48 + track as u8, 100, 2).with_chance(chance);
                controls.set_step_notes(track, step, &[note]);
            }
        }
        change(&controls);
        controls.set_playing(true);
        render(&controls, RATE, 2 * BAR)
    };
    let everything: Vec<Vec<f32>> = (0..SETS).map(|of_set| busy(of_set, &|_| {})).collect();
    for (track, info) in TRACK_TABLE.iter().enumerate() {
        let id = info.id;
        let of_set = track / SET;
        let muted = busy(of_set, &|controls| set(controls, track, "mute", 1.0));
        assert!(muted != everything[of_set], "muting {id} is heard");
        // Sample for sample, muting is the track turned all the way down,
        // and whatever it does to the other tracks gone with it. The dice
        // are still thrown for its notes, so what the others play by chance
        // stays the same.
        let silent = busy(of_set, &|controls| match track % SET {
            KICK => {
                set(controls, track, "level", 0.0);
                for other in 0..TRACKS {
                    set(controls, other, "duck", 0.0);
                }
            }
            // Nothing here is left to chance, so taking its notes away
            // changes nothing else, and leaves the open hat unchoked.
            HAT => controls.clear_track(track),
            _ => set(controls, track, "level", 0.0),
        });
        assert!(muted == silent, "a muted {id} is exactly silent");
    }

    // A muted kick does not push the bass down.
    let bass = |kick_muted: bool, kick_plays: bool| {
        let controls = Arc::new(Controls::new());
        if kick_plays {
            controls.set_step_notes(KICK, 0, &[hit(127)]);
        }
        controls.set_step_notes(BASS, 0, &[Note::new(33, 127, 1)]);
        set(&controls, BASS, "duck", 1.0);
        set(&controls, KICK, "mute", if kick_muted { 1.0 } else { 0.0 });
        controls.set_playing(true);
        render(&controls, RATE, STEP)
    };
    assert!(bass(true, true) == bass(false, false));
    assert!(bass(false, true) != bass(false, false));
}

#[test]
fn muting_and_unmuting_take_hold_at_once_without_a_click() {
    let controls = Arc::new(Controls::new());
    // A long plain note on the keys.
    for (name, value) in [("sustain", 1.0), ("reverb", 0.0), ("chorus", 0.0)] {
        set(&controls, KEYS, name, value);
    }
    controls.set_global(GlobalParam::Length, 64.0);
    controls.set_step_notes(KEYS, 0, &[Note::new(57, 110, 60)]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let before = render_more(&mut engine, 24_000);
    assert!(peak(&before[12_000..]) > 0.05);
    assert!(controls.snapshot().levels[KEYS] > 0.05);

    set(&controls, KEYS, "mute", 1.0);
    let fading = render_more(&mut engine, 12_000);
    // It glides down instead of stopping dead.
    let largest_jump = fading
        .windows(2)
        .map(|pair| (pair[1] - pair[0]).abs())
        .fold(0.0, f32::max);
    assert!(largest_jump < 0.05, "a jump of {largest_jump}");
    let muted = render_more(&mut engine, 24_000);
    assert!(muted.iter().all(|sample| *sample == 0.0), "exact silence");
    controls.snapshot();
    render_more(&mut engine, 512);
    assert_eq!(controls.snapshot().levels[KEYS], 0.0, "and no level");

    // The note carried on underneath: unmuted, it is there again.
    set(&controls, KEYS, "mute", 0.0);
    let back = render_more(&mut engine, 24_000);
    assert!(peak(&back[12_000..]) > 0.05);
}

// --- the fill ---

/// A plain beat: kick on the beats, snare on two and four, hats on every
/// step, with ticking hats.
fn beat() -> Arc<Controls> {
    let controls = ticking();
    for step in 0..16 {
        controls.set_step_notes(HAT, step, &[hit(90)]);
        if step % 4 == 0 {
            controls.set_step_notes(KICK, step, &[hit(120)]);
        }
        if step % 8 == 4 {
            controls.set_step_notes(SNARE, step, &[hit(110)]);
        }
    }
    for track in 0..DRUM_TRACKS {
        set(&controls, track, "reverb", 0.0);
    }
    controls
}

/// Leaves one track audible.
fn solo(controls: &Controls, track: usize) {
    for other in (0..TRACKS).filter(|other| *other != track) {
        set(controls, other, "level", 0.0);
    }
}

#[test]
fn a_held_fill_takes_over_the_end_of_the_bar_and_only_that() {
    let hats = |fill: bool, length: f32| {
        let controls = beat();
        solo(&controls, HAT);
        controls.set_global(GlobalParam::Fill, if fill { 1.0 } else { 0.0 });
        controls.set_global(GlobalParam::FillLength, length);
        controls.set_playing(true);
        onsets(&render(&controls, RATE, 2 * BAR))
    };
    let plain = hats(false, 4.0);
    assert_eq!(plain.len(), 32);
    for length in [1, 4, 8, 16] {
        // The hats keep time until the fill, then make way for it, and are
        // back on the bar line.
        let filled = hats(true, length as f32);
        let kept: Vec<usize> = plain
            .iter()
            .copied()
            .filter(|sample| sample % BAR < (16 - length) * STEP)
            .collect();
        assert_eq!(filled, kept, "a fill of {length} steps");
    }

    // What plays instead is the snare and the tom, inside those steps.
    for (track, length) in [(SNARE, 4), (TOM, 4), (SNARE, 8), (TOM, 8)] {
        let controls = Arc::new(Controls::new());
        solo(&controls, track);
        set(&controls, track, "reverb", 0.0);
        // Short, so that a fill is over soon after its bar line.
        if track == SNARE {
            set(&controls, SNARE, "body_decay", 0.05);
            set(&controls, SNARE, "noise_decay", 0.05);
        } else {
            set(&controls, TOM, "decay", 0.1);
        }
        controls.set_global(GlobalParam::Fill, 1.0);
        controls.set_global(GlobalParam::FillLength, length as f32);
        controls.set_global(GlobalParam::Length, 64.0);
        controls.set_playing(true);
        let sound = render(&controls, RATE, 4 * BAR);
        for bar in 0..4 {
            let quiet = &sound[bar * BAR + 3 * STEP..bar * BAR + (16 - length) * STEP];
            assert!(
                quiet.iter().all(|sample| *sample == 0.0),
                "{} waits for the end of bar {bar}",
                TRACK_TABLE[track].id
            );
        }
        assert!(peak(&sound) > 0.05, "{} plays", TRACK_TABLE[track].id);
    }

    // The kick and everything that is not a drum play on underneath.
    let kicks = |fill: f32| {
        let controls = beat();
        solo(&controls, KICK);
        controls.set_global(GlobalParam::Fill, fill);
        controls.set_playing(true);
        render(&controls, RATE, 2 * BAR)
    };
    assert!(kicks(1.0) == kicks(0.0));
}

#[test]
fn a_fill_lands_on_the_next_bar_line_with_a_cymbal_and_a_kick() {
    // Nothing in the pattern at all: the fill, then the landing.
    let landing = |track: usize, held_for: usize| {
        let controls = Arc::new(Controls::new());
        solo(&controls, track);
        set(&controls, track, "reverb", 0.0);
        if track == CYMBAL {
            set(&controls, track, "decay", 0.05);
        }
        controls.set_global(GlobalParam::Fill, 1.0);
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let mut sound = render_more(&mut engine, held_for);
        controls.set_global(GlobalParam::Fill, 0.0);
        sound.extend(render_more(&mut engine, 3 * BAR - held_for));
        onsets(&sound)
    };
    // Held for two bars: both bar lines are marked, exactly, and the third
    // (no fill led to it) is not.
    assert_eq!(landing(CYMBAL, 2 * BAR - STEP), [BAR, 2 * BAR]);
    assert_eq!(landing(KICK, 2 * BAR - STEP), [BAR, 2 * BAR]);
    // Let go just before the bar line: it still lands.
    assert_eq!(landing(CYMBAL, BAR - 100), [BAR]);
    // Let go before the fill began: nothing happened.
    assert!(landing(CYMBAL, 7 * STEP).is_empty());
    assert!(landing(SNARE, 7 * STEP).is_empty());

    // Where the pattern has its own kick or cymbal on the bar line, that
    // is what plays, as written.
    let controls = Arc::new(Controls::new());
    solo(&controls, KICK);
    controls.set_step_notes(KICK, 0, &[hit(40)]);
    controls.set_playing(true);
    let written = render(&controls, RATE, 2 * BAR);
    controls.set_global(GlobalParam::Fill, 1.0);
    assert!(render(&controls, RATE, 2 * BAR) == written);

    // The step that is sounding says whether it is part of a fill.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Fill, 1.0);
    controls.set_global(GlobalParam::FillLength, 4.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    for step in 0..32 {
        render_more(&mut engine, STEP);
        let snapshot = controls.snapshot();
        assert_eq!(snapshot.step, Some(step % 16));
        assert_eq!(snapshot.fill, step % 16 >= 12, "step {step}");
    }
}

#[test]
fn fills_are_exact_differ_from_bar_to_bar_and_repeat_with_the_seed() {
    let fills = |seed: u32, bpm: f32| {
        let controls = Arc::new(Controls::new());
        for track in [SNARE, TOM] {
            set(&controls, track, "reverb", 0.0);
        }
        controls.set_tempo(bpm);
        controls.set_seed(seed);
        controls.set_global(GlobalParam::Fill, 1.0);
        controls.set_global(GlobalParam::FillLength, 8.0);
        controls.set_global(GlobalParam::Length, 64.0);
        controls.set_playing(true);
        controls
    };
    let first = render(&fills(1, 120.0), RATE, 8 * BAR);
    assert!(first == render(&fills(1, 120.0), RATE, 8 * BAR));
    assert!(first != render(&fills(2, 120.0), RATE, 8 * BAR));

    // Each bar's fill, as what was heard in its second half.
    let bars: Vec<&[f32]> = first.chunks(BAR).map(|bar| &bar[8 * STEP..]).collect();
    for (index, bar) in bars.iter().enumerate() {
        assert!(peak(bar) > 0.05, "bar {index} has a fill");
        for other in &bars[index + 1..] {
            assert!(bar != other, "two bars played the same fill");
        }
    }

    // It gets louder towards the bar line.
    let mut louder = 0;
    for bar in &bars {
        let energy = |part: &[f32]| part.iter().map(|sample| sample * sample).sum::<f32>();
        louder += usize::from(energy(&bar[4 * STEP..]) > energy(&bar[..4 * STEP]));
    }
    assert!(louder >= 7, "only {louder} of 8 fills build");

    // Every hit of a fill is on a step or an even division of one.
    for track in [SNARE, TOM] {
        let controls = fills(5, 97.0);
        solo(&controls, track);
        if track == SNARE {
            for (name, value) in [("body_decay", 0.02), ("noise_decay", 0.02)] {
                set(&controls, SNARE, name, value);
            }
        } else {
            set(&controls, TOM, "decay", 0.05);
        }
        let samples_per_step = 44_100.0 * 60.0 / 97.0 / 4.0;
        let frames = (samples_per_step * 64.0) as usize;
        let found = onsets(&render(&controls, 44_100.0, frames));
        assert!(found.len() >= 4, "{found:?}");
        for sample in found {
            let on_grid = (0..64 * 12)
                .any(|twelfth| sample_at(f64::from(twelfth) / 12.0, samples_per_step) == sample);
            assert!(on_grid, "a fill hit at {sample} is off the grid");
        }
    }
}

#[test]
fn holding_a_fill_does_not_change_what_chance_plays_elsewhere() {
    let kicks = |fill: f32| {
        let controls = Arc::new(Controls::new());
        solo(&controls, KICK);
        for step in 0..16 {
            // The first step is sure, so that the fill's own landing kick
            // has no room; the rest are left to chance, as are the hats
            // the fill replaces.
            let chance = if step == 0 { 100 } else { 50 };
            controls.set_step_notes(KICK, step, &[hit(120).with_chance(chance)]);
            controls.set_step_notes(HAT, step, &[hit(90).with_chance(50)]);
        }
        controls.set_global(GlobalParam::Fill, fill);
        controls.set_playing(true);
        render(&controls, RATE, 4 * BAR)
    };
    assert!(kicks(1.0) == kicks(0.0));
}

// --- the live roll ---

fn roll_rate(name: &str) -> f32 {
    ROLL_RATES
        .iter()
        .position(|rate| *rate == name)
        .unwrap_or_else(|| panic!("there is no roll rate {name}")) as f32
}

#[test]
fn a_held_roll_plays_on_exact_divisions_of_the_beat() {
    for (rate, spacing) in [
        ("1/4", 24_000),
        ("1/8", 12_000),
        ("1/8T", 8_000),
        ("1/16", 6_000),
        ("1/16T", 4_000),
        ("1/32", 3_000),
        ("1/32T", 2_000),
        ("1/64", 1_500),
    ] {
        let controls = ticking();
        controls.set_global(GlobalParam::RollRate, roll_rate(rate));
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        // The pad goes down at an odd moment and comes up at another.
        let mut sound = render_more(&mut engine, 7_777);
        assert!(controls.roll_on(HAT, 60, 110));
        sound.extend(render_more(&mut engine, 50_001));
        assert!(controls.roll_off(HAT));
        sound.extend(render_more(&mut engine, 48_000));
        let expected: Vec<usize> = (0..)
            .map(|line| line * spacing)
            .skip_while(|sample| *sample < 7_777)
            .take_while(|sample| *sample < 7_777 + 50_001)
            .collect();
        assert!(!expected.is_empty());
        assert_eq!(onsets(&sound), expected, "a roll at {rate}");
    }
}

#[test]
fn a_roll_keeps_exact_time_at_any_tempo_and_follows_its_rate() {
    // Nothing a whole number of samples, in odd-sized blocks.
    let controls = ticking();
    controls.set_tempo(97.0);
    controls.set_global(GlobalParam::RollRate, roll_rate("1/16T"));
    controls.set_playing(true);
    let rate = 44_100.0;
    let samples_per_step = f64::from(rate) * 60.0 / 97.0 / 4.0;
    let mut engine = Engine::new(rate, Arc::clone(&controls));
    let mut sound = render_more(&mut engine, 1_000);
    controls.roll_on(HAT, 60, 110);
    for block in [1, 7, 64, 441, 512, 1_000].into_iter().cycle().take(600) {
        sound.extend(render_more(&mut engine, block));
    }
    let found = onsets(&sound);
    let expected: Vec<usize> = (1..)
        .map(|line| sample_at(f64::from(line) * (2.0 / 3.0), samples_per_step))
        .take_while(|sample| *sample < sound.len())
        .collect();
    assert!(expected.len() > 20);
    assert_eq!(found, expected);

    // Turning the rate while it is held moves it to the new grid.
    let controls = ticking();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.roll_on(HAT, 60, 110);
    let mut sound = render_more(&mut engine, 2 * STEP + 10);
    controls.set_global(GlobalParam::RollRate, roll_rate("1/32"));
    sound.extend(render_more(&mut engine, 2 * STEP));
    assert_eq!(
        onsets(&sound),
        [0, 6_000, 12_000, 15_000, 18_000, 21_000, 24_000]
    );

    // A second press on the same track changes how hard it is hit, not
    // when.
    controls.set_global(GlobalParam::RollRate, roll_rate("1/16"));
    render_more(&mut engine, 2 * STEP - 10);
    controls.snapshot();
    controls.roll_on(HAT, 60, 20);
    let quiet = render_more(&mut engine, 2 * STEP);
    assert_eq!(onsets(&quiet), [0, 6_000]);
    assert!(peak(&quiet) < peak(&sound) * 0.5);
}

#[test]
fn a_roll_works_while_stopped_and_on_any_track() {
    // Stopped, it begins at once and keeps the tempo.
    let controls = ticking();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut sound = render_more(&mut engine, 5_000);
    controls.roll_on(HAT, 60, 110);
    sound.extend(render_more(&mut engine, 20_000));
    controls.roll_off(HAT);
    sound.extend(render_more(&mut engine, 20_000));
    assert_eq!(onsets(&sound), [5_000, 11_000, 17_000, 23_000]);
    assert_eq!(controls.snapshot().step, None, "the transport is stopped");

    // Starting the transport lines it up with the song.
    controls.roll_on(HAT, 60, 110);
    render_more(&mut engine, 1_234);
    controls.set_playing(true);
    let playing = render_more(&mut engine, 3 * STEP);
    assert_eq!(onsets(&playing), [0, 6_000, 12_000]);
    // The panic button ends a roll.
    controls.all_notes_off();
    assert!(
        render_more(&mut engine, BAR)[STEP..]
            .iter()
            .all(|sample| *sample == 0.0)
    );

    // On a synth it strikes the note again each time.
    let controls = Arc::new(Controls::new());
    for (name, value) in [("decay", 0.02), ("sustain", 0.0), ("echo", 0.0)] {
        set(&controls, LEAD, name, value);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.roll_on(LEAD, 72, 110);
    let sound = render_more(&mut engine, 4 * STEP);
    assert_eq!(controls.snapshot().notes[LEAD], Some(72));
    for strike in 0..4 {
        let start = strike * STEP;
        let front = peak(&sound[start..start + 400]);
        let back = peak(&sound[start + 4_000..start + 5_000]);
        assert!(front > 0.05 && back < front * 0.2, "strike {strike}");
    }
    assert!(!controls.roll_on(TRACKS, 60, 100), "no such track");
    assert!(!controls.roll_off(TRACKS));
}

// --- everything at once ---

#[test]
fn the_new_feel_does_not_depend_on_block_size() {
    let busy = || {
        let controls = Arc::new(Controls::new());
        controls.set_tempo(133.0);
        controls.set_global(GlobalParam::Swing, 0.4);
        controls.set_global(GlobalParam::Fill, 1.0);
        controls.set_global(GlobalParam::FillLength, 6.0);
        for track in 0..TRACKS {
            for step in (track % 4..16).step_by(1 + track % 3) {
                let note = Note::new(40 + (track * 3 + step) as u8, 100, 2)
                    .with_nudge(((track * 37 + step * 11) % 101) as i8 - 50)
                    .with_repeat(1 + ((track + step) % 8) as u8)
                    .with_chance(if step % 3 == 0 { 60 } else { 100 });
                controls.set_step_notes(track, step, &[note]);
            }
            set(&controls, track, "swing", track as f32 / 5.0 - 1.0);
            set(&controls, track, "offset", track as f32 / 10.0 - 0.5);
        }
        set(&controls, PERC, "mute", 1.0);
        controls.set_playing(true);
        controls
    };
    const FRAMES: usize = 90_000;
    let controls = busy();
    let mut engine = Engine::new(44_100.0, Arc::clone(&controls));
    let whole = render_more(&mut engine, FRAMES);

    let controls = busy();
    let mut engine = Engine::new(44_100.0, Arc::clone(&controls));
    let mut chopped = Vec::new();
    for size in [1, 7, 64, 441, 512, 1_000].into_iter().cycle() {
        if chopped.len() >= FRAMES {
            break;
        }
        chopped.extend(render_more(&mut engine, size.min(FRAMES - chopped.len())));
    }
    assert!(peak(&whole) > 0.1);
    assert!(whole == chopped, "block size changed the output");
}

// --- the ride ---

/// A ride with every knob the cymbal has beyond the hat's turned up, its
/// ping ringing on after its wash.
fn ride(controls: &Controls, ping: f32, darken: f32) {
    for (name, value) in [
        ("reverb", 0.0),
        ("decay", 2.2),
        ("tone", 2_500.0),
        ("high_cut", 9_000.0),
        ("metal", 0.05),
        ("ping", ping),
        ("ping_pitch", 2_800.0),
        ("ping_decay", 4.0),
        ("tick", 0.5),
        ("swell", 0.01),
        ("darken", darken),
    ] {
        set(controls, CYMBAL, name, value);
    }
}

fn one_ride_hit(ping: f32, darken: f32, frames: usize) -> Vec<f32> {
    let controls = Arc::new(Controls::new());
    ride(&controls, ping, darken);
    controls.set_step_notes(CYMBAL, 0, &[hit(110)]);
    controls.set_global(GlobalParam::Length, 64.0);
    controls.set_playing(true);
    render(&controls, RATE, frames)
}

/// How bright a stretch of sound is: the energy of its steps from sample to
/// sample against its own, which grows with the square of the frequency.
fn brightness(sound: &[f32]) -> f32 {
    let steps: f32 = sound
        .windows(2)
        .map(|pair| (pair[1] - pair[0]).powi(2))
        .sum();
    steps / sound.iter().map(|sample| sample * sample).sum::<f32>()
}

#[test]
fn a_ride_rings_with_its_ping_and_still_ends_in_exact_silence() {
    // Four bars at 120 are eight seconds: the ride is over long before the
    // loop comes round again.
    let sound = one_ride_hit(0.4, 0.6, BAR * 4);
    assert!(sound[0] != 0.0, "it starts on the sample it is due");
    assert_eq!(onsets(&sound), [0], "one hit, then exact silence");
    assert!(peak(&sound) < 0.9);
    // The stick's tick: the first two milliseconds have far more in them
    // than the same ride's without it.
    let energy = |sound: &[f32]| sound.iter().map(|sample| sample * sample).sum::<f32>();
    let controls = Arc::new(Controls::new());
    ride(&controls, 0.4, 0.6);
    set(&controls, CYMBAL, "tick", 0.0);
    controls.set_step_notes(CYMBAL, 0, &[hit(110)]);
    controls.set_playing(true);
    let untouched = render(&controls, RATE, 960);
    let (struck, soft) = (energy(&sound[..96]), energy(&untouched[..96]));
    assert!(
        struck > soft * 3.0,
        "a tick on the front: {struck} against {soft}"
    );
    // The ping rings on after the wash: the same ride without it is over
    // sooner, and quieter two seconds in.
    let rings = |sound: &[f32]| sound.iter().rposition(|sample| *sample != 0.0).unwrap();
    let washed = one_ride_hit(0.0, 0.6, BAR * 4);
    assert!(
        rings(&sound) > rings(&washed),
        "{} {}",
        rings(&sound),
        rings(&washed)
    );
    let late = STEP * 16..STEP * 20;
    let (pinged, plain) = (peak(&sound[late.clone()]), peak(&washed[late]));
    assert!(
        pinged > plain * 2.0,
        "the ping is what is left: {pinged} against {plain}"
    );
}

#[test]
fn a_darkening_wash_loses_its_highs_as_it_fades() {
    // The wash alone, with and without darkening: alike at the strike,
    // darker later on.
    let plain = one_ride_hit(0.0, 0.0, RATE as usize * 2);
    let dark = one_ride_hit(0.0, 1.0, RATE as usize * 2);
    let (early, late) = (0..2_400, 24_000..33_600);
    let (plain_early, dark_early) = (brightness(&plain[early.clone()]), brightness(&dark[early]));
    let (plain_late, dark_late) = (brightness(&plain[late.clone()]), brightness(&dark[late]));
    let (plain_fall, dark_fall) = (plain_late / plain_early, dark_late / dark_early);
    assert!(
        dark_fall < plain_fall * 0.7,
        "{dark_early} to {dark_late}, {plain_early} to {plain_late}"
    );
}

#[test]
fn a_ride_does_not_depend_on_block_size() {
    let played = || {
        let controls = Arc::new(Controls::new());
        ride(&controls, 0.5, 0.7);
        set(&controls, CYMBAL, "swell", 0.03);
        for step in [0, 3, 4, 6, 8, 11, 12, 14] {
            controls.set_step_notes(CYMBAL, step, &[hit(60 + step as u8 * 4)]);
        }
        controls.set_global(GlobalParam::Length, 16.0);
        controls.set_playing(true);
        controls
    };
    const FRAMES: usize = 100_000;
    let whole = render_more(&mut Engine::new(44_100.0, played()), FRAMES);
    let mut engine = Engine::new(44_100.0, played());
    let mut chopped = Vec::new();
    for size in [1, 7, 64, 441, 512, 1_000].into_iter().cycle() {
        if chopped.len() >= FRAMES {
            break;
        }
        chopped.extend(render_more(&mut engine, size.min(FRAMES - chopped.len())));
    }
    assert!(peak(&whole) > 0.05);
    assert!(whole == chopped, "block size changed the output");
}
