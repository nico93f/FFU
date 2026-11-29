# gdlint: disable=max-public-methods
class_name GodEntry
extends RefCounted
## One thing the god mode panel can do (`GodBook` is the list of them, and
## where one is made: `book.switch(...)`, `book.button(...)`): a name, where it
## stands (its page and its section), what it is (`Kind`), how to read it and
## how to set it. The panel draws a row for it and knows nothing else.
##
## After making one, say more about it by chaining:
##
##     book.switch(&"things.rain", "It rains things", is_raining, set_raining)
##         .keyed("T").said("A thing a moment falls from the ceiling.")
##
## - `keyed(text)` or `on_action(action)`: the key that does the same, shown
##   on its row. The key itself is the feature's own, as before.
## - `said(text)`: what it is, in a line, shown under the list while chosen.
## - `shown(callable)`: its value as words (a slider's "30%", a button's "3 of
##   40"): a function of the value (nothing, for a button) that returns text.
## - `when(callable)`: whether it can be used now: a function that returns ""
##   when it can and why not when it cannot ("not in the studio").
## - `held(callable)`: a switch that can also be held down for a moment: a
##   function of whether it is held.
## - `called(verb)`: the word on a button ("DROP").
## - `stepped(by)` and `whole()`: a slider's step, and whole numbers.
## - `back_to(value)`: what "back to default" gives it (otherwise what it was
##   when the panel was first built); `back_by(callable)` does it another way.
## - `stays()`: neither "back to default" nor "all as it was" touch it.
## - `marked(callable)`: whether it counts as changed, when comparing it with
##   its default does not say.
## - `after(callable)`: called once a change is over (the slider let go of,
##   the keys still for a moment): for what is too heavy to do on every step
##   of a drag (making the crowd again).
## - `pin()`: shown at the foot of every page.
## - `under()`: it belongs to the entry over it (how hard, how many): its
##   row is set in a little.

enum Kind { BUTTON, SWITCH, SLIDER, CHOICE, INFO }

## Two numbers nearer than this are the same.
const SAME: float = 0.0005

var id: StringName
var kind: Kind
var label: String
## Where it stands: set by the book as it is added.
var page: String = ""
var section: String = ""
var about: String = ""
var key: String = ""
var verb: String = "GO"
## A slider's ends and step; a choice's options.
var lowest: float = 0.0
var highest: float = 1.0
var step: float = 0.0
var options: PackedStringArray = PackedStringArray()
var pinned: bool = false
var kept: bool = false
var indented: bool = false
## What "back to default" gives it; null until the book has read it.
var first: Variant = null

var _read: Callable = Callable()
var _write: Callable = Callable()
var _shown: Callable = Callable()
var _when: Callable = Callable()
var _held: Callable = Callable()
var _back: Callable = Callable()
var _marked: Callable = Callable()
var _after: Callable = Callable()
## Something was set since the last `settle`.
var _unsettled: bool = false
## Held down right now (`hold`).
var _holding: bool = false


func _init(
	called_id: StringName, of_kind: Kind, called: String, read: Callable, write: Callable
) -> void:
	id = called_id
	kind = of_kind
	label = called
	_read = read
	_write = write


# --- saying more about it ---


func keyed(text: String) -> GodEntry:
	key = text
	return self


## The key of an input action, as printed on a keyboard.
func on_action(action: StringName) -> GodEntry:
	key = key_of(action)
	return self


func said(text: String) -> GodEntry:
	about = text
	return self


func shown(as_words: Callable) -> GodEntry:
	_shown = as_words
	return self


func when(can: Callable) -> GodEntry:
	_when = can
	return self


func held(down: Callable) -> GodEntry:
	_held = down
	return self


func called(word: String) -> GodEntry:
	verb = word
	return self


func stepped(by: float) -> GodEntry:
	step = by
	return self


func whole() -> GodEntry:
	step = 1.0
	return self


func back_to(value: Variant) -> GodEntry:
	first = value
	return self


func back_by(how: Callable) -> GodEntry:
	_back = how
	return self


func stays() -> GodEntry:
	kept = true
	return self


func marked(is_changed: Callable) -> GodEntry:
	_marked = is_changed
	return self


func after(change: Callable) -> GodEntry:
	_after = change
	return self


func pin() -> GodEntry:
	pinned = true
	return self


func under() -> GodEntry:
	indented = true
	return self


# --- using it ---


## What it is now: a switch's on or off, a slider's number, which of a
## choice's options; null for a button.
func now() -> Variant:
	if kind == Kind.BUTTON or not _read.is_valid():
		return null
	return _read.call()


## Its value as words, for its row: "ON", "30%", "low", a button's state.
func text() -> String:
	var value: Variant = now()
	if _shown.is_valid():
		return str(_shown.call() if kind == Kind.BUTTON else _shown.call(value))
	match kind:
		Kind.SWITCH:
			return "ON" if value else "OFF"
		Kind.SLIDER:
			return number(value, step)
		Kind.CHOICE:
			var index: int = value
			return options[index] if index >= 0 and index < options.size() else ""
		Kind.INFO:
			return str(value)
	return ""


