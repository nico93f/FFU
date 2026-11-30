extends GearCase
## What every control does, in one plain line (iteration 17, package D, on
## the user's word: "complex instruments have a lot of knobs and it's not
## very clear what each of them does"): the table of words the user rewrites
## (`words/instruments.txt`, `GearWords`) reads clean; every engine
## parameter has a line; every part of every instrument in the game (every
## page of their big screens up) and every control of the booth's faceplate
## has one, but the spots of a touchscreen page that says what is under the
## pointer itself; every line of the file is a control that is there; and
## the plate at the foot shows it beside the name and value, no taller than
## the name alone made it, as the SHAPE page's own line does.

const CROWD_SEED: int = 3
## How tall the plate was with the name alone (package A's label: its
## letters and margins), in pixels of a picture 720 high.
const PLATE_WAS: float = 46.0

var _studio: Studio
## The file's lines some control landed on.
var _used: Dictionary[String, bool] = {}


func test_the_file_reads_clean() -> void:
	await get_tree().process_frame
	var wrong: PackedStringArray = GearWords.problems()
	check(wrong.is_empty(), "the words read clean: %s" % "; ".join(wrong))
	check(GearWords.keys().size() > 250, "and they are many (%d)" % GearWords.keys().size())


func test_every_engine_parameter_has_a_line() -> void:
	await get_tree().process_frame
	var missing: PackedStringArray = PackedStringArray()
	var description: Dictionary = Music.describe()
	for info: Dictionary in description["globals"]:
		_want(GearWords.param_key(info["name"], SongPlayer.GLOBAL, Music), missing)
	var tracks: Array = description["tracks"]
	for index: int in tracks.size():
		for info: Dictionary in tracks[index]["params"]:
			_want(GearWords.param_key(info["name"], index, Music), missing)
	check(missing.is_empty(), "every engine parameter has a line: missing %s" % ", ".join(missing))
	var cutoff: PackedStringArray = GearWords.about(
		GearWords.param_key("cutoff", Music.song.track_index(&"keys"), Music)
	)
	check(cutoff[0].begins_with("How bright the sound is"), "CUTOFF: %s" % cutoff)
	check(cutoff[1].begins_with("Drag up or down"), "a knob says how to work it: %s" % cutoff)


func test_every_part_of_every_instrument_has_a_line() -> void:
	await _start()
	var missing: PackedStringArray = PackedStringArray()
	var walked: int = 0
	for thing: Focusable in _main.gear:
		var station: GrooveboxStation = thing as GrooveboxStation
		if station != null:
			walked += await _walk_booth(station, missing)
			continue
		var gear: Instrument = thing as Instrument
		if gear == null:
			continue
		walked += await _walk(gear, missing)
	check(walked > 1500, "every part of every instrument walked (%d)" % walked)
	check(missing.is_empty(), "every part has a line: missing %s" % ", ".join(missing))
	# And every line of the file is one some control lands on (a typo, or a
	# control taken away, would leave one that is never read).
	var description: Dictionary = Music.describe()
	for info: Dictionary in description["globals"]:
		_use(GearWords.param_key(info["name"], SongPlayer.GLOBAL, Music))
	for index: int in description["tracks"].size():
		for info: Dictionary in description["tracks"][index]["params"]:
			_use(GearWords.param_key(info["name"], index, Music))
	var unused: PackedStringArray = PackedStringArray()
	for key: String in GearWords.keys():
		if not _used.has(key) and key != GearWords.KNOB_HOW:
			unused.append(key)
	check(unused.is_empty(), "every line is a control that is there: not %s" % ", ".join(unused))


