extends GearCase
## Iteration 18, package F1 (`docs/specs/22-levels-you-build.md`, section
## 10): studios for progression, swapped as you play. The two samples more
## (a club's back room, a mansion's studio with everything twice) built and
## played; the Try: the bedroom, then the back room, then the mansion, from
## the god mode panel's WORLD page, the loop made in the bedroom coming along
## and heard in the mansion, the party's song and the guests as they were; a
## part on a track the new studio has no instrument for playing on, listed;
## `--studio=NAME`; ten swaps leaving nothing behind.

const BEDROOM: String = "bedroom"
const BACK_ROOM: String = "back_room"
const MANSION: String = "mansion"
const CROWD_SEED: int = 3
const GUESTS: int = 24
## How long a swap may take to arrive, on a busy machine.
const SWAP_SECONDS: float = 20.0
## How loud a part is when it is heard.
const HEARD: float = 0.05

var _studio: Studio


func test_the_back_room_is_built_and_played() -> void:
	await _start(Level.studio_named(BACK_ROOM))
	eq(_studio.level.name, "A club's back room", "the back room")
	eq(_studio.facts.problems, PackedStringArray(), "nothing wrong with it")
	eq(_studio.synths.size(), 2, "two synthesizers")
	var song: Song = _studio.music.song
	eq(_studio.synth_1.track, song.track_index(&"bass"), "SYNTH 1 on the bass")
	eq(_studio.synth_2.track, song.track_index(&"keys"), "SYNTH 2 on the keys")
	eq(_studio.all(StudioFacts.DRUMS).size(), 1, "a drum machine")
	check(_studio.pot != null and _studio.chord_bar != null, "the Bop Pot and the Chord Bar")
	check(_studio.lug == null and _studio.crank == null, "and no other easy machine")
	check(_studio.laptop != null and _studio.sofa != null, "a laptop and a sofa")
	check(_main.cartridges.has_crate, "the crate")
	eq(_studio.pot.plug.instrument, _studio.drums, "the Bop Pot into the drum machine")
	eq(_studio.chord_bar.plug.instrument, _studio.synth_2, "the Chord Bar into SYNTH 2")
	var library: CartridgeLibrary = _main.cartridges.library
	for genre: String in ["house", "techno"]:
		check(library.bay_for(genre) != null, "the %s bay" % genre)
	check(library.own_bay != null, "and YOURS")
	eq(library.bays.size(), 3, "and no other")
	for bay: CartridgeShelf in library.bays:
		check(
			_studio.contains(bay.global_transform * Vector3(0.0, 1.0, 0.0)),
			"the %s bay stands in the room" % bay.genre
		)
	_studio.chord_bar.set_rhythm(ChordBarStyle.HOLD)
	check(not song.tracks[song.track_index(&"keys")].is_empty(), "the Chord Bar writes SYNTH 2")
	await _each_in_reach()
	_finish()


func test_the_mansion_has_everything_twice() -> void:
	await _start(Level.studio_named(MANSION))
	eq(_studio.level.name, "A mansion's studio", "the mansion")
	var box: StudioBox = _studio.box
	check(Vector3(box.across, box.high, box.deep).is_equal_approx(Vector3(20, 4.2, 12)), "big")
	eq(_studio.layout.holes.size(), 5, "the doorway and four windows")
	var song: Song = _studio.music.song
	var tracks: PackedStringArray = PackedStringArray()
	for synth: SynthKeyboard in _studio.synths:
		tracks.append(String(song.tracks[synth.track].id))
	eq(tracks, StudioFacts.SYNTH_TRACKS, "six synthesizers, on every track the studio plays")
	var sets: Array[int] = []
	for drums: Variant in _studio.all(StudioFacts.DRUMS):
		sets.append((drums as DrumMachine).drum_set)
	eq(sets, [0, 2] as Array[int], "two drum machines, on the first set and the third")
	eq(_studio.gear.dark.size(), 0, "nothing dark")
	for what: String in StudioFacts.EASY_MACHINES:
		eq(_studio.all(StudioFacts.EASY, what).size(), 2, "two of the %s" % what)
	eq(_studio.all(StudioFacts.LAPTOP).size(), 2, "two laptops")
	eq(_main.cartridges.library.bays.size(), 8, "every bay")
	# Eight machines that write a synthesizer, six jacks: two start unplugged,
	# and that is all that is said of it.
	var said: PackedStringArray = _studio.facts.problems
	eq(said.size(), 2, "two things said: %s" % said)
	for problem: String in said:
		check(problem.contains("starts unplugged"), "a machine with no free jack: %s" % problem)
	var lug_2: Lug = _studio.get(&"lug_2")
	eq(_studio.lug.plug.instrument, _studio.synth_1, "the Lug into SYNTH 1")
	eq(lug_2.plug.instrument, _studio.get(&"synth_6"), "LUG 2 into SYNTH 6")
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	lug_2.choose_groove(LugGrooves.OFFBEAT)
	check(not song.tracks[song.track_index(&"bass")].is_empty(), "the Lug writes the bass")
	check(not song.tracks[song.track_index(&"lead_3")].is_empty(), "LUG 2 writes lead 3")
	await _each_in_reach()
	_finish()


