extends GearCase
## Iteration 18, package D (`docs/specs/22-levels-you-build.md`): the room is
## yours. A studio's `studio_room` has a size and a look, the door anywhere
## along its front (its x slides the room round the doorway), windows on any
## wall (`window` pieces: onto the party on the front, onto the night
## elsewhere), lamps and cloth panels as pieces, and pieces that stand against
## a wall go flush to one in the editor. What is heard, what rests, the weight
## and the camera follow the room as drawn. Here, through the real game and
## the editor's drawing: today's room is the defaults and its two windows,
## built as it stood, no wall ever hidden at its gear; the bedroom (4 by 5 m,
## the door in a corner, one window onto the party) built, played, heard
## through its fader and door, resting, its weight, its close views clear of
## its walls; the loft (12 by 9 m, three windows) the same; silly rooms run;
## a club's studio piece opens a hole the room's front wide; F6 on the
## bedroom's scene; pieces snapping flush to walls.

const BEDROOM: String = "res://levels/studios/bedroom.json"
const LOFT: String = "res://levels/studios/loft.json"
const CROWD_SEED: int = 3
## The shapes of picture the close views are tried at: the game's, the
## user's wide screen.
const SHAPES: Array[float] = [16.0 / 9.0, 21.0 / 9.0]
## How far in from what an instrument takes up the camera's rays aim (a part
## of it poking a hair into a wall hides no wall, and is not looked at).
const AIM_IN: float = 0.15

var _studio: Studio


func test_today_s_room_is_its_defaults_and_two_windows() -> void:
	var facts: LevelFacts = LevelFacts.of(Level.studio_named(Level.STUDIO), false)
	var layout: StudioFacts = facts.studio
	eq(facts.problems, PackedStringArray(), "nothing is wrong with today's studio")
	var box: StudioBox = layout.box
	check(Vector3(box.across, box.high, box.deep).is_equal_approx(StudioBox.TODAY), "today's size")
	near(box.middle, 0.0, 0.0001, "its middle on the door")
	check(box.front_wall().is_equal_approx(Studio.FRONT_WALL), "its front is today's front")
	near(box.back(), Studio.BACK, 0.0001, "its back wall where it was")
	near(box.left(), -Studio.HALF_WIDTH, 0.0001, "its side walls where they were")
	eq(layout.holes.size(), 3, "the doorway and two windows")
	var door: StudioBox.Hole = layout.holes[0]
	check(
		door.rect().is_equal_approx(
			Rect2(-Studio.DOOR_HALF, 0.0, Studio.DOOR_HALF * 2.0, Studio.DOOR_TOP)
		),
		"the doorway in the middle"
	)
	for index: int in [1, 2]:
		var window: StudioBox.Hole = layout.holes[index]
		var side: float = -1.0 if index == 1 else 1.0
		eq(window.side, StudioBox.FRONT, "window %d in the front" % index)
		near(
			window.along(),
			side * (Studio.WINDOW_INNER + Studio.WINDOW_OUTER) / 2.0,
			0.0001,
			"where it was"
		)
		near(window.to - window.from, Studio.WINDOW_OUTER - Studio.WINDOW_INNER, 0.0001, "as wide")
		near(window.sill, Studio.SILL, 0.0001, "its sill")
		near(window.top, Studio.WINDOW_TOP, 0.0001, "its top")
	# The front cut round its holes is the wall it was, less the holes.
	var cut: Array[Rect2] = []
	for hole: StudioBox.Hole in layout.holes:
		cut.append(hole.rect())
	var area: float = 0.0
	for rect: Rect2 in StudioShell.solid_rects(Studio.FRONT_WALL, cut):
		area += rect.get_area()
		for hole: Rect2 in cut:
			check(not rect.grow(-0.001).intersects(hole), "no wall in a hole")
	var holes: float = 0.0
	for hole: Rect2 in cut:
		holes += hole.get_area()
	near(area, Studio.FRONT_WALL.get_area() - holes, 0.0001, "and all the wall there was")
	# Its own lamps: today's five, and its soft light over the middle.
	var lamps: Array[Array] = StudioShell.hung_lamps(box)
	var today: Array[Vector3] = [
		Vector3(0.0, Studio.HEIGHT, 5.5),
		Vector3(-3.9, Studio.HEIGHT, 2.4),
		Vector3(-3.9, Studio.HEIGHT, 6.2),
		Vector3(3.9, Studio.HEIGHT, 2.4),
		Vector3(3.9, Studio.HEIGHT, 6.2),
	]
	eq(lamps.size(), today.size(), "five hung lamps")
	for index: int in mini(lamps.size(), today.size()):
		check(
			(lamps[index][0] as Vector3).is_equal_approx(today[index]),
			"lamp %d where it hung (%s)" % [index, lamps[index][0]]
		)
	check(lamps[0][3] and not lamps[1][3], "the one over the sofa casts shadows, the rest not")
	check(
		StudioShell.fill_at(box).is_equal_approx(
			Vector3(0.0, Studio.HEIGHT - 0.6, Studio.BACK - 2.2)
		),
		"the soft light where it was"
	)


