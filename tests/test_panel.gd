extends TestCase
## The core groovebox, played the way a person plays it: with mouse clicks,
## drags and wheel turns on the things on its faceplate, and with keys. The
## tests find those things by id (`GrooveboxPanel.center_of`) and never by
## where they happen to be.
##
## Songs are built here in code, so nothing depends on the shipped templates.

const MAIN: PackedScene = preload("res://src/main.tscn")
const SCRATCH: String = "res://.shots/tests/panel_songs"
const TIMEOUT_SECONDS: float = 5.0
const KICK: int = 0
const SNARE: int = 1
const HAT: int = 3
const KEYS: int = 10
const LEAD: int = 11
const C3: int = 48
const BOTTOM: int = NoteGrid.ROWS - 1

var _main: Node3D
var _panel: GrooveboxPanel


func test_a_pad_writes_a_note_that_is_heard_and_a_second_press_removes_it() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	eq(_panel.grid.row_pitch(BOTTOM), C3, "the bottom row is the track's home note")
	check(not keys.has_note(5, C3), "the pad starts empty")

	_click("pad:5:%d" % BOTTOM)
	check(keys.has_note(5, C3), "a press writes the note")
	var note: Note = keys.note_at(5, C3)
	eq([note.velocity, note.length, note.chance], [100, 1, 100], "a plain, certain note")
	check(await _until(func() -> bool: return Music.voices(&"keys") > 0), "and it is heard")

	_click("pad:5:%d" % BOTTOM)
	check(not keys.has_note(5, C3), "a second press takes it away")

	await _until(func() -> bool: return Music.voices(&"keys") == 0)
	_press("key:%d" % BOTTOM)
	check(
		await _until(func() -> bool: return Music.voices(&"keys") > 0), "a row's own pad plays it"
	)
	_release("key:%d" % BOTTOM)
	check(keys.is_empty(), "without writing anything")


func test_pads_outside_the_key_work_the_same() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	var key: SongKey = Music.song.key
	var inside: int = _row_of(C3 + 4)
	var outside: int = _row_of(C3 + 1)
	check(key.contains(C3 + 4) and not key.contains(C3 + 1), "E is in C major, C sharp is not")
	check(inside >= 0 and outside >= 0, "and both have a row of pads")

	_click("pad:0:%d" % inside)
	_click("pad:1:%d" % outside)
	check(keys.has_note(0, C3 + 4), "the pad in the key writes its note")
	check(keys.has_note(1, C3 + 1), "and so does the pad outside it")
	_click("pad:1:%d" % outside)
	check(not keys.has_note(1, C3 + 1), "which comes off the same way")


func test_fold_leaves_only_the_rows_of_the_key() -> void:
	await _sit(KEYS)
	var key: SongKey = Music.song.key
	_click("fold")
	check(_panel.grid.fold, "the fold button is on")
	for row: int in NoteGrid.ROWS:
		check(key.contains(_panel.grid.row_pitch(row)), "folded: row %d is in the key" % row)
		if row > 0:
			check(_panel.grid.row_pitch(row) < _panel.grid.row_pitch(row - 1), "rows go down")
	eq(_panel.grid.row_pitch(BOTTOM), C3, "and the view has not moved")
	# Sixteen rows of C major from C3 reach two octaves up.
	eq(_panel.grid.row_pitch(0), C3 + 24 + 2, "the top row is the D two octaves up")
	_click("pad:2:0")
	check(Music.song.tracks[KEYS].has_note(2, C3 + 26), "a folded pad writes its own pitch")

	_click("fold")
	check(not _panel.grid.fold, "pressing it again unfolds")
	eq(_panel.grid.row_pitch(BOTTOM - 1), C3 + 1, "and every semitone has a row again")


