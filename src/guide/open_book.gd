class_name OpenBook
extends Node3D
## A recipe's book while it is being opened: it leaves the hands, turns its
## cover to whoever watches, swings open with light coming off its pages,
## shuts again and flies back to its place on the stand. A small moment, the
## same every time a book is used (`GuideBooks.use`).
##
## A thing's look is one mesh shared by its kind and cannot move its cover,
## so for this moment the book itself is hidden and this stands in for it:
## the same boards and pages, as two halves on a hinge.

## The moment, in seconds: to where it opens, opening, held open, shutting,
## home.
const RISE: float = 0.22
const SWING: float = 0.3
const HELD: float = 0.75
const SHUT: float = 0.2
const HOME: float = 0.5
## How far the cover swings, in radians, and how high over the floor and how
## far towards the eye it opens.
const OPEN: float = PI * 0.92
const UP: float = 1.95
const TOWARDS: float = 0.5
## How high the way home arcs.
const ARC: float = 0.5
## Open, it is this much bigger, its pages shine this much and it lights
## what is round it this much: enough to be a moment, not enough to blind.
const GROWS: float = 0.8
const SHINE: float = 0.22
const LIGHT: float = 0.7
const GLOW: Color = Color(1.0, 0.86, 0.55)

## Seconds into the moment.
var clock: float = 0.0

var _front: Node3D
var _light: OmniLight3D
var _pages: Array[StandardMaterial3D] = []
var _from: Transform3D
var _home: Transform3D
var _thick: float = 0.05


func _init(guide: Guide, from: Transform3D, home: Transform3D) -> void:
	top_level = true
	_from = from
	_home = home
	_thick = BookKinds.thickness(guide)
	var size: Vector2 = BookKinds.SIZE
	var cover: Color = BookKinds.cover_of(guide)
	var board: float = 0.006
	var half: float = _thick / 2.0
	# The back half stays; the front half hangs on a hinge down the spine.
	_half(self, cover, Vector3(0.0, 0.0, -half / 2.0), half, board, 1.0)
	_front = Node3D.new()
	_front.position = Vector3(-size.x / 2.0, 0.0, 0.0)
	add_child(_front)
	_half(_front, cover, Vector3(size.x / 2.0, 0.0, half / 2.0), half, board, -1.0)
	var title: Label3D = GearLook.print_on(guide.book.to_upper(), GuideBook.LETTERS, GuideBook.INK)
	title.rotation = Vector3.ZERO
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.width = size.x * 0.78 / title.pixel_size
	title.position = Vector3(size.x / 2.0 + 0.012, size.y * 0.12, half + 0.003)
	_front.add_child(title)
	_light = OmniLight3D.new()
	_light.light_color = GLOW
	_light.light_energy = 0.0
	_light.omni_range = 2.4
	_light.position = Vector3(0.0, 0.0, 0.25)
	add_child(_light)
	transform = from


## One half of the book at `at` in `onto`: a board outside (`inside` says
## which way its pages face: 1 to +Z, -1 to -Z), pages on it, and a few
## lines of print on the page.
func _half(
	onto: Node3D, cover: Color, at: Vector3, thick: float, board: float, inside: float
) -> void:
	var size: Vector2 = BookKinds.SIZE
	var outer: MeshInstance3D = Shapes.box(
		Vector3(size.x, size.y, board), Shapes.paint(cover, 0.0, 0.6)
	)
	outer.position = at + Vector3(0.0, 0.0, -inside * (thick - board) / 2.0)
	onto.add_child(outer)
	var paper: StandardMaterial3D = Shapes.paint(BookKinds.PAGES, 0.0, 0.9)
	paper.emission_enabled = true
	paper.emission = GLOW
	paper.emission_energy_multiplier = 0.0
	_pages.append(paper)
	var pages: MeshInstance3D = Shapes.box(
		Vector3(size.x - 0.016, size.y - 0.016, thick - board), paper
	)
	pages.position = at + Vector3(0.004, 0.0, inside * board / 2.0)
	onto.add_child(pages)
	var ink: Material = Shapes.paint(Color(0.2, 0.17, 0.2), 0.0, 0.9)
	for row: int in 7:
		var wide: float = size.x * (0.7 if row % 3 != 2 else 0.45)
		var line: MeshInstance3D = Shapes.box(Vector3(wide, 0.006, 0.001), ink)
		line.position = (
			at
			+ Vector3(
				0.004 - (size.x * 0.7 - wide) / 2.0 * inside,
				size.y * 0.3 - row * 0.034,
				inside * (thick / 2.0 + 0.0008)
			)
		)
		onto.add_child(line)


## How long the whole moment is.
static func length() -> float:
	return RISE + SWING + HELD + SHUT + HOME


## When, into the moment, it is open: the recipe begins.
static func opens_at() -> float:
	return RISE + SWING * 0.6


## Move on by `delta`. `over` is where it opens: over the player's head; and
## `eye` where it is watched from. Returns whether the moment is over.
func advance(delta: float, over: Vector3, eye: Vector3) -> bool:
	clock += delta
	var spot: Vector3 = over + Vector3(0.0, UP, 0.0)
	var towards: Vector3 = Vector3(eye.x - spot.x, 0.0, eye.z - spot.z)
	if towards.length() > 0.01:
		spot += towards.normalized() * TOWARDS
	# Its cover (+Z) to the eye, tipped down towards it as the eye is higher.
	var facing: Basis = Basis.looking_at(spot - eye, Vector3.UP)
	var open_place: Transform3D = Transform3D(
		facing, spot + Vector3(0.0, sin(clock * 5.0) * 0.015, 0.0)
	)
	var shut_from: float = RISE + SWING + HELD
	var home_from: float = shut_from + SHUT
	var open: float = smoothstep(0.0, 1.0, (clock - RISE) / SWING)
	if clock > shut_from:
		open = 1.0 - smoothstep(0.0, 1.0, (clock - shut_from) / SHUT)
	if clock < RISE:
		transform = _from.interpolate_with(open_place, ease(clock / RISE, 0.4))
	elif clock < home_from:
		transform = open_place
	else:
		var way: float = clampf((clock - home_from) / HOME, 0.0, 1.0)
		var eased: float = smoothstep(0.0, 1.0, way)
		transform = open_place.interpolate_with(_home, eased)
		global_position.y += sin(way * PI) * ARC
	_front.rotation.y = -OPEN * open
	# Open, it sits with its spine in the middle, and is bigger than life.
	var grown: float = 1.0 + GROWS * open
	global_position += global_transform.basis.x * (BookKinds.SIZE.x / 2.0 * open * grown)
	transform = transform.scaled_local(Vector3.ONE * grown)
	_light.light_energy = LIGHT * open
	for paper: StandardMaterial3D in _pages:
		paper.emission_energy_multiplier = SHINE * open
	return clock >= length()
