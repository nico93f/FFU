class_name GearHands
extends Node3D
## The player's hands at an instrument, and their feet when ten fingers are
## not enough. Two hands wait at the near edge on noodle arms. For every
## part of the instrument that is down, a finger pops out of a hand and
## stretches as far as it takes to reach it, while the hand flies towards
## the middle of what its fingers are on. Up to five fingers a hand; past
## ten, the feet come up from under the edge on noodle legs and toes do the
## rest, up to five a foot.
##
## A child of the instrument, in its space: +Z is towards the player, who
## looks down on them from behind. The hands are told nothing: every frame
## they ask the instrument what is down (`Instrument.held_parts`), and the
## instrument tells them about anything that was touched for less than a
## frame (`touched`). See "As built by package B" in
## docs/specs/04-characters.md.
##
## Switched off since iteration 17's package A (the user: "It was funny at
## first ... but now it's just a problem. We should completely disable
## that."): the pointer alone presses, and every pair of hands stays hidden
## and still. The code is kept behind one switch, `shown`, the god mode
## panel's "The hands at instruments" (`GearPointer`); an instrument shows
## its hands with `appear`, which does nothing while it is off.
##
## How it moves is the joke. Getting there is a snap: most of the way in a
## frame or two, the finger ahead of the hand, and no bounce on arrival. The
## life is in the letting go: a finger lifts, wobbles, snaps home past where
## it belongs and settles, and a hand flung back to where it waits
## overshoots it. Nothing is keyframed: everything is drawn afresh each frame
## from where each palm, elbow, fingertip and bend of a finger is, and those
## follow their goals by an ease or a spring.

## The hands and feet, as `digits`, `limb_of`, `fingertip` and `is_up` count
## them.
enum { LEFT_HAND, RIGHT_HAND, LEFT_FOOT, RIGHT_FOOT }

# --- the look. All of it is here; the colours are the player's own. ---

## The colour of arms, legs, hands, fingers and toes, and of the feet: the
## player's own (`PlayerBody`), so that the two cannot drift apart.
const SKIN: Color = PlayerBody.SKIN
const SHOE: Color = PlayerBody.SHOE
## How much the skin glows by itself, so that hands read in a dark room.
const SKIN_GLOW: float = 0.12
const SKIN_ROUGHNESS: float = 0.6
## Half the width, height and length of a palm, and of a foot.
const PALM: Vector3 = Vector3(0.046, 0.026, 0.054)
const FOOT: Vector3 = Vector3(0.05, 0.034, 0.078)
## How thick an arm and a leg are, and a finger and a toe at rest.
const ARM_RADIUS: float = 0.021
const LEG_RADIUS: float = 0.026
const FINGER_RADIUS: float = 0.0105
const TOE_RADIUS: float = 0.0125
## The ball at the end of a digit, against the digit's own thickness.
const TIP_SWELL: float = 1.3
## A digit this long is as thick as it is at rest. Longer and it thins,
## shorter and it fattens, between the two limits.
const FULL_LENGTH: float = 0.11
const THINNEST: float = 0.62
const FATTEST: float = 1.25
## How far apart the digits leave a hand, across it.
const KNUCKLE_SPREAD: float = 0.021
const TOE_SPREAD: float = 0.024
## How far a digit that is in the hand sticks out of it.
const NUB: float = 0.012
## How many digits a hand or a foot has.
const DIGITS: int = 5
## Where the shoulders and the hips are, from the point a hand waits at:
## towards the middle, up, and back towards the player.
const SHOULDER: Vector3 = Vector3(0.22, 0.3, 0.0)
const HIP: Vector3 = Vector3(0.1, -0.42, 0.5)
## Where a foot waits, out of the picture, from the point its hand waits at.
const FOOT_REST: Vector3 = Vector3(0.1, -0.34, 0.42)

# --- how it moves ---

