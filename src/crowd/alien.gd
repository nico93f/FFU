class_name Alien
extends Creature
## A guest: a random `Creature` with a dance of its own, both from one seed,
## and a spot on the floor that is its own.
##
## It dances while the music plays (`Dance`, from its `DanceStyle`), jumps
## and turns when its dance says so, stands about and shuffles when the music
## stops, steps out of the way of whoever comes near, and goes back to its
## spot afterwards. Where it looks is its `gaze`'s: the stand, its friends,
## the lights, and glances at the player, never a stare.
##
## It does not run itself. Whoever owns it (the `Crowd`) calls `update` as
## often as it deserves: every frame when it is near, less when it is far
## away or out of sight. On its own, in a test or the line-up, call
## `update(delta)` every frame.
##
## It has no physics body of its own: the crowd lends one (`AlienBody`) to
## the aliens that are near enough to something to need it. While it dances
## that body is a pillar that stands where it stands. When something happens
## to it, the body is let go and the alien goes where its body goes
## (`Mode.LOOSE`): knocked over by a thrown chair (`knock`), thrown by the
## player (`picked_up`, `let_loose`), or adrift while the world is weightless
## (`lift`, `come_down`). When the body has come to rest it lies there a
## moment, gets up (`Mode.RISING`), walks back to its spot and dances on.
## Lighter knocks leave it on its feet: a `flinch`, or flat for a moment
## under something that landed on its head (`flatten`).
##
## Getting up somewhere higher than its spot (on a stand it was thrown onto)
## it walks home over whatever it is on, as `ground` says that is, and drops
## off the edge.

## Whose it is to move: its own (it stands on its spot, steps aside, walks
## back), its body's (it tumbles, lies or floats as a rigid body), the
## player's (carried), or getting up from where its body came to rest.
enum Mode { OWN, LOOSE, HELD, RISING }

## How close someone has to be for it to notice them (and perhaps glance at
## them, `Gaze`), and how far from its own edge it likes them to stay.
const LOOKS_WITHIN: float = 3.6
## How high the face of whoever it looks at is.
const EYE_LEVEL: float = 1.15
const SPACE: float = 0.62
## How far it will go out of someone's way, how fast it goes, and how long
## after they have gone, and how fast, it comes back.
const ASIDE_FURTHEST: float = 1.2
const ASIDE_SPEED: float = 3.0
const BACK_AFTER: float = 0.7
const BACK_SPEED: float = 1.1
## With the music stopped: how far it wanders from its spot, how far it
## turns, how fast it goes and how long it stays.
const SHUFFLE_REACH: float = 0.3
const SHUFFLE_TURN: float = 0.7
const SHUFFLE_SPEED: float = 0.5
const SHUFFLE_EVERY: Vector2 = Vector2(2.5, 8.0)
## When the music stops it looks at where it came from (`stage`), after this
## long and for this long.
const WONDER_AFTER: Vector2 = Vector2(0.2, 1.4)
const WONDER_FOR: Vector2 = Vector2(1.5, 3.5)
const TURN_SPEED: float = 9.0
const FADE_SPEED: float = 5.0
## How fast it hurries back to its spot after it has been knocked or thrown
## away from it, and how near the spot it stops hurrying.
const RETURN_SPEED: float = 2.3
const RETURNED: float = 0.06
## Walking home over a floor that is not flat: how fast it falls off an edge
## (it speeds up as it falls), and how fast it gets up onto a higher one
## (a hop: up onto a star's platform in its way, iteration 9's package D),
## which it does as its edge gets there, this far ahead of it.
const FALL: float = 9.8
const CLIMB: float = 12.0
const CLIMB_AHEAD: float = 0.15
## What it weighs for its size (kilograms a cubic metre of the pill around
## it: a guest is mostly air), and the lightest and heaviest there are.
const DENSITY: float = 35.0
const WEIGHT: Vector2 = Vector2(2.5, 28.0)
## A loose body counts as at rest below these speeds (metres and radians a
## second), and is got up from after this long whatever it is doing.
const REST_SPEED: float = 0.3
const REST_SPIN: float = 1.2
const LOOSE_LONGEST: float = 9.0
## How long it lies there before it gets up: after the lightest and the
## hardest knock.
const LIE_FOR: Vector2 = Vector2(0.6, 1.9)
## Once up, it is not knocked over again for this long, whatever hits it: a
## packed crowd would otherwise go on falling over each other for ever.
const STEADY_FOR: float = 4.0
## Getting up: how long it takes, and how high it hops, against its height.
const RISE_TIME: float = 0.3
const RISE_HOP: float = 0.3
## How long it stays flat under something that landed on its head, and how
## much of its height is left meanwhile.
const FLAT_FOR: Vector2 = Vector2(0.8, 1.7)
const FLAT: float = 0.42
## How much brighter it shines while the player's hands are about to take
## it.
const EYED_GLOW: float = 1.1
## How long something has to lean on it before it steps away from it, and
## how far it steps.
const BOTHERED_AFTER: float = 1.2
const BOTHERED_STEP: float = 0.5


