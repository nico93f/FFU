extends GearCase
## The playground's layout (iteration 8, package L1, after the user played
## the first one): the hall with the studio off one end and the lobby off one
## side, each a room of its own behind a swing door; what is heard in each;
## four hundred guests, dancing in the hall and standing about in groups in
## the lobby, each dressed by the odds of where they are; and the run the
## game is about, a cartridge carried overhead from the studio's shelf
## through the crowd to the stand and plugged in. In the game itself, with a
## fixed crowd and the keys a person presses, steered by turning the camera
## and holding forward.

const CROWD_SEED: int = 3
const WALK_FRAMES: int = 1200
## Where the player's own cartridges are read from while these tests run.
const SAVES: String = "res://.shots/tests/playground_cartridges"
const RHODES: String = "Sunday morning Rhodes"
## Where the player stands to take a cartridge off the shelf, facing it.
const AT_THE_SHELF: Vector3 = Vector3(-4.6, 0.0, 17.7)
## A walk that has not got half a metre nearer in this many physics frames
## is stuck against somebody: the walker steps sideways for a moment, as a
## person would.
const STUCK_FRAMES: int = 45
const SIDESTEP_FRAMES: int = 25
## The most the way across the dance floor may take: a minute of the game.
const CROSSING_FRAMES: int = 3600

var _player: Player
var _crowd: Crowd
## Physics frames the last walk took, and those of them in which the hands
## held nothing, or held it anywhere but over the head.
var _walked: int = 0
var _dropped: int = 0
var _lowered: int = 0
## The guests the last walk made step aside.
var _shoved: Dictionary[int, bool] = {}


