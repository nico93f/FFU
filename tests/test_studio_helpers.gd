extends TestCase
## The helpers a studio's scene draws in Godot's editor (iteration 18,
## package E1): the walk from the door to where each player stands, green
## where it gets there and red with the reason where it does not
## (`StudioWalk`), and the air each instrument needs, red with what is in it
## (`StudioAir`); warned in the editor and by `tools/level.sh check`; worked
## out again only when a piece moved.

const BOXED_IN: String = "res://tests/data/studios/boxed_in.json"
const AGAINST_THE_WALL: String = "res://tests/data/studios/against_the_wall.json"
const BIG: String = "res://tests/data/studios/big.json"
## What a walk worked out over today's studio may take, at the most (ms).
const QUICK: int = 1500


## Today's studio, the bedroom, the loft, the back room, the mansion (package
## F1) and the big test studio: every player reached from the door, every
## instrument's air clear, nothing new said.
func test_the_game_s_studios_are_all_green() -> void:
	for level: Level in [
		Level.studio_named(Level.STUDIO),
		Level.studio_named("bedroom"),
		Level.studio_named("loft"),
		Level.studio_named("back_room"),
		Level.studio_named("mansion"),
		Level.open(BIG),
	]:
		var root: StudioScene = _drawing(level)
		var walk: StudioWalk = root.walks
		check(walk != null, "%s: its walks are worked out" % level.name)
		if walk == null:
			root.queue_free()
			continue
		check(walk.reaches.size() > 3, "%s: %d players" % [level.name, walk.reaches.size()])
		for reach: StudioWalk.Reach in walk.reaches:
			check(reach.reached, "%s: %s reached (%s)" % [level.name, reach.name, reach.why])
			if not reach.reached:
				continue
			check(reach.way.size() >= 2, "%s: the walk to %s drawn" % [level.name, reach.name])
			check(
				(
					Vector2(reach.way[0].x, reach.way[0].z).distance_to(Vector2(0.0, walk.door.z))
					< 1.0
				),
				"%s: the walk to %s starts in the doorway" % [level.name, reach.name]
			)
		eq(StudioAir.blocked(root.airs), 0, "%s: every instrument's air clear" % level.name)
		for air: StudioAir.Air in root.airs:
			check(
				air.in_it.is_empty(),
				"%s: %s's %s: %s" % [level.name, air.name, air.what, air.in_it]
			)
		for problem: String in root.problems:
			check(
				not problem.contains("cannot get to it") and not problem.contains("is in the air"),
				"%s: nothing new said: %s" % [level.name, problem]
			)
		for piece: LevelPiece in root.pieces():
			if piece is StudioGearPiece:
				eq(
					(piece as StudioGearPiece).no_way,
					"",
					"%s: %s's patch green" % [level.name, piece.name]
				)
		root.queue_free()
	# Every kind of air is there: the rolls, the slot, the close views.
	var today: StudioScene = _drawing(Level.studio_named(Level.STUDIO))
	var kinds: Dictionary[String, int] = {}
	for air: StudioAir.Air in today.airs:
		kinds[air.what] = kinds.get(air.what, 0) + 1
	eq(kinds.get(StudioAir.ROLL, 0), 4, "a piano roll's air for each of the four synthesizers")
	eq(kinds.get(StudioAir.SLOT, 0), 1, "the drum machine's slot")
	eq(kinds.get(StudioAir.VIEW, 0), 12, "a close view for every instrument but the fader")
	eq(today.walks.reaches.size(), 14, "the thirteen instruments' players and the book stand's")
	today.queue_free()


## The Try: the Crank boxed in behind the sofa goes red, with its reason, in
## the editor and in `tools/level.sh check`; moved out, it is green again.
func test_the_crank_boxed_in_behind_the_sofa_goes_red_with_its_reason() -> void:
	var root: StudioScene = _drawing(Level.open(BOXED_IN))
	var reach: StudioWalk.Reach = root.walks.reach_of("crank")
	check(reach != null and not reach.reached, "the Crank's player is not reached")
	if reach == null:
		root.queue_free()
		return
	eq(reach.why, "boxed in behind the sofa", "and why")
	var crank: StudioGearPiece = root.get_node("crank")
	eq(crank.no_way, "boxed in behind the sofa", "its patch red, the reason over it")
	check(
		_says(crank.problems, "boxed in behind the sofa"),
		"warned on the piece: %s" % crank.problems
	)
	check(
		root.problems.has(
			"crank: its player cannot get to it from the door: boxed in behind the sofa"
		),
		"and on the top node: %s" % root.problems
	)
	for other: StudioWalk.Reach in root.walks.reaches:
		if other.name != "crank":
			check(other.reached, "%s is reached" % other.name)
	# What `tools/level.sh check` works out from the file alone says the same.
	var walk: StudioWalk = StudioWalk.of(LevelFacts.of(Level.open(BOXED_IN)).studio)
	eq(walk.reach_of("crank").why, "boxed in behind the sofa", "the check says the same")
	# The sofa moved away: a way round it, green again.
	(root.get_node("sofa") as LevelPiece).position = Vector3(-1.5, 0.0, 3.2)
	root.refresh()
	check(root.walks.reach_of("crank").reached, "the sofa moved: the Crank's player reached")
	eq(crank.no_way, "", "its patch green again")
	check(not _says(crank.problems, "cannot get to it"), "and nothing said")
	root.queue_free()


