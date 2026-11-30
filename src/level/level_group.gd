@tool
class_name LevelGroup
extends Node3D
## A folder of a level's pieces (iteration 18, package E2), in Godot's
## editor: a node under the level's top node that holds pieces, so that what
## belongs together moves together (a stage with its gear, its sides and its
## ramps; a row of synthesizers). Move or turn the folder and everything in
## it goes along. It is not a piece: the level's file has no folders, only
## its pieces, each where the world has it, with a `group` field naming its
## folder (`FIELD`); `tools/level.sh scene` makes the folders again from that.
## The game never sees one.
##
## Make one in the Scene panel: select the pieces (Shift-click their names),
## right-click one, Reparent to New Node, and choose LevelGroup. One level of
## folders: a folder put in a folder is saved as part of the outer one.
##
## In the editor it keeps to its level's grid as a piece does, and stays
## upright and unscaled (a folder only moves and turns: its pieces keep their
## own sizes).

## The field of a piece's data that names its folder.
const FIELD: String = "group"
## What a folder says that is not where a folder works.
const IN_A_PIECE: String = (
	"it is inside a piece: drag it onto the level's top node,"
	+ " or its pieces are not part of the level"
)
const IN_A_FOLDER: String = "a folder in a folder: its pieces are saved as the outer folder's"
const EMPTY: String = "it holds no pieces: an empty folder is not in the level's file"

## In the editor: it has been put where its scene has it, and from now on a
## move is the user's, to be kept on the grid; and the guard while it is.
var _placed: bool = false
var _snapping: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		set_notify_local_transform(true)
		_placed = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and _placed and not _snapping:
		_snapping = true
		keep_on_the_grid()
		_snapping = false


func _get_configuration_warnings() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if get_parent() is LevelPiece:
		found.append(IN_A_PIECE)
	elif get_parent() is LevelGroup:
		found.append(IN_A_FOLDER)
	if not holds_pieces():
		found.append(EMPTY)
	return found


## Keep it on its level's grid (`LevelScene.snap`, `snap_turn`), upright and
## unscaled: its place across and along, how it is turned about the
## vertical.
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
	var upright: Basis = Level.turned(turn)
	if not upright.is_equal_approx(basis):
		basis = upright


## Whether any piece is in it (or in a folder in it).
func holds_pieces() -> bool:
	for child: Node in get_children():
		if child is LevelPiece:
			return true
		if child is LevelGroup and (child as LevelGroup).holds_pieces():
			return true
	return false


## The level's scene a node is part of: its parent, up through any folders
## (null: it is in none, or inside a piece).
static func scene_of(node: Node) -> LevelScene:
	var above: Node = node.get_parent()
	while above is LevelGroup:
		above = above.get_parent()
	return above as LevelScene


## The folder a node is saved in: the outermost folder it is in under its
## level's top node (null: none).
static func folder_of(node: Node) -> LevelGroup:
	var found: LevelGroup = null
	var above: Node = node.get_parent()
	while above is LevelGroup:
		found = above
		above = above.get_parent()
	return found
