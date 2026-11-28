class_name Dance
extends CreatureMotion
## A `DanceStyle` danced by one creature: a `CreatureMotion` that asks for a
## pose every frame from where the song is. The creature gets there on its
## own springs, so every move arrives with overshoot and wobble for free.
##
## The time is the beat, never the frame: a move is a shape over one "go"
## (so many beats), read at the song's place in it. Most shapes are a hit, 1
## on the beat and fading (`_hit`), or a side that flips every go; the
## springs turn those into a snap that lands on the beat, because the dance
## asks a moment early (`AHEAD`).
##
## How much of it there is goes with how much music there is: everything is
## scaled by `DanceClock.energy`, near 0 for an empty song playing, low for
## a few chords, 1 for a full groove.
##
## Reads `DanceClock` (which reads `Music`) and its creature, nothing else.
## What it cannot do itself, because a motion only poses, it leaves for
## whoever owns the creature to act on: `leap`, `turn` (see `Alien`).
##
## To add a move: a new name in the enum in `DanceStyle`, a branch in
## `_groove`, `_arms` or `_head` here (or `_accent`), and the name in its bag
## in `DanceRanges`. See "As built by package C" in the iteration 4 spec.

## How long before the beat a move is asked for, in seconds: about what the
## creature's springs take to get there.
const AHEAD: float = 0.07
## A go shorter than this many seconds is done at half speed, however fast
## the song is: quicker than that is a blur. With little music
## (`DanceClock.energy` low) the shortest is longer, up to `CALM_QUICKEST`:
## a few chords far apart are swayed to, not bounced to, however fast the
## tempo. (`far_crowd.glsl` has both.)
const QUICKEST: float = 0.3
const CALM_QUICKEST: float = 0.9
## How much of the dance is left while the creature is walking.
const WALKING: float = 0.35
## How fast a hit fades, per beat.
const HIT_FADE: float = 3.5
## How long an accent that is held (a drop, a freeze) lasts, in beats.
const HOLD: float = 1.0
## How long it crouches before a jump, in beats.
const WIND_UP: float = 0.4
## What a jump is worked out with: this much gravity, and this long in the
## air for the smallest and the biggest.
const LEAP_GRAVITY: float = 20.0
const LEAP_TIME: Vector2 = Vector2(0.3, 0.52)
## How far a TURN turns.
const QUARTER: float = PI / 2.0

## Where the hands go, against the length of the arm and from the shoulder,
## for a right arm (a left arm is mirrored): x out to the side, y up, z
## behind (so -z is in front).
const FIST_LOW: Vector3 = Vector3(0.25, 0.2, -0.45)
const FIST_HIGH: Vector3 = Vector3(0.2, 1.05, -0.15)
const FIST_REST: Vector3 = Vector3(0.3, 0.05, -0.35)
const ROOF_LOW: Vector3 = Vector3(0.35, 0.5, -0.2)
const ROOF_HIGH: Vector3 = Vector3(0.3, 1.12, -0.1)
const POINT_UP: Vector3 = Vector3(0.7, 0.9, -0.1)
const POINT_DOWN: Vector3 = Vector3(-0.5, -0.5, -0.4)
const FLAP_IN: Vector3 = Vector3(0.3, -0.1, 0.05)
const FLAP_OUT: Vector3 = Vector3(1.05, 0.3, 0.0)
const STAR: Vector3 = Vector3(0.85, 0.55, 0.0)
const SKY: Vector3 = Vector3(0.3, 1.2, -0.05)
const ROBOT: Array[Vector3] = [
	Vector3(0.15, 1.0, -0.1),
	Vector3(1.0, 0.1, 0.0),
	Vector3(0.1, 0.05, -1.0),
	Vector3(0.5, -0.25, -0.45),
]

var style: DanceStyle
## For whoever owns the creature. `leap`: how far through a jump it is, 0
## taking off to 1 landing, or -1 on the floor; the jump is `leap_height`
## high. `turn`: how far it wants to be turned from where it faces, to its
## left, in radians.
var leap: float = -1.0
var leap_height: float = 0.0
var turn: float = 0.0

