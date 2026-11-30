extends GearCase
## The synthesizer as a synth (iteration 15, package D), in the game itself
## with real mouse and key events on its big screen: the SOUNDS page (the
## families, a sound heard as the pointer passes over it, in the loop or as
## a phrase, taken with a click, taken back; browsing by the keys), the
## SHAPE page (a knob turned moves the engine's knob and the picture; the
## wheel and fine steps; a wave stepped by its picture; the filter's curve
## dragged; AS IT WAS), a sound saved as the player's own, back in MINE at
## the next start and carried by a cartridge, the small screen and the
## SOUND buttons agreeing with the pages, and the god mode panel's lines.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/synth_sounds_%d"
## How close the engine's value of a knob is to the song's (it keeps 32
## bits).
const CLOSE: float = 0.0001

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _keys: int = -1
var _saves: String = ""
var _saved_cartridges: String = ""
var _saved_patches: String = ""


func test_the_sounds_page_shows_families_and_a_sound_heard_is_taken_with_a_click() -> void:
	await _start()
	await _open(BigLayout.Page.SOUNDS)
	var big: BigScreen = _synth.big
	var browser: SoundBrowser = big.sounds
	eq(big.page, BigLayout.Page.SOUNDS, "M brings the SOUNDS page up")
	check(_synth.stand.wanted, "on the big screen")
	var names: Array[String] = []
	for family: SoundFamilies.Family in browser.catalog.families:
		names.append(family.title)
	for wanted: String in ["BASS", "KEYS", "PADS", "PLUCKS", "LEADS", "BRASS", "MINE"]:
		check(wanted in names, "a family of %s: %s" % [wanted, names])
	var before: String = _music.song.tracks[_keys].patch
	var knobs: Dictionary[String, float] = _values()
	eq(browser.current().name, before, "the sound it plays is the one shown")
	eq(browser.family, browser.catalog.find(before).x, "in its family")
	# The pads, by their tile.
	var pads: int = browser.catalog.index_of("pad")
	_click("family:%d" % pads)
	eq(browser.family, pads, "a click on a family shows its sounds")
	var sounds: Array[Patch] = browser.sounds()
	check(sounds.size() >= 5, "the pads: %d of them" % sounds.size())
	# Pointed at: heard, not taken.
	var first: Patch = sounds[1]
	_hover("card:%d" % browser.card_of(first.name))
	await _frames(2)
	eq(browser.heard, first, "the card under the pointer is heard")
	_heard_as(first, "the engine plays it")
	eq(_music.song.tracks[_keys].patch, before, "but the song keeps its own")
	check(not first.sounds_as(_values()), "its knobs too")
	check(browser.phrase.playing, "with the loop stopped, as a phrase")
	check(await _until(_sounding), "which is heard")
	var second: Patch = sounds[3]
	_hover("card:%d" % browser.card_of(second.name))
	await _frames(2)
	eq(browser.heard, second, "the next card pointed at is heard")
	_heard_as(second, "the engine plays that one now")
	# Off the cards: its own again.
	_hover("family:0")
	await _frames(2)
	check(browser.heard == null, "off the cards nothing is heard over its own")
	_heard_own("the engine plays its own sound again")
	# A click: taken.
	_click("card:%d" % browser.card_of(second.name))
	await _frames(1)
	eq(_music.song.tracks[_keys].patch, second.name, "a click takes it")
	_takes(second, "every knob of it")
	_heard_own("and the engine plays it as the song's")
	check(big.said().contains(second.name.to_upper()), "the screen says so: %s" % big.said())
	# TAKE BACK: the one before.
	_click(SoundsLayout.UNDO_ID)
	eq(_music.song.tracks[_keys].patch, before, "TAKE BACK puts the one before back")
	eq(_values(), knobs, "knob for knob, as it was")
	_key(KEY_ESCAPE)
	eq(big.page, BigLayout.Page.KEYS, "Esc: back to the keys")
	_finish()


