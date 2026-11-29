class_name CartridgeShelf
extends StaticBody3D
## One bay of the library in the studio (`CartridgeLibrary`): a wooden
## bookcase against a wall, where cartridges stand, labels out, and can be
## taken and put back. It is solid, boards and all, so cartridges stand on
## it, are put down on it, fall off it and are knocked off it like anything
## else; and it says where each cartridge belongs (`homes`).
##
## A bay is one genre (its name in big letters along the top, `title`), or
## the player's own (`YOURS`). Its cartridges stand in the order of the
## kinds, from the bottom board up and left to right as the player faces it,
## the way books are shelved: the drum machine's first, then the bass, the
## keys and the lead, each kind's run starting with a gap and its name on the
## board's edge, and within a kind by name (so a song's parts stand
## together). A cartridge's shell is its kind's colour, so the kinds read as
## bands of colour from across the room. Its own cartridges that do not fit
## stand on the floor in front of it.
##
## It lives in a space of its own (`transform`, in the studio's own space):
## its back is at x 0, its front at `DEEP` (+X, towards the room), and it
## runs from `from_z` to `to_z`, left as the player faces it towards +Z.

## The kinds, in the order they stand.
const BOARDS: Array[StringName] = [Cartridge.DRUMS, Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]
const GENRE_NAMES: Dictionary[String, String] = {
	"lofi": "LO-FI",
	"boom-bap": "BOOM BAP",
	"dub": "DUB",
	"house": "HOUSE",
	"techno": "TECHNO",
	"synthwave": "SYNTHWAVE",
	"drum-and-bass": "DRUM AND BASS",
}
## How high the top of each board is over the floor; and of the top.
const BOARD_TOPS: Array[float] = [0.08, 0.44, 0.8, 1.16, 1.52, 1.88]
const TOP: float = 2.24
const BOARD: float = 0.04
const DEEP: float = 0.45
const SIDE: float = 0.04
## Between two cartridges standing side by side, and before the first of a
## kind.
const GAP: float = 0.025
const KIND_GAP: float = 0.06
## How far in from the front cartridges stand.
const SET_BACK: float = 0.22
## How tall the lettering on the boards' edges is, and the name on top.
const SIGN: float = 0.028
const TITLE: float = 0.13
## The header over the top that carries the name.
const HEADER: float = 0.24
## The least a bay is long.
const SHORTEST: float = 0.8

## What it is called on top: "LO-FI", "YOURS".
var title: String = ""
## The genre it holds, or empty for the player's own.
var genre: String = ""
## Whether it holds the player's own cartridges.
var own: bool = false
## How long it is, and from where to where along it (z) in its own space.
var length: float = SHORTEST
var back_x: float = 0.0
var from_z: float
var to_z: float
## Where the library it stands in is, in the world: where the level has the
## studio (`CartridgeLibrary.stand_at`). Not moved: the playground's.
var placed: Transform3D = Transform3D.IDENTITY

var _wood: Material
var _edge: Material


## A bay `long` metres long, called `called` on top, for `of_genre`, or
## (`mine`) for the player's own.
func _init(called: String, of_genre: String, long: float, mine: bool = false) -> void:
	title = called
	genre = of_genre
	own = mine
	length = long
	from_z = -long / 2.0
	to_z = long / 2.0
	name = "Shelf %s" % called
	_wood = StudioLook.wood()
	_edge = StudioLook.dark_wood()
	_build()


## How long a bay has to be for these cartridges to stand on its boards.
static func length_for(cartridges: Array[Cartridge]) -> float:
	var long: float = SHORTEST
	var sorted: Array[Cartridge] = in_order(cartridges)
	while long < 12.0:
		if _flow(sorted, long).size() == sorted.size():
			return long
		long += 0.05
	return long


