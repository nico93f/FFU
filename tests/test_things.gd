extends TestCase
## The things lying about the room: grabbing them, carrying them, letting go
## of them, the world's gravity, the pool they come from and the sandbox's
## keys. All in the game itself, with the keys a person would press.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 900
## From the press to the thing being over the head: 0.07 s to reach it and
## 0.1 s to lift it, and a frame or two for the press to arrive.
const OVERHEAD_WITHIN: float = 0.25
const ALIEN_SEED: int = 31

var _main: Node3D
var _player: Player
var _sandbox: Sandbox


func test_a_thing_is_grabbed_carried_and_dropped() -> void:
	await _start()
	var chair: Thing = _put(&"chair")
	await _physics(3)
	eq(_player.grabber.target, chair, "the chair in front is the one that would be grabbed")
	# The hints are written once a drawn frame, which may come after.
	await _until(func() -> bool: return _main.hud.prompt().contains("plastic chair"))
	check(_main.hud.prompt().contains("plastic chair"), "and the hints say so")

	_press(Controls.GRAB)
	var frames: int = await _until(func() -> bool: return _is_overhead(chair))
	check(_is_overhead(chair), "the chair goes up over the head")
	check(frames / 60.0 <= OVERHEAD_WITHIN, "within a quarter of a second (%d frames)" % frames)
	check(chair.held, "and is held")
	check(chair.freeze, "by hands, not by physics")
	check(not Thing.loose.has(chair), "and cannot be grabbed again")
	await _physics(4)
	near(chair.global_basis.y.dot(Vector3.UP), 1.0, 0.01, "it sits level up there")
	var hand: Vector3 = _player.body.hand_position(0)
	check(hand.distance_to(chair.center()) < 0.75, "with the hands on it")

	# It goes where the player goes.
	Input.action_press(Controls.MOVE_RIGHT)
	var furthest: float = 0.0
	for frame: int in 50:
		await get_tree().physics_frame
		furthest = maxf(furthest, _flat(chair.global_position - _player.global_position).length())
	Input.action_release(Controls.MOVE_RIGHT)
	check(_player.global_position.x > 2.0, "the player walked off with it")
	check(furthest < 0.05, "and it stayed over their head all the way (%s m off)" % furthest)
	check(_is_overhead(chair), "still up there")

	# A tap lets go of it, and it comes to rest on the floor.
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return not chair.held)
	check(not chair.held, "a tap lets go")
	check(not _player.grabber.is_holding(), "the hands are empty")
	await _until(func() -> bool: return chair.sleeping)
	check(chair.sleeping, "it comes to rest and sleeps")
	check(_on_the_floor(chair), "on the floor, inside the room (%s)" % chair.global_position)
	check(Thing.loose.has(chair), "and can be grabbed again")


func test_lowering_and_putting_down() -> void:
	await _start()
	var cone: Thing = _put(&"cone")
	await _grab(cone)
	eq(_player.grabber.stance, Grabber.Stance.OVERHEAD, "it starts over the head")
	await _tap(Controls.GRAB)
	await _physics(8)
	eq(_player.grabber.stance, Grabber.Stance.FRONT, "GRAB again lowers it to the chest")
	check(not _is_overhead(cone), "it is no longer up there")
	check(cone.global_position.y > 0.4, "but is off the floor")
	await _tap(Controls.GRAB)
	await _physics(8)
	check(_is_overhead(cone), "and again lifts it")
	await _tap(Controls.GRAB)
	await _physics(8)
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return not cone.held)
	await _until(func() -> bool: return cone.sleeping)
	near(cone.global_basis.y.dot(Vector3.UP), 1.0, 0.02, "put down, it stands the right way up")
	var away: float = _flat(cone.global_position - _player.global_position).length()
	check(away < 1.2, "at the player's feet (%s m)" % away)


func test_a_heavy_thing_is_thrown_less_far_than_a_light_one() -> void:
	await _start()
	var far: Dictionary[StringName, float] = {}
	for id: StringName in [&"chair", &"keg"]:
		_sandbox.pool.clear()
		var thing: Thing = _put(id)
		await _grab(thing)
		far[id] = await _throw(thing)
		check(_on_the_floor(thing), "the %s lands inside the room" % thing.kind.title)
	check(far[&"chair"] > 3.0, "a chair goes a long way (%s m)" % far[&"chair"])
	check(far[&"keg"] > 0.5, "a keg goes somewhere (%s m)" % far[&"keg"])
	check(
		far[&"keg"] < far[&"chair"] * 0.7,
		"and not as far as the chair (%s against %s m)" % [far[&"keg"], far[&"chair"]]
	)


