extends MusicCase
## The guests: aliens from a seed, their dances, how they notice the player,
## and what the crowd does to stay cheap.
##
## Songs are built here in code. Everything that follows the music waits for
## a condition and never counts frames or steps: the headless audio driver
## reports the song in coarse jumps.

const MAIN: PackedScene = preload("res://src/main.tscn")
const SEEDS: int = 300
## Slow enough that asking for a move a moment early (`Dance.AHEAD`) is a
## small part of a beat.
const DANCE_TEMPO: float = 120.0
const PATIENCE_MSEC: int = 9000
## A crowd small enough that every one of them has a physics body, always:
## the room's old number of guests.
const FEW: int = 11
## How long a glance may take to come, with the player standing right in
## front of a guest: at `Gaze`'s rates one comes within this all but once in
## a few thousand times.
const GLANCE_WAIT: float = 15.0


func test_the_same_seed_fills_the_room_the_same_way_twice() -> void:
	var room: PartyRoom = PartyRoom.new()
	add_child(room)
	var crowd: Crowd = room.crowd
	eq(crowd.aliens.size(), Crowd.COUNT, "the room starts with its usual number of guests")
	crowd.populate(Crowd.COUNT, 5)
	eq(crowd.crowd_seed, 5, "the crowd knows its seed")
	var first: Array[Dictionary] = _portrait(crowd)
	crowd.populate(Crowd.COUNT, 5)
	check(first == _portrait(crowd), "seed 5 again gives the same aliens on the same spots")
	crowd.populate(Crowd.COUNT, 6)
	var other: Array[Dictionary] = _portrait(crowd)
	check(first != other, "seed 6 gives a different room")
	var same_bodies: int = 0
	for index: int in Crowd.COUNT:
		if first[index]["recipe"] == other[index]["recipe"]:
			same_bodies += 1
	eq(same_bodies, 0, "with different aliens in it")

	var seeds: Dictionary[int, bool] = {}
	for index: int in crowd.aliens.size():
		var alien: Alien = crowd.aliens[index]
		var at: Vector2 = Vector2(alien.home.x, alien.home.z)
		seeds[alien.recipe.seed] = true
		eq(alien.style.seed, alien.recipe.seed, "an alien's body and dance come from one seed")
		if index < Crowd.FLOOR_HOLDS:
			check(crowd.plan.packed_in(alien.home), "the first of them on the dance floor")
		check(
			crowd.plan.clearance(at) >= crowd.plan.keep_off,
			"off the stand, its ramps and the walls"
		)
		check(not crowd.plan.in_an_aisle(at), "and off the runway")
		check(crowd.find(alien.recipe.seed) == alien, "and can be found by its seed")
	eq(seeds.size(), Crowd.COUNT, "no two the same")
	# Packed on the dance floor, but never on top of each other.
	var closest: float = INF
	for index: int in Crowd.COUNT:
		for other_index: int in index:
			var apart: float = crowd.aliens[index].home.distance_to(crowd.aliens[other_index].home)
			closest = minf(closest, apart)
	check(closest >= 0.6, "they have room to stand (the closest two %.2f m apart)" % closest)


