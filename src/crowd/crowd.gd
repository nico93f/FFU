class_name Crowd
extends Node3D
## The guests: a crowd of `Alien`s made from one seed, and everything that
## makes a crowd cheaper than its aliens added up.
##
## Add it to a room after saying where they may stand (`floor_area`, `hall`,
## `lane`, `keep_clear`) and where the music comes from (`stage`). It makes
## `COUNT` aliens from a seed that is different every time the game starts.
## `--alien-seed=N` on the command line fixes the seed and `--aliens=N` the
## number (`tools/shot.sh --arg alien-seed=7 --arg aliens=100`); in code,
## `populate(count, seed)`. `--alien-cast=16,80,239` puts the aliens with
## those seeds of their own in the crowd, in place of its first few: for a
## look at a favourite from the line-up in the room.
##
## What it does for them, so that a room can hold hundreds:
## - It reads the song once a frame for everybody (`DanceClock`).
## - It runs them, each as often as it deserves: every frame near the camera,
##   every second or third frame further off, a few times a second out of
##   sight, and without their eyes and antennae when nobody could tell
##   (`NEAR`, `MIDDLE` and the intervals below).
## - The glow that follows the keys is one number for the whole crowd, set
##   once a frame (the shader global `crowd_glow`), not once a part.
## - Only the aliens near the player are told about them (`AWARE`).
## - Physics bodies come from a small pool (`BODIES`) and are lent to the
##   aliens nearest the player. With no more aliens than bodies everybody
##   has one.
##
## Reads `Music` (through `DanceClock`) and the camera; finds the player by
## itself (a `Player` beside the room it is in), or is told (`player`).

const COUNT: int = 11
const SEED_ARG: String = "--alien-seed="
const COUNT_ARG: String = "--aliens="
const CAST_ARG: String = "--alien-cast="
## `--alien-plain`: no tricks, every alien in full every frame. For
## measuring what the tricks save.
const PLAIN_ARG: String = "--alien-plain"
const GLOW: StringName = &"crowd_glow"
## How much brighter the crowd is with the keys at their loudest: this is
## added to each alien's own glow (about 0.3).
const KEYS_GLOW: float = 1.1

## How far apart they stand when there is room, and how many tries a spot
## gets before they are allowed closer.
const ELBOW_ROOM: float = 1.25
const SPOT_TRIES: int = 40
## More than this many do not fit on the dance floor: they get the hall.
const FLOOR_HOLDS: int = 14
## How many of them face the stage (give or take `FACING_SPREAD`); the rest
## face anywhere.
const FACE_STAGE: float = 0.45
const FACING_SPREAD: float = 0.6

## Nearer the camera than `NEAR`, an alien is run every frame, with
## everything. Up to `MIDDLE` every `MIDDLE_EVERY` seconds, beyond that every
## `FAR_EVERY`, and outside the picture every `UNSEEN_EVERY`; all three
## without eyes and extras. Anything within `ALWAYS` of the camera counts as
## near even behind it: it is in the picture as soon as the camera turns.
const NEAR: float = 7.0
const MIDDLE: float = 14.0
const ALWAYS: float = 3.0
const MIDDLE_EVERY: float = 0.03
const FAR_EVERY: float = 0.047
const UNSEEN_EVERY: float = 0.24
## How much wider than the picture the cone is that counts as seen, in
## radians.
const VIEW_MARGIN: float = 0.25
## How many aliens are looked at again each frame, to decide the above.
const RANKED_A_FRAME: int = 48
## No more than this many are run in one frame, apart from the near ones,
## who always are. With more than that due, the far ones take turns: a
## bigger crowd gets choppier at the back, not slower at the front.
const MOST_A_FRAME: int = 90

## An alien this near the player is told about them.
const AWARE: float = 4.4
## An alien between the camera and the player is this much there, and it
## counts as between when it is this near the line from one to the other.
const SEE_THROUGH: float = 0.28
const IN_THE_WAY: float = 0.3
## An alien this near the camera (its edge, in metres) is as see-through as
## it gets, and from this far it is all there.
const FILLS_THE_PICTURE: Vector2 = Vector2(0.4, 1.3)
## How many physics bodies there are to lend, and how often they are handed
## round.
const BODIES: int = 16
const BODIES_EVERY: float = 0.2