func test_what_is_too_heavy_hangs_low_and_slows_the_player() -> void:
	await _start()
	var bin: Thing = _put(&"bass_bin")
	_press(Controls.GRAB)
	await _until(func() -> bool: return bin.held)
	await _physics(20)
	eq(_player.grabber.stance, Grabber.Stance.LOW, "the bass bin is carried low")
	check(bin.global_position.y < 0.6, "near the floor")
	check(not _is_overhead(bin), "not over the head")
	await _tap(Controls.GRAB)
	await _physics(10)
	eq(_player.grabber.stance, Grabber.Stance.LOW, "and no pressing lifts it")
	Input.action_press(Controls.MOVE_RIGHT)
	await _physics(50)
	var pace: float = _player.velocity.length()
	Input.action_release(Controls.MOVE_RIGHT)
	check(pace < Player.WALK_SPEED * 0.6, "the player walks slowly under it (%s m/s)" % pace)
	check(pace > 0.5, "but walks")
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return not bin.held)
	await _physics(30)
	near(_player.burden, 0.0, 0.01, "let go of, it weighs on them no more")


func test_a_kick_and_calling_it_off() -> void:
	await _start()
	var ball: Thing = _put(&"disco_ball")
	await _grab(ball)
	await _tap(Controls.GRAB)
	await _physics(8)
	# Wind up, then think better of it.
	_press(Controls.LET_GO)
	await _physics(20)
	eq(_player.grabber.doing, Grabber.Doing.WINDING_UP, "holding LET_GO winds up")
	await _tap(Controls.GRAB)
	eq(_player.grabber.doing, Grabber.Doing.CARRYING, "GRAB calls it off")
	_release(Controls.LET_GO)
	await _physics(6)
	check(ball.held, "and the ball is still held")
	# And now for real.
	_press(Controls.LET_GO)
	await _physics(30)
	_release(Controls.LET_GO)
	await _until(func() -> bool: return not ball.held)
	await _physics(2)
	check(ball.linear_velocity.y > 1.0, "kicked, it goes up")
	check(ball.linear_velocity.z < -1.0, "and away the way the player faces")
	await _until(func() -> bool: return ball.sleeping)
	check(_on_the_floor(ball), "and comes to rest in the room")


func test_what_is_carried_does_not_go_through_a_wall() -> void:
	await _start()
	var ring: Thing = _put(&"pool_ring")
	await _grab(ring)
	# Backing into the wall behind the door, off to the side of the studio's
	# front: its doorway is an opening.
	var beside: float = PartyRoom.STUDIO_FRONT.end.x + 1.6
	_player.global_position = Vector3(beside, 0.0, PartyRoom.HALF_DEPTH - 2.0)
	Input.action_press(Controls.MOVE_BACK)
	var deepest: float = 0.0
	for frame: int in 90:
		await get_tree().physics_frame
		deepest = maxf(deepest, ring.global_position.z + ring.kind.bounds.size.z * 0.5)
	Input.action_release(Controls.MOVE_BACK)
	check(ring.held, "still carried")
	check(
		deepest < PartyRoom.HALF_DEPTH + 0.05,
		"the ring stayed this side of the wall (%s)" % deepest
	)
	check(_player.global_position.z < PartyRoom.HALF_DEPTH - 0.5, "it held the player off the wall")
	check(
		_player.global_position.z > PartyRoom.HALF_DEPTH - 1.2,
		"and they got as near as it lets them"
	)


func test_walking_into_things_shoves_them_by_their_weight() -> void:
	await _start()
	var moved: Dictionary[StringName, float] = {}
	for id: StringName in [&"chair", &"bass_bin"]:
		_sandbox.pool.clear()
		_player.global_position = PartyRoom.SPAWN_POSITION
		await _physics(3)
		var thing: Thing = _put(id, 1.0)
		await _physics(10)
		var before: Vector3 = thing.global_position
		var highest: float = 0.0
		Input.action_press(Controls.MOVE_FORWARD)
		for frame: int in 50:
			await get_tree().physics_frame
			highest = maxf(highest, _player.global_position.y)
		Input.action_release(Controls.MOVE_FORWARD)
		moved[id] = _flat(thing.global_position - before).length()
		check(highest < 0.1, "walking into the %s does not lift the player" % thing.kind.title)
	check(moved[&"chair"] > 1.0, "a chair is knocked along (%s m)" % moved[&"chair"])
	check(moved[&"bass_bin"] > 0.05, "a bass bin gives a little (%s m)" % moved[&"bass_bin"])
	check(moved[&"bass_bin"] < moved[&"chair"] * 0.5, "and much less than the chair")