func test_the_plate_says_what_the_knob_does_beside_its_name() -> void:
	await _start()
	var synth: SynthKeyboard = _studio.synth_2
	await _sit(synth)
	_hover("knob:0")
	check(await _until(_pointed_says.bind("CUTOFF")), "named: %s" % _pointed_line())
	var about: Callable = func() -> bool: return _about().size() == 2
	check(await _until(about), "and what it does: %s" % _about())
	check(_about()[0].begins_with("How bright the sound is"), "what it does: %s" % _about())
	check(_about()[1].contains("Drag"), "how to work it: %s" % _about())
	var plate: PointedPlate = _plate()
	check(plate.needs().y <= PLATE_WAS, "no taller than the name alone was: %s" % plate.needs())
	# A button: what it does and its key.
	_hover("record")
	check(await _until(_pointed_says.bind("REC")), "REC named: %s" % _pointed_line())
	check(await _until(func() -> bool: return _about_says("Records")), "%s" % _about())
	check(_about()[1].contains("R"), "and its key: %s" % _about())
	# Off every part, nothing.
	_main.leave()
	await _frames(2)
	check(_about().is_empty(), "nothing said on foot")


func test_the_plate_at_the_drum_machine_the_lug_the_master_and_the_booth() -> void:
	await _start()
	await _sit(_studio.drums)
	_hover("knob:3")
	check(await _until(func() -> bool: return _about_says("How long")), "DECAY: %s" % _about())
	await _sit(_studio.lug)
	_hover("groove:1")
	check(await _until(func() -> bool: return _about_says("bass rhythm")), "GROOVE: %s" % _about())
	await _sit(_studio.master)
	_hover("reverb_time")
	check(await _until(func() -> bool: return _about_says("room")), "REVERB SIZE: %s" % _about())
	_main.leave()
	await _frames(2)
	var station: GrooveboxStation = _main.station
	_main.focus(station)
	await _frames(3)
	var panel: GrooveboxPanel = station.panel
	panel.hovered = panel.layout.spot("play")
	check(
		await _until(func() -> bool: return _about_says("Starts the loop")), "PLAY: %s" % _about()
	)
	panel.hovered = panel.layout.spot("filter")
	check(await _until(func() -> bool: return _about_says("filter")), "FILTER: %s" % _about())


## At the game's 1280 pixels across (a plate out of the tree measures itself
## against that: the headless window is another shape), the longest words of
## the file beside a long name fit, made smaller; and it is as tall as ever.
func test_the_plate_fits_the_picture_with_the_longest_words() -> void:
	await get_tree().process_frame
	var plate: PointedPlate = PointedPlate.new()
	var longest: String = ""
	for key: String in GearWords.keys():
		var words: PackedStringArray = GearWords.about(key)
		if words[0].length() + words[1].length() > longest.length():
			longest = "%s|%s" % [words[0], words[1]]
	var named: String = "FILTER ENVELOPE  RECORDING, MOVES BY ITSELF  +8.0 oct"
	plate.say(named, longest.split("|"))
	var room: float = 1280.0 - 2.0 * PointedPlate.SIDE
	check(plate.needs().x <= room + 0.5, "it fits: %s in %.0f" % [plate.needs(), room])
	check(plate.needs().y <= PLATE_WAS, "no taller: %s" % plate.needs())
	plate.say("CUTOFF  520 Hz", GearWords.about("synth sound/cutoff"))
	check(plate.needs().x > 400.0, "a usual one is wider than the name alone: %s" % plate.needs())
	plate.free()


func test_the_god_mode_panel_turns_the_words_off_and_reads_them_again() -> void:
	await _start()
	await _sit(_studio.synth_2)
	_hover("knob:0")
	check(await _until(func() -> bool: return _about().size() == 2), "said: %s" % _about())
	check(_main.god.set_value(&"gear.words", false), "the switch is there")
	check(await _until(func() -> bool: return _about().is_empty()), "off: %s" % _about())
	check(_pointed_says("CUTOFF"), "the name and value still: %s" % _pointed_line())
	_main.god.set_value(&"gear.words", true)
	check(await _until(func() -> bool: return _about().size() == 2), "on again: %s" % _about())
	check(_main.god.press(&"gear.words.read"), "READ is there")
	check(await _until(func() -> bool: return _about().size() == 2), "read again: %s" % _about())
	GearWords.shown = true