## What happens to its body when things happen to it, on top of its dance:
## a flinch, lying flat, limp while it tumbles, wriggling in the player's
## hands, shrinking from them. `Alien` writes the numbers.
class Reaction:
	extends CreatureMotion
	## Seconds since it flinched, or below zero; how hard; and where what hit
	## it came from, in its own space.
	var flinch: float = -1.0
	var flinch_size: float = 0.0
	var flinch_from: Vector3 = Vector3.FORWARD
	## 0 to 1: squashed flat, knocked silly, held and wriggling, about to be
	## grabbed.
	var flat: float = 0.0
	var limp: float = 0.0
	var wriggle: float = 0.0
	var wary: float = 0.0
	## Where each of those is going.
	var flat_goal: float = 0.0
	var limp_goal: float = 0.0
	var wriggle_goal: float = 0.0
	var wary_goal: float = 0.0
	var _time: float = 0.0

	func idle() -> bool:
		return (
			flinch < 0.0
			and flat + limp + wriggle + wary <= 0.0
			and flat_goal + limp_goal + wriggle_goal + wary_goal <= 0.0
		)

	func apply(pose: CreaturePose, creature: Creature, delta: float) -> void:
		_time += delta
		# Down at once, up with a pop: the creature's own springs overshoot.
		flat = move_toward(flat, flat_goal, delta * (14.0 if flat_goal > flat else 9.0))
		limp = move_toward(limp, limp_goal, delta * 8.0)
		wriggle = move_toward(wriggle, wriggle_goal, delta * 6.0)
		wary = move_toward(wary, wary_goal, delta * 7.0)
		var reach: float = creature.recipe.arm_length
		if flinch >= 0.0:
			flinch += delta
			var jolt: float = exp(-flinch * 6.0) * flinch_size
			# Away from what hit it, arms up, eyes shut for the blow.
			pose.pitch += flinch_from.z * 0.55 * jolt
			pose.roll -= flinch_from.x * 0.55 * jolt
			pose.squash -= 0.22 * jolt
			pose.mouth += jolt
			if flinch < 0.22:
				pose.lids = maxf(pose.lids, 1.0)
			for hand: int in pose.hands.size():
				pose.hand_pulls[hand] *= 1.0 - minf(jolt * 1.5, 1.0)
				pose.hands[hand] += (
					Vector3(creature.arm_side(hand) * 0.3, 0.75, 0.1) * (reach * jolt)
				)
			if flinch > 0.9:
				flinch = -1.0
		if flat > 0.0:
			pose.squash -= (1.0 - FLAT) * flat
			pose.hips.y -= creature.recipe.hip_height() * 0.75 * flat
			pose.lids = maxf(pose.lids, flat)
			pose.mouth += 0.6 * flat
			for hand: int in pose.hands.size():
				pose.hand_pulls[hand] *= 1.0 - flat
				pose.hands[hand] += (
					Vector3(creature.arm_side(hand) * 0.7, -0.2, 0.0) * (reach * flat)
				)
		if limp > 0.0:
			pose.lids = maxf(pose.lids, 0.8 * limp)
			pose.mouth += 0.7 * limp
		if wriggle > 0.0:
			# Legs kicking, the body twisting against the hands that hold it,
			# the head looking for a way out.
			var fast: float = _time * 11.0
			pose.twist += sin(fast * 0.8) * 0.45 * wriggle
			pose.roll += sin(fast * 0.6 + 1.0) * 0.14 * wriggle
			pose.turn += sin(_time * 2.6) * 0.8 * wriggle
			pose.nod += sin(_time * 3.7) * 0.25 * wriggle
			pose.mouth += 0.5 * wriggle
			var leg_length: float = creature.recipe.leg_length
			for leg: int in pose.feet.size():
				pose.feet[leg] += (
					Vector3(0.0, 0.25 * absf(sin(fast + leg * PI)), 0.5 * sin(fast + leg * PI))
					* (leg_length * wriggle)
				)
		if wary > 0.0:
			pose.pitch -= 0.22 * wary
			pose.squash -= 0.07 * wary
			for hand: int in pose.hands.size():
				pose.hand_pulls[hand] *= 1.0 - wary
				pose.hands[hand] += (
					Vector3(creature.arm_side(hand) * 0.15, 0.7, -0.35) * (reach * wary)
				)


