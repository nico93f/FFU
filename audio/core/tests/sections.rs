//! A song of sections, rendered offline: its boundaries, mutes, changes over
//! time, jumps, the end, and that a song of one loop is untouched by any of
//! it.

use std::sync::Arc;

use groovebox_core::params::{HAT, KEYS, KICK, SNARE};
use groovebox_core::{
    BEAT_WORDS, Change, Controls, Engine, GlobalParam, HandoverState, Note, SILENCE, STEPS_PER_BAR,
    Target,
};

/// At 120 BPM and 48 kHz a step is exactly 6000 samples.
const RATE: f32 = 48_000.0;
const STEP: usize = 6_000;
const BAR: usize = STEP * STEPS_PER_BAR;

fn hit() -> [Note; 1] {
    [Note::new(60, 127, 1)]
}

fn render(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out
}

fn left(frames: &[[f32; 2]]) -> Vec<f32> {
    frames.iter().map(|frame| frame[0]).collect()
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

/// The hat alone, dry, at 120 BPM: there is exact silence between its hits.
fn dry() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    controls.set_tempo(120.0);
    controls.set_global(GlobalParam::ReverbLevel, 0.0);
    for track in [HAT, KICK, SNARE] {
        controls.set_track_param_named(track, "reverb", 0.0);
        controls.set_track_param_named(track, "echo", 0.0);
    }
    controls
}

/// Section 0: the hat on the first beat of its one-bar loop, one bar.
/// Section 1: the hat on the second and fourth beats of a one-bar loop,
/// played for two bars. Section 2: as long as its loop, the hat on the
/// third beat of a two-bar loop's second bar.
fn three_sections() -> Arc<Controls> {
    let controls = dry();
    controls.set_section_notes(0, HAT, 0, &hit());
    controls.set_section_length(0, HAT, 16);
    controls.set_section_bars(0, 1);
    controls.set_section_notes(1, HAT, 4, &hit());
    controls.set_section_notes(1, HAT, 12, &hit());
    controls.set_section_length(1, HAT, 16);
    controls.set_section_bars(1, 2);
    controls.set_section_notes(2, HAT, 24, &hit());
    controls.set_section_length(2, HAT, 32);
    for section in 0..3 {
        for track in 0..groovebox_core::TRACKS {
            if track != HAT {
                controls.set_section_length(section, track, 16);
            }
        }
    }
    controls.set_arrangement(&[0, 1, 2]);
    controls
}

#[test]
fn every_section_starts_on_the_exact_sample_of_its_bar_line() {
    let controls = three_sections();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Five bars of song, then round to the top.
    let heard = onsets(&left(&render(&mut engine, 6 * BAR)));
    let expected = [
        0,
        BAR + 4 * STEP,
        BAR + 12 * STEP,
        2 * BAR + 4 * STEP,
        2 * BAR + 12 * STEP,
        3 * BAR + BAR + 8 * STEP,
        5 * BAR,
    ];
    assert_eq!(heard, expected);
}

#[test]
fn the_snapshot_says_where_the_song_is() {
    let controls = three_sections();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut seen = Vec::new();
    for _ in 0..(6 * BAR / 512) {
        render(&mut engine, 512);
        let state = controls.snapshot();
        let at = (state.entry, state.section, state.section_step, state.place);
        if seen.last() != Some(&at) {
            seen.push(at);
        }
    }
    let places: Vec<(Option<usize>, Option<u64>)> = seen
        .iter()
        .map(|(entry, _, _, place)| (*entry, *place))
        .collect();
    // Every step is reported once, in order: 16 of the first entry, 32 of
    // the second, 32 of the third, then round to the first again.
    let firsts = |entry: usize| places.iter().position(|(at, _)| *at == Some(entry));
    assert_eq!(
        seen[firsts(1).unwrap()],
        (Some(1), Some(1), Some(0), Some(16))
    );
    assert_eq!(
        seen[firsts(2).unwrap()],
        (Some(2), Some(2), Some(0), Some(48))
    );
    let after = firsts(2).unwrap();
    let round = after
        + places[after..]
            .iter()
            .position(|(at, _)| *at == Some(0))
            .unwrap();
    assert_eq!(
        seen[round],
        (Some(0), Some(0), Some(0), Some(0)),
        "round from the top"
    );
    assert!(!controls.snapshot().ended);
    // And a song of one loop says none of it.
    let plain = dry();
    plain.set_step_notes(HAT, 0, &hit());
    plain.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&plain));
    render(&mut engine, BAR);
    let state = plain.snapshot();
    assert_eq!(
        (state.entry, state.section, state.place),
        (None, None, None)
    );
}

