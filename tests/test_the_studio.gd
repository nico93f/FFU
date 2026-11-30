extends GearCase
## The studio behind the party's back wall: walking in and out through its
## door, what is heard on either side of it, its instruments playing its own
## song and not the party's, the camera in a small room, a thing carried
## through the door, guests staying out, the low-gravity moment staying out,
## and the picture in there. In the game itself, with a fixed crowd, steered
## the way a person steers: the camera turned, forward held.

const CROWD_SEED: int = 3
const WALK_FRAMES: int = 900
## Inside, a few steps past the door; and outside, a few steps from it.
const IN: Vector3 = Vector3(0.0, 0.0, 16.6)
const OUT: Vector3 = Vector3(0.0, 0.0, 10.4)

var _player: Player
var _studio: Studio
var _sandbox: Sandbox
## What happened on the last walk: the furthest the door swung either way,
## whether both songs were heard at once on the way, whether the other room
## was heard muffled through the open door from inside, frames in which the
## camera was somewhere it may not be, and the slowest pace once going.
var _swung: Vector2 = Vector2.ZERO
var _both_heard: bool = false
var _muffled: bool = false
var _camera_astray: Array[String] = []
var _slowest: float = INF


func test_walking_in_and_out_one_song_gives_way_to_the_other() -> void:
	await _start()
	await _physics(10)
	check(not _studio.contains(_player.global_position), "the player starts in the party")
	eq(Music.bus, StudioSound.PARTY_BUS, "the party plays on a bus of its own")
	eq(_studio.music.bus, StudioSound.STUDIO_BUS, "and the studio on another")
	near(_studio.sound.party_share, 1.0, 0.001, "out here the party is heard, all of it")
	check(not AudioServer.is_bus_effect_enabled(_bus(StudioSound.PARTY_BUS), 0), "not muffled")
	check(AudioServer.is_bus_mute(_bus(StudioSound.STUDIO_BUS)), "and the studio not at all")

	check(await _walk_to(IN), "walking straight on from the door the player gets in")
	check(_studio.contains(_player.global_position), "they are in the studio")
	check(_swung.y > 0.9, "the door swung open in front of them (%.2f)" % _swung.y)
	check(_slowest > Player.WALK_SPEED * 0.8, "it did not hold them up (%.2f m/s)" % _slowest)
	check(_both_heard, "in the doorway both songs were heard, each in part")
	eq(_camera_astray, [] as Array[String], "the camera was never in a wall or past the glass")
	check(await _until_frames(_shut, 360), "behind them the door swings shut by itself")
	# (Iteration 15, package S: the fader by the door is shut as the game
	# starts, and with the door shut the party is not heard in here at all.)
	var quiet: Callable = func() -> bool:
		return AudioServer.is_bus_mute(_bus(StudioSound.PARTY_BUS))
	check(await _until_frames(quiet, 60), "with it shut, and the fader, the party is not heard")
	near(_studio.sound.party_share, 0.0, 0.001, "none of it")
	near(_studio.sound.studio_share, 1.0, 0.01, "and the studio is, all of it")
	var kick: Callable = func() -> bool: return Music.level(&"kick") > 0.5
	check(await _until(kick), "the party goes on meanwhile: the crowd still has its kick")

	# The door opened from in here: the party comes in, muffled, and goes
	# again as the door swings shut.
	_player.global_position = Vector3(0.0, 0.0, 15.2)
	await _physics(10)
	_studio.door.angle = -1.2
	_studio.door.swing = 0.0
	await _physics(3)
	var sound: StudioSound = _studio.sound
	check(sound.party_share > 0.03 and sound.party_share < 0.6, "the party comes in through it")
	check(sound.party_cutoff < StudioSound.CLEAR * 0.5, "muffled (%d Hz)" % sound.party_cutoff)
	check(AudioServer.is_bus_effect_enabled(_bus(StudioSound.PARTY_BUS), 0), "by a low-pass")
	check(await _until_frames(_shut, 360), "the door swings shut")
	check(await _until_frames(quiet, 60), "and the party is gone again")

	check(await _walk_to(OUT), "and back out the way they came")
	check(_swung.x < -0.9, "the door swung the other way, out (%.2f)" % _swung.x)
	check(_muffled, "on the way, the party came in muffled as the door opened")
	check(_both_heard, "and in the doorway both were heard")
	eq(_camera_astray, [] as Array[String], "the camera never strayed on the way out")
	check(not _studio.contains(_player.global_position), "they are back in the party")
	check(await _until_frames(_shut, 360), "the door swings shut again")
	var gone: Callable = func() -> bool:
		return AudioServer.is_bus_mute(_bus(StudioSound.STUDIO_BUS))
	check(await _until_frames(gone, 60), "and the studio is not heard out here")
	near(_studio.sound.party_share, 1.0, 0.001, "the party is, all of it")
	check(
		not AudioServer.is_bus_effect_enabled(_bus(StudioSound.PARTY_BUS), 0),
		"and not muffled any more"
	)


