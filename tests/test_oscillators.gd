extends GearCase
## The oscillators (iteration 16, package C) through the game, with real
## mouse events on a synthesizer's SHAPE page: OSC 1, OSC 2 and SUB by their
## tabs, OSC 1's own pitch and fine tune, unison on either oscillator, the
## second's own table, the sub's level, octave and wave (its row of buttons),
## the wavetable's key tracking and snap, each turned and the engine playing
## it; a jack dropped on the three new targets of the matrix; the panel's
## pages; and a patch written before the new knobs taking them at the
## engine's defaults, so that an old sound never keeps a sub or a stack.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/oscillators_%d"
## How close the engine's value of a knob is to the song's.
const CLOSE: float = 0.0001
## The matrix's velocity, and its targets of this package, as the engine
## numbers them.
const VELOCITY: int = 5
const TO_OSC1: int = 8
const TO_SUB: int = 9
const TO_DETUNE: int = 10
## The knobs of this package, and their defaults (the engine's).
const NEW_KNOBS: Array[String] = [
	"osc1_semi",
	"osc1_detune",
	"osc2_unison",
	"osc2_unison_detune",
	"osc2_unison_width",
	"osc2_table",
	"sub_level",
	"sub_octave",
	"sub_shape",
	"wave_key",
	"wave_snap",
]

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _keys: int = -1
var _saves: String = ""
var _saved_patches: String = ""


func test_osc_1_has_a_pitch_and_a_stack_of_its_own() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	eq(shape.shown("oscs"), "osc1", "OSC 1 to begin with")
	check(_synth.part("param:osc1_semi").is_visible_in_tree(), "its PITCH can be pressed")
	check(not _synth.part("param:sub_level").is_visible_in_tree(), "the sub's LEVEL cannot")
	# Its pitch dragged up, a few semitones: the engine plays it.
	_turn("param:osc1_semi", -20.0)
	var semi: float = _music.get_param("osc1_semi", _keys)
	check(semi >= 1.0, "PITCH dragged up: %+d" % semi)
	near(_music.heard_param("osc1_semi", _keys), semi, CLOSE, "the engine follows")
	eq(_synth.pages.page(_keys).title, "OSC 1", "the panel's knobs on OSC 1")
	# Its fine tune by the wheel.
	_wheel("param:osc1_detune", 3)
	var fine: float = _music.get_param("osc1_detune", _keys)
	check(fine > 1.0, "FINE turned: %.1f cents" % fine)
	near(_music.heard_param("osc1_detune", _keys), fine, CLOSE, "the engine follows")
	check(shape.says(_synth.part("param:osc1_detune")).contains("CENTS"), "the line says it")
	# Its wave a saw, and seven copies of it: a supersaw.
	_music.set_param("osc1_shape", SynthPictures.SAW, _keys)
	_wheel("param:wave_unison", 8)
	var copies: int = int(_music.get_param("wave_unison", _keys))
	check(copies > 3, "UNISON turned up: %d" % copies)
	eq(int(_music.heard_param("wave_unison", _keys)), copies, "the engine follows")
	check(shape.says(_synth.part("param:wave_unison")).contains("SUPERSAW"), "the line says what")
	_turn("param:wave_detune", -20.0)
	check(_music.heard_param("wave_detune", _keys) > 20.0, "DETUNE wider")
	_turn("param:wave_width", -20.0)
	check(_music.heard_param("wave_width", _keys) > 0.6, "WIDTH wider")
	# A chord: the voices sound, and come out different on each side.
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds")
	_key(KEY_A, false)
	check(_synth.big.sounds.shaped(), "the sound is SHAPED")
	_finish()


