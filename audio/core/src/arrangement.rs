//! A song of sections: what the game writes and what the engine plays from.
//!
//! A song can be more than one loop. It has up to [`SECTIONS`] sections, each
//! with patterns of its own for every track (stored beside each other in
//! [`crate::Controls`]), a length in bars over which its loop repeats, bars
//! on which a track is muted, and changes over time: a parameter set at a
//! place in the section, or swept from one value to another over a stretch
//! of it. An arrangement lists the sections in the order they play, a
//! section as often as it likes, up to [`ENTRIES`] of them.
//!
//! Since iteration 14's package C a track can be muted on a beat as well as
//! a bar, and the whole song can be silent on a beat (the beat of silence
//! before a drop): every track muted there, and the master's output with
//! its echo and room (`Overlay::silent`). A section with none of these is
//! worked out bar by bar, as before; one with any, beat by beat.
//!
//! Nothing here is heard until the arrangement has at least one entry: with
//! none, the engine plays section 0 as a loop, exactly as a song of one loop
//! always played. With one, the engine works out from its own step count
//! which entry it is in and where, on every step it reads, so that every
//! boundary is on the exact sample; and it works out the changes over time
//! on a clock that counts samples (at boundaries, and every [`TICK`] samples
//! while something sweeps), so that they do not depend on how the output is
//! chopped into blocks.
//!
//! The game writes; the engine reads. The arrangement and each section's
//! list of changes are written as a whole under a sequence number (odd while
//! being written), and the engine takes a copy of its own when the number
//! is even and has moved on: it never plays half of an edit. Everything
//! else (bars, mutes, the notes) is a single value read when it is needed.

use std::sync::atomic::{AtomicBool, AtomicU8, AtomicU32, AtomicU64, Ordering, fence};

use crate::controls::{STEPS_PER_BAR, STEPS_PER_BEAT};
use crate::params::{Curve, GlobalParam, ParamSpec, TRACK_TABLE, TRACKS, mix};

/// How many sections a song can have.
pub const SECTIONS: usize = 16;
/// How many entries an arrangement can have.
pub const ENTRIES: usize = 128;
/// The longest a section can be, in bars.
pub const SECTION_BARS: usize = 64;
/// How many changes over time one section can have.
pub const CHANGES: usize = 64;
/// A section's beats a track is muted on are kept a bit a beat, in this many
/// words of 64: four beats a bar, [`SECTION_BARS`] bars.
pub const BEAT_WORDS: usize = SECTION_BARS * BEATS_PER_BAR / 64;
/// Where the beats the whole song is silent on are kept, after the tracks':
/// [`Shared::set_beat_mutes`] with this for a track.
pub const SILENCE: usize = TRACKS;
const BEATS_PER_BAR: usize = STEPS_PER_BAR / STEPS_PER_BEAT;
/// While something sweeps, its value is worked out again this often, in
/// samples of the song's own clock: about a millisecond and a half, under
/// the ten milliseconds every parameter glides over anyway.
pub(crate) const TICK: f64 = 64.0;
/// The most targets a section's changes and mutes can touch at once.
pub(crate) const OVERLAY: usize = CHANGES + TRACKS;
/// The song's parameters that cannot change over time: they move the clock
/// itself (the tempo, the slowdown and the tape stop) or are not a sound
/// (the length).
pub const FIXED_GLOBALS: [GlobalParam; 4] = [
    GlobalParam::Tempo,
    GlobalParam::Length,
    GlobalParam::Slow,
    GlobalParam::Stop,
];

const ORDER: Ordering = Ordering::Relaxed;
const NO_JUMP: u64 = 0;

/// What a change over time changes: a parameter of the whole song, or one of
/// a track's (an index into the table for its kind).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Target {
    Global(GlobalParam),
    Track { track: usize, param: usize },
}

impl Target {
    /// A target a change may have: not one of [`FIXED_GLOBALS`], and not a
    /// track's `mute` (a section's mutes are bars, see
    /// [`crate::Controls::set_bar_mutes`]).
    pub fn new_global(param: GlobalParam) -> Option<Target> {
        (!FIXED_GLOBALS.contains(&param)).then_some(Target::Global(param))
    }

    pub fn new_track(track: usize, param: usize) -> Option<Target> {
        let known = TRACK_TABLE
            .get(track)
            .is_some_and(|info| param < info.kind.specs().len());
        (known && param != mix::MUTE).then_some(Target::Track { track, param })
    }

    /// By name: `cutoff`, or `keys.cutoff` for a track's.
    pub fn named(name: &str) -> Option<Target> {
        match name.split_once('.') {
            Some((track_id, param)) => {
                let track = crate::params::track_index(track_id)?;
                Target::new_track(track, TRACK_TABLE[track].kind.param_index(param)?)
            }
            None => Target::new_global(GlobalParam::from_name(name)?),
        }
    }

