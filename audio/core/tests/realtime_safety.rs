//! `Engine::render` runs on the audio thread, where one allocation can cause
//! an audible glitch. This counts allocations made while rendering.
//!
//! It lives in its own file because the counting allocator applies to the
//! whole test binary.

use std::alloc::{GlobalAlloc, Layout, System};
use std::cell::Cell;
use std::sync::Arc;

use groovebox_core::{Controls, Engine, Param, STEPS, Track};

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
    for step in 0..STEPS {
        for track in Track::ALL {
            controls.set_step(track, step, (step % 2 == 0).then_some(45));
        }
    }
    controls.set_playing(true);
    let mut engine = Engine::new(48_000.0, Arc::clone(&controls));
    let mut out = vec![[0.0; 2]; 512];

    let before = ALLOCATIONS.with(Cell::get);
    for block in 0..400 {
        engine.render(&mut out);
        // The other thread's side of the API must not allocate either.
        controls.set_tempo(121.0);
        controls.set_step(Track::Lead, block % STEPS, Some(60));
        controls.trigger(Track::Snare, 0);
        // Holding and releasing the effect must not allocate.
        controls.set_param(Param::Fx, if block % 40 > 20 { 1.0 } else { 0.0 });
        let _ = controls.snapshot();
    }
    let after = ALLOCATIONS.with(Cell::get);

    assert_eq!(after - before, 0, "render allocated");
    assert!(out.iter().any(|frame| frame[0] != 0.0));
}
