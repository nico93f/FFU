@tool
class_name LevelScene
extends Node3D
## A level as a scene in Godot's editor (iteration 10, the level kit): the
## root of the scene, with the level's pieces as its children (`LevelPiece`s
## of the kit's kinds, dragged in from `res://levels/kit/` and moved, turned
## and sized like any node). The scene is where a level is drawn; what the
## game loads is its data, a `.json` file beside the scene with the same
## name, written every time the scene is saved (and by the button in the
## inspector).
##
## While the scene is open the root draws what the pieces cannot say alone:
## a dot where each guest will stand (packed, loose, round a star's
## platform, in the lobby), the way on foot from where the player comes in
## to the laptop, and what is wrong (a yellow warning on the piece in the
## scene tree, all of them on the root). It keeps pieces on a grid (`snap`)
## and puts the ones that stand on floors (gear, the place to come in) on
## the floor under them.
##
## Run the scene itself (F6, "Run Current Scene") and the game starts in the
## level as it is drawn, saved or not: that is how to walk it.
##
## Since iteration 18's package E2 pieces may be in folders (`LevelGroup`,
## one level of them, under the top node): moved and turned as one, written
## flat (each piece where the world has it, `group` naming its folder) and
## made again from that (`_lay_out`). While the level is worked out, each
## piece of a folder stands in the level's space (`_flatten`), so that every
## kind reads its place as it always has.

const MAIN: String = "res://src/main.tscn"
## With this in the environment, a scene open in the editor says what it
## drew (`tools/level.sh editor-check`).
const REPORT: String = "LEVEL_KIT_REPORT"
## With this too, its studio piece's button "Open this studio" is pressed
## (package E2: `tools/level.sh editor-check` on a club's scene).
const PRESS_OPEN: String = "LEVEL_KIT_OPEN_STUDIO"
## When it says how many of its pieces a click in the 3D view can select
## (frames after it is opened: the editor gives what is drawn its gizmos a
## frame or two late).
const REPORT_CLICKS_AT: int = 30
## How long after the last change the helpers are drawn again, in seconds.
const SETTLES_AFTER: float = 0.35
## How often it looks whether anything changed (frames).
const LOOKS_EVERY: int = 6
## The colours of the guests' dots: packed, loose, round a star, the lobby.
const DOT_COLORS: Array[Color] = [
	Color(1.0, 0.3, 0.8), Color(0.3, 0.85, 1.0), Color(1.0, 0.8, 0.3), Color(1.0, 0.6, 0.35)
]
const WAY_COLOR: Color = Color(0.4, 1.0, 0.5)

## What the place is called (in the game's menus, one day).
@export var level_name: String = "My place"
## How many guests it starts with.
@export_range(0, 1000) var guests: int = 100
@export_group("While drawing")
## Pieces move on a grid this fine, in metres (0: no grid).
@export var snap: float = 0.5
## Pieces turn in steps of this many degrees (0: any turn). Rooms that open
## onto the hall (the studio, the lobby) want quarter turns.
@export var snap_turn: float = 15.0
## A dot where each guest will stand.
@export var show_guests: bool = true
## The way on foot from where the player comes in to the laptop.
@export var show_way: bool = true
## Write the level's data file now (it is also written whenever the scene
## is saved).
@export_tool_button("Save the level's data", "Save") var save_button: Callable = save_data
## What the level's file says at its top that this game does not know.
@export_storage var extra: Dictionary = {}

## What the game would know of the level as it is drawn, and what is wrong
## with it.
var facts: LevelFacts = null
var problems: PackedStringArray = PackedStringArray()
## Draw the helpers though the game is running (a test's way to see the
## editor's side). Set before it enters the tree.
var sketching: bool = false
## How long the run from the place to come in to the laptop is, in metres
## (0: there is no way).
var run_length: float = 0.0
## How many guests have a dot.
var dots: int = 0

var _helpers: Node3D = null
var _seen: int = 0
var _changed_for: float = -1.0
var _frames: int = 0


func _ready() -> void:
	if _in_editor():
		_look_again()
		return
	set_process(false)
	# Run as a scene of its own: the game, in this level.
	if get_tree().current_scene == self:
		walk()