var style: DanceStyle
var dance: Dance
## Where its eyes go (`Gaze`): read `gaze.on_player` to know whether they are
## on the player right now.
var gaze: Gaze
## Its spot, and which way it faces there.
var home: Vector3
var home_yaw: float = 0.0
## Where the music comes from, if anywhere: it looks there when it stops.
var stage: Vector3 = Vector3.INF
## How far it may step from its spot to get out of somebody's way: no
## further than `ASIDE_FURTHEST`, and less if something it may not go into
## (a wall, a stand) is near. Its crowd says.
var elbow: float = ASIDE_FURTHEST
## How high the floor is at a point (x and z in the space it stands in), if
## it is not flat: a function of the two. Its crowd says.
var ground: Callable = Callable()
## How wide and how tall it is, for whatever must not walk or look through
## it.
var radius: float
var tall: float
## What it weighs, in kilograms, and what the hints call it.
var weight: float
var title: String = "alien"
## Whose it is to move right now.
var mode: Mode = Mode.OWN
## Up in the air while the world is weightless, with a body or (too many of
## them for that) without; and how high its middle floats.
var floating: bool = false
var float_at: float = 0.0
## On its way down from there.
var landing: bool = false
## Seconds it will stay squashed flat under what landed on its head; 0 if it
## is not.
var flat_for: float = 0.0
## Floating without a body: how fast it is rising. A push adds to it.
var adrift_speed: float = 0.0
## It has just popped up from being flat: whatever lies on it is to be
## thrown off. The crowd does that, and clears this.
var popped: bool = false
## The player's hands are about to take it: it shines, and shrinks from
## them.
var eyed: bool = false:
	set = _set_eyed
## For the crowd: nothing is happening to it, so it may be danced by the
## graphics card instead of by its own nodes (`FarCrowd`): its own to move,
## on its spot and on its feet, out of nobody's way, nothing to react to,
## and no star.
var calm: bool:
	get = _is_calm
## A star on a star spot (iteration 9, package D: `StarSpots`, which sets
## this): the style it dances up there (`DanceStyle.showing_off`, or
## `taking_it_easy`), or null for its own. A star is never calm, so it stays
## built and run as itself whatever the camera does.
var star: DanceStyle = null:
	set = _set_star

## For the crowd: how long since it was last updated and how often it is to
## be, whether someone is near enough to be noticed, and the body it has
## been lent.
var waited: float = 0.0
var interval: float = 0.0
var aware: bool = false
var body: AlienBody = null
## For the crowd: until when it keeps a body it was lent because something
## was flying about near it, when it may next be struck, and how long
## something has been leaning on it. In the crowd's seconds.
var wanted_until: float = 0.0
var struck_until: float = 0.0
var bothered: float = 0.0
## Seconds left in which it cannot be knocked over again, only shoved: it
## has just got up (`STEADY_FOR`).
var steady: float = 0.0
## For the crowd: it was knocked over by another guest, not by a thing.
var bowled: bool = false
## For the crowd: the square of the floor it is filed under.
var square: Vector2i = Vector2i.ZERO
var filed: bool = false

var _offset: Vector3
var _rest: Vector3
var _avoid: Vector3
var _crowded: float = 100.0
var _lift: float = 0.0
var _yaw: float = 0.0
var _facing: float = 0.0
var _turned: float = 0.0
var _idle_turn: float = 0.0
var _idle_in: float = 0.0
var _was_playing: bool = true
var _wonder_in: float = -1.0
var _fade: float = 1.0
var _fade_goal: float = 1.0
var _react: Reaction = Reaction.new()
var _reacting: bool = false
## Hurrying back to its spot from wherever it got up.
var _returning: bool = false
## Loose: how long it has been, how long it has lain still, and how long it
## is to lie before it gets up.
var _loose_for: float = 0.0
var _down_for: float = 0.0
var _lie_for: float = 1.0
## Getting up: from where, to where, and how far through.
var _rise_from: Transform3D
var _rise_to: Transform3D
var _rise: float = 0.0
## Floating without a body: how high it is and how fast it is rising.
var _adrift: float = 0.0
## How fast it is falling off an edge on its way home.
var _falling: float = 0.0
## While its pose is held (`_advance_on_steps`): the step of the clock it
## last snapped on, and how long it has held since.
var _pose_step: int = -1
var _pose_waited: float = 0.0


