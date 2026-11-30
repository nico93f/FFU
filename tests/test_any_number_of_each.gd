extends GearCase
## Iteration 18, package C (`docs/specs/22-levels-you-build.md`): any number
## of each. A studio's file places as many of each instrument as it likes:
## up to six synthesizers and two drum machines have a sound each (the six
## synth tracks and two sets of drums the studio's engine plays); a seventh
## synthesizer, or a third drum machine, stands dark and the editor says
## why; every easy machine, laptop and master is built; each is named for
## the tools, the recipes and the god mode panel. Here, the bar's "try" on a
## big studio (`tests/data/studios/big.json`: SYNTH 5, 6 and 7 along the
## left wall, a second drum machine, a second Lug into SYNTH 5, a second
## laptop and master): its pieces dealt, named and counted; built in the
## game; F6 on its scene, both Lugs writing and both drum machines played
## and heard; two laptops not fighting over the block shown; the editor's
## drawing of it; and today's studio named as it was.

const BIG: String = "res://tests/data/studios/big.json"
const CROWD_SEED: int = 3
## Where the songs of every track busy are written, for `tools/render.sh`.
const BUSY_IN: String = "res://.shots/tests/any_number_of_each"
const COUNTS: String = (
	"synthesizers 6 of 6, drum machines 2 of 2, easy machines 6, laptops 2, masters 2,"
	+ " instruments 19, 1 dark (no track left)"
)

var _studio: Studio
var _music: SongPlayer


func test_a_big_studio_s_pieces_are_dealt_named_and_counted() -> void:
	var layout: StudioFacts = LevelFacts.of(Level.open(BIG)).studio
	eq(layout.counts(), COUNTS, "counted against the limits")
	eq(layout.named("synth 5").track, "bass_3", "SYNTH 5 on auto: bass 3")
	eq(layout.named("synth 6").track, "lead_3", "SYNTH 6: lead 3, the last")
	var seventh: StudioFacts.Placed = layout.named("synth 7")
	check(seventh.dark and not seventh.built, "the seventh has no track left: it stands dark")
	eq(seventh.title, "SYNTH 7", "called SYNTH 7 all the same")
	check(_says(layout.said_of("synth 7"), "six synthesizers"), "and says why")
	check(_says(layout.said_of("synth 7"), StudioFacts.NO_TRACK), "NO TRACK LEFT")
	check(_says(layout.said_of("synth 7"), "name a track another plays"), "and what to do")
	eq(layout.named("drum machine 2").drum_set, 2, "the second drum machine on the third set")
	var names: Dictionary[String, Array] = {
		"synth 5": ["SYNTH 5", "synth_5", "studio_synth_5"],
		"synth 7": ["SYNTH 7", "synth_7", "studio_synth_7"],
		"drum machine": ["DRUM MACHINE 1", "drums", "studio_drums"],
		"drum machine 2": ["DRUM MACHINE 2", "drums_2", "studio_drums_2"],
		"lug": ["LUG 1", "lug", "lug"],
		"lug 2": ["LUG 2", "lug_2", "lug_2"],
		"chord bar": ["CHORD BAR", "chord_bar", "chord_bar"],
		"laptop": ["LAPTOP 1", "laptop", "studio_laptop"],
		"laptop 2": ["LAPTOP 2", "laptop_2", "studio_laptop_2"],
		"master 2": ["MASTER 2", "master_2", "master_2"],
		"fader": ["FADER", "fader", "party_fader"],
	}
	for called: String in names:
		var placed: StudioFacts.Placed = layout.named(called)
		eq([placed.title, placed.gear, placed.tools], names[called], "what %s is called" % called)
	eq(layout.named("lug 2").into, "synth 5", "LUG 2's cable into SYNTH 5")
	# Every instrument a name of its own, for the recipes and for the tools.
	var gear: Dictionary[String, bool] = {}
	var tools: Dictionary[String, bool] = {}
	for placed: StudioFacts.Placed in layout.placed:
		if placed.gear.is_empty():
			continue
		check(not gear.has(placed.gear), "%s's name is its own" % placed.gear)
		check(not tools.has(placed.tools), "and the tools' %s" % placed.tools)
		gear[placed.gear] = true
		tools[placed.tools] = true
	eq(gear.size(), 20, "nineteen instruments and the dark one, each named")
	# A third drum machine has no set left; one naming a set another plays,
	# and a synthesizer naming a track another plays, share it (said).
	var more: Level = Level.open(BIG)
	more.pieces.append(_drum_machine("drum machine 3", -2.6, 4.2, "auto"))
	more.pieces.append(_drum_machine("drum machine 4", -1.0, 3.6, "1"))
	more.pieces.append(
		{"kind": "synth", "name": "synth 8", "at": [0.0, 0, 3.8], "track": "bass", "label": "Low"}
	)
	more.pieces.append(
		{
			"kind": "easy_machine",
			"name": "lug 3",
			"at": [2.0, 0, 3.6],
			"what": "lug",
			"into": "synth 7"
		}
	)
	var shared: StudioFacts = LevelFacts.of(more).studio
	var third: StudioFacts.Placed = shared.named("drum machine 3")
	check(third.dark, "a third drum machine stands dark")
	check(_says(shared.said_of("drum machine 3"), "two drum machines"), "and says why")
	var fourth: StudioFacts.Placed = shared.named("drum machine 4")
	check(fourth.built and fourth.drum_set == 0, "one naming the first set plays it")
	check(_says(shared.said_of("drum machine 4"), "same drums"), "sharing it, said")
	var eighth: StudioFacts.Placed = shared.named("synth 8")
	check(eighth.built and eighth.track == "bass", "a synthesizer naming the bass plays it")
	check(_says(shared.said_of("synth 8"), "same notes"), "with SYNTH 1, said")
	eq(eighth.title, "LOW", "and its label is its name")
	check(_says(shared.said_of("lug 3"), "stands dark"), "a cable into the dark one goes elsewhere")
	check(shared.named("lug 3").into != "synth 7", "into another")
	eq(
		shared.counts().get_slice(",", 0) + "," + shared.counts().get_slice(",", 1),
		"synthesizers 7 on 6 of 6 tracks, drum machines 3 on 2 of 2 sets",
		"the counts say what shares"
	)


