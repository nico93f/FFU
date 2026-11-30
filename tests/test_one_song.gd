extends GearCase
## Iteration 6, package I: one list of songs; and (since iteration 7's
## package H) the studio as the player's workbench. Through the game itself,
## with a fixed crowd: N and the list over the game (the key left of 1)
## loading a song into the party and not the studio; walking through the
## door with the party's song carrying on (since iteration 15's package S
## unheard in the studio with the fader by the door shut, its engine resting
## there); only the room the player can hear rendering, and the studio's song
## woken on the party's bar; the studio's own song (stopped, changed, a new song) while
## the party keeps its song; and the song factory's songs read back by every
## instrument in the studio.

const CROWD_SEED: int = 3
const WALK_FRAMES: int = 900
## Inside, a few steps past the door; outside, a few steps from it.
const IN: Vector3 = Vector3(0.0, 0.0, 16.6)
const OUT: Vector3 = Vector3(0.0, 0.0, 10.4)
## The lane left of the sofa, and the walkway behind it.
const LANE: float = -2.5
const BEHIND_SOFA: float = 20.8
const SCRATCH: String = "res://.shots/tests/one_song"
const LOOPS: String = "res://factory/categories/studio-loops/songs"
## The songs written for these tests: four bars at 120, a kick on every
## beat and a chord held over each bar.
const TEMPO: float = 120.0
const TITLES: Array[String] = ["Song A", "Song B", "Song C"]
## How far the song may be from where the clock says, in steps (a step is
## 125 ms at 120): the engine's reports come a mix block apart, 93 ms
## headless, and are heard after the output's delay.
const NEAR_STEPS: float = 4.0

var _player: Player
var _studio: Studio


func test_one_list_has_the_shipped_the_factory_s_and_the_player_s_songs() -> void:
	var factory: String = SCRATCH.path_join("factory")
	_factory_song(factory, "house", "late-night", "Late night", "waiting", "2026-11-28")
	_factory_song(factory, "house", "early-hours", "Early hours", "kept", "2026-11-27")
	_factory_song(factory, "house", "too-much", "Too much", "thrown", "2026-11-27")
	_factory_song(factory, "deep-dub", "no-about", "", "", "")
	# A folder an agent has started on, with no song file in it yet.
	DirAccess.make_dir_recursive_absolute(factory.path_join("house/songs/unfinished"))
	var own: String = SCRATCH.path_join("own")
	_song("Mine").save_file(own.path_join("mine.json"))
	var list: SongList = SongList.new()
	list.factory_dir = factory
	list.own_dir = own
	var all: Array[SongList.Entry] = list.entries()
	var shipped: int = Song.list_files(Song.TEMPLATE_DIR).size()
	var after: Array = all.slice(shipped).map(func(e: SongList.Entry) -> String: return e.title)
	eq(after, ["No about", "Early hours", "Late night", "Mine"], "the factory's, then the player's")
	for index: int in shipped:
		eq(all[index].source, SongList.Source.SHIPPED, "the shipped songs come first")
	eq(all[0].group(), "WITH THE GAME", "under WITH THE GAME")
	eq(all[shipped].group(), "DEEP DUB", "a category is its folder's name")
	check(all[shipped].new, "a song with no verdict is new")
	eq(all[shipped + 1].group(), "HOUSE", "the next category, by name")
	check(not all[shipped + 1].new, "a kept one is not new")
	check(all[shipped + 2].new, "one waiting for the user's verdict is")
	eq(all[shipped + 3].group(), "YOURS", "the player's own come last")
	eq(all[shipped + 2].about, "120 BPM  C MAJOR", "with its tempo and key")
	list.current = all[all.size() - 1].path
	eq(list.next_after().path, all[0].path, "after the last, the first again")
	var song: Song = SongList.song_of(all[shipped + 2])
	eq(song.name, "Late night", "a factory song is called by the title it has on the list")
	# The real folder: the loops made in the studio (since iteration 7 their
	# full songs, which wait for the user's verdict).
	var real: Array[SongList.Entry] = SongList.new().entries()
	var loops: Array = real.filter(
		func(e: SongList.Entry) -> bool: return e.category == "studio-loops"
	)
	var titles: Array = loops.map(func(e: SongList.Entry) -> String: return e.title)
	check(titles.has("House loop") and titles.has("Lo-fi loop"), "the studio loops: %s" % [titles])
	check(
		loops.all(func(e: SongList.Entry) -> bool: return e.source == SongList.Source.FACTORY),
		"the factory's"
	)