#[test]
fn a_song_that_ends_plays_nothing_more_and_says_so() {
    let controls = three_sections();
    controls.set_ends(true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let song = render(&mut engine, 5 * BAR);
    assert!(!controls.snapshot().ended, "not before its end");
    let after = render(&mut engine, 3 * BAR);
    assert!(controls.snapshot().ended);
    assert_eq!(onsets(&left(&song)).len(), 6);
    assert!(onsets(&left(&after)).is_empty(), "nothing after the end");
    // Started again, it plays from the top.
    controls.set_playing(false);
    render(&mut engine, 512);
    controls.set_playing(true);
    let again = left(&render(&mut engine, BAR));
    assert_eq!(onsets(&again), [0]);
    assert!(!controls.snapshot().ended);
}

#[test]
fn a_track_muted_on_a_bar_plays_nothing_that_starts_there() {
    let controls = dry();
    for step in (0..16).step_by(4) {
        controls.set_section_notes(0, HAT, step, &hit());
    }
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 4);
    controls.set_bar_mutes(0, HAT, 0b0010);
    controls.set_arrangement(&[0]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&left(&render(&mut engine, 4 * BAR)));
    let expected: Vec<usize> = [0, 2, 3]
        .iter()
        .flat_map(|bar| (0..4).map(move |beat| bar * BAR + beat * 4 * STEP))
        .collect();
    assert_eq!(heard, expected, "bar 1 is muted, and only bar 1");
}

#[test]
fn a_track_back_from_a_muted_bar_keeps_the_edge_of_its_downbeat() {
    // A kick (a sine, the same every time) on each bar line, muted on bar 1:
    // the one on bar 2 is as loud from its first sample as the one on bar 0,
    // not faded in.
    let controls = dry();
    controls.set_section_notes(0, KICK, 0, &hit());
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 4);
    controls.set_bar_mutes(0, KICK, 0b0010);
    controls.set_arrangement(&[0]);
    controls.set_playing(true);
    let out = left(&render(
        &mut Engine::new(RATE, Arc::clone(&controls)),
        3 * BAR,
    ));
    let loudest = |from: usize| {
        out[from..from + 400]
            .iter()
            .fold(0.0_f32, |most, sample| most.max(sample.abs()))
    };
    assert!(loudest(BAR) < 1e-3, "muted");
    assert!(
        (loudest(2 * BAR) / loudest(0) - 1.0).abs() < 0.01,
        "{} against {}",
        loudest(2 * BAR),
        loudest(0)
    );
}

/// A song whose sections have every kind of change: a sweep of the master
/// filter, a set of the echo throw, a sweep of a track's knob, mutes.
fn busy_song() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    controls.set_tempo(123.0);
    for section in 0..2 {
        for step in 0..16 {
            if step % 4 == 0 {
                controls.set_section_notes(section, KICK, step, &hit());
            }
            controls.set_section_notes(section, HAT, step, &[Note::new(60, 90, 1)]);
            if step % 8 == 0 {
                let chord = [48, 55, 60, 64].map(|pitch| Note::new(pitch + section as u8, 100, 6));
                controls.set_section_notes(section, KEYS, step, &chord);
            }
        }
        for track in 0..groovebox_core::TRACKS {
            controls.set_section_length(section, track, 16);
        }
        controls.set_section_bars(section, 2);
    }
    let cutoff = Target::Global(GlobalParam::Cutoff);
    let throw = Target::Global(GlobalParam::Throw);
    let keys_cutoff = Target::named("keys.cutoff").unwrap();
    controls.set_changes(
        0,
        &[
            Change::sweep(cutoff, 0.0, 32.0, 200.0, 18_000.0),
            Change::set(throw, 28.0, 1.0),
        ],
    );
    controls.set_changes(1, &[Change::sweep(keys_cutoff, 4.0, 20.0, 300.0, 9_000.0)]);
    controls.set_bar_mutes(1, KICK, 0b10);
    controls.set_arrangement(&[0, 1, 0]);
    controls.set_seed(7);
    controls
}

