class_name BeatWriter
extends RefCounted
## Writing drum hits into the pattern, and changing what a hit is: how hard,
## how likely, how many times inside its step, how early or late, and how it
## is tuned.
##
## It holds nothing: every hit is read from the song of the machine's player
## (`music`) and written through it. A note is replaced whole there, so
## whatever changes one thing about a hit passes everything else back as it
## was.

## The five things about a hit that can be changed, in the order of the
## drum machine's knobs and buttons. TUNE (iteration 16, package D) is the
## hit's own tune, in semitones from where the drum's knobs put it: the
## note's pitch (`Note.tune`).
enum Field { VELOCITY, CHANCE, REPEAT, NUDGE, TUNE }

const FIELDS: int = 5
const NAMES: Array[String] = ["VELOCITY", "CHANCE", "REPEAT", "NUDGE", "TUNE"]
## How hard a ghost note, a plain hit and an accent are hit.
const GHOST: int = 45
const PLAIN: int = Note.DEFAULT_VELOCITY
const ACCENT: int = Note.MAX_VELOCITY
## Hits at least this hard, or this soft, are called accents and ghosts.
const ACCENT_FROM: int = 115
const GHOST_UP_TO: int = 60
## The values a press steps a hit through, for each field: a tune goes up a
## fourth, a fifth, an octave, then down a fourth, a fifth, an octave (the
## high and the low conga, the toms of a kit).
const USUAL: Array[Array] = [
	[PLAIN, ACCENT, GHOST],
	[100, 75, 50, 25],
	[1, 2, 3, 4],
	[0, 20, -20],
	[0, 5, 7, 12, -5, -7, -12]
]
## How far one click of the wheel goes, for each field: a semitone of tune.
const NOTCH: Array[int] = [8, 5, 1, 2, 1]
## What a hit that repeats is called, by how many times it is hit.
const REPEATS: Array[String] = ["", "", "FLAM", "DRAG", "ROLL"]

## The song player it writes into.
var music: SongPlayer


func _init(plays: SongPlayer) -> void:
	music = plays


## The lowest and highest value of a field.
static func low(field: Field) -> int:
	match field:
		Field.NUDGE:
			return -Note.MAX_NUDGE
		Field.TUNE:
			return -Note.MAX_TUNE
	return 1


static func high(field: Field) -> int:
	match field:
		Field.VELOCITY:
			return Note.MAX_VELOCITY
		Field.CHANCE:
			return Note.MAX_CHANCE
		Field.REPEAT:
			return Note.MAX_REPEAT
		Field.TUNE:
			return Note.MAX_TUNE
	return Note.MAX_NUDGE


## One field of a hit.
static func value(note: Note, field: Field) -> int:
	match field:
		Field.VELOCITY:
			return note.velocity
		Field.CHANCE:
			return note.chance
		Field.REPEAT:
			return note.repeat
		Field.TUNE:
			return note.tune()
	return note.nudge


## A value as the screen says it: "127 ACCENT", "75%", "x2 FLAM", "+12 LATE",
## "+7 UP".
static func describe(field: Field, amount: int) -> String:
	match field:
		Field.VELOCITY:
			if amount >= ACCENT_FROM:
				return "%d ACCENT" % amount
			return "%d GHOST" % amount if amount <= GHOST_UP_TO else "%d" % amount
		Field.CHANCE:
			return "%d%%" % amount
		Field.REPEAT:
			return "x%d %s" % [amount, REPEATS[mini(amount, REPEATS.size() - 1)]]
		Field.TUNE:
			if amount == 0:
				return "AS TUNED"
			return "%+d %s" % [amount, "UP" if amount > 0 else "DOWN"]
	if amount == 0:
		return "ON THE GRID"
	return "%+d %s" % [amount, "LATE" if amount > 0 else "EARLY"]


## The hit of a track on a step, or null.
func hit(track: int, step: int) -> Note:
	var mine: Track = music.song.tracks[track]
	return mine.note_at(step) if step < mine.length else null


## Put a plain hit on a step: always there, once, on the grid.
func put(track: int, step: int, velocity: int = PLAIN) -> Note:
	return music.put_note(track, step, Note.DRUM_PITCH, velocity)


func take(track: int, step: int) -> bool:
	return music.remove_note(track, step)


## Change one field of the hit on a step. Returns the hit as it is now, or
## null if there is none.
func change(track: int, step: int, field: Field, amount: int) -> Note:
	var note: Note = hit(track, step)
	if note == null:
		return null
	var values: Array[int] = [note.velocity, note.chance, note.repeat, note.nudge, note.tune()]
	values[field] = clampi(amount, low(field), high(field))
	return music.put_note(
		track,
		step,
		Note.tuned(values[Field.TUNE]),
		values[0],
		note.length,
		values[1],
		values[3],
		values[2]
	)


## Move one field of a hit up or down by `by`.
func add(track: int, step: int, field: Field, by: int) -> Note:
	var note: Note = hit(track, step)
	return null if note == null else change(track, step, field, value(note, field) + by)


## Step one field of a hit on to the next of its usual values: a plain hit,
## an accent, a ghost; always, three times out of four, half the time...
func next_usual(track: int, step: int, field: Field) -> Note:
	var note: Note = hit(track, step)
	if note == null:
		return null
	var usual: Array = USUAL[field]
	var at: int = usual.find(value(note, field))
	return change(track, step, field, usual[(at + 1) % usual.size()])


## Take every hit of a track away.
func clear(track: int) -> void:
	music.clear_track(track)
