extends TestCase
## Cartridges as things (iteration 5, package E), in the game itself, with
## the keys a person presses: the shelf stocked at the start and asleep,
## grabbing one, slamming it into the right instrument and hearing the song
## change on the bar line, a wrong one bouncing off, taking one out, the one
## held up over the head playing with the party and then the studio,
## writing and naming an empty one and finding it on disk, the party's three
## keyboards each with their own part, each instrument's own length, and the
## sandbox's key. With a fixed crowd, waiting for things to happen and never
## counting on when.
##
## (Named to sort after `test_music.gd`: it loads songs.)

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 900
const ALIEN_SEED: int = 31
## Where the player's own cartridges go while these tests run.
const SAVES: String = "res://.shots/tests/my_cartridges"
const RHODES: String = "Sunday morning Rhodes"
const BASS_LINE: String = "Walking home bass"

var _main: Node3D
var _player: Player
var _sandbox: Sandbox
var _carts: Cartridges
var _saved_dir: String = ""
var _heard: Array[int] = []


func test_the_shelf_is_stocked_at_the_start_and_asleep() -> void:
	await _start()
	# Those made from the songs go up the first time the player comes near.
	var lofi: CartridgeShelf = _carts.library.bay_for("lofi")
	_place(lofi.middle() + lofi.out() * 0.9, lofi.facing_yaw())
	var found: Array[Cartridge] = Cartridge.found()
	await _until(func() -> bool: return _carts.pool.cartridges().size() > found.size())
	var on_shelf: int = 0
	var library: CartridgeLibrary = _carts.library
	for thing: CartridgeThing in _carts.pool.cartridges():
		if thing.is_blank():
			continue
		on_shelf += 1
		var at: Vector3 = thing.global_position
		var bay: CartridgeShelf = library.bay_holding(thing.center())
		check(bay != null, "%s stands in the library (%s)" % [thing.title(), at])
		if bay != null:
			eq(bay.genre, thing.cartridge.genre, "%s: in its genre's bay" % thing.title())
		eq(thing.kind, CartridgeKinds.for_cartridge(thing.cartridge), "and looks what it is")
	eq(
		on_shelf,
		found.size(),
		"every found cartridge is on the shelf, and none of the player's yet"
	)
	var all_asleep: Callable = func() -> bool:
		return _carts.pool.cartridges().all(
			func(thing: CartridgeThing) -> bool: return thing.sleeping
		)
	var frames: int = await _until(all_asleep)
	check(all_asleep.call(), "all of them asleep (after %d physics frames)" % frames)
	eq(_carts.box.empties().size(), BlankBox.SPOTS, "and the crate is full of empty ones")
	# A while later they are where they were: nothing was knocked about.
	var before: Dictionary[CartridgeThing, Vector3] = {}
	for thing: CartridgeThing in _carts.pool.cartridges():
		before[thing] = thing.global_position
	await _physics(60)
	var moved: float = 0.0
	for thing: CartridgeThing in before:
		moved = maxf(moved, thing.global_position.distance_to(before[thing]))
	check(moved < 0.003, "and they stay put (%s m)" % moved)
	# Organised: a bay for each genre, the drums below the leads in it.
	var lofi_drums: CartridgeThing = _carts.named("Dusty Sunday breaks")[0]
	var house_lead: CartridgeThing = _carts.named("Top four hook")[0]
	check(lofi.board_of(lofi_drums.center()) == 0, "lo-fi drums on the lo-fi bay's bottom board")
	check(library.bay_holding(house_lead.center()) == library.bay_for("house"), "in the house bay")
	check(lofi_drums.global_position.y < house_lead.global_position.y, "drums below leads")
	# Standing in front of it, the names are lent to what is near.
	await _until(func() -> bool: return _carts.labels.lent() > 10)
	check(_carts.labels.lent() > 10, "names are lent to the cartridges near the player")
	check(_carts.labels.lent() <= CartridgeLabels.LENT, "no more than there are")
	_finish()