    pub fn spec(self) -> &'static ParamSpec {
        match self {
            Target::Global(param) => param.spec(),
            Target::Track { track, param } => &TRACK_TABLE[track].kind.specs()[param],
        }
    }

    /// Packed into a word that is never zero.
    fn pack(self) -> u32 {
        match self {
            Target::Global(param) => 1 << 31 | param.index() as u32,
            Target::Track { track, param } => {
                1 << 31 | 1 << 30 | (track as u32) << 8 | param as u32
            }
        }
    }

    fn unpack(word: u32) -> Option<Target> {
        if word & 1 << 31 == 0 {
            return None;
        }
        let param = (word & 0xFF) as usize;
        if word & 1 << 30 != 0 {
            Target::new_track((word >> 8 & 0xFF) as usize, param)
        } else {
            Target::new_global(*GlobalParam::ALL.get(param)?)
        }
    }
}

/// A parameter set at a place in a section, or swept there over a stretch.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Change {
    pub target: Target,
    /// Where it starts, in steps from the top of the section.
    pub at: f32,
    /// How long it sweeps for, in steps. 0 sets `to` at once.
    pub span: f32,
    /// What a sweep starts from (a set ignores it), and what it ends on.
    /// Inside the parameter's range: clamped to it when it is stored.
    pub from: f32,
    pub to: f32,
}

impl Change {
    /// Sets `target` to `value` at `at` steps into the section.
    pub fn set(target: Target, at: f32, value: f32) -> Change {
        Change {
            target,
            at,
            span: 0.0,
            from: value,
            to: value,
        }
    }

    /// Sweeps `target` from `from` to `to`, from `at` steps into the section
    /// for `span` steps.
    pub fn sweep(target: Target, at: f32, span: f32, from: f32, to: f32) -> Change {
        Change {
            target,
            at,
            span,
            from,
            to,
        }
    }

    /// The value at `place` steps into the section, once it has started: in
    /// between, along the knob's travel (evenly in ratio for a frequency),
    /// and after it, where it ended.
    pub fn value_at(&self, place: f64) -> f32 {
        let spec = self.target.spec();
        if self.span <= 0.0 || place >= f64::from(self.at) + f64::from(self.span) {
            return spec.clamp(self.to);
        }
        let along = ((place - f64::from(self.at)) / f64::from(self.span)).clamp(0.0, 1.0);
        let (from, to) = (f64::from(self.from), f64::from(self.to));
        let value = match spec.curve {
            Curve::Exponential if from > 0.0 && to > 0.0 => from * (to / from).powf(along),
            _ => from + (to - from) * along,
        };
        spec.clamp(value as f32)
    }

    fn end(&self) -> f64 {
        f64::from(self.at) + f64::from(self.span.max(0.0))
    }
}

/// One change's slot in the shared storage.
struct ChangeSlot {
    target: AtomicU32,
    at: AtomicU32,
    span: AtomicU32,
    from: AtomicU32,
    to: AtomicU32,
}

impl ChangeSlot {
    fn new() -> Self {
        Self {
            target: AtomicU32::new(0),
            at: AtomicU32::new(0),
            span: AtomicU32::new(0),
            from: AtomicU32::new(0),
            to: AtomicU32::new(0),
        }
    }
}

/// A list written as a whole under a sequence number.
struct Guarded {
    sequence: AtomicU32,
}

impl Guarded {
    fn new() -> Self {
        Self {
            sequence: AtomicU32::new(0),
        }
    }

    fn begin(&self) {
        self.sequence.fetch_add(1, Ordering::AcqRel);
        fence(Ordering::Release);
    }

    fn end(&self) {
        self.sequence.fetch_add(1, Ordering::Release);
    }

    /// The sequence number, if nothing is being written.
    fn steady(&self) -> Option<u32> {
        let sequence = self.sequence.load(Ordering::Acquire);
        sequence.is_multiple_of(2).then_some(sequence)
    }

    fn still(&self, sequence: u32) -> bool {
        fence(Ordering::Acquire);
        self.sequence.load(Ordering::Relaxed) == sequence
    }
}

