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
## A good dancer goes through several figures (a groove, arms and a head),
## the next one on a bar line every so many bars (`DanceStyle.figure_at`),
## worked out from the song's place like everything else. How good it is
## also makes it bigger and crisper (`DanceStyle.SKILL_SIZE`, `SKILL_CRISP`,
## `SKILL_REACH`).
##
## How much of it there is goes with how much music there is: everything is
## scaled by `DanceClock.energy`, near 0 for an empty song playing, low for
## a few chords, 1 for a full groove.
##
## Reads `DanceClock` (which reads `Music`) and its creature, nothing else.
## What it cannot do itself, because a motion only poses, it leaves for
## whoever owns the creature to act on: `leap`, `turn` (see `Alien`).
##
## `shaders/far_crowd.glsl` is a second copy of all of this, for the aliens
## the graphics card dances: a change here is made there too.
##
## To add a move: a new name in the enum in `DanceStyle`, a branch in
## `_groove`, `_arms` or `_head` here (or `_accent`), the same in
## `far_crowd.glsl`, and the name in its bag in `DanceRanges`. See "How to
## add a move" in the iteration 4 spec.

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
## A star on a star spot gives it everything whatever the music does: it
## dances as if there were at least this much of it, and as if the part it
## listens to never let up (the user, 2026-11-29: "if they are up they are
## dancing their asses off"; getting tired is for later).
const STAR_ENERGY: float = 1.0
## How fast a hit fades, per beat (times the dancer's crispness).
const HIT_FADE: float = 3.5
## How long an accent that is held (a drop, a freeze) lasts, in beats, and
## the claps and the wave, which take longer.
const HOLD: float = 1.0
const LONG_HOLD: float = 2.0
## How long it crouches before a jump, in beats.
const WIND_UP: float = 0.4
## What a jump is worked out with: this much gravity, and this long in the
## air for the smallest and the biggest.
const LEAP_GRAVITY: float = 20.0
const LEAP_TIME: Vector2 = Vector2(0.3, 0.52)
## How far a TURN turns.
const QUARTER: float = PI / 2.0
## How fast a jelly wobbles and a bobblehead nods, in times a second, and
## how fast it settles.
const JELLY_RATE: float = 3.2
const JELLY_SETTLE: float = 4.0
const BOBBLE_RATE: float = 2.6
## How far a WIND winds the body round each beat, in radians.
const NOTCH: float = 0.42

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
const GUARD: Vector3 = Vector3(0.22, 0.4, -0.35)
const JAB: Vector3 = Vector3(0.05, 0.45, -1.05)
## Big fish, little fish, the top of the box, the bottom of the box.
const FISH: Array[Vector3] = [
	Vector3(0.95, 0.35, -0.4),
	Vector3(0.08, 0.35, -0.6),
	Vector3(0.3, 0.75, -0.5),
	Vector3(0.3, 0.0, -0.5),
]
## Across the face, over the head, beside the face, under the chin.
const VOGUE: Array[Vector3] = [
	Vector3(-0.15, 0.85, -0.35),
	Vector3(0.25, 1.1, -0.15),
	Vector3(0.5, 0.7, -0.25),
	Vector3(0.05, 0.5, -0.5),
]
const BEHIND_HEAD: Vector3 = Vector3(-0.1, 1.0, 0.2)
const CORD_LOW: Vector3 = Vector3(-0.25, -0.45, -0.5)
const CORD_HIGH: Vector3 = Vector3(0.75, 0.8, 0.15)
const HANDLE: Vector3 = Vector3(0.15, 0.0, -0.6)
## A conductor's bar: down, in, out, up.
const BATON: Array[Vector3] = [
	Vector3(0.25, 0.1, -0.55),
	Vector3(-0.15, 0.35, -0.5),
	Vector3(0.65, 0.35, -0.45),
	Vector3(0.3, 0.85, -0.4),
]
const CHEST: Vector3 = Vector3(0.12, 0.35, -0.35)
## Where a flail throws a hand.
const FLAIL: Array[Vector3] = [
	Vector3(0.9, 0.9, -0.2),
	Vector3(1.0, -0.2, -0.3),
	Vector3(-0.3, 0.8, -0.4),
	Vector3(0.2, 1.25, 0.2),
	Vector3(0.6, 0.2, -0.9),
	Vector3(0.7, 0.5, 0.5),
	Vector3(-0.4, -0.2, -0.5),
	Vector3(1.1, 0.5, 0.0),
]
const HIP: Vector3 = Vector3(0.45, -0.2, 0.05)
const HIGH: Vector3 = Vector3(0.35, 1.1, -0.05)
const CLAPS_APART: Vector3 = Vector3(0.4, 1.0, -0.15)
## A star's moves (iteration 9, package D): the hype man's fists low and
## high over the head, and the hand pointing out at the crowd; the air
## guitar's strumming hand up and down at the hip and the hand on its neck;
## the callout's finger.
const HYPE_LOW: Vector3 = Vector3(0.3, 0.75, -0.2)
const HYPE_HIGH: Vector3 = Vector3(0.22, 1.25, -0.2)
const HYPE_OUT: Vector3 = Vector3(0.3, 0.7, -1.0)
const STRUM_UP: Vector3 = Vector3(0.0, 0.1, -0.5)
const STRUM_DOWN: Vector3 = Vector3(0.12, -0.35, -0.4)
const NECK: Vector3 = Vector3(0.95, 0.4, -0.45)
const YOU: Vector3 = Vector3(0.15, 0.6, -1.1)