func test_the_hall_with_the_studio_and_the_lobby_off_it() -> void:
	await _start()
	var studio: Studio = _main.studio
	var room: PartyRoom = _main.room
	var here: Vector3 = _player.global_position
	check(Playground.HALL.has_point(here + Vector3.UP), "the player comes in in the hall")
	check(
		not PartyRoom.in_lobby(here) and not studio.contains(here), "not in the lobby or the studio"
	)
	check(
		studio.contains(Playground.SPAWN_POSITION + Vector3(0.0, 1.0, 5.0)),
		"with the studio behind them, through its door"
	)
	var outside: Vector3 = Vector3(0.0, 1.0, Playground.STUDIO_WALL_MIDDLE - 0.6)
	check(Playground.HALL.has_point(outside), "the studio's door opens onto the hall")
	near(
		(studio.transform * Vector3(0.0, 0.0, Studio.WALL_MIDDLE)).z,
		Playground.HALL_END + PartyRoom.WALL / 2.0,
		0.001,
		"in the hall's wall"
	)
	check(room.lobby_door != null, "the lobby has a door")
	var door: Vector3 = room.lobby_door.global_position
	near(door.x, Playground.LOBBY_WALL_X, 0.001, "in the wall between it and the hall")
	check(
		PartyRoom.in_lobby(Vector3(door.x + 1.0, 0.0, Playground.LOBBY_DOOR_Z)), "the lobby beyond"
	)
	# Neither room stands between the other two.
	var through_lobby: int = 0
	for step: int in 41:
		var at: Vector3 = Playground.SPAWN_POSITION.lerp(Playground.LAPTOP_POSITION, step / 40.0)
		if PartyRoom.in_lobby(at):
			through_lobby += 1
	eq(through_lobby, 0, "the way from the studio to the stand does not pass the lobby")
	check(
		(
			PartyRoom.ground(Playground.LAPTOP_POSITION.x, Playground.LAPTOP_POSITION.z)
			== Playground.STAND_HEIGHT
		),
		"the laptop's place is up on the stand"
	)

	# No free way: the guests stand across the dance floor between the
	# studio's door and the stand; only the ramps' feet are kept clear.
	eq(PartyRoom.aisles().size(), 0, "nobody keeps a way free")
	var foot: Vector3 = Playground.ramp_end(0.0, false)
	var in_the_way: int = 0
	for alien: Alien in _crowd.aliens:
		var at: Vector2 = _flat(alien.home)
		var on_line: float = clampf(
			(at.y - foot.z) / (Playground.SPAWN_POSITION.z - foot.z), 0.0, 1.0
		)
		var line: Vector2 = Vector2(0.0, lerpf(foot.z, Playground.SPAWN_POSITION.z, on_line))
		if (
			at.distance_to(line) < 1.0
			and at.y > foot.z + 2.0
			and at.y < Playground.SPAWN_POSITION.z
		):
			in_the_way += 1
		check(
			at.distance_to(Vector2(foot.x, foot.z)) > PartyRoom.RAMP_FOOT_CLEAR - 0.7,
			"the foot of the middle ramp is clear"
		)
	check(in_the_way > 8, "on the straight way across stand %d guests" % in_the_way)

	# Twelve places, six a side either side of the laptop (iteration 7,
	# package J), each with room for its player and its camera, each with
	# its instrument.
	var places: Array[Vector3] = []
	for side: int in [PartyRoom.LEFT_SIDE, PartyRoom.RIGHT_SIDE]:
		for part: StringName in Playground.RIGHT_PLACES:
			places.append(PartyRoom.place(part, side))
	eq(places.size(), 12, "twelve places for instruments")
	var laptop: Rect2 = Rect2(
		(
			Vector2(Playground.LAPTOP_POSITION.x, Playground.LAPTOP_POSITION.z)
			- PartyRoom.LAPTOP_ROOM * 0.5
		),
		PartyRoom.LAPTOP_ROOM
	)
	var rooms: Array[Rect2] = []
	for at: Vector3 in places:
		var kept: Rect2 = _room_of(at)
		var stand: Rect2 = PartyRoom.raised()[0]
		check(stand.encloses(kept), "a place's room is on the stand (%s)" % at)
		check(not kept.intersects(laptop), "and off the laptop's (%s)" % at)
		for other: Rect2 in rooms:
			check(not kept.intersects(other), "and off its neighbours' (%s)" % at)
		rooms.append(kept)
	eq(_main.stage_gear.size(), 12, "twelve instruments on the stage")
	var found: Array[Vector3] = []
	for instrument: Instrument in _main.stage_gear:
		found.append(instrument.global_position)
		check(instrument.slot != null, "%s has a slot for cartridges" % instrument.gear_name)
	for at: Vector3 in places:
		check(
			found.any(func(there: Vector3) -> bool: return there.is_equal_approx(at)),
			"one at %s" % at
		)
	eq(_main.keyboard.global_position, Playground.KEYS_AT[0], "the keys keyboard on the right")
	eq(_main.drums.global_position, Playground.DRUMS_AT[0], "the drum machine on the right")
	eq(_main.keyboard_2.global_position, Playground.KEYS_AT[1], "the left's keys keyboard")
	eq(_main.drums_2.global_position, Playground.DRUMS_AT[1], "the left's drum machine")
	check(_main.keyboard.global_position.x > 0.0, "the right side is +X")
	eq(_main.laptop.global_position, Playground.LAPTOP_POSITION, "the laptop at the centre")


