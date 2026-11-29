extends TestCase
## Everything together: the guests in the physical world (hit by things,
## carried, thrown), the low-gravity moment for the player, the guests and
## the things at once, the sandbox's keys for it and for the next song, and
## the seams between the packages. All in the game itself, with a fixed
## crowd, waiting for things to happen and never counting on when.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 1200
const SONGS: String = "res://.shots/tests/next_songs"
## A place on the dance floor, towards its side, where no guest and no
## thing starts (crowd seed 3; since iteration 9's package D, clear of the
## stars' platforms and their crowds).
const SPOT: Vector3 = Vector3(15.0, 0.0, 2.0)

var _main: Node3D
var _player: Player
var _sandbox: Sandbox
var _crowd: Crowd


func test_things_never_start_inside_a_guest() -> void:
	# Crowds that used to stand on a thing's starting place.
	for crowd_seed: int in [31, 52, 10]:
		await _start(crowd_seed)
		var places: Array[Vector3] = []
		for thing: Thing in _sandbox.pool.things:
			places.append(thing.global_position)
			for alien: Alien in _crowd.aliens:
				var gap: float = _flat(alien.home - thing.global_position).length() - alien.radius
				if thing.global_position.y < 0.7:
					check(
						gap > 0.1,
						"crowd %d: the %s starts clear of a guest" % [crowd_seed, thing.kind.title]
					)
		await _physics(25)
		var moved: float = 0.0
		for index: int in places.size():
			var thing: Thing = _sandbox.pool.things[index]
			moved = maxf(moved, _flat(thing.global_position - places[index]).length())
		check(
			moved < 0.03,
			"crowd %d: and nothing is pushed out of anybody (%s m)" % [crowd_seed, moved]
		)
		_main.free()


func test_a_thrown_chair_knocks_an_alien_over_and_it_gets_up_and_goes_back() -> void:
	await _start()
	var alien: Alien = _stand_in(SPOT, 12.0)
	check(alien.at_home(), "it starts on its spot, dancing")
	var chair: Thing = _fly_at(alien, &"chair", 6.8)
	await _until(func() -> bool: return alien.mode == Alien.Mode.LOOSE)
	eq(alien.mode, Alien.Mode.LOOSE, "a thrown chair knocks it off its feet")
	check(not alien.body.freeze, "it is a rigid body now")
	var furthest: float = 0.0
	var lowest: float = 1.0
	var frames: int = 0
	while alien.mode == Alien.Mode.LOOSE and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
		furthest = maxf(furthest, alien.strayed())
		lowest = minf(lowest, alien.global_basis.y.y)
	check(furthest > 0.4, "it is knocked away (%s m)" % furthest)
	check(lowest < 0.5, "and over (%s)" % lowest)
	check(alien.mode != Alien.Mode.LOOSE, "it does not lie there for ever")
	await _until(func() -> bool: return alien.at_home())
	check(alien.at_home(), "it gets up and goes back to its spot")
	near(alien.global_basis.y.y, 1.0, 0.001, "upright")
	# In a crowd bigger than the bodies go round, nobody near needs one.
	check(alien.body == null or alien.body.freeze, "a pillar again, or its body handed back")
	near(alien.dance.amount, 1.0, 0.001, "and dancing")
	check(_in_the_room(chair.global_position), "the chair stays in the room")