func test_today_s_studio_is_built_as_it_stood_and_hides_no_wall() -> void:
	await _start()
	var door: Transform3D = Transform3D(Basis.IDENTITY, Playground.STUDIO_DOOR)
	# The glass where it was, in the middle of the hall's wall.
	var panes: Array[Vector3] = []
	for piece: LevelPiece in _studio.pieces:
		if piece is WindowPiece:
			for found: Node in piece.find_children("*", "StaticBody3D", true, false):
				panes.append(_studio.own((found as Node3D).global_position))
	eq(panes.size(), 2, "two panes of glass")
	for pane: Vector3 in panes:
		var wanted: Vector3 = Vector3(
			signf(pane.x) * 3.45, (Studio.SILL + Studio.WINDOW_TOP) / 2.0, Studio.WALL_MIDDLE
		)
		check(pane.is_equal_approx(wanted), "a pane at %s (%s)" % [wanted, pane])
	# What is in the studio is what was.
	for point: Vector3 in [
		Vector3(5.9, 1.0, 10.7), Vector3(-5.9, 3.3, 0.3), Vector3(0.0, 1.0, 5.0)
	]:
		check(_studio.contains(door * point), "%s is in the studio" % point)
	for point: Vector3 in [Vector3(6.4, 1.0, 5.0), Vector3(0.0, 1.0, 10.9), Vector3(0.0, 4.0, 5.0)]:
		check(not _studio.contains(door * point), "%s is not" % point)
	var weight: BoxShape3D = _weight_shape()
	check(weight.size.is_equal_approx(Vector3(12.0, 3.4, 10.8)), "its weight where its air is")
	# At every instrument, at every shape of picture, its roll up or down: no
	# wall in the way, and none hidden.
	for gear: Variant in _studio.instruments():
		await _sit(gear as Instrument)
		_views_clear(gear as Instrument, true)
		if gear is SynthKeyboard:
			_key(KEY_N)
			await wall_seconds(0.6)
			_main.rig.snap()
			await _frames(3)
			_views_clear(gear as Instrument, true)
			_key(KEY_ESCAPE)
			await _frames(2)
		_main.leave()
		await _frames(2)


