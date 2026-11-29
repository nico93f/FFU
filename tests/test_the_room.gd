extends GearCase
## The hall (iteration 8's layout): the DJ stand and its three ramps, the
## gear on the stand either side of the laptop, and the guests and things
## around it. In the game itself, with the crowd it starts with (from a
## fixed seed), and the keys a person would press. The player is steered by
## turning the camera and holding forward, as a person does.

const CROWD_SEED: int = 3
## The longest any one stretch of a walk may take, in physics frames.
const WALK_FRAMES: int = 900
## Walking speed that counts as not held up by anything.
const FULL_PACE: float = Player.WALK_SPEED * 0.85
const SETTLE_FRAMES: int = 1500
## How far into what it lies on the physics engine leaves a body at rest: Jolt
## pushes nothing out by less than this, so as not to jitter.
const PENETRATION_SLOP: String = "physics/jolt_physics_3d/simulation/penetration_slop"
## How far out from the middle the gap between the inner and the middle
## instruments of a side is (the drum machine and the keys, the bass and the
## lead: iteration 7, package J), where the walks go through.
const GAP_X: float = 4.45

var _player: Player
var _crowd: Crowd
var _sandbox: Sandbox
## What happened on the last walk: physics frames with the feet off the
## floor, frames in which the player got further from where they were going,
## frames in which the camera was inside the stand or a ramp, and the slowest
## they went once up to speed.
var _airborne: int = 0
var _backwards: int = 0
var _camera_inside: int = 0
var _slowest: float = INF
## The chair `_throw_chair_from` threw last.
var _thrown: Thing = null


func test_up_and_down_each_ramp_without_jumping() -> void:
	await _start()
	for side: float in [-1.0, 0.0, 1.0]:
		var name: String = "the ramp at %s" % ["-X", "the middle", "+X"][int(side) + 1]
		var foot: Vector3 = Playground.ramp_end(side, false)
		var top: Vector3 = Playground.ramp_end(side, true)
		# Which way is up it: into the stand from its front or its side.
		var up: Vector3 = Vector3(0.0, 0.0, -1.0) if side == 0.0 else Vector3(-side, 0.0, 0.0)
		_player.global_position = foot - up * 2.0
		await _physics(5)
		check(_player.is_on_floor(), "%s: the player starts on the floor" % name)

		var onto: Vector3 = top + up * (1.0 if side == 0.0 else 2.5)
		check(await _walk_to(onto), "%s: walking up it" % name)
		near(_player.global_position.y, Playground.STAND_HEIGHT, 0.02, "%s: onto the stand" % name)
		check(_player.is_on_floor(), "%s: standing on it" % name)
		eq(_airborne, 0, "%s: the feet never left the floor on the way up" % name)
		eq(_backwards, 0, "%s: never sliding back" % name)
		check(_slowest > FULL_PACE, "%s: nothing held them up (%.2f m/s)" % [name, _slowest])
		eq(_camera_inside, 0, "%s: the camera stayed out of the stand and the ramp" % name)

		# Standing still on the slope, they stay where they are.
		_player.global_position = (foot + top) * 0.5 + Vector3(0.0, 0.05, 0.0)
		await _physics(40)
		var halfway: Vector3 = _player.global_position
		await _physics(60)
		check(
			_player.global_position.distance_to(halfway) < 0.02,
			"%s: standing on it halfway, they do not slide" % name
		)
		_player.global_position = onto + Vector3(0.0, 0.05, 0.0)
		await _physics(5)

		check(await _walk_to(foot - up * 2.0), "%s: walking down it" % name)
		near(_player.global_position.y, 0.0, 0.02, "%s: back on the floor" % name)
		eq(_airborne, 0, "%s: the feet never left the floor on the way down" % name)
		eq(_backwards, 0, "%s: never pushed back" % name)
		check(_slowest > FULL_PACE, "%s: nothing held them up (%.2f m/s)" % [name, _slowest])
		eq(_camera_inside, 0, "%s: the camera stayed out of the stand and the ramp" % name)


