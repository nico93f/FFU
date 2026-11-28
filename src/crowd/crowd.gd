class_name Crowd
extends Node3D
## The guests: a crowd of `Alien`s made from one seed, and everything that
## makes a crowd cheaper than its aliens added up.
##
## Add it to a room after saying where they may stand and how high the floor
## is where it is not flat (`plan`, a `GuestFloor`) and where the music comes
## from (`stage`). It makes `COUNT` aliens from a seed that is different every
## time the game starts.
## `--alien-seed=N` on the command line fixes the seed and `--aliens=N` the
## number (`tools/shot.sh --arg alien-seed=7 --arg aliens=100`); in code,
## `populate(count, seed)`. `--alien-cast=16,80,239` puts the aliens with
## those seeds of their own in the crowd, in place of its first few: for a
## look at a favourite from the line-up in the room.
##
## What it does for them, so that a room can hold a thousand:
## - It reads the song once a frame for everybody (`DanceClock`).
## - Only the aliens near the camera, and whoever something happens to, are
##   built and run as themselves; the rest are danced and drawn by the
##   graphics card, with no nodes and no script (`NearAndFar`, `FarCrowd`).
## - It runs the near ones, each as often as it deserves: every frame near
##   the camera, every second or third frame further off, a few times a
##   second out of sight, and without their eyes and antennae when nobody
##   could tell (`NEAR`, `MIDDLE` and the intervals below).
## - The glow that follows the keys is one number for the whole crowd, set
##   once a frame (the shader global `crowd_glow`), not once a part.
## - Only the aliens near the player are told about them (`AWARE`).
## - Physics bodies (`AlienBody`) come from a pool and are lent to the aliens
##   that need one: the `BODIES` nearest the player, whoever a loose thing is
##   flying or rolling towards (found through a grid over the floor, see
##   `_scan`), and whoever is a rigid body just now: knocked over, thrown,
##   afloat. With no more aliens than `BODIES` everybody has one, always.
##   Never more than `BODIES_MOST` at once.
##
## More guests can be asked in while the room is going (`invite`): each
## drops in where it is told, finds itself a free spot on the dance floor and
## walks there, and from then on is one of the crowd. `put_back` sends them
## away again.
##
## It is also where the aliens meet the physical world:
## - Every physics frame it looks at the loose things that are awake
##   (`Thing.loose`) and at the aliens they are about to touch, and decides
##   from the blow (the thing's weight times how fast it closes, against the
##   alien's weight) what the alien does: flinch, stagger back, go flat under
##   it, or go over (`Alien.knock`: from then on a rigid body, until it has
##   come to rest and got up).
## - An alien's body is a `Thing`, so the player's hands take it like any
##   other; the crowd hears of it from the `Grabber` (`grabbed`, `released`).
## - While the world is weightless (`Liftoff`) it lifts everybody off the
##   floor, lets the air move them (`Liftoff.pull`), keeps them more or less
##   the right way up, and steers them back over their own spots before they
##   come down.
##
## Reads `Music` (through `DanceClock`), `Liftoff` and the camera; finds the
## player by itself (a `Player` beside the room it is in), or is told
## (`player`).

## How many there are unless somebody says otherwise: the playground's
## guests (iteration 8), most on the dance floor and a few in the lobby.
const COUNT: int = 400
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
## At least this many stand on the dance floor (`plan.floor_area`) while
## there are that many; how many more do, and how many stand about in the
## lobby, the plan says (`GuestFloor.counts`).
const FLOOR_HOLDS: int = 28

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
## With this many aliens or fewer everybody has a physics body, always; with
## more, this many go to the aliens nearest the player. They are handed
## round every `BODIES_EVERY` seconds.
const BODIES: int = 16
const BODIES_EVERY: float = 0.2
## The most bodies out at once, whatever is going on. Past it, an alien that
## should be knocked over only flinches, and one that should float goes up
## and down on its spot with nothing to bump into.
const BODIES_MOST: int = 128
## An alien keeps a body it was lent because something flew past for this
## long after.
const KEPT_FOR: float = 1.0

