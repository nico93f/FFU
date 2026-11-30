@tool
class_name LevelFacts
extends RefCounted
## What the game knows of a level (iteration 10, the level kit): every fact
## the rest of the game asks about its building, gathered once from the
## level's pieces (each piece tells its own: `LevelPiece.tell`) and kept as
## plain numbers. The game asks these (`PartyRoom.facts()`, and the room's
## static functions that pass the question on); nobody asks a constant.
##
## - `ground(x, z)`: how high the floor is anywhere. Asked a great deal, so
##   the floors that are not flat (platforms, ramps, the tops of the stars'
##   platforms) are filed in a grid of squares, and a point looks only at
##   the few in its own square: most of a dance floor is one look-up.
## - the rooms: the hall (`hall`, the party's air: what lifts off, what is
##   dark, what the beams stay inside), the lobby and the studio if the
##   level has them, each where its piece put it.
## - where guests may stand (`plan_into` fills a crowd's `GuestFloor`): the
##   packed floor, the rest of the hall, what is not floor, what is kept
##   clear, the stars' platforms, where the music comes from.
## - where each piece of gear goes (`places`), the stage's lit sides, the
##   show's lights, the things lying about, where the player comes in, and
##   the tools' named places and cameras.
##
## Everything is in the level's own space: metres, y up.

## How big a square of the grid of floors is, in metres; and the most squares
## it has (raised floors far apart, one dragged a kilometre off in Godot's
## editor, make its squares bigger instead).
const CELL: float = 1.0
const MOST_CELLS: int = 40000
## The sorts of raised floor.
const BOX: int = 0
const RAMP: int = 1
const DISC: int = 2

## The level's name and how many guests it starts with.
var name: String = ""
var guests: int = 0
## Whether this is for the game (the show's lights are made, which need the
## game's own classes) or for the editor, which draws without them.
var for_game: bool = true

## The hall: the party's air, from its floor to its ceiling inside its
## walls. `halls` is how many the level has (one, if it is well).
var hall: AABB = AABB(Vector3(-8.0, 0.0, -8.0), Vector3(16.0, 6.0, 16.0))
var halls: int = 0
## The lobby, if there is one: its air, where its door is (the door's own
## space: the middle of the doorway on the hall's inner face, +Z into the
## lobby), the floor inside its walls in that space (x and z), and how many
## of the guests stand there.
var lobby: AABB = AABB()
var lobbies: int = 0
var lobby_door: Transform3D = Transform3D.IDENTITY
var lobby_floor: Rect2 = Rect2()
var lobby_share: float = 0.0
var lobby_most: int = 0
## The studio: where its door is (the middle of the doorway on the hall's
## inner face, +Z into the studio), how many the level has, and the name of
## the studio's own file it opens onto (iteration 18, package B: its piece's
## `room`, `Level.studio_named`).
var studio_door: Transform3D = Transform3D.IDENTITY
var studios: int = 0
var studio_room: String = Level.STUDIO
## The facts of the studio it opens onto, when whoever builds the level says
## which (a studio's scene walked with F6, a test of a studio of its own;
## otherwise the studio piece reads the file its `room` names), and that
## studio's room as the hall meets it (iteration 18, package D: its front's
## width is the hole in the hall's wall).
var studio_given: LevelFacts = null
var studio_box: StudioBox = null
## For a level that is a studio's (iteration 18, package B): what stands in
## it, worked out from its pieces (`StudioFacts`); null for a party's level.
var for_studio: bool = false
var studio: StudioFacts = null
## Where the player comes in, facing which way (a yaw), and how many such
## places the level has.
var spawn: Vector3 = Vector3.ZERO
var spawn_yaw: float = 0.0
var spawns: int = 0
## What the low-gravity moment turns about: the middle of the dance floor,
## or of the hall.
var center: Vector3 = Vector3.INF
## Where the music comes from, for the crowd to face (`Vector3.INF`: nowhere).
var stage: Vector3 = Vector3.INF