func test_the_bedroom_is_built_and_played() -> void:
	await _start(Level.open(BEDROOM))
	var box: StudioBox = _studio.box
	check(
		Vector3(box.across, box.high, box.deep).is_equal_approx(Vector3(4.0, 2.7, 5.0)), "4 by 5 m"
	)
	near(box.left(), -1.0, 0.0001, "the door in a corner: the room slides round it")
	check(-Studio.DOOR_HALF - box.left() < 0.2, "its doorway by the left wall")
	eq(_studio.layout.holes.size(), 2, "the doorway and one window")
	var window: StudioBox.Hole = _studio.layout.holes[1]
	eq(window.side, StudioBox.FRONT, "the window onto the party")
	eq(_studio.facts.problems, PackedStringArray(), "nothing wrong with it")
	# In it and out of it.
	var door: Transform3D = _studio.transform
	check(_studio.contains(door * Vector3(2.8, 1.0, 5.2)), "its far corner is in it")
	check(not _studio.contains(door * Vector3(3.4, 1.0, 2.0)), "past its right wall is not")
	check(not _studio.contains(door * Vector3(-1.4, 1.0, 2.0)), "past its left wall is not")
	check(not _studio.contains(door * Vector3(1.0, 1.0, 5.8)), "behind its back wall is not")
	check(not _studio.contains(door * Vector3(1.0, 3.2, 2.0)), "over its ceiling is not")
	# The hall's wall has a hole as wide as its front, and no wider.
	var opening: LevelOpening = null
	for each: LevelOpening in _main.room.facts.openings:
		if each.from.distance_to(door * Vector3(-1.4, 0.0, 0.0)) < 0.01:
			opening = each
	check(opening != null, "the hall's wall opens where its front starts")
	if opening != null:
		near(opening.from.distance_to(opening.to), 4.8, 0.0001, "as wide as its front")
		near(opening.top, 3.1, 0.0001, "as high")
	# Its gear: SYNTH 1, the Lug into it, the laptop; each in reach from where
	# its piece says its player stands.
	eq(_studio.synths.size(), 1, "SYNTH 1")
	check(_studio.lug != null and _studio.laptop != null, "the Lug and the laptop")
	eq(_studio.lug.plug.instrument, _studio.synth_1, "the Lug into SYNTH 1")
	for placed: StudioFacts.Placed in _studio.layout.placed:
		if not placed.kind in StudioFacts.INSTRUMENTS or not placed.stands.is_finite():
			continue
		_main.player.stand(door * placed.out(placed.stands))
		await _frames(3)
		var reach: Focusable = _main.nearest_in_reach()
		var placed_at: Vector3 = door * placed.frame.origin
		check(
			reach != null and (reach as Node3D).global_position.distance_to(placed_at) < 0.01,
			"%s is in reach from where its player stands" % placed.name
		)
	# Played: the Lug's groove on SYNTH 1's bass.
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	var bass: int = _studio.music.song.track_index(&"bass")
	check(not _studio.music.song.tracks[bass].is_empty(), "the Lug's groove on SYNTH 1")
	# The library: the lo-fi bay and YOURS, inside the room.
	var library: CartridgeLibrary = _main.cartridges.library
	check(library.bay_for("lofi") != null and library.own_bay != null, "lo-fi and YOURS")
	for bay: CartridgeShelf in library.bays:
		var at: Vector3 = bay.global_transform * Vector3(0.0, 1.0, 0.0)
		check(_studio.contains(at), "the %s bay stands in the room" % bay.genre)


func test_the_bedroom_hears_the_party_through_its_fader_and_door() -> void:
	Music.recording = false
	Music.load_song(_kicks(120.0, 64))
	Music.set_playing(true)
	await _start(Level.open(BEDROOM), null, false)
	var sound: StudioSound = _studio.sound
	var player: Player = _main.player
	var door: Transform3D = _studio.transform
	# Out in the hall: the party whole, the bedroom's song resting.
	player.stand(door * Vector3(2.0, 0.0, -3.0))
	var whole: Callable = func() -> bool: return sound.party_share > 0.999
	check(await _until(whole), "out in the hall the party is heard whole")
	var studio_rests: Callable = func() -> bool: return _studio.music.resting
	check(await _until(studio_rests), "and the bedroom's song rests")
	# In the middle of it, the fader and the door shut: none of it, and it rests.
	player.stand(door * Vector3(1.2, 0.0, 2.4))
	var none: Callable = func() -> bool: return sound.party_share < 0.001
	check(await _until(none), "in the bedroom, the fader shut: none of the party")
	check(await _until(func() -> bool: return Music.resting), "the party's engine rests")
	# The fader up: the party as loud as in the hall, anywhere in the room.
	_studio.fader.set_level(1.0)
	check(await _until(whole), "the fader up: the party whole")
	check(await _until(func() -> bool: return not Music.resting), "and awake")
	_studio.fader.set_level(0.0)
	check(await _until(none), "the fader down: none again")
	# The door open lets it in, the nearer the more.
	player.stand(door * Vector3(0.0, 0.0, 1.6))
	await _physics(6)
	_studio.door.angle = -1.2
	_studio.door.swing = 0.0
	await _physics(3)
	check(sound.party_share > 0.03, "the door open lets it in (%.2f)" % sound.party_share)
	check(_studio.heard_inside > 0.99, "and the player is in the bedroom")


