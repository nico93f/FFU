extends TestCase
## Iteration 9, package D: the star spots. A guest the player drops or throws
## onto a star's platform is that spot's star: it stays there, faces its
## audience and shows off with more figures than it had (or, as the dice
## say, takes it easy), and it is never danced by the graphics card. A
## second one put there bumps it off; grabbed and thrown into the crowd it
## walks home; H leaves it; the low-gravity moment brings it back down on
## its spot. The crowd packs round the platforms, facing them, and looks up
## at their stars. All in the game itself, with a fixed crowd.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 1200
const CROWD_SEED: int = 3
## The right-hand platform out in the hall, and the right-hand spot at the
## stand's front (`PartyRoom.star_spots`).
const HALL: int = 3
const FRONT: int = 1
## A place on the open floor near the back of the hall, clear of the
## platforms' crowds.
const OPEN: Vector3 = Vector3(0.0, 0.0, 6.0)

var _main: Node3D
var _player: Player
var _sandbox: Sandbox
var _crowd: Crowd
var _stars: StarSpots


func test_a_guest_dropped_on_a_platform_is_its_star_and_shows_off() -> void:
	await _start()
	var spot: StarSpot = _stars.spots[HALL]
	var alien: Alien = _pick(6.0, spot)
	var own: DanceStyle = alien.style
	var own_home: Vector3 = alien.home
	await _grab(alien)
	check(alien.mode == Alien.Mode.HELD, "the player has a guest over their head")
	# Up to the platform from the studio's side, and let go beside it: it is
	# tossed up onto it.
	var by: Vector3 = Vector3(spot.at.x, 0.0, spot.at.z + spot.radius + Player.RADIUS + 0.12)
	_player.stand(by)
	_aim(0.0)
	await _physics(20)
	await _tap(Controls.LET_GO)
	var caught: Callable = func() -> bool: return _stars.star_on(HALL) == alien
	check(await _until(caught), "dropped by the platform, it lands on it: its star")
	var to_player: float = GuestFloor.facing(spot.at, _crowd.to_local(_player.global_position))
	check(
		absf(angle_difference(alien.home_yaw, to_player)) < 0.35, "turned to whoever put it there"
	)
	check(await _until(func() -> bool: return alien.at_home()), "it gets up there")
	_check_up_on(alien, spot)
	near(alien.home.y, spot.at.y, 0.001, "its home for now")
	check(alien.dance.style == alien.star, "it dances as a star")
	_check_star_style(alien, own)

	# The camera far away, at the other end of the hall: a guest by the
	# platform goes to the graphics card, the star never.
	var neighbour: Alien = _neighbour_of(spot)
	_player.stand(Vector3(-15.0, 0.0, -12.0))
	_aim(PI)
	var gone: Callable = func() -> bool: return not neighbour.built
	check(await _until(gone), "a guest by the platform is danced by the card")
	check(alien.built, "the star dances as itself")
	check(_crowd.split.running.has(alien), "and is run")
	check(_stars.star_on(HALL) == alien and alien.at_home(), "still up there")
	check(alien.home.distance_to(own_home) > 1.0, "its own spot not its home meanwhile")


func test_a_throw_from_the_floor_lands_on_a_platform() -> void:
	await _start()
	var spot: StarSpot = _stars.spots[HALL]
	var alien: Alien = _pick(5.0, spot)
	await _grab(alien)
	# Three metres off, over the heads of its crowd: wound up and thrown.
	var from: Vector3 = Vector3(spot.at.x, 0.0, spot.at.z + 3.4)
	_player.stand(from)
	_aim(0.0)
	await _physics(20)
	_press(Controls.LET_GO)
	await _physics(24)
	_release(Controls.LET_GO)
	var caught: Callable = func() -> bool: return _stars.star_on(HALL) == alien
	check(await _until(caught), "thrown at the platform, it lands on it")
	check(await _until(func() -> bool: return alien.at_home()), "and gets up there")
	_check_up_on(alien, spot)


