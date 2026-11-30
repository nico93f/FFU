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


## Random silly changes, as a user trying things might make them: moves near
## and kilometres off, sizes times nothing to sixty, scales, turns, copies,
## pieces taken away, counts times ten: such a run on the user's level found
## the hang (its 26th change). `LEVEL_FUZZ_SEED` and `LEVEL_FUZZ_ROUNDS` run
## others.
func test_random_silly_changes_never_hang_the_helpers() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	var seed_text: String = OS.get_environment("LEVEL_FUZZ_SEED")
	dice.seed = int(seed_text) if seed_text.is_valid_int() else 1
	var rounds_text: String = OS.get_environment("LEVEL_FUZZ_ROUNDS")
	var rounds: int = int(rounds_text) if rounds_text.is_valid_int() else 120
	var root: LevelScene = _drawing(Level.open(STARTER))
	var slowest: int = 0
	for round: int in rounds:
		if round % 40 == 39:
			root.from_level(Level.open(STARTER))
		var pieces: Array[LevelPiece] = root.pieces()
		if pieces.is_empty():
			root.from_level(Level.open(STARTER))
			continue
		var what: String = _silly(root, pieces[dice.randi_range(0, pieces.size() - 1)], dice)
		var started: int = Time.get_ticks_msec()
		root.refresh()
		var took: int = Time.get_ticks_msec() - started
		slowest = maxi(slowest, took)
		if took >= LONGEST:
			check(false, "change %d (%s): the helpers took %d ms" % [round, what, took])
	check(slowest < LONGEST, "%d silly changes, the slowest drawn in %d ms" % [rounds, slowest])
	root.queue_free()


