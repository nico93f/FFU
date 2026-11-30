extends GearCase
## Iteration 18, package B (`docs/specs/22-levels-you-build.md`): the studio
## as pieces. A studio is a level file of its own (`levels/studios/
## studio.json`, today's studio place for place), opened by a party level's
## `studio` piece (`room`); its instruments, furniture, library runs, book
## stand and crate are pieces; each easy machine's cable starts in the jack
## its piece names and is laid along the floor round what stands in the way
## (`CableWay`). Here: the file is today's studio, every place held against
## `Playground`'s; the game builds it as it stood; a studio of nothing but
## its room runs; a rearranged one (the drum machine where SYNTH 2 was, the
## Lug across the room, the Crank gone, a fifth synthesizer) is built and
## played, its cables laid round what is in their way; two of a kind run;
## the old levels and a copy of the user's own club open as they did; a
## copy of the studio made as `tools/level.sh new-studio` makes it; and the
## floor search always comes back.

const STUDIO: String = "res://levels/studios/studio.json"
const REARRANGED: String = "res://tests/data/studios/rearranged.json"
const MY_CLUB: String = "res://tests/data/levels/my_club.json"
const OUT: String = "res://.shots/tests/studio_files_%d"
const CROWD_SEED: int = 3
## However busy the machine, a search over a floor comes back within this.
const LONGEST: int = 5000

var _studio: Studio


func test_the_studio_s_file_is_today_s_studio_place_for_place() -> void:
	var level: Level = Level.studio_named(Level.STUDIO)
	check(level != null, "the game's studio is a file")
	if level == null:
		return
	eq(level.path, STUDIO, "in levels/studios/")
	check(level.is_studio(), "a studio's")
	eq(level.to_text(), FileAccess.get_file_as_string(STUDIO), "written the kit's way")
	var unread: Array[String] = []
	var pieces: Array[LevelPiece] = LevelKinds.pieces_of(level, unread)
	eq(unread.size(), 0, "every piece read (%s)" % ", ".join(unread))
	for index: int in pieces.size():
		eq(
			Level.line(LevelKinds.data_of(pieces[index])),
			Level.line(level.pieces[index]),
			"piece %d comes back as it was written" % index
		)
		pieces[index].free()
	var facts: LevelFacts = LevelFacts.of(level)
	eq(facts.problems, PackedStringArray(), "nothing is wrong with it")
	var studio: StudioFacts = facts.studio
	eq(studio.rooms, 1, "one room")
	# Where the playground has the studio, every place is today's.
	var door: Transform3D = Transform3D(Basis.IDENTITY, Playground.STUDIO_DOOR)
	var synths: Array[StudioFacts.Placed] = studio.of_kind(StudioFacts.SYNTH)
	eq(synths.size(), 4, "four synthesizers")
	var tracks: Array[String] = ["bass", "keys", "lead", "keys_3"]
	for index: int in synths.size():
		_near_place(
			door * synths[index].frame.origin,
			Playground.STUDIO_SYNTHS[index],
			"SYNTH %d" % (index + 1)
		)
		eq(synths[index].track, tracks[index], "SYNTH %d on %s" % [index + 1, tracks[index]])
		eq(
			synths[index].number,
			index + 1,
			"SYNTH %d is the %dth in the file" % [index + 1, index + 1]
		)
	var places: Dictionary[String, Vector3] = {
		"drum machine": Playground.STUDIO_DRUMS_AT,
		"bop pot": Playground.STUDIO_POT_AT,
		"laptop": Playground.STUDIO_LAPTOP_AT,
		"lug": Playground.STUDIO_LUG_AT,
		"chord bar": Playground.STUDIO_CHORD_BAR_AT,
		"crank": Playground.STUDIO_CRANK_AT,
		"mouth choir": Playground.STUDIO_MOUTH_CHOIR_AT,
		"master": Playground.STUDIO_MASTER_AT,
		"fader": Playground.STUDIO_FADER_AT,
		"sofa": Playground.STUDIO_SOFA_AT,
		"table": Playground.STUDIO_TABLE_AT,
		"book stand": Playground.STUDIO_BOOKS_AT,
	}
	for called: String in places:
		var placed: StudioFacts.Placed = studio.named(called)
		check(placed != null, "the %s is a piece" % called)
		if placed != null:
			_near_place(door * placed.frame.origin, places[called], "the %s" % called)
	near(
		rad_to_deg(studio.named("book stand").frame.basis.get_euler().y),
		-90.0,
		0.001,
		"the books' turn"
	)
	eq(studio.of_kind(StudioFacts.DRUMS)[0].drum_set, 0, "the drums on the first set")
	# The cables at the start, as today.
	var into: Dictionary[String, String] = {
		"lug": "synth 1",
		"chord bar": "synth 2",
		"crank": "synth 3",
		"bop pot": "drum machine",
		"mouth choir": "synth 4",
	}
	for machine: String in into:
		eq(studio.named(machine).into, into[machine], "the %s into %s" % [machine, into[machine]])
	check(studio.named("master").seated, "the master is worked from the sofa")
	var seat: Vector3 = door * studio.named("master").seat
	_near_place(seat, Playground.STUDIO_SOFA_AT + StudioSofa.SIT_AT, "from its seat")
	# The monitors turned in to the sofa, as they were.
	for called: String in ["monitor left", "monitor right"]:
		var monitor: StudioFacts.Placed = studio.named(called)
		var at: Vector3 = door * monitor.frame.origin
		var wanted: float = atan2(
			Playground.STUDIO_SOFA_AT.x - at.x, Playground.STUDIO_SOFA_AT.z - at.z
		)
		near(monitor.frame.basis.get_euler().y, wanted, 0.0001, "%s turned in to the sofa" % called)
	eq(studio.of_kind(StudioFacts.LIBRARY).size(), 2, "two runs of the library's bays")
	eq(studio.of_kind(StudioFacts.CRATE).size(), 1, "the crate of empties")
	_near_place(
		door * studio.of_kind(StudioFacts.CRATE)[0].frame.origin,
		Playground.STUDIO_TABLE_AT + Vector3(0.0, 0.76, 0.0),
		"the crate on its table"
	)
	# Its places by name are the playground's.
	var party: LevelFacts = LevelFacts.of(Level.open("res://levels/playground.json"))
	eq(party.studio_room, Level.STUDIO, "the playground opens onto it")
	var marked: Vector4 = party.markers["shelf"]
	_near_place(
		Vector3(marked.x, marked.y, marked.z), Vector3(-4.6, 0.0, 17.7), "the shelf's place"
	)
	near(marked.w, 90.0, 0.001, "facing the shelf")
	var studio_mark: Vector4 = party.markers["studio"]
	_near_place(Vector3(studio_mark.x, 0.0, studio_mark.z), Vector3(0.0, 0.0, 12.2), "the studio's")