func test_the_chord_helper_places_a_seventh_chord_from_the_key() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	var d3: int = C3 + 2
	_click("chord:4")
	eq(_panel.grid.chord, SongKey.SEVENTH, "the 7TH button is on")
	_click("pad:0:%d" % _row_of(d3))
	var chord: Array[int] = []
	for note: Note in keys.notes_at(0):
		chord.append(note.pitch)
	eq(chord, [d3, d3 + 3, d3 + 7, d3 + 10], "one pad on D writes D minor seventh: D F A C")
	eq(_panel.grid.selection().size(), 4, "and the whole chord is selected")
	_wheel("note:0", -2)
	eq(keys.note_at(0, d3 + 7).velocity, 92, "so the VELOCITY encoder turns all of it")

	_click("pad:0:%d" % _row_of(d3))
	check(keys.notes_at(0).is_empty(), "pressing the pad again takes the whole chord away")

	_click("chord:4")
	eq(_panel.grid.chord, 0, "pressing the lit button turns the helper off")
	_click("chord:3")
	_click("pad:4:%d" % BOTTOM)
	eq(keys.notes_at(4).size(), 3, "TRIAD writes three notes")
	_click("chord:5")
	_click("pad:8:%d" % BOTTOM)
	eq(keys.notes_at(8).size(), 5, "and 9TH five")


func test_the_length_velocity_and_chance_of_a_note() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	_drag("pad:2:%d" % BOTTOM, "pad:6:%d" % BOTTOM)
	check(keys.has_note(2, C3), "pressing and dragging writes a note")
	eq(keys.note_at(2, C3).length, 5, "as long as the pads it was dragged across")

	_wheel("pad:4:%d" % BOTTOM, 2)
	eq(keys.note_at(2, C3).velocity, 108, "the wheel over any pad of a note is its velocity")
	_wheel("note:0", -3)
	eq(keys.note_at(2, C3).velocity, 96, "and so is the VELOCITY encoder")
	_wheel("note:1", 3)
	eq(keys.note_at(2, C3).length, 8, "the LENGTH encoder holds it longer")
	_wheel("note:2", -4)
	eq(keys.note_at(2, C3).chance, 80, "the CHANCE encoder makes it less certain")
	_turn("note:2", 80.0)
	check(keys.note_at(2, C3).chance < 60, "encoders also turn by dragging")
	eq(keys.note_at(2, C3).velocity, 96, "and each leaves the rest of the note alone")

	# Holding a pad selects its note instead of removing it.
	_press("pad:2:%d" % BOTTOM)
	await wall_seconds(NoteGrid.HOLD_MSEC / 1000.0 + 0.1)
	_release("pad:2:%d" % BOTTOM)
	check(keys.has_note(2, C3), "a note that is held, not tapped, stays")

	_click("pad:10:%d" % BOTTOM)
	eq(keys.note_at(10, C3).velocity, 96, "the next note is hit as hard as the last one")
	eq(keys.note_at(10, C3).length, 1, "but is short")
	eq(keys.note_at(10, C3).chance, 100, "and certain")
	_click("pad:3:%d" % BOTTOM)
	check(not keys.has_note(2, C3), "pressing a pad a note is held across removes the note")


func test_the_drum_pads() -> void:
	await _sit(KICK)
	var kick: Track = Music.song.tracks[KICK]
	var snare: Track = Music.song.tracks[SNARE]
	var hat: Track = Music.song.tracks[HAT]
	eq(_panel.grid.rows(), 9, "one row of pads for each drum, the second cymbal too")

	_click("pad:3:0")
	check(kick.has_note(3), "a pad on the first row is a kick")
	eq(kick.note_at(3).velocity, 100, "at full strength")
	_wheel("pad:3:0", -10)
	eq(kick.note_at(3).velocity, 60, "the wheel makes it a soft one")
	_wheel("note:2", -10)
	eq(kick.note_at(3).chance, 50, "and the CHANCE encoder a maybe")
	_click("pad:3:0")
	check(not kick.has_note(3), "a second press takes it away")

	_click("pad:6:1")
	check(snare.has_note(6), "the second row is the snare")
	eq(Music.selected, SNARE, "and its pads point the groovebox at the snare")
	eq(snare.note_at(6).velocity, 60, "new hits are as hard as the last one was made")
	check(await _until(func() -> bool: return Music.voices(&"snare") > 0), "and it is heard")

	_drag("pad:8:%d" % HAT, "pad:11:%d" % HAT)
	for step: int in [8, 9, 10, 11]:
		check(hat.has_note(step), "a stroke along a row paints hits: step %d" % step)
	_drag("pad:9:%d" % HAT, "pad:10:%d" % HAT)
	check(hat.has_note(8) and hat.has_note(11), "a stroke from a hit erases")
	check(not hat.has_note(9) and not hat.has_note(10), "what it passes over")

	# A stroke a person makes takes many frames.
	_press("pad:8:%d" % HAT)
	for column: int in [9, 10, 11]:
		await get_tree().process_frame
		await get_tree().process_frame
		_move(_panel.center_of("pad:%d:%d" % [column, HAT]), Vector2(50.0, 0.0))
	_release("pad:11:%d" % HAT)
	check(hat.is_empty(), "a slow stroke erases every hit it passes over too")

	_press("key:0")
	eq(Music.selected, KICK, "the pad at the end of a row selects the drum")
	check(await _until(func() -> bool: return Music.voices(&"kick") > 0), "and plays it")
	_release("key:0")


