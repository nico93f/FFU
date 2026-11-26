class_name Adrift
extends CreatureMotion
## Weightless: the body rolls and tips slowly, once round with every bar of
## the song, as something does that has nothing under it. The limbs float by
## themselves (a creature that is `airborne` for long lets them). `amount`
## fades it in and out.
##
## Reads `Music` only, and keeps nothing, so one may be shared.

const ROLL: float = 0.32
const TIP: float = 0.2


func apply(pose: CreaturePose, _creature: Creature, _delta: float) -> void:
	if amount <= 0.0:
		return
	var bar: float = Music.bar_phase * TAU
	pose.roll += sin(bar) * ROLL * amount
	pose.pitch += (cos(bar) * TIP - 0.08) * amount
	pose.twist += sin(bar * 2.0) * 0.2 * amount