func test_the_lobby_hears_the_party_through_its_wall_and_its_door() -> void:
	await _start()
	var sound: StudioSound = _main.studio.sound
	var room: PartyRoom = _main.room
	var party: int = AudioServer.get_bus_index(StudioSound.PARTY_BUS)
	var hall: Callable = func() -> bool: return sound.party_share > 0.999
	check(await _until(hall), "at the studio's door the party is heard, all of it")
	check(not AudioServer.is_bus_effect_enabled(party, 0), "and not muffled")

	# In the lobby, its door shut: through the wall.
	var inside: Vector3 = Vector3(Playground.LOBBY_WALL_X + 3.0, 0.0, Playground.LOBBY_DOOR_Z - 2.5)
	_player.stand(inside)
	var through_wall: Callable = func() -> bool:
		return absf(sound.party_share - StudioSound.THROUGH_WALL) < 0.01
	check(
		await _until(through_wall),
		"in the lobby it comes through the wall (%.2f)" % sound.party_share
	)
	check(sound.party_cutoff < 300.0, "muffled (%d Hz)" % sound.party_cutoff)
	check(AudioServer.is_bus_effect_enabled(party, 0), "by the party's low-pass")
	check(_main.music_at(inside) == Music, "there is no song of the lobby's own")
	check(not Music.resting, "the party's engine plays, being heard")
	var shut: float = sound.party_share
	var shut_cutoff: float = sound.party_cutoff

	# A step from the door, the door swung open (out into the hall): louder
	# and clearer.
	_player.stand(Vector3(Playground.LOBBY_WALL_X + 1.4, 0.0, Playground.LOBBY_DOOR_Z - 0.6))
	await _physics(10)
	# Held open, as a hand would, for half a second of the game's time: what
	# is heard follows where the player is once a drawn frame, by the time
	# gone, and a busy machine draws few frames (the three physics frames
	# after a push this used to wait could all come before the next).
	for frame: int in 30:
		room.lobby_door.angle = -1.2
		room.lobby_door.swing = 0.0
		await get_tree().physics_frame
	check(sound.party_share > shut * 2.0, "the door opened, the party comes in louder")
	check(sound.party_cutoff > shut_cutoff * 2.0, "and clearer")
	var shut_again: Callable = func() -> bool: return room.lobby_door.open() < 0.01
	check(await _until(shut_again), "the door swings shut by itself")
	check(await _until(through_wall), "and the party is back behind the wall")

	# Out through the door into the hall: no sudden step on the way. What the
	# place lets through (how far into the lobby, how much through its door)
	# is what is heard, eased: it moves with the player and the door, frame
	# by physics frame. (The share heard is eased once a drawn frame, by the
	# time gone: with few drawn frames it moves most of the way in each.)
	var biggest: float = 0.0
	var was: Vector2 = room.lobby_at(_player.global_position)
	var out: Vector3 = Vector3(Playground.LOBBY_WALL_X - 3.0, 0.0, Playground.LOBBY_DOOR_Z)
	var way: Array[Vector3] = [
		Vector3(Playground.LOBBY_WALL_X + 2.0, 0.0, Playground.LOBBY_DOOR_Z), out
	]
	for point: Vector3 in way:
		var frames: int = 0
		Input.action_press(Controls.MOVE_FORWARD)
		while _flat(point - _player.global_position).length() > 0.3 and frames < WALK_FRAMES:
			var off: Vector3 = point - _player.global_position
			_aim(atan2(-off.x, -off.z))
			await get_tree().physics_frame
			frames += 1
			var through: Vector2 = room.lobby_at(_player.global_position)
			biggest = maxf(biggest, maxf(absf(through.x - was.x), absf(through.y - was.y)))
			was = through
		Input.action_release(Controls.MOVE_FORWARD)
	check(not PartyRoom.in_lobby(_player.global_position), "out in the hall")
	check(await _until(hall), "where it is heard, all of it")
	check(biggest < 0.3, "it grew as the door swung open, never all at once (%.2f)" % biggest)
	check(not AudioServer.is_bus_effect_enabled(party, 0), "not muffled")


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