func test_the_shape_page_says_what_a_knob_does() -> void:
	await _start()
	var synth: SynthKeyboard = _studio.synth_2
	await _sit(synth)
	synth.show_page(BigLayout.Page.SHAPE)
	await _frames(3)
	var said: String = synth.big.shape.says(synth.part("param:cutoff"))
	check(said.contains("HOW BRIGHT THE SOUND IS"), "the page's own line: %s" % said)
	said = synth.big.shape.says(synth.part("param:release"))
	check(said.contains("RINGS ON AFTER THE KEY"), "the release: %s" % said)
	check(not said.contains("DOUBLE CLICK"), "how to work it is the hint's: %s" % said)


# --- helpers ---


func _start() -> void:
	await get_tree().process_frame
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	await get_tree().process_frame
	await get_tree().physics_frame


func _sit(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(1)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## Every part of an instrument, every page of its big screen up: a line
## each, but where its touchscreen page says what is under the pointer
## itself (`_names` says nothing of it), unless it is a knob of the sound.
func _walk(gear: Instrument, missing: PackedStringArray) -> int:
	await _sit(gear)
	var synth: SynthKeyboard = gear as SynthKeyboard
	if synth != null:
		for page: int in [BigLayout.Page.SOUNDS, BigLayout.Page.SHAPE, BigLayout.Page.NOTES]:
			synth.show_page(page)
			await _frames(1)
	if gear is StudioLaptop:
		(gear as StudioLaptop).show_page(StudioLaptop.ARRANGE_PAGE)
		await _frames(1)
	if gear is Laptop:
		# Both tabs of its DAW, the FX tab's pads made too.
		var laptop: Laptop = gear
		laptop.show_daw(true)
		laptop.page.tab = DawPage.FX
		laptop.page.update()
		laptop.page.tab = DawPage.MIX
		laptop.page.update()
		await _frames(1)
	var walked: int = 0
	for node: Node in gear.find_children("*", "GearPart", true, false):
		var part: GearPart = node
		if gear.part(part.id) != part:
			continue
		walked += 1
		var key: String = GearWords.part_key(gear, part)
		var param: bool = not key.begins_with(GearWords.heading_of(gear) + "/")
		if gear._names(part).is_empty() and part is ScreenSpot and not param:
			continue
		_want(key, missing, "%s %s" % [gear.gear_name, part.id])
	_main.leave()
	await _frames(1)
	return walked


## Every control of the booth's faceplate, the pads out: a line each.
func _walk_booth(station: GrooveboxStation, missing: PackedStringArray) -> int:
	_main.focus(station)
	await _frames(3)
	var panel: GrooveboxPanel = station.panel
	var walked: int = 0
	for spot: PanelLayout.Spot in panel.layout.spots:
		panel.hovered = spot
		walked += 1
		_want(panel.about(), missing, "booth %s" % spot.id())
	panel.hovered = null
	_main.leave()
	await _frames(1)
	return walked


func _want(key: String, missing: PackedStringArray, called: String = "") -> void:
	var line: String = GearWords.line_of(key)
	var what: String = key if called.is_empty() else "%s (%s)" % [called, key]
	if line.is_empty():
		if not missing.has(what):
			missing.append(what)
		return
	_used[line] = true


func _use(key: String) -> void:
	var line: String = GearWords.line_of(key)
	if not line.is_empty():
		_used[line] = true


func _about() -> PackedStringArray:
	return _main.hud.pointed_about()


func _about_says(words: String) -> bool:
	var said: PackedStringArray = _about()
	return not said.is_empty() and said[0].contains(words)


func _plate() -> PointedPlate:
	return _main.hud.find_children("*", "PointedPlate", false, false)[0]
