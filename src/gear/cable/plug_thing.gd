class_name PlugThing
extends Thing
## The plug at the end of an easy machine's cable (iteration 15, package
## E): a thing like any other, grabbed (F), whipped over the head, carried,
## dropped and thrown (`Grabber`), and plugged into a jack (`CableJack`),
## where it sits frozen until it is grabbed out again. A white flag on its
## boot says whose it is (the machine's name, both sides), as studio cables
## are flagged with tape.
##
## Built lying along Z: its tip forward (-Z), the cable out of its back
## (+Z), the flag standing up. Carried over the head it points ahead, and
## the cable trails behind. Made by a `PlugPool`, never with `new`.

## The plug's kind: the same for every cable.
const ID: StringName = &"plug"
const GRIP: float = 0.04
const TIP: float = 0.012
## How deep its tip goes into a jack.
const TIP_IN: float = 0.05
const LETTERS: float = 0.024
const INK: Color = Color(0.08, 0.08, 0.1)

static var _kind: ThingKind = null

## The cable it ends, and the jack it is in (null: not in one).
var cable: GearCable = null
var jack: CableJack = null

var _flags: Array[Label3D] = []


func _init(of: ThingKind) -> void:
	super(of)
	var box: AABB = of.bounds
	for side: float in [-1.0, 1.0]:
		var flag: Label3D = GearLook.print_on("", LETTERS, INK)
		flag.rotation = Vector3(0.0, side * PI / 2.0, 0.0)
		flag.double_sided = false
		flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flag.position = Vector3(side * 0.004, box.end.y - 0.035, box.end.z - 0.055)
		add_child(flag)
		_flags.append(flag)


## The kind every plug is.
static func plug_kind() -> ThingKind:
	if _kind == null:
		_kind = _build().finish()
	return _kind


## Whose it is, on its flag.
func name_it(whose: String) -> void:
	for flag: Label3D in _flags:
		flag.text = whose


func called() -> String:
	return "the %s's cable" % cable.called.capitalize() if cable != null else "the plug"


## Where the cable leaves it, in the world, and the way it leaves (straight
## out of its back).
func tail() -> Vector3:
	return global_transform * Vector3(0.0, _axis_y(), kind.bounds.end.z - 0.01)


func tail_out() -> Vector3:
	return global_basis.z.normalized()


## Its tip, in its own space.
static func tip_at() -> Vector3:
	var box: AABB = plug_kind().bounds
	return Vector3(0.0, box.position.y + GRIP, box.position.z)


## Where it sits in a jack whose mouth is at `mouth`, looking out along
## `out`: its tip in, its flag up.
static func seated(mouth: Vector3, out: Vector3) -> Transform3D:
	var up: Vector3 = Vector3.UP if absf(out.y) < 0.95 else Vector3.BACK
	var turned: Basis = Basis.looking_at(-out, up)
	var origin: Vector3 = mouth - out * TIP_IN - turned * tip_at()
	return Transform3D(turned, origin)


func _axis_y() -> float:
	return kind.bounds.position.y + GRIP


## A chunky jack plug, big enough for the hands: a metal tip, a collar, a
## black grip, a rubber boot, and the white flag.
static func _build() -> ThingKind:
	var made: ThingKind = ThingKind.new(ID, "plug")
	made.mass = 0.4
	made.friction = 0.8
	made.bounce = 0.25
	made.drag = 0.05
	made.spin_drag = 1.5
	made.tumble = Vector3(-6.0, 3.0, 0.0)
	var lying: Vector3 = Vector3(PI / 2.0, 0.0, 0.0)
	var metal: Color = Color(0.78, 0.76, 0.7)
	var black: Color = Color(0.07, 0.07, 0.08)
	made.tube(TIP, TIP, 0.055, ThingKind.at(Vector3(0.0, 0.0, -0.19), lying), metal, false, 0.7)
	made.ball(TIP * 1.15, ThingKind.at(Vector3(0.0, 0.0, -0.218)), metal, false, 0.7)
	made.tube(0.03, 0.03, 0.03, ThingKind.at(Vector3(0.0, 0.0, -0.148), lying), metal, false, 0.6)
	made.tube(GRIP, GRIP, 0.14, ThingKind.at(Vector3(0.0, 0.0, -0.063), lying), black)
	# The boot narrows from the grip to the cable.
	made.tube(0.03, 0.018, 0.07, ThingKind.at(Vector3(0.0, 0.0, 0.042), lying), black, false)
	# The flag: a strip of white tape stuck up from the boot. Solid (and a
	# little thicker than it looks): a plug lying down does not roll away.
	var flag: Transform3D = ThingKind.at(Vector3(0.0, GRIP + 0.035, 0.03))
	made.box(Vector3(0.006, 0.075, 0.1), flag, Color(0.92, 0.91, 0.86), false)
	var stop: BoxShape3D = BoxShape3D.new()
	stop.size = Vector3(0.03, 0.075, 0.1)
	made.solid(stop, flag)
	return made
