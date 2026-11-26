//! The whole-song effects a DJ plays over everything, held from the laptop:
//! bass only, highs only, a crusher, a gate in time, an echo throw, a
//! freeze and a spin-back. (The slowdown and the tape stop change the speed
//! of the whole engine, and are in [`crate::speed`].)
//!
//! They sit on the master bus after the held stutter and before the master
//! filter. Each is a `perform` parameter (played, never saved with a song),
//! goes in and out in time with the song where that matters and smoothly
//! where that does, and hands its input through untouched, sample for
//! sample, while it is off and its tail has died away. Everything is
//! allocated up front.
//!
//! Where the song is comes in with every sample as a place in steps
//! ([`Deck::tick`]): the gate chops on that grid, and the freeze and the
//! spin-back let the music back in on the next beat line.

use crate::filter::{Svf, SvfCoefs, flush};
use crate::params::GlobalParam;

/// What the deck reports for visuals, in this order (see
/// [`crate::Controls::deck`]). Each is 0 to 1 unless it says otherwise.
///
/// - `slow`, `stop`: how far the slowdown and the tape stop have gone.
/// - `speed`: how fast the whole song is running, 1 normal, 0 stopped.
/// - `lows`, `highs`, `crush`: how far each has taken over.
/// - `gate`: 1 while the gate is chopping. `gate_open`: how open it is right
///   now (1 when it is not chopping).
/// - `throw`: how open the echo throw's send is. `echo`: how loud its
///   repeats are.
/// - `freeze`: how much of the music has been taken over by the frozen
///   cloud.
/// - `rewind`: how much of the music the spin-back has taken away. `spin`:
///   how fast it is spinning back.
pub const DECK_VALUES: [&str; 13] = [
    "slow",
    "stop",
    "speed",
    "lows",
    "highs",
    "crush",
    "gate",
    "gate_open",
    "throw",
    "echo",
    "freeze",
    "rewind",
    "spin",
];
pub const DECK_VALUE_COUNT: usize = DECK_VALUES.len();
/// What the deck reports with nothing held: the song at full speed, the gate
/// open.
pub const DECK_AT_REST: [f32; DECK_VALUE_COUNT] = [
    0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0,
];

/// Bass only: a low-pass of 24 dB an octave sweeps down to here.
const LOWS_HZ: f32 = 180.0;
/// Highs only: a high-pass of 24 dB an octave sweeps up to here.
const HIGHS_HZ: f32 = 1_200.0;
/// Where each starts its sweep from, and so is out of the way.
const LOWS_OPEN_HZ: f32 = 20_000.0;
const HIGHS_OPEN_HZ: f32 = 16.0;
/// How much louder each is made at full, so taking half the music away does
/// not just sound like turning it down.
const LOWS_GAIN: f32 = 1.5;
const HIGHS_GAIN: f32 = 1.7;
/// How long they take to sweep in and out, in steps: a swoosh in, quicker
/// out.
const ISOLATE_IN_STEPS: f64 = 2.0;
const ISOLATE_OUT_STEPS: f64 = 1.0;
/// The two halves of a fourth-order Butterworth filter, as the resonance of
/// two state variable filters in a row (`2 - 1.9 r` is each one's damping).
const BUTTERWORTH: [f32; 2] = [0.080_1, 0.649_8];
/// A swept filter works out its coefficients this often, in samples.
const RETUNE_EVERY: u32 = 16;

/// The crusher at full: every sample held this many times, and this many
/// bits left of the sixteen.
const CRUSH_HOLD: f32 = 14.0;
const CRUSH_BITS: f32 = 4.0;
const CRUSH_FROM_BITS: f32 = 12.0;
const CRUSH_IN_STEPS: f64 = 1.0;
const CRUSH_OUT_STEPS: f64 = 0.5;

/// The gate: which sixteenths of a bar are open, and for how much of the
/// step an open one lets the music through.
const GATE_PATTERN: [bool; 16] = [
    true, false, true, true, true, false, true, true, true, false, true, false, true, true, true,
    true,
];
const GATE_OPEN: f64 = 0.6;
const GATE_ATTACK_SECONDS: f32 = 0.001;
const GATE_RELEASE_SECONDS: f32 = 0.003;

/// The echo throw: a ping-pong between left and right a dotted eighth
/// apart, each repeat thinner than the last.
const THROW_STEPS: f64 = 3.0;
const THROW_FEEDBACK: f32 = 0.62;
const THROW_WET: f32 = 1.0;
const THROW_LOW_CUT_HZ: f32 = 280.0;
const THROW_HIGH_CUT_HZ: f32 = 5_000.0;
const THROW_SEND_SECONDS: f32 = 0.004;
/// Longest the echo can be: three steps at the slowest tempo there is.
const THROW_BUFFER_SECONDS: f32 = 2.4;

