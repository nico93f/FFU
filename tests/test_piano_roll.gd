extends GearCase
## The piano roll on every synthesizer (iteration 15, package C), in the
## game itself with real mouse and key events on its big screen: it rises
## and sinks; a four-bar chord progression is drawn at SYNTH 2 with the
## pointer alone, a note dragged up an octave, the last chord stretched, a
## ninth added, a stray note deleted, bar 1 copied into bar 3, saved, read
## back and heard; a box, the arrows, Ctrl C V D X A Z Y; the lane of
## velocities and the little keyboard; the Chord Bar's stabs voiced by
## dragging; the step pads, the keys and REC on the same notes; the section
## the screen names; the stage's keyboards; the god mode panel's lines.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/piano_roll_%d"
## The lowest pitch the tests show (C3): rows up to C5.
const LOW: int = 48
const TEMPO: float = 300.0
## How long the wait for a bar to be heard may take, in seconds of the wall.
const HEARD_SECONDS: float = 12.0

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _roll: PianoRoll
var _keys: int = -1
var _saves: String = ""


func test_the_screen_rises_from_the_synthesizer_and_sinks_again() -> void:
	await _start()
	_synth = _studio.synth_2
	await _sit(_synth)
	var stand: RollStand = _synth.stand
	check(not _synth.roll.open and stand.rise == 0.0, "down to begin with")
	check(stand.screen == null, "and no picture made for it yet")
	check(_synth.hint().contains("N M I  piano roll"), "the hint says N")
	# N: up, the camera leaning in.
	_key(KEY_N)
	check(_synth.roll.open, "N opens the piano roll")
	check(await _until(stand.is_up), "the screen rises")
	check(stand.screen != null and not stand.screen.shut, "its picture drawn")
	check(not _synth.body.screen_spot.visible, "the small screen is no button meanwhile")
	var camera: Camera3D = _main.rig.camera
	var middle: Vector3 = _synth.global_transform * RollStand.middle()
	var settled: Callable = func() -> bool:
		return camera.global_position.distance_to(middle) < SynthKeyboard.ROLL_DISTANCE + 0.1
	check(await _until(settled), "the camera leans in to it")
	check(_in_picture(middle), "its middle in the picture")
	check(_synth.hint().contains("Esc  back to the keys"), "the hint says how to go back")
	# Esc: down again, and the close view of the keys.
	_key(KEY_ESCAPE)
	check(not _synth.roll.open, "Esc closes it")
	check(_main.focused == _synth, "and the player is still at SYNTH 2")
	var sunk: Callable = func() -> bool: return stand.rise == 0.0
	check(await _until(sunk), "the screen sinks")
	await _frames(2)
	check(stand.screen.shut, "and is not drawn")
	check(_synth.body.screen_spot.visible, "the small screen a button again")
	# A click on the small screen opens it too; BACK TO KEYS closes it.
	_click(SynthKeyboard.SCREEN_ID)
	check(_synth.roll.open, "a click on its screen opens it")
	_main.rig.snap()
	stand.settle()
	await _frames(3)
	_click(RollLayout.KEYS_ID)
	check(not _synth.roll.open, "BACK TO KEYS closes it")
	# Leaving closes it.
	_key(KEY_N)
	_main.leave()
	await _frames(2)
	check(not _synth.roll.open and not stand.wanted, "leaving puts it away")
	_finish()