## How far the hips can drop, how far a hop and a stomp lift, how wide the
## hips are, how deep the body is at the arms, how long an arm is with the
## style's reach.
var _room: float
var _hop: float
var _lift: float
var _wide: float
var _deep: float
var _reach: float
var _leap_time: float
var _shiver: float
var _follow: float = 0.5
var _clock: DanceClock = DanceClock.now()
## Which side each arm and each leg is on, asked of the creature once.
var _arm_sides: PackedFloat32Array = PackedFloat32Array()
var _leg_sides: PackedFloat32Array = PackedFloat32Array()
## What an accent asks of the hands on top of the arms' own move.
var _over: Vector3
var _over_pull: float = 0.0


func _init(how: DanceStyle, recipe: CreatureRecipe) -> void:
	style = how
	var hip: float = recipe.hip_height()
	_room = minf(hip * 0.55, 0.26) + 0.02
	_hop = clampf(hip * 0.6, 0.08, 0.28)
	_lift = clampf(hip * 0.55, 0.06, 0.3)
	_wide = recipe.segments[0].size.x
	var chest: int = clampi(recipe.arm_segment, 0, recipe.segments.size() - 1)
	_deep = recipe.segments[chest].size.z
	_reach = recipe.arm_length * how.arms_size
	_leap_time = lerpf(LEAP_TIME.x, LEAP_TIME.y, clampf(how.accent_size - 0.3, 0.0, 1.0))
	leap_height = LEAP_GRAVITY * _leap_time * _leap_time / 8.0
	_shiver = (how.seed % 100) * 0.37


func apply(pose: CreaturePose, creature: Creature, delta: float) -> void:
	var clock: DanceClock = _clock
	if clock.frame != Engine.get_process_frames():
		clock.tick(delta)
	leap = -1.0
	var go: float = clock.energy * amount
	if go <= 0.0:
		turn = 0.0
		return
	var hands: int = pose.hands.size()
	if _arm_sides.size() != hands or _leg_sides.size() != pose.feet.size():
		_learn_sides(creature)
	var ear: int = style.ear
	var punch: float = clock.punch[ear]
	var hit: float = 1.0 + style.punch * punch
	var drive: float = (
		go
		* lerpf(style.lazy, 1.0, clock.alive[ear])
		* lerpf(1.0, WALKING, creature.walk)
		* (0.5 + 0.5 * clock.open)
	)
	var beat: float = clock.beat + AHEAD * clock.beats_a_second
	var quickest: float = lerpf(CALM_QUICKEST, QUICKEST, clock.energy) * clock.beats_a_second

	_over_pull = 0.0
	if style.accent != DanceStyle.Accent.NONE:
		drive *= 1.0 - _accent(pose, creature, beat, go)
	else:
		turn = 0.0
	_groove(pose, beat, quickest, drive, hit)
	if hands > 0 and style.arms != DanceStyle.Arms.HANG:
		_arms(pose, creature, beat, quickest, drive, hit, delta)
	if style.head != DanceStyle.Head.STILL:
		_head(pose, beat, quickest, drive, hit)

	# It sings along, sinks as the filter closes, and carries itself low.
	pose.mouth += punch * style.sing * go
	pose.hips.y -= (style.crouch * drive + (1.0 - clock.open) * 0.7 * go) * _room

	if _over_pull > 0.0:
		for hand: int in hands:
			var to: Vector3 = _over
			to.x *= _arm_sides[hand]
			to = creature.shoulder(hand) + to * _reach
			var pull: float = pose.hand_pulls[hand]
			if pull > 0.0:
				to = pose.hand_goals[hand].lerp(to, _over_pull)
			pose.hand_goals[hand] = to
			pose.hand_pulls[hand] = lerpf(pull, 1.0, _over_pull)

	# The held effect takes everybody over: hands up, shaking.
	var fx: float = clock.fx * go
	if fx > 0.01:
		var now: float = clock.seconds + _shiver
		pose.squash += sin(now * 47.0) * 0.06 * fx
		pose.roll += sin(now * 31.0) * 0.07 * fx
		pose.nod -= 0.3 * fx
		for hand: int in hands:
			pose.hand_pulls[hand] *= 1.0 - fx
			var up: float = 1.25 + 0.12 * sin(now * 53.0 + hand * 2.0)
			pose.hands[hand] += Vector3(_arm_sides[hand] * 0.35, up, 0.0) * (_reach * fx)


