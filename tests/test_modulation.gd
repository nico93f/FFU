extends GearCase
## Modulation that moves (iteration 16, package B) through the game, with
## real mouse events on a synthesizer's SHAPE page: a jack of the matrix
## dragged onto a knob makes a route and the engine plays it; the route's
## amount dragged, its target and source stepped, taken away; the tabs of
## the envelopes and the LFOs showing one section at a time; LFO 1's trigger
## picked from its row of buttons, its phase and fade turned; the panel's
## pages; and a patch written before the new knobs taking them at the
## engine's defaults, so that an old sound never keeps a route.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/modulation_%d"
## How close the engine's value of a knob is to the song's.
const CLOSE: float = 0.0001
## The matrix's sources and targets, as the engine numbers them.
const LFO_2: int = 2
const VELOCITY: int = 5
const TO_CUTOFF: int = 2
const TO_RESONANCE: int = 3

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _keys: int = -1
var _saves: String = ""
var _saved_patches: String = ""


func test_a_route_is_made_by_dragging_a_jack_onto_a_knob_and_changed() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	eq(int(_music.get_param("mod1_source", _keys)), 0, "the keys' sound has no route")
	# LFO 2's jack dragged onto the cutoff.
	var jack: String = "%s:%d" % [ShapeRoutes.JACK_ID, LFO_2]
	check(_synth.part(jack) != null, "a jack for LFO 2")
	check(shape.says(_synth.part(jack)).contains("DRAG IT ONTO A KNOB"), "the line says how")
	_press(jack)
	_move("param:resonance")
	_move("param:cutoff")
	check(not shape.jack_drag().is_empty(), "the jack's noodle follows the pointer")
	_release("param:cutoff")
	check(shape.jack_drag().is_empty(), "and is let go of")
	eq(int(_music.heard_param("mod1_source", _keys)), LFO_2, "route 1: from LFO 2")
	eq(int(_music.heard_param("mod1_target", _keys)), TO_CUTOFF, "to the cutoff")
	near(
		_music.heard_param("mod1_amount", _keys),
		SynthShape.NEW_ROUTE_AMOUNT,
		CLOSE,
		"a quarter of its span to begin with"
	)
	var spans: PackedFloat32Array = _music.describe()["mod_spans"]
	var values: Dictionary = _synth.big_face.shape.values()
	await _frames(2)
	values = _synth.big_face.shape.values()
	eq(ShapeRoutes.active(values).size(), 1, "the page has the route")
	eq(ShapeRoutes.rings_of("cutoff", values, spans).size(), 1, "a ring round the cutoff")
	eq(_synth.pages.page(_keys).title, "MODULATION 1 2", "the panel's knobs on the routes")
	# Its amount dragged up: more, and the engine plays it.
	_press("param:mod1_amount")
	_move("param:mod1_amount", Vector2(0.0, -40.0))
	_release("param:mod1_amount")
	var more: float = _music.get_param("mod1_amount", _keys)
	check(more > SynthShape.NEW_ROUTE_AMOUNT + 0.05, "dragged up, more: %.2f" % more)
	near(_music.heard_param("mod1_amount", _keys), more, CLOSE, "the engine follows")
	# And right, more still.
	_press("param:mod1_amount")
	_move("param:mod1_amount", Vector2(30.0, 0.0))
	_release("param:mod1_amount")
	check(_music.get_param("mod1_amount", _keys) > more + 0.05, "dragged right, more again")
	# TO stepped with a click: the resonance; FROM with the wheel.
	_click("param:mod1_target")
	eq(int(_music.heard_param("mod1_target", _keys)), TO_RESONANCE, "a click on TO: the next")
	check(shape.says(_synth.part("param:mod1_target")).contains("RESONANCE"), "said")
	_wheel("param:mod1_source", 1)
	eq(int(_music.heard_param("mod1_source", _keys)), LFO_2 + 1, "the wheel on FROM: ENV 2")
	# A second jack onto the cutoff: route 2.
	_press("%s:%d" % [ShapeRoutes.JACK_ID, VELOCITY])
	_move("param:cutoff")
	_release("param:cutoff")
	eq(int(_music.heard_param("mod2_source", _keys)), VELOCITY, "route 2: from the velocity")
	eq(int(_music.heard_param("mod2_target", _keys)), TO_CUTOFF, "to the cutoff")
	# Dropped where nothing can be moved: no route.
	_press("%s:%d" % [ShapeRoutes.JACK_ID, 1])
	_move("param:attack")
	_release("param:attack")
	eq(int(_music.heard_param("mod3_source", _keys)), 0, "nothing on the attack")
	# A note: the velocity moves its cutoff, as the engine reports it.
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds")
	var moved: Callable = func() -> bool: return absf(_music.motion(_keys).get("cutoff", 0.0)) > 0.1
	check(await _until(moved), "the engine reports the cutoff moved")
	_key(KEY_A, false)
	# OFF: route 1 gone.
	_click("%s:0" % ShapeRoutes.UNROUTE_ID)
	eq(int(_music.heard_param("mod1_source", _keys)), 0, "OFF: no source")
	near(_music.heard_param("mod1_amount", _keys), 0.0, 0.0, "and no amount")
	check(_synth.big.sounds.shaped(), "the sound is SHAPED")
	_finish()