func test_bars_and_pitch_are_paged() -> void:
	await _sit(LEAD)
	var lead: Track = Music.song.tracks[LEAD]
	var c4: int = lead.home_pitch
	Music.set_length(2 * Song.STEPS_PER_BAR)
	eq(_panel.grid.bar, 0, "the pads start on the first bar")
	_click("bar:1")
	eq(_panel.grid.bar, 1, "a bar button shows that bar")
	_click("pad:3:%d" % BOTTOM)
	check(lead.has_note(Song.STEPS_PER_BAR + 3, c4), "and the pads write into it")
	check(not lead.has_note(3, c4), "not into the first")
	_click("bar:3")
	eq(_panel.grid.bar, 1, "a bar the pattern does not have cannot be shown")
	_key(KEY_LEFT)
	eq(_panel.grid.bar, 0, "the left arrow goes back a bar")
	_key(KEY_LEFT)
	eq(_panel.grid.bar, 1, "and round")

	eq(_panel.grid.row_pitch(BOTTOM), c4, "the rows start at the track's home")
	_click("octave:1")
	eq(_panel.grid.row_pitch(BOTTOM), c4 + 12, "OCT + moves them an octave up")
	_click("scroll:-1")
	eq(_panel.grid.row_pitch(BOTTOM), c4 + 11, "the arrow buttons move one row")
	_key(KEY_UP)
	_key(KEY_Z)
	eq(_panel.grid.row_pitch(BOTTOM), c4, "the up arrow and Z do the same from the keyboard")
	_click("pad:0:0")
	check(lead.has_note(Song.STEPS_PER_BAR, c4 + 15), "the top row is fifteen semitones up")
	for press: int in 20:
		_click("octave:1")
	eq(_panel.grid.keyboard_base(), 108, "the keyboard stops with its top key on the C at 120")
	for press: int in 20:
		_click("scroll:1")
	eq(_panel.grid.row_pitch(0), Note.MAX_PITCH, "the view stops at the highest note there is")
	for press: int in 200:
		_click("scroll:-1")
	eq(_panel.grid.row_pitch(BOTTOM), 0, "and at the lowest")

	Music.put_note(LEAD, 0, c4 + 30)
	check(_panel.grid.has_notes_beyond(1), "the panel knows of notes above the rows it shows")
	check(not _panel.grid.has_notes_beyond(-1), "and that there are none below")


func test_every_parameter_the_engine_describes_is_on_an_encoder() -> void:
	await _sit(KEYS)
	var described: Dictionary = Music.describe()
	var targets: Dictionary[int, Array] = {Music.GLOBAL: described["globals"]}
	# The first set: the stage's second instruments are not on the panel.
	for track: Dictionary in described["tracks"]:
		if track["set"] == 0:
			targets[track["index"]] = track["params"]
	for target: int in targets:
		_click("master" if target == Music.GLOBAL else "track:%d" % target)
		eq(_panel.bank.target(), target, "the encoders are on %d" % target)
		var wanted: Array[String] = []
		for info: Dictionary in targets[target]:
			wanted.append(info["name"])
		var turned: Array[String] = []
		for page: int in _panel.bank.pages().size():
			_page(page)
			eq(_panel.bank.page_index(), page, "a button under the display shows its page")
			for slot: int in _panel.bank.page().dials.size():
				var dial: ParamDial = _panel.bank.dial(slot) as ParamDial
				if _turns(dial, slot, Music.param_info(dial.name, target)):
					turned.append(dial.name)
		wanted.sort()
		turned.sort()
		eq(turned, wanted, "every parameter of %d was found and turned" % target)
	Music.set_param("fx", 0.0)