/// The freeze: one beat of the music is taken into a cloud that does not
/// fade while the key is held; the music itself fades out under it.
const FREEZE_TAKE_STEPS: f64 = 4.0;
const FREEZE_LET_STEPS: f64 = 2.0;
const FREEZE_DRY_OUT_STEPS: f64 = 2.0;
const FREEZE_HELD_SECONDS: f32 = 60.0;
const FREEZE_TAIL_SECONDS: f32 = 2.4;
const FREEZE_LOW_CUT_HZ: f32 = 220.0;
const FREEZE_GAIN: f32 = 1.1;

/// The spin-back: the record is grabbed (forward to backward in `GRAB`
/// seconds), flung back at up to `SPIN_SPEED` times normal and slows to a
/// stop over `SPIN` seconds.
const REWIND_TAPE_SECONDS: f32 = 4.0;
const REWIND_GRAB_SECONDS: f64 = 0.07;
const REWIND_SPIN_SECONDS: f64 = 1.1;
const REWIND_SPIN_SPEED: f64 = 3.2;
/// How far behind the newest sample the spin starts, in seconds, so that
/// the grab, which still moves forward for a moment, never runs off the end.
const REWIND_LEAD_SECONDS: f64 = 0.012;
const REWIND_WET_OUT_SECONDS: f32 = 0.025;

/// How quickly the dry music is faded out or back in by the freeze and the
/// spin-back: fast, so the effect is there the moment it is pressed, but
/// never a click.
const CUT_SECONDS: f32 = 0.005;
/// A tail quieter than this (about -100 dB) is over.
const TAIL_FLOOR: f32 = 1.0e-5;

fn smooth(amount: f32) -> f32 {
    amount * amount * (3.0 - 2.0 * amount)
}

/// Whether the song has reached `place` (a place in steps). A place far
/// ahead is reached at once: the transport went back to the start.
fn reached(now: f64, place: f64) -> bool {
    now >= place || now < place - 2.0 * crate::controls::STEPS_PER_BAR as f64
}

/// The next beat line at or after `place`.
fn next_beat(place: f64) -> f64 {
    let beat = crate::controls::STEPS_PER_BEAT as f64;
    (place / beat).ceil() * beat
}

/// A value that moves toward where it is told, at its own pace up and down,
/// and lands there exactly.
#[derive(Clone, Copy, Default)]
struct Ramp {
    value: f32,
    up: f32,
    down: f32,
}

impl Ramp {
    /// Moving the whole way up in `up_samples` and down in `down_samples`.
    fn pace(&mut self, up_samples: f64, down_samples: f64) {
        self.up = (1.0 / up_samples.max(1.0)) as f32;
        self.down = (1.0 / down_samples.max(1.0)) as f32;
    }

    fn tick(&mut self, target: f32) -> f32 {
        if self.value < target {
            self.value = (self.value + self.up).min(target);
        } else if self.value > target {
            self.value = (self.value - self.down).max(target);
        }
        self.value
    }
}

/// A one-pole low-pass, for the gentle filters on the echo and the cloud.
#[derive(Clone, Copy, Default)]
struct OnePole {
    state: f32,
    rate: f32,
}

impl OnePole {
    fn new(hz: f32, sample_rate: f32) -> Self {
        Self {
            state: 0.0,
            rate: 1.0 - (-std::f32::consts::TAU * hz / sample_rate).exp(),
        }
    }

    fn low(&mut self, input: f32) -> f32 {
        self.state = flush(self.state + (input - self.state) * self.rate);
        self.state
    }

    fn high(&mut self, input: f32) -> f32 {
        input - self.low(input)
    }
}

/// Bass only or highs only: a steep filter swept across the whole range.
struct Isolator {
    keeps_highs: bool,
    amount: Ramp,
    stages: [[Svf; 2]; 2],
    coefs: [SvfCoefs; 2],
    /// The amount `coefs` were worked out for; below zero for none.
    tuned_for: f32,
    countdown: u32,
    clean: bool,
}

impl Isolator {
    fn new(keeps_highs: bool) -> Self {
        Self {
            keeps_highs,
            amount: Ramp::default(),
            stages: [[Svf::default(); 2]; 2],
            coefs: [SvfCoefs::default(); 2],
            tuned_for: -1.0,
            countdown: 0,
            clean: true,
        }
    }