## Which `DanceStyle` it dances. Set again on a dancing creature (a guest
## put on a star spot dances another, `Alien.star`), what is worked out of
## it is worked out again.
var style: DanceStyle:
	set = _set_style
## For whoever owns the creature. `leap`: how far through a jump it is, 0
## taking off to 1 landing, or -1 on the floor; the jump is `leap_height`
## high. `turn`: how far it wants to be turned from where it faces, to its
## left, in radians.
var leap: float = -1.0
var leap_height: float = 0.0
var turn: float = 0.0
## Which of its figures it danced last (0 is the first): for whoever wants
## to know, the tests.
var figure: int = 0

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
## What its skill makes of it: how much bigger, how much quicker a hit
## fades, and how far its hands get.
var _big: float = 1.0
var _crisp: float = 1.0
var _reaches: float = 1.0
var _arm_length: float = 1.0
var _follow: float = 0.5
var _clock: DanceClock = DanceClock.now()
## Which side each arm and each leg is on, asked of the creature once.
var _arm_sides: PackedFloat32Array = PackedFloat32Array()
var _leg_sides: PackedFloat32Array = PackedFloat32Array()
## Where an accent asks each hand to go instead of where the arms' own move
## puts it, and how much.
var _over_goals: Array[Vector3] = []
var _over_pulls: PackedFloat32Array = PackedFloat32Array()


func _init(how: DanceStyle, recipe: CreatureRecipe) -> void:
	var hip: float = recipe.hip_height()
	_room = minf(hip * 0.55, 0.26) + 0.02
	_hop = clampf(hip * 0.6, 0.08, 0.28)
	_lift = clampf(hip * 0.55, 0.06, 0.3)
	_wide = recipe.segments[0].size.x
	var chest: int = clampi(recipe.arm_segment, 0, recipe.segments.size() - 1)
	_deep = recipe.segments[chest].size.z
	_arm_length = recipe.arm_length
	style = how


## A style to dance, and what follows from it: its skill's sizes, how far
## its hands reach, how long a jump of its takes and how high it goes.
func _set_style(how: DanceStyle) -> void:
	style = how
	_skilled()
	_reach = _arm_length * how.arms_size
	var accent: float = how.accent_size * _big
	_leap_time = lerpf(LEAP_TIME.x, LEAP_TIME.y, clampf(accent - 0.3, 0.0, 1.0))
	leap_height = LEAP_GRAVITY * _leap_time * _leap_time / 8.0
	_shiver = (how.seed % 100) * 0.37


