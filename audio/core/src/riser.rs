//! The riser: the sweep of noise that rises over the last bars before a
//! drop (iteration 14, package C).
//!
//! It is played by one number, the song's `riser` parameter, from 0 (none)
//! to 1 (all the way up), which a section sweeps up over the bars it rises
//! over; so a riser is a change over time like any other, saved with the
//! song. Turned up, three things rise together, as in the risers of house
//! and EDM:
//!
//! - white noise through a band-pass whose middle climbs from 450 Hz to
//!   12 kHz (a dull rush becoming a bright hiss), a little more resonant as
//!   it climbs, and wider (the two sides drift apart);
//! - three slightly detuned saws gliding up three octaves, from A2 to A5,
//!   quieter than the noise, softened, under it;
//! - the whole of it swelling: louder as it rises (the band it lets through
//!   is wider the higher it is, and the low one is made up for a little,
//!   so that it is heard from its first bar).
//!
//! The engine sends some of it to the song's room, so that it leaves a tail
//! when it stops. Let go of (the section ends, and the parameter goes back
//! to 0 in 10 ms), it fades out in a few tens of milliseconds where it got
//! to, rather than sweeping down: its band falls slowly, its level fast.
//! Measured and drawn: "As built by package C" in
//! `docs/specs/18-from-a-loop-to-a-song.md`. A beat of silence
//! (`Overlay::silent`) cuts it, and it stays cut until it is let go of, so
//! that it does not burst back in on the drop's downbeat.
//!
//! At 0 it makes nothing at all, and costs one comparison a sample.

use crate::filter::{Noise, Svf, SvfCoefs, glide};
use crate::synth::poly_blep;

/// The band-pass's middle, all the way down and all the way up.
const LOW_HZ: f32 = 450.0;
const HIGH_HZ: f32 = 12_000.0;
/// The band lets through less the lower it is (it is as wide as it is
/// high): made up for by this power of how far under the top it is, so that
/// the riser is heard from its first bar and not only its last.
const MAKE_UP: f32 = 0.3;
/// Its resonance, down and up (see `SvfCoefs::new`).
const RESONANCE: (f32, f32) = (0.3, 0.7);
/// Nothing of the riser under this: it would only muddy the low end.
const LOW_CUT_HZ: f32 = 150.0;
/// The saws: where they start, how many octaves they climb, how far apart
/// the three are tuned, how loud under the noise, and how soft.
const TONE_FROM_HZ: f32 = 110.0;
const TONE_OCTAVES: f32 = 3.0;
const DETUNES: [f32; 3] = [0.994, 1.0, 1.006];
const TONE_LEVEL: f32 = 0.22;
const TONE_SOFT_HZ: f32 = 3_500.0;
/// How loud it is all the way up.
const LEVEL: f32 = 0.6;
/// How much of the two sides is their own (the rest is common to both),
/// down and up.
const WIDTH: (f32, f32) = (0.25, 0.85);
/// How fast the level comes up and goes, and how slowly the band falls
/// once let go of, in seconds.
const ATTACK_SECONDS: f32 = 0.005;
const RELEASE_SECONDS: f32 = 0.008;
const FALL_SECONDS: f32 = 0.25;
/// Under this the riser counts as let go of: a cut riser may play again.
const LET_GO: f32 = 0.02;
/// The filters are set again this often, in samples (a tangent each).
const FILTERS_EVERY: u32 = 16;

pub(crate) struct Riser {
    sample_rate: f32,
    /// The common noise and each side's own.
    noise: [Noise; 3],
    band: [Svf; 2],
    low_cut: [Svf; 2],
    band_coefs: SvfCoefs,
    low_coefs: SvfCoefs,
    phases: [f32; 3],
    soft: [f32; 2],
    soft_pole: f32,
    /// What the band is made up by, for where it is now.
    make_up: f32,
    /// Where the sweep is (0 to 1), and how loud it is now.
    at: f32,
    level: f32,
    /// Cut by a beat of silence, until let go of.
    cut: bool,
    /// Whether it has anything going: if not, it makes nothing.
    sounding: bool,
    count: u32,
    attack: f32,
    release: f32,
    fall: f32,
}