# From the top of the middle ramp to each piece of gear on the stand, two at
# a time. (From the studio's door the way is through the crowd, which takes
# as long as the crowd makes it: `test_the_playground.gd` walks it once.)
func test_from_the_top_of_the_ramp_to_the_booth_and_the_drum_machine() -> void:
	await _start()
	await _walk_up_to([_main.station, _main.drums])


func test_from_the_top_of_the_ramp_to_the_keyboard_and_the_lead_keyboard() -> void:
	await _start()
	await _walk_up_to([_main.keyboard, _main.lead_keyboard])


func test_from_the_top_of_the_ramp_to_the_laptop_and_the_bass_keyboard() -> void:
	await _start()
	await _walk_up_to([_main.laptop, _main.bass_keyboard])


func test_from_the_stand_the_room_view_looks_out_over_the_crowd() -> void:
	await _start()
	for instrument: Instrument in [_main.drums, _main.keyboard] as Array[Instrument]:
		_main.focus(instrument)
		_key(KEY_TAB)
		check(instrument.looking_at_room, "%s: Tab looks up" % instrument.gear_name)
		var view: Transform3D = (
			instrument.global_transform * Transform3D(Basis.IDENTITY, instrument.room_view.from)
		)
		var arrived: Callable = func() -> bool:
			return _main.rig.camera.global_position.distance_to(view.origin) < 0.02
		check(await _until(arrived), "%s: the camera goes there" % instrument.gear_name)
		var ahead: Vector3 = -_main.rig.camera.global_transform.basis.z
		check(ahead.z > 0.7, "%s: looking out at the room, not at the wall" % instrument.gear_name)
		check(
			_main.rig.camera.global_position.y > Playground.STAND_HEIGHT + 1.5,
			"%s: from up on the stand" % instrument.gear_name
		)
		for point: Vector3 in [
			Playground.DANCE_FLOOR_CENTER,
			Playground.DANCE_FLOOR_CENTER + Vector3(-3.0, 0.0, -3.0),
			Playground.DANCE_FLOOR_CENTER + Vector3(3.0, 0.0, -3.0),
		]:
			check(
				_in_picture(point), "%s: the dance floor is in the picture" % instrument.gear_name
			)
		_key(KEY_ESCAPE)
		await _frames(2)


## Skipped (named without `test_`, so the runner leaves it out) since
## 2026-11-28, on the user's word ("we can skip the damn chair test for now"):
## about one run in six the chair comes down on the head of one of the guests
## packed in front of the stand (L1's second layout) and stays there, on a
## dancing guest's pillar that does not give, never reaching the floor. That
## is a gap in the game, not only in the test: a thing resting on a dancing
## guest is only "leaned on" (`Crowd._scan`), and a packed guest's step aside
## (`GuestFloor.PACKED_ASIDE`) is too short to drop it. Bring it back with a
## fix for that (the guest shrugging it off, or the thing sliding off its
## head), and rename it `test_...` again.
func skipped_a_thing_carried_up_and_thrown_off_the_stand_lands_in_the_crowd() -> void:
	await _start()
	# On the stand's front, in front of the drum machine.
	var spot: Vector3 = Vector3(3.0, Playground.STAND_HEIGHT, Playground.STAND_FRONT - 1.0)
	# A few guests in a row out in front, wherever the crowd stood.
	var row: Array[Alien] = []
	for index: int in 5:
		var guest: Alien = _crowd.aliens[index]
		_crowd.move(guest, Vector3(spot.x, 0.0, Playground.STAND_FRONT + 3.5 + index), PI)
		row.append(guest)
	await _physics(5)
	var landed: Vector3 = await _throw_chair_from(spot)
	check(landed != Vector3.INF, "a chair thrown from the stand comes down")
	check(
		landed.z > Playground.STAND_FRONT + 0.5, "past the front of the stand (z %.2f)" % landed.z
	)
	near(PartyRoom.ground(landed.x, landed.z), 0.0, 0.001, "on the dance floor, not a ramp")
	var hit: Callable = func() -> bool:
		for guest: Alien in _crowd.aliens:
			if guest.struck_until > 0.0 or guest.mode != Alien.Mode.OWN:
				return true
		return false
	check(await _until_frames(hit, 240), "and hits a guest in the crowd")
	var chair: Thing = _thrown
	await _until_frames(func() -> bool: return chair.sleeping, SETTLE_FRAMES)
	var rest: Vector3 = chair.global_position
	check(_inside_the_room(rest), "it comes to rest inside the room (%s)" % rest)
	check(rest.y < chair.kind.radius + 0.1, "on the floor (%.2f)" % rest.y)