## Getting there is a snap: no wind-up and no bounce on arrival. Every
## second a hand closes the distance that is left this many times over (at
## 48, four fifths of the way takes a thirtieth of a second), and a
## fingertip a little faster, so that the finger is there before the hand.
const REACH_RATE: float = 40.0
const POP_RATE: float = 52.0
## A foot goes back under the edge more slowly than it came.
const FOOT_LEAVES: float = 14.0
## The spring is in the letting go. A hand that goes back to where it waits
## is flung past it and settles: how fast that spring is, and how much it
## is damped (below 1 it overshoots).
const RETURN_SPEED: float = 13.0
const RETURN_DAMPING: float = 0.5
## How long a hand stays where it last worked before going back, and a foot.
const LINGER: float = 0.4
const FOOT_LINGER: float = 0.12
## How far a hand stays back from the middle of what its fingers are on, and
## how far over the surface it hovers. The further apart the parts, the
## further back.
const STANDOFF: float = 0.135
const FOOT_STANDOFF: float = 0.18
const SPREAD_STANDOFF: float = 0.3
const MOST_STANDOFF: float = 0.34
const HOVER: float = 0.05
const FOOT_HOVER: float = 0.06
## A hand whose fingers are all on parts to be slapped (`GearPart.palm`)
## comes down flat on them instead: this far back from their middle and this
## high over them, and it squashes as it lands.
const PALM_STANDOFF: float = 0.045
const PALM_HOVER: float = 0.022
## How far past the near edge of the instrument, towards the player, a
## working hand may be, and a foot.
const HAND_EDGE: float = 0.03
const FOOT_EDGE: float = 0.02
## How far to the outside of its own hand a foot keeps.
const FOOT_BESIDE: float = 0.16
## A hand never stays further back than the near edge. For every metre it
## would have, it rises this much instead.
const RISE: float = 0.25
## A fingertip that has let go wobbles over its part, and then snaps home,
## goes past where it belongs and settles.
const WOBBLE_SPEED: float = 30.0
const WOBBLE_DAMPING: float = 0.28
const SNAP_SPEED: float = 36.0
const SNAP_DAMPING: float = 0.4
## The longest a snap home may take, in seconds, and the furthest past home
## it may fling.
const SNAP_TIME: float = 0.45
const SNAP_PAST: float = 0.06
## A working digit is a clean arch. One that has let go swings about that
## arch on a loose spring, never further than `MOST_SWAY`; a working one
## comes back to the arch at `BEND_RATE`. An arm's bend keeps up while it
## works and follows loosely once it has let go: that is the noodle.
const BEND_RATE: float = 40.0
const BEND_SPEED: float = 34.0
const BEND_DAMPING: float = 0.3
const MOST_SWAY: float = 0.06
const ELBOW_RATE: float = 30.0
const ELBOW_SPEED: float = 17.0
const ELBOW_DAMPING: float = 0.32
## A digit is seen on its part for at least this long, however short the
## touch, and then wobbles for this long before it snaps home.
const SHOW: float = 0.11
const LET_GO: float = 0.13
## How far a fingertip lifts off its part when it lets go, and the kick
## sideways that sets it wobbling, in metres a second.
const LIFT: float = 0.04
const KICK: float = 1.4
## How much a palm swells for a moment when a finger snaps home into it.
const JOLT: float = 0.2
## How far a waiting hand sways with the beat, and how far its fingers drum.
const GROOVE: float = 0.012
const DRUM: float = 0.016
## Springs are stepped at least this often, in seconds, whatever the frame.
const STEP: float = 1.0 / 240.0
## A part that is slapped flat (`GearPart.flat`) gets the whole hand: the
## palm lands on it, this far over where a finger would touch, and the
## fingers fan out over it, this long, this far apart (radians) and pressed
## down this much. The palm is flatter and wider while it slaps.
const SLAP_HOVER: float = 0.02
const SPLAY: float = 0.07
const SPLAY_FAN: float = 0.42
const SPLAY_PRESS: float = 0.016
const SLAP_FLAT: float = 0.65

# --- who takes what ---

## A part costs a busy hand as much as it is far from the middle of what
## the hand is on, and three times that past this distance, so that the
## other hand comes over instead.
const COMFORT: float = 0.17
## What it costs a hand to reach past the other one.
const CROSSING: float = 0.4
## Parts this far apart are taken by fingers that are next to each other.
const SLOT_REACH: float = 0.055
## How high a finger hops that presses again what it was just on, and how
## near where it was it has to press for that: a big part (a synthesizer's
## piano roll, a metre and a half of screen) pressed far off is pressed
## anew, by the hand that is nearer.
const HOP: float = 0.03
const AGAIN_WITHIN: float = 0.2
## A hand with nothing to do is this keen to be the one that goes.
const KEEN: float = 0.75
## What it costs a hand that is slapping something flat to take anything
## else, or a busy hand to take a slap: the other hand goes instead.
const SLAPPING: float = 1.5


## One finger or toe.
class Digit:
	enum State { HOME, ON, LETTING_GO, SNAPPING }

	## Which one across the hand: 0 the thumb or the big toe.
	var slot: int = 0
	var state: State = State.HOME
	## The part it is on, or null: it may still be showing a touch that is over.
	var part: GearPart = null
	## The last part it was on.
	var last: GearPart = null
	## The point on the part, in the hands' space.
	var goal: Vector3 = Vector3.ZERO
	## Seconds since it was sent out; seconds of wobbling left, or seconds it
	## has been snapping home; and whether it has reached home on that snap.
	var age: float = 0.0
	var wobble: float = 0.0
	var landed: bool = false
	## Its tip and its speed; and how far the middle of it has swung out of its
	## arch, and how fast that is going.
	var tip: Vector3 = Vector3.ZERO
	var tip_speed: Vector3 = Vector3.ZERO
	var sway: Vector3 = Vector3.ZERO
	var sway_speed: Vector3 = Vector3.ZERO
	## Where it leaves the hand, and where its tip is when it is in the hand.
	var knuckle: Vector3 = Vector3.ZERO
	var home: Vector3 = Vector3.ZERO

	## Whether it is out on something, for the hand to follow.
	func is_out() -> bool:
		return state == State.ON

	## How willing it is to be sent somewhere new: the lower the better, and
	## -1 not at all.
	func spare() -> float:
		if part != null:
			return -1.0
		match state:
			State.HOME:
				return 0.0
			State.SNAPPING:
				return 1.0
			State.LETTING_GO:
				return 2.0
		return 3.0 + SHOW - minf(age, SHOW)