func apply(pose: CreaturePose, creature: Creature, delta: float) -> void:
	var clock: DanceClock = _clock
	if clock.frame != Engine.get_process_frames():
		clock.tick(delta)
	leap = -1.0
	_skilled()
	var star: bool = style.skill == DanceStyle.Skill.STAR
	var energy: float = maxf(clock.energy, STAR_ENERGY) if star else clock.energy
	var go: float = energy * amount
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
		* (1.0 if star else lerpf(style.lazy, 1.0, clock.alive[ear]))
		* lerpf(1.0, WALKING, creature.walk)
		* (0.5 + 0.5 * clock.open)
	)
	var beat: float = clock.beat + AHEAD * clock.beats_a_second
	var quickest: float = lerpf(CALM_QUICKEST, QUICKEST, energy) * clock.beats_a_second
	figure = style.figure_at(beat)
	var moves: Vector3i = style.figure(figure)

	_over_pulls.fill(0.0)
	if style.accent != DanceStyle.Accent.NONE:
		drive *= 1.0 - _accent(pose, creature, beat, go)
	else:
		turn = 0.0
	_groove(pose, moves.x, beat, quickest, drive, hit)
	if hands > 0 and moves.y != DanceStyle.Arms.HANG:
		_arms(pose, creature, moves.y, beat, quickest, drive, hit, delta)
	if moves.z != DanceStyle.Head.STILL:
		_head(pose, moves.z, beat, quickest, drive, hit)

	# It sings along, sinks as the filter closes, and carries itself low.
	pose.mouth += punch * style.sing * go
	pose.hips.y -= (style.crouch * drive + (1.0 - clock.open) * 0.7 * go) * _room

	for hand: int in hands:
		var over: float = _over_pulls[hand]
		if over <= 0.0:
			continue
		var to: Vector3 = _over_goals[hand]
		var pull: float = pose.hand_pulls[hand]
		if pull > 0.0:
			to = pose.hand_goals[hand].lerp(to, over)
		pose.hand_goals[hand] = to
		pose.hand_pulls[hand] = lerpf(pull, 1.0, over)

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


## What its skill makes of it (read again every frame: the style may be
## changed after it was made, by the lab or a test).
func _skilled() -> void:
	var skill: int = clampi(style.skill, 0, DanceStyle.Skill.size() - 1)
	_big = DanceStyle.SKILL_SIZE[skill]
	_crisp = DanceStyle.SKILL_CRISP[skill]
	_reaches = DanceStyle.SKILL_REACH[skill]


func _learn_sides(creature: Creature) -> void:
	_arm_sides.resize(creature.arm_count())
	for hand: int in _arm_sides.size():
		_arm_sides[hand] = creature.arm_side(hand)
	_leg_sides.resize(creature.leg_count())
	for leg: int in _leg_sides.size():
		_leg_sides[leg] = creature.leg_side(leg)
	_over_goals.resize(_arm_sides.size())
	_over_pulls.resize(_arm_sides.size())
	_over_pulls.fill(0.0)


## 1 on the beat, fading after it, as fast as the dancer is crisp. `phase` is
## how far through the go it is and `every` how many beats the go takes.
func _hit(phase: float, every: float) -> float:
	return exp(-phase * every * HIT_FADE * _crisp)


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
	var lasts: float = HOLD
	if style.accent == DanceStyle.Accent.CLAPS or style.accent == DanceStyle.Accent.HELLO:
		lasts = LONG_HOLD
	var since: float = fposmod(beat - style.accent_beat, span)
	if since >= lasts:
		return 0.0
	# Held for most of its time, then let go.
	var hold: float = minf((lasts - since) * 4.0, 1.0)
	var size: float = style.accent_size * _big * go
	var way: float = style.way
	var back: float = 0.0
	match style.accent:
		DanceStyle.Accent.DROP:
			pose.hips.y -= _room * 1.5 * hold * size
			pose.squash -= 0.22 * hold * size
			pose.nod += 0.3 * hold * size
			back = hold * 0.8
		DanceStyle.Accent.FREEZE:
			pose.roll += 0.14 * way * hold * size
			pose.nod -= 0.25 * hold * size
			_over(creature, STAR, STAR, hold * go)
			back = hold
		DanceStyle.Accent.SHIMMY:
			# Twice a beat is near where the body's own springs ring.
			var shake: float = beat * TAU * (2.0 if _clock.beats_a_second < 2.4 else 1.0)
			pose.roll += sin(shake) * 0.17 * hold * size
			pose.twist += cos(shake) * 0.3 * hold * size
			_over(creature, FLAP_OUT, FLAP_OUT, hold * go * 0.8)
			back = hold * 0.6
		DanceStyle.Accent.STRETCH:
			var up: float = exp(-since * 3.0)
			pose.squash += 0.28 * up * size
			pose.nod -= 0.35 * up * size
			_over(creature, SKY, SKY, minf(up * 1.6, 1.0) * go)
			back = up * 0.7
		DanceStyle.Accent.BOW:
			pose.pitch += 0.8 * hold * size
			pose.nod += 0.35 * hold * size
			pose.hips.z += _wide * 0.25 * hold * size
			pose.hips.y -= _room * 0.4 * hold * size
			back = hold * 0.9
		DanceStyle.Accent.PIROUETTE:
			# Round once on its feet: a whole turn is where it started.
			pose.twist += TAU * way * smoothstep(0.0, 1.0, since / lasts)
			_over(creature, SKY, SKY, hold * go * 0.6)
			back = hold * 0.5
		DanceStyle.Accent.POSE:
			pose.tilt += 0.28 * way * hold * size
			pose.nod -= 0.2 * hold * size
			pose.roll += 0.1 * way * hold * size
			pose.hips.x += _wide * 0.12 * way * hold * size
			_over(creature, HIGH, HIP, hold * go)
			back = hold
		DanceStyle.Accent.CLAPS:
			_claps(creature, _hit(fposmod(since, 1.0), 1.0), hold * go)
			pose.nod -= 0.2 * hold * size
			back = hold * 0.5
		DanceStyle.Accent.HELLO:
			var wave: Vector3 = HIGH + Vector3(0.3 * sin(since * TAU), 0.0, 0.0)
			_over(creature, wave, Vector3.ZERO, hold * go)
			pose.tilt += 0.15 * way * hold * size
			back = hold * 0.3
		DanceStyle.Accent.CALLOUT:
			pose.nod -= 0.3 * hold * size
			pose.pitch -= 0.12 * hold * size
			pose.tilt += 0.12 * way * hold * size
			_over(creature, YOU, HIP, hold * go)
			back = hold * 0.8
	return back