    fn cutoff(&self, amount: f32) -> f32 {
        let (open, shut) = if self.keeps_highs {
            (HIGHS_OPEN_HZ, HIGHS_HZ)
        } else {
            (LOWS_OPEN_HZ, LOWS_HZ)
        };
        open * (shut / open).powf(smooth(amount))
    }

    fn tick(&mut self, input: [f32; 2], target: f32, sample_rate: f32) -> [f32; 2] {
        let amount = self.amount.tick(target);
        if amount == 0.0 {
            if !self.clean {
                self.stages = [[Svf::default(); 2]; 2];
                self.tuned_for = -1.0;
                self.clean = true;
            }
            return input;
        }
        self.clean = false;
        if amount != self.tuned_for && (self.countdown == 0 || amount == target) {
            let hz = self.cutoff(amount);
            self.coefs = BUTTERWORTH.map(|resonance| SvfCoefs::new(hz, resonance, sample_rate));
            self.tuned_for = amount;
            self.countdown = RETUNE_EVERY;
        }
        self.countdown = self.countdown.saturating_sub(1);
        // In over the first part of the sweep, while the filter is still out
        // of the way: so the very start is exactly what came in.
        let blend = (amount * 8.0).min(1.0);
        let lift = 1.0
            + ((if self.keeps_highs {
                HIGHS_GAIN
            } else {
                LOWS_GAIN
            }) - 1.0)
                * smooth(amount);
        let mut out = input;
        for (side, sample) in out.iter_mut().enumerate() {
            let mut wet = *sample;
            for (stage, coefs) in self.coefs.iter().enumerate() {
                let filtered = self.stages[stage][side].tick(wet, coefs);
                wet = if self.keeps_highs {
                    filtered.high
                } else {
                    filtered.low
                };
            }
            *sample = (*sample + (wet - *sample) * blend) * lift;
        }
        out
    }
}

/// The crusher: fewer samples and fewer bits.
#[derive(Default)]
struct Crusher {
    amount: Ramp,
    held: [f32; 2],
    count: u32,
}

impl Crusher {
    fn tick(&mut self, input: [f32; 2], target: f32) -> [f32; 2] {
        let amount = self.amount.tick(target);
        if amount == 0.0 {
            self.count = 0;
            return input;
        }
        if self.count == 0 {
            let levels = (CRUSH_FROM_BITS - (CRUSH_FROM_BITS - CRUSH_BITS) * amount - 1.0).exp2();
            self.held = input.map(|sample| (sample * levels).round() / levels);
            self.count = 1 + (amount * amount.sqrt() * (CRUSH_HOLD - 1.0)) as u32;
        }
        self.count -= 1;
        let blend = (amount * 6.0).min(1.0);
        [
            input[0] + (self.held[0] - input[0]) * blend,
            input[1] + (self.held[1] - input[1]) * blend,
        ]
    }
}

/// The gate: the music chopped into sixteenths, in a pattern, in time.
struct Gate {
    /// Chopping now, and what the key last asked for.
    on: bool,
    wanted: bool,
    /// The step line at which `on` becomes `wanted`; NaN for none.
    switch_at: f64,
    open: f32,
    attack: f32,
    release: f32,
}

impl Gate {
    fn new(sample_rate: f32) -> Self {
        let rate = |seconds: f32| 1.0 - (-1.0 / (seconds * sample_rate)).exp();
        Self {
            on: false,
            wanted: false,
            switch_at: f64::NAN,
            open: 1.0,
            attack: rate(GATE_ATTACK_SECONDS),
            release: rate(GATE_RELEASE_SECONDS),
        }
    }

    fn tick(&mut self, input: [f32; 2], held: bool, place: f64) -> [f32; 2] {
        if held != self.wanted {
            self.wanted = held;
            // On and off on a sixteenth: this one if it is just beginning,
            // or else the next.
            self.switch_at = place.ceil();
        }
        if !self.switch_at.is_nan() && reached(place, self.switch_at) {
            self.on = self.wanted;
            self.switch_at = f64::NAN;
        }
        if !self.on && self.open == 1.0 {
            return input;
        }
        let step = place.floor();
        let open = !self.on
            || (GATE_PATTERN[step.rem_euclid(GATE_PATTERN.len() as f64) as usize]
                && place - step < GATE_OPEN);
        let (target, rate) = if open {
            (1.0, self.attack)
        } else {
            (0.0, self.release)
        };
        // Lands on the target once it is inaudibly close: near 1 a float
        // cannot move by a small enough step to get there by itself.
        self.open += (target - self.open) * rate;
        if (target - self.open).abs() < 1.0e-4 {
            self.open = target;
        }
        input.map(|sample| sample * self.open)
    }
}