## A hand or a foot, on its arm or leg.
class Limb:
	var foot: bool = false
	## -1 the left, 1 the right.
	var side: float = 1.0
	## The shoulder or the hip, where it waits, and where it is going.
	var root: Vector3 = Vector3.ZERO
	## How near the player the palm may come while it works (its Z): the near
	## edge of the instrument, so that it stays in the picture.
	var edge: float = 0.0
	var rest: Vector3 = Vector3.ZERO
	var goal: Vector3 = Vector3.ZERO
	## The middle of the palm, and its speed.
	var at: Vector3 = Vector3.ZERO
	var speed: Vector3 = Vector3.ZERO
	## Where its digits point, flat on the ground.
	var facing: Vector3 = Vector3.FORWARD
	## The elbow or the knee: where the limb bends towards.
	var bend: Vector3 = Vector3.ZERO
	var bend_speed: Vector3 = Vector3.ZERO
	var digits: Array[Digit] = []
	## Seconds since any digit was out.
	var idle: float = 1000.0
	## A jolt that fades: a digit just snapped home.
	var bump: float = 0.0
	var palm: MeshInstance3D = null
	## Whether it is slapping a part flat: where it lands, in the hands'
	## space, or `Vector3.INF`.
	var slap: Vector3 = Vector3.INF

	## How many parts its digits are on.
	func count() -> int:
		var found: int = 0
		for digit: Digit in digits:
			if digit.part != null:
				found += 1
		return found

	## The middle of what its digits are out on, or `fallback` if none is.
	func middle(fallback: Vector3) -> Vector3:
		var sum: Vector3 = Vector3.ZERO
		var found: int = 0
		for digit: Digit in digits:
			if digit.is_out():
				sum += digit.goal
				found += 1
		return sum / found if found > 0 else fallback

	## How far from that middle the furthest of them is.
	func spread(around: Vector3) -> float:
		var furthest: float = 0.0
		for digit: Digit in digits:
			if digit.is_out():
				furthest = maxf(furthest, digit.goal.distance_to(around))
		return furthest

	func is_busy() -> bool:
		for digit: Digit in digits:
			if digit.is_out():
				return true
		return false


## Whether the hands come to the instruments at all (iteration 17, package
## A): off, which is how the game starts, they are neither drawn nor moved,
## and the pointer alone presses. The god mode panel's "The hands at
## instruments" sets it (`GearPointer`). Static: a test that turns it on
## puts it back.
static var shown: bool = false

## How long moving and drawing everything took last frame, in millionths
## of a second, smoothed: for whoever wants to know what the hands cost.
var cost_usec: float = 0.0

var _limbs: Array[Limb] = []
var _noodles: GearNoodles
var _instrument: Instrument = null
## The digit on each part that is down.
var _on: Dictionary[GearPart, Digit] = {}
## Parts that were touched since the last frame, held or not.
var _touched: Array[GearPart] = []
var _clock: float = 0.0


## The two points where the hands wait, the left one first, in the
## instrument's space. `reach_back` is how far behind them, towards the
## player, the shoulders are: far enough to be out of the picture.
func _init(left_rest: Vector3, right_rest: Vector3, reach_back: float = 0.55) -> void:
	var skin: StandardMaterial3D = Shapes.paint(SKIN, SKIN_GLOW, SKIN_ROUGHNESS)
	var shoe: StandardMaterial3D = Shapes.paint(SHOE, 0.0, SKIN_ROUGHNESS)
	_noodles = GearNoodles.new(skin)
	add_child(_noodles)
	for foot: bool in [false, true]:
		for side: float in [-1.0, 1.0]:
			var limb: Limb = Limb.new()
			var hand_rest: Vector3 = left_rest if side < 0.0 else right_rest
			var offset: Vector3 = HIP if foot else SHOULDER
			limb.foot = foot
			limb.side = side
			limb.rest = hand_rest
			limb.edge = hand_rest.z
			if foot:
				limb.rest += Vector3(-side * FOOT_REST.x, FOOT_REST.y, FOOT_REST.z)
			limb.root = hand_rest + Vector3(-side * offset.x, offset.y, offset.z)
			if not foot:
				limb.root.z += reach_back
			limb.palm = Shapes.sphere(1.0, shoe if foot else skin)
			add_child(limb.palm)
			for slot: int in DIGITS:
				var digit: Digit = Digit.new()
				digit.slot = slot
				limb.digits.append(digit)
			_limbs.append(limb)
	lift_all()


func _ready() -> void:
	_instrument = get_parent() as Instrument
	# (Entering the tree switched it on.)
	set_process(visible and shown)


func _process(delta: float) -> void:
	if not visible:
		return
	var started: int = Time.get_ticks_usec()
	_clock += delta
	var held: Array[GearPart] = []
	if _instrument != null:
		held = _instrument.held_parts()
	_follow(held)
	var left: float = minf(delta, 0.1)
	while left > 0.0:
		var step: float = minf(left, STEP)
		left -= STEP
		for limb: Limb in _limbs:
			_move(limb, step)
	_draw()
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.1)


# --- for the instrument, and for tests ---


## Shown at the instrument, and at work, or put away: an instrument calls it
## as it is focused on and left (a synthesizer and a laptop also as their
## view changes which pair is at work). While the hands are switched off
## (`shown`) they stay away, neither drawn nor moved.
func appear(on: bool) -> void:
	visible = on and shown
	set_process(visible)


