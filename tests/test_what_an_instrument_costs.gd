extends GearCase
## What an instrument costs (iteration 17, package F, `docs/specs/21-...`):
## its parts sleep while still and wake on every way they can change, its
## screen is drawn only when what it shows changes, and the three
## simplifications of the stage (`StageCost`, `StageRest.near_only`) are
## switched back by their god mode entries, the stage still answering the
## music with them on.

const KEYS: StringName = &"keys"
## The top of the middle ramp (the level's place `apron`), facing the stage.
const APRON: Vector3 = Vector3(0.0, Playground.STAND_HEIGHT, Playground.STAND_FRONT - 0.6)


func test_still_parts_sleep_and_wake_when_held_flashed_or_hovered() -> void:
	await _start(false)
	var keys: SynthKeyboard = _main.keyboard
	_gear = keys
	# In front of the stage, so that every instrument is awake (resting, an
	# instrument's parts do not run at all).
	_at_the_stage()
	await _frames(10)
	var key: GearKey = keys.part("key:12") as GearKey
	var button: GearButton = keys.part("octave:1") as GearButton
	var knob: GearKnob = keys.part("knob:0") as GearKnob
	check(not key.is_processing(), "a key that is still does nothing a frame")
	check(not button.is_processing(), "nor a button")
	check(not knob.is_processing(), "nor a knob")
	var drums: DrumMachine = _main.drums
	check(not drums.body.field.is_processing(), "nor the drum machine's grid of pads")

	# Held: the key wakes, goes down and sleeps down; let go, it comes back up.
	keys.hold(&"test", [key])
	check(key.is_processing(), "held, the key wakes")
	check(await _until(func() -> bool: return not key.is_processing()), "and sleeps again")
	near(key.rotation.x, GearKey.DIP, 0.0001, "down")
	keys.let_go(&"test")
	check(await _until(func() -> bool: return key.rotation.x == 0.0), "let go, it comes up")
	check(await _until(func() -> bool: return not key.is_processing()), "and sleeps")

	# A flash wakes a button, which sleeps once it has faded.
	button.flash()
	check(button.is_processing(), "a flash wakes a button")
	check(await _until(func() -> bool: return not button.is_processing()), "it sleeps, faded")

	# A pad of the grid held: the field wakes, draws it down and sleeps.
	var pad: GearCell = drums.part("step:0:3") as GearCell
	drums.hold(&"test", [pad])
	check(drums.body.field.is_processing(), "a pad held wakes the grid")
	check(
		await _until(func() -> bool: return not drums.body.field.is_processing()), "and it sleeps"
	)
	drums.let_go(&"test")

	# The pointer over a knob lightens it at once, sleeping or not.
	var body: StandardMaterial3D = knob.get("_body")
	var before: Color = body.albedo_color
	knob.hovered = true
	check(body.albedo_color != before, "hovered, the knob is lighter")
	knob.hovered = false
	eq(body.albedo_color, before, "and back")
	_main.queue_free()


func test_a_knob_follows_its_dial_set_by_the_song_and_moved_by_a_lane() -> void:
	await _start(false)
	var keys: SynthKeyboard = _main.keyboard
	_gear = keys
	await _frames(5)
	var knob: GearKnob = keys.part("knob:0") as GearKnob
	var dial: ParamDial = knob.dial as ParamDial
	check(dial != null, "the panel's first knob turns a knob of the song")
	if dial == null:
		_main.queue_free()
		return
	check(not knob.is_processing(), "asleep")
	# Set from anywhere (the song changed): it wakes and shows it.
	var track: int = keys.track
	var info: Dictionary = Music.param_info(dial.name, track)
	var to: float = Param.value(info, 0.2)
	Music.set_param(dial.name, to, track)
	check(
		await _until(func() -> bool: return is_equal_approx(_shown(knob), dial.position())),
		"set by the song, its ring shows it (%.2f)" % _shown(knob)
	)
	near(_shown(knob), 0.2, 0.01, "where it was set")
	check(await _until(func() -> bool: return not knob.is_processing()), "and it sleeps again")

	# A lane of the section playing moves it by itself: it wakes on the bar
	# line it starts on and follows it.
	var song: Song = _song(true)
	song.sections[0].changes = [
		Section.sweep(dial.name, to, Param.value(info, 0.9), 1.0, 2.0, track)
	]
	Music.load_song(song)
	Music.set_playing(true)
	var seen: PackedFloat32Array = PackedFloat32Array()
	var deadline: int = Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < deadline and seen.size() < 2:
		await get_tree().process_frame
		if dial.moving() == GearKnob.MOVED and (seen.is_empty() or _shown(knob) > seen[-1] + 0.05):
			seen.append(_shown(knob))
	check(seen.size() == 2, "moved by the lane, its ring goes with it: %s" % seen)
	check(knob.is_processing(), "it keeps looking while the lane moves it")
	Music.set_playing(false)
	_main.queue_free()