func test_weight_in_the_bedroom() -> void:
	await _start(Level.open(BEDROOM))
	var weight: BoxShape3D = _weight_shape()
	check(
		weight.size.is_equal_approx(Vector3(4.0, 2.7, 5.4)),
		"its weight is its room's (%s)" % weight.size
	)
	var area: CollisionShape3D = _weight_collider()
	var middle: Vector3 = _studio.own(area.global_position)
	check(middle.is_equal_approx(Vector3(1.0, 1.35, 2.7)), "where its room is (%s)" % middle)
	# A thing dropped in it lands on its floor and stays in it.
	var place: Transform3D = Transform3D(Basis.IDENTITY, _studio.transform * Vector3(1.0, 1.5, 2.3))
	var thing: Thing = _main.sandbox.pool.take(ThingKinds.named(&"beach_ball"), place)
	await _physics(8)
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var air: Area3D = area.get_parent()
	near(air.gravity, usual * Gravity.level, 0.001, "its air keeps the world's weight")
	check(_studio.own(thing.global_position).y < 1.5, "the thing falls")
	await wall_seconds(1.5)
	var at: Vector3 = _studio.own(thing.global_position)
	check(at.y < 0.6 and at.y > 0.0, "it fell to the floor (%.2f m up)" % at.y)
	check(_studio.contains(thing.global_position), "and is in the bedroom")


func test_the_close_views_are_clear_of_the_walls() -> void:
	# The bedroom, the loft, and the bedroom with SYNTH 1 pushed back against
	# its wall (its piano roll rises into it: that wall makes way).
	var against: Level = Level.open(BEDROOM)
	for piece: Dictionary in against.pieces:
		if piece["name"] == "synth 1":
			piece["at"] = [-0.62, 0, 2.765]
	for studio: Level in [Level.open(BEDROOM), Level.open(LOFT), against]:
		await _start(studio)
		var path: String = studio.name if studio != against else "against the wall"
		var hidden_any: bool = false
		for gear: Variant in _studio.instruments():
			await _sit(gear as Instrument)
			hidden_any = _views_clear(gear as Instrument, false) or hidden_any
			if gear is SynthKeyboard:
				_key(KEY_N)
				await wall_seconds(0.6)
				_main.rig.snap()
				await _frames(3)
				hidden_any = _views_clear(gear as Instrument, false) or hidden_any
				_key(KEY_ESCAPE)
				await _frames(2)
			_main.leave()
			await _frames(3)
			for side: int in StudioBox.SIDES.size():
				check(not _studio.walls.is_hidden(side), "on foot every wall is drawn (%s)" % path)
		if studio == against:
			check(hidden_any, "a synthesizer against the wall: the wall makes way for its roll")
		_finish()
		await _frames(2)


func test_the_studios_to_start_from_are_written_the_kit_s_way() -> void:
	for path: String in [Level.STUDIO, "bedroom", "loft"]:
		var level: Level = Level.studio_named(path)
		check(level != null and level.is_studio(), "%s is a studio of the game's" % path)
		if level == null:
			continue
		eq(
			level.to_text(),
			FileAccess.get_file_as_string(level.path),
			"%s written the kit's way" % path
		)
		var facts: LevelFacts = LevelFacts.of(level, false)
		eq(facts.problems, PackedStringArray(), "nothing wrong with %s" % path)
	# As `tools/level.sh new-studio my_bedroom --from bedroom` makes it.
	var scene: StudioScene = StudioScene.for_studio(Level.studio_named("bedroom"), "my_bedroom")
	eq(scene.to_level().to_text(), Level.studio_named("bedroom").to_text(), "a copy, nothing lost")
	scene.free()


func test_the_god_mode_panel_says_the_room_and_lets_walls_stay() -> void:
	await _start(Level.open(BEDROOM))
	var says: String = _main.god.says(&"studio.room")
	check(says.contains("4 by 5 m, 2.7 high"), "the room's line: %s" % says)
	check(says.contains("windows 1 onto the party, 0 onto the night"), "its windows")
	check(says.contains("the door 0.15 m from its left wall"), "where its door is")
	var against: Level = Level.open(BEDROOM)
	_finish()
	await _frames(2)
	for piece: Dictionary in against.pieces:
		if piece["name"] == "synth 1":
			piece["at"] = [-0.62, 0, 2.765]
	await _start(against)
	await _sit(_studio.synth_1)
	_key(KEY_N)
	await wall_seconds(0.6)
	var making_way: String = _main.god.says(&"studio.room")
	check(making_way.contains("way: left"), "the left wall makes way for the roll: %s" % making_way)
	_main.god.set_value(&"studio.walls", false)
	await _frames(3)
	check(not _studio.walls.is_hidden(StudioBox.LEFT), "switched off, the wall stays")
	_main.god.set_value(&"studio.walls", true)
	await _frames(3)
	check(_studio.walls.is_hidden(StudioBox.LEFT), "and on again, makes way")
	_key(KEY_ESCAPE)
	await _frames(2)


