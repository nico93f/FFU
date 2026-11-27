//! Clocks one engine publishes and others follow.
//!
//! An engine that is followed writes, at the end of every block, where its
//! transport is and its tempo map: enough for another engine to work out the
//! exact place in the song at any of its own frames. The records live in a
//! fixed table for the whole life of the process, so a follower holds a
//! number, never a pointer into an engine that may be gone: a record whose
//! owner has changed is simply no longer read. No allocation, no locks.
//!
//! A record is written by one engine and read by others, usually on the same
//! audio thread one after the other. It is guarded by a sequence number all
//! the same (a seqlock), so a reader on another thread never sees half of
//! one.

use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering, fence};

/// How many engines can be followed at once.
pub const CLOCKS: usize = 32;

/// No tempo change is coming.
const NO_CHANGE: u64 = u64::MAX;
/// The `frames` of a record that says nothing yet.
pub(crate) const UNKNOWN: u64 = u64::MAX;
/// How many times a reader tries before giving up on a block.
const TRIES: usize = 4;

static TABLE: [Slot; CLOCKS] = [const { Slot::new() }; CLOCKS];

/// What a followed engine says about its transport, as of the end of its
/// latest block.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Record {
    /// Frames the engine's controls had rendered at the end of that block.
    pub frames: u64,
    pub playing: bool,
    /// The starts the engine had seen (`Controls::starts`).
    pub starts: u32,
    /// How many times it has started from the top, or joined its own
    /// leader. A new run means a follower must join afresh.
    pub run: u32,
    /// Samples since its transport started, at `frames`.
    pub position: u64,
    /// How many of its own samples it made per frame of output in that
    /// block: 1 at its own speed, less while a whole-song effect slows it
    /// down (see `speed.rs`), 0 while its tape is stopped.
    pub rate: f64,
    /// Its tempo map: step `anchor_count` begins at sample `anchor`, and
    /// every step from there is `per_step` samples long.
    pub anchor: f64,
    pub anchor_count: u64,
    pub per_step: f64,
    /// The tempo it would start at, were it started now.
    pub tempo: f32,
    /// The step count at which its song last started again from the top
    /// (of a song of sections: the top of the entry playing).
    pub top: u64,
    /// Of a song of sections, the step count its song's top is on (the
    /// song's place is the count less this, wrapping); otherwise `top`.
    pub song_top: u64,
    /// A tempo it changes to on a bar line it has already read: the step of
    /// the bar line, and the tempo.
    pub change: Option<(u64, f32)>,
    /// A bar line it will start its song again from the top on, as soon as
    /// it knows: when it takes on the handover that asks for it.
    pub restart: Option<u64>,
}

#[cfg(test)]
impl Record {
    pub const STOPPED: Record = Record {
        frames: 0,
        playing: false,
        starts: 0,
        run: 0,
        position: 0,
        rate: 1.0,
        anchor: 0.0,
        anchor_count: 0,
        per_step: 1.0,
        tempo: 120.0,
        top: 0,
        song_top: 0,
        change: None,
        restart: None,
    };
}

struct Slot {
    /// The generation of the slot's current owner, times two, plus one
    /// while it is owned.
    owner: AtomicU64,
    /// Odd while a record is being written.
    sequence: AtomicU32,
    frames: AtomicU64,
    playing: AtomicBool,
    starts: AtomicU32,
    run: AtomicU32,
    position: AtomicU64,
    rate: AtomicU64,
    anchor: AtomicU64,
    anchor_count: AtomicU64,
    per_step: AtomicU64,
    tempo: AtomicU32,
    top: AtomicU64,
    song_top: AtomicU64,
    change_at: AtomicU64,
    change_tempo: AtomicU32,
    restart: AtomicU64,
    /// What the game has asked of the engine's transport and the engine has
    /// not necessarily done yet: written by `Controls::set_playing`, outside
    /// the record, so a follower knows the engine starts on its next block.
    asked_starts: AtomicU32,
    asked_playing: AtomicBool,
}

impl Slot {
    const fn new() -> Self {
        Self {
            owner: AtomicU64::new(0),
            sequence: AtomicU32::new(0),
            frames: AtomicU64::new(0),
            playing: AtomicBool::new(false),
            starts: AtomicU32::new(0),
            run: AtomicU32::new(0),
            position: AtomicU64::new(0),
            rate: AtomicU64::new(0),
            anchor: AtomicU64::new(0),
            anchor_count: AtomicU64::new(0),
            per_step: AtomicU64::new(0),
            tempo: AtomicU32::new(0),
            top: AtomicU64::new(0),
            song_top: AtomicU64::new(0),
            change_at: AtomicU64::new(NO_CHANGE),
            change_tempo: AtomicU32::new(0),
            restart: AtomicU64::new(NO_CHANGE),
            asked_starts: AtomicU32::new(0),
            asked_playing: AtomicBool::new(false),
        }
    }
}

/// One clock of the table, as owned by one engine's controls. Packs into a
/// non-zero `u64`, so that zero can mean "none".
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct ClockRef {
    index: usize,
    generation: u64,
}

const INDEX_BITS: u32 = 6;
const _: () = assert!(CLOCKS < 1 << INDEX_BITS);

impl ClockRef {
    pub fn pack(self) -> u64 {
        self.generation << INDEX_BITS | (self.index as u64 + 1)
    }

    pub fn unpack(packed: u64) -> Option<ClockRef> {
        let index = (packed & ((1 << INDEX_BITS) - 1)) as usize;
        (index > 0).then(|| ClockRef {
            index: index - 1,
            generation: packed >> INDEX_BITS,
        })
    }

