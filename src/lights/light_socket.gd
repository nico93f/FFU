class_name LightSocket
extends Node3D
## A place for a light (iteration 13): where one light that is a thing
## (`LightThing`) hangs and joins the hall's show. The level places them
## (its `light_socket` pieces: on a stand, on a wall, under a truss, under
## the ceiling); this node is at the point the light is held by, looking
## the way the light will look (its own -Z).
##
## A light that has just left the player's hands is sent here (`Lights`
## aims it and keeps it on its way) and caught (`catch`): it snaps in with a
## jolt and swings on its joint, waits for the next bar line with its lens
## charging up, and on the bar line it is lit: an entry in the show
## (`LightRig.entry`, `ClubShow.add`), fired once at full (`lit`). From then
## on the lamp itself turns the way its light looks. One light a socket: a
## second one sent here knocks the first out.
##
## It comes out again by hand (grabbed like any thing, if it is in reach:
## `let_out`), or knocked out by something thrown at it (`knock_out`); its
## entry is gone from the show at once, and it is a thing again.

## A light has snapped in, has come on, and has come out again.
signal caught(thing: LightThing)
signal lit(thing: LightThing)
signal emptied(thing: LightThing)

enum State { EMPTY, CATCHING, WAITING, LIT }
## How loudly its ring calls: not at all, to a light in the player's hands,
## or as the socket that light would go to now.
enum Call { NONE, OPEN, HOT }

## The ring round where a light is held: how far out, how thick.
const RING: float = 0.19
const RING_THICK: float = 0.022
const RING_COLOUR: Color = Color(0.55, 0.9, 1.0)
const HOT_COLOUR: Color = Color(1.0, 0.95, 0.6)

# gdlint: disable=class-variable-name
## From the catch to sitting in the socket (seconds).
static var SNAP_TIME: float = 0.12
## The jolt: how far a caught light swings on its joint (radians), how fast
## (radians a second) and how quickly the swing dies (a second's share).
static var WOBBLE: float = 0.45
static var WOBBLE_RATE: float = 15.0
static var WOBBLE_FADES: float = 3.2
## A light caught less than this long before a bar line (seconds) waits for
## the one after: there is always a moment of charging up.
static var LEAST_WAIT: float = 0.3
## How bright a ring is: at rest, calling (it breathes between the two), as
## the one a light would go to, and in the flash of a catch.
static var RING_REST: float = 0.3
static var RING_CALLS: Vector2 = Vector2(0.9, 1.8)
static var RING_HOT: float = 4.0
static var RING_FLASH: float = 7.0
## How bright a hung light's lens is: at rest, and that much more at the top
## of what it follows; and at the end of its charging up.
static var LENS_REST: float = 0.7
static var LENS_LIT: float = 3.2
static var LENS_CHARGED: float = 2.6
## Knocked out: how fast it spins away (radians a second).
static var KNOCK_SPIN: float = 6.0
## How long the burst of a light coming on lasts (seconds): its ring flies
## open, and a flash of white goes out the way it looks, this long (metres)
## and this wide at its far end.
static var BURST_TIME: float = 0.5
static var BURST_FLASH: Vector2 = Vector2(7.0, 2.2)
# gdlint: enable=class-variable-name

## What the show calls the light that hangs here: the socket's name in the
## level.
var called: StringName
## The kind of light it is meant for (what the store stocks for it), and
## whether the game starts with that light in it.
var suits: StringName = &"mover"
var starts: bool = false
## Which of the level's sockets it is, from 0 (`Lights` says).
var number: int = 0
## The show it lights (`Lights` says).
var club: ClubShow = null
## The light in it, or null; its entry in the show once it is lit.
var docked: LightThing = null
var entry: ShowLight = null
var state: State = State.EMPTY
## How loudly its ring calls (`Lights` says, every frame).
var calling: Call = Call.NONE

var _ring: MeshInstance3D
var _from: Transform3D
var _clock: float = 0.0
## Seconds since the catch, for the swing; and since it was lit, for the
## ring's burst.
var _swung: float = 100.0
var _burst: float = 100.0
var _age: float = 0.0
var _bar: int = 0
var _shown: float = -1.0
var _ring_bright: float = -1.0
var _ring_tint: Color = Color.BLACK


func _init() -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = RING - RING_THICK
	torus.outer_radius = RING + RING_THICK
	torus.rings = 28
	torus.ring_segments = 8
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = LightThing.paint()
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Round the way it looks, a hand's breadth in front of the joint.
	_ring.rotation.x = PI / 2.0
	_ring.position = Vector3(0.0, 0.0, -0.06)
	add_child(_ring)


