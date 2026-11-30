extends Node
## Dev-only: what `tools/level.sh` runs, headless, to work on levels without
## Godot's editor open. It does what its arguments say, prints what it did
## in lines that start `level:`, and quits.
##
## - `--level-scene=DATA,SCENE` (and `,GRID`): the level in the file DATA as
##   a scene for Godot's editor, saved as SCENE (a `LevelScene` with the
##   level's pieces under it, each in the folder its `group` names; a studio's
##   file, a `StudioScene`), its grid GRID metres (0.5 if not given; a
##   studio's 0.05). Never over a scene that is there already.
## - `--level-data=SCENE,DATA`: the data of the level drawn in SCENE, written
##   to DATA: what saving the scene in the editor does.
## - `--level-tidy=DATA`: the level's file written again the way the kit
##   writes it (every field of every piece, a piece a line).
## - `--level-check=NAME`: what is wrong with a level (by its name or its
##   file), and how long its run is.
## - `--level-kit=FOLDER`: the shelf: a scene for each kind of piece, to drag
##   into a level, written into FOLDER.
##
## Files are given from the project's folder (`levels/playground.json`).

## The sizes of the shelf's presets that are not their kind's start.
const PRESET_SIZES: Dictionary[String, Vector3] = {
	"rug": Vector3(3.6, 0.012, 2.8),
	"bed": Vector3(1.4, 0.55, 2.05),
	"desk": Vector3(1.4, 0.75, 0.65),
	"cloth_panel": Vector3(2.2, 1.95, 0.08),
}

var _failed: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"level-scene":
				_fail(_scene(value.split(",", false)))
			"level-data":
				_fail(_data(value.split(",", false)))
			"level-tidy":
				_fail(_tidy(_path(value)))
			"level-check":
				_fail(_check(value))
			"level-kit":
				_fail(_kit(_path(value)))
	if _failed:
		print("level: FAILED")
	await Music.shut_down()
	get_tree().quit(1 if _failed else 0)


## A path as the game has it: `res://` in front of one inside the project.
func _path(given: String) -> String:
	return given if given.contains("://") or given.begins_with("/") else "res://" + given


## Each of these returns what went wrong, or "".
func _scene(cue: PackedStringArray) -> String:
	if cue.size() < 2:
		return "level-scene wants DATA,SCENE"
	var data: String = _path(cue[0])
	var where: String = _path(cue[1])
	var level: Level = Level.open(data)
	if level == null:
		return "%s is not a level" % data
	if FileAccess.file_exists(where):
		return "%s is there already: it is not written over" % where
	var called: String = where.get_file().get_basename()
	var root: LevelScene = null
	if level.is_studio():
		# A studio's scene: its own grid, 5 cm (iteration 18, package B).
		var fine: float = cue[2].to_float() if cue.size() > 2 else 0.05
		root = StudioScene.for_studio(level, called, fine)
	else:
		var grid: float = cue[2].to_float() if cue.size() > 2 else 0.5
		root = LevelScene.for_level(level, called, grid)
	# The pieces of a folder are put in it again (package E2: `group`).
	var folders: int = root.folders().size()
	var wrong: String = LevelScene.write_scene(root, where)
	if not wrong.is_empty():
		return wrong
	print(
		(
			"level: %s is the scene of %s (%d pieces%s)"
			% [where, data, level.pieces.size(), "" if folders == 0 else ", %d folders" % folders]
		)
	)
	return ""


func _data(cue: PackedStringArray) -> String:
	if cue.size() < 2:
		return "level-data wants SCENE,DATA"
	var scene: PackedScene = load(_path(cue[0])) as PackedScene
	if scene == null:
		return "%s is not a scene" % cue[0]
	var root: LevelScene = scene.instantiate() as LevelScene
	if root == null:
		return "%s is not a level's scene" % cue[0]
	var level: Level = root.to_level()
	root.free()
	if not level.save(_path(cue[1])):
		return "could not write %s" % cue[1]
	print("level: %s written from %s (%d pieces)" % [cue[1], cue[0], level.pieces.size()])
	return ""


func _tidy(data: String) -> String:
	var level: Level = Level.open(data)
	if level == null:
		return "%s is not a level" % data
	var tidy: Level = _through_the_kit(level)
	if not tidy.save(data):
		return "could not write %s" % data
	print("level: %s tidied (%d pieces)" % [data, tidy.pieces.size()])
	return ""