func test_a_sound_is_heard_in_the_loop_that_plays() -> void:
	await _start()
	var song: Song = Song.new()
	var keys: int = song.track_index(&"keys")
	for bar: int in 2:
		song.tracks[keys].put(Note.new(bar * Song.STEPS_PER_BAR, 60, 100, 12))
	_music.load_song(song)
	_music.set_playing(true)
	await _open(BigLayout.Page.SOUNDS)
	var browser: SoundBrowser = _synth.big.sounds
	_click("family:%d" % browser.catalog.index_of("lead"))
	var lead: Patch = browser.sounds()[0]
	_hover("card:%d" % browser.card_of(lead.name))
	await _frames(2)
	eq(browser.heard, lead, "pointed at, heard")
	check(browser.in_loop, "in the loop that plays: the keys have notes")
	check(not browser.phrase.playing, "no phrase over it")
	_heard_as(lead, "the engine plays the loop's notes in it")
	check(
		browser.hearing_says() == "IN THE LOOP", "the screen says how: %s" % browser.hearing_says()
	)
	# Stopped: a phrase.
	_music.set_playing(false)
	var other: Patch = browser.sounds()[1]
	_hover("card:%d" % browser.card_of(other.name))
	await _frames(2)
	check(not browser.in_loop and browser.phrase.playing, "with the loop stopped, a phrase")
	check(browser.hearing_says().contains("STOPPED"), "and says why")
	_finish()


func test_sounds_are_browsed_by_the_keys() -> void:
	await _start()
	await _open(BigLayout.Page.SOUNDS)
	var browser: SoundBrowser = _synth.big.sounds
	var family: int = browser.family
	_key(KEY_RIGHT)
	eq(
		browser.family,
		posmod(family + 1, browser.catalog.families.size()),
		"Right: the next family"
	)
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	eq(browser.family, posmod(family - 1, browser.catalog.families.size()), "Left: the one before")
	var sounds: Array[Patch] = browser.sounds()
	_key(KEY_DOWN)
	eq(browser.cursor, 0, "Down: its first sound")
	eq(browser.heard, sounds[0], "heard")
	_key(KEY_DOWN)
	eq(browser.heard, sounds[1], "Down again: the next, heard")
	_heard_as(sounds[1], "the engine plays it")
	_key(KEY_UP)
	eq(browser.heard, sounds[0], "Up: back one")
	var before: String = _music.song.tracks[_keys].patch
	_key(KEY_ENTER)
	eq(_music.song.tracks[_keys].patch, sounds[0].name, "Enter takes it")
	_takes(sounds[0], "every knob")
	_ctrl(KEY_Z)
	eq(_music.song.tracks[_keys].patch, before, "Ctrl Z takes it back")
	# The letters still play.
	_key(KEY_A, true)
	check(await _until(_sounding), "A plays a note on the SOUNDS page")
	_key(KEY_A, false)
	_finish()


