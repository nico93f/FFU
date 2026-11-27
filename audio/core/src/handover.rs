//! The bookkeeping for handing tracks over on a bar line, shared by the game
//! side and the engine.
//!
//! A handover replaces some tracks' notes, pattern lengths and every one of
//! their parameters, and some of the song's own parameters, all at once and
//! exactly on a bar line. Its content is written ahead of time into the spare
//! half of the double-buffered storage in [`crate::Controls`]; landing is the
//! engine switching over to that half. Each handover has a slot here that
//! says how far it has got. See [`crate::Controls::begin_handover`].
//!
//! A slot's progress and the use it is put to are one atomic word: the
//! stage in the low bits and a generation above them, which grows every time
//! the slot is taken. Every change of stage is a compare-and-swap on the
//! whole word, so a handover that was cancelled, or whose slot has since
//! been reused, can never be moved on by someone holding an old id.

use std::sync::atomic::{AtomicBool, AtomicI64, AtomicU8, AtomicU32, AtomicU64, Ordering};

/// How many handovers can be on their way at once.
pub const HANDOVERS: usize = 8;

const SLOT_BITS: u32 = 3;
const STAGE_BITS: u32 = 3;
const STAGE_MASK: u64 = (1 << STAGE_BITS) - 1;
const _: () = assert!(HANDOVERS <= 1 << SLOT_BITS);

/// A bar line the transport has not reached: the handover lands on the
/// first one whose step the engine has not read yet.
pub(crate) const NEXT_BAR: i64 = -1;
/// Where a handover that landed while the transport was stopped landed.
pub(crate) const NOT_ON_A_BAR: u64 = u64::MAX;

/// How far a handover has got.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Stage {
    /// The slot is free.
    Empty = 0,
    /// The game is writing it.
    Filling = 1,
    /// Written, and waiting for the engine to take it on.
    Queued = 2,
    /// The engine knows the bar line it lands on.
    Adopted = 3,
    /// The engine has read the bar line's step from it: its notes and
    /// lengths are playing. Its sound comes in on the bar line itself.
    Read = 4,
    /// It has taken over. The game finishes it by pointing its own edits at
    /// what is now playing.
    Landed = 5,
    /// Called off while it was being read (only `Controls::reset` does
    /// that). The engine goes back to the notes that played before.
    Cancelled = 6,
}

impl Stage {
    fn of(word: u64) -> Stage {
        match word & STAGE_MASK {
            1 => Stage::Filling,
            2 => Stage::Queued,
            3 => Stage::Adopted,
            4 => Stage::Read,
            5 => Stage::Landed,
            6 => Stage::Cancelled,
            _ => Stage::Empty,
        }
    }
}

pub(crate) fn word(generation: u64, stage: Stage) -> u64 {
    generation << STAGE_BITS | stage as u64
}

pub(crate) fn generation(word: u64) -> u64 {
    word >> STAGE_BITS
}

pub(crate) fn stage(word: u64) -> Stage {
    Stage::of(word)
}

/// Which handover: its slot and the generation the slot had when it was
/// taken. It stays meaningful after the handover is gone: it is then simply
/// no longer found.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct HandoverId(u64);

impl HandoverId {
    pub(crate) fn new(generation: u64, slot: usize) -> Self {
        Self(generation << SLOT_BITS | slot as u64)
    }

    pub(crate) fn slot(self) -> usize {
        (self.0 & ((1 << SLOT_BITS) - 1)) as usize
    }

    pub(crate) fn generation(self) -> u64 {
        self.0 >> SLOT_BITS
    }

    /// As a plain number, for a host that keeps ids as integers. Never
    /// negative as an `i64`.
    pub fn to_bits(self) -> u64 {
        self.0
    }

    pub fn from_bits(bits: u64) -> Self {
        Self(bits)
    }
}

/// How far a handover has got, as the game sees it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum HandoverState {
    /// Being written: it has not been queued yet.
    Filling,
    /// Queued, and waiting for its bar line.
    Waiting,
    /// Its notes are in: the engine has read the bar line's step, which it
    /// does one step before the bar line. Its sound and tempo come in on the
    /// bar line itself.
    Landing,
    /// It has taken over: on the bar line that begins step `count`, counted
    /// from the transport's start (`None` if it landed while the transport
    /// was stopped, or starting), at `frame` of the engine's output, counted
    /// like `Snapshot::frames_rendered`, in `section` (the section of a song
    /// of sections its notes went into: the one playing on its bar line, or
    /// the one asked for if it landed at once; 0 for a song of one loop).
    Landed {
        count: Option<u64>,
        frame: u64,
        section: usize,
    },
    /// No such handover: it was finished or cancelled, or never existed.
    Gone,
}

/// One handover's slot.
pub(crate) struct Slot {
    pub word: AtomicU64,
    /// The tracks it hands over, one bit each.
    pub tracks: AtomicU32,
    /// The song's parameters it sets, one bit each, by `GlobalParam::index`.
    pub globals: AtomicU64,
    /// The bar it is to land on, counted from the transport's start, or
    /// [`NEXT_BAR`].
    pub bar: AtomicI64,
    /// Whether the song starts again from its top on that bar line.
    pub restart: AtomicBool,
    /// Where it landed: the step of the bar line, or [`NOT_ON_A_BAR`].
    pub landed_count: AtomicU64,
    pub landed_frame: AtomicU64,
    /// The section it lands in: asked for (as it lands at once), then
    /// where it did.
    pub section: AtomicU8,
}

impl Slot {
    pub fn new() -> Self {
        Self {
            word: AtomicU64::new(0),
            tracks: AtomicU32::new(0),
            globals: AtomicU64::new(0),
            bar: AtomicI64::new(NEXT_BAR),
            restart: AtomicBool::new(false),
            landed_count: AtomicU64::new(NOT_ON_A_BAR),
            landed_frame: AtomicU64::new(0),
            section: AtomicU8::new(0),
        }
    }

    pub fn load(&self) -> u64 {
        self.word.load(Ordering::Acquire)
    }

    /// Moves the slot from one stage to another, if it is still where the
    /// caller thinks it is.
    pub fn advance(&self, generation: u64, from: Stage, to: Stage) -> bool {
        self.word
            .compare_exchange(
                word(generation, from),
                word(generation, to),
                Ordering::AcqRel,
                Ordering::Acquire,
            )
            .is_ok()
    }

    /// The same from an exact word to another, for a change of generation.
    pub fn advance_from(&self, current: u64, next: u64) -> bool {
        self.word
            .compare_exchange(current, next, Ordering::AcqRel, Ordering::Acquire)
            .is_ok()
    }

    pub fn is(&self, generation: u64, stage: Stage) -> bool {
        self.load() == word(generation, stage)
    }
}

/// The positions of the bits that are set in `mask`, below `count`.
pub(crate) fn bits(mask: u64, count: usize) -> impl Iterator<Item = usize> {
    (0..count).filter(move |bit| mask & 1 << bit != 0)
}
