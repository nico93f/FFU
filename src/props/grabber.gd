class_name Grabber
extends Node3D
## The player's hands on the things in the room: grabbing one, whipping it up
## over the head, carrying it, and letting go of it again (putting it down,
## dropping it, throwing it, kicking it). A child of `Player`, which calls
## `advance` every physics frame after it has moved and before its body
## animates.
##
## The moves are Big Walk's (`docs/reference/big-walk.md`): the arms shoot
## out, the thing goes from where it lay to over the head in a tenth of a
## second, most of the way in the first frame, up one side of the body with
## half a turn, and then sits there rigid. No wind-up, no bounce, and the
## body does nothing. The one spring is the arms flying up when they let go.
##
## Two inputs. `Controls.GRAB` grabs what is nearest in front and in reach;
## with something in the hands it lowers it to the chest and lifts it again.
## `Controls.LET_GO` lets go: a tap drops it (from over the head) or puts it
## down (from the chest); held, it winds up, and letting go of the button
## throws (from over the head) or kicks (from the chest). GRAB while winding
## up calls it off.
##
## While a thing is held it is a frozen body that goes where it is put, and
## its shapes are added to the player's own body, so the room stops the
## player and the thing together: it cannot be carried through a wall, and
## nothing fights. Things that are too heavy to lift (`ThingKind.Carry.LOW`)
## hang low from straight arms instead, and slow the player down.

signal grabbed(thing: Thing)
signal released(thing: Thing, way: Way)

enum Doing { NOTHING, REACHING, MISSING, CARRYING, WINDING_UP, LETTING_GO, FOLLOWING_THROUGH }
## Where a held thing rests: over the head, at the chest, or (heavy) low.
enum Stance { OVERHEAD, FRONT, LOW }
enum Way { DROP, PUT_DOWN, THROW, KICK, HEAVE, TOSS_BACK }

const OUTLINE: Shader = preload("res://src/props/shaders/outline.gdshader")

# gdlint: disable=class-variable-name
# --- reaching ---
## How far away a thing may be, from the player's chest to its surface.
static var REACH: float = 1.7
## How far off to the side it may be: the cosine of the angle from where the
## body faces.
static var REACH_SIDE: float = 0.1
## From the press to the hands being on it.
static var REACH_TIME: float = 0.07
## Grabbing at nothing: the arms shoot out, and come back after this long.
static var MISS_TIME: float = 0.12
static var MISS_AT: Vector3 = Vector3(0.2, 1.0, -1.3)

# --- lifting ---
## From the hands being on it to it being over the head, and back down to
## the chest.
static var LIFT_TIME: float = 0.1
static var LOWER_TIME: float = 0.07
## It arrives tilted by this much and is level one film frame later.
static var TILT: float = 0.17
static var TILT_TIME: float = 0.033
## How far out to the side its path bows, and the turn it makes on the way.
static var ARC: float = 0.38
static var TURN: float = PI
## How far its underside floats above the head, and how far in front of the
## player a thing at the chest or hanging low is.
static var HEAD_ROOM: float = 0.2
static var FRONT_ROOM: float = 0.1
static var LOW_ROOM: float = 0.07
## Trying to lift what is too heavy: how far it comes up, and how long it
## takes to sink back.
static var STRAIN: float = 0.2
static var STRAIN_TIME: float = 0.3
## From this weight a thing over the head rests on the head.
static var ON_THE_HEAD: float = 10.0

# --- letting go ---
## A press of LET_GO shorter than this is a tap.
static var TAP_TIME: float = 0.18
## How long the wind-up takes to reach full strength, and what a throw let
## go of at once has of it.
static var CHARGE_TIME: float = 0.45
static var LEAST_STRENGTH: float = 0.55
## How fast the arms could throw nothing at all, and the weight that halves
## it: a thing leaves at `SPEED / (1 + mass / ARMS)`.
static var THROW_SPEED: float = 9.5
static var KICK_SPEED: float = 11.5
static var ARMS: float = 7.0
## How steeply it leaves, in radians above level.
static var THROW_RISE: float = 0.56
static var KICK_RISE: float = 0.78
static var HEAVE_RISE: float = 0.5
## The push of the arms before a throw leaves them, and how long they stay
## stretched after it.
static var STROKE_TIME: float = 0.034
static var FOLLOW_TIME: float = 0.16
## The arms that let go fly out to a T for this long before they relax: the
## one spring in all of this.
static var FLING_TIME: float = 0.1
## For this long after it left, a thing passes through the player.
static var FORGIVE_TIME: float = 0.3
# gdlint: enable=class-variable-name


