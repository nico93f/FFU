@tool
class_name LobbyPiece
extends LevelPiece
## The lobby, as a whole room placed in a level: a lower, calmer room off
## the hall behind a swing door, warm and without fog, with no music of its
## own (the party is heard through its wall and its door, `StudioSound`),
## where a share of the guests stands about in small groups, and which keeps
## its weight in the low-gravity moment.
##
## Its place is the middle of its doorway on the hall's inner wall. Turned 0
## it lies beyond that wall towards +Z; a quarter turn at a time it goes on
## another wall of the hall: 90 at +X, 180 at -Z, -90 at -X. The room need
## not be centred on its door: `offset` is how far its middle is from the
## door along the wall.

const KIND: StringName = &"lobby"

## How big it is inside: across (along the hall's wall), how high, how deep.
@export var size: Vector3 = Vector3(12.0, 4.5, 10.0)
## How far the middle of the room is from its door, along the wall (to the
## door's own +X).
@export var offset: float = 0.0
## The share of the level's guests that stands about in here, and the most.
@export var share: float = PartyRoom.LOBBY_SHARE
@export var most: int = PartyRoom.LOBBY_MOST


func _tell(facts: LevelFacts) -> void:
	facts.lobbies += 1
	facts.lobby_door = transform
	facts.lobby_floor = _floor()
	var floor_area: Rect2 = LevelFacts.footprint(transform, _floor())
	# (Its size turned as it is, not measured between its corners: a quarter
	# turn keeps the numbers whole.)
	var turned: Vector3 = (basis * Vector3(size.x, 0.0, size.z)).abs()
	facts.lobby = AABB(
		Vector3(floor_area.position.x, position.y, floor_area.position.y),
		Vector3(turned.x, size.y, turned.z)
	)
	facts.lobby_share = share
	facts.lobby_most = most
	var half: float = Studio.DOOR_HALF
	var opening: LevelOpening = LevelOpening.new()
	opening.from = out(Vector3(-half, 0.0, 0.0))
	opening.to = out(Vector3(half, 0.0, 0.0))
	opening.top = Studio.DOOR_TOP
	facts.openings.append(opening)
	facts.doorways.append(position)
	facts.doorway_halves.append(half)
	# Either side of its door.
	var wall: float = PartyRoom.WALL
	for side: float in [-1.0, 1.0]:
		var by: Vector3 = out(Vector3(0.0, 0.0, wall * 0.5 + side * 1.6))
		facts.keep_clear.append(Vector3(by.x, PartyRoom.DOOR_CLEAR, by.z))
	# Its own walls, as they stand.
	var inside: Rect2 = _floor()
	for area: Rect2 in [
		Rect2(inside.position.x, inside.end.y, inside.size.x, wall),
		Rect2(inside.position.x - wall, inside.position.y, wall, inside.size.y),
		Rect2(inside.end.x, inside.position.y, wall, inside.size.y),
	]:
		facts.keep_out.append(LevelFacts.footprint(transform, area))
	facts.markers["lobby"] = _marker(Vector3(offset, 0.0, wall + size.z * 0.5), 0.0)
	facts.markers["lobbydoor"] = _marker(Vector3(0.0, 0.0, -1.6), 180.0)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = StudioPiece.on_a_wall(self, facts, Studio.DOOR_HALF, "lobby")
	var inside: Rect2 = _floor()
	if inside.position.x > -Studio.DOOR_HALF or inside.end.x < Studio.DOOR_HALF:
		found.append("its door is outside the room: bring the offset nearer 0")
	return found


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.5)


func _build() -> void:
	_room(true)


## In the editor it has no ceiling and no door, to be looked into.
func _sketch() -> void:
	_room(false)
	ghost_words("LOBBY", Vector3(offset, size.y + 0.6, size.z * 0.5), Color(1.0, 0.85, 0.6))


## The floor inside its walls, in its door's space (x and z).
func _floor() -> Rect2:
	return Rect2(offset - size.x * 0.5, PartyRoom.WALL, size.x, size.z)