## The game's studios to start from are written the kit's way, the back room
## with nothing wrong.
func test_the_samples_are_written_the_kit_s_way() -> void:
	for called: String in [BACK_ROOM, MANSION]:
		var level: Level = Level.studio_named(called)
		check(level != null and level.is_studio(), "%s is a studio of the game's" % called)
		if level == null:
			continue
		eq(level.to_text(), FileAccess.get_file_as_string(level.path), "%s, the kit's way" % called)
		check(Level.studio_names().has(called), "%s is in the list of studios" % called)
	var facts: LevelFacts = LevelFacts.of(Level.studio_named(BACK_ROOM), false)
	eq(facts.problems, PackedStringArray(), "nothing wrong with the back room")


## The Try: in the playground with the bedroom, a loop made at the Lug and
## played; from the panel, the back room, then the mansion; the loop comes
## along on SYNTH 1 each time and is heard in the mansion. The party's song
## and the guests stay as they were.
func test_the_bedroom_then_the_back_room_then_the_mansion_from_the_panel() -> void:
	var party: Song = await _party()
	await _start(Level.studio_named(BEDROOM))
	var bass: int = _studio.music.song.track_index(&"bass")
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	var loop: String = JSON.stringify(_notes(_studio.music.song, bass))
	check(_notes(_studio.music.song, bass).size() > 4, "a loop written on SYNTH 1's bass")
	_main.focus(_studio.lug)
	await _frames(2)
	_studio.music.set_playing(true)
	_main.leave()
	await _frames(2)
	# (Up from the Lug turned to the bedroom's back wall, inside the room.)
	var up_at: Vector3 = _studio.own(_main.player.global_position)
	check(_studio.box.floor_area().has_point(Vector2(up_at.x, up_at.z)), "up from the Lug, inside")
	# The panel, on WORLD: Studio, the back room, SWAP with the pointer.
	var god: GodMode = _main.god
	god.open("WORLD")
	await _frames(2)
	var studios: PackedStringArray = god.book.find(&"level.studio").options
	eq(studios, Level.studio_names(), "every studio, the game's and yours")
	eq(studios[god.value(&"level.studio")], BEDROOM, "on the one it has")
	check(god.says(&"level.studio.load").contains("now: bedroom"), "the panel says which")
	check(god.says(&"level.studio.parts").contains("BASS here"), "and what is on SYNTH 1")
	check(god.set_value(&"level.studio", studios.find(BACK_ROOM)), "the back room chosen")
	var old: int = _main.get_instance_id()
	_click_on(god, "level.studio.load")
	check(await _swapped(old), "the game is built again")
	check(not is_instance_id_valid(old), "the old one gone")
	await _arrived_in(BACK_ROOM, loop, bass)
	god = _main.god
	check(god.is_open(), "the panel up again")
	eq(god.panel.page_name(), "WORLD", "on its page")
	eq(studios[god.value(&"level.studio")], BACK_ROOM, "on the back room")
	check(Music.playing and Music.song == party, "the party's song plays on")
	# Then the mansion.
	check(god.set_value(&"level.studio", studios.find(MANSION)), "the mansion chosen")
	old = _main.get_instance_id()
	check(god.press(&"level.studio.load"), "and swapped")
	check(await _swapped(old), "the game is built again")
	await _arrived_in(MANSION, loop, bass)
	check(Music.playing and Music.song == party, "the party's song plays on")
	var heard: Callable = func() -> bool: return _studio.music.track_level(bass) > HEARD
	check(await _within(heard, 10.0), "the bedroom's loop is heard in the mansion")
	check(_studio.synth_1.track == bass, "on its SYNTH 1")
	_finish()


