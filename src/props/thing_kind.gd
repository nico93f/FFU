class_name ThingKind
extends RefCounted
## One sort of thing: what it looks like, what it is made of for the physics,
## and how it sits in the player's hands. Every `Thing` of a kind shares the
## kind's mesh, its collision shapes and its physics material.
##
## A kind is built by adding parts (`box`, `ball`, `tube`, `ring`), each of
## which is drawn and, unless told otherwise, solid. Write the parts where
## they are when the thing stands on the floor (y up from 0, -Z its front)
## and call `finish()`: it moves everything so that the thing's origin is the
## middle of the box around it. See `ThingKinds` for the ones there are.

## How the player carries it: over the head, or (too heavy for that) hanging
## low from straight arms.
enum Carry { OVERHEAD, LOW }

const AROUND: int = 20

var id: StringName
## What the hints call it: "the plastic chair".
var title: String
## Kilograms. Everything about how it flies, lands and is pushed follows.
var mass: float = 1.0
## 0 ice to 1 rubber, and 0 a sandbag to 1 a superball.
var friction: float = 0.6
var bounce: float = 0.2
## What the air takes from it every second: how fast it flies, how fast it
## spins. A beach ball loses most of its speed; a keg none.
var drag: float = 0.02
var spin_drag: float = 0.1
## How much the air holds it up, 0 to 1: at 0.4 it falls as if gravity were
## 0.6 of what it is. For things that are mostly air.
var floaty: float = 0.0
var carry: Carry = Carry.OVERHEAD
## How it spins when thrown, in radians a second about the thrower's right,
## up and back: a chair tumbles forwards (x below zero), a pizza box flies
## like a frisbee (y).
var tumble: Vector3 = Vector3(-4.0, 0.0, 0.0)
## Round things are held on their surface, not at the corners of their box.
var round: bool = false

## Made by `finish()`.
var mesh: ArrayMesh
var shapes: Array[Shape3D] = []
var shape_places: Array[Transform3D] = []
var surface: PhysicsMaterial
## The box around it, about its origin; and the ball around that.
var bounds: AABB
var radius: float = 0.5

var _look: ThingMesh = ThingMesh.new()


func _init(kind_id: StringName, kind_title: String) -> void:
	id = kind_id
	title = kind_title


## A place for a part: where its middle is, and how it is turned (radians
## about x, y and z).
static func at(position: Vector3, turn: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), position)


func box(
	size: Vector3, place: Transform3D, color: Color, solid: bool = true, shine: float = 0.0
) -> void:
	var part: BoxMesh = BoxMesh.new()
	part.size = size
	_look.add(part, place, color, shine)
	if solid:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		solid(shape, place)


## A ball. `paint` and `tiles` are `ThingMesh.add`'s.
func ball(
	ball_radius: float,
	place: Transform3D,
	color: Color,
	solid: bool = true,
	shine: float = 0.0,
	paint: Callable = Callable(),
	tiles: Vector2i = Vector2i.ZERO
) -> void:
	var part: SphereMesh = SphereMesh.new()
	part.radius = ball_radius
	part.height = ball_radius * 2.0
	part.radial_segments = tiles.x if tiles.x > 0 else AROUND + 4
	part.rings = tiles.y - 1 if tiles.y > 0 else AROUND / 2 + 2
	_look.add(part, place, color, shine, paint, tiles)
	if solid:
		var shape: SphereShape3D = SphereShape3D.new()
		shape.radius = ball_radius
		solid(shape, place)


## A tube standing on its end: a cylinder, or with two different radii a
## cone with its tip cut off.
func tube(
	bottom: float,
	top: float,
	height: float,
	place: Transform3D,
	color: Color,
	solid: bool = true,
	shine: float = 0.0
) -> void:
	var part: CylinderMesh = CylinderMesh.new()
	part.bottom_radius = bottom
	part.top_radius = top
	part.height = height
	part.radial_segments = AROUND
	part.rings = 1
	_look.add(part, place, color, shine)
	if not solid:
		return
	if is_equal_approx(bottom, top):
		var shape: CylinderShape3D = CylinderShape3D.new()
		shape.radius = bottom
		shape.height = height
		solid(shape, place)
		return
	var corners: PackedVector3Array = PackedVector3Array()
	for step: int in 10:
		var angle: float = step * TAU / 10.0
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		corners.append(out * bottom + Vector3(0.0, -height / 2.0, 0.0))
		corners.append(out * top + Vector3(0.0, height / 2.0, 0.0))
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = corners
	solid(hull, place)


## A ring lying flat: `around` is the radius of the circle its tube follows,
## `thick` the radius of the tube. Solid as a ring: things fall through its
## hole. `paint` is `ThingMesh.add`'s.
func ring(
	around: float,
	thick: float,
	place: Transform3D,
	color: Color,
	solid: bool = true,
	paint: Callable = Callable()
) -> void:
	var part: TorusMesh = TorusMesh.new()
	part.inner_radius = around - thick
	part.outer_radius = around + thick
	part.rings = 36
	part.ring_segments = 12
	_look.add(part, place, color, 0.0, paint)
	if not solid:
		return
	var pieces: int = 8
	var length: float = 2.0 * around * sin(PI / pieces)
	for piece: int in pieces:
		var angle: float = piece * TAU / pieces
		var along: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
		var shape: CapsuleShape3D = CapsuleShape3D.new()
		shape.radius = thick
		shape.height = length + thick * 2.0
		var middle: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * around * cos(PI / pieces)
		solid(shape, place * Transform3D(Basis(Quaternion(Vector3.UP, along)), middle))


## Something solid that is not drawn: a slab standing in for a row of slats.
func solid(shape: Shape3D, place: Transform3D) -> void:
	shapes.append(shape)
	shape_places.append(place)


## Done adding parts: centre it, and make what every thing of this kind
## shares.
func finish() -> ThingKind:
	var middle: Vector3 = _look.bounds.get_center()
	mesh = _look.build(-middle)
	for index: int in shape_places.size():
		shape_places[index].origin -= middle
	bounds = AABB(_look.bounds.position - middle, _look.bounds.size)
	radius = bounds.size.length() / 2.0
	if round:
		radius = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z)) / 2.0
	surface = PhysicsMaterial.new()
	surface.friction = friction
	surface.bounce = bounce
	_look = null
	return self


## 0 for something light to 1 for the heaviest thing a player can carry: how
## much it slows them, squashes them and weakens their throw.
func burden() -> float:
	return smoothstep(4.0, 30.0, mass)