func test_the_game_builds_today_s_studio_from_its_file() -> void:
	await _start()
	eq(_studio.level.path, STUDIO, "built from the game's studio file")
	for index: int in 4:
		var synth: SynthKeyboard = _studio.synths[index]
		_near_place(
			synth.global_position, Playground.STUDIO_SYNTHS[index], "SYNTH %d" % (index + 1)
		)
		eq(synth.title, "SYNTH %d" % (index + 1), "named on its body")
		eq(synth.gear_name, "studio_synth_%d" % (index + 1), "the tools' name")
	eq(_studio.synths.size(), 4, "four synthesizers")
	_near_place(_studio.drums.global_position, Playground.STUDIO_DRUMS_AT, "the drum machine")
	_near_place(_studio.lug.global_position, Playground.STUDIO_LUG_AT, "the Lug")
	_near_place(_studio.master.global_position, Playground.STUDIO_MASTER_AT, "the master")
	_near_place(_studio.sofa.global_position, Playground.STUDIO_SOFA_AT, "the sofa")
	near(_studio.master.stand_at.z, 0.87, 0.001, "worked from the sofa's seat")
	eq(
		_studio.instruments().size(),
		13,
		"four synthesizers, the drum machine, five easy machines, laptop, master, fader"
	)
	for gear: Variant in _studio.instruments():
		check(gear in _main.gear, "%s is gear the player can go to" % (gear as Node).name)
	# The library's bays stand as they did: lo-fi by the window on the -X wall,
	# the player's own by the window on the +X wall, drum and bass at the back.
	var library: CartridgeLibrary = _main.cartridges.library
	eq(library.bays.size(), 8, "eight bays")
	var lofi: CartridgeShelf = library.bay_for("lofi")
	near(lofi.global_position.x, -6.0, 0.0001, "lo-fi on the -X wall")
	near(lofi.global_position.z - lofi.length / 2.0, 14.5, 0.0001, "from the window's end")
	near(rad_to_deg(lofi.global_rotation.y), 0.0, 0.01, "facing +X")
	near(
		library.own_bay.global_position.z - library.own_bay.length / 2.0, 14.5, 0.0001, "yours too"
	)
	var dnb: CartridgeShelf = library.bay_for("drum-and-bass")
	near(dnb.global_position.z + dnb.length / 2.0, 21.19, 0.0001, "drum and bass to the back")
	near(absf(rad_to_deg(dnb.global_rotation.y)), 180.0, 0.01, "facing -X")
	_near_place(
		_main.cartridges.box.global_position,
		Playground.STUDIO_TABLE_AT + Vector3(0.0, 0.76, 0.0),
		"the crate"
	)
	near(
		_main.guides.books.stand.global_position.distance_to(Playground.STUDIO_BOOKS_AT),
		0.0,
		0.001,
		"the books on their stand"
	)
	# The cables: four straight as before, the Mouth Choir's found its way
	# round the drum machine's table.
	var cables: StudioCables = _studio.cables
	for cable: GearCable in cables.cables:
		check(cable.is_home(), "%s's cable starts in its jack" % cable.called)
		var bends: int = cable.way.size()
		if cable.machine == _studio.mouth_choir:
			check(bends > 2, "the Mouth Choir's way goes round (%d corners)" % bends)
		else:
			eq(bends, 2, "%s's lies straight, as before" % cable.called)
	check(
		cables.back_says().begins_with("The Lug's into SYNTH 1, the Chord Bar's into SYNTH 2"),
		"PLUG BACK says it: %s" % cables.back_says()
	)
	check(cables.back_says().ends_with("the Mouth Choir's into SYNTH 4."), "every cable")


