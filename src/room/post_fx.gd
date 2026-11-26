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
## How far the camera is from the party, 0 to 1: 1 in the studio, where the
## party's music does nothing to the whole picture (and between on the way
## through its door). Everything the party's song does to the whole screen
## (here, in the room's air, the lens) is multiplied by `1.0 - away`. The
## studio sets it.
static var away: float = 0.0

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
	var party: float = 1.0 - away
	_material.set_shader_parameter(&"closed", (1.0 - Music.filter_open) * party)
	_material.set_shader_parameter(&"fx", Music.fx * party)
	_material.set_shader_parameter(&"kick", Music.level(&"kick") * party)
	_material.set_shader_parameter(&"steady", steady)