func test_every_seed_gives_a_dance_and_they_differ() -> void:
	var ranges: DanceRanges = DanceRanges.new()
	var kinds: Dictionary[String, bool] = {}
	var grooves: Dictionary[int, bool] = {}
	var arm_moves: Dictionary[int, bool] = {}
	var heads: Dictionary[int, bool] = {}
	var accents: Dictionary[int, bool] = {}
	var ears: Dictionary[int, bool] = {}
	for seed: int in SEEDS:
		var style: DanceStyle = DanceStyle.random(seed)
		var inside: bool = (
			ranges.ears.has(style.ear)
			and ranges.skills.has(style.skill)
			and (ranges.plain_accents + ranges.cool_accents).has(style.accent)
			and ranges.accent_bars.has(style.accent_bars)
			and style.groove_size >= ranges.groove_size.x
			and style.groove_size <= ranges.groove_size.y
			and style.groove_beats > 0.0
			and style.arms_beats > 0.0
			and style.moves >= 1
			and style.moves <= DanceStyle.FIGURES
		)
		for index: int in DanceStyle.FIGURES:
			var moves: Vector3i = style.figure(index)
			inside = (
				inside
				and (ranges.plain_grooves + ranges.cool_grooves).has(moves.x)
				and (ranges.plain_arm_moves + ranges.cool_arm_moves).has(moves.y)
				and (ranges.plain_head_moves + ranges.cool_head_moves).has(moves.z)
			)
			if index < style.moves:
				grooves[moves.x] = true
				arm_moves[moves.y] = true
				heads[moves.z] = true
		if not inside:
			check(false, "seed %d dances outside the ranges: %s" % [seed, style.describe()])
		kinds[style.describe()] = true
		accents[style.accent] = true
		ears[style.ear] = true
	check(
		kinds.size() > SEEDS * 0.9,
		"nearly every one of %d seeds dances differently (%d do)" % [SEEDS, kinds.size()]
	)
	# Every move of the crowd's bags comes up; the stars' own (package D:
	# BODYROLL, HYPE, GUITAR, CALLOUT) only on a star spot.
	var stars_only: Vector4i = Vector4i(1, 2, 0, 1)
	eq(grooves.size(), DanceStyle.Groove.size() - stars_only.x, "every groove comes up")
	eq(arm_moves.size(), DanceStyle.Arms.size() - stars_only.y, "every arm move comes up")
	eq(heads.size(), DanceStyle.Head.size() - stars_only.z, "every head move comes up")
	eq(accents.size(), DanceStyle.Accent.size() - stars_only.w, "every accent comes up")
	for move: int in [DanceStyle.Groove.BODYROLL]:
		check(not grooves.has(move), "a star's groove only on a star spot")
	for move: int in [DanceStyle.Arms.HYPE, DanceStyle.Arms.GUITAR]:
		check(not arm_moves.has(move), "a star's arm move only on a star spot")
	check(not accents.has(DanceStyle.Accent.CALLOUT), "a star's accent only on a star spot")
	eq(ears.size(), DanceClock.EARS, "every part of the song has its listeners")
	var seven: Dictionary = DanceStyle.random(7).to_dict()
	var again: Dictionary = DanceStyle.random(7).to_dict()
	var eight: Dictionary = DanceStyle.random(8).to_dict()
	check(seven == again, "a seed dances the same twice")
	check(seven != eight, "and its neighbour differently")

	ranges.plain_grooves = [DanceStyle.Groove.HOP]
	ranges.cool_grooves = [DanceStyle.Groove.HOP]
	ranges.plain_accents = [DanceStyle.Accent.JUMP]
	ranges.cool_accents = [DanceStyle.Accent.JUMP]
	for seed: int in 20:
		var narrowed: DanceStyle = DanceStyle.random(seed, ranges)
		eq(narrowed.groove, DanceStyle.Groove.HOP, "narrowed ranges narrow the dances")
		eq(narrowed.figure(narrowed.moves - 1).x, DanceStyle.Groove.HOP, "every figure of them")
		eq(narrowed.accent, DanceStyle.Accent.JUMP, "and the accents")