func _learn_sides(creature: Creature) -> void:
	_arm_sides.resize(creature.arm_count())
	for hand: int in _arm_sides.size():
		_arm_sides[hand] = _arm_sides[hand]
	_leg_sides.resize(creature.leg_count())
	for leg: int in _leg_sides.size():
		_leg_sides[leg] = creature.leg_side(leg)


## 1 on the beat, fading after it. `phase` is how far through the go it is
## and `every` how many beats the go takes.
static func _hit(phase: float, every: float) -> float:
	return exp(-phase * every * HIT_FADE)


## How many beats a go takes right now: the style's own, but never a blur.
static func _every(beats: float, quickest: float) -> float:
	while beats < quickest:
		beats *= 2.0
	return beats


## The big thing, once every so many bars. Returns how much it holds the
## rest of the dance back, 0 to 1.
func _accent(pose: CreaturePose, creature: Creature, beat: float, go: float) -> float:
	turn = 0.0
	var span: float = style.accent_bars * DanceClock.BEATS_A_BAR
	match style.accent:
		DanceStyle.Accent.JUMP, DanceStyle.Accent.SPIN:
			return _jump(pose, creature, span, go)
		DanceStyle.Accent.TURN:
			# Turned every other time, and back the time after.
			if posmod(floori((beat - style.accent_beat) / span), 2) == 1:
				turn = QUARTER * style.way
			return 0.0
	var since: float = fposmod(beat - style.accent_beat, span)
	if since >= HOLD:
		return 0.0
	# Held for most of a beat, then let go.
	var hold: float = minf((HOLD - since) * 4.0, 1.0)
	var size: float = style.accent_size * go
	var back: float = 0.0
	match style.accent:
		DanceStyle.Accent.DROP:
			pose.hips.y -= _room * 1.5 * hold * size
			pose.squash -= 0.22 * hold * size
			pose.nod += 0.3 * hold * size
			back = hold * 0.8
		DanceStyle.Accent.FREEZE:
			pose.roll += 0.14 * style.way * hold * size
			pose.nod -= 0.25 * hold * size
			_over = STAR
			_over_pull = hold * go
			back = hold
		DanceStyle.Accent.SHIMMY:
			# Twice a beat is near where the body's own springs ring.
			var shake: float = beat * TAU * (2.0 if _clock.beats_a_second < 2.4 else 1.0)
			pose.roll += sin(shake) * 0.17 * hold * size
			pose.twist += cos(shake) * 0.3 * hold * size
			_over = FLAP_OUT
			_over_pull = hold * go * 0.8
			back = hold * 0.6
		DanceStyle.Accent.STRETCH:
			var up: float = exp(-since * 3.0)
			pose.squash += 0.28 * up * size
			pose.nod -= 0.35 * up * size
			_over = SKY
			_over_pull = minf(up * 1.6, 1.0) * go
			back = up * 0.7
	return back


## A jump that lands on the accent's beat: a crouch, then `leap` for
## whoever owns the creature to lift it by. It is not asked for early: the
## creature is moved, not sprung, so it lands when the beat does.
func _jump(pose: CreaturePose, creature: Creature, span: float, go: float) -> float:
	var until: float = span - fposmod(_clock.beat - style.accent_beat, span)
	var air: float = _leap_time * _clock.beats_a_second
	if go < 0.9 or creature.walk > 0.3 or until > air + WIND_UP:
		return 0.0
	if until > air:
		var down: float = 1.0 - (until - air) / WIND_UP
		pose.hips.y -= _room * down
		pose.squash -= 0.14 * down
		return down * 0.7
	leap = 1.0 - until / air
	if style.accent == DanceStyle.Accent.SPIN:
		turn = TAU * style.way * smoothstep(0.0, 1.0, leap)
	return 1.0