## An accent's hands: the leading hand (or hands) to `lead` and the others
## to `other`, given against the arm as `_put` takes them, this much. An
## `other` of zero leaves those hands to the arms' own move.
func _over(creature: Creature, lead: Vector3, other: Vector3, pull: float) -> void:
	for hand: int in _over_pulls.size():
		var leads: bool = hand % 2 == style.hand
		if not leads and other == Vector3.ZERO:
			continue
		var to: Vector3 = lead if leads else other
		to.x *= _arm_sides[hand]
		_over_goals[hand] = creature.shoulder(hand) + to * _reach
		_over_pulls[hand] = pull


## Claps over the head: the hands meet over the middle of it on each beat.
func _claps(creature: Creature, clap: float, pull: float) -> void:
	for hand: int in _over_pulls.size():
		var side: float = _arm_sides[hand]
		var from: Vector3 = creature.shoulder(hand)
		var apart: Vector3 = (
			from + Vector3(side * CLAPS_APART.x, CLAPS_APART.y, CLAPS_APART.z) * _reach
		)
		var together: Vector3 = Vector3(side * 0.03, from.y + _reach, -0.2 * _reach)
		_over_goals[hand] = apart.lerp(together, clap)
		_over_pulls[hand] = pull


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


func _groove(
	pose: CreaturePose, groove: int, beat: float, quickest: float, drive: float, hit: float
) -> void:
	var every: float = _every(style.groove_beats, quickest)
	var at: float = (beat - style.groove_late) / every
	var count: int = floori(at)
	var phase: float = at - count
	var side: float = 1.0 if posmod(count, 2) == 0 else -1.0
	var pulse: float = _hit(phase, every) * hit
	var size: float = drive * style.groove_size * _big
	var legs: int = pose.feet.size()
	match groove:
		DanceStyle.Groove.BOUNCE:
			pose.hips.y -= pulse * _room * 0.8 * size
			pose.squash -= pulse * 0.12 * size
		DanceStyle.Groove.SWAY:
			pose.hips.x += side * _wide * 0.2 * size
			pose.roll += side * 0.13 * size
			pose.hips.y -= pulse * _room * 0.3 * size
			# The foot it has just stepped off taps.
			var tap: float = sin(minf(phase * every * 2.0, 1.0) * PI) * _lift * 0.5 * size
			for leg: int in legs:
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
			for leg: int in legs:
				pose.feet[leg].y += up * 0.9
		_:
			_more_grooves(pose, groove, beat, every, at, drive, hit)