/// The song's sections as the game writes them, apart from their notes and
/// pattern lengths (which [`crate::Controls`] keeps with the patterns).
pub(crate) struct Shared {
    entries: [AtomicU8; ENTRIES],
    entry_count: AtomicU8,
    entries_guard: Guarded,
    /// Each section's length in bars, or 0 for as long as its loop.
    bars: [AtomicU8; SECTIONS],
    /// For each section and track, a bit for each bar the track is muted on.
    mutes: [[AtomicU64; TRACKS]; SECTIONS],
    /// For each section and track, a bit for each beat it is muted on; and
    /// after the tracks' ([`SILENCE`]), the beats the whole song is silent
    /// on. Whether a section has any of them at all: only then are its
    /// mutes worked out beat by beat.
    beats: [[[AtomicU64; BEAT_WORDS]; TRACKS + 1]; SECTIONS],
    beaten: [AtomicBool; SECTIONS],
    changes: [[ChangeSlot; CHANGES]; SECTIONS],
    change_count: [AtomicU8; SECTIONS],
    changes_guard: [Guarded; SECTIONS],
    /// Whether the song ends after its last entry (or goes round from its
    /// top), and whether the entry playing goes round by itself.
    ends: AtomicBool,
    holds: AtomicBool,
    /// A jump asked for and not taken yet: `1 + entry`, and a bit for "at
    /// once", or [`NO_JUMP`].
    jump: AtomicU64,
    /// How many times it has been reset: the engine drops a jump it took
    /// before, which was for the song before.
    resets: AtomicU32,
}

impl Shared {
    pub fn new() -> Self {
        Self {
            entries: std::array::from_fn(|_| AtomicU8::new(0)),
            entry_count: AtomicU8::new(0),
            entries_guard: Guarded::new(),
            bars: std::array::from_fn(|_| AtomicU8::new(0)),
            mutes: std::array::from_fn(|_| std::array::from_fn(|_| AtomicU64::new(0))),
            beats: std::array::from_fn(|_| {
                std::array::from_fn(|_| std::array::from_fn(|_| AtomicU64::new(0)))
            }),
            beaten: std::array::from_fn(|_| AtomicBool::new(false)),
            changes: std::array::from_fn(|_| std::array::from_fn(|_| ChangeSlot::new())),
            change_count: std::array::from_fn(|_| AtomicU8::new(0)),
            changes_guard: std::array::from_fn(|_| Guarded::new()),
            ends: AtomicBool::new(false),
            holds: AtomicBool::new(false),
            jump: AtomicU64::new(NO_JUMP),
            resets: AtomicU32::new(0),
        }
    }

    /// Back to no arrangement at all: a loop of section 0.
    pub fn reset(&self) {
        self.set_entries(&[]);
        for section in 0..SECTIONS {
            self.bars[section].store(0, ORDER);
            for track in 0..TRACKS {
                self.mutes[section][track].store(0, ORDER);
            }
            for track in 0..=SILENCE {
                self.set_beat_mutes(section, track, [0; BEAT_WORDS]);
            }
            self.set_changes(section, &[]);
        }
        self.holds.store(false, ORDER);
        self.jump.store(NO_JUMP, ORDER);
        self.resets.fetch_add(1, ORDER);
    }

    /// How many times [`Self::reset`] has been called.
    pub fn resets(&self) -> u32 {
        self.resets.load(ORDER)
    }

    /// The sections in the order they play. Entries past [`ENTRIES`] and
    /// sections past [`SECTIONS`] are left out.
    pub fn set_entries(&self, entries: &[usize]) {
        self.entries_guard.begin();
        let mut count = 0;
        for &section in entries.iter().filter(|&&section| section < SECTIONS) {
            if count == ENTRIES {
                break;
            }
            self.entries[count].store(section as u8, ORDER);
            count += 1;
        }
        self.entry_count.store(count as u8, ORDER);
        self.entries_guard.end();
    }

    pub fn entries(&self) -> Vec<usize> {
        let count = usize::from(self.entry_count.load(ORDER)).min(ENTRIES);
        (0..count)
            .map(|entry| usize::from(self.entries[entry].load(ORDER)))
            .collect()
    }

    pub fn set_bars(&self, section: usize, bars: usize) {
        if let Some(slot) = self.bars.get(section) {
            slot.store(bars.min(SECTION_BARS) as u8, ORDER);
        }
    }

    pub fn bars(&self, section: usize) -> usize {
        self.bars
            .get(section)
            .map_or(0, |bars| usize::from(bars.load(ORDER)))
    }

    pub fn set_mutes(&self, section: usize, track: usize, bars: u64) {
        if section < SECTIONS && track < TRACKS {
            self.mutes[section][track].store(bars, ORDER);
        }
    }

    pub fn mutes(&self, section: usize, track: usize) -> u64 {
        if section < SECTIONS && track < TRACKS {
            self.mutes[section][track].load(ORDER)
        } else {
            0
        }
    }

    /// Whether `track` is muted on bar `bar` of `section`.
    pub fn muted(&self, section: usize, track: usize, bar: u64) -> bool {
        bar < 64 && self.mutes(section, track) >> bar & 1 != 0
    }

