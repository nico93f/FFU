extends GearCase
## Iteration 7, package H: saving a cartridge in the studio. Through the game
## itself, with a fixed crowd: a found cartridge poured into a synthesizer,
## changed there and saved with WRITE as the player's own copy, which is what
## comes back out of the slot, then saved again onto itself; and a cartridge
## poured into the studio while nobody hears it lands all the same. (Until
## iteration 15's package S this file was `test_headphones.gd` and began
## with what was heard in the studio: that is `test_party_fader.gd` now.)

const CROWD_SEED: int = 5
## Where the player's own cartridges go while these tests run (a folder for
## each process: `--repeat` runs the file side by side).
const SAVES_IN: String = "res://.shots/tests/studio_saves_%d"
## Walking about in the studio, away from the door.
const IN_HERE: Vector3 = Vector3(-1.5, 0.0, 17.6)
## The party's tempo.
const PARTY_TEMPO: float = 120.0

var _player: Player
var _studio: Studio
var _saved_dir: String = ""
var _saves: String = ""


func test_a_found_cartridge_changed_in_the_studio_is_saved_as_the_player_s_own() -> void:
	await _start()
	var music: SongPlayer = _studio.music
	var keyboard: SynthKeyboard = _studio.synth_2
	var keys: int = music.song.track_index(&"keys")
	# In the studio, where its song can be heard. Out in the hall, where the
	# player comes in, the studio's engine rests once it has been out of
	# hearing for 0.4 s of game time, which one long frame is as the game boots
	# on a busy machine; a cartridge on its way into an engine that rests
	# lands only when the player comes in.
	_player.stand(IN_HERE)
	var in_hearing: Callable = func() -> bool:
		return not music.unheard and _studio.sound.studio_share > 0.5
	check(await _until(in_hearing), "in the studio its song can be heard")
	var found: Cartridge = null
	for cartridge: Cartridge in Cartridge.found():
		if cartridge.kind == Cartridge.KEYS and cartridge.parts[&"keys"].notes.size() > 0:
			found = cartridge
			break
	check(found != null, "a found keys cartridge ships")
	if found == null:
		_finish()
		return
	var found_file: String = FileAccess.get_file_as_string(found.path)
	var carts: Cartridges = _main.cartridges
	var thing: CartridgeThing = carts.pool.take_cartridge(
		found, Transform3D(Basis.IDENTITY, keyboard.slot.mouth() + Vector3.UP)
	)
	# Poured in (at once: the studio's song is stopped).
	check(keyboard.slot.insert(thing), "the found cartridge goes into the studio's keyboard")
	var poured: Callable = func() -> bool:
		return not keyboard.slot.is_pouring() and music.song.tracks[keys].notes.size() > 0
	check(await _until(poured), "and pours in")
	var before: int = music.song.tracks[keys].notes.size()
	eq(before, found.parts[&"keys"].notes.size(), "every note of it")
	# A note changed at the keyboard: one more, on a step it has free.
	var free: int = _free_step(music, keys)
	check(music.put_note(keys, free, 67, 100, 2) != null, "a note added on step %d" % free)

	_gear = keyboard
	_main.focus(keyboard)
	_main.rig.snap()
	await _frames(3)
	_click(GearSlot.WRITE_ID)
	await _frames(2)
	check(not keyboard.slot.naming, "WRITE saves it: no name to type")
	var copy: Cartridge = thing.cartridge
	eq(copy.name, GearSlot.MINE % found.name, "as the player's own, named after it")
	eq(copy.author, Cartridge.PLAYER, "the player's")
	eq(thing.kind, CartridgeKinds.named(Cartridge.KEYS, CartridgeKinds.Look.OWN), "and looks it")
	check(copy.path.begins_with(_saves), "on disk with the player's own (%s)" % copy.path)
	var read: Cartridge = Cartridge.load_file(copy.path)
	check(read != null, "a cartridge file")
	if read != null:
		eq(read.parts[&"keys"].notes.size(), before + 1, "holding the note that was changed")
		eq(read.name, copy.name, "under its name")
	eq(FileAccess.get_file_as_string(found.path), found_file, "the found one is as it was")
	eq(Cartridge.library(PackedStringArray([_saves])).size(), 1, "one file of the player's")
	_key(KEY_ESCAPE)
	await _frames(3)

	# Out of the slot, it is the copy that comes out.
	var stand: Vector3 = keyboard.global_transform * keyboard.stand_at
	_player.stand(stand + keyboard.global_transform.basis.z * 0.2)
	_aim(keyboard.global_rotation.y)
	await _physics(6)
	_send(Controls.GRAB, true)
	var grabbed: Callable = func() -> bool: return thing.held
	check(await _until(grabbed), "grabbed out of the slot")
	_send(Controls.GRAB, false)
	eq(keyboard.slot.docked, null, "the slot is empty")
	eq(thing.cartridge, copy, "the player's own copy in the hands")
	await _physics(10)

	# In again, changed again, saved onto itself.
	_player.grabber.clear_hands()
	await _physics(3)
	check(keyboard.slot.insert(thing), "back into the keyboard")
	check(await _until(func() -> bool: return not keyboard.slot.is_pouring()), "poured")
	var second: int = _free_step(music, keys)
	music.put_note(keys, second, 69, 100, 2)
	_main.focus(keyboard)
	_main.rig.snap()
	await _frames(3)
	_click(GearSlot.WRITE_ID)
	await _frames(2)
	check(not keyboard.slot.naming, "WRITE saves it again")
	eq(thing.cartridge.name, copy.name, "under the same name")
	eq(thing.cartridge.path, copy.path, "onto its own file")
	read = Cartridge.load_file(copy.path)
	if read != null:
		eq(read.parts[&"keys"].notes.size(), before + 2, "with both notes now")
	eq(Cartridge.library(PackedStringArray([_saves])).size(), 1, "and still one file")
	_key(KEY_ESCAPE)
	_finish()


