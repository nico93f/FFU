@tool
class_name StudioGearPiece
extends LevelPiece
## What every piece of a studio's file shares (iteration 18, package B: a
## studio is a level of its own, `levels/studios/`): it belongs in a
## studio, it tells the studio's facts what it is and where (`StudioFacts`),
## its warnings are the ones those facts work out for it, and in Godot's
## editor it is drawn as a stand-in: a box of what it takes up in its colour,
## its name over it (SYNTH 2, LUG, DRUM MACHINE), an arrow on the floor the
## way its player looks and a green patch where they stand.
##
## The game makes the instruments themselves (`Studio`, `StudioGear`) at the
## place of their piece; the furniture builds itself (`FurniturePiece`).
## A kind says what it is through the functions under "what a kind says".

## The green of where a player stands, and the stand-in's when it is not
## built.
const STANDS: Color = Color(0.4, 1.0, 0.5, 0.55)
const NOT_BUILT: Color = Color(0.45, 0.45, 0.45, 0.4)
## Where a player stands that the walk from the door does not get to
## (package E1).
const NO_WAY: Color = Color(1.0, 0.25, 0.25, 0.7)
## A piece that stands against a wall (package D: `_on_a_wall`) moved by
## hand to within this of a wall's face goes flush to it, turned to face the
## room; one that may swivel on its bracket (a monitor) keeps a turn this
## near the room's way.
const SNAPS_FROM: float = 0.3
const SWIVEL_MOST: float = 45.0

## Why its player cannot get to it from the studio's door ("": they can, or
## nobody has looked): its patch is drawn red with the reason over it. The
## studio's scene sets it from its walk (`StudioWalk`, package E1).
var no_way: String = ""


func belongs() -> int:
	return STUDIO


## Its name and colour follow the other pieces (SYNTH N, the tracks dealt).
func built_by_others() -> bool:
	return true


## The side of the room it stands against (`StudioBox`'s: a wall, or the
## ceiling a lamp hangs from), or -1: what the studio hides with that side
## when it stands between the camera and the gear sat at (package D).
func side_of_room() -> int:
	if not _on_a_wall() or facts == null or facts.studio == null:
		return -1
	return facts.studio.box.wall_near(position, SNAPS_FROM + 0.05)


## The editor's side: moved within `SNAPS_FROM` of a wall's face, a piece
## that stands against one goes flush to it, turned to face the room.
func _keep_put(scene: LevelScene) -> void:
	if not _on_a_wall() or scene.facts == null or scene.facts.studio == null:
		return
	var box: StudioBox = scene.facts.studio.box
	var side: int = box.wall_near(position, SNAPS_FROM)
	if side < 0:
		return
	var flush: Transform3D = box.on_wall(side, StudioBox.along(side, position), position.y)
	var turn: float = Level.turn_of(basis.orthonormalized())
	var facing: float = StudioBox.facing(side)
	var off: float = wrapf(turn - facing, -180.0, 180.0)
	if not (_swivels() and absf(off) <= SWIVEL_MOST):
		turn = facing
	if not flush.origin.is_equal_approx(position):
		position = flush.origin
	var upright: Basis = Level.turned(turn) * Basis.from_scale(scale)
	if not upright.is_equal_approx(basis):
		basis = upright


func _tell(facts: LevelFacts) -> void:
	if facts.studio == null:
		return
	var placed: StudioFacts.Placed = StudioFacts.Placed.new()
	placed.kind = kind()
	placed.what = _what()
	placed.name = String(name)
	placed.frame = Transform3D(Level.turned(Level.turn_of(basis.orthonormalized())), position)
	placed.body = _body()
	placed.round = _round()
	placed.high = _high()
	placed.foot = _foot()
	placed.stands = _stands()
	placed.fields = LevelKinds.held_by(self)
	facts.studio.add(placed)


func _check(facts: LevelFacts) -> PackedStringArray:
	if facts.studio == null:
		return PackedStringArray()
	return facts.studio.said_of(String(name))