func test_osc_2_stacks_and_reads_a_table_of_its_own() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	_click("%s:osc2" % ShapeLayout.TAB_ID)
	eq(shape.shown("oscs"), "osc2", "a click on OSC 2: its section")
	check(_synth.part("param:osc2_unison").is_visible_in_tree(), "its UNISON can be pressed")
	check(not _synth.part("param:osc1_semi").is_visible_in_tree(), "OSC 1's cannot")
	_wheel("param:osc2_unison", 5)
	var copies: int = int(_music.get_param("osc2_unison", _keys))
	check(copies > 1, "OSC 2's UNISON turned up: %d" % copies)
	eq(int(_music.heard_param("osc2_unison", _keys)), copies, "the engine follows")
	_turn("param:osc2_unison_detune", -20.0)
	check(_music.heard_param("osc2_unison_detune", _keys) > 20.0, "its DETUNE wider")
	_turn("param:osc2_unison_width", 20.0)
	check(_music.heard_param("osc2_unison_width", _keys) < 0.6, "its WIDTH narrower")
	# A table of its own: the knob stepped through the engine's tables.
	_wheel("param:osc2_table", 4)
	var table: int = int(_music.get_param("osc2_table", _keys))
	check(table > 0, "TABLE: one of its own (%d)" % table)
	eq(int(_music.heard_param("osc2_table", _keys)), table, "the engine follows")
	var said: String = shape.says(_synth.part("param:osc2_table"))
	check(said.contains("TABLE"), "the line names it: %s" % said)
	# Its pitch's fine tune is called FINE now, as OSC 1's.
	eq(SynthSections.label_of("osc2_detune"), "FINE", "OSC 2's FINE")
	eq(_synth.pages.page(_keys).title, "OSC 2", "the panel's knobs on OSC 2")
	_finish()


func test_the_sub_sounds_under_the_note() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	_click("%s:sub" % ShapeLayout.TAB_ID)
	eq(shape.shown("oscs"), "sub", "a click on SUB: its section")
	_turn("param:sub_level", -60.0)
	var level: float = _music.get_param("sub_level", _keys)
	check(level > 0.2, "LEVEL dragged up: %.2f" % level)
	near(_music.heard_param("sub_level", _keys), level, CLOSE, "the engine follows")
	eq(_synth.pages.page(_keys).title, "SUB", "the panel's knobs on the sub")
	# SQUARE from its row of buttons, two octaves down by the wheel.
	for value: int in 2:
		var id: String = "%s:sub_shape:%d" % [ShapeLayout.CHOOSE_ID, value]
		check(_synth.part(id) != null, "a button for each wave: %s" % id)
	_click("%s:sub_shape:1" % ShapeLayout.CHOOSE_ID)
	eq(int(_music.heard_param("sub_shape", _keys)), 1, "SQUARE")
	_wheel("param:sub_octave", 2)
	eq(int(_music.heard_param("sub_octave", _keys)), 1, "two octaves down")
	check(shape.says(_synth.part("param:sub_octave")).contains("OCTAVES UNDER"), "said")
	# A click on its picture: the next wave (round to the sine).
	_click("%s:sub" % ShapeLayout.PICTURE_ID)
	eq(int(_music.heard_param("sub_shape", _keys)), 0, "a click on the picture: SINE again")
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds")
	_key(KEY_A, false)
	_finish()


func test_the_wavetable_snaps_and_follows_the_key() -> void:
	await _start()
	await _open()
	var shape: SynthShape = _synth.big.shape
	_music.set_param("osc1_shape", SynthPictures.TABLE, _keys)
	check(_synth.part("param:wave_snap").is_visible_in_tree(), "SNAP can be pressed")
	_wheel("param:wave_snap", 2)
	eq(int(_music.heard_param("wave_snap", _keys)), 1, "SNAP on")
	check(shape.says(_synth.part("param:wave_snap")).contains("FRAME TO FRAME"), "said")
	_wheel("param:wave_key", -6)
	var key: float = _music.get_param("wave_key", _keys)
	check(key < -0.05, "KEY TRACK turned back: %.2f" % key)
	near(_music.heard_param("wave_key", _keys), key, CLOSE, "the engine follows")
	# A note high up reads further back, at a frame.
	_music.set_param("wave_position", 0.8, _keys)
	_music.note_on(_keys, 96, 100)
	var read: Callable = func() -> bool:
		var at: float = _music.wave_position(_keys)
		return at >= 0.0 and at < 0.79
	check(await _until(read), "the engine reads further back up the keys")
	var frames: int = _music.wave_frames(int(_music.get_param("wave_table", _keys)))
	var at: float = _music.wave_position(_keys) * (frames - 1)
	near(at, roundf(at), 0.001, "at a frame")
	_music.note_off(_keys, 96)
	_finish()


