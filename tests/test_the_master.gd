extends GearCase
## The studio's master (`MasterBox`, iteration 14, package A) in the game
## itself, worked with real mouse and key events on its parts found by id:
## walked up to and sat at; a starting point in one press, every knob but the
## volume; the knobs turned, and the master then the player's own; BYPASS
## heard and changing nothing; saved with the song, loaded with it, and the
## same master at the party when the song is played from the list; the god
## mode panel; the starting points against the songs they come from. And
## the loops the factory made in the studio, through their genre's master,
## written to `res://.shots/tests/master/` for `tools/render.sh`.

const CROWD_SEED: int = 3
const OUT: String = "res://.shots/tests/master/"
## How long the engine may take to report what it played, in seconds.
const HEARD_SECONDS: float = 3.0
## The studio loops of the song factory, one a genre, as they were made in
## the studio with nothing but its instruments (so with no master of their
## own), four bars each: the listening page's copies, from before the
## factory made them whole songs.
const LOOPS: Dictionary[StringName, String] = {
	SongShapes.LOFI: "res://auditions/2026-11-27-factory-lofi-boombap-dub/songs/late-train.json",
	SongShapes.BOOM_BAP:
	"res://auditions/2026-11-27-factory-lofi-boombap-dub/songs/crate-dust.json",
	SongShapes.DUB: "res://auditions/2026-11-27-factory-lofi-boombap-dub/songs/one-drop.json",
	SongShapes.HOUSE: "res://auditions/2026-11-27-studio-loops/songs/house-loop.json",
	SongShapes.TECHNO: "res://auditions/2026-11-27-factory-house-techno/songs/third-shift.json",
	SongShapes.SYNTHWAVE: "res://auditions/2026-11-27-factory-synthwave-dnb/songs/neon-coast.json",
	SongShapes.DRUM_AND_BASS:
	"res://auditions/2026-11-27-factory-synthwave-dnb/songs/night-bus-174.json",
}

var _studio: Studio
var _music: SongPlayer
var _box: MasterBox
var _player: Player


func test_sat_at_from_in_front_of_its_table() -> void:
	await _start(false)
	var front: Vector3 = _box.global_transform * Vector3(0.0, 0.0, -1.1)
	_player.global_position = front
	await _physics(5)
	check(_main.nearest_in_reach() == _box, "in front of its table the master is in reach")
	var prompted: Callable = func() -> bool: return _main.hud.prompt().contains("sit at the master")
	check(await _until(prompted), "and the prompt says what E does there")
	await _tap(Controls.INTERACT)
	check(_main.focused == _box and _box.focused, "the interact key sits the player at it")
	var seat: Vector3 = _studio.sofa.global_transform * StudioSofa.SIT_AT
	var off: Vector3 = _player.global_position - seat
	near(Vector2(off.x, off.z).length(), 0.0, 0.05, "on the sofa")
	var view: Vector3 = _box.global_transform * _box.close_view.from
	var there: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(there), "the camera goes over the seated player's head")
	for id: String in MasterBox.KNOBS:
		check(_in_picture(_box.part(id).touch_point()), "%s is in the picture" % id)
	for index: int in MasterBook.IDS.size():
		check(_in_picture(_box.part("start:%d" % index).touch_point()), "start:%d too" % index)
	for id: String in [MasterBox.PLAY_ID, MasterBox.BYPASS_ID]:
		check(_in_picture(_box.part(id).touch_point()), "and %s" % id)
	check(_in_picture(_box.body.needle.global_position), "and the meter")
	check(_no_hands(_box), "the pointer alone at it: no hands (iteration 17, package A)")
	var hinted: Callable = func() -> bool: return _main.hud.prompt().contains("starting point")
	check(await _until(hinted), "the hint says what the keys do")
	_hover("reverb_time")
	check(await _until(_outlined.bind(_box.part("reverb_time"))), "a knob under the pointer is lit")
	var named: Callable = _pointed_says.bind(_box.knob_words("reverb_time"))
	check(await _until(named), "and named with its value: %s" % _pointed_line())
	_key(KEY_TAB)
	var party: Callable = func() -> bool:
		return _in_picture(Vector3(0.0, 1.6, Playground.HALL_END - 3.0))
	check(await _until(party), "Tab looks out through the glass at the party")
	_key(KEY_TAB)
	_key(KEY_E)
	await _frames(3)
	check(_main.focused == null, "E gets up")
	await _physics(10)
	var stood: Vector3 = _box.to_local(_player.global_position)
	check(stood.z < -0.5, "in front of the table")
	check(_studio.contains(_player.global_position), "in the studio")


