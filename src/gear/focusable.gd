class_name Focusable
extends Node3D
## Something in the room the player walks up to and gives their attention to
## with the interact key: the booth, an instrument. While focused the player
## does not walk; leaving returns to walking, and the song keeps playing.
##
## `Main` keeps a list of these and knows nothing else about them. A new one
## overrides the functions below.

## How near the player has to be, in metres from this node's origin.
var reach: float = 2.9


func in_range(spot: Vector3) -> bool:
	return global_position.distance_to(spot) < reach


## Whether what the player carries comes along when they focus on it (the
## rack and the shelf take a cartridge into the hands); otherwise it is tossed
## over their shoulder.
func takes_from_hands(_thing: Thing) -> bool:
	return false


## How far the player at `spot` is from it, to choose the nearest piece of
## gear: from its origin, unless it says otherwise (the rack is long, and is
## as near as its front).
func how_far(spot: Vector3) -> float:
	return global_position.distance_to(spot)


## What the prompt says the interact key will do here: "E  play the keyboard".
func prompt() -> String:
	return ""


## The one line shown at the top of the screen while focused: what the keys
## and the mouse do now.
func hint() -> String:
	return ""


## The line under it while focused: what the pointer is on, by name, and
## its value ("CUTOFF  5.00 kHz"), or "" with the pointer on nothing
## (iteration 17, package A).
func pointed() -> String:
	return ""


## What the pointer is on, as a key of the table of what every control does
## (`GearWords`, iteration 17's package D): "synthesizer/play", "synth
## sound/cutoff"; "" for nothing. Its line is shown beside the name. A
## Focusable says it in `_words_key`.
func about() -> String:
	return _words_key()


## The player focuses on this: put them where they belong and point the
## camera.
func enter(_player: Player, _rig: CameraRig) -> void:
	pass


## The player leaves: put them back on their feet beside it and hand the
## camera back.
func leave(_player: Player, _rig: CameraRig) -> void:
	pass


## The key `about` gives (`Instrument` is at the linter's 20 public
## functions, so it overrides this rather than `about`).
func _words_key() -> String:
	return ""