func test_gravity_reaches_the_player_and_the_things_and_comes_back() -> void:
	await _start()
	_sandbox.pool.clear()
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	near(_player.get_gravity().length(), usual, 0.01, "gravity starts normal")
	var normal_fall: float = await _fall_speed()

	await _tap(Controls.GRAVITY_NEXT)
	near(Gravity.wanted, Gravity.LOW, 0.001, "the key asks for low gravity")
	check(Gravity.level > Gravity.LOW, "and it does not get there at once")
	await _until(func() -> bool: return not Gravity.is_changing())
	near(Gravity.level, Gravity.LOW, 0.001, "but it gets there")
	near(_player.get_gravity().length(), usual * Gravity.LOW, 0.01, "the player is pulled less")
	var low_fall: float = await _fall_speed()
	near(low_fall / normal_fall, Gravity.LOW, 0.05, "and a falling thing falls as much slower")
	check(_main.hud.prompt().contains("gravity: low"), "the hints say which it is")

	await _tap(Controls.GRAVITY_NEXT)
	await _until(func() -> bool: return not Gravity.is_changing())
	near(Gravity.level, Gravity.NEARLY_NONE, 0.001, "next is nearly none")
	# The player can still jump and comes down again.
	Input.action_press(Controls.JUMP)
	await _physics(4)
	Input.action_release(Controls.JUMP)
	var up: int = await _until(func() -> bool: return not _player.is_on_floor())
	check(up < TIMEOUT_FRAMES, "the player gets off the floor")
	var down: int = await _until(func() -> bool: return _player.is_on_floor())
	check(_player.is_on_floor(), "and comes down again (%d frames)" % down)

	await _tap(Controls.GRAVITY_NEXT)
	await _until(func() -> bool: return not Gravity.is_changing())
	near(Gravity.level, Gravity.NORMAL, 0.001, "and then normal again")
	near(_player.get_gravity().length(), usual, 0.01, "for the player")
	var again: float = await _fall_speed()
	near(again / normal_fall, 1.0, 0.05, "and for a falling thing")


func test_new_things_come_from_a_pool_with_a_cap() -> void:
	await _start()
	var pool: ThingPool = _sandbox.pool
	var at_start: int = pool.things.size()
	check(at_start >= 7, "the room starts with a few things in it (%d)" % at_start)
	var kinds: Dictionary[StringName, bool] = {}
	for thing: Thing in pool.things:
		kinds[thing.kind.id] = true
	check(kinds.has(&"disco_ball") and kinds.has(&"chair"), "a disco ball and a chair among them")
	check(kinds.size() >= 7, "of seven kinds or more (%d)" % kinds.size())

	await _tap(Controls.NEW_THING)
	eq(pool.things.size(), at_start + 1, "the key makes another")
	var newest: Thing = pool.things[-1]
	check(newest.global_position.y > 1.5, "it appears in the air")
	check(_flat(newest.global_position - _player.global_position).length() < 3.0, "near the player")

	pool.cap = at_start + 4
	for more: int in 30:
		_sandbox.new_thing(&"cone")
	eq(pool.things.size(), pool.cap, "there are never more than the cap")
	var made: int = pool.made
	for more: int in 10:
		_sandbox.new_thing(&"cone")
	eq(pool.made, made, "and one that left is used again, not made anew")
	eq(pool.things.size(), pool.cap, "still at the cap")
	var first: Thing = pool.things[0]
	pool.park(first)
	check(not first.is_inside_tree(), "a parked thing is out of the world")
	check(not Thing.loose.has(first), "and cannot be grabbed")


func test_putting_everything_back() -> void:
	await _start()
	var pool: ThingPool = _sandbox.pool
	var homes: Dictionary[int, Vector3] = {}
	for index: int in pool.things.size():
		homes[index] = pool.things[index].global_position
	var at_start: int = pool.things.size()
	await _physics(5)

	# Make a mess: more things, one in the hands, the rest pushed about.
	for more: int in 5:
		_sandbox.new_thing()
	for thing: Thing in pool.things:
		thing.apply_central_impulse(Vector3(3.0, 4.0, -2.0) * thing.mass)
	var chair: Thing = _put(&"chair")
	await _grab(chair)
	_sandbox.set_gravity(2)
	await _physics(40)

	await _tap(Controls.PUT_BACK)
	# Long enough for anything that was laid out inside a guest to be thrown
	# out of it.
	await _physics(8)
	eq(pool.things.size(), at_start, "only what was here at the start is here")
	check(not _player.grabber.is_holding(), "the hands are empty")
	near(Gravity.wanted, Gravity.NORMAL, 0.001, "gravity is on its way back to normal")
	var off: float = 0.0
	for index: int in pool.things.size():
		off = maxf(off, pool.things[index].global_position.distance_to(homes[index]))
	check(off < 0.05, "and every thing is where it started (%s m off)" % off)
	await _until(func() -> bool: return not Gravity.is_changing())
	near(Gravity.level, Gravity.NORMAL, 0.001, "gravity is normal")


