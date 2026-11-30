class_name GearKey
extends GearPart
## A piano key. Its origin is the middle of its far end, at the height of its
## top: it reaches from there towards +Z, where the player is, and that end
## goes down while it is held. The whole key can light up.

## How far it tips when held, in radians, and how fast, per second.
const DIP: float = 0.05
const SPEED: float = 1.2
const WHITE: Color = Color(0.9, 0.89, 0.84)
const BLACK: Color = Color(0.03, 0.03, 0.04)
## How brightly a key that is not lit shows that the pointer is over it.
const HOVER: float = 0.3

var black: bool = false
## How brightly it was last asked to glow (see `show_as`).
var glow: float = 0.0

var _material: StandardMaterial3D
## What it was last asked to show (`show_as`), and whether that is on it
## yet: it is only painted again when that, or the pointer over it, changes.
var _shade: float = -1.0
var _color: Color = Color.BLACK
var _painted: bool = false


## `size` is the key's width, thickness and length in metres. The pointer
## hits it `margin` to either side of that, so that keys leave no gap between
## them to click into.
func _init(part_id: String, is_black: bool, size: Vector3, margin: float = 0.0) -> void:
	id = part_id
	black = is_black
	_material = GearLook.plastic(BLACK if black else WHITE, 0.25 if black else 0.35)
	var body: MeshInstance3D = Shapes.box(size, _material)
	body.position = Vector3(0.0, -size.y / 2.0, size.z / 2.0)
	add_child(body)
	hit = AABB(
		Vector3(-size.x / 2.0 - margin, -size.y, 0.0), size + Vector3(margin * 2.0, 0.0, 0.0)
	)
	# A finger lands on the wide part of a white key, clear of the black ones.
	touch = Vector3(0.0, 0.0, size.z * (0.6 if black else 0.8))


func _ready() -> void:
	# Entering the tree switched it on (`src/CLAUDE.md`): it sleeps while
	# still.
	set_process(absf(rotation.x - _tip()) >= STILL)


## Tips only while it goes down or comes up, and sleeps the rest of the time
## (iteration 17, package F: a stage's eight keyboards had 296 keys setting
## how they tipped every frame).
func _process(delta: float) -> void:
	rotation.x = move_toward(rotation.x, _tip(), SPEED * delta)
	if absf(rotation.x - _tip()) < STILL:
		set_process(false)


## Show the key as plastic of `shade` (0 dark to 1 its own full colour),
## glowing in `color`. A `brightness` of 0 is off, 1 clearly lit, 3 and more
## blooms. Painted only when that changes (or the pointer comes or goes).
func show_as(shade: float, color: Color, brightness: float) -> void:
	if _painted and shade == _shade and color == _color and brightness == glow:
		return
	_painted = true
	_shade = shade
	_color = color
	glow = brightness
	var plain: Color = BLACK.lerp(Color(0.16, 0.16, 0.2), shade) if black else WHITE * shade
	plain.a = 1.0
	if hovered:
		plain = plain.lightened(0.25)
	_material.albedo_color = plain.lerp(color, clampf(glow * 0.5, 0.0, 0.8))
	if hovered and glow < HOVER:
		GearLook.light(_material, color.lerp(Color.WHITE, 0.6), HOVER)
	else:
		GearLook.light(_material, color, glow)


func _held_changed() -> void:
	set_process(true)


func _hover_changed() -> void:
	if _painted:
		_painted = false
		show_as(_shade, _color, glow)


## How far it tips: down while held.
func _tip() -> float:
	return DIP if held else 0.0