func test_today_s_studio_is_called_as_it_was() -> void:
	var layout: StudioFacts = LevelFacts.of(Level.studio_named(Level.STUDIO)).studio
	eq(
		layout.counts(),
		(
			"synthesizers 4 of 6, drum machines 1 of 2, easy machines 5, laptops 1, masters 1,"
			+ " instruments 13"
		),
		"today's studio, counted"
	)
	var names: Dictionary[String, Array] = {
		"synth 1": ["SYNTH 1", "synth_1", "studio_synth_1"],
		"drum machine": ["DRUM MACHINE", "drums", "studio_drums"],
		"bop pot": ["BOP POT", "pot", "pot"],
		"lug": ["LUG", "lug", "lug"],
		"mouth choir": ["MOUTH CHOIR", "mouth_choir", "mouth_choir"],
		"laptop": ["LAPTOP", "laptop", "studio_laptop"],
		"master": ["MASTER", "master", "master"],
	}
	for called: String in names:
		var placed: StudioFacts.Placed = layout.named(called)
		eq([placed.title, placed.gear, placed.tools], names[called], "%s as it was" % called)
	await _start(Level.studio_named(Level.STUDIO))
	eq(_studio.drums.title, "", "the drum machine has no number on it")
	check(_studio.drums.get_node_or_null(^"Title") == null, "nothing printed on its table")
	eq(_studio.gear.dark.size(), 0, "nothing stands dark")
	eq(_studio.cables.jack_on(_studio.drums).called, "DRUM MACHINE", "its jack as it was")
	for gear: Variant in _studio.instruments():
		var instrument: Instrument = gear as Instrument
		var placed: StudioFacts.Placed = _studio.gear.facts_of(instrument)
		eq(instrument.gear_name, placed.tools, "%s: the tools' name as before" % placed.name)
	check(_studio.cables.back_says().begins_with("The Lug's into SYNTH 1"), "PLUG BACK as it said")
	check(_main.god.says(&"studio.into.pot").contains("the drum machine"), "its line as it was")
	await _finish()


