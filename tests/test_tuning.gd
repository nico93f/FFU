extends TestCase
## Live tuning at the desk (`--tune`, docs/desk-mode.md): the list of what is
## tunable (`Tunables`), the file's way of writing numbers (`Tuning`), and
## the game following the file as it changes (`Tuner`).

const MAIN: PackedScene = preload("res://src/main.tscn")
const FOLDER: String = "res://.shots/tests/tuning"
## The same guests every time (as `test_player.gd`, whose walk to the right
## from the door this borrows).
const CROWD_SEED: int = 3
## How long the game may take to notice a saved file: it looks four times a
## second.
const NOTICE_WAIT: float = 3.0


func test_every_number_in_the_list_is_the_code_s() -> void:
	var counted: int = 0
	var seen: Dictionary = {}
	for group: Tunables.Group in Tunables.groups():
		check(not group.names.is_empty(), "%s has numbers" % group.section)
		check(not seen.has(group.section.to_lower()), "%s is one group" % group.section)
		seen[group.section.to_lower()] = true
		for name: StringName in group.names:
			counted += 1
			var default: Variant = group.defaults[name]
			match group.kind:
				Tunables.Kind.NUMBERS:
					var written: Variant = _as_written(group.code, name)
					if written is Array and Tuning.is_list(default) and not default is Array:
						written = type_convert(written, typeof(default))
					check(
						Tuning.same(written, default),
						"%s.%s: %s as written, %s listed" % [group.section, name, written, default]
					)
					check(
						Tuning.same(group.code.get(name), default),
						"%s.%s as it is" % [group.section, name]
					)
				Tunables.Kind.MADE:
					var fresh: Object = group.code.new()
					check(
						Tuning.same(fresh.get(name), default),
						"%s.%s as made" % [group.section, name]
					)
				Tunables.Kind.SHOW:
					var light: ShowLight = _light(String(name).get_slice(".", 0))
					var field: String = String(name).get_slice(".", 1)
					check(
						light != null and Tuning.same(light.get(field), default), "show %s" % name
					)
	check(counted > 250, "%d numbers in all" % counted)
	# The groups asked for, each with what matters most of it.
	for asked: Array in [
		["Gaze", "GLANCE_AGAIN"],
		["DanceStyle", "SKILL_SIZE"],
		["DanceRanges", "skills"],
		["GuestFloor", "PACKED_ASIDE"],
		["StarSpots", "ASSIST_REACH"],
		["ClubLook", "BODY_GLOW"],
		["show", "edge.rest"],
		["Grabber", "LIFT_TIME"],
		["Player", "WALK_PACE"],
		["CameraRig", "FOLLOW_DISTANCE"],
	]:
		check(Tunables.value(asked[0], asked[1]) != null, "%s %s is tunable" % asked)
	eq(Player.WALK_PACE, Player.WALK_SPEED, "the walk is the constant's")
	check(Tunables.group_called("guestfloor").remakes, "where guests stand makes the crowd again")
	check(Tunables.group_called("DanceRanges").remakes, "and how dances are drawn")
	check(not Tunables.group_called("Gaze").remakes, "where they look does not")