func test_a_calm_star_now_and_then() -> void:
	await _start()
	var alien: Alien = _pick(8.0, _stars.spots[FRONT])
	var own: DanceStyle = alien.style
	var calm: int = 0
	var tries: int = 200
	for attempt: int in tries:
		_stars.put(alien, FRONT if attempt % 2 == 0 else HALL)
		calm += 1 if alien.star.skill == DanceStyle.Skill.PLAIN else 0
		_check_star_style(alien, own, false)
	var share: float = float(calm) / tries
	check(
		absf(share - StarSpots.CALM_CHANCE) < 0.1,
		"as often as the dice say it takes it easy (%.2f)" % share
	)
	_stars.put(alien, FRONT, true)
	eq(alien.star.skill, DanceStyle.Skill.PLAIN, "told to, it takes it easy")
	eq(alien.star.moves, 1, "one figure")
	eq(alien.star.accent, DanceStyle.Accent.NONE, "no accent")
	check(alien.star.groove_size < own.groove_size, "smaller than it dances in the crowd")
	_stars.put(alien, FRONT, false)
	eq(alien.star.skill, DanceStyle.Skill.STAR, "told not to, it shows off")


func test_a_second_star_bumps_the_first_off_and_it_walks_home() -> void:
	await _start()
	var spot: StarSpot = _stars.spots[FRONT]
	_player.stand(Vector3(spot.at.x, Playground.STAND_HEIGHT, Playground.STAND_FRONT - 0.5))
	var first: Alien = _pick(7.0, spot)
	var own_home: Vector3 = first.home
	_stars.put(first, FRONT, false)
	check(await _until(func() -> bool: return first.at_home()), "the first star stands on the spot")
	var second: Alien = _pick(9.0, spot, [first])
	_stars.put(second, FRONT)
	eq(_stars.star_on(FRONT), second, "the second is the star now")
	check(first.star == null, "the first is no star any more")
	near(first.home.distance_to(own_home), 0.0, 0.001, "its own spot is its home again")
	eq(first.dance.style, first.style, "and it dances its own dance")
	check(await _until(func() -> bool: return first.mode == Alien.Mode.LOOSE), "flung off")
	var off: Callable = func() -> bool: return spot.across(first.position) > spot.radius + 0.5
	check(await _until(off), "off the platform")
	check(await _until(func() -> bool: return first.at_home(), 3), "it gets up and walks home")
	check(_stars.star_on(FRONT) == second, "the second stays")


func test_a_star_grabbed_and_thrown_into_the_crowd_walks_home() -> void:
	await _start()
	var spot: StarSpot = _stars.spots[HALL]
	var alien: Alien = _pick(5.0, spot)
	var own_home: Vector3 = alien.home
	_player.stand(Vector3(spot.at.x, 0.0, spot.at.z + spot.radius + Player.RADIUS + 0.12))
	_aim(0.0)
	_stars.put(alien, HALL, false)
	check(await _until(func() -> bool: return alien.body != null), "the star near the player")
	check(await _until(func() -> bool: return alien.at_home()), "dancing up there")
	await _physics(10)
	# Up on its platform, over the player's head: a jump, and a grab at the
	# top of it.
	_press(Controls.JUMP)
	await _physics(12)
	_press(Controls.GRAB)
	await _physics(2)
	_release(Controls.GRAB)
	_release(Controls.JUMP)
	check(
		await _until(func() -> bool: return alien.mode == Alien.Mode.HELD), "grabbed off its spot"
	)
	eq(_stars.star_on(HALL), alien, "a star still, in the player's hands")
	# Turned round, and thrown out over the crowd towards the door.
	_aim(PI)
	_player.body.rotation.y = PI
	await _physics(20)
	_press(Controls.LET_GO)
	await _physics(24)
	_release(Controls.LET_GO)
	var off: Callable = func() -> bool: return _stars.star_on(HALL) == null
	check(await _until(off), "thrown off its spot, it is a star no more")
	check(alien.star == null, "it dances its own dance")
	near(alien.home.distance_to(own_home), 0.0, 0.001, "its own spot is its home again")
	check(await _until(func() -> bool: return alien.at_home(), 3), "it walks home")