func test_the_big_studio_is_built_every_one_named() -> void:
	var level: Level = Level.open(BIG)
	level.pieces.append(_drum_machine("drum machine 3", -2.6, 4.2, "auto"))
	await _start(level)
	var song: Song = _music.song
	eq(_studio.synths.size(), 6, "six synthesizers play")
	eq(_studio.all(StudioFacts.DRUMS).size(), 2, "two drum machines")
	eq(_studio.all(StudioFacts.EASY, "lug").size(), 2, "two Lugs")
	eq(_studio.all(StudioFacts.LAPTOP).size(), 2, "two laptops")
	eq(_studio.all(StudioFacts.MASTER).size(), 2, "two masters")
	eq(_studio.instruments().size(), 19, "nineteen instruments to play")
	var taken: Dictionary[String, bool] = {}
	for gear: Variant in _studio.instruments():
		var instrument: Instrument = gear as Instrument
		check(not taken.has(instrument.gear_name), "%s is a name of its own" % instrument.gear_name)
		taken[instrument.gear_name] = true
		check(instrument in _main.gear, "%s can be walked up to" % instrument.gear_name)
	var names: Dictionary[String, String] = {
		"synth_5": "studio_synth_5",
		"synth_6": "studio_synth_6",
		"drums_2": "studio_drums_2",
		"lug_2": "lug_2",
		"laptop_2": "studio_laptop_2",
		"master_2": "master_2",
	}
	for gear: String in names:
		var found: Instrument = _studio.get(gear) as Instrument
		check(found != null, "%s by the recipes' name" % gear)
		if found != null:
			eq(found.gear_name, names[gear], "%s to the tools" % gear)
	# The seventh synthesizer and the third drum machine stand dark.
	eq(_studio.gear.dark.size(), 2, "two stand dark")
	check(_studio.get("synth_7") == null and _studio.get("drums_3") == null, "no name gets them")
	for dark: Instrument in _studio.gear.dark:
		check(not dark in _main.gear, "nobody sits at %s" % dark.gear_name)
		eq(dark.process_mode, Node.PROCESS_MODE_DISABLED, "%s never runs" % dark.gear_name)
		check(dark.slot == null, "no slot")
		check(_studio.cables.jack_on(dark) == null, "no jack")
		check(_words_on(dark).contains(StudioFacts.NO_TRACK), "NO TRACK LEFT on its screen")
		for light: Node in dark.find_children("*", "Light3D", true, false):
			check(not (light as Light3D).visible, "its lights out")
		var solid: Array[Node] = dark.find_children("*", "CollisionObject3D", true, false)
		check(not solid.is_empty(), "it stands in the way")
		for body: Node in solid:
			eq(
				(body as CollisionObject3D).disable_mode,
				CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE,
				"solid though it does not run"
			)
	eq((_studio.gear.dark[0] as SynthKeyboard).title, "SYNTH 7", "SYNTH 7 dark")
	# Every track placed is the song's, a note or none.
	for id: StringName in [&"bass_3", &"lead_3", &"keys_3", &"kick_3", &"cymbal_b_3"]:
		check(song.track_index(id) in _music.placed, "%s is placed" % id)
		check(song.track_index(id) in _music.tracks_used(), "and the song's")
	eq(_music.synths_used().size(), 6, "six synth tracks")
	# The second drum machine.
	var drums_2: DrumMachine = _studio.get("drums_2") as DrumMachine
	eq(drums_2.drum_set, 2, "on the third set")
	eq(drums_2.tracks()[0], song.track_index(&"kick_3"), "its kick is kick 3")
	eq(drums_2.title, "DRUM MACHINE 2", "named")
	eq(_studio.drums.title, "DRUM MACHINE 1", "and the first numbered")
	check(_words_on(drums_2).contains("DRUM MACHINE 2"), "its name printed on its table")
	check(drums_2.prompt().contains("DRUM MACHINE 2"), "its prompt says it")
	eq(_studio.cables.jack_on(drums_2).called, "DRUM MACHINE 2", "and its jack")
	# The second Lug, into SYNTH 5.
	var lug_2: Lug = _studio.get("lug_2") as Lug
	var five: SynthKeyboard = _studio.get("synth_5") as SynthKeyboard
	eq(lug_2.plug.instrument, five, "LUG 2 is plugged into SYNTH 5")
	eq(lug_2.plug.title(), "SYNTH 5", "and says so")
	eq(_studio.cables.cable_of(lug_2).called, "LUG 2", "its cable called LUG 2")
	check(_studio.cables.cable_of(lug_2).is_home(), "in SYNTH 5's jack")
	check(
		_studio.cables.back_says().contains("the Lug 2's into SYNTH 5"),
		"PLUG BACK says it: %s" % _studio.cables.back_says()
	)
	# The god mode panel lists every one.
	eq(_main.god.says(&"studio.gear"), "In this studio: %s" % _studio.layout.counts(), "counted")
	for placed: StudioFacts.Placed in _studio.layout.placed:
		if placed.gear.is_empty():
			continue
		var line: String = _main.god.says(StringName("studio.gear.%s" % placed.gear))
		check(line.begins_with(placed.title), "%s has a line: %s" % [placed.title, line])
	check(_main.god.says(&"studio.gear.synth_7").contains("dark"), "the dark one says so")
	check(_main.god.says(&"studio.gear.lug_2").contains("into SYNTH 5"), "LUG 2 where it writes")
	check(_main.god.says(&"studio.gear.lug_2").contains("tools: lug_2"), "and the tools' name")
	check(_main.god.says(&"studio.gear.drums_2").contains("set 3"), "DRUM MACHINE 2's set")
	check(_main.god.says(&"studio.into.lug_2").begins_with("The Lug 2"), "in the easy machines")
	check(_main.god.says(&"studio.synth_6").contains("lead 3"), "SYNTH 6's line")
	eq(_main.god.says(&"studio.synth_7"), "", "and none for the dark one there")
	await _finish()