## What a piece of the studio says it takes up (its stand-in in the editor,
## the warnings of pieces standing in each other, what the editor's cables go
## round) is what its instrument's body takes up, seen from above.
func test_each_piece_s_footprint_is_its_instrument_s() -> void:
	await _start()
	for placed: StudioFacts.Placed in _studio.layout.placed:
		if not placed.kind in StudioFacts.INSTRUMENTS or not placed.body.has_area():
			continue
		var instrument: Node3D = null
		for each: Variant in _studio.instruments():
			if (
				_studio.own((each as Node3D).global_position).distance_to(placed.frame.origin)
				< 0.001
			):
				instrument = each
		check(instrument != null, "%s is built where its piece is" % placed.name)
		if instrument == null:
			continue
		var back: Transform3D = instrument.global_transform.affine_inverse()
		var reach: Rect2 = Rect2()
		var floor_reach: Rect2 = Rect2()
		for found: Node in instrument.find_children("*", "CollisionShape3D", true, false):
			var shape: CollisionShape3D = found as CollisionShape3D
			if shape.shape == null or not shape.get_parent() is StaticBody3D:
				continue
			var box: AABB = (back * shape.global_transform) * _bounds_of(shape.shape)
			var flat: Rect2 = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			reach = flat if not reach.has_area() else reach.merge(flat)
			if box.position.y < 0.06:
				floor_reach = flat if not floor_reach.has_area() else floor_reach.merge(flat)
		check(
			placed.body.grow(0.02).encloses(reach),
			"%s's footprint %s holds its body %s" % [placed.name, placed.body, reach]
		)
		check(
			reach.grow(0.05).encloses(placed.body),
			"and is no bigger than it (%s, %s)" % [placed.body, reach]
		)
		if floor_reach.has_area():
			check(
				placed.foot.grow(0.02).encloses(floor_reach),
				(
					"%s's foot %s holds what stands on the floor %s"
					% [placed.name, placed.foot, floor_reach]
				)
			)
		else:
			check(
				not placed.foot.has_area(), "%s stands on nothing a cable goes round" % placed.name
			)


