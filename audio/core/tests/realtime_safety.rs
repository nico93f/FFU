//! `Engine::render` runs on the audio thread, where one allocation can cause
//! an audible glitch. This counts allocations made while rendering.
//!
//! It lives in its own file because the counting allocator applies to the
//! whole test binary.

use std::alloc::{GlobalAlloc, Layout, System};
use std::cell::Cell;
use std::sync::Arc;

use groovebox_core::{
    Change, Controls, ENTRIES, Engine, GlobalParam, HandoverId, HandoverState, MAX_STEPS, Note,
    SECTIONS, SILENCE, STEPS_PER_BAR, TRACK_TABLE, TRACKS, Target,
};

thread_local! {
    // Per thread, so the test harness's own threads are not counted.
    static ALLOCATIONS: Cell<u64> = const { Cell::new(0) };
}

struct Counting;

// SAFETY: defers every call to the system allocator unchanged.
unsafe impl GlobalAlloc for Counting {
    unsafe fn alloc(&self, layout: Layout) -> *mut u8 {
        ALLOCATIONS.with(|count| count.set(count.get() + 1));
        // SAFETY: same contract as the caller's.
        unsafe { System.alloc(layout) }
    }

    unsafe fn dealloc(&self, ptr: *mut u8, layout: Layout) {
        // SAFETY: same contract as the caller's.
        unsafe { System.dealloc(ptr, layout) }
    }
}

#[global_allocator]
static ALLOCATOR: Counting = Counting;