## A studio's scene (iteration 18, package B): its stand-ins, its cables'
## ways (`CableWay`, a search over the floor) and the club's studio piece
## drawing the studio it opens onto come back whatever is done to them.
func test_silly_studio_arrangements_do_not_hang_the_helpers() -> void:
	var root: StudioScene = _drawing_studio(Level.studio_named(Level.STUDIO))
	eq(root.cable_ways.size(), 5, "the five cables' ways drawn")
	eq(root.lost, 0, "each found")
	eq(root.problems, PackedStringArray(), "nothing wrong with today's studio")
	var synth: LevelPiece = root.get_node("synth 1")
	var lug: EasyMachinePiece = root.get_node("lug")
	var shelves: LibraryPiece = root.get_node("shelves left")
	var room: StudioRoomPiece = root.get_node("room")
	var window: WindowPiece = root.get_node("window left")
	var panels: FurniturePiece = root.get_node("cloth panels")
	var silly: Array[Callable] = [
		# Package D: the room's size, its slide, its windows, its panels.
		func() -> void: room.size = Vector3(0.0, 0.0, 0.0),
		func() -> void: room.size = Vector3(1000.0, 1000.0, 1000.0),
		func() -> void: room.size = Vector3(-5.0, INF, NAN),
		func() -> void: room.size = Vector3(3.0, 2.6, 3.0),
		func() -> void: room.position = Vector3(-400.0, 0.0, 0.0),
		func() -> void: room.size = StudioBox.TODAY,
		func() -> void: window.width = 1000.0,
		func() -> void: window.position = Vector3(0.0, 0.0, 0.43),
		func() -> void: window.position = Vector3(0.0, 0.0, 5.0),
		func() -> void: window.top = -3.0,
		func() -> void: _many_windows(root),
		func() -> void: panels.size = Vector3(5000.0, 5000.0, 5000.0),
		func() -> void: room.lamps = "none",
		func() -> void: room.walls = "brick",
		func() -> void: room.flooring = "tiles",
		func() -> void: lug.into = "lug",
		func() -> void: lug.into = "drum machine",
		func() -> void: lug.into = "nothing at all",
		func() -> void: lug.position = Vector3(5.9, 0.0, 10.7),
		func() -> void: synth.position = Vector3(4000.0, 0.0, -3000.0),
		func() -> void: shelves.length = 1000.0,
		func() -> void: shelves.genres = "",
		func() -> void: _all_at_one_place(root),
		func() -> void: _a_wall_across(root),
		func() -> void: _ten_synthesizers(root),
		func() -> void: (root.get_node("room") as LevelPiece).position = Vector3(50.0, 0.0, 50.0),
		func() -> void: _take_away(root, "room"),
		func() -> void: _take_away(root, "drum machine"),
		# Package E1: the walks from the door (`StudioWalk`) and the air round
		# each instrument (`StudioAir`) on the biggest floor, through a doorway
		# with a table across it, round a synthesizer off the grid's turns, and
		# with every player boxed in.
		func() -> void: _biggest_room_full(root),
		func() -> void: _in_the_doorway(root),
		func() -> void: synth.rotation.y = 0.37,
		func() -> void: _a_wall_across(root),
	]
	for index: int in silly.size():
		silly[index].call()
		var started: int = Time.get_ticks_msec()
		root.refresh()
		var took: int = Time.get_ticks_msec() - started
		check(
			took < LONGEST, "silly studio change %d: the helpers are back (%d ms)" % [index, took]
		)
		check(
			root.walks == null or root.walks.looked <= StudioWalk.MOST_SQUARES,
			"silly studio change %d: the walks looked at no more than their squares" % index
		)
	check(root.lost > 0 or root.cable_ways.size() < 5, "cables with no way are said")
	# And at random, as a user trying things might.
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 2
	root.from_level(Level.studio_named(Level.STUDIO))
	var slowest: int = 0
	for round: int in 60:
		var pieces: Array[LevelPiece] = root.pieces()
		if pieces.is_empty():
			root.from_level(Level.studio_named(Level.STUDIO))
			continue
		var what: String = _silly(root, pieces[dice.randi_range(0, pieces.size() - 1)], dice)
		var started: int = Time.get_ticks_msec()
		root.refresh()
		var took: int = Time.get_ticks_msec() - started
		slowest = maxi(slowest, took)
		if took >= LONGEST:
			check(false, "studio change %d (%s): the helpers took %d ms" % [round, what, took])
	check(slowest < LONGEST, "60 silly changes to a studio, the slowest in %d ms" % slowest)
	root.queue_free()
	# The club's studio piece, opening onto studios there are and are not.
	var club: LevelScene = _drawing(Level.open(CLUB))
	var studio: StudioPiece = club.get_node("studio")
	for opens_onto: String in [
		"no_such_studio",
		"",
		"res://tests/data/studios/rearranged.json",
		"res://tests/data/studios/big.json",
		"bedroom",
		"loft",
		"studio"
	]:
		studio.room = opens_onto
		var started: int = Time.get_ticks_msec()
		studio.sketch()
		club.refresh()
		var took: int = Time.get_ticks_msec() - started
		check(took < LONGEST, "the club draws studio %s (%d ms)" % [opens_onto, took])
	club.queue_free()


