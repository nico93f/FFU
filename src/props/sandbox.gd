class_name Sandbox
extends Node3D
## The playground: the things lying about the room when the game starts, and
## a few keys for playing with the room while on foot.
##
## - `Controls.NEW_THING` (T): another random thing drops in front of the
##   player. They come from a `ThingPool`, which never has more than `CAP` in
##   the room: the oldest goes when one too many arrives.
## - `Controls.GRAVITY_NEXT` (G): the world's gravity goes from normal to low
##   to nearly none and back (`Gravity`).
## - `Controls.LIFT_OFF` (L): the low-gravity moment (`Liftoff`): everybody
##   and everything floats for `MOMENT_BARS` bars of the song; again, and
##   they come down now.
## - `Controls.NEXT_SONG` (N): the next song in the folder of songs
##   (`songs`), in alphabetical order, round and round.
## - `Controls.PUT_BACK` (H): everything is back where it started, the
##   guests on their spots, and gravity is normal.
##
## None of this is the game. It is here for trying things out.

## The most things in the room at once.
const CAP: int = 60
## Where a new thing appears: this far in front of the player, this high.
const DROP_AHEAD: float = 1.9
const DROP_HEIGHT: float = 2.7
const GRAVITIES: Array[float] = [Gravity.NORMAL, Gravity.LOW, Gravity.NEARLY_NONE]
const GRAVITY_NAMES: Array[String] = ["normal", "low", "nearly none"]
## How many bars of the song the low-gravity moment lasts.
const MOMENT_BARS: float = 8.0
## A thing is not laid out nearer a guest than this (between their edges),
## and is moved no further than this to find a free place.
const GUEST_ROOM: float = 0.12
const MOVED_FURTHEST: float = 3.0
## What lies about when the game starts: a kind, where it stands on the
## floor, and how it is turned (radians about y). Clear of the way from the
## door to the booth and to the instruments.
const START: Array[Array] = [
	[&"chair", Vector3(-1.9, 0.0, 5.6), 0.5],
	[&"disco_ball", Vector3(1.8, 0.0, 5.6), 0.0],
	[&"cone", Vector3(-3.3, 0.0, 5.5), 0.3],
	[&"beach_ball", Vector3(3.2, 0.0, 5.5), 0.0],
	[&"pool_ring", Vector3(4.9, 0.0, 5.2), 0.0],
	[&"keg", Vector3(-4.7, 0.0, 6.7), 0.0],
	[&"bass_bin", Vector3(-5.9, 0.0, 5.3), 2.6],
	[&"pizza_box", Vector3(-5.9, 0.81, 5.3), 2.9],
	[&"chair", Vector3(-6.9, 0.0, 7.4), -2.2],
	[&"cone", Vector3(-7.6, 0.0, 6.0), 1.0],
]

var pool: ThingPool
var player: Player
## The guests, if there are any: nothing is laid out where one stands, and
## putting everything back puts them back too. Whoever makes the sandbox
## says.
var crowd: Crowd = null
## The folder the next song comes from.
var songs: String = Song.TEMPLATE_DIR
## Which of `GRAVITIES` the world is at.
var gravity: int = 0
## What is laid out at the start and after putting everything back. Change
## it before the sandbox enters the tree.
var start: Array[Array] = START

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The song file `next_song` loaded last.
var _song: String = ""


func _init(of: Player) -> void:
	player = of
	pool = ThingPool.new()
	pool.cap = CAP
	add_child(pool)
	# A run that is being looked at gets the same things every time.
	if DevCapture.active or DisplayServer.get_name() == "headless":
		_rng.seed = 1
	else:
		_rng.randomize()


func _ready() -> void:
	_lay_out()


func _exit_tree() -> void:
	# Gravity is the world's, and outlives the room.
	Liftoff.reset()
	Gravity.set_level(Gravity.NORMAL, true)


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	if event.is_action_pressed(Controls.NEW_THING):
		new_thing()
	elif event.is_action_pressed(Controls.GRAVITY_NEXT):
		next_gravity()
	elif event.is_action_pressed(Controls.PUT_BACK):
		put_back()
	elif event.is_action_pressed(Controls.LIFT_OFF):
		lift_off()
	elif event.is_action_pressed(Controls.NEXT_SONG):
		next_song()


## Another thing, of a random kind or of the one named, falling in front of
## the player.
func new_thing(id: StringName = &"") -> Thing:
	if id == &"":
		id = ThingKinds.IDS[_rng.randi_range(0, ThingKinds.IDS.size() - 1)]
	var kind: ThingKind = ThingKinds.named(id)
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * DROP_AHEAD
	at.y += DROP_HEIGHT + _rng.randf_range(0.0, 0.5)
	var turn: Basis = Basis.from_euler(
		Vector3(
			_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.5, 0.5)
		)
	)
	var spin: Vector3 = Vector3(_rng.randf_range(-2.0, 2.0), 0.0, _rng.randf_range(-2.0, 2.0))
	return pool.take(kind, Transform3D(turn, at), Vector3.ZERO, spin)