func _process(delta: float) -> void:
	_frames += 1
	if _frames == REPORT_CLICKS_AT and Engine.is_editor_hint() and OS.has_environment(REPORT):
		_report_clicks()
		if OS.has_environment(PRESS_OPEN):
			_press_open()
	if _frames % LOOKS_EVERY == 0:
		var state: int = _state()
		if state != _seen:
			_seen = state
			_changed_for = 0.0
	if _changed_for >= 0.0:
		_changed_for += delta
		if _changed_for >= SETTLES_AFTER:
			_look_again()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		save_data()


func _get_configuration_warnings() -> PackedStringArray:
	return problems


## The level's pieces: its children that are pieces and the pieces in its
## folders, in their order.
func pieces() -> Array[LevelPiece]:
	var found: Array[LevelPiece] = []
	_gather(self, found)
	return found


## The level's folders (package E2), a folder in a folder too.
func folders() -> Array[LevelGroup]:
	var found: Array[LevelGroup] = []
	var under: Array[Node] = [self]
	while not under.is_empty():
		for child: Node in under.pop_front().get_children():
			if child is LevelGroup:
				found.append(child)
				under.append(child)
	return found


## The piece of the level called `called` (the first, if a folder has
## another of the name), or null.
func piece_named(called: String) -> LevelPiece:
	for piece: LevelPiece in pieces():
		if String(piece.name) == called:
			return piece
	return null


## Where a piece (or a folder) is in the level's space: its own place, in
## the folders it is in.
func frame_of(node: Node3D) -> Transform3D:
	var frame: Transform3D = node.transform
	var above: Node = node.get_parent()
	while above is LevelGroup:
		frame = (above as LevelGroup).transform * frame
		above = above.get_parent()
	return frame


## A piece as the level's data: where the level has it, and the folder it
## is in (package E2: `group`, after its fields). A piece under the top node
## is written exactly as before folders.
func data_of(piece: LevelPiece) -> Dictionary:
	var folder: LevelGroup = LevelGroup.folder_of(piece)
	if folder == null:
		return LevelKinds.data_of(piece)
	var data: Dictionary = LevelKinds.data_at(piece, frame_of(piece))
	data[LevelGroup.FIELD] = String(folder.name)
	return data


## The level as it is drawn.
func to_level() -> Level:
	var level: Level = Level.new()
	level.name = level_name
	level.guests = guests
	level.extra = extra.duplicate(true)
	for piece: LevelPiece in pieces():
		piece.fold_scale()
		level.pieces.append(data_of(piece))
	return level


## Draw a level: its pieces instead of whatever is here.
func from_level(level: Level) -> void:
	_put_away(false)
	level_name = level.name
	guests = level.guests
	extra = level.extra.duplicate(true)
	_lay_out(level)
	_seen = 0


## A scene for a level, ready to be packed and saved: a root called after
## the file, with the level's pieces under it (`root`: a scene of a sort of
## its own to fill, a studio's).
static func for_level(
	level: Level, called: String, grid: float = 0.5, root: LevelScene = null
) -> LevelScene:
	if root == null:
		root = LevelScene.new()
	root.name = called
	root.snap = grid
	root._lay_out(level)
	root.level_name = level.name
	root.guests = level.guests
	root.extra = level.extra.duplicate(true)
	return root


## A level's scene written to `where` for Godot's editor (never over one that
## is there), `root` freed. Returns what went wrong, or "".
static func write_scene(root: LevelScene, where: String) -> String:
	if FileAccess.file_exists(where):
		root.free()
		return "%s is there already: it is not written over" % where
	var packed: PackedScene = PackedScene.new()
	var result: int = packed.pack(root)
	root.free()
	if result != OK:
		return "could not pack the scene (%d)" % result
	DirAccess.make_dir_recursive_absolute(where.get_base_dir())
	result = ResourceSaver.save(packed, where)
	if result != OK:
		return "could not write %s (%d)" % [where, result]
	return ""


## Where the level's data is written: beside the scene, with its name.
func data_path() -> String:
	if scene_file_path.is_empty():
		return ""
	return scene_file_path.get_basename() + ".json"


## Write the level's data file. Returns where, or "" if the scene has not
## been saved yet (it has no place of its own).
func save_data() -> String:
	var where: String = data_path()
	if where.is_empty():
		print("level: save the scene first: its data goes beside it")
		return ""
	var level: Level = to_level()
	if not level.save(where):
		push_error("level: could not write %s" % where)
		return ""
	_look_again()
	print(
		(
			"level: %s written (%d pieces, %d guests)%s"
			% [
				where,
				level.pieces.size(),
				level.guests,
				"" if problems.is_empty() else ", with %d warnings" % problems.size()
			]
		)
	)
	for problem: String in problems:
		print("level:   %s" % problem)
	return where