func test_every_dance_poses_every_body() -> void:
	await _start(_beat())
	var posed: int = 0
	for seed: int in range(1, 121):
		var alien: Alien = Alien.new(seed)
		add_child(alien)
		alien.place(Vector3(0.5, 0.0, 0.0), 0.3)
		# Every kind of move on every kind of body, a few frames each, as
		# every skill.
		var moves: Vector3i = Vector3i(
			seed % DanceStyle.Groove.size(),
			seed % DanceStyle.Arms.size(),
			seed % DanceStyle.Head.size()
		)
		for index: int in DanceStyle.FIGURES:
			alien.style.set_figure(index, moves)
		alien.style.skill = (seed % DanceStyle.Skill.size()) as DanceStyle.Skill
		alien.style.accent = (seed % DanceStyle.Accent.size()) as DanceStyle.Accent
		alien.style.accent_bars = 1
		# By hand, so that the clock does not read the song in between.
		DanceClock.now().frame = Engine.get_process_frames()
		DanceClock.now().energy = 1.0
		for frame: int in 6:
			DanceClock.now().beat += 0.37
			alien.dance.amount = 1.0
			alien.update(1.0 / 60.0)
		var whole: bool = (
			alien.position.is_finite()
			and alien.pose.hips.is_finite()
			and is_finite(alien.pose.squash)
			and is_finite(alien.pose.roll)
		)
		for hand: int in alien.arm_count():
			whole = whole and alien.hand_position(hand).is_finite()
		for leg: int in alien.leg_count():
			whole = whole and alien.foot_position(leg).is_finite()
		if not whole:
			check(false, "seed %d was put nowhere by its dance" % seed)
		posed += 1
		alien.free()
	eq(posed, 120, "every body took every move")
	Music.set_playing(false)


func test_an_alien_dances_with_the_music_and_rests_when_it_stops() -> void:
	var song: Song = _beat()
	song.tempo = DANCE_TEMPO
	await _start(song)
	var alien: Alien = _bouncer()
	var dipped: Callable = func() -> bool: return alien.pose.hips.y < -0.03
	check(await _dancing(alien, dipped), "its hips drop while the music plays")

	# On the beat: it asks for more just after a beat than just before one.
	var after: Array[float] = []
	var before: Array[float] = []
	var sampled: Callable = func() -> bool:
		var phase: float = Music.beat_phase
		if phase < 0.3:
			after.append(-alien.pose.hips.y)
		elif phase > 0.5 and phase < 0.8:
			before.append(-alien.pose.hips.y)
		return after.size() > 40 and before.size() > 40
	check(await _dancing(alien, sampled), "it was seen all through the beat")
	var on_beat: float = _mean(after)
	var off_beat: float = _mean(before)
	check(on_beat > off_beat * 1.8, "down on the beat (%s), up between (%s)" % [on_beat, off_beat])
	var crown: Vector2 = await _crown_range(alien)
	check(
		crown.y - crown.x > 0.03, "and its head really goes up and down (%s)" % (crown.y - crown.x)
	)

	Music.set_playing(false)
	var resting: Callable = func() -> bool:
		return (
			DanceClock.now().energy == 0.0
			and alien.pose.hips == Vector3.ZERO
			and alien.pose.squash == 1.0
		)
	check(await _dancing(alien, resting), "it stops when the music does")
	check(not DanceClock.now().playing, "because the music has stopped")
	var settled: Callable = func() -> bool:
		var now: Vector2 = await _crown_range(alien)
		return now.y - now.x < 0.015
	check(await _dancing(alien, settled), "and stands nearly still")
	check(not alien.leaping(), "on the floor")

	Music.set_playing(true)
	check(await _dancing(alien, dipped), "and picks it up again when the music starts")
	Music.set_playing(false)
	alien.free()


func test_an_alien_jumps_on_the_bar_and_lands() -> void:
	var song: Song = _beat()
	song.tempo = DANCE_TEMPO
	await _start(song)
	var alien: Alien = _bouncer()
	alien.style.accent = DanceStyle.Accent.SPIN
	alien.style.accent_bars = 1
	alien.style.accent_beat = 0
	var highest: Array[float] = [0.0]
	var turned: Array[float] = [0.0]
	var up: Callable = func() -> bool: return alien.leaping()
	check(await _dancing(alien, up), "it leaves the floor")
	check(alien.airborne, "and its body knows")
	var down: Callable = func() -> bool:
		highest[0] = maxf(highest[0], alien.position.y)
		turned[0] = maxf(turned[0], absf(angle_difference(0.0, alien.rotation.y)))
		return not alien.leaping()
	check(await _dancing(alien, down), "and comes down again")
	check(highest[0] > alien.dance.leap_height * 0.5, "having been well up (%s)" % highest[0])
	check(turned[0] > 1.0, "and round (%s)" % turned[0])
	near(alien.position.y, 0.0, 0.0001, "back on the floor")
	var facing: Callable = func() -> bool:
		return absf(angle_difference(0.0, alien.rotation.y)) < 0.05
	check(await _dancing(alien, facing), "facing the way it did")
	Music.set_playing(false)
	alien.free()