#[test]
fn a_song_of_sections_does_not_depend_on_block_size() {
    let frames = (6.2 * 4.0 * 60.0 / 123.0 * RATE) as usize;
    let whole = {
        let controls = busy_song();
        controls.set_playing(true);
        render(&mut Engine::new(RATE, controls), frames)
    };
    let chopped = {
        let controls = busy_song();
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, controls);
        let mut out = vec![[0.0; 2]; frames];
        let mut rest = &mut out[..];
        let sizes = [1, 7, 64, 333, 512, 1024, 4096, 13, 200];
        let mut index = 0;
        while !rest.is_empty() {
            let size = sizes[index % sizes.len()].min(rest.len());
            let (block, tail) = rest.split_at_mut(size);
            engine.render(block);
            rest = tail;
            index += 1;
        }
        out
    };
    assert!(whole.iter().any(|frame| frame[0] != 0.0));
    assert!(whole == chopped, "block size changed the output");
}

#[test]
fn a_sweep_moves_the_filter_along_the_knob() {
    let controls = busy_song();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // 123 BPM: a bar is 4 * 60 / 123 seconds.
    let bar = (4.0 * 60.0 / 123.0 * RATE) as usize;
    render(&mut engine, 16);
    let start = controls.snapshot().cutoff;
    assert!(
        (start - 200.0).abs() < 1.0,
        "from its first sample: {start}"
    );
    render(&mut engine, bar - 16);
    // Half way along an exponential knob from 200 Hz to 18 kHz is 1897 Hz.
    let middle = controls.snapshot().cutoff;
    assert!((middle / 1_897.0 - 1.0).abs() < 0.03, "{middle}");
    render(&mut engine, bar - 600);
    let late = controls.snapshot().cutoff;
    assert!(late > 15_000.0, "{late}");
    // The next section changes nothing on the master: it is back to the
    // controls' own value (the default, open).
    render(&mut engine, bar);
    assert!((controls.snapshot().cutoff - 18_000.0).abs() < 1.0);
    // And the echo throw was held for the last bar of the first section.
    let mut thrown = false;
    let controls = busy_song();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    for _ in 0..(2 * bar / 512) {
        render(&mut engine, 512);
        thrown |= controls.deck()[8] > 0.5;
    }
    assert!(thrown, "the throw opened");
    render(&mut engine, bar / 2);
    assert!(
        controls.deck()[8] < 0.5,
        "and let go when the section ended"
    );
}

/// Iteration 16, package E: a section's changes written again while it
/// plays (a hand taking a knob over from its lane, and letting go of it)
/// are heard from the next block, not from the next bar line, where a knob
/// held still would next have been looked at.
#[test]
fn changes_written_again_while_their_section_plays_are_heard_at_once() {
    let controls = dry();
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 4);
    let cutoff = Target::Global(GlobalParam::Cutoff);
    controls.set_changes(0, &[Change::set(cutoff, 0.0, 300.0)]);
    controls.set_arrangement(&[0]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render(&mut engine, BAR / 4);
    let held = controls.snapshot().cutoff;
    assert!((held - 300.0).abs() < 1.0, "held by its change: {held}");
    // A quarter of the way into the bar, the change is taken away: the
    // song's own (open) at once, a bar line or not (gliding there over the
    // ten milliseconds every knob glides).
    controls.set_changes(0, &[]);
    render(&mut engine, 4_096);
    let free = controls.snapshot().cutoff;
    assert!(free > 17_000.0, "let go at once: {free}");
    // And put back: held again from the next block.
    controls.set_changes(0, &[Change::set(cutoff, 0.0, 300.0)]);
    render(&mut engine, 4_096);
    let again = controls.snapshot().cutoff;
    assert!((again - 300.0).abs() < 20.0, "held again at once: {again}");
    // A sweep written in the middle of the bar is heard where it is by now.
    controls.set_changes(0, &[Change::sweep(cutoff, 0.0, 64.0, 200.0, 18_000.0)]);
    render(&mut engine, 4_096);
    let along = controls.snapshot().cutoff;
    assert!(
        along > 250.0 && along < 400.0,
        "on its way, a little: {along}"
    );
}

