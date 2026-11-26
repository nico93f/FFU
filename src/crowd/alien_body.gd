class_name AlienBody
extends Thing
## The body a guest borrows from the crowd when the physical world has to
## know about it: a `Thing` in the shape of a pill its width and height, and
## nothing to look at. The alien is what is seen; this is what is bumped
## into, knocked over, picked up and thrown.
##
## Because it is a `Thing`, the player's hands (`Grabber`) take it like any
## other, and everything that happens to things happens to it: it is carried
## over the head, thrown by its weight, and tumbles and lands as a real
## rigid body.
##
## It is frozen while its alien dances (a pillar that stands where the alien
## stands and pushes loose things aside when the alien moves), and let go of
## when the alien is knocked over, thrown or floating. The `Crowd` owns a
## pool of them and fits one to whichever alien needs it (`fit`).

const FRICTION: float = 0.85
const BOUNCE: float = 0.3
## What the air takes from it. It stops rolling much sooner than a keg does:
## a guest is not a ball.
const DRAG: float = 0.12
const SPIN_DRAG: float = 1.6
## The furthest a standing body is moved in one go without being taken out
## of the world for it.
const STEP: float = 0.2

## Whose body this is right now, or null.
var alien: Alien = null

var _pill: CapsuleShape3D = CapsuleShape3D.new()
var _part: int = 0


func _init() -> void:
	var made: ThingKind = ThingKind.new(&"alien", "alien")
	made.friction = FRICTION
	made.bounce = BOUNCE
	made.drag = DRAG
	made.spin_drag = SPIN_DRAG
	made.tumble = Vector3(-3.0, 0.0, 1.2)
	made.solid(_pill, Transform3D.IDENTITY)
	made.surface = PhysicsMaterial.new()
	made.surface.friction = FRICTION
	made.surface.bounce = BOUNCE
	made.bounds = AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, 1.0, 0.6))
	super(made)
	layer = Layers.GUESTS
	sees = Layers.GUEST_SEES
	collision_layer = layer
	collision_mask = sees
	freeze = true
	_part = get_shape_owners()[0]


## Make it the body of this alien: its width, its height and its weight. Its
## origin is where the alien's is, on the floor between its feet.
func fit(to: Alien) -> void:
	alien = to
	var wide: float = to.radius
	var high: float = maxf(to.tall, wide * 2.0 + 0.02)
	_pill.radius = wide
	_pill.height = high
	var place: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, high * 0.5, 0.0))
	kind.shape_places[0] = place
	shape_owner_set_transform(_part, place)
	kind.title = to.title
	kind.mass = to.weight
	kind.bounds = AABB(Vector3(-wide, 0.0, -wide), Vector3(wide * 2.0, high, wide * 2.0))
	# For reaching it and bumping into it, it is as wide as it is wide.
	kind.radius = wide + 0.1
	mass = to.weight
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = place.origin


## A pillar again: it stands where it is put and does not fall.
##
## To the physics engine a pillar that is somewhere else the next frame has
## moved there, at whatever speed that takes, and bats everything on the way
## across the room. So if `place` is further off than `STEP`, the body is
## taken out of the world and put back in at the new place.
func stand(place: Transform3D) -> void:
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if transform.is_equal_approx(place):
		return
	var parent: Node = get_parent()
	if parent != null and position.distance_to(place.origin) > STEP:
		parent.remove_child(self)
		transform = place
		parent.add_child(self)
	else:
		transform = place


## Let go from `place`, with that speed and that spin: from here on it is a
## rigid body like any other.
func tumble(place: Transform3D, speed: Vector3, spin: Vector3) -> void:
	transform = place
	let_go(speed, spin)


## Flat on the floor under something that landed on it, the alien is no
## pillar: things pass through where it stood (and come to lie on what is
## left of it) until it pops up again.
func lie_low(on: bool) -> void:
	collision_layer = 0 if on else layer