    /// The beats of a section a track is muted on, a bit each from its
    /// first, in [`BEAT_WORDS`] words; with [`SILENCE`] for a track, the
    /// beats the whole song is silent on.
    pub fn set_beat_mutes(&self, section: usize, track: usize, beats: [u64; BEAT_WORDS]) {
        if section >= SECTIONS || track > SILENCE {
            return;
        }
        for (slot, word) in self.beats[section][track].iter().zip(beats) {
            slot.store(word, ORDER);
        }
        let any = self.beats[section]
            .iter()
            .flatten()
            .any(|word| word.load(ORDER) != 0);
        self.beaten[section].store(any, ORDER);
    }

    pub fn beat_mutes(&self, section: usize, track: usize) -> [u64; BEAT_WORDS] {
        if section >= SECTIONS || track > SILENCE {
            return [0; BEAT_WORDS];
        }
        std::array::from_fn(|word| self.beats[section][track][word].load(ORDER))
    }

    /// Whether a section has a beat muted anywhere, or silent.
    pub fn beaten(&self, section: usize) -> bool {
        section < SECTIONS && self.beaten[section].load(ORDER)
    }

    /// Whether `track` (or with [`SILENCE`], the whole song) is muted on beat
    /// `beat` of `section`, from 0 at its top.
    pub fn beat_muted(&self, section: usize, track: usize, beat: u64) -> bool {
        let word = (beat / 64) as usize;
        section < SECTIONS
            && track <= SILENCE
            && word < BEAT_WORDS
            && self.beats[section][track][word].load(ORDER) >> (beat % 64) & 1 != 0
    }

    /// Whether nothing of `track` that starts on step `into` of `section`
    /// plays: its bar is muted there, or its beat, or the whole song is
    /// silent on that beat.
    pub fn quiet_at(&self, section: usize, track: usize, into: u64) -> bool {
        if self.muted(section, track, into / STEPS_PER_BAR as u64) {
            return true;
        }
        if !self.beaten(section) {
            return false;
        }
        let beat = into / STEPS_PER_BEAT as u64;
        self.beat_muted(section, SILENCE, beat) || self.beat_muted(section, track, beat)
    }

    /// Replaces a section's changes. False, and nothing changed, if there
    /// are more than [`CHANGES`] or the section does not exist.
    pub fn set_changes(&self, section: usize, changes: &[Change]) -> bool {
        if section >= SECTIONS || changes.len() > CHANGES {
            return false;
        }
        let guard = &self.changes_guard[section];
        guard.begin();
        for (slot, change) in self.changes[section].iter().zip(changes) {
            let spec = change.target.spec();
            slot.target.store(change.target.pack(), ORDER);
            slot.at.store(finite(change.at).max(0.0).to_bits(), ORDER);
            slot.span
                .store(finite(change.span).max(0.0).to_bits(), ORDER);
            slot.from
                .store(spec.clamp(finite(change.from)).to_bits(), ORDER);
            slot.to
                .store(spec.clamp(finite(change.to)).to_bits(), ORDER);
        }
        self.change_count[section].store(changes.len() as u8, ORDER);
        guard.end();
        true
    }

    /// A section's changes as stored.
    pub fn changes(&self, section: usize) -> Vec<Change> {
        let mut out = Changes::new();
        if section < SECTIONS {
            self.copy_changes(section, &mut out);
        }
        out.items[..out.len].to_vec()
    }

    /// Copies a section's changes into `into`, sorted by where they start,
    /// unless they are being written. Returns whether it did.
    fn copy_changes(&self, section: usize, into: &mut Changes) -> bool {
        let guard = &self.changes_guard[section];
        let Some(sequence) = guard.steady() else {
            return false;
        };
        let count = usize::from(self.change_count[section].load(ORDER)).min(CHANGES);
        let mut len = 0;
        for slot in &self.changes[section][..count] {
            let Some(target) = Target::unpack(slot.target.load(ORDER)) else {
                continue;
            };
            into.items[len] = Change {
                target,
                at: f32::from_bits(slot.at.load(ORDER)),
                span: f32::from_bits(slot.span.load(ORDER)),
                from: f32::from_bits(slot.from.load(ORDER)),
                to: f32::from_bits(slot.to.load(ORDER)),
            };
            len += 1;
        }
        if !guard.still(sequence) {
            return false;
        }
        into.len = len;
        into.sequence = sequence;
        into.section = section;
        // Stable, by where each starts: a later one in the list wins over
        // an earlier one that starts on the same place. (Insertion sort: no
        // allocation, and the lists are short.)
        for index in 1..len {
            let mut place = index;
            while place > 0 && into.items[place - 1].at > into.items[place].at {
                into.items.swap(place - 1, place);
                place -= 1;
            }
        }
        true
    }