func test_the_studio_song_starts_empty_stopped_and_goes_on_when_you_leave() -> void:
	await _start()
	var song: Song = _studio.music.song
	check(not _studio.music.playing, "the studio's song is stopped to begin with")
	check(song.name != "Party", "not the party's song: %s" % song.name)
	check(song.tracks.all(func(t: Track) -> bool: return t.notes.is_empty()), "and empty")
	eq(_studio.music.shares, null, "the studio's own")
	check(Music.playing, "while the party's plays")
	_studio.music.set_playing(true)
	await _walk_to(OUT)
	check(_studio.music.playing, "out in the party the studio's song is still playing")
	_studio.music.set_playing(false)


func test_the_studio_instruments_play_the_studio_song_and_not_the_party() -> void:
	await _start(false)
	var party: String = Music.song.to_json()
	var studio: SongPlayer = _studio.music
	var drums: DrumMachine = _studio.drums
	check(drums.music == studio and _studio.synth_2.music == studio, "both play the studio's")
	check(_main.drums.music == Music and _main.keyboard.music == Music, "the party's, the party's")
	eq(drums.gear_name, "studio_drums", "the tools call the drum machine studio_drums")
	eq(_studio.synth_2.gear_name, "studio_synth_2", "and SYNTH 2 studio_synth_2")

	_gear = drums
	_main.focus(drums)
	_main.rig.snap()
	await _frames(3)
	var snare: int = studio.song.track_index(&"snare")
	var pad: String = "step:%d:4" % drums.tracks().find(snare)
	_click(pad)
	check(studio.song.tracks[snare].has_note(4), "a pad puts a hit in the studio's song")
	check(not Music.song.tracks[snare].has_note(4), "and not in the party's")
	var heard: Callable = func() -> bool: return studio.level(&"snare") > 0.0
	check(await _until(heard), "it is heard on the studio's engine")
	await _frames(3)
	var lit: float = (drums.part(pad) as GearCell).glow()
	var dark: float = (_main.drums.part(pad) as GearCell).glow()
	check(lit > dark * 2.0, "its pad lights on the studio's machine, not the party's")
	var tempo: float = studio.song.tempo
	_turn("tempo", -60.0)
	check(studio.song.tempo > tempo, "the tempo knob turns the studio's tempo")
	near(Music.song.tempo, 120.0, 0.001, "the party's stays")
	_click("play")
	check(studio.playing and not Music.playing, "PLAY starts the studio's loop only")
	var moving: Callable = func() -> bool: return studio.step > 0
	check(await _until(moving), "its playhead moves")
	eq(drums.pager.music, studio, "and the pages follow it")
	_click("play")
	_key(KEY_0)
	_key(KEY_0)
	check(studio.song.tracks[snare].notes.is_empty(), "its red button empties the studio's drums")
	await _tap(Controls.INTERACT)

	var keyboard: SynthKeyboard = _studio.synth_2
	_gear = keyboard
	_main.focus(keyboard)
	_main.rig.snap()
	await _frames(3)
	var keys: int = keyboard.track
	_key(KEY_ENTER)
	_key(KEY_A)
	check(
		not studio.song.tracks[keys].notes.is_empty(), "writing by steps writes into the studio's"
	)
	_key(KEY_ENTER)
	var sound: Dictionary = studio.song.tracks[keys].params.duplicate()
	for knob: int in 3:
		_turn("knob:%d" % knob, -40.0)
	check(studio.song.tracks[keys].params != sound, "its knobs turn the studio's sound")
	_key(KEY_A, true)
	var playing: Callable = func() -> bool: return studio.voices(&"keys") > 0
	check(await _until(playing), "a key held sounds on the studio's engine")
	_key(KEY_A, false)
	_key(KEY_0)
	_key(KEY_0)
	check(studio.song.tracks[keys].notes.is_empty(), "its red button empties the studio's keys")
	_key(KEY_ESCAPE)
	await _frames(2)
	eq(Music.song.to_json(), party, "the party's song did not change at all")
	check(not Music.playing, "nor did its loop start")