impl Riser {
    pub fn new(sample_rate: f32) -> Self {
        let per = |seconds: f32| 1.0 - (-1.0 / (seconds * sample_rate)).exp();
        Self {
            sample_rate,
            noise: [
                Noise::new(0x51CE_0001),
                Noise::new(0x51CE_0002),
                Noise::new(0x51CE_0003),
            ],
            band: [Svf::default(); 2],
            low_cut: [Svf::default(); 2],
            band_coefs: SvfCoefs::UNSET,
            low_coefs: SvfCoefs::new(LOW_CUT_HZ, 0.0, sample_rate),
            phases: [0.0, 0.31, 0.67],
            soft: [0.0; 2],
            soft_pole: 1.0 - (-std::f32::consts::TAU * TONE_SOFT_HZ / sample_rate).exp(),
            make_up: 1.0,
            at: 0.0,
            level: 0.0,
            cut: false,
            sounding: false,
            count: 0,
            attack: per(ATTACK_SECONDS),
            release: per(RELEASE_SECONDS),
            fall: per(FALL_SECONDS),
        }
    }

    /// One sample of the riser, turned to `amount` (0 to 1); `hushed` while
    /// the song is silent on a beat. `None` while it makes nothing.
    pub fn tick(&mut self, amount: f32, hushed: bool) -> Option<[f32; 2]> {
        if amount <= LET_GO {
            self.cut = false;
        } else if hushed {
            self.cut = true;
        }
        let wanted = if self.cut { 0.0 } else { swell(amount) };
        if wanted == 0.0 && self.level == 0.0 {
            if self.sounding {
                self.rest();
            }
            return None;
        }
        if !self.sounding {
            self.sounding = true;
            self.at = amount;
            self.count = 0;
        }
        // Up at once with the parameter (it glides already); down slowly, so
        // that a riser let go of fades where it got to.
        if amount >= self.at {
            self.at = amount;
        } else {
            self.at += (amount - self.at) * self.fall;
        }
        let rate = if wanted > self.level {
            self.attack
        } else {
            self.release
        };
        glide(&mut self.level, wanted, rate);
        if self.count.is_multiple_of(FILTERS_EVERY) {
            let middle = LOW_HZ * (HIGH_HZ / LOW_HZ).powf(self.at);
            let resonance = RESONANCE.0 + (RESONANCE.1 - RESONANCE.0) * self.at;
            self.band_coefs = SvfCoefs::new(middle, resonance, self.sample_rate);
            self.make_up = (HIGH_HZ / middle).powf(MAKE_UP);
        }
        self.count = self.count.wrapping_add(1);
        let tone = self.tone(TONE_FROM_HZ * (TONE_OCTAVES * self.at).exp2());
        let own = WIDTH.0 + (WIDTH.1 - WIDTH.0) * self.at;
        let common = (1.0 - own * own).sqrt();
        let shared = self.noise[0].tick();
        let mut out = [0.0; 2];
        for (side, sample) in out.iter_mut().enumerate() {
            let noise = shared * common + self.noise[1 + side].tick() * own;
            let band = self.band[side].tick(noise, &self.band_coefs).band * self.make_up;
            let both = band + tone[side] * TONE_LEVEL;
            *sample = self.low_cut[side].tick(both, &self.low_coefs).high * self.level * LEVEL;
        }
        Some(out)
    }

    /// The saws at `hz`, softened: all three on each side, the lower louder
    /// on the left and the upper on the right (two alone beat deeply).
    fn tone(&mut self, hz: f32) -> [f32; 2] {
        let mut saws = [0.0; 3];
        for ((saw, phase), detune) in saws.iter_mut().zip(&mut self.phases).zip(DETUNES) {
            let step = (hz * detune / self.sample_rate).min(0.5);
            *phase += step;
            if *phase >= 1.0 {
                *phase -= 1.0;
            }
            *saw = 2.0 * *phase - 1.0 - poly_blep(*phase, step);
        }
        let raw = [
            (saws[0] + saws[1] * 0.6 + saws[2] * 0.35) * 0.5,
            (saws[2] + saws[1] * 0.6 + saws[0] * 0.35) * 0.5,
        ];
        for (soft, raw) in self.soft.iter_mut().zip(raw) {
            *soft += (raw - *soft) * self.soft_pole;
        }
        self.soft
    }