func test_the_loft_has_three_windows_and_the_night() -> void:
	await _start(Level.open(LOFT))
	var box: StudioBox = _studio.box
	check(
		Vector3(box.across, box.high, box.deep).is_equal_approx(Vector3(12.0, 3.6, 9.0)), "12 by 9"
	)
	eq(_studio.layout.holes.size(), 4, "the doorway and three windows")
	var nights: int = 0
	var glass: int = 0
	for piece: LevelPiece in _studio.pieces:
		if piece is WindowPiece:
			glass += piece.find_children("*", "StaticBody3D", true, false).size()
			for found: Node in piece.find_children("*", "MeshInstance3D", true, false):
				if (found as MeshInstance3D).mesh is QuadMesh:
					nights += 1
	eq(glass, 3, "three panes")
	eq(nights, 1, "one onto the night, at the back")
	eq(_studio.facts.problems, PackedStringArray(), "nothing wrong with it")
	eq(_main.cartridges.library.bays.size(), 8, "every bay")
	check(_studio.contains(_studio.transform * Vector3(5.9, 1.0, 9.3)), "its back corner is in it")
	check(not _studio.contains(_studio.transform * Vector3(0.0, 1.0, 9.6)), "past it is not")
	# Played: each easy machine into its synthesizer, writing there; each
	# instrument in reach from where its player stands.
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	_studio.chord_bar.set_rhythm(ChordBarStyle.HOLD)
	var song: Song = _studio.music.song
	check(not song.tracks[song.track_index(&"bass")].is_empty(), "the Lug's groove on SYNTH 1")
	check(not song.tracks[song.track_index(&"keys")].is_empty(), "the Chord Bar's on SYNTH 2")
	for placed: StudioFacts.Placed in _studio.layout.placed:
		# (The master is worked from the sofa's seat.)
		if not placed.kind in StudioFacts.INSTRUMENTS or placed.kind == StudioFacts.MASTER:
			continue
		_main.player.stand(_studio.transform * placed.out(placed.stands))
		await _frames(3)
		var reach: Focusable = _main.nearest_in_reach()
		var placed_at: Vector3 = _studio.transform * placed.frame.origin
		check(
			reach != null and (reach as Node3D).global_position.distance_to(placed_at) < 0.01,
			"%s is in reach from where its player stands" % placed.name
		)


