extends TestCase
## Iteration 18's package E2, the level editor's three helpers, with the
## editor's side run in the game (`sketching`, as `test_level_editor.gd`
## does; what Godot's editor itself makes of them is `tools/level.sh
## editor-check`): folders (`LevelGroup`) that move and turn what they hold
## as one, written flat and made again; an easy machine's Into and the club's
## studio piece's Room chosen from lists; the button "Open this studio". And
## a level without folders written byte for byte as before.

const PLAYGROUND: String = "res://levels/playground.json"
const LEVELS: PackedStringArray = [
	"res://levels/playground.json",
	"res://levels/shady_club.json",
	"res://levels/starter.json",
	"res://levels/studios/studio.json",
	"res://levels/studios/bedroom.json",
	"res://levels/studios/loft.json",
	"res://tests/data/studios/rearranged.json",
	"res://tests/data/studios/big.json",
	"res://tests/data/studios/boxed_in.json",
	"res://tests/data/studios/against_the_wall.json",
]
## A copy of the user's own club (read from the play copy, never written).
const MY_CLUB: String = "res://tests/data/levels/my_club.json"
const REARRANGED: String = "res://tests/data/studios/rearranged.json"
const OUT: String = "res://.shots/tests/level_folders"
## The playground's stage, as the user would put it in a folder: the stand,
## its ramps, the equalizer behind it, its gear and its two sides.
const STAGE: PackedStringArray = [
	"stand",
	"middle ramp",
	"left ramp",
	"right ramp",
	"equalizer",
	"booth",
	"laptop",
	"rack",
	"left drums",
	"left keys",
	"left synth",
	"left bass",
	"left lead",
	"left drums 2",
	"right drums",
	"right keys",
	"right synth",
	"right bass",
	"right lead",
	"right drums 2",
	"left side",
	"right side",
]


func test_a_level_without_folders_is_written_as_before() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for path: String in LEVELS:
		var text: String = FileAccess.get_file_as_string(path)
		var level: Level = Level.open(path)
		var root: LevelScene = (
			StudioScene.for_studio(level, "again")
			if level.is_studio()
			else LevelScene.for_level(level, "again")
		)
		eq(root.folders().size(), 0, "%s has no folders" % path)
		eq(root.to_level().to_text(), text, "%s comes back from its scene byte for byte" % path)
		root.free()
	# The user's club: what its scene writes is what the kit wrote before
	# folders (it is opened by the editor, and saved, as before).
	var mine: Level = Level.open(MY_CLUB)
	var tidy: Level = Level.new()
	tidy.name = mine.name
	tidy.guests = mine.guests
	tidy.extra = mine.extra
	for piece: LevelPiece in LevelKinds.pieces_of(mine):
		tidy.pieces.append(LevelKinds.data_of(piece))
		piece.free()
	var club: LevelScene = LevelScene.for_level(mine, "my_club")
	eq(club.folders().size(), 0, "the user's club has no folders")
	eq(club.to_level().to_text(), tidy.to_text(), "the user's club is written as before")
	var file: String = "%s/my_club_%d.tscn" % [OUT, OS.get_process_id()]
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	eq(LevelScene.write_scene(club, file), "", "its scene is written")
	var opened: LevelScene = (load(file) as PackedScene).instantiate() as LevelScene
	eq(opened.to_level().to_text(), tidy.to_text(), "and read back the same")
	opened.free()