# --- being hit ---
## How far ahead of a flying thing aliens are given bodies, in seconds of
## its flight, and how near counts as near anyway.
const AHEAD: float = 0.25
const NEARBY: float = 0.5
## Closing slower than this, a thing is leaning on an alien, not hitting it.
const BLOW: float = 0.4
## The lightest blow that is felt at all, in kilograms times metres a second:
## a beach ball that was thrown, not one that rolled up.
const FLINCH: float = 0.9
## What the blow would do to the alien's speed if it were free, in metres a
## second: from `STAGGER` it is knocked back a step or more, from
## `KNOCK_OVER` off its feet.
const STAGGER: float = 0.25
const KNOCK_OVER: float = 0.6
## How far a blow shoves it across the floor: the lightest stagger and the
## heaviest.
const SHOVE: Vector2 = Vector2(0.25, 1.1)
## Knocked over, it leaves faster than the blow alone would send it (funny
## first), never faster than `KNOCK_FASTEST`, and with a hop and a spin.
const KNOCK_BOOST: float = 1.7
const KNOCK_FASTEST: float = 6.5
const KNOCK_HOP: Vector2 = Vector2(1.2, 4.5)
const KNOCK_SPIN: Vector2 = Vector2(3.0, 11.0)
## How much of its blow a flying guest passes on to the guest it hits.
const PASSED_ON: float = 0.4
## The blow that dazes it for longest.
const HARDEST: float = 3.0
## How fast what lay on a flattened alien is thrown off when it pops up:
## away, and up.
const POP: Vector2 = Vector2(1.6, 3.4)
## How long before the same alien can be struck again.
const STRUCK_AGAIN: float = 0.35
## A blow from this far above (the y of the direction it came from) lands
## on its head.
const FROM_ABOVE: float = 0.75

# --- weightless ---
## How fast a floating alien turns the right way up again, in radians a
## second for every radian it leans, and how firmly it is held to that
## (per second) afloat and coming down.
const RIGHTING: float = 2.2
const RIGHTING_AFLOAT: float = 1.3
const RIGHTING_LANDING: float = 6.0
## How fast it turns on itself up there, against the turn of the room.
const TURNS: float = 2.0
## For the last so many bars of the moment, and on the way down, everybody
## is drawn back over their own spot: how hard (per second squared), how
## much that is damped, and the most it may pull.
const HOMING_BARS: float = 1.0
const HOMING: Vector2 = Vector2(2.4, 1.7)
const HOMING_MOST: float = 7.0

var aliens: Array[Alien] = []
## Who is near and who is far, and the graphics card's far crowd.
var split: NearAndFar
var far: FarCrowd
## The guests the player has put on the room's star spots (iteration 9,
## package D), and catching them; the room gives it its spots.
var stars: StarSpots
## The seed the crowd was made from. `seed` is a function in GDScript.
var crowd_seed: int = 0
## Where they may stand: the dance floor, the hall, what is not floor, the
## aisles, how high the floor is. The room fills it in.
var plan: GuestFloor = GuestFloor.new()
## Where the music comes from: many of them face it.
var stage: Vector3 = Vector3.INF
## What its guests wear: a party's odds, nearly everybody dressed (a crowd
## somewhere else would be handed `ItemRanges.new()`, one in five). Set
## before it is populated.
var dress: ItemRanges = ItemRanges.party()
## What the guests standing about in the lobby (`plan.lobby`) wear, and how
## they move: the plain odds, and no dancing (`DanceRanges.still`).
var lobby_dress: ItemRanges = ItemRanges.new()
var lobby_moves: DanceRanges = DanceRanges.still()
## How many it makes when it enters the tree, unless it was populated before
## or the command line says (`--aliens=N`).
var guests: int = COUNT
## Whom they notice. Found by itself if nobody says.
var player: Node3D = null
## What is added to every alien's glow right now.
var glow: float = 0.0
## No tricks: every alien in full every frame.
var plain: bool = false:
	set(on):
		plain = on
		split.plain = on
## For measuring: how many aliens were run in the last frame, and how many
## microseconds the crowd took over it.
var ran: int = 0
var spent: int = 0
## The same for its physics frame: bodies, blows, floating.
var spent_on_physics: int = 0
## How long making the crowd took, in microseconds (`populate`).
var made_in: int = 0