func test_silly_rooms_run() -> void:
	var sillies: Array[Array] = [
		["tiny", {"size": [1, 1, 1]}, [], "a room is 3 to 20 m across"],
		["huge", {"size": [60, 60, 60]}, [], "a room is 3 to 20 m across"],
		["door at an end", {"at": [40, 0, 0], "size": [4, 3, 4]}, [], "goes no further"],
		["no window", {}, [], ""],
		[
			"windows every which way",
			{"size": [6, 3, 6]},
			[
				_window("in the door", 0.0, 0.43, 1.0),
				_window("left", -2.0, 0.43, 1.2),
				_window("on top of left", -1.8, 0.43, 1.2),
				_window("in the air", 0.0, 3.0, 1.0),
				_window("wider than a wall", 3.0, 3.0, 40.0, 90.0),
				_window("over the ceiling", 0.0, 6.4, 1.0, 180.0, 0.5, 9.0),
			],
			"it would be in the doorway"
		],
	]
	for silly: Array in sillies:
		var level: Level = Level.new()
		level.name = silly[0]
		var room: Dictionary = {"kind": "studio_room", "name": "room", "at": [0, 0, 0]}
		room.merge(silly[1], true)
		level.pieces.append(room)
		level.pieces.append_array(silly[2])
		await _start(level)
		check(is_instance_valid(_studio), "%s: built" % silly[0])
		var box: StudioBox = _studio.box
		check(
			box.across >= 3.0 and box.across <= 20.0 and box.high <= 6.0,
			"%s: kept to a room" % silly[0]
		)
		check(box.slide_most() >= absf(box.middle), "%s: the door in its front" % silly[0])
		if not (silly[3] as String).is_empty():
			check(_says(_studio.facts.problems, silly[3]), "%s: says %s" % [silly[0], silly[3]])
		# In and out of its door.
		var player: Player = _main.player
		player.stand(_studio.transform * Vector3(0.0, 0.0, Studio.FRONT + 1.0))
		check(await _until(func() -> bool: return _studio.heard_inside > 0.99), "%s: in" % silly[0])
		player.stand(_studio.transform * Vector3(0.0, 0.0, -2.0))
		check(
			await _until(func() -> bool: return _studio.heard_inside < 0.01), "%s: out" % silly[0]
		)
		_finish()
		await _frames(2)
	# The bedroom with everything in it at one place: built, and said.
	var heap: Level = Level.open(BEDROOM)
	for piece: Dictionary in heap.pieces:
		if piece["kind"] != "studio_room":
			piece["at"] = [1.0, 0.0, 2.5]
	await _start(heap)
	check(
		is_instance_valid(_studio) and _studio.synths.size() == 1, "everything at one place: built"
	)
	check(_says(_studio.facts.problems, "it stands in"), "and said to stand in each other")
	await _frames(10)
	check(is_instance_valid(_studio), "and it runs")
	_finish()
	await _frames(2)
	# The windows: which were built, and why not.
	var facts: LevelFacts = LevelFacts.of(_silly_windows(), false)
	var said: StudioFacts = facts.studio
	check(said.hole_named("left") != null, "a window on the front is built")
	check(said.hole_named("in the door") == null, "one in the doorway is not")
	check(said.hole_named("on top of left") == null, "nor one in another")
	check(said.hole_named("in the air") == null, "nor one in no wall")
	check(_says(said.said_of("in the air"), "a window goes in a wall"), "and says so")
	var wide: StudioBox.Hole = said.hole_named("wider than a wall")
	check(wide != null and wide.side == StudioBox.RIGHT, "one wider than its wall is cut to fit")
	if wide != null:
		check(wide.to - wide.from <= 6.0, "as long as the wall at most")
	var high: StudioBox.Hole = said.hole_named("over the ceiling")
	check(
		high != null and high.top <= 3.0 and high.side == StudioBox.BACK,
		"and one too high is kept in"
	)


func test_a_club_s_studio_piece_opens_onto_a_room_of_any_size() -> void:
	var club: Level = Level.open("res://levels/playground.json")
	for piece: Dictionary in club.pieces:
		if piece["kind"] == "studio":
			piece["room"] = "bedroom"
	var facts: LevelFacts = LevelFacts.of(club)
	var front: Rect2 = facts.studio_box.front_wall()
	near(front.size.x, 4.8, 0.0001, "the bedroom's front, 4.8 m with its walls")
	near(front.position.x, -1.4, 0.0001, "from its left end, left of the door")
	var opening: LevelOpening = facts.openings[facts.openings.size() - 1]
	for each: LevelOpening in facts.openings:
		if each.from.is_equal_approx(facts.studio_door * Vector3(front.position.x, 0.0, 0.0)):
			opening = each
	near(opening.from.distance_to(opening.to), 4.8, 0.0001, "the hall's wall opens as wide")
	eq(
		facts.problems.size(),
		LevelFacts.of(Level.open("res://levels/playground.json")).problems.size(),
		"nothing more said"
	)
	# A room so big that it runs into the lobby is said so.
	var big: Level = Level.new()
	big.pieces.append({"kind": "studio_room", "name": "room", "at": [0, 0, 0], "size": [20, 4, 20]})
	var pieces: Array[LevelPiece] = LevelKinds.pieces_of(Level.open("res://levels/playground.json"))
	for piece: LevelPiece in pieces:
		if piece is StudioPiece:
			# On the hall's +X wall, by the lobby.
			piece.position = Vector3(20.0, 0.0, -4.0)
			piece.basis = Level.turned(90.0)
	var into_lobby: LevelFacts = LevelFacts.from(
		pieces, "by the lobby", 0, false, false, LevelFacts.of(big, false)
	)
	check(_says(into_lobby.problems, "runs into the lobby"), "a room into the lobby is said so")
	for piece: LevelPiece in pieces:
		piece.free()