## Work the level's facts out again, tell every piece what is wrong with it,
## and draw the helpers.
func refresh() -> void:
	_look_again()


func _in_editor() -> bool:
	return sketching or Engine.is_editor_hint()


## Whether the level drawn is a studio's (`StudioScene`).
func _is_studio() -> bool:
	return false


## What more it says of what it drew, for `tools/level.sh editor-check`.
func _said_more() -> String:
	return ""


## A number that changes when anything of the level does (a folder moved
## too: its pieces' places in the level do).
func _state() -> int:
	var all: Array = [level_name, guests, show_guests, show_way]
	for piece: LevelPiece in pieces():
		all.append(data_of(piece))
	return hash(all)


## The level's pieces under it, from its data: each in the folder its data
## names (`group`), the folder made where its first piece comes, at the
## middle of its pieces on the grid, unturned; the others under the top
## node, as before folders. A folder is never called as a piece under the
## top node is (it is called "NAME folder" then).
func _lay_out(level: Level) -> void:
	var made: Array[LevelPiece] = LevelKinds.pieces_of(level)
	var groups: PackedStringArray = PackedStringArray()
	var at_the_top: Dictionary[String, bool] = {}
	var middles: Dictionary[String, AABB] = {}
	for piece: LevelPiece in made:
		var group: Variant = piece.extra.get(LevelGroup.FIELD, "")
		var called: String = str(group) if group is String else ""
		if not called.is_empty():
			piece.extra.erase(LevelGroup.FIELD)
			var around: AABB = middles.get(called, AABB(piece.position, Vector3.ZERO))
			middles[called] = around.expand(piece.position)
		else:
			at_the_top[String(piece.name)] = true
		groups.append(called)
	var folders_made: Dictionary[String, LevelGroup] = {}
	var grid: float = snap if snap > 0.0 else 0.5
	for index: int in made.size():
		var piece: LevelPiece = made[index]
		piece.sketching = sketching
		var called: String = groups[index]
		if called.is_empty():
			add_child(piece)
			piece.owner = self
			continue
		if not folders_made.has(called):
			var folder: LevelGroup = LevelGroup.new()
			folder.name = called if not at_the_top.has(called) else "%s folder" % called
			var middle: Vector3 = middles[called].get_center()
			folder.position = Vector3(snappedf(middle.x, grid), 0.0, snappedf(middle.z, grid))
			add_child(folder, true)
			folder.owner = self
			folders_made[called] = folder
		var into: LevelGroup = folders_made[called]
		piece.transform = into.transform.affine_inverse() * piece.transform
		into.add_child(piece)
		piece.owner = self


## Its pieces and folders taken away: at once (`later`: at the frame's end,
## while the game it walks is made).
func _put_away(later: bool) -> void:
	for child: Node in get_children():
		if child is LevelPiece or child is LevelGroup:
			if later:
				child.queue_free()
			else:
				remove_child(child)
				child.queue_free()


static func _gather(under: Node, found: Array[LevelPiece]) -> void:
	for child: Node in under.get_children():
		if child is LevelPiece:
			found.append(child)
		elif child is LevelGroup:
			_gather(child, found)


## Each piece of a folder put where the level has it (its folders' place
## and turn taken in), as every kind reads its own place while the level is
## worked out; what it stood at in its folder kept, to put it back.
func _flatten(all: Array[LevelPiece]) -> Dictionary[LevelPiece, Array]:
	var held: Dictionary[LevelPiece, Array] = {}
	for piece: LevelPiece in all:
		if piece.get_parent() is LevelGroup:
			var frame: Transform3D = frame_of(piece)
			held[piece] = [piece.transform, frame]
			piece.move_to(frame)
	return held


## Each piece of a folder put back in it: where it stood, or (put on a floor
## meanwhile) where it was put, in its folder's space.
func _put_back(held: Dictionary[LevelPiece, Array]) -> void:
	for piece: LevelPiece in held:
		var was: Array = held[piece]
		if piece.transform == was[1]:
			piece.move_to(was[0])
		else:
			var folder: Node3D = piece.get_parent()
			piece.move_to(frame_of(folder).affine_inverse() * piece.transform)