func test_a_four_bar_progression_with_the_pointer_alone() -> void:
	await _start()
	await _open()
	var track: Track = _music.song.tracks[_keys]
	# LOOP + three times: four bars; GRID to 1/2: notes drawn half a bar long.
	for press: int in 3:
		_click(RollLayout.LONGER_ID)
	eq(track.length, 64, "LOOP + three times: four bars")
	for press: int in 3:
		_click(RollLayout.SNAP_ID)
	eq(PianoRoll.GRIDS[_roll.grid], 8, "GRID 1/2")
	# The chords drawn, a click a note: Am, F, Dm, G.
	var chords: Array[Array] = [[57, 60, 64], [53, 57, 60], [50, 53, 57], [55, 59, 62]]
	for bar: int in chords.size():
		for pitch: int in chords[bar]:
			_click("cell:%d:%d" % [bar * Song.STEPS_PER_BAR, pitch])
		if bar == 0:
			check(await _until(_sounding), "a note drawn is heard as it is placed")
	eq(track.notes.size(), 12, "twelve notes, three a bar")
	for note: Note in track.notes:
		eq(note.length, 8, "each half a bar long: %s" % note)
		eq(note.step % Song.STEPS_PER_BAR, 0, "on a bar's one: %s" % note)
	eq(_roll.picks.places(), [Vector2i(48, 62)] as Array[Vector2i], "the last drawn selected")
	# A note dragged up an octave.
	_drag("cell:0:57", "cell:0:69")
	check(track.has_note(0, 69) and not track.has_note(0, 57), "A3 dragged up to A4")
	eq(track.note_at(0, 69).length, 8, "as long as it was")
	# The last chord: a box round it, its end dragged to the loop's end.
	_drag("cell:58:63", "cell:49:54@0.1")
	eq(_roll.picks.selected.size(), 3, "a box round the last chord selects its three notes")
	_drag("end:48:62", "cell:63:62@0.9")
	for pitch: int in chords[3]:
		eq(track.note_at(48, pitch).length, 16, "the last chord stretched to the end: %d" % pitch)
	# A ninth on the first chord.
	_click("cell:0:71")
	eq(_pitches(0), [60, 64, 69, 71], "a ninth, B, added to Am")
	# A stray note, deleted with the right button; another with a double click
	# (a double click on empty space draws one, and keeps it).
	_click("cell:24:66")
	check(track.has_note(24, 66), "a stray note")
	_mouse("cell:24:66", MOUSE_BUTTON_RIGHT, true)
	_mouse("cell:24:66", MOUSE_BUTTON_RIGHT, false)
	check(not track.has_note(24, 66), "the right button deletes it")
	_click("cell:40:66")
	_press("cell:40:66", true)
	_release("cell:40:66")
	check(track.has_note(40, 66), "a double click on empty space: the note its first click drew")
	_click("cell:56:66")
	_press("cell:40:66", true)
	_release("cell:40:66")
	check(not track.has_note(40, 66), "a double click on a note deletes it")
	_mouse("cell:56:66", MOUSE_BUTTON_RIGHT, true)
	_mouse("cell:56:66", MOUSE_BUTTON_RIGHT, false)
	check(not track.has_note(56, 66), "and the last stray")
	# Bar 1 copied into bar 3: its number, COPY, bar 3's number, PASTE.
	_click("ruler:0")
	eq(_roll.picks.bars, Vector2i(0, 0), "bar 1 chosen on the ruler")
	_click(RollLayout.COPY_ID)
	_click("ruler:2")
	_click(RollLayout.PASTE_ID)
	eq(_pitches(32), _pitches(0), "bar 3 is bar 1")
	eq(_starts(2), [32], "and nothing else there: the Dm went")
	eq(track.notes.size(), 14, "four, three, four and three")
	check(_roll.says().begins_with("PASTED INTO BAR 3"), "the screen says so: %s" % _roll.says())
	# Saved and read back as it is.
	var path: String = _saves.path_join("roll.json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_saves))
	var before: String = _notes_of(track)
	eq(_music.save_song(path), path, "the song is saved")
	var back: Song = Song.load_file(path)
	check(back != null, "and read back")
	if back != null:
		eq(_notes_of(back.tracks[_keys]), before, "every note as the roll left it")
		eq(back.tracks[_keys].length, 64, "four bars")
	# Heard: bar 3 plays the copy (B4 on top), bar 2 the F (C4 on top).
	_key(KEY_SPACE)
	eq(await _heard_on(1), _pitch_of(60), "bar 2 heard: C4 on top")
	eq(await _heard_on(2), _pitch_of(71), "bar 3 heard: B4 on top, as bar 1")
	_key(KEY_SPACE)
	_finish()


func test_a_box_selects_and_the_keys_move_copy_and_undo() -> void:
	await _start()
	await _open()
	var track: Track = _music.song.tracks[_keys]
	for at: Vector2i in [Vector2i(0, 60), Vector2i(4, 62), Vector2i(8, 64)]:
		_click("cell:%d:%d" % [at.x, at.y])
	eq(track.notes.size(), 3, "three notes")
	_drag("cell:15:70", "cell:0:59@0.1")
	eq(_roll.picks.selected.size(), 3, "a box over them selects all three")
	_key(KEY_SHIFT, true)
	_key(KEY_UP)
	_key(KEY_SHIFT, false)
	eq(_pitches_all(), [72, 74, 76], "Shift and Up: an octave up")
	_key(KEY_DOWN)
	eq(_pitches_all(), [71, 73, 75], "Down: a semitone")
	_key(KEY_RIGHT)
	eq(_starts(0), [1, 5, 9], "Right: a step later (the grid)")
	_key(KEY_SHIFT, true)
	_key(KEY_RIGHT)
	_key(KEY_SHIFT, false)
	for note: Note in track.notes:
		eq(note.length, 2, "Shift and Right: a step longer")
	# Ctrl C and V: the notes again, into the next bar, the loop made longer.
	_ctrl(KEY_C)
	_ctrl(KEY_V)
	eq(track.length, 32, "pasting into bar 2 makes the loop two bars")
	eq(_starts(1), [17, 21, 25], "pasted a bar on")
	_ctrl(KEY_D)
	eq(track.length, 48, "Ctrl D: once more after, three bars")
	eq(_starts(2), [33, 37, 41], "duplicated a bar on")
	# Delete, undo, redo.
	_key(KEY_DELETE)
	eq(_starts(2), [] as Array[int], "Delete: the selection gone")
	_ctrl(KEY_Z)
	eq(_starts(2), [33, 37, 41], "Ctrl Z: back")
	_ctrl(KEY_Y)
	eq(_starts(2), [] as Array[int], "Ctrl Y: gone again")
	_ctrl(KEY_Z, true)
	eq(_starts(2), [] as Array[int], "Ctrl Shift Z is redo: nothing left to redo")
	_ctrl(KEY_Z)
	eq(_starts(2), [33, 37, 41], "undo again")
	# Ctrl A, X, then V back where it was asked.
	_ctrl(KEY_A)
	eq(_roll.picks.selected.size(), 9, "Ctrl A: every note")
	_ctrl(KEY_X)
	eq(track.notes.size(), 0, "Ctrl X: cut")
	_click("ruler:0")
	_ctrl(KEY_V)
	eq(track.notes.size(), 9, "Ctrl V into bar 1: all back")
	# A drag with Ctrl held copies.
	_click("cell:12:48")
	_key(KEY_CTRL, true)
	_drag("cell:12:48", "cell:14:50")
	_key(KEY_CTRL, false)
	check(track.has_note(12, 48) and track.has_note(14, 50), "Ctrl and a drag: a copy")
	# Undo takes the whole drag back at once.
	_ctrl(KEY_Z)
	check(track.has_note(12, 48) and not track.has_note(14, 50), "one undo, the copy gone")
	_finish()


func test_the_pointer_alone_presses_on_the_big_screen_and_alt_leaves_the_grid() -> void:
	await _start()
	await _open(-1)
	var track: Track = _music.song.tracks[_keys]
	eq(_roll.low, _synth.base + SynthKeyboard.TYPING_FROM, "an empty track opens on its home rows")
	_roll.low = LOW
	# The pointer alone presses on the big screen (iteration 17, package A):
	# no finger goes there; the roll says what the press does on its own
	# line, and the line at the foot of the picture leaves it to the roll.
	_press("cell:10:66")
	var spot: GearPart = _synth.part(RollLayout.NOTES_ID)
	check(spot.held, "the notes' spot is down")
	check(not _roll.says().is_empty(), "the roll says what is under the pointer: %s" % _roll.says())
	await _frames(2)
	eq(_pointed_line(), "", "and the line at the foot says nothing over it")
	check(_no_hands(_synth), "no hand reaches for it")
	_release("cell:10:66")
	# GRID 1/4: a note four steps long; dragged with Alt held, a step at a time.
	_click(RollLayout.SNAP_ID)
	_click(RollLayout.SNAP_ID)
	_click("cell:4:60")
	eq(track.note_at(4, 60).length, 4, "GRID 1/4 draws a note a beat long")
	_drag("cell:4:60", "cell:5:60")
	check(track.has_note(4, 60), "dragged a step: it stays on the grid's beat")
	_key(KEY_ALT, true)
	_drag("cell:4:60", "cell:5:60")
	_key(KEY_ALT, false)
	check(track.has_note(5, 60) and not track.has_note(4, 60), "with Alt: a single step")
	_finish()


func test_the_lane_sets_velocities_and_the_little_keyboard_sounds_and_selects() -> void:
	await _start()
	await _open()
	var track: Track = _music.song.tracks[_keys]
	for step: int in [0, 4, 8, 12]:
		_click("cell:%d:60" % step)
	_click("cell:0:64")
	_drag("vel:0@30", "vel:12@110")
	near(track.note_at(0, 60).velocity, 30, 1, "the step pressed in the lane: 30")
	near(track.note_at(0, 64).velocity, 30, 1, "both notes of it")
	near(track.note_at(12, 60).velocity, 110, 1, "the step let go of: 110")
	check(track.note_at(4, 60).velocity < track.note_at(8, 60).velocity, "a ramp between")
	check(track.note_at(4, 60).velocity > 30, "rising")
	_ctrl(KEY_Z)
	for note: Note in track.notes:
		eq(note.velocity, Note.DEFAULT_VELOCITY, "one undo puts the whole lane back")
	_wheel("vel:4@60", 2)
	eq(track.note_at(4, 60).velocity, 100 + 2 * PianoRoll.VELOCITY_NOTCH, "the wheel over a step")
	# The little keyboard: a key sounds, and selects every note of its pitch.
	await _quiet()
	_click("pitch:60")
	check(await _until(_sounding), "a key of the little keyboard sounds")
	eq(_roll.picks.selected.size(), 4, "and selects every C4")
	_key(KEY_SHIFT, true)
	_key(KEY_DOWN)
	_key(KEY_SHIFT, false)
	eq(_starts_at_pitch(48), [0, 4, 8, 12], "Shift and Down: every C4 an octave lower")
	check(track.has_note(0, 64), "the E4 left where it was")
	# The wheel scrolls the pitches.
	var low: int = _roll.low
	_wheel(RollLayout.NOTES_ID, 3)
	eq(_roll.low, low + 3 * PianoRoll.SCROLL_NOTCH, "the wheel scrolls up")
	_finish()


func test_the_chord_bar_s_stabs_voiced_by_dragging() -> void:
	await _start()
	await _sit(_studio.chord_bar)
	_click("rhythm:3")
	var track: Track = _music.song.tracks[_keys]
	check(track.notes_at(0).size() >= 3, "the Chord Bar wrote its stabs into SYNTH 2")
	var top: int = 0
	for note: Note in track.notes_at(0):
		top = maxi(top, note.pitch)
	var tops: Array[int] = _starts_at_pitch(top)
	check(tops.size() >= 2, "the top note in more than one stab: %s" % [tops])
	await _open(top - 14)
	# The top voice: every one, by its key on the little keyboard, then
	# dragged down an octave (a drop voicing).
	_click("pitch:%d" % top)
	eq(_roll.picks.selected.size(), tops.size(), "a click on its key selects every one")
	_drag("cell:0:%d" % top, "cell:0:%d" % (top - 12))
	eq(_starts_at_pitch(top), [] as Array[int], "none left up there")
	eq(_starts_at_pitch(top - 12), tops, "every stab's top note an octave down")
	await _sit(_studio.chord_bar)
	await _frames(2)
	eq(_studio.chord_bar.screen.status(), "CHANGED ON SYNTH 2", "the Chord Bar says so")
	_finish()


func test_the_step_pads_the_keys_and_rec_write_the_same_notes() -> void:
	await _start()
	await _sit(_studio.synth_2)
	var track: Track = _music.song.tracks[_keys]
	_click("step:4")
	_key(KEY_A)
	_key(KEY_ENTER)
	eq(track.notes.size(), 1, "a note written by the step pads")
	var pitch: int = track.notes[0].pitch
	await _open(pitch - 12)
	var drawn: Note = _roll.note_under(_roll.point("cell:4:%d" % pitch))
	check(drawn != null and drawn.step == 4, "the roll shows it where the pads put it")
	_drag("cell:4:%d" % pitch, "cell:8:%d" % pitch)
	check(track.has_note(8, pitch) and not track.has_note(4, pitch), "moved in the roll")
	_key(KEY_ESCAPE)
	_main.rig.snap()
	await _frames(3)
	_click("step:8")
	eq(_synth.writer.notes(_keys).size(), 1, "the step pads find it on its new step")
	await _frames(2)
	check(_synth.body.steps[8].glow() > 0.5, "its pad lit")
	_click("step:8")
	# REC with the roll open: what is played goes into the notes it shows.
	await _open(pitch - 12)
	_music.set_param("tempo", 240.0)
	_key(KEY_R)
	check(_music.records(_keys), "R arms SYNTH 2's REC with the roll up")
	_key(KEY_SPACE)
	_key(KEY_D, true)
	await wall_seconds(0.2)
	_key(KEY_D, false)
	var written: Callable = func() -> bool: return track.notes.size() > 1
	check(await _until(written), "a note played is written, and the roll shows it")
	_key(KEY_SPACE)
	_key(KEY_R)
	_finish()


func test_the_section_edited_is_the_one_the_screen_names() -> void:
	await _start()
	var song: Song = Song.new()
	song.name = "Two sections"
	song.sections[0].name = "VERSE"
	song.add_section("DROP", 4)
	song.arrangement = PackedInt32Array([0, 1])
	_music.load_song(song)
	_music.set_playing(false)
	await _sit(_studio.synth_2)
	await _frames(3)
	_studio.laptop.arrange.choose(1)
	await _frames(3)
	await _open()
	eq(_synth.writer.pager.section(), "DROP", "the roll's screen names DROP")
	_click("cell:0:60")
	check(not _music.song.sections[1].patterns[_keys].is_empty(), "a note drawn goes into DROP")
	check(_music.song.sections[0].patterns[_keys].is_empty(), "and not into VERSE")
	_finish()


func test_every_synthesizer_and_the_stage_s_keyboards_have_one() -> void:
	await _start()
	for synth: SynthKeyboard in _studio.synths:
		await _open(LOW, synth)
		_click("cell:2:60")
		check(_music.song.tracks[synth.track].has_note(2, 60), "%s: a note drawn" % synth.title)
	# The stage's keys keyboard: the party's song.
	var stage: SynthKeyboard = _main.keyboard
	await _open(LOW, stage)
	_click("cell:3:62")
	check(Music.song.tracks[stage.track].has_note(3, 62), "the stage's keyboard: into the party's")
	_finish()


func test_the_god_mode_panel_has_the_piano_roll_s_lines() -> void:
	await _start()
	var clip: Callable = _main.god.says.bind(&"studio.roll.clip")
	check((clip.call() as String).ends_with(": nothing"), "nothing copied: %s" % clip.call())
	await _open()
	_click("cell:0:60")
	_ctrl(KEY_C)
	check((clip.call() as String).ends_with(": 1 note"), "a note copied: %s" % clip.call())
	_main.leave()
	await _frames(2)
	_main.god.press(&"studio.roll.hear")
	check(not PianoRoll.hears, "its switch: notes placed in silence")
	_main.god.press(&"studio.roll.hear")
	check(PianoRoll.hears, "and heard again")
	_finish()


# --- helpers ---


func _start() -> void:
	_saves = SAVES_IN % OS.get_process_id()
	RollClipboard.empty()
	PianoRoll.hears = true
	Music.recording = false
	Music.armed.clear()
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	_music.set_param("tempo", TEMPO)
	_keys = _music.song.track_index(&"keys")
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	RollClipboard.empty()
	PianoRoll.hears = true
	if DirAccess.dir_exists_absolute(_saves):
		for file: String in DirAccess.get_files_at(_saves):
			DirAccess.remove_absolute(_saves.path_join(file))


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## At a synthesizer (SYNTH 2 unless told), its piano roll open with N, up
## at once, showing the pitches from `low` up (-1: as it opens).
func _open(low: int = LOW, synth: SynthKeyboard = null) -> void:
	_synth = synth if synth != null else _studio.synth_2
	if _main.focused != _synth:
		await _sit(_synth)
	_key(KEY_N)
	_roll = _synth.roll
	if low >= 0:
		_roll.low = low
	_synth.stand.settle()
	_main.rig.snap()
	await _frames(3)


## Press on one point, move to another with the button held, let go there.
func _drag(from: String, to: String) -> void:
	_press(from)
	_move(to)
	_release(to)


## A key with Ctrl held (and Shift).
func _ctrl(code: Key, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = true
		event.shift_pressed = shift
		event.pressed = down
		get_viewport().push_input(event, true)


func _sounding() -> bool:
	return _music.voices(&"keys") > 0


func _quiet() -> void:
	var still: Callable = func() -> bool: return not _sounding()
	await _until(still)


## The pitches that start on a step, lowest first.
func _pitches(step: int) -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[_keys].notes_at(step):
		found.append(note.pitch)
	return found


## Every pitch of the track, in order.
func _pitches_all() -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[_keys].notes:
		found.append(note.pitch)
	found.sort()
	return found


## The steps notes start on in a bar, from the loop's start, each once.
func _starts(bar: int) -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[_keys].notes:
		if note.step / Song.STEPS_PER_BAR == bar and not note.step in found:
			found.append(note.step)
	found.sort()
	return found


func _starts_at_pitch(pitch: int) -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[_keys].notes:
		if note.pitch == pitch:
			found.append(note.step)
	found.sort()
	return found


func _notes_of(track: Track) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for note: Note in track.notes:
		lines.append(str(note.to_array()))
	return " ".join(lines)


## What `SongPlayer.pitch` reads for a note of the keys.
func _pitch_of(pitch: int) -> float:
	var home: int = _music.song.tracks[_keys].home_pitch
	return clampf((pitch - home) / float(Track.HOME_SPAN), 0.0, 1.0)


## What the keys are heard playing in the middle of a bar of the loop (the
## last note started: a chord's top one).
func _heard_on(bar: int) -> float:
	var from: int = bar * Song.STEPS_PER_BAR + 4
	var to: int = bar * Song.STEPS_PER_BAR + 12
	var deadline: int = Time.get_ticks_msec() + int(HEARD_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var step: int = _music.step % 64
		if step >= from and step < to and _music.playing:
			return _music.pitch(&"keys")
	return -1.0
