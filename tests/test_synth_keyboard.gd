extends TestCase
## The synth keyboard in the room, used the way a person uses it: walked up
## to, focused on, and worked with real mouse and key events. The tests find
## its parts by id (`Instrument.point_of`), which says where on the screen a
## part is through the camera, and click there.
##
## Songs are built here in code, so nothing depends on the shipped templates.
## Tracks are found by id, never by number: the engine may grow more of them.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_SECONDS: float = 5.0
const C3: int = 48
const NONE: int = StepWriter.NONE

var _main: Node3D
var _keyboard: SynthKeyboard
## The index of the keys track, and the track.
var _keys: int
var _track: Track


func test_walking_up_focusing_and_leaving_while_the_song_plays() -> void:
	await _start(false)
	Music.put_note(_keys, 0, C3, 100, 8)
	Music.set_playing(true)
	check(_main.focused == null, "starts on foot")
	await _tap(Controls.INTERACT)
	check(_main.focused == null, "too far away from anything to focus on it")

	# Walk up to it along the wall behind it, from out of reach.
	_main.player.global_position = _keyboard.global_position + Vector3(1.3, 0.0, 3.5)
	await get_tree().process_frame
	check(_main.nearest_in_reach() == null, "a few steps away it is out of reach")
	Input.action_press(Controls.MOVE_FORWARD)
	var near: Callable = func() -> bool: return _main.nearest_in_reach() == _keyboard
	check(await _until(near), "walking towards the keyboard brings it into reach")
	Input.action_release(Controls.MOVE_FORWARD)
	await get_tree().process_frame
	check(_main.hud.prompt().contains("keyboard"), "and the prompt names it")
	await _tap(Controls.INTERACT)
	check(_main.focused == _keyboard and _keyboard.focused, "the interact key focuses on it")
	check(_main.player.seated, "the player stays put")
	check(not _main.hud.panel.visible, "the flat groovebox stays away")
	eq(_main.rig.mode, CameraRig.Mode.SEATED, "the camera leaves the player")
	var close: Vector3 = _keyboard.global_transform * _keyboard.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(close) < 0.02
	check(await _until(arrived), "and moves in over the instrument")
	check(_main.rig.camera.global_transform.basis.z.y > 0.5, "looking down on it")
	check(_keyboard.hint().contains("Esc"), "the prompt says how to leave")

	_key(KEY_E, true)
	check(_main.focused == _keyboard, "E is a note here, and does not leave")
	_key(KEY_E, false)
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	check(_main.focused == null and not _keyboard.focused, "Esc leaves")
	check(not _main.player.seated, "back on foot")
	check(_main.player.body.visible, "with a body again")
	eq(_main.rig.mode, CameraRig.Mode.FOLLOW, "and the camera follows again")
	check(Music.playing, "the loop keeps playing after leaving")
	var stood: Vector3 = _main.player.global_position
	Input.action_press(Controls.MOVE_BACK)
	for frame: int in 20:
		await get_tree().physics_frame
	Input.action_release(Controls.MOVE_BACK)
	check(_main.player.global_position.distance_to(stood) > 0.5, "and the player can walk away")
	Music.set_playing(false)


func test_the_booth_still_opens_the_flat_groovebox() -> void:
	await _start(false)
	_main.player.global_position = _main.station.global_position + Vector3(0.0, 0.0, 2.0)
	await get_tree().process_frame
	check(_main.nearest_in_reach() == _main.station, "at the booth, the booth is what is in reach")
	await _tap(Controls.INTERACT)
	check(_main.focused == _main.station, "the interact key sits down at it")
	check(_main.hud.panel.visible, "and the flat groovebox comes up")
	check(not _keyboard.focused, "the keyboard is not involved")
	eq(_keyboard.capture_point("keyboard/play"), Vector2.INF, "and answers no clicks")
	await _tap(Controls.INTERACT)
	check(_main.focused == null and not _main.hud.panel.visible, "the same key gets up")