func test_n_and_the_list_over_the_game_load_a_song_into_the_party() -> void:
	await _start()
	var studio_song: String = _studio.music.song.to_json()
	# The keys are named in the god mode panel since iteration 12, each beside
	# its entry; the hint line names the panel's key.
	var hinted: Callable = func() -> bool: return _main.hud.prompt().contains("TAB  god mode")
	check(await _until(hinted), "the hints name the panel's key")
	eq(_main.god.says(&"song.next"), "Next song:   [N]", "the panel names N")
	eq(_main.god.says(&"song.list"), "Pick a song:   [`]", "and the key for the list")
	await _tap(Controls.NEXT_SONG)
	eq(Music.song.name, "Song A", "N loads the first song of the list into the party")
	eq(_studio.music.song.to_json(), studio_song, "and not into the studio, which keeps its own")
	eq(_studio.music.shares, null, "sharing nothing")
	check(_main.picker.said().contains("SONG A"), "a line over the game says so")

	_key(KEY_QUOTELEFT)
	var picker: SongPicker = _main.picker
	check(picker.showing, "the key left of 1 opens the list")
	eq(picker.entries.size(), 3, "with every song on it")
	eq(picker.chosen, 0, "the one playing chosen")
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	eq(picker.chosen, 2, "the arrows choose")
	var things: int = _main.sandbox.pool.things.size()
	_key(KEY_T)
	var from: Vector3 = _player.global_position
	_hold(KEY_W, true)
	await _physics(20)
	check(_player.global_position.distance_to(from) < 0.05, "while it shows, nobody walks")
	_hold(KEY_W, false)
	eq(_main.sandbox.pool.things.size(), things, "and the sandbox's keys do nothing")
	_key(KEY_ENTER)
	check(not picker.showing, "Enter loads the song and puts the list away")
	eq(Music.song.name, "Song C", "in the party")
	eq(_studio.music.song.to_json(), studio_song, "not in the studio")
	await _tap(Controls.NEXT_SONG)
	eq(Music.song.name, "Song A", "N goes on from the song chosen there")

	_key(KEY_QUOTELEFT)
	_mouse_on(picker.capture_point("songs/row:1"), true)
	_mouse_on(picker.capture_point("songs/row:1"), false)
	check(not picker.showing, "a click on a song loads it")
	eq(Music.song.name, "Song B", "into the party")
	_key(KEY_QUOTELEFT)
	_key(KEY_ESCAPE)
	check(not picker.showing, "Esc puts the list away")
	eq(_main.focused, null, "and does nothing else")

	# At an instrument: the list takes the keys before it does.
	_gear = _studio.synth_2
	_main.focus(_studio.synth_2)
	_main.rig.snap()
	await _frames(3)
	_key(KEY_QUOTELEFT)
	check(picker.showing, "the list opens at an instrument too")
	_key(KEY_A, true)
	await _frames(3)
	check(_studio.synth_2.held_parts().is_empty(), "and its keys are not the keyboard's")
	_key(KEY_A, false)
	_key(KEY_UP)
	_key(KEY_ENTER)
	eq(Music.song.name, "Song A", "a song loaded there goes to the party")
	eq(_studio.music.song.to_json(), studio_song, "and not to the studio")
	check(_main.focused == _studio.synth_2, "and the player is still at the keyboard")
	_key(KEY_ESCAPE)


