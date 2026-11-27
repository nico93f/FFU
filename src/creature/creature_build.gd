class_name CreatureBuild
extends RefCounted
## Puts a creature together from its recipe: the blobs of the body stacked on
## one another, the limbs, the face and the extras, as children of the
## creature's node. `Creature` makes one of these when it is made, takes what
## it built and animates it from then on.


class Leg:
	extends RefCounted
	## Where it leaves the hips, in the hips' space, and where its foot
	## stands, in the creature's.
	var hip: Vector3
	var home: Vector3
	## -1 a left leg, 1 a right one, 0 one in the middle.
	var side: float
	## When in the walk it steps, 0 to 1.
	var offset: float
	## Where the foot is, where it stands and where its step began, in the
	## world; which way it points.
	var at: Vector3
	var planted: Vector3
	var from: Vector3
	var yaw: float = 0.0
	## How far through a step it is, 0 to 1, or -1 standing; and how long
	## the step takes.
	var swing: float = -1.0
	var time: float = 0.2
	## Not on the floor: in the air, or sitting.
	var free: bool = false
	var foot: MeshInstance3D
	var noodle: MeshInstance3D


class Arm:
	extends RefCounted
	## Where it leaves the body, in the space of the segment it grows from,
	## and where the hand hangs from there.
	var shoulder: Vector3
	var hang: Vector3
	var segment: int
	var side: float
	var offset: float
	## The hand, in the world.
	var at: Vector3
	var speed: Vector3
	var reaching: bool = false
	var reach_at: Vector3
	var hand: MeshInstance3D
	var noodle: MeshInstance3D


## A noodle that hangs off the body and wobbles: an antenna, a tail, a trunk,
## the stalk of an eye.
class Wobbler:
	extends RefCounted
	var noodle: MeshInstance3D
	## In the space of the segment it grows from: where, and which way to
	## its end.
	var base: Vector3
	var out: Vector3
	var length: float
	var radius: float
	var taper: float = 1.0
	## How much it gives, and how much it wags by itself.
	var sway: float = 1.0
	var wag: float = 0.0
	var phase: float = 0.0
	## What sits on its end, if anything.
	var end: Node3D = null
	var end_offset: Vector3 = Vector3.ZERO
	## What else rides on its end (something worn: a hat on an antenna, a
	## lens on an eye stalk), each so far from the tip. They keep their own
	## turn; only where they are follows the tip.
	var riders: Array[Node3D] = []
	var rider_offsets: Array[Vector3] = []


var recipe: CreatureRecipe
## The creature's own node, which everything becomes a child of.
var root: Node3D
## The node of the hips, which the rest of the body hangs from.
var body: Node3D
## The node of each segment, turning about its bottom, and how far up the
## one under it each begins.
var pivots: Array[Node3D] = []
var joints: Array[float] = []
var legs: Array[Leg] = []
var arms: Array[Arm] = []
var wobblers: Array[Wobbler] = []
var eyes: Array[MeshInstance3D] = []
## Which side of the face each eye is on: -1, 0 or 1.
var eye_sides: Array[float] = []
var mouth: MeshInstance3D = null
var mouth_size: Vector3
## Everything whose glow `Creature.set_glow` sets.
var glowing: Array[GeometryInstance3D] = []
## For what it wears (`ItemFit`), in the head's space: its antennae, its eye
## stalks and its trunk, if it has them; its nose (a button or a cone) and
## where a nose is or would be on the face; its ears or horns.
var antennae: Array[Wobbler] = []
var stalks: Array[Wobbler] = []
var trunk: Wobbler = null
var nose: MeshInstance3D = null
var nose_at: Vector3 = Vector3.ZERO
var ears: Array[MeshInstance3D] = []


func _init(from: CreatureRecipe, onto: Node3D) -> void:
	recipe = from
	root = onto
	_build()


