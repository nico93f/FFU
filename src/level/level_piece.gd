@tool
class_name LevelPiece
extends Node3D
## One piece of a level (iteration 10, the level kit): a floor, a ramp, a
## place for a piece of gear, a zone for guests... Every kind of piece is a
## small script in `kinds/` that extends this one, and that is the whole of a
## kind:
##
## - what it holds: its `@export` variables (and where it is and how it is
##   turned, which every piece has). They are what the level's file keeps
##   (`LevelKinds.data_of`), and what the editor's inspector shows.
## - how the game builds it: `_build(room)`, which makes its meshes, bodies
##   and lights as its own children (`add_part`), in its own space.
## - what the game should know of it: `_tell(facts)`, which adds to the
##   level's facts (how high the floor is, where guests may not stand, where
##   a piece of gear goes...). The game asks the facts, never the pieces.
## - what can be wrong with it: `_check(facts)`, in words for whoever builds
##   the level.
## - how it looks in Godot's editor: `_sketch()`, by default the same as in
##   the game; kinds whose looks need the game running draw a stand-in.
##
## The same node is the piece in the game (made from the level's data by
## `PartyRoom`) and the piece the user places in the editor (in a level's
## scene, under a `LevelScene`), so the two cannot part ways.
##
## A piece's origin is on the floor it stands on, in the middle of it, unless
## its kind says otherwise; its size is in metres, never a scale (a scale set
## with the editor's scale tool is folded into its size when the level is
## saved: `fold_scale`).

## Where a kind of piece belongs (iteration 18, package B: a studio is a
## level of its own): in a party's level, in a studio's, or in either (a
## place with a name, a camera, a thing lying about). A piece where it does
## not belong is said so and not built.
const PARTY: int = 0
const STUDIO: int = 1
const EITHER: int = 2
## The colour of an editor stand-in for something that is not a solid thing.
const GHOST: Color = Color(0.3, 0.9, 1.0, 0.35)
## How big the words over a piece are in the editor: metres a pixel of the
## font (its letters are about a third of a metre high).
const WORDS: float = 0.011
## How often a piece in the editor looks whether it was changed (frames).
const LOOKS_EVERY: int = 8
## A part with this meta (or whose parent has it) is not what a click in
## the editor's 3D view finds: the hall's floor, which everything stands on.
const UNCLICKABLE: StringName = &"level_kit_unclickable"
## What a piece dropped onto another piece says (the editor puts a scene
## dragged into the view under whatever is selected).
const INSIDE_ANOTHER: String = (
	"it is inside another piece: drag it onto the level's top node,"
	+ " or it is not part of the level"
)

## What the level says of this piece that its kind does not know (fields from
## a newer game): kept, and written back.
@export_storage var extra: Dictionary = {}

## What is wrong with it, as the level's check found (`LevelScene` says).
var problems: PackedStringArray = PackedStringArray():
	set(found):
		problems = found
		update_configuration_warnings()
## Draw it as the editor does, though the game is running (a test's way to
## see the editor's side).
var sketching: bool = false
## The room it was built into, in the game: the party's, or (a studio's
## piece) the studio. (`party` was `room` until iteration 18's package B,
## when the studio piece's `room` came to name the studio it opens onto.)
var party: PartyRoom = null
var studio: Studio = null
## The facts of the level it is in, for a piece that is built by what other
## pieces are (a hall leaves holes for the rooms on its walls). The room
## says, or the editor's `LevelScene`; a piece on its own has none.
var facts: LevelFacts = null

var _parts: Node3D = null
var _seen: int = 0
var _frames: int = 0
## In the editor: it has been put where its scene has it, and from now on a
## move is the user's, to be kept on the grid; and the guard while it is.
var _placed: bool = false
var _snapping: bool = false


func _ready() -> void:
	set_process(_in_editor())
	if _in_editor():
		_seen = _state()
		sketch()
		set_notify_local_transform(true)
		_placed = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and _placed and not _snapping:
		_snapping = true
		keep_on_the_grid()
		_snapping = false