## Folders (iteration 18's package E2), however silly, in a club and in a
## studio: the helpers come back, and no piece is lost from the level's file
## but those put where a level has none (in a folder inside a piece, in a
## node that is no folder), which the level says. Each is written and made
## again from its file the same (but the one dragged kilometres off, past
## where a place is held to a tenth of a millimetre).
func test_silly_folders_do_not_hang_the_helpers_nor_lose_a_piece() -> void:
	# Each: what it does, in words, whether it comes back the same text, and
	# what the level says of it.
	var silly: Array[Array] = [
		[_folder_of_everything, "a folder of every piece", true, ""],
		[_empty_folder, "an empty folder", true, ""],
		[_out_of_its_folder, "a piece moved out of its turned folder", true, ""],
		[_folder_named_like_a_piece, "folders named like pieces", true, ""],
		[_folder_in_a_folder, "a folder in a folder", true, ""],
		[_one_name_in_two_folders, "one name in two folders", true, "another piece is called"],
		[_folder_dragged_off, "a folder dragged off, turned and squashed", false, ""],
		[_folder_in_a_piece, "a folder inside a piece", true, "not part of the level"],
		[_pieces_in_a_plain_node, "pieces in a node that is no folder", true, "no folder"],
	]
	for level: Level in [Level.open(STARTER), Level.studio_named(Level.STUDIO)]:
		var root: LevelScene = _drawing_studio(level) if level.is_studio() else _drawing(level)
		var count: int = root.pieces().size()
		for arrangement: Array in silly:
			root.from_level(level)
			var taken: int = (arrangement[0] as Callable).call(root)
			var what: String = "%s, %s" % [level.name, arrangement[1]]
			var started: int = Time.get_ticks_msec()
			root.refresh()
			var took: int = Time.get_ticks_msec() - started
			check(took < LONGEST, "%s: the helpers are back (%d ms)" % [what, took])
			var saved: Level = root.to_level()
			eq(saved.pieces.size(), count - taken, "%s: every piece written" % what)
			if not str(arrangement[3]).is_empty():
				check(_says(root.problems, arrangement[3]), "%s: said" % what)
			var again: LevelScene = LevelScene.for_level(saved, "again")
			eq(again.pieces().size(), saved.pieces.size(), "%s: made again" % what)
			if arrangement[2]:
				eq(again.to_level().to_text(), saved.to_text(), "%s: the same" % what)
			again.free()
		root.queue_free()
	# A file whose folder is called as a piece under the top node: the folder
	# gives way, the piece keeps its name.
	var clash: Level = Level.open(STARTER)
	var called: String = clash.pieces[0][Level.NAME]
	clash.pieces[1][LevelGroup.FIELD] = called
	var drawn: LevelScene = LevelScene.for_level(clash, "clash")
	eq(drawn.pieces().size(), clash.pieces.size(), "a folder called as a piece loses nothing")
	eq(String(drawn.pieces()[0].name), called, "the piece keeps its name")
	eq(String(drawn.folders()[0].name), "%s folder" % called, "the folder gives way")
	drawn.free()


func test_a_click_on_any_part_of_a_studio_s_piece_selects_it() -> void:
	var root: StudioScene = _drawing_studio(Level.studio_named(Level.STUDIO))
	for piece: LevelPiece in root.pieces():
		var shapes: Array[Node] = piece.find_children("*", "GeometryInstance3D", true, false)
		check(not shapes.is_empty(), "%s is drawn" % piece.name)
		var clicked: int = 0
		var floors: int = 0
		for shape: Node in shapes:
			var parent: Node = shape.get_parent()
			if shape.has_meta(LevelPiece.UNCLICKABLE) or parent.has_meta(LevelPiece.UNCLICKABLE):
				floors += 1
				continue
			eq(
				_picked(root, shape),
				piece,
				"a click on %s's %s selects it" % [piece.name, shape.name]
			)
			clicked += 1
		eq(clicked + floors, shapes.size(), "any part of %s is clicked" % piece.name)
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
		# A floor under everything is not what a click finds (the hall's, and
		# since iteration 18's package B the studio's, drawn by its piece).
		var floors: int = 0
		for shape: Node in shapes:
			var parent: Node = shape.get_parent()
			if shape.has_meta(LevelPiece.UNCLICKABLE) or parent.has_meta(LevelPiece.UNCLICKABLE):
				floors += 1
		eq(clicked + floors, shapes.size(), "any part of %s is clicked" % piece.name)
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


func test_a_piece_scaled_through_nothing_is_not_mirrored() -> void:
	var root: LevelScene = _drawing(Level.open(STARTER))
	var stage: PlatformPiece = root.get_node("stage")
	stage.rotation.y = deg_to_rad(90.0)
	# The scale tool dragged past the piece's middle: a scale below nothing.
	stage.scale = Vector3(-2.0, 1.0, 1.0)
	root.to_level()
	check(stage.size.is_equal_approx(Vector3(28.0, 1.0, 5.0)), "its size is %s" % stage.size)
	check(stage.basis.is_equal_approx(Level.turned(Level.turn_of(stage.basis))), "only turned")
	near(stage.basis.determinant(), 1.0, 0.0001, "never mirrored")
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


