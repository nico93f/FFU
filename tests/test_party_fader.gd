extends GearCase
## Iteration 15, package S: the fader by the studio's door, in place of the
## headphones. Through the game itself, with a fixed crowd and real mouse and
## key events: the fader is by the door and is walked up to and focused like
## gear; dragged, it sets how much of the party is heard in the studio,
## measured off the buses (none at the bottom, about -12 dB half way, the
## hall's at the top), the same at an instrument and away from one; the door
## still lets the party in on top of it; the party's engine rests while the
## fader and the door are shut and nothing leans on its clock, and wakes the
## moment the player is at gear, so the studio's song started there plays on
## the party's clock; and its entry in the god mode panel.

const CROWD_SEED: int = 5
## The party's tempo, and the studio's song's own (which is not heard: it
## plays on the party's clock).
const PARTY_TEMPO: float = 120.0
const STUDIO_TEMPO: float = 90.0
## Walking about in the studio, away from the door and the fader; and out in
## the hall, a few steps from the door.
const IN_HERE: Vector3 = Vector3(-1.5, 0.0, 17.6)
const OUT: Vector3 = Vector3(0.0, 0.0, 10.4)
const WALK_FRAMES: int = 900
## How long the bus's loudest is read for, in seconds: two kicks at least.
const LISTEN: float = 1.2

var _player: Player
var _studio: Studio
var _fader: PartyFader


func test_the_fader_is_by_the_door_and_walked_up_to_like_gear() -> void:
	await _start()
	check(_fader in _main.gear, "it is gear the player can focus on")
	check(_studio.instruments().has(_fader), "one of the studio's")
	var door: Vector3 = _studio.global_transform * Vector3(0.0, 0.0, Studio.WALL_MIDDLE)
	var apart: float = _fader.global_position.distance_to(door)
	check(apart < 1.3, "beside the door (%.2f m from the middle of the doorway)" % apart)
	check(_studio.contains(_fader.global_position + Vector3(0.0, 1.0, 0.1)), "on the studio's side")
	eq(_fader.level, PartyFader.FIRST, "it starts shut")
	eq(_fader.says(), "SHUT", "and says so")
	var hall_side: Vector3 = _fader.global_position + Vector3(0.0, 0.0, -0.7)
	check(not _fader.in_range(hall_side), "it cannot be reached through the wall from the hall")

	# In through the door, then a step to the side: it is in reach and taken.
	check(await _walk_to(Vector3(0.0, 0.0, 14.1)), "in through the door")
	var reach: Vector3 = _fader.global_transform * Vector3(0.0, 0.0, 0.6)
	check(await _walk_to(reach), "a step to the side, in front of it")
	check(_main.nearest_in_reach() == _fader, "the fader is what E would work")
	eq(_fader.prompt(), "E  the fader: let the party in", "and the prompt says so")
	await _tap(Controls.INTERACT)
	check(_main.focused == _fader, "E: at the fader")
	_gear = _fader
	_main.rig.snap()
	await _frames(3)
	check(_in_picture(_fader.cap.touch_point()), "its cap is in the picture")
	var point: Vector2 = _fader.point_of(PartyFader.CAP_ID)
	check(_fader.part_at(point) == _fader.cap, "and is what a click there hits")
	check(_fader.hint().begins_with("THE PARTY IN HERE: SHUT"), "the line over the game says it")
	_key(KEY_ESCAPE)
	await _frames(2)
	check(_main.focused == null, "Esc: back on foot")