# (The stage's instruments have no slots since iteration 7's package C:
# cartridges go into its mixer. The studio's keep theirs.)
func test_a_cartridge_slammed_into_its_keyboard_drops_in_on_the_bar_line() -> void:
	await _start()
	var studio: SongPlayer = _main.studio.music
	studio.load_song(_beat())
	studio.set_playing(true)
	var keyboard: SynthKeyboard = _main.studio.keyboard
	var keys: int = studio.song.track_index(&"keys")
	var before: int = studio.song.tracks[keys].notes.size()
	var rhodes: CartridgeThing = _carts.named(RHODES)[0]
	await _carry_to(rhodes, keyboard)
	check(rhodes.held, "the Rhodes cartridge is in the hands")
	await _physics(4)
	check(keyboard.slot.beckoning, "the studio keyboard's slot beckons")
	studio.handed_over.connect(_on_heard)
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return rhodes.slot == keyboard.slot)
	eq(rhodes.slot, keyboard.slot, "dropped by its slot, it is slammed in")
	check(rhodes.freeze, "and stands in it")
	check(keyboard.slot.is_pouring(), "it waits for the bar line")
	eq(studio.song.tracks[keys].notes.size(), before, "until then the song is as it was")
	var asked_on: int = studio.bar_count
	await _until(func() -> bool: return not _heard.is_empty())
	check(not _heard.is_empty(), "it is heard taking over")
	if not _heard.is_empty():
		check(
			_heard[0] > asked_on,
			"on a bar line still to come (%d, asked in %d)" % [_heard[0], asked_on]
		)
	var cartridge: Cartridge = rhodes.cartridge
	eq(studio.song.tracks[keys].patch, cartridge.parts[&"keys"].patch, "the keys take its sound")
	eq(
		studio.song.tracks[keys].notes.size(),
		cartridge.parts[&"keys"].notes.size(),
		"and its notes, and nothing else"
	)
	eq(studio.song.tracks[keys].length, cartridge.steps(), "and its length")
	eq(studio.song.tracks[0].notes.size(), 4, "the drums are as they were")

	# Taken out, the keyboard keeps what it got.
	await _physics(5)
	_press(Controls.GRAB)
	await _until(func() -> bool: return rhodes.held)
	_release(Controls.GRAB)
	check(rhodes.held, "grabbed out of the slot")
	eq(keyboard.slot.docked, null, "the slot is empty")
	await _physics(30)
	eq(
		studio.song.tracks[keys].notes.size(),
		cartridge.parts[&"keys"].notes.size(),
		"the keys keep it"
	)
	studio.set_playing(false)
	_finish()


func test_a_cartridge_for_another_instrument_bounces_off() -> void:
	await _start()
	var studio: SongPlayer = _main.studio.music
	var drums: DrumMachine = _main.studio.drums
	var kick: int = studio.song.track_index(&"kick")
	var before: String = JSON.stringify(studio.song.tracks[kick].notes.map(_fields))
	var bass: CartridgeThing = _carts.named(BASS_LINE)[0]
	await _carry_to(bass, drums)
	await _physics(4)
	check(not drums.slot.beckoning, "the studio's drum machine does not beckon to a bass line")
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return bass.refused_by == drums.slot)
	eq(bass.refused_by, drums.slot, "it is spat out")
	check(bass.slot == null, "and is not in")
	await _until(func() -> bool: return bass.sleeping)
	check(bass.global_position.distance_to(drums.slot.mouth()) > 0.25, "it lies away from the slot")
	await _physics(60)
	eq(
		JSON.stringify(studio.song.tracks[kick].notes.map(_fields)),
		before,
		"the drums are as they were"
	)
	eq(drums.slot.docked, null, "nothing went in")
	# The studio's keyboard takes it.
	check(_main.studio.keyboard.slot.accepts(bass), "the studio keyboard's slot would take it")
	_finish()


func test_held_up_a_cartridge_plays_with_the_party_and_then_the_studio() -> void:
	await _start()
	var preview: CartridgePreview = _carts.preview
	var rhodes: CartridgeThing = _carts.named(RHODES)[0]
	_place(Vector3(-2.0, 0.0, 9.5), PI)
	await _physics(5)
	_hand(rhodes)
	await _grab(rhodes)
	await _until(func() -> bool: return preview.player != null)
	check(preview.player != null, "held up, it plays")
	eq(preview.cartridge, rhodes.cartridge, "itself")
	eq(preview.leader, Music, "in time with the party")
	check(preview.player.is_following(), "following its clock")
	check(preview.player.playing, "and playing")
	eq(preview.player.bus, CartridgePreview.BUS, "on a bus of its own")
	check(
		AudioServer.get_bus_volume_db(AudioServer.get_bus_index(CartridgePreview.BUS)) < -3.0,
		"quietly"
	)
	eq(
		preview.player.song.tracks[preview.player.song.track_index(&"keys")].notes.size(),
		rhodes.cartridge.parts[&"keys"].notes.size(),
		"what it holds"
	)
	# Through the door into the studio, whose song is stopped: with the
	# party's there too, heard through the glass (package H).
	_place(Vector3(0.0, 0.0, 16.5), PI)
	await _physics(10)
	eq(preview.leader, Music, "in the studio, its song stopped, it plays with the party's")
	check(not preview.alone, "following it")
	_main.studio.music.set_playing(true)
	await _until(func() -> bool: return preview.leader == _main.studio.music)
	eq(preview.leader, _main.studio.music, "the studio's song started, it plays with that")
	await _until(func() -> bool: return not preview.alone)
	check(preview.player.is_following(), "following it")
	# Lowered to the chest, it stops.
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return preview.player == null)
	eq(preview.player, null, "lowered, it stops")
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return preview.player != null)
	check(preview.player != null, "up again, it plays again")
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return preview.player == null)
	eq(preview.player, null, "let go of, it stops")
	_main.studio.music.set_playing(false)
	_finish()