func test_a_key_pressed_with_the_mouse_sounds_and_stops() -> void:
	await _start()
	var c3: String = _keyboard.key_id(C3)
	check(not c3.is_empty(), "the keys track's home note has a key")
	_press(c3)
	check(await _sounding(1), "a key under the pointer sounds")
	check(_keyboard.live.is_holding(_keys, C3), "at its own pitch")
	check(_keyboard.part(c3).held, "and the key is down")
	var on_it: Callable = func() -> bool:
		var key_at: Vector3 = _keyboard.part(c3).touch_point()
		var left: float = _keyboard.hands.fingertip(0).distance_to(key_at)
		return minf(left, _keyboard.hands.fingertip(1).distance_to(key_at)) < 0.02
	check(await _until(on_it), "and a hand goes to it")

	# Sliding along the keys plays them one after another.
	var d3: String = _keyboard.key_id(C3 + 2)
	_move(d3)
	check(_keyboard.live.is_holding(_keys, C3 + 2), "sliding onto the next key plays it")
	check(not _keyboard.live.is_holding(_keys, C3), "and lets go of the first")
	_release(d3)
	check(not _keyboard.part(d3).held, "letting go lets the key up")
	check(await _silent(), "and the note stops")
	check(_track.is_empty(), "nothing was written")

	var c_sharp: String = _keyboard.key_id(C3 + 1)
	check((_keyboard.part(c_sharp) as GearKey).black, "the key between C and D is a black one")
	_press(c_sharp)
	check(_keyboard.live.is_holding(_keys, C3 + 1), "a key outside the song's key plays the same")
	_release(c_sharp)


func test_the_computer_keyboard_plays_and_the_octave_moves() -> void:
	await _start()
	eq(_keyboard.base, C3 - 12, "the keys start an octave under the track's home")
	eq(_keyboard.letter_for(12), "A", "the key the A plays has an A printed on it")
	_key(KEY_A, true)
	check(await _sounding(1), "A plays")
	check(_keyboard.live.is_holding(_keys, C3), "the track's home C")
	_key(KEY_A, false)
	check(await _silent(), "and stops when it comes up")
	_key(KEY_W, true)
	check(_keyboard.live.is_holding(_keys, C3 + 1), "W is the black key after it")
	_key(KEY_W, false)

	_click("octave:1")
	eq(_keyboard.base, C3, "the + button moves every key up an octave")
	eq(_keyboard.key_id(C3), "key:0", "so the lowest key is now that C")
	_key(KEY_X)
	eq(_keyboard.base, C3 + 12, "X does the same")
	_key(KEY_A, true)
	check(_keyboard.live.is_holding(_keys, C3 + 24), "and the letters play up there")
	_key(KEY_A, false)
	_key(KEY_Z)
	_click("octave:-1")
	_click("octave:-1")
	eq(_keyboard.base, C3 - 24, "- and Z go down")
	for press: int in 12:
		_key(KEY_Z)
	eq(_keyboard.base, 0, "down to the bottom of what the engine plays, and no further")
	for press: int in 12:
		_key(KEY_X)
	check(_keyboard.base + KeyboardBody.KEY_COUNT - 1 <= Note.MAX_PITCH, "nor past the top")

	eq(_keyboard.writer.velocity, 100, "keys are hit at 100 to begin with")
	_key(KEY_V)
	eq(_keyboard.writer.velocity, 110, "V hits harder")
	_key(KEY_C)
	_key(KEY_C)
	eq(_keyboard.writer.velocity, 90, "C softer")


func test_the_keys_of_the_songs_key_are_lit() -> void:
	await _start()
	await _frames(2)
	var c: GearKey = _keyboard.part(_keyboard.key_id(C3)) as GearKey
	var c_sharp: GearKey = _keyboard.part(_keyboard.key_id(C3 + 1)) as GearKey
	var d: GearKey = _keyboard.part(_keyboard.key_id(C3 + 2)) as GearKey
	check(c.glow > d.glow, "in C major the root C is lit more than D")
	check(d.glow > c_sharp.glow, "D, in the key, more than C sharp, outside it")
	eq(c_sharp.glow, 0.0, "which is not lit at all")

	Music.set_key(2, "major")
	await _frames(2)
	check(d.glow > c_sharp.glow, "in D major the root is D")
	check(c_sharp.glow > c.glow, "C sharp is in the key now, and C is not")
	eq(c.glow, 0.0, "the marking follows the song's key")

	# The lights also follow the music: a key lights while the pattern plays
	# its note, and the running light of the step that is playing is lit.
	Music.put_note(_keys, 0, C3 + 2, 100, 16)
	var resting: float = d.glow
	_click("play")
	var lit: Callable = func() -> bool: return d.glow > resting
	check(await _until(lit), "a key lights up while the pattern plays its note")
	var running: GearLight = _keyboard.body.step_lights[Music.step]
	for other: GearLight in _keyboard.body.step_lights:
		check(other == running or other.glow < running.glow, "only the playing step's light is lit")
	check(
		_keyboard.body.steps[0].glow() > _keyboard.body.steps[1].glow(), "a step with a note is lit"
	)
	_click("play")
	check(not Music.playing, "PLAY stops the loop again")


