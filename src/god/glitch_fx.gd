class_name GlitchFx
extends CanvasLayer
## The god mode's glitch "the picture loses its hold" (`Glitches`): a
## full-screen pass of its own over the room's and the laptop's (`PostFx`,
## `DeckFx`), under the HUD, done the way `DeckFx` is (a `BackBufferCopy`,
## then `shaders/lost_hold.gdshader`). While `power` is above zero it has
## fits, coming and going by itself: the whole picture rolls up or down
## through the screen, or is squeezed into a narrow block on a blank screen
## that jumps up and down, or both, or only twitches; each fit starts on a
## beat, lasts a second or so, and springs back. The harder (`power`), the
## oftener and the more of the big ones.
##
## Hidden, and free, between fits. Out while the camera holds the picture
## steady over an instrument (`PostFx.steady`), and in the studio
## (`PostFx.away`) unless it was switched on from in there (`from_away`).
## The music is never touched: it is a picture of the picture.

enum Fit { NONE, TWITCH, ROLL, BLOCK, BOTH }

const SHADER: Shader = preload("res://src/god/shaders/lost_hold.gdshader")
## Over the laptop's pass (`DeckFx.LAYER`), under the HUD (`Hud.LAYER`).
const LAYER: int = 3
## Seconds between two fits, at the mildest and at the hardest (half as
## long or half as long again, by the dice).
const EVERY: Vector2 = Vector2(5.0, 0.7)
## How long a fit lasts, the shortest and the longest; a twitch, both.
const LASTS: Vector2 = Vector2(0.5, 1.5)
const TWITCH_LASTS: Vector2 = Vector2(0.08, 0.22)
## The block: how much of the screen's width it takes (a hundred pixels or
## so of 1280 at its narrowest) and of its height.
const BLOCK_WIDE: Vector2 = Vector2(0.075, 0.2)
const BLOCK_TALL: Vector2 = Vector2(0.5, 1.0)
## How long the block takes to spring back to the whole screen, seconds, and
## how often it jumps to another place while it is held (jumps a second).
const SPRING_BACK: float = 0.16
const JUMPS: float = 9.0
## The most whole pictures a roll goes through, and the bar between them.
const TURNS: int = 3
const BAR: float = 0.08
## A fit that is due waits for the next beat, but no longer than this.
const WAITS_FOR_BEAT: float = 0.7

## How hard: 0 is off (and it does not process); the oftener and the bigger
## the fits up to 1.
var power: float = 0.0:
	set(value):
		power = value
		if value <= 0.0:
			stop()
		set_process(value > 0.0)
## It was switched on in the studio, on purpose: it shows there too.
var from_away: bool = false
## The fit going on, or `Fit.NONE`.
var fit: Fit = Fit.NONE

var _material: ShaderMaterial = ShaderMaterial.new()
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _clock: float = 0.0
## Seconds until the next fit is due, how long it has been due, and where
## the beat was last frame.
var _wait: float = 1.0
var _due_for: float = 0.0
var _phase: float = 0.0
## The fit going on: seconds into it, how long it lasts, and what the dice
## gave it (how far it rolls, the block's size, the places it jumps to).
var _into: float = 0.0
var _length: float = 0.0
var _turns: float = 0.0
var _wide: float = 1.0
var _tall: float = 1.0
var _across: float = 0.5
var _places: PackedFloat32Array = PackedFloat32Array()
var _shown: Dictionary[StringName, float] = {}


func _init() -> void:
	layer = LAYER
	_material.shader = SHADER
	_dice.randomize()
	# A fresh copy of the screen, so that this pass sees the passes under it.
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	visible = false


func _ready() -> void:
	set_process(power > 0.0)


func _process(delta: float) -> void:
	_clock += delta
	var beat: bool = Music.beat_phase < _phase - 0.5 or not Music.playing
	_phase = Music.beat_phase
	if not allowed():
		stop()
		return
	if fit == Fit.NONE:
		_wait -= delta
		if _wait > 0.0:
			return
		_due_for += delta
		if beat or _due_for > WAITS_FOR_BEAT:
			start(_pick())
		return
	_into += delta
	if _into >= _length:
		stop()
		return
	_show()


## The same fits every time (a run that is being looked at), from that seed.
func seed_dice(from: int) -> void:
	_dice.seed = from


