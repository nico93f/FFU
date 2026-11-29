class_name LightKinds
extends RefCounted
## The kinds of light there are (iteration 13, lights as things): each is
## one function below that builds what it looks like out of parts, as the
## junk's kinds are built (`ThingKinds`), and says where a socket holds it
## and where its light comes out. What each does once it hangs is in
## `LightRig`.
##
## | Light | What it does | Follows | Weight |
## |---|---|---|---|
## | moving head | a beam going round, a pool where it lands | the lead; the bars | 6 kg |
## | par can | a wash of colour over everything near it | the kick | 4 kg |
## | blinder | a warm white flash down the hall | the first kick of every 4th bar | 7 kg |
## | red laser | one fat red line across the hall, sweeping | the last bar of four | 5 kg |
## | disco fan | four thin beams, a new figure on every hit | the hat | 5 kg |
## | mirror ball | dots going round over the floor and the crowd | the keys; the bars | 8 kg |
##
## **Adding a kind:** a function here that returns a `LightKind` (its parts
## lying on the floor looking along -Z, a plate at its back, its lens as
## discs of `glass`), its id in `IDS` and `_build`, and what it does in
## `LightRig.entry` (a `ShowLight`: one of the show's kinds, or a new one in
## `ClubShow`). The store stocks it for every socket that `suits` it.

const IDS: Array[StringName] = [&"mover", &"wash", &"blinder", &"laser", &"dancer", &"ball"]

## The lamps' housings, their dark parts, and bare metal.
const BODY: Color = Color(0.34, 0.35, 0.42)
const DARK: Color = Color(0.1, 0.1, 0.13)
const STEEL: Color = Color(0.7, 0.72, 0.78)
## A part turned to lie along the thing's length (a tube's ends at -Z and +Z).
const ALONG: Vector3 = Vector3(PI / 2.0, 0.0, 0.0)
## The colours of a disco fan's four heads.
const FAN_HUES: PackedFloat32Array = [0.95, 0.13, 0.38, 0.58]

static var _kinds: Dictionary[StringName, LightKind] = {}


## The kind with that id, built the first time it is asked for; null if
## there is none.
static func named(id: StringName) -> LightKind:
	if not _kinds.has(id):
		var kind: LightKind = _build(id)
		if kind == null:
			return null
		_kinds[id] = kind
	return _kinds[id]


static func has(id: StringName) -> bool:
	return IDS.has(id)


static func all() -> Array[LightKind]:
	var kinds: Array[LightKind] = []
	for id: StringName in IDS:
		kinds.append(named(id))
	return kinds


static func _build(id: StringName) -> LightKind:
	match id:
		&"mover":
			return _mover()
		&"wash":
			return _wash()
		&"blinder":
			return _blinder()
		&"laser":
			return _laser()
		&"dancer":
			return _dancer()
		&"ball":
			return _ball()
	return null


## A moving head: a fat barrel between two arms, on a plate.
static func _mover() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"mover", "moving head", "a beam that goes round with the bars, bright with the lead"
	)
	kind.follows = &"lead"
	kind.lamps = 1
	kind.moves = true
	kind.nose = 0.56
	var thing: ThingKind = ThingKind.new(&"mover", kind.title)
	thing.mass = 6.0
	thing.friction = 0.7
	thing.bounce = 0.15
	thing.tumble = Vector3(-5.0, 0.0, 1.0)
	var glass: ThingMesh = ThingMesh.new()
	var high: float = 0.17
	thing.tube(0.14, 0.14, 0.36, ThingKind.at(Vector3(0.0, high, -0.06), ALONG), BODY, true, 0.3)
	thing.box(Vector3(0.36, 0.34, 0.07), ThingKind.at(Vector3(0.0, high, 0.275)), DARK)
	for side: float in [-1.0, 1.0]:
		thing.box(
			Vector3(0.04, 0.12, 0.28),
			ThingKind.at(Vector3(side * 0.165, high, 0.12)),
			DARK,
			false,
			0.3
		)
	var pink: Color = Color(1.0, 0.2, 0.7)
	thing.tube(0.155, 0.155, 0.05, ThingKind.at(Vector3(0.0, high, -0.2), ALONG), pink, false)
	thing.tube(0.15, 0.15, 0.02, ThingKind.at(Vector3(0.0, high, 0.05), ALONG), pink, false)
	_disc(glass, 0.12, Vector3(0.0, high, -0.246))
	return _finish(kind, thing, glass, Vector3(0.0, high, 0.31))