func test_choosing_the_track_and_the_sound() -> void:
	await _start()
	var synths: Array[int] = _keyboard.synth_tracks()
	check(synths.size() >= 3, "the song has synth tracks: %s" % [synths])
	for index: int in synths.size():
		check(not Music.song.tracks[synths[index]].is_drum(), "a track button is a synth track")
		check(_keyboard.part("track:%d" % index) != null, "and each synth track has a button")
	var lead: int = Music.song.track_index(&"lead")
	var bass: int = Music.song.track_index(&"bass")
	_click("track:%d" % synths.find(lead))
	eq(_keyboard.track, lead, "the LEAD button points the keyboard at the lead")
	eq(_keyboard.base, Music.song.tracks[lead].home_pitch - 12, "and the keys move to its register")
	_press(_keyboard.key_id(60))
	check(await _until(func() -> bool: return Music.voices(&"lead") > 0), "a key plays the lead")
	_release(_keyboard.key_id(60))
	_key((KEY_1 + synths.find(bass)) as Key)
	eq(_keyboard.track, bass, "the number keys choose a track too")
	_key(KEY_A, true)
	check(await _until(func() -> bool: return Music.voices(&"bass") > 0), "and the letters play it")
	_key(KEY_A, false)

	var names: Array[String] = []
	for patch: Patch in Patch.library(Track.SYNTH):
		names.append(patch.name)
	check(names.size() >= 2, "there are sounds to choose from: %s" % [names])
	var track: Track = Music.song.tracks[bass]
	_click("sound:1")
	var first: String = track.patch
	check(names.has(first), "the > button gives the track a sound from the library")
	var patch: Patch = Patch.find(Track.SYNTH, first)
	for param: String in patch.params:
		near(Music.get_param(param, bass), patch.params[param], 0.001, "with its %s" % param)
	_click("sound:1")
	check(track.patch != first and names.has(track.patch), "pressing again gives the next one")
	_click("sound:-1")
	eq(track.patch, first, "and < goes back")
	_key(KEY_BRACKETRIGHT)
	check(track.patch != first, "the bracket keys do the same")


func test_the_chord_button_gives_a_seventh_chord_from_the_key() -> void:
	await _start()
	var d3: int = C3 + 2
	_click("chord:4")
	eq(_keyboard.chord, SongKey.SEVENTH, "the 7TH button is on")
	_press(_keyboard.key_id(d3))
	check(await _sounding(4), "one key plays four notes")
	for pitch: int in [d3, d3 + 3, d3 + 7, d3 + 10]:
		check(_keyboard.live.is_holding(_keys, pitch), "D minor seventh: D F A C (%d)" % pitch)
		check(_keyboard.part(_keyboard.key_id(pitch)).held, "and its key is down")
	check(not _keyboard.live.is_holding(_keys, d3 + 4), "not the F sharp of a D major chord")
	_release(_keyboard.key_id(d3))
	check(await _silent(), "letting go stops all of it")

	_click("chord:4")
	eq(_keyboard.chord, 0, "pressing the lit button turns the helper off")
	_click("chord:3")
	_key(KEY_A, true)
	check(await _sounding(3), "TRIAD is three notes")
	_key(KEY_A, false)
	_key(KEY_Q)
	eq(_keyboard.chord, SongKey.SEVENTH, "Q goes on to the seventh")
	_key(KEY_Q)
	eq(_keyboard.chord, SongKey.NINTH, "then the ninth")
	_key(KEY_Q)
	eq(_keyboard.chord, 0, "then off")


