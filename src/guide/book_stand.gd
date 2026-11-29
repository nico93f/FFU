class_name BookStand
extends StaticBody3D
## The stand the recipe books are on, in the studio: two ledges on a wooden
## frame, each book leaning back on it with its cover out, as records lean
## in a shop, so that every title is read from the door. Its front is -Z.
##
## It only gives the places (`home_of`); the books are `GuideBooks`'.

## Across, up, and how deep at the foot.
const SIZE: Vector3 = Vector3(1.26, 1.34, 0.42)
## How many books a ledge takes, and how high each ledge is.
const ACROSS: int = 4
const LEDGES: Array[float] = [0.46, 0.9]
## How far the books lean back, in radians, and how far back each ledge is
## from the front edge.
const LEAN: float = 0.22
const LEDGE_BACK: Array[float] = [0.12, 0.25]
const BETWEEN: float = 0.3
const SIGN: String = "HOW TO"
## The board the books lean on: lighter than the frame, so they stand out.
const BACK: Color = Color(0.5, 0.37, 0.24)


func _init() -> void:
	var wood: Material = StudioLook.wood()
	var dark: Material = StudioLook.dark_wood()
	var half: float = SIZE.x / 2.0
	for side: float in [-1.0, 1.0]:
		_board(Vector3(0.03, SIZE.y, SIZE.z), Vector3(side * half, SIZE.y / 2.0, 0.0), dark)
	# The back leans the way the books do.
	var back: MeshInstance3D = _board(
		Vector3(SIZE.x, SIZE.y - 0.2, 0.02),
		Vector3(0.0, SIZE.y / 2.0 + 0.08, 0.1),
		Shapes.paint(BACK, 0.0, 0.8)
	)
	back.rotation.x = LEAN
	for index: int in LEDGES.size():
		var z: float = -SIZE.z / 2.0 + LEDGE_BACK[index]
		_board(Vector3(SIZE.x, 0.022, 0.15), Vector3(0.0, LEDGES[index] - 0.011, z + 0.03), wood)
		_board(Vector3(SIZE.x, 0.04, 0.014), Vector3(0.0, LEDGES[index] + 0.012, z - 0.045), dark)
	_board(Vector3(SIZE.x, 0.03, SIZE.z), Vector3(0.0, 0.1, 0.0), dark)
	# A sign across the top.
	_board(Vector3(SIZE.x + 0.06, 0.13, 0.03), Vector3(0.0, SIZE.y + 0.03, 0.14), dark)
	var sign: Label3D = GearLook.print_on(SIGN, 0.06, Color(1.0, 0.86, 0.55))
	sign.rotation = Vector3(0.0, PI, 0.0)
	sign.position = Vector3(0.0, SIZE.y + 0.03, 0.122)
	add_child(sign)
	# A small lamp under the sign, so that the covers are read from the door.
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = StudioLook.LAMP
	lamp.light_energy = 0.45
	lamp.omni_range = 1.6
	lamp.omni_attenuation = 1.4
	lamp.position = Vector3(0.0, SIZE.y - 0.05, -0.45)
	add_child(lamp)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = SIZE
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, SIZE.y / 2.0, 0.0)
	add_child(collider)


## How many books it takes.
static func room() -> int:
	return ACROSS * LEDGES.size()


## Where book number `index` stands (from the left of the upper ledge, as
## seen from in front; the lower ledge fills after it), in the world: leaning
## back, its cover to the front.
func home_of(index: int, thick: float) -> Transform3D:
	var ledge: int = LEDGES.size() - 1 - clampi(index / ACROSS, 0, LEDGES.size() - 1)
	var column: int = index % ACROSS
	# Seen from in front (from -Z) the left is +X.
	var x: float = (ACROSS - 1) / 2.0 * BETWEEN - column * BETWEEN
	var lean: Basis = Basis(Vector3.RIGHT, LEAN)
	var foot: Vector3 = Vector3(x, LEDGES[ledge], -SIZE.z / 2.0 + LEDGE_BACK[ledge])
	# Its origin is its middle: half its height up its own lean, half its
	# thickness back from the lip.
	var middle: Vector3 = foot + lean * Vector3(0.0, BookKinds.SIZE.y / 2.0, thick / 2.0)
	return global_transform * Transform3D(lean * Basis(Vector3.UP, PI), middle)


func _board(size: Vector3, at: Vector3, paint: Material) -> MeshInstance3D:
	var board: MeshInstance3D = Shapes.box(size, paint)
	board.position = at
	add_child(board)
	return board