func test_a_cartridge_poured_into_the_studio_leaves_the_party_alone() -> void:
	await _start(false)
	var party: String = Music.song.to_json()
	var studio: SongPlayer = _studio.music
	var slot: CartridgeSlot = CartridgeSlot.new(studio)
	var drums: Cartridge = null
	var bass: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.is_drums() and drums == null:
			drums = found
		elif found.kind == Cartridge.BASS and bass == null:
			bass = found
	check(drums != null and bass != null, "there are found drum loops and bass lines")
	if drums == null or bass == null:
		return
	check(slot.pour(drums), "a found drum loop pours into the studio's song")
	check(slot.pour(bass), "and a bass line")
	var hits: int = 0
	for track: int in studio.song.drum_tracks():
		hits += studio.song.tracks[track].notes.size()
	check(hits > 0, "the studio's drum machine has its hits")
	var line: Track = studio.song.track(&"bass")
	check(not line.notes.is_empty(), "and its bass the line")
	near(studio.song.tempo, drums.song_params.get("tempo", studio.song.tempo), 0.01, "its tempo")
	eq(Music.song.to_json(), party, "the party's song did not change at all")
	# What the studio's machine shows is what was poured.
	var shown: Array[int] = _studio.drums.tracks()
	eq(shown, studio.song.drum_tracks(), "its drum machine reads the studio's song")


func test_the_camera_stays_in_the_room() -> void:
	await _start()
	var spots: Array[Vector3] = [
		Vector3(0.0, 0.0, 14.0),
		Vector3(-4.8, 0.0, 14.0),
		Vector3(4.6, 0.0, 16.6),
		Vector3(-4.6, 0.0, 19.6),
		Vector3(0.0, 0.0, 17.6),
		Vector3(4.0, 0.0, 19.8),
	]
	var astray: Array[String] = []
	for spot: Vector3 in spots:
		for turn: int in 4:
			# Looking along, and looking steeply down from near the ceiling.
			var pitch: float = (
				CameraRig.FOLLOW_PITCH if turn % 2 == 0 else CameraRig.FOLLOW_PITCH_MIN
			)
			_player.global_position = spot
			_main.rig.yaw = turn * PI / 2.0
			_main.rig.pitch = pitch
			await _physics(4)
			await _frames(40)
			var eye: Vector3 = _main.rig.camera.global_position
			if not _studio.contains(eye) or eye.z < Playground.STUDIO_INSIDE + 0.05:
				astray.append("at %s turned %d: %s" % [spot, turn, eye])
	eq(astray, [] as Array[String], "wherever they stand, the camera is in the studio with them")
	# With their back to the glass, looking into the room, it is in front of
	# the glass, not out in the party looking at nothing.
	_player.global_position = Vector3(3.2, 0.0, 13.9)
	_main.rig.yaw = PI
	_main.rig.pitch = CameraRig.FOLLOW_PITCH
	await _physics(4)
	await _frames(40)
	var eye: Vector3 = _main.rig.camera.global_position
	check(
		eye.z > Playground.STUDIO_INSIDE,
		"backed up to the glass, the camera stays this side of it: %s" % eye
	)
	check(_studio.contains(eye), "inside the studio")
	near(PostFx.away, 1.0, 0.01, "and the picture there is the studio's")


func test_a_thing_is_carried_in_through_the_door_and_out_again() -> void:
	await _start()
	_player.global_position = OUT + Vector3(0.0, 0.0, 0.4)
	await _physics(10)
	var kind: ThingKind = ThingKinds.named(&"chair")
	# In front of where the player faces.
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 1.1
	at.y = -kind.bounds.position.y + 0.01
	var chair: Thing = _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))
	await _physics(3)
	check(await _grab(chair), "a chair is grabbed in the party, in front of the door")
	check(await _walk_to(IN), "and carried in over the head")
	check(chair.held and _studio.contains(chair.center()), "it is in the studio, still held")
	_send(Controls.LET_GO, true)
	await _physics(2)
	_send(Controls.LET_GO, false)
	var resting: Callable = func() -> bool:
		return (
			not chair.held
			and chair.linear_velocity.length() < 0.05
			and chair.global_position.y < -kind.bounds.position.y + 0.15
		)
	check(await _until_frames(resting, 400), "dropped, it comes to rest")
	check(_studio.contains(chair.center()), "on the studio's floor")
	check(await _grab(chair), "picked up again")
	check(await _walk_to(OUT), "and carried out")
	check(chair.held and not _studio.contains(chair.center()), "it is back in the party")


