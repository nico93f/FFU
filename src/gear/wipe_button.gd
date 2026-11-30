class_name WipeButton
extends GearButton
## The red button on an instrument that empties the instrument it is on:
## every note of every track that instrument writes (`Instrument.wipes`), in
## every bar. Nothing else goes: the sounds, the kit, the knobs, tempo,
## swing, key, mutes and the pattern's length stay, and so does whatever the
## other instruments wrote. Starting a whole new song is at the booth.
##
## There is no undo, so it has a guard. The first press arms it: it blinks
## for a few seconds, and the instrument's screen asks (`draw_warning`). A
## second press while it blinks does it. Waiting, pressing anything else, any
## other key, or leaving the instrument stands it down.
##
## An instrument only has to put one on its body, say which tracks are its
## own (`Instrument.wipes`) and draw the warning on its screen: `Instrument`
## sees to the presses, the key, the standing down, the wipe itself, and
## standing it down when a song is loaded. The button lights itself.

const ID: String = "wipe"
const SIZE: Vector3 = Vector3(0.07, 0.012, 0.062)
const LETTERS: float = 0.0125
const RED: Color = Color(1.0, 0.1, 0.08)
## How long it waits for the second press.
const CONFIRM_MSEC: int = 3000
## How long it is bright, and then dim, while it waits.
const BLINK_MSEC: int = 150
const IDLE_GLOW: float = 0.6
const BRIGHT: float = 3.4
const DIM: float = 0.2
## The key that presses it, as printed over it, and what is printed under
## it.
const KEY_HINT: String = "0"
const UNDER: String = "TWICE"

## What the button is called: what is printed on it, on one line.
var title: String

var _armed_until: int = 0


## `what` is what it empties, in a word, as printed on it under WIPE:
## "DRUMS".
func _init(what: String) -> void:
	title = "WIPE %s" % what
	super(ID, SIZE, "WIPE\n%s" % what, LETTERS)
	light(RED, IDLE_GLOW)


## It blinks while armed, and sleeps once it is stood down and still.
func _process(delta: float) -> void:
	super(delta)
	if not is_armed():
		light(RED, IDLE_GLOW)
	else:
		var bright: bool = (Time.get_ticks_msec() / BLINK_MSEC) % 2 == 0
		light(RED, BRIGHT if bright else DIM)


func _busy() -> bool:
	return super() or is_armed() or glow() != IDLE_GLOW


## Whether it is waiting for its second press.
func is_armed() -> bool:
	return Time.get_ticks_msec() < _armed_until


## How much of the wait is left, from 1 down to 0.
func time_left() -> float:
	return clampf((_armed_until - Time.get_ticks_msec()) / float(CONFIRM_MSEC), 0.0, 1.0)


## It is pressed, by the pointer or by its key: armed, or, if it was armed
## already, stood down again with the answer yes. Returns whether this press
## was that second one: the instrument then does the wiping.
func push() -> bool:
	set_process(true)
	if not is_armed():
		_armed_until = Time.get_ticks_msec() + CONFIRM_MSEC
		return false
	_armed_until = 0
	flash()
	return true


func disarm() -> void:
	if _armed_until != 0:
		set_process(true)
	_armed_until = 0


## What to do about the question, as the screen says it.
func how() -> String:
	return "PRESS %s AGAIN" % title


## For the line under the hint: what it is, and that it takes two presses.
func says() -> String:
	return "%s  press twice" % title


## What an instrument's screen shows while the button is armed, over whatever
## else is in `rect`: the question (`ask`, which the instrument words), what
## to do, and a bar that runs out with the time.
func draw_warning(on: CanvasItem, rect: Rect2, ask: String, big: int, small: int) -> void:
	Gear.fill(on, rect, Color(0.22, 0.0, 0.01, 0.97), 8)
	Gear.outline(on, rect, RED, 8, 3)
	var inner: Rect2 = rect.grow(-12.0)
	var line: float = (inner.size.y - 8.0) / 2.0
	Gear.text(on, Rect2(inner.position, Vector2(inner.size.x, line)), ask, big, Color.WHITE)
	var second: Rect2 = Rect2(inner.position + Vector2(0.0, line), Vector2(inner.size.x, line))
	Gear.text(on, second, how(), small, Gear.WARN)
	var bar: Rect2 = Rect2(inner.position.x, inner.end.y - 5.0, inner.size.x * time_left(), 5.0)
	on.draw_rect(bar, RED)
