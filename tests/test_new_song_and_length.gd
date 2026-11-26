extends GearCase
## Starting again and setting how long the pattern is, on both instruments in
## the room: the red NEW SONG button with its guard, and LENGTH with the bar
## buttons. Everything is pressed the way a person presses it, with real
## mouse and key events on the parts (see `GearCase`).
##
## The song being wiped is built here in code. What a new song is like is
## read from the template the red button loads, never written down here.
## (The file's name sorts it after `test_music.gd`, which must come first.)

const NONE: int = StepWriter.NONE
const E4: int = 64
## A hit glows at least this brightly; an empty pad or a dark button less.
const LIT: float = 0.5

var _drums: DrumMachine
var _keyboard: SynthKeyboard


func test_the_red_button_asks_first_and_stands_down() -> void:
	await _start()
	var button: NewSongButton = _drums.new_song
	check(button != null and _drums.part("new_song") == button, "the drum machine has one")
	check(_in_picture(button.touch_point()), "it is in the picture")
	check(_drums.part_at(_drums.point_of("new_song")) == button, "and the pointer finds it")
	check(button.color().r > 0.9 and button.color().g < 0.3, "it is red")
	check(button.glow() > 0.3, "and lit while it waits")

	_click("new_song")
	check(_drums.is_wiping(), "one press arms it")
	check(_has_the_beat(), "and wipes nothing")
	var said: String = _drums.screen.says()
	check(said.contains("WIPE") and said.contains("AGAIN"), "the screen asks: %s" % said)
	var bright: Callable = func() -> bool: return button.glow() > 2.0
	var dim: Callable = func() -> bool: return button.glow() < LIT
	check(await _until(bright) and await _until(dim), "and the button blinks")

	_click("ghost")
	check(not _drums.is_wiping(), "pressing anything else stands it down")
	_click("ghost")
	_click("new_song")
	_press("tempo")
	_release("tempo")
	check(not _drums.is_wiping(), "a knob too")
	_click("new_song")
	_key(KEY_UP)
	check(not _drums.is_wiping(), "and any other key")

	_click("new_song")
	var armed_at: int = Time.get_ticks_msec()
	check(await _until(func() -> bool: return not _drums.is_wiping()), "left alone it lets go")
	var waited: int = Time.get_ticks_msec() - armed_at
	check(absi(waited - NewSongButton.CONFIRM_MSEC) < 500, "after three seconds: %d ms" % waited)
	_click("new_song")
	check(_drums.is_wiping() and _has_the_beat(), "a press after that only arms it again")
	_main.leave()
	check(not _drums.is_wiping(), "and leaving the instrument stands it down")
	check(_has_the_beat(), "the song is as it was")


func test_the_red_button_on_the_drum_machine_starts_a_new_song() -> void:
	await _start()
	var fresh: Song = Song.load_file(SongShelf.NEW_SONG)
	Music.set_length(Song.STEPS_PER_BAR * 2)
	Music.put_note(_t(&"snare"), 20)
	Music.set_param("tempo", fresh.tempo + 37.0)
	_key(KEY_PERIOD)
	_click("bar:1")
	var pad: GearCell = _drums.part(_step(&"snare", 4)) as GearCell
	await _frames(2)
	check(pad.glow() > LIT, "the snare of the second bar is on the pads")
	check(not _drums.pager.follow and not _drums.knobs.first, "a held bar, a page of knobs")
	Music.set_mute(_t(&"hat"), true)
	Music.set_solo(_t(&"kick"), true)

	_click("new_song")
	_click("new_song")
	check(not _drums.is_wiping(), "a second press does it")
	eq(Music.song.name, SongShelf.NEW_NAME, "the song is a new one")
	check(_is_empty(), "with no notes on any track")
	eq(Music.song.length, fresh.length, "as long as a new song is")
	near(Music.song.tempo, fresh.tempo, 0.001, "at its tempo")
	eq(Music.song.kit, fresh.kit, "with its kit")
	eq(Music.song.track(&"kick").patch, fresh.track(&"kick").patch, "and its sounds")
	check(not Music.is_muted(_t(&"hat")) and Music.is_audible(_t(&"snare")), "nothing is muted")
	check(not Music.playing, "the loop was stopped, and still is")

	# The machine shows the new song.
	await _frames(2)
	eq(_drums.pager.bar(), 0, "the pads are on the only bar")
	check(_drums.pager.follow, "and follow again")
	check(pad.glow() < LIT, "they are empty: %f" % pad.glow())
	var kit: GearKnob = _drums.part("kit") as GearKnob
	eq(kit.dial.text(), fresh.kit, "the kit knob names the new kit")
	_hover("tempo")
	var tempo: String = ParamDial.format(Music.param_info("tempo"), fresh.tempo)
	check(_drums.screen.says().contains(tempo), "the tempo knob its tempo: %s" % tempo)
	check(_drums.body.bars[0].glow() > LIT, "the first bar button is lit")
	eq(_drums.body.bars[1].glow(), 0.0, "the others are dark")
	eq(_main.hud.panel.shelf.path, "", "the booth knows it is a song with no file yet")

	# And so does the keyboard.
	await _go_to(_keyboard)
	eq(_keyboard.writer.bar(), 0, "the keyboard is on the only bar")
	for step: GearPad in _keyboard.body.steps:
		check(step.glow() < LIT, "its step pads are empty")
	eq(_keyboard.body.bars[1].glow(), 0.0, "and its second bar button is dark")
	eq(_keyboard.screen.status(), "LIVE", "its screen is back to playing live")
	var mine: Track = Music.song.tracks[_keyboard.track]
	eq(mine.patch, fresh.track(mine.id).patch, "on a sound of the new song")