func test_a_starting_point_in_one_press() -> void:
	await _start()
	eq(_box.current(), MasterBook.PLAIN, "a new song's master is PLAIN")
	_music.set_param("volume", 0.7)
	_click("start:1")
	eq(_box.current(), SongShapes.LOFI, "LO-FI pressed: the master is lo-fi")
	for knob: String in MasterBook.KNOBS:
		near(_music.get_param(knob), _lofi(knob), 0.0001, "%s as the lo-fi song has it" % knob)
		near(float(_music.song.params.get(knob, NAN)), _lofi(knob), 0.0001, "%s in the song" % knob)
	near(_music.get_param("volume"), 0.7, 0.0001, "the volume left as it was")
	await _frames(2)
	var lit: GearButton = _box.part("start:1") as GearButton
	check(lit.glow() > GearLook.LIT_ENOUGH, "its button is lit, its lettering dark on it")
	check((_box.part("start:0") as GearButton).glow() < 0.2, "PLAIN's no more")
	eq(_box.readout()[0], "LO-FI", "the readout says so")
	_key(KEY_4)
	eq(_box.current(), SongShapes.DUB, "4 on the computer's keyboard: dub")
	near(_music.get_param("echo_feedback"), 0.55, 0.0001, "the echo piles up")
	near(_music.get_param("tape_wow"), 0.2, 0.0001, "a little wow")
	near(_music.get_param("tape_flutter"), 0.0, 0.0001, "and lo-fi's flutter gone")
	_key(KEY_1)
	eq(_box.current(), MasterBook.PLAIN, "1: plain again")
	for knob: String in MasterBook.KNOBS:
		var info: Dictionary = _music.param_info(knob)
		near(_music.get_param(knob), info["default"], 0.0001, "%s the engine's own" % knob)
	# Heard: the studio's engine plays the filter the song has.
	_click("start:2")
	_click(MasterBox.PLAY_ID)
	check(_music.playing, "PLAY plays the studio's song")
	var wanted: float = Param.position(_music.param_info("cutoff"), 9000.0)
	var heard: Callable = func() -> bool: return absf(_music.filter_open - wanted) < 0.01
	check(await _until(heard), "and boom bap's filter at 9 kHz is heard")


func test_the_knobs_make_it_yours() -> void:
	await _start()
	_click("start:4")
	eq(_box.current(), SongShapes.HOUSE, "house")
	var size: float = _music.get_param("reverb_time")
	_turn("reverb_time", -40.0)
	check(_music.get_param("reverb_time") > size, "a drag up makes the room bigger")
	eq(_box.current(), &"", "the master is no starting point now")
	eq(_box.from(), SongShapes.HOUSE, "but it came from house")
	eq(_box.readout()[0], "HOUSE, MADE YOURS", "and the readout says so")
	check(_box.readout()[1].begins_with("REVERB SIZE  "), "and what was turned")
	await _frames(2)
	check((_box.part("start:4") as GearButton).glow() > 0.3, "house's button stays half lit")
	var volume: float = _music.get_param("volume")
	_wheel("volume", -3)
	check(_music.get_param("volume") < volume, "the wheel turns the volume down")
	var turned: float = _music.get_param("volume")
	_click("start:5")
	near(_music.get_param("volume"), turned, 0.0001, "a starting point leaves the volume")
	_wheel("echo_time", 1)
	near(_music.get_param("echo_time"), 4.0, 0.0001, "the echo's time steps a step")
	check(_box.readout()[1].contains("A QUARTER"), "said as a musician says it")
	_press("cutoff", true)
	_release("cutoff")
	near(_music.get_param("cutoff"), 18000.0, 0.5, "a double click: the knob back to its own")