func test_an_empty_one_is_written_named_and_kept() -> void:
	await _start()
	var studio: Studio = _main.studio
	var drums: DrumMachine = studio.drums
	var empty: CartridgeThing = _carts.box.empties()[0]
	await _carry_to(empty, drums)
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return empty.slot == drums.slot)
	eq(empty.slot, drums.slot, "an empty one goes into the drum machine")
	check(not drums.slot.is_pouring(), "and pours nothing")
	await _until(func() -> bool: return _carts.box.empties().size() == BlankBox.SPOTS)
	eq(_carts.box.empties().size(), BlankBox.SPOTS, "the crate fills itself up again")
	# Play something in, then write it.
	var kick: int = studio.music.song.track_index(&"kick")
	studio.music.clear_tracks(studio.music.song.drum_tracks())
	for step: int in [0, 6, 10]:
		studio.music.put_note(kick, step, Note.DRUM_PITCH, 110)
	_main.focus(drums)
	await _frames(3)
	_click(drums, GearSlot.WRITE_ID)
	await _frames(2)
	check(drums.slot.naming, "WRITE writes it, and asks for a name")
	check(not empty.is_blank(), "it holds what the drum machine played")
	eq(empty.kind, CartridgeKinds.named(Cartridge.DRUMS, CartridgeKinds.Look.OWN), "and looks it")
	# Letters are letters now, not drums.
	var hits: int = studio.music.song.tracks[kick].notes.size()
	_type("My sick dnb")
	eq(drums.slot.typed, "My sick dnb", "the name is typed")
	eq(empty.cartridge.name, "My sick dnb", "and on the cartridge as it is typed")
	eq(studio.music.song.tracks[kick].notes.size(), hits, "and nothing was played or written")
	_key(KEY_ENTER)
	await _frames(2)
	check(not drums.slot.naming, "Enter keeps it")
	var path: String = SAVES.path_join("my-sick-dnb.json")
	check(FileAccess.file_exists(path), "it is on disk (%s)" % path)
	var read: Cartridge = Cartridge.load_file(path)
	check(read != null and read.name == "My sick dnb", "under its name")
	if read != null:
		eq(read.kind, Cartridge.DRUMS, "a drum cartridge")
		eq(read.author, Cartridge.PLAYER, "the player's")
		eq(read.parts[&"kick"].notes.size(), 3, "with the hits that were played")
	eq(Cartridge.library(PackedStringArray([SAVES])).size(), 1, "and only that one file")
	# WRITE again saves it onto itself (package H), with no name to type.
	studio.music.put_note(kick, 4, Note.DRUM_PITCH, 110)
	_click(drums, GearSlot.WRITE_ID)
	await _frames(2)
	check(not drums.slot.naming, "WRITE again saves it, and asks for nothing")
	read = Cartridge.load_file(path)
	eq(read.parts[&"kick"].notes.size(), 4, "the cartridge holds what is played now")
	eq(read.name, "My sick dnb", "under its name")
	eq(Cartridge.library(PackedStringArray([SAVES])).size(), 1, "still the one file")
	_main.leave()
	_finish()