func test_the_red_button_on_the_keyboard_and_its_key() -> void:
	await _start(false)
	var button: NewSongButton = _keyboard.new_song
	check(button != null and _keyboard.part("new_song") == button, "the keyboard has one too")
	check(_in_picture(button.touch_point()), "in the picture")
	check(_keyboard.part_at(_keyboard.point_of("new_song")) == button, "under the pointer")
	Music.set_length(Song.STEPS_PER_BAR * 2)
	Music.put_note(_t(&"keys"), 20, E4)
	Music.set_playing(true)

	_key(KEY_TAB)
	_key(KEY_0)
	check(not _keyboard.is_wiping(), "its key does nothing in the view of the room")
	_key(KEY_TAB)
	_key(KEY_0)
	check(_keyboard.is_wiping(), "looking at the keyboard, it arms it")
	check(_keyboard.screen.status().contains("WIPE"), "the screen asks")
	_key(KEY_A, true)
	check(not _keyboard.is_wiping() and _has_the_beat(), "a note played stands it down")
	_key(KEY_A, false)
	_click("bar:1")
	_click("step:4")
	eq(_keyboard.writer.step, 20, "a step of the second bar is being written")
	await _frames(2)
	check(_keyboard.body.bars[1].glow() > LIT, "on the second bar")

	_click("new_song")
	check(_keyboard.is_wiping() and _has_the_beat(), "the pointer arms it as well")
	_key(KEY_0)
	eq(
		Music.song.name,
		SongShelf.NEW_NAME,
		"pressed again, with the key or the pointer: a new song"
	)
	check(_is_empty(), "with no notes on any track")
	check(Music.playing, "the loop was running, and still is")
	eq(_keyboard.writer.step, NONE, "no step is being written any more")
	await _frames(2)
	for step: GearPad in _keyboard.body.steps:
		check(step.glow() < LIT, "the keyboard's step pads are empty")
	eq(_keyboard.body.bars[1].glow(), 0.0, "and its second bar button is dark")

	# The drum machine shows the new song too.
	Music.set_playing(false)
	await _go_to(_drums)
	eq(_drums.pager.bar(), 0, "the drum machine is on the only bar")
	check((_drums.part(_step(&"kick", 0)) as GearCell).glow() < LIT, "where the kick was: nothing")
	eq(_drums.body.bars[1].glow(), 0.0, "its second bar button is dark")
	eq((_drums.part("kit") as GearKnob).dial.text(), Music.song.kit, "its kit knob names the kit")
	_key(KEY_0)
	_key(KEY_0)
	eq(Music.song.name, SongShelf.NEW_NAME, "the key is the same on the drum machine")
	check(not Music.playing, "and a stopped loop stays stopped")