## With `design` (an alien from the lab, see `AlienFiles.make`) it takes that
## body and dance; without, the kit's own for `from_seed`, dressed by the
## odds of where it is (`dress`: the plain ones if none are given), dancing
## within the limits of where it is (`moves`: the usual ones if none are
## given; the lobby's guests stand still, `DanceRanges.still`).
func _init(
	from_seed: int, design: AlienDesign = null, dress: ItemRanges = null, moves: DanceRanges = null
) -> void:
	super(design.recipe() if design != null else CreatureMaker.random(from_seed, null, dress))
	self_driven = false
	style = design.style() if design != null else DanceStyle.random(from_seed, moves)
	dance = Dance.new(style, recipe)
	add_motion(dance)
	gaze = Gaze.new(from_seed)
	add_motion(gaze)
	var widest: float = 0.0
	for segment: CreatureRecipe.Segment in recipe.segments:
		widest = maxf(widest, maxf(segment.size.x, segment.size.z))
	_dress()
	radius = clampf(widest * 0.42, 0.16, 0.42)
	tall = recipe.height()
	weight = clampf(PI * radius * radius * tall * DENSITY, WEIGHT.x, WEIGHT.y)
	_idle_in = _rng.randf_range(SHUFFLE_EVERY.x, SHUFFLE_EVERY.y)


## Put it on its spot, facing `yaw`. Given `coming_from` (a point in the
## space it stands in), it drops in from there instead, the right way up, and
## makes its own way to the spot: as a body if it has one (it lands on its
## feet and walks), and if not by coming down and walking all the same.
func place(at: Vector3, yaw: float, coming_from: Vector3 = Vector3.INF) -> void:
	home = at
	home_yaw = yaw
	_yaw = yaw
	_facing = yaw
	_offset = Vector3.ZERO
	_rest = Vector3.ZERO
	_avoid = Vector3.ZERO
	_crowded = 100.0
	_returning = false
	_adrift = 0.0
	adrift_speed = 0.0
	flat_for = 0.0
	steady = 0.0
	mode = Mode.OWN
	floating = false
	landing = false
	airborne = false
	dance.amount = 1.0
	_react.flat_goal = 0.0
	_react.limp_goal = 0.0
	_react.wriggle_goal = 0.0
	gaze.calm_down()
	look_around()
	position = at
	rotation = Vector3(0.0, yaw, 0.0)
	if body != null:
		if body.held:
			body.let_go()
		body.lie_low(false)
		body.stand(body_place())
	settle()
	if coming_from != Vector3.INF:
		_drop_in(coming_from)


## Someone is near, at `who` and moving at `moving`, both in the space the
## alien stands in (its parent's): perhaps a glance at them (`Gaze.saw`), and
## a step aside if they are too close, with a longer look perhaps.
func notice(who: Vector3, moving: Vector3) -> void:
	var to: Vector3 = position - who
	to.y = 0.0
	var gap: float = to.length()
	gaze.saw(self, who, moving)
	var space: float = radius + SPACE
	if gap >= space:
		return
	var away: Vector3 = to / gap if gap > 0.01 else Vector3(sin(_yaw), 0.0, cos(_yaw))
	var pace: float = Vector2(moving.x, moving.z).length()
	if pace > 0.5:
		# Out of their path, not along it ahead of them.
		var heading: Vector3 = Vector3(moving.x, 0.0, moving.z) / pace
		var beside: Vector3 = away - heading * away.dot(heading)
		if beside.length() < 0.15:
			beside = heading.cross(Vector3.UP) * style.way
		away = (away * 0.35 + beside.normalized() * 0.65).normalized()
	_avoid = _aside(_offset + away * (space - gap + 0.25))
	if _crowded >= BACK_AFTER and mode == Mode.OWN:
		gaze.bumped()
	_crowded = 0.0


## Nobody is near any more.
func forget() -> void:
	gaze.lost()


## How much of it is to be there: the crowd makes it see-through when it
## stands between the camera and the player.
func fade_to(amount: float) -> void:
	_fade_goal = amount


## How much of it is there right now, 0 to 1.
func faded() -> float:
	return _fade


## How far it is from its spot right now, across the floor.
func strayed() -> float:
	return Vector2(position.x - home.x, position.z - home.z).length()


## Where its body stands while it is its own to move: where it stands, on
## the floor (a jump does not take the pillar with it).
func body_place() -> Transform3D:
	if mode == Mode.RISING:
		return _rise_to
	return Transform3D(
		Basis(Vector3.UP, _facing), Vector3(position.x, home.y + _offset.y, position.z)
	)


## On its feet and its own to move: dancing, stepping aside, walking back.
func on_its_feet() -> bool:
	return mode == Mode.OWN and not floating and _adrift <= 0.0


## Whether it has to keep the body it was lent whatever else: it is a rigid
## body, or flat under something that sits on that body.
func needs_body() -> bool:
	return mode != Mode.OWN or flat_for > 0.0 or _returning


