class_name ThingKinds
extends RefCounted
## The things there are: party junk of clearly different sizes and weights.
## Each is one function below that adds parts to a `ThingKind` and sets how
## it behaves. A new thing is a new function, and its name in `IDS`.
##
## Weights are real ones, more or less, because the point is that a throw
## feels like that thing: the same arms send a pizza box across the room and
## a bass bin half a metre.
##
## | Thing | Size (m) | Weight | How it behaves |
## |---|---|---|---|
## | pizza box | 0.44 x 0.05 x 0.44 | 0.35 kg | slides, flies flat and spinning |
## | beach ball | 0.72 across | 0.25 kg | bounces high, the air stops it, floats down |
## | pool ring | 1.18 across | 0.4 kg | bouncy, light, things fall through its hole |
## | traffic cone | 0.38 x 0.55 | 1.8 kg | rubbery, tumbles, rolls in a circle |
## | plastic chair | 0.52 x 0.9 x 0.56 | 2.8 kg | tumbles end over end and clatters on its legs |
## | disco ball | 0.6 across | 7 kg | thuds and rolls on |
## | keg | 0.4 x 0.62 | 13 kg | heavy; sits on the head; rolls on its side |
## | bass bin | 0.52 x 0.8 x 0.46 | 30 kg | too heavy to lift over the head; hangs low |

const IDS: Array[StringName] = [
	&"disco_ball",
	&"chair",
	&"beach_ball",
	&"cone",
	&"pizza_box",
	&"keg",
	&"pool_ring",
	&"bass_bin",
]

const WHITE: Color = Color(0.93, 0.93, 0.88)

static var _kinds: Dictionary[StringName, ThingKind] = {}


## The kind with that id, built the first time it is asked for.
static func named(id: StringName) -> ThingKind:
	if not _kinds.has(id):
		var kind: ThingKind = _build(id)
		if kind == null:
			push_error("there is no kind of thing called %s" % id)
			return null
		_kinds[id] = kind.finish()
	return _kinds[id]


static func all() -> Array[ThingKind]:
	var kinds: Array[ThingKind] = []
	for id: StringName in IDS:
		kinds.append(named(id))
	return kinds


static func _build(id: StringName) -> ThingKind:
	match id:
		&"disco_ball":
			return _disco_ball()
		&"chair":
			return _chair()
		&"beach_ball":
			return _beach_ball()
		&"cone":
			return _cone()
		&"pizza_box":
			return _pizza_box()
		&"keg":
			return _keg()
		&"pool_ring":
			return _pool_ring()
		&"bass_bin":
			return _bass_bin()
	return null


## A mirror ball, sixty centimetres across, with the cap it hung from.
static func _disco_ball() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"disco_ball", "disco ball")
	kind.mass = 7.0
	kind.friction = 0.55
	kind.bounce = 0.22
	kind.drag = 0.08
	kind.spin_drag = 2.4
	kind.round = true
	kind.tumble = Vector3(-5.0, 0.0, 0.0)
	var silver: Color = Color(0.82, 0.84, 0.92)
	kind.ball(
		0.3,
		ThingKind.at(Vector3(0.0, 0.3, 0.0)),
		silver,
		true,
		ThingMesh.MIRROR,
		Callable(),
		Vector2i(28, 14)
	)
	kind.tube(0.05, 0.05, 0.05, ThingKind.at(Vector3(0.0, 0.6, 0.0)), Color(0.3, 0.3, 0.36), false)
	return kind