## What carrying does to the body. Heavy things squash it and close its eyes
## a little; the wind-up leans it back; a kick is a leg, a hop and arms
## thrown back. The grabber writes the numbers, the creature reads them.
class Carrying:
	extends CreatureMotion
	## 0 nothing, 1 the heaviest thing there is: on the head, or hanging low.
	var on_head: float = 0.0
	var hanging: float = 0.0
	## 0 to 1 while a throw is wound up.
	var wind: float = 0.0
	## Seconds since the kick or the throw, or below zero.
	var kick: float = -1.0
	var thrown: float = -1.0

	func apply(pose: CreaturePose, _creature: Creature, delta: float) -> void:
		pose.squash -= 0.16 * on_head
		pose.hips.y -= 0.07 * on_head + 0.05 * hanging
		pose.pitch -= 0.2 * hanging + 0.16 * wind
		pose.lids = maxf(pose.lids, 0.55 * maxf(on_head, hanging))
		if thrown >= 0.0:
			thrown += delta
			pose.pitch += 0.3 * sin(clampf(thrown / 0.22, 0.0, 1.0) * PI)
			if thrown > 0.22:
				thrown = -1.0
		if kick >= 0.0:
			kick += delta
			# The leg is at chest height in two frames and down after eight; the
			# body hops, and lands leaning back.
			var up: float = smoothstep(0.0, 0.05, kick) * (1.0 - smoothstep(0.13, 0.27, kick))
			if not pose.feet.is_empty():
				pose.feet[-1] += Vector3(-0.08, 0.8, -0.62) * up
			pose.hips.y += 0.18 * sin(clampf(kick / 0.27, 0.0, 1.0) * PI)
			pose.pitch -= 0.3 * sin(clampf((kick - 0.12) / 0.3, 0.0, 1.0) * PI)
			for hand: int in pose.hands.size():
				pose.hands[hand] += Vector3(0.0, 0.2, 0.6) * up
			if kick > 0.45:
				kick = -1.0


var player: Player
var body: PlayerBody
var doing: Doing = Doing.NOTHING
var stance: Stance = Stance.OVERHEAD
## What is in the hands, or null.
var held: Thing = null
## What would be grabbed if GRAB were pressed now, or null.
var target: Thing = null
## Something that may say what the hands would take instead of the nearest
## thing in front: a function returning a `Thing` in reach, or null to leave
## it to the hands. The rack does, for the cartridge the player looks at in
## the column they stand at.
var prefer: Callable = Callable()

var _motion: Carrying = Carrying.new()
## The bright edge around `target`: its mesh again, drawn by `OUTLINE`.
var _marker: MeshInstance3D
## How high the top of the head is at rest, and the chest.
var _top: float = 1.4
var _chest: float = 0.8
var _hand_room: float = 0.07

var _grab_asked: bool = false
var _let_go_down: bool = false
var _let_go_pressed: bool = false
## LET_GO is down and it is not yet known whether this is a tap.
var _pressing: bool = false
var _held_for: float = 0.0
var _clock: float = 0.0
var _prey: Thing = null

## A move of the held thing from one resting place to the next, in the
## body's space.
var _move_from: Transform3D
var _move_time: float = 0.0
var _move_clock: float = 1.0
var _move_arc: float = 0.0
var _move_side: float = 1.0
var _wind: float = 0.0
## The last push before it leaves the hands.
var _way: Way = Way.DROP
var _stroke_from: Transform3D
var _stroke_to: Transform3D
var _stroke_time: float = 0.0
var _strength: float = 1.0
var _follow: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _follow_time: float = 0.0
## Where on the thing the hands are: -1 under it, 0 at its sides, 1 on top.
var _grip: float = 0.0
## The held thing's shapes on the player's own body.
var _owners: Array[int] = []
var _shapes_at: Transform3D
## Things that left the hands a moment ago, and how long each still passes
## through the player.
var _forgiven: Array[Thing] = []
var _forgiven_for: Array[float] = []


