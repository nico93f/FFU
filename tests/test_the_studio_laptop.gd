extends GearCase
## The studio's laptop (`StudioLaptop`) in the game itself: walked to from
## the door, focused on, and worked with real mouse and key events on its
## parts found by id: chords typed into bars, the progression's length,
## named progressions (at once while stopped, on the bar line while
## playing), the key, the scale, the tempo, play and stop, starting again
## empty; notes already written staying as they are when chords are typed
## (iteration 15, package B); and the laptop resting with the studio.

const CROWD_SEED: int = 3
const WALK_FRAMES: int = 900
## Inside the door; the lane left of the sofa; behind it; the gap between
## the laptop's place and the Chord Bar's; where the laptop's player stands.
const IN: Vector3 = Vector3(0.0, 0.0, 16.6)
const LANE: float = -2.5
const BEHIND_SOFA: float = 20.8
const GAP: float = -1.15
const AT_LAPTOP: float = 22.75
## How long the engine may take to report what it played, in seconds.
const HEARD_SECONDS: float = 3.0

var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop
var _player: Player


func test_from_the_door_to_the_laptop_and_out_through_the_glass() -> void:
	await _start(false)
	_player.global_position = Playground.SPAWN_POSITION
	await _physics(5)
	var arrived: bool = await _walk_to(IN)
	arrived = arrived and await _walk_to(Vector3(LANE, 0.0, IN.z))
	arrived = arrived and await _walk_to(Vector3(LANE, 0.0, BEHIND_SOFA))
	arrived = arrived and await _walk_to(Vector3(GAP, 0.0, BEHIND_SOFA))
	arrived = arrived and await _walk_to(Vector3(GAP, 0.0, AT_LAPTOP))
	arrived = arrived and await _walk_to(Vector3(Studio.LAPTOP_AT.x, 0.0, AT_LAPTOP))
	check(arrived, "from the door round the sofa and behind the laptop")
	check(_main.nearest_in_reach() == _laptop, "the laptop is in reach")
	var prompted: Callable = func() -> bool: return _main.hud.prompt().contains("song's chords")
	check(await _until(prompted), "and the prompt says what E does there")
	await _tap(Controls.INTERACT)
	check(_main.focused == _laptop and _laptop.focused, "the interact key focuses on it")
	var view: Vector3 = _laptop.global_transform * _laptop.close_view.from
	var there: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(there), "the camera goes over the player's head")
	check(_studio.contains(_main.rig.camera.global_position), "inside the studio")
	var lid: Node3D = _laptop.body.lid
	var screen_top: Vector3 = lid.global_transform * Vector3(0.0, 0.0, -0.5)
	check(_in_picture(screen_top), "the top of the screen is in the picture")
	for id: String in ["chord:0", "chord:6", "bar:0", "bar:3", "preset:0", "preset:9", "pad"]:
		check(_in_picture(_laptop.part(id).touch_point()), "and %s" % id)
	_key(KEY_TAB)
	var out: Callable = func() -> bool: return (-_main.rig.camera.global_transform.basis.z).z < -0.7
	check(await _until(out), "Tab looks up and out at the party")
	var party: Callable = func() -> bool:
		return _in_picture(Vector3(0.0, 1.6, Playground.HALL_END - 3.0))
	check(await _until(party), "the party is in the picture")
	_key(KEY_TAB)
	_key(KEY_ESCAPE)
	await _frames(3)
	check(_main.focused == null, "Esc leaves")
	await _physics(10)
	check(_studio.contains(_player.global_position), "still in the studio")


func test_chords_are_typed_into_the_bars() -> void:
	await _start()
	eq(_chords(), [0], "the song starts on one bar of chord 1")
	_click("chord:1")
	eq(_chords(), [1], "a chord key puts its chord into the bar chosen")
	eq(_laptop.cursor, 1, "and moves on to the next")
	for code: Key in [KEY_5, KEY_1, KEY_6]:
		_key(code)
	eq(_chords(), [1, 4, 0, 5], "1 to 7 on the computer's keyboard, each into a new bar")
	eq(_laptop.cursor, 0, "past the fourth bar, back to the first")
	eq(_laptop.screen.says(), "[Dm] G C Am", "the screen shows them, and where the next goes")
	_click("bar:2")
	eq(_laptop.cursor, 2, "a click on a bar chooses it")
	eq(_chords(), [1, 4, 0, 5], "and changes nothing")
	_click("chord:3")
	eq(_chords(), [1, 4, 3, 5], "so the next chord goes there")
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	eq(_laptop.cursor, 1, "left and right move along the bars")
	_wheel("bar:0", 2)
	eq(_chords(), [3, 4, 3, 5], "the wheel steps a bar's chord, as on the instruments")
	check(_laptop.strip.says(1).begins_with("5 G"), "the part on the laptop shows the song")
	await _frames(3)
	# No finger went to what was pressed (iteration 17, package A): the
	# pointer is outlined on what it is on, which is named under the hint.
	check(_no_hands(_laptop), "no hand at the laptop")
	_hover("chord:4")
	check(
		await _until(_outlined.bind(_laptop.part("chord:4"))), "the chord key under it is outlined"
	)
	var named: Callable = _pointed_says.bind("CHORD 5")
	check(await _until(named), "and named: %s" % _pointed_line())