func test_encoders_drag_reset_and_turn_finely() -> void:
	await _sit(KEYS)
	var slot: int = _show("cutoff", KEYS)
	var info: Dictionary = Music.param_info("cutoff", KEYS)
	Music.set_param("cutoff", 1000.0, KEYS)
	_turn("dial:%d" % slot, -40.0)
	var opened: float = Music.get_param("cutoff", KEYS)
	near(Param.position(info, opened) - Param.position(info, 1000.0), 0.2, 0.01, "a drag up")
	_wheel("dial:%d" % slot, -1, true)
	var fine: float = (
		Param.position(info, opened) - Param.position(info, Music.get_param("cutoff", KEYS))
	)
	near(fine, Dial.CLICK * Dial.FINE, 0.001, "with Shift the wheel goes a fifth as far")
	_press("dial:%d" % slot, true)
	_release("dial:%d" % slot)
	near(Music.get_param("cutoff", KEYS), info["default"], 0.01, "a double click resets")
	_wheel("cell:%d" % slot, -1)
	check(
		Music.get_param("cutoff", KEYS) < info["default"], "its place on the display turns it too"
	)

	slot = _show("osc1_shape", KEYS)
	Music.set_param("osc1_shape", 0.0, KEYS)
	_turn("dial:%d" % slot, -80.0)
	var shape: float = Music.get_param("osc1_shape", KEYS)
	near(shape, roundf(shape), 0.0, "a stepped parameter is dragged through whole values")
	check(shape >= 1.0, "and does move")

	_turn("filter", 60.0)
	check(
		Music.get_param("cutoff") < Music.param_info("cutoff")["max"], "the FILTER knob closes it"
	)
	var closed: float = Music.get_param("cutoff")
	Input.action_press(Controls.FILTER_UP)
	check(await _until(func() -> bool: return Music.get_param("cutoff") > closed), "and . opens it")
	Input.action_release(Controls.FILTER_UP)


func test_a_bank_with_more_pages_than_buttons_still_reaches_every_page() -> void:
	var params: Array = []
	for group: int in 12:
		for index: int in 7:
			var info: Dictionary = Music.param_info("volume").duplicate()
			info["name"] = "p%d_%d" % [group, index]
			info["group"] = "group%d" % group
			params.append(info)
	var pages: Array[DialBank.Page] = DialBank.build(params, Music.GLOBAL)
	eq(pages.size(), 12, "seven to a group cannot share pages")
	var big: Array = []
	for index: int in 20:
		var info: Dictionary = Music.param_info("volume").duplicate()
		info["name"] = "q%d" % index
		info["group"] = "big"
		big.append(info)
	var split: Array[DialBank.Page] = DialBank.build(big, Music.GLOBAL)
	eq(split.size(), 3, "a group too big for a page is split")
	eq(split[0].dials.size() + split[1].dials.size() + split[2].dials.size(), 20, "losing none")
	eq(split[1].title, "BIG B", "and the parts are lettered")
	check(split[0].dials.size() <= DialBank.SLOTS, "into pages that fit the encoders")


func test_the_patch_buttons_change_the_sound() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	var library: Array[Patch] = Patch.library(keys.kind)
	check(library.size() > 1, "there are patches to choose from")
	eq(keys.patch, "", "the track starts with no patch")
	_click("patch:1")
	eq(keys.patch, library[0].name, "the next button gives it the first patch")
	for param: String in library[0].params:
		near(Music.get_param(param, KEYS), library[0].params[param], 0.0001, param)
	_click("patch:1")
	eq(keys.patch, library[1].name, "and then the one after")
	for param: String in library[1].params:
		near(Music.get_param(param, KEYS), library[1].params[param], 0.0001, param)
	_click("patch:-1")
	_click("patch:-1")
	eq(keys.patch, library[-1].name, "the previous button goes round the other way")
	check(await _until(func() -> bool: return Music.voices(&"keys") > 0), "and it plays the sound")


