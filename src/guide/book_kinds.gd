class_name BookKinds
extends RefCounted
## What the book of a guided recipe looks like as a thing: a hardback, its
## cover the colour of its recipe's genre, as thick as the recipe is long (a
## recipe of five steps is a thin book, one of fifteen a fat one), with a
## band across the cover where its title is printed (`GuideBook`).
##
## Every recipe's book is a `ThingKind` of its own, built in code from
## boxes, like every other thing.

## The cover: across, up; the thickness comes from the steps.
const SIZE: Vector2 = Vector2(0.25, 0.33)
const THIN: float = 0.028
const A_STEP: float = 0.0042
const THICK: float = 0.095
const MASS: float = 0.7
const PAGES: Color = Color(0.93, 0.9, 0.8)
## Covers by genre; any other genre gets one of these by its name.
const COVERS: Dictionary[String, Color] = {
	"house": Color(0.86, 0.22, 0.42),
	"boom bap": Color(0.9, 0.62, 0.16),
	"lo-fi": Color(0.35, 0.62, 0.52),
	"techno": Color(0.3, 0.36, 0.78),
}
const OTHERS: Array[Color] = [
	Color(0.5, 0.3, 0.75), Color(0.2, 0.62, 0.8), Color(0.8, 0.4, 0.2), Color(0.35, 0.7, 0.35)
]

static var _kinds: Dictionary[StringName, ThingKind] = {}


## The kind of a recipe's book.
static func for_guide(guide: Guide) -> ThingKind:
	var id: StringName = StringName("book_%s" % guide.id)
	if not _kinds.has(id):
		_kinds[id] = _build(id, guide).finish()
	return _kinds[id]


## How thick a recipe's book is.
static func thickness(guide: Guide) -> float:
	return clampf(THIN + guide.steps.size() * A_STEP, THIN, THICK)


static func cover_of(guide: Guide) -> Color:
	if COVERS.has(guide.genre):
		return COVERS[guide.genre]
	return OTHERS[
		absi(hash(guide.genre if not guide.genre.is_empty() else guide.id)) % OTHERS.size()
	]


## Standing on its bottom edge, its front cover to +Z, its spine at -X.
static func _build(id: StringName, guide: Guide) -> ThingKind:
	var kind: ThingKind = ThingKind.new(id, "book")
	kind.mass = MASS
	kind.friction = 0.7
	kind.bounce = 0.1
	kind.drag = 0.05
	kind.spin_drag = 0.5
	kind.tumble = Vector3(-5.0, 2.0, 0.0)
	var thick: float = thickness(guide)
	var cover: Color = cover_of(guide)
	var board: float = 0.006
	var middle: Vector3 = Vector3(0.0, SIZE.y / 2.0, 0.0)
	# The pages, a little smaller than the covers, and solid as the whole book.
	kind.box(
		Vector3(SIZE.x - 0.016, SIZE.y - 0.016, thick - board * 2.0),
		ThingKind.at(middle + Vector3(0.004, 0.0, 0.0)),
		PAGES,
		false
	)
	var whole: BoxShape3D = BoxShape3D.new()
	whole.size = Vector3(SIZE.x, SIZE.y, thick)
	kind.solid(whole, ThingKind.at(middle))
	for side: float in [-1.0, 1.0]:
		kind.box(
			Vector3(SIZE.x, SIZE.y, board),
			ThingKind.at(middle + Vector3(0.0, 0.0, side * (thick - board) / 2.0)),
			cover,
			false
		)
	# The spine, and a darker band across the front for the title.
	kind.box(
		Vector3(board, SIZE.y, thick),
		ThingKind.at(middle + Vector3(-SIZE.x / 2.0 + board / 2.0, 0.0, 0.0)),
		cover.darkened(0.2),
		false
	)
	kind.box(
		Vector3(SIZE.x * 0.86, SIZE.y * 0.42, 0.002),
		ThingKind.at(Vector3(0.012, SIZE.y * 0.62, thick / 2.0 + 0.001)),
		cover.darkened(0.45),
		false
	)
	# A gold line under it, and a round stamp at the bottom: the sidekick's.
	kind.box(
		Vector3(SIZE.x * 0.6, 0.004, 0.002),
		ThingKind.at(Vector3(0.012, SIZE.y * 0.34, thick / 2.0 + 0.001)),
		Color(0.95, 0.8, 0.4),
		false,
		0.5
	)
	kind.tube(
		0.026,
		0.026,
		0.002,
		ThingKind.at(
			Vector3(0.012, SIZE.y * 0.19, thick / 2.0 + 0.001), Vector3(PI / 2.0, 0.0, 0.0)
		),
		Color(0.3, 1.0, 0.9),
		false,
		0.4
	)
	return kind
