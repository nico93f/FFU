class_name CableJack
extends Node3D
## A jack on a real instrument (iteration 15, package E): where an easy
## machine's cable is plugged in. A small box on the instrument's end, its
## socket facing the player's side with a ring round it, and on top a sign
## saying FROM and the machine whose cable is in it (`CablePlate`), lit in
## the instrument's colour. One plug at a time (`docked`); a synthesizer's
## takes the cables that write notes (`SYNTH`), a drum machine's the Bop
## Pot's (`DRUMS`): the other kind is refused, plainly, on its sign.
##
## While a plug that it takes is in the player's hands its ring breathes,
## bright where the plug would go now (`calling`). A light that runs down a
## cable flashes its lamp when it arrives (`arrive`).
##
## Its origin is the middle of the box's foot; the socket looks out along
## +Z. Made by `StudioCables`, on the instrument, so it goes where the
## instrument goes.

enum Kind { SYNTH, DRUMS }
enum Call { NONE, OPEN, HOT }

const BOX: Vector3 = Vector3(0.12, 0.13, 0.16)
## The sign over it, and how far it leans back. Narrow enough to stand in the
## 0.2 m between two synthesizers (`aside` moves it off the box's middle).
const SIGN: Vector2 = Vector2(0.19, 0.1)
const SIGN_LEAN: float = 0.35
const RING: Color = Color(0.7, 0.68, 0.62)

## The instrument it is on, and what kind of cable it takes.
var instrument: Instrument
var kind: Kind = Kind.SYNTH
## What it is called (SYNTH 1, DRUM MACHINE), and its colour.
var called: String = ""
var colour: Color = Color.WHITE
## The cable whose plug is in it, or null.
var docked: GearCable = null
var calling: Call = Call.NONE
var sign: CablePlate

var _ring: StandardMaterial3D
var _breath: float = 0.0
## Game time, for breathing (a clip's time, not the wall's).
var _clock: float = 0.0


func _init(on: Instrument, takes: Kind, name_text: String, tint: Color, aside: float = 0.0) -> void:
	instrument = on
	kind = takes
	called = name_text
	colour = tint
	var box: MeshInstance3D = Shapes.box(BOX, Shapes.paint(GearLook.CHASSIS, 0.0, 0.5))
	box.position = Vector3(0.0, BOX.y / 2.0, 0.0)
	add_child(box)
	# The socket: a metal ring with a hole, and a ring of light round it.
	var face: float = BOX.z / 2.0
	var nut: MeshInstance3D = Shapes.cylinder(0.026, 0.012, Shapes.paint(RING, 0.0, 0.3))
	nut.rotation.x = PI / 2.0
	nut.position = Vector3(0.0, BOX.y * 0.45, face + 0.006)
	add_child(nut)
	var hole: MeshInstance3D = Shapes.cylinder(0.014, 0.014, Shapes.paint(Color.BLACK, 0.0, 0.9))
	hole.rotation.x = PI / 2.0
	hole.position = Vector3(0.0, BOX.y * 0.45, face + 0.008)
	add_child(hole)
	_ring = GearLook.plastic(Color(0.1, 0.1, 0.12), 0.3)
	var glow: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.032
	torus.outer_radius = 0.042
	torus.rings = 24
	torus.ring_segments = 8
	glow.mesh = torus
	glow.material_override = _ring
	glow.rotation.x = PI / 2.0
	glow.position = Vector3(0.0, BOX.y * 0.45, face + 0.003)
	add_child(glow)
	# Only the box casts a shadow: the small parts would cost a draw each in
	# every shadow, and show none.
	for part: MeshInstance3D in [nut, hole, glow]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign = CablePlate.new(SIGN, "FROM")
	sign.position = Vector3(aside, BOX.y, BOX.z * 0.1)
	sign.rotation.x = -SIGN_LEAN
	add_child(sign)
	set_process(false)


func _ready() -> void:
	show_what_is_in_it()


## Where a plug's tip goes, in the world, and the way it looks out.
func mouth() -> Vector3:
	return global_transform * Vector3(0.0, BOX.y * 0.45, BOX.z / 2.0 + 0.01)


func out() -> Vector3:
	return global_basis.z.normalized()


## Whether it takes that cable's plug.
func takes(cable: GearCable) -> bool:
	return cable.kind == kind


## The sign says whose cable is in it, or NOTHING.
func show_what_is_in_it() -> void:
	if docked != null:
		sign.say(docked.called, colour, true)
	else:
		sign.say("NOTHING", colour, false)
	_light()


## A light that ran down the cable got here.
func arrive() -> void:
	sign.flash()
	_breath = 1.0
	set_process(true)


## A plug of the other kind: its sign says so, in red, for a moment.
func refuse() -> void:
	sign.refuse("DRUMS ONLY" if kind == Kind.DRUMS else "NO DRUMS HERE")
	_breath = 1.0
	set_process(true)


## Breathe, as `calling` says.
func call_for(how: Call) -> void:
	if how == calling:
		return
	calling = how
	set_process(true)


func _process(delta: float) -> void:
	_breath = maxf(0.0, _breath - delta * 2.5)
	_clock += delta
	_light()
	if calling == Call.NONE and _breath <= 0.0:
		set_process(false)


func _light() -> void:
	var glow: float = 1.2 if docked != null else 0.35
	match calling:
		Call.OPEN:
			glow = 0.8 + 0.7 * (0.5 + 0.5 * sin(_clock * 6.0))
		Call.HOT:
			glow = 2.6 + 1.2 * (0.5 + 0.5 * sin(_clock * 11.0))
	GearLook.light(_ring, colour, glow + 3.0 * _breath)