func test_a_note_played_while_recording_is_written() -> void:
	await _start()
	Music.set_param("tempo", 240.0)
	_click("play")
	check(Music.playing, "PLAY starts the loop")
	_click("record")
	check(Music.recording, "REC arms recording")
	_key(KEY_D, true)
	await get_tree().create_timer(0.15).timeout
	_key(KEY_D, false)
	var e3: int = C3 + 4
	var written: Callable = func() -> bool: return _track.pitch_range() == Vector2i(e3, e3)
	check(await _until(written), "the note played is in the pattern: D is E")
	_key(KEY_R)
	check(not Music.recording, "R takes recording off again")
	_key(KEY_SPACE)
	check(not Music.playing, "and Space stops the loop")


func test_writing_changing_and_removing_notes_by_steps() -> void:
	await _start()
	var e3: int = C3 + 4
	_click("step:4")
	eq(_keyboard.writer.step, 4, "a step pad chooses its step")
	_click(_keyboard.key_id(e3))
	check(_track.has_note(4, e3), "a key played now is written on that step")
	eq(_track.note_at(4, e3).to_array(), [4, e3, 100, 1], "as a plain, certain note")
	check(await _sounding(1), "and it is heard")
	check(_keyboard.screen.status().contains("E3"), "the screen says what is on the step")

	_wheel("note:0", -2)
	eq(_track.note_at(4, e3).velocity, 92, "the VELOCITY knob changes the note on the step")
	_wheel("note:1", 3)
	eq(_track.note_at(4, e3).length, 4, "LENGTH holds it longer")
	_wheel("note:2", -4)
	eq(_track.note_at(4, e3).chance, 80, "CHANCE makes it less certain")
	_turn("note:2", 60.0)
	check(_track.note_at(4, e3).chance < 60, "the knobs also turn by dragging")
	eq(_track.note_at(4, e3).velocity, 92, "and each leaves the rest of the note alone")

	_click(_keyboard.key_id(e3))
	check(not _track.has_note(4, e3), "playing the same key again takes the note off the step")

	_key(KEY_RIGHT)
	eq(_keyboard.writer.step, 5, "Right goes to the next step")
	_click("chord:4")
	_key(KEY_S)
	var chord: Array[int] = []
	for note: Note in _track.notes_at(5):
		chord.append(note.pitch)
	eq(chord, [C3 + 2, C3 + 5, C3 + 9, C3 + 12], "with the chord helper a key writes the chord")
	eq(_track.note_at(5, C3 + 2).velocity, 92, "at the velocity the knob was left on")
	_wheel("note:0", 2)
	eq(_track.note_at(5, C3 + 9).velocity, 100, "and the knobs turn the whole chord")
	_click("clear")
	check(_track.notes_at(5).is_empty(), "CLEAR empties the step")
	_click("chord:4")

	_click("step:5")
	eq(_keyboard.writer.step, NONE, "pressing the chosen step lets go of it")
	_key(KEY_A, true)
	check(_track.is_empty(), "and keys play live again, writing nothing")
	_key(KEY_A, false)

	# Bars are pages of the sixteen pads.
	Music.set_length(32)
	_click("bar:1")
	eq(_keyboard.writer.bar(), 1, "a bar button shows that bar")
	_click("step:2")
	eq(_keyboard.writer.step, 18, "and the pads are its steps")
	_key(KEY_F)
	check(_track.has_note(18, C3 + 5), "so a key writes into the second bar")
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	eq(_keyboard.writer.step, 15, "Left steps back across the bar line")
	eq(_keyboard.writer.bar(), 0, "and the pads follow")
	_key(KEY_ENTER)
	eq(_keyboard.writer.step, NONE, "Enter is done with steps")
	_key(KEY_ENTER)
	check(_keyboard.writer.step != NONE, "and Enter again starts on the bar on show")
	_key(KEY_F)
	_key(KEY_BACKSPACE)
	check(_track.notes_at(_keyboard.writer.step).is_empty(), "Backspace empties the step")
	_key(KEY_ENTER)

	_click("clear")
	check(not _track.is_empty(), "with no step chosen CLEAR asks first")
	check(_keyboard.screen.status().contains("CLEAR"), "on the screen")
	_click("clear")
	check(_track.is_empty(), "and empties the track on the second press")


