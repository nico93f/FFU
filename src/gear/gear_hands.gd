class_name GearHands
extends Node3D
## The player's two hands at an instrument. They wait near the edge of it and
## go to whatever is being touched, so that it reads as the character playing
## the thing.
##
## A child of the instrument, in its space: +Z is towards the player, who
## looks down on them from behind. The instrument calls `touch` when a finger
## goes down on a point and `lift` when it comes up; each touch has a name of
## the caller's choosing (the pointer, a key of the computer keyboard), so
## that several can be down at once.

const SKIN: Color = PlayerBody.SKIN
## How fast a hand gets to what it touches, and back to waiting, per second.
const REACH_SPEED: float = 28.0
const RETURN_SPEED: float = 6.0
## How long a hand stays where it last touched before going back, in seconds.
const LINGER: float = 0.4
## How far a waiting hand sways with the beat.
const GROOVE: float = 0.012
const ARM_RADIUS: float = 0.03


## One hand: where it waits, and what it is touching.
class Hand:
	var node: Node3D
	var rest: Vector3
	## The points it is touching, in the instrument's space, by name.
	var touches: Dictionary[Variant, Vector3] = {}
	## Seconds since it last touched anything.
	var idle: float = 1000.0

	## Where it wants to be now.
	func goal() -> Vector3:
		if touches.is_empty():
			return rest
		var sum: Vector3 = Vector3.ZERO
		for point: Vector3 in touches.values():
			sum += point
		return sum / touches.size()


var _hands: Array[Hand] = []
var _arm_length: float


## The two points where the hands wait, the left one first, in the
## instrument's space. `arm_length` is how much forearm there is behind each
## hand: enough to reach out of the picture from the furthest part.
func _init(left_rest: Vector3, right_rest: Vector3, arm_length: float = 0.55) -> void:
	_arm_length = arm_length
	var skin: StandardMaterial3D = Shapes.paint(SKIN, 0.12, 0.6)
	for side: float in [-1.0, 1.0]:
		var hand: Hand = Hand.new()
		hand.rest = left_rest if side < 0.0 else right_rest
		hand.node = _build(side, skin)
		hand.node.position = hand.rest
		add_child(hand.node)
		_hands.append(hand)


func _process(delta: float) -> void:
	for index: int in _hands.size():
		var hand: Hand = _hands[index]
		var busy: bool = not hand.touches.is_empty()
		hand.idle = 0.0 if busy else hand.idle + delta
		if not busy and hand.idle < LINGER:
			continue
		var goal: Vector3 = hand.goal()
		if not busy and Music.playing:
			# Waiting hands nod along, one on the beat and one off it.
			goal.y += sin((Music.beat_phase + index * 0.5) * TAU) * GROOVE
		var speed: float = REACH_SPEED if busy else RETURN_SPEED
		hand.node.position = hand.node.position.lerp(goal, 1.0 - exp(-speed * delta))


## A finger goes down on a point of the world and stays until `lift` is
## called with the same name.
func touch(what: Variant, at: Vector3) -> void:
	lift(what)
	var point: Vector3 = to_local(at)
	_pick(point).touches[what] = point


## The finger comes back up.
func lift(what: Variant) -> void:
	for hand: Hand in _hands:
		hand.touches.erase(what)


func lift_all() -> void:
	for hand: Hand in _hands:
		hand.touches.clear()


## Where the tip of a hand's finger is, in the world: 0 the left, 1 the
## right.
func fingertip(index: int) -> Vector3:
	return _hands[index].node.global_position


## The hand that should take a new touch: the nearer one that is free, unless
## it would have to cross over the other.
func _pick(point: Vector3) -> Hand:
	var left: Hand = _hands[0]
	var right: Hand = _hands[1]
	if point.x <= left.goal().x:
		return left
	if point.x >= right.goal().x:
		return right
	var left_free: bool = left.touches.is_empty()
	var right_free: bool = right.touches.is_empty()
	if left_free != right_free:
		return left if left_free else right
	var to_left: float = absf(point.x - left.goal().x)
	return left if to_left < absf(point.x - right.goal().x) else right


## A hand seen from above and behind: a pointing finger whose tip is the
## node's origin, the rest of the hand behind it, and a forearm reaching back
## towards the player. `side` is -1 for the left hand.
func _build(side: float, skin: StandardMaterial3D) -> Node3D:
	var hand: Node3D = Node3D.new()
	var knuckle: Vector3 = Vector3(0.0, 0.035, 0.075)
	hand.add_child(_limb(Vector3(0.0, 0.012, 0.004), knuckle, 0.015, skin))
	var palm: MeshInstance3D = Shapes.sphere(0.058, skin)
	palm.scale = Vector3(1.0, 0.5, 1.2)
	palm.position = Vector3(side * 0.018, 0.05, 0.13)
	hand.add_child(palm)
	# The other fingers, curled, and the thumb on the inside.
	for finger: int in 3:
		var curled: MeshInstance3D = Shapes.sphere(0.019, skin)
		curled.position = Vector3(side * (0.03 + finger * 0.026), 0.036, 0.082 + finger * 0.008)
		hand.add_child(curled)
	hand.add_child(
		_limb(Vector3(-side * 0.035, 0.04, 0.125), Vector3(-side * 0.06, 0.028, 0.07), 0.017, skin)
	)
	var wrist: Vector3 = Vector3(side * 0.022, 0.058, 0.17)
	var elbow: Vector3 = wrist + Vector3(side * 0.35, 0.12, 1.0).normalized() * _arm_length
	hand.add_child(_limb(wrist, elbow, ARM_RADIUS, skin))
	return hand


## A rounded stick from one point to another.
func _limb(from: Vector3, to: Vector3, radius: float, skin: StandardMaterial3D) -> MeshInstance3D:
	var limb: MeshInstance3D = Shapes.capsule(radius, from.distance_to(to) + radius * 2.0, skin)
	var along: Vector3 = (to - from).normalized()
	limb.transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), (from + to) / 2.0)
	return limb
