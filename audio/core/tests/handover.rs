//! Each track's own pattern length, and handing tracks over on a bar line,
//! rendered offline and checked to the sample.

use std::sync::Arc;

use groovebox_core::params::{HAT, KEYS, KICK, LEAD, OPEN_HAT, SNARE, mix};
use groovebox_core::{
    Controls, Engine, GlobalParam, HANDOVERS, HandoverId, HandoverState, MAX_STEPS, Note,
    SONG_LENGTH, STEPS_PER_BAR, TRACK_TABLE, TRACKS,
};

const RATE: f32 = 48_000.0;
/// At 120 BPM and 48 kHz a step is a whole number of samples.
const STEP: usize = 6_000;
const BAR: usize = STEP * STEPS_PER_BAR;

fn render_more(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out
}

/// Renders in blocks the size Godot uses, the way a host does.
fn render_blocks(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    for block in out.chunks_mut(512) {
        engine.render(block);
    }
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

fn hit() -> [Note; 1] {
    [Note::new(60, 127, 1)]
}

fn set(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(
        controls.set_track_param_named(track, name, value),
        "{} has no parameter {name}",
        TRACK_TABLE[track].id
    );
}

fn param(track: usize, name: &str) -> usize {
    TRACK_TABLE[track].kind.param_index(name).unwrap()
}

/// A plain sine that holds at full level and stops at once: a synth track
/// whose notes can be seen in the output.
fn make_plain(controls: &Controls, track: usize) {
    for (name, value) in [
        ("level", 0.5),
        ("echo", 0.0),
        ("reverb", 0.0),
        ("duck", 0.0),
        ("vel_amp", 0.0),
        ("osc1_shape", 0.0),
        ("osc2_level", 0.0),
        ("fm", 0.0),
        ("cutoff", 18_000.0),
        ("filter_env", 0.0),
        ("attack", 0.001),
        ("sustain", 1.0),
        ("release", 0.005),
        ("tine", 0.0),
        ("spread", 0.0),
        ("chorus", 0.0),
    ] {
        set(controls, track, name, value);
    }
}

/// Only the closed hat, with a short decay, so that every hit can be found.
fn hats() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.02);
    controls
}

/// Starts writing a handover of these tracks, every one starting empty and
/// `length` steps long.
fn begin(controls: &Controls, tracks: &[usize], length: usize) -> HandoverId {
    let id = controls.begin_handover().expect("room for a handover");
    for track in tracks {
        assert!(controls.handover_track(id, *track, length));
    }
    id
}

/// A hat on each of these steps, in a handover of the hat track.
fn hat_on(controls: &Controls, id: HandoverId, steps: &[usize]) {
    let decay = param(HAT, "decay");
    assert!(controls.handover_param(id, HAT, decay, 0.02));
    for step in steps {
        assert!(controls.handover_step(id, HAT, *step, &hit()));
    }
}

/// The voice of a synth track sounds while its notes are held.
fn voices_over_time(
    engine: &mut Engine,
    controls: &Controls,
    track: usize,
    steps: usize,
) -> Vec<u8> {
    (0..steps)
        .map(|_| {
            render_more(engine, STEP);
            controls.snapshot().voices[track]
        })
        .collect()
}

// --- each track's own length ---

