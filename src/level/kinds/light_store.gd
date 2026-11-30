@tool
class_name LightStorePiece
extends LevelPiece
## The store of lights (iteration 13, lights as things): a rack of shelves
## where every light that is not hung waits, its lens glowing low. The
## player takes one (F), carries it off and hangs it in a socket
## (`light_socket`). It has a place for the light of every socket of the
## level, so it is as wide as the level has sockets (four shelves high, a
## light a place); putting everything back (H) lays every light that is not
## hung back in its place here.
##
## Its place is on the floor under its middle; it is taken from its own -Z
## side, so stand it with its back (+Z) to a wall. Guests keep off it and
## out of the way in front of it.

const KIND: StringName = &"light_store"
## Its shelves: how many, how high each is over the floor, how deep, and
## how much of a shelf a light takes across.
const BOARDS: int = 4
const BOARD_HEIGHTS: PackedFloat32Array = [0.1, 0.72, 1.34, 1.96]
const DEPTH: float = 1.0
const PITCH: float = 0.95
const TOP: float = 2.62
## It is never narrower than this many lights.
const LEAST_ACROSS: int = 2
## How much room is kept free in front of it (and guests keep another metre
## off that, as off anything: `PartyRoom.GUESTS_KEEP_OFF`).
const FRONT_ROOM: float = 0.9
const FRAME: Color = Color(0.17, 0.17, 0.22)
const BOARD: Color = Color(0.1, 0.1, 0.13)
const SIGN: Color = Color(1.0, 0.85, 0.3)


## How many lights it has across, for `places` lights.
static func across_for(places: int) -> int:
	return maxi(ceili(places / float(BOARDS)), LEAST_ACROSS)


## How wide it is, for `places` lights.
static func width_for(places: int) -> float:
	return across_for(places) * PITCH + 0.16


## Where light number `place` of `places` lies (in the level's space): on its
## shelf, looking out of the store, its lens near the shelf's edge. `lying`
## is the box round that light (`ThingKind.bounds`).
func home_of(place: int, places: int, lying: AABB) -> Transform3D:
	var across: int = across_for(places)
	var column: int = place / BOARDS
	var board: int = BOARDS - 1 - place % BOARDS
	var at: Vector3 = Vector3(
		(column - (across - 1) * 0.5) * PITCH,
		BOARD_HEIGHTS[board] + 0.04 - lying.position.y,
		-DEPTH * 0.5 + 0.06 - lying.position.z
	)
	return transform * Transform3D(Basis.IDENTITY, at)


func sits_on_floor() -> bool:
	return true


## It is as wide as the level has sockets.
func built_by_others() -> bool:
	return true


## What guests keep off, for `places` lights, in its own space (x and z): the
## rack and the way in front of it.
static func foot_for(places: int) -> Rect2:
	var wide: float = width_for(places)
	return Rect2(-wide * 0.5, -DEPTH * 0.5 - FRONT_ROOM, wide, DEPTH + FRONT_ROOM)


func _tell(facts: LevelFacts) -> void:
	# (What guests keep off follows from how many sockets the level has:
	# `LevelFacts.finish` works it out.)
	facts.light_stores += 1
	facts.light_store_frames.append(transform)
	var stands: Vector3 = out(Vector3(0.0, 0.0, -DEPTH * 0.5 - 1.1))
	facts.markers["store"] = Vector4(stands.x, stands.y, stands.z, Level.turn_of(basis) + 180.0)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0 and not facts.hall.grow(0.05).has_point(position + Vector3(0.0, 0.3, 0.0)):
		found.append("it stands outside the hall")
	if absf(facts.ground(position.x, position.z) - position.y) > 0.05:
		found.append("it is not on the floor: move it up or down onto what it stands on")
	if facts.sockets.is_empty():
		found.append("the level has no place for a light (light_socket): the store is empty")
	if facts.light_stores > 1:
		found.append("more than one store: only the first is stocked")
	return found


func _build() -> void:
	_shelves(PartyRoom.neon_paint(party, 1))


func _sketch() -> void:
	_shelves(Shapes.paint(PartyRoom.NEON[1], PartyRoom.NEON_GLOW, 0.3))
	var places: int = facts.sockets.size() if facts != null else 0
	# A box for every light that will lie here.
	for place: int in places:
		var lying: AABB = AABB(Vector3(-0.25, -0.18, -0.3), Vector3(0.5, 0.36, 0.6))
		var home: Transform3D = transform.affine_inverse() * home_of(place, places, lying)
		ghost_box(lying.size, home.origin, Color(1.0, 0.85, 0.3, 0.6))
	ghost_arrow(DEPTH * 0.5 + FRONT_ROOM, Color(1.0, 0.85, 0.3, 0.8))


## The rack: four posts, the shelves with a strip of light along each one's
## front, a mesh back, and its sign on top.
func _shelves(strip: StandardMaterial3D) -> void:
	var places: int = facts.sockets.size() if facts != null else 0
	var wide: float = width_for(places)
	var frame: StandardMaterial3D = Shapes.paint(FRAME, 0.0, 0.5)
	frame.metallic = 0.5
	var board: StandardMaterial3D = Shapes.paint(BOARD, 0.0, 0.8)
	# Solid as one block: a light dropped on it rolls off, and nobody walks
	# through it.
	var block: StaticBody3D = StaticBody3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(wide, TOP, DEPTH)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	block.add_child(collider)
	add_part(block, Vector3(0.0, TOP * 0.5, 0.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			add_part(
				Shapes.box(Vector3(0.07, TOP, 0.07), frame),
				Vector3(x * (wide * 0.5 - 0.035), TOP * 0.5, z * (DEPTH * 0.5 - 0.035))
			)
	for high: float in BOARD_HEIGHTS:
		add_part(Shapes.box(Vector3(wide, 0.04, DEPTH), board), Vector3(0.0, high + 0.02, 0.0))
		add_part(
			Shapes.box(Vector3(wide - 0.14, 0.03, 0.03), strip),
			Vector3(0.0, high + 0.02, -DEPTH * 0.5 - 0.015)
		)
	add_part(Shapes.box(Vector3(wide, 0.05, DEPTH), frame), Vector3(0.0, TOP - 0.025, 0.0))
	add_part(
		Shapes.box(Vector3(wide, TOP, 0.03), board), Vector3(0.0, TOP * 0.5, DEPTH * 0.5 - 0.015)
	)
	var sign_board: MeshInstance3D = Shapes.box(Vector3(1.9, 0.42, 0.06), board)
	add_part(sign_board, Vector3(0.0, TOP + 0.26, -DEPTH * 0.5 + 0.05))
	var words: Label3D = Label3D.new()
	words.text = "LIGHTS"
	words.pixel_size = 0.0075
	words.font_size = 40
	words.modulate = SIGN
	words.outline_size = 0
	words.rotation.y = PI
	add_part(words, Vector3(0.0, TOP + 0.26, -DEPTH * 0.5 + 0.015))
