class_name MixerFader
extends GearPart
## A fader on the stage's mixer: a fat cap in its track's colour that slides
## along a groove, away from the player for louder. What it moves is a dial
## (`dial`, the strip's `_fader` parameter); the mixer moves the dial when the
## cap is dragged or the wheel is turned over it (`Mixer._drag`, `_wheel`).
## Its origin is the near end of its groove, on the deck; the groove runs
## towards -Z for `travel` metres.

const CAP: Vector3 = Vector3(0.05, 0.028, 0.032)

var dial: Dial = null
var travel: float = 0.3
var tint: Color = Color.WHITE

var _cap: MeshInstance3D
var _paint: StandardMaterial3D
var _line: StandardMaterial3D
var _shown: float = -1.0


func _init(part_id: String, length: float) -> void:
	id = part_id
	travel = length
	_paint = GearLook.plastic(GearLook.CAP, 0.4)
	_cap = Shapes.box(CAP, _paint)
	add_child(_cap)
	_line = Shapes.paint(Color.WHITE, 1.0)
	var line: MeshInstance3D = Shapes.box(Vector3(CAP.x * 0.9, 0.002, 0.006), _line)
	line.position.y = CAP.y / 2.0 + 0.001
	_cap.add_child(line)
	# No higher than the cap: a ray to the MUTE in front of it passes over.
	hit = AABB(Vector3(-0.045, 0.0, -travel - 0.02), Vector3(0.09, CAP.y + 0.004, travel + 0.05))
	_place(1.0)


func _process(_delta: float) -> void:
	var at: float = dial.position() if dial != null else 1.0
	_paint.albedo_color = (
		GearKnob.BODY_HELD if held else (GearKnob.BODY_HOVER if hovered else GearLook.CAP)
	)
	if not is_equal_approx(at, _shown):
		_place(at)
	GearLook.light(_paint, tint, 0.25 + at * 0.9)
	GearLook.light(_line, tint.lerp(Color.WHITE, 0.6), 1.2)


func _place(at: float) -> void:
	_shown = at
	_cap.position = Vector3(0.0, CAP.y / 2.0, -travel * at)
	touch = _cap.position + Vector3(0.0, CAP.y / 2.0, 0.0)