func test_a_beach_ball_makes_it_flinch_and_a_keg_on_the_head_flattens_it() -> void:
	await _start()
	var alien: Alien = _stand_in(SPOT, 12.0)
	_fly_at(alien, &"beach_ball", 9.0)
	var flinched: bool = false
	var stayed: bool = true
	for frame: int in 90:
		await get_tree().physics_frame
		flinched = flinched or alien.pose.lids >= 1.0
		stayed = stayed and alien.mode == Alien.Mode.OWN
	check(flinched, "a beach ball makes it flinch")
	check(stayed, "and does not knock it over")

	var keg: Thing = _drop_on(alien, &"keg")
	await _until(func() -> bool: return alien.flat_for > 0.0)
	check(alien.flat_for > 0.0, "a keg on the head flattens it")
	eq(alien.mode, Alien.Mode.OWN, "where it stands")
	await _physics(12)
	check(
		alien.crown().y < alien.tall * 0.75,
		"it is squashed (%s of %s)" % [alien.crown().y, alien.tall]
	)
	await _until(func() -> bool: return alien.flat_for <= 0.0 and alien.at_home())
	check(alien.at_home(), "and it pops up again on its spot")
	await _until(func() -> bool: return alien.crown().y > alien.tall * 0.8)
	check(alien.crown().y > alien.tall * 0.8, "as tall as it was")
	await _until(func() -> bool: return keg.sleeping)
	check(keg.sleeping, "and the keg comes to rest")
	check(_in_the_room(keg.global_position), "in the room")


func test_a_far_alien_in_a_big_crowd_is_hit_too() -> void:
	await _start(7, 60)
	await _until(func() -> bool: return _crowd.bodies_lent() > 0)
	check(_crowd.bodies_lent() <= Crowd.BODIES, "only the guests near the player have bodies")
	# Somebody far from the player, with room around it for a chair to fly.
	var far: Alien = null
	var room: float = 0.0
	for alien: Alien in _crowd.aliens:
		if alien.body != null or alien.weight > 18.0 or alien.home.z > 0.0 or alien.home.z < -6.0:
			continue
		var nearest: float = 100.0
		for other: Alien in _crowd.aliens:
			if other != alien:
				nearest = minf(nearest, other.home.distance_to(alien.home))
		if nearest > room:
			room = nearest
			far = alien
	check(far != null, "there is somebody without one at the far end")
	_fly_at(far, &"chair", 6.8, 1.0)
	await _until(func() -> bool: return far.mode == Alien.Mode.LOOSE)
	eq(far.mode, Alien.Mode.LOOSE, "a chair thrown at one of them knocks it over all the same")
	await _until(func() -> bool: return far.at_home())
	check(far.at_home(), "and it gets up and goes back")
	await _until(func() -> bool: return far.body == null)
	check(far.body == null, "and gives its body back when nothing is near it any more")


func test_an_alien_is_grabbed_carried_thrown_and_goes_back() -> void:
	await _start()
	_sandbox.pool.clear()
	var spot: Vector3 = _player.global_position + Vector3(0.0, 0.0, -1.2)
	var alien: Alien = _stand_in(spot, 8.0)
	await _until(func() -> bool: return _player.grabber.target == alien.body)
	eq(_player.grabber.target, alien.body as Thing, "the alien in front is what would be grabbed")
	await _until(func() -> bool: return _main.hud.prompt().contains("grab the alien"))
	check(_main.hud.prompt().contains("grab the alien"), "and the hints say so")
	await _until(func() -> bool: return alien.eyed)
	check(alien.eyed, "it knows")
	_press(Controls.GRAB)
	await _until(func() -> bool: return alien.mode == Alien.Mode.HELD)
	_release(Controls.GRAB)
	eq(alien.mode, Alien.Mode.HELD, "the alien is grabbed")
	await _physics(15)
	var head: float = _player.global_position.y + _player.body.crown().y
	check(alien.global_position.y > head - 0.05, "and carried over the head")
	Input.action_press(Controls.MOVE_RIGHT)
	var off: float = 0.0
	for frame: int in 40:
		await get_tree().physics_frame
		# The hands carry the alien's body, moved with the player every
		# physics frame. The alien is drawn where its body is, put there once
		# a drawn frame after every physics frame of it: on a busy machine,
		# with several physics frames to a drawn one, it is a step or two
		# behind between them, which is never drawn.
		off = maxf(off, _flat(alien.body.global_position - _player.global_position).length())
	Input.action_release(Controls.MOVE_RIGHT)
	check(_player.global_position.x > 0.5, "the player walks off with it")
	check(off < 0.2, "and it goes along (%s m off)" % off)
	var still: Callable = func() -> bool: return _flat(_player.velocity).length() < 0.01
	await _until(still)
	await get_tree().process_frame
	await get_tree().process_frame
	var drawn: float = alien.global_position.distance_to(alien.body.global_position)
	check(drawn < 0.01, "and is drawn where its body is (%s m off)" % drawn)
	near(alien.dance.amount, 1.0, 0.001, "still dancing up there")

	_press(Controls.LET_GO)
	await _physics(45)
	_release(Controls.LET_GO)
	await _until(func() -> bool: return alien.mode != Alien.Mode.HELD)
	eq(alien.mode, Alien.Mode.LOOSE, "thrown, it flies as a body")
	check(not _player.grabber.is_holding(), "the hands are empty")
	var furthest: float = 0.0
	var frames: int = 0
	while not alien.at_home() and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
		furthest = maxf(furthest, _flat(alien.global_position - _player.global_position).length())
	check(furthest > 1.0, "away from the player (%s m)" % furthest)
	check(alien.at_home(), "and it lands, gets up and walks back to its spot")
	near(alien.global_basis.y.y, 1.0, 0.001, "upright")