## Why it cannot be used right now, or "" if it can.
func blocked() -> String:
	return str(_when.call()) if _when.is_valid() else ""


## Sets it: a switch on or off, a slider to a number (kept within its ends,
## on its steps), a choice to one of its options. Whether it could.
func set_to(value: Variant) -> bool:
	if not _write.is_valid() or not blocked().is_empty():
		return false
	match kind:
		Kind.SWITCH:
			_write.call(bool(value))
		Kind.SLIDER:
			_write.call(fitted(float(value)))
		Kind.CHOICE:
			_write.call(clampi(int(value), 0, maxi(options.size() - 1, 0)))
		_:
			return false
	_unsettled = true
	return true


## Pressed: a button does its thing, a switch flips, a choice moves on to its
## next option. Whether it could.
func press() -> bool:
	if not blocked().is_empty():
		return false
	match kind:
		Kind.BUTTON:
			if not _write.is_valid():
				return false
			_write.call()
			return true
		Kind.SWITCH:
			return set_to(not now())
		Kind.CHOICE:
			return nudge(1)
	return false


## A step up or down: a slider by its step (a twentieth of its travel if it
## has none; `big` ten of them), a choice to the option after or before (round
## and round), a switch on or off.
func nudge(direction: int, big: bool = false) -> bool:
	match kind:
		Kind.SWITCH:
			return set_to(direction > 0)
		Kind.SLIDER:
			var by: float = step if step > 0.0 else (highest - lowest) / 20.0
			return set_to(float(now()) + direction * by * (10.0 if big else 1.0))
		Kind.CHOICE:
			return set_to(posmod(int(now()) + direction, maxi(options.size(), 1)))
	return false


## Held down, and let go of: for a switch that can be held (`held`).
func hold(down: bool) -> void:
	if not _held.is_valid() or down == _holding:
		return
	if down and not blocked().is_empty():
		return
	_holding = down
	_held.call(down)


func can_hold() -> bool:
	return _held.is_valid()


func is_held() -> bool:
	return _holding


## Whether it is not what "back to default" would make it.
func is_changed() -> bool:
	if kept or kind == Kind.BUTTON or kind == Kind.INFO:
		return false
	if _marked.is_valid():
		return _marked.call()
	if first == null:
		return false
	var value: Variant = now()
	if kind == Kind.SLIDER:
		return absf(float(value) - float(first)) > maxf(SAME, step * 0.25)
	return value != first


## Back to its default. Whether anything was done.
func reset() -> bool:
	if kept or kind == Kind.BUTTON or kind == Kind.INFO:
		return false
	if _holding:
		hold(false)
	if not is_changed():
		return false
	if _back.is_valid():
		_back.call()
		_unsettled = true
		return true
	return first != null and set_to(first)


## The change is over (see `after`): what was waiting for that is done now.
func settle() -> void:
	if not _unsettled:
		return
	_unsettled = false
	if _after.is_valid():
		_after.call()


## Where a slider's value is along its travel, 0 to 1.
func along() -> float:
	if highest <= lowest:
		return 0.0
	return clampf((float(now()) - lowest) / (highest - lowest), 0.0, 1.0)


## A number within a slider's ends, on its steps.
func fitted(value: float) -> float:
	var kept_in: float = clampf(value, lowest, highest)
	if step > 0.0:
		kept_in = clampf(lowest + roundf((kept_in - lowest) / step) * step, lowest, highest)
	return kept_in


## A number as a row shows it: as many decimals as its step asks for.
static func number(value: Variant, by: float = 0.0) -> String:
	var given: float = float(value)
	if by >= 1.0 or (by == 0.0 and absf(given) >= 100.0):
		return str(roundi(given))
	if by >= 0.1 or (by == 0.0 and absf(given) >= 10.0):
		return "%.1f" % given
	if by >= 0.01 or (by == 0.0 and absf(given) >= 1.0):
		return "%.2f" % given
	return "%.3f" % given


## The first key of an input action, as printed on a keyboard ("T", "`").
static func key_of(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for event: InputEvent in InputMap.action_get_events(action):
		var pressed: InputEventKey = event as InputEventKey
		if pressed == null:
			continue
		var code: Key = pressed.physical_keycode
		if code == KEY_NONE:
			code = pressed.keycode
		return key_name(code)
	return ""


## A key as the hints print it.
static func key_name(code: Key) -> String:
	match code:
		KEY_QUOTELEFT:
			return "`"
		KEY_MINUS:
			return "-"
		KEY_BRACKETLEFT:
			return "["
		KEY_BRACKETRIGHT:
			return "]"
		KEY_TAB:
			return "TAB"
		KEY_SLASH:
			return "/"
	return OS.get_keycode_string(code).to_upper()
