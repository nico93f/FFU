extends GearCase
## Iteration 6, package I: one list of songs, and the song shared by both
## rooms. Through the game itself, with a fixed crowd: N and the list over
## the game (the key left of 1) loading a song into the party and the
## studio; walking through the door with the song carrying on; only the
## room the player can hear rendering; the studio going its own way
## (stopped, changed, a new song) while the party keeps its song; and the
## song factory's songs read back by every instrument in the studio.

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


func test_n_and_the_list_over_the_game_load_a_song_into_both_rooms() -> void:
	await _start()
	check(_main.hud.prompt().contains("N  next song"), "the hints name N")
	check(_main.hud.prompt().contains("`  pick a song"), "and the key for the list")
	await _tap(Controls.NEXT_SONG)
	eq(Music.song.name, "Song A", "N loads the first song of the list into the party")
	eq(_studio.music.song.name, "Song A", "and into the studio")
	check(_studio.plays_party_song(), "where it is the party's song")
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
	eq(_studio.music.song.name, "Song C", "and in the studio")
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
	_gear = _studio.keyboard
	_main.focus(_studio.keyboard)
	_main.rig.snap()
	await _frames(3)
	_key(KEY_QUOTELEFT)
	check(picker.showing, "the list opens at an instrument too")
	_key(KEY_A, true)
	await _frames(3)
	check(_studio.keyboard.held_parts().is_empty(), "and its keys are not the keyboard's")
	_key(KEY_A, false)
	_key(KEY_UP)
	_key(KEY_ENTER)
	eq(Music.song.name, "Song A", "a song loaded there goes to the party")
	eq(_studio.music.song.name, "Song A", "and to the studio")
	check(_main.focused == _studio.keyboard, "and the player is still at the keyboard")
	_key(KEY_ESCAPE)


func test_through_the_door_the_song_carries_on_on_one_engine() -> void:
	await _start()
	await _tap(Controls.NEXT_SONG)
	var started: float = _seconds()
	var studio_frames: int = _studio.music.frames_heard
	var went_back: Array[int] = []
	var apart: Array[int] = []
	var count: int = 0
	var notes: Callable = func() -> void:
		var now: int = _count(Music)
		if now < count:
			went_back.append(now)
		count = now
		if _studio.music.step != Music.step:
			apart.append(Music.step)
	check(await _walk_to(IN, notes), "into the studio")
	check(not Music.resting, "the party's engine plays the song for both rooms")
	check(_studio.music.resting, "the studio's rests")
	near(_studio.sound.party_share, 1.0, 0.01, "in here it is heard as the studio's own")
	check(_studio.sound.party_cutoff > StudioSound.CLEAR * 0.9, "and clear")
	await wall_seconds(1.0)
	check(await _walk_to(OUT, notes), "and back out")
	eq(went_back, [] as Array[int], "the song never went back: no restart, no jump")
	eq(apart, [] as Array[int], "the studio showed the party's place all the way")
	eq(_studio.music.frames_heard, studio_frames, "and its engine rendered nothing")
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
	# Something changed in here: the studio's song is its own, two engines.
	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	_click("tempo:1")
	check(not _studio.plays_party_song(), "a change makes the studio's song its own")
	near(_studio.music.song.tempo, TEMPO + 1.0, 0.01, "a beat a minute faster")
	near(Music.song.tempo, TEMPO, 0.01, "the party's as it was")
	var rests: Callable = func() -> bool: return Music.resting
	check(await _until(rests), "with the door shut the party's engine rests")
	var heard: int = Music.frames_heard
	var at: float = _seconds()
	# Where its song was when it began to rest: the engine's last word.
	var rested_at: int = _count(Music)
	var steps: Array[int] = []
	var kicked: Array[bool] = [false]
	while _seconds() - at < 2.0:
		await _frames(1)
		if steps.is_empty() or steps[-1] != Music.step:
			steps.append(Music.step)
		kicked[0] = kicked[0] or Music.level(&"kick") > 0.5
	check(steps.size() > 8, "its song goes on meanwhile, as data: %d steps" % steps.size())
	check(kicked[0], "the crowd behind the glass still has its kick")
	var studio_heard: int = _studio.music.frames_heard
	_key(KEY_ESCAPE)
	await _frames(2)
	# Round the sofa the way it came, and out: when the party's engine
	# wakes, and when its chord, held over every bar, is heard again.
	# (When the engine woke; when its chord was heard; the first place it
	# reported, and when.)
	var woke: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	var watch: Callable = func() -> void:
		if woke[0] < 0.0 and not Music.resting:
			woke[0] = _seconds()
		if woke[0] >= 0.0 and woke[2] < 0.0 and Music.frames_heard > heard:
			woke[2] = _count(Music)
			woke[3] = _seconds()
		if woke[0] >= 0.0 and woke[1] < 0.0 and Music.frames_heard > heard:
			if Music.voices(&"keys") >= 3:
				woke[1] = _seconds()
	check(await _walk_to(Vector3(LANE, 0.0, BEHIND_SOFA), watch), "away from the laptop")
	check(await _walk_to(Vector3(LANE, 0.0, IN.z), watch), "round the sofa")
	check(await _walk_to(OUT, watch), "and out into the party")
	var awake: Callable = func() -> bool: return not Music.resting and Music.frames_heard > heard
	check(await _until(awake), "the party's engine wakes as the door opens")
	check(woke[1] >= 0.0 and woke[1] - woke[0] < 0.6, "its chord sounds at once: %s" % [woke])
	var rate: float = AudioServer.get_mix_rate()
	check(
		Music.frames_heard - heard < (_seconds() - at) * rate * 0.7,
		"it rendered nothing while nobody heard it"
	)
	# Measured on its own first report after it woke, against where it was
	# when it began to rest: a machine too busy to mix the audio in time
	# holds every engine back, resting or not.
	var gone_by: float = (woke[3] - at) * TEMPO / 60.0 * Song.STEPS_PER_BEAT
	near(woke[2], rested_at + gone_by, NEAR_STEPS, "and its song is where it would have been")
	check(_studio.music.frames_heard > studio_heard, "the studio's rendered while it was heard")
	var studio_rests: Callable = func() -> bool: return _studio.music.resting
	check(await _until(studio_rests), "out here the studio's engine rests")
	var rested: Array = [_count(_studio.music), _seconds(), _studio.music.frames_heard]
	await wall_seconds(1.5)
	var back: Array[float] = [-1.0, -1.0]
	var watch_studio: Callable = func() -> void:
		var awake_again: bool = not _studio.music.resting
		if back[0] < 0.0 and awake_again and _studio.music.frames_heard > rested[2]:
			back[0] = _count(_studio.music)
			back[1] = _seconds()
	check(await _walk_to(IN, watch_studio), "back into the studio")
	check(back[0] >= 0.0, "where its engine wakes")
	var gone: float = (back[1] - rested[1]) * (TEMPO + 1.0) / 60.0 * Song.STEPS_PER_BEAT
	near(back[0], rested[0] + gone, NEAR_STEPS, "its own song where it would have been")