var _populated: bool = false
## The guests asked in after the crowd was made, and the dice for their seeds.
var _invited: Array[Alien] = []
var _guest_dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _first: int = 0
## Bodies nobody has: out of the tree, so the physics engine does not know
## them.
var _spare: Array[AlienBody] = []
## Who has a body; who is a rigid body right now; who is not near their
## spot (so that the grid cannot find them); who floats without a body.
var _bodied: Array[Alien] = []
var _loose: Array[Alien] = []
var _astray: Array[Alien] = []
var _faking: Array[Alien] = []
## Who stands in each square of the floor.
var _grid: CrowdGrid = CrowdGrid.new()
var _bodies_in: float = 0.0
var _player_was: Vector3
var _player_known: bool = false
## The player's hands, and the alien they are about to take.
var _hands: Grabber = null
var _eyed: Alien = null
## Seconds of physics this crowd has seen.
var _now: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if _populated:
		return
	var count: int = guests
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


func _init() -> void:
	far = FarCrowd.new()
	add_child(far)
	stars = StarSpots.new(self)
	add_child(stars)
	split = NearAndFar.new(far)
	Liftoff.began.connect(_on_liftoff)
	Liftoff.pushed.connect(_on_push)
	Liftoff.ended.connect(_on_landing)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(GLOW, 0.0)


func _notification(what: int) -> void:
	# Spare bodies are in no tree, so nobody frees them but the crowd.
	if what == NOTIFICATION_PREDELETE:
		for body: AlienBody in _spare:
			body.free()


## Make the crowd anew: `count` aliens from `from_seed`. The same seed gives
## the same aliens on the same spots, dancing the same dances. The first of
## them are the aliens whose own seeds are in `cast`, if any.
func populate(count: int, from_seed: int, cast: PackedInt32Array = PackedInt32Array()) -> void:
	var began: int = Time.get_ticks_usec()
	_populated = true
	stars.clear()
	for alien: Alien in _bodied.duplicate():
		_take_back(alien)
	for alien: Alien in aliens:
		alien.free()
	aliens.clear()
	_invited.clear()
	_guest_dice.seed = from_seed * 7919 + 3
	_loose.clear()
	_astray.clear()
	_faking.clear()
	_grid.clear()
	_eyed = null
	crowd_seed = from_seed
	_dice.seed = from_seed * 131 + 7
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = from_seed * 48271 + 11
	var seeds: PackedInt32Array = PackedInt32Array()
	for index: int in count:
		var drawn: int = rng.randi_range(1, 999999)
		seeds.append(cast[index] if index < cast.size() else drawn)
	# Where they stand, and which way they face (the plan's `yaws`).
	var spots: Array[Vector3] = plan.spots(count, rng, stage)
	var seen_from: Vector3 = (
		to_local(player.global_position) if is_instance_valid(player) else stage
	)
	var near: Array[bool] = split.start_near(spots, seen_from)
	# Friends dance to the time of the first of their ring.
	var first_friends: Dictionary[Vector3, DanceStyle] = {}
	for index: int in count:
		# In a group in the lobby: dressed plainly, standing, facing the group.
		var middle: Vector3 = plan.gathered[index]
		var alien: Alien = (
			Alien.new(seeds[index], null, dress)
			if middle == Vector3.INF
			else Alien.new(seeds[index], null, lobby_dress, lobby_moves)
		)
		var ring: Vector3 = plan.friends[index]
		if first_friends.has(ring):
			GuestFloor.keep_time(alien.style, first_friends[ring])
		elif ring != Vector3.INF:
			first_friends[ring] = alien.style
		# The card reads its dance now: after the time is set.
		if not near[index]:
			split.put_away(alien)
		alien.stage = stage if middle == Vector3.INF else middle + Vector3.UP * 1.2
		alien.ground = plan.ground
		add_child(alien)
		alien.place(spots[index], plan.yaws[index])
		alien.elbow = plan.elbow(alien.home, alien.radius)
		# Not everybody on the same frame.
		alien.waited = rng.randf() * FAR_EVERY
		aliens.append(alien)
		_grid.file(alien, spots[index])
	split.reset(aliens)
	made_in = Time.get_ticks_usec() - began
	if aliens.size() <= BODIES:
		for alien: Alien in aliens:
			_lend(alien)


## The alien made from that seed, if it is in the crowd.
func find(alien_seed: int) -> Alien:
	for alien: Alien in aliens:
		if alien.recipe.seed == alien_seed:
			return alien
	return null


## How many aliens have a physics body right now, and how many of those are
## rigid bodies (knocked over, thrown, afloat) and not pillars.
func bodies_lent() -> int:
	return _bodied.size()


