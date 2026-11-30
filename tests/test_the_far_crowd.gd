extends TestCase
## A crowd bigger than `NearAndFar.NEAR_MOST`: only the aliens nearest the
## camera and the player, and whoever something happens to, are built and
## run as themselves; the rest are far, with no nodes, danced and drawn by
## the graphics card (`FarCrowd`). The tests run headless, with no graphics
## card: far aliens are simply not drawn here, and everything else about
## them is the same. Package N2 of the night work.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 1200
const GUESTS: int = 200
## Drawn frames for the crowd to have looked at everybody and sorted them
## out (`_settle`): it does that in `_process`, looking at 48 a frame and
## building 4. Counted in physics frames, several of which run to a drawn
## frame on a busy machine, 90 were 15 drawn frames at 100 ms a frame: 18
## near in the dark where 32 were wanted, or the start's few and the dark's
## at once (50, as many as at the house lights).
const SETTLE: int = 90

var _main: Node3D
var _crowd: Crowd


func test_what_the_card_reads_of_an_alien() -> void:
	var alien: Alien = Alien.new(7)
	var parts: int = alien.find_children("*", "GeometryInstance3D", true, false).size()
	var far: FarAlien = FarAlien.read(alien)
	check(far.fits, "a random alien can be danced by the card")
	eq(far.numbers.size(), FarAlien.ALIEN_VEC4 * 4, "its numbers, in the card's layout")
	eq(far.kinds.size(), parts, "and a place for every part of it")
	eq(far.parts.size(), parts * FarAlien.PART_VEC4 * 4, "each in the card's layout")
	var counted: int = 0
	for count: int in far.counts:
		counted += count
	eq(counted, parts, "counted by what draws it")
	alien.built = false
	eq(alien.get_child_count(), 0, "taken apart, it has no nodes")
	alien.advance(0.1)
	alien.built = true
	eq(
		alien.find_children("*", "GeometryInstance3D", true, false).size(),
		parts,
		"built again, it is all there"
	)
	alien.free()


func test_only_the_nearest_are_built() -> void:
	await _start()
	await _settle()
	var built: int = 0
	var bare: bool = true
	for alien: Alien in _crowd.aliens:
		if alien.built:
			built += 1
		else:
			bare = bare and alien.get_child_count() == 0 and not alien.aware
	check(bare, "a far alien has no nodes and does not notice the player")
	eq(built, _crowd.split.running.size(), "the crowd runs the built ones, and no others")
	# Those already near stay near up to `HYSTERESIS` times beyond the line,
	# so that nobody flickers: in a crowd spread over the floor, up to about
	# its square as many again. And whoever has a body is near.
	var wanted: int = _crowd.split.wanted()
	var most: float = wanted * pow(NearAndFar.HYSTERESIS, 2.0) + Crowd.BODIES
	check(
		built >= wanted and built <= most,
		"about as many are built as may be near (%d of %d, %d wanted)" % [built, GUESTS, wanted]
	)
	var player: Node3D = _main.player
	var nearest: Alien = _crowd.aliens[0]
	for alien: Alien in _crowd.aliens:
		var gap: float = alien.global_position.distance_to(player.global_position)
		if gap < nearest.global_position.distance_to(player.global_position):
			nearest = alien
	check(nearest.built, "the alien nearest the player is one of them")
	_main.free()


## Iteration 9, package F: in the dark club fewer are near, and at the house
## lights as many as before; whoever stands next to the player is near
## either way.
func test_how_many_are_near_follows_the_dimmer() -> void:
	await _start()
	ClubLook.turn_to(0.0)
	eq(_crowd.split.wanted(), NearAndFar.NEAR_DARK, "in the darkest club, the fewest")
	ClubLook.turn_to(1.0)
	eq(_crowd.split.wanted(), NearAndFar.NEAR_MOST, "at the house lights, as many as ever")
	check(NearAndFar.NEAR_DARK < NearAndFar.NEAR_MOST, "which is more")
	ClubLook.turn_to(0.0)
	await _settle()
	var dark: int = _built()
	check(dark >= NearAndFar.NEAR_DARK, "the dark's are built (%d)" % dark)
	var player: Node3D = _main.player
	var by_distance: Array[Alien] = _crowd.aliens.duplicate()
	by_distance.sort_custom(
		func(one: Alien, other: Alien) -> bool:
			return (
				one.global_position.distance_to(player.global_position)
				< other.global_position.distance_to(player.global_position)
			)
	)
	for alien: Alien in by_distance.slice(0, Crowd.BODIES):
		check(alien.built, "the guests nearest the player are near, in the dark too")
	ClubLook.turn_to(1.0)
	await _until(func() -> bool: return _built() >= NearAndFar.NEAR_MOST)
	check(_built() > dark, "the lights up, more come near (%d, were %d)" % [_built(), dark])
	check(_built() >= NearAndFar.NEAR_MOST, "as many as before package F")
	ClubLook.reset()
	_main.free()