func test_shaping_turns_the_engine_and_moves_the_picture() -> void:
	await _start()
	await _open(BigLayout.Page.SHAPE)
	var shape: SynthShape = _synth.big.shape
	var face: ShapeScreen = _synth.big_face.shape
	eq(_synth.big.page, BigLayout.Page.SHAPE, "I brings the SHAPE page up")
	check(not _synth.big.sounds.shaped(), "the sound as it was taken")
	# The cutoff dragged up: the song's knob and the engine's, and the
	# picture drawn again.
	var cutoff: float = _music.get_param("cutoff", _keys)
	await _frames(3)
	var drawn: int = face.spent().y
	_press("param:cutoff")
	_move("param:cutoff", Vector2(0.0, -40.0))
	_release("param:cutoff")
	var turned: float = _music.get_param("cutoff", _keys)
	check(turned > cutoff * 1.5, "dragged up, the cutoff opens: %.0f to %.0f" % [cutoff, turned])
	near(_music.heard_param("cutoff", _keys), turned, turned * CLOSE, "the engine plays it")
	await _frames(3)
	var redrawn: int = face.spent().y - drawn
	# The filter's section and the line over the page, not all twelve.
	check(redrawn > 0 and redrawn < 6, "its picture is drawn again with it, alone: %d" % redrawn)
	check(shape.says(_synth.part("param:cutoff")).contains("CUTOFF"), "the line says the knob")
	eq(_synth.pages.page(_keys).title.contains("FILTER"), true, "the panel's knobs on its section")
	check(_synth.big.sounds.shaped(), "the sound is SHAPED now")
	# The wheel, and Shift for fine.
	var attack: float = shape.dial("attack").position()
	_wheel("param:attack", 2)
	var coarse: float = shape.dial("attack").position() - attack
	check(coarse > 0.0, "the wheel turns the attack up")
	var then: float = shape.dial("attack").position()
	_wheel("param:attack", 2, true)
	var fine: float = shape.dial("attack").position() - then
	check(fine > 0.0 and fine < coarse * 0.5, "Shift: finer steps (%.4f, %.4f)" % [fine, coarse])
	# A double click: where the engine starts it.
	_press("param:resonance", true)
	_release("param:resonance")
	near(
		_music.get_param("resonance", _keys),
		_music.param_info("resonance", _keys)["default"],
		CLOSE,
		"a double click puts it back"
	)
	# A wave stepped by its picture.
	var wave: int = int(_music.get_param("osc1_shape", _keys))
	_click("pic:osc1")
	eq(
		int(_music.get_param("osc1_shape", _keys)),
		posmod(wave + 1, 5),
		"a click on OSC 1: its next wave"
	)
	# The filter's curve dragged: the cutoff across, the resonance up.
	_press("pic:filter")
	var curve: Rect2 = ShapeLayout.picture("filter")
	near(
		_music.get_param("resonance", _keys),
		clampf((curve.end.y - curve.get_center().y) / curve.size.y, 0.0, 1.0),
		0.05,
		"pressed on the curve's middle: half the resonance"
	)
	_release("pic:filter")
	# AS IT WAS: the sound as taken.
	_click(ShapeLayout.REVERT_ID)
	check(not _synth.big.sounds.shaped(), "AS IT WAS: every knob back")
	_takes(_synth.big.sounds.current(), "the sound as it was taken")
	_finish()