/// The echo throw: what is playing while it is held is thrown into a
/// ping-pong echo, which rings on after it is let go.
struct Throw {
    left: Vec<f32>,
    right: Vec<f32>,
    write: usize,
    delay: usize,
    send: f32,
    send_rate: f32,
    filters: [(OnePole, OnePole); 2],
    ringing: bool,
    quiet: usize,
    level: f32,
    level_fall: f32,
}

impl Throw {
    fn new(sample_rate: f32) -> Self {
        let length = (THROW_BUFFER_SECONDS * sample_rate) as usize + 2;
        let filter = || {
            (
                OnePole::new(THROW_LOW_CUT_HZ, sample_rate),
                OnePole::new(THROW_HIGH_CUT_HZ, sample_rate),
            )
        };
        Self {
            left: vec![0.0; length],
            right: vec![0.0; length],
            write: 0,
            delay: 1,
            send: 0.0,
            send_rate: 1.0 / (THROW_SEND_SECONDS * sample_rate),
            filters: [filter(), filter()],
            ringing: false,
            quiet: 0,
            level: 0.0,
            level_fall: (-1.0 / (0.15 * sample_rate)).exp(),
        }
    }

    fn configure(&mut self, samples_per_step: f64) {
        self.delay = ((THROW_STEPS * samples_per_step) as usize).clamp(1, self.left.len() - 1);
    }

    fn tick(&mut self, input: [f32; 2], held: bool) -> [f32; 2] {
        let target = if held { 1.0 } else { 0.0 };
        self.send += (target - self.send).clamp(-self.send_rate, self.send_rate);
        if !self.ringing && self.send == 0.0 {
            return input;
        }
        self.ringing = true;
        let length = self.left.len();
        let read = (self.write + length - self.delay) % length;
        let out = [self.left[read], self.right[read]];
        // Each repeat loses its lows and its highs, so they get thinner and
        // never pile up into mud.
        let thin = |filters: &mut (OnePole, OnePole), sample: f32| {
            filters.1.low(filters.0.high(sample)) * THROW_FEEDBACK
        };
        let thrown = (input[0] + input[1]) * 0.5 * self.send;
        let to_left = thrown + thin(&mut self.filters[0], out[1]);
        let to_right = thin(&mut self.filters[1], out[0]);
        self.left[self.write] = flush(to_left);
        self.right[self.write] = flush(to_right);
        self.write = (self.write + 1) % length;

        let loudest = out[0].abs().max(out[1].abs());
        self.level = (self.level * self.level_fall).max(loudest);
        if self.send == 0.0 && loudest < TAIL_FLOOR {
            self.quiet += 1;
            if self.quiet > self.delay * 2 + RETUNE_EVERY as usize {
                // What is left is far below hearing: let it go now rather
                // than fading for half a minute.
                self.left.fill(0.0);
                self.right.fill(0.0);
                self.filters = self.filters.map(|(mut low, mut high)| {
                    low.state = 0.0;
                    high.state = 0.0;
                    (low, high)
                });
                self.ringing = false;
                self.quiet = 0;
                self.level = 0.0;
            }
        } else {
            self.quiet = 0;
        }
        [input[0] + out[0] * THROW_WET, input[1] + out[1] * THROW_WET]
    }
}

/// A cloud of sound that can hold still: a feedback network of eight delay
/// lines (with a Householder mix), diffused on the way in. With a long
/// enough time it does not fade at all.
struct Cloud {
    lines: [Vec<f32>; Self::LINES],
    positions: [usize; Self::LINES],
    damping: [OnePole; Self::LINES],
    gains: [f32; Self::LINES],
    diffusers: [(Vec<f32>, usize); 2],
    seconds: f32,
    sample_rate: f32,
}

impl Cloud {
    const LINES: usize = 8;
    /// Lengths in milliseconds, chosen to share no simple ratios.
    const LINE_MS: [f32; Self::LINES] = [41.1, 47.3, 53.9, 59.3, 67.1, 73.7, 79.9, 87.1];
    const DIFFUSER_MS: [f32; 2] = [5.3, 7.9];
    const DIFFUSION: f32 = 0.6;
    const DAMP_HZ: f32 = 16_000.0;