## What folders leave unsaid: two pieces of one name (in two folders, which
## Godot allows), and a node that holds pieces but is no folder.
func _say_of_folders(all: Array[LevelPiece]) -> void:
	var named: Dictionary[String, bool] = {}
	for piece: LevelPiece in all:
		var called: String = String(piece.name)
		if named.has(called):
			var what: String = (
				"another piece is called %s too (in a folder): a level knows its pieces by name;"
				+ " rename one"
			)
			problems.append("%s: %s" % [called, what % called])
			var said: PackedStringArray = piece.problems.duplicate()
			said.append(what % called)
			piece.problems = said
		named[called] = true
	var under: Array[Node] = [self]
	under.append_array(folders())
	for holder: Node in under:
		for child: Node in holder.get_children():
			if child is LevelPiece or child is LevelGroup:
				continue
			for inside: Node in child.get_children():
				if inside is LevelPiece:
					problems.append(
						(
							(
								"%s holds pieces but is no folder: they are not part of the level"
								+ " (right-click it, Change Type, LevelGroup)"
							)
							% child.name
						)
					)
					break
	for folder: LevelGroup in folders():
		folder.update_configuration_warnings()


func _look_again() -> void:
	_changed_for = -1.0
	var all: Array[LevelPiece] = pieces()
	var held: Dictionary[LevelPiece, Array] = _flatten(all)
	facts = LevelFacts.from(all, level_name, guests, false, _is_studio())
	# What stands on a floor is put on the floor under it, and the facts are
	# worked out again with it there.
	var moved: bool = false
	for piece: LevelPiece in all:
		if piece.sits_on_floor():
			moved = _put_on_the_floor(piece) or moved
	if moved:
		facts = LevelFacts.from(all, level_name, guests, false, _is_studio())
	problems = facts.problems.duplicate()
	for piece: LevelPiece in all:
		# A piece dropped onto another is not one of the level's.
		for inside: Node in piece.get_children():
			if inside is LevelPiece:
				problems.append("%s: %s" % [inside.name, LevelPiece.INSIDE_ANOTHER])
				(inside as LevelPiece).update_configuration_warnings()
			elif inside is LevelGroup:
				problems.append("%s: %s" % [inside.name, LevelGroup.IN_A_PIECE])
	_say_of_folders(all)
	for piece: LevelPiece in all:
		piece.facts = facts
		if piece.built_by_others():
			piece.sketch()
	_draw_helpers()
	_put_back(held)
	_seen = _state()
	update_configuration_warnings()
	if Engine.is_editor_hint() and OS.has_environment(REPORT):
		_report(all)


## Say what was drawn, for `tools/level.sh editor-check`, which runs the
## editor with no window and has only words to go by.
func _report(all: Array[LevelPiece]) -> void:
	var drawn: int = 0
	var meshes: int = 0
	for piece: LevelPiece in all:
		var parts: int = piece.find_children("*", "MeshInstance3D", true, false).size()
		parts += piece.find_children("*", "Label3D", true, false).size()
		drawn += 1 if parts > 0 else 0
		meshes += parts
	var words: String = "level: drawn in the editor: %s, %d of %d pieces drawn (%d parts), "
	words += "%d dots, the run %d m, %d problems%s"
	print(
		(
			words
			% [
				level_name,
				drawn,
				all.size(),
				meshes,
				dots,
				roundi(run_length),
				problems.size(),
				_said_more()
			]
		)
	)
	for problem: String in problems:
		print("level:   %s" % problem)


## Say how many of the pieces a click in the 3D view can select: those with
## something drawn that the editor gave a gizmo (what a click finds) and that
## is the piece's own (`LevelPiece._own_the_sketch`).
func _report_clicks() -> void:
	var all: Array[LevelPiece] = pieces()
	var clickable: int = 0
	var not_clickable: PackedStringArray = PackedStringArray()
	for piece: LevelPiece in all:
		var found: bool = false
		for shape: Node in piece.find_children("*", "GeometryInstance3D", true, false):
			if shape.owner == piece and not (shape as Node3D).get_gizmos().is_empty():
				found = true
				break
		clickable += 1 if found else 0
		if not found:
			not_clickable.append(String(piece.name))
	print(
		(
			"level: in the editor, a click selects %d of %d pieces%s"
			% [
				clickable,
				all.size(),
				"" if not_clickable.is_empty() else " (not %s)" % ", ".join(not_clickable)
			]
		)
	)