## The grooves that came with package C of iteration 9.
func _more_grooves(
	pose: CreaturePose, groove: int, beat: float, every: float, at: float, drive: float, hit: float
) -> void:
	var count: int = floori(at)
	var phase: float = at - count
	var side: float = 1.0 if posmod(count, 2) == 0 else -1.0
	var pulse: float = _hit(phase, every) * hit
	var size: float = drive * style.groove_size * _big
	var legs: int = pose.feet.size()
	match groove:
		DanceStyle.Groove.STEP:
			# Over to the new side early in the go, the other foot following.
			var x: float = lerpf(-side, side, smoothstep(0.0, 0.3, phase))
			pose.hips.x += x * _wide * 0.22 * size
			pose.hips.y -= pulse * _room * 0.55 * size
			pose.roll += x * 0.07 * size
			pose.twist += x * 0.1 * size
			var trail: float = sin(clampf((phase - 0.05) / 0.55, 0.0, 1.0) * PI)
			for leg: int in legs:
				if _leg_sides[leg] * side < 0.0:
					pose.feet[leg].y += trail * _lift * 0.6 * size
		DanceStyle.Groove.SHRUG:
			# A shoulder up on the beat: the body leans away from it.
			pose.squash += pulse * 0.1 * size
			pose.roll -= side * pulse * 0.09 * size
			for hand: int in pose.hands.size():
				var raised: float = 1.4 if _arm_sides[hand] * side > 0.0 else 0.5
				pose.hands[hand].y += pulse * 0.16 * _reach * raised * size
		DanceStyle.Groove.JACK:
			# The chest forward and the hips back on the beat.
			var push: float = pulse - 0.3
			pose.pitch += push * 0.32 * size
			pose.hips.z += push * _wide * 0.3 * size
			pose.hips.y -= pulse * _room * 0.45 * size
		DanceStyle.Groove.RUN:
			if legs > 0:
				pose.feet[posmod(count, legs)].y += sin(phase * PI) * _lift * 1.2 * size
			pose.hips.y -= pulse * _room * 0.55 * size
			pose.pitch += (pulse * 0.12 - 0.08) * size
		DanceStyle.Groove.SHUFFLE:
			pose.twist += side * 0.32 * size
			var half: float = at * 2.0
			var flick: int = floori(half)
			var flicked: float = half - flick
			if legs > 0:
				pose.feet[posmod(flick, legs)].y += sin(flicked * PI) * _lift * 0.55 * size
			pose.hips.y -= _hit(flicked, every * 0.5) * hit * _room * 0.35 * size
		DanceStyle.Groove.JELLY:
			# Seconds since the hit, so that it wobbles as jelly does.
			var since: float = phase * every / maxf(_clock.beats_a_second, 0.1)
			var ring: float = exp(-since * JELLY_SETTLE) * hit
			pose.squash += sin(since * TAU * JELLY_RATE) * ring * 0.17 * size
			pose.roll += sin(since * TAU * JELLY_RATE * 0.66) * ring * 0.14 * side * size
			pose.pitch += cos(since * TAU * JELLY_RATE * 0.66) * ring * 0.08 * size
			pose.hips.y -= pulse * _room * 0.3 * size
		DanceStyle.Groove.TICK:
			pose.roll += side * (0.26 + 0.06 * pulse) * size
			pose.hips.x -= side * _wide * 0.1 * size
			pose.squash -= pulse * 0.05 * size
		DanceStyle.Groove.MELT:
			# Down all through the bar, and up again on its line.
			var bar: float = (
				fposmod(beat - style.groove_late, DanceClock.BEATS_A_BAR) / DanceClock.BEATS_A_BAR
			)
			var melt: float = smoothstep(0.0, 1.0, bar)
			var pop: float = _hit(bar, DanceClock.BEATS_A_BAR) * hit
			pose.hips.y += (pop * _hop * 0.5 - melt * _room * 1.3) * size
			pose.squash += (pop * 0.2 - melt * 0.24) * size
		DanceStyle.Groove.WIND:
			# A notch round on beats two, three and four; let go on one.
			var into: float = fposmod(beat - style.groove_late, DanceClock.BEATS_A_BAR)
			var notches: float = 3.0 * (1.0 - smoothstep(0.0, 0.2, into))
			if into >= 1.0:
				notches = floorf(into) - 1.0 + smoothstep(0.0, 0.12, into - floorf(into))
			pose.twist += notches * NOTCH * style.way * size
			pose.hips.y -= pulse * _room * 0.3 * size
		DanceStyle.Groove.BODYROLL:
			# The hips forward on the beat, the chest a moment later, the head
			# after it: a wave going up the body, once a go.
			var wave: float = phase * TAU
			pose.hips.z -= sin(wave) * _wide * 0.28 * size
			pose.pitch += sin(wave - 1.1) * 0.24 * size
			pose.nod += sin(wave - 2.2) * 0.3 * size
			pose.hips.y -= pulse * _room * 0.35 * size


