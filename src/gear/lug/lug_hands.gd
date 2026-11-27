class_name LugHands
extends GearHands
## The player's hands at the Lug: as at any instrument, but the big knob is
## not poked with one finger. A hand comes down over it and closes round it
## with all five, the palm over the dish and the fingers on its rim, and
## turns with it; and its noodle arm winds up like a rubber band as it turns:
## the further the knob has been turned since the hand took it, the more the
## arm coils. Let go, the arm unwinds on a spring, past straight and back,
## and the hand spins with it on its way home.
##
## The knob stays gripped for a moment after the wheel or a key turned it
## (`LINGER_GRIP`), so that a few notches in a row are one grip.

## How long a grip lasts after the knob was last touched, in seconds.
const LINGER_GRIP: float = 0.45
## How high over the dish the palm is, and how fast it gets there.
const PALM_OVER: float = 0.035
const GRIP_RATE: float = 30.0
## How many coils the arm has for each turn of the knob, how far a coil
## stands out from the arm, at most, and how many pieces the arm is drawn in
## while it is wound.
const COILS_PER_TURN: float = 4.5
const COIL_OUT: float = 0.034
const COIL_PIECES: int = 36
## The spring the arm unwinds on: how fast, and how damped (below 1 it goes
## past straight).
const UNWIND_SPEED: float = 9.0
const UNWIND_DAMPING: float = 0.22
## Which grip point of the knob (`LugKnob.grips`) each digit of a left hand
## takes, thumb first: the thumb round the near side, the fingers over the far
## side, the first finger nearest the thumb. A right hand takes them the
## other way round.
const LEFT_GRIP: Array[int] = [4, 3, 2, 1, 0]
const RIGHT_GRIP: Array[int] = [4, 0, 1, 2, 3]

## The knob, once the Lug has said which.
var knob: LugKnob = null
## How far the gripping arm is wound, in radians of the knob's turn: the knob
## turned since the hand took it, and after letting go, what is left of it.
var wind: float = 0.0

var _wind_speed: float = 0.0
var _grip_left: float = 0.0
var _gripped_at: float = 0.0
var _was_gripping: bool = false


func _process(delta: float) -> void:
	if not visible:
		return
	_grip_left = maxf(_grip_left - delta, 0.0)
	var gripping: bool = is_gripping()
	if gripping:
		if not _was_gripping:
			_gripped_at = knob.angle() - wind
		wind = knob.angle() - _gripped_at
		_wind_speed = 0.0
	else:
		_unwind(minf(delta, 0.1))
	_was_gripping = gripping
	super(delta)


## The knob is pressed, or turned by the wheel or a key: a hand takes it.
func touched(part: GearPart) -> void:
	if knob != null and part == knob:
		_grip_left = LINGER_GRIP
		return
	super(part)


## Whether a hand is round the knob now, or on its way to it.
func is_gripping() -> bool:
	if knob == null or _instrument == null:
		return false
	return _grip_left > 0.0 or _instrument.held_parts().has(knob)


## Which hand is round the knob (`LEFT_HAND` or `RIGHT_HAND`), or -1.
func gripping_hand() -> int:
	for index: int in _limbs.size():
		if _grips(_limbs[index]):
			return index
	return -1


## How many fingers are on the knob's rim.
func fingers_on_knob() -> int:
	var found: int = 0
	if knob != null:
		for grip: GearPart in knob.grips:
			if _on.has(grip):
				found += 1
	return found


func lift_all() -> void:
	wind = 0.0
	_wind_speed = 0.0
	_grip_left = 0.0
	_was_gripping = false
	super()


# --- who takes what ---


## The knob is not a part a finger goes to. While it is held, its five grip
## points are, one for each digit of one hand.
func _follow(held: Array[GearPart]) -> void:
	var down: Array[GearPart] = held.duplicate()
	if knob != null:
		down.erase(knob)
		if is_gripping():
			_take_grips()
			for grip: GearPart in knob.grips:
				if _on.has(grip):
					down.append(grip)
	super(down)


## A hand takes the grip points it has not got yet: the one already round
## the knob, or the left (it is under the knob), or the right if the left is
## busy elsewhere.
func _take_grips() -> void:
	var index: int = gripping_hand()
	if index < 0:
		index = LEFT_HAND if not _limbs[LEFT_HAND].is_busy() else RIGHT_HAND
	var limb: GearHands.Limb = _limbs[index]
	var order: Array[int] = LEFT_GRIP if limb.side < 0.0 else RIGHT_GRIP
	for slot: int in DIGITS:
		var grip: GearPart = knob.grips[order[slot]]
		var digit: GearHands.Digit = limb.digits[slot]
		if _on.has(grip) or digit.part != null:
			continue
		_put(limb, digit, grip, to_local(grip.touch_point()))


# --- moving ---