## The bar's try, as F6 on a studio's scene starts it: the game in the
## starter's hall with the big studio as drawn, both Lugs writing (into
## SYNTH 1 and SYNTH 5), a kick on each drum machine, played and heard.
func test_f6_on_a_big_studio_writes_with_both_lugs_and_plays_both_drum_machines() -> void:
	var root: StudioScene = StudioScene.new()
	add_child(root)
	root.from_level(Level.open(BIG))
	root.walk()
	await _frames(3)
	_main = null
	for child: Node in root.get_children():
		if child.get(&"studio") is Studio:
			_main = child
	check(_main != null, "the scene starts the game")
	if _main == null:
		root.queue_free()
		return
	_studio = _main.get(&"studio")
	_music = _studio.music
	_music.armed.clear()
	var song: Song = _music.song
	var tracks: Dictionary[String, int] = {}
	for id: String in ["bass", "bass_3", "kick", "kick_3"]:
		tracks[id] = song.track_index(StringName(id))
	await _go(_studio.lug)
	_click("groove:1")
	await _go(_studio.get("lug_2") as Instrument)
	_click("groove:2")
	check(not song.tracks[tracks["bass"]].is_empty(), "the Lug wrote SYNTH 1's bass")
	check(not song.tracks[tracks["bass_3"]].is_empty(), "LUG 2 wrote SYNTH 5's bass 3")
	eq((_studio.get("lug_2") as Lug).groove(), LugGrooves.WALK, "WALK on it")
	eq(_studio.lug.groove(), LugGrooves.BOUNCE, "BOUNCE on the first")
	await _go(_studio.drums)
	_click("step:0:0")
	await _go(_studio.get("drums_2") as Instrument)
	_click("step:0:4")
	check(song.tracks[tracks["kick"]].has_note(0), "a kick at DRUM MACHINE 1")
	check(song.tracks[tracks["kick_3"]].has_note(4), "and one at DRUM MACHINE 2, on kick 3")
	check(not song.tracks[tracks["kick"]].has_note(4), "each on its own set")
	# Played at DRUM MACHINE 2: both sets and SYNTH 5's bass 3 heard.
	_music.set_playing(true)
	var loudest: Dictionary[String, float] = {"kick": 0.0, "kick_3": 0.0, "bass_3": 0.0}
	var heard: Callable = func() -> bool:
		for id: String in loudest:
			loudest[id] = maxf(loudest[id], _music.track_level(tracks[id]))
		return loudest.values().all(func(level: float) -> bool: return level > 0.05)
	check(await _until(heard), "both drum machines and SYNTH 5 are heard: %s" % loudest)
	_music.set_playing(false)
	_main.leave()
	await _frames(2)
	root.queue_free()
	await _frames(2)


