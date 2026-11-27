class_name DeckFx
extends CanvasLayer
## The pictures of the laptop's whole-song effects: a full-screen pass of
## their own over the room's (`PostFx`), under the HUD. See
## `shaders/deck.gdshader` for what each looks like. Everything it shows it
## reads from `Music.deck`, which is what the engine says each effect is
## doing as it is heard, so the picture comes and goes with the sound.
##
## Hidden, and free, while nothing is going. It respects `PostFx.steady`:
## over an instrument it keeps the picture still and only colours it. In the
## studio (`PostFx.away`) the party's effects do not show at all.

const SHADER: Shader = preload("res://src/room/shaders/deck.gdshader")
## Over the room's own pass, under the HUD (`Hud.LAYER`).
const LAYER: int = 2
## Below this nothing shows, and the pass is switched off.
const NOTHING: float = 0.002
## The echo repeats every this many steps (the engine's `THROW_STEPS`).
const ECHO_STEPS: float = 3.0
## How quickly the cut of the gate follows the sound, per second: fast, but
## not a hard strobe.
const GATE_FOLLOW: float = 45.0

## Seconds, as the picture's own clock: it slows with the slowdown and
## stands still while the tape is stopped.
var clock: float = 0.0

var _material: ShaderMaterial = ShaderMaterial.new()
var _rect: ColorRect
var _open: float = 1.0


func _init() -> void:
	layer = LAYER
	_material.shader = SHADER
	# A fresh copy of the screen, so this pass sees the room's pass under it.
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	visible = false


func _process(delta: float) -> void:
	var values: Dictionary[StringName, float] = {
		&"slow": Music.deck(&"slow"),
		&"stop": Music.deck(&"stop"),
		&"rewind": Music.deck(&"rewind"),
		&"spin": Music.deck(&"spin"),
		&"lows": Music.deck(&"lows"),
		&"highs": Music.deck(&"highs"),
		&"crush": Music.deck(&"crush"),
		&"gate": Music.deck(&"gate"),
		&"echo": maxf(Music.deck(&"echo"), Music.deck(&"throw") * 0.6),
		&"freeze": Music.deck(&"freeze"),
	}
	for name: StringName in values:
		values[name] *= 1.0 - PostFx.away
	var going: bool = false
	for value: float in values.values():
		going = going or value > NOTHING
	visible = going
	var speed: float = (1.0 - values[&"stop"]) * pow(0.5, values[&"slow"])
	clock += delta * speed
	if not going:
		_open = 1.0
		return
	_open = lerpf(_open, Music.deck(&"gate_open"), 1.0 - exp(-GATE_FOLLOW * delta))
	for name: StringName in values:
		_material.set_shader_parameter(name, values[name])
	_material.set_shader_parameter(&"gate_open", _open)
	_material.set_shader_parameter(&"kick", Music.level(&"kick"))
	_material.set_shader_parameter(&"steady", PostFx.steady)
	_material.set_shader_parameter(&"clock", clock)
	var place: float = Music.step + fposmod(Music.beat_phase * 4.0, 1.0)
	_material.set_shader_parameter(&"echo_phase", fposmod(place, ECHO_STEPS) / ECHO_STEPS)


## What the shader is being given for an effect, for tests.
func shown(name: StringName) -> float:
	var value: Variant = _material.get_shader_parameter(name)
	return value if value != null else 0.0