func test_through_the_door_the_party_plays_on_resting_unheard_in_the_studio() -> void:
	await _start()
	await _tap(Controls.NEXT_SONG)
	var still: Callable = func() -> bool: return _studio.music.resting
	check(await _until(still), "the studio's song, stopped, rests")
	var started: float = _seconds()
	var studio_frames: int = _studio.music.frames_heard
	var went_back: Array[int] = []
	var count: int = 0
	var notes: Callable = func() -> void:
		var now: int = _count(Music)
		if now < count:
			went_back.append(now)
		count = now
	check(await _walk_to(IN, notes), "into the studio")
	# (Iteration 15, package S: the fader by the door is shut as the game
	# starts, so in here, the door shut behind, the party is not heard, and
	# its engine rests while nothing needs its clock; its song goes on.)
	var shut_out: Callable = func() -> bool:
		return AudioServer.is_bus_mute(AudioServer.get_bus_index(StudioSound.PARTY_BUS))
	check(await _until(shut_out), "the door shut behind, and the fader: the party is not heard")
	var party_rests: Callable = func() -> bool: return Music.resting
	check(await _until(party_rests), "and its engine rests")
	check(_studio.music.resting, "the studio's stopped song renders nothing")
	await wall_seconds(1.0)
	check(await _walk_to(OUT, notes), "and back out")
	eq(went_back, [] as Array[int], "the party's song never went back: no restart, no jump")
	eq(_studio.music.frames_heard, studio_frames, "and the studio's engine rendered nothing")
	# (Not to the step by the clock on the wall: a machine too busy to mix
	# the audio in time holds the engine back, which is no fault of this.)
	var expected: float = (_seconds() - started) * TEMPO / 60.0 * Song.STEPS_PER_BEAT
	check(
		_count(Music) > expected * 0.6,
		"it played on all the way: %d of %.0f" % [_count(Music), expected]
	)


func test_only_the_room_the_player_can_hear_plays() -> void:
	await _start()
	await _tap(Controls.NEXT_SONG)
	check(await _walk_to(IN), "into the studio")
	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	_click("play")
	check(_studio.music.playing, "the laptop's PLAY starts the studio's own song")
	var locked: Callable = func() -> bool: return _studio.music.is_following()
	check(await _until(locked), "on the party's clock")
	check(not Music.resting, "with the party playing under it")
	_key(KEY_ESCAPE)
	await _frames(2)
	check(await _walk_to(Vector3(LANE, 0.0, BEHIND_SOFA)), "away from the laptop")
	check(await _walk_to(Vector3(LANE, 0.0, IN.z)), "round the sofa")
	check(await _walk_to(OUT), "and out into the party")
	var studio_rests: Callable = func() -> bool: return _studio.music.resting
	check(await _until(studio_rests), "out here, the door shut, the studio's engine rests")
	check(not Music.resting, "the party's never did")
	var rested: int = _studio.music.frames_heard
	await wall_seconds(1.5)
	eq(_studio.music.frames_heard, rested, "it rendered nothing while nobody heard it")
	check(_studio.music.playing, "its song still playing, as data")
	# Back in: where its engine wakes, and where the party is then.
	var back: Array[int] = [-1, -1]
	var watch: Callable = func() -> void:
		var awake: bool = not _studio.music.resting and _studio.music.frames_heard > rested
		if back[0] < 0 and awake:
			back[0] = _count(_studio.music)
			back[1] = _count(Music)
	check(await _walk_to(IN, watch), "back into the studio")
	check(back[0] >= 0, "where its engine wakes")
	near(back[0], back[1], NEAR_STEPS, "on the party's bar: step for step with it")
	_studio.music.set_playing(false)


func test_the_studio_is_a_workbench_and_the_party_keeps_its_song() -> void:
	await _start()
	await _tap(Controls.NEXT_SONG)
	var party: String = Music.song.to_json()
	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	eq(_studio.laptop.screen.whose(), "THE STUDIO'S OWN SONG", "the laptop says whose song it is")
	_click("play")
	check(_studio.music.playing, "PLAY starts the studio's own song")
	check(Music.playing, "while the party's plays on")
	_key(KEY_QUOTELEFT)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	eq(Music.song.name, "Song B", "the list loads a song into the party from in here")
	check(_studio.music.song.name != "Song B", "and not into the studio")
	check(_studio.music.playing, "whose song plays on")
	party = Music.song.to_json()
	_click("chord:3")
	eq(_studio.music.song.progression.chords, PackedInt32Array([3]), "a chord typed in here")
	eq(Music.song.to_json(), party, "and not in the party")
	check(_studio.music.playing and Music.playing, "both playing, each its own")
	_key(KEY_0)
	_key(KEY_0)
	check(_studio.music.song.tracks[0].notes.is_empty(), "the red button: a new, empty song")
	eq(Music.song.to_json(), party, "the party keeps its song")
	_key(KEY_ESCAPE)
	_studio.music.set_playing(false)