func test_the_knobs_reach_every_parameter_of_the_track() -> void:
	await _start()
	var described: Array = Music.describe()["tracks"][_keys]["params"]
	var pages: int = _keyboard.pages.pages(_keys).size()
	var turned: int = 0
	for info: Dictionary in described:
		var where: Vector2i = _keyboard.pages.find(_keys, info["name"])
		check(where.x >= 0, "%s has a knob" % info["name"])
		for press: int in pages:
			if _keyboard.pages.index(_keys) != where.x:
				_click("page:1")
		eq(_keyboard.pages.index(_keys), where.x, "the > button gets to its page")
		await get_tree().process_frame
		var knob: GearKnob = _keyboard.part("knob:%d" % where.y) as GearKnob
		eq((knob.dial as ParamDial).name, info["name"], "and the knob under its place turns it")
		var before: float = Music.get_param(info["name"], _keys)
		var up: bool = before < info["max"]
		_wheel("knob:%d" % where.y, 1 if up else -1)
		var after: float = Music.get_param(info["name"], _keys)
		check(after > before if up else after < before, "%s turns with the wheel" % info["name"])
		turned += 1
	eq(turned, described.size(), "every parameter the engine describes for the track")
	check(pages > 1, "over several pages")
	var page: int = _keyboard.pages.index(_keys)
	_key(KEY_COMMA)
	eq(_keyboard.pages.index(_keys), posmod(page - 1, pages), "the comma key pages back")
	_key(KEY_PERIOD)
	eq(_keyboard.pages.index(_keys), page, "and the full stop forwards")

	# Dragging, a finer turn with Shift, and a double click to put it back.
	var level: Vector2i = _keyboard.pages.find(_keys, "level")
	_keyboard.pages.show_page(_keys, level.x)
	await get_tree().process_frame
	var id: String = "knob:%d" % level.y
	var start: float = Music.get_param("level", _keys)
	_turn(id, -40.0)
	var dragged: float = Music.get_param("level", _keys)
	near(dragged, start + 0.2, 0.01, "dragging up 40 pixels is a fifth of the way")
	_wheel(id, 1)
	var coarse: float = Music.get_param("level", _keys) - dragged
	_wheel(id, 1, true)
	var fine: float = Music.get_param("level", _keys) - dragged - coarse
	check(fine > 0.0 and fine < coarse / 2.0, "Shift turns finer")
	_press(id, true)
	_release(id)
	near(
		Music.get_param("level", _keys),
		Music.param_info("level", _keys)["default"],
		0.001,
		"a double click puts it back"
	)


## Checked through the screen's own layout of the notes: headless there is no
## picture to look at.
func test_the_screen_shows_the_tracks_notes() -> void:
	await _start()
	Music.set_length(32)
	Music.put_note(_keys, 0, C3, 100, 1)
	Music.put_note(_keys, 20, C3, 100, 4)
	Music.put_note(_keys, 20, C3 + 7, 100, 1)
	Music.put_note(_keys, 4, 120, 100, 1)
	var screen: KeyboardScreen = _keyboard.screen
	var early: Rect2 = screen.note_box(_track.note_at(0, C3))
	var late: Rect2 = screen.note_box(_track.note_at(20, C3))
	var high: Rect2 = screen.note_box(_track.note_at(20, C3 + 7))
	for box: Rect2 in [early, late, high]:
		check(box.has_area(), "a note has a place on the screen")
		check(KeyboardScreen.ROLL.grow(3.0).encloses(box), "inside the part that shows notes")
	check(late.position.x > early.position.x, "a later note is further right")
	near(
		late.position.x - early.position.x,
		KeyboardScreen.ROLL.size.x * 20.0 / 32.0,
		0.5,
		"by its step"
	)
	check(late.size.x > early.size.x * 3.0, "a longer note is longer")
	check(high.position.y < late.position.y, "a higher note is higher up")
	check(
		not screen.note_box(_track.note_at(4, 120)).has_area(), "a note above the keys has no row"
	)
	_click("octave:1")
	var moved: Rect2 = screen.note_box(_track.note_at(0, C3))
	check(moved.position.y > early.position.y, "moving the keys up an octave moves the notes down")
	eq(screen.size, Vector2(KeyboardBody.SCREEN_PIXELS), "the picture is as large as the screen")
	check(screen.status().contains("LIVE"), "the screen says the keys play live")
	_click("step:0")
	check(screen.status().contains("STEP 1.1.1"), "or which step is being written")