## A level read into pieces and written back from them.
func _through_the_kit(level: Level) -> Level:
	var tidy: Level = Level.new()
	tidy.name = level.name
	tidy.guests = level.guests
	tidy.extra = level.extra
	var unread: Array[String] = []
	for piece: LevelPiece in LevelKinds.pieces_of(level, unread):
		tidy.pieces.append(LevelKinds.data_of(piece))
		piece.free()
	for problem: String in unread:
		print("level:   %s" % problem)
	return tidy


func _check(asked: String) -> String:
	var level: Level = Level.named(asked)
	if level == null:
		level = Level.studio_named(asked)
	if level == null:
		level = Level.open(_path(asked))
	if level == null:
		return "there is no level %s" % asked
	var facts: LevelFacts = LevelFacts.of(level)
	var problems: PackedStringArray = level.problems + facts.problems
	var run: float = 0.0
	if facts.spawns > 0 and facts.markers.has("laptop"):
		var to: Vector4 = facts.markers["laptop"]
		var way: PackedVector3Array = LevelWay.between(
			facts, facts.spawn, Vector3(to.x, to.y, to.z)
		)
		run = LevelWay.length(way)
		if way.is_empty():
			problems.append("no way on foot from where the player comes in to the laptop")
	# Whether the walk from a studio's door gets to each player, and each
	# instrument has the air it needs (iteration 18's package E1).
	var walk: StudioWalk = null
	var airs: Array[StudioAir.Air] = []
	if facts.studio != null:
		walk = StudioWalk.of(facts.studio)
		airs = StudioAir.of(facts.studio)
		for reach: StudioWalk.Reach in walk.reaches:
			if not reach.reached:
				problems.append("%s: %s" % [reach.name, reach.said()])
		for air: StudioAir.Air in airs:
			if not air.in_it.is_empty():
				problems.append("%s: %s" % [air.name, air.said()])
	print(
		(
			"level: %s (%s): %d pieces, %d guests, the run %d m, %d problems"
			% [
				level.name,
				level.path,
				level.pieces.size(),
				level.guests,
				roundi(run),
				problems.size()
			]
		)
	)
	# A studio's instruments against its limits (iteration 18's package C).
	if facts.studio != null:
		print("level:   %s" % facts.studio.counts())
		# What the shelves hold (package F2).
		print("level:   %s" % facts.studio.shelves())
		print(
			(
				"level:   %d of %d players reached from the door, %d airs, %d with something in them"
				% [walk.reached(), walk.reaches.size(), airs.size(), StudioAir.blocked(airs)]
			)
		)
	for problem: String in problems:
		print("level:   %s" % problem)
	if not level.same_as(_through_the_kit(level)):
		print("level:   (its file is not written the kit's way: tools/level.sh tidy)")
	return ""


## The shelf: a scene for each kind of a club's level in FOLDER, and for each
## of a studio's in FOLDER/studio (a scene a preset for the kinds with a
## `what`: `lug.tscn`, `sofa.tscn`), each as the kind starts it. A scene that
## is there already is left as it is (written again it would only change its
## ids).
func _kit(folder: String) -> String:
	var made: int = 0
	var there: int = 0
	for kind: StringName in LevelKinds.names():
		if kind == LevelKinds.UNKNOWN:
			continue
		for shelf: Array in LevelKinds.shelf_files(kind):
			var where: String = folder.path_join(shelf[0])
			if FileAccess.file_exists(where):
				there += 1
				continue
			DirAccess.make_dir_recursive_absolute(where.get_base_dir())
			var piece: LevelPiece = LevelKinds.make(kind)
			var what: String = shelf[1]
			if not what.is_empty():
				piece.set(&"what", what)
				piece.name = what.capitalize()
				if PRESET_SIZES.has(what):
					piece.set(&"size", PRESET_SIZES[what])
			var packed: PackedScene = PackedScene.new()
			var result: int = packed.pack(piece)
			piece.free()
			if result == OK:
				result = ResourceSaver.save(packed, where)
			if result != OK:
				return "could not write the kit's %s (%d)" % [shelf[0], result]
			made += 1
	print("level: the kit in %s: %d pieces written, %d there already" % [folder, made, there])
	return ""


func _fail(what: String) -> void:
	if what.is_empty():
		return
	_failed = true
	print("level: %s" % what)