    fn slot(self) -> &'static Slot {
        &TABLE[self.index]
    }

    fn owned(self) -> bool {
        self.slot().owner.load(Ordering::Acquire) == self.generation << 1 | 1
    }

    /// Takes a free clock. `None` if all of them are taken.
    pub fn claim() -> Option<ClockRef> {
        for (index, slot) in TABLE.iter().enumerate() {
            let owner = slot.owner.load(Ordering::Acquire);
            if owner & 1 == 1 {
                continue;
            }
            let generation = (owner >> 1) + 1;
            if slot
                .owner
                .compare_exchange(
                    owner,
                    generation << 1 | 1,
                    Ordering::AcqRel,
                    Ordering::Acquire,
                )
                .is_ok()
            {
                return Some(ClockRef { index, generation });
            }
        }
        None
    }

    /// Gives the clock back. Whoever still follows it finds it gone.
    pub fn release(self) {
        let _ = self.slot().owner.compare_exchange(
            self.generation << 1 | 1,
            self.generation << 1,
            Ordering::AcqRel,
            Ordering::Acquire,
        );
    }

    /// The owner's side, once per block.
    pub fn publish(self, record: &Record) {
        let slot = self.slot();
        let sequence = slot.sequence.load(Ordering::Relaxed);
        slot.sequence
            .store(sequence.wrapping_add(1), Ordering::Relaxed);
        fence(Ordering::Release);
        let order = Ordering::Relaxed;
        slot.frames.store(record.frames, order);
        slot.playing.store(record.playing, order);
        slot.starts.store(record.starts, order);
        slot.run.store(record.run, order);
        slot.position.store(record.position, order);
        slot.rate.store(record.rate.to_bits(), order);
        slot.anchor.store(record.anchor.to_bits(), order);
        slot.anchor_count.store(record.anchor_count, order);
        slot.per_step.store(record.per_step.to_bits(), order);
        slot.tempo.store(record.tempo.to_bits(), order);
        slot.top.store(record.top, order);
        slot.song_top.store(record.song_top, order);
        let (at, tempo) = record.change.unwrap_or((NO_CHANGE, 0.0));
        slot.change_at.store(at, order);
        slot.change_tempo.store(tempo.to_bits(), order);
        slot.restart
            .store(record.restart.unwrap_or(NO_CHANGE), order);
        slot.sequence
            .store(sequence.wrapping_add(2), Ordering::Release);
    }

    /// The follower's side. `Gone` if the clock has a new owner or none.
    pub fn read(self) -> Reading {
        let slot = self.slot();
        for _ in 0..TRIES {
            let before = slot.sequence.load(Ordering::Acquire);
            if before & 1 == 1 {
                continue;
            }
            let order = Ordering::Relaxed;
            let change_at = slot.change_at.load(order);
            let restart = slot.restart.load(order);
            let record = Record {
                frames: slot.frames.load(order),
                playing: slot.playing.load(order),
                starts: slot.starts.load(order),
                run: slot.run.load(order),
                position: slot.position.load(order),
                rate: f64::from_bits(slot.rate.load(order)),
                anchor: f64::from_bits(slot.anchor.load(order)),
                anchor_count: slot.anchor_count.load(order),
                per_step: f64::from_bits(slot.per_step.load(order)),
                tempo: f32::from_bits(slot.tempo.load(order)),
                top: slot.top.load(order),
                song_top: slot.song_top.load(order),
                change: (change_at != NO_CHANGE)
                    .then(|| (change_at, f32::from_bits(slot.change_tempo.load(order)))),
                restart: (restart != NO_CHANGE).then_some(restart),
            };
            fence(Ordering::Acquire);
            if slot.sequence.load(Ordering::Relaxed) == before {
                return if self.owned() {
                    Reading::Record(record)
                } else {
                    Reading::Gone
                };
            }
        }
        if self.owned() {
            Reading::Busy
        } else {
            Reading::Gone
        }
    }

    /// Written by the game thread whenever it starts or stops the owner.
    pub fn ask(self, starts: u32, playing: bool) {
        let slot = self.slot();
        slot.asked_starts.store(starts, Ordering::Relaxed);
        slot.asked_playing.store(playing, Ordering::Release);
    }

    pub fn asked(self) -> (u32, bool) {
        let slot = self.slot();
        let playing = slot.asked_playing.load(Ordering::Acquire);
        (slot.asked_starts.load(Ordering::Relaxed), playing)
    }
}

pub(crate) enum Reading {
    Record(Record),
    /// Being written on another thread just now.
    Busy,
    /// Its engine is gone.
    Gone,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_clock_is_claimed_published_read_and_released() {
        let clock = ClockRef::claim().unwrap();
        assert_eq!(ClockRef::unpack(clock.pack()), Some(clock));
        assert_eq!(ClockRef::unpack(0), None);
        let record = Record {
            frames: 512,
            playing: true,
            position: 300,
            anchor: 12.5,
            change: Some((32, 90.0)),
            restart: Some(48),
            ..Record::STOPPED
        };
        clock.publish(&record);
        assert!(matches!(clock.read(), Reading::Record(read) if read == record));
        clock.ask(3, true);
        assert_eq!(clock.asked(), (3, true));
        clock.release();
        assert!(matches!(clock.read(), Reading::Gone));
        // A slot that is taken again is another clock: the old reference
        // does not find it.
        let again = ClockRef::claim().unwrap();
        assert!(matches!(clock.read(), Reading::Gone));
        again.release();
    }
}