func test_guests_stand_off_the_stand_the_ramps_and_the_ways_up() -> void:
	var room: PartyRoom = PartyRoom.new()
	add_child(room)
	var crowd: Crowd = room.crowd
	eq(crowd.aliens.size(), Crowd.COUNT, "the room starts with its usual number of guests")
	for count: int in [Crowd.COUNT, 120, 40]:
		for crowd_seed: int in [1, 2, 3]:
			crowd.populate(count, crowd_seed)
			var wrong: Array[String] = []
			for index: int in crowd.aliens.size():
				var alien: Alien = crowd.aliens[index]
				var at: Vector2 = Vector2(alien.home.x, alien.home.z)
				if PartyRoom.ground(at.x, at.y) != 0.0:
					wrong.append("on the stand or a ramp at %s" % at)
				if crowd.plan.clearance(at) < crowd.plan.keep_off - 0.001:
					wrong.append("too near the stand, a ramp or a wall at %s" % at)
				if crowd.plan.in_an_aisle(at):
					wrong.append("on the runway at %s" % at)
				if crowd.plan.clearance(at) < alien.elbow + alien.radius:
					wrong.append("may step into the stand at %s" % at)
				if index < Crowd.FLOOR_HOLDS and not crowd.plan.packed_in(Vector3(at.x, 0.0, at.y)):
					wrong.append("one of the first is off the dance floor at %s" % at)
			check(wrong.is_empty(), "%d guests from seed %d: %s" % [count, crowd_seed, wrong])
	room.free()


func test_a_guest_that_gets_up_on_the_stand_walks_home_off_it() -> void:
	await _start()
	var guest: Alien = _crowd.aliens[0]
	var home: Vector3 = guest.home
	guest.position = Vector3(-2.0, Playground.STAND_HEIGHT + 0.2, Playground.SIDE_RAMP_Z)
	check(_crowd.knock(guest, Vector3(0.0, 1.0, 0.0), Vector3.ZERO), "it is knocked over up there")
	var lowest: Array[float] = [INF]
	var back: Callable = func() -> bool:
		var at: Vector3 = guest.global_position
		lowest[0] = minf(lowest[0], at.y - PartyRoom.ground(at.x, at.z))
		return guest.at_home()
	check(await _until_frames(back, SETTLE_FRAMES), "it gets up and walks home")
	check(guest.global_position.distance_to(home) < 0.1, "to its own spot on the dance floor")
	check(lowest[0] > -0.1, "and never through the stand (%.2f below its top)" % -lowest[0])


func test_lift_off_from_the_stand_brings_everybody_back_down_in_the_room() -> void:
	await _start()
	_player.global_position = Vector3(3.0, Playground.STAND_HEIGHT, Playground.SIDE_RAMP_Z)
	await _physics(5)
	var things: Array[Thing] = _sandbox.pool.things.duplicate()
	var on_the_stand: int = 0
	for thing: Thing in things:
		if thing.global_position.y > Playground.STAND_HEIGHT:
			on_the_stand += 1
	check(on_the_stand >= 2, "a few things start on the stand (%d)" % on_the_stand)
	var wrong: Array[String] = []
	Liftoff.start(2.0)
	check(await _until_frames(func() -> bool: return Liftoff.up, 600), "it lifts off")
	check(
		await _until_frames(
			func() -> bool: return _player.global_position.y > Playground.STAND_HEIGHT + 0.8, 300
		),
		"the player floats up off the stand (%.2f)" % _player.global_position.y
	)
	var down: Callable = func() -> bool:
		_note_wrong(things, wrong)
		if Liftoff.active or not _player.is_on_floor():
			return false
		for alien: Alien in _crowd.aliens:
			if not alien.at_home():
				return false
		for thing: Thing in things:
			if not thing.sleeping:
				return false
		return true
	check(await _until_frames(down, SETTLE_FRAMES * 2), "everybody comes down and settles")
	for alien: Alien in _crowd.aliens:
		check(alien.at_home(), "every guest is back on its spot")
	# Asleep where it came down: on what it lies on, no further into it than
	# the physics engine leaves a body at rest (a pizza box flat on the floor
	# slept 0.5 to 3 mm into it, a run in fifteen, when this asked for none).
	var slop: float = ProjectSettings.get_setting(PENETRATION_SLOP)
	check(slop > 0.0 and slop < 0.05, "(the engine's slop: %s m)" % slop)
	for thing: Thing in things:
		var at: Vector3 = thing.global_position
		check(
			_inside_the_room(at, slop),
			"the %s rests on the floor, the stand or a ramp (%s)" % [thing.kind.title, at]
		)
	check(wrong.is_empty(), "nobody was ever outside the room or inside the stand: %s" % [wrong])