func test_while_stopped_a_chord_is_heard() -> void:
	await _start()
	var keys: StringName = &"keys"
	_click("chord:4")
	var sounding: Callable = func() -> bool: return _music.voices(keys) > 0
	check(await _until(sounding), "a chord put in is heard on the keys, a moment")
	var quiet: Callable = func() -> bool: return _music.voices(keys) == 0
	check(await _until(quiet), "and lets go by itself")
	_click("bar:0")
	check(await _until(sounding), "choosing a bar lets its chord be heard too")


func test_the_progression_is_made_longer_and_shorter() -> void:
	await _start()
	var lead: int = _music.song.track_index(&"lead")
	_music.put_note(lead, 0, 72)
	_key(KEY_2)
	_key(KEY_5)
	eq(_chords(), [1, 4], "two bars")
	_click("bars:1")
	eq(_chords(), [1, 4, 1], "BARS +: one more, repeating it")
	_key(KEY_MINUS)
	eq(_chords(), [1, 4], "minus: one fewer")
	for times: int in 5:
		_key(KEY_EQUAL)
	eq(_chords(), [1, 4, 1, 4], "four at most, carrying on the two chords' repeat")
	eq(_music.song.length, 4 * Song.STEPS_PER_BAR, "the song loops all four bars")
	var bass: int = _music.song.track_index(&"bass")
	eq(_music.song.tracks[bass].length, 64, "an empty synth track takes the chords' length")
	eq(_music.song.tracks[lead].length, Song.STEPS_PER_BAR, "one with notes keeps its own")
	eq(_music.song.tracks[0].length, Song.STEPS_PER_BAR, "and so do the drums")
	_click("bar:3")
	_key(KEY_6)
	eq(_chords(), [1, 4, 1, 5], "the last bar changed")
	for times: int in 5:
		_click("bars:-1")
	eq(_chords(), [1], "one at least")
	eq(_music.song.length, Song.STEPS_PER_BAR, "the loop is one bar again")
	for times: int in 3:
		_click("bars:1")
	eq(_chords(), [1, 4, 1, 5], "made longer again, what was cut comes back")
	_click("bars:-1")
	_click("bar:0")
	_key(KEY_4)
	_click("bars:1")
	eq(_chords(), [3, 4, 1, 3], "unless a bar was changed meanwhile: then it carries on")


func test_named_progressions_keep_the_root_and_land_now_or_on_the_bar_line() -> void:
	await _start()
	_music.set_key(2, "major")
	_click("preset:0")
	eq(_chords(), [1, 4, 0, 5], "SUNDAY: ii V I vi, at once while stopped")
	eq(_music.song.key.label(), "D major", "in the song's key")
	eq(_laptop.screen.says(), "[Em] A D Bm", "named in it")
	_key(KEY_Y)
	eq(_chords(), [0, 5, 3, 6], "Y: Top four")
	eq(_music.song.key.label(), "D minor", "minor, as it is written for; the root stays D")
	eq(_music.song.length, 4 * Song.STEPS_PER_BAR, "the loop is as long as its chords")

	_music.set_param("tempo", 200.0)
	_music.set_playing(true)
	var playing: Callable = func() -> bool: return _music.step > 0
	check(await _until(playing), "the loop plays")
	_click("preset:3")
	eq(_chords(), [0, 5, 1, 4], "while it plays: at once, as the switch starts on NOW")
	eq(_music.song.key.label(), "D major", "COFFEE in D major")
	_key(KEY_B)
	check(_laptop.on_the_bar, "B flips the switch to BAR")
	var landed: Array[int] = []
	var on_change: Callable = func() -> void: landed.append(_music.step)
	_music.chords_changed.connect(on_change)
	_key(KEY_Y)
	_click("preset:7")
	eq(_laptop.waiting, 7, "on BAR, DEEP END waits for the bar line")
	eq(_chords(), [0, 5, 1, 4], "and nothing has changed yet")
	var changed: Callable = func() -> bool: return not landed.is_empty()
	check(await _until(changed), "it lands")
	eq(_chords(), [0, 3], "deep end: i iv")
	eq(_music.song.key.label(), "D minor", "in minor")
	check(landed[0] % Song.STEPS_PER_BAR >= 13, "just before a bar line (step %d)" % landed[0])
	eq(_laptop.waiting, -1, "and waits no more")
	_click("preset:2")
	_click("preset:2")
	eq(_laptop.waiting, -1, "chosen again while it waits: called off")
	_click("preset:4")
	_click("land")
	check(not _laptop.on_the_bar, "the switch back to NOW")
	eq(_chords(), [0, 3, 6, 2], "and the one that waited lands at once: NIGHT BUS")
	_music.chords_changed.disconnect(on_change)
	_music.set_playing(false)