## Iteration 9, packages B and D: a front row at the stand's rail turned to
## it; behind it the packed floor in rings of two to four friends facing
## each other, and some on their own, turned any way (fewer than half the
## dance floor faces the stage); crowds packed round the stars' platforms,
## their first ring facing it; the rest of the hall in rings of friends, a
## few on their own; friends dancing to one time, near or far; the lobby as
## it was.
func test_a_front_row_at_the_stand_and_rings_of_friends_behind_it() -> void:
	await _start()
	var plan: GuestFloor = _crowd.plan
	var stage: Vector3 = _crowd.stage
	var rows: float = plan.floor_area.position.y + GuestFloor.FRONT_ROWS
	var front: Vector2i = Vector2i.ZERO
	var dancing: Vector2i = Vector2i.ZERO
	var rings: Dictionary[Vector3, Array] = {}
	var alone: int = 0
	var in_the_hall: int = 0
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		var ring: Vector3 = plan.friends[index]
		if plan.gathered[index] != Vector3.INF:
			eq(ring, Vector3.INF, "the lobby's groups stand about, not dancing together")
			continue
		if ring != Vector3.INF:
			var friends: Array = rings.get(ring, [])
			friends.append(alien)
			rings[ring] = friends
		var off: float = angle_difference(alien.home_yaw, GuestFloor.facing(alien.home, stage))
		var by_a_platform: bool = _by_a_platform(alien.home)
		var on_the_floor: bool = plan.floor_area.has_point(_flat(alien.home))
		if on_the_floor:
			dancing.x += 1
			dancing.y += 1 if absf(off) < 0.6 else 0
		if on_the_floor and ring == Vector3.INF and not by_a_platform and alien.home.z < rows:
			# A front row: turned to the stand, give or take a little.
			front.x += 1
			front.y += 1 if absf(off) < 0.6 else 0
			check(absf(off) < PI / 2.0, "nobody in the front rows turns their back on the stand")
		elif not on_the_floor and not by_a_platform:
			in_the_hall += 1
			alone += 1 if ring == Vector3.INF else 0
	check(front.x > 40, "a front row at the stand's rail (%d)" % front.x)
	check(
		front.y > front.x * 0.85, "facing the stand within 0.6 rad (%d of %d)" % [front.y, front.x]
	)
	check(
		dancing.y < dancing.x * 0.5,
		"fewer than half the dance floor faces the stage (%d of %d)" % [dancing.y, dancing.x]
	)

	var on_the_floor: int = 0
	var sizes: Dictionary[int, int] = {}
	var own_moves: int = 0
	var far_ones: int = 0
	var nobody: Array[Alien] = []
	for middle: Vector3 in rings:
		var friends: Array = rings[middle]
		var size: int = friends.size()
		var first: Alien = friends[0]
		check(size >= 2 and size <= 4, "a ring of two to four friends (%d)" % size)
		sizes[size] = sizes.get(size, 0) + 1
		on_the_floor += 1 if plan.floor_area.has_point(_flat(middle)) else 0
		var moves: Dictionary[int, bool] = {}
		for alien: Alien in friends:
			var facing: float = GuestFloor.facing(alien.home, middle)
			check(
				absf(angle_difference(alien.home_yaw, facing)) < GuestFloor.RING_TURN + 0.001,
				"each friend faces the middle of its ring"
			)
			check(plan.fits(alien.home, nobody, 0.0), "off what the plan keeps clear")
			for other: Alien in friends:
				if other != alien:
					check(alien.home.distance_to(other.home) > 0.6, "with room between friends")
			# One time for the ring: the groove's, the head's and the arms',
			# for every figure a good dancer goes through (they all dance
			# to the style's time; a clap is on two and four whatever).
			var style: DanceStyle = alien.style
			eq(style.groove_beats, first.style.groove_beats, "friends bob on the same beats")
			eq(style.groove_late, first.style.groove_late, "as late after it")
			eq(style.head_beats, style.groove_beats, "the head on the groove's beats")
			eq(style.head_late, style.groove_late, "and its lateness")
			eq(style.arms_late, style.groove_late, "the arms with it")
			# Everything else is its own: the dice of its seed.
			var own: Dictionary = DanceStyle.random(alien.recipe.seed).to_dict()
			var now: Dictionary = style.to_dict()
			for field: String in [
				"groove_beats", "groove_late", "head_beats", "head_late", "arms_beats", "arms_late"
			]:
				own.erase(field)
				now.erase(field)
			check(now == own, "its own moves, ear, sizes and accent")
			moves[style.arms] = true
			# The card dances what it read: the same time.
			if not alien.built:
				var card: FarAlien = _crowd.split._far_alien(alien)
				near(card.numbers[18 * 4 + 1], style.groove_beats, 0.0001, "far, the same beats")
				near(card.numbers[18 * 4 + 2], style.groove_late, 0.0001, "far, as late")
				far_ones += 1
		own_moves += 1 if moves.size() > 1 else 0
	check(on_the_floor >= 15, "the packed floor dances in rings of friends (%d)" % on_the_floor)
	var in_rings: int = in_the_hall - alone
	check(
		in_rings > in_the_hall * 0.6,
		"the hall's dancers stand mostly in rings (%d of %d)" % [in_rings, in_the_hall]
	)
	check(alone > 0, "and a few on their own (%d)" % alone)
	check(sizes.size() >= 3, "rings of different sizes (%s)" % sizes)
	check(own_moves > rings.size() / 2, "friends moving their arms each their own way")
	check(far_ones > 0, "some of them danced by the graphics card (%d)" % far_ones)