func bodies_loose() -> int:
	var count: int = 0
	for alien: Alien in _bodied:
		if alien.mode == Alien.Mode.LOOSE:
			count += 1
	return count


## Everybody back on their own spot, on their feet, at once, and the guests
## that were asked in since gone again. The stars stay stars, on their star
## spots (their spots for now), even one that was asked in.
func put_back() -> void:
	for alien: Alien in _invited.duplicate():
		if alien.star == null:
			_invited.erase(alien)
			_send_away(alien)
	for alien: Alien in aliens:
		alien.place(alien.home, alien.home_yaw)
		_grid.file(alien, alien.home)
	_loose.clear()
	_astray.clear()
	_faking.clear()


## Ask another random guest in. It drops in at `at` (in the crowd's space),
## lands, finds itself a free spot on the dance floor (or anywhere in the
## hall if the floor is full), walks there and dances. Returns it.
func invite(at: Vector3) -> Alien:
	var alien: Alien = Alien.new(_guest_dice.randi_range(1, 999999), null, dress)
	alien.stage = stage
	alien.ground = plan.ground
	add_child(alien)
	var who: Vector3 = (
		to_local(player.global_position) if is_instance_valid(player) else Vector3.INF
	)
	var taken: Array[Vector3] = plan.taken(who, global_transform.affine_inverse())
	var spot: Vector3 = plan.free_spot(at, aliens, _guest_dice, taken)
	alien.place(spot, plan.face(spot, stage, _guest_dice))
	alien.elbow = plan.elbow(alien.home, alien.radius)
	aliens.append(alien)
	_invited.append(alien)
	_grid.file(alien, spot)
	split.reset_keeping()
	_lend(alien)
	alien.place(spot, alien.home_yaw, at)
	_stir(alien)
	if alien.mode == Alien.Mode.LOOSE:
		_set_loose(alien)
		# Into a weightless room: it floats with everybody else.
		if Liftoff.up:
			var high: float = maxf(Liftoff.height(_dice.randf()), alien.tall * 0.5 + 0.5)
			alien.lift(high, Vector3.ZERO, Vector3.ZERO)
	return alien


## How many guests have been asked in since the crowd was made.
func invited() -> int:
	return _invited.size()


## Give an alien another spot of its own, facing `yaw`, and put it there.
func move(alien: Alien, spot: Vector3, yaw: float) -> void:
	alien.place(spot, yaw)
	alien.elbow = plan.elbow(alien.home, alien.radius)
	_grid.file(alien, spot)
	far.home(alien)


## Knock an alien off its feet as a blow would: it leaves at `speed`,
## turning at `spin`. False if there was no body to lend it.
func knock(alien: Alien, speed: Vector3, spin: Vector3, daze: float = 0.5) -> bool:
	if alien.mode == Alien.Mode.HELD or not _lend(alien):
		return false
	split.near(alien)
	alien.knock(speed, spin, daze)
	_set_loose(alien)
	return true


