//! Effects on the mix: the echo and the held stutter.
//!
//! Both own a buffer allocated up front, so nothing here allocates while
//! rendering.

use crate::filter::flush;

/// An echo with repeats that get duller as they fade.
pub struct Delay {
    buffer: Vec<f32>,
    write: usize,
    damp: f32,
}

impl Delay {
    /// How much each repeat keeps of its treble.
    const BRIGHTNESS: f32 = 0.35;

    pub fn new(max_samples: usize) -> Self {
        Self {
            buffer: vec![0.0; max_samples.max(2)],
            write: 0,
            damp: 0.0,
        }
    }

    /// Returns the echo of what went in `delay_samples` ago. `feedback` is how
    /// much of each echo is fed back in to repeat again.
    pub fn tick(&mut self, input: f32, delay_samples: usize, feedback: f32) -> f32 {
        let len = self.buffer.len();
        let delay = delay_samples.clamp(1, len - 1);
        let out = self.buffer[(self.write + len - delay) % len];
        self.damp = flush(self.damp + (out - self.damp) * Self::BRIGHTNESS);
        self.buffer[self.write] = flush(input + self.damp * feedback);
        self.write = (self.write + 1) % len;
        out
    }
}

/// The held effect, a beat repeat. From the moment it is held, the next
/// eighth note plays through and is then looped; the longer it is held the
/// shorter the loop gets: an eighth note, then a sixteenth, then a
/// thirty-second. The song carries on underneath, so letting go drops back in
/// at the right place.
pub struct Stutter {
    ring: Vec<[f32; 2]>,
    write: usize,
    held: bool,
    /// Samples still to play through before the loop starts.
    capturing: usize,
    looping: bool,
    start: usize,
    len: usize,
    shortest: usize,
    pos: usize,
    passes: u32,
    mix: f32,
    mix_step: f32,
    edge: usize,
}

impl Stutter {
    /// Times each length plays before it halves, counting the first pass
    /// that plays through live.
    const PASSES_PER_LENGTH: u32 = 4;
    /// The loop never gets shorter than this fraction of its first length.
    const SHORTEST_FRACTION: usize = 4;
    const CROSSFADE_SECONDS: f32 = 0.004;
    const EDGE_SECONDS: f32 = 0.002;

    pub fn new(sample_rate: f32, max_samples: usize) -> Self {
        Self {
            ring: vec![[0.0; 2]; max_samples.max(64)],
            write: 0,
            held: false,
            capturing: 0,
            looping: false,
            start: 0,
            len: 1,
            shortest: 1,
            pos: 0,
            passes: 0,
            mix: 0.0,
            mix_step: 1.0 / (Self::CROSSFADE_SECONDS * sample_rate),
            edge: (Self::EDGE_SECONDS * sample_rate) as usize,
        }
    }

    /// Whether the effect is on, as a level for visuals: 1 from the moment it
    /// is held, fading to 0 just after it is let go.
    pub fn amount(&self) -> f32 {
        if self.held { 1.0 } else { self.mix }
    }

    /// `slice` is the length in samples the loop starts at.
    pub fn tick(&mut self, live: [f32; 2], hold: bool, slice: usize) -> [f32; 2] {
        let size = self.ring.len();
        if hold && !self.held {
            self.len = slice.clamp(16, size / 2);
            self.shortest = (self.len / Self::SHORTEST_FRACTION).max(16);
            self.capturing = self.len;
            self.looping = false;
        }
        if !hold {
            self.capturing = 0;
            self.looping = false;
        }
        self.held = hold;

        if !self.looping {
            // Recording stops while looping, so the loop is never overwritten.
            self.ring[self.write] = live;
            self.write = (self.write + 1) % size;
            if self.capturing > 0 {
                self.capturing -= 1;
                if self.capturing == 0 {
                    self.start = (self.write + size - self.len) % size;
                    self.pos = 0;
                    self.passes = 1;
                    self.looping = true;
                    // This sample was the last of the live pass.
                    return live;
                }
            }
        }

        let target = if self.looping { 1.0 } else { 0.0 };
        self.mix += (target - self.mix).clamp(-self.mix_step, self.mix_step);
        if self.mix <= 0.0 {
            return live;
        }

        let gain = self.edge_gain();
        let looped = self.ring[(self.start + self.pos) % size];
        self.pos += 1;
        if self.pos >= self.len {
            self.pos = 0;
            self.passes += 1;
            if self.passes.is_multiple_of(Self::PASSES_PER_LENGTH) {
                self.len = (self.len / 2).max(self.shortest);
            }
        }
        let dry = 1.0 - self.mix;
        let wet = self.mix * gain;
        [
            live[0] * dry + looped[0] * wet,
            live[1] * dry + looped[1] * wet,
        ]
    }

    /// Fades the very start and end of each pass of the loop, so the jump
    /// back to its start does not click.
    fn edge_gain(&self) -> f32 {
        let edge = self.edge.min(self.len / 4).max(1);
        let from_end = self.len - self.pos;
        if self.pos < edge {
            self.pos as f32 / edge as f32
        } else if from_end <= edge {
            from_end as f32 / edge as f32
        } else {
            1.0
        }
    }
}
