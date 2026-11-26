//! `Engine::render` runs on the audio thread, where one allocation can cause
//! an audible glitch. This counts allocations made while rendering.
//!
//! It lives in its own file because the counting allocator applies to the
//! whole test binary.

use std::alloc::{GlobalAlloc, Layout, System};
use std::cell::Cell;
use std::sync::Arc;

use groovebox_core::{Controls, Engine, GlobalParam, MAX_STEPS, Note, TRACK_TABLE, TRACKS};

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

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..600_usize {
        engine.render(&mut out);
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
        }
        // Stopping and starting:
        if block % 200 == 199 {
            controls.set_playing(false);
        }
        if block % 200 == 5 {
            controls.set_playing(true);
        }
        controls.set_seed(block as u32);
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);

    assert_eq!(after - before, 0, "render allocated");
    assert!(controls.snapshot().frames_rendered == 600 * 512);
    assert!(
        out.iter()
            .all(|frame| frame[0].is_finite() && frame[1].is_finite())
    );
}