func test_the_view_over_the_room_and_the_screenshot_tools_ids() -> void:
	await _start()
	var down: float = _main.rig.camera.global_transform.basis.z.y
	check(not _keyboard.looking_at_room, "focus starts on the instrument")
	eq(_keyboard.capture_point("keyboard/play"), _keyboard.point_of("play"), "ids for the tools")
	eq(_keyboard.capture_point("play"), Vector2.INF, "need the instrument's name")
	eq(_keyboard.capture_point("keyboard/nothing"), Vector2.INF, "and a part that exists")
	_key(KEY_TAB)
	check(_keyboard.looking_at_room, "Tab looks up at the room")
	var level: Callable = func() -> bool: return _main.rig.camera.global_transform.basis.z.y < 0.45
	check(await _until(level), "the camera comes up")
	check(_main.rig.camera.global_transform.basis.z.y < down, "from looking down")
	_key(KEY_A, true)
	check(await _sounding(1), "the keys still play from there")
	_key(KEY_A, false)

	var before: Basis = _main.rig.camera.global_transform.basis
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(640.0, 360.0)
	motion.global_position = motion.position
	motion.relative = Vector2(120.0, 0.0)
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	get_viewport().push_input(motion, true)
	await _frames(5)
	check(
		not _main.rig.camera.global_transform.basis.is_equal_approx(before),
		"right drag looks round"
	)
	_key(KEY_TAB)
	check(not _keyboard.looking_at_room, "Tab again looks back down")


# --- helpers ---


## The game with an empty one-bar song in C major that is not playing, and
## (unless `focus` is false) the player focused on the keyboard, which is
## pointed at the keys track.
func _start(focus: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Test"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_keyboard = _main.keyboard
	_keys = Music.song.track_index(&"keys")
	_track = Music.song.tracks[_keys]
	_keyboard.choose_track(_keys)
	if focus:
		_main.focus(_keyboard)
		_main.rig.snap()
		await _frames(2)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _sounding(voices: int) -> bool:
	return await _until(func() -> bool: return Music.voices(&"keys") >= voices)


func _silent() -> bool:
	return await _until(func() -> bool: return Music.voices(&"keys") == 0)


func _mouse(id: String, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	var at: Vector2 = _keyboard.point_of(id)
	check(at != Vector2.INF, "%s is on the instrument and in view" % id)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _press(id: String, double_click: bool = false) -> void:
	if not double_click:
		_mouse(id, MOUSE_BUTTON_LEFT, true)
		return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.double_click = true
	event.position = _keyboard.point_of(id)
	event.global_position = event.position
	get_viewport().push_input(event, true)


func _release(id: String) -> void:
	_mouse(id, MOUSE_BUTTON_LEFT, false)


func _click(id: String) -> void:
	_press(id)
	_release(id)


func _wheel(id: String, notches: int, shift: bool = false) -> void:
	var button: MouseButton = MOUSE_BUTTON_WHEEL_UP if notches > 0 else MOUSE_BUTTON_WHEEL_DOWN
	for notch: int in absi(notches):
		_mouse(id, button, true, shift)
		_mouse(id, button, false, shift)


## Move the pointer onto a part with the button held.
func _move(id: String, relative: Vector2 = Vector2.ZERO) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _keyboard.point_of(id) + relative
	motion.global_position = motion.position
	motion.relative = relative
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)


## Press on a knob and drag by `pixels` (down is positive), then let go.
func _turn(id: String, pixels: float) -> void:
	_press(id)
	_move(id, Vector2(0.0, pixels))
	_release(id)


## A key of the computer keyboard: down, up, or (by default) both.
func _key(code: Key, pressed: Variant = null) -> void:
	for down: bool in [true, false] if pressed == null else [pressed]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()