func test_those_who_listen_to_a_track_cool_off_when_it_goes_quiet() -> void:
	await _start(_beat())
	var kick: int = DanceClock.Ear.KICK
	var warm: Callable = func() -> bool: return DanceClock.now().alive[kick] > 0.95
	check(await _ticking(warm), "the kick is heard, and its listeners warm to it")
	near(
		DanceClock.now().alive[DanceClock.Ear.KEYS],
		0.0,
		0.001,
		"nothing is on the keys: theirs do not"
	)
	var alien: Alien = _bouncer()
	alien.style.ear = DanceClock.Ear.KICK
	alien.style.lazy = 0.3
	# How hard it dances, read when the room has settled into the song and
	# on the beat: see `_drop_on_the_beat`.
	check(await _settled(), "the room settles into the song")
	var lively: float = await _drop_on_the_beat(alien)

	Music.set_mute(KICK, true)
	var cool: Callable = func() -> bool: return DanceClock.now().alive[kick] < 0.02
	check(await _dancing(alien, cool), "with the kick muted they cool off")
	check(await _settled(), "and the room settles without it")
	var quiet: float = await _drop_on_the_beat(alien)
	check(quiet > 0.005, "it still moves a little (%s)" % quiet)
	check(quiet < lively * 0.6, "but much less than before (%s, was %s)" % [quiet, lively])
	Music.set_mute(KICK, false)
	Music.set_playing(false)
	alien.free()


func test_an_alien_glances_at_the_player_steps_aside_and_goes_back() -> void:
	await _start(_beat())
	var main: Node3D = MAIN.instantiate()
	add_child(main)
	var crowd: Crowd = _crowd_of(main)
	crowd.populate(FEW, 4)
	var player: Player = main.player
	# The one furthest from the door: nobody is near it yet. One in the hall:
	# the lobby's never glance (one of so few stands there).
	var alien: Alien = crowd.aliens[0]
	for other: Alien in crowd.aliens:
		if other.home.z < alien.home.z and other.stage == crowd.stage:
			alien = other
	check(alien.stage == crowd.stage, "a guest in the hall")
	alien.style.accent = DanceStyle.Accent.NONE
	var noticed: Callable = func() -> bool: return crowd.player == player
	check(await _until(noticed), "the crowd finds the player by itself")
	await get_tree().process_frame
	check(not alien.gaze.on_player, "far from the player it minds its own business")
	near(alien.strayed(), 0.0, 0.001, "on its spot")
	eq(crowd.bodies_lent(), FEW, "every one of so few has a body to bump into")

	# Stand a little way off, right in front of it: a glance comes, a snap of
	# the eyes held a moment, and it ends.
	var ahead: Vector3 = Vector3(-sin(alien.home_yaw), 0.0, -cos(alien.home_yaw))
	player.global_position = alien.home + ahead * 1.6
	var looking: Callable = func() -> bool: return alien.gaze.on_player
	check(await _within(GLANCE_WAIT, looking), "it glances at the player who comes near")
	var began: int = Time.get_ticks_msec()
	var away: Callable = func() -> bool: return not alien.gaze.on_player
	check(await _within(Gaze.BUMP_FOR.y + 1.0, away), "and looks away again")
	var held: float = (Time.get_ticks_msec() - began) / 1000.0
	check(held < Gaze.GLANCE_FOR.y + 0.3, "a glance, not a stare (%.2f s)" % held)
	check(not await _within(3.0, looking), "and it does not glance again at once")
	near(alien.strayed(), 0.0, 0.001, "without moving")

	# Walk into it.
	player.global_position = alien.home + Vector3(0.0, 0.0, 2.2)
	Input.action_press(Controls.MOVE_FORWARD)
	var aside: Callable = func() -> bool: return alien.strayed() > 0.2
	check(await _until(aside), "walked into, it steps aside")
	var past: Callable = func() -> bool: return player.global_position.z < alien.home.z - 0.6
	check(await _until(past), "and the player gets past")
	Input.action_release(Controls.MOVE_FORWARD)
	check(alien.strayed() <= Alien.ASIDE_FURTHEST + 0.001, "it does not go far")
	check(alien.body != null, "its body went with it")
	var with_it: Callable = func() -> bool:
		return (
			Vector2(alien.body.position.x, alien.body.position.z).distance_to(
				Vector2(alien.position.x, alien.position.z)
			)
			< 0.01
		)
	check(await _until(with_it), "to where it stands now")

	player.global_position = Playground.SPAWN_POSITION
	var back: Callable = func() -> bool: return alien.strayed() < 0.01 and not alien.gaze.on_player
	check(await _until(back), "left alone, it goes back to its spot and its own business")
	Music.set_playing(false)


