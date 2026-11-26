//! How fast the whole song runs: the slowdown and the tape stop.
//!
//! Both are the record or the tape itself turning slower, so everything
//! slows together, pitch and tempo, the sequencer, the echoes and the room:
//! the engine renders fewer frames than are asked for and they are spread
//! out over the output. Musical time is counted in the engine's own
//! samples, so the beat the game reads (and the crowd dances to) slows down
//! with the sound.
//!
//! At full speed with nothing asked for, the engine's output is handed
//! through as it is: `Engine::render` does not come here at all. On the way
//! in and out the resampled sound is cross-faded with the plain one over a
//! few milliseconds, while the speed is still all but normal.

/// Slowed right down, the song is this many semitones lower: half speed.
const SLOW_SEMITONES: f32 = 12.0;
/// How long the slowdown takes to get there and to come back, in beats of
/// the song's own tempo.
const SLOW_IN_BEATS: f64 = 2.0;
const SLOW_OUT_BEATS: f64 = 1.0;
/// How long the tape takes to stop, and to get going again.
const STOP_IN_BEATS: f64 = 1.0;
const STOP_OUT_BEATS: f64 = 0.5;
/// Slower than this the sound fades out, as off a tape that has almost
/// stopped.
const QUIET_BELOW: f32 = 0.35;
/// The cross-fade between the plain and the resampled sound, in seconds.
const BLEND_SECONDS: f32 = 0.005;
/// The most output frames worked out at once.
pub const CHUNK: usize = 1024;

/// A Catmull-Rom curve through four frames, at `t` (0 to 1) between the
/// second and the third.
pub(crate) fn hermite(frames: &[[f32; 2]; 4], t: f32) -> [f32; 2] {
    std::array::from_fn(|side| {
        let [y0, y1, y2, y3] = frames.map(|frame| frame[side]);
        let c1 = 0.5 * (y2 - y0);
        let c2 = y0 - 2.5 * y1 + 2.0 * y2 - 0.5 * y3;
        let c3 = 0.5 * (y3 - y0) + 1.5 * (y1 - y2);
        ((c3 * t + c2) * t + c1) * t + y1
    })
}

fn smooth(amount: f32) -> f32 {
    amount * amount * (3.0 - 2.0 * amount)
}

/// What to do for one output frame, worked out before the engine renders.
#[derive(Clone, Copy, Default)]
struct Plan {
    /// A new frame from the engine is needed first.
    fresh: bool,
    /// Where between frames this one falls.
    phase: f32,
    gain: f32,
    blend: f32,
}

pub struct Speed {
    sample_rate: f32,
    /// How far the slowdown and the stop have gone, 0 to 1.
    slow: f32,
    stop: f32,
    /// What they are asked to do, and how fast they move, per frame.
    slow_target: f32,
    stop_target: f32,
    slow_in: f32,
    slow_out: f32,
    stop_in: f32,
    stop_out: f32,
    rate: f32,
    phase: f64,
    /// The last four frames the engine made, oldest first.
    history: [[f32; 2]; 4],
    blend: f32,
    blend_step: f32,
    active: bool,
    /// The engine's frames for one chunk, and what to do with them.
    pub(crate) frames: Vec<[f32; 2]>,
    plan: Vec<Plan>,
}