func test_dragged_it_lets_the_party_in_none_some_or_the_hall_s() -> void:
	await _start()
	var bus: int = _bus(StudioSound.PARTY_BUS)
	# Out in the hall, the party as loud as it is.
	_player.stand(OUT)
	var whole: Callable = func() -> bool: return _studio.sound.party_share > 0.999
	check(await _until(whole), "out in the hall the party is heard whole")
	var hall: float = await _loudest(bus)
	check(hall > -40.0, "and it plays: its loudest on the bus %.1f dB" % hall)

	# In the studio, the fader shut: none of it.
	_player.stand(IN_HERE)
	var none: Callable = func() -> bool: return AudioServer.is_bus_mute(bus)
	check(await _until(none), "in the studio with the fader shut the party's bus is muted")
	near(_studio.sound.party_share, 0.0, 0.001, "none of the party")
	# (A muted bus sends nothing on, though its own meter reads it before the
	# mute. What reaches the ears is the master bus: the studio's song is
	# stopped, so nothing at all.)
	# (The meters read the last mix block, which headless is 93 ms long.)
	await wall_seconds(0.3)
	var silent: float = await _loudest(AudioServer.get_bus_index(&"Master"))
	check(silent < -100.0, "nothing reaches the ears (%.1f dB on the master bus)" % silent)
	check(AudioServer.is_bus_mute(bus), "the party's bus muted all along")

	# Half way up, dragged with the pointer.
	await _at_fader()
	_press(PartyFader.CAP_ID)
	check(_fader.cap.held, "the cap is taken")
	# No hand on it (iteration 17, package A): the pointer holds it, outlined.
	check(await _until(_outlined.bind(_fader.cap)), "the pointer's outline on the cap")
	check(_no_hands(_fader), "and no hand")
	_move("at:0.25")
	_move("at:0.5")
	near(_fader.level, 0.5, 0.01, "dragged half way up")
	var said: Callable = _pointed_says.bind("-12 dB")
	check(await _until(said), "the line under the hint says so: %s" % _pointed_line())
	_release("at:0.5")
	eq(_fader.says(), "-12 dB", "it says -12 dB")
	var some: Callable = func() -> bool: return absf(_studio.sound.party_share - 0.25) < 0.005
	check(await _until(some), "a quarter of the party comes in")
	near(AudioServer.get_bus_volume_db(bus), -12.0, 0.3, "the bus at -12 dB")
	check(not AudioServer.is_bus_mute(bus), "heard")
	check(not AudioServer.is_bus_effect_enabled(bus, 0), "and not muffled: only quieter")
	near(_studio.sound.party_cutoff, StudioSound.CLEAR, 1.0, "its low-pass open all along")
	var half: float = await _loudest(bus)
	near(half, hall - 12.0, 2.0, "off the bus: about 12 dB under the hall (%.1f)" % half)

	# The same away from it, and at an instrument: no headphones.
	_key(KEY_ESCAPE)
	await _frames(2)
	_player.stand(IN_HERE)
	await _physics(10)
	near(_studio.sound.party_share, 0.25, 0.005, "walking about in here, the same")
	_main.focus(_studio.synth_2)
	_main.rig.snap()
	await wall_seconds(0.3)
	near(_studio.sound.party_share, 0.25, 0.005, "at SYNTH 2, the same: nothing changes")
	near(await _loudest(bus), half, 2.0, "off the bus too")
	_key(KEY_ESCAPE)
	await _frames(2)

	# All the way up: the hall's.
	await _at_fader()
	_press(PartyFader.CAP_ID)
	_move("at:0.8")
	_move("at:1.0")
	_release("at:1.0")
	near(_fader.level, 1.0, 0.001, "dragged to the top")
	eq(_fader.says(), "OPEN", "OPEN")
	check(await _until(whole), "the whole party comes in")
	near(AudioServer.get_bus_volume_db(bus), 0.0, 0.01, "the bus at 0 dB")
	check(not AudioServer.is_bus_effect_enabled(bus, 0), "clear")
	var top: float = await _loudest(bus)
	near(top, hall, 1.5, "off the bus: as loud as in the hall (%.1f, %.1f)" % [top, hall])
	_key(KEY_ESCAPE)
	await _frames(2)
	_main.focus(_studio.synth_2)
	_main.rig.snap()
	await wall_seconds(0.3)
	near(_studio.sound.party_share, 1.0, 0.001, "at SYNTH 2 the same")
	near(await _loudest(bus), hall, 1.5, "off the bus too")
	_key(KEY_ESCAPE)
	await _frames(2)

	# And down again, dragged from where it is to the bottom.
	await _at_fader()
	_press(PartyFader.CAP_ID)
	_move("at:0.4")
	_move("at:-0.2")
	_release("at:-0.2")
	eq(_fader.level, 0.0, "dragged past the bottom: shut")
	check(await _until(none), "the party's bus is muted again")
	_key(KEY_ESCAPE)


func test_a_click_the_wheel_and_the_keys_move_it_too() -> void:
	await _start()
	await _at_fader()
	_click("at:0.7")
	near(_fader.level, 0.7, 0.01, "a click on the slot puts the cap there")
	check(not _fader.cap.held, "and lets go")
	_key(KEY_DOWN)
	near(_fader.level, 0.6, 0.011, "Down: a tenth down")
	_key(KEY_UP)
	_key(KEY_UP)
	near(_fader.level, 0.8, 0.011, "Up twice: two up")
	_wheel(PartyFader.CAP_ID, -2)
	near(_fader.level, 0.7, 0.011, "the wheel down two notches: a tenth")
	_wheel(PartyFader.CAP_ID, 1, true)
	near(_fader.level, 0.71, 0.011, "with Shift a hundredth")
	var heard: Callable = func() -> bool:
		return absf(_studio.sound.party_share - _fader.share()) < 0.005
	check(await _until(heard), "what is heard follows it")
	_key(KEY_ESCAPE)