func test_a_new_alien_drops_in_finds_a_spot_and_leaves_when_all_is_put_back() -> void:
	await _start()
	var before: int = _crowd.aliens.size()
	# Not in the lobby: the party is in the hall.
	_player.stand(Playground.LOBBY.get_center() * Vector3(1.0, 0.0, 1.0))
	await _physics(5)
	# (In the god mode panel since iteration 12, beside the key.)
	eq(
		_main.god.says(&"guests.drop"),
		"Drop a guest in: 0 of 40  [Y]  (no aliens in here)",
		"in the lobby the panel says nobody drops in here"
	)
	await _tap(Controls.NEW_ALIEN)
	eq(_crowd.aliens.size(), before, "and nobody does")
	_player.stand(Vector3(2.0, 0.0, Playground.HALL_END - 2.0))
	await _physics(5)
	# Where the player stood for each: it comes in a step in front of them.
	var dropped: Array[Vector3] = [_player.global_position, _player.global_position]
	eq(_main.god.says(&"guests.drop"), "Drop a guest in: 0 of 40  [Y]", "in the hall one may")
	await _tap(Controls.NEW_ALIEN)
	eq(_crowd.aliens.size(), before + 1, "the key brings one more guest")
	var guest: Alien = _crowd.aliens[-1]
	check(
		guest.global_position.z < _player.global_position.z - 1.0,
		"it comes in in front of the player"
	)
	check(guest.global_position.y > 1.0, "dropping in from above")
	await _tap(Controls.NEW_ALIEN)
	var other: Alien = _crowd.aliens[-1]
	# And one from up on the stand.
	_player.stand(Vector3(3.0, Playground.STAND_HEIGHT, Playground.SIDE_RAMP_Z))
	await _physics(5)
	dropped.append(_player.global_position)
	await _tap(Controls.NEW_ALIEN)
	var from_the_stand: Alien = _crowd.aliens[-1]
	eq(_crowd.aliens.size(), before + 3, "as many as the key is pressed")
	var settled: Callable = func() -> bool:
		return guest.at_home() and other.at_home() and from_the_stand.at_home()
	check(await _until_frames(settled, SETTLE_FRAMES), "they land, walk to spots of their own")
	for index: int in 3:
		var late: Alien = ([guest, other, from_the_stand] as Array[Alien])[index]
		var at: Vector2 = Vector2(late.home.x, late.home.z)
		check(_crowd.plan.hall.has_point(at), "in the hall, where the party is (%s)" % at)
		near(PartyRoom.ground(at.x, at.y), 0.0, 0.0001, "not the stand or a ramp")
		check(_crowd.plan.clearance(at) >= _crowd.plan.keep_off, "clear of the stand and the ramps")
		check(not _crowd.plan.in_an_aisle(at), "off the runway")
		near(late.global_position.distance_to(late.home), 0.0, 0.06, "and stand on them")
		near(late.dance.amount, 1.0, 0.001, "dancing")
		var nearest: float = INF
		for alien: Alien in _crowd.aliens:
			if alien != late:
				nearest = minf(nearest, alien.home.distance_to(late.home))
		check(nearest >= _crowd.plan.packed - 0.001, "with room to dance (%.2f m)" % nearest)
		# Dropped in on the dance floor, it finds a spot round where it landed
		# (from the stand, wherever the nearest free floor is).
		var flat: Vector3 = Vector3(dropped[index].x, 0.0, dropped[index].z)
		var walked: float = late.home.distance_to(flat) - Sandbox.GUEST_AHEAD
		check(
			index == 2 or walked < GuestFloor.FIND_NEAR + 0.5,
			"a few steps from where it came in (%.1f m)" % walked
		)
	check(guest.style != null and guest.recipe.seed != other.recipe.seed, "each a different alien")

	await _tap(Controls.PUT_BACK)
	eq(_crowd.aliens.size(), before, "putting everything back sends them away")
	check(not is_instance_valid(guest), "for good")


