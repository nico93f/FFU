class_name CreatureMotion
extends RefCounted
## Extra motion layered on a creature: a dance, a wave, hands on a table.
## Extend it, override `apply`, and give it to a creature with
## `Creature.add_motion`. The creature calls it every frame with an empty
## `CreaturePose` to add to; what the creature does by itself (walking,
## breathing, looking around) carries on underneath.
##
## A motion may read the creature (`walk`, `airborne`, `recipe`, `rest_hand`)
## and `Music`, and nothing else. It must not keep the creature: the creature
## keeps the motion, and two things that keep each other are never freed.
## One motion may be shared by many creatures if it keeps no state of its
## own.

## How strongly it is applied, 0 to 1. For fading a motion in and out.
var amount: float = 1.0


func apply(_pose: CreaturePose, _creature: Creature, _delta: float) -> void:
	pass
