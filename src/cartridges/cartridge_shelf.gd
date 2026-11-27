class_name CartridgeShelf
extends StaticBody3D
## The library: a wooden shelf against the studio's wall at -X
## (`Studio.SHELF`), where the cartridges stand, labels out, and can be
## taken and put back. It is solid, boards and all, so cartridges stand on
## it, are put down on it, fall off it and are knocked off it like anything
## else; and it says where each cartridge belongs (`homes`).
##
## Organised by kind and genre: a board for each kind, the drum machine's at
## the bottom, then the bass, the keys and the lead, each cut in two by a
## divider, lo-fi on the left and house on the right as the player faces
## it, a sign along the front edge for each half. On the top, open to the
## room, the player's own cartridges ("YOURS"), and any that do not fit
## there stand on the floor in front of it.
##
## It is in the party room's space (the studio's), its back to the wall, its
## front towards +X.

## The kinds, from the bottom board up.
const BOARDS: Array[StringName] = [Cartridge.DRUMS, Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]
## The genres, left to right as the player faces it; others after them.
const GENRES: Array[String] = ["lofi", "house"]
const GENRE_NAMES: Dictionary[String, String] = {"lofi": "LO-FI", "house": "HOUSE"}
## How high the top of each board is over the floor; the last is the top.
const BOARD_TOPS: Array[float] = [0.08, 0.44, 0.8, 1.16, 1.52]
const BOARD: float = 0.04
const DEEP: float = 0.45
const SIDE: float = 0.04
## Between two cartridges standing side by side.
const GAP: float = 0.05
## How far in from the front cartridges stand.
const SET_BACK: float = 0.22
## How tall the lettering on the signs along the boards' edges is.
const SIGN: float = 0.03

## Where the shelf is: its back's line along the wall (x), and from where to
## where along it (z).
var back_x: float
var from_z: float
var to_z: float

var _wood: Material
var _edge: Material


func _init(place: Rect2) -> void:
	back_x = place.position.x
	from_z = place.position.y
	to_z = place.end.y
	_wood = StudioLook.wood()
	_edge = StudioLook.dark_wood()
	_build()


## Where each cartridge belongs: a place for every one of `found` (by kind
## and genre) and of `own` (on the top, then on the floor in front), in the
## same order. Upright, label out, at rest on what it stands on.
func homes(found: Array[Cartridge], own: Array[Cartridge]) -> Dictionary[Cartridge, Transform3D]:
	var placed: Dictionary[Cartridge, Transform3D] = {}
	var genres: Array[String] = _genres(found)
	var section: float = (to_z - from_z - SIDE * 2.0) / genres.size()
	for board: int in BOARDS.size():
		for genre: int in genres.size():
			var row: Array[Cartridge] = []
			for cartridge: Cartridge in found:
				if cartridge.kind == BOARDS[board] and _genre_index(cartridge, genres) == genre:
					row.append(cartridge)
			# Left as the player faces the shelf is towards +Z.
			var middle: float = to_z - SIDE - section * (genre + 0.5)
			_line_up(row, middle, section, BOARD_TOPS[board], placed)
	var mine: Array[Cartridge] = own.duplicate()
	var top: float = BOARD_TOPS[BOARD_TOPS.size() - 1]
	var length: float = to_z - from_z - SIDE * 2.0
	var fit: Array[Cartridge] = _fitting(mine, length)
	_line_up(fit, (from_z + to_z) / 2.0, length, top, placed)
	var rest: Array[Cartridge] = mine.slice(fit.size())
	var floor_row: int = 0
	while not rest.is_empty():
		var row: Array[Cartridge] = _fitting(rest, length)
		if row.is_empty():
			break
		for cartridge: Cartridge in row:
			rest.erase(cartridge)
		_line_up(row, (from_z + to_z) / 2.0, length, 0.0, placed, 0.45 + floor_row * 0.35)
		floor_row += 1
	return placed


## The front edge of the shelf, along the wall, in the world.
func front_x() -> float:
	return back_x + DEEP


## Which board a point is on (the middle of a cartridge standing or lying
## there): 0 the bottom one, the drum machine's, up to the top, the
## player's own (`BOARD_TOPS.size() - 1`); -1 if it is not on the shelf.
func board_of(point: Vector3) -> int:
	if point.x < back_x or point.x > front_x() + 0.06 or point.z < from_z or point.z > to_z:
		return -1
	for board: int in range(BOARD_TOPS.size() - 1, -1, -1):
		if point.y >= BOARD_TOPS[board]:
			return board if point.y < BOARD_TOPS[board] + 0.4 else -1
	return -1


## Where a cartridge of that kind stands on a board, `z` along it: upright,
## label out, set back from the front like the rest.
func place_on(board: int, kind: ThingKind, z: float) -> Transform3D:
	var top: float = BOARD_TOPS[board]
	var at: Vector3 = Vector3(front_x() - SET_BACK, top - kind.bounds.position.y + 0.002, z)
	return Transform3D(Basis(Vector3.UP, PI / 2.0), at)


## The middle of the shelf, along the wall, at its front, on the floor.
func middle() -> Vector3:
	return Vector3(front_x(), 0.0, (from_z + to_z) / 2.0)


