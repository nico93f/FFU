class_name Dial
extends RefCounted
## What an encoder on the groovebox is turning at the moment: something with
## a name and a value. The panel only knows this much about its encoders;
## `ParamDial` is an engine parameter and `NumberDial` a whole number.

## Travel of one wheel click, as a part of the whole range, and of one click
## with Shift held.
const CLICK: float = 0.02
const FINE: float = 0.2

## The short name shown on the display.
var label: String = ""
## What it belongs with ("filter", "amp"), for the display.
var group: String = ""


## False while there is nothing to turn: the encoder is dark.
func available() -> bool:
	return true


## Where the encoder stands, 0 to 1.
func position() -> float:
	return 0.0


## The value as the display shows it.
func text() -> String:
	return ""


## Turn it smoothly, as a drag does. `travel` is a part of the whole range:
## 1 is from one end to the other.
func turn(_travel: float) -> void:
	pass


## Turn it by clicks, as the mouse wheel does. `fine` is with Shift held.
func click(notches: int, fine: bool = false) -> void:
	turn(notches * CLICK * (FINE if fine else 1.0))


## Back to where it stands by default, if it has such a place.
func reset() -> void:
	pass


## Whether it moves by itself now (iteration 16, package E): 0 not, 1 the
## song's section moves it (its lane, a recording), 2 a hand is recording it.
func moving() -> int:
	return 0