func test_the_door_still_lets_the_party_in_on_top_of_it() -> void:
	await _start()
	var sound: StudioSound = _studio.sound
	_player.stand(Vector3(0.0, 0.0, 15.2))
	await _physics(10)
	var none: Callable = func() -> bool: return sound.party_share < 0.001
	check(await _until(none), "the fader and the door shut: none of the party")
	_studio.door.angle = -1.2
	_studio.door.swing = 0.0
	await _physics(3)
	check(sound.party_share > 0.03 and sound.party_share < 0.6, "the door open lets it in")
	check(sound.party_cutoff < StudioSound.CLEAR * 0.5, "muffled (%d Hz)" % sound.party_cutoff)
	check(AudioServer.is_bus_effect_enabled(_bus(StudioSound.PARTY_BUS), 0), "by a low-pass")
	var through_door: float = sound.party_share
	check(await _until_frames(_shut, 360), "the door swings shut")
	check(await _until(none), "and the party is gone again")

	_main.god.set_value(&"studio.party_in", 0.5)
	var some: Callable = func() -> bool: return absf(sound.party_share - 0.25) < 0.005
	check(await _until(some), "the fader half way: a quarter of the party")
	_studio.door.angle = -1.2
	_studio.door.swing = 0.0
	await _physics(3)
	check(sound.party_share > 0.26, "the door open lets more in on top (%.2f)" % sound.party_share)
	check(sound.party_share > through_door, "more than through the door alone")
	check(sound.party_cutoff > StudioSound.CLEAR * 0.9, "clear: the fader's share is the louder")
	check(await _until_frames(_shut, 360), "the door swings shut")
	check(await _until(some), "and it is the fader's quarter again")


func test_shut_and_unused_the_party_rests_and_wakes_for_its_clock() -> void:
	await _start()
	_player.stand(IN_HERE)
	var rests: Callable = func() -> bool: return Music.resting
	check(await _until(rests), "in the studio, the fader and door shut: the party's engine rests")
	check(_studio.music.resting, "and so does the studio's, stopped")
	var heard: int = Music.frames_heard
	var counted: int = _count(Music)
	await wall_seconds(0.8)
	eq(Music.frames_heard, heard, "the party's engine rendered nothing")
	check(_count(Music) > counted, "its song went on as data")
	var kick: Callable = func() -> bool: return Music.level(&"kick") > 0.5
	check(await _until(kick), "and the crowd behind the glass still has its kick")

	# At an instrument it wakes at once, before PLAY can be pressed there.
	_main.focus(_studio.synth_2)
	_gear = _studio.synth_2
	_main.rig.snap()
	await get_tree().process_frame
	check(not Music.resting, "at SYNTH 2 the party's engine runs: a frame later")
	# The studio's song on the party's bar, whatever its own tempo says.
	_studio.music.load_song(_kicks(STUDIO_TEMPO, 16))
	_key(KEY_SPACE)
	check(_studio.music.playing, "Space at SYNTH 2: the studio's song plays")
	var locked: Callable = func() -> bool:
		return _studio.music.is_following() and _studio.music.frames_heard > 0
	check(await _until(locked), "on the party's clock")
	await wall_seconds(0.5)
	var apart: Array[int] = []
	var started: int = _count(_studio.music)
	var party_started: int = _count(Music)
	var until: int = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var off: int = absi(_count(_studio.music) - _count(Music))
		if off > 2:
			apart.append(off)
	eq(apart, [] as Array[int], "step for step with the party, for two seconds")
	# At the party's tempo, not its own: as many steps as the party's in the
	# same while (at its own 90 against the party's 120, three for four).
	# (Not against the clock on the wall: a busy machine holds the engines
	# back, both alike.)
	var went: int = _count(_studio.music) - started
	var party_went: int = _count(Music) - party_started
	check(party_went > 8, "the party went on: %d steps" % party_went)
	check(
		absi(went - party_went) <= 1,
		"at the party's tempo, not its own: %d steps to its %d" % [went, party_went]
	)

	# Up from the instrument, the studio's song playing: the party plays on.
	_key(KEY_ESCAPE)
	await _frames(2)
	_player.stand(IN_HERE)
	await wall_seconds(0.8)
	check(not Music.resting, "away from gear, the studio's song on its clock: the party runs")
	check(_studio.music.is_following(), "and the studio's follows it")
	_studio.music.set_playing(false)
	check(await _until(rests), "the studio's song stopped: the party rests again")

	# The fader up: it wakes and is heard.
	var rested: int = Music.frames_heard
	_main.god.set_value(&"studio.party_in", 0.6)
	var awake: Callable = func() -> bool: return not Music.resting and Music.frames_heard > rested
	check(await _until(awake), "the fader up: the party's engine wakes")
	check(not AudioServer.is_bus_mute(_bus(StudioSound.PARTY_BUS)), "and is heard")