## Gravity one step on: normal, low, nearly none, normal. Not during the
## low-gravity moment, which has taken it away and will bring it back.
func next_gravity() -> void:
	if Liftoff.active:
		return
	set_gravity((gravity + 1) % GRAVITIES.size())


func set_gravity(which: int) -> void:
	gravity = clampi(which, 0, GRAVITIES.size() - 1)
	Gravity.set_level(GRAVITIES[gravity])


## The low-gravity moment: start it, or end the one that is going. From
## code that is `Liftoff.start(bars)` and `Liftoff.stop()`.
func lift_off() -> void:
	Liftoff.toggle(MOMENT_BARS)


## Load the song after the one that is playing, in the folder's alphabetical
## order, and after the last the first again. The loop goes on playing if it
## was, from the top of the new song. Returns the file it loaded, or "".
func next_song() -> String:
	var files: PackedStringArray = Song.list_files(songs)
	if files.is_empty():
		return ""
	# The one that is playing is the one this loaded last, or else the one
	# called what the song is called.
	var now: int = files.find(_song)
	if now < 0:
		var wanted: String = Song.file_name(Music.song.name)
		for index: int in files.size():
			if files[index].get_file().get_basename() == wanted:
				now = index
	if now < 0:
		now = files.find(Music.DEFAULT_SONG)
	for step: int in files.size():
		var next: String = files[(now + 1 + step) % files.size()]
		if Music.open_song(next):
			_song = next
			return next
	return ""


## Everything back where it started: the things that were here at the start
## in their places, the others gone, the player's hands empty, the guests on
## their spots, gravity normal.
func put_back() -> void:
	Liftoff.reset()
	player.grabber.forget()
	pool.clear()
	if crowd != null:
		crowd.put_back()
	_lay_out()
	set_gravity(0)


## The line of hints for the sandbox's keys, shown while walking.
func hint() -> String:
	var weight: String = "L  lift off"
	var pull: String = GRAVITY_NAMES[gravity]
	if Liftoff.active:
		weight = "L  come down (%d bars left)" % ceili(Liftoff.bars_left())
		pull = "none"
	return (
		"T  new thing      G  gravity: %s      %s      N  next song      H  put everything back"
		% [pull, weight]
	)


func _lay_out() -> void:
	for entry: Array in start:
		var kind: ThingKind = ThingKinds.named(entry[0])
		var floor_at: Vector3 = entry[1]
		var turn: float = entry[2]
		var wide: float = maxf(kind.bounds.size.x, kind.bounds.size.z) * 0.5
		# Something that starts on top of another thing stays on it.
		if floor_at.y <= 0.01:
			floor_at = _clear_of_guests(floor_at, wide)
		var at: Vector3 = floor_at + Vector3(0.0, -kind.bounds.position.y + 0.01, 0.0)
		pool.take(kind, Transform3D(Basis(Vector3.UP, turn), at))


## The place nearest to `spot` where something `wide` across (half of it)
## stands clear of every guest's own spot: `spot` itself if nobody is there,
## or else the nearest place round it. The guests are different every time
## the game starts, and a thing laid out inside one is thrown out of it by
## the physics engine a few frames later.
func _clear_of_guests(spot: Vector3, wide: float) -> Vector3:
	if crowd == null or _is_clear(spot, wide):
		return spot
	var room: AABB = Liftoff.room.grow(-wide - 0.3)
	var ring: float = 0.2
	while ring <= MOVED_FURTHEST:
		for step: int in 12:
			# Towards the door first: that is where the guests are not.
			var angle: float = PI * 0.5 + step * TAU / 12.0
			var at: Vector3 = spot + Vector3(cos(angle), 0.0, sin(angle)) * ring
			if room.has_point(Vector3(at.x, room.position.y, at.z)) and _is_clear(at, wide):
				return at
		ring += 0.2
	return spot


func _is_clear(spot: Vector3, wide: float) -> bool:
	# Nor where the player stands.
	var to_player: Vector3 = to_local(player.global_position) - spot
	if Vector2(to_player.x, to_player.z).length() < wide + Player.RADIUS + 0.6:
		return false
	var back: Transform3D = crowd.global_transform.affine_inverse() * global_transform
	var at: Vector3 = back * spot
	for alien: Alien in crowd.aliens:
		var gap: float = Vector2(alien.home.x - at.x, alien.home.z - at.z).length()
		if gap < alien.radius + wide + GUEST_ROOM:
			return false
	return true
