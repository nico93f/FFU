extends TestCase
## The stage in two sides (iteration 7, package J), in the game itself: it
## starts silent; a cartridge slammed into an instrument of the right side
## plays from the next bar line on its track; the left side is built while
## the right plays, in time and unheard; X (on foot, until package K's DAW
## has it) switches the side heard on the next bar line, and the lights
## follow; a song from the list plays as a demo on the right; every track's
## strip is reachable through `Music`.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 900
const ALIEN_SEED: int = 31
const DRUMS: String = "Four to the floor"
const BASS: String = "Offbeat sub"
const KEYS: String = "Night drive Rhodes"
const LEAD: String = "Marimba steps"
const OTHER_BASS: String = "Organ donor"

var _main: Node3D
var _player: Player
var _carts: Cartridges


## Keep this the first test here: it looks at the party as the game starts.
func test_the_game_starts_silent() -> void:
	eq(Music.first_song, SongPlayer.SILENT_SONG, "the party's first song is the silent one")
	await _start(false)
	check(Music.playing, "the loop runs, waiting for the first cartridge")
	check(
		Music.song.tracks.all(func(track: Track) -> bool: return track.is_empty()), "nothing plays"
	)
	eq(Music.side_heard(), Track.RIGHT, "the right side is heard")
	var status: SongStatus = _main.hud.status
	check(
		await _until(func() -> bool: return Music.step > 0) < TIMEOUT_FRAMES, "the playhead moves"
	)
	check(
		status.says().contains("waits for the first cartridge"),
		"the box says so: %s" % status.says()
	)
	eq(Music.stage_tracks().size(), 12, "twelve instruments on the stage")
	_finish()


func test_a_cartridge_dropped_by_a_right_side_instrument_plays_from_the_next_bar() -> void:
	await _start()
	var keyboard: SynthKeyboard = _main.keyboard
	var keys: int = Music.song.track_index(&"keys")
	eq(keyboard.track, keys, "the right side's keys keyboard plays the keys")
	var rhodes: CartridgeThing = _carts.named(KEYS)[0]
	await _carry_to(rhodes, keyboard)
	check(rhodes.held, "the cartridge is in the hands")
	await _physics(4)
	check(keyboard.slot.beckoning, "the keyboard's slot beckons")
	var heard: Array[int] = []
	var on_heard: Callable = func(_id: int, bar: int) -> void: heard.append(bar)
	Music.handed_over.connect(on_heard)
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return rhodes.slot == keyboard.slot)
	eq(rhodes.slot, keyboard.slot, "dropped by its slot, it is slammed in")
	check(keyboard.slot.is_pouring(), "it waits for the bar line")
	check(Music.song.tracks[keys].is_empty(), "until then the keys are as they were")
	var asked_on: int = Music.bar_count
	await _until(func() -> bool: return not heard.is_empty())
	Music.handed_over.disconnect(on_heard)
	check(
		not heard.is_empty() and heard[0] > asked_on, "it lands on a bar line to come: %s" % [heard]
	)
	var part: Cartridge.Part = rhodes.cartridge.parts[&"keys"]
	eq(Music.song.tracks[keys].notes.size(), part.notes.size(), "the keys play its notes")
	eq(Music.song.tracks[keys].patch, part.patch, "with its sound")
	# The instrument shows it: its track is heard, and lights it.
	var lit: Callable = func() -> bool: return Music.track_level(keys) > 0.05
	check(await _until(lit) < TIMEOUT_FRAMES, "the keys are heard, and the keyboard lights up")
	var described: Dictionary = _described(&"keys1")
	check(described["has_cartridge"], "the stage says the keys hold a cartridge")
	eq(described["cartridge"], KEYS, "by its name")
	# Its line changed live on it: a note written on the keyboard is in the
	# keys track (not in the cartridge on the shelf).
	var before: int = Music.song.tracks[keys].notes.size()
	Music.put_note(keys, 1, 72, 100, 1)
	eq(Music.song.tracks[keys].notes.size(), before + 1, "a note added on the stage")
	eq(rhodes.cartridge.parts[&"keys"].notes.size(), part.notes.size(), "the cartridge as it was")
	# Taken out, its track goes quiet.
	keyboard.slot.let_out(rhodes)
	check(Music.song.tracks[keys].is_empty(), "taken out, the keys go quiet")
	_finish()