func _process(delta: float) -> void:
	_swung += delta
	_burst += delta
	_age += delta
	match state:
		State.CATCHING:
			_clock += delta
			var done: float = clampf(_clock / maxf(SNAP_TIME, 0.001), 0.0, 1.0)
			var eased: float = 1.0 - pow(1.0 - done, 3.0)
			if _valid(docked):
				docked.global_transform = _from.interpolate_with(_hold(aim(), 0.0), eased)
			if done >= 1.0:
				_seated()
		State.WAITING:
			if not _valid(docked):
				_forget()
			else:
				_wait(delta)
		State.LIT:
			if not _valid(docked):
				_forget()
			else:
				_shine()
	_draw_ring()


# --- what others ask ---


## Where a light is held, and the way it looks from here, in the world.
func mouth() -> Vector3:
	return global_position


func aim() -> Vector3:
	return -global_basis.z.normalized()


func is_empty() -> bool:
	return docked == null


## A light that has come within reach snaps in from where it is. Whatever
## was here is knocked out, away from the newcomer.
func catch(thing: LightThing) -> void:
	if thing == docked:
		return
	if docked != null:
		var away: Vector3 = mouth() - thing.global_position
		away.y = 0.0
		knock_out(away.normalized() * 2.5 + Vector3.UP * 2.0)
	_take(thing)
	_from = thing.global_transform
	_clock = 0.0
	state = State.CATCHING


## Put a light in without its flight (the game's start, a tool, a test):
## it sits there and waits for the bar line like one that was caught, or
## with `at_once` it is lit now.
func insert(thing: LightThing, at_once: bool = false) -> void:
	if thing == docked:
		return
	if docked != null:
		knock_out(Vector3.UP)
	_take(thing)
	thing.global_transform = _hold(aim(), 0.0)
	_seated()
	if at_once:
		_swung = 100.0
		_light_up(false)


## The hands have taken its light: it is out of the show, and the socket is
## free.
func let_out(thing: LightThing) -> void:
	if thing != docked:
		return
	_go_dark()
	docked = null
	state = State.EMPTY
	thing.socket = null
	thing.process_mode = Node.PROCESS_MODE_INHERIT
	emptied.emit(thing)


## Its light is knocked out and falls: a thing again, leaving with `push`
## (metres a second). Returns it, or null if there was none.
func knock_out(push: Vector3) -> LightThing:
	var thing: LightThing = docked
	if thing == null:
		return null
	_go_dark()
	docked = null
	state = State.EMPTY
	thing.socket = null
	if _valid(thing):
		thing.process_mode = Node.PROCESS_MODE_INHERIT
		var spin: Vector3 = Vector3.UP.cross(push.normalized() + Vector3(0.01, 0.0, 0.0))
		thing.let_go(push, spin * KNOCK_SPIN)
	emptied.emit(thing)
	return thing


## How much of the burst of its light coming on is left, 1 to 0 (`Lights`
## draws a flash of white along the way it looks).
func coming_on() -> float:
	return clampf(1.0 - _burst / BURST_TIME, 0.0, 1.0)


## Lit at once, without waiting for the bar line (for the tools and tests).
func light_now() -> void:
	if state == State.WAITING or state == State.CATCHING:
		if state == State.CATCHING and _valid(docked):
			docked.global_transform = _hold(aim(), 0.0)
		_light_up(true)


# --- inside ---


func _take(thing: LightThing) -> void:
	if thing.socket != null and thing.socket != self:
		thing.socket.let_out(thing)
	docked = thing
	thing.socket = self
	thing.held = false
	thing.freeze = true
	# Out of everything's way while it hangs, and out of the physics world
	# (a node that is not processed is): nothing bumps into a lamp on its
	# bracket, turning it every frame costs nothing there, and it is still a
	# thing to grab.
	thing.collision_layer = 0
	thing.collision_mask = 0
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	thing.process_mode = Node.PROCESS_MODE_DISABLED


## It sits in the socket: the jolt, and the wait for the bar line.
func _seated() -> void:
	state = State.WAITING
	_swung = 0.0
	_clock = 0.0
	_bar = Music.bar_count
	caught.emit(docked)


