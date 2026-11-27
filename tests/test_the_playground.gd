extends GearCase
## The playground's layout (iteration 8, package L1): three spaces on one
## line, the lobby where the player comes in, the hall with the dance floor
## and the stand, and the studio behind the lobby; what is heard in each;
## four hundred guests, dancing in the hall and standing about in groups in
## the lobby, each dressed by the odds of where they are; and the run the
## game is about, a cartridge carried overhead from the studio's shelf down
## the runway to the stand and plugged in. In the game itself, with a fixed
## crowd and the keys a person presses, steered by turning the camera and
## holding forward.

const CROWD_SEED: int = 3
const WALK_FRAMES: int = 1200
## Where the player's own cartridges are read from while these tests run.
const SAVES: String = "res://.shots/tests/playground_cartridges"
const RHODES: String = "Sunday morning Rhodes"
## Where the player stands to take a cartridge off the shelf, facing it.
const AT_THE_SHELF: Vector3 = Vector3(-4.6, 0.0, 17.7)

var _player: Player
var _crowd: Crowd
## Physics frames the last walk took, and those of them in which the hands
## held nothing, or held it anywhere but over the head.
var _walked: int = 0
var _dropped: int = 0
var _lowered: int = 0


func test_three_spaces_on_one_line() -> void:
	await _start()
	var studio: Studio = _main.studio
	check(PartyRoom.in_lobby(_player.global_position), "the player comes in in the lobby")
	check(not studio.contains(_player.global_position), "not in the studio")
	check(
		studio.contains(PartyRoom.SPAWN_POSITION + Vector3(0.0, 1.0, 5.0)),
		"which is behind them, through its door"
	)
	near(
		PartyRoom.MIXER_AT.x, PartyRoom.SPAWN_POSITION.x, 0.001, "the mixer's place straight ahead"
	)
	near(Studio.WALL_MIDDLE, PartyRoom.LOBBY_END + PartyRoom.WALL / 2.0, 0.001, "on one line")
	var way: PackedVector2Array = PartyRoom.aisles()[0]
	near(way[0].x, 0.0, 0.001, "the runway starts at the studio's door")
	near(way[0].y, PartyRoom.LOBBY_END, 0.001, "on the lobby's side of it")
	var foot: Vector3 = PartyRoom.ramp_end(0.0, false)
	check(
		way[1].is_equal_approx(Vector2(foot.x, foot.z)), "and runs to the foot of the middle ramp"
	)
	check(
		PartyRoom.ground(PartyRoom.MIXER_AT.x, PartyRoom.MIXER_AT.z) == PartyRoom.STAND_HEIGHT,
		"the mixer's place is up on the stand"
	)

	# Eight places round the mixer, each with room for its player and its
	# camera, the first of each kind holding today's instrument.
	var places: Array[Vector3] = []
	for kind: Array in [
		PartyRoom.KEYS_AT, PartyRoom.DRUMS_AT, PartyRoom.LEAD_AT, PartyRoom.BASS_AT
	]:
		places.append_array(kind)
	eq(places.size(), 8, "eight places for instruments")
	var mixer: Rect2 = Rect2(
		Vector2(PartyRoom.MIXER_AT.x, PartyRoom.MIXER_AT.z) - PartyRoom.MIXER_ROOM * 0.5,
		PartyRoom.MIXER_ROOM
	)
	var rooms: Array[Rect2] = []
	for at: Vector3 in places:
		var room: Rect2 = _room_of(at)
		var stand: Rect2 = PartyRoom.raised()[0]
		check(stand.encloses(room), "a place's room is on the stand (%s)" % at)
		check(not room.intersects(mixer), "and off the mixer's (%s)" % at)
		for other: Rect2 in rooms:
			check(not room.intersects(other), "and off its neighbours' (%s)" % at)
		rooms.append(room)
	eq(
		_main.keyboard.global_position,
		PartyRoom.KEYS_AT[0],
		"the keys keyboard at the first keys place"
	)
	eq(
		_main.drums.global_position,
		PartyRoom.DRUMS_AT[0],
		"the drum machine at the first drums place"
	)
	eq(_main.lead_keyboard.global_position, PartyRoom.LEAD_AT[0], "the lead keyboard at its place")
	eq(_main.bass_keyboard.global_position, PartyRoom.BASS_AT[0], "the bass keyboard at its place")
	# Since iteration 7's package C the second places have their instruments,
	# and the mixer stands on its place.
	eq(_main.keyboard_2.global_position, PartyRoom.KEYS_AT[1], "the second keys keyboard")
	eq(_main.drums_2.global_position, PartyRoom.DRUMS_AT[1], "the second drum machine")
	eq(_main.lead_keyboard_2.global_position, PartyRoom.LEAD_AT[1], "the second lead keyboard")
	eq(_main.bass_keyboard_2.global_position, PartyRoom.BASS_AT[1], "the second bass keyboard")
	eq(_main.mixer.global_position, PartyRoom.MIXER_AT, "the mixer on its place")
	for thing: Focusable in [_main.station, _main.laptop] as Array[Focusable]:
		check(
			not mixer.has_point(_flat(thing.global_position)), "nothing stands on the mixer's place"
		)