func test_four_instruments_filled_on_the_right_and_the_left_built_while_it_plays() -> void:
	await _start()
	var right: Dictionary[String, Instrument] = {
		DRUMS: _main.drums,
		BASS: _main.bass_keyboard,
		KEYS: _main.keyboard,
		LEAD: _main.lead_keyboard
	}
	for title: String in right:
		check(right[title].slot.insert(_carts.named(title)[0]), "%s into the right side" % title)
	var poured: Callable = func() -> bool:
		return right.values().all(func(gear: Instrument) -> bool: return not gear.slot.is_pouring())
	check(await _until(poured) < TIMEOUT_FRAMES, "all four land")
	for id: StringName in [&"kick", &"bass", &"keys", &"lead"]:
		var track: int = Music.song.track_index(id)
		check(not Music.song.tracks[track].is_empty(), "the right side's %s plays" % id)
	# The drums set the time: a drum cartridge into a stage where no drums
	# play brings its tempo.
	var drums: Cartridge = _carts.named(DRUMS)[0].cartridge
	near(
		Music.song.tempo, drums.song_params.get("tempo", Music.song.tempo), 0.01, "the drums' tempo"
	)
	var going: Callable = func() -> bool:
		return Music.level(&"kick") > 0.05 and Music.level(&"bass") > 0.05
	check(await _until(going) < TIMEOUT_FRAMES, "the room hears the right side")
	check(_main.hud.status.says().contains("right side: 4 instruments"), _main.hud.status.says())

	# The left side, built while the right plays: in time, and unheard.
	var bass_2: int = Music.song.track_index(&"bass_2")
	var left_bass: SynthKeyboard = _main.bass_keyboard_2
	eq(left_bass.track, bass_2, "the left side's bass keyboard plays the second bass")
	check(left_bass.slot.insert(_carts.named(OTHER_BASS)[0]), "a bass into the left side")
	await _until(func() -> bool: return not left_bass.slot.is_pouring())
	check(not Music.song.tracks[bass_2].is_empty(), "the left's bass has its notes")
	var plays: Callable = func() -> bool: return Music.track_loudness(bass_2) > 0.001
	check(await _until(plays) < TIMEOUT_FRAMES, "it plays along")
	eq(Music.track_level(bass_2), 0.0, "but it is not heard: its keyboard stays dark")
	eq(Music.side_heard(), Track.RIGHT, "the right side is still heard")
	_finish()


func test_switching_sides_lands_on_the_next_bar_and_the_lights_follow() -> void:
	await _start()
	check(_main.drums.slot.insert(_carts.named(DRUMS)[0]), "drums on the right")
	check(_main.bass_keyboard_2.slot.insert(_carts.named(OTHER_BASS)[0]), "a bass on the left")
	await _until(
		func() -> bool:
			return not _main.drums.slot.is_pouring() and not _main.bass_keyboard_2.slot.is_pouring()
	)
	var sides: StageSides = _main.room.sides
	var lit_right: Callable = func() -> bool: return sides.lit[Track.RIGHT] > 0.9
	check(await _until(lit_right) < TIMEOUT_FRAMES, "the right side is lit")
	check(sides.lit[Track.LEFT] < 0.1, "the left dimmed")
	var bass_2: int = Music.song.track_index(&"bass_2")
	var kick: int = Music.song.track_index(&"kick")

	# X on foot asks for the switch: on the next bar line.
	var landed: Array[int] = []
	var on_switch: Callable = func(side: int) -> void: landed.append(side)
	Music.side_switched.connect(on_switch)
	var asked_on: int = Music.bar_count
	await _tap(Controls.SWITCH_SIDES)
	check(Music.switch_waiting(), "a switch is on its way")
	check(
		_main.hud.status.says().contains("LEFT SIDE COMES IN ON THE NEXT BAR"),
		_main.hud.status.says()
	)
	await _until(func() -> bool: return not landed.is_empty())
	Music.side_switched.disconnect(on_switch)
	eq(landed, [Track.LEFT] as Array[int], "the left side comes in")
	var bar: int = Music.bar_count
	check(
		bar > asked_on and bar <= asked_on + 2,
		"on the next bar line (asked in %d, %d)" % [asked_on, bar]
	)
	near(Music.bar_phase, 0.0, 0.2, "at the top of a bar")
	var heard_left: Callable = func() -> bool: return Music.track_level(bass_2) > 0.05
	check(await _until(heard_left) < TIMEOUT_FRAMES, "the left's bass is heard")
	await _physics(10)
	eq(Music.track_level(kick), 0.0, "the right's drums are not")
	var lit_left: Callable = func() -> bool:
		return sides.lit[Track.LEFT] > 0.9 and sides.lit[Track.RIGHT] < 0.1
	check(await _until(lit_left) < TIMEOUT_FRAMES, "the left is lit up, the right dimmed")
	check(_main.hud.status.says().begins_with("LEFT SIDE PLAYING"), _main.hud.status.says())

	# Asked again and again before it lands: called off.
	Music.switch_side()
	check(Music.switch_waiting(), "asked")
	Music.switch_side()
	check(not Music.switch_waiting(), "and called off")
	# At once, back to the right.
	Music.switch_side(true)
	check(await _until(func() -> bool: return Music.side_heard() == Track.RIGHT) < 60, "at once")
	_finish()