func test_a_knob_recorded_by_a_hand_wakes_and_goes_red() -> void:
	await _start(true)
	var keys: SynthKeyboard = _main.keyboard
	_gear = keys
	_at_the_stage()
	await _frames(10)
	var knob: GearKnob = keys.part("knob:0") as GearKnob
	var dial: ParamDial = knob.dial as ParamDial
	if dial == null:
		check(false, "the panel's first knob turns a knob of the song")
		_main.queue_free()
		return
	check(await _until(func() -> bool: return not knob.is_processing()), "asleep")
	# A hand that records takes the knob without the song changing (iteration
	# 16, package E): the knob wakes on the next step and shows the hand's.
	var track: int = keys.track
	var armed: Array[int] = [track]
	Music.arm(armed, true)
	var info: Dictionary = Music.param_info(dial.name, track)
	Music.turn_knob(dial.name, Param.value(info, 0.85), track)
	check(
		await _until(func() -> bool: return knob.get("_shown_tint") == Gear.RECORD),
		"recorded by a hand, its ring goes red"
	)
	near(_shown(knob), 0.85, 0.01, "where the hand has it")
	Music.arm(armed, false)
	Music.set_playing(false)
	_main.queue_free()


func test_a_screen_is_drawn_only_when_what_it_shows_changes() -> void:
	await _start(false)
	var keys: SynthKeyboard = _main.keyboard
	_main.focus(keys)
	# The camera there first (coming near, a screen is drawn once).
	_main.rig.snap()
	await _frames(20)
	var screen: GearScreen = _screen_of(keys)
	check(screen.on_demand, "the synthesizer's screen is drawn on demand")
	var drawn: int = screen.drawn
	await _frames(20)
	eq(screen.drawn, drawn, "stopped and nothing changing, it is not drawn again")
	Music.put_note(keys.track, 4, 62, 100, 2)
	check(await _until(func() -> bool: return screen.drawn > drawn), "a note put: drawn again")
	drawn = screen.drawn
	Music.set_playing(true)
	check(await _until(func() -> bool: return screen.drawn > drawn + 2), "playing, it follows")
	Music.set_playing(false)
	var drums: DrumMachine = _main.drums
	check(_screen_of(drums).on_demand, "and the drum machine's")
	_main.queue_free()


func test_far_instruments_go_with_the_music_cheaply_and_the_switch_takes_it_back() -> void:
	await _start(true)
	var rest: StageRest = _main.stage_rest
	var keys: SynthKeyboard = _main.keyboard
	var far: DrumMachine = _main.drums_2
	# At the top of the middle ramp, facing the stage: every instrument is
	# seen, and each is more than a few metres off.
	_at_the_stage()
	check(await _until(func() -> bool: return far.calm), "a far instrument is calm")
	check(rest.calm >= 12, "all twelve (%d with the laptop)" % rest.calm)
	_main.focus(keys)
	check(await _until(func() -> bool: return not keys.calm), "the one played is not")
	_main.leave()
	_at_the_stage()
	# Calm, it still answers the music: its voices' meters and the light under
	# it follow the drums heard.
	Music.switch_side(true)
	await _until(func() -> bool: return Music.side_heard() == PartyRoom.LEFT_SIDE)
	var meter: StandardMaterial3D = far.body.meter_paint[0]
	var lit: PackedFloat32Array = PackedFloat32Array()
	for frame: int in 60:
		await get_tree().process_frame
		lit.append(meter.emission_energy_multiplier)
	check(
		lit[lit.size() - 1] != lit[0] or _spread(lit) > 0.1,
		"its kick's light moves: %s" % _spread(lit)
	)
	# The god mode switch: every one mirrors every note again, and back.
	_main.god.set_value(&"cost.stage.near", 0.0)
	check(await _until(func() -> bool: return not far.calm), "switched off, none is calm")
	eq(rest.calm, 0, "not one")
	_main.god.set_value(&"cost.stage.near", 1.0)
	check(await _until(func() -> bool: return far.calm), "switched on again, it is calm")
	_main.queue_free()


