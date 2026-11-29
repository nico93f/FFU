extends GearCase
## The level kit (iteration 10, package A): a level as plain data, the kit's
## kinds, what the game knows of a level (its facts), the round trips that
## lose nothing (a file, its pieces as nodes, a scene), and the editor's side
## of a level's scene: its helpers, its warnings, its grid, saving its data.
## The game in a level that is not the playground is `test_another_place.gd`.

const PLAYGROUND: String = "res://levels/playground.json"
const CLUB: String = "res://levels/shady_club.json"
const STARTER: String = "res://levels/starter.json"
const OUT: String = "res://.shots/tests/levels"
const KINDS_DIR: String = "res://src/level/kinds"
const KIT_DIR: String = "res://levels/kit"


func test_a_level_is_read_from_its_file_and_written_back_the_same() -> void:
	for path: String in [PLAYGROUND, CLUB, STARTER]:
		var level: Level = Level.open(path)
		check(level != null, "%s is a level" % path)
		if level == null:
			continue
		eq(level.format, Level.FORMAT, "in this game's format")
		eq(level.problems.size(), 0, "with nothing wrong (%s)" % ", ".join(level.problems))
		eq(
			level.to_text(),
			FileAccess.get_file_as_string(path),
			"%s is written the kit's way" % path
		)
		check(level.same_as(Level.from_text(level.to_text())), "and reads back the same")
	var playground: Level = Level.open(PLAYGROUND)
	eq(playground.name, "The playground")
	eq(playground.guests, 400)
	check(playground.pieces.size() > 60, "the playground has its pieces")
	check(Level.from_text("not a level") == null, "a text that is no level is none")
	check(Level.from_text('{"name": "x"}') == null, "nor one without pieces")
	check(Level.open("res://levels/no_such_level.json") == null, "nor a file that is not there")


func test_every_kind_is_in_the_table_and_round_trips() -> void:
	var files: int = 0
	for file: String in DirAccess.get_files_at(KINDS_DIR):
		files += 1 if file.ends_with(".gd") else 0
	eq(files, LevelKinds.SCRIPTS.size(), "every kind's file is in the table")
	var seen: Dictionary[StringName, bool] = {}
	for kind: StringName in LevelKinds.names():
		check(kind != &"", "a kind has a name")
		check(not seen.has(kind), "no two kinds are called %s" % kind)
		seen[kind] = true
		var piece: LevelPiece = LevelKinds.make(kind)
		check(piece != null and piece.kind() == kind, "%s is made by its name" % kind)
		var data: Dictionary = LevelKinds.data_of(piece)
		var problems: PackedStringArray = PackedStringArray()
		var again: LevelPiece = LevelKinds.piece_of(data, problems)
		if kind != LevelKinds.UNKNOWN:
			eq(problems.size(), 0, "%s reads its own data (%s)" % [kind, ", ".join(problems)])
			check(LevelKinds.same(piece, again), "%s comes back the same" % kind)
			check(
				FileAccess.file_exists("%s/%s.tscn" % [KIT_DIR, kind]),
				"%s is on the shelf (tools/level.sh kit)" % kind
			)
		piece.free()
		again.free()
	check(LevelKinds.make(&"no_such_kind") == null, "a kind the kit has not is not made")


func test_a_level_round_trips_through_its_pieces() -> void:
	for path: String in [PLAYGROUND, CLUB, STARTER]:
		var level: Level = Level.open(path)
		var unread: Array[String] = []
		var pieces: Array[LevelPiece] = LevelKinds.pieces_of(level, unread)
		eq(unread.size(), 0, "every piece of %s is read (%s)" % [path, ", ".join(unread)])
		eq(pieces.size(), level.pieces.size(), "a node for every piece")
		for index: int in pieces.size():
			eq(
				Level.line(LevelKinds.data_of(pieces[index])),
				Level.line(level.pieces[index]),
				"piece %d of %s comes back as it was written" % [index, path]
			)
			pieces[index].free()