func test_a_sound_saved_as_mine_comes_back_and_rides_a_cartridge() -> void:
	await _start()
	await _open(BigLayout.Page.SHAPE)
	_wheel("param:cutoff", 6)
	_wheel("param:release", 4)
	var shaped: Dictionary[String, float] = _values()
	# Ctrl S, a name typed (the letters are not notes meanwhile), Enter.
	_ctrl(KEY_S)
	check(_synth.big.saver.naming, "Ctrl S asks for a name")
	check(_synth.hint().contains("type its name"), "the hint says so")
	for code: Key in [KEY_N, KEY_I, KEY_G, KEY_H, KEY_T, KEY_SPACE, KEY_K, KEY_E, KEY_Y, KEY_S]:
		_key(code)
	await _frames(2)
	check(not _sounding(), "no note played while typing")
	eq(_synth.big.saver.typed, "night keys", "the name typed")
	_key(KEY_ENTER)
	check(not _synth.big.saver.naming, "Enter keeps it")
	var path: String = Patch.user_path(Track.SYNTH, "night keys")
	check(FileAccess.file_exists(path), "written as the player's own: %s" % path)
	eq(_music.song.tracks[_keys].patch, "night keys", "the synthesizer plays it by its name")
	var mine: Patch = Patch.load_file(path)
	check(mine != null and mine.sounds_as(shaped), "every knob as shaped")
	check(not _synth.big.sounds.shaped(), "and it is no longer SHAPED: it is a sound of its own")
	_key(KEY_M)
	var browser: SoundBrowser = _synth.big.sounds
	eq(browser.catalog.families[browser.family].id, SoundFamilies.MINE, "shown in MINE")
	eq(browser.sounds().size(), 1, "the one sound of the player's own")

	# The next start: a new game, MINE has it; taken at SYNTH 3.
	_main.leave()
	_main.queue_free()
	await _frames(2)
	await _start(false)
	await _open(BigLayout.Page.SOUNDS, _studio.synth_3)
	browser = _synth.big.sounds
	var at: int = browser.catalog.index_of(SoundFamilies.MINE)
	_click("family:%d" % at)
	eq(browser.sounds().size(), 1, "MINE has it at the next start")
	_click("card:%d" % browser.card_of("night keys"))
	var lead: int = _music.song.track_index(&"lead")
	eq(_music.song.tracks[lead].patch, "night keys", "taken at SYNTH 3")
	for param: String in shaped:
		if not param in Patch.NOT_IN_A_PATCH and param != "level":
			near(_music.get_param(param, lead), shaped[param], CLOSE, "SYNTH 3's %s" % param)
	# A cartridge written from SYNTH 3 carries it; poured into SYNTH 1.
	_key(KEY_ESCAPE)
	var synth: SynthKeyboard = _studio.synth_3
	_music.put_note(lead, 0, 72)
	var empty: CartridgeThing = _main.cartridges.pool.take_cartridge(
		null, Transform3D(Basis.IDENTITY, synth.slot.mouth() + Vector3.UP)
	)
	check(synth.slot.insert(empty), "an empty cartridge goes in")
	var made: Cartridge = synth.slot.write()
	synth.slot.finish_naming()
	check(made != null, "WRITE writes it")
	if made != null:
		var part: Cartridge.Part = made.parts[Cartridge.LEAD]
		eq(part.patch, "night keys", "the cartridge names the sound")
		near(part.params.get("cutoff", 0.0), shaped["cutoff"], CLOSE, "and carries its knobs")
		var into: SynthKeyboard = _studio.synth_1
		await _sit(into)
		var thing: CartridgeThing = _main.cartridges.pool.take_cartridge(
			made, Transform3D(Basis.IDENTITY, into.slot.mouth() + Vector3.UP)
		)
		check(into.slot.insert(thing), "it goes into SYNTH 1")
		var bass: int = _music.song.track_index(&"bass")
		var poured: Callable = func() -> bool: return _music.song.tracks[bass].patch == "night keys"
		check(await _until(poured), "and pours the sound in")
		near(_music.get_param("cutoff", bass), shaped["cutoff"], CLOSE, "every knob of it")
	_finish()


func test_the_small_screen_and_the_sound_buttons_agree_with_the_pages() -> void:
	await _start()
	await _sit(_studio.synth_2)
	_synth = _studio.synth_2
	# A click on the sound's name on the small screen: SOUNDS.
	_click(SynthKeyboard.SCREEN_SOUNDS_ID)
	eq(_synth.big.page, BigLayout.Page.SOUNDS, "the sound's name opens SOUNDS")
	_settle()
	await _frames(3)
	var browser: SoundBrowser = _synth.big.sounds
	# The SOUND buttons' key: the next sound, which the page follows.
	_key(KEY_BRACKETRIGHT)
	await _frames(2)
	var now: String = _music.song.tracks[_keys].patch
	var shown: Patch = browser.sounds()[browser.cursor]
	eq(shown.name, now, "] takes the next sound, and the page shows it: %s" % now)
	# The tabs: SHAPE, NOTES, and BACK TO KEYS.
	_click(BigLayout.TAB_IDS[BigLayout.Page.SHAPE])
	eq(_synth.big.page, BigLayout.Page.SHAPE, "the SHAPE tab")
	_click(BigLayout.TAB_IDS[BigLayout.Page.NOTES])
	eq(_synth.big.page, BigLayout.Page.NOTES, "the NOTES tab: the piano roll")
	check(_synth.roll.open, "open")
	_key(KEY_I)
	eq(_synth.big.page, BigLayout.Page.SHAPE, "I from the piano roll: SHAPE, the screen still up")
	check(not _synth.roll.open, "the roll put away")
	_click(BigLayout.BACK_ID)
	eq(_synth.big.page, BigLayout.Page.KEYS, "BACK TO KEYS")
	await _frames(2)
	# The knobs' row of the small screen: SHAPE.
	_click(SynthKeyboard.SCREEN_SHAPE_ID)
	eq(_synth.big.page, BigLayout.Page.SHAPE, "the knobs' row opens SHAPE")
	_key(KEY_I)
	eq(_synth.big.page, BigLayout.Page.KEYS, "I again: down")
	# The panel's knobs page through the SHAPE page's sections.
	var titles: Array[String] = []
	for page: DialBank.Page in _synth.pages.pages(_keys):
		titles.append(page.title)
	eq(titles[0], "FILTER", "the panel's first page is the filter's")
	# Since iteration 16's package B the drive has a page of its own, and
	# the LFOs, the second envelope and the matrix theirs.
	check(
		"FILTER ENVELOPE" in titles and "DRIVE" in titles, "the envelope, the drive: %s" % [titles]
	)
	check("MODULATION 1 2" in titles and "LFO 2" in titles, "the routes, LFO 2: %s" % [titles])
	# Since package C each oscillator has a page, and the sub.
	check(
		"OSC 1" in titles and "OSC 2" in titles and "SUB" in titles,
		"the oscillators: %s" % [titles]
	)
	check("MIX" in titles, "and on: %s" % [titles])
	_finish()


