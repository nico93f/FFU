extends GearCase
## Emptying an instrument and setting how long the pattern is, on both
## instruments in the room: the red WIPE button with its guard, which takes
## away the notes of that instrument's tracks and nothing else, and LENGTH
## with the bar buttons. Everything is pressed the way a person presses it,
## with real mouse and key events on the parts (see `GearCase`).
##
## The song being wiped is built here in code. (The file's name sorts it
## after `test_music.gd`, which must come first.)

const NONE: int = StepWriter.NONE
const E4: int = 64
## A hit glows at least this brightly; an empty pad or a dark button less.
const LIT: float = 0.5

var _drums: DrumMachine
var _keyboard: SynthKeyboard


func test_the_red_button_asks_first_and_stands_down() -> void:
	await _start()
	var button: WipeButton = _drums.wipe
	check(button != null and _drums.part("wipe") == button, "the drum machine has one")
	check(_in_picture(button.touch_point()), "it is in the picture")
	check(_drums.part_at(_drums.point_of("wipe")) == button, "and the pointer finds it")
	check(button.color().r > 0.9 and button.color().g < 0.3, "it is red")
	check(button.glow() > 0.3, "and lit while it waits")

	_click("wipe")
	check(_drums.is_wiping(), "one press arms it")
	check(_has_the_beat(), "and wipes nothing")
	var said: String = _drums.screen.says()
	check(said.contains("WIPE") and said.contains("AGAIN"), "the screen asks: %s" % said)
	check(said.contains("DRUM") and not said.contains("SONG"), "about the drums, not the song")
	var bright: Callable = func() -> bool: return button.glow() > 2.0
	var dim: Callable = func() -> bool: return button.glow() < LIT
	check(await _until(bright) and await _until(dim), "and the button blinks")

	_click("ghost")
	check(not _drums.is_wiping(), "pressing anything else stands it down")
	_click("ghost")
	_click("wipe")
	_press("tempo")
	_release("tempo")
	check(not _drums.is_wiping(), "a knob too")
	_click("wipe")
	_key(KEY_UP)
	check(not _drums.is_wiping(), "and any other key")

	_click("wipe")
	var armed_at: int = Time.get_ticks_msec()
	check(await _until(func() -> bool: return not _drums.is_wiping()), "left alone it lets go")
	var waited: int = Time.get_ticks_msec() - armed_at
	check(absi(waited - WipeButton.CONFIRM_MSEC) < 500, "after three seconds: %d ms" % waited)
	_click("wipe")
	check(_drums.is_wiping() and _has_the_beat(), "a press after that only arms it again")
	_main.leave()
	check(not _drums.is_wiping(), "and leaving the instrument stands it down")
	check(_has_the_beat(), "the song is as it was")


func test_the_red_button_on_the_drum_machine_wipes_the_drums_and_nothing_else() -> void:
	await _start()
	_dress_the_song()
	_key(KEY_PERIOD)
	_click("bar:1")
	var pad: GearCell = _drums.part(_step(&"snare", 4)) as GearCell
	await _frames(2)
	check(pad.glow() > LIT, "the snare of the second bar is on the pads")
	check(not _drums.pager.follow and not _drums.knobs.first, "a held bar, a page of knobs")
	Music.set_solo(_t(&"kick"), true)
	var kept: String = _without_notes_of(_drums.tracks())
	var shelf: SongShelf = _main.hud.panel.shelf
	var file: String = shelf.path

	_click("wipe")
	_click("wipe")
	check(not _drums.is_wiping(), "a second press does it")
	for track: int in _drums.tracks():
		check(Music.song.tracks[track].is_empty(), "%s is empty" % Music.song.tracks[track].title)
	check(not Music.song.track(&"kick").has_note(40), "also where the pattern does not reach")
	eq(Music.song.to_json(), kept, "and nothing else about the song is different")
	check(Music.song.track(&"keys").has_note(2, E4), "the keys have their note")
	check(Music.song.track(&"bass").has_note(5, E4 - 24), "the bass too")
	eq(Music.song.name, "Test", "it is the same song")
	eq(Music.song.bars(), 2, "as long as it was")
	check(Music.is_muted(_t(&"hat")) and Music.is_solo(_t(&"kick")), "mute and solo stay")
	check(not Music.playing, "the loop was stopped, and still is")
	eq(shelf.path, file, "the booth still knows the song's file")

	# The machine shows it, and is where it was.
	await _frames(2)
	check(pad.glow() < LIT, "the pads are empty: %f" % pad.glow())
	eq(_drums.pager.bar(), 1, "still on the second bar")
	check(not _drums.pager.follow and not _drums.knobs.first, "held, on the same page of knobs")
	eq(_drums.selected, DrumMachine.NO_HIT, "no hit is chosen")
	check(_drums.body.bars[1].glow() > 0.0, "the second bar button is still lit")

	# The engine has it too: the loop plays the keys and no kick.
	Music.clear_solo()
	Music.set_playing(true)
	var kick: Array[float] = [0.0]
	var keys: Array[float] = [0.0]
	var played: Callable = func() -> bool:
		kick[0] = maxf(kick[0], Music.level(&"kick"))
		keys[0] = maxf(keys[0], Music.level(&"keys"))
		return keys[0] > 0.5 and Music.bar >= 1
	check(await _until(played), "the keys are heard: %f" % keys[0])
	check(kick[0] < 0.05, "and the kick is not: %f" % kick[0])
	Music.set_playing(false)

	# The keyboard still has its notes on its pads.
	await _go_to(_keyboard)
	_click("bar:0")
	await _frames(2)
	check(_keyboard.body.steps[2].glow() > LIT, "the keyboard's step pad is still lit")
	check(_keyboard.body.bars[1].glow() > 0.0, "and its second bar button")