func test_the_effect_and_the_filter_are_held_from_anywhere_on_foot() -> void:
	await _start()
	# (In the god mode panel since iteration 12, each beside its effect.)
	eq(_main.god.says(&"fx.glitch"), "Glitch: OFF  [5  Q]", "the panel names the keys")
	eq(_main.god.says(&"fx.filter"), "Filter: OFF  [3  Z]", "both")
	var hinted: Callable = func() -> bool: return _main.hud.prompt().contains("TAB  god mode")
	check(await _until_frames(hinted, 60), "and the hints name the panel's key")
	# The engine reads it once a mix block, and says so a moment later.
	var on: Callable = func() -> bool: return Music.get_param("fx") == 1.0
	var off: Callable = func() -> bool: return Music.get_param("fx") == 0.0
	check(off.call(), "no effect to begin with")
	_send(Controls.FX_ON_FOOT, true)
	check(await _until(on), "holding the key holds the effect")
	await _frames(10)
	check(on.call(), "for as long as it is held")
	_send(Controls.FX_ON_FOOT, false)
	check(await _until(off), "letting go lets go of it")

	# With a chair over the head, and while everybody floats.
	var kind: ThingKind = ThingKinds.named(&"chair")
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 1.1
	at.y = -kind.bounds.position.y + 0.01
	var chair: Thing = _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))
	await _physics(3)
	_send(Controls.GRAB, true)
	await _until_frames(func() -> bool: return chair.held, 60)
	_send(Controls.GRAB, false)
	_send(Controls.FX_ON_FOOT, true)
	check(await _until(on) and chair.held, "carrying something")
	_send(Controls.FX_ON_FOOT, false)
	await _until(off)
	Liftoff.start(4.0)
	await _until_frames(func() -> bool: return Liftoff.up, 600)
	_send(Controls.FX_ON_FOOT, true)
	check(await _until(on) and Liftoff.up, "and afloat")
	_send(Controls.FX_ON_FOOT, false)
	check(await _until(off), "and let go again")
	Liftoff.stop()

	# The filter closes while the key is held, and opens again as it was,
	# both smoothly.
	var open: float = Music.get_param("cutoff")
	_send(Controls.FILTER_ON_FOOT, true)
	await _frames(2)
	var closing: float = Music.get_param("cutoff")
	check(
		closing < open and closing > Deck.FILTER_CLOSED * 1.5,
		"held, the filter starts to close, not all at once (%.0f Hz)" % closing
	)
	var shut: Callable = func() -> bool:
		return absf(Music.get_param("cutoff") - Deck.FILTER_CLOSED) < 1.0
	check(await _until(shut), "and closes (%.0f Hz)" % Music.get_param("cutoff"))
	await _frames(5)
	check(shut.call(), "and stays closed while the key is held")
	_send(Controls.FILTER_ON_FOOT, false)
	await _frames(2)
	var opening: float = Music.get_param("cutoff")
	check(
		opening > Deck.FILTER_CLOSED and opening < open * 0.67,
		"let go, it starts to open again (%.0f Hz)" % opening
	)
	var opened: Callable = func() -> bool: return Music.get_param("cutoff") == open
	check(await _until(opened), "and ends where it was (%.0f Hz)" % Music.get_param("cutoff"))

	# Not at the gear: there the keys are the gear's.
	_main.sit_down()
	await _frames(2)
	_send(Controls.FX_ON_FOOT, true)
	await _frames(30)
	check(off.call(), "sitting at the booth, Q is not the effect")
	_send(Controls.FX_ON_FOOT, false)
	await _frames(2)
	_main.stand_up()