## A par can: a wide short can with four flaps round its mouth.
static func _wash() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"wash", "par can", "a wash of colour over everything near it, on every kick"
	)
	kind.follows = &"kick"
	kind.lamps = 1
	kind.nose = 0.44
	var thing: ThingKind = ThingKind.new(&"wash", kind.title)
	thing.mass = 4.0
	thing.friction = 0.7
	thing.bounce = 0.2
	thing.tumble = Vector3(-6.0, 0.0, 1.5)
	var glass: ThingMesh = ThingMesh.new()
	var high: float = 0.2
	thing.tube(0.2, 0.2, 0.28, ThingKind.at(Vector3(0.0, high, -0.02), ALONG), BODY, true, 0.3)
	thing.tube(0.09, 0.09, 0.1, ThingKind.at(Vector3(0.0, high, 0.17), ALONG), DARK, false)
	thing.box(Vector3(0.24, 0.24, 0.05), ThingKind.at(Vector3(0.0, high, 0.245)), DARK)
	var cyan: Color = Color(0.15, 0.85, 1.0)
	thing.tube(0.212, 0.212, 0.04, ThingKind.at(Vector3(0.0, high, -0.13), ALONG), cyan, false)
	# The flaps, opened out a little.
	for flap: int in 4:
		var round: float = flap * PI / 2.0
		var out: Vector3 = Vector3(cos(round), sin(round), 0.0)
		var place: Transform3D = Transform3D(
			Basis(Vector3.BACK, round) * Basis(Vector3.UP, -0.5),
			Vector3(0.0, high, -0.2) + out * 0.23
		)
		thing.box(Vector3(0.015, 0.3, 0.15), place, DARK, false)
	_disc(glass, 0.178, Vector3(0.0, high, -0.166))
	return _finish(kind, thing, glass, Vector3(0.0, high, 0.27))


## A blinder: a flat box with four round lamps in its face.
static func _blinder() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"blinder",
		"blinder",
		"a warm white flash down the hall on the first kick of every fourth bar"
	)
	kind.glow = Color(1.0, 0.85, 0.6)
	kind.lamps = 1
	kind.nose = 0.22
	var thing: ThingKind = ThingKind.new(&"blinder", kind.title)
	thing.mass = 7.0
	thing.friction = 0.7
	thing.bounce = 0.12
	thing.tumble = Vector3(-4.0, 0.0, 0.0)
	var glass: ThingMesh = ThingMesh.new()
	var high: float = 0.21
	thing.box(Vector3(0.56, 0.42, 0.14), ThingKind.at(Vector3(0.0, high, 0.0)), BODY, true, 0.3)
	thing.box(Vector3(0.2, 0.2, 0.04), ThingKind.at(Vector3(0.0, high, 0.09)), DARK, false)
	var amber: Color = Color(1.0, 0.6, 0.15)
	for edge: float in [-1.0, 1.0]:
		thing.box(
			Vector3(0.58, 0.03, 0.03),
			ThingKind.at(Vector3(0.0, high + edge * 0.2, -0.07)),
			amber,
			false
		)
	for x: float in [-0.14, 0.14]:
		for y: float in [-0.1, 0.1]:
			thing.tube(
				0.115,
				0.115,
				0.03,
				ThingKind.at(Vector3(x, high + y, -0.075), ALONG),
				STEEL,
				false,
				0.8
			)
			_disc(glass, 0.098, Vector3(x, high + y, -0.093))
	return _finish(kind, thing, glass, Vector3(0.0, high, 0.11))


## A laser: a long thin barrel with red rings, on a square housing.
static func _laser() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"laser", "red laser", "one fat red line across the hall, for the last bar of every four"
	)
	kind.glow = Color(1.0, 0.05, 0.08)
	kind.nose = 0.86
	var thing: ThingKind = ThingKind.new(&"laser", kind.title)
	thing.mass = 5.0
	thing.friction = 0.7
	thing.bounce = 0.15
	thing.tumble = Vector3(0.0, 9.0, 0.0)
	var glass: ThingMesh = ThingMesh.new()
	var high: float = 0.11
	thing.box(Vector3(0.22, 0.22, 0.3), ThingKind.at(Vector3(0.0, high, 0.2)), BODY, true, 0.3)
	thing.tube(0.07, 0.07, 0.56, ThingKind.at(Vector3(0.0, high, -0.2), ALONG), DARK, true, 0.5)
	thing.box(Vector3(0.18, 0.18, 0.03), ThingKind.at(Vector3(0.0, high, 0.365)), DARK, false)
	var red: Color = Color(1.0, 0.08, 0.1)
	for z: float in [-0.12, -0.24, -0.36]:
		thing.tube(0.09, 0.09, 0.03, ThingKind.at(Vector3(0.0, high, z), ALONG), red, false)
	thing.tube(0.085, 0.085, 0.05, ThingKind.at(Vector3(0.0, high, -0.46), ALONG), red, false)
	_disc(glass, 0.055, Vector3(0.0, high, -0.487), red)
	return _finish(kind, thing, glass, Vector3(0.0, high, 0.38))