## Whether it may show now: switched on, the picture not held steady over an
## instrument, and not in the studio (unless switched on from there).
func allowed() -> bool:
	if power <= 0.0 or PostFx.steady > 0.5:
		return false
	return from_away or PostFx.away < 0.5


## Begin a fit now (the trip does, at its height), if it may show.
func start(kind: Fit) -> void:
	if kind == Fit.NONE or not allowed():
		return
	fit = kind
	_into = 0.0
	_due_for = 0.0
	_length = _dice.randf_range(LASTS.x, LASTS.y)
	if kind == Fit.TWITCH:
		_length = _dice.randf_range(TWITCH_LASTS.x, TWITCH_LASTS.y)
	_turns = float(_dice.randi_range(1, TURNS)) * (1.0 if _dice.randf() < 0.5 else -1.0)
	_wide = _dice.randf_range(BLOCK_WIDE.x, BLOCK_WIDE.y)
	_tall = _dice.randf_range(BLOCK_TALL.x, BLOCK_TALL.y)
	_across = _dice.randf_range(0.15, 0.85)
	_places.resize(ceili(_length * JUMPS) + 1)
	for index: int in _places.size():
		_places[index] = _dice.randf_range(-1.0, 1.0)
	visible = true
	_show()


## What the shader is being given, for tests ("wide", "tall", "roll"...).
func shown(called: StringName) -> float:
	return _shown.get(called, 0.0)


## The fit that is going on is over, at once: the picture is whole again.
func stop() -> void:
	if fit == Fit.NONE and not visible:
		return
	fit = Fit.NONE
	visible = false
	_shown.clear()
	var every: float = lerpf(EVERY.x, EVERY.y, clampf(power, 0.0, 1.0))
	_wait = every * _dice.randf_range(0.5, 1.5)


## Which fit comes next: twitches mostly while it is mild, the big ones the
## harder it is.
func _pick() -> Fit:
	var hard: float = clampf(power, 0.0, 1.0)
	var odds: Array[float] = [0.0, 3.0 - 2.4 * hard, 1.6, 0.8 + 2.2 * hard, 2.2 * hard]
	var total: float = 0.0
	for share: float in odds:
		total += share
	var drawn: float = _dice.randf() * total
	for kind: int in odds.size():
		drawn -= odds[kind]
		if drawn <= 0.0:
			return kind as Fit
	return Fit.TWITCH


## The picture as the fit has it now.
func _show() -> void:
	var part: float = clampf(_into / maxf(_length, 0.001), 0.0, 1.0)
	var jump: int = mini(floori(_into * JUMPS), _places.size() - 1)
	var wide: float = 1.0
	var tall: float = 1.0
	var at: Vector2 = Vector2(0.5, 0.5)
	var roll: float = 0.0
	var bar: float = 0.0
	var tear: float = 0.0
	var split: float = 0.0
	if fit == Fit.TWITCH:
		at.y += _places[jump] * 0.07
		tear = 0.8
		split = 5.0
	if fit == Fit.ROLL or fit == Fit.BOTH:
		# Slow off, fast through the middle, and settling: whole pictures, so
		# that it ends where it began.
		var eased: float = part * part * (3.0 - 2.0 * part)
		roll = _turns * eased
		bar = BAR * sqrt(sin(part * PI))
		tear = 0.35 * sin(part * PI)
	if fit == Fit.BLOCK or fit == Fit.BOTH:
		# Snapped small at once, jumping about while held, sprung back with a
		# little too much at the end.
		var left: float = _length - _into
		var back: float = 1.0 - clampf(left / SPRING_BACK, 0.0, 1.0)
		var sprung: float = 1.0 + 2.6 * pow(back - 1.0, 3.0) + 1.6 * pow(back - 1.0, 2.0)
		wide = lerpf(_wide, 1.0, sprung)
		tall = lerpf(_tall, 1.0, sprung)
		var room: float = (1.0 - _tall) * 0.5
		at.x = lerpf(_across, 0.5, sprung)
		at.y = lerpf(0.5 + _places[jump] * room, 0.5, sprung)
		tear = maxf(tear, 0.3 * (1.0 - back))
		split = 3.0 * (1.0 - back)
	_shown = {
		&"wide": wide,
		&"tall": tall,
		&"roll": roll,
		&"bar": bar,
		&"tear": tear,
		&"split": split,
		&"clock": _clock,
	}
	for called: StringName in _shown:
		_material.set_shader_parameter(called, _shown[called])
	_material.set_shader_parameter(&"at", at)