func test_a_song_from_the_list_plays_as_a_demo_on_the_right() -> void:
	await _start()
	var bass_2: SynthKeyboard = _main.bass_keyboard_2
	var organ: CartridgeThing = _carts.named(OTHER_BASS)[0]
	check(bass_2.slot.insert(organ), "a bass on the left")
	Music.switch_side(true)
	await _until(func() -> bool: return Music.side_heard() == Track.LEFT)
	var house: SongList.Entry = null
	for entry: SongList.Entry in _main.songs.entries():
		if entry.title.begins_with("House"):
			house = entry
			break
	check(house != null, "a house song is in the list")
	if house == null:
		_finish()
		return
	check(_main.play_song(house), "loaded from the list")
	eq(bass_2.slot.docked, null, "the stage's cartridges fly out")
	eq(Music.song.name, SongList.song_of(house).name, "the party plays it")
	check(not Music.song.tracks[Music.song.track_index(&"kick")].is_empty(), "on the first set")
	check(Music.song.tracks[Music.song.track_index(&"bass_2")].is_empty(), "the left's are empty")
	check(
		await _until(func() -> bool: return Music.side_heard() == Track.RIGHT) < TIMEOUT_FRAMES,
		"the right side is heard"
	)
	_finish()


func test_every_stage_track_is_mixed_through_music() -> void:
	await _start()
	var tracks: Array[Dictionary] = Music.stage_tracks()
	eq(tracks.size(), 12, "twelve stage tracks")
	eq(tracks[0]["side"], Track.LEFT, "the left side first")
	eq(tracks[11]["side"], Track.RIGHT, "then the right")
	var names: Array[String] = []
	for track: Dictionary in tracks.slice(6):
		names.append(track["name"])
	names.sort()
	eq(names, ["BASS", "DRUMS", "DRUMS 2", "KEYS", "LEAD", "SYNTH"], "a side's six")
	eq(_described(&"keys3")["kind"], &"synth", "the second keyboard takes any synth part")
	eq(_described(&"keys3")["gear"], "synth", "and is the right side's `synth`")
	check(_main.synth.slot.accepts(_carts.named(LEAD)[0]), "a lead goes into it")
	# Since iteration 15's package A any synth cartridge goes into any
	# keyboard, the keys keyboard too, and plays on its track.
	check(_main.keyboard.slot.accepts(_carts.named(LEAD)[0]), "and into the keys keyboard")
	check(not _main.keyboard.slot.accepts(_carts.named(DRUMS)[0]), "but not a drum cartridge")

	Music.set_stage_level(&"bass1", 0.5)
	near(Music.stage_level(&"bass1"), 0.5, 0.001, "a fader")
	near(Music.get_param("bass1_fader"), 0.5, 0.001, "is the strip's")
	Music.set_stage_mute(&"keys1", true)
	check(Music.stage_muted(&"keys1") and Music.get_param("keys1_mute") > 0.5, "a mute")
	Music.set_stage_mute(&"keys1", false)
	Music.set_stage_solo(&"drums1", true)
	check(Music.stage_soloed(&"drums1"), "a solo")
	check(Music.get_param("bass1_mute") > 0.5, "silences the rest of its side")
	check(Music.get_param("drums1_mute") < 0.5, "but itself")
	check(Music.get_param("bass2_mute") < 0.5, "and not the other side")
	Music.set_stage_solo(&"drums1", false)
	check(Music.get_param("bass1_mute") < 0.5, "let go, they come back")
	Music.set_stage_filter(&"lead1", -0.6)
	near(Music.get_param("lead1_filter"), -0.6, 0.001, "a filter")
	Music.set_stage_send(&"lead1", &"echo", 0.4)
	Music.set_stage_send(&"lead1", &"space", 0.3)
	near(Music.get_param("lead1_echo"), 0.4, 0.001, "an echo send")
	near(Music.get_param("lead1_space"), 0.3, 0.001, "a reverb send")
	check(_main.drums.slot.insert(_carts.named(DRUMS)[0]), "drums in")
	var metering: Callable = func() -> bool: return Music.stage_meter(&"drums1") > 0.1
	check(await _until(metering) < TIMEOUT_FRAMES, "its meter moves")
	_finish()
	# Taken down with the game: every strip back to rest.
	near(Music.get_param("lead1_filter"), 0.0, 0.001, "the filter back to rest")
	near(Music.get_param("bass1_fader"), 1.0, 0.001, "and the fader")


# --- helpers ---


func _start(silent: bool = true) -> void:
	if silent:
		Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
		Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_player = _main.player
	_carts = _main.cartridges
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	_main.free()


func _described(id: StringName) -> Dictionary:
	for track: Dictionary in Music.stage_tracks():
		if track["id"] == id:
			return track
	return {}


## Stand where an instrument is played from, facing it, holding a cartridge
## up.
func _carry_to(thing: CartridgeThing, instrument: Instrument) -> void:
	var stand: Vector3 = instrument.global_transform * instrument.stand_at
	var yaw: float = instrument.global_rotation.y
	_player.stand(stand + instrument.global_transform.basis.z * 0.2)
	_player.body.rotation.y = yaw
	_main.rig.yaw = yaw
	await _physics(5)
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 0.9
	at.y += -thing.kind.bounds.position.y + 0.01
	thing.put(Transform3D(facing, at))
	await _physics(3)
	_send(Controls.GRAB, true)
	await _until(func() -> bool: return thing.held)
	_send(Controls.GRAB, false)
	await _until(func() -> bool: return _player.grabber.stance == Grabber.Stance.OVERHEAD)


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