func test_h_leaves_the_stars_where_they_are() -> void:
	await _start()
	var put: Array[Alien] = []
	for index: int in _stars.spots.size():
		var alien: Alien = _pick(6.0 + index, _stars.spots[index], put)
		_stars.put(alien, index)
		put.append(alien)
	var drop: Vector3 = _player.global_position + Vector3(0.0, 2.0, -2.0)
	var invited: Alien = _crowd.invite(_crowd.to_local(drop))
	_stars.put(invited, 0)
	put[0] = invited
	await _physics(30)
	_sandbox.put_back()
	await _physics(10)
	for index: int in _stars.spots.size():
		var spot: StarSpot = _stars.spots[index]
		eq(_stars.star_on(index), put[index], "the star of spot %d stays its star" % index)
		check(spot.across(put[index].position) < 0.05, "on its spot")
		near(put[index].position.y, spot.at.y, 0.01, "up on it")
	check(is_instance_valid(invited) and _crowd.aliens.has(invited), "a star asked in stays too")


func test_the_low_gravity_moment_brings_the_stars_back_down_on_their_spots() -> void:
	await _start()
	var spot: StarSpot = _stars.spots[HALL]
	_player.stand(Vector3(spot.at.x + 2.5, 0.0, spot.at.z + 3.0))
	var alien: Alien = _pick(6.0, spot)
	_stars.put(alien, HALL, false)
	await _physics(10)
	Liftoff.start(2.0)
	check(await _until(func() -> bool: return alien.floating), "the star floats off its spot")
	check(await _until(func() -> bool: return not Liftoff.up, 3), "the moment ends")
	check(await _until(func() -> bool: return alien.at_home(), 3), "and it comes down on its spot")
	eq(_stars.star_on(HALL), alien, "still its star")
	_check_up_on(alien, spot)
	Liftoff.stop()


func test_the_crowd_packs_round_the_platforms_and_looks_at_their_stars() -> void:
	await _start()
	var plan: GuestFloor = _crowd.plan
	var near_edge: float = GuestFloor.PODIUM_GAP + 0.6
	for index: int in _stars.spots.size():
		var spot: StarSpot = _stars.spots[index]
		var round_it: int = 0
		var facing_it: int = 0
		for alien: Alien in _crowd.aliens:
			var off: float = spot.across(alien.home) - spot.radius
			check(off > GuestFloor.PODIUM_GAP - 0.01, "nobody stands on or against a platform")
			if off > near_edge:
				continue
			round_it += 1
			var to: float = GuestFloor.facing(alien.home, spot.at)
			facing_it += 1 if absf(angle_difference(alien.home_yaw, to)) < 0.6 else 0
		var least: int = 9 if spot.round else 2
		check(round_it >= least, "a crowd packs round platform %d (%d)" % [index, round_it])
		check(
			facing_it > round_it * 0.8,
			"and faces it (%d of %d, platform %d)" % [facing_it, round_it, index]
		)
	check(plan.podiums.size() == _stars.spots.size(), "the plan knows every platform")
	# Empty, the guests round it look at each other, the lights, about: never
	# at a star; with one on it, now and then at it.
	var spot: StarSpot = _stars.spots[HALL]
	_player.stand(Vector3(spot.at.x + 3.5, 0.0, spot.at.z + 3.5))
	_aim(PI * 0.75)
	await _physics(30)
	var seen: Vector2i = await _looks_at(spot, 3.0)
	eq(seen.x, 0, "with nobody up there nobody looks at a star")
	check(seen.y > 0, "they look about, at each other, at the lights (%d)" % seen.y)
	var star: Alien = _pick(6.0, spot)
	_stars.put(star, HALL, false)
	seen = await _looks_at(spot, 5.0)
	check(seen.x > 0, "with a star up there, they look at it (%d looks)" % seen.x)


# --- helpers ---


func _start() -> void:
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
	_sandbox = _main.sandbox
	_crowd = _main.room.crowd
	_stars = _crowd.stars
	_sandbox.pool.clear()
	await get_tree().process_frame
	await get_tree().physics_frame