## A part went down, if only for a moment: a digit is seen going to it even
## if it is up again before the next frame. Not while the hands are away.
func touched(part: GearPart) -> void:
	if visible and not _touched.has(part):
		_touched.append(part)


## Everything is let go of at once, and hands and feet are back where they
## wait.
func lift_all() -> void:
	_on.clear()
	_touched.clear()
	for limb: Limb in _limbs:
		limb.at = limb.rest
		limb.goal = limb.rest
		limb.speed = Vector3.ZERO
		limb.facing = _rest_facing(limb)
		limb.bend = _elbow(limb)
		limb.bend_speed = Vector3.ZERO
		limb.idle = 1000.0
		limb.bump = 0.0
		_place_knuckles(limb)
		for digit: Digit in limb.digits:
			digit.state = Digit.State.HOME
			digit.part = null
			digit.last = null
			digit.tip = digit.home
			digit.tip_speed = Vector3.ZERO
			digit.sway = Vector3.ZERO
			digit.sway_speed = Vector3.ZERO
	_draw()


## Where the tip of a hand's finger is, in the world: 0 the left hand, 1 the
## right, 2 and 3 the feet. It is the finger that went out last, or with
## none out the front of the hand.
func fingertip(index: int) -> Vector3:
	var limb: Limb = _limbs[index]
	var lead: Digit = null
	for digit: Digit in limb.digits:
		if digit.is_out() and (lead == null or digit.age < lead.age):
			lead = digit
	return to_global(lead.tip if lead != null else limb.digits[1].home)


## How many digits are on a part right now: on all hands and feet, or on one
## of them (`LEFT_HAND`, `RIGHT_HAND`, `LEFT_FOOT`, `RIGHT_FOOT`).
func digits(limb: int = -1) -> int:
	if limb >= 0:
		return _limbs[limb].count()
	return _on.size()


## How many digits are out of their hand or foot, on a part or not: on
## their way to one, wobbling after letting go, or snapping home.
func out() -> int:
	var found: int = 0
	for limb: Limb in _limbs:
		for digit: Digit in limb.digits:
			if digit.state != Digit.State.HOME:
				found += 1
	return found


## Which hand or foot has a digit on a part, or -1 if none has.
func limb_of(part: GearPart) -> int:
	var digit: Digit = _on.get(part)
	for index: int in _limbs.size():
		if digit != null and _limbs[index].digits.has(digit):
			return index
	return -1


## Where the tip of the digit on a part is, in the world, or `Vector3.INF` if
## no digit is on it.
func tip_on(part: GearPart) -> Vector3:
	var digit: Digit = _on.get(part)
	return to_global(digit.tip) if digit != null else Vector3.INF


## Whether a hand or a foot is away from where it waits.
func is_up(limb: int) -> bool:
	return _limbs[limb].at.distance_to(_limbs[limb].rest) > 0.06


# --- who takes what ---


## Take the digits off what is no longer down, and send one to everything
## that newly is.
func _follow(held: Array[GearPart]) -> void:
	for part: GearPart in _on.keys():
		if not held.has(part):
			_on[part].part = null
			_on.erase(part)
		elif _on[part].is_out():
			# A part that moves while it is held (the Crank's handle going
			# round) keeps its finger, and the hand, on it.
			_on[part].goal = to_local(part.touch_point())
	var fresh: Array[GearPart] = []
	for part: GearPart in held:
		if not _on.has(part):
			fresh.append(part)
	var passing: Array[GearPart] = []
	for part: GearPart in _touched:
		if not held.has(part) and not passing.has(part):
			fresh.append(part)
			passing.append(part)
	_touched.clear()
	if fresh.is_empty():
		return
	var points: Dictionary[GearPart, Vector3] = {}
	for part: GearPart in fresh:
		points[part] = to_local(part.touch_point())
	# From the left, so that a chord fills a hand in order.
	fresh.sort_custom(func(a: GearPart, b: GearPart) -> bool: return points[a].x < points[b].x)
	# First which hand or foot takes each, then which of its digits: the
	# digits of a chord are chosen together, so that they do not cross.
	var taken: Array[Array] = []
	for limb: Limb in _limbs:
		taken.append([])
	for part: GearPart in fresh:
		if _again(part, points[part]):
			continue
		var index: int = _choose_limb(points[part], taken, points, part.flat)
		if index >= 0:
			taken[index].append(part)
	for index: int in _limbs.size():
		var parts: Array = taken[index]
		if parts.is_empty():
			continue
		var chosen: Array[Digit] = _choose_digits(_limbs[index], parts, points)
		for at: int in parts.size():
			_put(_limbs[index], chosen[at], parts[at], points[parts[at]])
	for part: GearPart in passing:
		# Touched and already let go of: it is seen there, and no more.
		var digit: Digit = _on.get(part)
		if digit != null:
			digit.part = null
			_on.erase(part)


## A part is pressed again, near where it was, while the digit that was on
## it is still about: the same digit goes back, with a hop. Returns whether
## there was one.
func _again(part: GearPart, point: Vector3) -> bool:
	for limb: Limb in _limbs:
		for digit: Digit in limb.digits:
			if (
				digit.last == part
				and digit.part == null
				and digit.state != Digit.State.HOME
				and digit.goal.distance_to(point) < AGAIN_WITHIN
			):
				_put(limb, digit, part, point)
				digit.tip += Vector3.UP * HOP
				return true
	return false