func _bounds_of(shape: Shape3D) -> AABB:
	if shape is BoxShape3D:
		var size: Vector3 = (shape as BoxShape3D).size
		return AABB(-size / 2.0, size)
	if shape is CylinderShape3D:
		var cylinder: CylinderShape3D = shape as CylinderShape3D
		var size: Vector3 = Vector3(cylinder.radius * 2.0, cylinder.height, cylinder.radius * 2.0)
		return AABB(-size / 2.0, size)
	return shape.get_debug_mesh().get_aabb()


func test_a_studio_of_nothing_but_its_room_runs() -> void:
	var bare: Level = Level.new()
	bare.name = "An empty room"
	bare.pieces.append({"kind": "studio_room", "name": "room", "at": [0, 0, 0]})
	await _start(bare)
	eq(_studio.instruments().size(), 0, "no instruments")
	eq(_studio.synths.size(), 0, "no synthesizers")
	check(_studio.drums == null and _studio.lug == null and _studio.laptop == null, "none of any")
	eq(_studio.cables.cables.size(), 0, "no cables")
	eq(_studio.cables.jacks.size(), 0, "no jacks")
	eq(_main.cartridges.library.bays.size(), 0, "no shelves")
	check(not _main.cartridges.has_crate, "no crate")
	eq(_main.guides.books.books.size(), 0, "no books")
	check(_main.god.says(&"studio.cables.back").begins_with("The cables"), "the panel still lists")
	check(_says(_studio.facts.problems, "no laptop"), "what it has not is said")
	# In through the door and out again.
	var player: Player = _main.player
	player.stand(_studio.transform * Vector3(0.0, 0.0, Studio.FRONT + 2.0))
	check(await _until(func() -> bool: return _studio.heard_inside > 0.99), "in the studio")
	player.stand(_studio.transform * Vector3(0.0, 0.0, -2.0))
	check(await _until(func() -> bool: return _studio.heard_inside < 0.01), "and out again")
	await _frames(10)
	check(is_instance_valid(_studio), "nothing broke")


func test_a_rearranged_studio_is_built_and_played() -> void:
	await _start(Level.open(REARRANGED))
	var layout: StudioFacts = _studio.layout
	eq(_studio.layout.check(), PackedStringArray(), "nothing missing")
	eq(_studio.synths.size(), 5, "five synthesizers")
	eq(_studio.crank, null, "the Crank gone")
	var five: SynthKeyboard = _studio.get("synth_5") as SynthKeyboard
	check(five != null, "SYNTH 5, by the recipes' name")
	if five == null:
		return
	eq(five.track, _studio.music.song.track_index(&"bass_3"), "on auto: bass 3, the next free")
	eq(_studio.synth_2.title, "SYNTH 2", "SYNTH 2 is still SYNTH 2")
	_near_place(
		_studio.own(_studio.synth_2.global_position), layout.named("synth 2").frame.origin, "moved"
	)
	_near_place(
		_studio.own(_studio.drums.global_position),
		layout.named("drum machine").frame.origin,
		"the drum machine where SYNTH 2 was"
	)
	# Each machine's cable in the jack its piece names; each writes there.
	var cables: StudioCables = _studio.cables
	eq(cables.cables.size(), 4, "four cables: the Crank's is gone")
	var lug: Lug = _studio.lug
	eq(lug.plug.instrument, _studio.synth_3, "the Lug into SYNTH 3, across the room")
	eq(_studio.chord_bar.plug.instrument, _studio.synth_2, "the Chord Bar into SYNTH 2")
	eq(_studio.pot.plug.instrument, _studio.drums, "the Bop Pot into the drum machine")
	eq(_studio.mouth_choir.plug.instrument, _studio.synth_4, "the Mouth Choir into SYNTH 4")
	lug.choose_groove(LugGrooves.BOUNCE)
	var lead: int = _studio.music.song.track_index(&"lead")
	check(not _studio.music.song.tracks[lead].is_empty(), "the Lug's groove on SYNTH 3's lead")
	check(
		_studio.music.song.tracks[_studio.music.song.track_index(&"bass")].is_empty(),
		"not the bass"
	)
	_studio.chord_bar.set_rhythm(ChordBarStyle.HOLD)
	var keys: int = _studio.music.song.track_index(&"keys")
	check(not _studio.music.song.tracks[keys].is_empty(), "the Chord Bar's on SYNTH 2's keys")
	# The cables lie along the floor through nothing, round the sofa and the
	# synthesizer in their way.
	var still: Callable = func() -> bool:
		return cables.cables.all(func(cable: GearCable) -> bool: return cable.rope.asleep)
	check(await _until_long(still, 900), "every cable comes to rest")
	for cable: GearCable in cables.cables:
		_lies_clear(cable)
	check(cables.cable_of(lug).way.size() > 2, "the Lug's goes round SYNTH 2")
	check(cables.cable_of(_studio.chord_bar).way.size() > 2, "the Chord Bar's round the sofa")
	# Each instrument is played from where its piece says its player stands.
	for placed: StudioFacts.Placed in layout.placed:
		if not placed.kind in [StudioFacts.SYNTH, StudioFacts.DRUMS, StudioFacts.LAPTOP]:
			continue
		_main.player.stand(_studio.transform * placed.out(placed.stands))
		await _frames(3)
		var reach: Focusable = _main.nearest_in_reach()
		var placed_at: Vector3 = _studio.transform * placed.frame.origin
		check(
			reach != null and (reach as Node3D).global_position.distance_to(placed_at) < 0.01,
			"%s is in reach from where its player stands" % placed.name
		)
	# Played: SYNTH 5's note on bass 3.
	await _sit(five)
	_click("step:0")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(not _studio.music.song.tracks[five.track].is_empty(), "a note at SYNTH 5 on bass 3")
	_main.leave()
	await _frames(2)


