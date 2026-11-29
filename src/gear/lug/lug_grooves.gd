class_name LugGrooves
extends RefCounted
## What the Lug writes for the player: its four grooves, each a bar of hits
## as roles of the chord (`ChordPart`), and what its eight note pads play.
##
## A groove is one bar. Over a progression of four chords it is played on
## each of them in turn, so a groove is a bass line for the whole loop over
## the song's chords as they are when it is written (`ChordPart.bars_over`):
## plain notes in the synthesizer from then on (iteration 15, package B).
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


## A groove as a way of writing notes: a bar of hits as roles of the chord,
## its roots from `low` (`low_for`). `render` it over a song's chords for
## the notes the Lug writes.
static func write(groove: int, _part: ChordPart = null, low: int = ChordPart.LOW) -> ChordPart:
	var made: ChordPart = ChordPart.new()
	made.low = low
	made.bars = 1
	for hit: Array in HITS[clampi(groove, 0, HITS.size() - 1)]:
		made.add(hit[0], hit[1], hit[2], hit[3])
	return made


## Which groove a track's notes are, over the song's chords as they are, and
## in which octave: `(groove, octave)`, or `(-1, 0)` if they are none of
## them (changed by hand or by the pads, written over other chords, or not
## the Lug's at all). Read from the notes alone, whoever wrote them: what a
## song loaded plays, what the guided recipes ask (`SongFacts.groove_is`).
static func heard(song: Song, track: int) -> Vector2i:
	if track < 0 or track >= song.tracks.size():
		return Vector2i(-1, 0)
	var item: Track = song.tracks[track]
	var playing: Array[Note] = []
	for note: Note in item.notes:
		if note.step < item.length:
			playing.append(note)
	if playing.is_empty():
		return Vector2i(-1, 0)
	for groove: int in HITS.size():
		for octave: int in range(LOWEST_OCTAVE, HIGHEST_OCTAVE + 1):
			var made: ChordPart = write(groove, null, low_for(song.key, octave))
			if made.steps_in(song) == item.length and _same(made.render(song), playing):
				return Vector2i(groove, octave)
	return Vector2i(-1, 0)


static func _same(a: Array[Note], b: Array[Note]) -> bool:
	if a.size() != b.size():
		return false
	for index: int in a.size():
		if not a[index].same_as(b[index]):
			return false
	return true