func _build() -> void:
	body = Node3D.new()
	root.add_child(body)
	var pivot: Node3D = body
	for index: int in recipe.segments.size():
		var segment: CreatureRecipe.Segment = recipe.segments[index]
		var joint: float = 0.0
		if index > 0:
			joint = recipe.segments[index - 1].size.y - segment.size.y * segment.sink
			var next: Node3D = Node3D.new()
			next.position.y = joint
			pivot.add_child(next)
			pivot = next
		pivots.append(pivot)
		joints.append(joint)
		var blob: MeshInstance3D = _blob(
			segment.shape,
			segment.size,
			recipe.color_of(segment.paint),
			segment.taper,
			recipe.skin if segment.paint == CreatureRecipe.Paint.SECOND else recipe.second,
			segment.split
		)
		blob.position.y = segment.size.y * 0.5
		pivot.add_child(blob)
	_build_legs()
	_build_arms()
	_build_face()
	_build_extras()
	ItemFit.new(self).dress()


func _blob(
	shape: CreatureRecipe.Shape,
	size: Vector3,
	color: Color,
	taper: float = 0.0,
	low: Color = Color.BLACK,
	split: float = 0.0
) -> MeshInstance3D:
	var made: MeshInstance3D = CreatureParts.blob(
		shape, size, color, recipe.glow, taper, low, split
	)
	glowing.append(made)
	return made


func _noodle(color: Color) -> MeshInstance3D:
	var made: MeshInstance3D = CreatureParts.noodle(color, recipe.glow)
	glowing.append(made)
	return made


## The middle of a segment, and a point on its surface, in the space of its
## pivot.
func _middle(segment: int) -> Vector3:
	return Vector3(0.0, recipe.segments[segment].size.y * 0.5, 0.0)


func _on(segment: int, direction: Vector3) -> Vector3:
	return _middle(segment) + recipe.segments[segment].surface(direction)


func _build_legs() -> void:
	var hips: CreatureRecipe.Segment = recipe.segments[0]
	var spots: Array[Vector2] = _leg_spots(recipe.legs)
	for index: int in recipe.legs:
		var spot: Vector2 = spots[index]
		var leg: Leg = Leg.new()
		leg.side = signf(spot.x)
		leg.offset = _leg_offset(index, recipe.legs)
		leg.hip = _on(0, Vector3(spot.x * 0.7, -1.0, spot.y * 0.7)) + Vector3(0.0, 0.03, 0.0)
		leg.home = Vector3(
			spot.x * hips.size.x * 0.5 * recipe.stance,
			0.0,
			spot.y * hips.size.z * 0.5 * recipe.stance
		)
		leg.noodle = _noodle(recipe.color_of(recipe.leg_paint))
		root.add_child(leg.noodle)
		leg.foot = _blob(
			CreatureRecipe.Shape.BALL, recipe.foot, recipe.color_of(recipe.foot_paint), 0.0
		)
		root.add_child(leg.foot)
		legs.append(leg)


## Where the legs are under the body, across and along, -1 to 1.
static func _leg_spots(count: int) -> Array[Vector2]:
	match count:
		1:
			return [Vector2.ZERO]
		2:
			return [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]
		3:
			return [Vector2(-1.0, -0.6), Vector2(1.0, -0.6), Vector2(0.0, 1.0)]
	var spots: Array[Vector2] = []
	var rows: int = ceili(count / 2.0)
	for index: int in count:
		var row: int = index / 2
		var along: float = lerpf(-1.0, 1.0, row / maxf(rows - 1.0, 1.0))
		spots.append(Vector2(-1.0 if index % 2 == 0 else 1.0, along))
	return spots


## When in the walk each leg steps: neighbours never together.
static func _leg_offset(index: int, count: int) -> float:
	if count == 3:
		return index / 3.0
	return 0.5 * ((index + index / 2) % 2)