func test_the_song_controls() -> void:
	await _sit(KEYS)
	var slot: int = _show("tempo", Music.GLOBAL)
	_wheel("dial:%d" % slot, 3)
	near(Music.song.tempo, 123.0, 0.0001, "the tempo encoder clicks through whole beats a minute")
	slot = _show("swing", Music.GLOBAL)
	_wheel("dial:%d" % slot, 5)
	near(Music.song.swing, 0.1, 0.0001, "the swing encoder")

	Music.put_note(KEYS, 2, C3)
	_click("bars:2")
	eq(Music.song.length, 32, "the 2 bars button")
	check(not Music.song.tracks[KEYS].has_note(18, C3), "which leaves the new bar empty")
	_click("double")
	eq(Music.song.length, 64, "DOUBLE IT makes the pattern twice as long")
	check(Music.song.tracks[KEYS].has_note(34, C3), "and repeats what was there")
	_click("double")
	eq(Music.song.length, 64, "but not past four bars")
	_click("bars:1")
	eq(Music.song.length, 16, "the 1 bar button")

	_click("root:1")
	_click("root:1")
	eq(Music.song.key.root, 2, "the key's root steps up")
	_click("scale:1")
	eq(Music.song.key.scale, SongKey.scale_names()[1], "and its scale steps through the scales")
	_click("root:-1")
	_click("scale:-1")
	eq(Music.song.key.label(), "Db major", "and both step back, named as the key spells it")

	check(not Music.playing, "the loop is stopped")
	_click("play")
	check(Music.playing, "the play button starts it")
	_key(KEY_SPACE)
	check(not Music.playing, "and Space stops it")


func test_the_track_buttons_and_keys() -> void:
	await _sit(KEYS)
	_click("track:%d" % LEAD)
	eq(Music.selected, LEAD, "a track button selects its track")
	_key(KEY_2)
	eq(Music.selected, SNARE, "and so does its number")
	_key(KEY_TAB)
	eq(Music.selected, SNARE + 1, "Tab is the next track")
	_key(KEY_Q)
	eq(Music.selected, SNARE, "Q the one before")
	_key(KEY_0)
	eq(Music.selected, KEYS - 1, "0 is the tenth track (the bass, since the second cymbal)")
	_key(KEY_EQUAL)
	eq(Music.selected, LEAD, "and equals the twelfth, the lead")
	_key(KEY_2)
	_click("master")
	check(_panel.bank.master, "MASTER puts the encoders on the whole song")
	eq(Music.selected, SNARE, "and leaves the pads where they were")
	_click("track:0")
	check(not _panel.bank.master, "a track button brings them back")

	_press("fx")
	near(Music.get_param("fx"), 1.0, 0.0, "the FX pad holds the effect")
	_release("fx")
	near(Music.get_param("fx"), 0.0, 0.0, "and lets go of it")
	_key(KEY_B, true)
	near(Music.get_param("fx"), 1.0, 0.0, "so does its key")
	_key(KEY_B, false)
	near(Music.get_param("fx"), 0.0, 0.0, "until it comes up")

	Music.put_note(KICK, 4)
	_click("clear")
	check(Music.song.tracks[KICK].has_note(4), "CLEAR asks first")
	_click("clear")
	check(Music.song.tracks[KICK].is_empty(), "and clears the track on the second press")