func test_length_and_the_bar_buttons_on_the_drum_machine() -> void:
	await _start()
	var kick: Track = Music.song.track(&"kick")
	var bars: Array[GearButton] = _drums.body.bars
	var length: GearButton = _drums.part("length") as GearButton
	eq(Music.song.bars(), 1, "a pattern of one bar")
	check(bars[0].glow() > LIT, "its bar button is lit")
	eq(bars[1].glow(), 0.0, "the bars it does not have are dark")
	_click("bar:1")
	eq(Music.song.bars(), 1, "and their buttons do nothing")

	_click("length")
	check(_drums.pager.sets_length, "LENGTH stays on")
	_hover("play")
	_hover("length")
	check(_drums.screen.says().contains("LENGTH  1 BAR"), "the screen says how long it is")
	await _frames(2)
	check(length.glow() > LIT, "LENGTH is lit")
	eq(bars[0].color(), BarPager.LENGTH_COLOR, "the bar buttons show the length instead")
	check(bars[0].glow() > 1.0 and bars[1].glow() < LIT, "lit as far as the pattern goes")
	check(bars[1].glow() > 0.0, "the rest waiting to be asked for")

	# Longer: the new bar is filled with what was there.
	_click("bar:1")
	eq(Music.song.bars(), 2, "a bar button now makes the pattern that long")
	check(not _drums.pager.sets_length, "and LENGTH goes out")
	check(kick.has_note(16) and kick.has_note(20), "the new bar repeats the first")
	eq(kick.note_at(20).velocity, kick.note_at(4).velocity, "hit for hit")
	check(Music.song.track(&"keys").has_note(18, E4), "on every track")
	await _frames(2)
	check(bars[1].glow() > 0.0 and bars[1].glow() < LIT, "the second bar button is lit, dimly")
	eq(bars[2].glow(), 0.0, "the third is still dark")
	eq(bars[1].color(), Gear.ACCENT, "in the colour of the bars again")
	_click("bar:1")
	eq(_drums.pager.bar(), 1, "and it turns the pads to the second bar")
	_hover("play")
	_hover("bar:1")
	check(_drums.screen.says().contains("BAR 2"), "which the screen names")

	# Shorter and longer again: what was in a bar comes back as it was left.
	_click(_step(&"kick", 4))
	_click(_step(&"kick", 6))
	check(not kick.has_note(20) and kick.has_note(22), "the second bar is made different")
	_key(KEY_B)
	check(_drums.pager.sets_length, "B is LENGTH")
	_key(KEY_1)
	eq(Music.song.bars(), 1, "and with it lit a number key is a length")
	eq(_drums.mode, DrumMachine.HITS, "not what the pads show")
	eq(_drums.pager.bar(), 0, "the pads are on a bar the pattern has")
	check(kick.has_note(22), "the bar that was cut off keeps its hits")
	_key(KEY_B)
	_key(KEY_2)
	eq(Music.song.bars(), 2, "longer again")
	check(not kick.has_note(20) and kick.has_note(22), "it is back as it was, not written over")

	# Two bars to four: both are repeated.
	_click("length")
	_click("bar:3")
	eq(Music.song.bars(), 4, "four bars")
	check(kick.has_note(32) and kick.has_note(36), "the third is the first again")
	check(kick.has_note(54) and not kick.has_note(52), "and the fourth the second")

	# Changing its mind, and leaving.
	_click("length")
	_click("length")
	check(not _drums.pager.sets_length, "LENGTH pressed again lets go")
	_click("bar:2")
	eq(Music.song.bars(), 4, "and a bar button is a bar again")
	eq(_drums.pager.bar(), 2, "the one the pads show")
	_key(KEY_1)
	eq(_drums.mode, int(BeatWriter.Field.VELOCITY), "and a number key what the pads show")
	_click("length")
	_main.leave()
	check(not _drums.pager.sets_length, "leaving lets go of LENGTH")

	# The keyboard has the same four bars.
	await _go_to(_keyboard)
	check(_keyboard.body.bars[3].glow() > 0.0, "the keyboard's fourth bar button is lit")
	_click("bar:3")
	eq(_keyboard.writer.bar(), 3, "and shows its fourth bar")