func test_a_level_round_trips_through_a_scene() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for path: String in [PLAYGROUND, CLUB]:
		var level: Level = Level.open(path)
		var root: LevelScene = LevelScene.for_level(level, "round_trip")
		var packed: PackedScene = PackedScene.new()
		eq(packed.pack(root), OK, "the level's scene is packed")
		root.free()
		var file: String = "%s/round_trip_%s.tscn" % [OUT, path.get_file().get_basename()]
		eq(ResourceSaver.save(packed, file), OK, "and saved")
		var loaded: PackedScene = ResourceLoader.load(
			file, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE
		)
		check(loaded != null, "and opened again")
		var opened: LevelScene = loaded.instantiate() as LevelScene
		check(opened != null, "as a level's scene")
		eq(opened.pieces().size(), level.pieces.size(), "with every piece")
		check(opened.to_level().same_as(level), "nothing of %s is lost in its scene" % path)
		eq(opened.to_level().to_text(), level.to_text(), "its data is the same text")
		opened.free()


func test_what_this_game_does_not_know_is_kept() -> void:
	var text: String = (
		'{"format": 1, "name": "From later", "guests": 12, "weather": "rain", "pieces": ['
		+ '{"kind": "hall", "name": "hall", "at": [0, 0, 0], "size": [10, 4, 10], "smell": "smoke"},'
		+ '{"kind": "hologram", "name": "ghost", "at": [1, 2, 3], "turn": 45, "of": "a whale"}'
		+ "]}"
	)
	var level: Level = Level.from_text(text)
	check(level != null, "a level from a newer game opens")
	eq(level.extra.get("weather"), "rain", "what its top says is kept")
	var unread: Array[String] = []
	var pieces: Array[LevelPiece] = LevelKinds.pieces_of(level, unread)
	eq(unread.size(), 1, "it says which kind it does not know")
	eq(pieces[1].kind(), LevelKinds.UNKNOWN, "a kind it does not know is an unknown piece")
	eq(pieces[0].extra.get("smell"), "smoke", "a field it does not know is kept on the piece")
	var root: LevelScene = LevelScene.new()
	root.sketching = true
	add_child(root)
	root.from_level(level)
	await _frames(2)
	var back: Level = root.to_level()
	eq(back.extra.get("weather"), "rain", "and all of it is written back: the top")
	eq(back.pieces[0].get("smell"), "smoke", "the field")
	eq(back.pieces[1].get("kind"), "hologram", "the kind")
	eq(back.pieces[1].get("of"), "a whale", "and what it held")
	eq(float(back.pieces[1].get("turn")), 45.0, "turned as it was")
	root.queue_free()
	for piece: LevelPiece in pieces:
		piece.free()


func test_an_old_level_is_brought_up_to_date() -> void:
	# A format before this game's, as a later one would have to read this
	# one's: here, one whose pieces said `where` for `at`.
	var steps: Dictionary[int, Callable] = {
		0:
		## The level kit (iteration 10, package A): a level as plain data, the kit's
		## kinds, what the game knows of a level (its facts), the round trips that
		## lose nothing (a file, its pieces as nodes, a scene), and the editor's side
		## of a level's scene: its helpers, its warnings, its grid, saving its data.
		## The game in a level that is not the playground is `test_another_place.gd`.
		# A format before this game's, as a later one would have to read this
		# one's: here, one whose pieces said `where` for `at`.
		func(data: Dictionary) -> Dictionary:
## The level kit (iteration 10, package A): a level as plain data, the kit's
## kinds, what the game knows of a level (its facts), the round trips that
## lose nothing (a file, its pieces as nodes, a scene), and the editor's side
## of a level's scene: its helpers, its warnings, its grid, saving its data.
## The game in a level that is not the playground is `test_another_place.gd`.

			# A format before this game's, as a later one would have to read this
			# one's: here, one whose pieces said `where` for `at`.

## The level kit (iteration 10, package A): a level as plain data, the kit's
## kinds, what the game knows of a level (its facts), the round trips that
## lose nothing (a file, its pieces as nodes, a scene), and the editor's side
## of a level's scene: its helpers, its warnings, its grid, saving its data.
## The game in a level that is not the playground is `test_another_place.gd`.

			# A format before this game's, as a later one would have to read this
			# one's: here, one whose pieces said `where` for `at`.

			for piece: Dictionary in data["pieces"]:
				piece["at"] = piece["where"]
				piece.erase("where")
			return data
	}
	var old: Dictionary = {
		"format": 0,
		"name": "Old",
		"guests": 5,
		"pieces": [{"kind": "spawn", "name": "spawn", "where": [1.0, 0.0, 2.0]}],
	}
	var level: Level = Level.from_data(old, steps)
	check(level != null, "an old level opens")
	eq(level.format, Level.FORMAT, "in this game's format")
	check(level.pieces[0].has("at") and not level.pieces[0].has("where"), "brought up to date")
	var unread: PackedStringArray = PackedStringArray()
	var piece: LevelPiece = LevelKinds.piece_of(level.pieces[0], unread)
	eq(piece.position, Vector3(1.0, 0.0, 2.0), "and its piece is where the old file had it")
	piece.free()
	var newer: Level = Level.from_data({"format": Level.FORMAT + 3, "name": "New", "pieces": []})
	check(newer != null, "a level from a newer game opens too")
	eq(newer.problems.size(), 1, "and says that it is from one")