## Back on its own spot and dancing, with nothing going on.
func at_home() -> bool:
	return on_its_feet() and not _returning and strayed() < 0.05 and flat_for <= 0.0


# --- what happens to it ---


## Something hit it, from `from` (a direction in the space it stands in),
## not hard enough to knock it over: it jolts away from the blow, and steps
## `shove` metres away from it. `size` is 0 to 1.
func flinch(from: Vector3, size: float, shove: float = 0.0) -> void:
	_reacting = true
	_react.flinch = 0.0
	_react.flinch_size = clampf(size, 0.0, 1.0)
	_react.flinch_from = transform.basis.inverse() * from
	if not _has_motion(_react):
		add_motion(_react)
	if mode == Mode.OWN:
		gaze.jolted(position + from.normalized() * 1.5 + Vector3(0.0, EYE_LEVEL, 0.0))
	if shove > 0.0 and mode == Mode.OWN:
		make_room(from, shove)


## Step away from something that is `from` it (a direction), as it does from
## the player.
func make_room(from: Vector3, how_far: float) -> void:
	var away: Vector3 = Vector3(-from.x, 0.0, -from.z)
	if away.length() < 0.05:
		away = Vector3(sin(_yaw), 0.0, cos(_yaw))
	_avoid = _aside(_offset + away.normalized() * how_far)
	_crowded = 0.0
	bothered = 0.0