#[test]
fn a_one_bar_drum_loop_plays_four_times_under_a_four_bar_progression() {
    let controls = hats();
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    controls.set_track_length(HAT, STEPS_PER_BAR);
    for step in [0, 6, 10] {
        controls.set_step_notes(HAT, step, &hit());
    }
    // Hits past the hat's own length are never played.
    controls.set_step_notes(HAT, 20, &hit());
    make_plain(&controls, LEAD);
    for bar in 0..4 {
        let note = Note::new(57 + bar as u8 * 2, 100, 4);
        controls.set_step_notes(LEAD, bar * STEPS_PER_BAR + 8, &[note]);
    }
    set(&controls, LEAD, "mute", 1.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));

    let heard = left(&render_more(&mut engine, 4 * BAR));
    let expected: Vec<usize> = (0..4)
        .flat_map(|bar| [0, 6, 10].map(|step| bar * BAR + step * STEP))
        .collect();
    assert_eq!(onsets(&heard), expected);

    // The lead, meanwhile, goes through its four bars: the song is as long
    // as its longest track, and its step goes on counting past the hat's.
    let controls = Arc::clone(&controls);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut lead_notes = Vec::new();
    for bar in 0..4 {
        render_more(&mut engine, if bar == 0 { 9 * STEP + 10 } else { BAR });
        lead_notes.push(controls.snapshot().notes[LEAD]);
        assert_eq!(controls.snapshot().step, Some(bar * STEPS_PER_BAR + 9));
        assert_eq!(controls.snapshot().bar, bar);
        assert_eq!(
            controls.snapshot().count,
            Some((bar * STEPS_PER_BAR + 9) as u64)
        );
    }
    assert_eq!(lead_notes, [Some(57), Some(59), Some(61), Some(63)]);
}

#[test]
fn the_song_is_as_long_as_its_longest_track() {
    let controls = hats();
    // Every track follows the song's length but one, which is longer.
    controls.set_global(GlobalParam::Length, 16.0);
    controls.set_track_length(KEYS, 48);
    assert_eq!(controls.track_length(KEYS), Some(48));
    assert_eq!(controls.track_length(HAT), Some(SONG_LENGTH));
    controls.set_step_notes(HAT, 4, &hit());
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let heard = left(&render_more(&mut engine, 49 * STEP + 10));
    // Three bars, the hat in every one of them, and then the top again.
    assert_eq!(onsets(&heard), [4 * STEP, 20 * STEP, 36 * STEP]);
    assert_eq!(controls.snapshot().step, Some(1));
    assert_eq!(controls.snapshot().count, Some(49));
}