#[test]
fn a_jump_lands_on_the_next_bar_line_or_at_once() {
    let controls = three_sections();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render(&mut engine, BAR / 4);
    controls.jump(2, false);
    let heard = onsets(&left(&render(&mut engine, 3 * BAR)));
    // Entry 2 from the next bar line (bar 1): its hit is on the second bar
    // of its loop, the song's bar 2; then round to the top, on bar 3.
    assert_eq!(heard, [2 * BAR + 8 * STEP - BAR / 4, 3 * BAR - BAR / 4]);
    assert_eq!(controls.snapshot().entry, Some(0), "then on round the song");
    // At once: from the next step, at the same place in the bar.
    let controls = three_sections();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // (Late enough in the bar for the first hit to have died away.)
    let from = 6 * STEP + 100;
    render(&mut engine, from);
    controls.jump(1, true);
    let heard = onsets(&left(&render(&mut engine, BAR)));
    // The next step read is the bar's ninth: entry 1 from its ninth step.
    // Its hits are on the fifth and thirteenth of its loop.
    assert_eq!(heard, [12 * STEP - from, 20 * STEP - from]);
    let state = controls.snapshot();
    assert_eq!(state.entry, Some(1));
    // Asked while stopped, it is where the song starts.
    let controls = three_sections();
    controls.jump(1, false);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    assert_eq!(
        onsets(&left(&render(&mut engine, BAR))),
        [4 * STEP, 12 * STEP]
    );
}

#[test]
fn an_entry_held_goes_round_by_itself() {
    let controls = three_sections();
    controls.set_holds(true);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = onsets(&left(&render(&mut engine, 3 * BAR)));
    assert_eq!(heard, [0, BAR, 2 * BAR], "the first entry, again and again");
    // Let go of: the bar already read (a step ahead) is the first entry
    // again, and then the song moves on.
    controls.set_holds(false);
    let heard = onsets(&left(&render(&mut engine, 2 * BAR)));
    assert_eq!(
        heard,
        [0, BAR + 4 * STEP, BAR + 12 * STEP],
        "and on to the next"
    );
}

#[test]
fn a_song_of_one_section_that_goes_round_plays_as_the_loop_did() {
    let fill = |controls: &Controls, section: usize| {
        for step in 0..32 {
            if step % 4 == 0 {
                controls.set_section_notes(section, KICK, step, &hit());
            }
            let chance = if step % 3 == 0 { 50 } else { 100 };
            controls.set_section_notes(
                section,
                HAT,
                step,
                &[Note::new(60, 90, 1).with_chance(chance).with_nudge(10)],
            );
            if step % 8 == 0 {
                let chord = [48, 55, 60, 64].map(|pitch| Note::new(pitch, 100, 6));
                controls.set_section_notes(section, KEYS, step, &chord);
            }
        }
        for track in 0..groovebox_core::TRACKS {
            controls.set_section_length(section, track, if track == HAT { 32 } else { 16 });
        }
    };
    let song = |arranged: bool| {
        let controls = Arc::new(Controls::new());
        controls.set_global(GlobalParam::Swing, 0.4);
        controls.set_global(GlobalParam::Fill, 1.0);
        fill(&controls, 0);
        if arranged {
            controls.set_arrangement(&[0]);
        }
        controls.set_seed(3);
        controls.set_playing(true);
        render(&mut Engine::new(RATE, controls), 6 * BAR)
    };
    assert!(song(true) == song(false));
}

#[test]
fn a_handover_lands_in_the_section_playing() {
    let controls = three_sections();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render(&mut engine, BAR / 2);
    let id = controls.begin_handover().unwrap();
    assert!(controls.handover_track(id, SNARE, 16));
    controls.handover_step(id, SNARE, 8, &hit());
    controls.queue_handover(id, Some(1), false);
    render(&mut engine, BAR);
    let HandoverState::Landed { section, count, .. } = controls.handover(id) else {
        panic!("it should have landed");
    };
    assert_eq!((section, count), (1, Some(16)));
    assert!(controls.finish_handover(id));
    assert_eq!(controls.section_notes(1, SNARE, 8)[0], Some(hit()[0]));
    assert!(
        controls.section_notes(0, SNARE, 8)[0].is_none(),
        "the others keep theirs"
    );
    assert_eq!(controls.section_length(1, SNARE), Some(16));
}

#[test]
fn a_follower_with_a_loop_of_its_own_stays_on_the_bar_lines() {
    // The leader plays a song of sections and jumps about; the follower's
    // one-bar loop (a hit on each bar line) keeps every bar line.
    let leader = three_sections();
    leader.set_playing(true);
    let follower = dry();
    follower.set_step_notes(HAT, 0, &hit());
    follower.set_playing(true);
    assert!(follower.follow(&leader));
    let mut leading = Engine::new(RATE, Arc::clone(&leader));
    let mut following = Engine::new(RATE, Arc::clone(&follower));
    let mut heard = Vec::new();
    for block in 0..(6 * BAR / 500) {
        if block == 30 {
            leader.jump(2, true);
        }
        if block == 200 {
            leader.jump(1, false);
        }
        leading.render(&mut vec![[0.0; 2]; 500]);
        heard.extend(left(&render(&mut following, 500)));
    }
    let expected: Vec<usize> = (0..6).map(|bar| bar * BAR).collect();
    assert_eq!(onsets(&heard)[..6], expected[..]);
}