func test_guests_stay_out() -> void:
	await _start()
	var crowd: Crowd = _main.room.crowd
	var inside: Array[String] = []
	for crowd_seed: int in [3, 11, 27]:
		for count: int in [120]:
			crowd.populate(count, crowd_seed)
			for alien: Alien in crowd.aliens:
				var home: Vector3 = alien.home
				if _studio.contains(home) or _door_touches(home, alien.radius):
					inside.append("seed %d of %d: %s" % [crowd_seed, count, home])
	eq(inside, [] as Array[String], "nobody's spot is in the studio, or where its door swings")
	crowd.populate(Crowd.COUNT, CROWD_SEED)
	_player.global_position = IN
	await _physics(4)
	await _frames(3)
	check(_sandbox.new_alien() == null, "in the studio no alien is dropped in")
	eq(crowd.invited(), 0, "nobody came")
	# (In the god mode panel since iteration 12, beside the key.)
	eq(
		_main.god.says(&"guests.drop"),
		"Drop a guest in: 0 of 40  [Y]  (no aliens in here)",
		"and the panel says so"
	)


func test_lift_off_is_the_party_s_the_studio_keeps_its_weight() -> void:
	await _start()
	Music.set_playing(false)
	var kind: ThingKind = ThingKinds.named(&"chair")
	var lift: float = -kind.bounds.position.y + 0.01
	var mine: Thing = _sandbox.pool.take(
		kind, Transform3D(Basis.IDENTITY, Vector3(-3.6, lift, 18.0))
	)
	var lobby: Thing = _sandbox.pool.take(
		kind, Transform3D(Basis.IDENTITY, Vector3(Playground.LOBBY.get_center().x, lift, -16.0))
	)
	var theirs: Thing = _sandbox.pool.take(
		kind, Transform3D(Basis.IDENTITY, Vector3(0.5, lift, 7.2))
	)
	_player.global_position = IN
	await _physics(60)
	Liftoff.start(4.0)
	check(Liftoff.up, "with the music stopped the moment begins at once")
	await _physics(90)
	check(theirs.global_position.y > lift + 0.5, "out in the party a chair floats up")
	near(mine.global_position.y, lift, 0.1, "in the studio a chair stays on the floor")
	near(lobby.global_position.y, lift, 0.1, "and in the lobby")
	check(not _player.afloat and _player.is_on_floor(), "and so does the player")
	await _walk_to(OUT)
	check(not _studio.contains(_player.global_position), "walking out through the door meanwhile")
	var up: Callable = func() -> bool: return _player.afloat
	check(await _until_frames(up, 60), "they float off once they are out in the party")
	Liftoff.stop()
	var down: Callable = func() -> bool: return not _player.afloat and _player.is_on_floor()
	check(await _until_frames(down, 400), "and come down when it is over")
	near(mine.global_position.y, lift, 0.1, "the studio's chair never moved")