## One silly change to `piece`, at random; what it was, in words.
func _silly(root: LevelScene, piece: LevelPiece, dice: RandomNumberGenerator) -> String:
	var called: String = String(piece.name)
	var what: String = ""
	match dice.randi_range(0, 8):
		0:
			piece.position = Vector3(
				dice.randf_range(-15.0, 15.0), 0.0, dice.randf_range(-12.0, 12.0)
			)
			what = "%s moved to %s" % [called, piece.position]
		1:
			piece.position = Vector3(
				dice.randf_range(-3000.0, 3000.0), 0.0, dice.randf_range(-3000.0, 3000.0)
			)
			what = "%s dragged off to %s" % [called, piece.position]
		2:
			_twin(root, piece)
			what = "%s copied" % called
		3:
			root.remove_child(piece)
			piece.free()
			what = "%s taken away" % called
		4, 5:
			var by: float = [0.0, 0.01, 0.5, 2.0, 10.0, 60.0][dice.randi_range(0, 5)]
			for field: String in LevelKinds.fields_of(piece):
				var value: Variant = piece.get(field)
				if value is Vector3 or value is Vector2 or value is float:
					piece.set(field, value * by)
					what = "%s's %s times %s" % [called, field, by]
					break
		6:
			piece.rotation.y = dice.randf_range(-PI, PI)
			what = "%s turned" % called
		7:
			piece.scale = Vector3(
				[0.01, 1.0, 5.0, 50.0][dice.randi_range(0, 3)],
				[1.0, 5.0][dice.randi_range(0, 1)],
				[0.01, 1.0, 5.0, 50.0][dice.randi_range(0, 3)]
			)
			what = "%s scaled by %s" % [called, piece.scale]
		8:
			for field: String in LevelKinds.fields_of(piece):
				var value: Variant = piece.get(field)
				if value is int or value is Vector2i:
					piece.set(field, value * [0, 3, 10][dice.randi_range(0, 2)])
					what = "%s's %s now %s" % [called, field, piece.get(field)]
					break
	if what.is_empty():
		root.guests = [0, 1, 50, 400, 1000][dice.randi_range(0, 4)]
		what = "%d guests" % root.guests
	return what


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


## A studio's scene in the tree, drawn as Godot's editor draws it.
func _drawing_studio(level: Level) -> StudioScene:
	var root: StudioScene = StudioScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(level)
	root.refresh()
	return root


func _all_at_one_place(root: LevelScene) -> void:
	for piece: LevelPiece in root.pieces():
		piece.position = Vector3(1.0, 0.0, 5.0)


## A wall of tables right across the room: no cable gets past.
func _a_wall_across(root: LevelScene) -> void:
	for index: int in 9:
		var table: FurniturePiece = LevelKinds.make(&"furniture") as FurniturePiece
		table.what = "table"
		table.size = Vector3(1.5, 0.76, 0.6)
		table.name = "wall table %d" % index
		table.position = Vector3(-6.0 + index * 1.5, 0.0, 5.0)
		table.sketching = true
		root.add_child(table)
		table.owner = root


## Forty windows on top of each other and all round (package D).
func _many_windows(root: LevelScene) -> void:
	for index: int in 40:
		var window: LevelPiece = LevelKinds.make(&"window")
		window.name = "more window %d" % index
		window.position = Vector3(-6.0 + index * 0.3, 0.0, [0.43, 10.8, 5.0][index % 3])
		window.sketching = true
		root.add_child(window)
		window.owner = root


func _ten_synthesizers(root: LevelScene) -> void:
	for index: int in 10:
		var synth: LevelPiece = LevelKinds.make(&"synth")
		synth.name = "more synth %d" % index
		synth.position = Vector3(-5.0 + index, 0.0, 9.5)
		synth.sketching = true
		root.add_child(synth)
		synth.owner = root


## The biggest room a studio may be, a room put back where it can be, and
## pieces all over its floor (package E1: the walks' most squares).
func _biggest_room_full(root: LevelScene) -> void:
	var room: StudioRoomPiece = LevelKinds.make(&"studio_room") as StudioRoomPiece
	room.name = "big room"
	room.size = StudioBox.MOST
	room.sketching = true
	root.add_child(room)
	room.owner = root
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 5
	for piece: LevelPiece in root.pieces():
		if not (piece is StudioRoomPiece):
			piece.position = Vector3(dice.randf_range(-9.5, 9.5), 0.0, dice.randf_range(0.5, 20.0))
			piece.rotation.y = dice.randf_range(-PI, PI)