func _process(delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	DanceClock.now().tick(delta)
	glow = Music.level(&"keys") * KEYS_GLOW
	RenderingServer.global_shader_parameter_set(GLOW, glow)
	if not is_instance_valid(player):
		player = _find_player() if Engine.get_process_frames() % 20 == 0 else null
		_hands = null
	if player != null and _hands == null:
		_meet(player)
	_mind_the_hands()

	var who: Vector3 = Vector3.ZERO
	var moving: Vector3 = Vector3.ZERO
	if player != null:
		who = to_local(player.global_position)
		if _player_known and delta > 0.0:
			moving = (who - _player_was) / delta
		_player_was = who
		_player_known = true
	var camera: Camera3D = get_viewport().get_camera_3d()
	split.tick(delta)
	split.look_at_some(self, camera, who)
	if player != null and camera != null:
		_clear_the_view(to_local(camera.global_position), who)

	# Whoever is due is run, the near ones always and the others until the
	# frame has had its share; whoever was left out is first in line next
	# frame. Only the ones that are built: the card runs the rest.
	ran = 0
	var running: Array[Alien] = split.running
	var count: int = running.size()
	var index: int = _first if _first < count else 0
	var left_out: int = -1
	for step: int in count:
		var alien: Alien = running[index]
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
	if _bodies_in <= 0.0:
		_bodies_in = BODIES_EVERY
		_hand_round(who)
	spent = Time.get_ticks_usec() - began


func _physics_process(delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	_now += delta
	# The bodies of those on their feet go where their aliens went. Only when
	# they did: a body that is moved keeps whatever leans on it awake.
	for alien: Alien in _bodied:
		if alien.mode == Alien.Mode.OWN or alien.mode == Alien.Mode.RISING:
			var at: Vector3 = alien.body_place().origin
			if not alien.body.position.is_equal_approx(at):
				alien.body.position = at
			if alien.popped:
				alien.popped = false
				_throw_off(alien)
	for alien: Alien in _astray:
		_grid.file(alien, alien.position)
	_move_the_loose(delta)
	_scan(delta)
	spent_on_physics = Time.get_ticks_usec() - began


# --- how often each is run ---


## Whoever stands between the camera and the player turns see-through, and
## so does anybody right in front of the lens.
func _clear_the_view(eye: Vector3, who: Vector3) -> void:
	var from: Vector2 = Vector2(eye.x, eye.z)
	var along: Vector2 = Vector2(who.x, who.z) - from
	var length: float = maxf(along.length_squared(), 0.0001)
	for alien: Alien in split.aware:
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


## The player's hands take an alien's body like any other thing: the crowd
## hears of it here.
func _meet(whom: Node3D) -> void:
	var person: Player = whom as Player
	if person == null or person.grabber == null:
		return
	_hands = person.grabber
	if not _hands.grabbed.is_connected(_on_grabbed):
		_hands.grabbed.connect(_on_grabbed)
		_hands.released.connect(_on_released)


## The alien the hands would take if they grabbed now knows it.
func _mind_the_hands() -> void:
	var eyed: Alien = null
	if is_instance_valid(_hands):
		# Taken before the crowd had met the hands: it is held all the same.
		var taken: AlienBody = _body_of(_hands.held)
		if taken != null and taken.alien.mode != Alien.Mode.HELD:
			_on_grabbed(taken)
		var body: AlienBody = _body_of(_hands.target)
		if body != null:
			eyed = body.alien
	if eyed == _eyed:
		return
	if _eyed != null:
		_eyed.eyed = false
	_eyed = eyed
	if eyed != null:
		eyed.eyed = true


## The body of one of this crowd's aliens, if that is what a thing is. (A
## `Variant`, because the hands may still remember a thing that was freed.)
func _body_of(thing: Variant) -> AlienBody:
	if not is_instance_valid(thing):
		return null
	var body: AlienBody = thing as AlienBody
	if body == null or body.alien == null or body.get_parent() != self:
		return null
	return body


func _on_grabbed(thing: Thing) -> void:
	var body: AlienBody = _body_of(thing)
	if body == null:
		return
	body.alien.picked_up()
	_stir(body.alien)


func _on_released(thing: Thing, _way: Grabber.Way) -> void:
	var body: AlienBody = _body_of(thing)
	if body == null:
		return
	body.alien.let_loose(Liftoff.up, Liftoff.height(_dice.randf()))
	_set_loose(body.alien)


# --- physics bodies, lent ---


## Hand the bodies round: to whoever needs one, and back from whoever no
## longer does.
func _hand_round(who: Vector3) -> void:
	for index: int in range(_astray.size() - 1, -1, -1):
		if _astray[index].at_home():
			_grid.file(_astray[index], _astray[index].home)
			_astray.remove_at(index)
	if aliens.size() <= BODIES:
		return
	var nearest: Array[Alien] = split.aware.duplicate()
	if nearest.size() > BODIES:
		var by_distance: Callable = func(one: Alien, other: Alien) -> bool:
			return one.position.distance_squared_to(who) < other.position.distance_squared_to(who)
		nearest.sort_custom(by_distance)
		nearest.resize(BODIES)
	for index: int in range(_bodied.size() - 1, -1, -1):
		var alien: Alien = _bodied[index]
		if alien.needs_body() or alien.wanted_until > _now or nearest.has(alien):
			continue
		_take_back(alien)
	for alien: Alien in nearest:
		_lend(alien)


## Give an alien a body, fitted to it, if it has none: a pillar where it
## stands. False if there are none left to give.
func _lend(alien: Alien) -> bool:
	if alien.body != null:
		return true
	if _bodied.size() >= BODIES_MOST or (alien.mode == Alien.Mode.OWN and _crowds_a_thing(alien)):
		return false
	var body: AlienBody = _spare.pop_back() if not _spare.is_empty() else AlienBody.new()
	body.fit(alien)
	alien.body = body
	body.stand(alien.body_place())
	add_child(body)
	_bodied.append(alien)
	return true


## Whether a thing lies where the alien's pillar would stand. A pillar that
## appears around a thing throws it across the room, and in a packed crowd
## (a thousand in this room) the things cannot all be laid out clear of the
## guests: one such throw used to set the whole floor falling over itself.
func _crowds_a_thing(alien: Alien) -> bool:
	var back: Transform3D = global_transform.affine_inverse()
	for thing: Thing in Thing.loose:
		if thing.freeze or thing is AlienBody:
			continue
		var to: Vector3 = back * thing.center() - alien.position
		var wide: float = alien.radius + thing.kind.radius * 0.7
		if Vector2(to.x, to.z).length() < wide and absf(to.y - alien.tall * 0.5) < alien.tall * 0.5:
			return true
	return false


## Take an alien's body back: out of the world, and kept for the next.
func _take_back(alien: Alien) -> void:
	var body: AlienBody = alien.body
	if body == null:
		return
	if body.held:
		body.let_go()
	body.freeze = true
	remove_child(body)
	body.alien = null
	alien.body = null
	_bodied.erase(alien)
	_spare.append(body)


## An alien that has become a rigid body: the crowd moves it while it
## floats, and it is run every frame while it tumbles.
func _set_loose(alien: Alien) -> void:
	if not _loose.has(alien):
		_loose.append(alien)
	_stir(alien)


## Something is happening to this alien: it is run every frame from now, and
## is looked for where it is, not where it lives.
func _stir(alien: Alien) -> void:
	split.near(alien)
	alien.interval = 0.0
	alien.fine = true
	if not _astray.has(alien):
		_astray.append(alien)


# --- the physical world ---


## Every loose thing that is awake, against the aliens it is near: whoever
## it is heading for gets a body to be bumped into, and whoever it is about
## to hit takes the blow.
func _scan(delta: float) -> void:
	# With nobody on their feet (everybody afloat) there is nobody to hit:
	# what bumps into what up there is the physics engine's business.
	if aliens.size() - _loose.size() - _faking.size() <= 0:
		return
	var back: Transform3D = global_transform.affine_inverse()
	for thing: Thing in Thing.loose:
		if thing.freeze or thing.sleeping:
			continue
		# A guest that is adrift does not knock anybody over.
		var drifter: AlienBody = thing as AlienBody
		if drifter != null and drifter.alien != null and drifter.alien.floating:
			continue
		var speed: Vector3 = back.basis * thing.linear_velocity
		var at: Vector3 = back * thing.center()
		var size: Vector3 = thing.kind.bounds.size
		var wide: float = minf(maxf(size.x, size.z) * 0.5, thing.kind.radius)
		var reach: float = wide + speed.length() * AHEAD + NEARBY
		for alien: Alien in _grid.find_near(at, reach + 0.42):
			if alien.body == thing or alien.mode == Alien.Mode.HELD:
				continue
			var to: Vector3 = at - alien.position
			var gap: float = Vector2(to.x, to.z).length() - alien.radius
			if gap > reach or to.y - thing.kind.radius > alien.tall + reach:
				continue
			alien.wanted_until = _now + KEPT_FOR
			if alien.body == null:
				_lend(alien)
			if not alien.on_its_feet() or alien.struck_until > _now:
				continue
			# Where will it be in a frame or two?
			var soon: Vector3 = at + speed * (delta * 2.0)
			var foot: float = alien.position.y
			var off: Vector3 = soon - alien.position
			if (
				Vector2(off.x, off.z).length() - alien.radius - wide > 0.04
				or soon.y - thing.kind.radius > foot + alien.tall + 0.04
				or soon.y + thing.kind.radius < foot
			):
				continue
			var top: float = maxf(foot + alien.tall - alien.radius, foot + alien.radius)
			var spine: float = clampf(soon.y, foot + alien.radius, top)
			var from: Vector3 = soon - Vector3(alien.position.x, spine, alien.position.z)
			from = from.normalized() if from.length() > 0.001 else Vector3.UP
			var closing: float = -speed.dot(from)
			if closing < BLOW:
				# Leaning on it. It puts up with that for a while.
				if alien.flat_for <= 0.0:
					alien.bothered += delta
					if alien.bothered > Alien.BOTHERED_AFTER:
						split.near(alien)
						alien.make_room(from, Alien.BOTHERED_STEP)
				continue
			_strike(alien, thing, from, speed, closing)


## An alien that was flat has popped up: whatever came to lie on it is
## thrown off, up and away.
func _throw_off(alien: Alien) -> void:
	var back: Transform3D = global_transform.affine_inverse()
	for thing: Thing in Thing.loose:
		if thing.freeze or thing == alien.body:
			continue
		var to: Vector3 = back * thing.center() - alien.position
		var away: Vector3 = Vector3(to.x, 0.0, to.z)
		if away.length() > alien.radius + thing.kind.radius or to.y > alien.tall + 0.3:
			continue
		if away.length() < 0.05:
			away = Vector3(sin(alien.rotation.y), 0.0, cos(alien.rotation.y))
		thing.sleeping = false
		thing.linear_velocity = global_basis * (away.normalized() * POP.x + Vector3.UP * POP.y)
		thing.angular_velocity = Vector3.UP.cross(away.normalized()) * 4.0
		alien.struck_until = _now + 0.8


## A thing hits an alien that is on its feet. `from` is the direction the
## blow comes from (from the alien towards the thing), `closing` how fast.
func _strike(alien: Alien, thing: Thing, from: Vector3, speed: Vector3, closing: float) -> void:
	var blow: float = thing.mass * closing
	var boost: float = KNOCK_BOOST
	var flier: AlienBody = thing as AlienBody
	var second_hand: bool = false
	if flier != null and flier.alien != null:
		# A guest that flies into another passes on less than it had, and one
		# that was itself knocked over by a guest knocks nobody over: one
		# thrown chair does not empty the dance floor.
		blow *= PASSED_ON
		boost = 1.0
		second_hand = flier.alien.bowled
	if blow < FLINCH:
		return
	alien.struck_until = _now + STRUCK_AGAIN
	# What it would do to the alien's speed, if the alien were free.
	var change: float = blow / alien.weight
	var daze: float = clampf(change / HARDEST, 0.0, 1.0)
	_stir(alien)
	if from.y > FROM_ABOVE and change >= STAGGER and _lend(alien):
		alien.flatten(daze)
		return
	if change < KNOCK_OVER or second_hand or alien.steady > 0.0 or not _lend(alien):
		var size: float = clampf(change / KNOCK_OVER, 0.15, 1.0)
		alien.flinch(from, size, lerpf(SHOVE.x, SHOVE.y, size) if change >= STAGGER else 0.0)
		return
	# Off its feet: the way the thing was going and away from where it hit.
	var along: Vector3 = Vector3(speed.x, 0.0, speed.z).normalized()
	var way: Vector3 = along - Vector3(from.x, 0.0, from.z).normalized()
	if way.length() < 0.05:
		way = Vector3(sin(alien.rotation.y), 0.0, cos(alien.rotation.y))
	way = way.normalized()
	var push: Vector3 = way * minf(change * boost, KNOCK_FASTEST)
	push.y = minf(KNOCK_HOP.x + change * 0.8, KNOCK_HOP.y)
	var spin: Vector3 = Vector3.UP.cross(way) * clampf(change * 4.0, KNOCK_SPIN.x, KNOCK_SPIN.y)
	spin.y = _dice.randf_range(-3.0, 3.0)
	alien.knock(push, spin, daze)
	alien.bowled = flier != null
	_set_loose(alien)


## What the crowd does for those who are rigid bodies: while they float the
## air moves them, they turn slowly and lean back upright; on the way down
## they are steered for their own spots, feet first.
func _move_the_loose(delta: float) -> void:
	var homing: bool = Liftoff.up and Liftoff.bars_left() < HOMING_BARS
	for index: int in range(_loose.size() - 1, -1, -1):
		var alien: Alien = _loose[index]
		if alien.mode != Alien.Mode.LOOSE:
			_loose.remove_at(index)
			continue
		if not (alien.floating or alien.landing):
			continue
		var body: AlienBody = alien.body
		var middle: Vector3 = body.global_transform * Vector3(0.0, alien.tall * 0.5, 0.0)
		var firmly: float = RIGHTING_AFLOAT
		var turn: float = 0.0
		if alien.floating:
			var air: Vector3 = Liftoff.pull(middle, body.linear_velocity, alien.float_at)
			if homing:
				air += _homewards(alien, body)
			body.apply_central_force(air * body.mass)
			turn = Liftoff.turning * TURNS * alien.style.way
		elif middle.y > plan.height(to_local(middle)) + alien.tall * 0.5 + 0.2:
			body.apply_central_force(_homewards(alien, body) * body.mass)
			firmly = RIGHTING_LANDING
		else:
			# Down: the floor has it now.
			continue
		var lean: Vector3 = body.global_basis.y.cross(Vector3.UP)
		var wanted: Vector3 = lean * RIGHTING + Vector3.UP * turn
		body.angular_velocity = body.angular_velocity.lerp(wanted, 1.0 - exp(-firmly * delta))


## The pull that takes a floating alien back over its own spot.
func _homewards(alien: Alien, body: AlienBody) -> Vector3:
	var to: Vector3 = global_basis * (alien.home - body.position)
	var speed: Vector3 = body.linear_velocity
	var pull: Vector3 = (
		Vector3(to.x, 0.0, to.z) * HOMING.x - Vector3(speed.x, 0.0, speed.z) * HOMING.y
	)
	return pull.limit_length(HOMING_MOST)


# --- weightless ---


## The world has lost its weight: everybody leaves the floor. The nearest
## get bodies, as long as there are any.
func _on_liftoff() -> void:
	var order: Array[Alien] = aliens.duplicate()
	var near: Vector3 = _player_was if _player_known else Vector3.ZERO
	var by_distance: Callable = func(one: Alien, other: Alien) -> bool:
		return one.position.distance_squared_to(near) < other.position.distance_squared_to(near)
	order.sort_custom(by_distance)
	_faking.clear()
	for alien: Alien in order:
		# Held, or somewhere that keeps its weight (the lobby): not lifted.
		if alien.mode == Alien.Mode.HELD or not Liftoff.lifts(to_global(alien.home) + Vector3.UP):
			continue
		var height: float = maxf(Liftoff.height(_dice.randf()), alien.tall * 0.5 + 0.5)
		var speed: Vector3 = Vector3(
			_dice.randf_range(-0.6, 0.6),
			_dice.randf_range(Liftoff.LIFT.x, Liftoff.LIFT.y),
			_dice.randf_range(-0.6, 0.6)
		)
		var spin: Vector3 = Vector3(
			_dice.randf_range(-0.7, 0.7), _dice.randf_range(-0.5, 0.5), _dice.randf_range(-0.7, 0.7)
		)
		# The far ones float on the graphics card, with no body.
		if alien.built:
			_lend(alien)
		else:
			far.float_up(alien, true, height, speed.y)
		alien.lift(height, speed, spin)
		if alien.mode == Alien.Mode.LOOSE:
			if not _loose.has(alien):
				_loose.append(alien)
		else:
			_faking.append(alien)


## A kick while they are up there: everybody is pushed, upwards mostly.
func _on_push(strength: float) -> void:
	far.push(strength)
	for alien: Alien in _loose:
		if not alien.floating or alien.mode != Alien.Mode.LOOSE:
			continue
		var push: Vector3 = Vector3(
			_dice.randf_range(-0.35, 0.35),
			Liftoff.PUSH * _dice.randf_range(0.75, 1.15),
			_dice.randf_range(-0.35, 0.35)
		)
		alien.body.sleeping = false
		alien.body.apply_central_impulse(push * (strength * alien.body.mass))
	for alien: Alien in _faking:
		alien.adrift_speed += Liftoff.PUSH * strength


## Weight is coming back.
func _on_landing() -> void:
	for alien: Alien in aliens:
		alien.come_down()
		if not alien.built:
			# Down on the card; and on its spot as far as anybody else knows.
			far.float_up(alien, false)
			alien.place(alien.home, alien.home_yaw)
	for alien: Alien in _loose:
		alien.body.sleeping = false
		if not _astray.has(alien):
			_astray.append(alien)
	_faking.clear()


# --- where they stand ---


## One of the guests that was asked in leaves the room for good.
func _send_away(alien: Alien) -> void:
	if not is_instance_valid(alien):
		return
	_take_back(alien)
	split.forget(alien)
	aliens.erase(alien)
	_loose.erase(alien)
	_astray.erase(alien)
	_faking.erase(alien)
	_grid.unfile(alien)
	if _eyed == alien:
		_eyed = null
	_first = 0
	split.reset_keeping()
	alien.free()