## Out in the hall the studio cannot be heard and its engine rests; a
## cartridge poured into its keyboard all the same (thrown in through the
## door as it swings shut, say) lands, and the engine rests again. (It used
## to wait in an engine that rendered nothing until the player came in.)
func test_a_cartridge_poured_into_the_studio_nobody_hears_lands_all_the_same() -> void:
	await _start()
	var music: SongPlayer = _studio.music
	var keyboard: SynthKeyboard = _studio.synth_2
	var keys: int = music.song.track_index(&"keys")
	var asleep: Callable = func() -> bool: return music.unheard and music.resting
	check(await _until(asleep), "out in the hall the studio's engine rests")
	var found: Cartridge = null
	for cartridge: Cartridge in Cartridge.found():
		if cartridge.kind == Cartridge.KEYS and cartridge.parts[&"keys"].notes.size() > 0:
			found = cartridge
			break
	var thing: CartridgeThing = _main.cartridges.pool.take_cartridge(
		found, Transform3D(Basis.IDENTITY, keyboard.slot.mouth() + Vector3.UP)
	)
	check(keyboard.slot.insert(thing), "a found cartridge goes into the studio's keyboard")
	var poured: Callable = func() -> bool:
		return not keyboard.slot.is_pouring() and music.song.tracks[keys].notes.size() > 0
	check(await _until(poured), "and pours in, heard or not")
	eq(music.song.tracks[keys].notes.size(), found.parts[&"keys"].notes.size(), "every note")
	check(await _until(func() -> bool: return music.resting), "and the engine rests again")
	_finish()


# --- helpers ---


func _start() -> void:
	_saved_dir = Cartridge.save_dir
	_saves = SAVES_IN % OS.get_process_id()
	Cartridge.save_dir = _saves
	_clear_saves()
	Music.recording = false
	Music.load_song(_kicks(PARTY_TEMPO, 64))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_studio = _main.studio
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	Cartridge.save_dir = _saved_dir
	_clear_saves()


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(_saves):
		return
	for file: String in DirAccess.get_files_at(_saves):
		DirAccess.remove_absolute(_saves.path_join(file))


## A kick on every beat, `steps` long, at `tempo`.
func _kicks(tempo: float, steps: int) -> Song:
	var song: Song = Song.new()
	song.tempo = tempo
	song.length = steps
	for step: int in range(0, steps, 4):
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	return song


## A step of a track's loop with no note on it.
func _free_step(music: SongPlayer, track: int) -> int:
	var taken: Dictionary[int, bool] = {}
	for note: Note in music.song.tracks[track].notes:
		taken[note.step] = true
	for step: int in music.song.tracks[track].length:
		if not taken.has(step):
			return step
	return 0


func _aim(yaw: float) -> void:
	_player.body.rotation.y = yaw
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