## Where the dancers stand packed (the first such zone), the share of the
## hall's dancers that dance there, and how many such zones the level has.
var packed: Rect2 = Rect2()
var packed_share: float = GuestFloor.FLOOR_SHARE
var packed_zones: int = 0
## Where the rest of them dance: a zone of its own, or the hall's floor.
var loose: Rect2 = Rect2()
## The floors that are not floor to dance on (platforms, ramps), and what
## else guests keep off (walls, speakers), as rectangles on x and z.
var raised: Array[Rect2] = []
var keep_out: Array[Rect2] = []
## Circles nobody stands in: x and z, the radius in y.
var keep_clear: Array[Vector3] = []
## The stars' platforms.
var star_spots: Array[StarSpot] = []
## Where the top of each ramp meets what it leads up to: the middle of its
## top edge (at the height of its top), with its own space's axes (it goes
## down along +Z), and how wide it is in `ramp_widths`.
var ramps: Array[Transform3D] = []
var ramp_widths: PackedFloat32Array = PackedFloat32Array()
## The platforms: each one's space (its origin the middle of its foot) and
## its size.
var platforms: Array[Transform3D] = []
var platform_sizes: PackedVector3Array = PackedVector3Array()
## Holes in the hall's walls, where rooms open onto it, and its doorways
## (the middle of each on the hall's inner face, its half width in
## `doorway_halves`): the strips of light low on the walls leave them free.
var openings: Array[LevelOpening] = []
var doorways: PackedVector3Array = PackedVector3Array()
var doorway_halves: PackedFloat32Array = PackedFloat32Array()

## Where each piece of gear goes, by what it is and its side ("keys:1",
## "laptop"): `place_key`.
var places: Dictionary[StringName, Transform3D] = {}
## The lit floors of the stage's sides.
var sides: Array[LevelSide] = []
## The show's lights (`ShowLight`s; empty for the editor).
var show: Array = []
## What lies about at the start: a kind, where, how turned (radians), as
## `Sandbox.start` has it.
var things: Array[Array] = []
## The places for lights (the level's `light_socket` pieces, in its order):
## where each holds its light, and the kind of light each is meant for. And
## the stores of lights: how many, and each one's space.
var sockets: PackedVector3Array = PackedVector3Array()
var socket_suits: PackedStringArray = PackedStringArray()
var light_stores: int = 0
var light_store_frames: Array[Transform3D] = []
## The tools' named places (x, y, z and the yaw in degrees) and cameras
## (from, to, the lens in degrees, and whether the ceilings are taken away).
var markers: Dictionary[String, Vector4] = {}
var views: Dictionary[String, Array] = {}
## What is wrong with the level, in words.
var problems: PackedStringArray = PackedStringArray()

var _kinds: PackedInt32Array = PackedInt32Array()
var _backs: Array[Transform3D] = []
var _sizes: PackedVector3Array = PackedVector3Array()
var _tops: PackedFloat64Array = PackedFloat64Array()
var _feet: PackedFloat64Array = PackedFloat64Array()
var _bounds: Array[Rect2] = []
## The grid: where it starts, how many squares across and along, and for
## each square where its floors start in `_items` and how many there are.
var _origin: Vector2 = Vector2.ZERO
var _cell: float = CELL
var _across: int = 0
var _along: int = 0
var _first: PackedInt32Array = PackedInt32Array()
var _count: PackedInt32Array = PackedInt32Array()
var _items: PackedInt32Array = PackedInt32Array()


## The facts of a level: its pieces are made, asked, and let go.
static func of(level: Level, game: bool = true) -> LevelFacts:
	var pieces: Array[LevelPiece] = LevelKinds.pieces_of(level)
	var facts: LevelFacts = from(pieces, level.name, level.guests, game, level.is_studio())
	for piece: LevelPiece in pieces:
		piece.free()
	return facts