func test_the_instruments_own_lights_and_far_detail_switch_back() -> void:
	await _start(true)
	var cost: StageCost = _main.stage_rest.cost
	var keys: SynthKeyboard = _main.keyboard
	var lamp: SpotLight3D = keys.find_children("*", "SpotLight3D", true, false)[0]
	var label: Label3D = keys.find_children("*", "Label3D", true, false)[0]
	eq(cost.lights_out, StageCost.LIGHTS_OUT, "the instruments' own lights as the default says")
	_main.god.set_value(&"cost.stage.lights", 1.0)
	check(not lamp.visible, "out: the keyboard's lamp is out")
	check(_pools_shown(cost), "and the pools glow in its place")
	_main.god.set_value(&"cost.stage.lights", 0.0)
	check(lamp.visible, "back: its lamp is lit")
	check(not _pools_shown(cost), "and the pools are gone")
	_main.god.set_value(&"cost.stage.far", 1.0)
	check(label.visibility_range_end > 0.0, "far detail simpler: its lettering has a range")
	_main.god.set_value(&"cost.stage.far", 0.0)
	eq(label.visibility_range_end, 0.0, "and none when switched off")
	_main.god.press(GodMode.ALL_BACK)
	eq(cost.lights_out, StageCost.LIGHTS_OUT, "all as it was: the default")
	eq(cost.far_simple, StageCost.FAR_SIMPLE, "both")
	_main.queue_free()


## The game, a dozen guests, and a song of the keys and the drums (playing,
## if `playing`).
func _start(playing: bool) -> void:
	PostFx.steady = 0.0
	Music.load_song(_song(false))
	Music.set_playing(playing)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	_main.room.crowd.populate(12, 3)
	await _frames(3)


## A bar of four-to-the-floor on both sides' drums and a chord on the keys;
## a section of four bars (`sections`) or a loop.
func _song(sections: bool) -> Song:
	var song: Song = Song.new()
	song.tempo = 140.0
	song.length = Song.STEPS_PER_BAR * (4 if sections else 1)
	if sections:
		song.sections[0].name = "BUILD"
		song.sections[0].bars = 4
	for kick: StringName in [&"kick", &"kick_2"]:
		var track: Track = song.tracks[song.track_index(kick)]
		for beat: int in 4:
			track.put(Note.new(beat * Song.STEPS_PER_BEAT, Note.DRUM_PITCH, 110, 1))
	var keys: Track = song.tracks[song.track_index(KEYS)]
	for pitch: int in [60, 64, 67]:
		keys.put(Note.new(0, pitch, 90, 8))
	return song


## The player at the top of the middle ramp, the camera behind them facing
## the stage.
func _at_the_stage() -> void:
	_main.player.stand(APRON)
	_main.rig.yaw = 0.0
	_main.player.view_yaw = 0.0
	_main.rig.snap()


static func _shown(knob: GearKnob) -> float:
	return knob.get("_shown")


static func _spread(values: PackedFloat32Array) -> float:
	var low: float = INF
	var high: float = -INF
	for value: float in values:
		low = minf(low, value)
		high = maxf(high, value)
	return high - low


static func _screen_of(instrument: Node) -> GearScreen:
	for node: Node in instrument.find_children("*", "GearScreen", true, false):
		return node as GearScreen
	return null


static func _pools_shown(cost: StageCost) -> bool:
	for child: Node in cost.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).visible:
			return true
	return false