## Iteration 9, package F: the card draws far aliens in full near the eye
## and rough further off, further the more light there is, and every one in
## full at the house lights; whoever a moving spot lands on is in a pool the
## card is told of. (Headless there is no card: what it is told is checked.)
func test_full_detail_reaches_further_as_the_lights_come_up() -> void:
	ClubLook.turn_to(0.0)
	near(FarCrowd.full_within(), FarCrowd.FULL_DARK, 0.001, "in the dark, the shortest way")
	ClubLook.turn_to(ClubLook.DEFAULT)
	var default: float = FarCrowd.full_within()
	check(default > FarCrowd.FULL_DARK, "a little further at the default (%.1f m)" % default)
	ClubLook.turn_to(1.0)
	check(FarCrowd.full_within() > 200.0, "at the house lights the whole hall is in full")
	ClubLook.reset()
	# What the card reads of an alien to leave it out: the ball it dances in.
	var alien: Alien = Alien.new(7)
	var far: FarAlien = FarAlien.read(alien)
	var ball: Vector4 = Vector4(
		far.numbers[14 * 4],
		far.numbers[14 * 4 + 1],
		far.numbers[14 * 4 + 2],
		far.numbers[14 * 4 + 3]
	)
	near(ball.z, alien.tall * 0.5, 0.0001, "its middle, half its height up")
	check(ball.w > alien.tall * 0.5 + alien.recipe.arm_length, "a ball its arms stay inside")
	alien.free()


func test_the_far_crowd_is_told_where_the_moving_spots_land() -> void:
	await _start()
	ClubLook.turn_to(0.0)
	await _until(func() -> bool: return ClubShow.pools.size() > 0)
	check(ClubShow.pools.size() > 0, "the moving spots land somewhere (%d)" % ClubShow.pools.size())
	for pool: Vector4 in ClubShow.pools:
		check(PartyRoom.hall().has_point(Vector3(pool.x, 1.0, pool.y)), "in the hall")
		check(pool.z > 0.3 and pool.z < 4.0, "a pool a metre or two across (%.2f)" % pool.z)
	ClubLook.turn_to(1.0)
	for frame: int in 3:
		await get_tree().process_frame
	eq(ClubShow.pools.size(), 0, "at the house lights the show is out: no pools")
	ClubLook.reset()
	_main.free()


func test_a_far_alien_knocked_over_comes_near_and_goes_far_again() -> void:
	await _start()
	await _settle()
	var far: Alien = null
	for alien: Alien in _crowd.aliens:
		if not alien.built and alien.home.z < -2.0 and alien.calm:
			far = alien
			break
	check(far != null, "somebody at the far end is far")
	check(
		_crowd.knock(far, Vector3(0.0, 2.0, 1.5), Vector3(4.0, 0.0, 0.0)),
		"a far alien can be knocked over"
	)
	check(far.built, "and is itself at once")
	eq(far.mode, Alien.Mode.LOOSE, "a rigid body, tumbling")
	await _until(func() -> bool: return far.at_home())
	check(far.at_home(), "it gets up and goes back to its spot")
	await _until(func() -> bool: return not far.built)
	check(not far.built, "and once it is back and nothing is going on, it is far again")
	_main.free()


## Calm counts a shuffle's reach as on its spot, so an alien walking the last
## few centimetres home may go far before it gets there; nothing moves a far
## alien, so it was left short of its spot for good, and never at home to
## whoever waited for that (a test that waited for a guest to be back failed
## now and then on a busy machine, when the last step came later).
func test_an_alien_that_goes_far_a_step_short_of_its_spot_is_put_on_it() -> void:
	await _start()
	await _settle()
	var near: Alien = null
	for alien: Alien in _crowd.aliens:
		if alien.built and alien.body == null and alien.calm:
			near = alien
			break
	check(near != null, "somebody calm is near")
	# A step short of its spot, still calm.
	near.position = near.home + Vector3(0.07, 0.0, 0.0)
	near._offset = Vector3(0.07, 0.0, 0.0)
	check(near.calm and not near.at_home(), "a step short of its spot it is calm, not home")
	_crowd.split._go_far(near)
	check(not near.built, "it goes far")
	check(near.at_home(), "on its own spot, where the card draws it")
	_main.free()


func test_far_aliens_float_with_everybody_and_come_down() -> void:
	await _start()
	await _settle()
	Liftoff.start(1.0)
	await _until(func() -> bool: return Liftoff.up)
	check(Liftoff.up, "the moment begins")
	await _physics(2)
	var far: Array[Alien] = []
	for alien: Alien in _crowd.aliens:
		# In the hall: the lobby keeps its weight.
		if not alien.built and Liftoff.lifts(alien.home + Vector3.UP):
			far.append(alien)
	check(not far.is_empty(), "with far aliens in the crowd")
	var floating: bool = true
	for alien: Alien in far:
		floating = floating and alien.floating
	check(floating, "they float too (on the card, with no body)")
	await _until(func() -> bool: return not Liftoff.active)
	check(not Liftoff.active, "the moment ends")
	var down: bool = true
	for alien: Alien in far:
		if not alien.built:
			down = down and not alien.floating and alien.at_home()
	check(down, "and the far ones are back on their spots")
	Liftoff.stop()
	_main.free()


func _built() -> int:
	var count: int = 0
	for alien: Alien in _crowd.aliens:
		count += 1 if alien.built else 0
	return count


## The game with a crowd of `GUESTS` from a fixed seed, and a beat playing.
func _start() -> void:
	ClubLook.reset()
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	_crowd = _main.room.crowd
	_crowd.populate(GUESTS, 3)
	(_main.sandbox as Sandbox).put_back()
	await get_tree().process_frame
	await get_tree().physics_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Let the crowd sort out who is near and who is far: `SETTLE` drawn frames.
func _settle() -> void:
	for frame: int in SETTLE:
		await get_tree().process_frame


## Wait for something, in physics frames.
func _until(condition: Callable) -> void:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES and not condition.call():
		await get_tree().physics_frame
		frames += 1