## Cartridges in a row, centred on `middle` (z) within `room`, standing on
## `top`, set back from the front, or `out` in front of it.
func _line_up(
	row: Array[Cartridge],
	middle: float,
	room: float,
	top: float,
	placed: Dictionary[Cartridge, Transform3D],
	out: float = -1.0
) -> void:
	if row.is_empty():
		return
	var widths: Array[float] = []
	var total: float = 0.0
	for cartridge: Cartridge in row:
		var wide: float = CartridgeKinds.size_of(cartridge.kind).x
		widths.append(wide)
		total += wide
	var gap: float = clampf((room - total) / (row.size() + 1), 0.01, GAP)
	total += gap * (row.size() - 1)
	# Left to right as the player faces it: from +Z towards -Z.
	var z: float = middle + total / 2.0
	var x: float = front_x() - SET_BACK if out < 0.0 else front_x() + out
	var facing: Basis = Basis(Vector3.UP, PI / 2.0)
	for index: int in row.size():
		var kind: ThingKind = CartridgeKinds.for_cartridge(row[index])
		var at: Vector3 = Vector3(x, top - kind.bounds.position.y + 0.002, z - widths[index] / 2.0)
		placed[row[index]] = Transform3D(facing, at)
		z -= widths[index] + gap


## As many from the front of `from` as fit along `length`.
func _fitting(from: Array[Cartridge], length: float) -> Array[Cartridge]:
	var fit: Array[Cartridge] = []
	var used: float = 0.0
	for cartridge: Cartridge in from:
		var wide: float = CartridgeKinds.size_of(cartridge.kind).x + GAP
		if used + wide > length:
			break
		used += wide
		fit.append(cartridge)
	return fit


func _genres(found: Array[Cartridge]) -> Array[String]:
	var genres: Array[String] = GENRES.duplicate()
	for cartridge: Cartridge in found:
		if not cartridge.genre in genres:
			genres.append(cartridge.genre)
	return genres


func _genre_index(cartridge: Cartridge, genres: Array[String]) -> int:
	return genres.find(cartridge.genre)


# --- the wood ---


func _build() -> void:
	var length: float = to_z - from_z
	var middle_z: float = (from_z + to_z) / 2.0
	var height: float = BOARD_TOPS[BOARD_TOPS.size() - 1]
	var middle_x: float = back_x + DEEP / 2.0
	_piece(Vector3(0.02, height, length), Vector3(back_x + 0.01, height / 2.0, middle_z), _wood)
	for end: float in [from_z + SIDE / 2.0, to_z - SIDE / 2.0]:
		_piece(
			Vector3(DEEP, height + 0.04, SIDE), Vector3(middle_x, (height + 0.04) / 2.0, end), _edge
		)
	for top: float in BOARD_TOPS:
		var board: Vector3 = Vector3(DEEP, BOARD, length - SIDE * 2.0)
		_piece(board, Vector3(middle_x, top - BOARD / 2.0, middle_z), _wood)
		# A dark lip along the front of each board.
		_look(
			Shapes.box(Vector3(0.012, BOARD + 0.01, length - SIDE * 2.0), _edge),
			Vector3(back_x + DEEP + 0.006, top - BOARD / 2.0, middle_z)
		)
	# The plinth under the bottom board.
	_piece(
		Vector3(DEEP, BOARD_TOPS[0] - BOARD, length - SIDE * 2.0),
		Vector3(middle_x, (BOARD_TOPS[0] - BOARD) / 2.0, middle_z),
		_edge
	)
	# A divider in the middle of every board but the top, and the signs.
	var genres: Array[String] = GENRES.duplicate()
	var section: float = (length - SIDE * 2.0) / genres.size()
	for board: int in BOARDS.size():
		var low: float = BOARD_TOPS[board]
		var high: float = BOARD_TOPS[board + 1] - BOARD
		for cut: int in range(1, genres.size()):
			var z: float = to_z - SIDE - section * cut
			_piece(
				Vector3(DEEP, high - low, 0.025), Vector3(middle_x, (low + high) / 2.0, z), _edge
			)
		for genre: int in genres.size():
			var z: float = to_z - SIDE - section * (genre + 0.5)
			var words: String = (
				"%s %s"
				% [
					GENRE_NAMES.get(genres[genre], genres[genre].to_upper()),
					_kind_name(BOARDS[board])
				]
			)
			_sign(words, Vector3(back_x + DEEP + 0.014, low - BOARD / 2.0, z), SIGN)
	_sign("YOURS", Vector3(back_x + DEEP + 0.014, height - BOARD / 2.0, middle_z), SIGN)


static func _kind_name(kind: StringName) -> String:
	match kind:
		Cartridge.DRUMS:
			return "DRUMS"
		Cartridge.BASS:
			return "BASS"
		Cartridge.KEYS:
			return "KEYS"
	return "LEADS"


## A solid piece of the shelf.
func _piece(size: Vector3, at: Vector3, material: Material) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	add_child(collider)
	_look(Shapes.box(size, material), at)


func _look(node: Node3D, at: Vector3) -> void:
	node.position = at
	add_child(node)


## Lettering on the front edge of a board, to be read from the room (+X).
func _sign(text: String, at: Vector3, height: float) -> void:
	var words: Label3D = GearLook.print_on(text, height, Color(0.98, 0.9, 0.72))
	words.rotation = Vector3(0.0, PI / 2.0, 0.0)
	words.double_sided = false
	words.position = at
	add_child(words)
