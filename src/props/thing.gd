class_name Thing
extends RigidBody3D
## Something lying about that can be grabbed, carried, dropped and thrown: a
## real rigid body. What it is comes from its `ThingKind`, whose mesh, shapes
## and physics material it shares with every other thing of that kind, so a
## thing is two nodes and nothing of its own.
##
## It has no script that runs every frame. Left alone it comes to rest and
## the physics engine puts it to sleep.
##
## Things come from a `ThingPool` (`pool.take(kind, place)`), not from
## `Thing.new`, and go back to it instead of being freed.

## Every thing that is in the world and in nobody's hands: what can be
## grabbed.
static var loose: Array[Thing] = []

var kind: ThingKind
## In somebody's hands: it does not fall, and is moved by whoever holds it.
var held: bool = false
## The physics layer it is on, and what stops it while it is loose.
var layer: int = Layers.THINGS
var sees: int = Layers.THING_SEES
## How high its middle floats while the world is weightless (`Liftoff`).
var float_at: float = 0.0
## Held fast in something (a cable's plug in its jack, iteration 15's
## package E), it is reached for last: it counts as this many metres further
## off when the hands choose the nearest thing (`Grabber`). Not its reach.
var reach_cost: float = 0.0

var _look: MeshInstance3D


func _init(of: ThingKind) -> void:
	continuous_cd = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = layer
	collision_mask = sees
	_look = MeshInstance3D.new()
	add_child(_look)
	change_kind(of)


## Become a thing of another kind where it is: its look, its shapes, its
## weight and how it flies are the new kind's from now on (a cartridge that
## is written stops being an empty one). Not for a thing in somebody's
## hands, whose shapes are on the player.
func change_kind(of: ThingKind) -> void:
	kind = of
	mass = of.mass
	physics_material_override = of.surface
	linear_damp = of.drag
	angular_damp = of.spin_drag
	gravity_scale = 1.0 - of.floaty
	for owner_id: int in get_shape_owners():
		remove_shape_owner(owner_id)
	for index: int in of.shapes.size():
		var part: int = create_shape_owner(self)
		shape_owner_add_shape(part, of.shapes[index])
		shape_owner_set_transform(part, of.shape_places[index])
	_look.mesh = of.mesh


func _enter_tree() -> void:
	if not held and not loose.has(self):
		loose.append(self)


func _exit_tree() -> void:
	loose.erase(self)


## What the hints call it: "the plastic chair".
func called() -> String:
	return "the %s" % kind.title


## The middle of it, in the world.
func center() -> Vector3:
	return global_transform * kind.bounds.get_center()


## Taken into somebody's hands: from now on it goes where it is put
## (`global_transform`, every physics frame). It still knocks loose things
## out of its way, but the room does not stop it: whoever holds it sees to
## that.
func take() -> void:
	held = true
	loose.erase(self)
	freeze = true
	collision_layer = layer
	collision_mask = 0


## Let go, with the speed and the spin it leaves the hands with.
func let_go(speed: Vector3 = Vector3.ZERO, spin: Vector3 = Vector3.ZERO) -> void:
	held = false
	freeze = false
	collision_layer = layer
	collision_mask = sees
	sleeping = false
	linear_velocity = speed
	angular_velocity = spin
	if is_inside_tree() and not loose.has(self):
		loose.append(self)


## Put it somewhere, at rest or moving. For a thing that is in nobody's
## hands.
func put(place: Transform3D, speed: Vector3 = Vector3.ZERO, spin: Vector3 = Vector3.ZERO) -> void:
	if is_inside_tree():
		global_transform = place
	else:
		transform = place
	linear_velocity = speed
	angular_velocity = spin
	sleeping = false
