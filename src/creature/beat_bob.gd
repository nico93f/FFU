class_name BeatBob
extends CreatureMotion
## The simplest motion there is: the body dips on every beat of the song and
## the head nods with it. It is what the player does when the music plays,
## and the proof that a `CreatureMotion` works. Reads `Music` only.

## How far the hips dip, in metres, and how far the head nods.
var dip: float = 0.035
var nod: float = 0.12
## Where in the beat it dips, 0 to 1: creatures with different values do not
## move as one.
var offset: float = 0.0
## How much of it is left while walking: 0 stands still to bob, 1 always
## bobs.
var while_walking: float = 0.25


func apply(pose: CreaturePose, creature: Creature, _delta: float) -> void:
	if not Music.playing:
		return
	var strength: float = amount * lerpf(1.0, while_walking, creature.walk)
	# Down fast on the beat, up slowly after it.
	var beat: float = fposmod(Music.beat_phase + offset, 1.0)
	var down: float = exp(-beat * 5.0) * sin(minf(beat * 12.0, PI))
	pose.hips.y -= down * dip * strength
	pose.squash -= down * 0.06 * strength
	pose.nod += down * nod * strength
	for index: int in pose.hands.size():
		pose.hands[index].y -= down * dip * 1.5 * strength