func test_a_song_of_the_factory_shows_on_every_instrument_in_the_studio() -> void:
	await _start()
	_main.songs.shipped_dir = Song.TEMPLATE_DIR
	_main.songs.factory_dir = SongList.FACTORY_DIR
	_main.focus(_studio.laptop)
	_main.rig.snap()
	# (Loaded into the studio itself: the list loads into the party only.)
	var music: SongPlayer = _studio.music
	music.load_song(SongList.song_of(_main.songs.find(LOOPS.path_join("house-loop/song.json"))))
	await _frames(5)
	eq(music.song.name, "House loop", "the house loop made in the studio, in the studio")
	eq(_studio.laptop.screen.says(), "[Am9] Fmaj9 Dm9 G9", "the laptop: its chords")
	eq(ChordBook.find(music.song.progression, music.song.key), 5, "Top four, the named one")
	eq(_studio.lug.groove(), 3, "the Lug: OFFBEAT")
	check(_studio.lug.sound_is_mine(), "its own sound")
	near(_studio.lug.knob, 0.4, 0.02, "the knob between ROUND and PLUCK")
	check(_studio.lug.pump_on(), "PUMP")
	var pot: PotWriter = _studio.pot.writer
	eq(pot.style, 1, "the Bop Pot: HOUSE")
	eq([pot.heard(0), pot.heard(1), pot.heard(2), pot.heard(3)], [4, 3, 3, 3], "BOOM at 4")
	eq(pot.feel, 1, "BOUNCY")
	eq(_studio.chord_bar.style.rhythm, ChordBarStyle.LAZY_TWO, "the Chord Bar: LAZY TWO")
	eq(_studio.chord_bar.style.colour, Chord.LUSH, "LUSH")
	eq(_studio.chord_bar.caps.spelled(0).split(" ")[0], "A", "its caps: chord 1 from A")
	eq(_studio.crank.family(), 2, "the Crank: GLASS")
	check(not music.song.tracks[_studio.crank.track].is_empty(), "its take, in SYNTH 3's notes")
	check(not _studio.crank.roll.holes().is_empty(), "and its roll: holes in the paper")

	music.load_song(SongList.song_of(_main.songs.find(LOOPS.path_join("lofi-loop/song.json"))))
	await _frames(5)
	eq(_studio.laptop.screen.says(), "[Gm9] C9 Fmaj9 Dm9", "the lo-fi loop's chords")
	eq(ChordBook.find(music.song.progression, music.song.key), 0, "Sunday morning, in F")
	eq(_studio.lug.groove(), 1, "BOUNCE")
	eq(_studio.lug.octave, -1, "an octave down")
	eq(pot.style, 0, "LO-FI")
	eq([pot.heard(0), pot.heard(1), pot.heard(2), pot.heard(3)], [3, 3, 3, 3], "BUSY 3")
	eq(pot.feel, 2, "LAZY")
	eq(_studio.chord_bar.style.rhythm, ChordBarStyle.HOLD, "HOLD")
	eq(_studio.chord_bar.style.strum, 40, "strummed")
	eq(_studio.crank.family(), 0, "MUSIC BOX")
	_key(KEY_ESCAPE)


func test_the_studio_waits_empty_and_silent() -> void:
	# The party's song as the game starts (Neon coast in the game; here one
	# built in code, as tests do).
	Music.load_song(_song("Boot"))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_studio = _main.studio
	await get_tree().process_frame
	var music: SongPlayer = _studio.music
	check(music.song.name != "Boot", "the studio does not start with the party's song")
	check(music.song.tracks.all(func(t: Track) -> bool: return t.notes.is_empty()), "but empty")
	check(not music.playing, "and stopped")
	eq(_studio.laptop.screen.whose(), "THE STUDIO'S OWN SONG", "the laptop says whose it is")
	check(await _walk_to(IN), "walking in the first time")
	var still: Callable = func() -> bool: return music.resting
	check(await _until(still), "the studio's stopped song renders nothing")
	# (The fader by the door shut, as the game starts: the party unheard.)
	var party_rests: Callable = func() -> bool: return Music.resting
	check(await _until(party_rests), "and the party's rests too, nobody hearing it in here")
	var heard: int = music.frames_heard
	await wall_seconds(1.0)
	eq(music.frames_heard, heard, "a second on: not a frame of the studio's")
	eq(music.level(&"kick"), 0.0, "nothing of its own in the studio")

	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	for step: int in [0, 4, 8, 12]:
		music.put_note(music.song.track_index(&"kick"), step)
	_click("play")
	check(music.playing and not music.resting, "PLAY starts it, and its engine")
	var kick: Callable = func() -> bool: return music.level(&"kick") > 0.5
	check(await _until(kick), "and it is heard")
	_click("play")
	check(await _until(still), "stopped again and quiet, its engine rests again")
	_click("chord:2")
	check(not music.resting, "a chord played while stopped wakes it")
	var sounding: Callable = func() -> bool: return music.voices(&"keys") > 0
	check(await _until(sounding), "and it is heard")
	_key(KEY_ESCAPE)