func test_nothing_in_a_level_can_run() -> void:
	var problems: PackedStringArray = PackedStringArray()
	var piece: LevelPiece = (
		LevelKinds
		. piece_of(
			{
				"kind": "platform",
				"name": "sneaky",
				"at": [0.0, 0.0, 0.0],
				"script": "res://dev/rave.gd",
				"process_mode": 4.0,
				"size": "huge",
				"rail": false,
			},
			problems
		)
	)
	eq(piece.get_script(), LevelKinds.script_of(&"platform"), "its script is its kind's own")
	eq(piece.process_mode, Node.PROCESS_MODE_INHERIT, "what is not the kind's is not set")
	eq(piece.extra.get("script"), "res://dev/rave.gd", "it is kept as words, no more")
	eq(piece.get(&"rail"), false, "what is the kind's is")
	eq(piece.get(&"size"), Vector3(6.0, 1.0, 4.0), "but not what is not of its type")
	eq(problems.size(), 1, "which is said")
	piece.free()
	var other: LevelPiece = LevelKinds.piece_of(
		{"kind": "res://dev/rave.gd", "name": "a script for a kind"}, problems
	)
	eq(other.kind(), LevelKinds.UNKNOWN, "a kind is a name in the game's own table, never a file")
	other.free()


func test_a_level_is_chosen_by_its_name() -> void:
	eq(Level.find("playground"), PLAYGROUND, "the game's own by its name")
	eq(Level.find("shady_club.json"), CLUB, "with or without the ending")
	eq(Level.find(CLUB), CLUB, "or by its file")
	eq(Level.find("no_such_level"), "", "none for a name nothing has")
	check(Level.named("shady_club") != null, "and opened by it")
	eq(Level.chosen().name, "The playground", "the game starts in the playground unless told")