func test_the_red_button_on_the_keyboard_wipes_its_tracks_and_its_key() -> void:
	await _start(false)
	var button: WipeButton = _keyboard.wipe
	check(button != null and _keyboard.part("wipe") == button, "the keyboard has one too")
	check(_in_picture(button.touch_point()), "in the picture")
	check(_keyboard.part_at(_keyboard.point_of("wipe")) == button, "under the pointer")
	_dress_the_song()
	Music.set_playing(true)

	_key(KEY_TAB)
	_key(KEY_0)
	check(not _keyboard.is_wiping(), "its key does nothing in the view of the room")
	_key(KEY_TAB)
	_key(KEY_0)
	check(_keyboard.is_wiping(), "looking at the keyboard, it arms it")
	var said: String = _keyboard.screen.status()
	check(said.contains("WIPE") and said.contains("AGAIN"), "the screen asks: %s" % said)
	check(said.contains(Music.song.track(&"keys").title.to_upper()), "and names the keys")
	for id: StringName in [&"bass", &"lead"]:
		check(not said.contains(Music.song.track(id).title.to_upper()), "not the %s" % id)
	_key(KEY_A, true)
	check(not _keyboard.is_wiping() and _has_the_beat(), "a note played stands it down")
	_key(KEY_A, false)
	_click("bar:1")
	_click("step:4")
	eq(_keyboard.writer.step, 20, "a step of the second bar is being written")
	await _frames(2)
	check(_keyboard.body.bars[1].glow() > LIT, "on the second bar")
	eq(_keyboard.wipes(), [_t(&"keys")] as Array[int], "the keys keyboard wipes the keys alone")
	var kept: String = _without_notes_of(_keyboard.wipes())

	_click("wipe")
	check(_keyboard.is_wiping() and _has_the_beat(), "the pointer arms it as well")
	_key(KEY_0)
	check(not _keyboard.is_wiping(), "pressed again, with the key or the pointer, it does it")
	for track: int in _keyboard.wipes():
		check(Music.song.tracks[track].is_empty(), "%s is empty" % Music.song.tracks[track].title)
	check(
		not Music.song.track(&"bass").is_empty(),
		"the bass, which has a keyboard of its own, is not"
	)
	eq(Music.song.to_json(), kept, "and nothing else about the song is different")
	check(_has_the_beat(), "the kick is where it was")
	check(Music.song.track(&"snare").has_note(20), "and the snare")
	eq(Music.song.bars(), 2, "the pattern is as long as it was")
	check(Music.playing, "the loop was running, and still is")
	eq(_keyboard.writer.step, 20, "the step being written is still chosen")
	eq(_keyboard.writer.bar(), 1, "on the second bar")
	await _frames(2)
	for step: GearPad in _keyboard.body.steps:
		check(step.glow() < LIT or step.index == 4, "the keyboard's step pads are empty")
	check(_keyboard.body.bars[1].glow() > 0.0, "its second bar button is still lit")

	# The drum machine still has its beat, and the same key wipes it.
	Music.set_playing(false)
	await _go_to(_drums)
	_click("bar:0")
	await _frames(2)
	check((_drums.part(_step(&"kick", 0)) as GearCell).glow() > LIT, "the kick is on its pad")
	_key(KEY_0)
	_key(KEY_0)
	check(Music.song.track(&"kick").is_empty(), "the key is the same on the drum machine")
	eq(Music.song.name, "Test", "and it is still the same song")
	check(not Music.playing, "a stopped loop stays stopped")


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
	check(not Music.song.track(&"keys").has_note(18, E4), "on the drums only")
	eq(Music.song.track(&"keys").length, Song.STEPS_PER_BAR, "the keys keep their own bar")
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

	# The keyboard has its own length: still one bar.
	await _go_to(_keyboard)
	eq(_keyboard.writer.pager.bars(), 1, "the keyboard's own pattern is still one bar")
	eq(_keyboard.body.bars[1].glow(), 0.0, "its second bar button is dark")
	_click("bar:3")
	eq(_keyboard.writer.bar(), 0, "and it stays on its one bar")