func test_lift_off_lifts_everybody_and_everything_and_brings_them_back() -> void:
	# A crowd small enough that every guest is near, built and run as itself:
	# far ones float on the graphics card (`test_the_far_crowd.gd`).
	await _start(3, NearAndFar.NEAR_MOST - 8)
	# In the hall, where the party is (the lobby keeps its weight), with the
	# things that lie about where the player comes in put away: the player
	# grabs one thing up there, the one that floats by.
	_player.stand(Vector3(0.0, 0.0, Playground.HALL_END - 3.0))
	await _physics(5)
	for lying: Thing in _sandbox.pool.things.duplicate():
		if lying.global_position.distance_to(_player.global_position) < 6.0:
			_sandbox.pool.park(lying)
	var chair: Thing = _put(&"chair", 2.5)
	var things: Array[Thing] = _sandbox.pool.things.duplicate()
	var pushes: Array[int] = [0]
	var count_push: Callable = func(_strength: float) -> void: pushes[0] += 1
	Liftoff.pushed.connect(count_push)
	# (In the god mode panel since iteration 12, beside its key.)
	eq(_main.god.says(&"liftoff"), "Lift off: OFF  [L]", "the panel names the key")
	await _tap(Controls.LIFT_OFF)
	check(Liftoff.active, "the key starts the moment")
	await _until(func() -> bool: return Liftoff.up)
	check(Liftoff.up, "it lifts off on a kick")
	near(Gravity.level, 0.0, 0.001, "the world has no weight")
	check(_main.god.says(&"liftoff").contains("come down ("), "and the panel says how to end it")
	check(_main.god.says(&"liftoff").contains("bars left)"), "and how long it still lasts")
	eq(
		_main.god.says(&"gravity").get_slice("  ", 0),
		"Gravity: none",
		"the gravity is the moment's"
	)

	# Everybody up, and nobody out of the room.
	var everybody_up: Callable = func() -> bool:
		if _player.global_position.y < 0.7 or chair.global_position.y < 0.9:
			return false
		for alien: Alien in _crowd.aliens:
			if _lifted(alien) and alien.global_position.y < 0.3:
				return false
		return true
	var outside: Array[String] = []
	var frames: int = 0
	while not everybody_up.call() and frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
		_note_whoever_left(things, outside)
	check(_player.global_position.y > 0.7, "the player floats (%s)" % _player.global_position.y)
	check(chair.global_position.y > 0.9, "a chair floats (%s)" % chair.global_position.y)
	for alien: Alien in _crowd.aliens:
		if not _lifted(alien):
			check(alien.on_its_feet(), "a guest in the lobby keeps its weight")
			continue
		check(alien.global_position.y > 0.3, "an alien floats (%s)" % alien.global_position.y)
		check(alien.airborne, "with nothing under its feet")

	# The player still moves about up there, and grabs what floats by.
	var from: Vector3 = _player.global_position
	Input.action_press(Controls.MOVE_LEFT)
	for frame: int in 50:
		await get_tree().physics_frame
		_note_whoever_left(things, outside)
	Input.action_release(Controls.MOVE_LEFT)
	check(_player.global_position.x < from.x - 0.5, "the player swims about")
	check(not _player.is_on_floor(), "without coming down")
	var facing: Basis = _player.body.global_transform.basis
	var cone: Thing = _sandbox.pool.take(
		ThingKinds.named(&"cone"),
		Transform3D(Basis.IDENTITY, _player.global_position - facing.z * 1.0 + Vector3.UP * 0.8)
	)
	things.append(cone)
	_press(Controls.GRAB)
	await _until(func() -> bool: return cone.held)
	_release(Controls.GRAB)
	check(cone.held, "and grabs a thing in mid air")
	for frame: int in 120:
		await get_tree().physics_frame
		_note_whoever_left(things, outside)
	check(pushes[0] > 0, "the kick pushes everything while it is up (%d pushes)" % pushes[0])
	check(_player.global_position.y > 0.4, "the player is still up after two seconds")

	# Down again.
	await _tap(Controls.LIFT_OFF)
	check(not Liftoff.active, "the key again ends it")
	await _tap(Controls.LET_GO)
	var everybody_down: Callable = func() -> bool:
		if not _player.is_on_floor():
			return false
		for alien: Alien in _crowd.aliens:
			if not alien.at_home():
				return false
		for thing: Thing in things:
			if not thing.sleeping:
				return false
		return true
	frames = 0
	while not everybody_down.call() and frames < TIMEOUT_FRAMES * 2:
		await get_tree().physics_frame
		frames += 1
		_note_whoever_left(things, outside)
	near(Gravity.level, Gravity.NORMAL, 0.001, "gravity is back")
	check(_player.is_on_floor(), "the player lands")
	for alien: Alien in _crowd.aliens:
		check(alien.at_home(), "an alien lands and is back on its spot, dancing")
		near(alien.global_basis.y.y, 1.0, 0.001, "upright")
	for thing: Thing in things:
		check(thing.sleeping, "the %s comes to rest" % _where(thing))
		var at: Vector3 = thing.global_position
		# On the floor, the stand or a ramp, or on something on them (up to a
		# rail at the stand's edge, where the floor under it drops away).
		check(
			at.y < _highest_floor(at) + 1.6,
			"on the floor or on something (%s at %s)" % [_where(thing), at]
		)
	check(outside.is_empty(), "and nobody and nothing ever left the room (%s)" % [outside])
	Liftoff.pushed.disconnect(count_push)