    fn new(sample_rate: f32) -> Self {
        let samples = |ms: f32| ((ms * sample_rate / 1000.0) as usize).max(2);
        Self {
            lines: Self::LINE_MS.map(|ms| vec![0.0; samples(ms)]),
            positions: [0; Self::LINES],
            damping: [OnePole::new(Self::DAMP_HZ, sample_rate); Self::LINES],
            gains: [0.0; Self::LINES],
            diffusers: Self::DIFFUSER_MS.map(|ms| (vec![0.0; samples(ms)], 0)),
            seconds: 0.0,
            sample_rate,
        }
    }

    /// How long the cloud takes to fade by 60 dB.
    fn fade_over(&mut self, seconds: f32) {
        if seconds == self.seconds {
            return;
        }
        self.seconds = seconds;
        for (gain, line) in self.gains.iter_mut().zip(&self.lines) {
            let trip = line.len() as f32 / self.sample_rate;
            *gain = 10.0_f32.powf(-3.0 * trip / seconds);
        }
    }

    fn clear(&mut self) {
        for line in &mut self.lines {
            line.fill(0.0);
        }
        for (buffer, _) in &mut self.diffusers {
            buffer.fill(0.0);
        }
        for damping in &mut self.damping {
            damping.state = 0.0;
        }
    }

    fn tick(&mut self, input: f32) -> [f32; 2] {
        let mut diffused = input;
        for (buffer, position) in &mut self.diffusers {
            let delayed = buffer[*position];
            let out = delayed - Self::DIFFUSION * diffused;
            buffer[*position] = flush(diffused + Self::DIFFUSION * out);
            *position = (*position + 1) % buffer.len();
            diffused = out;
        }
        let mut taps = [0.0_f32; Self::LINES];
        for (index, tap) in taps.iter_mut().enumerate() {
            let line = &self.lines[index];
            *tap = self.damping[index].low(line[self.positions[index]]);
        }
        // Householder: every line hears every other, and none is louder for
        // it.
        let shared = taps.iter().sum::<f32>() * (2.0 / Self::LINES as f32);
        for (index, tap) in taps.iter().enumerate() {
            let sign = if index % 2 == 0 { 1.0 } else { -1.0 };
            let line = &mut self.lines[index];
            let position = self.positions[index];
            line[position] = flush(diffused * sign * 0.35 + (tap - shared) * self.gains[index]);
            self.positions[index] = (position + 1) % line.len();
        }
        [
            taps[0] - taps[2] + taps[4] - taps[6],
            taps[1] - taps[3] + taps[5] - taps[7],
        ]
    }
}

/// The freeze: a beat of the music is caught in a cloud that holds still
/// while the key is held, and the music fades out under it. Let go, the
/// music is back on the next beat and the cloud fades away.
struct Freeze {
    cloud: Cloud,
    /// Two in a row: the cloud is kept clear of the kick and the bass, which
    /// held still would only boom.
    low_cut: [OnePole; 2],
    held: bool,
    /// Samples left of taking the music in.
    taking: f64,
    send: Ramp,
    dry: Ramp,
    /// Where the music comes back; NaN while it is not waiting to.
    back_at: f64,
    dry_target: f32,
    ringing: bool,
    quiet: usize,
    samples_per_step: f64,
}

impl Freeze {
    fn new(sample_rate: f32) -> Self {
        let mut cloud = Cloud::new(sample_rate);
        cloud.fade_over(FREEZE_TAIL_SECONDS);
        Self {
            cloud,
            low_cut: [OnePole::new(FREEZE_LOW_CUT_HZ, sample_rate); 2],
            held: false,
            taking: 0.0,
            send: Ramp::default(),
            dry: Ramp {
                value: 1.0,
                ..Ramp::default()
            },
            back_at: f64::NAN,
            dry_target: 1.0,
            ringing: false,
            quiet: 0,
            samples_per_step: 1.0,
        }
    }

    fn configure(&mut self, samples_per_step: f64, sample_rate: f32) {
        self.samples_per_step = samples_per_step;
        // Both come in at once and go out slowly: the music fades out under
        // the cloud, and is let back in with a cut.
        let cut = f64::from(CUT_SECONDS * sample_rate);
        self.send.pace(cut, FREEZE_LET_STEPS * samples_per_step);
        self.dry.pace(cut, FREEZE_DRY_OUT_STEPS * samples_per_step);
    }

