class_name RollStand
extends Node3D
## The big screen of a synthesizer's piano roll (iteration 15, package C): a
## touchscreen a metre and a half wide that rises out of the back of the
## synthesizer when its piano roll is opened, standing over the panel and
## leaning back a little, and sinks back down behind the case when it is
## closed (out of the way of the window, and of the party seen through it).
##
## A child of the instrument, in its space (+Z towards the player). The
## screen and the spots pressed on it ride on `head`, which is all that
## moves. Its picture (`RollScreen`, drawn at `RollLayout.PIXELS`) is a
## `GearScreen` made the first time it rises, and not drawn while it is
## down (`GearScreen.shut`): a synthesizer never opened costs no picture.
## The spots (`ScreenSpot`) lie on `surface`, which is placed as the
## `GearScreen` is (its origin the middle of the picture's bottom edge, the
## top of the picture towards -Z); they can be pressed only while it is all
## the way up.
##
## Since iteration 15's package D the screen has pages (`BigLayout.Page`:
## NOTES, the piano roll; SOUNDS; SHAPE), each with spots of its own on a
## node of its own (`page_spots`), shown only while that page is up
## (`show_page`); the row along the top is on `surface` itself, there on
## every page. It is a little taller for that row: 1.5 by 0.81 m.

const SIZE: Vector2 = Vector2(1.5, 1.5 * BigLayout.HEIGHT / BigLayout.WIDTH)
## Where the middle of the screen's bottom edge is while it is up, in the
## instrument's space (behind the panel and its small screen, and over the
## cartridge slot), and how far it leans back from upright, in radians.
const UP_AT: Vector3 = Vector3(0.0, 1.34, -0.55)
const LEAN: float = 0.2
## How far it sinks: its top then lies below what the player sees over the
## panel.
const SINK: float = 1.3
## How long rising and sinking take, in seconds: a snap up, a drop down.
const RISE_TIME: float = 0.3
const SINK_TIME: float = 0.22
## The mast it rides on, under its middle (it goes down behind the case),
## and how deep its back is.
const MAST: Vector3 = Vector3(0.1, 0.6, 0.05)
const BACK_DEPTH: float = 0.04
## The strip of light along its top edge, in the track's colour, and how
## tall the synthesizer's name is across its back.
const STRIP: Vector3 = Vector3(1.46, 0.012, 0.016)
const NAME_LETTERS: float = 0.12

## 0 down, 1 up, and on its way between.
var rise: float = 0.0
## Whether it is going up (or staying up).
var wanted: bool = false
## What moves: the screen, its back, its mast, the spots.
var head: Node3D
## Where the spots lie.
var surface: Node3D
## The spots of each page, on a node of their own under `surface`, by page.
var page_spots: Dictionary[int, Node3D] = {}
## The picture, once it has risen once.
var screen: GearScreen = null

var _face: Control
var _strip: StandardMaterial3D


func _init(face: Control) -> void:
	_face = face
	head = Node3D.new()
	head.rotation.x = PI / 2.0 - LEAN
	add_child(head)
	var shell: StandardMaterial3D = Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	# Its back, a slab behind the glass (the glass faces +Y in the head's
	# space, the picture's top towards -Z).
	var back: MeshInstance3D = Shapes.box(
		Vector3(SIZE.x + GearScreen.BEZEL * 2.0 + 0.02, BACK_DEPTH, SIZE.y + 0.04), shell
	)
	back.position = Vector3(0.0, -GearScreen.THICKNESS - BACK_DEPTH / 2.0, -SIZE.y / 2.0)
	head.add_child(back)
	var mast: MeshInstance3D = Shapes.box(MAST, Shapes.paint(GearLook.METAL, 0.0, 0.4))
	# Down from its bottom edge, behind the glass.
	mast.position = Vector3(0.0, -GearScreen.THICKNESS - BACK_DEPTH - MAST.z / 2.0, MAST.y / 2.0)
	mast.rotation.x = PI / 2.0
	head.add_child(mast)
	_strip = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
	var strip: MeshInstance3D = Shapes.box(STRIP, _strip)
	strip.position = Vector3(0.0, -GearScreen.THICKNESS - BACK_DEPTH / 2.0, -SIZE.y - 0.02)
	head.add_child(strip)
	surface = Node3D.new()
	surface.visible = false
	head.add_child(surface)
	for page: int in [BigLayout.Page.NOTES, BigLayout.Page.SOUNDS, BigLayout.Page.SHAPE]:
		var spots: Node3D = Node3D.new()
		spots.visible = false
		surface.add_child(spots)
		page_spots[page] = spots
	_place()


## The picture's face is in the tree only once the screen is made: until
## then it is freed with the stand.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_face) and _face.get_parent() == null:
		_face.free()