func _build_arms() -> void:
	var segment: int = clampi(recipe.arm_segment, 0, recipe.segments.size() - 1)
	# Hands hang clear of the widest part of the body under them.
	var widest: float = 0.0
	for index: int in segment + 1:
		var below: CreatureRecipe.Segment = recipe.segments[index]
		widest = maxf(widest, below.size.x * 0.5 * (1.0 + absf(below.taper)))
	for index: int in recipe.arms:
		var arm: Arm = Arm.new()
		arm.side = -1.0 if index % 2 == 0 else 1.0
		arm.segment = segment
		var pair: int = index / 2
		arm.shoulder = _on(segment, Vector3(arm.side, recipe.arm_height - pair * 0.55, 0.0))
		var clear: float = maxf(widest - absf(arm.shoulder.x) + recipe.hand_radius * 0.8, 0.04)
		arm.hang = Vector3(arm.side * clear, -recipe.arm_length * 0.88, pair * 0.05)
		# Each arm swings against the leg on its side.
		arm.offset = 0.0 if index % 2 == 0 else 0.5
		if recipe.legs == 1:
			arm.offset += 0.5
		arm.noodle = _noodle(recipe.color_of(recipe.arm_paint))
		root.add_child(arm.noodle)
		arm.hand = _blob(
			CreatureRecipe.Shape.BALL,
			Vector3.ONE * recipe.hand_radius * 2.0,
			recipe.color_of(recipe.hand_paint)
		)
		root.add_child(arm.hand)
		arms.append(arm)


## A direction out of the head: `across` to its right and `up`, as angles
## from straight ahead.
static func _facing(across: float, up: float) -> Vector3:
	return Vector3(sin(across) * cos(up), sin(up), -cos(across) * cos(up))