func test_two_of_a_kind_up_to_the_limits_run() -> void:
	var level: Level = Level.studio_named(Level.STUDIO)
	var more: Array[Dictionary] = [
		{"kind": "drum_machine", "name": "drums 2", "at": [-1.4, 0, 4.5], "drum_set": "3"},
		{"kind": "easy_machine", "name": "lug 2", "at": [4.6, 0, 6.6], "what": "lug", "into": ""},
		{"kind": "studio_laptop", "name": "laptop 2", "at": [-4.6, 0, 3.6]},
		{"kind": "party_fader", "name": "fader 2", "at": [-1.075, 0, 0.43]},
		{"kind": "book_stand", "name": "books 2", "at": [-3, 0, 4.5]},
		{"kind": "easy_machine", "name": "nonsense", "at": [0, 0, 3], "what": "kazoo"},
	]
	for index: int in 3:
		more.append(
			{"kind": "synth", "name": "extra %d" % index, "at": [-4.5 + index * 1.7, 0, 4.0]}
		)
	for piece: Dictionary in more:
		level.pieces.append(piece)
	var facts: LevelFacts = LevelFacts.of(level, false)
	var layout: StudioFacts = facts.studio
	# Since package C: any number of each, up to the tracks the engine plays.
	check(layout.named("drums 2").built, "a second drum machine is built")
	eq(layout.named("drums 2").drum_set, 2, "on the third set")
	check(layout.named("lug 2").built, "and a second Lug")
	check(layout.named("laptop 2").built, "and a second laptop")
	check(_says(layout.said_of("fader 2"), "one fader a studio"), "one fader a studio")
	check(not layout.named("fader 2").built, "a second is not built")
	check(not layout.named("books 2").built, "nor a second book stand")
	check(not layout.named("nonsense").built, "a machine the game has not is not built")
	check(layout.named("extra 0").built and layout.named("extra 1").built, "SYNTH 5 and 6 are")
	eq(layout.named("extra 1").track, "lead_3", "SYNTH 6 on lead 3")
	check(not layout.named("extra 2").built, "a seventh does not play")
	check(layout.named("extra 2").dark, "it stands dark")
	check(_says(layout.said_of("extra 2"), "six synthesizers"), "and says why")
	await _start(level)
	eq(_studio.synths.size(), 6, "six synthesizers play")
	eq(_studio.gear.dark.size(), 1, "the seventh stands dark")
	eq(_studio.all(StudioFacts.DRUMS).size(), 2, "two drum machines")
	eq(_studio.all(StudioFacts.EASY, "lug").size(), 2, "two Lugs")
	eq(_studio.all(StudioFacts.LAPTOP).size(), 2, "two laptops")
	eq(_studio.all(StudioFacts.FADER).size(), 1, "one fader")
	var synth_tracks: int = 0
	for track: int in _studio.music.placed:
		synth_tracks += 0 if _studio.music.song.tracks[track].is_drum() else 1
	eq(synth_tracks, 6, "the song player knows six synthesizers' tracks")
	await _frames(10)
	check(is_instance_valid(_studio), "and it runs")