impl Speed {
    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            slow: 0.0,
            stop: 0.0,
            slow_target: 0.0,
            stop_target: 0.0,
            slow_in: 0.0,
            slow_out: 0.0,
            stop_in: 0.0,
            stop_out: 0.0,
            rate: 1.0,
            phase: 0.0,
            history: [[0.0; 2]; 4],
            blend: 0.0,
            blend_step: 1.0 / (BLEND_SECONDS * sample_rate),
            active: false,
            frames: vec![[0.0; 2]; CHUNK],
            plan: vec![Plan::default(); CHUNK],
        }
    }

    /// Reads what is asked for: `slow` 0 to 1, `stop` on at 0.5 and above.
    /// Once per block, with the song's tempo. Returns whether the engine's
    /// output can be handed straight through.
    pub fn configure(&mut self, slow: f32, stop: f32, tempo: f32) -> bool {
        self.slow_target = slow.clamp(0.0, 1.0);
        self.stop_target = if stop >= 0.5 { 1.0 } else { 0.0 };
        let beat = f64::from(self.sample_rate) * 60.0 / f64::from(tempo.max(1.0));
        let per = |beats: f64| (1.0 / (beats * beat).max(1.0)) as f32;
        self.slow_in = per(SLOW_IN_BEATS);
        self.slow_out = per(SLOW_OUT_BEATS);
        self.stop_in = per(STOP_IN_BEATS);
        self.stop_out = per(STOP_OUT_BEATS);
        if !self.active && (self.slow_target > 0.0 || self.stop_target > 0.0) {
            self.active = true;
            self.blend = 0.0;
            self.phase = 0.0;
        }
        !self.active
    }

    /// While the output is handed straight through: keep its last frames,
    /// to go on from if the speed changes.
    pub fn remember(&mut self, out: &[[f32; 2]]) {
        for frame in out.iter().skip(out.len().saturating_sub(4)) {
            self.history = [self.history[1], self.history[2], self.history[3], *frame];
        }
    }

    /// Works out the next `frames` output frames (at most [`CHUNK`]) and
    /// returns how many frames the engine has to make for them, into
    /// `self.frames`.
    pub fn plan(&mut self, frames: usize) -> usize {
        let mut fresh = 0;
        for plan in &mut self.plan[..frames] {
            self.slow = step_toward(self.slow, self.slow_target, self.slow_in, self.slow_out);
            self.stop = step_toward(self.stop, self.stop_target, self.stop_in, self.stop_out);
            // Exactly 1 when nothing is asked for: then every output frame
            // is one frame of the engine's.
            self.rate = (-SLOW_SEMITONES / 12.0 * smooth(self.slow)).exp2() * (1.0 - self.stop);
            let away = self.slow > 0.0 || self.stop > 0.0;
            let asked = self.slow_target > 0.0 || self.stop_target > 0.0;
            let blend_to = if away || asked { 1.0 } else { 0.0 };
            self.blend += (blend_to - self.blend).clamp(-self.blend_step, self.blend_step);
            self.phase += f64::from(self.rate);
            let new = self.phase >= 1.0;
            if new {
                self.phase -= 1.0;
                fresh += 1;
            }
            let quiet = (self.rate / QUIET_BELOW).min(1.0);
            *plan = Plan {
                fresh: new,
                phase: self.phase as f32,
                gain: smooth(quiet),
                blend: self.blend,
            };
        }
        fresh
    }

    /// Plays the frames the engine made for the planned output.
    pub fn play(&mut self, out: &mut [[f32; 2]]) {
        let mut next = 0;
        for (frame, plan) in out.iter_mut().zip(&self.plan) {
            if plan.fresh {
                let made = self.frames[next];
                next += 1;
                self.history = [self.history[1], self.history[2], self.history[3], made];
            }
            let plain = self.history[3];
            let slowed = hermite(&self.history, plan.phase);
            for side in 0..2 {
                let moved = slowed[side] * plan.gain;
                frame[side] = plain[side] + (moved - plain[side]) * plan.blend;
            }
        }
        if self.blend == 0.0 && self.slow == 0.0 && self.stop == 0.0 {
            self.active = false;
        }
    }

    /// `slow` (how far it has gone, eased), `stop`, and the speed the song
    /// runs at.
    pub fn report(&self) -> [f32; 3] {
        [smooth(self.slow), self.stop, self.rate]
    }
}

fn step_toward(value: f32, target: f32, up: f32, down: f32) -> f32 {
    if value < target {
        (value + up).min(target)
    } else {
        (value - down).max(target)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_curve_passes_through_its_frames() {
        let frames = [[0.0, 1.0], [1.0, 2.0], [4.0, 3.0], [9.0, 4.0]];
        assert_eq!(hermite(&frames, 0.0), [1.0, 2.0]);
        assert_eq!(hermite(&frames, 1.0), [4.0, 3.0]);
        let middle = hermite(&frames, 0.5);
        assert!(middle[0] > 1.0 && middle[0] < 4.0);
        assert!(
            (middle[1] - 2.5).abs() < 1.0e-6,
            "a straight line stays one"
        );
    }

    #[test]
    fn at_rest_nothing_is_resampled() {
        let mut speed = Speed::new(48_000.0);
        assert!(speed.configure(0.0, 0.0, 120.0));
        assert_eq!(speed.report(), [0.0, 0.0, 1.0]);
    }

    #[test]
    fn half_speed_needs_half_the_frames_and_comes_back_to_none() {
        let mut speed = Speed::new(48_000.0);
        assert!(!speed.configure(1.0, 0.0, 120.0));
        let mut asked = 0;
        // Two beats at 120 BPM is a second: well past the slowdown.
        for _ in 0..80 {
            asked = speed.plan(CHUNK);
            speed.play(&mut [[0.0; 2]; CHUNK]);
        }
        assert!((speed.report()[2] - 0.5).abs() < 1.0e-6, "half speed");
        assert!((asked as f32 - CHUNK as f32 / 2.0).abs() <= 1.0);
        speed.configure(0.0, 0.0, 120.0);
        for _ in 0..80 {
            speed.plan(CHUNK);
            speed.play(&mut [[0.0; 2]; CHUNK]);
        }
        assert_eq!(speed.report(), [0.0, 0.0, 1.0]);
        assert!(
            speed.configure(0.0, 0.0, 120.0),
            "and the output is plain again"
        );
    }

    #[test]
    fn a_stopped_tape_asks_for_nothing_and_is_silent() {
        let mut speed = Speed::new(48_000.0);
        speed.configure(0.0, 1.0, 120.0);
        let mut out = [[0.5; 2]; CHUNK];
        for _ in 0..40 {
            let asked = speed.plan(CHUNK);
            speed.frames[..asked].fill([0.5; 2]);
            speed.play(&mut out);
        }
        assert_eq!(speed.plan(CHUNK), 0);
        speed.play(&mut out);
        assert!(out.iter().all(|frame| *frame == [0.0; 2]));
    }
}