## The user's first try (`docs/specs/22-levels-you-build.md`, section 8): the
## stage's platform moved 12 m from its instruments, which stayed behind. In
## a folder they go along, and turn along, and are written flat.
func test_the_stage_in_a_folder_moves_as_one_and_is_written_flat() -> void:
	var root: LevelScene = _drawing(Level.open(PLAYGROUND))
	var before: Dictionary[String, Dictionary] = _by_name(root.to_level())
	var locals: Dictionary[String, Transform3D] = {}
	# As the editor does it: the pieces selected, Reparent to New Node,
	# LevelGroup (a folder at the level's origin, where the first of them was
	# in the Scene panel, each piece kept where it is).
	var folder: LevelGroup = LevelGroup.new()
	folder.name = "stage"
	root.add_child(folder)
	folder.owner = root
	root.move_child(folder, root.piece_named(STAGE[0]).get_index())
	for called: String in STAGE:
		var piece: LevelPiece = root.piece_named(called)
		check(piece != null, "the playground has %s" % called)
		piece.reparent(folder)
		piece.owner = root
		locals[called] = piece.transform
	root.refresh()
	eq(root.pieces().size(), before.size(), "every piece is still the level's")
	var placed: Level = root.to_level()
	for data: Dictionary in placed.pieces:
		var called: String = data[Level.NAME]
		var flat: Dictionary = data.duplicate()
		eq(
			flat.get(LevelGroup.FIELD, ""),
			"stage" if called in STAGE else "",
			"%s's folder" % called
		)
		flat.erase(LevelGroup.FIELD)
		eq(Level.line(flat), Level.line(before[called]), "%s is where it was" % called)
	eq(placed.pieces[4][Level.NAME], STAGE[0], "the folder's pieces written where it is")
	# Moved 6 m forward: the stand, its ramps, gear and sides go along.
	folder.position = Vector3(0.0, 0.0, 6.0)
	root.refresh()
	near(root.facts.ground(0.0, -13.5), 1.3, 0.0001, "the stand is 6 m forward")
	near(root.facts.ground(0.0, -23.0), 0.0, 0.0001, "and no longer at the back")
	var moved: Level = root.to_level()
	for data: Dictionary in moved.pieces:
		var called: String = data[Level.NAME]
		var was: Dictionary = before[called]
		var shift: Vector3 = Vector3(0.0, 0.0, 6.0) if called in STAGE else Vector3.ZERO
		var at: Vector3 = _at(data) - _at(was)
		check(at.is_equal_approx(shift), "%s moved by %s (%s)" % [called, shift, at])
		eq(data.get(Level.TURN, 0.0), was.get(Level.TURN, 0.0), "%s turned as it was" % called)
		if called in STAGE:
			eq(
				root.piece_named(called).transform,
				locals[called],
				"%s is as it was in its folder" % called
			)
	near(_at(_named(moved, "left keys")).y, 1.3, 0.0001, "the gear stays up on the stand")
	# Written flat, and made a folder again.
	var text: String = moved.to_text()
	var again: LevelScene = LevelScene.for_level(Level.from_text(text), "again")
	eq(again.folders().size(), 1, "one folder comes back")
	var stage: LevelGroup = again.folders()[0]
	eq(String(stage.name), "stage", "called as it was")
	eq(stage.get_child_count(), STAGE.size(), "holding the stage's pieces")
	check(
		stage.position.is_equal_approx(Vector3(0.0, 0.0, -13.5)),
		"at their middle (%s)" % stage.position
	)
	eq(again.to_level().to_text(), text, "and written the same again")
	# Through the scene's file, as `tools/level.sh scene` writes it.
	DirAccess.make_dir_recursive_absolute(OUT)
	var file: String = "%s/stage_in_a_folder_%d.tscn" % [OUT, OS.get_process_id()]
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	eq(LevelScene.write_scene(again, file), "", "its scene is written")
	var opened: LevelScene = (load(file) as PackedScene).instantiate() as LevelScene
	eq(opened.folders().size(), 1, "with its folder")
	eq(opened.to_level().to_text(), text, "and read back the same")
	opened.free()
	# Turned half round about its middle: everything in it turns along.
	root.free()
	root = _drawing(Level.from_text(text))
	stage = root.folders()[0]
	stage.basis = Level.turned(180.0)
	root.refresh()
	var turned: Level = root.to_level()
	for index: int in turned.pieces.size():
		var data: Dictionary = turned.pieces[index]
		var called: String = data[Level.NAME]
		eq(called, moved.pieces[index][Level.NAME], "%s written in its place" % called)
		if not called in STAGE:
			eq(Level.line(data), Level.line(moved.pieces[index]), "%s stays" % called)
			continue
		var was: Vector3 = _at(moved.pieces[index])
		var mirrored: Vector3 = Vector3(-was.x, was.y, 2.0 * -13.5 - was.z)
		check(_at(data).is_equal_approx(mirrored), "%s turned round the middle" % called)
		var turn: float = wrapf(
			float(moved.pieces[index].get(Level.TURN, 0.0)) + 180.0, -180.0, 180.0
		)
		near(
			wrapf(float(data.get(Level.TURN, 0.0)) - turn, -180.0, 180.0),
			0.0,
			0.01,
			"%s turned" % called
		)
	root.queue_free()