## A disco fan: a bar with four small heads in a row, each its own colour.
static func _dancer() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"dancer", "disco fan", "four thin beams of four colours, in a new figure on every hat"
	)
	kind.follows = &"hat"
	kind.glow = Color.WHITE
	kind.nose = 0.37
	var thing: ThingKind = ThingKind.new(&"dancer", kind.title)
	thing.mass = 5.0
	thing.friction = 0.7
	thing.bounce = 0.18
	thing.tumble = Vector3(0.0, 8.0, 2.0)
	var glass: ThingMesh = ThingMesh.new()
	var high: float = 0.1
	thing.box(Vector3(0.86, 0.12, 0.12), ThingKind.at(Vector3(0.0, high, 0.1)), BODY, true, 0.3)
	thing.box(Vector3(0.2, 0.2, 0.04), ThingKind.at(Vector3(0.0, high, 0.18)), DARK, false)
	for head: int in FAN_HUES.size():
		var x: float = (head - 1.5) * 0.21
		var hue: Color = Color.from_hsv(FAN_HUES[head], 0.9, 1.0)
		thing.tube(0.075, 0.075, 0.2, ThingKind.at(Vector3(x, high, -0.06), ALONG), DARK, true, 0.4)
		thing.tube(0.086, 0.086, 0.04, ThingKind.at(Vector3(x, high, -0.13), ALONG), hue, false)
		_disc(glass, 0.062, Vector3(x, high, -0.166), hue)
	return _finish(kind, thing, glass, Vector3(0.0, high, 0.2))


## A mirror ball with its motor on top: it hangs by the motor.
static func _ball() -> LightKind:
	var kind: LightKind = LightKind.new(
		&"ball",
		"mirror ball",
		"dots of light going round over the floor and the crowd, bright with the keys"
	)
	kind.follows = &"keys"
	kind.glow = Color.WHITE
	kind.hangs = true
	kind.nose = 0.47
	var thing: ThingKind = ThingKind.new(&"ball", kind.title)
	thing.mass = 8.0
	thing.friction = 0.55
	thing.bounce = 0.2
	thing.drag = 0.08
	thing.spin_drag = 1.6
	thing.tumble = Vector3(-5.0, 0.0, 0.0)
	var glass: ThingMesh = ThingMesh.new()
	thing.ball(
		0.28,
		ThingKind.at(Vector3(0.0, 0.28, 0.0)),
		Color(0.82, 0.84, 0.92),
		true,
		ThingMesh.MIRROR,
		Callable(),
		Vector2i(28, 14)
	)
	thing.tube(0.05, 0.05, 0.1, ThingKind.at(Vector3(0.0, 0.6, 0.0)), DARK, false)
	thing.box(Vector3(0.22, 0.1, 0.22), ThingKind.at(Vector3(0.0, 0.7, 0.0)), Color(1.0, 0.75, 0.1))
	var band: CylinderMesh = CylinderMesh.new()
	band.top_radius = 0.1
	band.bottom_radius = 0.1
	band.height = 0.03
	band.radial_segments = 20
	band.rings = 1
	glass.add(band, ThingKind.at(Vector3(0.0, 0.635, 0.0)), Color.WHITE)
	return _finish(kind, thing, glass, Vector3(0.0, 0.75, 0.0))


## A round lens in a lamp's face, looking along -Z.
static func _disc(glass: ThingMesh, radius: float, at: Vector3, tint: Color = Color.WHITE) -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.014
	disc.radial_segments = 20
	disc.rings = 1
	glass.add(disc, ThingKind.at(at, ALONG), tint)


## The thing is finished (which moves its parts so that its origin is the
## middle of the box round it), and its lens and its tail are moved with it.
static func _finish(
	kind: LightKind, thing: ThingKind, glass: ThingMesh, tail: Vector3
) -> LightKind:
	var before: Vector3 = thing.shape_places[0].origin
	kind.thing = thing.finish()
	var moved: Vector3 = thing.shape_places[0].origin - before
	kind.lens = glass.build(moved)
	kind.tail = tail + moved
	return kind