/// The hat on every beat of a one-bar loop, played for `bars` bars, dry.
fn hat_on_every_beat(bars: usize) -> Arc<Controls> {
    let controls = dry();
    for step in (0..16).step_by(4) {
        controls.set_section_notes(0, HAT, step, &hit());
    }
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, bars);
    controls.set_arrangement(&[0]);
    controls
}

#[test]
fn a_track_muted_on_a_beat_plays_nothing_that_starts_there() {
    let controls = hat_on_every_beat(2);
    // The second beat of the first bar, and the last of the second.
    controls.set_beat_mutes(0, HAT, [1 << 1 | 1 << 7, 0, 0, 0]);
    controls.set_playing(true);
    let heard = onsets(&left(&render(
        &mut Engine::new(RATE, Arc::clone(&controls)),
        2 * BAR,
    )));
    let expected: Vec<usize> = [0, 2, 3, 4, 5, 6]
        .iter()
        .map(|beat| beat * 4 * STEP)
        .collect();
    assert_eq!(heard, expected, "beats 2 and 8 are muted, and only those");
}

#[test]
fn a_kick_out_for_a_beat_comes_back_with_its_edge() {
    // The hiccup before a drop: the kick on every beat, out on the last of
    // the first bar; the next bar's downbeat is as loud as the first.
    let controls = dry();
    for step in (0..16).step_by(4) {
        controls.set_section_notes(0, KICK, step, &hit());
    }
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 2);
    controls.set_beat_mutes(0, KICK, [1 << 3, 0, 0, 0]);
    controls.set_arrangement(&[0]);
    controls.set_tempo(130.0);
    controls.set_playing(true);
    let bar = (4.0 * 60.0 / 130.0 * RATE) as usize;
    let out = left(&render(
        &mut Engine::new(RATE, Arc::clone(&controls)),
        bar + 2_000,
    ));
    let loudest = |from: usize| {
        out[from..from + 400]
            .iter()
            .fold(0.0_f32, |most, sample| most.max(sample.abs()))
    };
    let beat = bar / 4;
    assert!(loudest(3 * beat + 2_400) < 1e-3, "out for its beat");
    assert!(
        loudest(bar + 1) > loudest(0) * 0.99,
        "{} against {}",
        loudest(bar + 1),
        loudest(0)
    );
}

#[test]
fn a_beat_of_silence_is_silent_to_the_sample_echo_and_room_included() {
    // The kick on every beat, wet: a long room and an echo, so that its
    // tails ring through every beat but the silent one.
    let controls = dry();
    controls.set_global(GlobalParam::ReverbLevel, 0.8);
    controls.set_global(GlobalParam::ReverbTime, 4.0);
    controls.set_track_param_named(KICK, "reverb", 0.6);
    controls.set_track_param_named(KICK, "echo", 0.5);
    for step in (0..16).step_by(4) {
        controls.set_section_notes(0, KICK, step, &hit());
    }
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 2);
    controls.set_arrangement(&[0]);
    // Silent on the last beat of the first bar.
    controls.set_beat_mutes(0, SILENCE, [1 << 3, 0, 0, 0]);
    controls.set_playing(true);
    let out = left(&render(
        &mut Engine::new(RATE, Arc::clone(&controls)),
        2 * BAR,
    ));
    let beat = 4 * STEP;
    // It fades out over its first few milliseconds, then nothing at all.
    let fade = (0.004 * RATE) as usize + 1;
    assert!(
        out[3 * beat + fade..4 * beat]
            .iter()
            .all(|sample| *sample == 0.0),
        "silent"
    );
    assert!(
        out[3 * beat - 400..3 * beat]
            .iter()
            .any(|sample| *sample != 0.0)
    );
    // The next bar's downbeat is back with its edge: as loud as the first.
    let loudest = |from: usize| {
        out[from..from + 400]
            .iter()
            .fold(0.0_f32, |most, sample| most.max(sample.abs()))
    };
    assert!(
        loudest(BAR) > loudest(0) * 0.95,
        "{} against {}",
        loudest(BAR),
        loudest(0)
    );
    // Without the silence, the same beat rings.
    controls.set_beat_mutes(0, SILENCE, [0; BEAT_WORDS]);
    let plain = left(&render(&mut Engine::new(RATE, Arc::clone(&controls)), BAR));
    assert!(
        plain[3 * beat + fade..4 * beat]
            .iter()
            .all(|sample| *sample != 0.0)
    );
}