## The cartridges in the order they stand: by kind, then by name.
static func in_order(cartridges: Array[Cartridge]) -> Array[Cartridge]:
	var sorted: Array[Cartridge] = cartridges.duplicate()
	sorted.sort_custom(
		func(a: Cartridge, b: Cartridge) -> bool:
			if a.kind != b.kind:
				return BOARDS.find(a.kind) < BOARDS.find(b.kind)
			return a.name.naturalnocasecmp_to(b.name) < 0
	)
	return sorted


## Where each cartridge belongs, in the party room's space: upright, label
## out, at rest on the board it stands on, in the order they stand
## (`in_order`). What does not fit stands on the floor in front.
func homes(cartridges: Array[Cartridge]) -> Dictionary[Cartridge, Transform3D]:
	var placed: Dictionary[Cartridge, Transform3D] = {}
	var sorted: Array[Cartridge] = in_order(cartridges)
	var spots: Array[Vector2] = _flow(sorted, length)
	for index: int in spots.size():
		var kind: ThingKind = CartridgeKinds.for_cartridge(sorted[index])
		placed[sorted[index]] = place_on(int(spots[index].x), kind, spots[index].y)
	# The rest on the floor in front, in rows.
	var rest: Array[Cartridge] = sorted.slice(spots.size())
	var row: int = 0
	var z: float = to_z - SIDE
	for cartridge: Cartridge in rest:
		var kind: ThingKind = CartridgeKinds.for_cartridge(cartridge)
		var wide: float = CartridgeKinds.size_of(cartridge.kind).x
		if z - wide < from_z + SIDE:
			row += 1
			z = to_z - SIDE
		var at: Vector3 = Vector3(
			DEEP + 0.45 + row * 0.35, -kind.bounds.position.y + 0.002, z - wide / 2.0
		)
		placed[cartridge] = room() * Transform3D(Basis(Vector3.UP, PI / 2.0), at)
		z -= wide + GAP
	return placed


## Which board a point of the room is on (the middle of a cartridge standing
## or lying there): 0 the bottom one up to the top one; -1 if it is not on
## this bay.
func board_of(point: Vector3) -> int:
	var at: Vector3 = to_local_space(point)
	if at.x < back_x or at.x > DEEP + 0.06 or at.z < from_z or at.z > to_z:
		return -1
	for board: int in range(BOARD_TOPS.size() - 1, -1, -1):
		if at.y >= BOARD_TOPS[board]:
			return board if at.y < BOARD_TOPS[board] + 0.4 else -1
	return -1


## Whether a point of the room is inside the bay (on it, or in it).
func holds(point: Vector3) -> bool:
	var at: Vector3 = to_local_space(point)
	return (
		at.x > back_x
		and at.x < DEEP + 0.06
		and at.z > from_z
		and at.z < to_z
		and at.y > 0.0
		and at.y < TOP + 0.4
	)


## Where a cartridge of that kind stands on a board, `z` along it (in the
## bay's own space), in the room: upright, label out, set back from the
## front like the rest.
func place_on(board: int, kind: ThingKind, z: float) -> Transform3D:
	var top: float = BOARD_TOPS[board]
	var at: Vector3 = Vector3(DEEP - SET_BACK, top - kind.bounds.position.y + 0.002, z)
	return room() * Transform3D(Basis(Vector3.UP, PI / 2.0), at)


## The bay's own space in the world: where it stands in the library, and
## the library where the level has the studio (`placed`).
func room() -> Transform3D:
	return placed * transform


## The middle of the bay's front, on the floor, in the room.
func middle() -> Vector3:
	return room() * Vector3(DEEP, 0.0, 0.0)


## A point of the bay's own space in the room, and back.
func to_room(at: Vector3) -> Vector3:
	return room() * at


func to_local_space(point: Vector3) -> Vector3:
	return room().affine_inverse() * point


## Which way is out of the bay, into the room.
func out() -> Vector3:
	return room().basis.x


## How the player faces the bay (yaw, as `CameraRig.yaw` has it).
func facing_yaw() -> float:
	return rotation.y + placed.basis.get_euler().y + PI / 2.0


## How far a point of the room is from the bay's front.
func distance_to(point: Vector3) -> float:
	var at: Vector3 = to_local_space(point)
	var along: float = clampf(at.z, from_z, to_z)
	return Vector2(at.x - DEEP, at.z - along).length()