func test_the_stage_s_keyboards_have_the_pages_too() -> void:
	await _start()
	var stage: SynthKeyboard = _main.keyboard
	_music = Music
	await _open(BigLayout.Page.SOUNDS, stage)
	var browser: SoundBrowser = stage.big.sounds
	_click("family:%d" % browser.catalog.index_of("brass"))
	var stab: Patch = Patch.find(Track.SYNTH, "Brass stab")
	_click("card:%d" % browser.card_of("Brass stab"))
	eq(Music.song.tracks[_keys].patch, "Brass stab", "taken into the party's track")
	_takes(stab, "the party's keys play it")
	check(_studio.music.song.tracks[_keys].patch != "Brass stab", "and not the studio's")
	_key(KEY_I)
	eq(stage.big.page, BigLayout.Page.SHAPE, "SHAPE on the stage too")
	_wheel("param:cutoff", 3)
	check(
		Music.song.tracks[_keys].params["cutoff"] > stab.params["cutoff"], "its knobs the party's"
	)
	_finish()


func test_the_phrases_are_in_the_key_and_the_register_of_their_sort() -> void:
	var key: SongKey = SongKey.new(9, "minor")
	var bass: Array[Array] = SoundPhrase.notes_of("bass", key)
	var lead: Array[Array] = SoundPhrase.notes_of("lead", key)
	var pad: Array[Array] = SoundPhrase.notes_of("pad", key)
	eq((bass[0][1] as PackedInt32Array)[0], 45, "a bass in A minor starts on A2")
	check((lead[0][1] as PackedInt32Array)[0] > 64, "a lead plays high")
	eq((pad[0][1] as PackedInt32Array).size(), 4, "a pad holds a chord of four")
	for phrase: Array[Array] in [bass, lead, pad, SoundPhrase.notes_of("brass", key)]:
		for note: Array in phrase:
			for pitch: int in note[1]:
				check(key.contains(pitch), "%d is in the key" % pitch)


func test_the_god_mode_panel_has_the_sounds_lines() -> void:
	await _start()
	var god: GodMode = _main.god
	var says: String = god.says(&"studio.sounds.mine")
	var folder: String = Patch.user_dir.path_join(Track.SYNTH)
	check(
		says.contains(", in %s" % folder), "how many sounds of the player's own, where: %s" % says
	)
	god.set_value(&"studio.sounds.hear", false)
	check(not SoundBrowser.hears, "the switch: sounds not heard as pointed at")
	await _open(BigLayout.Page.SOUNDS)
	var browser: SoundBrowser = _synth.big.sounds
	_hover("card:1")
	await _frames(2)
	check(browser.heard == null, "pointed at, nothing heard")
	god.set_value(&"studio.sounds.hear", true)
	check(SoundBrowser.hears, "and back on")
	_finish()