    fn tick(&mut self, input: [f32; 2], held: bool, place: f64) -> [f32; 2] {
        if held && !self.held {
            self.taking = FREEZE_TAKE_STEPS * self.samples_per_step;
            self.dry_target = 0.0;
            self.back_at = f64::NAN;
            self.cloud.fade_over(FREEZE_HELD_SECONDS);
            self.ringing = true;
        } else if !held && self.held {
            self.taking = 0.0;
            self.back_at = next_beat(place);
            self.cloud.fade_over(FREEZE_TAIL_SECONDS);
        }
        self.held = held;
        if !self.back_at.is_nan() && reached(place, self.back_at) {
            self.dry_target = 1.0;
            self.back_at = f64::NAN;
        }
        if !self.ringing && self.dry.value == 1.0 {
            return input;
        }
        let send = self.send.tick(if self.taking > 0.0 { 1.0 } else { 0.0 });
        self.taking = (self.taking - 1.0).max(0.0);
        let dry = self.dry.tick(self.dry_target);
        let middle = (input[0] + input[1]) * 0.5;
        let once = self.low_cut[0].high(middle);
        let taken = self.low_cut[1].high(once) * send;
        let cloud = self.cloud.tick(taken);
        let loudest = cloud[0].abs().max(cloud[1].abs());
        if !self.held && dry == 1.0 && loudest < TAIL_FLOOR {
            self.quiet += 1;
            if self.quiet > (self.cloud.lines[Cloud::LINES - 1].len() * 4) {
                self.cloud.clear();
                self.low_cut = self.low_cut.map(|mut cut| {
                    cut.state = 0.0;
                    cut
                });
                self.ringing = false;
                self.quiet = 0;
            }
        } else {
            self.quiet = 0;
        }
        [
            input[0] * dry + cloud[0] * FREEZE_GAIN,
            input[1] * dry + cloud[1] * FREEZE_GAIN,
        ]
    }

    /// How much of the music the cloud has taken over.
    fn amount(&self) -> f32 {
        if self.ringing {
            1.0 - self.dry.value
        } else {
            0.0
        }
    }
}

/// The spin-back: the record is grabbed and flung backwards, what was just
/// played screams back past, and the music is gone until the key is let go;
/// then it is back on the next beat.
struct Rewind {
    tape: Vec<[f32; 2]>,
    write: usize,
    held: bool,
    /// Seconds since it was grabbed, and whether it is still spinning.
    since: f64,
    spinning: bool,
    read: f64,
    speed: f64,
    dry: Ramp,
    dry_target: f32,
    wet: Ramp,
    back_at: f64,
    sample_rate: f64,
}

impl Rewind {
    fn new(sample_rate: f32) -> Self {
        let cut = f64::from(CUT_SECONDS * sample_rate);
        let mut dry = Ramp {
            value: 1.0,
            ..Ramp::default()
        };
        dry.pace(cut, cut);
        let mut wet = Ramp::default();
        wet.pace(1.0, f64::from(REWIND_WET_OUT_SECONDS * sample_rate));
        Self {
            tape: vec![[0.0; 2]; (REWIND_TAPE_SECONDS * sample_rate) as usize],
            write: 0,
            held: false,
            since: 0.0,
            spinning: false,
            read: 0.0,
            speed: 0.0,
            dry,
            dry_target: 1.0,
            wet,
            back_at: f64::NAN,
            sample_rate: f64::from(sample_rate),
        }
    }

    /// Always listening, so that there is something to spin back.
    fn record(&mut self, input: [f32; 2]) {
        self.tape[self.write] = input;
        self.write = (self.write + 1) % self.tape.len();
    }

    fn idle(&self) -> bool {
        !self.held && self.dry.value == 1.0 && self.wet.value == 0.0
    }

    /// How fast the record turns `since` seconds after it was grabbed: 1
    /// is forward at normal speed, negative is backward.
    fn speed_at(since: f64) -> f64 {
        if since < REWIND_GRAB_SECONDS {
            return 1.0 - (1.0 + REWIND_SPIN_SPEED) * since / REWIND_GRAB_SECONDS;
        }
        let left = 1.0 - (since - REWIND_GRAB_SECONDS) / REWIND_SPIN_SECONDS;
        if left <= 0.0 {
            0.0
        } else {
            -REWIND_SPIN_SPEED * left * left
        }
    }