func test_a_jack_reaches_the_new_targets() -> void:
	await _start()
	await _open()
	var jack: String = "%s:%d" % [ShapeRoutes.JACK_ID, VELOCITY]
	# The velocity onto OSC 1's PITCH.
	_press(jack)
	_move("param:osc1_semi")
	_release("param:osc1_semi")
	eq(int(_music.heard_param("mod1_target", _keys)), TO_OSC1, "route 1 to OSC 1's pitch")
	# Onto the unison's DETUNE.
	_press(jack)
	_move("param:wave_detune")
	_release("param:wave_detune")
	eq(int(_music.heard_param("mod2_target", _keys)), TO_DETUNE, "route 2 to the detune")
	var said: String = SynthSections.amount_words(_music, TO_DETUNE, 0.5)
	eq(said, "+25 CT", "its amount in cents")
	# And with SUB shown, onto its LEVEL.
	_click("%s:sub" % ShapeLayout.TAB_ID)
	_press(jack)
	_move("param:sub_level")
	_release("param:sub_level")
	eq(int(_music.heard_param("mod3_target", _keys)), TO_SUB, "route 3 to the sub's level")
	eq(int(_music.heard_param("mod3_source", _keys)), VELOCITY, "from the velocity")
	# A hard note: the engine reports what each adds.
	_key(KEY_A, true)
	check(await _until(_sounding), "a note sounds")
	var moved: Callable = func() -> bool: return _music.motion(_keys).get("osc1_pitch", 0.0) > 1.0
	check(await _until(moved), "the engine reports OSC 1's pitch moved")
	check(_music.motion(_keys).has("sub_level"), "and the sub's level")
	check(_music.motion(_keys).has("unison_detune"), "and the detune")
	_key(KEY_A, false)
	_finish()


func test_a_patch_written_before_takes_no_sub_and_no_stack() -> void:
	await _start()
	# The game's list of knobs a sound may not have has every one of these,
	# at the engine's defaults; the Lug sets them too.
	for param: String in NEW_KNOBS:
		check(Patch.ADDED_LATER.has(param), "%s added later" % param)
		var info: Dictionary = _music.param_info(param, _keys)
		check(not info.is_empty(), "the engine has %s" % param)
		near(Patch.ADDED_LATER.get(param, -1.0), info.get("default", -2.0), 0.0, "its default")
		check(LugPath.FIXED.has(param), "the Lug sets %s" % param)
	check(LugPath.FIXED.has("wave_unison"), "and OSC 1's unison, which stacks its saw now")
	var path: String = Patch.user_path(Track.SYNTH, "before")
	var text: String = '{"name": "before", "for": "synth", "params": {"cutoff": 500, "level": 0.4}}'
	Song.write_text(path, text)
	var old: Patch = Patch.load_file(path)
	check(old != null, "it reads")
	near(old.params.get("sub_level", -1.0), 0.0, 0.0, "no sub")
	near(old.params.get("osc2_unison", -1.0), 1.0, 0.0, "no stack")
	# Taken over a sound with a sub, a stack and a snap, it plays as it always did.
	_music.set_param("sub_level", 0.8, _keys)
	_music.set_param("osc2_unison", 5.0, _keys)
	_music.set_param("wave_snap", 1.0, _keys)
	_music.set_param("osc1_semi", 7.0, _keys)
	_music.apply_patch(_keys, old)
	near(_music.heard_param("sub_level", _keys), 0.0, 0.0, "the sub does not linger")
	eq(int(_music.heard_param("osc2_unison", _keys)), 1, "nor the stack")
	eq(int(_music.heard_param("wave_snap", _keys)), 0, "nor the snap")
	near(_music.heard_param("osc1_semi", _keys), 0.0, 0.0, "nor OSC 1's pitch")
	# Every shipped synth sound has them, at their defaults but where it
	# means them.
	for sound: Patch in Patch.library(Track.SYNTH):
		for param: String in NEW_KNOBS:
			check(sound.params.has(param), "%s has %s" % [sound.name, param])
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