## Press the studio piece's button "Open this studio", as the user would in
## the inspector, and say what it opened (`tools/level.sh editor-check` with
## `PRESS_OPEN`: the studio's scene says what it drew when the editor has
## opened it).
func _press_open() -> void:
	for piece: LevelPiece in pieces():
		var studio: StudioPiece = piece as StudioPiece
		if studio != null:
			print("level: in the editor, Open this studio opens %s" % studio.open_studio())
			return
	print("level: in the editor, no studio piece to press Open this studio on")


## A piece that stands on a floor is put on the floor under it. Returns
## whether it was moved.
func _put_on_the_floor(piece: LevelPiece) -> bool:
	var floor_there: float = facts.ground(piece.position.x, piece.position.z)
	if absf(piece.position.y - floor_there) <= 0.001:
		return false
	piece.position.y = floor_there
	return true


func _draw_helpers() -> void:
	if _helpers != null:
		remove_child(_helpers)
		_helpers.queue_free()
	_helpers = Node3D.new()
	_helpers.name = "Helpers"
	add_child(_helpers, false, Node.INTERNAL_MODE_BACK)
	dots = 0
	run_length = 0.0
	if facts.halls == 0:
		return
	if show_guests:
		_draw_guests()
	_draw_way()


## A dot for every guest, where the crowd's own plan would stand it.
func _draw_guests() -> void:
	var plan: GuestFloor = GuestFloor.new()
	facts.plan_into(plan)
	if not plan.floor_area.has_area() or guests <= 0:
		return
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 3
	var spots: Array[Vector3] = plan.spots(guests, dice, facts.stage)
	if plan.crowded > 0:
		(
			problems
			. append(
				(
					(
						"%d guests have no room where they are to stand (something stands over their zone):"
						% plan.crowded
					)
					+ " they are put anywhere in it"
				)
			)
		)
	var shares: Vector3i = plan.counts(guests)
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.2
	mesh.height = 0.06
	mesh.radial_segments = 8
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	mesh.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = spots.size()
	for index: int in spots.size():
		var spot: Vector3 = spots[index]
		var sort: int = 0
		if index >= shares.x + shares.y:
			sort = 3
		elif index >= shares.x:
			sort = 1
		elif not plan.floor_area.has_point(Vector2(spot.x, spot.z)):
			sort = 2
		var at: Vector3 = Vector3(spot.x, facts.ground(spot.x, spot.z) + 0.12, spot.z)
		many.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		many.set_instance_color(index, DOT_COLORS[sort])
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	_helpers.add_child(drawn)
	dots = spots.size()


## The way on foot from where the player comes in to where the laptop's
## player stands, and how long it is.
func _draw_way() -> void:
	if facts.spawns == 0 or not facts.markers.has("laptop"):
		return
	if LevelWay.too_big(facts):
		problems.append(
			"the hall is too big for the way to the laptop to be worked out (over 100 by 100 m)"
		)
		return
	var to: Vector4 = facts.markers["laptop"]
	var way: PackedVector3Array = LevelWay.between(facts, facts.spawn, Vector3(to.x, to.y, to.z))
	if way.is_empty():
		problems.append("no way on foot from where the player comes in to the laptop")
		return
	run_length = LevelWay.length(way)
	if not show_way:
		return
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = WAY_COLOR
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.14, 0.05, 0.14)
	mesh.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = way.size()
	for index: int in way.size():
		many.set_instance_transform(
			index, Transform3D(Basis.IDENTITY, way[index] + Vector3(0.0, 0.2, 0.0))
		)
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	_helpers.add_child(drawn)
	var words: Label3D = Label3D.new()
	words.text = "the run: %d m" % roundi(run_length)
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.pixel_size = LevelPiece.WORDS * 1.5
	words.modulate = WAY_COLOR
	words.outline_size = 6
	words.position = way[way.size() / 2] + Vector3(0.0, 1.2, 0.0)
	_helpers.add_child(words)


## The game, in the level as it is drawn here: what running the scene by
## itself does (F6 in the editor).
func walk() -> void:
	var level: Level = to_level()
	_put_away(true)
	var scene: PackedScene = load(MAIN)
	var game: Node = scene.instantiate()
	game.set(&"level", level)
	add_child(game)