    fn tick(&mut self, input: [f32; 2], held: bool, place: f64) -> [f32; 2] {
        if held && !self.held {
            self.spinning = true;
            self.since = 0.0;
            let lead = REWIND_LEAD_SECONDS * self.sample_rate;
            self.read = (self.write as f64 - 1.0 - lead).rem_euclid(self.tape.len() as f64);
            self.dry_target = 0.0;
            self.back_at = f64::NAN;
        } else if !held && self.held {
            self.spinning = false;
            self.back_at = next_beat(place);
        }
        self.held = held;
        if !self.back_at.is_nan() && reached(place, self.back_at) {
            self.dry_target = 1.0;
            self.back_at = f64::NAN;
        }
        if self.idle() {
            self.record(input);
            return input;
        }
        let dry = self.dry.tick(self.dry_target);
        let mut sample = [0.0; 2];
        if self.spinning {
            self.speed = Self::speed_at(self.since);
            self.since += 1.0 / self.sample_rate;
            if self.speed == 0.0 && self.since > REWIND_GRAB_SECONDS {
                self.spinning = false;
            }
            self.read = (self.read + self.speed).rem_euclid(self.tape.len() as f64);
            sample = self.at(self.read);
        } else {
            self.speed = 0.0;
        }
        // The faster it spins, the louder: a record that slows to a stop
        // fades with it.
        let loud = (self.speed.abs() as f32 / 0.8).min(1.0);
        let wet = self.wet.tick(if self.spinning { 1.0 } else { 0.0 });
        // The tape stands still while it is being played back.
        if !self.held && !self.spinning {
            self.record(input);
        }
        [
            input[0] * dry + sample[0] * loud * wet,
            input[1] * dry + sample[1] * loud * wet,
        ]
    }

    /// The tape between samples, smoothly.
    fn at(&self, place: f64) -> [f32; 2] {
        let length = self.tape.len();
        let whole = place.floor() as usize;
        let part = (place - place.floor()) as f32;
        let frame = |offset: isize| {
            self.tape[(whole as isize + offset).rem_euclid(length as isize) as usize]
        };
        crate::speed::hermite(&[frame(-1), frame(0), frame(1), frame(2)], part)
    }

    fn spin(&self) -> f32 {
        (self.speed.abs() / REWIND_SPIN_SPEED) as f32
    }
}

/// What the deck's parameters ask for, as read once a block.
#[derive(Clone, Copy, Default)]
struct Asked {
    lows: f32,
    highs: f32,
    crush: f32,
    gate: bool,
    throw: bool,
    freeze: bool,
    rewind: bool,
}

pub struct Deck {
    sample_rate: f32,
    asked: Asked,
    lows: Isolator,
    highs: Isolator,
    crusher: Crusher,
    gate: Gate,
    throw: Throw,
    freeze: Freeze,
    rewind: Rewind,
}

impl Deck {
    pub fn new(sample_rate: f32) -> Self {
        Self {
            sample_rate,
            asked: Asked::default(),
            lows: Isolator::new(false),
            highs: Isolator::new(true),
            crusher: Crusher::default(),
            gate: Gate::new(sample_rate),
            throw: Throw::new(sample_rate),
            freeze: Freeze::new(sample_rate),
            rewind: Rewind::new(sample_rate),
        }
    }

    /// Reads what the parameters ask for, and the length of a step. Once per
    /// block. `targets` is every global parameter, by index.
    pub fn configure(&mut self, targets: &[f32; GlobalParam::COUNT], samples_per_step: f64) {
        let value = |param: GlobalParam| targets[param.index()];
        self.asked = Asked {
            lows: value(GlobalParam::Lows),
            highs: value(GlobalParam::Highs),
            crush: value(GlobalParam::Crush),
            gate: value(GlobalParam::Gate) >= 0.5,
            throw: value(GlobalParam::Throw) >= 0.5,
            freeze: value(GlobalParam::Freeze) >= 0.5,
            rewind: value(GlobalParam::Rewind) >= 0.5,
        };
        let steps = |count: f64| count * samples_per_step;
        for isolator in [&mut self.lows, &mut self.highs] {
            isolator
                .amount
                .pace(steps(ISOLATE_IN_STEPS), steps(ISOLATE_OUT_STEPS));
        }
        self.crusher
            .amount
            .pace(steps(CRUSH_IN_STEPS), steps(CRUSH_OUT_STEPS));
        self.throw.configure(samples_per_step);
        self.freeze.configure(samples_per_step, self.sample_rate);
    }

    /// One frame of the mix through every effect. `place` is where the song
    /// is, in steps: since the transport started while it runs, on the
    /// engine's own clock while it is stopped.
    pub fn tick(&mut self, input: [f32; 2], place: f64) -> [f32; 2] {
        let asked = self.asked;
        let sample_rate = self.sample_rate;
        let mut mix = self.rewind.tick(input, asked.rewind, place);
        mix = self.crusher.tick(mix, asked.crush);
        mix = self.lows.tick(mix, asked.lows, sample_rate);
        mix = self.highs.tick(mix, asked.highs, sample_rate);
        mix = self.throw.tick(mix, asked.throw);
        mix = self.freeze.tick(mix, asked.freeze, place);
        self.gate.tick(mix, asked.gate, place)
    }

