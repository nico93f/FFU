class_name PostFx
extends CanvasLayer
## Full-screen pass over the 3D view, driven by the groovebox's master
## section: see `shaders/post.gdshader`. Sits under the HUD so the HUD stays
## sharp.

const SHADER: Shader = preload("res://src/room/shaders/post.gdshader")
const LAYER: int = 1

## How much the effects that make the picture hard to read (blur, colour
## split, jumping bands) are held back, 0 to 1. The camera sets it: 1 while
## the player is looking closely at an instrument.
static var steady: float = 0.0

var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	layer = LAYER
	_material.shader = SHADER
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)


func _process(_delta: float) -> void:
	_material.set_shader_parameter(&"closed", 1.0 - Music.filter_open)
	_material.set_shader_parameter(&"fx", Music.fx)
	_material.set_shader_parameter(&"kick", Music.level(&"kick"))
	_material.set_shader_parameter(&"steady", steady)