func _init(of: Player) -> void:
	player = of
	body = of.body
	body.add_motion(_motion)
	_top = body.crown().y
	_chest = body.shoulder(0).y - 0.08
	_hand_room = body.recipe.hand_radius * 0.6
	var edge: ShaderMaterial = ShaderMaterial.new()
	edge.shader = OUTLINE
	_marker = MeshInstance3D.new()
	_marker.material_override = edge
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	# A click with the pointer free is the click that takes the pointer.
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(Controls.GRAB):
		_grab_asked = true
	elif event.is_action_pressed(Controls.LET_GO):
		_let_go_down = true
		_let_go_pressed = true
	elif event.is_action_released(Controls.LET_GO):
		_let_go_down = false


# --- what others may ask ---


## Press GRAB, as the key does.
func grab() -> void:
	_grab_asked = true


## Take that thing, without looking for what is nearest: the arms shoot out
## to it wherever it is and whip it up over the head, as a grab does (the
## shelf hands over the cartridge the pointer chose). `at_once` skips the
## reach: it goes straight up from where it is. A thing in somebody else's
## hands cannot be taken, nor anything while the hands are full.
func reach_for(thing: Thing, at_once: bool = false) -> void:
	if held != null or not _valid(thing) or thing.held:
		return
	_set_target(null)
	_prey = thing
	_clock = 0.0
	doing = Doing.REACHING
	if at_once:
		_snatch(body.global_transform)


## Press and let go of LET_GO, as the key does.
func press_let_go() -> void:
	_let_go_down = true
	_let_go_pressed = true


func release_let_go() -> void:
	_let_go_down = false


func is_holding() -> bool:
	return held != null


## Whether a thing passes through the player just now: it is in their hands,
## or left them a moment ago.
func lets_through(thing: Thing) -> bool:
	return thing == held or _forgiven.has(thing)


## What the player's eyes should be on: the thing they would grab, or
## `Vector3.INF`.
func sight() -> Vector3:
	if doing == Doing.NOTHING and _valid(target):
		return target.center()
	if doing == Doing.REACHING and _valid(_prey):
		return _prey.center()
	return Vector3.INF


## What the keys do right now, for the hints.
func hint() -> String:
	match doing:
		Doing.CARRYING, Doing.LETTING_GO:
			match stance:
				Stance.OVERHEAD:
					return "F  lower it      R  drop it      hold R  throw it"
				Stance.FRONT:
					return "F  lift it      R  put it down      hold R  kick it"
			return "R  put it down      hold R  heave it"
		Doing.WINDING_UP:
			return "let go to send it off      F  never mind"
	if _valid(target):
		return "F  grab %s" % target.called()
	return "F  grab"


## The player is about to sit down at a piece of gear: whatever they hold is
## tossed over their shoulder.
func clear_hands() -> void:
	if held != null:
		_way = Way.TOSS_BACK
		_strength = 1.0
		_release(body.global_transform, _pose())
	_let_everything_go()


## Whatever is in the hands is gone from the world (parked, freed): forget
## it without letting it go.
func forget() -> void:
	if held != null:
		var thing: Thing = held
		_detach_shapes()
		held = null
		_pardon(thing)
	_let_everything_go()


## Move on by one physics frame. `Player` calls this after it has moved.
func advance(delta: float) -> void:
	_forgive(delta)
	if player.seated:
		_grab_asked = false
		_let_go_pressed = false
		_let_go_down = false
		_set_target(null)
		return
	var frame: Transform3D = body.global_transform
	match doing:
		Doing.NOTHING:
			_look_for(frame)
		Doing.REACHING:
			_reach(frame, delta)
		Doing.MISSING:
			_miss(frame, delta)
		Doing.CARRYING, Doing.WINDING_UP, Doing.LETTING_GO:
			_carry(frame, delta)
		Doing.FOLLOWING_THROUGH:
			_follow_through(frame, delta)
	_weigh(delta)
	_grab_asked = false
	_let_go_pressed = false


# --- empty hands ---


func _look_for(frame: Transform3D) -> void:
	_set_target(_nearest(frame))
	if not _grab_asked:
		return
	_clock = 0.0
	if target != null:
		_prey = target
		doing = Doing.REACHING
		_set_target(null)
	else:
		doing = Doing.MISSING