## Waiting for the bar line: it swings on its joint and its lens charges up
## through the bar.
func _wait(delta: float) -> void:
	_clock += delta
	docked.global_transform = _hold(aim(), 0.0)
	var charge: float = Music.bar_phase if Music.playing else 1.0
	var flicker: float = 0.75 + 0.25 * sin(_clock * 31.0)
	var tint: Color = docked.light.glow if docked.light.glow != Color.BLACK else HOT_COLOUR
	docked.shine(tint, lerpf(0.35, LENS_CHARGED, charge * charge) * flicker)
	if not Music.playing:
		_light_up(true)
	elif Music.bar_count != _bar:
		# The bar line: lit, unless it only just got here.
		if _clock >= LEAST_WAIT:
			_light_up(true)
		else:
			_bar = Music.bar_count


## The bar line: its light is in the show from now on, and fires once.
func _light_up(fire: bool) -> void:
	entry = LightRig.entry(docked.light, called, mouth(), aim(), number)
	state = State.LIT
	_burst = 0.0
	_shown = -1.0
	if club != null:
		club.add(entry)
		if fire:
			club.fire(entry.name)
	lit.emit(docked)


## Its light is out of the show.
func _go_dark() -> void:
	if entry != null and club != null:
		club.remove(entry)
	entry = null


## Its light has gone (put back, parked) without anybody telling.
func _forget() -> void:
	_go_dark()
	docked = null
	state = State.EMPTY


## A hung light turns the way its light looks, and its lens is as bright as
## its light is.
func _shine() -> void:
	var spin: float = entry.turned * TAU if docked.light.hangs else 0.0
	var place: Transform3D = _hold(entry.looks, spin)
	if not place.is_equal_approx(docked.global_transform):
		docked.global_transform = place
	var now: float = club.shown.get(entry.name, 0.0) if club != null else 0.0
	if is_equal_approx(now, _shown):
		return
	_shown = now
	var full: float = clampf(now / maxf(entry.rest + entry.hit, 0.001), 0.0, 1.2)
	var tint: Color = docked.light.glow
	if tint == Color.BLACK:
		tint = club.colour_of(entry) if club != null else Color.WHITE
	docked.shine(tint, LENS_REST + LENS_LIT * full)


## Where a light held here sits when it looks along `looks` (a mirror ball
## hangs under it, turned by `spin`), with what is left of the catch's swing.
func _hold(looks: Vector3, spin: float) -> Transform3D:
	var swing: float = sin(_swung * WOBBLE_RATE) * WOBBLE * exp(-_swung * WOBBLE_FADES)
	var turned: Basis
	if docked.light.hangs:
		turned = Basis(global_basis.x.normalized(), swing * 0.5) * Basis(Vector3.UP, spin)
	else:
		turned = ClubShow.frame(looks.rotated(global_basis.x.normalized(), swing))
	return Transform3D(turned, mouth() - turned * docked.light.tail)


## The ring: low at rest, breathing while a light in the player's hands
## could come here, bright as the one it would go to, a flash on a catch and
## a burst as its light comes on.
func _draw_ring() -> void:
	var bright: float = RING_REST if docked == null else RING_REST * 0.5
	var tint: Color = RING_COLOUR
	var size: float = 1.0
	if docked == null and calling == Call.OPEN:
		bright = lerpf(RING_CALLS.x, RING_CALLS.y, 0.5 + 0.5 * sin(Music.beat_phase * TAU))
	elif calling == Call.HOT:
		bright = RING_HOT * (0.75 + 0.25 * sin(_age * 14.0))
		tint = HOT_COLOUR
		size = 1.25 + 0.12 * sin(_age * 14.0)
	if state == State.WAITING:
		# Charging up: a beat of the song a pulse, brighter towards the bar line.
		var charge: float = Music.bar_phase if Music.playing else 1.0
		bright = lerpf(1.0, RING_HOT, charge) * (1.0 - 0.6 * Music.beat_phase)
		tint = HOT_COLOUR
	if _swung < 0.5:
		var flash: float = 1.0 - _swung / 0.5
		bright = maxf(bright, RING_FLASH * flash)
		tint = tint.lerp(Color.WHITE, flash)
		size = maxf(size, 1.0 + 0.5 * flash)
	if _burst < BURST_TIME:
		var out: float = _burst / BURST_TIME
		bright = maxf(bright, RING_FLASH * (1.0 - out))
		tint = Color.WHITE
		size = 1.0 + 2.2 * out
	if is_equal_approx(bright, _ring_bright) and tint.is_equal_approx(_ring_tint):
		return
	_ring_bright = bright
	_ring_tint = tint
	_ring.scale = Vector3.ONE * size
	_ring.set_instance_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_ring.set_instance_shader_parameter(&"bright", bright)


## Whether a light this remembers is still in the room. (A `Variant`: a
## freed one may not be passed as a `LightThing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as LightThing).is_inside_tree()