## Where it goes to get out of the way: towards `wanted`, an offset from its
## spot, but no further than its elbow room allows. On the level it stands on.
func _aside(wanted: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(wanted.x, 0.0, wanted.z).limit_length(elbow)
	return Vector3(flat.x, _offset.y, flat.z)


## Something landed on its head: it is squashed flat for a moment (the
## longer the harder it was hit, `size` 0 to 1), and then pops up again.
func flatten(size: float) -> void:
	_reacting = true
	_react.flat_goal = 1.0
	flat_for = lerpf(FLAT_FOR.x, FLAT_FOR.y, clampf(size, 0.0, 1.0))
	if not _has_motion(_react):
		add_motion(_react)
	if body != null:
		body.lie_low(true)


## Knocked off its feet: its body is let go with that speed and that spin,
## and it goes where the body goes until the body has come to rest and it
## has lain there for `daze` (0 to 1: the shortest to the longest time).
## Needs a body.
func knock(speed: Vector3, spin: Vector3, daze: float = 0.5) -> void:
	if body == null or mode == Mode.HELD:
		return
	_let_body_go(speed, spin)
	bowled = false
	_lie_for = lerpf(LIE_FOR.x, LIE_FOR.y, clampf(daze, 0.0, 1.0)) + _rng.randf_range(0.0, 0.3)
	dance.amount = 0.0
	_react.limp_goal = 1.0


## The player's hands have taken its body: it is carried, and does not like
## it.
func picked_up() -> void:
	mode = Mode.HELD
	floating = false
	landing = false
	airborne = true
	_returning = false
	flat_for = 0.0
	_react.flat_goal = 0.0
	_react.limp_goal = 0.0
	_react.wriggle_goal = 1.0
	_react.wary_goal = 0.0
	_reacting = true
	if not _has_motion(_react):
		add_motion(_react)
	body.lie_low(false)
	# It goes on with its dance up there, arms and all.
	dance.amount = 1.0
	look_around()


## The hands have let go of it, with whatever speed they gave its body.
## `adrift` if the world is weightless: it floats off instead of falling.
func let_loose(adrift: bool = false, height: float = 0.0) -> void:
	if mode != Mode.HELD:
		return
	mode = Mode.LOOSE
	_loose_for = 0.0
	_down_for = 0.0
	_react.wriggle_goal = 0.0
	if adrift:
		floating = true
		float_at = height
		return
	_lie_for = _rng.randf_range(LIE_FOR.x, lerpf(LIE_FOR.x, LIE_FOR.y, 0.5))
	dance.amount = 0.0
	_react.limp_goal = 1.0


## The world has lost its weight: leave the floor at `speed`, turning at
## `spin`, and float with the middle of it `height` up. With a body it
## drifts and bumps as a real one; without, it goes up and down on its spot.
func lift(height: float, speed: Vector3, spin: Vector3) -> void:
	if mode == Mode.HELD:
		return
	floating = true
	landing = false
	float_at = height
	_returning = false
	flat_for = 0.0
	_react.flat_goal = 0.0
	_react.limp_goal = 0.0
	dance.amount = 1.0
	if body != null:
		body.lie_low(false)
		if mode != Mode.LOOSE:
			_let_body_go(speed, spin)
		else:
			body.sleeping = false
			body.linear_velocity += speed
	else:
		mode = Mode.OWN
		_adrift = maxf(_adrift, 0.001)
		adrift_speed = speed.y


## Weight is coming back: come down, land, and carry on.
func come_down() -> void:
	if not floating:
		return
	floating = false
	landing = true
	_loose_for = 0.0
	_down_for = 0.0
	_lie_for = _rng.randf_range(0.5, 1.1)


## Dropping in from `at` (see `place`).
func _drop_in(at: Vector3) -> void:
	position = at
	if body != null:
		_let_body_go(Vector3.ZERO, Vector3.ZERO)
		# Like coming down from the low-gravity moment: kept upright, and up
		# on its feet the moment it lands on them.
		landing = true
		_lie_for = 0.4
		return
	# No body: on its way to its spot from up there, as if it had got up
	# there; it comes down off whatever it is over as it goes.
	_offset = at - home
	_avoid = _offset
	_crowded = BACK_AFTER
	_returning = true
	settle()


## It takes the crowd's glow on top of its own: one number for everybody
## (the shader global `crowd_glow`), which the crowd sets once a frame. Each
## time it is built; and its eyes start calmly (it may have come near from
## the far crowd, whose eyes went where they pleased).
func _dress() -> void:
	if gaze != null:
		gaze.calm_down()
		look_around()
	for part: GeometryInstance3D in _glowing:
		part.set_instance_shader_parameter(CreatureParts.SHINE, 1.0)
	if eyed:
		set_glow(recipe.glow + EYED_GLOW)


func _set_star(how: DanceStyle) -> void:
	star = how
	dance.style = how if how != null else style


func _is_calm() -> bool:
	return (
		mode == Mode.OWN
		and star == null
		and not (floating or landing or _returning or _reacting or eyed)
		and _adrift <= 0.0
		and flat_for <= 0.0
		and _crowded >= BACK_AFTER
		and _offset.y == 0.0
		and Vector2(_offset.x, _offset.z).length() <= SHUFFLE_REACH * 1.5
	)


func _set_eyed(on: bool) -> void:
	eyed = on
	set_glow(recipe.glow + (EYED_GLOW if on else 0.0))
	_react.wary_goal = 1.0 if on and mode == Mode.OWN else 0.0
	if on:
		_reacting = true
		if not _has_motion(_react):
			add_motion(_react)


func _let_body_go(speed: Vector3, spin: Vector3) -> void:
	var from: Transform3D = Transform3D(Basis(Vector3.UP, _facing), position)
	if mode == Mode.LOOSE:
		from = body.transform
	mode = Mode.LOOSE
	_loose_for = 0.0
	_down_for = 0.0
	_returning = false
	airborne = true
	look_around()
	_reacting = true
	if not _has_motion(_react):
		add_motion(_react)
	body.tumble(from, speed, spin)


func _has_motion(motion: CreatureMotion) -> bool:
	return _motions.has(motion)


## Whether it is off the floor in a jump.
func leaping() -> bool:
	return _lift > 0.0


## Move it on by `delta` seconds: where it stands, its jumps and turns, and
## then the body.
func update(delta: float) -> void:
	delta = minf(delta, 0.25)
	match mode:
		Mode.LOOSE, Mode.HELD:
			_follow_body(delta)
		Mode.RISING:
			_get_up(delta)
		_:
			_stand(delta)

	if _fade != _fade_goal:
		_fade = move_toward(_fade, _fade_goal, FADE_SPEED * delta)
		# Below 1 the shaders draw it full of holes, and what is behind it
		# shows through.
		fade = _fade
	if DanceClock.now().hold > 0.0:
		_advance_on_steps(delta)
	else:
		advance(delta)
	if _reacting and mode == Mode.OWN and _react.idle():
		_reacting = false
		remove_motion(_react)


## The god mode's glitch "bodies on a few frames" (`Glitches`): while the
## dances' clock holds its beat (`DanceClock.hold`), the body holds its pose
## too, and when the beat moves on it snaps to the new one: its springs take
## what they missed in a few steps at once. Where it stands and which way it
## faces go on as ever. (The bodies near the camera snap over a few frames,
## by turns: all of them in one frame would hold that frame back.)
func _advance_on_steps(delta: float) -> void:
	var clock: DanceClock = DanceClock.now()
	_pose_waited = minf(_pose_waited + delta, DanceClock.POSE_STEP * DanceClock.POSE_STEPS)
	if clock.steps == _pose_step:
		return
	var turn: int = recipe.seed % DanceClock.POSE_TURNS
	if clock.steps == _pose_step + 1 and clock.frames_held < turn:
		return
	_pose_step = clock.steps
	var steps: int = maxi(ceili(_pose_waited / DanceClock.POSE_STEP), 1)
	for step: int in steps:
		advance(_pose_waited / steps)
	_pose_waited = 0.0


## Its own to move: on its spot, out of somebody's way, on its way back.
func _stand(delta: float) -> void:
	var playing: bool = DanceClock.now().playing
	if playing != _was_playing:
		_was_playing = playing
		_rest = Vector3.ZERO
		_idle_turn = 0.0
		if not playing and stage != Vector3.INF:
			_wonder_in = _rng.randf_range(WONDER_AFTER.x, WONDER_AFTER.y)
	if not playing:
		_idle(delta)
	steady = maxf(steady - delta, 0.0)
	if flat_for > 0.0:
		flat_for -= delta
		if flat_for <= 0.0:
			# Up it pops, and whatever sat on it goes flying.
			_react.flat_goal = 0.0
			popped = true
			if body != null:
				body.lie_low(false)

	# Out of the way at once, back in its own time.
	_crowded += delta
	var goal: Vector3 = _avoid if _crowded < BACK_AFTER else _rest
	var heading: float = home_yaw + _idle_turn
	if _offset != goal:
		var pace: float = SHUFFLE_SPEED
		if _crowded < BACK_AFTER:
			pace = ASIDE_SPEED
		elif _returning:
			# A long way from its spot: it hurries, and looks where it goes.
			pace = RETURN_SPEED
			var way: Vector3 = goal - _offset
			if way.length() > 0.4:
				heading = atan2(-way.x, -way.z)
		elif playing or _offset.distance_to(goal) > SHUFFLE_REACH * 2.5:
			pace = BACK_SPEED
		# Across the floor; how high it is, is the floor's business.
		_offset = _offset.move_toward(Vector3(goal.x, _offset.y, goal.z), pace * delta)
	if _returning or _offset.y != 0.0:
		_keep_to_the_floor(delta)
	if _returning and _offset.distance_to(Vector3(goal.x, 0.0, goal.z)) < RETURNED:
		_returning = false
	gaze.update(self, delta)

	# A jump, and whatever turning its dance asks for. A spin in the air is
	# followed exactly; anything else it turns to in its own time.
	var up: float = 0.0
	if dance.leap >= 0.0 and not floating and _adrift <= 0.0:
		up = 4.0 * dance.leap * (1.0 - dance.leap) * dance.leap_height
		_turned = dance.turn
	else:
		_turned = wrapf(_turned, -PI, PI)
		_turned = lerpf(_turned, dance.turn, 1.0 - exp(-TURN_SPEED * delta))
	if floating or _adrift > 0.0:
		up = _drift_alone(delta)
	_lift = up
	airborne = up > 0.0
	_yaw = lerp_angle(_yaw, heading, 1.0 - exp(-TURN_SPEED * 0.5 * delta))
	# Only when they have changed: moving a node tells every part of it.
	var at: Vector3 = home + _offset + Vector3(0.0, up, 0.0)
	if at != position:
		position = at
	var facing: float = _yaw + _turned
	if absf(facing - _facing) > 0.0005:
		_facing = facing
		rotation.y = facing


## On its way home from somewhere raised: down off an edge it falls, up onto
## something higher it hops, and on a ramp it walks.
func _keep_to_the_floor(delta: float) -> void:
	var at: Vector3 = home + _offset
	var floor_y: float = (ground.call(at.x, at.z) if ground.is_valid() else home.y) - home.y
	# Up onto what its leading edge has reached: no walking into a platform.
	var way: Vector3 = Vector3(-_offset.x, 0.0, -_offset.z)
	if ground.is_valid() and _returning and way.length() > 0.05:
		var ahead: Vector3 = at + way.normalized() * (radius + CLIMB_AHEAD)
		floor_y = maxf(floor_y, ground.call(ahead.x, ahead.z) - home.y)
	if _offset.y > floor_y:
		_falling += FALL * delta
		_offset.y = maxf(_offset.y - _falling * delta, floor_y)
	else:
		_falling = 0.0
		_offset.y = minf(_offset.y + CLIMB * delta, floor_y)


## Floating with no body to do it for it: up to its height on the air's
## spring, and down again when weight comes back. Returns how high it is.
func _drift_alone(delta: float) -> float:
	if floating:
		var want: float = maxf(float_at - tall * 0.5, 0.3)
		adrift_speed += (((want - _adrift) * Liftoff.SPRING - adrift_speed * Liftoff.DAMP) * delta)
	else:
		adrift_speed -= 9.8 * Gravity.level * delta
	_adrift += adrift_speed * delta
	if _adrift <= 0.0 and not floating:
		_adrift = 0.0
		adrift_speed = 0.0
		landing = false
	return maxf(_adrift, 0.001 if floating else 0.0)


## Its body's to move: it is wherever the body is, however that lies, with
## nothing under its feet. Once the body has come to rest and has lain
## there long enough, it gets up.
func _follow_body(delta: float) -> void:
	transform = body.transform
	_facing = rotation.y
	airborne = true
	if mode == Mode.HELD or floating:
		return
	_loose_for += delta
	var still: bool = (
		body.sleeping
		or (
			body.linear_velocity.length() < REST_SPEED
			and body.angular_velocity.length() < REST_SPIN
		)
	)
	_down_for = _down_for + delta if still else 0.0
	# Come down on its feet, it only has to straighten up.
	var lie: float = _lie_for
	if landing and transform.basis.y.y > 0.8:
		lie = 0.08
	if _down_for >= lie or _loose_for > LOOSE_LONGEST:
		_begin_getting_up()


## Up from wherever it lies, in one hop: onto its feet where its middle is.
func _begin_getting_up() -> void:
	var upright: float = absf(transform.basis.y.y)
	var center: Vector3 = transform * Vector3(0.0, tall * 0.5, 0.0)
	var lying: float = center.y - lerpf(radius, tall * 0.5, upright)
	# Where it lies: over its middle, unless that is over something higher
	# than it lies (leaning on a star's platform): then where its feet are.
	var at: Vector3 = center
	if ground.is_valid() and ground.call(center.x, center.z) > lying + 0.1:
		at = transform.origin
	var under: float = ground.call(at.x, at.z) if ground.is_valid() else home.y
	var floor_y: float = maxf(lying, maxf(home.y, under))
	# It faces the way its head pointed, or the way it faced if it stands.
	var ahead: Vector3 = -transform.basis.z if upright > 0.6 else transform.basis.y
	var yaw: float = _yaw
	if Vector2(ahead.x, ahead.z).length() > 0.2:
		yaw = atan2(-ahead.x, -ahead.z)
	_rise_from = transform.orthonormalized()
	_rise_to = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, floor_y, at.z))
	_rise = 0.0
	mode = Mode.RISING
	landing = false
	body.stand(_rise_to)
	_react.limp_goal = 0.0
	dance.amount = 1.0


