extends GearCase
## Where the guests look (iteration 9, package A: glances, not stares). In
## the game itself, with a fixed crowd: the player stands in the packed front
## and walks through it while the heads on them are counted every physics
## frame; the eyes of the rest go to the stand, to friends and to the lights;
## the lobby's rings look at each other. The counts are printed, for the
## spec.
##
## Before package A every guest within 3.6 m watched the player every frame:
## standing in the packed front with this crowd that was 20 heads, all of
## the time; walking through it, 22 on average and 34 at once.

const CROWD_SEED: int = 3
## In the thick of the packed front, and the way through it towards the
## stand.
const IN_THE_FRONT: Vector3 = Vector3(1.0, 0.0, -8.0)
const INTO_THE_FRONT: Vector3 = Vector3(1.0, 0.0, 0.5)
const THROUGH_THE_FRONT: Vector3 = Vector3(1.0, 0.0, -12.0)
const STAND_SECONDS: float = 10.0
## How many heads may be on the player at once, standing among them and
## walking through them, and the most of the time any one guest's may be.
const FEW_STANDING: int = 6
const FEW_WALKING: int = 10
const SMALL_SHARE: float = 0.35
const STUCK_FRAMES: int = 45
const SIDESTEP_FRAMES: int = 25
const WALK_FRAMES: int = 2400
## Looking on by the dice alone: for how long, in steps of how long; and the
## kinds of guest by the mix they choose from.
const LOOK_ON_SECONDS: float = 600.0
const LOOK_ON_STEP: float = 0.1
const FACING: String = "facing the stand"
const TURNED: String = "turned away"
const WITH_FRIENDS: String = "with friends"

var _player: Player
var _crowd: Crowd


func test_nobody_stares_at_the_player_standing_in_the_packed_front() -> void:
	await _start()
	_player.stand(IN_THE_FRONT)
	_aim(0.0)
	await _physics(30)
	var seen: Dictionary = await _count_standing(STAND_SECONDS)
	print("standing in the packed front for %d s: %s" % [STAND_SECONDS, seen])
	check(
		seen["most"] <= FEW_STANDING,
		"a few heads on the player at once at most (%d)" % seen["most"]
	)
	check(
		seen["longest_share"] <= SMALL_SHARE,
		"nobody watches them long (%.0f %% of the time)" % (seen["longest_share"] * 100.0)
	)
	check(seen["lookers"] >= 1, "but somebody glances (%d)" % seen["lookers"])
	check(
		seen["longest_look"] <= Gaze.BUMP_FOR.y + 0.1,
		"every look ends within a bump's (%.2f s)" % seen["longest_look"]
	)


func test_heads_flick_to_the_player_pushing_through_the_front() -> void:
	await _start()
	_player.stand(INTO_THE_FRONT)
	_aim(0.0)
	await _physics(30)
	var seen: Dictionary = await _count_walking(THROUGH_THE_FRONT)
	print("walking through the packed front: %s" % seen)
	check(seen["arrived"], "through the front (%.1f s)" % seen["seconds"])
	check(seen["most"] <= FEW_WALKING, "a handful of heads at once at most (%d)" % seen["most"])
	check(seen["lookers"] >= 3, "heads flick to them as they pass (%d)" % seen["lookers"])
	check(
		seen["longest_look"] > Gaze.GLANCE_FOR.y + 0.05,
		"pushed aside, somebody looks longer (%.2f s)" % seen["longest_look"]
	)
	check(
		seen["longest_look"] <= Gaze.BUMP_FOR.y + 0.1,
		"and that ends too (%.2f s)" % seen["longest_look"]
	)


