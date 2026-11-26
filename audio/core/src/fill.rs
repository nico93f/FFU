//! The drum fill the sequencer plays at the end of a bar while `fill` is
//! held.
//!
//! A fill is made up as it goes, one step at a time, and every step is a
//! pure function of three things: the seed, which bar line the fill leads
//! to, and how many steps are left before that line. So the same seed plays
//! the same fills, each bar gets a different one, and it does not matter
//! when the button went down or how long the fill is set to be: the steps
//! that are played are the same ones either way.
//!
//! What makes it a fill rather than noise: it is played by the hands (the
//! snare and the tom, which is tuned up and down to be several toms), the
//! time-keeping voices drop out under it, it gets fuller and louder as the
//! bar line comes, and the bar line itself is marked with a cymbal and a
//! kick.

use crate::filter::Noise;
use crate::params::{CLAP, CYMBAL, HAT, KICK, OPEN_HAT, PERC, SNARE, TOM};

/// The longest a fill can be, in steps: a bar.
const LONGEST: usize = 16;
/// The toms of a kit, as semitones from the tom track's own tuning, lowest
/// first.
const TOMS: [i8; 4] = [-5, 0, 4, 7];

/// One hit of a fill.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct FillHit {
    pub track: usize,
    pub velocity: u8,
    /// How many times it is hit inside its step.
    pub repeat: u8,
    /// Semitones from the track's own tuning.
    pub tune: i8,
}

impl FillHit {
    pub fn plain(track: usize, velocity: u8) -> Self {
        Self {
            track,
            velocity,
            repeat: 1,
            tune: 0,
        }
    }
}

/// Whether a fill takes the place of what the pattern has on this track.
/// The hands cannot keep time and play a fill: the snare, clap, hats, tom
/// and percussion make way. The kick, the cymbal and the synths play on.
pub(crate) fn replaces(track: usize) -> bool {
    matches!(track, SNARE | CLAP | HAT | OPEN_HAT | TOM | PERC)
}

/// How hard a track is hit on the bar line a fill leads to, if the fill
/// marks it there: a cymbal and a kick. Only where the pattern has nothing
/// of its own on that step.
pub(crate) fn landing(track: usize) -> Option<u8> {
    match track {
        CYMBAL => Some(112),
        KICK => Some(118),
        _ => None,
    }
}

/// How a fill moves round the kit.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Shape {
    /// Snare first, then down the toms from the highest.
    DownTheToms,
    /// A snare roll that gets faster, ending on the low tom.
    Roll,
    /// Up the toms from the lowest, then two on the snare.
    UpTheToms,
    /// Two on the snare, two on a tom, and round again, the toms falling.
    BackAndForth,
}

/// Mixes the bits of a number thoroughly (the finishing step of
/// MurmurHash3, which is in the public domain).
fn scramble(mut bits: u32) -> u32 {
    bits ^= bits >> 16;
    bits = bits.wrapping_mul(0x85EB_CA6B);
    bits ^= bits >> 13;
    bits = bits.wrapping_mul(0xC2B2_AE35);
    bits ^ bits >> 16
}

/// Dice that depend on nothing but the seed, the bar line and `which`.
fn dice(seed: u32, downbeat: u64, which: u32) -> Noise {
    let mut bits = scramble(seed ^ 0x9E37_79B9);
    bits = scramble(bits ^ downbeat as u32);
    bits = scramble(bits ^ (downbeat >> 32) as u32 ^ which.wrapping_mul(0x9E37_79B9));
    Noise::new(bits | 1)
}

/// What a fill plays on the step that is `to_downbeat` steps before the bar
/// line (1 is the last step of the bar). `downbeat` says which bar line:
/// the number of the step it falls on, counted from the transport's start.
pub(crate) fn step(seed: u32, downbeat: u64, to_downbeat: usize) -> [Option<FillHit>; 2] {
    let left = to_downbeat.clamp(1, LONGEST);

    // Decided once for the whole fill.
    let mut whole = dice(seed, downbeat, 0);
    let shape = match (whole.unipolar() * 4.0) as u32 {
        0 => Shape::DownTheToms,
        1 => Shape::Roll,
        2 => Shape::UpTheToms,
        _ => Shape::BackAndForth,
    };
    let toms_over = if whole.unipolar() < 0.5 { 4 } else { 6 };
    let busy = 0.15 + 0.25 * whole.unipolar();

    // Decided for this step.
    let mut own = dice(seed, downbeat, left as u32);
    let plays = own.unipolar();
    let touch = own.unipolar();
    let doubles = own.unipolar();
    let both = own.unipolar();

    // How far the fill has built: near 0 a bar before the line, 1 on the
    // last step.
    let built = 1.0 - (left - 1) as f32 / LONGEST as f32;
    let on_beat = left.is_multiple_of(4);
    // Sparse and off the beat at first, every sixteenth by the end. A roll
    // does not leave gaps once it is going.
    let sure = left <= 3 || on_beat || (shape == Shape::Roll && left <= 8);
    if !sure && plays >= busy + 0.75 * built {
        return [None, None];
    }

    // Louder all the way, the beats leaning a little harder.
    let accent = if on_beat { 8.0 } else { 0.0 };
    let velocity = (50.0 + 68.0 * built + (touch - 0.5) * 10.0 + accent).clamp(1.0, 127.0) as u8;
    let snare = FillHit::plain(SNARE, velocity);
    let tom = |which: usize| FillHit {
        tune: TOMS[which.min(TOMS.len() - 1)],
        ..FillHit::plain(TOM, velocity)
    };
    // The toms that fall as the line comes: the lowest on the last step.
    let falling = |over: usize| tom((left - 1) * TOMS.len() / over);

    let mut hit = match shape {
        Shape::DownTheToms if left > toms_over => snare,
        Shape::DownTheToms => falling(toms_over),
        Shape::Roll => snare,
        Shape::UpTheToms if left <= 2 => snare,
        Shape::UpTheToms => tom((LONGEST - left) * TOMS.len() / (LONGEST - 2)),
        Shape::BackAndForth if ((left - 1) / 2).is_multiple_of(2) => snare,
        Shape::BackAndForth => falling(LONGEST),
    };
    hit.repeat = match shape {
        Shape::Roll if left == 1 => {
            if doubles < 0.5 {
                4
            } else {
                3
            }
        }
        Shape::Roll if left <= 4 => 2,
        Shape::Roll if doubles < 0.3 => 2,
        Shape::UpTheToms if left == 2 => 2,
        _ if left <= 4 && doubles < 0.25 => 2,
        _ => 1,
    };

    // Both hands come down together on the last step, often.
    let softer = velocity.saturating_sub(8).max(1);
    let last = if left > 1 {
        None
    } else if shape == Shape::Roll {
        Some(FillHit {
            velocity: softer,
            ..tom(0)
        })
    } else if both < 0.5 && hit.track == TOM {
        Some(FillHit::plain(SNARE, softer))
    } else if both < 0.5 {
        Some(FillHit {
            velocity: softer,
            ..tom(0)
        })
    } else {
        None
    };
    [Some(hit), last]
}