    fn changes_sequence(&self, section: usize) -> u32 {
        self.changes_guard[section].sequence.load(Ordering::Acquire)
    }

    pub fn set_ends(&self, ends: bool) {
        self.ends.store(ends, ORDER);
    }

    pub fn ends(&self) -> bool {
        self.ends.load(ORDER)
    }

    pub fn set_holds(&self, holds: bool) {
        self.holds.store(holds, ORDER);
    }

    pub fn holds(&self) -> bool {
        self.holds.load(ORDER)
    }

    pub fn ask_jump(&self, entry: usize, at_once: bool) {
        let packed = (entry as u64 + 1) << 1 | u64::from(at_once);
        self.jump.store(packed, ORDER);
    }

    /// The jump asked for, taken: (entry, at once).
    pub fn take_jump(&self) -> Option<(usize, bool)> {
        let packed = self.jump.swap(NO_JUMP, ORDER);
        (packed != NO_JUMP).then(|| ((packed >> 1) as usize - 1, packed & 1 != 0))
    }
}

fn finite(value: f32) -> f32 {
    if value.is_finite() { value } else { 0.0 }
}

/// A section's changes, as the engine keeps them.
#[derive(Clone, Copy)]
pub(crate) struct Changes {
    items: [Change; CHANGES],
    len: usize,
    sequence: u32,
    section: usize,
}

impl Changes {
    const NONE: Change = Change {
        target: Target::Global(GlobalParam::Volume),
        at: 0.0,
        span: 0.0,
        from: 0.0,
        to: 0.0,
    };

    pub fn new() -> Self {
        Self {
            items: [Self::NONE; CHANGES],
            len: 0,
            // Never a sequence a section has: copied on first use.
            sequence: u32::MAX,
            section: usize::MAX,
        }
    }
}

/// Where a step count falls in the song.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Place {
    /// The entry of the arrangement, and its section.
    pub entry: usize,
    pub section: usize,
    /// Steps since the song's top, and since the entry's.
    pub song: u64,
    pub into: u64,
    /// How long the section is, in steps, and its loop (its longest
    /// pattern): its patterns repeat over it.
    pub steps: u64,
    pub looped: u64,
}

impl Place {
    /// The step of the section's loop: what the patterns are read at.
    pub fn step(&self) -> usize {
        (self.into % self.looped.max(1)) as usize
    }
}

/// The arrangement as the engine plays it: a copy of the entries, and where
/// each starts.
pub(crate) struct Plan {
    entries: [u8; ENTRIES],
    count: usize,
    sequence: u32,
    /// Where each entry starts, in steps from the song's top; the last is
    /// the song's length.
    starts: [u64; ENTRIES + 1],
    /// Each section's length and loop, in steps.
    steps: [u64; SECTIONS],
    looped: [u64; SECTIONS],
}

impl Plan {
    pub fn new() -> Self {
        Self {
            entries: [0; ENTRIES],
            count: 0,
            sequence: u32::MAX,
            starts: [0; ENTRIES + 1],
            steps: [16; SECTIONS],
            looped: [16; SECTIONS],
        }
    }

    /// Takes the arrangement again if it has changed, and works out where
    /// every entry starts. `loop_of(section)` is a section's loop in steps
    /// (its longest pattern). Once a block.
    pub fn update(&mut self, shared: &Shared, loop_of: impl Fn(usize) -> u64) {
        if let Some(sequence) = shared.entries_guard.steady()
            && sequence != self.sequence
        {
            let count = usize::from(shared.entry_count.load(ORDER)).min(ENTRIES);
            let mut entries = [0_u8; ENTRIES];
            for (entry, slot) in entries.iter_mut().zip(&shared.entries).take(count) {
                *entry = slot.load(ORDER).min(SECTIONS as u8 - 1);
            }
            if shared.entries_guard.still(sequence) {
                self.entries = entries;
                self.count = count;
                self.sequence = sequence;
            }
        }
        for section in 0..SECTIONS {
            let looped = loop_of(section).max(1);
            let bars = shared.bars(section) as u64;
            self.looped[section] = looped;
            self.steps[section] = if bars > 0 {
                bars * crate::controls::STEPS_PER_BAR as u64
            } else {
                looped
            };
        }
        for entry in 0..self.count {
            let section = usize::from(self.entries[entry]);
            self.starts[entry + 1] = self.starts[entry] + self.steps[section];
        }
    }

    /// Whether there is an arrangement: without one, the song is a loop.
    pub fn arranged(&self) -> bool {
        self.count > 0
    }

