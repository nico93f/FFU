class_name CablePlate
extends Node3D
## A small sign at either end of a cable (iteration 15, package E): a word
## over a name (INTO SYNTH 1 on an easy machine, FROM LUG by a synthesizer's
## jack), the name and the rim lit in the colour of the instrument the cable
## goes into, and a lamp in its corner that flashes when notes go down the
## cable (SEND, at the machine) or arrive (at the jack). Plain, small: the
## easy machines' faces are redesigned round it (package F).
##
## Its origin is the middle of its foot; it stands up along +Y and faces +Z.

## Lettering: the word, and the name (shrunk to fit).
const WORD_LETTERS: float = 0.016
const NAME_LETTERS: float = 0.034
const FACE: Color = Color(0.03, 0.03, 0.04)
const DIM: Color = Color(0.45, 0.45, 0.5)
## Amber: plugged into nothing. Red: a plug refused.
const NOTHING: Color = Color(1.0, 0.62, 0.22)
const REFUSED: Color = Color(1.0, 0.25, 0.2)
## How long a flash of the lamp, and a refusal, are seen (seconds).
const FLASH_TIME: float = 0.35
const REFUSAL_TIME: float = 1.6

var size: Vector2

## The name on its face, and on its back if it has two faces.
var _names: Array[Label3D] = []
var _rim: StandardMaterial3D
var _lamp: StandardMaterial3D
var _colour: Color = Color.WHITE
var _lit: bool = false
var _said: String = ""
var _now: String = ""
var _flash: float = 0.0
var _refusal: float = 0.0


## A sign `wide` across and up, its word over its name; with `two_faces`
## printed on its back as well (one the room sees from behind).
func _init(wide: Vector2, word: String, two_faces: bool = false) -> void:
	size = wide
	# The plate, and a lit rim showing round its edges (a box a little larger
	# and thinner behind it), and a lamp through it, seen from either face:
	# three meshes, none casting a shadow.
	_part(Shapes.box(Vector3(size.x, size.y, 0.03), Shapes.paint(FACE, 0.0, 0.6)), Vector3.ZERO)
	_rim = GearLook.plastic(Color(0.12, 0.12, 0.14), 0.4)
	_part(Shapes.box(Vector3(size.x + 0.014, size.y + 0.014, 0.022), _rim), Vector3.ZERO)
	_lamp = GearLook.plastic(Color(0.15, 0.15, 0.17), 0.3)
	_part(Shapes.sphere(0.019, _lamp), Vector3(size.x / 2.0 - 0.024, size.y / 2.0 - 0.024, 0.0))
	for face: int in 2 if two_faces else 1:
		var turned: Basis = Basis(Vector3.UP, PI * face)
		var lift: float = 0.002 + 0.032 * face
		var says: Label3D = _letters(word, WORD_LETTERS, HORIZONTAL_ALIGNMENT_LEFT, turned)
		says.modulate = GearLook.INK
		says.position = turned * Vector3(-size.x / 2.0 + 0.018, size.y - 0.022, lift)
		var named: Label3D = _letters("", NAME_LETTERS, HORIZONTAL_ALIGNMENT_CENTER, turned)
		named.position = turned * Vector3(0.0, size.y * 0.4, lift)
		_names.append(named)
	set_process(false)


## The name it shows, in the instrument's colour (lit), or dim.
func say(name_text: String, colour: Color, lit: bool) -> void:
	_said = name_text
	_colour = colour
	_lit = lit
	_show()


## The lamp flashes in its colour: notes went by.
func flash() -> void:
	_flash = FLASH_TIME
	set_process(true)
	_show()


## Something else in red for a moment (a plug refused), then its name again.
func refuse(why: String) -> void:
	_refusal = REFUSAL_TIME
	_now = why
	set_process(true)
	_show()


## What the name says right now.
func says() -> String:
	return _now if _refusal > 0.0 else _said


## Whether the lamp is lit now.
func is_flashing() -> bool:
	return _flash > 0.0


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	_refusal = maxf(0.0, _refusal - delta)
	_show()
	if _flash <= 0.0 and _refusal <= 0.0:
		set_process(false)


func _show() -> void:
	var colour: Color = _colour if _lit else NOTHING
	for named: Label3D in _names:
		if _refusal > 0.0:
			var blink: bool = fmod(_refusal, 0.4) > 0.12
			named.modulate = REFUSED * (1.6 if blink else 0.7)
			_fit(named, _now, NAME_LETTERS * 0.7)
			GearLook.light(_rim, REFUSED, 2.2 if blink else 0.6)
		else:
			_fit(named, _said, NAME_LETTERS)
			named.modulate = colour * (1.5 if _lit else 1.1)
			GearLook.light(_rim, colour, 1.3 if _lit else 0.5)
	var shine: float = _flash / FLASH_TIME
	GearLook.light(_lamp, _colour if _lit else DIM, 0.15 + 4.0 * shine)


func _letters(text: String, height: float, align: HorizontalAlignment, turned: Basis) -> Label3D:
	var label: Label3D = GearLook.print_on(text, height, Color.WHITE, align)
	label.basis = turned
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label


## A part of the plate, `off` from the middle of it, casting no shadow.
func _part(made: MeshInstance3D, off: Vector3) -> void:
	made.position = Vector3(0.0, size.y / 2.0, -0.015) + off
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


## Lettering at `height`, or smaller if that would not fit across the plate.
func _fit(label: Label3D, text: String, height: float) -> void:
	label.text = text
	var pixel: float = height / (GearLook.FONT_SIZE * GearLook.CAP_HEIGHT)
	var wide: float = (
		label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, GearLook.FONT_SIZE).x
		* pixel
	)
	var room: float = size.x - 0.03
	if wide > room:
		pixel *= room / wide
	label.pixel_size = pixel
