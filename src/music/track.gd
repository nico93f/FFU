class_name Track
extends RefCounted
## One track of the song: what it is, the sound it has, and its notes.
##
## The sound (`patch`, `params`) is the song's, the same in every section.
## The notes, the loop's length and the chord part are the section's: they
## are its `pattern`, which is the pattern of the section the song is on
## (`Song.section`), so `notes`, `length`, `chord_part` and the functions on
## notes read and edit that section's.
##
## Reading is free. Anything in the running song is changed through `Music`,
## which also tells the engine; the functions here that change the track are
## for `Music`, and for building a song in code before it is loaded.

## The kind of the three melodic tracks. A drum's kind is the drum it is
## (`kick`, `snare`, `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`), and
## the same as its id.
const SYNTH: StringName = &"synth"
const KICK: StringName = &"kick"
const SNARE: StringName = &"snare"
const HAT: StringName = &"hat"
## Semitones from `home_pitch` to the top of the track's home register.
const HOME_SPAN: int = 24
## The sides of the stage, as the engine numbers them.
const LEFT: int = 0
const RIGHT: int = 1

## The engine's name for the track: `kick`, `snare`, `clap`, `hat`,
## `open_hat`, `tom`, `perc`, `cymbal`, `bass`, `keys`, `lead`, and for the
## other sets (the stage's other instruments, iteration 7's packages C and
## J) the same with the set's number: `kick_2`, `bass_3`, `keys_4`.
var id: StringName
## Which set of tracks it is in (0 the first, which every song plays and the
## stage's right side; 1 the left side's; 2 and 3 the right's and the left's
## second drum machine and second keyboard), the index of the same track in
## the next set, the stage's strip it plays through (see `Song.strips()`),
## and the side of the stage it is on (`LEFT`, `RIGHT`). What it is in a
## set, whichever, is `part_id`: the id of its twin in the first set (`kick`
## for `kick_2`).
var set_index: int = 0
var twin: int = -1
var strip: int = -1
var side: int = 1
var part_id: StringName
## What to call it on a display: "KEYS", "OPEN HAT".
var title: String
## The kind of sound: `synth`, or the kind of drum. Patches are per kind.
var kind: StringName
## The colour of the track's lights, as the engine describes it.
var color: Color
## The id of the track this one cuts off whenever it plays (the closed hat
## cuts off the open hat), or empty.
var chokes: StringName = &""
## The C at the bottom of the two octaves the track mostly lives in. A view of
## the track starts here, and `Music.pitch` measures from here. Notes may go
## anywhere.
var home_pitch: int
## The name of the patch the sound started from. Only a label: the values are
## in `params`.
var patch: String = ""
## Engine parameters of this track by name, where they differ from the
## engine's defaults. Change them with `Music.set_track_param`.
var params: Dictionary[String, float] = {}
## What the track plays in the section the song is on. Set by `Song` when
## it moves to another section.
var pattern: TrackPattern
## Every note of the pattern, sorted by step and then by pitch.
var notes: Array[Note]:
	get:
		return pattern.notes
## How many steps long the track's pattern is, 1 to `Song.MAX_STEPS`. It
## loops that many steps from the top of the section's loop: it is at
## `Music.step` modulo this (`Music.track_step`). The section's loop is as
## long as its longest track. Change it with `Music.set_track_length`, or
## for a song that is not playing yet with `Song.set_track_length`.
var length: int:
	get:
		return pattern.length
	set(steps):
		pattern.length = steps
## What an easy instrument wrote here as roles of the chords, or null: while
## it follows (`chord_part.following`), the notes are written from it, and
## written again when the chords change. Given with `Music.set_part`; a
## synth track only. See `ChordPart`.
var chord_part: ChordPart:
	get:
		return pattern.chord_part
	set(part):
		pattern.chord_part = part


func _init(
	track_id: StringName,
	track_title: String,
	track_kind: StringName,
	tint: Color,
	home: int = Note.DRUM_PITCH
) -> void:
	id = track_id
	part_id = track_id
	title = track_title
	kind = track_kind
	color = tint
	home_pitch = home
	pattern = TrackPattern.new(is_drum())