## The hand or foot that should take a point, as an index into `_limbs`, or
## -1 if all twenty digits are busy. `taken` is what each has been given
## this frame already. The feet only come when both hands are full.
func _choose_limb(
	point: Vector3, taken: Array[Array], points: Dictionary[GearPart, Vector3], flat: bool = false
) -> int:
	var on: Array[Array] = []
	for index: int in _limbs.size():
		var mine: Array[Vector3] = []
		for digit: Digit in _limbs[index].digits:
			if digit.part != null:
				mine.append(digit.goal)
		for part: GearPart in taken[index]:
			mine.append(points[part])
		on.append(mine)
	var hands_full: bool = on[LEFT_HAND].size() >= DIGITS and on[RIGHT_HAND].size() >= DIGITS
	var best: int = -1
	var least: float = INF
	for index: int in _limbs.size():
		var limb: Limb = _limbs[index]
		if on[index].size() >= DIGITS or (limb.foot and not hands_full):
			continue
		# How far it is from what the limb is on already, or from where an
		# idle one waits; and more to reach past its partner.
		var cost: float = absf(point.x - limb.rest.x) * KEEN
		if not on[index].is_empty():
			var far: float = _flat_distance(point, _middle_of(on[index]))
			cost = far + maxf(far - COMFORT, 0.0) * 2.0
		var others: Array = on[index ^ 1]
		if not others.is_empty() and (point.x - _middle_of(others).x) * limb.side < 0.0:
			cost += CROSSING
		# A hand that is slapping something flat has no finger to spare, and
		# a slap wants a hand of its own.
		var slapping: bool = _slapped(limb) != Vector3.INF
		for part: GearPart in taken[index]:
			slapping = slapping or part.flat
		if not on[index].is_empty() and (flat or slapping):
			cost += SLAPPING
		if cost < least:
			best = index
			least = cost
	return best


## The digits of one hand or foot that should go to some new parts, one for
## each, in the same order. The parts come sorted from the left. Every way
## of handing them to spare digits in that order is tried: the best one
## crosses no finger that is already out, keeps each digit near its own
## side of the hand, and leaves alone digits that are still on their way
## home. One finger alone is the pointing one.
func _choose_digits(
	limb: Limb, parts: Array, points: Dictionary[GearPart, Vector3]
) -> Array[Digit]:
	# The digits from the left: a right hand's thumb is its leftmost.
	var row: Array[Digit] = []
	for digit: Digit in limb.digits:
		row.append(digit)
	if limb.side < 0.0:
		row.reverse()
	var sum: float = 0.0
	var out: int = 0
	for digit: Digit in row:
		if digit.part != null:
			sum += digit.goal.x
			out += 1
	for part: GearPart in parts:
		sum += points[part].x
	var middle: float = sum / (out + parts.size())
	var alone: bool = out + parts.size() == 1
	var pointer: int = 1 if limb.side > 0.0 else DIGITS - 2
	var best: int = 0
	var least: float = INF
	for choice: int in 1 << DIGITS:
		var cost: float = 0.0
		var next: int = 0
		for place: int in DIGITS:
			if choice & (1 << place) == 0:
				continue
			if row[place].part != null or next >= parts.size():
				cost = INF
				break
			var x: float = points[parts[next]].x
			var ideal: float = clampf(
				(DIGITS - 1) / 2.0 + (x - middle) / SLOT_REACH, 0.0, DIGITS - 1.0
			)
			cost += absf(place - (pointer if alone else ideal)) + row[place].spare() * 0.6
			for other: int in DIGITS:
				if row[other].part != null and (place - other) * (x - row[other].goal.x) < 0.0:
					cost += 6.0
			next += 1
		if next == parts.size() and cost < least:
			best = choice
			least = cost
	var chosen: Array[Digit] = []
	for place: int in DIGITS:
		if best & (1 << place) != 0:
			chosen.append(row[place])
	return chosen


func _put(limb: Limb, digit: Digit, part: GearPart, point: Vector3) -> void:
	if digit.state == Digit.State.HOME:
		digit.tip = digit.home
		digit.sway = Vector3.ZERO
	if part.palm and not limb.is_busy():
		# A slap: the palm squashes as it comes down.
		limb.bump = 1.0
	digit.state = Digit.State.ON
	digit.part = part
	digit.last = part
	digit.goal = point
	digit.age = 0.0
	limb.idle = 0.0
	_on[part] = digit


## Whether every digit a hand has out is on a part to be slapped.
func _flat(limb: Limb) -> bool:
	for digit: Digit in limb.digits:
		# Still showing a touch that is over: the part it was on.
		var on: GearPart = digit.part if digit.part != null else digit.last
		if digit.is_out() and (on == null or not on.palm):
			return false
	return true


static func _middle_of(points: Array) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for point: Vector3 in points:
		sum += point
	return sum / maxi(points.size(), 1)


# --- moving ---


