extends GearCase
## The synth's filter types and drive (iteration 16, package A) through the
## game, with real mouse events on a synthesizer's SHAPE page: the filter's
## type picked from the row over its curve and the engine's filter with it,
## the vowel filter's cutoff called VOWEL and dragged through the vowels, the
## drive turned, its shape picked and its place stepped, the panel's pages
## with them; and a patch file written before the new knobs taking them at
## the engine's defaults.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/filters_and_drive_%d"
## How close the engine's value of a knob is to the song's.
const CLOSE: float = 0.0001

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _keys: int = -1
var _saves: String = ""
var _saved_patches: String = ""


func test_the_filter_s_type_is_picked_on_the_shape_page_and_heard() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	var face: ShapeScreen = _synth.big_face.shape
	eq(int(_music.get_param("filter_type", _keys)), 0, "the keys' sound has a low pass")
	for value: int in 5:
		var id: String = "%s:filter_type:%d" % [ShapeLayout.CHOOSE_ID, value]
		check(_synth.part(id) != null, "a button for each type: %s" % id)
	# HIGH: the song's knob and the engine's.
	await _frames(3)
	var drawn: int = face.spent().y
	_hover("%s:filter_type:1" % ShapeLayout.CHOOSE_ID)
	check(
		shape.says(_synth.part("%s:filter_type:1" % ShapeLayout.CHOOSE_ID)).contains("HIGH PASS"),
		"the line says what the button picks"
	)
	_click("%s:filter_type:1" % ShapeLayout.CHOOSE_ID)
	eq(int(_music.get_param("filter_type", _keys)), 1, "a click on HIGH: a high pass")
	near(_music.heard_param("filter_type", _keys), 1.0, CLOSE, "the engine plays it")
	await _frames(3)
	check(face.spent().y > drawn, "the filter's section drawn again with it")
	eq(_synth.pages.page(_keys).title, "FILTER", "the panel's knobs on the filter")
	check(_synth.big.sounds.shaped(), "the sound is SHAPED")
	# The slope: its knob, by the wheel.
	_wheel("param:filter_slope", 1)
	eq(int(_music.heard_param("filter_slope", _keys)), 1, "the wheel on SLOPE: 24 dB")
	# The vowel: the cutoff is the VOWEL now, dragged through the vowels.
	_click("%s:filter_type:4" % ShapeLayout.CHOOSE_ID)
	eq(int(_music.heard_param("filter_type", _keys)), 4, "a click on VOWEL: the vowel filter")
	check(shape.vowel(), "the page knows")
	var cutoff: ParamDial = shape.dial("cutoff")
	eq(SynthSections.words_of(cutoff, true)[0], "VOWEL", "the cutoff is called VOWEL")
	_music.set_param("cutoff", 30.0, _keys)
	eq(SynthSections.words_of(cutoff, true)[1], "A", "at its foot: A")
	check(shape.says(_synth.part("param:cutoff")).contains("VOWEL: A"), "and the line says so")
	_press("param:cutoff")
	_move("param:cutoff", Vector2(0.0, -100.0))
	_release("param:cutoff")
	var moved: String = SynthSections.words_of(cutoff, true)[1]
	check(moved != "A", "dragged up, another vowel: %s" % moved)
	near(
		_music.heard_param("cutoff", _keys),
		_music.get_param("cutoff", _keys),
		_music.get_param("cutoff", _keys) * CLOSE,
		"the engine plays where it is"
	)
	eq(SynthSections.words_of(shape.dial("filter_slope"), true)[1], "NONE", "no slope")
	# A note on the vowel filter sounds.
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds through the vowel")
	var loud: Callable = func() -> bool: return _music.track_level(_keys) > 0.05
	check(await _until(loud), "and is heard")
	_key(KEY_A, false)
	# AS IT WAS: the low pass again.
	_click(ShapeLayout.REVERT_ID)
	eq(int(_music.heard_param("filter_type", _keys)), 0, "AS IT WAS: the low pass")
	_finish()


func test_drive_is_turned_its_shape_picked_and_its_place_stepped() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	near(_music.get_param("drive", _keys), 0.0, CLOSE, "no drive on the keys' sound")
	_press("param:drive")
	_move("param:drive", Vector2(0.0, -60.0))
	_release("param:drive")
	var driven: float = _music.get_param("drive", _keys)
	check(driven > 0.1, "dragged up, the drive: %.2f" % driven)
	near(_music.heard_param("drive", _keys), driven, CLOSE, "the engine plays it")
	eq(_synth.pages.page(_keys).title, "FILTER ENVELOPE/DRIVE", "the panel's knobs on the drive")
	check(shape.says(_synth.part("param:drive")).contains("DRIVE"), "the line says the knob")
	for value: int in 3:
		var id: String = "%s:drive_shape:%d" % [ShapeLayout.CHOOSE_ID, value]
		check(_synth.part(id) != null, "a button for each shape: %s" % id)
	_click("%s:drive_shape:2" % ShapeLayout.CHOOSE_ID)
	eq(int(_music.heard_param("drive_shape", _keys)), 2, "FOLD")
	eq(int(_music.get_param("drive_place", _keys)), 1, "after the filter, as it starts")
	_wheel("param:drive_place", -1)
	eq(int(_music.heard_param("drive_place", _keys)), 0, "the wheel down: before the filter")
	# The drive's picture is the engine's curve, bent.
	var curve: PackedFloat32Array = _music.drive_curve(driven, 2.0, 9)
	var straight: PackedFloat32Array = _music.drive_curve(0.0, 2.0, 9)
	eq(curve.size(), 9, "the shape has its points")
	check(absf(curve[7] - straight[7]) > 0.01, "folded, it is not the straight line")
	near(straight[8], 1.0, 0.0001, "off, it is")
	_key(KEY_A, true)
	check(await _until(_sounding), "a driven note sounds")
	_key(KEY_A, false)
	_finish()