    /// What the deck is doing, for visuals: see [`DECK_VALUES`]. `speed` is
    /// the speed section's own report (`slow`, `stop`, `speed`).
    pub fn report(&self, speed: [f32; 3]) -> [f32; DECK_VALUE_COUNT] {
        let gating = self.gate.on || self.gate.open < 1.0;
        [
            speed[0],
            speed[1],
            speed[2],
            smooth(self.lows.amount.value),
            smooth(self.highs.amount.value),
            self.crusher.amount.value,
            if gating { 1.0 } else { 0.0 },
            self.gate.open,
            self.throw.send,
            (self.throw.level * 2.0).min(1.0),
            self.freeze.amount(),
            1.0 - self.rewind.dry.value,
            self.rewind.spin(),
        ]
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_report_names_every_value_once() {
        for (index, name) in DECK_VALUES.iter().enumerate() {
            assert_eq!(
                DECK_VALUES.iter().position(|other| other == name),
                Some(index)
            );
        }
        let deck = Deck::new(48_000.0);
        assert_eq!(deck.report([0.0, 0.0, 1.0]), DECK_AT_REST, "at rest");
        assert_eq!(DECK_VALUES[2], "speed");
        assert_eq!(DECK_VALUES[7], "gate_open");
    }

    #[test]
    fn a_ramp_lands_exactly_and_keeps_its_pace() {
        let mut ramp = Ramp::default();
        ramp.pace(4.0, 2.0);
        let up: Vec<f32> = (0..5).map(|_| ramp.tick(1.0)).collect();
        assert_eq!(up, [0.25, 0.5, 0.75, 1.0, 1.0]);
        assert_eq!(ramp.tick(0.0), 0.5);
        assert_eq!(ramp.tick(0.0), 0.0);
    }

    #[test]
    fn the_spin_goes_back_and_stops() {
        assert_eq!(Rewind::speed_at(0.0), 1.0, "it is playing when grabbed");
        assert!(Rewind::speed_at(REWIND_GRAB_SECONDS) <= -REWIND_SPIN_SPEED + 1.0e-9);
        let end = REWIND_GRAB_SECONDS + REWIND_SPIN_SECONDS;
        assert_eq!(Rewind::speed_at(end), 0.0);
        // How far back it goes, in seconds of music: well inside the tape.
        let mut back = 0.0;
        let mut since = 0.0;
        while since < end {
            back -= Rewind::speed_at(since) / 48_000.0;
            since += 1.0 / 48_000.0;
        }
        assert!(
            back > 0.8 && back < f64::from(REWIND_TAPE_SECONDS) - 0.5,
            "{back}"
        );
    }

    #[test]
    fn the_gate_waits_for_the_next_sixteenth() {
        let mut gate = Gate::new(48_000.0);
        let loud = [0.5, 0.5];
        // Held half way through step 1: still open until step 2 begins.
        assert_eq!(gate.tick(loud, true, 1.5), loud);
        assert!(!gate.on);
        let _ = gate.tick(loud, true, 2.0);
        assert!(gate.on);
    }

    #[test]
    fn the_cloud_holds_still_when_told_to() {
        let mut cloud = Cloud::new(48_000.0);
        cloud.fade_over(FREEZE_HELD_SECONDS);
        // Half a second of a chord.
        for frame in 0..24_000 {
            let time = frame as f32 / 48_000.0;
            let chord: f32 = [220.0, 277.2, 329.6, 880.0]
                .iter()
                .map(|hz| (std::f32::consts::TAU * hz * time).sin() * 0.1)
                .sum();
            let _ = cloud.tick(chord);
        }
        let level = |cloud: &mut Cloud, frames: usize| {
            let mut sum = 0.0_f64;
            for _ in 0..frames {
                let out = cloud.tick(0.0);
                sum += f64::from(out[0] * out[0] + out[1] * out[1]);
            }
            (sum / frames as f64).sqrt()
        };
        let early = level(&mut cloud, 24_000);
        let later = level(&mut cloud, 96_000);
        let late = level(&mut cloud, 24_000);
        assert!(early > 0.01, "something was caught: {early}");
        assert!(
            late > early * 0.6,
            "and it hardly fades: {early} then {late} ({later})"
        );
        assert!(late < early * 1.2, "nor grows");
    }
}
