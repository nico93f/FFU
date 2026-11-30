class_name GearPadField
extends MultiMeshInstance3D
## A field of pads drawn as one mesh: for a grid of a hundred pads and more,
## where a material and a node of its own for every pad would cost too much.
## Each pad still is a part of the instrument (`GearCell`) that the pointer
## presses, with its own colour and glow, a flash, and a face that can show a
## value as well as a colour: a bar that fills, a pad cut into blocks, a
## block to one side, a hollow pad (`look`).
##
## Put the field on the surface the pads stand on, then add pads with
## `add_pad`, at most as many as it was made for. Light them every frame with
## `light`; only what has changed is sent to the renderer.

const SHADER: Shader = preload("res://src/gear/shaders/pad_field.gdshader")
## A pad lit over its whole face.
const WHOLE: Color = Color(-1.0, 2.0, 2.0, 1.0)
## How far a pad goes down under a finger.
const TRAVEL: float = 0.005
## How fast a flash fades, per second.
const FLASH_FADE: float = 7.0
## How brightly a dark pad shows that the pointer is over it.
const HOVER: float = 0.3

var _size: Vector3
var _cells: Array[GearCell] = []
var _places: Array[Transform3D] = []
var _colors: PackedColorArray = PackedColorArray()
var _looks: PackedColorArray = PackedColorArray()
## (In double precision, as asked: a glow is compared with the next one
## asked for, and a single-precision copy never equals it.)
var _glows: PackedFloat64Array = PackedFloat64Array()
var _flashes: PackedFloat32Array = PackedFloat32Array()
## Whether each pad is drawn pressed down, and whether it waits to be drawn
## again (in `_queue`): only those are looked at, and with none the field
## sleeps (iteration 17, package F: it looked at every pad of the grid every
## frame, a hundred and more a drum machine).
var _down: PackedByteArray = PackedByteArray()
var _stale: PackedByteArray = PackedByteArray()
var _queue: PackedInt32Array = PackedInt32Array()


## `count` is how many pads there will be at most. `size` is the width,
## height and depth of a pad, in metres.
func _init(count: int, size: Vector3) -> void:
	_size = size
	var pad: BoxMesh = BoxMesh.new()
	pad.size = size
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"pad_size", size)
	pad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = pad
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0


func _ready() -> void:
	# Entering the tree switched it on (`src/CLAUDE.md`).
	set_process(not _queue.is_empty())


func _process(delta: float) -> void:
	var visiting: PackedInt32Array = _queue
	_queue = PackedInt32Array()
	for slot: int in visiting:
		_stale[slot] = 0
	for slot: int in visiting:
		var held: bool = _cells[slot].held
		if held != (_down[slot] == 1):
			_down[slot] = 1 if held else 0
			var place: Transform3D = _places[slot]
			if held:
				place.origin.y -= TRAVEL
			multimesh.set_instance_transform(slot, place)
		if _flashes[slot] > 0.0:
			_flashes[slot] = maxf(_flashes[slot] - FLASH_FADE * delta, 0.0)
			if _flashes[slot] > 0.0:
				# Still fading: again next frame.
				_mark(slot)
		_draw_pad(slot)
	if _queue.is_empty():
		set_process(false)


## A pad lit over a part of its face. `from` and `to` are the lit band across
## it, 0 at its left edge and 1 at its right; `fill` is how far up the light
## reaches from the edge nearest the player, 0 to 1; `blocks` cuts the band
## into that many blocks; `hollow`, 0 to 1, leaves that much of the middle
## dark.
static func look(
	from: float = 0.0, to: float = 1.0, fill: float = 1.0, blocks: int = 1, hollow: float = 0.0
) -> Color:
	# A band or a bar that reaches an edge reaches well past it, so that the
	# edge of the pad is not where the light fades.
	return Color(
		-1.0 if from <= 0.0 else from,
		2.0 if to >= 1.0 else to,
		2.0 if fill >= 1.0 else fill,
		maxi(blocks, 1) + clampf(hollow, 0.0, 0.95)
	)


## Add a pad at `at`, in the field's own space: the middle of its foot. It
## becomes a part of `instrument` under `id`. `stretch` makes it wider and
## deeper than the field's pads are; `margin` is how far beyond its edges the
## pointer still hits it, so that pads leave no gap between them to click
## into.
func add_pad(
	instrument: Instrument,
	id: String,
	at: Vector3,
	stretch: Vector2 = Vector2.ONE,
	margin: float = 0.0
) -> GearCell:
	var slot: int = _cells.size()
	var cell: GearCell = GearCell.new(id, self, slot)
	var size: Vector3 = Vector3(_size.x * stretch.x, _size.y, _size.z * stretch.y)
	cell.hit = AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), size).grow(margin)
	cell.touch = Vector3(0.0, size.y, 0.0)
	instrument.add_part(cell, self, at)
	_cells.append(cell)
	var place: Transform3D = Transform3D(
		Basis.from_scale(Vector3(stretch.x, 1.0, stretch.y)), at + Vector3(0.0, _size.y / 2.0, 0.0)
	)
	_places.append(place)
	_colors.append(Color.BLACK)
	_looks.append(WHOLE)
	_glows.append(0.0)
	_flashes.append(0.0)
	_down.append(0)
	_stale.append(0)
	multimesh.visible_instance_count = _cells.size()
	multimesh.set_instance_transform(slot, place)
	_draw_pad(slot)
	return cell


## Light a pad in `color`. A `glow` of 0 is off, 1 clearly lit, 3 and more
## blooms.
func light(slot: int, color: Color, glow: float, pad_look: Color = WHOLE) -> void:
	if _glows[slot] == glow and _colors[slot] == color and _looks[slot] == pad_look:
		return
	_colors[slot] = color
	_glows[slot] = glow
	_looks[slot] = pad_look
	_mark(slot)


## A blink of white that fades by itself.
func flash(slot: int, amount: float = 1.0) -> void:
	_flashes[slot] = maxf(_flashes[slot], amount)
	_mark(slot)


## What a pad was last asked to show.
func glow(slot: int) -> float:
	return _glows[slot]


func color(slot: int) -> Color:
	return _colors[slot]


func look_of(slot: int) -> Color:
	return _looks[slot]


## Draw a pad again though its light has not changed: the pointer came or
## went, or it went down or came up.
func redraw(slot: int) -> void:
	_mark(slot)


## A pad waits to be drawn again, next time the field is processed.
func _mark(slot: int) -> void:
	if _stale[slot] == 1:
		return
	_stale[slot] = 1
	_queue.append(slot)
	set_process(true)


func _draw_pad(slot: int) -> void:
	var flashing: float = _flashes[slot]
	var color: Color = _colors[slot].lerp(Color.WHITE, flashing * 0.7)
	var glow: float = _glows[slot] + flashing * 2.5
	if _cells[slot].hovered:
		color = color.lerp(Color.WHITE, 0.3)
		glow = maxf(glow * 1.15, HOVER)
	color.a = glow
	multimesh.set_instance_color(slot, color)
	multimesh.set_instance_custom_data(slot, _looks[slot])