func test_the_eyes_go_to_the_stand_to_friends_and_to_the_lights() -> void:
	await _start()
	_player.stand(IN_THE_FRONT)
	_aim(0.0)
	await _physics(30)
	var shares: Dictionary[int, int] = {}
	var friends: Dictionary[int, bool] = {}
	var mutual: int = 0
	var frames: int = 0
	var too_far: int = 0
	var outside: int = 0
	var ringed: Dictionary[int, bool] = {}
	var book: Neighbours = Neighbours.of(_crowd)
	for frame: int in 6 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		for alien: Alien in _crowd.split.running:
			if alien.stage != _crowd.stage or not alien.on_its_feet():
				continue
			frames += 1
			var target: Gaze.Target = alien.gaze.target
			shares[target] = shares.get(target, 0) + 1
			if target != Gaze.Target.FRIEND:
				continue
			var friend: Alien = alien.gaze.get("_friend")
			var ring: Vector3 = book.ring_of(alien)
			var reach: float = Gaze.RING_WITHIN if ring.is_finite() else Gaze.FRIENDS_WITHIN
			if alien.home.distance_to(friend.home) > reach + 0.01:
				too_far += 1
			if ring.is_finite():
				ringed[alien.get_instance_id()] = true
				if book.ring_of(friend) != ring:
					outside += 1
			if friend.gaze.target == Gaze.Target.FRIEND and friend.gaze.get("_friend") == alien:
				mutual += 1
			friends[alien.get_instance_id()] = true
	var share: Callable = func(target: Gaze.Target) -> float:
		return shares.get(target, 0) / float(maxi(frames, 1))
	print(
		(
			(
				"where the eyes go in the packed front: stand %.2f, friends %.2f, lights %.2f, "
				+ "about %.2f, the player %.2f; %d looked at a friend (%d in a ring), "
				+ "%d frames mutual"
			)
			% [
				share.call(Gaze.Target.STAGE),
				share.call(Gaze.Target.FRIEND),
				share.call(Gaze.Target.LIGHTS),
				share.call(Gaze.Target.ABOUT),
				share.call(Gaze.Target.PLAYER),
				friends.size(),
				ringed.size(),
				mutual,
			]
		)
	)
	# Six seconds are a choice or two a guest (a look holds 1 to 7 s, and a
	# guest come near starts by looking about): enough to see the eyes go
	# everywhere, not to rank where they go most. That is below, by the dice.
	check(share.call(Gaze.Target.STAGE) > 0.0, "the stand")
	check(share.call(Gaze.Target.FRIEND) > 0.1, "friends often")
	check(share.call(Gaze.Target.LIGHTS) > 0.0, "the lights now and then")
	check(share.call(Gaze.Target.ABOUT) > 0.05, "and about as they please")
	check(share.call(Gaze.Target.PLAYER) < 0.1, "the player hardly")
	eq(too_far, 0, "a friend is somebody beside them")
	eq(outside, 0, "in a ring of friends, one of the ring")
	check(mutual > 0, "friends look at each other")

	# Where the eyes go most, with time enough for the dice: every guest above
	# looks on by itself for minutes of the song, in steps of a tenth of a
	# second, all in this frame (nothing else moves meanwhile, and how long
	# frames take does not come into it). The packed front is mostly rings of
	# friends now (package D), with some facing the stand: where each looks
	# most is what the mix for where it stands says (`Gaze.MIX_FACING`,
	# `MIX_FRIENDS`).
	var guests: Array[Alien] = []
	for alien: Alien in _crowd.split.running:
		if alien.stage == _crowd.stage and alien.on_its_feet():
			guests.append(alien)
	var looked: Dictionary = _look_on(guests, LOOK_ON_SECONDS)
	print("where the eyes go, minutes on: %s" % _shares_of(looked))
	check(looked.has(FACING) and looked.has(WITH_FRIENDS), "guests of both kinds are near")
	eq(_most(looked.get(FACING, {})), Gaze.Target.STAGE, "facing the stand, the stand most of all")
	eq(_most(looked.get(WITH_FRIENDS, {})), Gaze.Target.FRIEND, "with friends, the friends")


func test_the_lobby_looks_at_its_own_ring_and_not_at_the_player() -> void:
	await _start()
	# A place in the lobby clear of everybody, close to a ring.
	var spot: Vector3 = Vector3.INF
	var best: float = INF
	for x: int in range(int(Playground.LOBBY.position.x) + 1, int(Playground.LOBBY.end.x)):
		for z: int in range(int(Playground.LOBBY.position.z) + 1, int(Playground.LOBBY.end.z)):
			var here: Vector3 = Vector3(x, 0.0, z)
			var nearest: float = INF
			for alien: Alien in _crowd.aliens:
				nearest = minf(nearest, _flat(alien.home - here).length())
			if nearest > 1.6 and nearest < best:
				best = nearest
				spot = here
	check(spot.is_finite(), "there is room to stand in the lobby")
	_player.stand(spot)
	await _physics(60)
	var ringed: int = 0
	var on_friends: int = 0
	var on_player: int = 0
	var astray: int = 0
	for frame: int in 8 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		for alien: Alien in _crowd.split.running:
			if alien.stage == _crowd.stage:
				continue
			ringed += 1
			if alien.gaze.on_player:
				on_player += 1
			if alien.gaze.target != Gaze.Target.FRIEND:
				continue
			on_friends += 1
			var friend: Alien = alien.gaze.get("_friend")
			if friend.stage != alien.stage:
				astray += 1
	print(
		(
			"the lobby, %.1f m from the nearest: on their ring %.2f of the time, the player %d frames"
			% [best, on_friends / float(maxi(ringed, 1)), on_player]
		)
	)
	check(ringed > 0, "the lobby's guests are near")
	check(on_friends > ringed * 0.4, "they look at each other most of the time")
	eq(astray, 0, "always at somebody in their own ring")
	eq(on_player, 0, "never at the player who stands by")


func test_a_guest_that_comes_near_starts_by_looking_about() -> void:
	await _start()
	var far: Alien = null
	for alien: Alien in _crowd.aliens:
		if not alien.built and alien.stage == _crowd.stage:
			far = alien
			break
	check(far != null, "somebody is far, danced by the graphics card")
	_crowd.split.near(far)
	check(far.built, "made near")
	eq(far.gaze.target, Gaze.Target.ABOUT, "it looks about as it pleases")
	check(not far.watching, "its eyes on nothing in particular")
	await get_tree().process_frame
	check(not far.gaze.on_player, "and not at the player")


