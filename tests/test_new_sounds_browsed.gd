extends GearCase
## Iteration 16's new sounds on a synthesizer's SOUNDS page (package F),
## with real mouse events: each family's tile says how many are NEW; each
## new sound's card is marked NEW, and pointed at, the engine plays every
## knob of it (a phrase of its sort, the loop being stopped), and plays the
## synthesizer's own sound again once the pointer leaves the cards.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/new_sounds_browsed_%d"
## How close the engine's value of a knob is to the sound's.
const CLOSE: float = 0.0001

var _studio: Studio
var _music: SongPlayer
var _synth: SynthKeyboard
var _keys: int = -1
var _saved_patches: String = ""


func test_every_new_sound_is_marked_and_heard_as_the_pointer_passes() -> void:
	await _start()
	var browser: SoundBrowser = _synth.big.sounds
	var screen: SoundsScreen = _synth.big_face.sounds
	var heard: Array[String] = []
	if browser.catalog == null:
		return
	for index: int in browser.catalog.families.size():
		var family: SoundFamilies.Family = browser.catalog.families[index]
		if family.fresh() == 0:
			continue
		_hover("%s:%d" % [SoundsLayout.FAMILY_ID, index])
		await _frames(1)
		var said: String = browser.says(_synth.hovered)
		check(said.contains("%d NEW" % family.fresh()), "its tile says how many: %s" % said)
		_click("%s:%d" % [SoundsLayout.FAMILY_ID, index])
		for sound: Patch in family.sounds:
			if not sound.is_new():
				continue
			var card: int = browser.card_of(sound.name)
			await _frames(1)
			check(
				SoundFamilies.NEW_WORD in screen.card_marks(card), "%s's card says NEW" % sound.name
			)
			_hover("%s:%d" % [SoundsLayout.CARD_ID, card])
			await _frames(2)
			eq(browser.heard, sound, "%s is heard as the pointer passes" % sound.name)
			_heard_as(sound, "the engine plays every knob of %s" % sound.name)
			check(browser.phrase.playing, "as a phrase of its sort (%s)" % browser.phrase.sort)
			check(await _until(_sounding), "%s sounds" % sound.name)
			check(browser.says(_synth.hovered).contains("NEW"), "the line over the page says NEW")
			heard.append(sound.name)
			# Off the cards: the synthesizer's own sound again.
			_hover("%s:%d" % [SoundsLayout.FAMILY_ID, index])
			await _frames(2)
			check(browser.heard == null, "off the cards nothing is heard over its own")
			_heard_own("the engine plays its own sound again after %s" % sound.name)
	var marked: int = 0
	for sound: Patch in Patch.library(Track.SYNTH):
		marked += int(sound.is_new())
	check(marked > 0, "there are sounds marked NEW")
	eq(heard.size(), marked, "every one was pointed at: %s" % [heard])
	var says: String = _main.god.says(&"studio.sounds.new")
	check(says.contains("NEW: %d: " % marked), "god mode says how many: %s" % says)
	check(says.contains("CHOIRS"), "and in which families: %s" % says)
	_finish()


func _start() -> void:
	_saved_patches = Patch.user_dir
	Patch.user_dir = (SAVES_IN % OS.get_process_id()).path_join("patches")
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
	await get_tree().process_frame
	await get_tree().physics_frame
	_synth = _studio.synth_2
	_keys = _synth.track
	_main.focus(_synth)
	_main.rig.snap()
	_gear = _synth
	await _frames(3)
	_key(KEY_M)
	_synth.stand.settle()
	_main.rig.snap()
	await _frames(3)
	var up: Callable = func() -> bool: return _synth.big.sounds.catalog != null
	check(await _until(up), "M brings the SOUNDS page up")


func _finish() -> void:
	SoundBrowser.hears = true
	Patch.user_dir = _saved_patches


func _sounding() -> bool:
	return _music.track_voices(_keys) > 0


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