func _build_face() -> void:
	var face: int = recipe.segments.size() - 1
	var head: Node3D = pivots[face]
	var half_width: float = recipe.segments[face].size.x * 0.5
	var count: int = recipe.eyes
	var layout: CreatureRecipe.EyeLayout = recipe.eye_layout
	if layout == CreatureRecipe.EyeLayout.RING and count < 3:
		layout = CreatureRecipe.EyeLayout.ROW
	for index: int in count:
		var radius: float = recipe.eye_radius * (recipe.eye_big if index == 0 else 1.0)
		var middle: float = index - (count - 1) * 0.5
		var eye: MeshInstance3D = CreatureParts.eye(
			radius, recipe.eye_white, recipe.eye_dark, recipe.skin, recipe.pupil, recipe.glow
		)
		glowing.append(eye)
		head.add_child(eye)
		eyes.append(eye)
		eye_sides.append(signf(middle))
		var direction: Vector3
		match layout:
			CreatureRecipe.EyeLayout.STACK:
				# Evenly up the front of the face, whatever its shape.
				var size: Vector3 = recipe.segments[face].size
				var up: float = sin(recipe.eye_height) * size.y * 0.25
				up -= middle * recipe.eye_spread * half_width
				direction = Vector3(0.0, up, -size.z * 0.5).normalized()
			CreatureRecipe.EyeLayout.RING:
				# The first in the middle, the rest around it.
				direction = _facing(0.0, recipe.eye_height)
				if index > 0:
					var around: float = TAU * (index - 1) / (count - 1) + PI / 2.0
					var away: float = recipe.eye_spread * (0.5 + recipe.eye_big * 0.5)
					direction = _facing(cos(around) * away, recipe.eye_height + sin(around) * away)
					eye_sides[index] = signf(cos(around))
			CreatureRecipe.EyeLayout.STALKS:
				var lean: float = middle * minf(recipe.eye_spread, 1.6 / maxf(count, 1.0))
				var root: Vector3 = _on(face, Vector3(sin(lean) * 0.8, 1.0, -0.25))
				var stalk: Wobbler = Wobbler.new()
				stalk.noodle = _noodle(recipe.skin)
				head.add_child(stalk.noodle)
				stalk.base = root - Vector3(0.0, 0.02, 0.0)
				stalk.out = Vector3(sin(lean) * 1.3, 1.0, -0.2).normalized()
				stalk.length = recipe.stalk
				stalk.radius = maxf(radius * 0.3, 0.012)
				stalk.sway = 0.5
				stalk.phase = index * 1.7
				stalk.end = eye
				stalk.end_offset = stalk.out * radius * 0.5
				wobblers.append(stalk)
				stalks.append(stalk)
				continue
			_:
				direction = _facing(middle * recipe.eye_spread, recipe.eye_height)
		eye.position = _on(face, direction) + direction * radius * (recipe.eye_pop - 0.5)

	var eyes_on_face: bool = layout != CreatureRecipe.EyeLayout.STALKS
	var under: float = recipe.eye_height - recipe.eye_radius / half_width - 0.2
	if layout == CreatureRecipe.EyeLayout.STACK:
		under = -0.2 - (count - 1) * 0.5 * recipe.eye_spread
	if not eyes_on_face:
		under = 0.25
	var dark: Color = recipe.eye_dark
	nose_at = _on(face, _facing(0.0, under))
	if recipe.nose == CreatureRecipe.Nose.BUTTON:
		var button: MeshInstance3D = _blob(
			CreatureRecipe.Shape.BALL, Vector3.ONE * recipe.nose_size, recipe.accent
		)
		button.position = _on(face, _facing(0.0, under))
		head.add_child(button)
		nose = button
		under -= recipe.nose_size / half_width * 0.6 + 0.1
	elif recipe.nose == CreatureRecipe.Nose.CONE:
		var cone: MeshInstance3D = _blob(
			CreatureRecipe.Shape.DRUM,
			Vector3(recipe.nose_size * 0.6, recipe.nose_size * 1.6, recipe.nose_size * 0.6),
			recipe.accent,
			0.92
		)
		var out: Vector3 = _facing(0.0, under)
		cone.position = _on(face, out) + out * recipe.nose_size * 0.55
		cone.rotation.x = -PI / 2.0 + under
		head.add_child(cone)
		nose = cone
		under -= recipe.nose_size / half_width * 0.4 + 0.1
	elif recipe.nose == CreatureRecipe.Nose.TRUNK:
		var trunk: Wobbler = Wobbler.new()
		trunk.noodle = _noodle(recipe.skin)
		head.add_child(trunk.noodle)
		var out: Vector3 = _facing(0.0, under)
		trunk.base = _on(face, out) - out * 0.03
		trunk.out = Vector3(0.0, -0.75, -0.65).normalized()
		trunk.length = recipe.nose_size * 2.6
		trunk.radius = recipe.nose_size * 0.3
		trunk.taper = 0.6
		trunk.sway = 0.8
		trunk.wag = 0.12
		wobblers.append(trunk)
		self.trunk = trunk
		under -= 0.3
	if recipe.mouth > 0.0:
		# A dark ball sunk most of the way into the face: what shows of it is
		# the mouth, on a face of any shape.
		var at: Vector3 = _facing(0.0, minf(under - 0.12, 0.1))
		var lips: Vector3 = _on(face, at)
		# No wider than the face is there.
		var wide: float = minf(recipe.mouth, Vector2(lips.x, lips.z).length() * 0.7)
		mouth_size = Vector3(wide * 1.5, wide * 0.34, wide * 0.6)
		mouth = CreatureParts.blob(CreatureRecipe.Shape.BALL, mouth_size, dark, 0.0)
		mouth.position = lips - at * wide * 0.24
		head.add_child(mouth)

	for side: float in [-1.0, 1.0]:
		if recipe.ears == CreatureRecipe.Ears.HORNS:
			var horn: MeshInstance3D = _blob(
				CreatureRecipe.Shape.DRUM,
				Vector3(recipe.ear_size * 0.5, recipe.ear_size * 1.3, recipe.ear_size * 0.5),
				recipe.accent,
				0.9
			)
			var out: Vector3 = Vector3(side * 0.7, 1.0, 0.0).normalized()
			horn.position = _on(face, out) + out * recipe.ear_size * 0.45
			horn.rotation.z = -side * 0.6
			head.add_child(horn)
			ears.append(horn)
		elif recipe.ears == CreatureRecipe.Ears.BALLS:
			var ear: MeshInstance3D = _blob(
				CreatureRecipe.Shape.BALL,
				Vector3(recipe.ear_size, recipe.ear_size, recipe.ear_size * 0.45),
				recipe.skin
			)
			var out: Vector3 = Vector3(side, 0.9, 0.0).normalized()
			ear.position = _on(face, out) + out * recipe.ear_size * 0.2
			head.add_child(ear)
			ears.append(ear)