func test_two_laptops_do_not_fight_over_the_block_shown() -> void:
	await _start(Level.open(BIG))
	var first: StudioLaptop = _studio.laptop
	var second: StudioLaptop = _studio.get("laptop_2") as StudioLaptop
	check(first != null and second != null and first != second, "two laptops")
	await _go(first)
	var song: Song = Song.new()
	song.name = "Two parts"
	song.add_section("CHORUS", 4)
	song.arrangement = PackedInt32Array([0, 1])
	_music.load_song(song)
	await _frames(3)
	first.arrange.choose(1)
	await _frames(3)
	eq(_music.song.section, 1, "LAPTOP 1 shows its chosen block, the chorus")
	eq(second.arrange.chosen, 0, "LAPTOP 2's is still the first")
	_main.leave()
	await _frames(10)
	eq(_music.song.section, 1, "nobody at either: the one last used keeps it shown")
	await _go(second)
	await _frames(3)
	eq(_music.song.section, 0, "sat at LAPTOP 2: its block is shown")
	second.arrange.choose(1)
	await _frames(3)
	second.arrange.choose(0)
	await _frames(10)
	eq(_music.song.section, 0, "and stays, LAPTOP 1's chorus put back by nobody")
	await _finish()


## Every track the big studio's instruments play, busy at once (a hit every
## other step on each of the eighteen drums, a chord of three on every beat
## of each of the six synthesizers): the song is the studio's, saved for
## `tools/render.sh` (what the engine costs with all of them: the spec's
## "Measured"), with the same song on today's studio's thirteen tracks.
func test_every_track_of_a_big_studio_busy_at_once() -> void:
	await _start()
	var song: Song = _music.song
	for track: int in _music.placed:
		var notes: Array[Note] = []
		if song.tracks[track].is_drum():
			for step: int in range(0, Song.STEPS_PER_BAR, 2):
				notes.append(Note.new(step, Note.DRUM_PITCH, 90, 1))
		else:
			var root: int = song.tracks[track].home_pitch
			for step: int in range(0, Song.STEPS_PER_BAR, 4):
				for above: int in [0, 4, 7]:
					notes.append(Note.new(step, root + above, 90, 3))
		_music.write_notes(track, notes, Song.STEPS_PER_BAR)
	eq(_music.tracks_used().size(), 24, "twenty-four tracks: two sets of drums and six synths")
	for track: int in _music.tracks_used():
		check(not song.tracks[track].is_empty(), "%s is busy" % song.tracks[track].id)
	DirAccess.make_dir_recursive_absolute(BUSY_IN)
	song.name = "Every track of a big studio"
	var written: String = _music.save_song(BUSY_IN.path_join("every_track.json"))
	check(not written.is_empty(), "saved for the renderer")
	# Today's studio's tracks alone: the first set and SYNTH 4's keys 3.
	var today: Array[int] = []
	for track: int in _music.tracks_used():
		if song.tracks[track].set_index != 0 and song.tracks[track].id != &"keys_3":
			today.append(track)
	_music.clear_tracks(today)
	eq(_music.tracks_used().size() - today.size(), 13, "thirteen of today's studio's")
	song.name = "Every track of today's studio"
	check(not _music.save_song(BUSY_IN.path_join("today.json")).is_empty(), "saved too")
	await _finish()