#[test]
fn render_does_not_allocate() {
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    controls.set_global(GlobalParam::Swing, 0.5);
    for step in 0..MAX_STEPS {
        for track in 0..TRACKS {
            if step % 2 == 0 {
                let chord = [45, 52, 57, 60].map(|pitch| {
                    Note::new(pitch, 100, 3)
                        .with_chance(70)
                        .with_nudge(pitch as i8 - 52)
                        .with_repeat(1 + pitch % 8)
                });
                controls.set_step_notes(track, step, &chord);
            }
        }
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];
    // A second engine that follows the first.
    let follower = Arc::new(Controls::new());
    for step in 0..MAX_STEPS {
        follower.set_step_notes(step % TRACKS, step, &[Note::new(50, 100, 4)]);
    }
    follower.set_playing(true);
    let mut following = Engine::new(48_000.0, Arc::clone(&follower));
    let mut handovers: Vec<HandoverId> = Vec::with_capacity(16);
    let mut landed = 0;

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..600_usize {
        engine.render(&mut out);
        following.render(&mut out);
        // Linking, and playing alone again.
        match block % 120 {
            3 => assert!(follower.follow(&controls)),
            100 => follower.play_alone(),
            _ => {}
        }
        // Handing tracks over on bar lines, and while stopped: three tracks,
        // a sound, every step of a pattern and the song's tempo and swing.
        if block % 9 == 0
            && let Some(id) = controls.begin_handover()
        {
            let first = block % TRACKS;
            for track in [first, (first + 4) % TRACKS, (first + 8) % TRACKS] {
                if controls.handover_track(id, track, 16 + block % 49) {
                    controls.handover_param(id, track, 0, 0.4);
                    for step in 0..MAX_STEPS {
                        let chord = [40, 47, 52].map(|pitch| Note::new(pitch, 90, 3));
                        controls.handover_step(id, track, step, &chord[..step % 4]);
                    }
                }
            }
            controls.handover_global(id, GlobalParam::Tempo, 80.0 + block as f32 % 90.0);
            controls.handover_global(id, GlobalParam::Swing, 0.3);
            let bar = controls
                .snapshot()
                .count
                .map(|count| count / STEPS_PER_BAR as u64 + 1);
            controls.queue_handover(id, bar, block % 4 == 0);
            if handovers.len() < handovers.capacity() {
                handovers.push(id);
            }
        }
        if block % 23 == 0
            && let Some(id) = handovers.first().copied()
        {
            match controls.handover(id) {
                HandoverState::Landed { .. } => {
                    controls.finish_handover(id);
                    handovers.remove(0);
                    landed += 1;
                }
                HandoverState::Gone => {
                    handovers.remove(0);
                }
                _ if block % 46 == 0 => {
                    controls.cancel_handover(id);
                }
                _ => {}
            }
        }
        // The other thread's side of the API must not allocate either.
        // Editing notes while they play:
        let step = block % MAX_STEPS;
        let chord = [60, 64, 67, 71, 74, 77].map(|pitch| Note::new(pitch, 90, 2));
        controls.set_step_notes(block % TRACKS, step, &chord[..block % 7]);
        let _ = controls.step_notes(block % TRACKS, step);
        if block % 97 == 0 {
            controls.clear_track(block % TRACKS);
        }
        // Playing by hand, more keys than there are voices:
        controls.note_on(3 + block % 3, 40 + (block % 40) as u8, 100);
        if block % 3 == 0 {
            controls.note_off(3 + block % 3, 40 + (block % 40) as u8);
        }
        controls.play_note(block % TRACKS, 50 + (block % 20) as u8, 80, 2);
        // Rolls on every track, held and let go, and a fill held half the
        // time:
        if block % 5 == 0 {
            controls.roll_on(block % TRACKS, 60, 100);
        }
        if block % 31 == 30 {
            controls.roll_off((block / 31) % TRACKS);
        }
        if block % 150 == 149 {
            controls.all_notes_off();
        }
        // Lanes written, held and let go of, at lengths of their own:
        controls.set_lane_notes(block % TRACKS, (block * 3) % MAX_STEPS, &chord[..block % 5]);
        controls.set_lane_length(block % TRACKS, block % (MAX_STEPS + 1));
        controls.hold_lane((block / 7) % TRACKS, block % 11 < 6);
        // Turning every knob there is, all the way both ways:
        let turn = (block as f32 / 37.0).sin() * 0.5 + 0.5;
        for param in GlobalParam::ALL {
            let spec = param.spec();
            controls.set_global(*param, spec.min + (spec.max - spec.min) * turn);
        }
        controls.set_tempo(90.0 + 60.0 * turn);
        controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
        // Holding and releasing the effect must not allocate.
        controls.set_global(GlobalParam::Fx, if block % 40 > 20 { 1.0 } else { 0.0 });
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for (index, spec) in info.kind.specs().iter().enumerate() {
                let value = spec.min + (spec.max - spec.min) * turn;
                controls.set_track_param(track, index, value);
                let _ = controls.track_param(track, index);
            }
            controls.set_track_param_named(track, "level", 0.3);
            controls.set_track_length(track, (block * 7 + track) % (MAX_STEPS + 1));
        }
        // Stopping and starting:
        if block % 200 == 199 {
            controls.set_playing(false);
        }
        if block % 200 == 5 {
            controls.set_playing(true);
        }
        if block % 250 == 240 {
            controls.reset();
        }
        // Moving on unheard, playing, starting and stopped:
        if block % 13 == 0 {
            controls.skip(block as u64 * 517);
        }
        controls.set_seed(block as u32);
        let _ = controls.snapshot();
        let _ = follower.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);

    assert_eq!(after - before, 0, "render allocated");
    assert!(controls.snapshot().frames_rendered == 600 * 512);
    assert!(follower.snapshot().frames_rendered == 600 * 512);
    // (Fewer than there might be: the knobs turned include the slowdown and
    // the tape stop, which hold the song's own time back.)
    assert!(landed >= 3, "handovers landed: {landed}");
    assert!(
        out.iter()
            .all(|frame| frame[0].is_finite() && frame[1].is_finite())
    );
}