func test_length_and_the_bar_buttons_on_the_keyboard() -> void:
	await _start(false)
	var keys: Track = Music.song.track(&"keys")
	var bars: Array[GearButton] = _keyboard.body.bars
	eq(bars[1].glow(), 0.0, "one bar: the second bar button is dark")
	_key(KEY_3)
	eq(_keyboard.track, _t(&"lead"), "a number key is a track")
	_click("length")
	check(_keyboard.writer.pager.sets_length, "the keyboard has LENGTH too")
	var said: String = _keyboard.screen.status()
	check(said.contains("LENGTH: 1 BAR "), "the screen says how long the pattern is: %s" % said)
	await _frames(2)
	check((_keyboard.part("length") as GearButton).glow() > LIT, "LENGTH is lit")
	eq(bars[0].color(), BarPager.LENGTH_COLOR, "and the bar buttons show the length")
	_key(KEY_2)
	eq(Music.song.bars(), 2, "a number key is a length while it is lit")
	eq(_keyboard.track, _t(&"lead"), "not a track")
	check(keys.has_note(18, E4), "the new bar repeats the first")
	check(Music.song.track(&"kick").has_note(16), "the drums as well")
	eq(keys.note_at(18, E4).length, keys.note_at(2, E4).length, "note for note")
	check(not _keyboard.writer.pager.sets_length, "and LENGTH goes out")
	await _frames(2)
	check(bars[1].glow() > 0.0, "the second bar button is lit")

	# Shorter, with a step of the bar that goes being written.
	_click("bar:1")
	_click("step:6")
	eq(_keyboard.writer.step, 22, "a step of the second bar is chosen")
	_key(KEY_B)
	_click("bar:0")
	eq(Music.song.bars(), 1, "B and a bar button: one bar")
	check(_keyboard.writer.step < Music.song.length, "the chosen step is inside the pattern")
	check(keys.has_note(18, E4), "what was cut off is kept")
	_key(KEY_ENTER)
	eq(_keyboard.writer.step, NONE, "back to playing live")
	_key(KEY_2)
	eq(_keyboard.track, _t(&"keys"), "and a number key a track again")
	eq(Music.song.bars(), 1, "not a length")

	# The drum machine has the same length.
	_click("length")
	_click("bar:2")
	eq(Music.song.bars(), 3, "three bars")
	_main.leave()
	check(not _keyboard.writer.pager.sets_length, "leaving lets go of LENGTH")
	await _go_to(_drums)
	check(_drums.body.bars[2].glow() > 0.0, "the drum machine's third bar button is lit")
	eq(_drums.body.bars[3].glow(), 0.0, "its fourth is dark")
	_click("bar:2")
	eq(_drums.pager.bar(), 2, "and its pads turn to the third bar")


# --- helpers ---


## The game with a one-bar song built here that is not playing: a kick on
## the first two beats and a note on the keys. The player is focused on the
## drum machine, or with `at_drums` false on the keyboard, which is pointed
## at the keys.
func _start(at_drums: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Test"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	Music.put_note(_t(&"kick"), 0)
	Music.put_note(_t(&"kick"), 4, Note.DRUM_PITCH, 70)
	Music.put_note(_t(&"keys"), 2, E4, 90, 3)
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_drums = _main.drums
	_keyboard = _main.keyboard
	_keyboard.choose_track(_t(&"keys"))
	await _go_to(_drums if at_drums else _keyboard)


## Leave whatever the player is at and focus on an instrument.
func _go_to(gear: Instrument) -> void:
	_main.focus(gear)
	_gear = gear
	_main.rig.snap()
	await _frames(3)


func _t(id: StringName) -> int:
	return Music.song.track_index(id)


## The id of a step pad of a drum voice.
func _step(id: StringName, column: int) -> String:
	return "step:%d:%d" % [_drums.tracks().find(_t(id)), column]


## Whether the song is still the one `_start` built.
func _has_the_beat() -> bool:
	var kick: Track = Music.song.track(&"kick")
	return Music.song.name == "Test" and kick.has_note(0) and kick.has_note(4)


func _is_empty() -> bool:
	for track: Track in Music.song.tracks:
		if not track.is_empty():
			return false
	return true