func test_the_party_has_a_keyboard_for_each_part() -> void:
	await _start()
	var song: Song = Music.song
	var keyboards: Dictionary[StringName, SynthKeyboard] = {
		&"bass": _main.bass_keyboard,
		&"keys": _main.keyboard,
		&"lead": _main.lead_keyboard,
		&"bass_2": _main.bass_keyboard_2,
		&"keys_2": _main.keyboard_2,
		&"lead_2": _main.lead_keyboard_2,
	}
	for part: StringName in keyboards:
		var keyboard: SynthKeyboard = keyboards[part]
		eq(keyboard.track, song.track_index(part), "the %s keyboard plays the %s" % [part, part])
		eq(keyboard.playable_tracks(), [song.track_index(part)] as Array[int], "and only that")
		eq(keyboard.wipes(), [song.track_index(part)] as Array[int], "its red button wipes that")
		check(keyboard in _main.gear, "it can be walked up to")
		eq(keyboard.slot, null, "no slot: cartridges go into the mixer (iteration 7, C)")
		check(keyboard.global_position.y > 1.0, "it stands on the stand")
	# A number key does not turn the bass keyboard to another part.
	_main.focus(_main.bass_keyboard)
	await _frames(2)
	_key(KEY_2)
	_key(KEY_3)
	eq(_main.bass_keyboard.track, song.track_index(&"bass"), "it stays on the bass")
	_main.leave()
	# The studio's keyboard plays every part and turns to a cartridge's.
	var studio_keys: SynthKeyboard = _main.studio.keyboard
	eq(studio_keys.playable_tracks().size(), 3, "the studio's plays all three")
	var lead: CartridgeThing = _carts.named("Kalimba drops")[0]
	check(studio_keys.slot.accepts(lead), "and takes any part's cartridge")
	studio_keys.slot.insert(lead)
	await _frames(2)
	eq(studio_keys.track, _main.studio.music.song.track_index(&"lead"), "turning to its part")
	_finish()


func test_each_instrument_sets_its_own_length() -> void:
	await _start()
	var drums: DrumMachine = _main.drums
	var keyboard: SynthKeyboard = _main.keyboard
	var keys: int = Music.song.track_index(&"keys")
	var bass: int = Music.song.track_index(&"bass")
	_main.focus(drums)
	await _frames(2)
	_key(KEY_B)
	_key(KEY_2)
	for track: int in Music.song.drum_tracks():
		eq(
			Music.song.tracks[track].length,
			32,
			"LENGTH and 2 on the drum machine: its eight voices"
		)
	eq(Music.song.tracks[keys].length, 16, "the keys are as long as they were")
	eq(drums.pager.bars(), 2, "its pages are its own two bars")
	_main.leave()
	_main.focus(keyboard)
	await _frames(2)
	_key(KEY_B)
	_key(KEY_4)
	eq(Music.song.tracks[keys].length, 64, "LENGTH and 4 on the keys keyboard: the keys")
	eq(Music.song.tracks[bass].length, 16, "not the bass")
	eq(Music.song.tracks[0].length, 32, "nor the drums")
	eq(keyboard.writer.pager.bars(), 4, "its pages are its four")
	eq(drums.pager.bars(), 2, "and the drum machine's still two")
	eq(Music.song.length, 64, "the song is as long as its longest track")
	_main.leave()
	_finish()


func test_the_sandbox_key_drops_found_cartridges() -> void:
	await _start()
	_place(Vector3(-6.5, 0.0, 6.0), 0.0)
	await _physics(5)
	var before: int = _carts.pool.things.size()
	await _tap(Controls.NEW_CARTRIDGES)
	await _physics(2)
	var dropped: Array[CartridgeThing] = []
	for thing: CartridgeThing in _carts.pool.cartridges():
		if thing.dropped:
			dropped.append(thing)
	eq(dropped.size(), Cartridges.FINDS, "C drops a few in")
	eq(_carts.pool.things.size(), before + Cartridges.FINDS, "as new things")
	var genres: Dictionary[String, bool] = {}
	var kinds: Dictionary[StringName, bool] = {}
	for thing: CartridgeThing in dropped:
		genres[thing.cartridge.genre] = true
		kinds[thing.cartridge.kind] = true
		eq(thing.cartridge.author, Cartridge.FOUND, "found ones")
		check(
			thing.global_position.distance_to(_player.global_position) < 4.0,
			"in front of the player"
		)
	eq(genres.size(), 1, "of one genre")
	eq(kinds.size(), 4, "a drum loop, a bass line, chords and a lead")
	await _until(
		func() -> bool:
			return dropped.all(func(thing: CartridgeThing) -> bool: return thing.sleeping)
	)
	check(_main.hud.prompt().contains("C  cartridges"), "the hints say so")
	# Put everything back: they go.
	await _tap(Controls.PUT_BACK)
	await _physics(2)
	var still: int = 0
	for thing: CartridgeThing in _carts.pool.cartridges():
		still += 1 if thing.dropped else 0
	eq(still, 0, "putting everything back takes them away")
	_finish()