## One step of a hand or foot: where it wants to be, how it gets there, its
## arm, and its digits. On the way to work it snaps; let go, it springs.
func _move(limb: Limb, delta: float) -> void:
	var busy: bool = limb.is_busy()
	limb.idle = 0.0 if busy else limb.idle + delta
	limb.bump = maxf(limb.bump - delta * 9.0, 0.0)
	limb.slap = _slapped(limb) if busy and not limb.foot else Vector3.INF
	var flung: bool = false
	if busy:
		var middle: Vector3 = limb.middle(limb.at)
		var back: Vector3 = _back(limb, middle)
		var away: float = FOOT_STANDOFF if limb.foot else STANDOFF
		away = minf(away + limb.spread(middle) * SPREAD_STANDOFF, MOST_STANDOFF)
		var over: float = FOOT_HOVER if limb.foot else HOVER
		if not limb.foot and _flat(limb):
			away = PALM_STANDOFF
			over = PALM_HOVER
		limb.goal = middle + back * away + Vector3.UP * over
		if limb.slap != Vector3.INF:
			# The whole palm comes down on it.
			limb.goal = limb.slap + Vector3.UP * SLAP_HOVER
		# Not out of the picture: what it cannot stay back, it rises instead.
		var edge: float = limb.edge + (FOOT_EDGE if limb.foot else HAND_EDGE)
		var past: float = limb.goal.z - edge
		if past > 0.0:
			limb.goal.z = edge
			limb.goal.y += past * RISE
		if limb.foot:
			# A foot works from outside its own hand, not on top of it.
			var hand: Limb = _limbs[LEFT_HAND if limb.side < 0.0 else RIGHT_HAND]
			var beside: float = hand.goal.x + limb.side * FOOT_BESIDE
			limb.goal.x = limb.side * maxf(limb.goal.x * limb.side, beside * limb.side)
		var towards: Vector3 = middle - limb.goal
		towards.y = 0.0
		if towards.length() > 0.01:
			var turn: float = 1.0 - exp(-22.0 * delta)
			limb.facing = limb.facing.slerp(towards.normalized(), turn).normalized()
	elif limb.idle > (FOOT_LINGER if limb.foot else LINGER):
		limb.goal = limb.rest + _idling(limb)
		limb.facing = limb.facing.slerp(_rest_facing(limb), 1.0 - exp(-8.0 * delta)).normalized()
		flung = not limb.foot
	if flung:
		limb.speed = _sprung(limb.at, limb.speed, limb.goal, RETURN_SPEED, RETURN_DAMPING, delta)
		limb.at += limb.speed * delta
	else:
		var goal: Vector3 = _over_the_edge(limb, limb.goal) if limb.foot else limb.goal
		var rate: float = REACH_RATE if busy or not limb.foot else FOOT_LEAVES
		var next: Vector3 = limb.at.lerp(goal, 1.0 - exp(-rate * delta))
		limb.speed = (next - limb.at) / delta
		limb.at = next
	var elbow: Vector3 = _elbow(limb)
	if busy:
		var next_bend: Vector3 = limb.bend.lerp(elbow, 1.0 - exp(-ELBOW_RATE * delta))
		limb.bend_speed = (next_bend - limb.bend) / delta
		limb.bend = next_bend
	else:
		limb.bend_speed = _sprung(
			limb.bend, limb.bend_speed, elbow, ELBOW_SPEED, ELBOW_DAMPING, delta
		)
		limb.bend += limb.bend_speed * delta
	_place_knuckles(limb)
	for digit: Digit in limb.digits:
		_move_digit(limb, digit, delta)


func _move_digit(limb: Limb, digit: Digit, delta: float) -> void:
	digit.age += delta
	if digit.state == Digit.State.HOME:
		digit.tip = digit.home
		return
	if digit.part != null:
		digit.goal = to_local(digit.part.touch_point())
		if digit.part.flat:
			# Slapped: this finger lies out over the part, ahead of the palm.
			digit.goal += limb.facing * SPLAY - Vector3.UP * SPLAY_PRESS * 0.5
	if digit.state == Digit.State.ON and digit.part == null and digit.age >= SHOW:
		# It lets go: up off the part, and a kick that sets it wobbling.
		digit.state = Digit.State.LETTING_GO
		digit.wobble = LET_GO
		var along: Vector3 = (digit.goal - digit.knuckle).normalized()
		var sideways: Vector3 = along.cross(Vector3.UP) * (1.0 if digit.slot % 2 == 0 else -1.0)
		digit.sway_speed = (sideways + Vector3.UP * 0.6) * KICK
		digit.tip_speed += Vector3.UP * KICK * 0.5
	if digit.state == Digit.State.ON:
		# Out, and there: most of the way at once, and no bounce.
		var next: Vector3 = digit.tip.lerp(digit.goal, 1.0 - exp(-POP_RATE * delta))
		digit.tip_speed = (next - digit.tip) / delta
		digit.tip = next
		digit.sway = digit.sway.lerp(Vector3.ZERO, 1.0 - exp(-BEND_RATE * delta))
		digit.sway_speed = Vector3.ZERO
		return
	var goal: Vector3 = digit.home
	var speed: float = SNAP_SPEED
	var damping: float = SNAP_DAMPING
	if digit.state == Digit.State.LETTING_GO:
		var home_wards: Vector3 = digit.knuckle - digit.goal
		goal = (
			digit.goal
			+ Vector3.UP * LIFT
			+ home_wards.limit_length(minf(home_wards.length() * 0.3, 0.07))
		)
		speed = WOBBLE_SPEED
		damping = WOBBLE_DAMPING
		digit.wobble -= delta
		if digit.wobble <= 0.0:
			digit.state = Digit.State.SNAPPING
			digit.wobble = 0.0
			digit.landed = false
	else:
		# Home with a snap: past where it belongs, and back.
		digit.wobble += delta
		var off: float = digit.tip.distance_to(digit.home)
		if not digit.landed and off < 0.02:
			digit.landed = true
			limb.bump = 1.0
		var settled: bool = digit.landed and off < 0.006 and digit.tip_speed.length() < 0.25
		if settled or digit.wobble > SNAP_TIME:
			digit.state = Digit.State.HOME
			digit.tip = digit.home
			return
	digit.tip_speed = _sprung(digit.tip, digit.tip_speed, goal, speed, damping, delta)
	digit.tip += digit.tip_speed * delta
	if digit.state == Digit.State.SNAPPING and digit.landed:
		# Once home it stays about the hand, however fast the hand flies off.
		digit.tip = digit.home + (digit.tip - digit.home).limit_length(SNAP_PAST)
	# The middle of it swings about its arch: that is the wobble.
	digit.sway_speed = _sprung(
		digit.sway, digit.sway_speed, Vector3.ZERO, BEND_SPEED, BEND_DAMPING, delta
	)
	digit.sway = (digit.sway + digit.sway_speed * delta).limit_length(MOST_SWAY)