## Iteration 9, package D: "in real parties you never feel like everybody is
## giving you their back". From the studio's door, down the hall, over the
## guests within twenty metres in the picture (those further off are hidden
## behind them): those turned away (within 60 degrees of straight away)
## were about two in three on package B's floor (0.64 to 0.72 for crowd
## seeds 3, 5 and 7); now about a third, and as many show their faces.
func test_from_the_studio_s_door_most_guests_are_not_backs() -> void:
	for crowd_seed: int in [3, 7]:
		await _start(crowd_seed)
		var seen: Vector3 = _seen_from_the_door(20.0)
		check(seen.x > 80, "the floor from the door: %d guests in the picture" % seen.x)
		check(seen.y < 0.45, "a few turned away (%.2f, seed %d)" % [seen.y, crowd_seed])
		check(seen.z > 0.2, "and plenty of faces (%.2f, seed %d)" % [seen.z, crowd_seed])
		_main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame


func test_the_run_from_the_shelf_through_the_crowd_to_the_stand() -> void:
	await _start()
	var keyboard: SynthKeyboard = _main.keyboard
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

	# Out of the studio's door, across the dance floor through the crowd to
	# the foot of the middle ramp, up it, right along the stand's front and
	# through the gap beyond the drum machine to behind the right side's keys
	# keyboard.
	var high: float = Playground.STAND_HEIGHT
	var top: Vector3 = Playground.ramp_end(0.0, true)
	var foot: Vector3 = Playground.ramp_end(0.0, false)
	var behind: Vector3 = keyboard.global_position + Vector3(0.0, 0.0, -1.0)
	var gap: float = (Playground.DRUMS_AT[0].x + Playground.KEYS_AT[0].x) / 2.0 + 0.05
	var out: Array[Vector3] = [
		Vector3(-1.2, 0.0, Playground.STUDIO_INSIDE + 3.0),
		Vector3(0.0, 0.0, Playground.STUDIO_INSIDE + 1.0),
		Vector3(0.0, 0.0, Playground.STUDIO_WALL_MIDDLE - 1.5),
	]
	var onto: Array[Vector3] = [
		Vector3(top.x, high, Playground.STAND_FRONT - 0.6),
		Vector3(gap, high, Playground.STAND_FRONT - 0.6),
		Vector3(gap, high, behind.z),
		behind,
	]
	var arrived: bool = true
	var walked: int = 0
	var dropped: int = 0
	var lowered: int = 0
	for point: Vector3 in out:
		arrived = arrived and await _walk_to(point, rhodes)
		walked += _walked
		dropped += _dropped
		lowered += _lowered
	check(arrived, "out of the studio's door")
	arrived = await _walk_to(foot + Vector3(0.0, 0.0, 0.8), rhodes, CROSSING_FRAMES)
	var across: float = _walked / float(Engine.physics_ticks_per_second)
	var shoved: int = _shoved.size()
	walked += _walked
	dropped += _dropped
	lowered += _lowered
	check(arrived, "across the dance floor through the crowd (%.1f s)" % across)
	check(shoved >= 4, "guests stepped aside on the way through (%d)" % shoved)
	for point: Vector3 in onto:
		arrived = arrived and await _walk_to(point, rhodes)
		walked += _walked
		dropped += _dropped
		lowered += _lowered
	var seconds: float = walked / float(Engine.physics_ticks_per_second)
	check(arrived, "up the middle ramp and round to the keyboard (%.1f s in all)" % seconds)
	eq(dropped, 0, "the cartridge never left the hands")
	eq(lowered, 0, "and was over the head all the way")
	near(_player.global_position.y, high, 0.05, "up on the stand")

	# Turned to the crowd, let go over the keyboard: in it goes, and it pours
	# on the bar line. (Turned at once, as a person would turn on the spot.)
	_player.body.rotation.y = PI
	_aim(PI)
	await _physics(10)
	check(keyboard.slot.beckoning, "the keys keyboard's slot beckons")
	await _tap(Controls.LET_GO)
	var in_slot: Callable = func() -> bool: return rhodes.slot == keyboard.slot
	check(await _until(in_slot), "dropped by its slot, it is slammed in")
	var poured: Callable = func() -> bool:
		return not keyboard.slot.is_pouring() and Music.song.tracks[keys].notes.size() != before
	check(await _until(poured), "and the keys play it")