func _move(limb: GearHands.Limb, delta: float) -> void:
	if not _grips(limb):
		super(limb, delta)
		if limb == _winder() and absf(wind) > 0.01:
			# Let go: the hand spins as the arm unwinds.
			limb.facing = _rest_facing(limb).rotated(Vector3.UP, -wind)
			_place_knuckles(limb)
		return
	# Over the dish and turned with it: the palm on top, the fingers on the rim.
	limb.idle = 0.0
	limb.bump = maxf(limb.bump - delta * 9.0, 0.0)
	var middle: Vector3 = to_local(knob.touch_point()) + Vector3.UP * PALM_OVER
	var next: Vector3 = limb.at.lerp(middle, 1.0 - exp(-GRIP_RATE * delta))
	limb.speed = (next - limb.at) / delta
	limb.at = next
	limb.goal = middle
	var ahead: Vector3 = to_local(knob.grips[2].touch_point()) - to_local(knob.touch_point())
	ahead.y = 0.0
	if ahead.length() > 0.001:
		limb.facing = ahead.normalized()
	limb.bend = limb.bend.lerp(_elbow(limb), 1.0 - exp(-ELBOW_RATE * delta))
	limb.bend_speed = Vector3.ZERO
	_place_knuckles(limb)
	for digit: GearHands.Digit in limb.digits:
		_move_digit(limb, digit, delta)


## The arm's spring back to straight.
func _unwind(time: float) -> void:
	var left: float = time
	while left > 0.0:
		var step: float = minf(left, STEP)
		left -= STEP
		var pull: float = -wind * UNWIND_SPEED * UNWIND_SPEED
		_wind_speed += (pull - _wind_speed * 2.0 * UNWIND_DAMPING * UNWIND_SPEED) * step
		wind += _wind_speed * step
	if absf(wind) < 0.002 and absf(_wind_speed) < 0.01:
		wind = 0.0
		_wind_speed = 0.0


# --- drawing ---


## As every hand is drawn, but the arm that holds or held the knob coils as
## far as it is wound.
func _draw() -> void:
	_noodles.begin()
	var winder: GearHands.Limb = _winder()
	for limb: GearHands.Limb in _limbs:
		var shown: bool = not limb.foot or limb.is_busy() or limb.at.distance_to(limb.rest) > 0.04
		limb.palm.visible = shown
		if not shown:
			continue
		_draw_palm(limb)
		var thick: float = LEG_RADIUS if limb.foot else ARM_RADIUS
		var wrist: Vector3 = _wrist(limb)
		var length: float = limb.root.distance_to(wrist)
		var thin: float = clampf(pow(0.75 / maxf(length, 0.01), 0.3), 0.7, 1.1)
		if limb == winder and absf(wind) > 0.03:
			_coiled(limb.root, limb.bend, wrist, thick * 1.1, thick * thin)
		else:
			_noodles.tube(limb.root, limb.bend, wrist, thick * 1.1, thick * thin, 12)
		var finger: float = TOE_RADIUS if limb.foot else FINGER_RADIUS
		for digit: GearHands.Digit in limb.digits:
			_draw_digit(digit, finger)
	_noodles.finish()


## An arm wound up: its middle line coils round where it would be, more coils
## and further out the more it is wound, and it bunches up thicker.
func _coiled(from: Vector3, bend: Vector3, to: Vector3, radius: float, end_radius: float) -> void:
	var turns: float = absf(wind) / TAU
	var coils: float = turns * COILS_PER_TURN * signf(wind)
	var out: float = COIL_OUT * clampf(turns * 2.5, 0.0, 1.0)
	var bunch: float = 1.0 + 0.4 * clampf(turns * 2.0, 0.0, 1.0)
	var last: Vector3 = from
	_noodles.ball(from, radius)
	for index: int in range(1, COIL_PIECES + 1):
		var along: float = index / float(COIL_PIECES)
		var point: Vector3 = from.lerp(bend, along).lerp(bend.lerp(to, along), along)
		var ahead: Vector3 = (bend.lerp(to, along) - from.lerp(bend, along)).normalized()
		var side: Vector3 = ahead.cross(Vector3.UP).normalized()
		var up: Vector3 = side.cross(ahead).normalized()
		# Pinned at the shoulder and the wrist; the coils stand out between.
		var room: float = sin(along * PI)
		var turn: float = along * coils * TAU
		point += (side * cos(turn) + up * sin(turn)) * out * room
		var thick: float = lerpf(radius, end_radius, along) * lerpf(1.0, bunch, room)
		_noodles.tube(last, (last + point) / 2.0, point, thick, thick, 1)
		last = point


## Whether a hand's fingers are on the knob's grip points.
func _grips(limb: GearHands.Limb) -> bool:
	if knob == null or limb.foot:
		return false
	for digit: GearHands.Digit in limb.digits:
		if digit.part != null and digit.part in knob.grips:
			return true
	return false


## The hand whose arm winds: the one round the knob, or else the left, which
## is under it.
func _winder() -> GearHands.Limb:
	var index: int = gripping_hand()
	return _limbs[index if index >= 0 else LEFT_HAND]