## One step of a spring: the new speed of something at `at`, moving at
## `moving`, that is pulled towards `goal`.
static func _sprung(
	at: Vector3, moving: Vector3, goal: Vector3, speed: float, damping: float, delta: float
) -> Vector3:
	return moving + ((goal - at) * speed * speed - moving * 2.0 * damping * speed) * delta


## Where a hand that is slapping a part flat lands, in the hands' space, or
## `Vector3.INF` if it is not: a part that is down, or was until a moment
## ago, so that even the quickest slap is seen.
func _slapped(limb: Limb) -> Vector3:
	for digit: Digit in limb.digits:
		var on: GearPart = digit.part if digit.part != null else digit.last
		if digit.is_out() and on != null and on.flat:
			return to_local(on.touch_point())
	return Vector3.INF


## The way from the middle of what a hand is on back to the hand: towards
## the player, and a little towards its own shoulder.
func _back(limb: Limb, middle: Vector3) -> Vector3:
	var home: Vector3 = limb.root - middle
	home.y = 0.0
	return (Vector3.BACK * 0.8 + home.normalized() * 0.2).normalized()


## Where a foot goes next on its way to `goal`: it comes up in front of the
## near edge of the instrument and only then over it, and leaves the same
## way, so that it never goes through the instrument.
func _over_the_edge(limb: Limb, goal: Vector3) -> Vector3:
	var lip: Vector3 = Vector3(
		goal.x, limb.rest.y - FOOT_REST.y + 0.1, limb.rest.z - FOOT_REST.z + 0.14
	)
	var going_up: bool = goal.y > lip.y - 0.05
	if going_up and limb.at.y < lip.y - 0.04:
		return Vector3(lerpf(limb.at.x, goal.x, 0.5), lip.y + 0.06, maxf(goal.z, lip.z))
	if not going_up and limb.at.z < lip.z - 0.05:
		return Vector3(goal.x, lip.y + 0.04, lip.z + 0.06)
	return goal


## Where a limb bends towards: out to its own side, and up. A short arm
## hangs loose and bows out; stretched far, it straightens.
func _elbow(limb: Limb) -> Vector3:
	var wrist: Vector3 = _wrist(limb)
	var length: float = limb.root.distance_to(wrist)
	var middle: Vector3 = (limb.root + wrist) / 2.0
	if limb.foot:
		return middle + Vector3(limb.side * 0.1, 0.22, 0.16)
	var bow: float = clampf(0.3 - length * 0.18, 0.05, 0.24)
	return middle + Vector3(limb.side * bow, -bow * 0.35, bow * 0.25)


## Where the arm joins the hand.
func _wrist(limb: Limb) -> Vector3:
	var size: Vector3 = FOOT if limb.foot else PALM
	return limb.at - limb.facing * size.z * 0.75


## What a waiting hand does so as not to look dead: it nods with the beat,
## one hand on it and one off, or breathes slowly when nothing plays.
func _idling(limb: Limb) -> Vector3:
	if limb.foot:
		return Vector3.ZERO
	var which: float = 0.0 if limb.side < 0.0 else 0.5
	var music: SongPlayer = _music()
	if music.playing:
		return Vector3.UP * sin((music.beat_phase + which) * TAU) * GROOVE
	var slow: float = _clock * 1.3 + which * TAU
	return Vector3(sin(slow * 0.7) * 0.006, sin(slow) * 0.005, 0.0)


## How far the finger in a slot of a waiting hand is drummed out: the
## fingers roll, little finger first, once a beat, or now and then when
## nothing plays.
func _drumming(limb: Limb, slot: int) -> float:
	if limb.foot or limb.idle < LINGER + 0.3 or slot == 0:
		return 0.0
	var which: float = 0.0 if limb.side < 0.0 else 0.5
	var music: SongPlayer = _music()
	var phase: float = music.beat_phase + which if music.playing else _clock * 0.3 + which
	var turn: float = fposmod(phase + slot * 0.09, 1.0)
	return pow(maxf(sin(turn * TAU * 2.0), 0.0), 3.0) if turn < 0.5 else 0.0