## A white plastic garden chair, all one piece.
static func _chair() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"chair", "plastic chair")
	kind.mass = 2.8
	kind.friction = 0.6
	kind.bounce = 0.3
	kind.spin_drag = 0.3
	kind.tumble = Vector3(-7.0, 0.0, 1.5)
	var shade: Color = Color(0.8, 0.8, 0.78)
	kind.box(Vector3(0.46, 0.035, 0.44), ThingKind.at(Vector3(0.0, 0.43, 0.0)), WHITE)
	# The legs, splayed a little.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kind.box(
				Vector3(0.045, 0.44, 0.045),
				ThingKind.at(Vector3(x * 0.21, 0.215, z * 0.2), Vector3(z * 0.07, 0.0, -x * 0.07)),
				shade
			)
	# The back: two rails with slats between them, solid as one slab.
	var lean: Vector3 = Vector3(0.14, 0.0, 0.0)
	var back: Transform3D = ThingKind.at(Vector3(0.0, 0.67, 0.245), lean)
	kind.box(Vector3(0.46, 0.11, 0.03), back * ThingKind.at(Vector3(0.0, 0.17, 0.0)), WHITE, false)
	kind.box(Vector3(0.46, 0.07, 0.03), back * ThingKind.at(Vector3(0.0, -0.16, 0.0)), WHITE, false)
	for slat: int in 4:
		kind.box(
			Vector3(0.055, 0.24, 0.025),
			back * ThingKind.at(Vector3((slat - 1.5) * 0.115, 0.0, 0.0)),
			shade,
			false
		)
	var slab: BoxShape3D = BoxShape3D.new()
	slab.size = Vector3(0.46, 0.45, 0.03)
	kind.solid(slab, back)
	# The arms.
	for x: float in [-1.0, 1.0]:
		kind.box(Vector3(0.05, 0.03, 0.42), ThingKind.at(Vector3(x * 0.235, 0.64, 0.03)), WHITE)
		kind.box(Vector3(0.045, 0.2, 0.045), ThingKind.at(Vector3(x * 0.235, 0.535, -0.16)), shade)
	return kind


## Six stripes and two white caps, full of air.
static func _beach_ball() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"beach_ball", "beach ball")
	kind.mass = 0.25
	kind.friction = 0.6
	kind.bounce = 0.78
	kind.drag = 1.3
	kind.spin_drag = 0.8
	kind.floaty = 0.45
	kind.round = true
	kind.tumble = Vector3(-3.0, 0.0, 0.0)
	var stripes: Array[Color] = [
		Color(0.95, 0.15, 0.2),
		WHITE,
		Color(1.0, 0.8, 0.1),
		WHITE,
		Color(0.1, 0.45, 0.95),
		WHITE,
	]
	var paint: Callable = func(where: Vector2) -> Color:
		if where.y < 0.08 or where.y > 0.92:
			return WHITE
		return stripes[int(where.x * stripes.size()) % stripes.size()]
	kind.ball(0.36, ThingKind.at(Vector3(0.0, 0.36, 0.0)), WHITE, true, 0.0, paint)
	return kind


## An orange road cone on a square foot.
static func _cone() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"cone", "traffic cone")
	kind.mass = 1.8
	kind.friction = 0.75
	kind.bounce = 0.38
	kind.tumble = Vector3(-8.0, 0.0, 2.0)
	var orange: Color = Color(1.0, 0.4, 0.05)
	kind.box(
		Vector3(0.38, 0.03, 0.38), ThingKind.at(Vector3(0.0, 0.015, 0.0)), Color(0.9, 0.3, 0.03)
	)
	kind.tube(0.15, 0.03, 0.52, ThingKind.at(Vector3(0.0, 0.29, 0.0)), orange)
	# A white band: a slice of a slightly wider cone, a little way up.
	kind.tube(0.108, 0.08, 0.12, ThingKind.at(Vector3(0.0, 0.29, 0.0)), WHITE, false)
	return kind


## A flat cardboard box with a red spot on the lid.
static func _pizza_box() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"pizza_box", "pizza box")
	kind.mass = 0.35
	kind.friction = 0.5
	kind.bounce = 0.12
	kind.drag = 0.25
	kind.spin_drag = 0.3
	kind.tumble = Vector3(0.0, 14.0, 0.0)
	var card: Color = Color(0.85, 0.66, 0.42)
	kind.box(Vector3(0.44, 0.045, 0.44), ThingKind.at(Vector3(0.0, 0.0225, 0.0)), card)
	kind.box(
		Vector3(0.45, 0.006, 0.45),
		ThingKind.at(Vector3(0.0, 0.03, 0.0)),
		Color(0.6, 0.44, 0.26),
		false
	)
	kind.tube(
		0.14, 0.14, 0.004, ThingKind.at(Vector3(0.0, 0.047, 0.0)), Color(0.9, 0.12, 0.1), false
	)
	kind.tube(0.07, 0.07, 0.004, ThingKind.at(Vector3(0.0, 0.049, 0.0)), WHITE, false)
	return kind


