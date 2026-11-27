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


## What the prompt says the interact key will do here: "E  play the keyboard".
func prompt() -> String:
	return ""


## The one line shown at the top of the screen while focused: what the keys
## and the mouse do now.
func hint() -> String:
	return ""


## Whether the player may bring what they hold when they focus on this (the
## shelf takes a cartridge, to put it back). Anything else goes over their
## shoulder first.
func keeps(_held: Thing) -> bool:
	return false


## The player focuses on this: put them where they belong and point the
## camera.
func enter(_player: Player, _rig: CameraRig) -> void:
	pass


## The player leaves: put them back on their feet beside it and hand the
## camera back.
func leave(_player: Player, _rig: CameraRig) -> void:
	pass