#[cfg(test)]
mod tests {
    use super::*;

    fn whole_fill(seed: u32, downbeat: u64) -> Vec<[Option<FillHit>; 2]> {
        (1..=LONGEST)
            .rev()
            .map(|left| step(seed, downbeat, left))
            .collect()
    }

    #[test]
    fn the_same_seed_and_bar_give_the_same_fill() {
        for downbeat in [16, 32, 4_096, u64::from(u32::MAX) + 16] {
            assert_eq!(whole_fill(7, downbeat), whole_fill(7, downbeat));
        }
    }

    #[test]
    fn other_bars_and_other_seeds_give_other_fills() {
        let first = whole_fill(7, 16);
        let different = (2..40)
            .filter(|bar| whole_fill(7, bar * 16) != first)
            .count();
        assert!(different >= 37, "only {different} of 38 bars differ");
        let different = (8..46)
            .filter(|seed| whole_fill(*seed, 16) != first)
            .count();
        assert!(different >= 37, "only {different} of 38 seeds differ");
    }

    #[test]
    fn a_fill_is_snare_and_toms_and_builds_to_the_bar_line() {
        let mut shapes_with_toms = 0;
        let mut shapes_with_snare = 0;
        let mut fuller = 0;
        let mut more = 0.0;
        for bar in 1..200_u64 {
            let fill = whole_fill(99, bar * 16);
            let hits: Vec<FillHit> = fill.iter().flatten().flatten().copied().collect();
            for hit in &hits {
                assert!(hit.track == SNARE || hit.track == TOM, "{hit:?}");
                assert!((1..=127).contains(&hit.velocity));
                assert!((1..=4).contains(&hit.repeat));
                assert!(hit.track == TOM || hit.tune == 0);
                assert!(replaces(hit.track));
            }
            shapes_with_toms += usize::from(hits.iter().any(|hit| hit.track == TOM));
            shapes_with_snare += usize::from(hits.iter().any(|hit| hit.track == SNARE));

            // The last three steps always play, and the last is the loudest
            // of the fill, give or take the human touch.
            for step in &fill[LONGEST - 3..] {
                assert!(step[0].is_some(), "bar {bar}");
            }
            let last = fill[LONGEST - 1][0].unwrap().velocity;
            let loudest = hits.iter().map(|hit| hit.velocity).max().unwrap();
            assert!(last + 12 >= loudest, "bar {bar}: {last} against {loudest}");
            // It gets louder: the second half against the first.
            let mean = |steps: &[[Option<FillHit>; 2]]| {
                let played: Vec<f32> = steps
                    .iter()
                    .filter_map(|step| step[0])
                    .map(|hit| f32::from(hit.velocity))
                    .collect();
                played.iter().sum::<f32>() / played.len() as f32
            };
            assert!(mean(&fill[8..]) > mean(&fill[..8]) + 15.0, "bar {bar}");
            // And fuller, nearly always.
            let count = |steps: &[[Option<FillHit>; 2]]| {
                steps
                    .iter()
                    .flatten()
                    .flatten()
                    .map(|hit| usize::from(hit.repeat))
                    .sum::<usize>()
            };
            fuller += usize::from(count(&fill[8..]) > count(&fill[..8]));
            more += count(&fill[8..]) as f32 - count(&fill[..8]) as f32;
        }
        assert!(fuller > 170, "only {fuller} of 199 fills get fuller");
        assert!(more / 199.0 > 2.5, "{} more hits on average", more / 199.0);
        assert!(shapes_with_toms > 190, "most fills use the toms");
        assert!(shapes_with_snare > 190, "and the snare");
    }

    #[test]
    fn a_step_does_not_depend_on_where_the_fill_began() {
        // A fill of four steps is the last four steps of the fill of eight.
        for left in 1..=4 {
            assert_eq!(step(3, 64, left), whole_fill(3, 64)[LONGEST - left]);
        }
        // Out of range is brought into range, not a panic.
        assert_eq!(step(3, 64, 0), step(3, 64, 1));
        assert_eq!(step(3, 64, 99), step(3, 64, 16));
    }

    #[test]
    fn the_bar_line_is_marked_with_a_cymbal_and_a_kick() {
        assert!(landing(CYMBAL).is_some());
        assert!(landing(KICK).is_some());
        assert!(landing(SNARE).is_none());
        assert!(!replaces(KICK) && !replaces(CYMBAL));
    }
}