func test_in_the_studio_the_picture_and_the_keys_are_the_studio_s() -> void:
	await _start()
	var air: Environment = _atmosphere().environment
	Music.set_param("cutoff", 150.0)
	Music.set_param("fx", 1.0)
	var shut: Callable = func() -> bool: return Music.filter_open < 0.3 and Music.fx > 0.9
	check(await _until(shut), "the party's filter is shut and its effect held")
	await _frames(5)
	near(PostFx.away, 0.0, 0.001, "in the party the picture is the party's")
	check(air.adjustment_brightness < 0.9, "and goes dark with the party's filter")
	check(_main.rig.camera.fov > CameraRig.BASE_FOV + 4.0, "the effect pulls the lens wide")
	check(await _walk_to(IN), "into the studio")
	var away: Callable = func() -> bool: return PostFx.away > 0.99
	check(await _until(away), "once the camera is in, the picture is the studio's")
	await _frames(30)
	near(air.adjustment_brightness, 1.0, 0.01, "the party's filter does not darken it")
	near(air.adjustment_saturation, 1.1, 0.01, "nor its effect wash it out")
	near(_main.rig.camera.fov, CameraRig.BASE_FOV, 1.6, "nor pull the lens")
	Music.set_param("cutoff", 20000.0)
	Music.set_param("fx", 0.0)

	# The laptop's effects are the party's: their pictures stay out, and the
	# keys on foot do not reach them from in here.
	var deck_fx: DeckFx = null
	for child: Node in _main.room.get_children():
		if child is DeckFx:
			deck_fx = child
	_main.deck.hold(&"crush", self)
	# (Out there, behind the glass from here: held all the same.)
	var crush: String = Deck.PARAMS[Deck.IDS.find(&"crush")]
	var crushed: Callable = func() -> bool: return Music.get_param(crush) > 0.5
	check(await _until(crushed), "the party's crusher is held from the laptop out there")
	await _frames(3)
	check(deck_fx != null and not deck_fx.visible, "its picture does not show in here")
	near(deck_fx.shown(&"crush") if deck_fx != null else 1.0, 0.0, 0.001, "not at all")
	_main.deck.let_go(&"crush", self)
	Input.action_press(Controls.FX_ON_FOOT)
	Input.action_press(Controls.DECK[0])
	await _frames(3)
	check(_main.deck.held().is_empty(), "Q and the number keys hold nothing in here")
	near(Music.get_param("fx"), 0.0, 0.001, "the party's glitch stays off")
	near(_studio.music.get_param("fx"), 0.0, 0.001, "and so does the studio's")
	check(_main.god.says(&"fx.glitch").contains("not in here"), "and the panel says so")
	check(not _main.god.press(&"fx.glitch"), "nor does the panel latch one in here")
	check(_main.deck.held().is_empty(), "nothing is held")
	Input.action_release(Controls.FX_ON_FOOT)
	Input.action_release(Controls.DECK[0])
	var party: String = Music.song.name
	var studio_song: String = _studio.music.song.to_json()
	var loaded: String = _sandbox.next_song()
	check(not loaded.is_empty(), "N loads the next song")
	check(Music.song.name != party, "into the party, from in here too")
	eq(_studio.music.song.to_json(), studio_song, "and not into the studio")
	eq(_studio.music.shares, null, "which keeps its own")


func test_from_the_door_to_the_studio_gear_and_the_master() -> void:
	await _start()
	var gear: Array[Focusable] = []
	gear.append_array(_studio.synths)
	gear.append_array([_studio.drums, _studio.master])
	for thing: Focusable in gear:
		var name: String = thing.prompt().trim_prefix("E  ")
		_player.global_position = Playground.SPAWN_POSITION
		_aim(0.0)
		await _physics(5)
		var arrived: bool = await _walk_to(IN)
		var behind: Vector3 = thing.global_position + Vector3(0.0, 0.0, 1.4)
		if thing is SynthKeyboard:
			# Up to its keys, from the way along behind the row: SYNTH 4
			# (iteration 15, package D2) has the drum machine behind it, nearer
			# than it from the way itself.
			behind = thing.global_position + Vector3(0.0, 0.0, 1.0)
		if thing == _studio.master:
			# The master's table stands in front of the sofa: walked up to from
			# the glass's side, and worked sitting on the sofa.
			behind = thing.global_position + Vector3(0.0, 0.0, -1.1)
		if thing == _studio.drums:
			# The drum machine stands beside the sofa (iteration 15, package
			# A): round its table on the sofa's side, then behind it.
			var side: float = thing.global_position.x - DrumBody.TABLE.x / 2.0 - 0.45
			arrived = arrived and await _walk_to(Vector3(side, 0.0, IN.z))
			arrived = arrived and await _walk_to(Vector3(side, 0.0, behind.z))
		else:
			arrived = arrived and await _walk_to(Vector3(behind.x, 0.0, IN.z))
		arrived = arrived and await _walk_to(behind)
		check(arrived, "%s: the way from the door is open" % name)
		check(_main.nearest_in_reach() == thing, "%s: is in reach at the end of it" % name)
		await _tap(Controls.INTERACT)
		check(_main.focused == thing, "%s: the interact key focuses on it" % name)
		_key(KEY_TAB)
		var ahead: Vector3 = -_main.rig.camera.global_transform.basis.z
		var looking: Callable = func() -> bool:
			return (-_main.rig.camera.global_transform.basis.z).z < -0.7
		check(await _until(looking), "%s: Tab looks up and out at the party" % name)
		check(ahead != Vector3.ZERO, "%s: (there is a camera)" % name)
		if thing == _studio.master:
			var out: Callable = func() -> bool:
				return _in_picture(Vector3(0.0, 1.6, Playground.HALL_END - 3.0))
			check(await _until(out), "%s: the party is in the picture" % name)
			var seat: Vector3 = _studio.sofa.global_transform * StudioSofa.SIT_AT
			check(_player.seated, "%s: the player sits" % name)
			var off: Vector3 = _player.global_position - seat
			near(Vector2(off.x, off.z).length(), 0.0, 0.05, "%s: on the sofa" % name)
		_key(KEY_ESCAPE)
		await _frames(3)
		check(_main.focused == null, "%s: and Esc leaves" % name)
		await _physics(10)
		check(_studio.contains(_player.global_position), "%s: still in the studio" % name)