#[test]
fn a_song_of_sections_does_not_allocate() {
    // Every section full, an arrangement that changes as it plays, sweeps
    // and sets on every section, mutes, jumps, the entry held, the end, a
    // handover into a section, and a follower with a loop of its own.
    let controls = Arc::new(Controls::new());
    let cutoff = Target::Global(GlobalParam::Cutoff);
    let throw = Target::Global(GlobalParam::Throw);
    let riser = Target::Global(GlobalParam::Riser);
    let level = Target::Track { track: 9, param: 0 };
    for section in 0..SECTIONS {
        for track in 0..TRACKS {
            controls.set_section_length(section, track, 16 + (section * 7 + track) % 49);
            for step in (section % 3..MAX_STEPS).step_by(3) {
                let chord = [45, 52, 57].map(|pitch| Note::new(pitch, 100, 5).with_nudge(-20));
                controls.set_section_notes(section, track, step, &chord);
            }
            controls.set_bar_mutes(section, track, 0b1010 << (track % 4));
            controls.set_beat_mutes(section, track, [0b0110 << (track % 5), 0, 0, 0]);
        }
        // A beat of silence now and then, and a riser.
        controls.set_beat_mutes(section, SILENCE, [1 << (section % 7) | 1 << 11, 0, 0, 0]);
        controls.set_section_bars(section, section % 5);
        let changes = [
            Change::sweep(cutoff, 0.0, 30.0, 100.0, 18_000.0),
            Change::sweep(riser, 0.0, 40.0, 0.0, 1.0),
            Change::set(throw, 12.0, 1.0),
            Change::sweep(level, 3.0, 9.0, 0.0, 1.0),
        ];
        controls.set_changes(section, &changes[..section % 5]);
    }
    let entries: Vec<usize> = (0..ENTRIES).map(|entry| entry * 5 % SECTIONS).collect();
    controls.set_arrangement(&entries[..9]);
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let follower = Arc::new(Controls::new());
    follower.set_step_notes(0, 0, &[Note::new(60, 100, 1)]);
    follower.set_playing(true);
    assert!(follower.follow(&controls));
    let mut following = Engine::new(48_000.0, Arc::clone(&follower));
    let mut out = vec![[0.0; 2]; 512];
    let mut handover = None;

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..600_usize {
        engine.render(&mut out);
        following.render(&mut out);
        if block % 17 == 0 {
            controls.set_arrangement(&entries[block % 50..block % 50 + 1 + block % 7]);
        }
        if block % 29 == 0 {
            controls.jump(block % 4, block % 2 == 0);
        }
        controls.set_holds(block % 100 > 70);
        controls.set_ends(block % 300 > 150);
        if block % 41 == 0 {
            let changes = [Change::sweep(
                cutoff,
                1.0,
                4.0 + block as f32 % 20.0,
                300.0,
                5_000.0,
            )];
            controls.set_changes(block % SECTIONS, &changes);
            controls.set_section_bars(block % SECTIONS, block % 9);
        }
        controls.set_section_notes(block % SECTIONS, block % TRACKS, block % MAX_STEPS, &[]);
        match handover {
            None if block % 13 == 0 => {
                if let Some(id) = controls.begin_handover() {
                    controls.handover_track(id, 4, 32);
                    controls.handover_step(id, 4, 3, &[Note::new(38, 100, 1)]);
                    controls.queue_handover_in(id, None, false, block % SECTIONS);
                    handover = Some(id);
                }
            }
            Some(id) => {
                if let HandoverState::Landed { .. } = controls.handover(id) {
                    controls.finish_handover(id);
                    handover = None;
                }
            }
            None => {}
        }
        if block % 200 == 199 {
            controls.set_playing(false);
        }
        if block % 200 == 5 {
            controls.set_playing(true);
        }
        if block % 13 == 0 {
            controls.skip(block as u64 * 517);
        }
        let _ = controls.snapshot();
        let _ = follower.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}

#[test]
fn tuned_drums_jingles_and_free_loops_do_not_allocate() {
    // Every drum of every set hit at a tune a step (two voices each, a third
    // tune taking one of them over), the snare and the percussion with
    // jingles shaken, loops of steps that run free, live hits and rolls
    // tuned, the knobs turned every block (iteration 16, package D).
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    let drums: Vec<usize> = (0..TRACKS)
        .filter(|track| !TRACK_TABLE[*track].kind.is_synth())
        .collect();
    let set = |track: usize, name: &str, value: f32| {
        assert!(controls.set_track_param_named(track, name, value), "{name}");
    };
    for (index, &track) in drums.iter().enumerate() {
        for step in 0..MAX_STEPS {
            let pitch = [60, 67, 48, 84, 36][(step + index) % 5];
            controls.set_step_notes(track, step, &[Note::new(pitch, 100, 1)]);
        }
        controls.set_track_length(track, 3 + index % 29);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..400_usize {
        engine.render(&mut out);
        for &track in &drums {
            if controls.track_param_named(track, "jingle").is_some() {
                set(track, "jingle", (block % 7) as f32 / 6.0);
                set(track, "jingle_hz", 2_000.0 + (block % 50) as f32 * 150.0);
                set(track, "shake", (block % 5) as f32 * 0.08);
            }
        }
        let drum = drums[block % drums.len()];
        controls.note_on(drum, 40 + (block % 40) as u8, 100);
        if block % 40 == 0 {
            controls.roll_on(drum, 72, 90);
        }
        if block % 40 == 20 {
            controls.roll_off(drums[(block - 20) % drums.len()]);
        }
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}

#[test]
fn the_filters_and_drive_do_not_allocate() {
    // Every synth track through every kind of filter in turn, driven before
    // and after it in every shape, the wavetable's unison on some of them,
    // chords held and played over each other.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    let synths: Vec<usize> = (0..TRACKS)
        .filter(|track| TRACK_TABLE[*track].kind.is_synth())
        .collect();
    let set = |track: usize, name: &str, value: f32| {
        assert!(controls.set_track_param_named(track, name, value), "{name}");
    };
    for (index, &track) in synths.iter().enumerate() {
        for step in (0..MAX_STEPS).step_by(2) {
            let chord = [33, 45, 57, 64, 76, 96].map(|pitch| Note::new(pitch, 100, 3));
            controls.set_step_notes(track, step, &chord);
        }
        if index % 2 == 0 {
            set(track, "osc1_shape", 4.0);
            set(track, "wave_unison", 8.0);
        }
        set(track, "filter_env", 3.0);
        set(track, "lfo_filter", 2.0);
        set(track, "lfo_rate", 9.0);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..400_usize {
        engine.render(&mut out);
        for &track in &synths {
            set(track, "filter_type", (block / 9 % 5) as f32);
            set(track, "filter_slope", (block / 4 % 2) as f32);
            set(
                track,
                "drive",
                if block % 60 < 50 {
                    (block % 50) as f32 / 49.0
                } else {
                    0.0
                },
            );
            set(track, "drive_shape", (block / 13 % 3) as f32);
            set(track, "drive_place", (block / 17 % 2) as f32);
            set(track, "resonance", (block as f32 / 19.0).sin() * 0.5 + 0.5);
            set(track, "filter_key", (block % 3) as f32 * 0.5);
            set(track, "wave_width", if block % 50 < 25 { 1.0 } else { 0.0 });
        }
        controls.note_on(synths[block % 3], 30 + (block % 90) as u8, 100);
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}

#[test]
fn the_modulation_does_not_allocate() {
    // Every synth track with LFOs on each note, a delay and a fade, every
    // route of the matrix taken and turned every block (every source to
    // every target in turn), the second envelope with a delay and a hold,
    // the accent, chords held and played over each other.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    let synths: Vec<usize> = (0..TRACKS)
        .filter(|track| TRACK_TABLE[*track].kind.is_synth())
        .collect();
    let set = |track: usize, name: &str, value: f32| {
        assert!(controls.set_track_param_named(track, name, value), "{name}");
    };
    for (index, &track) in synths.iter().enumerate() {
        for step in (0..MAX_STEPS).step_by(2) {
            let chord = [33, 45, 57, 64, 76, 96].map(|pitch| Note::new(pitch, 60 + pitch, 3));
            controls.set_step_notes(track, step, &chord);
        }
        if index % 2 == 0 {
            set(track, "osc1_shape", 4.0);
            set(track, "wave_unison", 4.0);
        }
        set(track, "lfo_trigger", 1.0);
        set(track, "lfo_fade", 0.2);
        set(track, "lfo_amp", 0.5);
        set(track, "lfo_pitch", 0.3);
        set(track, "lfo2_shape", 5.0);
        set(track, "env2_delay", 0.01);
        set(track, "env2_hold", 0.02);
        set(track, "accent", 0.7);
        set(track, "filter_vel", 0.5);
        set(track, "amp_delay", 0.005);
        set(track, "amp_hold", 0.01);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];
    // Named before counting: a name made in the loop would be counted.
    let names: Vec<[String; 3]> = (1..=4)
        .map(|slot| ["source", "target", "amount"].map(|what| format!("mod{slot}_{what}")))
        .collect();

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..400_usize {
        engine.render(&mut out);
        for &track in &synths {
            for (slot, [source, target, amount]) in names.iter().enumerate() {
                set(track, source, ((block + slot) % 8) as f32);
                set(track, target, ((block / 3 + slot * 2) % 8) as f32);
                set(track, amount, ((block + slot) as f32 / 7.0).sin());
            }
            set(track, "lfo_trigger", (block / 20 % 2) as f32);
            set(track, "lfo2_trigger", (block / 15 % 2) as f32);
            set(track, "lfo2_sync", (block / 11 % 15) as f32);
            set(track, "lfo_shape", (block / 7 % 6) as f32);
        }
        controls.note_on(
            synths[block % 3],
            30 + (block % 90) as u8,
            50 + (block % 77) as u8,
        );
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}

#[test]
fn the_oscillators_do_not_allocate() {
    // Iteration 16, package C: every synth track with stacks of copies on
    // either oscillator, the sub, the first's own pitch, the second's own
    // table, the position snapped and following the key, and routes to the
    // three new targets; every one of them turned every block, the rich way
    // turned on and off under chords held and played over each other.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    let synths: Vec<usize> = (0..TRACKS)
        .filter(|track| TRACK_TABLE[*track].kind.is_synth())
        .collect();
    let set = |track: usize, name: &str, value: f32| {
        assert!(controls.set_track_param_named(track, name, value), "{name}");
    };
    for (index, &track) in synths.iter().enumerate() {
        for step in (0..MAX_STEPS).step_by(2) {
            let chord = [33, 45, 57, 64, 76, 96].map(|pitch| Note::new(pitch, 60 + pitch, 3));
            controls.set_step_notes(track, step, &chord);
        }
        if index % 2 == 0 {
            set(track, "osc1_shape", 4.0);
            set(track, "osc2_shape", 4.0);
        }
        set(track, "osc2_level", 0.5);
        set(track, "fm", 0.5);
        set(track, "wave_key", -0.5);
        set(track, "lfo2_shape", 1.0);
        set(track, "mod1_source", 2.0);
        set(track, "mod1_target", 10.0);
        set(track, "mod1_amount", 0.5);
        set(track, "mod2_source", 3.0);
        set(track, "mod2_target", 9.0);
        set(track, "mod2_amount", 0.5);
        set(track, "mod3_source", 7.0);
        set(track, "mod3_target", 8.0);
        set(track, "mod3_amount", 0.1);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..400_usize {
        engine.render(&mut out);
        for &track in &synths {
            set(track, "wave_unison", (1 + block % 8) as f32);
            set(track, "osc2_unison", (1 + block / 3 % 8) as f32);
            set(track, "wave_detune", (block % 100) as f32);
            set(track, "osc2_unison_width", (block % 11) as f32 / 10.0);
            set(track, "osc2_table", (block / 5 % 15) as f32);
            set(track, "sub_level", (block / 4 % 3) as f32 / 2.0);
            set(track, "sub_octave", (block / 6 % 2) as f32);
            set(track, "sub_shape", (block / 7 % 2) as f32);
            set(track, "wave_snap", (block / 9 % 2) as f32);
            set(track, "osc1_semi", (block % 13) as f32 - 6.0);
            set(track, "osc1_detune", (block % 50) as f32 - 25.0);
            set(track, "wave_position", (block % 17) as f32 / 16.0);
        }
        controls.note_on(
            synths[block % 3],
            30 + (block % 90) as u8,
            50 + (block % 77) as u8,
        );
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}

#[test]
fn the_wavetable_does_not_allocate() {
    // Every synth track on the wavetable the whole time, both oscillators,
    // a full unison stack, every table in turn and the position moving.
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, MAX_STEPS as f32);
    let synths: Vec<usize> = (0..TRACKS)
        .filter(|track| TRACK_TABLE[*track].kind.is_synth())
        .collect();
    let set = |track: usize, name: &str, value: f32| {
        assert!(controls.set_track_param_named(track, name, value), "{name}");
    };
    for &track in &synths {
        for step in (0..MAX_STEPS).step_by(3) {
            let chord = [36, 48, 55, 64, 79, 108].map(|pitch| Note::new(pitch, 100, 4));
            controls.set_step_notes(track, step, &chord);
        }
        set(track, "osc1_shape", 4.0);
        set(track, "osc2_shape", 4.0);
        set(track, "osc2_level", 0.5);
        set(track, "wave_unison", 8.0);
        set(track, "wave_width", 1.0);
        set(track, "wave_env", 0.6);
        set(track, "wave_lfo", 0.5);
        set(track, "wave_lfo_sync", 9.0);
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];
    let tables = groovebox_core::params::WAVETABLES.len();

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..300_usize {
        engine.render(&mut out);
        for &track in &synths {
            set(track, "wave_table", (block / 7 % tables) as f32);
            set(
                track,
                "wave_position",
                (block as f32 / 23.0).sin() * 0.5 + 0.5,
            );
            set(track, "wave_width", if block % 50 < 25 { 1.0 } else { 0.0 });
        }
        controls.note_on(synths[block % 3], 30 + (block % 90) as u8, 100);
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);
    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().flatten().all(|sample| sample.is_finite()));
}