## A track as the engine describes it: one entry of `Song.layout()`.
static func described(entry: Dictionary) -> Track:
	var label: String = entry["label"]
	var track: Track = Track.new(
		StringName(entry["id"]),
		label.to_upper(),
		StringName(entry["kind"]),
		entry["color"],
		entry["home_pitch"]
	)
	track.chokes = StringName(entry["chokes"])
	track.set_index = entry.get("set", 0)
	track.twin = entry.get("twin", -1)
	track.strip = entry.get("strip", -1)
	track.side = entry.get("side", RIGHT)
	track.part_id = (
		StringName(String(track.id).trim_suffix("_%d" % (track.set_index + 1)))
		if track.set_index > 0
		else track.id
	)
	return track


## A drum track plays one sound: a step holds one hit, and pitch and length
## mean nothing to it.
func is_drum() -> bool:
	return kind != SYNTH


## How many notes may start on one step.
func notes_per_step() -> int:
	return pattern.notes_per_step()


func is_empty() -> bool:
	return pattern.is_empty()


## The note that starts on `step` at `pitch`, or null. On a drum track the
## pitch is ignored.
func note_at(step: int, pitch: int = Note.DRUM_PITCH) -> Note:
	return pattern.note_at(step, pitch)


func has_note(step: int, pitch: int = Note.DRUM_PITCH) -> bool:
	return pattern.has_note(step, pitch)


## Every note that starts on `step`, lowest first.
func notes_at(step: int) -> Array[Note]:
	return pattern.notes_at(step)


## The note at `pitch` that starts on `step` or is still held there, or null:
## what a note grid shows in that cell. `pattern_length` is the song's length,
## since a note can be held over the loop point.
func note_over(step: int, pitch: int, pattern_length: int) -> Note:
	var starting: Note = note_at(step, pitch)
	if starting != null or is_drum():
		return starting
	for note: Note in notes:
		if note.pitch == pitch and note.length > 1 and note.covers(step, pattern_length):
			return note
	return null


## The lowest and highest pitch used, as (low, high), or (-1, -1) if the track
## is empty.
func pitch_range() -> Vector2i:
	if notes.is_empty():
		return Vector2i(-1, -1)
	var low: int = Note.MAX_PITCH
	var high: int = 0
	for note: Note in notes:
		low = mini(low, note.pitch)
		high = maxi(high, note.pitch)
	return Vector2i(low, high)


## Add a note, replacing the one that starts on the same step at the same
## pitch (on a drum track: the one on the same step). Returns the note as it
## is now stored, or null if the step already starts as many notes as it can.
func put(note: Note) -> Note:
	return pattern.put(note)


## Take away the note that starts on `step` at `pitch`. Returns whether there
## was one.
func remove(step: int, pitch: int = Note.DRUM_PITCH) -> bool:
	return pattern.remove(step, pitch)


## Take away every note that starts on `step`. Returns whether there was one.
func clear_step(step: int) -> bool:
	return pattern.clear_step(step)


## Take away every note, and the chord part they were written from: the
## track is empty and plain.
func clear() -> void:
	pattern.clear()


## Put these notes in place of every note it has, keeping its chord part:
## for `Music` writing the notes from that part.
func rewrite(written: Array[Note]) -> void:
	pattern.rewrite(written)


## Becomes what another track of the same kind is: its notes, its sound, its
## patch label, its length and its chord part (into the pattern it is on).
## For building a song in code, and for `Music` when a handover takes over.
func take(other: Track) -> void:
	take_sound(other)
	pattern.take(other.pattern)


## Takes another track's sound and patch label, and nothing else.
func take_sound(other: Track) -> void:
	patch = other.patch
	params = other.params.duplicate()


## An independent copy: its sound, and the pattern it is on.
func copy() -> Track:
	var made: Track = Track.new(id, title, kind, color, home_pitch)
	made.chokes = chokes
	made.set_index = set_index
	made.side = side
	made.twin = twin
	made.strip = strip
	made.part_id = part_id
	made.take(self)
	return made