func _process(_delta: float) -> void:
	_frames += 1
	if _frames % LOOKS_EVERY != 0:
		return
	var state: int = _state()
	if state != _seen:
		_seen = state
		# In a folder, a piece drawn from the others is drawn by the level's
		# scene, in the level's space (`LevelScene._look_again`).
		if not (built_by_others() and get_parent() is LevelGroup):
			sketch()


func _get_configuration_warnings() -> PackedStringArray:
	var found: PackedStringArray = problems.duplicate()
	if get_parent() is LevelPiece:
		found.append(INSIDE_ANOTHER)
	return found


## What the kit calls this piece's kind (`KIND` in its script).
func kind() -> StringName:
	var script: Script = get_script()
	return script.get_script_constant_map().get("KIND", &"")


## Build it into `into`, as the game has it: the party's room (`PartyRoom`)
## or a studio (`Studio`), whose `facts` it reads.
func build(into: Node3D) -> void:
	party = into as PartyRoom
	studio = into as Studio
	facts = into.get(&"facts") as LevelFacts
	_clear()
	_build()


## Where it belongs: `PARTY`, `STUDIO` or `EITHER`.
func belongs() -> int:
	return PARTY


## Whether it is built in a level of that sort (a studio's, or not).
func belongs_in(studio_level: bool) -> bool:
	var where: int = belongs()
	return where == EITHER or (where == STUDIO) == studio_level


## What it was drawn with for the editor, taken away from it, to be drawn
## elsewhere (a club's studio piece draws the studio it opens onto with its
## pieces' sketches). The piece itself draws nothing after.
func take_sketch() -> Node3D:
	var drawn: Node3D = _parts
	if drawn != null:
		remove_child(drawn)
	_parts = null
	return drawn


## Draw it for the editor.
func sketch() -> void:
	_clear()
	_sketch()
	_own_the_sketch()


## What the game should know of it: add to `facts`.
func tell(facts: LevelFacts) -> void:
	_tell(facts)


## What is wrong with it, in words; nothing if all is well.
func check(facts: LevelFacts) -> PackedStringArray:
	return _check(facts)


## A scale given with the editor's scale tool, taken into its size (kinds
## with a size say how: `_scaled`), and the scale put back to one.
func fold_scale() -> void:
	if scale.is_equal_approx(Vector3.ONE):
		return
	# Dragged through nothing, the scale tool mirrors a piece: its size is
	# never less than nothing, and a piece is only ever turned.
	_scaled(scale.abs())
	basis = Level.turned(Level.turn_of(basis.orthonormalized()))


## Put it on its level's grid (`LevelScene.snap`, `snap_turn`): its place
## across and along (how high it is is its own), and how it is turned about
## the vertical (a piece is never tipped over). The editor's side: a piece
## moved by hand lands here. In a folder (`LevelGroup`, iteration 18's
## package E2) the grid is the folder's, and nothing more is done.
func keep_on_the_grid() -> void:
	var scene: LevelScene = LevelGroup.scene_of(self)
	if scene == null:
		return
	var at: Vector3 = position
	if scene.snap > 0.0:
		at.x = snappedf(at.x, scene.snap)
		at.z = snappedf(at.z, scene.snap)
	if not at.is_equal_approx(position):
		position = at
	var turn: float = Level.turn_of(basis.orthonormalized())
	if scene.snap_turn > 0.0:
		turn = snappedf(turn, scene.snap_turn)
	var upright: Basis = Level.turned(turn) * Basis.from_scale(scale)
	if not upright.is_equal_approx(basis):
		basis = upright
	if get_parent() == scene:
		_keep_put(scene)


## Put it at `frame` as it is, off the grid (the level's scene places a piece
## of a folder in the level's space while it works the level out).
func move_to(frame: Transform3D) -> void:
	_snapping = true
	transform = frame
	_snapping = false


## Whether it stands on a floor: the editor then puts it on the floor under
## it (a keyboard dragged onto a stand sits on the stand).
func sits_on_floor() -> bool:
	return false