func _groove(pose: CreaturePose, beat: float, quickest: float, drive: float, hit: float) -> void:
	var every: float = _every(style.groove_beats, quickest)
	var at: float = (beat - style.groove_late) / every
	var count: int = floori(at)
	var phase: float = at - count
	var side: float = 1.0 if posmod(count, 2) == 0 else -1.0
	var pulse: float = _hit(phase, every) * hit
	var size: float = drive * style.groove_size
	match style.groove:
		DanceStyle.Groove.BOUNCE:
			pose.hips.y -= pulse * _room * 0.8 * size
			pose.squash -= pulse * 0.12 * size
		DanceStyle.Groove.SWAY:
			pose.hips.x += side * _wide * 0.2 * size
			pose.roll += side * 0.13 * size
			pose.hips.y -= pulse * _room * 0.3 * size
			# The foot it has just stepped off taps.
			var tap: float = sin(minf(phase * every * 2.0, 1.0) * PI) * _lift * 0.5 * size
			for leg: int in pose.feet.size():
				if _leg_sides[leg] * side < 0.0:
					pose.feet[leg].y += tap
		DanceStyle.Groove.ROCK:
			pose.pitch += (pulse * 0.32 - 0.07) * size
			pose.hips.y -= pulse * _room * 0.35 * size
		DanceStyle.Groove.TWIST:
			pose.twist += side * 0.6 * size
			pose.roll += side * 0.05 * size
			pose.hips.y -= pulse * _room * 0.3 * size
		DanceStyle.Groove.STOMP:
			var legs: int = pose.feet.size()
			if legs > 0:
				# The next foot comes up slowly and goes down fast.
				var landed: int = posmod(count, legs)
				var rise: float = maxf(phase * 2.0 - 1.0, 0.0)
				pose.feet[(landed + 1) % legs].y += sin(rise * rise * PI) * _lift * size
				pose.roll += _leg_sides[landed] * 0.12 * pulse * size
			pose.hips.y -= pulse * _room * 0.6 * size
			pose.squash -= pulse * 0.08 * size
		DanceStyle.Groove.PUMP:
			pose.squash += (sin(phase * PI) * 0.14 - pulse * 0.22) * size
		DanceStyle.Groove.HULA:
			# Once round takes two goes.
			var round: float = at * PI * style.way
			var across: float = cos(round)
			var along: float = sin(round)
			pose.hips.x += across * _wide * 0.2 * size
			pose.hips.z += along * _wide * 0.2 * size
			pose.roll -= across * 0.14 * size
			pose.pitch += along * 0.14 * size
		DanceStyle.Groove.HOP:
			# In the air for the second half of the go, down on the beat.
			var air: float = maxf(phase * 2.0 - 1.0, 0.0)
			var up: float = 4.0 * air * (1.0 - air) * _hop * size
			pose.hips.y += up - pulse * _room * 0.5 * size
			pose.squash -= pulse * 0.14 * size
			pose.twist += side * 0.25 * size
			for leg: int in pose.feet.size():
				pose.feet[leg].y += up * 0.9