func _room(whole: bool) -> void:
	var paint: StandardMaterial3D = Shapes.paint(PartyRoom.LOBBY_WALL, 0.0, 0.9)
	var wall: float = PartyRoom.WALL
	var deep: float = PartyRoom.GROUND_DEPTH
	var across: float = size.x
	var high: float = size.y
	var long: float = size.z
	var middle: Vector3 = Vector3(offset, 0.0, wall + long / 2.0)
	var outer: Vector3 = Vector3(across + wall * 2.0, 0.0, long + wall)
	add_part(
		Shapes.solid_box(
			Vector3(outer.x, deep, outer.z), Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
		),
		Vector3(middle.x, -deep / 2.0, middle.z + wall / 2.0)
	)
	if whole:
		var ceiling: Node3D = Shapes.solid_box(Vector3(outer.x, wall, outer.z), paint)
		add_part(ceiling, Vector3(middle.x, high + wall / 2.0, middle.z + wall / 2.0))
		if party != null:
			party.lobby_ceiling = ceiling
	add_part(
		Shapes.solid_box(Vector3(outer.x, high, wall), paint),
		Vector3(middle.x, high / 2.0, wall + long + wall / 2.0)
	)
	for side: float in [-1.0, 1.0]:
		add_part(
			Shapes.solid_box(Vector3(wall, high, long), paint),
			Vector3(middle.x + side * (across + wall) / 2.0, high / 2.0, middle.z)
		)
	# The lining of the hall's wall on the lobby's side, round the doorway; as
	# rectangles along the wall and up.
	var door_half: float = Studio.DOOR_HALF
	var top: float = Studio.DOOR_TOP
	var low: float = offset - across / 2.0
	var far: float = offset + across / 2.0
	for piece: Rect2 in [
		Rect2(door_half, 0.0, far - door_half, high),
		Rect2(low, 0.0, -door_half - low, high),
		Rect2(-door_half, top, door_half * 2.0, high - top),
	]:
		add_part(
			Shapes.box(Vector3(piece.size.x, piece.size.y, 0.03), paint),
			Vector3(piece.get_center().x, piece.get_center().y, wall + 0.015)
		)
	add_part(
		Shapes.box(Vector3(across, 0.004, long), Shapes.paint(PartyRoom.LOBBY_FLOOR, 0.0, 0.6)),
		middle + Vector3(0.0, 0.002, 0.0)
	)
	# The door, hung in the hall's wall, and its frame on both faces.
	if whole:
		var door: StudioDoor = StudioDoor.new()
		add_part(door, Vector3(-door_half + 0.02, 0.0, wall / 2.0))
		if party != null:
			party.lobby_door = door
	var frame: StandardMaterial3D = Shapes.paint(StudioDoor.FRAME_COLOR, 0.0, 0.55)
	for z: float in [-0.03, wall + 0.03]:
		for side: float in [-1.0, 1.0]:
			add_part(
				Shapes.box(Vector3(0.08, top, 0.08), frame), Vector3(side * door_half, top / 2.0, z)
			)
		add_part(
			Shapes.box(Vector3(door_half * 2.0 + 0.08, 0.08, 0.08), frame), Vector3(0.0, top, z)
		)
	# A warm frame round the doorway on the hall's side, so that it is found
	# across the crowd.
	var warm: StandardMaterial3D = Shapes.paint(PartyRoom.LOBBY_LAMP, 2.6, 0.4)
	for side: float in [-1.0, 1.0]:
		add_part(
			Shapes.box(Vector3(0.07, top + 0.1, 0.05), warm),
			Vector3(side * (door_half + 0.08), (top + 0.1) / 2.0, -0.03)
		)
	add_part(
		Shapes.box(Vector3(door_half * 2.0 + 0.2, 0.07, 0.05), warm), Vector3(0.0, top + 0.1, -0.03)
	)
	for spot: Vector2 in [
		Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)
	]:
		var at: Vector3 = middle + Vector3(spot.x * across, 0.0, spot.y * long)
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = PartyRoom.LOBBY_LAMP
		lamp.light_energy = 3.0
		lamp.omni_range = 8.0
		lamp.omni_attenuation = 1.2
		add_part(lamp, at + Vector3(0.0, high - 0.5, 0.0))
		add_part(
			Shapes.cylinder(0.32, 0.12, Shapes.paint(PartyRoom.LOBBY_LAMP, 1.6, 0.6)),
			at + Vector3(0.0, high - 0.06, 0.0)
		)
	if not whole:
		return
	var clearer: FogVolume = FogVolume.new()
	clearer.size = Vector3(across, high, long)
	var thinner: FogMaterial = FogMaterial.new()
	thinner.density = -0.018
	clearer.material = thinner
	add_part(clearer, middle + Vector3(0.0, high / 2.0, 0.0))
	# Its own weight, kept through the party's low-gravity moment: from the
	# hall's side of the doorway on, so that nobody stands in it without
	# weight.
	var weight: Area3D = Area3D.new()
	weight.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	weight.gravity_direction = Vector3.DOWN
	weight.collision_layer = 0
	weight.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	weight.monitorable = false
	var air: BoxShape3D = BoxShape3D.new()
	air.size = Vector3(across, high, long + wall)
	var air_shape: CollisionShape3D = CollisionShape3D.new()
	air_shape.shape = air
	air_shape.position = middle + Vector3(0.0, high / 2.0, -wall / 2.0)
	weight.add_child(air_shape)
	add_part(weight)
	if party != null:
		party.lobby_weight = weight


## A place of the lobby's own space (from its door) as the tools have it.
func _marker(at: Vector3, degrees: float) -> Vector4:
	var there: Vector3 = out(at)
	return Vector4(there.x, there.y, there.z, degrees + Level.turn_of(basis))