# --- helpers ---


## The game with a short loop playing and the crowd it starts with, the same
## every time.
func _start() -> void:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_player = _main.player
	_crowd = _main.room.crowd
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


## Walk to a point the way a person does: turn the camera towards it and
## hold forward, until the feet are within a few centimetres of it, across
## the floor. Notes how it went (`_airborne`, `_backwards`, `_camera_inside`,
## `_slowest`). False if they did not get there.
func _walk_to(point: Vector3) -> bool:
	_airborne = 0
	_backwards = 0
	_camera_inside = 0
	_slowest = INF
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var start: float = flat.call()
	var was: float = start
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		# The camera tells the player which way is forward once a frame;
		# a physics frame may come first.
		_main.rig.yaw = atan2(-off.x, -off.z)
		_player.view_yaw = _main.rig.yaw
		await get_tree().physics_frame
		frames += 1
		var now: float = flat.call()
		if not _player.is_on_floor():
			_airborne += 1
		if now > was + 0.01:
			_backwards += 1
		was = now
		# Once up to speed and until it is time to slow down.
		if frames > 20 and now > 0.8 and start - now > 1.0:
			var velocity: Vector3 = _player.velocity
			_slowest = minf(_slowest, Vector2(velocity.x, velocity.z).length())
		var eye: Vector3 = _main.rig.camera.global_position
		if eye.y < PartyRoom.ground(eye.x, eye.z) + 0.05:
			_camera_inside += 1
	Input.action_release(Controls.MOVE_FORWARD)
	if _slowest == INF:
		_slowest = Player.WALK_SPEED
	await _physics(20)
	return flat.call() < 0.5


## The way a person walks from the top of the middle ramp to a piece of
## gear: along the stand's front to the gap between the inner and the outer
## instruments on the gear's side, through it to the walkway between the two
## rows, and up behind the gear (round the end of the back row for its gear).
func _way_to(thing: Focusable) -> Array[Vector3]:
	var side: float = 1.0 if thing.global_position.x >= 0.0 else -1.0
	var top: Vector3 = Playground.ramp_end(0.0, true)
	var high: float = Playground.STAND_HEIGHT
	var apron: float = Playground.STAND_FRONT - 0.6
	var gap: float = side * GAP_X
	var walkway: float = Playground.SIDE_RAMP_Z
	var behind: Vector3 = thing.global_position + Vector3(0.0, 0.0, -1.5)
	var way: Array[Vector3] = [
		Vector3(top.x, high, apron),
		Vector3(gap, high, apron),
		Vector3(gap, high, walkway),
	]
	if behind.z < walkway - 0.5:
		way.append(Vector3(gap, high, behind.z))
	way.append(behind)
	return way


## From the top of the middle ramp to each of these, one after the other,
## the way a person would go (`_way_to`): focus on it with the interact key,
## leave with Esc.
func _walk_up_to(gear: Array[Focusable]) -> void:
	for thing: Focusable in gear:
		var name: String = thing.prompt().trim_prefix("E  ")
		_player.stand(Playground.ramp_end(0.0, true) + Vector3(0.0, 0.0, -0.3))
		_main.rig.yaw = 0.0
		await _physics(5)
		var arrived: bool = true
		var airborne: int = 0
		var camera_inside: int = 0
		for point: Vector3 in _way_to(thing):
			arrived = arrived and await _walk_to(point)
			airborne += _airborne
			camera_inside += _camera_inside
		check(arrived, "%s: the way across the stand is open" % name)
		eq(airborne, 0, "%s: walked all the way, never jumped or fell" % name)
		eq(camera_inside, 0, "%s: the camera stayed out of the stand and the ramps" % name)
		check(_main.nearest_in_reach() == thing, "%s: is in reach at the end of it" % name)
		await _tap(Controls.INTERACT)
		check(_main.focused == thing, "%s: the interact key focuses on it" % name)
		_key(KEY_ESCAPE)
		await _frames(3)
		check(_main.focused == null, "%s: and Esc leaves" % name)
		await _physics(10)
		near(
			_player.global_position.y,
			Playground.STAND_HEIGHT,
			0.05,
			"%s: back on their feet on the stand" % name
		)
		check(_player.is_on_floor(), "%s: standing" % name)