## The facts of a level whose pieces are these nodes (`studio_level`: a
## studio's file, iteration 18's package B; `studio`: the facts of the
## studio a party's level opens onto, if whoever builds it says, package D).
static func from(
	pieces: Array[LevelPiece],
	called: String,
	holds: int,
	game: bool = true,
	studio_level: bool = false,
	studio_given_facts: LevelFacts = null
) -> LevelFacts:
	var facts: LevelFacts = LevelFacts.new()
	facts.name = called
	facts.guests = holds
	facts.for_game = game
	facts.for_studio = studio_level
	facts.studio_given = studio_given_facts
	if studio_level:
		facts.studio = StudioFacts.new()
	for piece: LevelPiece in pieces:
		if piece.belongs_in(studio_level):
			piece.tell(facts)
	facts.finish()
	for piece: LevelPiece in pieces:
		if piece.belongs_in(studio_level):
			piece.problems = piece.check(facts)
		else:
			piece.problems = PackedStringArray([_out_of_place(piece, studio_level)])
		for problem: String in piece.problems:
			facts.problems.append("%s: %s" % [piece.name, problem])
	facts.check()
	return facts


## What a piece where it does not belong says: it is not built there.
static func _out_of_place(piece: LevelPiece, studio_level: bool) -> String:
	if studio_level:
		return (
			"a %s belongs in a club's level, not a studio's: it is not built here"
			% String(piece.kind()).replace("_", " ")
		)
	return (
		"a %s belongs in a studio's file (levels/studios/): it is not built here"
		% String(piece.kind()).replace("_", " ")
	)


## How high the floor is at (x, z).
func ground(x: float, z: float) -> float:
	var column: int = floori((x - _origin.x) / _cell)
	var row: int = floori((z - _origin.y) / _cell)
	if column < 0 or row < 0 or column >= _across or row >= _along:
		return 0.0
	var cell: int = row * _across + column
	var count: int = _count[cell]
	if count == 0:
		return 0.0
	var high: float = 0.0
	var first: int = _first[cell]
	var point: Vector3 = Vector3(x, 0.0, z)
	for index: int in range(first, first + count):
		var item: int = _items[index]
		var at: Vector3 = _backs[item] * point
		var size: Vector3 = _sizes[item]
		match _kinds[item]:
			BOX:
				if absf(at.x) <= size.x and absf(at.z) <= size.z:
					high = maxf(high, _tops[item])
			RAMP:
				if absf(at.x) <= size.x and at.z > 0.0 and at.z < size.z:
					high = maxf(high, _feet[item] + _tops[item] * (1.0 - at.z / size.z))
			DISC:
				if at.x * at.x + at.z * at.z <= size.x * size.x:
					high = maxf(high, _tops[item])
	return high


## Where a piece of gear goes: what it is ("keys", "laptop"...) and, for the
## stage's instruments, its side.
static func place_key(what: StringName, side: int = -1) -> StringName:
	return what if side < 0 else StringName("%s:%d" % [what, side])


func has_place(what: StringName, side: int = -1) -> bool:
	return places.has(place_key(what, side))


## Where that piece of gear stands and how it is turned (the origin, if the
## level has no place for it).
func place(what: StringName, side: int = -1) -> Transform3D:
	return places.get(place_key(what, side), Transform3D.IDENTITY)


## Whether a point is inside the building's party rooms (the hall or the
## lobby, or the lobby's doorway between them), above the floor: not the
## studio.
func indoors(point: Vector3) -> bool:
	if hall.has_point(point) or (lobbies > 0 and lobby.has_point(point)):
		return true
	if lobbies == 0:
		return false
	var at: Vector3 = lobby_door.affine_inverse() * point
	return (
		absf(at.x) < Studio.DOOR_HALF
		and at.z >= -0.01
		and at.z <= PartyRoom.WALL + 0.01
		and at.y >= 0.0
		and at.y < Studio.DOOR_TOP
	)


## Whether a point of the floor is in the lobby: past the middle of the wall
## between it and the hall, and inside its outer walls.
func in_lobby(point: Vector3) -> bool:
	if lobbies == 0:
		return false
	var at: Vector3 = lobby_door.affine_inverse() * point
	var wall: float = PartyRoom.WALL
	return (
		at.z > wall * 0.5
		and at.z < lobby_floor.end.y + wall
		and at.x > lobby_floor.position.x - wall
		and at.x < lobby_floor.end.x + wall
	)