func test_the_key_the_scale_the_tempo_and_play() -> void:
	await _start()
	_click("root:1")
	eq(_music.song.key.root, 1, "KEY +: a semitone up")
	_key(KEY_X)
	_key(KEY_X)
	_key(KEY_Z)
	eq(_music.song.key.root, 2, "X up, Z down")
	_click("scale")
	eq(_music.song.key.scale, "minor", "SCALE: the next scale")
	_mouse("scale", MOUSE_BUTTON_LEFT, true, true)
	_mouse("scale", MOUSE_BUTTON_LEFT, false, true)
	eq(_music.song.key.scale, "major", "with Shift, back")
	_key(KEY_C)
	eq(_music.song.key.label(), "D minor", "C: the next scale")
	near(_music.song.tempo, 100.0, 0.0, "the empty song's tempo")
	_click("tempo:1")
	_key(KEY_PERIOD)
	near(_music.song.tempo, 102.0, 0.0, "FASTER and the full stop: a beat a minute each")
	_key(KEY_COMMA)
	_wheel("pad", 3)
	near(_music.song.tempo, 104.0, 0.0, "the comma slower, the wheel over the pad")
	_press("pad")
	_move("pad", Vector2(50.0, 0.0))
	_release("pad")
	near(_music.song.tempo, 114.0, 1.0, "dragging the pad to the right: faster")
	# The laptop counts taps by the clock on the wall as they come (a click
	# is handled at once), and so does this: the taps are half a second
	# apart and a little more, since a wait ends on the first frame after
	# it, which on a busy machine is a good way after.
	var tapped: Array[int] = []
	for tap: int in 4:
		_click("pad")
		tapped.append(Time.get_ticks_msec())
		await wall_seconds(0.5)
	var tapped_at: float = 60000.0 / ((tapped[3] - tapped[0]) / 3.0)
	near(_music.song.tempo, tapped_at, 1.0, "tapping it about every half second: the taps' tempo")
	check(tapped_at <= 120.0, "(no faster than 120)")
	check(not _music.playing, "the studio's song is stopped")
	_key(KEY_SPACE)
	check(_music.playing, "Space plays it")
	_click("play")
	check(not _music.playing, "and PLAY stops it")


func test_the_chord_keys_are_named_in_the_song_s_key() -> void:
	await _start()
	eq(_chord_keys(), "C Dm Em F G Am Bdim", "C major to begin with")
	for times: int in 5:
		_key(KEY_X)
	_key(KEY_C)
	eq(_music.song.key.label(), "F minor", "five semitones up, the next scale")
	eq(_chord_keys(), "Fm Gdim Ab Bbm Cm Db Eb", "every chord key is named in F minor")
	_click("root:1")
	_click("root:1")
	_click("scale")
	eq(_music.song.key.label(), "G dorian", "two up, the next scale again")
	eq(_chord_keys(), "Gm Am Bb C Dm Edim F", "and in G dorian")
	for times: int in 3:
		_click("root:1")
	_mouse("scale", MOUSE_BUTTON_LEFT, true, true)
	_mouse("scale", MOUSE_BUTTON_LEFT, false, true)
	_mouse("scale", MOUSE_BUTTON_LEFT, true, true)
	_mouse("scale", MOUSE_BUTTON_LEFT, false, true)
	eq(_music.song.key.root, 10, "the root of B flat")
	eq(_music.song.key.label(), "Bb major", "named B flat major, as its chords are spelled")
	eq(_music.song.key.upper_label(), "Bb MAJOR", "and on a screen in capitals")
	eq(_chord_keys(), "Bb Cm Dm Eb F Gm Adim", "with flats")
	_key(KEY_3)
	eq(_laptop.strip.says(0), "3 Dm", "the progression's blocks agree")
	_key(KEY_T)
	eq(_music.song.key.label(), "Bb minor", "NIGHT BUS: minor, the root kept")
	eq(_chord_keys(), "Bbm Cdim Db Ebm Fm Gb Ab", "a named progression's scale renames them too")
	_key(KEY_0)
	_key(KEY_0)
	eq(_chord_keys(), "C Dm Em F G Am Bdim", "a new song: C major again")