func test_the_tabs_show_one_section_at_a_time() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	eq(shape.shown("envelopes"), "amp", "the amp's envelope to begin with")
	eq(shape.shown("lfos"), "lfo", "and LFO 1")
	check(_synth.part("param:attack").is_visible_in_tree(), "its knobs can be pressed")
	check(not _synth.part("param:env2_attack").is_visible_in_tree(), "ENV 2's cannot")
	_click("%s:env2" % ShapeLayout.TAB_ID)
	eq(shape.shown("envelopes"), "env2", "a click on ENV 2: its section")
	check(_synth.part("param:env2_attack").is_visible_in_tree(), "its knobs now")
	check(not _synth.part("param:attack").is_visible_in_tree(), "the amp's not")
	# Its knobs turn the engine's.
	_turn("param:env2_hold", -60.0)
	var hold: float = _music.get_param("env2_hold", _keys)
	check(hold > 0.1, "ENV 2's hold dragged up: %.2f s" % hold)
	near(_music.heard_param("env2_hold", _keys), hold, CLOSE, "the engine follows")
	# The keys walk the knobs, and the tab follows them.
	# KEY TRACK, ACCENT, ACCENT AT, then DRIVE's three, then the amp's DELAY.
	_click("param:filter_key")
	for step: int in 6:
		_key(KEY_RIGHT)
	eq(shape.touched, "amp_delay", "Right walks on into the envelopes")
	eq(shape.shown("envelopes"), "amp", "and their tab follows")
	# LFO 2 and the filter's envelope by their tabs, the delay on it.
	_click("%s:lfo2" % ShapeLayout.TAB_ID)
	eq(shape.shown("lfos"), "lfo2", "LFO 2")
	_click("%s:filter_env" % ShapeLayout.TAB_ID)
	_wheel("param:filter_delay", 5)
	check(_music.heard_param("filter_delay", _keys) > 0.05, "the filter envelope's delay")
	_finish()