func test_the_party_is_heard_muffled_in_the_lobby_and_all_of_it_in_the_hall() -> void:
	await _start()
	var sound: StudioSound = _main.studio.sound
	var party: int = AudioServer.get_bus_index(StudioSound.PARTY_BUS)
	var lobby: Callable = func() -> bool:
		return absf(sound.party_share - StudioSound.LOBBY_SHARE) < 0.01
	check(await _until(lobby), "in the lobby the party is quieter (%.2f)" % sound.party_share)
	check(sound.party_cutoff < 600.0, "and muffled (%d Hz)" % sound.party_cutoff)
	check(AudioServer.is_bus_effect_enabled(party, 0), "by the party's low-pass")
	check(_main.music_at(_player.global_position) == Music, "there is no song of the lobby's own")
	check(not Music.resting, "the party's engine plays, being heard")
	check(
		AudioServer.is_bus_mute(AudioServer.get_bus_index(StudioSound.STUDIO_BUS)), "not the studio"
	)

	# Through the arch: clearer on the last steps, all of it in the hall.
	var muffled: float = sound.party_cutoff
	check(await _walk_to(Vector3(0.0, 0.0, PartyRoom.LOBBY_START + 0.6)), "up to the arch")
	check(sound.party_cutoff > muffled * 2.0, "the party comes clearer at the arch")
	check(await _walk_to(Vector3(0.0, 0.0, PartyRoom.HALL_END - 3.0)), "through it into the hall")
	var hall: Callable = func() -> bool: return sound.party_share > 0.999
	check(await _until(hall), "in the hall it is heard, all of it")
	check(not AudioServer.is_bus_effect_enabled(party, 0), "and not muffled")
	check(await _walk_to(PartyRoom.SPAWN_POSITION), "back into the lobby")
	check(await _until(lobby), "and it is muffled again")


func test_four_hundred_guests_dance_in_the_hall_and_stand_about_in_the_lobby() -> void:
	await _start()
	eq(_crowd.aliens.size(), Crowd.COUNT, "the room starts with its guests")
	eq(Crowd.COUNT, 400, "four hundred of them")
	var shares: Vector3i = _crowd.plan.counts(Crowd.COUNT)
	eq(shares.x + shares.y + shares.z, Crowd.COUNT, "every one of them somewhere")
	check(shares.x > Crowd.COUNT / 2, "most on the dance floor (%d)" % shares.x)
	check(shares.z >= 20 and shares.z <= 60, "a few dozen in the lobby (%d)" % shares.z)
	var groups: Dictionary[Vector3, int] = {}
	var dressed: Vector2i = Vector2i.ZERO
	var standing: int = 0
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		var middle: Vector3 = _crowd.plan.gathered[index]
		var at: Vector2 = _flat(alien.home)
		var wears: int = 1 if not alien.recipe.worn.is_empty() else 0
		if middle == Vector3.INF:
			check(_crowd.plan.hall.has_point(at), "a dancer is in the hall (%s)" % at)
			check(alien.style.groove_size > 0.0, "and dances")
			dressed.x += wears
			continue
		standing += 1
		dressed.y += wears
		check(_crowd.plan.lobby.has_point(at), "one who stands about is in the lobby (%s)" % at)
		groups[middle] = groups.get(middle, 0) + 1
		var facing: float = GuestFloor.facing(alien.home, middle)
		check(
			absf(angle_difference(alien.home_yaw, facing)) < 0.01, "facing the middle of its group"
		)
		eq(alien.style.groove_size, 0.0, "not dancing: no groove")
		eq(alien.style.arms, DanceStyle.Arms.HANG, "arms hanging")
		eq(alien.style.accent, DanceStyle.Accent.NONE, "no jumps or spins")
	eq(standing, shares.z, "the lobby holds its share")
	for size: int in groups.values():
		check(
			size >= GuestFloor.GROUP_SIZE.x and size <= GuestFloor.GROUP_SIZE.y + 1,
			"they stand in small groups (%d)" % size
		)
	var party: float = float(dressed.x) / (Crowd.COUNT - standing)
	var plain: float = float(dressed.y) / standing
	check(party > 0.75, "most dancers wear something (%.0f %%)" % (party * 100.0))
	check(plain > 0.0 and plain < 0.45, "a few in the lobby do (%.0f %%)" % (plain * 100.0))


