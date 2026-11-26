class_name Param
extends Object
## What to do with the description of an engine parameter: one of the
## dictionaries in `Music.describe()`, or from `Music.param_info`. It has
## `name`, `label`, `group`, `min`, `max`, `default`, `curve` ("lin", "exp" or
## "step"), `unit` and `choices` (names for the values of a stepped parameter
## from `min` up, or empty).
##
## The engine takes physical units (Hz, seconds, 0 to 1). These turn them into
## the travel of a knob and back, so a knob feels even from end to end.


## A value clamped to the parameter's range, and whole if it is stepped.
static func fit(info: Dictionary, value: float) -> float:
	var fitted: float = clampf(value, info["min"], info["max"])
	return roundf(fitted) if info["curve"] == "step" else fitted


## Where a knob stands for a value, 0 to 1: evenly through the range, or
## evenly in ratio for an exponential parameter.
static func position(info: Dictionary, value: float) -> float:
	var low: float = info["min"]
	var high: float = info["max"]
	var inside: float = clampf(value, low, high)
	if info["curve"] == "exp":
		return log(inside / low) / log(high / low)
	return inverse_lerp(low, high, inside)


## The value a knob position stands for: the inverse of `position`. A stepped
## parameter comes back as a whole number.
static func value(info: Dictionary, knob: float) -> float:
	var low: float = info["min"]
	var high: float = info["max"]
	var turned: float = clampf(knob, 0.0, 1.0)
	if info["curve"] == "exp":
		return low * pow(high / low, turned)
	return fit(info, lerpf(low, high, turned))


## The name of a stepped parameter's value ("saw", "1/8"), or "" if its
## values have no names.
static func choice(info: Dictionary, value: float) -> String:
	var choices: PackedStringArray = info["choices"]
	var index: int = roundi(value - info["min"])
	return choices[index] if index >= 0 and index < choices.size() else ""