var aliens: Array[Alien] = []
## The seed the crowd was made from. `seed` is a function in GDScript.
var crowd_seed: int = 0
## Where they stand when few (the dance floor) and when many (the hall), on
## the floor's x and z; a lane across both that stays free (`lane.x` its
## middle, `lane.y` half its width); and spots to keep clear (x and z, with
## the radius in y).
var floor_area: Rect2 = Rect2(-4.0, -4.0, 8.0, 8.0)
var hall: Rect2 = Rect2(-8.0, -8.0, 16.0, 16.0)
var lane: Vector2 = Vector2.ZERO
var keep_clear: Array[Vector3] = []
## Where the music comes from: many of them face it.
var stage: Vector3 = Vector3.INF
## Whom they notice. Found by itself if nobody says.
var player: Node3D = null
## What is added to every alien's glow right now.
var glow: float = 0.0
## No tricks: every alien in full every frame.
var plain: bool = false
## For measuring: how many aliens were run in the last frame, and how many
## microseconds the crowd took over it.
var ran: int = 0
var spent: int = 0

var _populated: bool = false
var _cursor: int = 0
var _first: int = 0
var _aware: Array[Alien] = []
var _bodies: Array[AnimatableBody3D] = []
var _shapes: Array[CollisionShape3D] = []
## Who has each body, or null.
var _lent: Array[Alien] = []
var _bodies_in: float = 0.0
var _player_was: Vector3
var _player_known: bool = false


func _ready() -> void:
	if _populated:
		return
	var count: int = COUNT
	var from_seed: int = randi() % 1000000
	var given: bool = false
	var cast: PackedInt32Array = PackedInt32Array()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(SEED_ARG):
			from_seed = arg.trim_prefix(SEED_ARG).to_int()
			given = true
		elif arg.begins_with(COUNT_ARG):
			count = maxi(arg.trim_prefix(COUNT_ARG).to_int(), 0)
		elif arg.begins_with(CAST_ARG):
			for one: String in arg.trim_prefix(CAST_ARG).split(",", false):
				cast.append(one.to_int())
		elif arg == PLAIN_ARG:
			plain = true
	populate(count, from_seed, cast)
	if not given and DisplayServer.get_name() != "headless":
		print("aliens: seed %d (--alien-seed=%d brings these back)" % [from_seed, from_seed])


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(GLOW, 0.0)


## Make the crowd anew: `count` aliens from `from_seed`. The same seed gives
## the same aliens on the same spots, dancing the same dances. The first of
## them are the aliens whose own seeds are in `cast`, if any.
func populate(count: int, from_seed: int, cast: PackedInt32Array = PackedInt32Array()) -> void:
	_populated = true
	for index: int in _bodies.size():
		_take_back(index)
	for alien: Alien in aliens:
		alien.free()
	aliens.clear()
	_aware.clear()
	_cursor = 0
	crowd_seed = from_seed
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = from_seed * 48271 + 11
	var seeds: PackedInt32Array = PackedInt32Array()
	for index: int in count:
		var drawn: int = rng.randi_range(1, 999999)
		seeds.append(cast[index] if index < cast.size() else drawn)
	var spots: Array[Vector3] = _spots(count, rng)
	for index: int in count:
		var alien: Alien = Alien.new(seeds[index])
		alien.stage = stage
		add_child(alien)
		alien.place(spots[index], _facing(spots[index], rng))
		# Not everybody on the same frame.
		alien.waited = rng.randf() * FAR_EVERY
		aliens.append(alien)
	_lend_to_all()


## The alien made from that seed, if it is in the crowd.
func find(alien_seed: int) -> Alien:
	for alien: Alien in aliens:
		if alien.recipe.seed == alien_seed:
			return alien
	return null


## How many aliens have a physics body right now.
func bodies_lent() -> int:
	var lent: int = 0
	for alien: Alien in aliens:
		if alien.body != null:
			lent += 1
	return lent