func test_the_file_s_way_of_writing_numbers() -> void:
	eq(Tuning.read("1.5", 1.0, {}, false), [true, 1.5], "a number")
	eq(Tuning.read("0.3, 1.0", Vector2.ZERO, {}, false), [true, Vector2(0.3, 1.0)], "two")
	eq(Tuning.read("Vector2(0.5 2)", Vector2.ZERO, {}, false), [true, Vector2(0.5, 2.0)], "as code")
	eq(Tuning.read("3", 1, {}, false), [true, 3], "a whole number")
	var sizes: Array = Tuning.read("[1, 2, 3, 4]", DanceStyle.SKILL_SIZE, {}, false)
	check(sizes[0] and (sizes[1] as Array).get_typed_builtin() == TYPE_FLOAT, "a typed list")
	check(not Tuning.read("1, 2", DanceStyle.SKILL_SIZE, {}, false)[0], "of its own length")
	var fast: Array = Tuning.read("fast", 1.0, {}, false)
	check(
		not fast[0] and String(fast[1]).contains("not a number"), "fast is no number: %s" % [fast]
	)
	check(not Tuning.read("1", Vector2.ZERO, {}, false)[0], "one is not two")
	check(not Tuning.read("2.5", 1, {}, false)[0], "nor a whole number")
	var bag: Array = Tuning.read(
		"great 2, PLAIN x3", [DanceStyle.Skill.PLAIN], DanceStyle.Skill, true
	)
	check(bag[0], "a bag of names and counts")
	if bag[0]:
		eq(Array(bag[1]), [2, 2, 0, 0, 0], "in the order written")
	check(not Tuning.read("GOOD, WIZARD 2", [0], DanceStyle.Skill, true)[0], "no such move")
	var problems: PackedStringArray = PackedStringArray()
	var found: Array[Dictionary] = Tuning.entries(
		"# a comment\nPlayer.PUSH = 300\n[Gaze]\nGLANCE_RATE = 2 ; another\nnonsense\n", problems
	)
	eq(found.size(), 2, "two numbers")
	eq(found[0]["section"], "Player", "a group before a dot")
	eq(found[1]["section"], "Gaze")
	eq(found[1]["text"], "2", "the comment after it is not the value")
	eq(problems.size(), 1, "and a line that is none")
	var diff: String = Tunables.diff_text("[Gaze]\nPlayer.PUSH = 300\nGLANCE_RATE = 2\n")
	check(diff.contains("PUSH: 280.0 -> 300.0"), "a group before a dot anywhere: %s" % diff)
	check(diff.contains("src/crowd/gaze.gd") and diff.contains("GLANCE_RATE: 1.5 -> 2.0"), diff)
	# Every default, written as the file writes it, reads back as itself.
	for group: Tunables.Group in Tunables.groups():
		for name: StringName in group.names:
			var moves: Dictionary = group.moves.get(name, {})
			var default: Variant = group.defaults[name]
			var back: Array = Tuning.read(
				Tuning.written(default, moves), default, moves, group.moves.has(name)
			)
			check(
				back[0] and Tuning.same(back[1], default, group.moves.has(name)),
				"%s %s written and read back: %s" % [group.section, name, back]
			)


func test_a_game_with_tuning_on_follows_the_file() -> void:
	var path: String = _write("follows.ini", "[Player]\nWALK_PACE = 7.0\n")
	var tuner: Tuner = Tuner.wanted(PackedStringArray(["--tune=" + path]))
	check(tuner != null, "--tune=FILE makes a tuner")
	eq(Player.WALK_PACE, 7.0, "the file's walk, before the game is made")
	var main: Node3D = await _start(tuner)
	var player: Player = main.player
	var pace: float = await _walk(player)
	check(pace > 7.0 * 0.9, "the player walks at the file's pace (%.2f m/s)" % pace)

	# Saved again: the game takes it at once, and says so.
	_write(
		"follows.ini", "[Player]\nWALK_PACE = 2.0\n[Gaze]\nGLANCE_AGAIN = 1, 2\nBUMP_FOR = 5, 5\n"
	)
	var until: int = Time.get_ticks_msec() + int(NOTICE_WAIT * 1000.0)
	while Player.WALK_PACE != 2.0 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	eq(Player.WALK_PACE, 2.0, "the new walk, without starting again")
	var said: String = "\n".join(tuner.note)
	check(said.contains("Player WALK_PACE 7 -> 2"), "the note says what changed: %s" % said)
	check(said.contains("Gaze GLANCE_AGAIN"), "every change: %s" % said)
	pace = await _walk(player)
	check(pace > 1.5 and pace < 2.5, "and the player walks at it (%.2f m/s)" % pace)
	# A guest's glance is timed by the file's numbers.
	var guest: Alien = null
	for alien: Alien in main.room.crowd.aliens:
		if alien.built:
			guest = alien
			break
	check(guest != null, "a guest near enough to be built")
	if guest != null:
		guest.gaze.call("_look_at_player", Gaze.BUMP_FOR.x, true)
		var again: float = guest.gaze.get("_again")
		check(again >= 1.0 and again <= 2.0, "its next glance in 1 to 2 s (%.2f)" % again)
		near(guest.gaze.get("_hold"), 5.0, 0.0001, "a look of the file's length")
		check(guest.gaze.on_player, "on the player")

	# Out of the game, every number is the code's again.
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	eq(Player.WALK_PACE, Player.WALK_SPEED, "the walk back to the code's")
	eq(Gaze.GLANCE_AGAIN, Vector2(20.0, 45.0), "the glances too")
	eq(Tunables.tuned(), 0, "nothing tuned")