## A table right across the doorway: nobody gets in (package E1).
func _in_the_doorway(root: LevelScene) -> void:
	var table: FurniturePiece = LevelKinds.make(&"furniture") as FurniturePiece
	table.what = "table"
	table.size = Vector3(2.5, 0.76, 0.6)
	table.name = "door table"
	table.position = Vector3(0.0, 0.0, 0.8)
	table.sketching = true
	root.add_child(table)
	table.owner = root


## A folder (package E2) under `under` (the level's top node if none).
func _folder(root: LevelScene, called: String, under: Node = null) -> LevelGroup:
	var folder: LevelGroup = LevelGroup.new()
	folder.name = called
	(root if under == null else under).add_child(folder)
	folder.owner = root
	return folder


## A piece put in a folder, where it stands, as the Scene panel does.
func _into(holder: Node3D, piece: LevelPiece, root: LevelScene) -> void:
	piece.reparent(holder)
	piece.owner = root


# The silly folders: each returns how many pieces it put where a level has
# none.


func _folder_of_everything(root: LevelScene) -> int:
	var folder: LevelGroup = _folder(root, "everything")
	for piece: LevelPiece in root.pieces():
		_into(folder, piece, root)
	folder.position = Vector3(3.0, 0.0, -2.0)
	return 0


func _empty_folder(root: LevelScene) -> int:
	_folder(root, "nothing")
	return 0


func _out_of_its_folder(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	var folder: LevelGroup = _folder(root, "some")
	for piece: LevelPiece in all.slice(0, 4):
		_into(folder, piece, root)
	folder.rotation.y = 0.5
	all[1].reparent(root)
	all[1].owner = root
	return 0


func _folder_named_like_a_piece(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	var folder: LevelGroup = _folder(root, "x")
	_into(folder, all[1], root)
	folder.name = all[1].name
	# Called as a piece under the top node: Godot gives it another name.
	var other: LevelGroup = _folder(root, "y")
	_into(other, all[3], root)
	other.name = all[0].name
	return 0


func _folder_in_a_folder(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	var outer: LevelGroup = _folder(root, "outer")
	var inner: LevelGroup = _folder(root, "inner", outer)
	_into(inner, all[2], root)
	_into(outer, all[3], root)
	inner.position = Vector3(1.0, 0.0, 1.0)
	outer.rotation.y = PI / 2.0
	return 0


func _one_name_in_two_folders(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	_into(_folder(root, "a"), all[1], root)
	_into(_folder(root, "b"), all[2], root)
	all[2].name = all[1].name
	return 0


func _folder_dragged_off(root: LevelScene) -> int:
	var folder: LevelGroup = _folder(root, "off")
	for piece: LevelPiece in root.pieces().slice(0, 6):
		_into(folder, piece, root)
	folder.position = Vector3(4000.0, 0.0, -3000.0)
	folder.rotation.y = 0.37
	folder.scale = Vector3(0.01, 1.0, 0.01)
	return 0


func _folder_in_a_piece(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	var folder: LevelGroup = _folder(root, "lost", all[0])
	_into(folder, all[1], root)
	_into(folder, all[2], root)
	return 2


func _pieces_in_a_plain_node(root: LevelScene) -> int:
	var all: Array[LevelPiece] = root.pieces()
	var plain: Node3D = Node3D.new()
	plain.name = "plain"
	root.add_child(plain)
	plain.owner = root
	_into(plain, all[1], root)
	_into(plain, all[2], root)
	return 2


func _take_away(root: LevelScene, called: String) -> void:
	var piece: Node = root.get_node_or_null(called)
	if piece != null:
		root.remove_child(piece)
		piece.free()


func _says(problems: PackedStringArray, what: String) -> bool:
	for problem: String in problems:
		if problem.contains(what):
			return true
	return false
