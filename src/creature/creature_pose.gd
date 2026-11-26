class_name CreaturePose
extends RefCounted
## What is asked of a creature's body this frame, on top of what it does by
## itself (standing, walking, breathing). Every frame it starts empty, each
## `CreatureMotion` on the creature adds to it, and the creature then moves
## towards the result on its springs, so whatever a motion asks for arrives
## with lag, overshoot and wobble for free.
##
## Everything is in the creature's own space: it stands on the origin and
## faces -Z, +X is its right. Lengths are metres, angles radians.

## Moves the hips: up to rise, down to duck.
var hips: Vector3 = Vector3.ZERO
## Leans the whole body: forwards, and to its right.
var pitch: float = 0.0
var roll: float = 0.0
## Turns the body on its feet, to its left.
var twist: float = 0.0
## Squashes (below 1) or stretches (above 1) the body. It keeps its volume:
## squashed it gets wider.
var squash: float = 1.0
## Turns the head: a nod down, a turn to its left, a tilt to its right.
var nod: float = 0.0
var turn: float = 0.0
var tilt: float = 0.0
## Moves each hand from where it would be, one entry an arm.
var hands: Array[Vector3] = []
## Where each hand is to go instead, and how much it is to (0 leaves it
## where it would be, 1 puts it there).
var hand_goals: Array[Vector3] = []
var hand_pulls: Array[float] = []
## Moves each foot from where it stands, one entry a leg: up for a tap or a
## stomp. The foot stays planted where it was; this only shows on top.
var feet: Array[Vector3] = []
## Closes the eyes: 0 as they are, 1 shut.
var lids: float = 0.0
## Opens the mouth: 0 as it is, 1 wide.
var mouth: float = 0.0


func clear(arm_count: int, leg_count: int) -> void:
	hips = Vector3.ZERO
	pitch = 0.0
	roll = 0.0
	twist = 0.0
	squash = 1.0
	nod = 0.0
	turn = 0.0
	tilt = 0.0
	lids = 0.0
	mouth = 0.0
	if hands.size() != arm_count:
		hands.resize(arm_count)
		hand_goals.resize(arm_count)
		hand_pulls.resize(arm_count)
	if feet.size() != leg_count:
		feet.resize(leg_count)
	hands.fill(Vector3.ZERO)
	hand_goals.fill(Vector3.ZERO)
	hand_pulls.fill(0.0)
	feet.fill(Vector3.ZERO)


## Send a hand towards a point in the creature's space.
func reach(hand: int, point: Vector3, pull: float = 1.0) -> void:
	if hand < hand_goals.size():
		hand_goals[hand] = point
		hand_pulls[hand] = pull
