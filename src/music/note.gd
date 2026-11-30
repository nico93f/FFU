class_name Note
extends RefCounted
## One note of a pattern: where it starts, what it plays, how hard, for how
## long, how likely it is to play each time the pattern comes round, how far
## off its step it sits, and how many times it is hit inside its step.
##
## Notes read out of a song are the song's own objects. Treat them as
## read-only: to change one, call `Music.put_note` again with the same step and
## pitch, which replaces it and tells the engine.

const MIN_VELOCITY: int = 1
const MAX_VELOCITY: int = 127
const MAX_PITCH: int = 127
const MAX_CHANCE: int = 100
## The furthest a note can be nudged off its step either way, in hundredths of
## a step: half way to the next one.
const MAX_NUDGE: int = 50
## The most hits a note can play inside its step.
const MAX_REPEAT: int = 8
const DEFAULT_VELOCITY: int = 100
## A drum note's pitch is its own tune (iteration 16, package D): at this
## pitch the drum is where its knobs put it, a semitone higher a semitone up,
## and so on, `MAX_TUNE` either way at the most. A hit put plainly has it.
const DRUM_PITCH: int = 60
const MAX_TUNE: int = 24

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
## How far off its step it starts, in hundredths of a step: -50 (half a step
## early) to 50 (half a step late). On top of swing and the track's offset.
var nudge: int
## How many times it is hit inside its step, evenly spaced, 1 to 8: 2 is a
## drag, 3 a triplet, 4 and more a roll.
var repeat: int


func _init(
	at_step: int = 0,
	midi_pitch: int = DRUM_PITCH,
	hit_velocity: int = DEFAULT_VELOCITY,
	steps_held: int = 1,
	chance_percent: int = MAX_CHANCE,
	nudged: int = 0,
	repeats: int = 1
) -> void:
	step = clampi(at_step, 0, Song.MAX_STEPS - 1)
	pitch = clampi(midi_pitch, 0, MAX_PITCH)
	velocity = clampi(hit_velocity, MIN_VELOCITY, MAX_VELOCITY)
	length = clampi(steps_held, 1, Song.MAX_STEPS)
	chance = clampi(chance_percent, 1, MAX_CHANCE)
	nudge = clampi(nudged, -MAX_NUDGE, MAX_NUDGE)
	repeat = clampi(repeats, 1, MAX_REPEAT)


## A drum pitch for a tune in semitones, within `MAX_TUNE` either way.
static func tuned(semitones: int) -> int:
	return DRUM_PITCH + clampi(semitones, -MAX_TUNE, MAX_TUNE)


## On a drum track: how many semitones the hit is up (or down) from the
## drum's own tune.
func tune() -> int:
	return clampi(pitch - DRUM_PITCH, -MAX_TUNE, MAX_TUNE)


## The step after the last one the note is held over. Not wrapped: it can be
## past the end of the pattern.
func end() -> int:
	return step + length


## Whether the note starts on `at_step` or is still held there, in a pattern
## `pattern_length` steps long (a note can be held over the loop point).
func covers(at_step: int, pattern_length: int) -> bool:
	return posmod(at_step - step, pattern_length) < length


func copy() -> Note:
	return Note.new(step, pitch, velocity, length, chance, nudge, repeat)


## The same note on another step.
func moved_to(at_step: int) -> Note:
	return Note.new(at_step, pitch, velocity, length, chance, nudge, repeat)


func same_as(other: Note) -> bool:
	return (
		other != null
		and step == other.step
		and pitch == other.pitch
		and velocity == other.velocity
		and length == other.length
		and chance == other.chance
		and nudge == other.nudge
		and repeat == other.repeat
	)


## As written in a song file: `[step, pitch, velocity, length]`, then the
## chance, the nudge and the repeats, as far as the last one that is not its
## default (100, 0 and 1).
func to_array() -> Array[int]:
	var fields: Array[int] = [step, pitch, velocity, length, chance, nudge, repeat]
	var plain: Array[int] = [MAX_CHANCE, 0, 1]
	while fields.size() > 4 and fields[-1] == plain[fields.size() - 5]:
		fields.pop_back()
	return fields


func _to_string() -> String:
	return "Note%s" % [to_array()]