func test_the_playground_is_what_the_tests_take_it_for() -> void:
	var facts: LevelFacts = LevelFacts.of(Level.open(PLAYGROUND))
	eq(facts.problems.size(), 0, "nothing is wrong with it (%s)" % ", ".join(facts.problems))
	eq(facts.guests, Crowd.COUNT, "it holds the crowd's usual number")
	check(facts.hall.is_equal_approx(Playground.HALL), "the hall")
	check(facts.lobby.is_equal_approx(Playground.LOBBY), "the lobby")
	check(facts.spawn.is_equal_approx(Playground.SPAWN_POSITION), "where the player comes in")
	check(facts.center.is_equal_approx(Playground.DANCE_FLOOR_CENTER), "the dance floor's middle")
	check(facts.packed.is_equal_approx(Playground.PACKED), "the packed floor")
	check(
		facts.studio_door.origin.is_equal_approx(Vector3(0.0, 0.0, Playground.HALL_END)),
		"the studio's door on the hall's wall"
	)
	check(Studio.FRONT_WALL.is_equal_approx(Playground.STUDIO_FRONT), "the studio's front")
	near(
		Studio.HALL_FACE, Playground.HALL_END, 0.0001, "the studio's own space is the playground's"
	)
	for part: StringName in Playground.RIGHT_PLACES:
		var right: Vector3 = Playground.RIGHT_PLACES[part]
		check(
			facts.place(part, PartyRoom.RIGHT_SIDE).origin.is_equal_approx(right),
			"the right side's %s" % part
		)
		check(
			facts.place(part, PartyRoom.LEFT_SIDE).origin.is_equal_approx(
				Vector3(-right.x, right.y, right.z)
			),
			"the left side's %s" % part
		)
		near(
			facts.place(part, PartyRoom.RIGHT_SIDE).basis.get_euler().y,
			Playground.INSTRUMENT_TURN,
			0.0001,
			"turned round"
		)
	check(facts.place(&"laptop").origin.is_equal_approx(Playground.LAPTOP_POSITION), "the laptop")
	check(facts.place(&"booth").origin.is_equal_approx(Playground.BOOTH_POSITION), "the booth")
	check(facts.place(&"rack").origin.is_equal_approx(Playground.RACK_POSITION), "the rack")
	eq(facts.star_spots.size(), 4, "four star spots")
	eq(facts.things.size(), 12, "twelve things lying about")
	eq(facts.show.size(), 6, "six lights in the show")
	# The show's lights are the dark club's numbers.
	var movers: ShowLight = facts.show[0]
	eq(movers.name, &"movers")
	eq(movers.count, ClubLook.MOVERS)
	near(movers.rest, ClubLook.MOVER_REST, 0.0001)
	near(movers.hit, ClubLook.MOVER_LEAD, 0.0001)
	var blinders: ShowLight = facts.show[4]
	eq(blinders.name, &"blinders")
	eq(blinders.every_bars, ClubLook.BLINDER_BARS)
	near(blinders.hit, ClubLook.BLINDER_LIGHT, 0.0001)


func test_the_floor_is_as_high_as_the_playground_is_built() -> void:
	# The grid of floors against the rule the hall was built by, all over the
	# building and beyond its walls.
	var facts: LevelFacts = LevelFacts.of(Level.open(PLAYGROUND))
	var wrong: int = 0
	var asked: int = 0
	var x: float = -26.0
	while x < 40.0:
		var z: float = -27.0
		while z < 27.0:
			asked += 1
			var high: float = facts.ground(x, z)
			if absf(high - _playground_floor(x, z)) > 0.0001:
				wrong += 1
				if wrong < 4:
					check(
						false, "at %.2f, %.2f: %f, not %f" % [x, z, high, _playground_floor(x, z)]
					)
			z += 0.37
		x += 0.41
	eq(wrong, 0, "the floor is as high as it was built, at %d points" % asked)
	eq(facts.ground(0.0, -18.0), Playground.STAND_HEIGHT, "the stand's top, to the last digit")
	near(
		facts.ground(0.0, Playground.STAND_FRONT + Playground.RAMP_LENGTH * 0.5),
		Playground.STAND_HEIGHT * 0.5,
		0.0001,
		"half way up the middle ramp"
	)
	eq(facts.ground(3.3, -14.15), 1.6, "the top of a star's platform at the stand's front")
	eq(facts.ground(7.0, 0.5), 2.0, "and of one out in the hall")
	eq(facts.ground(1000.0, 1000.0), 0.0, "nothing far away")
	eq(PartyRoom.raised().size(), 4, "the stand and its three ramps are not floor to dance on")
	check(PartyRoom.indoors(Vector3(0.0, 1.0, 0.0)), "the hall is indoors")
	check(
		PartyRoom.indoors(Vector3(Playground.LOBBY_WALL_X, 1.0, Playground.LOBBY_DOOR_Z)),
		"and the lobby's doorway"
	)
	check(not PartyRoom.indoors(Vector3(0.0, 1.0, 17.0)), "the studio is not")
	check(PartyRoom.in_lobby(Vector3(27.0, 0.0, -16.0)), "the lobby is the lobby")
	check(not PartyRoom.in_lobby(Vector3(19.0, 0.0, -11.5)), "the hall is not")