## A studio's row of synthesizers in a folder, moved 30 cm back from the
## glass: their places, the cables into them and the walks to them follow.
func test_a_row_of_synthesizers_in_a_folder_moves_with_its_cables() -> void:
	var root: StudioScene = _drawing_studio(Level.studio_named(Level.STUDIO))
	var before: Dictionary[String, Vector3] = {}
	var row: LevelGroup = LevelGroup.new()
	row.name = "synthesizers"
	root.add_child(row)
	row.owner = root
	for index: int in range(1, 5):
		var synth: LevelPiece = root.piece_named("synth %d" % index)
		before[String(synth.name)] = root.facts.studio.named(String(synth.name)).frame.origin
		synth.reparent(row)
		synth.owner = root
	var helped: int = root.helped
	var cable: PackedVector3Array = root.cable_ways["chord bar"]
	var was: Vector3 = cable[cable.size() - 1]
	row.position = Vector3(0.0, 0.0, 0.3)
	root.refresh()
	for called: String in before:
		var now: Vector3 = root.facts.studio.named(called).frame.origin
		check(
			now.is_equal_approx(before[called] + Vector3(0.0, 0.0, 0.3)), "%s 30 cm back" % called
		)
	eq(root.helped, helped + 1, "the walks and airs worked out again")
	eq(root.cable_ways.size(), 5, "every cable drawn")
	eq(root.lost, 0, "each with its way")
	cable = root.cable_ways["chord bar"]
	var end: Vector3 = cable[cable.size() - 1]
	near(end.z - was.z, 0.3, 0.001, "the Chord Bar's cable goes to SYNTH 2 where it is now")
	eq(root.walks.reached(), root.walks.reaches.size(), "every player reached")
	var saved: Level = root.to_level()
	eq(_named(saved, "synth 2").get(LevelGroup.FIELD), "synthesizers", "written in their folder")
	root.queue_free()


func test_into_is_chosen_from_a_list_of_the_studio_s_instruments() -> void:
	var root: StudioScene = _drawing_studio(Level.studio_named(Level.STUDIO))
	var lug: EasyMachinePiece = root.get_node("lug")
	var pot: EasyMachinePiece = root.get_node("bop pot")
	var listed: Dictionary = _property(lug, "into")
	eq(listed.get("hint"), PROPERTY_HINT_ENUM_SUGGESTION, "Into is a list to choose from")
	eq(listed.get("hint_string"), "auto,synth 1,synth 2,synth 3,synth 4", "of the synthesizers")
	eq(
		_property(pot, "into").get("hint_string"),
		"auto,drum machine",
		"the Bop Pot's of drum machines"
	)
	# Chosen: the cable goes there.
	lug.into = "synth 3"
	root.refresh()
	eq(root.facts.studio.named("lug").into, "synth 3", "the Lug goes into SYNTH 3")
	var way: PackedVector3Array = root.cable_ways["lug"]
	var end: Vector3 = way[way.size() - 1]
	var nearest: String = ""
	for synth: StudioFacts.Placed in root.facts.studio.of_kind(StudioFacts.SYNTH):
		if (
			nearest.is_empty()
			or (
				end.distance_to(synth.frame.origin)
				< end.distance_to(root.facts.studio.named(nearest).frame.origin)
			)
		):
			nearest = synth.name
	eq(nearest, "synth 3", "its cable is drawn to it")
	lug.into = EasyMachinePiece.AUTO
	root.refresh()
	check(not root.facts.studio.named("lug").into.is_empty(), "auto: the nearest free jack")
	check(not _says(root.problems, "Into names"), "auto is not warned")
	# A synthesizer in a folder is on the list; one renamed is not, and a
	# name typed before stays, warned.
	lug.into = "synth 4"
	var row: LevelGroup = LevelGroup.new()
	row.name = "row"
	root.add_child(row)
	row.owner = root
	(root.get_node("synth 4") as Node).reparent(row)
	root.piece_named("synth 2").name = "the keys"
	root.refresh()
	eq(
		_property(lug, "into").get("hint_string"),
		"auto,synth 1,the keys,synth 3,synth 4",
		"the list follows the pieces, folders and all"
	)
	eq(root.facts.studio.named("lug").into, "synth 4", "into SYNTH 4 in its folder")
	lug.into = "synth 2"
	root.refresh()
	eq(lug.into, "synth 2", "a name no longer there stays")
	check(_says(root.problems, "lug: Into names synth 2"), "and is warned")
	eq(_named(root.to_level(), "lug").get("into"), "synth 2", "and is written")
	pot.what = "lug"
	eq(
		_property(pot, "into").get("hint_string"),
		"auto,synth 1,the keys,synth 3,synth 4",
		"by what"
	)
	root.queue_free()


