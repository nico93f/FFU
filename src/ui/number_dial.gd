class_name NumberDial
extends Dial
## An encoder turning a whole number that is not an engine parameter: the
## velocity, length and chance of a note. It reads and writes through the
## functions it is given.

var low: int
var high: int
## How far one wheel click goes.
var notch: int = 1
## What follows the number on the display ("%", " steps").
var suffix: String = ""

## `func() -> int`: the value, or a number below `low` while there is
## nothing to turn.
var _read: Callable
## `func(value: int) -> void`
var _write: Callable
var _carry: float = 0.0


func _init(name: String, lowest: int, highest: int, read: Callable, write: Callable) -> void:
	label = name
	low = lowest
	high = highest
	_read = read
	_write = write


func available() -> bool:
	return _value() >= low


func position() -> float:
	return inverse_lerp(low, high, _value()) if available() else -1.0


func text() -> String:
	return "%d%s" % [_value(), suffix] if available() else "--"


func turn(travel: float) -> void:
	if not available():
		return
	_carry += travel * (high - low)
	var steps: int = int(_carry)
	if steps != 0:
		_carry -= steps
		_write.call(clampi(_value() + steps, low, high))


func click(notches: int, fine: bool = false) -> void:
	if available():
		_write.call(clampi(_value() + notches * (1 if fine else notch), low, high))


func _value() -> int:
	return _read.call()