## A part on a track the new studio has no instrument for: made in the
## mansion on SYNTH 6 (lead 3) and DRUM MACHINE 2 (the third set), the
## bedroom has neither; they play on there, and are listed.
func test_a_part_with_nowhere_to_go_plays_on_and_is_listed() -> void:
	await _party()
	await _start(Level.studio_named(MANSION))
	var song: Song = _studio.music.song
	var bass: int = song.track_index(&"bass")
	var lead_3: int = song.track_index(&"lead_3")
	var kick_3: int = song.track_index(&"kick_3")
	(_studio.get(&"lug_2") as Lug).choose_groove(LugGrooves.OFFBEAT)
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	for step: int in [0, 4, 8, 12]:
		_studio.music.put_note(kick_3, step)
	check(not song.tracks[lead_3].is_empty() and not song.tracks[kick_3].is_empty(), "written")
	eq(StudioSwap.homeless(_studio), [] as Array[int], "each on an instrument in the mansion")
	_main.focus(_studio.lug)
	await _frames(2)
	_studio.music.set_playing(true)
	_main.leave()
	var old: int = _main.get_instance_id()
	check(_main.god.load_level("", BEDROOM), "the bedroom asked for")
	check(await _swapped(old), "the game is built again")
	eq(_studio.level.name, "A bedroom", "in the bedroom")
	check(_studio.music.song == song, "the same song")
	eq(StudioSwap.homeless(_studio), [kick_3, lead_3] as Array[int], "two parts with nowhere here")
	var says: String = _main.god.says(&"level.studio.parts")
	check(says.contains("BASS here"), "the bass on SYNTH 1: %s" % says)
	check(
		says.contains("no instrument here for DRUMS 3, LEAD 3, playing on"), "the rest: %s" % says
	)
	check(_studio.music.playing, "the studio's song plays on")
	var heard: Callable = func() -> bool:
		return (
			_studio.music.track_level(lead_3) > HEARD and _studio.music.track_level(kick_3) > HEARD
		)
	check(await _within(heard, 10.0), "lead 3 and the third set's kick heard in the bedroom")
	_finish()


## `--studio=NAME` starts the game with that studio, in any level; one that
## is not there leaves the level's own.
func test_the_command_line_chooses_the_studio() -> void:
	var asked: Level = StudioSwap.chosen(PackedStringArray(["--aliens=4", "--studio=back_room"]))
	check(asked != null and asked.name == "A club's back room", "the back room asked for")
	check(StudioSwap.chosen(PackedStringArray(["--studio=no_such_studio"])) == null, "none such")
	check(StudioSwap.chosen(PackedStringArray()) == null, "none asked")
	await _start(asked, Level.named("shady_club"))
	eq(_main.level.name, "The shady club", "in the shady club")
	eq(_studio.level.name, "A club's back room", "onto the back room")
	eq(_studio.synths.size(), 2, "built")
	_finish()


## Ten swaps back and forth: the game is built ten times and nothing of the
## games before is left (nodes and objects, the song players and their
## streams, the stage's strips, the studio's tracks); no frame stands still
## for long.
func test_ten_swaps_leave_nothing_behind() -> void:
	await _party()
	await _start(Level.studio_named(BEDROOM))
	_studio.lug.choose_groove(LugGrooves.BOUNCE)
	var longest: Array[int] = [0]
	var last: Array[int] = [Time.get_ticks_usec()]
	var timing: Callable = func() -> void:
		var now: int = Time.get_ticks_usec()
		longest[0] = maxi(longest[0], now - last[0])
		last[0] = now
	get_tree().process_frame.connect(timing)
	var before: Dictionary = {}
	var studios: PackedStringArray = PackedStringArray([BACK_ROOM, BEDROOM])
	for turn: int in 10:
		var old: int = _main.get_instance_id()
		check(_main.god.load_level("", studios[turn % 2]), "swap %d" % turn)
		check(await _swapped(old), "swap %d arrived" % turn)
		check(_studio.music.song.tracks[_studio.synth_1.track].notes.size() > 4, "the loop along")
		if turn == 1:
			await wall_seconds(1.0)
			before = _counts()
	await wall_seconds(1.0)
	var after: Dictionary = _counts()
	get_tree().process_frame.disconnect(timing)
	var most: int = roundi(longest[0] / 1000.0)
	print("swapping studios: before %s, after %s" % [before, after])
	print("swapping studios: the longest frame %d ms" % most)
	for exact: String in ["song players", "audio players", "stage's strips", "studio tracks"]:
		eq(after[exact], before[exact], "as many %s" % exact)
	for counted: String in ["nodes in the tree", "nodes", "orphan nodes", "objects"]:
		var grew: int = int(after[counted]) - int(before[counted])
		var allowed: int = roundi(float(before[counted]) * 0.01) + 50
		check(grew < allowed, "%s: %d more (%d allowed)" % [counted, grew, allowed])
	check(most < 15000, "no frame stood still: the longest %d ms" % most)
	_finish()