func test_the_studio_goes_its_own_way_and_the_party_keeps_its_song() -> void:
	await _start()
	await _tap(Controls.NEXT_SONG)
	var party: String = Music.song.to_json()
	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	eq(_studio.laptop.screen.whose(), "THE PARTY'S SONG", "the laptop says whose song it is")
	_click("play")
	check(not _studio.music.playing, "PLAY stops the studio: silence in here")
	check(not _studio.plays_party_song(), "its song is its own now")
	check(Music.playing, "while the party's plays on")
	eq(_studio.laptop.screen.whose(), "THE STUDIO'S OWN SONG", "and the laptop says so")
	var silent: Callable = func() -> bool: return _studio.sound.party_share < 0.01
	check(await _until(silent), "the party is not heard in here")
	_key(KEY_QUOTELEFT)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	eq(Music.song.name, "Song B", "the list loads a song into the party from in here")
	check(_studio.plays_party_song(), "and the studio plays it again, the party's")
	check(_studio.music.playing, "playing")
	party = Music.song.to_json()
	_click("chord:3")
	check(not _studio.plays_party_song(), "a chord typed makes the song the studio's own")
	eq(_studio.music.song.progression.chords, PackedInt32Array([3]), "changed in here")
	eq(Music.song.to_json(), party, "and not in the party")
	check(_studio.music.playing and Music.playing, "both playing, each its own")
	_key(KEY_0)
	_key(KEY_0)
	check(_studio.music.song.tracks[0].notes.is_empty(), "the red button: a new, empty song")
	eq(Music.song.to_json(), party, "the party keeps its song")
	_key(KEY_ESCAPE)


func test_a_song_of_the_factory_shows_on_every_instrument_in_the_studio() -> void:
	await _start()
	_main.songs.shipped_dir = Song.TEMPLATE_DIR
	_main.songs.factory_dir = SongList.FACTORY_DIR
	_main.focus(_studio.laptop)
	_main.rig.snap()
	_main.play_song(_main.songs.find(LOOPS.path_join("house-loop/song.json")))
	await _frames(5)
	var music: SongPlayer = _studio.music
	eq(music.song.name, "House loop", "the house loop made in the studio, in the studio")
	check(_studio.plays_party_song(), "as the party's song")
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
	eq(_studio.chord_bar.progression.says(0), "1 Am9", "its CHORD PROGRESSION")
	eq(_studio.crank.family(), 2, "the Crank: GLASS")
	check(music.follows(_studio.crank.track), "its take follows the chords")
	eq(_studio.crank.strip.says(1), "6 F", "and its CHORD PROGRESSION")

	_main.play_song(_main.songs.find(LOOPS.path_join("lofi-loop/song.json")))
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


func test_the_studio_waits_silent_with_the_song_the_game_started_with() -> void:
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
	eq(music.song.name, "Boot", "the song the game started with is in the studio too")
	check(not _studio.plays_party_song(), "as the studio's own")
	check(not music.playing, "stopped")
	eq(_studio.laptop.screen.whose(), "THE STUDIO'S OWN SONG", "and the laptop says so")
	check(await _walk_to(IN), "walking in the first time")
	var party_rests: Callable = func() -> bool: return Music.resting
	check(await _until(party_rests), "with the door shut behind, the party is not heard")
	check(music.resting, "and the studio's stopped song renders nothing")
	var heard: int = music.frames_heard
	await wall_seconds(1.0)
	eq(music.frames_heard, heard, "a second on: not a frame")
	eq(music.level(&"kick"), 0.0, "silence in the studio")

	_main.focus(_studio.laptop)
	_gear = _studio.laptop
	_main.rig.snap()
	await _frames(3)
	_click("play")
	check(music.playing and not music.resting, "PLAY starts it, and its engine")
	var kick: Callable = func() -> bool: return music.level(&"kick") > 0.5
	check(await _until(kick), "and it is heard")
	check(Music.resting, "the party's still rests behind the shut door")
	_click("play")
	var still: Callable = func() -> bool: return music.resting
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