func test_the_editor_draws_a_big_studio_and_says_why_the_seventh_is_dark() -> void:
	var root: StudioScene = StudioScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(Level.open(BIG))
	root.refresh()
	eq(root.counts, COUNTS, "the counts on the top node")
	check(_said_more(root).contains("synthesizers 6 of 6"), "and in what it says it drew")
	check(
		_says(root.problems, "synth 7: the studio's engine plays six synthesizers"),
		"the warning on the top node says why the seventh is dark"
	)
	var seventh: LevelPiece = root.get_node("synth 7")
	check(_says(seventh.problems, StudioFacts.NO_TRACK), "and on its piece")
	check(_words_on(seventh).contains("SYNTH 7, NO TRACK LEFT"), "its stand-in says it")
	var grey: bool = false
	for shape: Node in seventh.find_children("*", "MeshInstance3D", true, false):
		var paint: StandardMaterial3D = (shape as MeshInstance3D).material_override
		if paint != null and paint.albedo_color.is_equal_approx(StudioGearPiece.NOT_BUILT):
			grey = true
	check(grey, "drawn grey")
	check(_words_on(root.get_node("lug 2")).contains("LUG 2, INTO SYNTH 5"), "LUG 2 into SYNTH 5")
	check(root.cable_ways.has("lug 2"), "LUG 2's cable drawn on the floor")
	eq(root.lost, 0, "every cable finds its way")
	check(
		_words_on(root.get_node("drum machine 2")).contains("DRUM MACHINE 2, set 3"),
		"DRUM MACHINE 2 on set 3"
	)
	check(_words_on(root.get_node("laptop 2")).contains("LAPTOP 2"), "LAPTOP 2")
	var over_the_wall: String = ""
	for found: Node in root.find_children("*", "Label3D", true, false):
		if (found as Label3D).text.begins_with("synthesizers"):
			over_the_wall = (found as Label3D).text
	check(over_the_wall.contains("drum machines 2 of 2"), "the counts over the back wall")
	root.queue_free()
	await _frames(2)


# --- helpers ---


func _start(studio: Level = null) -> void:
	await get_tree().process_frame
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	Music.armed.clear()
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	_main.studio_level = studio if studio != null else Level.open(BIG)
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	if _main != null and is_instance_valid(_main):
		_music.set_playing(false)
		_main.leave()
		_main.queue_free()
		await _frames(2)


func _go(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


func _drum_machine(called: String, x: float, z: float, drum_set: String) -> Dictionary:
	return {"kind": "drum_machine", "name": called, "at": [x, 0, z], "drum_set": drum_set}


## Every word on a node and under it, in one line.
func _words_on(node: Node) -> String:
	var words: PackedStringArray = PackedStringArray()
	for found: Node in node.find_children("*", "Label3D", true, false):
		words.append((found as Label3D).text)
	return " | ".join(words)


func _said_more(root: StudioScene) -> String:
	return root.call(&"_said_more")


func _says(lines: PackedStringArray, what: String) -> bool:
	for line: String in lines:
		if line.contains(what):
			return true
	return false