func test_f6_on_the_bedroom_s_scene_walks_it_in_the_starter() -> void:
	var root: StudioScene = StudioScene.new()
	add_child(root)
	root.from_level(Level.open(BEDROOM))
	root.walk()
	await _frames(3)
	var game: Node = null
	for child: Node in root.get_children():
		if child.get(&"studio") is Studio:
			game = child
	check(game != null, "the scene starts the game")
	if game == null:
		root.queue_free()
		return
	var studio: Studio = game.get(&"studio")
	var room: PartyRoom = game.get(&"room")
	near(studio.box.across, 4.0, 0.0001, "the bedroom as drawn")
	near(
		room.facts.studio_box.front_wall().size.x,
		4.8,
		0.0001,
		"the starter's hall opens 4.8 m for it"
	)
	var player: Player = game.get(&"player")
	check(studio.contains(player.global_position + Vector3.UP), "the player inside its door")
	root.queue_free()
	await _frames(2)


func test_a_piece_moved_near_a_wall_goes_flush_to_it() -> void:
	var root: StudioScene = StudioScene.new()
	root.sketching = true
	add_child(root)
	root.from_level(Level.open(BEDROOM))
	root.refresh()
	await _frames(2)
	# The lo-fi run dragged in from the room, 0.2 m short of the right wall,
	# turned the wrong way: flush, and facing the room.
	var run: LibraryPiece = root.get_node("shelf of lo-fi")
	run.rotation.y = deg_to_rad(30.0)
	run.position = Vector3(2.8, 0.0, 2.0)
	near(run.position.x, 3.0, 0.0001, "flush to the right wall")
	near(Level.turn_of(run.basis), -90.0, 0.01, "facing into the room")
	# Away from any wall it stays where it is put.
	run.position = Vector3(1.0, 0.0, 2.5)
	near(run.position.x, 1.0, 0.0001, "in the middle of the room it stays")
	# A window: to the back wall, turned to the room.
	var window: WindowPiece = root.get_node("window")
	window.position = Vector3(0.5, 0.0, 5.2)
	near(window.position.z, 5.4, 0.0001, "a window goes flush to the back wall")
	near(absf(Level.turn_of(window.basis)), 180.0, 0.01, "facing the room")
	# A monitor keeps the little turn on its bracket.
	var monitor: FurniturePiece = LevelKinds.make(&"furniture") as FurniturePiece
	monitor.what = "monitor"
	monitor.name = "monitor"
	monitor.sketching = true
	root.add_child(monitor)
	monitor.owner = root
	await _frames(1)
	monitor.rotation.y = deg_to_rad(15.0)
	monitor.position = Vector3(0.0, 0.0, 0.6)
	near(monitor.position.z, Studio.FRONT + StudioBox.LINING, 0.0001, "flush to the front's lining")
	near(Level.turn_of(monitor.basis), 15.0, 0.01, "its turn on the bracket kept")
	# The room slides along its front, and nothing else.
	var room: StudioRoomPiece = root.get_node("room")
	room.position = Vector3(0.5, 1.0, 3.0)
	check(
		room.position.is_equal_approx(Vector3(0.5, 0.0, 0.0)),
		"the room only slides (%s)" % room.position
	)
	root.refresh()
	near(root.facts.studio.box.middle, 0.5, 0.0001, "and is drawn where it slid")
	root.queue_free()
	await _frames(2)


# --- helpers ---


func _start(studio: Level = null, level: Level = null, quiet: bool = true) -> void:
	await get_tree().process_frame
	if quiet:
		var song: Song = Song.new()
		song.name = "Party"
		Music.load_song(song)
		Music.set_playing(false)
	Music.armed.clear()
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	if studio != null:
		_main.studio_level = studio
	if level != null:
		_main.level = level
	add_child(_main)
	_studio = _main.studio
	_studio.music.armed.clear()
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	if _main != null:
		_main.queue_free()
		_main = null


