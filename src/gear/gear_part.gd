class_name GearPart
extends Node3D
## One thing on an instrument that can be pressed or turned: a pad, a key, a
## button, a knob. It is a real part of the object, and the pointer finds it
## by where it is in the world (`Instrument.part_at`).
##
## A part has an id, such as `play` or `step:3`: a kind, and after a colon a
## number saying which one of that kind. A part of a grid has two numbers,
## `step:2:11`: which row, then which one along it. Tests and screenshot runs
## press parts by id.
##
## The part only knows how it looks. What pressing it does is the
## instrument's business (`Instrument._press`).

## How near a moving part has to be to where it goes to be there and sleep:
## a node's position and rotation are kept in single precision, the sums
## that move it in double, so they never come out the same.
const STILL: float = 0.00001

## `play`, `step:3`, `octave:-1`, `step:2:11`.
var id: String = "":
	set(value):
		id = value
		var pieces: PackedStringArray = value.split(":")
		kind = StringName(pieces[0])
		index = pieces[1].to_int() if pieces.size() > 1 else 0
		second = pieces[2].to_int() if pieces.size() > 2 else 0
## The id up to the colon.
var kind: StringName = &""
## The number after the colon, or 0.
var index: int = 0
## The number after the second colon, or 0.
var second: int = 0
## The box the pointer hits, in the part's own space.
var hit: AABB = AABB()
## Where a finger lands on it, in the part's own space.
var touch: Vector3 = Vector3.ZERO
## Down right now, under the pointer or a finger. Set by the instrument;
## the part shows it (`_held_changed`: a part that sleeps while still
## wakes to go down and come up, iteration 17's package F).
var held: bool = false:
	set(value):
		if value != held:
			held = value
			_held_changed()
## Slapped with a whole flat hand, fingers spread, rather than pressed with
## a fingertip (the Bop Pot's blobs). The hands see to it (`GearHands`).
var flat: bool = false

## Whether a hand comes down on it flat, palm and all, instead of reaching
## for it with a fingertip (`GearHands`): a part to be slapped.
var palm: bool = false
## The pointer is over it. Set by the instrument; the part shows it, so the
## player can see what a click will hit.
var hovered: bool = false:
	set(value):
		if value != hovered:
			hovered = value
			_hover_changed()


## How far along a ray through the world the part is hit, or `INF` if the ray
## misses it. `direction` must be of length 1.
func ray_distance(from: Vector3, direction: Vector3) -> float:
	var inverse: Transform3D = global_transform.affine_inverse()
	var local_from: Vector3 = inverse * from
	var at: Variant = hit.intersects_ray(local_from, inverse.basis * direction)
	if at == null:
		return INF
	var point: Vector3 = at
	return from.distance_to(global_transform * point)


## Where a finger lands on it, in the world.
func touch_point() -> Vector3:
	return global_transform * touch


## What it is called, and its value if it has one, for the line under the
## hint while the pointer is on it (iteration 17, package A; the instrument
## asks, `Instrument._names`, and may say more): here in words from its id
## (`bar:3` is BAR 4, `octave:-1` OCTAVE -1); a button says its lettering,
## a knob what it turns and where that stands.
func says() -> String:
	var words: String = String(kind).replace("_", " ").to_upper()
	var numbers: PackedStringArray = id.split(":")
	for at: int in range(1, numbers.size()):
		var number: int = numbers[at].to_int()
		if numbers[at].is_valid_int():
			words += " %d" % (number + 1 if number >= 0 else number)
		else:
			words += " " + numbers[at].to_upper()
	return words


## For a part that only redraws when something changes.
func _hover_changed() -> void:
	pass


## For a part that moves only while it goes down or comes up, and sleeps
## (no `_process`) the rest of the time.
func _held_changed() -> void:
	pass
