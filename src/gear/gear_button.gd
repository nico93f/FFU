class_name GearButton
extends GearPart
## A button on an instrument: a cap that goes down when pressed and lights up
## in any colour, with lettering on it. Its origin is the middle of its
## footprint, on the surface it stands on.

## How far the cap goes down.
const TRAVEL: float = 0.006
const SPEED: float = 0.12
## How fast a flash fades, per second.
const FLASH_FADE: float = 7.0
const ROUGHNESS: float = 0.45
## How much brighter the cap is with the pointer over it.
const HOVER: float = 0.22

var _cap: MeshInstance3D
var _material: StandardMaterial3D
var _label: Label3D = null
var _height: float
var _flash: float = 0.0
var _color: Color = Color.BLACK
var _glow: float = -1.0


## `size` is width, height and depth in metres. `text_height` is how tall the
## lettering is; 0 lets it be a third of the cap's depth.
func _init(part_id: String, size: Vector3, text: String = "", text_height: float = 0.0) -> void:
	id = part_id
	_height = size.y
	_material = GearLook.plastic(GearLook.CAP, ROUGHNESS)
	_cap = Shapes.box(size, _material)
	_cap.position.y = size.y / 2.0
	add_child(_cap)
	hit = AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), size).grow(0.004)
	touch = Vector3(0.0, size.y, 0.0)
	if not text.is_empty():
		var tall: float = text_height if text_height > 0.0 else size.z * 0.33
		_label = GearLook.print_on(text, tall)
		_label.position.y = size.y / 2.0 + GearLook.PRINT_LIFT
		_cap.add_child(_label)
	light(Color.BLACK, 0.0)


func _process(delta: float) -> void:
	var down: float = _height / 2.0 - (TRAVEL if held else 0.0)
	_cap.position.y = move_toward(_cap.position.y, down, SPEED * delta)
	if _flash > 0.0:
		_flash = maxf(_flash - FLASH_FADE * delta, 0.0)
		_show()


## Print something else on it (a switch saying where it stands).
func relabel(text: String) -> void:
	if _label != null:
		_label.text = text


## Light the cap in `color`. A `glow` of 0 is off, 1 clearly lit, 3 and more
## blooms.
func light(color: Color, glow: float) -> void:
	if color == _color and glow == _glow:
		return
	_color = color
	_glow = glow
	_show()


## How brightly it was last asked to glow, and in what colour.
func glow() -> float:
	return _glow


func color() -> Color:
	return _color


## A blink of white that fades by itself: something just fired.
func flash(amount: float = 1.0) -> void:
	_flash = maxf(_flash, amount)
	_show()


## Its lettering on one line, for the line under the hint; a sign alone
## ("<", "+") after the words of its id ("SOUND <").
func says() -> String:
	var lettering: String = _label.text.replace("\n", " ") if _label != null else ""
	if lettering.length() > 2:
		return lettering
	var kind_words: String = String(kind).replace("_", " ").to_upper()
	return "%s %s" % [kind_words, lettering] if not lettering.is_empty() else super()


func _hover_changed() -> void:
	_show()


func _show() -> void:
	var lit: float = clampf(_glow, 0.0, 1.0)
	var color: Color = _color.lerp(Color.WHITE, _flash * 0.8)
	var cap: Color = GearLook.CAP.lightened(HOVER) if hovered else GearLook.CAP
	_material.albedo_color = cap.lerp(color, maxf(lit * 0.85, _flash))
	if hovered and _glow < HOVER:
		color = color.lerp(Color.WHITE, 0.6)
	GearLook.light(_material, color, maxf(_glow, HOVER if hovered else 0.0) + _flash * 3.0)
	if _label != null:
		var bright: bool = _glow + _flash > GearLook.LIT_ENOUGH
		_label.modulate = GearLook.DARK_INK if bright else GearLook.INK