func test_bypass_is_heard_and_changes_nothing() -> void:
	await _start()
	_key(KEY_4)
	_music.set_playing(true)
	var info: Dictionary = _music.param_info("cutoff")
	var dub: float = Param.position(info, 8000.0)
	var at: Callable = func(where: float) -> bool: return absf(_music.filter_open - where) < 0.01
	check(await _until(at.bind(dub)), "dub's filter is heard")
	_key(KEY_B, true)
	check(_box.bypassed, "B held: bypassed")
	check(_box.part(MasterBox.BYPASS_ID).held, "the button is down under a finger")
	check(await _until(at.bind(1.0)), "heard through a plain master: the filter open")
	near(_music.get_param("cutoff"), 8000.0, 0.01, "while the song keeps its own")
	eq(_box.current(), SongShapes.DUB, "the master is still dub")
	eq(_box.readout()[1], "BYPASS: HEARD THROUGH A PLAIN MASTER", "the readout says what is heard")
	_key(KEY_B, false)
	check(not _box.bypassed, "let go")
	check(await _until(at.bind(dub)), "dub is heard again")
	_press(MasterBox.BYPASS_ID)
	check(_box.bypassed, "the pointer holds it too")
	check(await _until(at.bind(1.0)), "the filter open")
	_release(MasterBox.BYPASS_ID)
	check(await _until(at.bind(dub)), "and back")
	eq(_music.song.params.get("cutoff"), 8000.0, "nothing in the song was changed")


func test_saved_with_the_song_and_the_same_at_the_party() -> void:
	await _start()
	_music.set_param("tempo", 82.0)
	var kick: int = _music.song.track_index(&"kick")
	for beat: int in 4:
		_music.put_note(kick, beat * 4)
	_click("start:1")
	_turn("reverb_level", -20.0)
	_wheel("volume", -5)
	var master: Dictionary[String, float] = _master_of(_music)
	_music.song.name = "Master test"
	var path: String = _music.save_song()
	check(not path.is_empty(), "the studio's song is saved, with its master")
	var file: Song = Song.load_file(path)
	for knob: String in master:
		near(float(file.params.get(knob, NAN)), master[knob], 0.0001, "%s is in the file" % knob)
	# A new song: the master is plain again.
	_music.open_song(SongShelf.NEW_SONG)
	await _frames(2)
	eq(_box.current(), MasterBook.PLAIN, "a new song: plain")
	_music.open_song(path)
	await _frames(2)
	eq(_master_of(_music), master, "loaded again: the master it was saved with")
	eq(_box.from(), SongShapes.LOFI, "and the box can tell it came from lo-fi")
	eq(_box.readout()[0], "LO-FI, MADE YOURS", "and says so")
	# At the party, from the list.
	var entry: SongList.Entry = _main.songs.find(path)
	check(entry != null, "the song is in the list, as the player's own")
	if entry == null:
		return
	check(_main.play_song(entry), "and plays at the party")
	eq(_master_of(Music), master, "with the same master")
	var info: Dictionary = Music.param_info("cutoff")
	var lofi: Callable = func() -> bool:
		return absf(Music.filter_open - Param.position(info, 6500.0)) < 0.01
	check(await _until(lofi), "heard: lo-fi's filter on the party's engine too")


func test_the_god_mode_panel_works_the_studio_master() -> void:
	await _start(false)
	var god: GodMode = _main.god
	eq(god.value(&"master.start"), 0, "the panel says PLAIN")
	check(god.set_value(&"master.start", 6), "a starting point from the panel")
	eq(_box.current(), SongShapes.SYNTHWAVE, "synthwave")
	near(_music.get_param("reverb_time"), 2.6, 0.0001, "its big room")
	check(god.set_value(&"master.reverb_level", 0.25), "a knob from the panel")
	near(_music.get_param("reverb_level"), 0.25, 0.0001, "turned")
	check(god.says(&"master.reverb_level").contains("25%"), "and said as the box says it")
	eq(god.value(&"master.start"), -1, "the master no starting point now")
	check(god.press(&"master.bypass"), "BYPASS from the panel")
	check(_box.bypassed, "bypassed")
	check(god.press(&"master.bypass"), "and off")
	check(not _box.bypassed, "not")