# --- helpers ---


func _start(fresh: bool = true) -> void:
	if fresh:
		_saves = SAVES_IN % OS.get_process_id()
		_saved_cartridges = Cartridge.save_dir
		_saved_patches = Patch.user_dir
		Cartridge.save_dir = _saves.path_join("cartridges")
		Patch.user_dir = _saves.path_join("patches")
		_clear(Patch.user_dir.path_join(Track.SYNTH))
		_clear(Cartridge.save_dir)
	SoundBrowser.hears = true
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
	_keys = _music.song.track_index(&"keys")
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	SoundBrowser.hears = true
	_clear(Patch.user_dir.path_join(Track.SYNTH))
	_clear(Cartridge.save_dir)
	Cartridge.save_dir = _saved_cartridges
	Patch.user_dir = _saved_patches


func _clear(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## At a synthesizer (SYNTH 2 unless told), its big screen up on a page by
## the page's key, all the way up at once.
func _open(page: int, synth: SynthKeyboard = null) -> void:
	_synth = synth if synth != null else _studio.synth_2
	_keys = _synth.track
	if _main.focused != _synth:
		await _sit(_synth)
	var keys: Dictionary[int, Key] = {
		BigLayout.Page.NOTES: KEY_N, BigLayout.Page.SOUNDS: KEY_M, BigLayout.Page.SHAPE: KEY_I
	}
	_key(keys[page])
	_settle()
	await _frames(3)


func _settle() -> void:
	_synth.stand.settle()
	_main.rig.snap()


## A key with Ctrl held.
func _ctrl(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = true
		event.pressed = down
		get_viewport().push_input(event, true)


func _sounding() -> bool:
	return _music.voices(_music.song.tracks[_keys].id) > 0


## Every knob of the synthesizer's track, as the song has it.
func _values() -> Dictionary[String, float]:
	var found: Dictionary[String, float] = {}
	for info: Dictionary in _music.describe()["tracks"][_keys]["params"]:
		found[info["name"]] = _music.get_param(info["name"], _keys)
	return found


## The engine plays every knob of a sound on the track.
func _heard_as(sound: Patch, message: String) -> void:
	for param: String in sound.params:
		if param in Patch.NOT_IN_A_PATCH:
			continue
		var wanted: float = Param.fit(_music.param_info(param, _keys), sound.params[param])
		var heard: float = _music.heard_param(param, _keys)
		if absf(heard - wanted) > maxf(absf(wanted), 1.0) * CLOSE:
			check(false, "%s: %s is %f, not %f" % [message, param, heard, wanted])
			return
	check(true, message)


## The engine plays every knob as the song has it.
func _heard_own(message: String) -> void:
	for info: Dictionary in _music.describe()["tracks"][_keys]["params"]:
		var param: String = info["name"]
		var own: float = _music.get_param(param, _keys)
		var heard: float = _music.heard_param(param, _keys)
		if absf(heard - own) > maxf(absf(own), 1.0) * CLOSE:
			check(false, "%s: %s is %f, not %f" % [message, param, heard, own])
			return
	check(true, message)


## The track's knobs are a sound's, every one of it.
func _takes(sound: Patch, message: String) -> void:
	check(sound != null, "%s: there is a sound" % message)
	if sound == null:
		return
	for param: String in sound.params:
		if param in Patch.NOT_IN_A_PATCH:
			continue
		var wanted: float = Param.fit(_music.param_info(param, _keys), sound.params[param])
		var own: float = _music.get_param(param, _keys)
		if absf(own - wanted) > maxf(absf(wanted), 1.0) * CLOSE:
			check(false, "%s: %s is %f, not %f" % [message, param, own, wanted])
			return
	check(true, message)