func test_where_guests_stand_makes_the_crowd_again() -> void:
	var path: String = _write("remake.ini", "")
	var tuner: Tuner = Tuner.wanted(PackedStringArray(["--tune=" + path]))
	var main: Node3D = await _start(tuner)
	var crowd: Crowd = main.room.crowd
	var count: int = crowd.aliens.size()
	var first: int = crowd.aliens[0].recipe.seed
	var made: int = 0
	for alien: Alien in crowd.aliens:
		if crowd.plan.gathered[crowd.aliens.find(alien)] == Vector3.INF:
			made += 1 if alien.style.skill == DanceStyle.Skill.GREAT else 0
	check(made < count / 2, "a few great dancers before (%d of %d)" % [made, count])

	_write("remake.ini", "[GuestFloor]\nPACKED_ASIDE = 0.05\n[DanceRanges]\nskills = GREAT 1\n")
	var until: int = Time.get_ticks_msec() + int(NOTICE_WAIT * 1000.0)
	while not tuner.note.has(Tuner.MADE_AGAIN) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	check(tuner.note.has(Tuner.MADE_AGAIN), "the crowd was made again: %s" % [tuner.note])
	eq(crowd.aliens.size(), count, "as many guests")
	eq(crowd.aliens[0].recipe.seed, first, "the same guests")
	var dancers: int = 0
	var great: int = 0
	var packed: int = 0
	var wide: int = 0
	for index: int in crowd.aliens.size():
		var alien: Alien = crowd.aliens[index]
		if crowd.plan.gathered[index] != Vector3.INF:
			continue
		dancers += 1
		great += 1 if alien.style.skill == DanceStyle.Skill.GREAT else 0
		if crowd.plan.packed < Crowd.ELBOW_ROOM and crowd.plan.packed_in(alien.home):
			packed += 1
			if alien.elbow > crowd.plan.packed * 0.05 + 0.0001:
				wide += 1
	eq(great, dancers, "every dancer drawn a great one")
	check(packed > 50, "a packed floor (%d)" % packed)
	eq(wide, 0, "stepping aside no further than the file says")
	main.queue_free()
	await get_tree().process_frame
	eq(GuestFloor.PACKED_ASIDE, 0.3, "the code's again")
	check(Tuning.given.is_empty(), "and nothing given to what is made")


func test_a_wrong_line_is_said_and_the_rest_used() -> void:
	var path: String = _write(
		"wrong.ini",
		"[Gaze]\nGLANCE_RATTE = 2\nGLANCE_RATE = fast\nGLANCE_FAR = 0.5\n[Nope]\nX = 1\nlost\n"
	)
	var tuner: Tuner = Tuner.wanted(PackedStringArray(["--tune=" + path]))
	var main: Node3D = await _start(tuner)
	await get_tree().process_frame
	check(main.is_inside_tree(), "the game goes on")
	eq(tuner.problems.size(), 4, "four lines not used: %s" % [tuner.problems])
	var said: String = "\n".join(tuner.problems)
	check(said.contains("line 2") and said.contains("GLANCE_RATTE"), "a name it does not know")
	check(said.contains("line 3") and said.contains("not a number"), "a value that is no number")
	check(said.contains("[Nope]"), "a group there is none of")
	check(said.contains("line 7"), "a line that sets nothing")
	eq(Gaze.GLANCE_RATE, 1.5, "a wrong value leaves the default")
	near(Gaze.GLANCE_FAR, 0.5, 0.0001, "and the right line is used")
	# F5 reads it again, F6 makes the crowd again: nothing breaks.
	for key: Key in [Tuner.RELOAD_KEY, Tuner.REMAKE_KEY]:
		var press: InputEventKey = InputEventKey.new()
		press.physical_keycode = key
		press.keycode = key
		press.pressed = true
		get_viewport().push_input(press, true)
		await get_tree().process_frame
	check(tuner.note.has(Tuner.MADE_AGAIN), "F6 made the crowd again: %s" % [tuner.note])
	main.queue_free()
	await get_tree().process_frame
	eq(Gaze.GLANCE_FAR, 0.06, "the code's again")


