class_name StudioDoor
extends Node3D
## The studio's door: a light door on one hinge that swings both ways and
## closes by itself, like the door of a restaurant kitchen. Nothing opens
## it but walking into it: the player's body, what they carry, and anything
## loose that rolls or flies into it push the leaf out of their way, and
## behind them it swings shut, past closed and back a little, and settles.
##
## Origin at floor level on the hinge, in the middle of the wall. Shut, the
## leaf runs along its own +X; it swings towards its own +Z (`angle` above 0)
## or -Z. Turned, it hangs in a wall that runs another way (the lobby's,
## `PartyRoom`).
##
## The leaf is solid to things and to guests, and the follow camera stays on
## the near side of it (`CameraRig.BLOCKS_VIEW`). It is not solid to the
## player, who is never stopped by it: their body pushes it before it can be
## touched. How far it is open (`open`) is what lets the sound of one room
## into the other (`StudioSound`).

## The leaf: how long from the hinge to its free edge, how tall, how thick.
const WIDTH: float = 1.64
const HEIGHT: float = 2.78
const THICK: float = 0.06
## How far it opens either way, in radians: just past square, so that
## swung out its edge stays in the floor the guests leave free round it
## (`PartyRoom.SPAWN_CLEAR`, `DOOR_CLEAR`).
const OPEN_MOST: float = 1.6
## Its closer: the spring that brings it back (per second squared) and what
## slows it (per second). Light enough that it swings past closed once or
## twice.
const CLOSER: float = 24.0
const DAMPING: float = 2.4
## How far the leaf keeps from what pushes it.
const MARGIN: float = 0.05
## Things further from the hinge than this cannot reach the leaf.
const NEAR: float = WIDTH + 1.2
const FRAME_COLOR: Color = Color(0.42, 0.25, 0.14)
const PUSH_PLATE: Color = Color(0.85, 0.66, 0.32)

## The player, whose body pushes it. Whoever builds the door says.
var player: Player = null
## How far it is turned from shut, in radians: above 0 towards +Z.
var angle: float = 0.0
## How fast it is turning, in radians a second.
var swing: float = 0.0

var _leaf: AnimatableBody3D
## Which side of the leaf each pusher came from, while it is near.
var _sides: Dictionary[Object, float] = {}


func _init() -> void:
	_leaf = AnimatableBody3D.new()
	_leaf.sync_to_physics = true
	# Things and guests bounce off it; the player goes through, pushing it.
	_leaf.collision_layer = Layers.PLAYER | Layers.VIEW
	_leaf.collision_mask = 0
	add_child(_leaf)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDTH - 0.02, HEIGHT, THICK)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(WIDTH / 2.0, HEIGHT / 2.0 + 0.02, 0.0)
	_leaf.add_child(collider)
	_build_leaf()


