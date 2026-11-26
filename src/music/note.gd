class_name Note
extends RefCounted
## One note of a pattern: where it starts, what it plays, how hard, for how
## long, and how likely it is to play each time the pattern comes round.
##
## Notes read out of a song are the song's own objects. Treat them as
## read-only: to change one, call `Music.put_note` again with the same step and
## pitch, which replaces it and tells the engine.

const MIN_VELOCITY: int = 1
const MAX_VELOCITY: int = 127
const MAX_PITCH: int = 127
const MAX_CHANCE: int = 100
const DEFAULT_VELOCITY: int = 100
## Drum tracks ignore pitch. This is what their notes carry instead.
const DRUM_PITCH: int = 60

## The step the note starts on, counted from 0.
var step: int
## A MIDI note number: 60 is middle C.
var pitch: int
## 1 (softest) to 127.
var velocity: int
## How many steps it is held for. It may run past the end of the pattern, and
## then it is held over the loop point.
var length: int
## Percent, 1 to 100: how often it plays when the pattern comes round.
var chance: int


func _init(
	at_step: int = 0,
	midi_pitch: int = DRUM_PITCH,
	hit_velocity: int = DEFAULT_VELOCITY,
	steps_held: int = 1,
	chance_percent: int = MAX_CHANCE
) -> void:
	step = clampi(at_step, 0, Song.MAX_STEPS - 1)
	pitch = clampi(midi_pitch, 0, MAX_PITCH)
	velocity = clampi(hit_velocity, MIN_VELOCITY, MAX_VELOCITY)
	length = clampi(steps_held, 1, Song.MAX_STEPS)
	chance = clampi(chance_percent, 1, MAX_CHANCE)


## The step after the last one the note is held over. Not wrapped: it can be
## past the end of the pattern.
func end() -> int:
	return step + length


## Whether the note starts on `at_step` or is still held there, in a pattern
## `pattern_length` steps long (a note can be held over the loop point).
func covers(at_step: int, pattern_length: int) -> bool:
	return posmod(at_step - step, pattern_length) < length


func copy() -> Note:
	return Note.new(step, pitch, velocity, length, chance)


func same_as(other: Note) -> bool:
	return (
		other != null
		and step == other.step
		and pitch == other.pitch
		and velocity == other.velocity
		and length == other.length
		and chance == other.chance
	)


## As written in a song file: `[step, pitch, velocity, length]`, with the
## chance as a fifth number only when it is not 100.
func to_array() -> Array[int]:
	var fields: Array[int] = [step, pitch, velocity, length]
	if chance < MAX_CHANCE:
		fields.append(chance)
	return fields


func _to_string() -> String:
	return "Note%s" % [to_array()]