func _build_extras() -> void:
	var face: int = recipe.segments.size() - 1
	var head: Node3D = pivots[face]
	for index: int in recipe.antennae:
		var lean: float = (index - (recipe.antennae - 1) * 0.5) * 0.7
		var antenna: Wobbler = Wobbler.new()
		antenna.noodle = _noodle(recipe.color_of(recipe.leg_paint))
		head.add_child(antenna.noodle)
		antenna.out = Vector3(sin(lean), 1.0, 0.25).normalized()
		antenna.base = _on(face, Vector3(sin(lean) * 0.6, 1.0, 0.15)) - Vector3(0.0, 0.02, 0.0)
		antenna.length = recipe.antenna_length
		antenna.radius = maxf(recipe.bobble * 0.3, 0.01)
		antenna.phase = index * 2.1
		antenna.wag = 0.04
		var bobble: MeshInstance3D = CreatureParts.blob(
			CreatureRecipe.Shape.BALL,
			Vector3.ONE * recipe.bobble * 2.0,
			recipe.accent,
			recipe.glow * 3.0
		)
		head.add_child(bobble)
		antenna.end = bobble
		wobblers.append(antenna)
		antennae.append(antenna)
	if recipe.tail > 0.0:
		var tail: Wobbler = Wobbler.new()
		tail.noodle = _noodle(recipe.color_of(recipe.segments[0].paint))
		body.add_child(tail.noodle)
		var out: Vector3 = Vector3(0.0, -0.35, 1.0)
		tail.base = _on(0, out) - out.normalized() * 0.04
		tail.out = Vector3(0.0, 0.45, 1.0).normalized()
		tail.length = recipe.tail
		tail.radius = recipe.segments[0].size.x * 0.11
		tail.taper = 0.25
		tail.wag = 0.3
		tail.sway = 1.2
		wobblers.append(tail)
	if recipe.headphones:
		_build_headphones(face, head)


## Two cups over where ears would be and a band over the top.
func _build_headphones(face: int, head: Node3D) -> void:
	var size: Vector3 = recipe.segments[face].size
	var cup: float = size.y * 0.52
	var ends: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = _on(face, Vector3(side, 0.12, 0.05))
		var shell: MeshInstance3D = _blob(
			CreatureRecipe.Shape.DRUM, Vector3(cup, cup * 0.42, cup), recipe.second
		)
		shell.position = at + Vector3(side * cup * 0.1, 0.0, 0.0)
		shell.rotation.z = PI / 2.0
		head.add_child(shell)
		var light: MeshInstance3D = CreatureParts.blob(
			CreatureRecipe.Shape.DRUM,
			Vector3(cup * 0.55, cup * 0.1, cup * 0.55),
			recipe.accent,
			recipe.glow * 4.0
		)
		light.position = at + Vector3(side * cup * 0.32, 0.0, 0.0)
		light.rotation.z = PI / 2.0
		head.add_child(light)
		ends.append(at + Vector3(side * cup * 0.05, cup * 0.2, 0.0))
	# A lead hangs from the left cup, with a plug on the end, and swings.
	var lead: Wobbler = Wobbler.new()
	lead.noodle = _noodle(recipe.second)
	head.add_child(lead.noodle)
	lead.base = ends[0] + Vector3(-cup * 0.1, -cup * 0.55, 0.0)
	lead.out = Vector3(-0.25, -1.0, 0.35).normalized()
	lead.length = size.y * 1.5
	lead.radius = cup * 0.045
	lead.sway = 1.6
	lead.wag = 0.1
	var plug: MeshInstance3D = CreatureParts.blob(
		CreatureRecipe.Shape.PILL,
		Vector3(cup * 0.16, cup * 0.34, cup * 0.16),
		recipe.accent,
		recipe.glow * 3.0
	)
	head.add_child(plug)
	lead.end = plug
	wobblers.append(lead)
	var band: MeshInstance3D = _noodle(recipe.second)
	head.add_child(band)
	var across: float = ends[0].distance_to(ends[1])
	var over: float = _on(face, Vector3.UP).y + 0.035 - ends[0].y
	# `bend` bows a noodle by how much longer it is than the gap it spans.
	var length: float = sqrt(across * across + pow(over / 0.45, 2.0))
	CreatureParts.bend(band, ends[0], ends[1], Vector3.UP, length, cup * 0.09)