# --- helpers ---


func _start() -> void:
	var titles: Array[String] = TITLES
	for title: String in titles:
		var file: String = SCRATCH.path_join("shipped").path_join(Song.file_name(title) + ".json")
		eq(_song(title).save_file(file), OK, "a song to find")
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(true)
	Music.recording = false
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	_main.songs.shipped_dir = SCRATCH.path_join("shipped")
	_main.songs.factory_dir = SCRATCH.path_join("none")
	_main.songs.own_dir = SCRATCH.path_join("none")
	add_child(_main)
	_player = _main.player
	_studio = _main.studio
	await get_tree().process_frame
	await get_tree().physics_frame


## Four bars at `TEMPO`: a kick on every beat, a chord held over each bar.
func _song(title: String) -> Song:
	var song: Song = Song.new()
	song.name = title
	song.tempo = TEMPO
	song.length = 64
	var keys: int = song.track_index(&"keys")
	for step: int in range(0, 64, 4):
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	for bar: int in 4:
		for pitch: int in [60, 64, 67]:
			song.tracks[keys].put(Note.new(bar * 16, pitch + bar, 90, 16))
	return song


func _factory_song(
	factory: String, category: String, folder: String, title: String, verdict: String, made: String
) -> void:
	var at: String = factory.path_join(category).path_join("songs").path_join(folder)
	DirAccess.make_dir_recursive_absolute(at)
	eq(_song("Empty").save_file(at.path_join(SongList.SONG_FILE)), OK, "a factory song")
	if title.is_empty():
		return
	var about: Dictionary = {"title": title, "category": category, "verdict": verdict, "made": made}
	var file: FileAccess = FileAccess.open(at.path_join(SongList.ABOUT_FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify(about))
	file.close()


## The step a song player is heard on, counted from its loop's start.
func _count(music: SongPlayer) -> int:
	return music.bar_count * Song.STEPS_PER_BAR + music.step % Song.STEPS_PER_BAR


func _seconds() -> float:
	return Time.get_ticks_usec() / 1000000.0


## A key held or let go as the keyboard does it: the actions it is bound to
## go down too, which is what walking reads.
func _hold(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _mouse_on(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Walk to a point as a person does, the camera turned to it and forward
## held; `each` is called every physics frame on the way.
func _walk_to(point: Vector3, each: Callable = Callable()) -> bool:
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
		if each.is_valid():
			each.call()
	Input.action_release(Controls.MOVE_FORWARD)
	for frame: int in 20:
		await get_tree().physics_frame
		if each.is_valid():
			each.call()
	return flat.call() < 0.5


func test_a_full_song_takes_its_shipped_loop_s_place_on_the_list() -> void:
	var all: Array[SongList.Entry] = SongList.new().entries()
	var shipped: Array = (
		all
		. filter(func(e: SongList.Entry) -> bool: return e.source == SongList.Source.SHIPPED)
		. map(func(e: SongList.Entry) -> String: return e.path.get_file())
	)
	check(
		shipped.has("empty.json") and shipped.has("starter.json"),
		"Empty and Starter stay: %s" % [shipped]
	)
	check(not shipped.has("house.json"), "the house loop is left out")
	var full: Array = all.filter(func(e: SongList.Entry) -> bool: return e.replaces == "house.json")
	eq(full.size(), 1, "its full song is there instead")
	if full.size() == 1:
		eq((full[0] as SongList.Entry).title, "House, full", "called by its title")
	check(
		FileAccess.file_exists("res://songs/house.json"),
		"and the loop is still in songs/ to start from"
	)