func _arms(
	pose: CreaturePose,
	creature: Creature,
	arms: int,
	beat: float,
	quickest: float,
	drive: float,
	hit: float,
	delta: float
) -> void:
	var every: float = _every(style.arms_beats, quickest)
	var at: float = (beat - style.arms_late) / every
	if arms == DanceStyle.Arms.CLAP:
		# A clap is on the second and fourth beats, whatever else it does.
		every = _every(2.0, quickest)
		at = (beat - 1.0) / every
	var count: int = floori(at)
	var phase: float = at - count
	var pulse: float = _hit(phase, every)
	# A half-hearted dancer does not get its hands all the way there.
	var pull: float = clampf(drive * 1.6, 0.0, 1.0) * _reaches
	var hands: int = pose.hands.size()
	match arms:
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
		_:
			_more_arms(pose, creature, arms, at, every, pull, hit)


## The arm moves that came with package C of iteration 9.
func _more_arms(
	pose: CreaturePose,
	creature: Creature,
	arms: int,
	at: float,
	every: float,
	pull: float,
	hit: float
) -> void:
	var count: int = floori(at)
	var phase: float = at - count
	var pulse: float = _hit(phase, every)
	var hands: int = pose.hands.size()
	var lead: int = style.hand
	match arms:
		DanceStyle.Arms.SWING:
			# Both fists to one side and then the other, over two goes.
			var swing: float = sin(at * PI)
			for hand: int in hands:
				var x: float = 0.28 + swing * 0.28 * _arm_sides[hand]
				_put(pose, creature, hand, Vector3(x, -0.2 + pulse * 0.1, -0.45), pull)
		DanceStyle.Arms.PUNCH:
			for hand: int in hands:
				var punching: bool = posmod(count + hand + hand / 2, 2) == 0
				var to: Vector3 = GUARD.lerp(JAB, pulse * hit) if punching else GUARD
				_put(pose, creature, hand, to, pull)
		DanceStyle.Arms.FISH:
			var fish: Vector3 = FISH[posmod(count, 4)] * (1.0 + 0.06 * pulse)
			for hand: int in hands:
				var lower: Vector3 = Vector3(0.0, -0.35, 0.0) if hand >= 2 else Vector3.ZERO
				_put(pose, creature, hand, fish + lower, pull)
		DanceStyle.Arms.VOGUE:
			for hand: int in hands:
				var frame: int = posmod(count + (hand % 2) * 2 + hand / 2, 4)
				_put(pose, creature, hand, VOGUE[frame], pull)
		DanceStyle.Arms.SPRINKLER:
			# Six ticks across over three goes, then a sweep back.
			var cycle: float = fposmod(at, 4.0)
			var angle: float = lerpf(-0.5, 1.0, floorf(cycle * 2.0) / 5.0)
			if cycle >= 3.0:
				angle = lerpf(1.0, -0.5, smoothstep(3.0, 3.5, cycle))
			var aim: Vector3 = Vector3(sin(angle), 0.3, -cos(angle)) * 0.95
			for hand: int in hands:
				_put(pose, creature, hand, aim if hand % 2 == lead else BEHIND_HEAD, pull)
		DanceStyle.Arms.MOWER:
			var cord: Vector3 = CORD_LOW.lerp(CORD_HIGH, pulse * hit)
			for hand: int in hands:
				_put(pose, creature, hand, cord if hand % 2 == lead else HANDLE, pull)
		DanceStyle.Arms.RIPPLE:
			# A wave along the arms every two goes, from one side to the other.
			for hand: int in hands:
				var late: float = (
					(0.5 + 0.5 * _arm_sides[hand] * style.way) * 0.25 + (hand >> 1) * 0.1
				)
				var wave: float = sin((at * 0.5 - late) * TAU)
				_put(pose, creature, hand, Vector3(0.95, 0.3 + wave * 0.35, -0.1), pull)
		DanceStyle.Arms.WINDMILL:
			# Half a turn a go, most of it just after the beat.
			var turns: float = (count + smoothstep(0.0, 0.7, phase)) * 0.5
			for hand: int in hands:
				var round: float = (turns + (hand % 2) * 0.5 + (hand >> 1) * 0.25) * TAU * style.way
				_put(pose, creature, hand, Vector3(0.6, cos(round) * 0.8, sin(round) * 0.8), pull)
		DanceStyle.Arms.FLAIL:
			var thrown: int = floori(at * 2.0)
			var steps: int = style.poses.size()
			for hand: int in hands:
				var step: int = posmod(thrown + hand * 3, steps)
				var where: int = style.poses[step] + 4 * (style.poses[(step + 5) % steps] & 1)
				_put(pose, creature, hand, FLAIL[where], pull)
		DanceStyle.Arms.CONDUCT:
			var beating: Vector3 = BATON[posmod(count, 4)] + Vector3(0.0, -0.1 * pulse, 0.0)
			for hand: int in hands:
				_put(pose, creature, hand, beating if hand % 2 == lead else CHEST, pull)
		DanceStyle.Arms.HYPE:
			# Fists up on the beat; every other go the leading hand points out.
			var pumped: Vector3 = HYPE_LOW.lerp(HYPE_HIGH, pulse * hit)
			for hand: int in hands:
				var out: bool = hand % 2 == lead and posmod(count, 2) == 1
				_put(pose, creature, hand, HYPE_OUT * (1.0 + 0.1 * pulse) if out else pumped, pull)
		DanceStyle.Arms.GUITAR:
			# Down across the strings on the beat; up the neck and back over
			# two goes.
			var strum: Vector3 = STRUM_UP.lerp(STRUM_DOWN, pulse * hit)
			var neck: Vector3 = NECK + Vector3(-0.2 * absf(sin(at * PI * 0.5)), 0.0, 0.0)
			for hand: int in hands:
				_put(pose, creature, hand, strum if hand % 2 == lead else neck, pull)