## How high the playground's floor is at (x, z), by the rule its room was
## built by before it was a level: the stars' platforms, the stand, a ramp.
func _playground_floor(x: float, z: float) -> float:
	# Each star's platform: its middle (x, z), how far it reaches, how high.
	for spot: Vector4 in [
		Vector4(-3.3, -14.15, 0.75, 1.6),
		Vector4(3.3, -14.15, 0.75, 1.6),
		Vector4(-7.0, 0.5, 1.0, 2.0),
		Vector4(7.0, 0.5, 1.0, 2.0)
	]:
		if Vector2(x - spot.x, z - spot.y).length_squared() <= spot.z * spot.z:
			return spot.w
	var out: float = absf(x) - Playground.STAND_HALF_WIDTH
	if z <= Playground.STAND_FRONT and z >= Playground.HALL_BACK:
		if out <= 0.0:
			return Playground.STAND_HEIGHT
		if (
			out < Playground.RAMP_LENGTH
			and absf(z - Playground.SIDE_RAMP_Z) <= Playground.RAMP_WIDTH * 0.5
		):
			return Playground.STAND_HEIGHT * (1.0 - out / Playground.RAMP_LENGTH)
		return 0.0
	var down: float = z - Playground.STAND_FRONT
	if (
		down > 0.0
		and down < Playground.RAMP_LENGTH
		and absf(x) <= Playground.MIDDLE_RAMP_WIDTH * 0.5
	):
		return Playground.STAND_HEIGHT * (1.0 - down / Playground.RAMP_LENGTH)
	return 0.0


func test_a_scene_draws_its_pieces_and_its_helpers() -> void:
	var root: LevelScene = _drawing(Level.open(PLAYGROUND))
	await _frames(3)
	eq(
		root.problems.size(),
		0,
		"nothing is wrong with the playground (%s)" % ", ".join(root.problems)
	)
	eq(root.dots, 400, "a dot for every guest")
	check(
		root.run_length > 25.0 and root.run_length < 45.0,
		"the run is drawn (%.1f m)" % root.run_length
	)
	for piece: LevelPiece in root.pieces():
		check(piece.get_child_count(true) > 0, "%s is drawn" % piece.name)
		eq(piece.problems.size(), 0, "nothing is wrong with %s" % piece.name)
	var hall: HallPiece = root.get_node("hall")
	var stand: PlatformPiece = root.get_node("stand")
	var whole: int = _drawn(stand)
	# A hall is drawn with its holes for the rooms on its walls: more boxes
	# than four walls and a floor.
	check(_drawn(hall) > 12, "the hall is drawn with its strips and its holes (%d)" % _drawn(hall))
	check(whole > 8, "the stand with its strips, in pieces round its ramps (%d)" % whole)
	# Take the ramps away: the stand's strips run on whole, and it says that
	# nothing leads up to it; and there is no way to the laptop.
	for called: String in ["middle ramp", "left ramp", "right ramp"]:
		var ramp: Node = root.get_node(called)
		root.remove_child(ramp)
		ramp.free()
	root.refresh()
	check(_drawn(stand) < whole, "without ramps its strips have no gaps (%d)" % _drawn(stand))
	check(stand.problems.size() > 0, "and it says no ramp leads up to it")
	eq(root.run_length, 0.0, "there is no way to the laptop")
	check(_says(root.problems, "no way on foot"), "which the level says")
	root.queue_free()


func test_a_scene_says_what_is_missing_or_wrong() -> void:
	var root: LevelScene = _drawing(Level.open(CLUB))
	await _frames(3)
	eq(root.problems.size(), 0, "nothing is wrong with the club (%s)" % ", ".join(root.problems))
	eq(root.dots, 60, "a dot for each of its sixty guests")
	# No place to come in.
	var spawn: LevelPiece = root.get_node("spawn")
	var spawn_at: Vector3 = spawn.position
	root.remove_child(spawn)
	root.refresh()
	check(_says(root.problems, "no place to come in"), "a level with no place to come in says so")
	root.add_child(spawn)
	spawn.position = spawn_at
	# A zone for guests with no floor under part of it.
	var zone: GuestsPiece = root.get_node("packed floor")
	zone.size = Vector2(40.0, 7.0)
	root.refresh()
	check(zone.problems.size() > 0, "a guests zone that reaches outside the hall says so")
	zone.size = Vector2(16.0, 7.0)
	# Gear that is not on its floor is put on it; gear outside is said.
	var keys: GearPiece = root.get_node("keys")
	root.snap = 0.0
	keys.position = Vector3(-2.6, 2.4, -5.6)
	root.refresh()
	near(keys.position.y, 0.5, 0.001, "gear left in the air is put on the stage under it")
	keys.position = Vector3(-2.6, 0.0, 30.0)
	root.refresh()
	check(keys.problems.size() > 0, "gear outside the hall says so")
	keys.position = Vector3(-2.6, 0.5, -5.6)
	# The laptop gone: nothing ends the run.
	var laptop: Node = root.get_node("laptop")
	root.remove_child(laptop)
	laptop.free()
	root.refresh()
	check(_says(root.problems, "no laptop"), "a level without a laptop says so")
	# A room that is not on a wall.
	var studio: LevelPiece = root.get_node("studio")
	studio.position = Vector3(0.0, 0.0, 2.0)
	root.refresh()
	check(studio.problems.size() > 0, "a studio that is not on a wall of the hall says so")
	studio.position = Vector3(0.0, 0.0, 8.0)
	# No hall at all.
	var hall: Node = root.get_node("hall")
	root.remove_child(hall)
	hall.free()
	root.refresh()
	check(_says(root.problems, "no hall"), "and a level with no hall")
	root.queue_free()