## The game's rule since package A (before, only while a guided recipe was
## followed): the party, silent, takes the studio's tempo, so that the tempo
## set in the studio is the one heard.
func test_the_studio_tempo_is_heard_at_the_silent_start() -> void:
	await _start(false)
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	check(not _main.guides.is_following(), "no recipe is followed")
	_main.focus(_studio.laptop)
	_main.rig.snap()
	_gear = _studio.laptop
	await _frames(3)
	for click: int in 4:
		_click("tempo:1")
	eq(_music.song.tempo, 104.0, "FASTER four times on the studio's laptop: 104")
	var heard: Callable = func() -> bool: return Music.song.tempo == 104.0
	check(await _until(heard), "the silent party takes it: the studio is heard at 104")
	var party: Song = Song.new()
	party.tempo = 120.0
	party.tracks[0].put(Note.new(0))
	Music.load_song(party)
	_click("tempo:1")
	await _frames(5)
	eq(Music.song.tempo, 120.0, "a party with music in it keeps its own")
	# Silent again, and a tempo set at the party (the booth, a stage drum
	# machine): it stands until the studio's tempo changes.
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_param("tempo", 90.0)
	await _frames(5)
	eq(Music.song.tempo, 90.0, "a tempo set at the silent party stands")
	_click("tempo:1")
	var next: Callable = func() -> bool: return Music.song.tempo == 106.0
	check(await _until(next), "until the studio's next: heard at 106")


func test_the_starting_points_are_the_genre_songs_masters() -> void:
	await _start(false)
	eq(MasterBook.IDS.size(), 8, "PLAIN and seven genres")
	for id: StringName in MasterBook.SONGS:
		var song: Song = Song.load_file(MasterBook.SONGS[id])
		check(song != null, "%s's song is there" % id)
		if song == null:
			continue
		var wanted: Dictionary[String, float] = MasterBook.values_of(id, _music)
		var factory: Dictionary = MasterBook.FACTORY.get(id, {})
		var added: Dictionary = MasterBook.ADDED.get(id, {})
		for knob: String in MasterBook.KNOBS:
			var info: Dictionary = _music.param_info(knob)
			var expected: float = song.params.get(knob, info["default"])
			expected = float(added.get(knob, factory.get(knob, expected)))
			near(
				wanted[knob],
				expected,
				0.0001,
				"%s's %s as its song has it (and the factory, and the game)" % [id, knob]
			)
		check(not MasterBook.ABOUTS.get(id, "").is_empty(), "%s says what it is" % id)


func test_the_factory_loops_through_their_masters_for_the_ears() -> void:
	await _start()
	DirAccess.make_dir_recursive_absolute(OUT)
	for genre: StringName in LOOPS:
		check(_music.open_song(LOOPS[genre]), "%s's loop opens in the studio" % genre)
		await _frames(1)
		var name: String = String(genre).replace("_", "-")
		eq(_music.save_song(OUT.path_join("%s-plain.json" % name)).is_empty(), false, "kept plain")
		_click("start:%d" % MasterBook.IDS.find(genre))
		eq(_box.current(), genre, "%s's starting point pressed" % genre)
		check(not _music.save_song(OUT.path_join("%s-master.json" % name)).is_empty(), "kept")
	# One loop through every starting point.
	_music.open_song(LOOPS[SongShapes.HOUSE])
	for index: int in MasterBook.IDS.size():
		_click("start:%d" % index)
		var name: String = String(MasterBook.IDS[index]).replace("_", "-")
		check(not _music.save_song(OUT.path_join("house-loop-%s.json" % name)).is_empty(), name)


# --- helpers ---


func _start(focused: bool = true) -> void:
	await get_tree().process_frame
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.open_song(Studio.SONG)
	_box = _studio.master
	_gear = _box
	_player = _main.player
	await get_tree().process_frame
	await get_tree().physics_frame
	if not focused:
		return
	_main.focus(_box)
	_main.rig.snap()
	await _frames(3)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _lofi(knob: String) -> float:
	return MasterBook.values_of(SongShapes.LOFI, _music)[knob]


## Every knob of a song player's master, the volume too.
func _master_of(player: SongPlayer) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for knob: String in MasterBook.KNOBS + [MasterBook.VOLUME]:
		out[knob] = snappedf(player.get_param(knob), 0.0001)
	return out