## N on foot in the studio loads the next song into the party while its
## engine rests: the fader opened, that song is what is heard, from its top.
func test_a_song_loaded_into_the_resting_party_is_heard_when_the_fader_opens() -> void:
	await _start()
	_player.stand(IN_HERE)
	var rests: Callable = func() -> bool: return Music.resting
	check(await _until(rests), "the party's engine rests")
	var before: String = Music.song.name
	await _tap(Controls.NEXT_SONG)
	check(Music.song.name != before, "N loads the next song into it: %s" % Music.song.name)
	check(Music.playing, "playing")
	await wall_seconds(0.5)
	check(Music.resting, "still resting, nobody hearing it")
	_main.god.set_value(&"studio.party_in", 1.0)
	var awake: Callable = func() -> bool: return not Music.resting and Music.frames_heard > 0
	check(await _until(awake), "the fader open: it wakes")
	var whole: Callable = func() -> bool: return _studio.sound.party_share > 0.999
	check(await _until(whole), "all of it let in")
	# (Whatever its first bars hold: clearly more than nothing, on the master.)
	var loudest: float = await _loudest(AudioServer.get_bus_index(&"Master"))
	check(loudest > -60.0, "and the new song is heard in here (%.1f dB)" % loudest)
	check(Music.song_place > 0 or Music.step > 0, "on its way through")


func test_its_entry_in_the_god_mode_panel() -> void:
	await _start()
	var god: GodMode = _main.god
	check(god.book.find(&"studio.party_in") != null, "the fader is in the panel")
	eq(god.says(&"studio.party_in"), "Let in: shut", "shut, as the game starts")
	god.set_value(&"studio.party_in", 0.7)
	near(_fader.level, 0.7, 0.001, "set there, the cap moves")
	eq(god.says(&"studio.party_in"), "Let in: -6 dB", "and it says -6 dB")
	var up_the_slot: float = PartyFader.TRAVEL_DROP + PartyFader.TRAVEL * (0.5 - 0.7)
	near(_fader.cap.position.z, up_the_slot, 0.001, "the cap seven tenths up the slot")
	god.set_value(&"studio.party_in", 1.0)
	eq(god.says(&"studio.party_in"), "Let in: open", "at the top, open")
	god.all_as_it_was()
	eq(_fader.level, 0.0, "all as it was: shut")


# --- helpers ---


func _start() -> void:
	Music.recording = false
	Music.load_song(_kicks(PARTY_TEMPO, 64))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_studio = _main.studio
	_fader = _studio.fader
	await get_tree().process_frame
	await get_tree().physics_frame


## At the fader, the camera settled.
func _at_fader() -> void:
	_main.focus(_fader)
	_gear = _fader
	_main.rig.snap()
	await _frames(3)


## A kick on every beat, `steps` long, at `tempo`.
func _kicks(tempo: float, steps: int) -> Song:
	var song: Song = Song.new()
	song.tempo = tempo
	song.length = steps
	for step: int in range(0, steps, 4):
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	return song


## The loudest that comes off a bus over `LISTEN` seconds, in dB (its left
## channel, after its volume and its low-pass).
func _loudest(bus: int) -> float:
	var loudest: float = -INF
	var until: int = Time.get_ticks_msec() + int(LISTEN * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		loudest = maxf(loudest, AudioServer.get_bus_peak_volume_left_db(bus, 0))
	return loudest


## The step a song player is heard on, counted from its loop's start.
func _count(music: SongPlayer) -> int:
	return music.bar_count * Song.STEPS_PER_BAR + music.step % Song.STEPS_PER_BAR


func _bus(bus_name: StringName) -> int:
	return AudioServer.get_bus_index(bus_name)


func _shut() -> bool:
	return _studio.door.open() < 0.01 and absf(_studio.door.swing) < 0.05


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _until_frames(condition: Callable, most: int) -> bool:
	var frames: int = 0
	while frames < most and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return condition.call()


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Walk to a point as a person does, the camera turned to it and forward
## held.
func _walk_to(point: Vector3) -> bool:
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
	Input.action_release(Controls.MOVE_FORWARD)
	await _physics(20)
	return flat.call() < 0.5
