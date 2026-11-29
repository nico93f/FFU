class_name GuideVoice
extends Node
## Whoever speaks for a guided recipe: who says the lines and shows where to
## go. What is said is the recipe's and the conversation's (`Guide`,
## `GuideTalk`); how it reaches the player is this. Today it is the
## sidekick's dialogue box over the game (`SidekickVoice`); later a
## character in the room with a face and a walk says the same lines, by
## being another one of these, with no change to a recipe.
##
## `GuideTalk` calls these; a voice overrides what it shows.

## What a line is said as: it colours the sidekick.
const PLAIN: StringName = &"plain"
const PRAISE: StringName = &"praise"
const OWN: StringName = &"own"
const DRIFT: StringName = &"drift"
const HINT: StringName = &"hint"
const BYE: StringName = &"bye"

## A strict recipe's beat for the step on the table (`GuideFollower.Beat`:
## do it, hear it, it is yours), and while it is heard, how many bars have
## been listened to (-1: waiting for the bar line). The conversation says;
## the voice shows the step accordingly.
var beat: int = 0
var heard: int = 0
## What the step's "it is yours" suggests, chosen by the conversation.
var yours_line: String = ""
var heard_line: String = ""


## A recipe is opened: the voice comes forward.
func open(_guide: Guide) -> void:
	pass


## A line said about what just happened (`mood`: `PRAISE`, `DRIFT`...).
func speak(_text: String, _mood: StringName) -> void:
	pass


## The step on the table: what to do, why, where and what to press. `number`
## of `total`.
func brief(_step: GuideStep, _number: int, _total: int) -> void:
	pass


## How the recipe stands: every step's mark (`GuideFollower.Mark`), which one
## is on the table (-1: none) and how far along it is, 0 to 1.
func show_marks(_marks: PackedInt32Array, _current: int, _progress: float) -> void:
	pass


## Whether it is still getting a line out: the conversation waits for it.
func is_speaking() -> bool:
	return false


## Get the line out at once (the player wants to read on).
func hurry() -> void:
	pass


## The recipe is put away: the voice steps back.
func close() -> void:
	pass