func test_the_crowd_glows_with_the_keys() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	var keys: int = song.track_index(&"keys")
	for step: int in [0, 8]:
		song.tracks[keys].put(Note.new(step, 60, Note.DEFAULT_VELOCITY, 4))
	await _start(song)
	var crowd: Crowd = Crowd.new()
	crowd.guests = FEW
	add_child(crowd)
	var bright: Callable = func() -> bool: return crowd.glow > Crowd.KEYS_GLOW * 0.5
	check(await _until(bright), "the crowd's glow comes up with the keys")
	var part: GeometryInstance3D = _a_part(crowd.aliens[0])
	eq(part.get_instance_shader_parameter(CreatureParts.SHINE), 1.0, "and its aliens take it")
	var player: PlayerBody = PlayerBody.new()
	add_child(player)
	check(
		_a_part(player).get_instance_shader_parameter(CreatureParts.SHINE) != 1.0,
		"the player does not"
	)

	Music.set_playing(false)
	var dark: Callable = func() -> bool: return crowd.glow < 0.02
	check(await _until(dark), "and goes when they stop")


func test_a_big_crowd_runs_the_far_ones_less_and_lends_few_bodies() -> void:
	await _start(_beat())
	var room: PartyRoom = PartyRoom.new()
	add_child(room)
	var crowd: Crowd = room.crowd
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	# In the thick of the crowd on the dance floor, beside the runway.
	var packed: Vector2 = Playground.PACKED.get_center()
	var middle: Vector3 = Vector3(packed.x + 3.0, 0.0, packed.y)
	camera.look_at_from_position(middle + Vector3(0.0, 1.6, 4.0), middle + Vector3(0.0, 1.0, 0.0))
	camera.make_current()
	var stand_in: Node3D = Node3D.new()
	stand_in.position = middle
	add_child(stand_in)
	crowd.player = stand_in
	crowd.populate(120, 9)
	eq(crowd.aliens.size(), 120, "a hundred and twenty guests fit in the room")
	for alien: Alien in crowd.aliens:
		var at: Vector2 = Vector2(alien.home.x, alien.home.z)
		if not crowd.plan.hall.has_point(at) and not crowd.plan.lobby.has_point(at):
			check(false, "one of them stands outside the hall and the lobby")

	var ranked: Callable = func() -> bool:
		var slow: int = 0
		for alien: Alien in crowd.aliens:
			if alien.interval > 0.0:
				slow += 1
		# The bodies go to the guests round the player, as many as there are
		# up to the most the crowd lends that way.
		var lent: int = crowd.bodies_lent()
		return slow > 20 and lent > 0 and lent == mini(Crowd.BODIES, crowd.split.aware.size())
	check(await _until(ranked), "the far ones are run less often, and bodies go to those near")
	var nearest: Alien = crowd.aliens[0]
	for alien: Alien in crowd.aliens:
		var gap: float = alien.position.distance_to(stand_in.position)
		if gap < nearest.position.distance_to(stand_in.position):
			nearest = alien
		if alien.aware:
			eq(alien.interval, 0.0, "whoever the player is next to is run every frame")
		if alien.interval > 0.0 and alien.fine:
			check(false, "an alien run less often still fusses with its eyes")
	check(nearest.body != null, "the alien nearest the player has a body")
	check(nearest.aware, "and knows about the player")
	var ran: Array[int] = [0, 0]
	var counted: Callable = func() -> bool:
		ran[0] += crowd.ran
		ran[1] += 1
		return ran[1] >= 60
	await _until(counted)
	check(
		ran[0] < 60 * 120 * 0.8,
		"fewer are run a frame than there are (%s of 120)" % (ran[0] / 60.0)
	)

	crowd.plain = true
	var all: Callable = func() -> bool: return crowd.ran == 120
	check(await _until(all), "with the tricks off every one is run every frame")
	crowd.populate(FEW, 9)
	eq(crowd.bodies_lent(), FEW, "a small crowd again: everybody has a body")
	Music.set_playing(false)