## Pick up a chair on the runway at the foot of the middle ramp, carry it up
## onto the stand and to `spot`, turn to face the crowd, wind up and throw
## it. Returns where it first came down to the dance floor, or INF.
func _throw_chair_from(spot: Vector3) -> Vector3:
	_player.global_position = Playground.ramp_end(0.0, false) + Vector3(0.0, 0.0, 2.0)
	_main.rig.yaw = 0.0
	_player.view_yaw = 0.0
	await _physics(10)
	var kind: ThingKind = ThingKinds.named(&"chair")
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 1.1
	at.y = -kind.bounds.position.y + 0.01
	var chair: Thing = _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))
	_thrown = chair
	await _physics(3)
	_send(Controls.GRAB, true)
	await _until_frames(func() -> bool: return chair.held, 60)
	_send(Controls.GRAB, false)
	check(chair.held, "the chair is grabbed at the foot of the ramp")
	await _physics(12)
	var carried: bool = await _walk_to(Playground.ramp_end(0.0, true) + Vector3(0.0, 0.0, -0.6))
	carried = carried and await _walk_to(spot)
	check(carried and chair.held, "and carried up the ramp onto the stand, over the head")
	near(_player.global_position.y, Playground.STAND_HEIGHT, 0.02, "up there")
	_main.rig.yaw = PI
	_player.view_yaw = PI
	await _physics(10)
	_send(Controls.LET_GO, true)
	await _physics(50)
	_send(Controls.LET_GO, false)
	await _until_frames(func() -> bool: return not chair.held, 60)
	var low: Callable = func() -> bool:
		var where: Vector3 = chair.global_position
		return where.z > Playground.STAND_FRONT and where.y < chair.kind.radius + 0.15
	# It may sit on a guest's head a while before it comes down: what the
	# throw does is chaotic, and any change to what else is in the physics
	# world (or a busy machine) changes where it lands.
	if not await _until_frames(low, 900):
		return Vector3.INF
	return chair.global_position


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Inside the walls of the hall or the lobby, and above the floor wherever
## it is: not under or inside the stand or a ramp. `sunk` is how far into
## the floor counts as on it.
func _inside_the_room(at: Vector3, sunk: float = 0.05) -> bool:
	var level: Vector3 = Vector3(at.x, maxf(at.y, 0.0), at.z)
	return PartyRoom.indoors(level) and at.y > PartyRoom.ground(at.x, at.z) - sunk


## Whoever is outside the room or inside the stand right now is written down,
## once.
func _note_wrong(things: Array[Thing], wrong: Array[String]) -> void:
	if not _inside_the_room(_player.global_position) and not wrong.has("the player"):
		wrong.append("the player")
	for alien: Alien in _crowd.aliens:
		var name: String = "alien %d" % alien.recipe.seed
		var middle: Vector3 = alien.global_transform * Vector3(0.0, alien.tall * 0.5, 0.0)
		if not _inside_the_room(middle) and not _named(wrong, name):
			wrong.append("%s at %s" % [name, middle])
	# A thing that falls back to the floor can land a frame's fall into it on
	# a thin leg, and is pushed out the next frame.
	for thing: Thing in things:
		var name: String = thing.kind.title
		if not _inside_the_room(thing.global_position, 0.15) and not _named(wrong, name):
			wrong.append("%s at %s" % [name, thing.global_position])


func _named(wrong: Array[String], name: String) -> bool:
	for entry: String in wrong:
		if entry.begins_with(name):
			return true
	return false