func test_the_filter_s_curve_is_the_engine_s_for_every_type() -> void:
	await _start()
	var hertz: PackedFloat32Array = SynthPictures.hertz_points()
	var low: PackedFloat32Array = _music.filter_curve(0.0, 0.0, 1000.0, 0.0, hertz)
	var high: PackedFloat32Array = _music.filter_curve(1.0, 0.0, 1000.0, 0.0, hertz)
	eq(low.size(), hertz.size(), "a level for every point")
	check(low[0] > -1.0 and low[low.size() - 1] < -40.0, "a low pass: lows through, highs not")
	check(high[0] < -40.0 and high[high.size() - 1] > -1.0, "a high pass: the other way")
	# The vowel's peaks: A's first formant at 730 Hz, U's at 300.
	var a: PackedFloat32Array = _music.filter_curve(4.0, 0.0, 30.0, 0.1, hertz)
	var u: PackedFloat32Array = _music.filter_curve(4.0, 0.0, 18000.0, 0.1, hertz)
	var louder_at: Callable = func(curve: PackedFloat32Array, hz: float, than: float) -> bool:
		return (
			curve[roundi(SynthPictures.share_of(hz) * (hertz.size() - 1))]
			> curve[roundi(SynthPictures.share_of(than) * (hertz.size() - 1))] + 6.0
		)
	check(louder_at.call(a, 730.0, 300.0), "A is open at 730 Hz")
	check(louder_at.call(u, 300.0, 730.0), "U at 300 Hz")
	_finish()


func test_a_patch_written_before_the_new_knobs_takes_them_at_their_defaults() -> void:
	await _start()
	# The game's list of them is the engine's own defaults.
	for param: String in Patch.ADDED_LATER:
		var info: Dictionary = _music.param_info(param, _keys)
		check(not info.is_empty(), "the engine has %s" % param)
		near(Patch.ADDED_LATER[param], info.get("default", -1.0), 0.0, "%s's default" % param)
	# And every chooser's row has a button for every one of its choices.
	for id: String in SynthSections.CHOOSERS:
		var held: Array = SynthSections.CHOOSERS[id]
		var info: Dictionary = _music.param_info(held[0], _keys)
		eq(int(held[1]), (info["choices"] as PackedStringArray).size(), "%s's buttons" % held[0])
	var path: String = Patch.user_path(Track.SYNTH, "before")
	var text: String = '{"name": "before", "for": "synth", "params": {"cutoff": 500, "level": 0.4}}'
	Song.write_text(path, text)
	var old: Patch = Patch.load_file(path)
	check(old != null, "it reads")
	near(old.params.get("filter_type", -1.0), 0.0, 0.0, "a low pass")
	near(old.params.get("drive", -1.0), 0.0, 0.0, "no drive")
	near(old.params.get("drive_place", -1.0), 1.0, 0.0, "after the filter")
	# Taken over a vowel with drive, it plays as it always did.
	_music.set_param("filter_type", 4.0, _keys)
	_music.set_param("drive", 0.7, _keys)
	_music.apply_patch(_keys, old)
	eq(int(_music.heard_param("filter_type", _keys)), 0, "the vowel does not linger")
	near(_music.heard_param("drive", _keys), 0.0, 0.0, "nor the drive")
	_finish()


func _start() -> void:
	_saves = SAVES_IN % OS.get_process_id()
	_saved_patches = Patch.user_dir
	Patch.user_dir = _saves.path_join("patches")
	_clear(Patch.user_dir.path_join(Track.SYNTH))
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
	_clear(Patch.user_dir.path_join(Track.SYNTH))
	Patch.user_dir = _saved_patches


func _clear(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))


## At SYNTH 2, its SHAPE page up all the way at once.
func _open() -> void:
	_synth = _studio.synth_2
	_keys = _synth.track
	_main.focus(_synth)
	_main.rig.snap()
	_gear = _synth
	await _frames(3)
	_key(KEY_I)
	_synth.stand.settle()
	_main.rig.snap()
	await _frames(3)


func _sounding() -> bool:
	return _music.voices(_music.song.tracks[_keys].id) > 0