func test_lfo_1_starts_with_each_note_at_its_phase_and_fades_in() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	for value: int in 2:
		var id: String = "%s:lfo_trigger:%d" % [ShapeLayout.CHOOSE_ID, value]
		check(_synth.part(id) != null, "a button for each trigger: %s" % id)
	_click("%s:lfo_trigger:1" % ShapeLayout.CHOOSE_ID)
	eq(int(_music.heard_param("lfo_trigger", _keys)), 1, "EACH NOTE")
	eq(_synth.pages.page(_keys).title, "LFO 1", "the panel's knobs on LFO 1")
	_wheel("param:lfo_phase", 10)
	check(_music.heard_param("lfo_phase", _keys) > 10.0, "its phase turned")
	_turn("param:lfo_fade", -50.0)
	var fade: float = _music.get_param("lfo_fade", _keys)
	check(fade > 0.5, "its fade dragged up: %.2f s" % fade)
	check(shape.says(_synth.part("param:lfo_fade")).contains("COME IN"), "the line says it")
	_turn("param:lfo_filter", -40.0)
	# A note: LFO 1 reaches a little and more as it comes in.
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds")
	var reach: Callable = func() -> bool: return _music.motion(_keys).get("lfo1_reach", -1.0) > 0.05
	check(await _until(reach), "the engine reports LFO 1 coming in")
	_key(KEY_A, false)
	# The slow syncs: 8, 16, 32 bars.
	var sync: Dictionary = _music.param_info("lfo_sync", _keys)
	var choices: PackedStringArray = sync["choices"]
	check("16 bars" in choices and "32 bars" in choices, "LFOs lock to 8, 16 and 32 bars")
	near(SynthPictures.synced_beats(choices.find("16 bars")), 64.0, 0.0, "16 bars drawn as such")
	_finish()


func test_a_patch_written_before_the_routes_takes_none() -> void:
	await _start()
	# The game's list of the knobs a sound may not have is the engine's
	# defaults, and has every knob of this package.
	for param: String in Patch.ADDED_LATER:
		var info: Dictionary = _music.param_info(param, _keys)
		check(not info.is_empty(), "the engine has %s" % param)
		near(Patch.ADDED_LATER[param], info.get("default", -1.0), 0.0, "%s's default" % param)
	for each: Array in SynthSections.SECTIONS:
		for param: String in each[2]:
			check(not _music.param_info(param, _keys).is_empty(), "the engine has %s" % param)
	for param: String in LugPath.FIXED:
		check(not _music.param_info(param, _keys).is_empty(), "the Lug's %s is a knob" % param)
	check(
		LugPath.FIXED.has("mod1_source") and LugPath.FIXED.has("lfo_trigger"), "the Lug sets them"
	)
	var path: String = Patch.user_path(Track.SYNTH, "before")
	var text: String = '{"name": "before", "for": "synth", "params": {"cutoff": 500, "level": 0.4}}'
	Song.write_text(path, text)
	var old: Patch = Patch.load_file(path)
	check(old != null, "it reads")
	near(old.params.get("mod1_source", -1.0), 0.0, 0.0, "no route")
	near(old.params.get("lfo_trigger", -1.0), 0.0, 0.0, "a free LFO")
	near(old.params.get("amp_delay", -1.0), 0.0, 0.0, "no delay")
	# Taken over a sound with a route and an accent, it plays as it always did.
	_music.set_param("mod1_source", LFO_2, _keys)
	_music.set_param("mod1_amount", 0.7, _keys)
	_music.set_param("accent", 0.8, _keys)
	_music.set_param("lfo_trigger", 1.0, _keys)
	_music.apply_patch(_keys, old)
	eq(int(_music.heard_param("mod1_source", _keys)), 0, "the route does not linger")
	near(_music.heard_param("accent", _keys), 0.0, 0.0, "nor the accent")
	eq(int(_music.heard_param("lfo_trigger", _keys)), 0, "nor the trigger")
	# Every chooser's row has a button for each of its knob's choices.
	for id: String in SynthSections.CHOOSERS:
		var held: Array = SynthSections.CHOOSERS[id]
		var choices: Dictionary = _music.param_info(held[0], _keys)
		eq(int(held[1]), (choices["choices"] as PackedStringArray).size(), "%s's buttons" % held[0])
	# The matrix's words are the engine's.
	var sources: PackedStringArray = _music.param_info("mod1_source", _keys)["choices"]
	var targets: PackedStringArray = _music.param_info("mod1_target", _keys)["choices"]
	eq(sources.size(), SynthSections.SOURCE_WORDS.size(), "a word for every source")
	eq(targets.size(), SynthSections.TARGET_WORDS.size(), "and every target")
	eq(targets.size(), SynthSections.TARGET_SPOTS.size(), "and a spot for every target")
	eq((_music.describe()["mod_spans"] as PackedFloat32Array).size(), targets.size(), "spans")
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
