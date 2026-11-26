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


func _init() -> void:
	Gravity.changed.connect(_on_gravity_changed)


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
		thing = Thing.new(kind)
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


## Nothing wakes a sleeping body when gravity changes under it.
func _on_gravity_changed(_level: float) -> void:
	for thing: Thing in things:
		if not thing.held:
			thing.sleeping = false
