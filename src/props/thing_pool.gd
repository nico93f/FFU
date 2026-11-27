class_name ThingPool
extends Node3D
## Where things come from and go back to. A thing that is no longer wanted is
## parked: taken out of the world (so it has no body in the physics engine
## and is not drawn) and kept, and the next thing of its kind that is asked
## for is that one again. Nothing is freed until the pool is.
##
## The pool never holds more than `cap` things in the world: asking for one
## more takes the oldest away first.
##
##     var chair: Thing = pool.take(ThingKinds.named(&"chair"), place)
##     pool.park(chair)

## The most things in the world at once.
var cap: int = 64
## The things in the world, the oldest first.
var things: Array[Thing] = []
## How many things were ever made, as against handed out again.
var made: int = 0

var _parked: Dictionary[StringName, Array] = {}
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_dice.seed = 5
	Gravity.changed.connect(_on_gravity_changed)
	Liftoff.began.connect(_on_liftoff)
	Liftoff.pushed.connect(_on_push)
	Liftoff.ended.connect(_on_landing)


func _ready() -> void:
	# A node with a `_physics_process` is switched on when it enters the tree.
	set_physics_process(Liftoff.up)


## While the world is weightless the air moves every thing that is in
## nobody's hands (`Liftoff`). At any other time this does not run: a thing
## has nothing that runs every frame.
func _physics_process(_delta: float) -> void:
	if not Liftoff.up:
		set_physics_process(false)
		return
	for thing: Thing in things:
		# Held, or put away somewhere (a cartridge in a slot): not the air's.
		if thing.freeze or not Liftoff.lifts(thing.center()):
			continue
		if thing.float_at <= 0.0:
			thing.float_at = Liftoff.height(_dice.randf())
		Liftoff.drift(thing, thing.center(), thing.float_at)


func _notification(what: int) -> void:
	# Parked things are in no tree, so nobody frees them but the pool.
	if what == NOTIFICATION_PREDELETE:
		for kept: Array in _parked.values():
			for thing: Thing in kept:
				thing.free()


## A thing of that kind at that place, at rest or moving. Over the cap, the
## oldest thing that is in nobody's hands goes first.
func take(
	kind: ThingKind, place: Transform3D, speed: Vector3 = Vector3.ZERO, spin: Vector3 = Vector3.ZERO
) -> Thing:
	while things.size() >= cap:
		var oldest: Thing = _oldest_loose()
		if oldest == null:
			break
		park(oldest)
	var kept: Array = _parked.get(kind.id, [])
	var thing: Thing
	if kept.is_empty():
		thing = _make(kind)
		made += 1
	else:
		thing = kept.pop_back()
	thing.put(place, speed, spin)
	add_child(thing)
	things.append(thing)
	return thing


## Take a thing out of the world and keep it for later.
func park(thing: Thing) -> void:
	if not things.has(thing):
		return
	things.erase(thing)
	if thing.held:
		thing.let_go()
	remove_child(thing)
	if not _parked.has(thing.kind.id):
		_parked[thing.kind.id] = []
	_parked[thing.kind.id].append(thing)


## A new thing of a kind: a `Thing`, or for a pool of something more (the
## cartridges') whatever it makes instead.
func _make(kind: ThingKind) -> Thing:
	return Thing.new(kind)


## Park every thing.
func clear() -> void:
	for thing: Thing in things.duplicate():
		park(thing)


func parked_count() -> int:
	var count: int = 0
	for kept: Array in _parked.values():
		count += kept.size()
	return count


func _oldest_loose() -> Thing:
	for thing: Thing in things:
		if not thing.held:
			return thing
	return null


## The world has lost its weight: every thing leaves the floor, each to a
## height of its own, turning a little.
func _on_liftoff() -> void:
	for thing: Thing in things:
		thing.float_at = Liftoff.height(_dice.randf())
		if thing.freeze or not Liftoff.lifts(thing.center()):
			continue
		var speed: Vector3 = Vector3(
			_dice.randf_range(-0.6, 0.6),
			_dice.randf_range(Liftoff.LIFT.x, Liftoff.LIFT.y),
			_dice.randf_range(-0.6, 0.6)
		)
		thing.sleeping = false
		thing.apply_central_impulse(speed * thing.mass)
		thing.angular_velocity += Vector3(
			_dice.randf_range(-1.5, 1.5), _dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.5, 1.5)
		)
	set_physics_process(true)


## A kick while they are up there: everything is pushed, upwards mostly, and
## turned a little.
func _on_push(strength: float) -> void:
	for thing: Thing in things:
		if thing.freeze or not Liftoff.lifts(thing.center()):
			continue
		var push: Vector3 = Vector3(
			_dice.randf_range(-0.35, 0.35),
			Liftoff.PUSH * _dice.randf_range(0.75, 1.15),
			_dice.randf_range(-0.35, 0.35)
		)
		thing.sleeping = false
		thing.apply_central_impulse(push * (strength * thing.mass))
		thing.angular_velocity += (
			Vector3(_dice.randf_range(-1.0, 1.0), 0.0, _dice.randf_range(-1.0, 1.0))
			* (0.6 * strength)
		)


## Weight is coming back: they fall.
func _on_landing() -> void:
	set_physics_process(false)
	for thing: Thing in things:
		thing.float_at = 0.0
		if not thing.freeze:
			thing.sleeping = false


## Nothing wakes a sleeping body when gravity changes under it.
func _on_gravity_changed(_level: float) -> void:
	for thing: Thing in things:
		if not thing.freeze:
			thing.sleeping = false
