extends TestCase
## The level kit in Godot's editor, after the user's first try of it
## (2026-11-29): no arrangement of pieces, however silly, keeps the editor's
## helpers from coming back (the editor froze for good, and had to be killed,
## on a stage over the whole dance floor: the crowd's plan looked for a spot
## for ever), and a click on any part of a piece in the 3D view selects that
## piece (it selected nothing). Here the editor's side runs in the game
## (`sketching`); what Godot's editor itself makes of it, gizmos and all, is
## `tools/level.sh editor-check`, which says how many pieces a click selects.

const STAGE_OVER_THE_FLOOR: String = "res://tests/data/levels/stage_over_the_floor.json"
const CLUB: String = "res://levels/shady_club.json"
const STARTER: String = "res://levels/starter.json"
const OUT: String = "res://.shots/tests/level_editor"
## However busy the machine, the helpers are back within this (milliseconds);
## they take a few hundredths of a second.
const LONGEST: int = 5000


func test_a_stage_over_the_whole_dance_floor_does_not_hang_the_helpers() -> void:
	# The arrangement that hung the editor, as data: no spot of the packed
	# floor is a metre off the stage.
	var started: int = Time.get_ticks_msec()
	var root: LevelScene = _drawing(Level.open(STAGE_OVER_THE_FLOOR))
	var took: int = Time.get_ticks_msec() - started
	check(took < LONGEST, "the helpers are drawn (%d ms)" % took)
	eq(root.dots, 120, "a dot for every guest, though there is no room for them")
	check(_says(root.problems, "have no room"), "and the level says so")
	root.queue_free()


func test_silly_arrangements_do_not_hang_the_helpers() -> void:
	var root: LevelScene = _drawing(Level.open(STARTER))
	var stage: PlatformPiece = root.get_node("stage")
	var zone: GuestsPiece = root.get_node("packed floor")
	var star: StarSpotPiece = root.get_node("star")
	var hall: HallPiece = root.get_node("hall")
	var silly: Array[Callable] = [
		func() -> void: star.radius = 30.0,
		func() -> void: star.radius = 0.9,
		func() -> void: _twin(root, star),
		func() -> void: root.guests = 1000,
		func() -> void: zone.position = stage.position,
		func() -> void: stage.position = Vector3(4000.0, 0.0, -3000.0),
		func() -> void: stage.size = Vector3(0.0, 1.0, 0.0),
		func() -> void: stage.size = Vector3(60.0, 1.0, 60.0),
		func() -> void: stage.position = Vector3.ZERO,
		func() -> void: root.get_node("spawn").position = Vector3(0.0, 0.0, 500.0),
		func() -> void: zone.size = Vector2.ZERO,
		func() -> void: hall.size = Vector3(1.0, 6.0, 1.0),
		func() -> void: hall.size = Vector3(3000.0, 6.0, 3000.0),
	]
	for index: int in silly.size():
		silly[index].call()
		var started: int = Time.get_ticks_msec()
		root.refresh()
		var took: int = Time.get_ticks_msec() - started
		check(took < LONGEST, "silly change %d: the helpers are back (%d ms)" % [index, took])
		if zone.size.x > 0.0:
			eq(root.dots, root.guests, "silly change %d: a dot for every guest" % index)
	check(LevelWay.too_big(root.facts), "a hall of three kilometres is not searched for a way")
	check(_says(root.problems, "too big"), "which the level says")
	# The game's own crowd, in a zone of no size where nobody may stand.
	var plan: GuestFloor = GuestFloor.new()
	root.facts.plan_into(plan)
	plan.floor_area = Rect2(0.0, 0.0, 0.0, 0.0)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	var started: int = Time.get_ticks_msec()
	eq(plan.spots(400, dice).size(), 400, "a crowd of 400 has its spots")
	check(Time.get_ticks_msec() - started < LONGEST, "and has them at once")
	root.queue_free()