func test_the_keyboard_plays_the_track_and_records() -> void:
	await _sit(KEYS)
	var keys: Track = Music.song.tracks[KEYS]
	_key(KEY_A, true)
	_key(KEY_A, false)
	await wall_seconds(0.3)
	eq(Music.voices(&"keys"), 0, "with KEYS off the letters play nothing")

	_click("keys")
	check(_panel.keys.on, "the KEYS button turns the keyboard into a piano")
	_key(KEY_G, true)
	check(await _until(func() -> bool: return Music.voices(&"keys") > 0), "a key sounds its note")
	_key(KEY_G, false)
	check(keys.is_empty(), "without record nothing is written")
	_key(KEY_E, true)
	_key(KEY_E, false)
	check(_main.player.seated, "E is a note now, and does not get the player up")
	_click("chord:4")
	_key(KEY_A, true)
	check(
		await _until(func() -> bool: return Music.voices(&"keys") >= 4),
		"with CHORD on a key is a chord"
	)
	_key(KEY_A, false)
	_click("chord:4")

	Music.set_param("tempo", 240.0)
	_click("play")
	_click("record")
	check(Music.recording, "the REC button arms recording")
	_key(KEY_D, true)
	await wall_seconds(0.15)
	_key(KEY_D, false)
	var e3: int = C3 + 4
	var written: Callable = func() -> bool: return keys.pitch_range() == Vector2i(e3, e3)
	check(await _until(written), "a note played while recording is written: D is E")
	_key(KEY_R)
	check(not Music.recording, "R takes recording off again")

	_key(KEY_X)
	eq(_panel.grid.keyboard_base(), C3 + 12, "X moves the keyboard and the pads an octave up")
	_key(KEY_V)
	eq(_panel.grid.velocity, 110, "V hits harder")
	_key(KEY_C)
	_key(KEY_C)
	eq(_panel.grid.velocity, 90, "C softer")

	_key(KEY_1)
	_key(KEY_S, true)
	check(
		await _until(func() -> bool: return Music.voices(&"snare") > 0), "on drums S is the snare"
	)
	_key(KEY_S, false)
	_key(KEY_M)
	check(not _panel.keys.on, "M turns the piano off")
	_click("play")