func test_room_is_chosen_from_a_list_and_a_button_opens_its_studio() -> void:
	var root: LevelScene = _drawing(Level.open(PLAYGROUND))
	var studio: StudioPiece = root.get_node("studio")
	var listed: Dictionary = _property(studio, "room")
	eq(listed.get("hint"), PROPERTY_HINT_ENUM_SUGGESTION, "Room is a list to choose from")
	var names: PackedStringArray = str(listed.get("hint_string")).split(",")
	eq(names[0], "studio", "today's first")
	check(names.has("bedroom") and names.has("loft"), "then the game's others: %s" % names)
	studio.room = "bedroom"
	root.refresh()
	eq(root.facts.studio_room, "bedroom", "chosen")
	studio.room = "no_such_studio"
	root.refresh()
	eq(studio.room, "no_such_studio", "a name no longer there stays")
	check(_says(root.problems, "there is no studio called no_such_studio"), "warned")
	eq(studio.open_studio(_out()), "", "and the button opens nothing")
	# One of the game's own: a copy of your own is made, Room names it, and
	# its scene is made and opened. Nothing is written in levels/.
	studio.room = "bedroom"
	eq(
		str(_property(studio, "open_button").get("hint_string")),
		StudioPiece.COPY + ",Load",
		"says so"
	)
	var own: String = _out()
	var scene: String = studio.open_studio(own)
	var copy: String = own.path_join("studios/my_bedroom.json")
	eq(scene, own.path_join("studios/my_bedroom.tscn"), "the copy's scene")
	eq(studio.room, copy, "Room names the copy")
	eq(
		FileAccess.get_file_as_string(copy),
		FileAccess.get_file_as_string("res://levels/studios/bedroom.json"),
		"the bedroom's file copied"
	)
	check(
		not FileAccess.file_exists("res://levels/studios/bedroom.tscn"), "the game's not drawn over"
	)
	var drawn: StudioScene = (load(scene) as PackedScene).instantiate() as StudioScene
	check(drawn != null, "a studio's scene")
	eq(drawn.pieces().size(), Level.open(copy).pieces.size(), "with every piece")
	eq(drawn.to_level().to_text(), FileAccess.get_file_as_string(copy), "of the bedroom")
	drawn.free()
	eq(
		str(_property(studio, "open_button").get("hint_string")),
		StudioPiece.OPEN + ",Load",
		"now Open"
	)
	var written: int = FileAccess.get_modified_time(scene)
	eq(studio.open_studio(own), scene, "pressed again it opens the same")
	eq(FileAccess.get_modified_time(scene), written, "written once")
	check(not FileAccess.file_exists(own.path_join("studios/my_bedroom_2.json")), "no second copy")
	# A studio of your own with only its file: its scene is made beside it.
	var mine: String = own.path_join("studios/mine.json")
	eq(DirAccess.copy_absolute(REARRANGED, mine), OK, "a studio of one's own, data only")
	studio.room = mine
	eq(studio.open_studio(own), own.path_join("studios/mine.tscn"), "its scene made and opened")
	var made: StudioScene = (
		(load(own.path_join("studios/mine.tscn")) as PackedScene).instantiate() as StudioScene
	)
	eq(made.to_level().to_text(), FileAccess.get_file_as_string(REARRANGED), "of that studio")
	made.free()
	root.queue_free()


## A folder of its own for this process's files (files run side by side).
func _out() -> String:
	var where: String = "%s/%d" % [OUT, OS.get_process_id()]
	for folder: String in [where, where.path_join("studios")]:
		DirAccess.make_dir_recursive_absolute(folder)
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
	return where


static func _at(data: Dictionary) -> Vector3:
	var at: Array = data[Level.AT]
	return Vector3(at[0], at[1], at[2])


static func _by_name(level: Level) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for data: Dictionary in level.pieces:
		found[str(data[Level.NAME])] = data
	return found


static func _named(level: Level, called: String) -> Dictionary:
	for data: Dictionary in level.pieces:
		if data[Level.NAME] == called:
			return data
	return {}


static func _property(of: Object, called: String) -> Dictionary:
	for property: Dictionary in of.get_property_list():
		if property["name"] == called:
			return property
	return {}


func _says(problems: PackedStringArray, what: String) -> bool:
	for problem: String in problems:
		if problem.contains(what):
			return true
	return false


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


func _drawing_studio(level: Level) -> StudioScene:
	var root: StudioScene = StudioScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(level)
	root.refresh()
	return root