## The thing nearest in front and in reach. Nearer wins, and of two equally
## near the one more nearly straight ahead.
func _nearest(frame: Transform3D) -> Thing:
	if prefer.is_valid():
		var wanted: Thing = prefer.call()
		if wanted != null and not wanted.held:
			return wanted
	var chest: Vector3 = frame.origin + Vector3(0.0, _chest, 0.0)
	var ahead: Vector3 = -frame.basis.z
	var best: Thing = null
	var best_score: float = INF
	for thing: Thing in Thing.loose:
		var to: Vector3 = thing.center() - chest
		var gap: float = to.length() - thing.kind.radius
		if gap > REACH:
			continue
		var flat: Vector3 = Vector3(to.x, 0.0, to.z)
		var facing: float = 1.0
		# Something the player stands on top of, or under, is in front enough.
		if flat.length() > Player.RADIUS:
			facing = flat.normalized().dot(ahead)
		if facing < REACH_SIDE:
			continue
		var score: float = maxf(gap, 0.0) + (1.0 - facing) * 0.7 + thing.reach_cost
		if score < best_score:
			best_score = score
			best = thing
	return best


func _set_target(thing: Thing) -> void:
	target = thing
	_marker.visible = target != null
	if target != null:
		_marker.mesh = target.kind.mesh
		_marker.global_transform = target.global_transform


func _reach(frame: Transform3D, delta: float) -> void:
	if not _valid(_prey) or _prey.held:
		_let_everything_go()
		return
	_clock += delta
	var middle: Vector3 = _prey.center()
	var wide: float = minf(_prey.kind.bounds.size.x, _prey.kind.bounds.size.z) * 0.5
	for hand: int in 2:
		body.reach(hand, middle + frame.basis.x * (hand * 2.0 - 1.0) * wide)
	if _clock >= REACH_TIME:
		_snatch(frame)


## The hands are on it: it is the player's now, and on its way up.
func _snatch(frame: Transform3D) -> void:
	held = _prey
	_prey = null
	var from: Transform3D = frame.affine_inverse() * held.global_transform.orthonormalized()
	held.take()
	_pardon(held)
	player.add_collision_exception_with(held)
	held.add_collision_exception_with(player)
	_attach_shapes()
	var low: bool = held.kind.carry == ThingKind.Carry.LOW
	stance = Stance.LOW if low else Stance.OVERHEAD
	_grip = 0.0
	_wind = 0.0
	_pressing = false
	_begin_move(from, LIFT_TIME, not low)
	doing = Doing.CARRYING
	grabbed.emit(held)
	_place(frame, 0.0)


func _miss(frame: Transform3D, delta: float) -> void:
	_clock += delta
	for hand: int in 2:
		body.reach(hand, frame * (MISS_AT * Vector3(hand * 2.0 - 1.0, 1.0, 1.0)))
	if _clock >= MISS_TIME:
		_let_everything_go()


# --- full hands ---


func _carry(frame: Transform3D, delta: float) -> void:
	if not _valid(held):
		forget()
		return
	_move_clock += delta
	match doing:
		Doing.CARRYING:
			_wind = move_toward(_wind, 0.0, delta / 0.08)
			if _grab_asked and stance == Stance.LOW:
				# Too heavy to lift: it jerks up a hand's breadth and sinks back.
				var heaved: Transform3D = _rest(stance, false)
				heaved.origin.y += STRAIN
				heaved.basis = Basis(Vector3.RIGHT, 0.14)
				_begin_move(heaved, STRAIN_TIME, false)
			elif _grab_asked:
				var now: Transform3D = _pose()
				var lifting: bool = stance == Stance.FRONT
				stance = Stance.OVERHEAD if lifting else Stance.FRONT
				_begin_move(now, LIFT_TIME if lifting else LOWER_TIME, true)
			if _let_go_pressed:
				_pressing = true
				_held_for = 0.0
			if _pressing:
				_held_for += delta
				if not _let_go_down:
					_pressing = false
					_begin_let_go(Way.DROP if stance == Stance.OVERHEAD else Way.PUT_DOWN, frame)
				elif _held_for >= TAP_TIME:
					_pressing = false
					doing = Doing.WINDING_UP
					player.aiming = true
		Doing.WINDING_UP:
			_held_for += delta
			_wind = move_toward(_wind, 1.0, delta / 0.08)
			if _grab_asked:
				doing = Doing.CARRYING
				player.aiming = false
			elif not _let_go_down:
				_strength = lerpf(
					LEAST_STRENGTH, 1.0, clampf((_held_for - TAP_TIME) / CHARGE_TIME, 0.0, 1.0)
				)
				var ways: Array[Way] = [Way.THROW, Way.KICK, Way.HEAVE]
				_begin_let_go(ways[stance], frame)
		Doing.LETTING_GO:
			_clock += delta
	if held == null:
		# Kicked: it left at once.
		return
	_place(frame, delta)
	if doing == Doing.LETTING_GO and _clock >= _stroke_time:
		_release(frame, _pose())