## The Try: a synthesizer pushed back against a wall has its piano roll's
## air red with the wall; as the bedroom has it, clear.
func test_a_synthesizer_against_a_wall_has_its_piano_roll_s_air_red() -> void:
	var root: StudioScene = _drawing(Level.open(AGAINST_THE_WALL))
	var roll: StudioAir.Air = _air_of(root, "synth 1", StudioAir.ROLL)
	check(roll != null, "SYNTH 1 has a piano roll's air")
	if roll != null:
		eq(roll.in_it, "the left wall", "the left wall is in it")
	check(
		root.problems.has("synth 1: the left wall is in the air its piano roll rises into"),
		"warned: %s" % root.problems
	)
	check(
		_says((root.get_node("synth 1") as LevelPiece).problems, "piano roll"), "on the piece too"
	)
	# Its player is still reached: only its air is in the wall.
	check(root.walks.reach_of("synth 1").reached, "its player reached")
	# Pulled back out into the room as the bedroom has it: clear.
	(root.get_node("synth 1") as LevelPiece).position = Vector3(-0.3, 0.0, 2.765)
	root.refresh()
	roll = _air_of(root, "synth 1", StudioAir.ROLL)
	eq(roll.in_it, "", "out in the room: its roll's air clear")
	root.queue_free()


## Each reason the walk gives, and the air's other neighbours: the ceiling,
## another piece.
func test_each_reason_is_said() -> void:
	var level: Level = Level.open(BOXED_IN)
	# The crank's player in the sofa.
	var root: StudioScene = _drawing(level)
	var crank: LevelPiece = root.get_node("crank")
	var sofa: LevelPiece = root.get_node("sofa")
	crank.position = Vector3(1.75, 0.0, 3.2)
	crank.rotation.y = 0.0
	root.refresh()
	eq(root.walks.reach_of("crank").why, "where its player stands is in the sofa", "in a piece")
	# Its player past the back wall.
	crank.position = Vector3(1.9, 0.0, 6.2)
	root.refresh()
	eq(
		root.walks.reach_of("crank").why,
		"where its player stands is past the back wall",
		"past a wall"
	)
	# Squeezed between itself and the sofa: no room to stand.
	crank.position = Vector3(1.9, 0.0, 5.85)
	crank.rotation.y = PI
	sofa.position = Vector3(1.75, 0.0, 4.5)
	root.refresh()
	check(
		root.walks.reach_of("crank").why.begins_with("no room to stand where its player stands"),
		"no room: %s" % root.walks.reach_of("crank").why
	)
	# The table across the doorway: nobody gets in, every player red.
	sofa.position = Vector3(1.75, 0.0, 3.2)
	var table: LevelPiece = root.get_node("table")
	table.position = Vector3(0.0, 0.0, 0.9)
	table.rotation.y = 0.0
	root.refresh()
	eq(root.walks.in_the_door, "the table", "the table stands in the doorway")
	eq(root.walks.reached(), 0, "nobody reached")
	check(
		root.walks.reach_of("laptop").why.contains("nobody gets in by the door"),
		"said: %s" % root.walks.reach_of("laptop").why
	)
	# The floor lamp at the far edge of the drum machine's table: by its slot.
	root.queue_free()
	var studio: Level = Level.studio_named(Level.STUDIO)
	for piece: Dictionary in studio.pieces:
		if piece["name"] == "floor lamp":
			piece["at"] = [3.4, 0, 3.85]
	var facts: LevelFacts = LevelFacts.of(studio)
	var drums: StudioAir.Air = null
	for air: StudioAir.Air in StudioAir.of(facts.studio):
		if air.name == "drum machine" and air.what == StudioAir.SLOT:
			drums = air
	check(
		drums != null and drums.in_it == "the floor lamp", "a floor lamp by the drum machine's slot"
	)
	# A room so low a synthesizer's roll goes through its ceiling.
	var low: Level = Level.open(BOXED_IN)
	low.pieces[0]["size"] = [6, 2.6, 6]
	for piece: Dictionary in low.pieces:
		if piece["name"] == "synth 1":
			piece["at"] = [-1.5, 0.6, 1.8]
	var on_a_table: StudioFacts = LevelFacts.of(low).studio
	var roll: StudioAir.Air = null
	for air: StudioAir.Air in StudioAir.of(on_a_table):
		if air.name == "synth 1" and air.what == StudioAir.ROLL:
			roll = air
	check(roll != null and roll.in_it == "the ceiling", "raised under a low ceiling: the ceiling")


## Worked out again only when a piece moved, not on every change; and quick.
func test_the_helpers_are_worked_out_again_only_when_a_piece_moved() -> void:
	var root: StudioScene = _drawing(Level.studio_named(Level.STUDIO))
	var first: int = root.helped
	var walk: StudioWalk = root.walks
	root.refresh()
	eq(root.helped, first, "drawn again with nothing moved: not worked out again")
	(root.get_node("lug") as EasyMachinePiece).into = "synth 2"
	root.refresh()
	eq(root.helped, first, "a Lug pointed elsewhere: not worked out again")
	check(root.walks == walk, "the same walk")
	(root.get_node("lug") as LevelPiece).position += Vector3(0.1, 0.0, 0.0)
	var started: int = Time.get_ticks_msec()
	root.refresh()
	var took: int = Time.get_ticks_msec() - started
	eq(root.helped, first + 1, "the Lug moved: worked out again")
	check(took < QUICK, "today's studio drawn again, its walks worked out, in %d ms" % took)
	print("test: today's studio, a piece moved: the helpers in %d ms" % took)
	check(root.walks.looked <= StudioWalk.MOST_SQUARES, "%d squares looked at" % root.walks.looked)
	root.queue_free()


func _air_of(root: StudioScene, called: String, what: String) -> StudioAir.Air:
	for air: StudioAir.Air in root.airs:
		if air.name == called and air.what == what:
			return air
	return null


## A studio's scene in the tree, drawn as Godot's editor draws it.
func _drawing(level: Level) -> StudioScene:
	var root: StudioScene = StudioScene.new()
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