## How far it is open, 0 shut to 1 square to the wall, either way.
func open() -> float:
	return clampf(absf(angle) / (PI / 2.0), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	var before: float = angle
	swing += (-CLOSER * angle - DAMPING * swing) * delta
	angle = clampf(angle + swing * delta, -OPEN_MOST, OPEN_MOST)
	var low: float = -OPEN_MOST
	var high: float = OPEN_MOST
	var near: Dictionary[Object, float] = {}
	for pusher: Array in _pushers(delta):
		var key: Object = pusher[0]
		var at: Vector2 = pusher[1]
		var gap: float = _gap(at.length(), pusher[2] + THICK * 0.5 + MARGIN)
		if gap <= 0.0:
			continue
		var bearing: float = atan2(at.y, at.x)
		var side: float = _sides.get(key, signf(wrapf(bearing - before, -PI, PI)))
		if side == 0.0:
			side = -1.0
		near[key] = side
		if side > 0.0:
			high = minf(high, bearing - gap)
		else:
			low = maxf(low, bearing + gap)
	_sides = near
	var pushed: float = clampf(angle, low, high) if low <= high else (low + high) * 0.5
	pushed = clampf(pushed, -OPEN_MOST, OPEN_MOST)
	if pushed != angle:
		swing = (pushed - before) / maxf(delta, 0.0001)
		angle = pushed
	if absf(angle) < 0.0005 and absf(swing) < 0.002:
		angle = 0.0
		swing = 0.0
	_leaf.rotation.y = -angle


## What is near enough to push the leaf, as [who, where (x and z from the
## hinge), how wide (a radius)]: the player a moment ahead of where they
## are, and what they carry; and every loose thing that is awake.
func _pushers(delta: float) -> Array[Array]:
	var found: Array[Array] = []
	var hinge: Vector3 = global_position
	if player != null and not player.seated:
		var ahead: Vector3 = player.global_position + player.velocity * delta
		found.append([player, _flat(ahead - hinge), Player.RADIUS])
		var held: Thing = player.grabber.held
		if held != null and is_instance_valid(held):
			var middle: Vector3 = held.center() + player.velocity * delta
			found.append([held, _flat(middle - hinge), _width_of(held)])
	for thing: Thing in Thing.loose:
		if thing.freeze or thing.sleeping or thing.held:
			continue
		var middle: Vector3 = thing.center()
		var wide: float = _width_of(thing)
		if middle.y - wide > HEIGHT or middle.y + wide < 0.0:
			continue
		var at: Vector2 = _flat(middle - hinge)
		if at.length() < NEAR + wide:
			found.append([thing, at, wide])
	return found


## How far, as an angle, the leaf has to keep from the middle of something
## `reach` wide (a radius, margin included) that is `out` from the hinge: 0
## if the leaf cannot touch it at any angle.
func _gap(out: float, reach: float) -> float:
	if out <= reach:
		return PI / 2.0
	# Against the flat of the leaf, or else against its free edge.
	if sqrt(out * out - reach * reach) <= WIDTH:
		return asin(reach / out)
	var edge: float = (out * out + WIDTH * WIDTH - reach * reach) / (2.0 * out * WIDTH)
	return acos(edge) if edge < 1.0 else 0.0


func _width_of(thing: Thing) -> float:
	var size: Vector3 = thing.kind.bounds.size
	return minf(maxf(size.x, size.z) * 0.5, thing.kind.radius)


## An offset in the world, in the door's own frame, flat: x along the shut
## leaf, y (its z) out of the wall.
func _flat(offset: Vector3) -> Vector2:
	var own: Vector3 = global_basis.inverse() * offset
	return Vector2(own.x, own.z)


## A wooden frame with a window in it and a brass plate to push on, on both
## faces.
func _build_leaf() -> void:
	var wood: StandardMaterial3D = Shapes.paint(FRAME_COLOR, 0.0, 0.55)
	var brass: StandardMaterial3D = Shapes.paint(PUSH_PLATE, 0.0, 0.3)
	brass.metallic = 0.85
	var stile: float = 0.11
	var bottom: float = 0.9
	var top: float = 0.16
	var middle: float = WIDTH / 2.0
	var base: float = 0.02
	var pieces: Array[Array] = [
		[Vector3(stile, HEIGHT, THICK), Vector3(stile / 2.0, base + HEIGHT / 2.0, 0.0)],
		[Vector3(stile, HEIGHT, THICK), Vector3(WIDTH - stile / 2.0, base + HEIGHT / 2.0, 0.0)],
		[Vector3(WIDTH, bottom, THICK), Vector3(middle, base + bottom / 2.0, 0.0)],
		[Vector3(WIDTH, top, THICK), Vector3(middle, base + HEIGHT - top / 2.0, 0.0)],
	]
	for piece: Array in pieces:
		var part: MeshInstance3D = Shapes.box(piece[0], wood)
		part.position = piece[1]
		_leaf.add_child(part)
	var pane: Vector3 = Vector3(WIDTH - stile * 2.0, HEIGHT - bottom - top, 0.012)
	var glass: MeshInstance3D = Shapes.box(pane, StudioLook.glass())
	glass.position = Vector3(middle, base + bottom + pane.y / 2.0, 0.0)
	_leaf.add_child(glass)
	for face: float in [-1.0, 1.0]:
		var plate: MeshInstance3D = Shapes.box(Vector3(0.5, 0.12, 0.012), brass)
		plate.position = Vector3(WIDTH - 0.42, 1.08, face * (THICK / 2.0 + 0.006))
		_leaf.add_child(plate)