func _process(delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	DanceClock.now().tick(delta)
	glow = Music.level(&"keys") * KEYS_GLOW
	RenderingServer.global_shader_parameter_set(GLOW, glow)
	if not is_instance_valid(player):
		player = _find_player() if Engine.get_process_frames() % 20 == 0 else null

	var who: Vector3 = Vector3.ZERO
	var moving: Vector3 = Vector3.ZERO
	if player != null:
		who = to_local(player.global_position)
		if _player_known and delta > 0.0:
			moving = (who - _player_was) / delta
		_player_was = who
		_player_known = true
	var camera: Camera3D = get_viewport().get_camera_3d()
	_rank(camera, who)
	if player != null and camera != null:
		_clear_the_view(to_local(camera.global_position), who)

	# Whoever is due is run, the near ones always and the others until the
	# frame has had its share; whoever was left out is first in line next
	# frame.
	ran = 0
	var count: int = aliens.size()
	var index: int = _first if _first < count else 0
	var left_out: int = -1
	for step: int in count:
		var alien: Alien = aliens[index]
		index += 1
		if index == count:
			index = 0
		alien.waited += delta
		if alien.waited < alien.interval:
			continue
		if ran >= MOST_A_FRAME and alien.interval > 0.0 and not plain:
			if left_out < 0:
				left_out = index - 1 if index > 0 else count - 1
			continue
		if alien.aware:
			alien.notice(who, moving)
		alien.update(alien.waited)
		alien.waited = 0.0
		ran += 1
	if left_out >= 0:
		_first = left_out

	_bodies_in -= delta
	if _bodies_in <= 0.0 and aliens.size() > BODIES:
		_bodies_in = BODIES_EVERY
		_lend_to_nearest(who)
	spent = Time.get_ticks_usec() - began


## The bodies go where their aliens went.
func _physics_process(_delta: float) -> void:
	for index: int in _bodies.size():
		var alien: Alien = _lent[index]
		if alien == null:
			continue
		var at: Vector3 = Vector3(alien.position.x, alien.home.y, alien.position.z)
		if not _bodies[index].position.is_equal_approx(at):
			_bodies[index].position = at


# --- how often each is run ---


## Look again at a few of them: how far from the camera, in the picture or
## not, near the player or not.
func _rank(camera: Camera3D, who: Vector3) -> void:
	var count: int = aliens.size()
	if count == 0:
		return
	var eye: Vector3 = Vector3.ZERO
	var ahead: Vector3 = Vector3.FORWARD
	var cone: float = -1.0
	if camera != null:
		var view: Transform3D = global_transform.affine_inverse() * camera.global_transform
		eye = view.origin
		ahead = -view.basis.z
		var size: Vector2 = get_viewport().get_visible_rect().size
		var corner: float = sqrt(1.0 + pow(size.x / maxf(size.y, 1.0), 2.0))
		cone = cos(minf(atan(tan(deg_to_rad(camera.fov) * 0.5) * corner) + VIEW_MARGIN, PI))
	for step: int in mini(count, RANKED_A_FRAME):
		_cursor = (_cursor + 1) % count
		var alien: Alien = aliens[_cursor]
		var to: Vector3 = alien.position - eye
		to.y += alien.tall * 0.5
		var away: float = to.length()
		var every: float = 0.0
		if not plain and camera != null and away > ALWAYS:
			if to.dot(ahead) < away * cone:
				every = UNSEEN_EVERY
			elif away > MIDDLE:
				every = FAR_EVERY
			elif away > NEAR:
				every = MIDDLE_EVERY
		var aware: bool = (
			player != null
			and Vector2(who.x - alien.position.x, who.z - alien.position.z).length() < AWARE
		)
		# Whoever the player is next to is never neglected.
		if aware:
			every = 0.0
		if every != alien.interval:
			alien.interval = every
			alien.fine = every == 0.0
		if aware != alien.aware:
			alien.aware = aware
			if aware:
				_aware.append(alien)
			else:
				_aware.erase(alien)
				alien.forget()
				alien.fade_to(1.0)


## Whoever stands between the camera and the player turns see-through, and
## so does anybody right in front of the lens.
func _clear_the_view(eye: Vector3, who: Vector3) -> void:
	var from: Vector2 = Vector2(eye.x, eye.z)
	var along: Vector2 = Vector2(who.x, who.z) - from
	var length: float = maxf(along.length_squared(), 0.0001)
	for alien: Alien in _aware:
		var at: Vector2 = Vector2(alien.position.x, alien.position.z)
		var part: float = clampf((at - from).dot(along) / length, 0.0, 1.0)
		var off: float = at.distance_to(from + along * part) - alien.radius
		# Not if it stands beside or behind the player, and not if the line
		# passes over its head.
		var line_height: float = lerpf(eye.y, who.y + 0.9, part)
		var top: float = alien.position.y + alien.tall + 0.2
		var clear: float = 1.0
		if part < 0.9 and line_height < top:
			clear = smoothstep(0.0, IN_THE_WAY, off)
		# Right in front of the lens it fills the picture, wherever the
		# player is.
		if eye.y < top:
			var close: float = at.distance_to(from) - alien.radius
			clear = minf(clear, smoothstep(FILLS_THE_PICTURE.x, FILLS_THE_PICTURE.y, close))
		alien.fade_to(lerpf(SEE_THROUGH, 1.0, clear))


# --- the player ---


## The player is whoever is a `Player` beside this, or beside whatever this
## is in: the room is beside them in the game.
func _find_player() -> Node3D:
	var node: Node = get_parent()
	while node != null:
		for child: Node in node.get_children():
			if child is Player:
				return child
		node = node.get_parent()
	return null


# --- physics bodies, lent ---


## Few enough that everybody has a body, always.
func _lend_to_all() -> void:
	for index: int in _bodies.size():
		_take_back(index)
	if aliens.size() > BODIES:
		return
	for index: int in aliens.size():
		_lend(index, aliens[index])


## More aliens than bodies: they go to the ones nearest the player.
func _lend_to_nearest(who: Vector3) -> void:
	var nearest: Array[Alien] = _aware.duplicate()
	if nearest.size() > BODIES:
		var by_distance: Callable = func(one: Alien, other: Alien) -> bool:
			return one.position.distance_squared_to(who) < other.position.distance_squared_to(who)
		nearest.sort_custom(by_distance)
		nearest.resize(BODIES)
	var free: Array[int] = []
	for index: int in range(BODIES - 1, -1, -1):
		if index < _lent.size() and _lent[index] != null and nearest.has(_lent[index]):
			continue
		if index < _lent.size():
			_take_back(index)
		free.append(index)
	for alien: Alien in nearest:
		if alien.body == null and not free.is_empty():
			_lend(free.pop_back(), alien)


## Give an alien the body with that number, making it if it is not there
## yet: a pillar its width and height that things bump into.
func _lend(index: int, alien: Alien) -> void:
	while _bodies.size() <= index:
		var made: AnimatableBody3D = AnimatableBody3D.new()
		made.sync_to_physics = false
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = CylinderShape3D.new()
		collider.disabled = true
		made.add_child(collider)
		add_child(made)
		_bodies.append(made)
		_shapes.append(collider)
		_lent.append(null)
	var pillar: CylinderShape3D = _shapes[index].shape
	pillar.radius = alien.radius
	pillar.height = alien.tall
	_shapes[index].position.y = alien.tall * 0.5
	_shapes[index].disabled = false
	_bodies[index].position = Vector3(alien.position.x, alien.home.y, alien.position.z)
	_lent[index] = alien
	alien.body = _bodies[index]


func _take_back(index: int) -> void:
	if _lent[index] != null:
		_lent[index].body = null
		_lent[index] = null
	_shapes[index].disabled = true


# --- where they stand ---


## A spot for each: anywhere in the area that is not in the lane, not on a
## spot to keep clear and not on top of somebody else.
func _spots(count: int, rng: RandomNumberGenerator) -> Array[Vector3]:
	var area: Rect2 = floor_area if count <= FLOOR_HOLDS else hall
	var gap: float = minf(ELBOW_ROOM, sqrt(area.get_area() / maxf(count, 1.0)) * 0.75)
	var spots: Array[Vector3] = []
	var tries: int = 0
	while spots.size() < count:
		tries += 1
		if tries > SPOT_TRIES:
			# No room left at this distance: closer together, then.
			gap *= 0.9
			tries = 0
		var spot: Vector3 = Vector3(
			rng.randf_range(area.position.x, area.end.x),
			0.0,
			rng.randf_range(area.position.y, area.end.y)
		)
		if absf(spot.x - lane.x) < minf(lane.y, gap):
			continue
		var taken: bool = false
		for clear: Vector3 in keep_clear:
			if Vector2(spot.x - clear.x, spot.z - clear.z).length() < clear.y:
				taken = true
				break
		if taken:
			continue
		for other: Vector3 in spots:
			if other.distance_squared_to(spot) < gap * gap:
				taken = true
				break
		if taken:
			continue
		spots.append(spot)
		tries = 0
	return spots


## Which way the alien on a spot faces: most of them the stage, more or
## less.
func _facing(spot: Vector3, rng: RandomNumberGenerator) -> float:
	if stage == Vector3.INF or rng.randf() > FACE_STAGE:
		return rng.randf_range(-PI, PI)
	var to: Vector3 = stage - spot
	return atan2(-to.x, -to.z) + rng.randf_range(-FACING_SPREAD, FACING_SPREAD)