func _process(delta: float) -> void:
	var before: float = rise
	if wanted:
		rise = minf(rise + delta / RISE_TIME, 1.0)
	else:
		rise = maxf(rise - delta / SINK_TIME, 0.0)
	if rise != before:
		_place()


## Up, or down. The picture is made the first time it goes up.
func open(on: bool) -> void:
	wanted = on
	if on and screen == null:
		screen = GearScreen.new(SIZE, RollLayout.PIXELS, _face)
		head.add_child(screen)
	if on and screen != null:
		screen.shut = false
	_place()


## Only the spots of one page can be pressed (and the row along the top,
## on every page).
func show_page(page: int) -> void:
	for each: int in page_spots:
		page_spots[each].visible = each == page


## Whether a spot is on the screen, and on which page: `BigLayout.Page.KEYS`
## for the row along the top, -1 for none of its spots.
func page_of(spot: Node3D) -> int:
	if spot == null or not spot is ScreenSpot:
		return -1
	if spot.get_parent() == surface:
		return BigLayout.Page.KEYS
	for page: int in page_spots:
		if spot.get_parent() == page_spots[page]:
			return page
	return -1


## All the way where it is going, at once (for tests and the tools).
func settle() -> void:
	rise = 1.0 if wanted else 0.0
	_place()


## Whether it is all the way up: only then are its spots pressed.
func is_up() -> bool:
	return rise >= 1.0


## Its strip of light in a colour, as bright as `energy`.
func light(color: Color, energy: float) -> void:
	GearLook.light(_strip, color, energy)


## The synthesizer's name in big letters across its back, for the room and
## the party through the window while it is up.
func name_back(title: String, ink: Color) -> void:
	var name: Label3D = GearLook.print_on(title, NAME_LETTERS, ink)
	# The back faces -Y in the head's space; the letters read upright there.
	name.rotation = Vector3(PI / 2.0, PI, 0.0)
	name.double_sided = false
	name.position = Vector3(0.0, -GearScreen.THICKNESS - BACK_DEPTH - 0.002, -SIZE.y * 0.62)
	head.add_child(name)


## Where a point of the game's screen falls on the picture, in its pixels,
## or `Vector2.INF` (the camera's ray put through the glass).
func pixel_at(camera: Camera3D, on_screen: Vector2) -> Vector2:
	if camera == null or not surface.is_inside_tree():
		return Vector2.INF
	var inverse: Transform3D = surface.global_transform.affine_inverse()
	var from: Vector3 = inverse * camera.project_ray_origin(on_screen)
	var toward: Vector3 = inverse.basis * camera.project_ray_normal(on_screen)
	if absf(toward.y) < 0.000001:
		return Vector2.INF
	var local: Vector3 = from + toward * ((ScreenSpot.LIFT - from.y) / toward.y)
	var per: Vector2 = per_pixel()
	return Vector2(local.x / per.x + RollLayout.WIDTH / 2.0, local.z / per.y + RollLayout.HEIGHT)


## A point of the picture (in its pixels) in the world.
func point_at(pixel: Vector2) -> Vector3:
	var per: Vector2 = per_pixel()
	return surface.to_global(
		Vector3(
			(pixel.x - RollLayout.WIDTH / 2.0) * per.x,
			ScreenSpot.LIFT,
			(pixel.y - RollLayout.HEIGHT) * per.y
		)
	)


## The same point in the space of the spots (for a finger to land on).
func local_at(pixel: Vector2) -> Vector3:
	var per: Vector2 = per_pixel()
	return Vector3(
		(pixel.x - RollLayout.WIDTH / 2.0) * per.x,
		ScreenSpot.LIFT,
		(pixel.y - RollLayout.HEIGHT) * per.y
	)


## How big a pixel of the picture is on the glass, in metres.
static func per_pixel() -> Vector2:
	return SIZE / Vector2(RollLayout.WIDTH, RollLayout.HEIGHT)


## The middle of the picture while it is up, in the instrument's space.
static func middle() -> Vector3:
	return UP_AT + _basis() * Vector3(0.0, 0.0, -SIZE.y / 2.0)


## The way the glass faces while it is up, in the instrument's space.
static func facing() -> Vector3:
	return _basis() * Vector3.UP


static func _basis() -> Basis:
	return Basis(Vector3.RIGHT, PI / 2.0 - LEAN)


func _place() -> void:
	var eased: float = rise * rise * (3.0 - 2.0 * rise)
	head.position = UP_AT - Vector3(0.0, SINK * (1.0 - eased), 0.0)
	head.visible = rise > 0.0
	surface.visible = is_up()
	if screen != null and rise <= 0.0 and not wanted:
		screen.shut = true
