class_name StudioWalls
extends RefCounted
## The studio's walls kept out of the camera's way (iteration 18, package
## D). In a small room the close view of an instrument can sit behind a wall
## (the camera square on to its face, a step back from it), and a
## synthesizer's piano roll can rise into the wall behind it. So while the
## player sits at the studio's gear, a side of the room (a wall, with what
## hangs on it: its windows, its cloth panels, a monitor; the front with the
## door; the ceiling with its beams and lamps) is put out of the camera's
## sight (`Layers.OUT_OF_SIGHT`, which the game's camera leaves out) when the
## camera is past its face, or nearly, or when the gear sat at reaches
## through it. Lights still see it: its shadows stay. On foot, or sat at gear
## out in the party, every side is drawn.
##
## Today's room never hides a side: no close view of its gear is behind a
## wall (`tests/test_the_room_is_yours.gd` holds that).

## The camera this near a face on the room's side hides it too (its lens
## would cut into it); gear that reaches past a face by more than this.
const EYE_ROOM: float = 0.12
const REACHES: float = 0.1
## How often what the gear sat at takes up is looked at again (a piano roll
## rises), in seconds.
const LOOK_EVERY: float = 0.25

## The room's measures.
var box: StudioBox
## Whether walls make way at all (the god mode panel's `studio.walls`).
var enabled: bool = true
## What is drawn of each side of the room (`StudioBox`'s sides), and the
## render layers each had.
var parts: Array[Array] = [[], [], [], [], []]
## (Plain arrays: a packed array kept in an array is a value, and appending
## to it would change a copy.)
var _layers: Array[Array] = [[], [], [], [], []]
## Which sides are out of sight now.
var _hidden: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0])
## The gear sat at, what of it is drawn, how far it reaches (the studio's
## space), and how long since that was looked at.
var _gear: Node3D = null
var _gear_parts: Array[GeometryInstance3D] = []
var _reach: AABB = AABB()
var _since: float = 0.0


func _init(room: StudioBox) -> void:
	box = room


## File what is drawn of `node` (and under it) as a side's.
func add(side: int, node: Node) -> void:
	if side < 0 or side >= parts.size() or node == null:
		return
	var found: Array[Node] = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		found.append(node)
	for each: Node in found:
		parts[side].append(each)
		_layers[side].append((each as GeometryInstance3D).layers)


## Whether a side is out of the camera's sight now.
func is_hidden(side: int) -> bool:
	return _hidden[side] == 1


## Where the camera is (`eye`, the studio's space) and the gear sat at
## (null: none of the studio's, the shelf), and `back` the world into the
## studio's space: each side out of sight if it stands in the way.
func see(eye: Vector3, gear: Node3D, back: Transform3D, delta: float) -> void:
	if not enabled:
		show_all()
		return
	_since += delta
	if gear != _gear:
		_gear = gear
		_gear_parts.clear()
		if gear != null:
			for found: Node in gear.find_children("*", "GeometryInstance3D", true, false):
				_gear_parts.append(found)
		_since = LOOK_EVERY
	if _since >= LOOK_EVERY:
		_since = 0.0
		_reach = _reach_of(back)
	for side: int in parts.size():
		# (The ceiling only once the camera is over its underside: a camera
		# nearly at the ceiling sees it as it always did.)
		var near: float = 0.0 if side == StudioBox.CEILING else EYE_ROOM
		var hide: bool = box.beyond(side, eye, -near)
		if not hide and _reach.has_volume():
			hide = box.reaches_past(side, _reach, REACHES)
		_show(side, not hide)


## Every side drawn (on foot).
func show_all() -> void:
	_gear = null
	_gear_parts.clear()
	for side: int in parts.size():
		_show(side, true)


func _show(side: int, shown: bool) -> void:
	var now: int = 0 if shown else 1
	if _hidden[side] == now:
		return
	_hidden[side] = now
	var list: Array = parts[side]
	for index: int in list.size():
		var part: Variant = list[index]
		if is_instance_valid(part):
			(part as GeometryInstance3D).layers = (
				_layers[side][index] if shown else Layers.OUT_OF_SIGHT
			)


## How far what is drawn of the gear sat at reaches, in the studio's space.
func _reach_of(back: Transform3D) -> AABB:
	var reach: AABB = AABB()
	var first: bool = true
	for part: GeometryInstance3D in _gear_parts:
		if not is_instance_valid(part) or not part.is_visible_in_tree():
			continue
		var box_of: AABB = (back * part.global_transform) * part.get_aabb()
		reach = box_of if first else reach.merge(box_of)
		first = false
	return reach