func test_new_save_and_load() -> void:
	await _sit(KEYS)
	_empty_scratch()
	_panel.shelf.dir = SCRATCH
	Music.song.name = "Panel test"
	Music.put_note(KEYS, 3, C3 + 7, 80, 4, 50)
	_click("save")
	var saved: String = SCRATCH.path_join("panel-test.json")
	check(FileAccess.file_exists(saved), "SAVE writes the song to a file named after it")
	Music.put_note(KEYS, 9, C3)
	_click("save")
	eq(Song.list_files(SCRATCH).size(), 1, "saving again writes the same file")
	eq(Song.load_file(saved).tracks[KEYS].notes.size(), 2, "with what was added")

	_click("new")
	check(not Music.song.tracks[KEYS].is_empty(), "NEW asks first")
	_click("new")
	check(Music.song.tracks[KEYS].is_empty(), "and starts an empty song on the second press")
	eq(Music.song.name, SongShelf.NEW_NAME, "with a name of its own")
	_click("save")
	eq(Song.list_files(SCRATCH).size(), 2, "which is saved to a file of its own")

	# The list is a page at a time: while there are more songs than fit, the
	# last button turns the page, and after the last page comes the first.
	_click("load")
	check(_panel.shelf.open, "LOAD shows the songs on the display")
	var last: String = "soft:%d" % (PanelLayout.SLOTS - 1)
	var titles: Array[String] = []
	var pages: int = _panel.shelf.page_count()
	for turn: int in pages:
		eq(_panel.shelf.page, turn, "page %d of %d is showing" % [turn + 1, pages])
		check(not _panel.shelf.shown().is_empty(), "and has songs on it")
		for entry: SongShelf.Entry in _panel.shelf.shown():
			titles.append("%s %s" % [entry.tag, entry.title])
		if pages > 1:
			_click(last)
	check(_panel.shelf.open, "turning the pages leaves the list showing")
	eq(_panel.shelf.page, 0, "and comes back round to the first")
	check(titles.has("SAVED Panel test"), "the saved song is there: %s" % [titles])
	# A shipped song the factory has made a full song of is offered as that
	# full song instead (`SongList.Entry.replaces`); the others by their name.
	var replaced: Array = SongList.new().entries().map(
		func(e: SongList.Entry) -> String: return e.replaces
	)
	var templates: PackedStringArray = Song.list_files(Song.TEMPLATE_DIR)
	for template_path: String in templates:
		var title: String = "TEMPLATE %s" % Song.load_file(template_path).name
		var times: int = 0 if replaced.has(template_path.get_file()) else 1
		eq(
			titles.count(title),
			times,
			"%s is offered %d times, by its name: %s" % [template_path, times, titles]
		)
	var factory: int = 0
	for entry: SongList.Entry in SongList.new().entries():
		if entry.source == SongList.Source.FACTORY:
			factory += 1
			var tag: String = entry.group() + (" NEW" if entry.new else "")
			check(titles.has("%s %s" % [tag, entry.title]), "%s is offered" % entry.title)
	eq(
		titles.size(),
		(
			templates.size()
			- replaced.filter(func(r: String) -> bool: return not r.is_empty()).size()
			+ factory
			+ 2
		),
		"every template not made full, every song of the factory and both saved songs are offered"
	)
	_click("soft:%d" % _turn_to("SAVED Panel test"))
	check(not _panel.shelf.open, "the button under a song loads it and puts the list away")
	eq(Music.song.name, "Panel test", "the song is back")
	var note: Note = Music.song.tracks[KEYS].note_at(3, C3 + 7)
	check(note != null, "with its notes")
	if note != null:
		eq(note.to_array(), [3, C3 + 7, 80, 4, 50], "as they were written")

	# A list that fits on one page: the last button puts it away.
	_click("load")
	_panel.shelf.entries.resize(3)
	_click(last)
	check(not _panel.shelf.open, "the last button puts a short list away")
	eq(Music.song.name, "Panel test", "and leaves the song alone")
	# A list that does not: the last button is taken, so LOAD puts it away.
	_click("load")
	while not _panel.shelf.has_more_pages():
		_panel.shelf.entries.append(_panel.shelf.entries[0])
	_click(last)
	check(_panel.shelf.open, "the last button of a long list turns the page")
	eq(_panel.shelf.page, 1, "to the next one")
	_click("load")
	check(not _panel.shelf.open, "and LOAD again puts the list away")
	eq(Music.song.name, "Panel test", "and leaves the song alone")
	_click("load")
	var template: int = -1
	for slot: int in _panel.shelf.shown().size():
		if _panel.shelf.shown()[slot].tag == "TEMPLATE" and template < 0:
			template = slot
	var template_title: String = _panel.shelf.shown()[template].title
	_click("soft:%d" % template)
	eq(Music.song.name, template_title, "a template loads the same way")
	_click("save")
	eq(Song.list_files(SCRATCH).size(), 3, "and is saved as a new song, not over the template")
	Music.set_playing(false)


func test_the_pads_fold_away_and_the_room_can_still_be_looked_at() -> void:
	await _sit(KEYS)
	check(_panel.expanded, "the pads are out to begin with")
	var tall: float = _panel.size.y
	check(_panel.center_of("pad:0:0") != Vector2.INF, "and can be found")
	_key(KEY_ENTER)
	check(not _panel.expanded, "Enter folds them away")
	eq(_panel.center_of("pad:0:0"), Vector2.INF, "they are gone")
	check(_panel.center_of("play") != Vector2.INF, "the console stays")
	check(_panel.size.y < tall / 2.0, "and the panel is much lower")
	check(_panel.hint() != "", "the hint line says what the keys do")
	_click("track:0")
	eq(Music.selected, KICK, "the console still works")
	_click("pads")
	check(_panel.expanded, "the PADS button brings them back")

	# Right mouse drag looks around, also with the pointer over the panel.
	var before: Basis = _main.rig.camera.global_transform.basis
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _panel.center_of("pad:8:8")
	motion.global_position = motion.position
	motion.relative = Vector2(120.0, 0.0)
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	get_viewport().push_input(motion, true)
	for frame: int in 5:
		await get_tree().process_frame
	check(not _main.rig.camera.global_transform.basis.is_equal_approx(before), "the camera turned")

	_main.stand_up()
	await get_tree().process_frame
	check(not _panel.visible, "getting up puts the groovebox away")