func test_things_at_rest_sleep() -> void:
	await _start()
	var pool: ThingPool = _sandbox.pool
	await _until(
		func() -> bool:
			for thing: Thing in pool.things:
				if not thing.sleeping:
					return false
			return true
	)
	var awake: Array[String] = []
	for thing: Thing in pool.things:
		if not thing.sleeping:
			awake.append(thing.kind.title)
	check(awake.is_empty(), "everything lying about goes to sleep (awake: %s)" % [awake])
	for thing: Thing in pool.things:
		check(_on_the_floor(thing, 1.0), "the %s lies in the room" % thing.kind.title)


func test_sitting_down_empties_the_hands() -> void:
	await _start()
	var box: Thing = _put(&"pizza_box")
	await _grab(box)
	_main.sit_down()
	await _physics(3)
	check(not box.held, "what was held is let go of")
	check(not _player.grabber.is_holding(), "the hands are free for the groovebox")
	check(_player.seated, "and the player sits")
	var count: int = _sandbox.pool.things.size()
	await _tap(Controls.NEW_THING)
	eq(_sandbox.pool.things.size(), count, "seated, the keys are not the sandbox's keys")
	await _tap(Controls.GRAB)
	await _physics(10)
	check(not _player.grabber.is_holding(), "nor the hands'")
	_main.stand_up()


func test_getting_up_beside_a_thing_does_not_launch_it() -> void:
	await _start()
	_main.sit_down()
	await _physics(5)
	# A chair where the player will stand when they get up.
	var kind: ThingKind = ThingKinds.named(&"chair")
	var spot: Vector3 = _main.station.exit_spot() + Vector3(0.25, -kind.bounds.position.y, 0.0)
	var chair: Thing = _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, spot))
	await _physics(20)
	_main.stand_up()
	var fastest: float = 0.0
	for frame: int in 30:
		await get_tree().physics_frame
		fastest = maxf(fastest, chair.linear_velocity.length())
	check(fastest < 4.0, "the chair is pushed aside, not shot away (%s m/s)" % fastest)
	check(_flat(chair.global_position - spot).length() < 1.5, "and stays about")


func test_grabbing_at_nothing() -> void:
	await _start()
	_sandbox.pool.clear()
	await _physics(3)
	var rest: Vector3 = _player.body.hand_position(1)
	eq(_player.grabber.target, null, "nothing is in reach")
	_press(Controls.GRAB)
	var furthest: float = 0.0
	for frame: int in 12:
		await get_tree().physics_frame
		furthest = maxf(furthest, _player.body.hand_position(1).distance_to(rest))
	_release(Controls.GRAB)
	check(furthest > 0.7, "the arms shoot out all the same (%s m)" % furthest)
	check(not _player.grabber.is_holding(), "and hold nothing")
	await _physics(60)
	eq(_player.grabber.doing, Grabber.Doing.NOTHING, "and are back")
	check(_player.body.hand_position(1).distance_to(rest) < 0.3, "by the player's side")


func test_what_is_held_knocks_loose_things_aside() -> void:
	await _start()
	_sandbox.pool.clear()
	await _physics(3)
	# A beach ball on a keg, just where a thing lowered to the chest will be.
	var keg: Thing = _put(&"keg", 1.05)
	var ball_kind: ThingKind = ThingKinds.named(&"beach_ball")
	var on_top: Vector3 = keg.global_position + Vector3(0.0, 0.68, 0.0)
	var ball: Thing = _sandbox.pool.take(ball_kind, Transform3D(Basis.IDENTITY, on_top))
	# A chair falling on the player's head, to hold.
	var chair_kind: ThingKind = ThingKinds.named(&"chair")
	var chair: Thing = _sandbox.pool.take(
		chair_kind, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.0, 0.0) + _player.global_position)
	)
	await _until(func() -> bool: return ball.sleeping and keg.sleeping)
	var before: Vector3 = ball.global_position
	_press(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.is_holding())
	_release(Controls.GRAB)
	near(ball.global_position.distance_to(before), 0.0, 0.02, "the ball has not been touched yet")
	eq(_player.grabber.held, chair, "the chair that fell on the player's head is the nearest")
	await _physics(12)
	await _tap(Controls.GRAB)
	await _physics(30)
	check(ball.global_position.distance_to(before) > 0.2, "lowered into the ball, it knocks it off")
	check(chair.held, "and is still held")