## Made by the studio, in the game.
func _build() -> void:
	pass


## In the editor: the stand-in.
func _sketch() -> void:
	var placed: StudioFacts.Placed = _told()
	var tint: Color = _tint(placed)
	if placed != null and not placed.built:
		tint = NOT_BUILT
	var body: Rect2 = _body()
	var high: float = _high()
	if body.has_area():
		var middle: Vector2 = body.get_center()
		if _round():
			var drum: MeshInstance3D = Shapes.cylinder(body.size.x / 2.0, high, _ghost(tint))
			add_part(drum, Vector3(middle.x, high / 2.0, middle.y))
		else:
			ghost_box(
				Vector3(body.size.x, high, body.size.y),
				Vector3(middle.x, high / 2.0, middle.y),
				tint
			)
	var title: String = _title(placed)
	if not title.is_empty():
		ghost_words(title, Vector3(0.0, high + 0.35, 0.0), Color(tint, 1.0))
	var stands: Vector3 = _stands()
	if stands.is_finite():
		var patch: Color = STANDS if no_way.is_empty() else NO_WAY
		ghost_box(Vector3(0.5, 0.02, 0.5), stands + Vector3(0.0, 0.01, 0.0), patch)
		# The way the player there looks: at the piece.
		var toward: Vector3 = Vector3(-stands.x, 0.0, -stands.z)
		if toward.length() > 0.01:
			var looks: Basis = Basis.looking_at(toward.normalized(), Vector3.UP)
			var shaft: MeshInstance3D = ghost_box(
				Vector3(0.06, 0.03, 0.35), stands + looks * Vector3(0.0, 0.03, -0.35), patch
			)
			shaft.basis = looks
			var head: MeshInstance3D = ghost_box(
				Vector3(0.22, 0.03, 0.06), stands + looks * Vector3(0.0, 0.03, -0.5), patch
			)
			head.basis = looks
		if not no_way.is_empty():
			ghost_words(no_way.to_upper(), stands + Vector3(0.0, 0.25, 0.0), Color(NO_WAY, 1.0))


## What the studio's facts say of this piece, or null (a piece on its own).
func _told() -> StudioFacts.Placed:
	if facts == null or facts.studio == null:
		return null
	return facts.studio.named(String(name))


static func _ghost(tint: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


# --- what a kind says ---


## What it is of its kind (an easy machine's or furniture's `what`).
func _what() -> String:
	return ""


## What it takes up seen from above, in its own space (x across, y along
## its z); nothing for what hangs on a wall.
func _body() -> Rect2:
	return Rect2()


## Whether that is round (a disc as wide as it).
func _round() -> bool:
	return false


## How high it stands.
func _high() -> float:
	return 1.0


## What of it stands on the floor, for a cable to go round (nothing: a
## cable passes under it, or it is on a wall).
func _foot() -> Rect2:
	return _body()


## Where its player stands, in its own space (INF: nobody plays it).
func _stands() -> Vector3:
	return Vector3.INF


## Its name over its stand-in: what the studio's facts call it (LUG 2,
## LAPTOP), or its kind's name.
func _title(placed: StudioFacts.Placed) -> String:
	if placed != null and not placed.title.is_empty():
		return placed.title
	return String(kind()).replace("_", " ").to_upper()


## Its name, and NO TRACK LEFT after it if it stands dark (an instrument the
## studio's engine has no track left for).
static func _dark_or(placed: StudioFacts.Placed, words: String) -> String:
	if placed != null and placed.dark:
		return "%s, %s" % [placed.title, StudioFacts.NO_TRACK]
	return words


## Its stand-in's colour.
func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(1.0, 0.8, 0.5, 0.6)


## Whether it stands against a wall (the library's runs, the fader, a
## monitor, a window, a cloth panel), its origin on the wall's face, facing
## into the room along its +Z.
func _on_a_wall() -> bool:
	return false


## Whether it may stand turned a little on the wall (a monitor on its
## bracket).
func _swivels() -> bool:
	return false