func test_a_click_on_any_part_of_a_piece_selects_the_piece() -> void:
	var root: LevelScene = _drawing(Level.open(CLUB))
	var hall: HallPiece = root.get_node("hall")
	for piece: LevelPiece in root.pieces():
		var shapes: Array[Node] = piece.find_children("*", "GeometryInstance3D", true, false)
		var clicked: int = 0
		for shape: Node in shapes:
			var picked: Node = _picked(root, shape)
			if picked == null:
				continue
			eq(picked, piece, "a click on %s's %s selects it" % [piece.name, shape.name])
			clicked += 1
		var floor_too: int = 0 if piece != hall else 1
		eq(clicked + floor_too, shapes.size(), "any part of %s is clicked" % piece.name)
	# The hall's floor, under everything, is not the hall: its walls are.
	var ground: Node = null
	for shape: Node in hall.find_children("*", "MeshInstance3D", true, false):
		if shape.get_parent().has_meta(LevelPiece.UNCLICKABLE):
			ground = shape
	check(ground != null and _picked(root, ground) == null, "a click on the floor is not the hall")
	# A piece dropped onto another is what a click on it selects.
	var stray: LevelPiece = LevelKinds.make(&"wall")
	stray.sketching = true
	root.get_node("stage").add_child(stray)
	stray.owner = root
	var bit: Node = stray.find_children("*", "MeshInstance3D", true, false)[0]
	eq(_picked(root, bit), stray, "a piece inside another is selected, not the one it is in")
	root.queue_free()


func test_what_a_piece_is_drawn_with_is_never_saved_nor_copied() -> void:
	var root: LevelScene = _drawing(Level.open(CLUB))
	var scene: PackedScene = PackedScene.new()
	eq(scene.pack(root), OK, "the scene packs")
	var back: Node = scene.instantiate()
	eq(back.get_child_count(true), root.pieces().size(), "the pieces, and nothing drawn")
	for piece: Node in back.get_children(true):
		eq(piece.get_child_count(true), 0, "%s is saved without its sketch" % piece.name)
	back.free()
	DirAccess.make_dir_recursive_absolute(OUT)
	var path: String = OUT + "/club.tscn"
	eq(ResourceSaver.save(scene, path), OK, "and is written")
	var text: String = FileAccess.get_file_as_string(path)
	check(not text.contains("MeshInstance3D") and not text.contains("Parts"), "with no sketch in")
	# Ctrl+D copies a piece, not its sketch: the copy draws its own.
	var star: LevelPiece = root.get_node("star")
	var copy: LevelPiece = star.duplicate()
	eq(copy.get_child_count(true), 0, "a duplicate holds nothing of the original's sketch")
	copy.name = "star2"
	copy.sketching = true
	root.add_child(copy)
	copy.owner = root
	var drawn: Array[Node] = copy.find_children("*", "GeometryInstance3D", true, false)
	check(drawn.size() > 0, "it draws itself")
	for shape: Node in drawn:
		eq(_picked(root, shape), copy, "and a click on its sketch selects it")
	root.refresh()
	eq(root.problems.size(), 0, "two star spots at one place are all right")
	root.queue_free()


## What Godot's editor selects for a click on `shape`, as its source has it
## (4.7: `Node3DEditor::_request_gizmo`, `Node3DEditorViewport::_select_ray`
## and `_select_clicked`): only a node with an owner gets a gizmo, which is
## what a click finds; then the deepest node editable in the scene
## (`Node::get_deepest_editable_node`: up the owners, none of the level's an
## instance with its children editable, until one the scene owns), then up the
## parents to one the scene owns.
func _picked(root: Node, shape: Node) -> Node:
	if shape.owner == null:
		return null
	var node: Node = shape
	var item: Node = shape
	while item.owner != null and item.owner != root:
		node = item.owner
		item = item.owner
	while node != null and node != root.get_parent():
		if node.owner == root or node == root:
			return node
		node = node.get_parent()
	return null


## A copy of a piece at its place, as Ctrl+D makes it.
func _twin(root: LevelScene, piece: LevelPiece) -> void:
	var copy: LevelPiece = piece.duplicate()
	copy.name = String(piece.name) + "2"
	copy.sketching = true
	root.add_child(copy)
	copy.owner = root


## A level's scene in the tree, drawn as Godot's editor draws it.
func _drawing(level: Level) -> LevelScene:
	var root: LevelScene = LevelScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(level)
	root.refresh()
	return root


func _says(problems: PackedStringArray, what: String) -> bool:
	for problem: String in problems:
		if problem.contains(what):
			return true
	return false