func test_a_thing_beside_a_player_who_stands_still_sleeps() -> void:
	await _start()
	_sandbox.pool.clear()
	await _physics(3)
	var chair: Thing = _put(&"chair", 0.6)
	await _until(func() -> bool: return chair.sleeping)
	check(chair.sleeping, "a chair touching the player goes to sleep")
	var near: float = _flat(chair.global_position - _player.global_position).length()
	check(near < 0.75, "and it does touch them (%s m)" % near)


func test_nobody_stands_on_a_ball() -> void:
	await _start()
	_sandbox.pool.clear()
	await _physics(3)
	var ball: Thing = _put(&"disco_ball", 1.5)
	var bin: Thing = _put(&"bass_bin", 3.0)
	await _physics(20)
	var before: Vector3 = ball.global_position
	_player.global_position = ball.global_position + Vector3(0.05, 0.4, 0.03)
	await _physics(180)
	check(_player.global_position.y < 0.1, "the player slides off a disco ball")
	check(_flat(ball.global_position - before).length() > 0.3, "which rolls out from under them")
	_player.global_position = bin.global_position + Vector3(0.0, 0.5, 0.0)
	await _physics(120)
	near(_player.global_position.y, 0.8, 0.05, "but a bass bin is something to stand on")
	check(_player.is_on_floor(), "firmly")


# --- helpers ---


## The game with a short loop playing, as in test_prototype.gd.
func _start() -> void:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	# A crowd that is the same every time: these tests throw things across
	# the room. This one used to stand on a thing's starting place.
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_player = _main.player
	_sandbox = _main.sandbox
	await get_tree().process_frame
	await get_tree().physics_frame


## A thing of that kind standing on the floor in front of the player.
func _put(id: StringName, ahead: float = 1.1) -> Thing:
	var kind: ThingKind = ThingKinds.named(id)
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * ahead
	at.y = -kind.bounds.position.y + 0.01
	return _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))


## Grab a thing and wait until it is where it is carried.
func _grab(thing: Thing) -> void:
	await _physics(2)
	_press(Controls.GRAB)
	await _until(func() -> bool: return thing.held)
	_release(Controls.GRAB)
	check(thing.held, "the %s is grabbed" % thing.kind.title)
	await _physics(12)


## Wind up for most of a second and throw. Returns how far from the player
## the thing came to rest.
func _throw(thing: Thing) -> float:
	_press(Controls.LET_GO)
	await _physics(50)
	_release(Controls.LET_GO)
	await _until(func() -> bool: return not thing.held)
	await _physics(10)
	await _until(func() -> bool: return thing.sleeping)
	return _flat(thing.global_position - _player.global_position).length()


## How fast a thing let go of in the air is falling a third of a second
## later.
func _fall_speed() -> float:
	var kind: ThingKind = ThingKinds.named(&"keg")
	var place: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-6.0, 4.0, 0.0))
	var keg: Thing = _sandbox.pool.take(kind, place)
	await _physics(20)
	var speed: float = -keg.linear_velocity.y
	_sandbox.pool.park(keg)
	return speed


func _is_overhead(thing: Thing) -> bool:
	var under: float = thing.global_position.y + thing.kind.bounds.position.y
	var head: float = _player.global_position.y + _player.body.crown().y
	var off: float = _flat(thing.global_position - _player.global_position).length()
	return thing.held and under > head - 0.05 and off < 0.1


## Lying on the floor, wherever it is (the dance floor, the stand or a
## ramp), or on something no higher than `height`.
func _on_the_floor(thing: Thing, height: float = 0.0) -> bool:
	var at: Vector3 = thing.global_position
	var floor_y: float = PartyRoom.ground(at.x, at.z)
	var top: float = maxf(height, thing.kind.radius) + 0.05
	return (
		at.y > floor_y
		and at.y < floor_y + top
		and absf(at.x) < PartyRoom.HALF_WIDTH
		and absf(at.z) < PartyRoom.HALF_DEPTH
	)


func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)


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