func test_the_moment_ends_by_itself_after_its_bars_and_from_code() -> void:
	await _start()
	_sandbox.set_gravity(1)
	await _until(func() -> bool: return not Gravity.is_changing())
	# Half a bar of a song at 120: a second.
	Liftoff.start(0.5)
	check(Liftoff.active, "one call starts it")
	await _until(func() -> bool: return Liftoff.up)
	await _tap(Controls.GRAVITY_NEXT)
	near(Gravity.wanted, 0.0, 0.001, "the gravity key leaves it alone meanwhile")
	var frames: int = await _until(func() -> bool: return not Liftoff.active)
	check(not Liftoff.active, "and it ends by itself")
	check(frames > 30 and frames < 200, "after its bars (%d frames)" % frames)
	near(Gravity.wanted, Gravity.LOW, 0.001, "gravity goes back to what it was before")
	await _tap(Controls.PUT_BACK)
	near(Gravity.wanted, Gravity.NORMAL, 0.001, "putting everything back makes it normal")
	Liftoff.start()
	await _until(func() -> bool: return Liftoff.up)
	await _tap(Controls.PUT_BACK)
	check(not Liftoff.up, "and ends a moment at once")
	for alien: Alien in _crowd.aliens:
		check(alien.at_home(), "with everybody on their spot")