## How far into the lobby a point of the floor is (x: 0 in the hall, 1 in the
## lobby, between in its doorway), and how far it is from the middle of the
## doorway (y, metres).
func into_lobby(point: Vector3) -> Vector2:
	if lobbies == 0:
		return Vector2(0.0, INF)
	var at: Vector3 = lobby_door.affine_inverse() * point
	var middle: float = PartyRoom.WALL * 0.5
	var into: float = 1.0 if in_lobby(point) else 0.0
	if absf(at.x) < Studio.DOOR_HALF + 0.3 and at.z < lobby_floor.end.y:
		into = smoothstep(-0.45, 0.45, at.z - middle)
	return Vector2(into, Vector2(at.x, at.z - middle).length())


## Fill a crowd's plan in: where its guests may stand, as the level says.
func plan_into(plan: GuestFloor) -> void:
	plan.floor_area = packed
	plan.floor_share = packed_share
	plan.hall = loose
	plan.lobby = Rect2()
	plan.lobby_share = 0.0
	plan.lobby_most = 0
	if lobbies > 0:
		plan.lobby = Rect2(lobby.position.x, lobby.position.z, lobby.size.x, lobby.size.z)
		plan.lobby_share = lobby_share
		plan.lobby_most = lobby_most
	plan.keep_out = raised.duplicate()
	plan.keep_out.append_array(keep_out)
	plan.keep_off = PartyRoom.GUESTS_KEEP_OFF
	plan.aisles = []
	plan.keep_clear = keep_clear.duplicate()
	plan.ground = ground
	plan.podiums = star_spots


# --- what the pieces say ---


## A raised floor that is a box: `frame` its space (the origin in the middle
## of its foot), `size` across, high and along.
func add_box(frame: Transform3D, size: Vector3) -> void:
	_add(BOX, frame, Vector3(size.x * 0.5, 0.0, size.z * 0.5), frame.origin.y + size.y)
	var foot: Rect2 = Rect2(-size.x * 0.5, -size.z * 0.5, size.x, size.z)
	_bounds.append(footprint(frame, foot))
	raised.append(_bounds[-1])
	platforms.append(frame)
	platform_sizes.append(size)


## A ramp: `frame` its space (the origin under the middle of its top edge,
## at the height of its foot; it goes down along its +Z), `size` across,
## how high it rises and how long it is.
func add_ramp(frame: Transform3D, size: Vector3) -> void:
	_add(RAMP, frame, Vector3(size.x * 0.5, 0.0, size.z), size.y, frame.origin.y)
	var foot: Rect2 = Rect2(-size.x * 0.5, 0.0, size.x, size.z)
	_bounds.append(footprint(frame, foot))
	raised.append(_bounds[-1])
	ramps.append(frame.translated_local(Vector3(0.0, size.y, 0.0)))
	ramp_widths.append(size.x)


## A round top to stand on: its middle (y how high it is) and how far it
## reaches.
func add_disc(top: Vector3, radius: float) -> void:
	var frame: Transform3D = Transform3D(Basis.IDENTITY, Vector3(top.x, 0.0, top.z))
	_add(DISC, frame, Vector3(radius, 0.0, radius), top.y)
	_bounds.append(Rect2(top.x - radius, top.z - radius, radius * 2.0, radius * 2.0))


## The rectangle on x and z that a rectangle of a piece's own space (x and
## z there) covers in the level's.
static func footprint(frame: Transform3D, area: Rect2) -> Rect2:
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for corner: Vector2 in [
		area.position,
		area.end,
		Vector2(area.position.x, area.end.y),
		Vector2(area.end.x, area.position.y)
	]:
		var at: Vector3 = frame * Vector3(corner.x, 0.0, corner.y)
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	return Rect2(low, high - low)