## Put the held thing, its shapes on the player and the hands where they
## belong this frame.
func _place(frame: Transform3D, delta: float) -> void:
	var pose: Transform3D = _pose()
	held.global_transform = frame * pose
	var steady: Transform3D = player.global_transform.affine_inverse() * frame * _rest(stance, true)
	if not steady.is_equal_approx(_shapes_at):
		_shapes_at = steady
		for index: int in _owners.size():
			player.shape_owner_set_transform(_owners[index], steady * held.kind.shape_places[index])

	var grips: Array[float] = [-1.0, 0.0, 0.75]
	_grip = move_toward(_grip, grips[stance], delta * 14.0)
	var box: AABB = held.kind.bounds
	var middle: Vector3 = frame * (pose * box.get_center())
	# On a ball the hands are on its surface, not at the corners of its box.
	var tuck: float = lerpf(1.0, 0.74, absf(_grip)) if held.kind.round else 1.0
	var out: float = box.size.x * 0.5 * tuck + _hand_room
	var up: float = _grip * box.size.y * 0.5 * tuck
	for hand: int in 2:
		var side: float = hand * 2.0 - 1.0
		body.hold(hand, middle + frame.basis.x * side * out + Vector3(0.0, up, 0.0))


## Where the held thing is right now, in the body's space.
func _pose() -> Transform3D:
	if doing == Doing.LETTING_GO:
		var done: float = 1.0 if _stroke_time <= 0.0 else clampf(_clock / _stroke_time, 0.0, 1.0)
		return _stroke_from.interpolate_with(_stroke_to, done)
	var rest: Transform3D = _rest(stance, false)
	if _wind > 0.0:
		rest = rest.interpolate_with(_wound_up(), smoothstep(0.0, 1.0, _wind))
	if _move_clock >= _move_time + TILT_TIME:
		return rest
	# Most of the way in the first frame, then easing in: no overshoot.
	var part: float = clampf(_move_clock / _move_time, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - part, 3.0)
	var at: Vector3 = _move_from.origin.lerp(rest.origin, eased)
	if _move_arc <= 0.0:
		return Transform3D(_move_from.basis.slerp(rest.basis, eased), at)
	at.x += _move_side * sin(eased * PI) * _move_arc
	# Half a turn on the way, on top of whatever turn gets it upright.
	var start: Basis = Basis(Vector3.UP, -TURN) * _move_from.basis
	var turn: Basis = Basis(Vector3.UP, TURN * (1.0 - eased)) * start.slerp(rest.basis, eased)
	var settle: float = clampf((_move_time + TILT_TIME - _move_clock) / TILT_TIME, 0.0, 1.0)
	var tilt: float = TILT * minf(part * 3.0, 1.0) * settle * _move_side
	return Transform3D(turn * Basis(Vector3.BACK, tilt), at)


## Where a thing rests in a stance, in the body's space. `steady` is for the
## shapes on the player's body, which do not bob with the head.
func _rest(where: Stance, steady: bool) -> Transform3D:
	var box: AABB = held.kind.bounds
	var middle: Vector3 = box.get_center()
	var ahead: float = Player.RADIUS + FRONT_ROOM + box.size.z * 0.5
	match where:
		Stance.OVERHEAD:
			var top: float = _top + HEAD_ROOM
			if held.kind.mass >= ON_THE_HEAD:
				# It sits on the head, and goes where the head goes.
				top = _top if steady else body.crown().y
			elif not steady:
				top = maxf(top, body.crown().y + 0.03)
			return Transform3D(Basis.IDENTITY, Vector3(-middle.x, top - box.position.y, -middle.z))
		Stance.FRONT:
			return Transform3D(
				Basis.IDENTITY, Vector3(-middle.x, _chest - middle.y, -ahead - middle.z)
			)
	return Transform3D(
		Basis.IDENTITY, Vector3(-middle.x, LOW_ROOM - box.position.y, -ahead - middle.z)
	)