func test_pieces_keep_to_the_grid_and_sizes_are_sizes() -> void:
	var root: LevelScene = _drawing(Level.open(CLUB))
	await _frames(2)
	root.snap = 0.5
	root.snap_turn = 15.0
	var stage: PlatformPiece = root.get_node("stage")
	stage.position = Vector3(1.23, 0.0, -6.9)
	check(
		stage.position.is_equal_approx(Vector3(1.0, 0.0, -7.0)), "a piece moved lands on the grid"
	)
	stage.rotation.y = deg_to_rad(37.0)
	near(Level.turn_of(stage.basis), 30.0, 0.01, "and turns in steps")
	stage.rotation = Vector3(0.4, deg_to_rad(90.0), 0.2)
	check(
		stage.basis.is_equal_approx(Level.turned(90.0)), "never tipped over, a quarter turn exact"
	)
	root.snap = 0.0
	root.snap_turn = 0.0
	stage.position = Vector3(1.23, 0.0, -6.9)
	check(stage.position.is_equal_approx(Vector3(1.23, 0.0, -6.9)), "without a grid it stays")
	# The scale tool's scale is folded into the size when the level is read.
	stage.basis = Basis.IDENTITY
	stage.size = Vector3(12.0, 0.5, 4.0)
	stage.scale = Vector3(1.5, 1.0, 2.0)
	var level: Level = root.to_level()
	check(stage.scale.is_equal_approx(Vector3.ONE), "a scale is taken out of the piece")
	check(stage.size.is_equal_approx(Vector3(18.0, 0.5, 8.0)), "into its size")
	for piece: Dictionary in level.pieces:
		if piece["name"] == "stage":
			eq(piece["size"], [18.0, 0.5, 8.0], "which is what the level's data says")
	root.queue_free()


func test_saving_the_scene_writes_the_level_s_data() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var root: LevelScene = _drawing(Level.open(CLUB))
	await _frames(2)
	eq(root.save_data(), "", "a scene that was never saved has nowhere to write")
	root.scene_file_path = OUT + "/saved_club.tscn"
	var where: String = OUT + "/saved_club.json"
	if FileAccess.file_exists(where):
		DirAccess.remove_absolute(where)
	root.level_name = "My club"
	root.guests = 33
	(root.get_node("star") as StarSpotPiece).radius = 1.4
	# What the editor tells a scene's root as it saves the scene.
	root.notification(Node.NOTIFICATION_EDITOR_PRE_SAVE)
	var written: Level = Level.open(where)
	check(written != null, "saving the scene writes its data beside it")
	eq(written.name, "My club")
	eq(written.guests, 33)
	check(written.same_as(root.to_level()), "as the scene is drawn")
	var facts: LevelFacts = LevelFacts.of(written)
	near(facts.star_spots[0].radius, 1.4, 0.0001, "the change is in what the game would load")
	root.queue_free()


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


## How many meshes a piece is drawn with.
func _drawn(piece: LevelPiece) -> int:
	return piece.find_children("*", "MeshInstance3D", true, false).size()


func _says(problems: PackedStringArray, what: String) -> bool:
	for problem: String in problems:
		if problem.contains(what):
			return true
	return false