func _head(
	pose: CreaturePose, head: int, beat: float, quickest: float, drive: float, hit: float
) -> void:
	var every: float = _every(style.head_beats, quickest)
	var at: float = (beat - style.head_late) / every
	var count: int = floori(at)
	var phase: float = at - count
	var side: float = 1.0 if posmod(count, 2) == 0 else -1.0
	var size: float = drive * style.head_size * _big
	match head:
		DanceStyle.Head.NOD:
			pose.nod += _hit(phase, every) * hit * 0.4 * size
		DanceStyle.Head.BANG:
			var down: float = _hit(phase, every) * hit
			pose.nod += down * 0.8 * size
			pose.pitch += down * 0.14 * size
		DanceStyle.Head.TILT:
			pose.tilt += 0.32 * side * size
		DanceStyle.Head.LOOK:
			pose.turn += 0.65 * side * size
		DanceStyle.Head.UP:
			pose.nod -= _hit(phase, every) * hit * 0.35 * size
		DanceStyle.Head.WAG:
			pose.turn += sin(phase * TAU) * 0.3 * size
		DanceStyle.Head.CIRCLE:
			var round: float = at * PI * style.way
			pose.nod += cos(round) * 0.22 * size
			pose.tilt += sin(round) * 0.22 * size
		DanceStyle.Head.OWL:
			# Round to one side for a go, ahead for a go, round to the other.
			var looks: int = posmod(count, 4)
			var round: float = 0.0 if looks % 2 == 0 else (1.0 if looks == 1 else -1.0)
			pose.turn += round * 1.5 * style.way * size
		DanceStyle.Head.BOBBLE:
			var since: float = phase * every / maxf(_clock.beats_a_second, 0.1)
			var ring: float = exp(-since * 3.5) * hit
			pose.tilt += sin(since * TAU * BOBBLE_RATE) * ring * 0.35 * side * size
			pose.nod += sin(since * TAU * BOBBLE_RATE * 1.2 + 1.0) * ring * 0.2 * size


## Send a hand to a place given against its arm, from its shoulder, as for
## a right arm.
func _put(pose: CreaturePose, creature: Creature, hand: int, to: Vector3, pull: float) -> void:
	to.x *= _arm_sides[hand]
	pose.hand_goals[hand] = creature.shoulder(hand) + to * _reach
	pose.hand_pulls[hand] = pull
