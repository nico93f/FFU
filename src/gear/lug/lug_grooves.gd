class_name LugGrooves
extends RefCounted
## What the Lug writes for the player: its four grooves, each a bar of hits
## as roles of the chord (`ChordPart`), and what its eight note pads play.
##
## A groove is one bar. Over a progression of four chords it is played on
## each of them in turn, so a groove is a bass line for the whole loop that
## follows its chords (`ChordPart.bars_over`).
##
## - HOLD: the root, held for the bar.
## - BOUNCE: eighths that jump octaves, the fifth on beat three, and a note
##   leading into the next chord on the last eighth (the line the design was
##   heard with).
## - WALK: quarter notes, root, octave, fifth, and a half step under the next
##   chord's root.
## - OFFBEAT: the root on every "and", house-style: between the kicks.
##
## The pads are the chord's notes from low to high: the root (HOME), its
## third, fifth and seventh, the root an octave up (HOME again), the third
## over it, and two notes leading into the next chord: a half step under its
## root, and the note of the key over it.

const HOLD: int = 0
const BOUNCE: int = 1
const WALK: int = 2
const OFFBEAT: int = 3
const NAMES: Array[String] = ["HOLD", "BOUNCE", "WALK", "OFFBEAT"]
## Each groove's hits: step, role, velocity, length in steps.
const HITS: Array[Array] = [
	[[0, ChordPart.ROOT, 108, 15]],
	[
		[0, ChordPart.ROOT, 110, 3],
		[3, ChordPart.OCTAVE, 82, 1],
		[6, ChordPart.ROOT, 96, 2],
		[8, ChordPart.FIFTH, 92, 2],
		[11, ChordPart.OCTAVE, 80, 1],
		[12, ChordPart.ROOT, 100, 2],
		[14, ChordPart.BELOW_NEXT, 88, 2],
	],
	[
		[0, ChordPart.ROOT, 110, 3],
		[4, ChordPart.OCTAVE, 90, 3],
		[8, ChordPart.FIFTH, 96, 3],
		[12, ChordPart.BELOW_NEXT, 92, 3],
	],
	[
		[2, ChordPart.ROOT, 104, 2],
		[6, ChordPart.ROOT, 92, 2],
		[10, ChordPart.ROOT, 92, 2],
		[14, ChordPart.ROOT, 92, 2],
	],
]

## What each of the eight pads plays, as a role of the chord.
const PADS: Array[int] = [
	ChordPart.ROOT,
	ChordPart.THIRD,
	ChordPart.FIFTH,
	ChordPart.SEVENTH,
	ChordPart.OCTAVE,
	ChordPart.OCTAVE + ChordPart.THIRD,
	ChordPart.BELOW_NEXT,
	ChordPart.ABOVE_NEXT,
]
## The word under a pad's number, where it has one.
const PAD_WORDS: Array[String] = ["HOME", "", "", "", "HOME", "", "NEXT", "NEXT"]
## Where the bass's register starts, octave 0: the key's own note (its
## tonic) at this pitch or the first one over it, G1 to F#2, so that the
## key's home chord has the lowest root and the others go up from it (C2 in
## C major, A1 in A minor, the register of a bass guitar's lowest strings).
## Roots sit from there up to an octave over it.
const LOWEST_HOME: int = 31
## How far OCTAVE goes, down and up.
const LOWEST_OCTAVE: int = -1
const HIGHEST_OCTAVE: int = 1
## A note recorded from a pad on a step with nothing on it: how long, and
## how hard.
const TAP_LENGTH: int = 2
const TAP_VELOCITY: int = 100


## The bottom of the bass's register in a key, at an octave: where its roots
## are put (`ChordPart.low`).
static func low_for(key: SongKey, octave: int = 0) -> int:
	var home: int = LOWEST_HOME + posmod(key.root - LOWEST_HOME, SongKey.NOTES_PER_OCTAVE)
	return home + octave * SongKey.NOTES_PER_OCTAVE


## A part playing a groove: `part` with its hits replaced (what it follows,
## its own chords and its register kept), or a new part on the song's chords
## with its roots from `low`.
static func write(groove: int, part: ChordPart = null, low: int = ChordPart.LOW) -> ChordPart:
	var made: ChordPart = part.copy() if part != null else ChordPart.new()
	if part == null:
		made.low = low
	made.clear()
	made.bars = 1
	for hit: Array in HITS[clampi(groove, 0, HITS.size() - 1)]:
		made.add(hit[0], hit[1], hit[2], hit[3])
	return made


## Which groove a part plays as it is, or -1 if none (it has been changed
## with the pads, or it is not one of the Lug's).
static func which(part: ChordPart) -> int:
	if part == null:
		return -1
	for groove: int in HITS.size():
		var plain: ChordPart = write(groove, part)
		if _same_hits(plain, part):
			return groove
	return -1


## The octave a part's register is in, in a key, from its `low`.
static func octave_of(part: ChordPart, key: SongKey) -> int:
	if part == null:
		return 0
	var off: float = float(part.low - low_for(key)) / SongKey.NOTES_PER_OCTAVE
	return clampi(roundi(off), LOWEST_OCTAVE, HIGHEST_OCTAVE)


## The part as long as the track it writes, its bars repeated: `bars` bars.
## For a change to one bar of a groove played over several chords.
static func unrolled(part: ChordPart, bars: int) -> ChordPart:
	var made: ChordPart = part.copy()
	made.clear()
	made.bars = bars
	for bar: int in bars:
		var from: int = (bar % part.bars) * Song.STEPS_PER_BAR
		for hit: ChordPart.Hit in part.hits:
			if hit.step >= from and hit.step < from + Song.STEPS_PER_BAR:
				var at: int = bar * Song.STEPS_PER_BAR + hit.step - from
				made.add(at, hit.role, hit.velocity, hit.length, hit.chance, hit.nudge, hit.repeat)
	return made


## A pad written into a part on a step, as a bass line is: what was on that
## step goes, and the pad's note takes its place for as long and as hard as
## it was (or, on a step that had nothing, a short tap). The part is made as
## long as the track first, so that the change is in that bar only.
static func record(part: ChordPart, step: int, pad: int, chords: int) -> ChordPart:
	var made: ChordPart = unrolled(part, part.bars_over(chords))
	var velocity: int = TAP_VELOCITY
	var length: int = TAP_LENGTH
	var was: Array[ChordPart.Hit] = made.hits_at(step)
	if not was.is_empty():
		velocity = was[0].velocity
		length = was[0].length
	for hit: ChordPart.Hit in was:
		made.remove(hit.step, hit.role)
	made.add(step, PADS[clampi(pad, 0, PADS.size() - 1)], velocity, length)
	return made


static func _same_hits(a: ChordPart, b: ChordPart) -> bool:
	if a.bars != b.bars or a.hits.size() != b.hits.size():
		return false
	for index: int in a.hits.size():
		if a.hits[index].to_array() != b.hits[index].to_array():
			return false
	return true