func _sit(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(4)


## From where the camera sits at the gear, and from where it would sit square
## on to its face in a picture of each of `SHAPES`: nothing of the room's
## walls (nor its windows, nor its door) stands between it and what the gear
## takes up, unless that wall is out of the camera's sight. `none_hidden`:
## and no wall is, in the game's shapes of picture (today's studio: the
## headless window is tall, and its camera stands further back). Returns
## whether any was hidden.
func _views_clear(gear: Instrument, none_hidden: bool) -> bool:
	var eyes: Array[Vector3] = [_main.rig.camera.global_position]
	if gear.face != null and gear.close_view == gear.face.view and not gear.looking_at_room:
		for shape: float in SHAPES:
			eyes.append(gear.face.frame(shape).origin)
	var hidden: bool = false
	var back: Transform3D = _studio.transform.affine_inverse()
	for index: int in eyes.size():
		var eye: Vector3 = eyes[index]
		_studio.walls.see(_studio.own(eye), gear, back, StudioWalls.LOOK_EVERY)
		for side: int in StudioBox.SIDES.size():
			hidden = hidden or _studio.walls.is_hidden(side)
			if none_hidden and index > 0 and side != StudioBox.CEILING:
				check(
					not _studio.walls.is_hidden(side),
					"%s: no wall hidden (the %s)" % [gear.name, StudioBox.SIDES[side]]
				)
		# (The ceiling makes way only for a camera over it: today, the Bop
		# Pot's close view, where a beam crossed its lamps before.)
		if _studio.walls.is_hidden(StudioBox.CEILING):
			check(
				_studio.own(eye).y > _studio.box.high, "%s: the ceiling hidden over it" % gear.name
			)
		for target: Vector3 in _targets(gear):
			var blocked: String = _wall_between(eye, target)
			check(blocked.is_empty(), "%s: %s between the camera and it" % [gear.name, blocked])
	return hidden


## Points of what the gear takes up, a little in from its edges.
func _targets(gear: Instrument) -> Array[Vector3]:
	var reach: AABB = AABB()
	var first: bool = true
	for found: Node in gear.find_children("*", "GeometryInstance3D", true, false):
		var part: GeometryInstance3D = found
		if not part.is_visible_in_tree():
			continue
		var bounds: AABB = part.global_transform * part.get_aabb()
		reach = bounds if first else reach.merge(bounds)
		first = false
	var inner: AABB = reach.grow(-AIM_IN)
	if not inner.has_volume():
		return [reach.get_center()]
	var found_points: Array[Vector3] = [inner.get_center()]
	for corner: int in 8:
		found_points.append(inner.get_endpoint(corner))
	return found_points


## What of the room stands drawn between two points: a wall, a window, the
## door ("": nothing, or only what is out of the camera's sight).
func _wall_between(eye: Vector3, target: Vector3) -> String:
	var space: PhysicsDirectSpaceState3D = _main.get_world_3d().direct_space_state
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, target)
	ray.collision_mask = CameraRig.BLOCKS_VIEW
	var hit: Dictionary = space.intersect_ray(ray)
	if hit.is_empty():
		return ""
	var body: Node = hit["collider"]
	for found: Node in body.find_children("*", "GeometryInstance3D", true, false):
		if (found as GeometryInstance3D).layers != Layers.OUT_OF_SIGHT:
			return "%s (%s)" % [body.name, body.get_parent().get_parent().name]
	return ""


func _weight_collider() -> CollisionShape3D:
	for found: Node in _studio.find_children("*", "Area3D", true, false):
		var area: Area3D = found
		if area.gravity_space_override == Area3D.SPACE_OVERRIDE_REPLACE:
			return area.get_child(0) as CollisionShape3D
	return null


func _weight_shape() -> BoxShape3D:
	var collider: CollisionShape3D = _weight_collider()
	return collider.shape as BoxShape3D if collider != null else BoxShape3D.new()


static func _window(
	called: String,
	x: float,
	z: float,
	width: float,
	turn: float = 0.0,
	sill: float = 0.7,
	top: float = 2.2
) -> Dictionary:
	return {
		"kind": "window",
		"name": called,
		"at": [x, 0, z],
		"turn": turn,
		"width": width,
		"sill": sill,
		"top": top
	}


func _silly_windows() -> Level:
	var level: Level = Level.new()
	level.name = "windows"
	level.pieces.append({"kind": "studio_room", "name": "room", "at": [0, 0, 0], "size": [6, 3, 6]})
	(
		level
		. pieces
		. append_array(
			[
				_window("in the door", 0.0, 0.43, 1.0),
				_window("left", -2.0, 0.43, 1.2),
				_window("on top of left", -1.8, 0.43, 1.2),
				_window("in the air", 0.0, 3.0, 1.0),
				_window("wider than a wall", 3.0, 3.0, 40.0, 90.0),
				_window("over the ceiling", 0.0, 6.4, 1.0, 180.0, 0.5, 9.0),
			]
		)
	)
	return level


func _kicks(tempo: float, steps: int) -> Song:
	var song: Song = Song.new()
	song.tempo = tempo
	song.length = steps
	for step: int in range(0, steps, 4):
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	return song


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _says(lines: PackedStringArray, what: String) -> bool:
	for line: String in lines:
		if line.contains(what):
			return true
	return false