#[test]
fn a_song_that_becomes_shorter_keeps_its_place_in_the_bar() {
    let controls = hats();
    controls.set_global(GlobalParam::Length, 64.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into step 40 (bar 3, its ninth step). Step 41 has been read already.
    render_more(&mut engine, 40 * STEP + 100);
    assert_eq!(controls.snapshot().step, Some(40));
    controls.set_global(GlobalParam::Length, 16.0);
    let mut steps = Vec::new();
    for _ in 0..4 {
        render_more(&mut engine, STEP);
        steps.push(controls.snapshot().step.unwrap());
    }
    // It goes on in the bar where it was rather than jumping to the top.
    assert_eq!(steps, [41, 10, 11, 12]);
}

// --- handing over on a bar line ---

#[test]
fn a_handover_takes_over_exactly_on_its_bar_line() {
    let controls = hats();
    for step in [0, 4] {
        controls.set_step_notes(HAT, step, &hit());
    }
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut heard = left(&render_blocks(&mut engine, BAR / 2));

    let id = begin(&controls, &[HAT], STEPS_PER_BAR);
    hat_on(&controls, id, &[2, 7, 15]);
    assert_eq!(controls.handover(id), HandoverState::Filling);
    assert!(controls.queue_handover(id, Some(2), false));
    assert_eq!(controls.handover(id), HandoverState::Waiting);
    // What is written is the old pattern until the handover is finished.
    assert!(controls.step_notes(HAT, 2)[0].is_none());

    heard.extend(left(&render_blocks(
        &mut engine,
        2 * BAR - BAR / 2 - STEP / 2,
    )));
    assert_eq!(
        controls.handover(id),
        HandoverState::Landing,
        "half a step before the bar line its notes are in"
    );
    heard.extend(left(&render_blocks(&mut engine, 2 * BAR + STEP / 2)));
    assert_eq!(
        controls.handover(id),
        HandoverState::Landed {
            count: Some(2 * STEPS_PER_BAR as u64),
            frame: 2 * BAR as u64,
            section: 0
        }
    );
    let expected: Vec<usize> = [0, 4, 16, 20]
        .into_iter()
        .chain([32 + 2, 32 + 7, 32 + 15, 48 + 2, 48 + 7, 48 + 15])
        .map(|step| step * STEP)
        .collect();
    assert_eq!(onsets(&heard), expected);

    assert!(controls.finish_handover(id));
    assert_eq!(controls.handover(id), HandoverState::Gone);
    assert!(
        controls.step_notes(HAT, 7)[0].is_some(),
        "and is now what is written"
    );
    assert_eq!(controls.track_param(HAT, param(HAT, "decay")), Some(0.02));
}

#[test]
fn the_sound_changes_on_the_sample_of_the_bar_line() {
    // A long open hat rings over the bar line; the handover turns it down.
    let setup = || {
        let controls = Arc::new(Controls::new());
        set(&controls, OPEN_HAT, "decay", 3.0);
        controls.set_step_notes(OPEN_HAT, 12, &hit());
        controls.set_playing(true);
        controls
    };
    let plain = setup();
    let mut engine = Engine::new(RATE, Arc::clone(&plain));
    let without = left(&render_blocks(&mut engine, 2 * BAR));

    let handed = setup();
    let mut engine = Engine::new(RATE, Arc::clone(&handed));
    let mut with = left(&render_blocks(&mut engine, STEP));
    let id = begin(&handed, &[OPEN_HAT], STEPS_PER_BAR);
    handed.handover_param(id, OPEN_HAT, param(OPEN_HAT, "decay"), 3.0);
    handed.handover_param(id, OPEN_HAT, mix::LEVEL, 0.05);
    handed.handover_step(id, OPEN_HAT, 12, &hit());
    handed.queue_handover(id, None, false);
    with.extend(left(&render_blocks(&mut engine, 2 * BAR - STEP)));

    let first = without.iter().zip(&with).position(|(a, b)| a != b);
    assert_eq!(
        first,
        Some(BAR),
        "the level starts to glide down on the bar line"
    );
    assert!(with[BAR + 2_000].abs() < without[BAR + 2_000].abs() * 0.3);
}

#[test]
fn a_handover_that_comes_after_its_bar_lines_step_was_read_lands_a_bar_later() {
    let controls = hats();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into the last step of the first bar: the engine has read the bar
    // line's step already, a step ahead.
    render_blocks(&mut engine, BAR - STEP / 2);
    let id = begin(&controls, &[HAT], STEPS_PER_BAR);
    hat_on(&controls, id, &[0]);
    controls.queue_handover(id, Some(1), false);
    let heard = left(&render_blocks(&mut engine, 2 * BAR));
    assert_eq!(
        controls.handover(id),
        HandoverState::Landed {
            count: Some(2 * STEPS_PER_BAR as u64),
            frame: 2 * BAR as u64,
            section: 0
        }
    );
    assert_eq!(onsets(&heard), [BAR + STEP / 2]);
    controls.finish_handover(id);

    // The next bar line whose step has not been read is what one with no
    // bar asks for, and a bar that has gone by lands on it too. Here, half
    // a step before bar 3, that is bar 4.
    for bar in [None, Some(0)] {
        let id = begin(&controls, &[HAT], STEPS_PER_BAR);
        controls.queue_handover(id, bar, false);
        let count = controls.snapshot().count.unwrap();
        render_blocks(&mut engine, 2 * BAR);
        let lands = (count + 2).next_multiple_of(STEPS_PER_BAR as u64);
        assert!(
            matches!(controls.handover(id), HandoverState::Landed { count: Some(at), .. } if at == lands),
            "{bar:?}: {:?}",
            controls.handover(id)
        );
        controls.finish_handover(id);
    }
}

#[test]
fn while_stopped_a_handover_lands_at_once() {
    let controls = hats();
    controls.set_step_notes(HAT, 0, &hit());
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_blocks(&mut engine, 1_000);
    let id = begin(&controls, &[HAT], STEPS_PER_BAR);
    hat_on(&controls, id, &[3]);
    controls.handover_global(id, GlobalParam::Tempo, 60.0);
    controls.queue_handover(id, Some(7), false);
    render_blocks(&mut engine, 512);
    assert_eq!(
        controls.handover(id),
        HandoverState::Landed {
            count: None,
            frame: 1_000,
            section: 0
        }
    );
    controls.finish_handover(id);
    assert_eq!(controls.tempo(), 60.0);
    controls.set_playing(true);
    let heard = left(&render_blocks(&mut engine, 4 * 2 * STEP));
    assert_eq!(
        onsets(&heard),
        [3 * 2 * STEP],
        "the new pattern at the new tempo"
    );
}

#[test]
fn a_tempo_in_a_handover_changes_on_the_bar_line() {
    let controls = hats();
    controls.set_global(GlobalParam::Swing, 0.5);
    for step in [0, 4, 8, 13] {
        controls.set_step_notes(HAT, step, &hit());
    }
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut heard = left(&render_blocks(&mut engine, STEP * 3));
    // The same hats from the next bar line on, at half the tempo and with
    // full swing.
    let id = begin(&controls, &[HAT], STEPS_PER_BAR);
    hat_on(&controls, id, &[0, 4, 8, 13]);
    controls.handover_global(id, GlobalParam::Tempo, 60.0);
    controls.handover_global(id, GlobalParam::Swing, 1.0);
    controls.queue_handover(id, None, false);
    heard.extend(left(&render_blocks(&mut engine, BAR - STEP * 3 + 2 * BAR)));

    // Bar 1 at 6000 samples a step and swing 0.5 (a sixth of a step late on
    // odd steps); from the bar line on, 12000 and a third of a step.
    let first = [0, 4, 8].map(|step| step * STEP).to_vec();
    let mut expected = first;
    expected.push(13 * STEP + STEP / 6);
    for step in [0, 4, 8] {
        expected.push(BAR + step * 2 * STEP);
    }
    expected.push(BAR + 13 * 2 * STEP + 2 * STEP / 3);
    let expected: Vec<usize> = expected
        .into_iter()
        .filter(|at| *at < heard.len())
        .collect();
    assert_eq!(onsets(&heard), expected);
    assert_eq!(
        controls.tempo(),
        120.0,
        "the game's half until it is finished"
    );
    controls.finish_handover(id);
    assert_eq!(controls.tempo(), 60.0);
    assert_eq!(controls.global(GlobalParam::Swing), 1.0);
}

#[test]
fn the_old_part_lets_go_on_the_bar_line_and_early_new_notes_are_early() {
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    controls.set_global(GlobalParam::Length, 64.0);
    // A chord held for four bars, cut short by a handover at bar 1.
    controls.set_step_notes(KEYS, 0, &[Note::new(60, 100, 64), Note::new(64, 100, 64)]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_blocks(&mut engine, BAR / 2);
    let id = begin(&controls, &[KEYS], 64);
    for (name, value) in [("osc1_shape", 0.0), ("sustain", 1.0), ("release", 0.005)] {
        controls.handover_param(id, KEYS, param(KEYS, name), value);
    }
    // A single note on the bar line, a quarter of a step early. The new part
    // comes in where the song is: its own step 16, the start of its second
    // bar.
    controls.handover_step(id, KEYS, 16, &[Note::new(67, 100, 2).with_nudge(-25)]);
    controls.queue_handover(id, None, false);
    let voices = voices_over_time(&mut engine, &controls, KEYS, 3 * STEPS_PER_BAR / 2);
    // Eight steps of the half bar, then the bar line.
    assert_eq!(&voices[..7], &[2; 7], "the chord is held to the bar line");
    // The new note starts in the last step of the bar (as the chord still
    // holds), and on the bar line the chord lets go and only it is left.
    assert_eq!(voices[7], 3);
    assert_eq!(voices[8], 1);
    assert_eq!(voices[9], 1);
    assert_eq!(voices[10], 0, "and it ends two steps after the bar line");
    assert_eq!(controls.snapshot().notes[KEYS], Some(67));
}

#[test]
fn a_handover_can_start_the_song_again_from_its_top() {
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    controls.set_global(GlobalParam::Length, 64.0);
    for bar in 0..4 {
        let note = Note::new(57 + bar as u8, 100, 1);
        controls.set_step_notes(LEAD, bar * STEPS_PER_BAR, &[note]);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_blocks(&mut engine, BAR + BAR / 2);
    // Nothing is handed over but the song's top, on bar 2.
    let id = controls.begin_handover().unwrap();
    controls.queue_handover(id, Some(2), true);
    render_blocks(&mut engine, BAR / 2 + 100);
    assert_eq!(controls.snapshot().step, Some(0));
    assert_eq!(controls.snapshot().count, Some(32));
    assert_eq!(
        controls.snapshot().notes[LEAD],
        Some(57),
        "bar 1's note again"
    );
    render_blocks(&mut engine, BAR);
    assert_eq!(controls.snapshot().step, Some(16));
    assert_eq!(controls.snapshot().notes[LEAD], Some(58));
}

#[test]
fn a_track_shorter_than_the_song_is_handed_over_with_its_length() {
    // A four-bar song whose hat becomes a one-bar loop.
    let controls = hats();
    controls.set_global(GlobalParam::Length, 64.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut heard = left(&render_blocks(&mut engine, STEP));
    let id = begin(&controls, &[HAT], 16);
    hat_on(&controls, id, &[5]);
    controls.queue_handover(id, Some(1), false);
    heard.extend(left(&render_blocks(&mut engine, 4 * BAR - STEP)));
    assert_eq!(
        onsets(&heard),
        [BAR + 5 * STEP, 2 * BAR + 5 * STEP, 3 * BAR + 5 * STEP]
    );
    controls.finish_handover(id);
    assert_eq!(controls.track_length(HAT), Some(16));
}

#[test]
fn edits_made_after_a_handover_lands_wait_until_it_is_finished() {
    let controls = hats();
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut heard = left(&render_blocks(&mut engine, STEP));
    let id = begin(&controls, &[HAT], 16);
    hat_on(&controls, id, &[4]);
    controls.queue_handover(id, None, false);
    // Before it lands, an edit is heard (and then replaced on the bar line).
    controls.set_step_notes(HAT, 8, &hit());
    heard.extend(left(&render_blocks(&mut engine, BAR - STEP + 10)));
    assert!(matches!(
        controls.handover(id),
        HandoverState::Landed { .. }
    ));
    // After it has landed and before it is finished, an edit goes to the
    // half that no longer plays.
    controls.set_step_notes(HAT, 12, &hit());
    heard.extend(left(&render_blocks(&mut engine, BAR - 10)));
    controls.finish_handover(id);
    controls.set_step_notes(HAT, 10, &hit());
    heard.extend(left(&render_blocks(&mut engine, BAR)));
    assert_eq!(
        onsets(&heard),
        [
            8 * STEP,
            BAR + 4 * STEP,
            2 * BAR + 4 * STEP,
            2 * BAR + 10 * STEP
        ]
    );
}

#[test]
fn a_handover_can_be_called_off_until_its_notes_are_in() {
    let controls = hats();
    controls.set_step_notes(HAT, 0, &hit());
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_blocks(&mut engine, STEP);
    let id = begin(&controls, &[HAT], 16);
    hat_on(&controls, id, &[4]);
    // A track can be in one handover at a time, until it is finished.
    let other = controls.begin_handover().unwrap();
    assert!(!controls.handover_track(other, HAT, 16));
    assert!(controls.handover_track(other, SNARE, 16));
    assert!(controls.handover_global(other, GlobalParam::Tempo, 100.0));
    assert!(!controls.handover_global(other, GlobalParam::Length, 32.0));
    assert!(controls.cancel_handover(other));
    controls.queue_handover(id, Some(1), false);
    render_blocks(&mut engine, STEP);
    assert_eq!(controls.handover(id), HandoverState::Waiting);
    assert!(controls.cancel_handover(id));
    assert_eq!(controls.handover(id), HandoverState::Gone);
    assert!(
        !controls.queue_handover(id, None, false),
        "an old id does nothing"
    );
    let heard = left(&render_blocks(&mut engine, 2 * BAR));
    assert_eq!(onsets(&heard), [BAR - 2 * STEP, 2 * BAR - 2 * STEP]);
    // And the track is free again.
    let again = begin(&controls, &[HAT], 16);
    assert!(controls.cancel_handover(again));
}

#[test]
fn reset_calls_off_every_handover_even_one_that_is_landing() {
    let controls = hats();
    controls.set_step_notes(HAT, 4, &hit());
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // (Queued before the transport's first block, it would land at once.)
    render_blocks(&mut engine, 512);
    let id = begin(&controls, &[HAT], 16);
    hat_on(&controls, id, &[0, 8]);
    controls.queue_handover(id, Some(1), false);
    render_blocks(&mut engine, BAR - STEP / 2 - 512);
    assert_eq!(controls.handover(id), HandoverState::Landing);
    let waiting = begin(&controls, &[KEYS], 16);
    controls.queue_handover(waiting, Some(3), false);
    controls.reset();
    set(&controls, HAT, "decay", 0.02);
    controls.set_step_notes(HAT, 12, &hit());
    let heard = left(&render_blocks(&mut engine, BAR + STEP));
    assert_eq!(controls.handover(id), HandoverState::Gone);
    assert_eq!(controls.handover(waiting), HandoverState::Gone);
    // The bar line's step was read from the handover before it was called
    // off; after that the song is what was written after the reset.
    assert_eq!(onsets(&heard), [STEP / 2, STEP / 2 + 12 * STEP]);
    for track in 0..TRACKS {
        assert!(controls.begin_handover().is_some_and(|id| {
            let free = controls.handover_track(id, track, 16);
            controls.cancel_handover(id) && free
        }));
    }
}

#[test]
fn there_is_room_for_a_few_handovers_at_once() {
    let controls = Controls::new();
    let ids: Vec<HandoverId> = (0..HANDOVERS)
        .map(|_| controls.begin_handover().unwrap())
        .collect();
    assert!(controls.begin_handover().is_none());
    assert!(controls.cancel_handover(ids[3]));
    let again = controls.begin_handover().unwrap();
    assert_ne!(again, ids[3], "a slot taken again is a new handover");
    assert_eq!(controls.handover(ids[3]), HandoverState::Gone);
    assert_eq!(controls.handover(again), HandoverState::Filling);
}

/// A busy song with the tape, the echo and the reverb turned on.
fn busy_song() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    controls.set_tempo(133.0);
    controls.set_global(GlobalParam::Swing, 0.3);
    controls.set_global(GlobalParam::TapeWow, 0.5);
    controls.set_global(GlobalParam::TapeCrackle, 0.6);
    for step in 0..16 {
        if step % 4 == 0 {
            controls.set_step_notes(KICK, step, &hit());
        }
        if step % 2 == 1 {
            controls.set_step_notes(HAT, step, &[Note::new(60, 90, 1).with_chance(60)]);
        }
        if step % 8 == 0 {
            let chord = [48, 55, 60, 64].map(|pitch| Note::new(pitch, 100, 12));
            controls.set_step_notes(KEYS, step, &chord);
        }
    }
    for track in 0..TRACKS {
        set(&controls, track, "reverb", 0.3);
        set(&controls, track, "echo", 0.2);
    }
    controls.set_playing(true);
    controls
}

/// A handover with a new tempo, swing, sounds and notes on several tracks,
/// early notes and a rushed track among them, for bar 2.
fn queue_busy_handover(controls: &Controls) {
    let id = begin(controls, &[KICK, HAT, KEYS, LEAD], 32);
    controls.handover_global(id, GlobalParam::Tempo, 97.0);
    controls.handover_global(id, GlobalParam::Swing, 0.6);
    controls.handover_global(id, GlobalParam::Cutoff, 5_000.0);
    for (track, name, value) in [
        (KICK, "decay", 0.4),
        (HAT, "metal", 0.6),
        (HAT, "offset", -0.2),
        (KEYS, "spread", 0.9),
        (LEAD, "offset", 0.3),
    ] {
        controls.handover_param(id, track, param(track, name), value);
    }
    for step in 0..32 {
        if step % 3 == 0 {
            controls.handover_step(id, KICK, step, &hit());
            controls.handover_step(id, LEAD, step, &[Note::new(64 + step as u8 % 7, 110, 2)]);
        }
        if step % 2 == 0 {
            controls.handover_step(id, HAT, step, &[Note::new(60, 100, 1).with_nudge(-30)]);
        }
    }
    controls.handover_step(id, KEYS, 0, &[Note::new(50, 90, 40)]);
    controls.queue_handover(id, Some(2), false);
}

/// Renders `frames` in blocks of ever-changing sizes.
fn render_chopped(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = Vec::new();
    for size in [1, 7, 64, 441, 512, 1_000].into_iter().cycle() {
        if out.len() >= frames {
            break;
        }
        out.extend(render_more(engine, size.min(frames - out.len())));
    }
    out
}

#[test]
fn a_handover_does_not_depend_on_how_the_output_is_chopped() {
    // Queued on a block boundary that both ways of rendering have.
    const QUEUED_AT: usize = 10_240;
    // Bar 2 at 133 BPM and 44.1 kHz is at about 159 000.
    const FRAMES: usize = 240_000;
    let controls = busy_song();
    let mut engine = Engine::new(44_100.0, Arc::clone(&controls));
    let mut whole = render_more(&mut engine, QUEUED_AT);
    queue_busy_handover(&controls);
    whole.extend(render_more(&mut engine, FRAMES - QUEUED_AT));

    let controls = busy_song();
    let mut engine = Engine::new(44_100.0, Arc::clone(&controls));
    let mut chopped = render_chopped(&mut engine, QUEUED_AT);
    queue_busy_handover(&controls);
    chopped.extend(render_chopped(&mut engine, FRAMES - QUEUED_AT));

    assert!(whole.iter().any(|frame| frame[0].abs() > 0.1));
    assert!(whole == chopped, "block size changed the output");
}

fn landed_count(state: HandoverState) -> Option<u64> {
    match state {
        HandoverState::Landed { count, .. } => count,
        _ => None,
    }
}

#[test]
fn a_handover_keeps_to_the_bar_line_while_the_song_is_slowed_or_stopped() {
    // The laptop's slowdown and tape stop run the whole engine slower:
    // musical time is the engine's own, so a handover lands on its bar line
    // all the same, and waits while the tape stands still.
    let controls = hats();
    controls.set_step_notes(HAT, 0, &hit());
    controls.set_global(GlobalParam::Slow, 1.0);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_blocks(&mut engine, BAR / 2);
    let id = begin(&controls, &[HAT], 16);
    hat_on(&controls, id, &[8]);
    assert!(controls.queue_handover(id, Some(2), false));
    // Half speed: two bars of the song take about four of output.
    render_blocks(&mut engine, 4 * BAR);
    assert_eq!(
        landed_count(controls.handover(id)),
        Some(32),
        "on bar 2 of the song's own time"
    );
    assert!(controls.finish_handover(id));

    controls.set_global(GlobalParam::Slow, 0.0);
    controls.set_global(GlobalParam::Stop, 1.0);
    render_blocks(&mut engine, 2 * BAR);
    let stood = controls.snapshot().count.unwrap();
    let waiting = begin(&controls, &[HAT], 16);
    controls.queue_handover(waiting, None, false);
    render_blocks(&mut engine, 2 * BAR);
    assert_eq!(
        controls.snapshot().count,
        Some(stood),
        "the tape stands still"
    );
    assert!(landed_count(controls.handover(waiting)).is_none());
    controls.set_global(GlobalParam::Stop, 0.0);
    render_blocks(&mut engine, 2 * BAR);
    let lands = (stood + 2).next_multiple_of(STEPS_PER_BAR as u64);
    assert_eq!(
        landed_count(controls.handover(waiting)),
        Some(lands),
        "and lands on the next bar line once it runs"
    );
}