    /// Quiet again: everything back to where a new riser starts from (the
    /// noise goes on from where it was, the same every run).
    fn rest(&mut self) {
        self.sounding = false;
        self.band = [Svf::default(); 2];
        self.low_cut = [Svf::default(); 2];
        self.soft = [0.0; 2];
        self.phases = [0.0, 0.31, 0.67];
        self.at = 0.0;
    }
}

/// How loud the riser is at `amount`, 0 to 1: it swells.
fn swell(amount: f32) -> f32 {
    let amount = amount.clamp(0.0, 1.0);
    amount * (0.5 + 0.5 * amount)
}

#[cfg(test)]
mod tests {
    use super::*;

    const RATE: f32 = 48_000.0;

    fn power(samples: &[[f32; 2]]) -> f32 {
        samples.iter().map(|frame| frame[0] * frame[0]).sum::<f32>() / samples.len() as f32
    }

    /// The share of the riser's energy that is in quick changes from one
    /// sample to the next: how bright it is.
    fn brightness(samples: &[[f32; 2]]) -> f32 {
        let changes: f32 = samples
            .windows(2)
            .map(|pair| (pair[1][0] - pair[0][0]).powi(2))
            .sum();
        changes / samples.iter().map(|frame| frame[0] * frame[0]).sum::<f32>()
    }

    #[test]
    fn at_nothing_it_makes_nothing() {
        let mut riser = Riser::new(RATE);
        assert!((0..1000).all(|_| riser.tick(0.0, false).is_none()));
    }

    #[test]
    fn turned_up_it_swells_and_brightens() {
        let mut riser = Riser::new(RATE);
        let mut parts: Vec<Vec<[f32; 2]>> = Vec::new();
        for quarter in 1..=4 {
            let amount = quarter as f32 / 4.0;
            parts.push(
                (0..12_000)
                    .map(|_| riser.tick(amount, false).unwrap())
                    .collect(),
            );
        }
        for pair in parts.windows(2) {
            assert!(
                power(&pair[1]) > power(&pair[0]) * 1.5,
                "louder as it rises"
            );
            assert!(
                brightness(&pair[1]) > brightness(&pair[0]) * 1.5,
                "and brighter"
            );
        }
        let top = parts[3]
            .iter()
            .fold(0.0_f32, |most, frame| most.max(frame[0].abs()));
        assert!(top > 0.1 && top < 1.0, "loud, under full scale: {top}");
        // The two sides are not the same.
        let alike = parts[3]
            .iter()
            .map(|frame| frame[0] * frame[1])
            .sum::<f32>()
            / (power(&parts[3]) * parts[3].len() as f32);
        assert!(alike < 0.8, "{alike}");
    }

    #[test]
    fn let_go_of_it_fades_where_it_got_to_and_then_makes_nothing() {
        let mut riser = Riser::new(RATE);
        for _ in 0..4_800 {
            riser.tick(1.0, false);
        }
        // A tenth of a second after it is let go of it is all but gone, then
        // gone.
        let after: Vec<[f32; 2]> = (0..4_800)
            .map(|_| riser.tick(0.0, false).unwrap_or([0.0; 2]))
            .collect();
        let tail = after[4_500..]
            .iter()
            .fold(0.0_f32, |most, frame| most.max(frame[0].abs()));
        assert!(tail < 1e-3, "{tail}");
        let mut quiet = 0;
        while riser.tick(0.0, false).is_some() {
            quiet += 1;
            assert!(quiet < 48_000, "it never stopped");
        }
    }

    #[test]
    fn a_beat_of_silence_cuts_it_until_it_is_let_go_of() {
        let mut riser = Riser::new(RATE);
        for _ in 0..4_800 {
            riser.tick(0.9, false);
        }
        for _ in 0..4_800 {
            riser.tick(0.95, true);
        }
        // Past the silence, still turned up: it stays out.
        let after = (0..2_400)
            .map(|_| riser.tick(1.0, false).map_or(0.0, |frame| frame[0].abs()))
            .fold(0.0_f32, f32::max);
        assert!(after < 1e-4, "{after}");
        // Let go of and turned up again, it plays.
        for _ in 0..4_800 {
            riser.tick(0.0, false);
        }
        assert!((0..4_800).any(|_| riser.tick(0.9, false).is_some_and(|frame| frame[0] != 0.0)));
    }
}