    pub fn count(&self) -> usize {
        self.count
    }

    /// How long the song is, in steps.
    pub fn total(&self) -> u64 {
        self.starts[self.count]
    }

    pub fn start(&self, entry: usize) -> u64 {
        self.starts[entry.min(self.count)]
    }

    /// Where `song` steps from the top fall: `None` at or past the end.
    pub fn locate(&self, song: u64) -> Option<Place> {
        if song >= self.total() {
            return None;
        }
        let mut entry = 0;
        while entry + 1 < self.count && self.starts[entry + 1] <= song {
            entry += 1;
        }
        let section = usize::from(self.entries[entry]);
        Some(Place {
            entry,
            section,
            song,
            into: song - self.starts[entry],
            steps: self.steps[section],
            looped: self.looped[section],
        })
    }
}

/// What the current section's changes and mutes hold its targets at: one
/// value for each target they touch, the rest left to the controls.
#[derive(Clone, Copy)]
pub(crate) struct Overlay {
    pub items: [(Target, f32); OVERLAY],
    pub len: usize,
    /// The whole song is silent here (a beat of silence): every track is
    /// muted in `items`, and the master's output, echo and room with it, is
    /// held at nothing.
    pub silent: bool,
    /// Its section has mutes on beats: its tracks come back from them with
    /// the edge of their downbeat even over a faint tail.
    pub by_beat: bool,
}

impl Overlay {
    pub const EMPTY: Overlay = Overlay {
        items: [(Target::Global(GlobalParam::Volume), 0.0); OVERLAY],
        len: 0,
        silent: false,
        by_beat: false,
    };

    pub fn get(&self, target: Target) -> Option<f32> {
        self.items[..self.len]
            .iter()
            .find(|(held, _)| *held == target)
            .map(|(_, value)| *value)
    }

    fn put(&mut self, target: Target, value: f32) {
        if let Some(item) = self.items[..self.len]
            .iter_mut()
            .find(|(held, _)| *held == target)
        {
            item.1 = value;
        } else if self.len < OVERLAY {
            self.items[self.len] = (target, value);
            self.len += 1;
        }
    }

    /// The song's parameters it holds: (index, value).
    pub fn globals(&self) -> impl Iterator<Item = (usize, f32)> + '_ {
        self.items[..self.len]
            .iter()
            .filter_map(|(target, value)| match target {
                Target::Global(param) => Some((param.index(), *value)),
                Target::Track { .. } => None,
            })
    }

    /// One track's parameters it holds: (index, value).
    pub fn of_track(&self, track: usize) -> impl Iterator<Item = (usize, f32)> + '_ {
        self.items[..self.len]
            .iter()
            .filter_map(move |(target, value)| match target {
                Target::Track { track: held, param } if *held == track => Some((*param, *value)),
                _ => None,
            })
    }
}

/// The changes over time of the section playing, and what they hold the
/// song at.
pub(crate) struct Automation {
    changes: Changes,
}

/// What the automation works out at a place: what to hold, and how far on
/// (in steps of the section) it next has to look.
pub(crate) struct Worked {
    pub overlay: Overlay,
    pub next: f64,
}

impl Automation {
    pub fn new() -> Self {
        Self {
            changes: Changes::new(),
        }
    }

    /// Whether the section it last worked out has had its changes written
    /// again since (a lane drawn, a hand letting go of a knob while the
    /// section plays: iteration 16, package E), or is being written now.
    pub fn rewritten(&self, shared: &Shared) -> bool {
        self.changes.section < SECTIONS
            && shared.changes_sequence(self.changes.section) != self.changes.sequence
    }

