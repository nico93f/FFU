class_name FaceDim
extends CanvasLayer
## The room round an instrument's face dimmed while the camera is square on
## to it (iteration 17, package C): the face fills the picture, and at a
## shape wider than the face (the user's 21 by 9) what shows either side of
## it, a neighbour's buttons among it, goes dark, so that the face is all
## there is to read. Moved in on a section, the rest of the face is dimmed
## round it the same way.
##
## A full picture's rectangle under the HUD, darkened outside the corners the
## face framed last (`GearFace.framed`) as the camera sees them now, with a
## soft edge; it eases in as the player sits down and out as they look up
## (Tab) or leave. The lens's own picture is not touched: lights and the
## party still show through, a shade darker.

## Under the HUD, over the room's full-screen effects.
const LAYER: int = 5
## How far the dark stands off the face, and how soft its edge is, as shares
## of the picture's height.
const STAND_OFF: float = 0.012
const SOFT: float = 0.035
const SHADER: String = """
shader_type canvas_item;
uniform vec4 inside = vec4(0.0, 0.0, 1.0, 1.0);
uniform float dark = 0.0;
uniform float soft = 0.03;
uniform float aspect = 1.78;
void fragment() {
	vec2 outside = max(inside.xy - UV, UV - inside.zw);
	outside.x *= aspect;
	float away = length(max(outside, vec2(0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, dark * smoothstep(0.0, soft, away));
}
"""

## How dark the room round the face goes, and how fast that eases, per
## second.
# gdlint: disable=class-variable-name
static var DARK: float = 0.62
static var EASE: float = 7.0
# gdlint: enable=class-variable-name

## How dark it is now, 0 to 1 of `DARK`.
var shown: float = 0.0

var _rect: ColorRect
var _paint: ShaderMaterial


func _init() -> void:
	layer = LAYER
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader: Shader = Shader.new()
	shader.code = SHADER
	_paint = ShaderMaterial.new()
	_paint.shader = shader
	_rect.material = _paint
	_rect.visible = false
	add_child(_rect)


## Follow what the player is at, a frame at a time: dark round its face while
## the camera shows it, easing back otherwise.
func follow(at: Focusable, delta: float) -> void:
	var instrument: Instrument = at as Instrument
	var corners: Array[Vector2] = _seen(instrument)
	var wanted: float = 1.0 if not corners.is_empty() else 0.0
	shown = move_toward(shown, wanted, delta * EASE)
	_rect.visible = shown > 0.001
	if corners.is_empty():
		# Easing out where it was.
		_paint.set_shader_parameter("dark", DARK * shown)
		return
	var size: Vector2 = _rect.get_viewport_rect().size
	var low: Vector2 = corners[0]
	var high: Vector2 = corners[0]
	for corner: Vector2 in corners:
		low = low.min(corner)
		high = high.max(corner)
	var off: Vector2 = Vector2(STAND_OFF * size.y / size.x, STAND_OFF)
	var inside: Vector4 = Vector4(
		low.x / size.x - off.x,
		low.y / size.y - off.y,
		high.x / size.x + off.x,
		high.y / size.y + off.y
	)
	_paint.set_shader_parameter("inside", inside)
	_paint.set_shader_parameter("dark", DARK * shown)
	_paint.set_shader_parameter("soft", SOFT)
	_paint.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


## The corners of what the face framed, where the camera sees them now; none
## while it does not show the face.
func _seen(instrument: Instrument) -> Array[Vector2]:
	var corners: Array[Vector2] = []
	if instrument == null or instrument.face == null or not instrument.focused:
		return corners
	if instrument.looking_at_room or instrument.close_view != instrument.face.view:
		return corners
	var camera: Camera3D = _rect.get_viewport().get_camera_3d()
	if camera == null:
		return corners
	for corner: Vector3 in instrument.face.framed:
		if camera.is_position_behind(corner):
			return []
		corners.append(camera.unproject_position(corner))
	return corners