/// A riser swept up over the second and third bars of a four-bar section
/// with nothing else in it, and let go of at the end of the third (as the
/// laptop's lane writes it).
fn riser_song() -> Arc<Controls> {
    let controls = dry();
    for track in 0..groovebox_core::TRACKS {
        controls.set_section_length(0, track, 16);
    }
    controls.set_section_bars(0, 4);
    let riser = Target::Global(GlobalParam::Riser);
    controls.set_changes(
        0,
        &[
            Change::sweep(riser, 16.0, 32.0, 0.0, 1.0),
            Change::set(riser, 48.0, 0.0),
        ],
    );
    controls.set_arrangement(&[0]);
    controls
}

#[test]
fn a_riser_rises_over_its_bars_and_stops_where_it_is_let_go_of() {
    let controls = riser_song();
    controls.set_global(GlobalParam::ReverbLevel, 0.7);
    controls.set_playing(true);
    let out = left(&render(&mut Engine::new(RATE, controls), 4 * BAR));
    assert!(
        out[..BAR].iter().all(|sample| *sample == 0.0),
        "nothing before it"
    );
    let power = |from: usize, to: usize| {
        out[from..to]
            .iter()
            .map(|sample| sample * sample)
            .sum::<f32>()
            / (to - from) as f32
    };
    let bright = |from: usize, to: usize| {
        out[from..to]
            .windows(2)
            .map(|pair| (pair[1] - pair[0]).powi(2))
            .sum::<f32>()
            / out[from..to]
                .iter()
                .map(|sample| sample * sample)
                .sum::<f32>()
    };
    let quarters: Vec<usize> = (0..=4).map(|quarter| BAR + quarter * BAR / 2).collect();
    for pair in quarters.windows(3) {
        let (before, after) = ((pair[0], pair[1]), (pair[1], pair[2]));
        assert!(
            power(after.0, after.1) > power(before.0, before.1) * 1.4,
            "louder as it rises"
        );
        assert!(
            bright(after.0, after.1) > bright(before.0, before.1) * 1.2,
            "and brighter"
        );
    }
    // Let go of at the end of the third bar: its room rings on a while, and
    // fades.
    let tail = power(3 * BAR, 3 * BAR + BAR / 4);
    let late = power(4 * BAR - BAR / 4, 4 * BAR);
    assert!(tail > 0.0 && late < tail * 0.01, "{tail} then {late}");
}

#[test]
fn beats_a_silence_and_a_riser_do_not_depend_on_block_size() {
    let made = || {
        let controls = riser_song();
        for step in (0..16).step_by(2) {
            controls.set_section_notes(0, HAT, step, &hit());
        }
        controls.set_section_notes(0, KICK, 0, &hit());
        controls.set_track_param_named(HAT, "reverb", 0.4);
        controls.set_global(GlobalParam::ReverbLevel, 0.7);
        controls.set_beat_mutes(0, HAT, [0b0110 << 4, 0, 0, 0]);
        controls.set_beat_mutes(0, SILENCE, [1 << 11 | 1 << 15, 0, 0, 0]);
        controls.set_tempo(123.0);
        controls.set_playing(true);
        controls
    };
    let frames = (4.2 * 4.0 * 60.0 / 123.0 * RATE) as usize;
    let whole = render(&mut Engine::new(RATE, made()), frames);
    let mut engine = Engine::new(RATE, made());
    let mut chopped = vec![[0.0; 2]; frames];
    let mut rest = &mut chopped[..];
    let sizes = [1, 7, 64, 333, 512, 1024, 4096, 13, 200];
    let mut index = 0;
    while !rest.is_empty() {
        let size = sizes[index % sizes.len()].min(rest.len());
        let (block, tail) = rest.split_at_mut(size);
        engine.render(block);
        rest = tail;
        index += 1;
    }
    assert!(whole.iter().any(|frame| frame[0] != 0.0));
    assert!(whole == chopped, "block size changed the output");
}