func test_length_and_the_bar_buttons_on_the_keyboard() -> void:
	await _start(false)
	var keys: Track = Music.song.track(&"keys")
	var bars: Array[GearButton] = _keyboard.body.bars
	eq(bars[1].glow(), 0.0, "one bar: the second bar button is dark")
	_key(KEY_3)
	eq(
		_keyboard.track,
		_t(&"keys"),
		"the keys keyboard plays the keys alone: a number key is no track"
	)
	_click("length")
	check(_keyboard.writer.pager.sets_length, "the keyboard has LENGTH too")
	var said: String = _keyboard.screen.status()
	check(said.contains("LENGTH: 1 BAR "), "the screen says how long the pattern is: %s" % said)
	await _frames(2)
	check((_keyboard.part("length") as GearButton).glow() > LIT, "LENGTH is lit")
	eq(bars[0].color(), BarPager.LENGTH_COLOR, "and the bar buttons show the length")
	_key(KEY_2)
	eq(Music.song.bars(), 2, "a number key is a length while it is lit")
	eq(keys.length, 2 * Song.STEPS_PER_BAR, "the keys' own length")
	check(keys.has_note(18, E4), "the new bar repeats the first")
	check(not Music.song.track(&"kick").has_note(16), "not the drums")
	eq(Music.song.track(&"kick").length, Song.STEPS_PER_BAR, "they keep their own bar")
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
	eq(Music.song.bars(), 1, "and a number key is not a length any more")

	# The drum machine has a length of its own.
	_click("length")
	_click("bar:2")
	eq(Music.song.bars(), 3, "three bars")
	_main.leave()
	check(not _keyboard.writer.pager.sets_length, "leaving lets go of LENGTH")
	await _go_to(_drums)
	eq(_drums.pager.bars(), 1, "the drum machine's own pattern is still one bar")
	eq(_drums.body.bars[1].glow(), 0.0, "its second bar button is dark")
	_click("bar:2")
	eq(_drums.pager.bar(), 0, "and its pads stay on its one bar")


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


## Make the song of `_start` one with something of everything in it that a
## wipe must leave alone: two bars, notes on every synth, a snare in the
## second bar and a kick past the end, a tempo, a swing, a key, a kit and
## sounds of its own, a knob that was turned and a mute.
func _dress_the_song() -> void:
	Music.set_length(Song.STEPS_PER_BAR * 3)
	Music.put_note(_t(&"kick"), 40)
	Music.set_length(Song.STEPS_PER_BAR * 2)
	Music.put_note(_t(&"snare"), 20)
	Music.put_note(_t(&"bass"), 5, E4 - 24, 80, 2)
	Music.put_note(_t(&"lead"), 20, E4 + 12, 110, 1, 50)
	Music.set_param("tempo", Music.song.tempo + 37.0)
	Music.set_param("swing", 0.3)
	Music.set_key(2, "minor")
	var kits: Array[Kit] = Kit.library()
	Music.apply_kit(kits[kits.size() - 1])
	var sounds: Array[Patch] = Patch.library(Track.SYNTH)
	Music.apply_patch(_t(&"keys"), sounds[sounds.size() - 1])
	Music.set_param("level", 0.37, _t(&"snare"))
	Music.set_param("level", 0.41, _t(&"bass"))
	Music.set_mute(_t(&"hat"), true)


## The song as a song file's text, as it would be with every note of some
## tracks taken away and nothing else changed.
func _without_notes_of(emptied: Array[int]) -> String:
	var copy: Song = Music.song.copy()
	for track: int in emptied:
		copy.tracks[track].clear()
	return copy.to_json()