func test_an_alien_between_the_camera_and_the_player_turns_see_through() -> void:
	await _start(_beat())
	var crowd: Crowd = Crowd.new()
	crowd.guests = 0
	add_child(crowd)
	crowd.populate(40, 3)
	var alien: Alien = crowd.aliens[0]
	var other: Alien = crowd.aliens[1]
	for candidate: Alien in crowd.aliens:
		if candidate.home.distance_to(alien.home) > other.home.distance_to(alien.home):
			other = candidate
	var stand_in: Node3D = Node3D.new()
	add_child(stand_in)
	stand_in.position = alien.home + Vector3(0.0, 0.0, -1.6)
	crowd.player = stand_in
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(alien.home + Vector3(0.0, 1.0, 1.5), stand_in.position)
	camera.make_current()
	var thin: Callable = func() -> bool: return alien.faded() < Crowd.SEE_THROUGH + 0.05
	check(await _until(thin), "in the way of the camera it turns see-through")
	var shown: float = _a_part(alien).get_instance_shader_parameter(CreatureParts.FADE)
	check(shown < 0.5, "all of its parts do (%s)" % shown)
	near(other.faded(), 1.0, 0.0001, "one that is not in the way stays as it is")

	# The camera goes up: it looks over the alien's head now.
	camera.look_at_from_position(
		alien.home + Vector3(0.0, alien.tall + 6.0, 1.5), stand_in.position
	)
	var solid: Callable = func() -> bool: return alien.faded() == 1.0
	check(await _until(solid), "and comes back when the view is clear")

	# Right beside the lens, though not between it and the player.
	var beside: float = other.radius + 0.6
	stand_in.position = other.home + Vector3(3.0, 0.0, beside)
	camera.look_at_from_position(
		other.home + Vector3(0.0, other.tall * 0.5, beside), stand_in.position
	)
	var ghostly: Callable = func() -> bool: return other.faded() < 0.8
	check(await _until(ghostly), "one right in front of the lens fades too")
	check(other.faded() > Crowd.SEE_THROUGH - 0.01, "but never away altogether")
	Music.set_playing(false)


# --- helpers ---