## A steel beer keg, empty: thirteen kilos.
static func _keg() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"keg", "keg")
	kind.mass = 13.0
	kind.friction = 0.5
	kind.bounce = 0.12
	kind.spin_drag = 0.45
	kind.tumble = Vector3(-3.0, 0.0, 0.0)
	var steel: Color = Color(0.66, 0.69, 0.76)
	var band: Color = Color(0.15, 0.4, 0.95)
	kind.tube(0.2, 0.2, 0.62, ThingKind.at(Vector3(0.0, 0.31, 0.0)), steel, true, 0.6)
	for y: float in [0.035, 0.585]:
		kind.tube(0.215, 0.215, 0.07, ThingKind.at(Vector3(0.0, y, 0.0)), steel, false, 0.6)
	for y: float in [0.22, 0.4]:
		kind.tube(0.208, 0.208, 0.03, ThingKind.at(Vector3(0.0, y, 0.0)), steel, false, 0.6)
	kind.tube(0.203, 0.203, 0.13, ThingKind.at(Vector3(0.0, 0.31, 0.0)), band, false, 0.2)
	kind.tube(0.04, 0.04, 0.03, ThingKind.at(Vector3(0.0, 0.6, 0.0)), Color(0.2, 0.2, 0.24), false)
	return kind


## An inflatable ring for the pool, pink and white, wide enough to fall over
## somebody's head.
static func _pool_ring() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"pool_ring", "pool ring")
	kind.mass = 0.4
	kind.friction = 0.7
	kind.bounce = 0.6
	kind.drag = 0.7
	kind.spin_drag = 0.6
	kind.floaty = 0.2
	kind.tumble = Vector3(-1.0, 6.0, 0.0)
	var pink: Color = Color(1.0, 0.25, 0.6)
	var paint: Callable = func(where: Vector2) -> Color:
		return pink if int(where.x * 12.0) % 2 == 0 else WHITE
	kind.ring(0.47, 0.12, ThingKind.at(Vector3(0.0, 0.12, 0.0)), pink, true, paint)
	return kind


## A speaker cabinet with one big cone: thirty kilos of chipboard.
static func _bass_bin() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"bass_bin", "bass bin")
	kind.mass = 30.0
	kind.friction = 0.8
	kind.bounce = 0.03
	kind.carry = ThingKind.Carry.LOW
	kind.tumble = Vector3(-0.8, 0.0, 0.0)
	var cabinet: Color = Color(0.3, 0.24, 0.42)
	var metal: Color = Color(0.7, 0.72, 0.78)
	var size: Vector3 = Vector3(0.52, 0.8, 0.46)
	kind.box(size, ThingKind.at(Vector3(0.0, 0.4, 0.0)), cabinet)
	# The cone, on its front.
	var face: float = -size.z / 2.0
	var flat: Vector3 = Vector3(PI / 2.0, 0.0, 0.0)
	kind.tube(
		0.21, 0.21, 0.02, ThingKind.at(Vector3(0.0, 0.31, face - 0.01), flat), metal, false, 0.5
	)
	kind.tube(
		0.18,
		0.18,
		0.022,
		ThingKind.at(Vector3(0.0, 0.31, face - 0.012), flat),
		Color(0.1, 0.1, 0.13),
		false
	)
	kind.tube(
		0.07,
		0.07,
		0.024,
		ThingKind.at(Vector3(0.0, 0.31, face - 0.014), flat),
		Color(1.0, 0.55, 0.1),
		false
	)
	# The horn above it, the corners and the handle.
	kind.box(
		Vector3(0.34, 0.1, 0.02),
		ThingKind.at(Vector3(0.0, 0.66, face - 0.01)),
		Color(0.1, 0.1, 0.13),
		false
	)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				kind.box(
					Vector3(0.07, 0.07, 0.07),
					ThingKind.at(
						Vector3(
							x * (size.x / 2.0 - 0.03), 0.03 + y * 0.74, z * (size.z / 2.0 - 0.03)
						)
					),
					metal,
					false,
					0.5
				)
	kind.box(Vector3(0.2, 0.025, 0.05), ThingKind.at(Vector3(0.0, 0.81, 0.0)), metal, false, 0.5)
	return kind