func _arms(
	pose: CreaturePose,
	creature: Creature,
	beat: float,
	quickest: float,
	drive: float,
	hit: float,
	delta: float
) -> void:
	var every: float = _every(style.arms_beats, quickest)
	var at: float = (beat - style.arms_late) / every
	var count: int = floori(at)
	var phase: float = at - count
	var pulse: float = _hit(phase, every)
	# A half-hearted dancer does not get its hands all the way there.
	var pull: float = clampf(drive * 1.6, 0.0, 1.0)
	var hands: int = pose.hands.size()
	match style.arms:
		DanceStyle.Arms.PUMP:
			for hand: int in hands:
				if hand % 2 == style.hand:
					# A second pair of arms punches between the beats.
					var up: float = pulse if hand < 2 else _hit(fposmod(phase + 0.5, 1.0), every)
					_put(pose, creature, hand, FIST_LOW.lerp(FIST_HIGH, up * hit), pull)
		DanceStyle.Arms.SWITCH:
			for hand: int in hands:
				var up: float = pulse if posmod(count + hand + hand / 2, 2) == 0 else 0.0
				_put(pose, creature, hand, FIST_REST.lerp(FIST_HIGH, up * hit), pull)
		DanceStyle.Arms.ROOF:
			for hand: int in hands:
				_put(pose, creature, hand, ROOF_LOW.lerp(ROOF_HIGH, pulse * hit), pull)
		DanceStyle.Arms.WAVE:
			# Over and back takes two goes.
			var over: float = sin(at * PI)
			for hand: int in hands:
				var lean: float = (over if hand < 2 else -over) * _arm_sides[hand]
				var to: Vector3 = Vector3(0.3 + lean * 0.45, 1.0 - absf(over) * 0.12, -0.05)
				_put(pose, creature, hand, to, pull)
		DanceStyle.Arms.POINT:
			for hand: int in hands:
				if hand % 2 == style.hand:
					var high: bool = posmod(count + hand / 2, 2) == 0
					var to: Vector3 = POINT_UP if high else POINT_DOWN
					_put(pose, creature, hand, to * (1.0 + 0.1 * pulse), pull)
		DanceStyle.Arms.ROBOT:
			for hand: int in hands:
				var step: int = posmod(count + hand * 3, style.poses.size())
				_put(pose, creature, hand, ROBOT[style.poses[step]], pull)
		DanceStyle.Arms.CLAP:
			for hand: int in hands:
				var side: float = _arm_sides[hand]
				var from: Vector3 = creature.shoulder(hand)
				var low: float = 0.0 if hand < 2 else -0.3 * _reach
				var apart: Vector3 = from + Vector3(side * 0.5, 0.05, -0.4) * _reach
				var together: Vector3 = Vector3(
					side * 0.04, from.y + 0.05 * _reach, -(_deep * 0.5 + 0.3 * _reach)
				)
				pose.hand_goals[hand] = apart.lerp(together, pulse) + Vector3(0.0, low, 0.0)
				pose.hand_pulls[hand] = pull
		DanceStyle.Arms.ROLL:
			for hand: int in hands:
				var side: float = _arm_sides[hand]
				var from: Vector3 = creature.shoulder(hand)
				var round: float = (phase + hand * 0.5) * TAU * style.way
				var to: Vector3 = Vector3(
					side * 0.1 * _reach,
					from.y - 0.05 * _reach + sin(round) * 0.17 * _reach,
					-(_deep * 0.5 + 0.32 * _reach) + cos(round) * 0.17 * _reach
				)
				pose.hand_goals[hand] = to
				pose.hand_pulls[hand] = pull
		DanceStyle.Arms.FLAP:
			for hand: int in hands:
				_put(pose, creature, hand, FLAP_IN.lerp(FLAP_OUT, pulse * hit), pull)
		DanceStyle.Arms.FOLLOW:
			# The notes of what it listens to, or for a drum how loud it is.
			var ear: int = style.ear
			var note: float = _clock.pitch[ear] if ear >= DanceClock.Ear.BASS else _clock.punch[ear]
			_follow = lerpf(_follow, note, 1.0 - exp(-12.0 * delta))
			for hand: int in hands:
				var high: float = _follow if hand % 2 == style.hand else 0.8 - _follow * 0.8
				var out: float = 0.55 + 0.25 * _clock.punch[ear]
				_put(pose, creature, hand, Vector3(out, lerpf(-0.25, 1.1, high), -0.3), pull)
		DanceStyle.Arms.LASSO:
			for hand: int in hands:
				if hand % 2 == style.hand:
					var round: float = (phase + hand * 0.25) * TAU * style.way
					var to: Vector3 = Vector3(0.15 + cos(round) * 0.42, 1.0, sin(round) * 0.42)
					_put(pose, creature, hand, to, pull)
		DanceStyle.Arms.SHAKE:
			var loud: float = 0.2 + _clock.punch[style.ear]
			for hand: int in hands:
				var shake: float = sin((_clock.seconds + _shiver) * 40.0 + hand * 2.1)
				_put(pose, creature, hand, Vector3(0.85, 0.45 + shake * 0.14 * loud, -0.1), pull)


func _head(pose: CreaturePose, beat: float, quickest: float, drive: float, hit: float) -> void:
	var every: float = _every(style.head_beats, quickest)
	var at: float = (beat - style.head_late) / every
	var count: int = floori(at)
	var size: float = drive * style.head_size
	match style.head:
		DanceStyle.Head.NOD:
			pose.nod += _hit(at - count, every) * hit * 0.4 * size
		DanceStyle.Head.BANG:
			var down: float = _hit(at - count, every) * hit
			pose.nod += down * 0.8 * size
			pose.pitch += down * 0.14 * size
		DanceStyle.Head.TILT:
			pose.tilt += (0.32 if posmod(count, 2) == 0 else -0.32) * size
		DanceStyle.Head.LOOK:
			pose.turn += (0.65 if posmod(count, 2) == 0 else -0.65) * size


## Send a hand to a place given against its arm, from its shoulder, as for
## a right arm.
func _put(pose: CreaturePose, creature: Creature, hand: int, to: Vector3, pull: float) -> void:
	to.x *= _arm_sides[hand]
	pose.hand_goals[hand] = creature.shoulder(hand) + to * _reach
	pose.hand_pulls[hand] = pull