## An alien with a dance set by hand: it listens to the kick and bounces on
## every beat, nothing else, as a good dancer of one move (whose sizes are
## the style's own).
func _bouncer() -> Alien:
	var alien: Alien = Alien.new(11)
	var style: DanceStyle = alien.style
	style.skill = DanceStyle.Skill.GOOD
	style.moves = 1
	style.ear = DanceClock.Ear.KICK
	style.lazy = 0.6
	style.punch = 0.0
	style.groove = DanceStyle.Groove.BOUNCE
	style.groove_beats = 1.0
	style.groove_late = 0.0
	style.groove_size = 1.0
	style.crouch = 0.0
	style.arms = DanceStyle.Arms.HANG
	style.head = DanceStyle.Head.STILL
	style.accent = DanceStyle.Accent.NONE
	add_child(alien)
	alien.place(Vector3.ZERO, 0.0)
	return alien


## Run an alien as a crowd would, frame after frame, until something is so.
func _dancing(alien: Alien, condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + PATIENCE_MSEC
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		DanceClock.now().tick(delta)
		alien.update(delta)
		if await condition.call():
			return true
	return false


## Until how hard the room dances (`DanceClock.energy`) has stopped
## changing: it follows how much music there is, which takes seconds to
## settle after the music starts or a part goes quiet.
func _settled() -> bool:
	var clock: DanceClock = DanceClock.now()
	var deadline: int = Time.get_ticks_msec() + PATIENCE_MSEC
	var was: float = -1.0
	while Time.get_ticks_msec() < deadline:
		var now: float = clock.energy
		if absf(now - was) < 0.01:
			return true
		was = now
		var until: int = Time.get_ticks_msec() + 400
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
			clock.tick(get_process_delta_time())
	return false


## How far it is asked to drop its hips on the beat, at the most over a few
## frames. The clock reads the song as ever (how alive each ear is, how hard
## the room dances), but before the alien dances its beat is put just before
## a bar line, so that the dance is exactly on it: in a test the beat moves in
## jumps of a whole mix (about 93 ms, a third of a beat at 240 a minute), so a
## bounce read as it comes is seen anywhere from on the hit to a third of a
## beat after it, and how deep it looked depended on where the jumps fell.
func _drop_on_the_beat(alien: Alien) -> float:
	var clock: DanceClock = DanceClock.now()
	var deepest: float = 0.0
	for frame: int in 30:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		clock.tick(delta)
		clock.beat = DanceClock.BEATS_A_BAR * 16.0 - Dance.AHEAD * clock.beats_a_second
		alien.update(delta)
		deepest = maxf(deepest, -alien.pose.hips.y)
	return deepest


## Whether something becomes so within `seconds` by the clock on the wall.
func _within(seconds: float, condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## The same with nobody dancing: only the clock.
func _ticking(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + PATIENCE_MSEC
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		DanceClock.now().tick(get_process_delta_time())
		if condition.call():
			return true
	return false


## The lowest and the highest the top of its head gets in about half a
## second.
func _crown_range(alien: Alien) -> Vector2:
	var low: float = INF
	var high: float = -INF
	var until: int = Time.get_ticks_msec() + 600
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		DanceClock.now().tick(delta)
		alien.update(delta)
		var top: float = alien.crown().y
		low = minf(low, top)
		high = maxf(high, top)
	return Vector2(low, high)


func _mean(values: Array[float]) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / maxf(values.size(), 1.0)


func _crowd_of(main: Node) -> Crowd:
	for child: Node in main.get_children():
		if child is PartyRoom:
			return (child as PartyRoom).crowd
	return null


## What a crowd is, alien by alien, for comparing two.
func _portrait(crowd: Crowd) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for alien: Alien in crowd.aliens:
		(
			all
			. append(
				{
					"seed": alien.recipe.seed,
					"recipe": alien.recipe.to_dict(),
					"dance": alien.style.to_dict(),
					"home": alien.home,
					"yaw": alien.home_yaw,
				}
			)
		)
	return all


func _a_part(creature: Creature) -> GeometryInstance3D:
	return creature.find_children("*", "MeshInstance3D", true, false)[0]