func test_pouring_on_the_bar_line_is_pouring() -> void:
	# The handover a slot asks for leaves the song as pouring at once would.
	var song: Song = Song.new()
	Music.load_song(song)
	Music.set_playing(false)
	var cartridge: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.is_drums() and found.bars == 2:
			cartridge = found
	check(cartridge != null, "a two-bar drum cartridge ships")
	if cartridge == null:
		return
	var slot: CartridgeSlot = CartridgeSlot.new()
	var staged: Song = slot.staged(cartridge)
	slot.pour(cartridge)
	for track: int in Music.song.drum_tracks():
		eq(
			JSON.stringify(staged.tracks[track].notes.map(_fields)),
			JSON.stringify(Music.song.tracks[track].notes.map(_fields)),
			"track %d: the same notes" % track
		)
		eq(staged.tracks[track].length, Music.song.tracks[track].length, "and length")
		eq(staged.tracks[track].patch, Music.song.tracks[track].patch, "and sound")
	near(staged.tempo, Music.song.tempo, 0.001, "and tempo")
	eq(staged.kit, Music.song.kit, "and kit")
	Music.load_song(Song.new())
	var id: int = slot.pour_on_bar(cartridge)
	check(id >= 0, "handed over")
	await _wait(func() -> bool: return not Music.is_handing_over(Music.song.drum_tracks()[0]))
	for track: int in Music.song.drum_tracks():
		eq(
			JSON.stringify(staged.tracks[track].notes.map(_fields)),
			JSON.stringify(Music.song.tracks[track].notes.map(_fields)),
			"stopped, it goes in at once: track %d" % track
		)


# --- the game ---


func _start() -> void:
	_saved_dir = Cartridge.save_dir
	Cartridge.save_dir = SAVES
	_clear_saves()
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_player = _main.player
	_sandbox = _main.sandbox
	_carts = _main.cartridges
	_heard.clear()
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	if Music.handed_over.is_connected(_on_heard):
		Music.handed_over.disconnect(_on_heard)
	Cartridge.save_dir = _saved_dir
	_main.free()


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(SAVES):
		return
	for file: String in DirAccess.get_files_at(SAVES):
		DirAccess.remove_absolute(SAVES.path_join(file))


func _on_heard(_id: int, bar: int) -> void:
	_heard.append(bar)


## Stand the player somewhere, facing that way (0 faces the stand).
func _place(spot: Vector3, yaw: float) -> void:
	_player.stand(spot)
	_player.body.rotation.y = yaw
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Put a cartridge in front of the player, on the floor, to be grabbed.
func _hand(thing: CartridgeThing) -> void:
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 0.9
	at.y += -thing.kind.bounds.position.y + 0.01
	thing.put(Transform3D(facing, at))


## Grab a cartridge (put in front of the player first) and stand where an
## instrument is played from, facing it, holding it up.
## Four kicks in a bar, at 120.
func _beat() -> Song:
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	return song


func _carry_to(thing: CartridgeThing, instrument: Instrument) -> void:
	var stand: Vector3 = instrument.global_transform * instrument.stand_at
	var yaw: float = instrument.global_rotation.y
	_place(stand + instrument.global_transform.basis.z * 0.2, yaw)
	await _physics(5)
	_hand(thing)
	await _grab(thing)


func _grab(thing: Thing) -> void:
	await _physics(3)
	_press(Controls.GRAB)
	await _until(func() -> bool: return thing.held)
	_release(Controls.GRAB)
	check(thing.held, "the %s is grabbed" % thing.kind.title)
	await _physics(12)


func _fields(note: Note) -> Array[int]:
	return note.to_array()


func _type(text: String) -> void:
	for letter: String in text:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = (
			OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
		)
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0)
		event.pressed = true
		get_viewport().push_input(event, true)
		event = event.duplicate()
		event.pressed = false
		get_viewport().push_input(event, true)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)


func _click(instrument: Instrument, id: String) -> void:
	var at: Vector2 = instrument.point_of(id)
	check(at != Vector2.INF, "%s is on the instrument and in view" % id)
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for something, in physics frames. Returns how many went by.
func _until(condition: Callable) -> int:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return frames


func _wait(condition: Callable) -> void:
	var deadline: int = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline and not condition.call():
		await get_tree().process_frame


func _press(action: StringName) -> void:
	_send(action, true)


func _release(action: StringName) -> void:
	_send(action, false)


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		_send(action, pressed)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().physics_frame


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