func test_the_old_levels_and_the_user_s_club_open_as_they_did() -> void:
	# A copy of the user's own club (the play copy's my_levels/my_club.json,
	# read, never written): its studio piece says no room, and opens onto
	# today's studio.
	var club: Level = Level.open(MY_CLUB)
	check(club != null, "the user's club reads")
	eq(club.problems.size(), 0, "with nothing it cannot read")
	var facts: LevelFacts = LevelFacts.of(club)
	eq(facts.studio_room, Level.STUDIO, "its studio is the game's")
	eq(
		facts.problems,
		PackedStringArray(
			[
				"stage: no ramp leads up to it: only a jump or a throw gets there",
				"ramp: its top is not at the edge of a platform as high as it is"
			]
		),
		"what was said of it before, and nothing more"
	)
	var studio: Transform3D = facts.studio_door
	var shelf: Vector4 = facts.markers["shelf"]
	_near_place(Vector3(shelf.x, shelf.y, shelf.z), studio * Vector3(-4.6, 0.0, 4.7), "its shelf")
	# The game's own levels: their studio piece names today's.
	for path: String in [
		"res://levels/playground.json", "res://levels/shady_club.json", "res://levels/starter.json"
	]:
		var level: Level = Level.open(path)
		eq(LevelFacts.of(level).studio_room, Level.STUDIO, "%s opens onto the game's studio" % path)
	# A studio named that is not there: the game's own, and the level says so.
	var lost: Level = Level.open(MY_CLUB)
	for piece: Dictionary in lost.pieces:
		if piece["kind"] == "studio":
			piece["room"] = "no_such_studio"
	var said: LevelFacts = LevelFacts.of(lost)
	check(
		_says(said.problems, "there is no studio called no_such_studio"),
		"a studio not there is said"
	)
	# The user's club in the game: today's studio, behind its far wall.
	await _start(null, club)
	eq(_studio.level.path, STUDIO, "the game's studio")
	eq(_studio.synths.size(), 4, "with its four synthesizers")
	check(_studio.contains(Vector3(0.0, 1.0, 14.0)), "behind the club's far wall")