## Cartridges in the order they stand, flowed along the boards from the
## bottom one up, left to right: for each that fits, its board and its
## middle along the bay (z). The ones after the last that fits are left out.
static func _flow(sorted: Array[Cartridge], long: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var board: int = 0
	var start: float = long / 2.0 - SIDE - 0.01
	var z: float = start
	var least: float = -long / 2.0 + SIDE + 0.01
	var last: StringName = &""
	for cartridge: Cartridge in sorted:
		var wide: float = CartridgeKinds.size_of(cartridge.kind).x
		var before: float = (
			KIND_GAP if last != &"" and cartridge.kind != last and z < start else 0.0
		)
		if z - before - wide < least:
			board += 1
			z = start
			before = 0.0
			if board >= BOARD_TOPS.size():
				break
		z -= before
		spots.append(Vector2(board, z - wide / 2.0))
		z -= wide + GAP
		last = cartridge.kind
	return spots


# --- the wood ---


func _build() -> void:
	var middle_z: float = 0.0
	var middle_x: float = DEEP / 2.0
	_piece(Vector3(0.02, TOP, length), Vector3(0.01, TOP / 2.0, middle_z), _wood)
	for end: float in [from_z + SIDE / 2.0, to_z - SIDE / 2.0]:
		_piece(
			Vector3(DEEP, TOP + HEADER, SIDE), Vector3(middle_x, (TOP + HEADER) / 2.0, end), _edge
		)
	var inner: float = length - SIDE * 2.0
	for top: float in BOARD_TOPS + [TOP]:
		var board: Vector3 = Vector3(DEEP, BOARD, inner)
		_piece(board, Vector3(middle_x, top - BOARD / 2.0, middle_z), _wood)
		# A dark lip along the front of each board.
		_look(
			Shapes.box(Vector3(0.012, BOARD + 0.01, inner), _edge),
			Vector3(DEEP + 0.006, top - BOARD / 2.0, middle_z)
		)
	# The plinth under the bottom board.
	_piece(
		Vector3(DEEP, BOARD_TOPS[0] - BOARD, inner),
		Vector3(middle_x, (BOARD_TOPS[0] - BOARD) / 2.0, middle_z),
		_edge
	)
	# The header over the top, with the bay's name on it, big.
	_look(
		Shapes.box(Vector3(0.03, HEADER, inner), _edge),
		Vector3(DEEP - 0.03, TOP + HEADER / 2.0, middle_z)
	)
	var colour: Color = Color(1.0, 0.86, 0.45) if own else Color(0.98, 0.93, 0.8)
	_sign(title, Vector3(DEEP - 0.01, TOP + HEADER / 2.0, middle_z), TITLE, colour)


## The kinds' names on the boards' edges, under the first cartridge of each
## kind, as they stand for `cartridges` (`homes`). Only for a genre's bay:
## the player's own come and go.
func label_kinds(cartridges: Array[Cartridge]) -> void:
	var sorted: Array[Cartridge] = in_order(cartridges)
	var spots: Array[Vector2] = _flow(sorted, length)
	var last: StringName = &""
	for index: int in spots.size():
		var kind: StringName = sorted[index].kind
		if kind == last:
			continue
		last = kind
		var board: int = int(spots[index].x)
		var at: Vector3 = Vector3(DEEP + 0.014, BOARD_TOPS[board] - BOARD / 2.0, spots[index].y)
		_sign(kind_name(kind), at, SIGN, CartridgeKinds.color_of(kind).lightened(0.55))


static func kind_name(kind: StringName) -> String:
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


## Lettering on the front, to be read from the room (+X).
func _sign(text: String, at: Vector3, height: float, colour: Color) -> void:
	var words: Label3D = GearLook.print_on(text, height, colour)
	words.rotation = Vector3(0.0, PI / 2.0, 0.0)
	words.double_sided = false
	words.position = at
	add_child(words)