## The game, seated at the groovebox, with an empty one-bar song in C major
## that is not playing, pointed at `track`, and nothing sounding.
##
## Loading a song lets go of the notes of the test before, but they ring on
## through their release (half a second for the keys), and a drum hit rings
## out whatever happens. A test that began before they were gone would count
## them as its own: one that asks whether something sounds would be told yes,
## and one that asks for silence no.
func _sit(track: int) -> void:
	var song: Song = Song.new()
	song.name = "Test"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	Music.selected = track
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_main.sit_down()
	await get_tree().process_frame
	await get_tree().process_frame
	_panel = _main.hud.panel
	await _until(_quiet)


## Whether no track is sounding a note.
func _quiet() -> bool:
	for track: Track in Music.song.tracks:
		if Music.voices(track.id) > 0:
			return false
	return true


## The row of pads that stands for a pitch, or -1.
func _row_of(pitch: int) -> int:
	for row: int in NoteGrid.ROWS:
		if _panel.grid.row_pitch(row) == pitch:
			return row
	return -1


## Put the encoders on the page that has a parameter. Returns its encoder.
func _show(param: String, target: int) -> int:
	_click("master" if target == Music.GLOBAL else "track:%d" % target)
	if _panel.bank.target() != target:
		_click("master")
	var pages: Array[DialBank.Page] = _panel.bank.pages()
	for page: int in pages.size():
		for slot: int in pages[page].dials.size():
			if (pages[page].dials[slot] as ParamDial).name == param:
				_page(page)
				return slot
	return -1


## Shows a page of encoders with the buttons under the display, the last
## of which brings the next lot of pages when there are more than buttons.
func _page(page: int) -> void:
	var lot: int = DialBank.SLOTS - 1
	if _panel.bank.pages().size() <= DialBank.SLOTS:
		_click("soft:%d" % page)
		return
	for press: int in _panel.bank.pages().size():
		if _panel.bank.page_index() / lot == page / lot:
			break
		_click("soft:%d" % lot)
	_click("soft:%d" % (page % lot))


## Turn an encoder with the wheel and check that its parameter follows.
func _turns(dial: ParamDial, slot: int, info: Dictionary) -> bool:
	var before: float = dial.value()
	var up: bool = before < info["max"]
	_wheel("dial:%d" % slot, 1 if up else -1)
	var after: float = dial.value()
	check(after > before if up else after < before, "%s turns" % dial.name)
	if info["curve"] == "step":
		near(absf(after - before), 1.0, 0.0, "%s moves by one whole value a click" % dial.name)
	return after != before


func _mouse(id: String, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	var at: Vector2 = _panel.center_of(id)
	check(at != Vector2.INF, "%s is on the faceplate" % id)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _press(id: String, double_click: bool = false) -> void:
	if double_click:
		var at: Vector2 = _panel.center_of(id)
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.double_click = true
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
	else:
		_mouse(id, MOUSE_BUTTON_LEFT, true)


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


## Press on one thing, move the pointer to another, let go.
func _drag(from: String, to: String) -> void:
	_press(from)
	_move(_panel.center_of(to), _panel.center_of(to) - _panel.center_of(from))
	_release(to)


## Press on an encoder and drag by `pixels` (down is positive), then let go.
func _turn(id: String, pixels: float) -> void:
	_press(id)
	_move(_panel.center_of(id) + Vector2(0.0, pixels), Vector2(0.0, pixels))
	_release(id)


func _move(to: Vector2, relative: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = to
	motion.global_position = to
	motion.relative = relative
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)


## A key of the keyboard: down, up, or (by default) both.
func _key(code: Key, pressed: Variant = null) -> void:
	for down: bool in [true, false] if pressed == null else [pressed]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## With the list of songs showing: turn its pages until one offers the song
## with this tag and title, and return the place it is in (-1 if none does).
func _turn_to(wanted: String) -> int:
	for turn: int in _panel.shelf.page_count():
		var shown: Array[SongShelf.Entry] = _panel.shelf.shown()
		for slot: int in shown.size():
			if "%s %s" % [shown[slot].tag, shown[slot].title] == wanted:
				return slot
		_click("soft:%d" % (PanelLayout.SLOTS - 1))
	return -1


func _empty_scratch() -> void:
	for file: String in Song.list_files(SCRATCH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