func test_the_next_song_key_goes_round_the_songs() -> void:
	for title: String in ["Next A", "Next B", "Next C"]:
		var song: Song = Song.new()
		song.name = title
		song.tracks[0].put(Note.new(0))
		eq(song.save_file(SONGS.path_join(Song.file_name(title) + ".json")), OK, "a song to find")
	await _start()
	_sandbox.songs.shipped_dir = SONGS
	_sandbox.songs.factory_dir = SONGS.path_join("none")
	_sandbox.songs.own_dir = SONGS.path_join("none")
	eq(_main.god.says(&"song.next"), "Next song:   [N]", "the panel names the key")
	var heard: Array[String] = []
	for press: int in 4:
		await _tap(Controls.NEXT_SONG)
		heard.append(Music.song.name)
		check(Music.playing, "the loop goes on playing")
	eq(
		heard,
		["Next A", "Next B", "Next C", "Next A"] as Array[String],
		"in order, and round again"
	)
	_main.sit_down()
	await _physics(3)
	await _tap(Controls.NEXT_SONG)
	eq(Music.song.name, "Next A", "seated, the key is not the sandbox's")
	await _tap(Controls.LIFT_OFF)
	check(not Liftoff.active, "nor is the other one")
	_main.stand_up()


func test_a_flying_keg_knocks_the_player_along_and_a_beach_ball_does_not() -> void:
	await _start()
	_sandbox.pool.clear()
	await _physics(3)
	var from: Vector3 = _player.global_position
	var side: Vector3 = from + Vector3(2.2, 0.8, 0.0)
	_sandbox.pool.take(
		ThingKinds.named(&"beach_ball"), Transform3D(Basis.IDENTITY, side), Vector3(-9.0, 0.5, 0.0)
	)
	await _physics(60)
	check(_flat(_player.global_position - from).length() < 0.03, "a beach ball does not move them")
	_sandbox.pool.take(
		ThingKinds.named(&"keg"), Transform3D(Basis.IDENTITY, side), Vector3(-5.5, 1.0, 0.0)
	)
	var furthest: float = 0.0
	for frame: int in 80:
		await get_tree().physics_frame
		furthest = minf(furthest, _player.global_position.x - from.x)
	check(furthest < -0.15, "a keg knocks them along (%s m)" % furthest)
	check(furthest > -2.5, "a step or two, not across the room")
	await _until(func() -> bool: return _player.is_on_floor() and _player.velocity.length() < 0.1)
	check(_in_the_room(_player.global_position), "and they stay in the room")


func test_a_thing_left_leaning_on_an_alien_comes_to_rest() -> void:
	await _start()
	var alien: Alien = _stand_in(SPOT, 12.0)
	# A chair set down on its head, and one against its side.
	var kind: ThingKind = ThingKinds.named(&"chair")
	var over: Vector3 = alien.global_position + Vector3(0.05, alien.tall + 0.5, 0.0)
	var hooked: Thing = _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, over))
	var beside: Vector3 = alien.global_position + Vector3(alien.radius + 0.2, 0.5, 0.1)
	var leaning: Thing = _sandbox.pool.take(kind, Transform3D(Basis(Vector3.BACK, 0.5), beside))
	await _until(func() -> bool: return hooked.sleeping and leaning.sleeping and alien.at_home())
	check(hooked.sleeping, "a chair that came down on a guest goes to sleep")
	check(leaning.sleeping, "and one that leans on it")
	check(alien.at_home(), "and the guest dances on")


func test_the_player_turns_see_through_when_the_camera_is_pushed_into_them() -> void:
	await _start()
	near(_player.body.fade, 1.0, 0.001, "in the open the player is all there")
	# Their back to the wall: the camera has nowhere to go but their head.
	var beside: float = Playground.STUDIO_FRONT.end.x + 1.6
	_player.global_position = Vector3(beside, 0.0, Playground.HALL_END - 0.45)
	await _until(func() -> bool: return _player.body.fade < 0.6)
	check(_player.body.fade < 0.6, "against a wall they turn see-through (%s)" % _player.body.fade)
	_player.global_position = Playground.SPAWN_POSITION
	await _until(func() -> bool: return _player.body.fade >= 1.0)
	near(_player.body.fade, 1.0, 0.001, "and are all there again away from it")