# --- helpers ---


func _start(play: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Party"
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(play)
	Music.recording = false
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_studio = _main.studio
	_sandbox = _main.sandbox
	await get_tree().process_frame
	await get_tree().physics_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _until_frames(condition: Callable, most: int) -> bool:
	var frames: int = 0
	while frames < most and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return condition.call()


## Whether the door, swung out into the party as far as it goes or anywhere
## short of that, would touch something `radius` wide standing at `spot`.
func _door_touches(spot: Vector3, radius: float) -> bool:
	var hinge: Vector3 = _studio.door.global_position
	var steps: int = 24
	for step: int in steps + 1:
		var angle: float = -StudioDoor.OPEN_MOST * step / steps
		var edge: Vector3 = hinge + Vector3(cos(angle), 0.0, sin(angle)) * StudioDoor.WIDTH
		var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(
			Vector3(spot.x, 0.0, spot.z), hinge, edge
		)
		if nearest.distance_to(Vector3(spot.x, 0.0, spot.z)) < radius + 0.05:
			return true
	return false


func _shut() -> bool:
	return _studio.door.open() < 0.01 and absf(_studio.door.swing) < 0.05


func _bus(bus_name: StringName) -> int:
	return AudioServer.get_bus_index(bus_name)


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


func _atmosphere() -> WorldEnvironment:
	for child: Node in _main.room.get_children():
		if child is WorldEnvironment:
			return child
	return null


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _grab(thing: Thing) -> bool:
	_send(Controls.GRAB, true)
	var held: bool = await _until_frames(func() -> bool: return thing.held, 60)
	_send(Controls.GRAB, false)
	await _physics(12)
	return held


## Walk to a point the way a person does: turn the camera towards it and
## hold forward, until the feet are within a few centimetres of it. Notes
## how the door swung, what was heard on the way and where the camera went.
func _walk_to(point: Vector3) -> bool:
	_swung = Vector2.ZERO
	_both_heard = false
	_muffled = false
	_camera_astray.clear()
	_slowest = INF
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var start: float = flat.call()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
		_note_the_way(frames, flat.call(), start)
	Input.action_release(Controls.MOVE_FORWARD)
	if _slowest == INF:
		_slowest = Player.WALK_SPEED
	await _physics(20)
	return flat.call() < 0.5


func _note_the_way(frames: int, left: float, start: float) -> void:
	var door: StudioDoor = _studio.door
	_swung = Vector2(minf(_swung.x, door.angle), maxf(_swung.y, door.angle))
	var sound: StudioSound = _studio.sound
	if sound.party_share > 0.05 and sound.party_share < 0.95:
		if sound.studio_share > 0.05 and sound.studio_share < 0.95:
			_both_heard = true
	var inside: float = _studio.inside(_player.global_position)
	if inside > 0.6 and door.open() > 0.1 and sound.party_share > 0.01:
		if sound.party_share < 0.9 and sound.party_cutoff < StudioSound.CLEAR * 0.7:
			_muffled = true
	if frames > 20 and left > 0.8 and start - left > 1.0:
		var velocity: Vector3 = _player.velocity
		_slowest = minf(_slowest, Vector2(velocity.x, velocity.z).length())
	var eye: Vector3 = _main.rig.camera.global_position
	var in_party: bool = PartyRoom.indoors(eye) and eye.y > 0.0
	var in_doorway: bool = (
		absf(eye.x) < Studio.DOOR_HALF and eye.z >= Playground.HALL_END and eye.y < Studio.DOOR_TOP
	)
	var in_studio: bool = _studio.contains(eye) and eye.z > Playground.STUDIO_INSIDE and eye.y > 0.0
	if not (in_party or in_doorway or in_studio):
		_camera_astray.append("%s" % eye)