## The grid of floors is made, and what nobody said is worked out: the
## middle of the party, where the rest of the dancers stand, where the music
## comes from.
func finish() -> void:
	if center == Vector3.INF:
		center = Vector3(hall.get_center().x, hall.position.y, hall.get_center().z)
	if not loose.has_area():
		loose = Rect2(hall.position.x, hall.position.z, hall.size.x, hall.size.z)
	# A level with no packed zone (which is said, `check`) still has guests:
	# they dance wherever the others do.
	if packed_zones == 0:
		packed = loose
	if stage == Vector3.INF and has_place(&"laptop"):
		stage = place(&"laptop").origin + Vector3(0.0, 1.4, 0.0)
	# A store of lights is as wide as the level has sockets: guests keep off
	# it and out of the way in front of it.
	for frame: Transform3D in light_store_frames:
		keep_out.append(footprint(frame, LightStorePiece.foot_for(sockets.size())))
	_file_floors()
	if studio != null:
		studio.finish()


## What is wrong with the level as a whole.
func check() -> void:
	if for_studio:
		problems.append_array(studio.check())
		return
	if halls != 1:
		problems.append(
			(
				"no hall: the party has no room"
				if halls == 0
				else "more than one hall: only one is used"
			)
		)
	if spawns == 0:
		problems.append("no place to come in: add a spawn")
	elif not hall.has_point(spawn + Vector3(0.0, 0.5, 0.0)):
		problems.append("the place to come in is not in the hall")
	if studios == 0:
		problems.append("no studio: the game needs one, for the cartridges")
	elif studios > 1:
		problems.append("more than one studio: only the last is used")
	if lobbies > 1:
		problems.append("more than one lobby: only the last is used")
	if packed_zones == 0:
		problems.append("no packed floor for the guests: add a guests zone")
	elif packed_zones > 1:
		problems.append("more than one packed guests zone: only the first is used for now")
	if not has_place(&"laptop"):
		problems.append("no laptop on the stage: nothing ends the run or switches the sides")
	var instruments: int = 0
	for key: StringName in places:
		instruments += 1 if String(key).contains(":") else 0
	if instruments == 0:
		problems.append("no instrument has a place: there is nothing to play")


## A raised floor: its sort, its space, its size on x and z (in `size`), how
## high its top is (a ramp: how high it rises) and how high its foot.
func _add(sort: int, frame: Transform3D, size: Vector3, top: float, foot: float = 0.0) -> void:
	_kinds.append(sort)
	_backs.append(frame.affine_inverse())
	_sizes.append(size)
	_tops.append(_as_written(top))
	_feet.append(_as_written(foot))


## A height as a level's file has it: the number its four decimals say, not
## the nearest a piece's own (shorter) numbers come to it, so that a top
## written as 1.3 is 1.3 to whoever compares.
static func _as_written(height: float) -> float:
	return String.num(height, 4).to_float()


## Every raised floor goes into each square of the grid its rectangle
## touches.
func _file_floors() -> void:
	_first.clear()
	_count.clear()
	_items.clear()
	_across = 0
	_along = 0
	# A floor that is nowhere (a piece squashed to nothing in the editor) is
	# never stood on.
	var all: Rect2 = Rect2(Vector2.INF, Vector2.ZERO)
	for bound: Rect2 in _bounds:
		if bound.is_finite():
			all = bound if not all.is_finite() else all.merge(bound)
	if not all.is_finite():
		return
	all = all.grow(0.01)
	_origin = all.position
	_cell = maxf(CELL, sqrt(all.get_area() / MOST_CELLS))
	_across = ceili(all.size.x / _cell)
	_along = ceili(all.size.y / _cell)
	var cells: Array[Array] = []
	for cell: int in _across * _along:
		cells.append([])
	for item: int in _bounds.size():
		if not _bounds[item].is_finite():
			continue
		var bound: Rect2 = _bounds[item].grow(0.01)
		var from: Vector2i = Vector2i(((bound.position - _origin) / _cell).floor())
		var to: Vector2i = Vector2i(((bound.end - _origin) / _cell).floor())
		for row: int in range(maxi(from.y, 0), mini(to.y, _along - 1) + 1):
			for column: int in range(maxi(from.x, 0), mini(to.x, _across - 1) + 1):
				cells[row * _across + column].append(item)
	for cell: Array in cells:
		_first.append(_items.size())
		_count.append(cell.size())
		for item: int in cell:
			_items.append(item)