    /// What the song is held at `into` steps into an entry of `section`,
    /// `steps` long: the section's mutes on that bar (and beat, and whether
    /// the whole song is silent there), and the value of every change that
    /// has started by then. And how far on something next changes: the next
    /// bar line (or beat line, in a section with mutes on beats), the start
    /// or end of a change, the end of the section, or a tick on while
    /// something sweeps.
    pub fn work_out(
        &mut self,
        shared: &Shared,
        section: usize,
        into: f64,
        steps: u64,
        sweep_tick: f64,
    ) -> Worked {
        if self.changes.section != section
            || shared.changes_sequence(section) != self.changes.sequence
        {
            // Unless it is being written: then the old copy is kept, and
            // looked at again on the next tick.
            if !shared.copy_changes(section, &mut self.changes) && self.changes.section != section {
                self.changes.len = 0;
                self.changes.section = section;
                self.changes.sequence = u32::MAX;
            }
        }
        let mut overlay = Overlay::EMPTY;
        let bar = (into.max(0.0) / STEPS_PER_BAR as f64).floor();
        // Beat by beat only where there are beats to look at: a section
        // without is worked out at the same instants as it always was.
        let beaten = shared.beaten(section);
        let beat = (into.max(0.0) / STEPS_PER_BEAT as f64).floor();
        overlay.silent = beaten && shared.beat_muted(section, SILENCE, beat as u64);
        overlay.by_beat = beaten;
        for track in 0..TRACKS {
            let muted = shared.muted(section, track, bar as u64)
                || (beaten && (overlay.silent || shared.beat_muted(section, track, beat as u64)));
            if muted {
                overlay.put(
                    Target::Track {
                        track,
                        param: mix::MUTE,
                    },
                    1.0,
                );
            }
        }
        let line = if beaten {
            (beat + 1.0) * STEPS_PER_BEAT as f64
        } else {
            (bar + 1.0) * STEPS_PER_BAR as f64
        };
        let mut next = line.min(steps as f64);
        for change in &self.changes.items[..self.changes.len] {
            let at = f64::from(change.at);
            if at > into {
                next = next.min(at);
                continue;
            }
            overlay.put(change.target, change.value_at(into));
            if into < change.end() {
                next = next.min(change.end()).min(into + sweep_tick);
            }
        }
        Worked { overlay, next }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::params::SynthParam;

    #[test]
    fn targets_survive_packing() {
        let keys = crate::params::track_index("keys").unwrap();
        for target in [
            Target::Global(GlobalParam::Cutoff),
            Target::Global(GlobalParam::Throw),
            Target::Track {
                track: keys,
                param: SynthParam::Cutoff.index(),
            },
            Target::Track {
                track: 0,
                param: mix::LEVEL,
            },
        ] {
            assert_eq!(Target::unpack(target.pack()), Some(target));
        }
        assert_eq!(Target::unpack(0), None);
        assert_eq!(
            Target::named("tempo"),
            None,
            "the tempo cannot change over time"
        );
        assert_eq!(Target::named("kick.mute"), None, "mutes are bars");
        assert_eq!(Target::named("keys.nothing"), None);
        assert_eq!(
            Target::named("keys.cutoff"),
            Some(Target::Track {
                track: keys,
                param: SynthParam::Cutoff.index()
            })
        );
    }

    #[test]
    fn a_sweep_moves_along_the_knob() {
        let cutoff = Target::Global(GlobalParam::Cutoff);
        let sweep = Change::sweep(cutoff, 16.0, 32.0, 100.0, 6_400.0);
        assert_eq!(sweep.value_at(16.0), 100.0);
        // Half way along an exponential knob is half way in octaves.
        assert!((sweep.value_at(32.0) - 800.0).abs() < 0.1);
        assert_eq!(sweep.value_at(48.0), 6_400.0);
        assert_eq!(sweep.value_at(100.0), 6_400.0);
        let level = Change::sweep(Target::Global(GlobalParam::Volume), 0.0, 4.0, 0.0, 1.0);
        assert!((level.value_at(1.0) - 0.25).abs() < 1e-6);
        let set = Change::set(Target::Global(GlobalParam::Throw), 60.0, 1.0);
        assert_eq!(set.value_at(60.0), 1.0);
    }

    #[test]
    fn the_plan_finds_every_entry() {
        let shared = Shared::new();
        shared.set_bars(0, 2);
        shared.set_bars(1, 1);
        shared.set_entries(&[0, 1, 0, 2]);
        let mut plan = Plan::new();
        plan.update(&shared, |section| if section == 2 { 12 } else { 64 });
        assert!(plan.arranged());
        // Section 2 has no bars of its own: as long as its loop.
        assert_eq!(plan.total(), 32 + 16 + 32 + 12);
        let place = plan.locate(40).unwrap();
        assert_eq!((place.entry, place.section, place.into), (1, 1, 8));
        let place = plan.locate(50).unwrap();
        assert_eq!(
            (place.entry, place.section, place.into, place.step()),
            (2, 0, 2, 2)
        );
        assert_eq!(plan.locate(91).unwrap().entry, 3);
        assert_eq!(plan.locate(92), None);
    }

    #[test]
    fn mutes_and_changes_are_worked_out_by_place() {
        let shared = Shared::new();
        shared.set_mutes(3, 2, 0b100);
        let cutoff = Target::Global(GlobalParam::Cutoff);
        let throw = Target::Global(GlobalParam::Throw);
        shared.set_changes(
            3,
            &[
                Change::set(throw, 60.0, 1.0),
                Change::sweep(cutoff, 0.0, 32.0, 200.0, 18_000.0),
            ],
        );
        let mut automation = Automation::new();
        let worked = automation.work_out(&shared, 3, 0.0, 64, 0.5);
        assert_eq!(worked.overlay.get(cutoff), Some(200.0));
        assert_eq!(worked.overlay.get(throw), None);
        assert_eq!(worked.next, 0.5, "a tick on while it sweeps");
        let worked = automation.work_out(&shared, 3, 33.0, 64, 0.5);
        assert_eq!(worked.overlay.get(cutoff), Some(18_000.0));
        let muted = Target::Track {
            track: 2,
            param: mix::MUTE,
        };
        assert_eq!(worked.overlay.get(muted), Some(1.0), "bar 2 is muted");
        assert_eq!(worked.next, 48.0, "the next bar line");
        let worked = automation.work_out(&shared, 3, 50.0, 64, 0.5);
        assert_eq!(worked.overlay.get(muted), None);
        assert_eq!(worked.next, 60.0, "where the throw starts");
        let worked = automation.work_out(&shared, 3, 61.0, 64, 0.5);
        assert_eq!(worked.overlay.get(throw), Some(1.0));
        assert_eq!(worked.next, 64.0, "the end of the section");
    }

    #[test]
    fn mutes_on_beats_and_a_beat_of_silence_are_worked_out_beat_by_beat() {
        let shared = Shared::new();
        // Track 2 out on the second beat (steps 4 to 8); the whole song
        // silent on the last beat of the second bar (beat 7: steps 28 to 32).
        shared.set_beat_mutes(3, 2, [0b10, 0, 0, 0]);
        shared.set_beat_mutes(3, SILENCE, [1 << 7, 0, 0, 0]);
        assert!(shared.beaten(3) && !shared.beaten(2));
        let muted = |track| Target::Track {
            track,
            param: mix::MUTE,
        };
        let mut automation = Automation::new();
        let worked = automation.work_out(&shared, 3, 0.0, 64, 0.5);
        assert_eq!(worked.overlay.get(muted(2)), None);
        assert_eq!(worked.next, 4.0, "the next beat line");
        let worked = automation.work_out(&shared, 3, 5.0, 64, 0.5);
        assert_eq!(worked.overlay.get(muted(2)), Some(1.0), "beat 2 is muted");
        assert_eq!(worked.overlay.get(muted(0)), None, "only for that track");
        assert!(!worked.overlay.silent);
        let worked = automation.work_out(&shared, 3, 29.0, 64, 0.5);
        assert!(worked.overlay.silent, "the beat of silence");
        assert_eq!(worked.overlay.get(muted(0)), Some(1.0), "every track out");
        assert_eq!(worked.overlay.get(muted(TRACKS - 1)), Some(1.0));
        let worked = automation.work_out(&shared, 3, 32.0, 64, 0.5);
        assert!(!worked.overlay.silent && worked.overlay.len == 0);
        // Notes: a step on a muted beat or a silent one does not start.
        assert!(shared.quiet_at(3, 2, 4) && shared.quiet_at(3, 2, 7));
        assert!(!shared.quiet_at(3, 2, 8));
        assert!(shared.quiet_at(3, 0, 28) && !shared.quiet_at(3, 0, 27));
        // A section without beats is looked at only on its bar lines.
        let worked = automation.work_out(&shared, 2, 5.0, 64, 0.5);
        assert_eq!(worked.next, 16.0);
        // Cleared, it is again.
        shared.set_beat_mutes(3, 2, [0; BEAT_WORDS]);
        shared.set_beat_mutes(3, SILENCE, [0; BEAT_WORDS]);
        assert!(!shared.beaten(3));
    }

    #[test]
    fn a_jump_is_taken_once() {
        let shared = Shared::new();
        assert_eq!(shared.take_jump(), None);
        shared.ask_jump(5, true);
        assert_eq!(shared.take_jump(), Some((5, true)));
        assert_eq!(shared.take_jump(), None);
        shared.ask_jump(0, false);
        assert_eq!(shared.take_jump(), Some((0, false)));
    }

    #[test]
    fn too_many_changes_are_refused() {
        let shared = Shared::new();
        let change = Change::set(Target::Global(GlobalParam::Gate), 0.0, 1.0);
        assert!(shared.set_changes(0, &[change; CHANGES]));
        assert!(!shared.set_changes(0, &[change; CHANGES + 1]));
        assert_eq!(shared.changes(0).len(), CHANGES);
        assert!(!shared.set_changes(SECTIONS, &[change]));
        // Values are kept inside the parameter's range.
        let wild = Change::sweep(Target::Global(GlobalParam::Cutoff), 0.0, 4.0, 1.0, 1e9);
        shared.set_changes(1, &[wild]);
        let kept = shared.changes(1)[0];
        assert_eq!((kept.from, kept.to), (60.0, 18_000.0));
    }
}
