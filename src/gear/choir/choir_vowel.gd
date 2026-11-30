class_name ChoirVowel
extends Node3D
## The Mouth Choir's VOWEL slider (iteration 16, package G): a long slot
## across the deck, A at its left to U at its right (ah, eh, ee, oh, oo), and
## a cap dragged along it. It is the cutoff of the synthesizer the choir is
## plugged into, on the vowel filter, whose knob goes A E I O U evenly along
## its travel (`docs/specs/20-sounds-that-move.md`, package A): so the cap is
## where that knob is heard, and moving it turns that knob.
##
## Two parts: the cap (`vowel`), held and dragged, and the slot (`vowels`), a
## click on which puts the cap there and holds it. The choir does what they
## do; this is their look and where along the travel a point is.
##
## Its origin is the middle of the slot, lying on the deck; the travel is
## along X.

## The cap's and the slot's ids.
const CAP_ID: String = "vowel"
const SLOT_ID: String = "vowels"
## How long the travel is, and the cap.
const TRAVEL: float = 0.8
const CAP: Vector3 = Vector3(0.046, 0.026, 0.05)
const SLOT: Vector3 = Vector3(TRAVEL + 0.05, 0.006, 0.022)
## The vowels along it, and what each sounds like.
const VOWELS: Array[String] = ["A", "E", "I", "O", "U"]
const SOUNDS_LIKE: Array[String] = ["AH", "EH", "EE", "OH", "OO"]
const BODY: Color = Color(0.92, 0.6, 0.78)
const GLOW: Color = Color(1.0, 0.45, 0.72)

var cap: GearPart
var slot: GearPart
## Where the cap is, 0 (A) to 1 (U).
var at: float = 0.0

var _cap_paint: StandardMaterial3D
var _glow: MeshInstance3D
var _marks: Array[Label3D] = []


func _init() -> void:
	slot = GearPart.new()
	slot.id = SLOT_ID
	var under: Vector3 = Vector3(-SLOT.x / 2.0, -0.004, -SLOT.z / 2.0)
	slot.hit = AABB(under, Vector3(SLOT.x, SLOT.y + 0.008, SLOT.z)).grow(0.01)
	slot.touch = Vector3(0.0, SLOT.y, 0.0)
	var groove: MeshInstance3D = Shapes.box(SLOT, Shapes.paint(Color(0.02, 0.02, 0.03), 0.0, 0.6))
	groove.position.y = SLOT.y / 2.0
	slot.add_child(groove)
	_glow = Shapes.box(Vector3(1.0, 0.002, SLOT.z * 0.45), Shapes.paint(GLOW, 1.6, 0.5))
	_glow.position.y = SLOT.y + 0.001
	slot.add_child(_glow)
	cap = GearPart.new()
	cap.id = CAP_ID
	_cap_paint = GearLook.plastic(BODY, 0.4)
	var block: MeshInstance3D = Shapes.box(CAP, _cap_paint)
	block.position.y = CAP.y / 2.0 + SLOT.y
	cap.add_child(block)
	var line: MeshInstance3D = Shapes.box(
		Vector3(0.006, 0.002, CAP.z * 0.9), Shapes.paint(Color(0.1, 0.02, 0.06), 0.0, 0.5)
	)
	line.position.y = CAP.y + SLOT.y + 0.001
	cap.add_child(line)
	cap.hit = AABB(Vector3(-CAP.x / 2.0, 0.0, -CAP.z / 2.0), CAP + Vector3(0.0, SLOT.y, 0.0))
	cap.hit = cap.hit.grow(0.006)
	cap.touch = Vector3(0.0, CAP.y + SLOT.y, 0.0)
	for index: int in VOWELS.size():
		var x: float = x_of(index / (VOWELS.size() - 1.0))
		var tick: MeshInstance3D = Shapes.box(
			Vector3(0.003, 0.002, 0.012), Shapes.paint(GearLook.INK, 0.3, 0.6)
		)
		tick.position = Vector3(x, 0.001, SLOT.z / 2.0 + 0.012)
		add_child(tick)


## The letters under the ticks, once the slot is on the deck (lettering is
## the deck's, so that the face frames it).
func print_marks(onto: Node3D) -> void:
	for index: int in VOWELS.size():
		var x: float = position.x + x_of(index / (VOWELS.size() - 1.0))
		var z: float = position.z + SLOT.z / 2.0 + 0.036
		var big: Label3D = GearLook.print_at(
			onto, VOWELS[index], Vector2(x, z), GearLook.INK, 0, 0.02
		)
		_marks.append(big)
		GearLook.print_at(onto, SOUNDS_LIKE[index], Vector2(x, z + 0.026), GearLook.HINT, 0, 0.011)


## Put the cap at `to` (0 A to 1 U): the slot glows from its start up to it.
func place(to: float) -> void:
	to = clampf(to, 0.0, 1.0)
	if is_equal_approx(to, at) and cap.position.x == x_of(at):
		return
	at = to
	cap.position = Vector3(x_of(at), 0.0, 0.0)
	var reach: float = maxf(at * TRAVEL, 0.001)
	_glow.scale = Vector3(reach, 1.0, 1.0)
	_glow.position.x = -TRAVEL / 2.0 + reach / 2.0
	var nearest: int = roundi(at * (VOWELS.size() - 1))
	for index: int in _marks.size():
		_marks[index].modulate = GLOW.lightened(0.3) if index == nearest else GearLook.INK


## The cap lit while held, brighter with the pointer on it.
func light(held: bool, hovered: bool) -> void:
	var glow: float = 0.8 if held else (0.35 if hovered else 0.1)
	if not is_equal_approx(_cap_paint.emission_energy_multiplier, glow):
		GearLook.light(_cap_paint, GLOW, glow)


## Where along the slot a place of the travel is (its own X).
static func x_of(along: float) -> float:
	return -TRAVEL / 2.0 + along * TRAVEL


## A point of the world on the deck's plane, as a place of the travel (past
## either end beyond 0 and 1).
func along_of(point: Vector3) -> float:
	return (to_local(point).x + TRAVEL / 2.0) / TRAVEL