func test_the_red_button_starts_again_empty() -> void:
	await _start()
	_key(KEY_6)
	_key(KEY_4)
	_click("tempo:1")
	var kick: int = _music.song.track_index(&"kick")
	_music.put_note(kick, 0)
	_click("wipe")
	_click("chord:2")
	check(_laptop.wipe != null and not _laptop.is_wiping(), "anything else stands it down")
	eq(_music.song.tracks[kick].notes.size(), 1, "and nothing went")
	_click("wipe")
	check(_laptop.is_wiping(), "one press asks")
	_key(KEY_0)
	eq(_chords(), [0], "the second: an empty song, one bar of chord 1")
	check(_music.song.tracks[kick].is_empty(), "no notes")
	near(_music.song.tempo, 100.0, 0.0, "the tempo it starts with")
	eq(_laptop.cursor, 0, "and the first bar chosen")


func test_chords_typed_move_no_note_already_written() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	var part: ChordPart = ChordPart.new()
	part.low = 36
	part.add(0, ChordPart.ROOT, 110, 4)
	part.add(8, ChordPart.FIFTH, 96, 4)
	_music.write_notes(bass, part.render(_music.song), part.steps_in(_music.song))
	eq(_pitches(bass), [36, 43], "C: the root and its fifth, written")
	_key(KEY_5)
	eq(Array(_music.song.progression.chords), [4], "a chord typed: the song's chord is G")
	eq(_pitches(bass), [36, 43], "and the bass stays where it was written (iteration 15, B)")
	_click("preset:3")
	eq(_pitches(bass), [36, 43], "COFFEE: I vi ii V, and still the bass as written")
	eq(_music.song.tracks[bass].length, 16, "one bar, as written")
	var keys: int = _music.song.track_index(&"keys")
	eq(_music.song.tracks[keys].length, 64, "an empty synthesizer takes the chords' length")


func test_it_rests_while_nobody_looks_at_the_studio() -> void:
	await _start(false)
	_player.global_position = Playground.SPAWN_POSITION
	await _physics(5)
	var resting: Callable = func() -> bool:
		return _laptop.process_mode == Node.PROCESS_MODE_DISABLED
	check(await _until(resting), "from the party, with the studio behind the camera: it rests")
	_main.focus(_laptop)
	_main.rig.snap()
	var awake: Callable = func() -> bool: return _laptop.process_mode == Node.PROCESS_MODE_INHERIT
	check(await _until(awake), "focused on it, it is awake")


# --- helpers ---


func _start(focused: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	# The studio's own empty song (it starts with the party's).
	_music.open_song(Studio.SONG)
	_laptop = _studio.laptop
	_gear = _laptop
	_player = _main.player
	await get_tree().process_frame
	await get_tree().physics_frame
	if not focused:
		return
	_main.focus(_laptop)
	_main.rig.snap()
	await _frames(3)


## The names on the seven chord keys, chord 1 first.
func _chord_keys() -> String:
	var names: PackedStringArray = PackedStringArray()
	for key: GearProgression.Block in _laptop.body.chord_keys:
		names.append(key.title.text)
	return " ".join(names)


func _chords() -> Array:
	return Array(_music.song.progression.chords)


## A track's pitches in the order they are played.
func _pitches(track: int) -> Array:
	var notes: Array = _music.song.tracks[track].notes.duplicate()
	notes.sort_custom(func(a: Note, b: Note) -> bool: return a.step < b.step)
	return notes.map(func(note: Note) -> int: return note.pitch)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Walk to a point as a person does: the camera turned to it, forward held.
func _walk_to(point: Vector3) -> bool:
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
	Input.action_release(Controls.MOVE_FORWARD)
	await _physics(20)
	return flat.call() < 0.5