## Where it is held while a throw, a kick or a heave is wound up.
func _wound_up() -> Transform3D:
	var rest: Transform3D = _rest(stance, false)
	match stance:
		Stance.OVERHEAD:
			# Cocked back behind the head.
			return Transform3D(Basis(Vector3.RIGHT, 0.4), rest.origin + Vector3(0.0, -0.05, 0.26))
		Stance.FRONT:
			# Out at arm's length, lower, where the foot will find it.
			return Transform3D(Basis.IDENTITY, rest.origin + Vector3(0.0, -0.22, -0.5))
	return Transform3D(Basis(Vector3.RIGHT, 0.25), rest.origin + Vector3(0.0, 0.14, 0.0))


func _begin_move(from: Transform3D, time: float, flourish: bool) -> void:
	_move_from = from
	_move_time = time
	_move_clock = 0.0
	_move_arc = ARC if flourish else 0.0
	_move_side = -_move_side


## Start letting go: a last push of the arms, and then it is free.
func _begin_let_go(way: Way, frame: Transform3D) -> void:
	var rest: Transform3D = _rest(stance, false)
	var box: AABB = held.kind.bounds
	_stroke_from = _pose()
	_stroke_to = _stroke_from
	_stroke_time = 0.0
	_way = way
	_clock = 0.0
	match way:
		Way.DROP:
			# Out in front of the head, and let go there.
			var ahead: float = Player.RADIUS + 0.2 + box.size.z * 0.5
			_stroke_to = Transform3D(
				rest.basis, Vector3(rest.origin.x, rest.origin.y - 0.05, -ahead)
			)
			_stroke_time = 0.05
		Way.PUT_DOWN:
			# Down until it touches something, and let go there.
			var from: Transform3D = frame * rest
			var fall: Vector3 = Vector3.DOWN * (rest.origin.y + box.position.y + 0.5)
			var touch: KinematicCollision3D = KinematicCollision3D.new()
			held.collision_mask = Layers.WORLD | Layers.THINGS | Layers.GUESTS
			if held.test_move(from, fall, touch):
				fall = touch.get_travel()
			held.collision_mask = 0
			_stroke_to = Transform3D(rest.basis, rest.origin + fall + Vector3(0.0, 0.01, 0.0))
			_stroke_time = 0.08
		Way.THROW:
			_stroke_to = Transform3D(
				Basis(Vector3.RIGHT, -0.3), rest.origin + Vector3(0.0, 0.1, -0.5)
			)
			_stroke_time = STROKE_TIME
		Way.HEAVE:
			_stroke_to = Transform3D(
				Basis(Vector3.RIGHT, -0.2), rest.origin + Vector3(0.0, 0.3, -0.3)
			)
			_stroke_time = 0.07
	doing = Doing.LETTING_GO
	player.aiming = false
	if _stroke_time <= 0.0:
		_place(frame, 0.0)
		_release(frame, _pose())


## It leaves the hands, with the speed and the spin of how it was let go.
func _release(frame: Transform3D, pose: Transform3D) -> void:
	var thing: Thing = held
	var kind: ThingKind = thing.kind
	var ahead: Vector3 = -frame.basis.z
	var speed: Vector3 = player.velocity
	var spin: Vector3 = Vector3.ZERO
	var push: Vector3 = Vector3.ZERO
	match _way:
		Way.DROP:
			speed += ahead * 1.0
			spin = frame.basis.x * -0.8
		Way.THROW:
			speed += _launch(ahead, THROW_RISE, THROW_SPEED, kind)
			spin = frame.basis * kind.tumble * _strength
			push = Vector3(0.0, 0.1, -0.3)
			_motion.thrown = 0.0
		Way.KICK:
			speed += _launch(ahead, KICK_RISE, KICK_SPEED, kind)
			spin = frame.basis * kind.tumble * _strength
			_motion.kick = 0.0
		Way.HEAVE:
			speed += _launch(ahead, HEAVE_RISE, THROW_SPEED, kind)
			spin = frame.basis * kind.tumble * _strength
			push = Vector3(0.0, 0.1, -0.2)
			_motion.thrown = 0.0
		Way.TOSS_BACK:
			speed = -ahead * 1.6 + Vector3.UP * 2.4
			spin = frame.basis.x * 2.0
	thing.global_transform = frame * pose
	_detach_shapes()
	thing.let_go(speed, spin)
	_forgiven.append(thing)
	_forgiven_for.append(FORGIVE_TIME)
	held = null
	player.aiming = false
	_wind = 0.0
	var back: Transform3D = frame.affine_inverse()
	for hand: int in 2:
		_follow[hand] = back * body.hand_position(hand) + push
	# The arms stay along a throw for a moment, then fly out. After a kick
	# they are thrown back instead (`Carrying`).
	_follow_time = FOLLOW_TIME if push != Vector3.ZERO else 0.0
	_clock = 0.0
	doing = Doing.FOLLOWING_THROUGH
	released.emit(thing, _way)
	if _way == Way.KICK:
		_let_everything_go()


