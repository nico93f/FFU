class_name GuideDim
extends ColorRect
## The picture dimmed while a strict recipe holds an instrument to a step,
## with the parts that still work left bright: a dark sheet over the game,
## under the sidekick's box, with a soft hole round each spot. Rough: it
## dims whatever is there (the hands too), not the parts themselves.

## The most spots the sheet can leave bright.
const MOST: int = 16
## How dark the sheet is, and how fast it comes and goes.
const DARK: float = 0.6
const EASE: float = 6.0
const CODE: String = """
shader_type canvas_item;
uniform vec3 spots[16];
uniform int count = 0;
uniform float dark = 0.0;
varying vec2 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		float d = distance(at, spots[i].xy);
		lit = max(lit, 1.0 - smoothstep(spots[i].z, spots[i].z * 1.3 + 8.0, d));
	}
	COLOR = vec4(0.02, 0.01, 0.05, dark * (1.0 - lit));
}
"""

var _wanted: bool = false
var _dark: float = 0.0
var _material: ShaderMaterial


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var shader: Shader = Shader.new()
	shader.code = CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	material = _material


func _process(delta: float) -> void:
	_dark = move_toward(_dark, DARK if _wanted else 0.0, delta * EASE)
	visible = _dark > 0.0
	if visible:
		_material.set_shader_parameter("dark", _dark)


## Dim the picture but for these spots (x and y on the screen, z how far
## round), or stop dimming.
func show_spots(on: bool, spots: PackedVector3Array = PackedVector3Array()) -> void:
	_wanted = on
	if not on:
		return
	var given: PackedVector3Array = spots.slice(0, MOST)
	var count: int = given.size()
	given.resize(MOST)
	_material.set_shader_parameter("spots", given)
	_material.set_shader_parameter("count", count)


## Whether it is dimming (for tests: nothing is drawn headless).
func is_on() -> bool:
	return _wanted