# --- helpers ---


## Stand still for `seconds`, counting every physics frame how many heads are
## on the player, and for each guest in how many frames.
func _count_standing(seconds: float) -> Dictionary:
	var tally: Dictionary = _tally_start()
	for frame: int in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_tally(tally)
	return _summary(tally)


## Walk to `point` the way a person does (as `test_the_playground.gd` does),
## counting the same.
func _count_walking(point: Vector3) -> Dictionary:
	var tally: Dictionary = _tally_start()
	var frames: int = 0
	var best: float = _flat(point - _player.global_position).length()
	var since_best: int = 0
	var side: float = 1.0
	var sidestep: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while _flat(point - _player.global_position).length() > 0.3 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
		_tally(tally)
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
	for action: StringName in [Controls.MOVE_FORWARD, Controls.MOVE_LEFT, Controls.MOVE_RIGHT]:
		Input.action_release(action)
	var summary: Dictionary = _summary(tally)
	summary["seconds"] = frames / float(Engine.physics_ticks_per_second)
	summary["arrived"] = _flat(point - _player.global_position).length() < 0.6
	return summary


## Run the gazes of `guests` on by themselves for `seconds` of the song, at
## once, and count step by step what each kind of guest looks at: by kind,
## by target, how many steps.
func _look_on(guests: Array[Alien], seconds: float) -> Dictionary:
	var kinds: Array[String] = []
	for alien: Alien in guests:
		kinds.append(_kind(alien))
	var looked: Dictionary = {}
	for step: int in int(seconds / LOOK_ON_STEP):
		for index: int in guests.size():
			var gaze: Gaze = guests[index].gaze
			gaze.update(guests[index], LOOK_ON_STEP)
			var counts: Dictionary = looked.get_or_add(kinds[index], {})
			counts[gaze.target] = int(counts.get(gaze.target, 0)) + 1
	return looked


## Which of the gaze's mixes a guest chooses from, by where it stands and
## which way it faces (as `Gaze._choose` decides).
func _kind(alien: Alien) -> String:
	if alien.gaze.get("_ring") or alien.gaze.get("_friended"):
		return WITH_FRIENDS
	var to: Vector3 = alien.stage - alien.home
	if absf(angle_difference(alien.home_yaw, atan2(-to.x, -to.z))) < Gaze.FACES_STAGE:
		return FACING
	return TURNED


## The target looked at in the most steps.
func _most(counts: Dictionary) -> int:
	var best: int = -1
	for target: int in counts:
		if best < 0 or int(counts[target]) > int(counts[best]):
			best = target
	return best


## The counts as shares, by target's name, for the spec.
func _shares_of(looked: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for kind: String in looked:
		var counts: Dictionary = looked[kind]
		var total: int = 0
		for target: int in counts:
			total += int(counts[target])
		var shares: Dictionary = {}
		for target: int in counts:
			shares[Gaze.Target.keys()[target]] = snappedf(int(counts[target]) / float(total), 0.01)
		out[kind] = shares
	return out


func _tally_start() -> Dictionary:
	return {"frames": 0, "sum": 0, "most": 0, "each": {}, "run": {}, "longest": 0}


func _tally(tally: Dictionary) -> void:
	var count: int = 0
	var each: Dictionary = tally["each"]
	var run: Dictionary = tally["run"]
	var looking: Dictionary = {}
	for alien: Alien in _crowd.split.running:
		if not alien.gaze.on_player:
			continue
		count += 1
		var id: int = alien.get_instance_id()
		looking[id] = true
		each[id] = int(each.get(id, 0)) + 1
		run[id] = int(run.get(id, 0)) + 1
		tally["longest"] = maxi(int(tally["longest"]), int(run[id]))
	for id: int in run.keys():
		if not looking.has(id):
			run.erase(id)
	tally["frames"] = int(tally["frames"]) + 1
	tally["sum"] = int(tally["sum"]) + count
	tally["most"] = maxi(int(tally["most"]), count)


func _summary(tally: Dictionary) -> Dictionary:
	var frames: int = maxi(int(tally["frames"]), 1)
	var most_frames: int = 0
	for id: int in tally["each"]:
		most_frames = maxi(most_frames, int(tally["each"][id]))
	return {
		"mean": snappedf(float(tally["sum"]) / frames, 0.01),
		"most": tally["most"],
		"lookers": tally["each"].size(),
		"longest_share": snappedf(float(most_frames) / frames, 0.01),
		"longest_look":
		snappedf(int(tally["longest"]) / float(Engine.physics_ticks_per_second), 0.01),
	}


func _start() -> void:
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	# The crowd made with as many near as these shares were set on: at the
	# house lights (package F has fewer near in the dark, nearly all of them
	# the player's own ring, who look at each other more). Where each guest
	# looks is the same either way.
	ClubLook.turn_to(1.0)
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


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