func test_the_fingers_wear_the_player_s_colours() -> void:
	var design: CreatureRecipe = PlayerBody.design()
	eq(GearHands.SKIN, design.skin, "the hands at the instruments are the player's skin")
	eq(GearHands.SHOE, design.color_of(design.foot_paint), "and the feet the player's shoes")


# --- helpers ---


## The game with a short loop playing and a small crowd that is the same
## every time.
func _start(crowd_seed: int = 3, guests: int = Crowd.COUNT) -> void:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = crowd_seed
	add_child(_main)
	_player = _main.player
	_sandbox = _main.sandbox
	_crowd = _main.room.crowd
	if guests != Crowd.COUNT:
		_crowd.populate(guests, crowd_seed)
		_sandbox.put_back()
	await get_tree().process_frame
	await get_tree().physics_frame


## One of the crowd, of about that weight, put on a spot of its own.
func _stand_in(spot: Vector3, weight: float) -> Alien:
	var chosen: Alien = _crowd.aliens[0]
	for alien: Alien in _crowd.aliens:
		if absf(alien.weight - weight) < absf(chosen.weight - weight):
			chosen = alien
	_crowd.move(chosen, spot, 0.0)
	return chosen


## A thing in the air beside an alien, flying at it: towards the door, or
## with `side` 1 away from it.
func _fly_at(alien: Alien, id: StringName, speed: float, side: float = -1.0) -> Thing:
	var from: Vector3 = alien.global_position + Vector3(0.0, alien.tall * 0.6 + 0.2, side * 1.8)
	return _sandbox.pool.take(
		ThingKinds.named(id), Transform3D(Basis.IDENTITY, from), Vector3(0.0, 1.0, -side * speed)
	)


func _drop_on(alien: Alien, id: StringName) -> Thing:
	var over: Vector3 = alien.global_position + Vector3(0.0, alien.tall + 1.5, 0.0)
	return _sandbox.pool.take(ThingKinds.named(id), Transform3D(Basis.IDENTITY, over))


## A thing of that kind standing on the floor in front of the player.
func _put(id: StringName, ahead: float = 1.1) -> Thing:
	var kind: ThingKind = ThingKinds.named(id)
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * ahead
	at.y = -kind.bounds.position.y + 0.01
	return _sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))


## The highest the floor is within a metre of a point: the stand, if it is
## beside it.
func _highest_floor(at: Vector3) -> float:
	var highest: float = 0.0
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			highest = maxf(highest, PartyRoom.ground(at.x + x, at.z + z))
	return highest


## Whether the low-gravity moment lifts an alien: in the hall, not the lobby.
func _lifted(alien: Alien) -> bool:
	return Liftoff.lifts(alien.home + Vector3.UP)


## Inside the hall or the lobby, and not inside the stand or a ramp.
func _in_the_room(at: Vector3) -> bool:
	var level: Vector3 = Vector3(at.x, maxf(at.y, 0.0), at.z)
	return PartyRoom.indoors(level) and at.y > PartyRoom.ground(at.x, at.z) - 0.05


## Whoever is outside the room right now is written down, once, with where
## and when.
func _note_whoever_left(things: Array[Thing], outside: Array[String]) -> void:
	if not _in_the_room(_player.global_position) and not outside.has("the player"):
		outside.append("the player")
	for alien: Alien in _crowd.aliens:
		var middle: Vector3 = alien.global_transform * Vector3(0.0, alien.tall * 0.5, 0.0)
		if not _in_the_room(middle) and outside.size() < 4:
			outside.append("an alien at %s" % middle)
	for thing: Thing in things:
		if thing.is_inside_tree() and not _in_the_room(thing.global_position):
			var noted: bool = false
			for line: String in outside:
				noted = noted or line.begins_with(thing.kind.title + " ")
			if not noted:
				outside.append(_where(thing))


## A thing, where it is, how fast it goes and since when, for a message.
func _where(thing: Thing) -> String:
	return (
		"%s at %s going %s, frame %d"
		% [
			thing.kind.title,
			thing.global_position,
			thing.linear_velocity,
			Engine.get_physics_frames()
		]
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