# --- helpers ---


func _start(crowd_seed: int = CROWD_SEED) -> void:
	# A process of its own: the setting goes with it.
	Cartridge.save_dir = SAVES
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = crowd_seed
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
## hold forward, until the feet are within a few centimetres of it, stepping
## sideways a moment whenever somebody in the way holds them up for long
## (`STUCK_FRAMES`). With `carrying`, note the frames in which it was not
## held over the head (`_dropped`, `_lowered`); note the guests near the
## player who stepped aside (`_shoved`). False if they did not get there
## within `most` physics frames.
func _walk_to(point: Vector3, carrying: Thing = null, most: int = WALK_FRAMES) -> bool:
	_dropped = 0
	_lowered = 0
	_shoved.clear()
	var frames: int = 0
	var best: float = _flat(point - _player.global_position).length()
	var since_best: int = 0
	var side: float = 1.0
	var sidestep: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while _flat(point - _player.global_position).length() > 0.25 and frames < most:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
		var now: float = _flat(point - _player.global_position).length()
		if now < best - 0.5:
			best = now
			since_best = 0
		else:
			since_best += 1
		if sidestep > 0:
			sidestep -= 1
			if sidestep == 0:
				Input.action_release(Controls.MOVE_RIGHT if side > 0.0 else Controls.MOVE_LEFT)
		elif since_best > STUCK_FRAMES:
			side = -side
			sidestep = SIDESTEP_FRAMES
			since_best = 0
			Input.action_press(Controls.MOVE_RIGHT if side > 0.0 else Controls.MOVE_LEFT)
		if carrying != null:
			if not carrying.held:
				_dropped += 1
			elif _player.grabber.stance != Grabber.Stance.OVERHEAD:
				_lowered += 1
		for alien: Alien in _crowd.split.aware:
			if alien.strayed() > 0.15 and alien.on_its_feet():
				_shoved[alien.get_instance_id()] = true
	for action: StringName in [Controls.MOVE_FORWARD, Controls.MOVE_LEFT, Controls.MOVE_RIGHT]:
		Input.action_release(action)
	_walked = frames
	await _physics(10)
	return _flat(point - _player.global_position).length() < 0.5


## Whether a spot is by a star's platform: its crowd, facing it.
func _by_a_platform(at: Vector3) -> bool:
	for spot: StarSpot in PartyRoom.star_spots():
		if spot.across(at) - spot.radius < GuestFloor.AUDIENCE_REACH + 0.01:
			return true
	return false


## The guests dancing in the hall that the camera over the studio's door
## (`rave-view=run`, 60 degrees high, 16:9) has in its picture within
## `reach` metres: how many, the share turned away (within 60 degrees of
## straight away from the camera) and the share facing it as much.
func _seen_from_the_door(reach: float) -> Vector3:
	var eye: Vector3 = Vector3(0.0, 3.0, 12.2)
	var ahead: Vector2 = Vector2(0.0, -1.0)
	var across: float = atan(tan(deg_to_rad(30.0)) * 16.0 / 9.0)
	var counted: Vector3i = Vector3i.ZERO
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		if _crowd.plan.gathered[index] != Vector3.INF:
			continue
		var to: Vector3 = alien.home + Vector3(0.0, alien.tall * 0.5, 0.0) - eye
		var flat: Vector2 = Vector2(to.x, to.z)
		if to.length() > reach or absf(flat.angle_to(ahead)) > across:
			continue
		counted.x += 1
		var forward: Vector2 = Vector2(-sin(alien.home_yaw), -cos(alien.home_yaw))
		var towards: float = forward.dot(-flat.normalized())
		counted.y += 1 if towards < -0.5 else 0
		counted.z += 1 if towards > 0.5 else 0
	var many: float = maxf(counted.x, 1.0)
	return Vector3(counted.x, counted.y / many, counted.z / many)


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