## How it leaves the hands for a throw: slower the heavier it is.
func _launch(ahead: Vector3, rise: float, fastest: float, kind: ThingKind) -> Vector3:
	var pace: float = fastest / (1.0 + kind.mass / ARMS) * _strength
	return (ahead * cos(rise) + Vector3.UP * sin(rise)) * pace


func _follow_through(frame: Transform3D, delta: float) -> void:
	_clock += delta
	for hand: int in 2:
		var to: Vector3 = _follow[hand]
		if _clock >= _follow_time:
			# Out to the sides, level with the shoulders and a little above.
			var side: float = hand * 2.0 - 1.0
			to = body.shoulder(hand) + Vector3(side * body.recipe.arm_length * 0.95, 0.12, 0.0)
		body.reach(hand, frame * to)
	if _clock >= _follow_time + FLING_TIME:
		_let_everything_go()


# --- the rest ---


## Empty hands, arms springing back, nothing going on.
func _let_everything_go() -> void:
	body.release()
	_prey = null
	_pressing = false
	_wind = 0.0
	player.aiming = false
	doing = Doing.NOTHING


## The weight of what is held shows in the body and slows the player.
func _weigh(delta: float) -> void:
	var weight: float = held.kind.burden() if held != null else 0.0
	var low: bool = held != null and stance == Stance.LOW
	var on_head: bool = held != null and stance == Stance.OVERHEAD and held.kind.mass >= ON_THE_HEAD
	player.burden = move_toward(player.burden, weight, delta * 6.0)
	_motion.hanging = move_toward(_motion.hanging, weight if low else 0.0, delta * 8.0)
	_motion.on_head = move_toward(
		_motion.on_head, maxf(weight, 0.5) if on_head else 0.0, delta * 8.0
	)
	_motion.wind = _wind


func _attach_shapes() -> void:
	for shape: Shape3D in held.kind.shapes:
		var part: int = player.create_shape_owner(self)
		player.shape_owner_add_shape(part, shape)
		_owners.append(part)
	_shapes_at = Transform3D(Basis.IDENTITY, Vector3.INF)


func _detach_shapes() -> void:
	for part: int in _owners:
		player.remove_shape_owner(part)
	_owners.clear()


## Things that just left the hands pass through the player for a moment, so
## that a throw is not caught on the thrower.
func _forgive(delta: float) -> void:
	for index: int in range(_forgiven.size() - 1, -1, -1):
		_forgiven_for[index] -= delta
		if _forgiven_for[index] <= 0.0:
			var thing: Thing = _forgiven[index]
			_forgiven.remove_at(index)
			_forgiven_for.remove_at(index)
			if is_instance_valid(thing) and thing != held:
				player.remove_collision_exception_with(thing)
				thing.remove_collision_exception_with(player)


## Stop waiting to let a thing collide with the player again: it is back in
## the hands, or gone.
func _pardon(thing: Thing) -> void:
	var index: int = _forgiven.find(thing)
	if index >= 0:
		_forgiven.remove_at(index)
		_forgiven_for.remove_at(index)
	if is_instance_valid(thing) and thing != held:
		player.remove_collision_exception_with(thing)
		thing.remove_collision_exception_with(player)


## Whether a thing this grabber remembers is still there: not freed, not
## parked. (A `Variant`, because a freed thing may not be handed to anything
## that expects a `Thing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as Thing).is_inside_tree()
