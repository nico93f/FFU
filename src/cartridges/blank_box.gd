class_name BlankBox
extends StaticBody3D
## A crate of empty cartridges that never runs out, on a table in the
## studio. Take one out and, a moment later, another drops into its place.
##
## It is solid (a floor and four low walls), so the empties stand in it and
## a cartridge thrown into it lands in it. What it hands out comes from the
## cartridges' pool (`pool`); empties lying about the room beyond `MOST` are
## taken away again, oldest first, so taking one after another does not
## fill the room.

## How many stand in it.
const SPOTS: int = 4
## How long after one is taken another drops in.
const REFILL: float = 0.7
## The most empties lying about, out of the crate, at once.
const MOST: int = 16
## How far a cartridge may move from its spot before the spot counts as
## empty, and how far another must be for one to drop in.
const MOVED: float = 0.12
const INSIDE: Vector3 = Vector3(1.12, 0.18, 0.2)
const WALL: float = 0.025

var pool: CartridgePool

var _spots: Array[Vector3] = []
var _in_spot: Array[CartridgeThing] = []
var _empty_for: Array[float] = []
var _wood: Material


func _init(of: CartridgePool) -> void:
	pool = of
	_wood = StudioLook.dark_wood()
	_build()
	var step: float = INSIDE.x / SPOTS
	for index: int in SPOTS:
		_spots.append(Vector3(-INSIDE.x / 2.0 + step * (index + 0.5), WALL, 0.0))
		_in_spot.append(null)
		_empty_for.append(REFILL)


func _physics_process(delta: float) -> void:
	for index: int in SPOTS:
		if _still_there(index):
			_empty_for[index] = 0.0
			continue
		_in_spot[index] = null
		_empty_for[index] += delta
		if _empty_for[index] >= REFILL and _clear(index):
			_drop_in(index)


## Fill every spot at once, at rest.
func fill() -> void:
	for index: int in SPOTS:
		if not _still_there(index):
			_in_spot[index] = _put(index, 0.002)


## Forget what was in it (after the pool was cleared).
func forget() -> void:
	for index: int in SPOTS:
		_in_spot[index] = null
		_empty_for[index] = REFILL


## Where an empty one stands in a spot, in the world: upright, its label to
## the room (-Z of the crate).
func spot_place(index: int, lift: float = 0.0) -> Transform3D:
	var kind: ThingKind = CartridgeKinds.for_cartridge(null)
	var at: Vector3 = _spots[index] + Vector3(0.0, -kind.bounds.position.y + lift, 0.0)
	return global_transform * Transform3D(Basis(Vector3.UP, PI), at)


## The empties standing in it right now.
func empties() -> Array[CartridgeThing]:
	var found: Array[CartridgeThing] = []
	for index: int in SPOTS:
		if _still_there(index):
			found.append(_in_spot[index])
	return found


func _still_there(index: int) -> bool:
	var thing: Variant = _in_spot[index]
	if not is_instance_valid(thing):
		return false
	var cart: CartridgeThing = thing as CartridgeThing
	if not cart.is_inside_tree() or cart.held or cart.slot != null or not cart.is_blank():
		return false
	# Anywhere in the crate it is still in it, standing or not.
	var inside: Vector3 = global_transform.affine_inverse() * cart.global_position
	return (
		absf(inside.x) < INSIDE.x / 2.0
		and absf(inside.z) < INSIDE.z / 2.0 + 0.05
		and inside.y < 0.4
	)


## Nothing is in the way of one dropping into a spot.
func _clear(index: int) -> bool:
	var at: Vector3 = spot_place(index).origin
	for thing: Thing in pool.things:
		if Vector2(thing.global_position.x - at.x, thing.global_position.z - at.z).length() < MOVED:
			if absf(thing.global_position.y - at.y) < 0.3:
				return false
	return true


func _drop_in(index: int) -> void:
	_in_spot[index] = _put(index, 0.05)
	_empty_for[index] = 0.0
	_tidy()


func _put(index: int, lift: float) -> CartridgeThing:
	return pool.take_cartridge(null, spot_place(index, lift))


## Too many empties lying about: the oldest that nobody holds and no slot
## has goes.
func _tidy() -> void:
	var loose: Array[CartridgeThing] = []
	for thing: Thing in pool.things:
		var cart: CartridgeThing = thing as CartridgeThing
		if cart.is_blank() and not cart.held and cart.slot == null and not cart in _in_spot:
			loose.append(cart)
	while loose.size() > MOST:
		pool.park(loose.pop_front())


func _build() -> void:
	var floor_size: Vector3 = Vector3(INSIDE.x + WALL * 2.0, WALL, INSIDE.z + WALL * 2.0)
	_piece(floor_size, Vector3(0.0, WALL / 2.0, 0.0))
	var high: float = INSIDE.y
	for side: float in [-1.0, 1.0]:
		_piece(
			Vector3(floor_size.x, high, WALL),
			Vector3(0.0, WALL + high / 2.0, side * (INSIDE.z / 2.0 + WALL / 2.0))
		)
		_piece(
			Vector3(WALL, high, INSIDE.z),
			Vector3(side * (INSIDE.x / 2.0 + WALL / 2.0), WALL + high / 2.0, 0.0)
		)
	var words: Label3D = GearLook.print_on(
		"EMPTY CARTRIDGES   TAKE ONE", 0.026, Color(0.98, 0.9, 0.72)
	)
	words.rotation = Vector3(0.0, PI, 0.0)
	words.double_sided = false
	words.position = Vector3(0.0, WALL + high * 0.5, -(INSIDE.z / 2.0 + WALL + 0.002))
	add_child(words)


func _piece(size: Vector3, at: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	add_child(collider)
	var look: MeshInstance3D = Shapes.box(size, _wood)
	look.position = at
	add_child(look)