## A guest of the hall, not of the lobby, about that weight, from well away
## from `spot`, and none of `but`.
func _pick(weight: float, spot: StarSpot, but: Array[Alien] = []) -> Alien:
	var chosen: Alien = null
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		if _crowd.plan.gathered[index] != Vector3.INF or but.has(alien) or alien.star != null:
			continue
		if spot.across(alien.home) < 6.0 or alien.tall > 2.0:
			continue
		if chosen == null or absf(alien.weight - weight) < absf(chosen.weight - weight):
			chosen = alien
	return chosen


## The guest in the player's hands, over their head: brought from its spot
## to the open floor in front of them and grabbed.
func _grab(alien: Alien) -> void:
	_player.stand(OPEN)
	_aim(0.0)
	await _physics(5)
	_crowd.move(alien, OPEN + Vector3(0.0, 0.0, -1.2), PI)
	await _until(func() -> bool: return alien.body != null)
	_player.grabber.reach_for(alien.body)
	await _until(func() -> bool: return alien.mode == Alien.Mode.HELD)
	await _physics(15)


## Up on the spot's platform, in its middle (a jump of its dance may have
## it in the air).
func _check_up_on(alien: Alien, spot: StarSpot) -> void:
	check(spot.across(alien.position) < 0.1, "in the middle of the platform")
	var above: float = alien.position.y - spot.at.y
	check(above > -0.05 and above < 1.0, "up on it (%.2f m over its top)" % above)


## One of the guests standing round `spot`, built now.
func _neighbour_of(spot: StarSpot) -> Alien:
	for alien: Alien in _crowd.aliens:
		if alien.built and alien.star == null and spot.across(alien.home) < spot.radius + 2.0:
			return alien
	return null


## A star's dance: showing off (the star's skill, four figures, the first
## its own and the others more than its own had), or taking it easy (plain,
## one figure, no accent). `strict`: written down as checks; otherwise only
## the wrong ones.
func _check_star_style(alien: Alien, own: DanceStyle, strict: bool = true) -> void:
	var star: DanceStyle = alien.star
	var own_figures: Array[Vector3i] = []
	for index: int in own.moves:
		own_figures.append(own.figure(index))
	if star.skill == DanceStyle.Skill.PLAIN:
		var easy: bool = star.moves == 1 and star.accent == DanceStyle.Accent.NONE
		if strict or not easy:
			check(easy, "taking it easy up there: %s" % star.describe())
		return
	var new_ones: int = 0
	for index: int in range(1, star.moves):
		new_ones += 0 if own_figures.has(star.figure(index)) else 1
	var shows_off: bool = (
		star.skill == DanceStyle.Skill.STAR
		and star.moves == DanceStyle.FIGURES
		and star.moves > own.moves - 1
		and star.figure(0) == own.figure(0)
		and new_ones >= 2
		and star.accent != DanceStyle.Accent.NONE
		and star.groove_size >= own.groove_size
	)
	if strict or not shows_off:
		check(shows_off, "showing off: %s (in the crowd: %s)" % [star.describe(), own.describe()])


## For `seconds`, every physics frame, what the near guests round `spot`
## (within five metres of it) look at: (looks at its star, looks at
## anything else), counted as the looks begin.
func _looks_at(spot: StarSpot, seconds: float) -> Vector2i:
	var counted: Vector2i = Vector2i.ZERO
	var was: Dictionary[int, int] = {}
	var frames: int = roundi(seconds * Engine.physics_ticks_per_second)
	for frame: int in frames:
		await get_tree().physics_frame
		for alien: Alien in _crowd.split.running:
			if alien.star != null or spot.across(alien.position) > 5.0:
				continue
			var id: int = alien.get_instance_id()
			var target: int = alien.gaze.target
			if was.get(id, -1) == target:
				continue
			was[id] = target
			if target == Gaze.Target.STAR:
				counted.x += 1
			elif target != Gaze.Target.PLAYER:
				counted.y += 1
	return counted


## Turn the camera, and so which way forward is, to `yaw`.
func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for something, in physics frames, at most `times` times the usual
## while. Whether it came.
func _until(condition: Callable, times: int = 1) -> bool:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES * times and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return condition.call()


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
