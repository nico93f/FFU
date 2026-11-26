class_name PickDial
extends Dial
## An encoder that picks one of a list of named things: a kit, a sound. It
## reads and writes through the functions it is given, and shows the name of
## what is picked.

## `func() -> PackedStringArray`: the names to pick from.
var _names: Callable
## `func() -> int`: which one is picked, or -1 if none of them is.
var _read: Callable
## `func(index: int) -> void`
var _write: Callable
var _carry: float = 0.0


func _init(name: String, names: Callable, read: Callable, write: Callable) -> void:
	label = name
	_names = names
	_read = read
	_write = write


func available() -> bool:
	return _count() > 0


func position() -> float:
	var count: int = _count()
	if count == 0:
		return -1.0
	return maxi(_read.call(), 0) / float(maxi(count - 1, 1))


func text() -> String:
	var names: PackedStringArray = _names.call()
	var picked: int = _read.call()
	return names[picked] if picked >= 0 and picked < names.size() else "--"


## The whole travel of the knob goes once through the list.
func turn(travel: float) -> void:
	_carry += travel * maxi(_count() - 1, 1)
	var steps: int = int(_carry)
	if steps != 0:
		_carry -= steps
		_step(steps)


## One click of the wheel is the next one, round the ends.
func click(notches: int, _fine: bool = false) -> void:
	var count: int = _count()
	if count > 0:
		_write.call(posmod(maxi(_read.call(), 0) + notches, count))


func _step(by: int) -> void:
	var count: int = _count()
	if count > 0:
		_write.call(clampi(maxi(_read.call(), 0) + by, 0, count - 1))


func _count() -> int:
	var names: PackedStringArray = _names.call()
	return names.size()