func _get_up(delta: float) -> void:
	# Something that lay still gets up in its own time; one that came down on
	# its feet is there already.
	var far: float = _rise_from.basis.y.angle_to(Vector3.UP)
	_rise += delta / lerpf(0.08, RISE_TIME, clampf(far / 1.2, 0.0, 1.0))
	var part: float = minf(_rise, 1.0)
	var eased: float = 1.0 - pow(1.0 - part, 3.0)
	var hop: float = sin(part * PI) * RISE_HOP * tall * clampf(far / 1.2, 0.0, 1.0)
	# Up the way it lies (its head rising over where it lay, not swinging out
	# sideways into whatever lies beside it), turning to face its way as it
	# comes.
	var tipped: Basis = _rise_from.basis
	var axis: Vector3 = _rise_from.basis.y.cross(Vector3.UP)
	if axis.length() > 0.001:
		tipped = Basis(axis.normalized(), far * eased) * _rise_from.basis
	transform = Transform3D(
		tipped.orthonormalized().slerp(_rise_to.basis, eased * eased),
		_rise_from.origin.lerp(_rise_to.origin, eased) + Vector3(0.0, hop, 0.0)
	)
	airborne = part < 0.8
	if _rise < 1.0:
		return
	# On its feet: its own again, and off back to its spot.
	mode = Mode.OWN
	airborne = false
	_yaw = _rise_to.basis.get_euler().y
	_facing = _yaw
	_turned = 0.0
	_offset = _rise_to.origin - home
	_avoid = _offset
	_crowded = BACK_AFTER
	_returning = true
	steady = STEADY_FOR
	transform = _rise_to
	gaze.got_up()


## With the music stopped: wonder where it went (its eyes on the stand), then
## stand about, shift to another foot's width of floor now and then, turn a
## little.
func _idle(delta: float) -> void:
	if _wonder_in >= 0.0:
		_wonder_in -= delta
		if _wonder_in < 0.0:
			gaze.wonder(_rng.randf_range(WONDER_FOR.x, WONDER_FOR.y))
	_idle_in -= delta
	if _idle_in > 0.0:
		return
	_idle_in = _rng.randf_range(SHUFFLE_EVERY.x, SHUFFLE_EVERY.y)
	_rest = Vector3(
		_rng.randf_range(-SHUFFLE_REACH, SHUFFLE_REACH),
		0.0,
		_rng.randf_range(-SHUFFLE_REACH, SHUFFLE_REACH)
	)
	_idle_turn = _rng.randf_range(-SHUFFLE_TURN, SHUFFLE_TURN)