## Whether how it is built depends on other pieces (a hall leaves holes for
## the rooms on its walls): the editor then draws it again when they change.
func built_by_others() -> bool:
	return false


## Add something the piece is made of, at `at` in the piece's own space.
func add_part(part: Node3D, at: Vector3 = Vector3.ZERO) -> Node3D:
	part.position = at
	# What is solid is what the follow camera stays in front of.
	var solid: StaticBody3D = part as StaticBody3D
	if solid != null and blocks_view():
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	_parts.add_child(part)
	return part


## Whether its solid parts are what the camera stays in front of (a room's
## shell is; a rail or a table is not).
func blocks_view() -> bool:
	return true


## A point of the piece's own space, in the level's.
func out(point: Vector3) -> Vector3:
	return transform * point


## A box drawn for the editor: see-through, in `color`, its middle at `at`.
func ghost_box(size: Vector3, at: Vector3, color: Color = GHOST) -> MeshInstance3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var box: MeshInstance3D = Shapes.box(size, paint)
	add_part(box, at)
	return box


## Words standing over the piece in the editor.
func ghost_words(text: String, at: Vector3, color: Color = Color.WHITE) -> Label3D:
	var words: Label3D = Label3D.new()
	words.text = text
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	# A size in the world, not on the screen: from far away, with the whole
	# level in view, the words are small and do not cover it.
	words.pixel_size = WORDS
	words.modulate = color
	words.outline_size = 6
	add_part(words, at)
	return words


## An arrow on the floor for the editor, pointing the way the piece faces
## (its own -Z), `long` metres.
func ghost_arrow(long: float, color: Color = GHOST) -> void:
	ghost_box(Vector3(0.12, 0.04, long), Vector3(0.0, 0.03, -long * 0.5), color)
	ghost_box(Vector3(0.5, 0.04, 0.12), Vector3(0.0, 0.03, -long), color)


# --- what a kind fills in ---


func _build() -> void:
	pass


func _sketch() -> void:
	_build()


func _tell(_facts: LevelFacts) -> void:
	pass


func _check(_facts: LevelFacts) -> PackedStringArray:
	return PackedStringArray()


func _scaled(_by: Vector3) -> void:
	pass


## The editor's side, after the grid: where a kind keeps itself as it is
## moved by hand (iteration 18, package D: a studio's room slides along its
## front only; what stands against a wall goes flush to one it is near).
func _keep_put(_scene: LevelScene) -> void:
	pass


# --- its own ---


func _in_editor() -> bool:
	return sketching or Engine.is_editor_hint()


## In the editor, what it is drawn with is its own (each mesh's and word's
## owner is the piece), so that a click on any of it in the 3D view selects
## the piece: Godot's editor picks only nodes that have an owner (it makes no
## gizmo for the others, and a gizmo is what a click finds), and then selects
## the nearest of their owners that belongs to the scene. Owned by the piece
## and not by the scene, they are neither saved with the scene nor listed in
## its tree; and they are internal, so a duplicate of the piece (Ctrl+D) does
## not copy them. Not while the piece is itself the scene that is open (one
## of the shelf's): that would save them into it.
func _own_the_sketch() -> void:
	if not _in_editor() or _parts == null:
		return
	if Engine.is_editor_hint() and is_inside_tree() and get_tree().edited_scene_root == self:
		return
	for shape: Node in _parts.find_children("*", "GeometryInstance3D", true, false):
		if shape.has_meta(UNCLICKABLE) or shape.get_parent().has_meta(UNCLICKABLE):
			continue
		shape.owner = self
		(shape as Node3D).update_gizmos()


func _clear() -> void:
	if _parts != null:
		remove_child(_parts)
		_parts.queue_free()
	_parts = Node3D.new()
	_parts.name = "Parts"
	add_child(_parts, false, Node.INTERNAL_MODE_BACK)


## A number that changes when anything the piece holds does (where it is and
## how it is turned aside: its parts move with it).
func _state() -> int:
	return hash([LevelKinds.held_by(self), scale])