func test_a_studio_of_one_s_own_as_new_studio_makes_it() -> void:
	var out: String = OUT % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(out)
	var source: Level = Level.studio_named(Level.STUDIO)
	var where: String = out.path_join("my_studio.tscn")
	var root: StudioScene = StudioScene.for_studio(source, "my_studio")
	eq(root.snap, 0.05, "on a grid of 5 cm")
	var packed: PackedScene = PackedScene.new()
	eq(packed.pack(root), OK, "packed")
	root.free()
	eq(ResourceSaver.save(packed, where), OK, "written")
	var opened: Node = (
		(ResourceLoader.load(where, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)
		. instantiate()
	)
	var scene: StudioScene = opened as StudioScene
	check(scene != null, "a studio's scene")
	if scene == null:
		opened.free()
		return
	eq(scene.snap, 0.05, "still on its grid")
	eq(scene.to_level().to_text(), source.to_text(), "nothing lost: a copy of the game's studio")
	# Saved, its data beside it; and it opens as a studio by its path.
	var copy: Level = scene.to_level()
	check(copy.save(out.path_join("my_studio.json")), "its data beside it")
	scene.free()
	var again: Level = Level.studio_named(out.path_join("my_studio.json"))
	check(again != null and again.is_studio(), "read back as a studio")


## What F6 does on a studio's scene in Godot's editor: the game in the
## starter's hall with the studio as it is drawn on its wall, saved or not,
## the player just inside its door.
func test_a_studio_s_scene_run_by_itself_walks_it_in_the_starter() -> void:
	var root: StudioScene = StudioScene.new()
	add_child(root)
	root.from_level(Level.open(REARRANGED))
	root.level_name = "A studio being drawn"
	(root.get_node("synth 5") as LevelPiece).position = Vector3(-1.4, 0.0, 4.5)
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
	eq((game.get(&"room") as PartyRoom).level.name, "A new place", "in the starter's hall")
	eq(studio.level.name, "A studio being drawn", "with the studio as it is drawn")
	eq(studio.synths.size(), 5, "its five synthesizers")
	near(studio.own(studio.synths[4].global_position).z, 4.5, 0.001, "and its pieces as they are")
	var player: Player = game.get(&"player")
	check(studio.contains(player.global_position + Vector3.UP), "the player inside its door")
	check(studio.own(player.global_position).z < 2.0, "just inside")
	eq(root.pieces().size(), 0, "the drawing itself is put away")
	root.queue_free()
	await _frames(2)


func test_the_floor_search_always_comes_back() -> void:
	# Walls of boxes all across, leaving no way: nothing, at once.
	var shut: CableWay = CableWay.new(Rect2(-6.0, 0.4, 12.0, 10.4))
	shut.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 5.0)), Vector2(6.5, 0.3), 0.02)
	var started: int = Time.get_ticks_msec()
	var way: PackedVector3Array = shut.between(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, 9.0))
	eq(way.size(), 0, "no way across a wall")
	check(Time.get_ticks_msec() - started < LONGEST, "found out at once")
	check(shut.looked <= 40000, "each square looked at once (%d)" % shut.looked)
	# A floor of a kilometre: its squares grow, the search is bounded.
	var huge: CableWay = CableWay.new(Rect2(-500.0, -500.0, 1000.0, 1000.0))
	huge.add_box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector2(400.0, 1.0))
	started = Time.get_ticks_msec()
	way = huge.between(Vector3(0.0, 0.0, -300.0), Vector3(0.0, 0.0, 300.0))
	check(way.size() > 2, "a way round a long wall")
	check(huge.looked <= 40000, "on no more squares than its most (%d)" % huge.looked)
	check(Time.get_ticks_msec() - started < LONGEST, "in time")
	# No floor at all, and ends inside things: nothing, or straight.
	eq(CableWay.new(Rect2()).between(Vector3.ZERO, Vector3(5.0, 0.0, 0.0)).size(), 2, "straight")
	var packed: CableWay = CableWay.new(Rect2(-6.0, 0.4, 12.0, 10.4))
	for x: int in 12:
		for z: int in 10:
			packed.add_disc(Vector3(-5.5 + x, 0.0, 0.9 + z), 0.48, 0.02)
	started = Time.get_ticks_msec()
	packed.between(Vector3(-5.5, 0.0, 0.9), Vector3(5.5, 0.0, 9.9))
	check(Time.get_ticks_msec() - started < LONGEST, "a floor packed full comes back")
	# Round a box: the way keeps off it, and is clear.
	var round_it: CableWay = CableWay.new(Rect2(-6.0, 0.4, 12.0, 10.4))
	round_it.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 5.0)), Vector2(2.0, 0.5), 0.02)
	round_it.keep_off = 0.25
	way = round_it.between(Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, 8.0))
	check(way.size() > 2, "round a box in the way")
	for index: int in range(1, way.size()):
		check(round_it.clear(way[index - 1], way[index]), "each stretch of it clear")


# --- helpers ---


func _start(studio: Level = null, level: Level = null) -> void:
	await get_tree().process_frame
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


func _sit(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


func _near_place(at: Vector3, wanted: Vector3, what: String) -> void:
	check(at.distance_to(wanted) < 0.001, "%s at %s (%s)" % [what, wanted, at])


func _says(lines: PackedStringArray, what: String) -> bool:
	for line: String in lines:
		if line.contains(what):
			return true
	return false


func _until_long(condition: Callable, frames: int) -> bool:
	for frame: int in frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


## Every point of a cable on or over the floor and in no solid body of the
## room (asked of the physics engine), as `test_cables.gd` asks it.
func _lies_clear(cable: GearCable) -> void:
	var space: PhysicsDirectSpaceState3D = _main.get_world_3d().direct_space_state
	var ask: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	ask.collision_mask = Layers.WORLD
	var floor_y: float = _studio.global_position.y
	var points: PackedVector3Array = cable.lies()
	var inside: Array[String] = []
	for index: int in range(2, points.size() - 2):
		var at: Vector3 = points[index]
		check(at.y >= floor_y, "%s's point %d not under the floor" % [cable.called, index])
		ask.position = at
		for hit: Dictionary in space.intersect_point(ask):
			inside.append("%d in %s" % [index, (hit["collider"] as Node).get_parent().name])
	eq(inside, [] as Array[String], "%s's cable runs through nothing" % cable.called)
