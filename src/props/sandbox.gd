class_name Sandbox
extends Node3D
## The playground: the things lying about the room when the game starts, and
## three keys for playing with them while on foot.
##
## - `Controls.NEW_THING` (T): another random thing drops in front of the
##   player. They come from a `ThingPool`, which never has more than `CAP` in
##   the room: the oldest goes when one too many arrives.
## - `Controls.GRAVITY_NEXT` (G): the world's gravity goes from normal to low
##   to nearly none and back (`Gravity`).
## - `Controls.PUT_BACK` (H): everything is back where it started, and
##   gravity is normal.
##
## None of this is the game. It is here for trying things out.

## The most things in the room at once.
const CAP: int = 60
## Where a new thing appears: this far in front of the player, this high.
const DROP_AHEAD: float = 1.9
const DROP_HEIGHT: float = 2.7
const GRAVITIES: Array[float] = [Gravity.NORMAL, Gravity.LOW, Gravity.NEARLY_NONE]
const GRAVITY_NAMES: Array[String] = ["normal", "low", "nearly none"]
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
## Which of `GRAVITIES` the world is at.
var gravity: int = 0
## What is laid out at the start and after putting everything back. Change
## it before the sandbox enters the tree.
var start: Array[Array] = START

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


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


## Gravity one step on: normal, low, nearly none, normal.
func next_gravity() -> void:
	set_gravity((gravity + 1) % GRAVITIES.size())


func set_gravity(which: int) -> void:
	gravity = clampi(which, 0, GRAVITIES.size() - 1)
	Gravity.set_level(GRAVITIES[gravity])


## Everything back where it started: the things that were here at the start
## in their places, the others gone, the player's hands empty, gravity
## normal.
func put_back() -> void:
	player.grabber.forget()
	pool.clear()
	_lay_out()
	set_gravity(0)


## The two lines of hints shown while walking.
func hint() -> String:
	return "T  new thing      G  gravity: %s      H  put everything back" % GRAVITY_NAMES[gravity]


func _lay_out() -> void:
	for entry: Array in start:
		var kind: ThingKind = ThingKinds.named(entry[0])
		var floor_at: Vector3 = entry[1]
		var turn: float = entry[2]
		var at: Vector3 = floor_at + Vector3(0.0, -kind.bounds.position.y + 0.01, 0.0)
		pool.take(kind, Transform3D(Basis(Vector3.UP, turn), at))