func test_the_run_from_the_shelf_to_the_stand_with_a_cartridge_overhead() -> void:
	await _start()
	var mouth: MixerMouth = _main.mixer.mouth(0, 4)
	var keys: int = Music.song.track_index(&"keys")
	var before: int = Music.song.tracks[keys].notes.size()
	# In the studio, at the shelf, a keys cartridge taken off it and held up.
	_player.stand(AT_THE_SHELF)
	_aim(PI / 2.0)
	await _physics(5)
	var rhodes: CartridgeThing = _main.cartridges.named(RHODES)[0]
	check(_main.studio.contains(rhodes.global_position), "the cartridge is on the shelf")
	_player.grabber.reach_for(rhodes)
	var up: Callable = func() -> bool:
		return rhodes.held and _player.grabber.stance == Grabber.Stance.OVERHEAD
	check(await _until(up), "taken off the shelf, it goes up over the head")
	await _physics(20)

	# Out of the studio's door, through the lobby and the arch, down the
	# runway, up the middle ramp to the mixer (package C), in front of rack
	# 1's keys.
	var high: float = PartyRoom.STAND_HEIGHT
	var front: Vector3 = mouth.global_position
	var way: Array[Vector3] = [
		Vector3(-1.2, 0.0, Studio.FRONT + 3.0),
		Vector3(0.0, 0.0, Studio.FRONT + 1.0),
		PartyRoom.ramp_end(0.0, false) + Vector3(0.0, 0.0, 1.0),
		Vector3(front.x, high, PartyRoom.MIXER_AT.z + MixerBody.DEPTH / 2.0 + 0.75),
	]
	var arrived: bool = true
	var walked: int = 0
	var dropped: int = 0
	var lowered: int = 0
	for point: Vector3 in way:
		arrived = arrived and await _walk_to(point, rhodes)
		walked += _walked
		dropped += _dropped
		lowered += _lowered
	var seconds: float = walked / float(Engine.physics_ticks_per_second)
	check(arrived, "the way from the shelf to the stand is open")
	eq(dropped, 0, "the cartridge never left the hands")
	eq(lowered, 0, "and was over the head all the way")
	check(
		seconds > 6.0 and seconds < 15.0,
		"a good handful of seconds of walking (%.1f s of the game)" % seconds
	)
	near(_player.global_position.y, high, 0.05, "up on the stand")

	# Facing the mixer, let go over it: into rack 1's keys it goes, and the
	# keys play it from the next bar line.
	_player.body.rotation.y = 0.0
	_aim(0.0)
	await _physics(10)
	check(mouth.beckoning, "the mixer's KEYS 1 beckons")
	await _tap(Controls.LET_GO)
	var in_slot: Callable = func() -> bool: return rhodes.slot == mouth
	check(await _until(in_slot), "dropped over it, it is slammed in")
	var poured: Callable = func() -> bool: return Music.song.tracks[keys].notes.size() != before
	check(await _until(poured), "and the keys play it")


# --- helpers ---


func _start() -> void:
	# A process of its own: the setting goes with it.
	Cartridge.save_dir = SAVES
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_crowd = _main.room.crowd
	await get_tree().process_frame
	await get_tree().physics_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Turn the camera, and so which way forward is, to `yaw` (0 faces the
## stand).
func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Walk to a point the way a person does: turn the camera towards it and
## hold forward, until the feet are within a few centimetres of it. With
## `carrying`, note the frames in which it was not held over the head
## (`_dropped`, `_lowered`). False if they did not get there.
func _walk_to(point: Vector3, carrying: Thing = null) -> bool:
	_dropped = 0
	_lowered = 0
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
		if carrying != null:
			if not carrying.held:
				_dropped += 1
			elif _player.grabber.stance != Grabber.Stance.OVERHEAD:
				_lowered += 1
	Input.action_release(Controls.MOVE_FORWARD)
	_walked = frames
	await _physics(10)
	return flat.call() < 0.5


## The floor a place on the stand keeps, on x and z: across and deep, from
## the instrument's front edge (towards the crowd) to behind its player.
func _room_of(at: Vector3) -> Rect2:
	var front: float = 0.6
	return Rect2(
		at.x - PartyRoom.PLACE_ROOM.x * 0.5,
		at.z + front - PartyRoom.PLACE_ROOM.y,
		PartyRoom.PLACE_ROOM.x,
		PartyRoom.PLACE_ROOM.y
	)


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