# --- helpers ---


## The party plays a song of its own (a kick on every beat), which the swaps
## must leave as it is.
func _party() -> Song:
	await get_tree().process_frame
	var song: Song = Song.new()
	song.name = "Party"
	for step: int in [0, 4, 8, 12]:
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	return song


func _start(studio: Level, level: Level = null) -> void:
	await get_tree().process_frame
	Music.armed.clear()
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	_main.set(&"alien_count", GUESTS)
	_main.set(&"studio_level", studio)
	_main.set(&"start_in_studio", true)
	if level != null:
		_main.set(&"level", level)
	add_child(_main)
	_studio = _main.get(&"studio")
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	if is_instance_valid(_main):
		_main.queue_free()
	_main = null


## Whether the game was built again in place of the one with that id: then
## `_main` and `_studio` are the new one's.
func _swapped(old: int) -> bool:
	var arrived: Callable = func() -> bool:
		for child: Node in get_children():
			if child.get_instance_id() != old and child.scene_file_path == MAIN.resource_path:
				return child.is_node_ready()
		return false
	if not await _within(arrived, SWAP_SECONDS):
		return false
	for child: Node in get_children():
		if child.get_instance_id() != old and child.scene_file_path == MAIN.resource_path:
			_main = child
	_studio = _main.get(&"studio")
	await _frames(2)
	return true


## In the new studio: the loop came along on its SYNTH 1, which plays, the
## player inside its door, the same guests.
func _arrived_in(called: String, loop: String, bass: int) -> void:
	eq(_studio.level.path.get_file().get_basename(), called, "in the %s" % called)
	eq(JSON.stringify(_notes(_studio.music.song, bass)), loop, "the loop came along")
	eq(_studio.synth_1.track, bass, "on SYNTH 1's bass")
	check(_studio.music.playing, "and plays on")
	check(_studio.contains(_main.player.global_position), "the player inside its door")
	var crowd: Crowd = _main.room.crowd
	check(crowd.crowd_seed == CROWD_SEED and crowd.aliens.size() == GUESTS, "the same guests")
	check(_main.god.says(&"level.studio.parts").contains("BASS here"), "the panel says it")


func _notes(song: Song, track: int) -> Array:
	var found: Array = []
	for note: Note in song.tracks[track].notes:
		found.append([note.step, note.pitch, note.length])
	return found


## Each instrument of the studio in reach from where its piece says its
## player stands (the master is worked from the sofa's seat), and left the
## player is put down inside the room (turned to a wall, a machine's way off
## behind it was past the wall: `StudioGear._keep_the_way_off_inside`).
func _each_in_reach() -> void:
	for placed: StudioFacts.Placed in _studio.layout.placed:
		if not placed.built or not placed.kind in StudioFacts.INSTRUMENTS:
			continue
		if placed.kind == StudioFacts.MASTER:
			continue
		_main.player.stand(_studio.transform * placed.out(placed.stands))
		await _frames(3)
		var reach: Focusable = _main.nearest_in_reach()
		var placed_at: Vector3 = _studio.transform * placed.frame.origin
		check(
			reach != null and (reach as Node3D).global_position.distance_to(placed_at) < 0.01,
			"%s is in reach from where its player stands" % placed.name
		)
		if reach != null:
			await _leaves_inside(reach, placed.name)


## At an instrument and up again: the player is put down inside the room.
func _leaves_inside(gear: Focusable, called: String) -> void:
	_main.focus(gear)
	await _frames(2)
	_main.leave()
	await _frames(2)
	var at: Vector3 = _studio.own(_main.player.global_position)
	check(
		_studio.box.floor_area().has_point(Vector2(at.x, at.z)),
		"left, %s puts the player down inside the room (at %s)" % [called, at]
	)


func _within(condition: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## A click on an entry of the panel, by its id (`GodPanel`), with the pointer.
func _click_on(god: GodMode, what: String) -> void:
	var at: Vector2 = god.panel.capture_point("god/" + what)
	check(at != Vector2.INF, "%s is on the panel" % what)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _counts() -> Dictionary:
	return {
		"nodes in the tree": get_tree().get_node_count(),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphan nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"song players": get_tree().get_nodes_in_group(SongPlayer.PLAYERS).size(),
		"audio players":
		get_tree().root.find_children("*", "AudioStreamPlayer", true, false).size(),
		"stage's strips": Music.stage.entries.size(),
		"studio tracks": _studio.music.placed.size(),
	}