func test_without_the_flag_nothing_is_read() -> void:
	check(Tuner.wanted(PackedStringArray()) == null, "no tuner without --tune")
	check(Tuner.wanted(PackedStringArray(["--tuned", "--tunes=x"])) == null, "nor for another word")
	var main: Node3D = MAIN.instantiate()
	main.alien_seed = CROWD_SEED
	add_child(main)
	await get_tree().process_frame
	var tuners: int = 0
	for child: Node in main.get_children():
		tuners += 1 if child is Tuner else 0
	eq(tuners, 0, "a game started without it has none")
	eq(Tunables.tuned(), 0, "every number is the code's")
	check(Tuning.given.is_empty(), "nothing is given to what is made")
	eq(Player.WALK_PACE, Player.WALK_SPEED)
	main.queue_free()
	await get_tree().process_frame


func test_numbers_set_from_code() -> void:
	var report: Tunables.Report = Tunables.set_value("Gaze", "GLANCE_RATE", 3)
	eq(Gaze.GLANCE_RATE, 3.0, "set at once (a whole number is a float there)")
	eq(Tunables.value("gaze", "glance_rate"), 3.0, "and read back, any case")
	eq(report.changed.size(), 1, "one change")
	check(not report.remake, "nothing to make again")
	report = Tunables.set_value("GuestFloor", "PACKED_ASIDE", 0.1)
	check(report.remake, "where guests stand asks for the crowd made again")
	report = Tunables.set_value("Gaze", "GLANCE_FOR", "fast")
	eq(report.problems.size(), 1, "a wrong value is said")
	eq(Gaze.GLANCE_FOR, Vector2(0.3, 1.0), "and changes nothing")
	report = Tunables.set_value("Gaze", "NOTHING", 1.0)
	eq(report.problems.size(), 1, "nor does a number there is none of")
	eq(Tunables.tuned(), 2, "two tuned")
	Tunables.reset_number("Gaze", "GLANCE_RATE")
	eq(Gaze.GLANCE_RATE, 1.5, "one back to its default")
	eq(Tunables.range_of("Gaze", "GLANCE_RATE"), Vector2(0.0, 4.5), "a slider to three times it")
	eq(Tunables.range_of("DanceRanges", "offbeat_chance"), Vector2(0.0, 1.0), "a chance: 0 to 1")
	eq(Tunables.range_of("CameraRig", "FOLLOW_PITCH"), Vector2(-1.2, 0.35), "one of its own")
	eq(Tunables.range_of("DanceRanges", "skills"), Vector2.ZERO, "a bag is no slider")
	Tunables.reset()
	eq(GuestFloor.PACKED_ASIDE, 0.3, "everything back")
	eq(Tunables.tuned(), 0)


## The game, with the tuner joined as `Main` joins the one `--tune` makes.
func _start(tuner: Tuner) -> Node3D:
	var main: Node3D = MAIN.instantiate()
	main.alien_seed = CROWD_SEED
	add_child(main)
	tuner.join(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	return main


## Walks right for two thirds of a second, and stops: the fastest it went.
func _walk(player: Player) -> float:
	Input.action_press(Controls.MOVE_RIGHT)
	var pace: float = 0.0
	for frame: int in 40:
		await get_tree().physics_frame
		pace = maxf(pace, Vector2(player.velocity.x, player.velocity.z).length())
	Input.action_release(Controls.MOVE_RIGHT)
	for frame: int in 40:
		await get_tree().physics_frame
	return pace


func _write(file: String, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var path: String = FOLDER.path_join(file)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	return path


## The value a static variable is written with in its script.
func _as_written(code: GDScript, name: StringName) -> Variant:
	var pattern: RegEx = RegEx.create_from_string("^static var %s: [^=]+= (.+)$" % name)
	for line: String in code.source_code.split("\n"):
		var hit: RegExMatch = pattern.search(line)
		if hit != null:
			var text: String = hit.get_string(1).strip_edges()
			var constants: Dictionary = code.get_script_constant_map()
			if constants.has(text):
				return constants[text]
			if text == "PI":
				return PI
			return str_to_var(text)
	return null


func _light(called: String) -> ShowLight:
	for light: ShowLight in PartyRoom.level_facts().show:
		if light.name == called:
			return light
	return null
