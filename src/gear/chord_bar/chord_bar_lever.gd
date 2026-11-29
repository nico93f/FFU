class_name ChordBarLever
extends Node3D
## The Chord Bar's COLOUR lever: a handle that slides along a slot, from
## PLAIN at its far end through WARM and LUSH to FLOATY at its near end,
## with the words beside it. Its places are parts (`colour:0` to
## `colour:3`, `places`): pressing one sends the handle there, and the
## pointer slides from one to the next, so the lever is ridden by dragging
## along it. The handle gets there on a spring, a little past and back, and
## a finger on it (`grip_part`) rides along.
##
## Its origin is the middle of the slot, on the surface it stands on; the
## player is on its +Z side.

## How far apart the places are along the slot, and how far the words are
## from the slot.
const PITCH: float = 0.052
const WORDS_AT: float = 0.028
const WORD_HEIGHT: float = 0.0125
const HANDLE: Vector3 = Vector3(0.05, 0.03, 0.036)
const SPRING: float = 30.0
const DAMPING: float = 0.45

## Its places, from the far end: the parts that are pressed.
var places: Array[GearPart] = []
## Where the handle is going: an index into `places`.
var chosen: int = 0
## The top of the handle, which moves with it: what a finger riding the
## lever holds down (it is not pressed by the pointer itself).
var grip_part: GearPart

var _handle: Node3D
var _handle_paint: StandardMaterial3D
var _words: Array[Label3D] = []
var _at: float = 0.0
var _speed: float = 0.0
var _shown: Array = []


## `names` are the words beside the places, from the far end.
func _init(names: Array[String]) -> void:
	var count: int = names.size()
	var run: float = PITCH * (count - 1)
	var slot: MeshInstance3D = Shapes.box(
		Vector3(0.016, 0.006, run + 0.03), Shapes.paint(Color(0.015, 0.015, 0.02), 0.0, 0.5)
	)
	slot.position.y = 0.001
	add_child(slot)
	for index: int in count:
		var z: float = -run / 2.0 + index * PITCH
		var notch: MeshInstance3D = Shapes.box(
			Vector3(0.03, 0.002, 0.003), Shapes.paint(GearLook.METAL, 0.0, 0.5)
		)
		notch.position = Vector3(0.0, 0.003, z)
		add_child(notch)
		var word: Label3D = GearLook.print_on(
			names[index], WORD_HEIGHT, GearLook.INK, HORIZONTAL_ALIGNMENT_LEFT
		)
		word.position = Vector3(WORDS_AT, GearLook.PRINT_LIFT, z)
		add_child(word)
		_words.append(word)
		var place: GearPart = GearPart.new()
		place.id = "colour:%d" % index
		place.position = Vector3(0.0, 0.0, z)
		place.hit = AABB(Vector3(-0.03, 0.0, -PITCH / 2.0), Vector3(0.11, 0.04, PITCH))
		place.touch = Vector3(0.0, HANDLE.y, 0.0)
		places.append(place)
	_handle = Node3D.new()
	add_child(_handle)
	_handle_paint = GearLook.plastic(Color(0.3, 0.9, 0.8), 0.35)
	var grip: MeshInstance3D = Shapes.box(HANDLE, _handle_paint)
	grip.position.y = HANDLE.y / 2.0
	_handle.add_child(grip)
	var ridge: MeshInstance3D = Shapes.box(
		Vector3(HANDLE.x * 0.8, 0.004, 0.005), Shapes.paint(Color(0.1, 0.3, 0.27), 0.0, 0.5)
	)
	ridge.position.y = HANDLE.y + 0.001
	_handle.add_child(ridge)
	grip_part = GearPart.new()
	grip_part.id = "colour.grip"
	grip_part.position.y = HANDLE.y
	_handle.add_child(grip_part)
	_at = _place_z(0)
	_handle.position.z = _at


func _process(delta: float) -> void:
	var goal: float = _place_z(chosen)
	# In steps of a 60th of a second at most: moved on in one long step (from
	# about 43 ms a frame), it would swing wider every frame.
	var left: float = minf(delta, 0.05)
	while left > 0.0:
		var step: float = minf(left, ChordBarBody.SPRING_STEP)
		left -= step
		_speed += ((goal - _at) * SPRING * SPRING - _speed * 2.0 * DAMPING * SPRING) * step
		_at += _speed * step
	if absf(goal - _at) < 0.0005 and absf(_speed) < 0.005:
		_at = goal
		_speed = 0.0
	_handle.position.z = _at


## Light the handle in `tint`, and the word of the place chosen.
func light(tint: Color, glow: float) -> void:
	var wanted: Array = [tint, glow, chosen]
	if wanted == _shown:
		return
	_shown = wanted
	_handle_paint.albedo_color = tint.darkened(0.2)
	GearLook.light(_handle_paint, tint, glow)
	for index: int in _words.size():
		_words[index].modulate = tint.lightened(0.35) if index == chosen else GearLook.INK


## Send the handle to a place, at once (no spring): for a song just loaded.
func snap(index: int) -> void:
	chosen = index
	_at = _place_z(index)
	_speed = 0.0
	_handle.position.z = _at


## Where the handle is along the slot now, in its own space.
func handle_z() -> float:
	return _at


func _place_z(index: int) -> float:
	return -PITCH * (places.size() - 1) / 2.0 + index * PITCH