## The song the hands groove to: the instrument's.
func _music() -> SongPlayer:
	return _instrument.music if _instrument != null else Music


func _rest_facing(limb: Limb) -> Vector3:
	# Waiting hands turn in a little, towards each other.
	return Vector3(-limb.side * 0.3, 0.0, -1.0).normalized()


## Where each digit leaves the hand, and where its tip is when it is in.
func _place_knuckles(limb: Limb) -> void:
	var size: Vector3 = FOOT if limb.foot else PALM
	var across: Vector3 = limb.facing.cross(Vector3.UP)
	var spread: float = TOE_SPREAD if limb.foot else KNUCKLE_SPREAD
	for digit: Digit in limb.digits:
		var out: Vector3 = limb.facing
		var from: Vector3
		if limb.foot:
			# Five toes along the front, the big one on the inside.
			from = limb.at + across * -limb.side * (2.0 - digit.slot) * spread
			from += limb.facing * size.z * (0.82 - absf(digit.slot - 2.0) * 0.07)
		elif digit.slot == 0:
			# The thumb leaves the side that faces the other hand.
			from = limb.at + across * -limb.side * size.x * 0.82 + limb.facing * size.z * 0.1
			out = (limb.facing + across * -limb.side * 1.2).normalized()
		else:
			from = limb.at + across * limb.side * (digit.slot - 2.5) * spread
			from += limb.facing * size.z * (0.86 - absf(digit.slot - 2.5) * 0.08)
		digit.knuckle = from
		if limb.slap != Vector3.INF:
			# Slapping: every finger fans out flat over what the palm is on.
			var fan: float = 0.0 if digit.slot == 0 else -limb.side * (digit.slot - 2.5) * SPLAY_FAN
			digit.home = from + out.rotated(Vector3.UP, fan) * SPLAY - Vector3.UP * SPLAY_PRESS
			continue
		var drummed: float = _drumming(limb, digit.slot)
		digit.home = from + out * (NUB + drummed * DRUM) - Vector3.UP * drummed * DRUM * 0.7


# --- drawing ---


func _draw() -> void:
	_noodles.begin()
	for limb: Limb in _limbs:
		var shown: bool = not limb.foot or limb.is_busy() or limb.at.distance_to(limb.rest) > 0.04
		limb.palm.visible = shown
		if not shown:
			continue
		_draw_palm(limb)
		var thick: float = LEG_RADIUS if limb.foot else ARM_RADIUS
		var wrist: Vector3 = _wrist(limb)
		var length: float = limb.root.distance_to(wrist)
		var thin: float = clampf(pow(0.75 / maxf(length, 0.01), 0.3), 0.7, 1.1)
		_noodles.tube(limb.root, limb.bend, wrist, thick * 1.1, thick * thin, 12)
		var finger: float = TOE_RADIUS if limb.foot else FINGER_RADIUS
		for digit: Digit in limb.digits:
			_draw_digit(digit, finger)
	_noodles.finish()


## A palm is a ball pressed flat. It does nothing while its fingers work;
## it jolts when one of them snaps home.
func _draw_palm(limb: Limb) -> void:
	var size: Vector3 = FOOT if limb.foot else PALM
	var jolt: float = limb.bump * JOLT
	var across: Vector3 = limb.facing.cross(Vector3.UP)
	var flat: float = SLAP_FLAT if limb.slap != Vector3.INF else 1.0
	var basis: Basis = Basis(
		across * size.x * (1.0 + jolt) / sqrt(flat),
		Vector3.UP * size.y * (1.0 - jolt * 0.6) * flat,
		-limb.facing * size.z * (1.0 + jolt)
	)
	limb.palm.transform = Transform3D(basis, limb.at)


## A digit is a noodle from the hand to its tip with a ball on the end: the
## further it stretches the thinner it gets. In the hand it is only a nub.
func _draw_digit(digit: Digit, radius: float) -> void:
	# In the hand it is a nub; fanned out over something slapped, a finger.
	if digit.state == Digit.State.HOME and digit.knuckle.distance_to(digit.home) < NUB * 2.0:
		_noodles.ball(digit.home, radius * 1.15)
		return
	var ball: float = radius * TIP_SWELL
	var tip: Vector3 = digit.tip + Vector3.UP * ball * 0.6
	var length: float = digit.knuckle.distance_to(tip)
	var thin: float = clampf(pow(FULL_LENGTH / maxf(length, 0.001), 0.4), THINNEST, FATTEST)
	var pieces: int = 3 if length < 0.07 else (5 if length < 0.3 else 8)
	# The middle of it arches up, the more the longer it is, and swings.
	var arch: Vector3 = Vector3.UP * clampf(length * 0.3, 0.008, 0.075)
	var pull: Vector3 = (digit.knuckle + tip) / 2.0 + (arch + digit.sway) * 2.0
	_noodles.tube(digit.knuckle, pull, tip, radius * thin * 1.1, radius * thin, pieces)
	_noodles.ball(tip, ball * maxf(thin, 0.85))


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, (a.z - b.z) * 0.5).length()
