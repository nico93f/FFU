class_name Track
extends RefCounted
## One track of the song: what it is and its 16-step pattern.

enum Kind { DRUM, NOTES }

const EMPTY: int = -1

var id: StringName
var title: String
var kind: Kind
var color: Color
## For NOTES tracks, the MIDI note of the scale's root on the bottom row.
var base_note: int
## One entry per step. EMPTY for silence. DRUM tracks store 0 for a hit;
## NOTES tracks store the row, counted up from the bottom of the note grid.
var steps: PackedInt32Array = PackedInt32Array()


func _init(
	track_id: StringName, track_title: String, track_kind: Kind, tint: Color, base: int = 0
) -> void:
	id = track_id
	title = track_title
	kind = track_kind
	color = tint
	base_note = base
	steps.resize(Song.STEPS)
	steps.fill(EMPTY)


func is_on(step: int) -> bool:
	return steps[step] != EMPTY
