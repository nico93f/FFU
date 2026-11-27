extends Node
## Autoload. The low-gravity moment: for a few bars the world has no weight,
## and everybody and everything in it lifts off the floor, drifts about in
## time with the song, and comes down again.
##
##     Liftoff.start()        # eight bars of it, from the next kick
##     Liftoff.start(4.0)     # four bars
##     Liftoff.stop()         # down now
##     Liftoff.up             # whether the world is weightless right now
##
## This only keeps the time and says when: it takes the world's gravity away
## (`Gravity`) and tells whoever listens. What floats does the floating
## itself: the things (`ThingPool`), the guests (`Crowd`) and the player
## (`Player`) each listen to `began`, `pushed` and `ended`, and ask `pull` or
## `drift` every physics frame how the air moves them.
##
## The moment goes with the music. It begins on a kick (the next one, or at
## once if there is none within a bar): that is when `began` is told and
## everything leaves the floor together. While it is up, every kick is a push
## (`pushed`), and the whole room turns slowly about `center`, once every
## `TURN_BARS` bars. It lasts a number of bars of the song, counted from
## `Music`; with the music stopped the bars are counted at the song's tempo
## and the pushes come every other beat.
##
## Whoever owns the room says where it is (`center`, `room`): nothing that
## asks `pull` is let out of it, and nothing outside it is lifted (`lifts`:
## the studio next door keeps its weight). If its floor is not flat
## everywhere (a stand, a ramp) it says how high it is (`ground`), and what
## floats over a raised floor floats that much higher.

## The world has just lost its weight: leave the floor now.
signal began
## A kick, or the beat standing in for one, while everything is up.
signal pushed(strength: float)
## Weight is coming back: come down.
signal ended

enum Phase { OFF, READY, UP, DOWN }

## How many bars a moment lasts if nobody says.
const BARS: float = 8.0
## How fast things leave the floor, metres a second: the slowest and the
## fastest.
const LIFT: Vector2 = Vector2(2.0, 3.4)
## How fast a push sends something up.
const PUSH: float = 0.8
## How high the middle of something floats: the lowest and the highest.
const BAND: Vector2 = Vector2(1.2, 3.3)
## The air holds things at their height on a soft spring: how strongly it
## pulls them back (per second squared) and how much it slows them (per
## second).
const SPRING: float = 1.5
const DAMP: float = 0.9
## Bars the room takes to turn once, how fast the air brings a thing up to
## that turn (per second), and the fastest the turn may carry anything.
const TURN_BARS: float = 8.0
const TURN_PULL: float = 0.55
const TURN_FASTEST: float = 1.3
## Nearer a wall than this, the air pushes back into the room, this hard for
## every metre.
const WALL: float = 1.4
const WALL_PUSH: float = 5.0
## How long gravity takes to come back.
const LAND_TIME: float = 0.7
## How long after that the moment is over, for whatever is still landing.
const DOWN_TIME: float = 3.0
## It waits no longer than this many beats for a kick to begin on, and with
## no kick for this many beats the beat pushes instead.
const WAIT_BEATS: float = 4.0
const NO_KICK_BEATS: float = 1.6
## What the kick's level has to rise above, and fall below again, to count
## as a kick.
const KICK: float = 0.55
const KICK_OVER: float = 0.3

var phase: Phase = Phase.OFF
## The world is weightless right now.
var up: bool = false
## A moment has been asked for and is not over: waiting for its kick, or up.
var active: bool = false
## What everything turns about, and the space nothing leaves. Whoever owns
## the room sets them.
var center: Vector3 = Vector3.ZERO
var room: AABB = AABB(Vector3(-40.0, 0.0, -40.0), Vector3(80.0, 6.0, 80.0))
## How high the floor is at a point (x and z, in the world): a function that
## takes the two and returns the height. Not valid: the floor is flat, at 0.
var ground: Callable = Callable()
## 1 on a push, fading: for whatever fakes its floating.
var pulse: float = 0.0
## How fast the room turns right now, in radians a second.
var turning: float = 0.0
## How many bars it has been up, and how many it will be.
var bars_up: float = 0.0
var bars: float = BARS

var _back_to: float = Gravity.NORMAL
var _kick_high: bool = false
var _quiet: float = 0.0
var _waited: float = 0.0
var _free: float = 0.0
var _last_bar: float = 0.0
var _last_beat: float = 0.0
var _down_for: float = 0.0


func _ready() -> void:
	set_process(false)


## Begin a moment of `for_bars` bars. It lifts off on the next kick. Asked
## for again while one is going, nothing happens.
func start(for_bars: float = BARS) -> void:
	if active:
		return
	# Where gravity is, or is on its way back to, is where it goes afterwards.
	_back_to = Gravity.wanted
	bars = maxf(for_bars, 0.25)
	bars_up = 0.0
	active = true
	phase = Phase.READY
	_waited = 0.0
	_kick_high = Music.level(&"kick") > KICK_OVER
	set_process(true)
	if not Music.playing:
		_lift()


## End the moment now: gravity comes back and everything comes down.
func stop() -> void:
	if not active:
		return
	var was_up: bool = up
	active = false
	up = false
	phase = Phase.DOWN
	_down_for = 0.0
	if was_up:
		Gravity.set_level(_back_to, false, LAND_TIME)
		ended.emit()


## Begin one, or end the one that is going.
func toggle(for_bars: float = BARS) -> void:
	if active:
		stop()
	else:
		start(for_bars)


## Over, at once and without a landing: for when the world it was in is
## gone.
func reset() -> void:
	var was_up: bool = up
	active = false
	up = false
	phase = Phase.OFF
	pulse = 0.0
	set_process(false)
	if was_up:
		Gravity.set_level(_back_to, true)
		ended.emit()


## How many bars of the moment are left.
func bars_left() -> float:
	return maxf(bars - bars_up, 0.0) if active else 0.0


## How the air moves something whose middle is at `middle`, moving at
## `speed`, that floats at the height `float_at`: an acceleration. Up or
## down towards its height, round the room with everything else, and back in
## from the walls.
func pull(middle: Vector3, speed: Vector3, float_at: float) -> Vector3:
	var around: Vector3 = turn_at(middle)
	var air: Vector3 = Vector3(
		(around.x - speed.x) * TURN_PULL,
		(float_at + floor_at(middle) - middle.y) * SPRING - speed.y * DAMP,
		(around.z - speed.z) * TURN_PULL
	)
	var low: Vector3 = room.position + Vector3(WALL, 0.0, WALL)
	var high: Vector3 = room.end - Vector3(WALL, 0.0, WALL)
	if middle.x < low.x:
		air.x += (low.x - middle.x) * WALL_PUSH
	elif middle.x > high.x:
		air.x += (high.x - middle.x) * WALL_PUSH
	if middle.z < low.z:
		air.z += (low.z - middle.z) * WALL_PUSH
	elif middle.z > high.z:
		air.z += (high.z - middle.z) * WALL_PUSH
	return air


## Whether the moment lifts what is at a point of the world: whatever is in
## the room's air. Next door (the studio) things keep their weight.
func lifts(point: Vector3) -> bool:
	return room.has_point(point)


## How high the floor is under a point of the world.
func floor_at(point: Vector3) -> float:
	if not ground.is_valid():
		return 0.0
	return ground.call(point.x, point.z)


## How fast the turning room carries whatever is at `middle`, as a velocity.
func turn_at(middle: Vector3) -> Vector3:
	var out: Vector3 = middle - center
	return (Vector3(out.z, 0.0, -out.x) * turning).limit_length(TURN_FASTEST)


## Let the air move a rigid body for this physics frame. Call it every
## physics frame while `up`.
func drift(body: RigidBody3D, middle: Vector3, float_at: float) -> void:
	body.apply_central_force(pull(middle, body.linear_velocity, float_at) * body.mass)


## A height to float at, from a number between 0 and 1.
func height(chance: float) -> float:
	return minf(lerpf(BAND.x, BAND.y, chance), room.end.y - 1.2)


func _process(delta: float) -> void:
	var beat_seconds: float = 60.0 / maxf(Music.song.tempo, 20.0)
	var bar_seconds: float = beat_seconds * 4.0
	pulse *= exp(-4.0 * delta)
	var kick: float = Music.level(&"kick")
	var kicked: bool = false
	if kick > KICK and not _kick_high:
		_kick_high = true
		kicked = Music.playing
	elif kick < KICK_OVER:
		_kick_high = false
	# The beat, for when there is no kick to go by.
	var beat: float = Music.beat_phase
	var on_beat: bool = Music.playing and beat < _last_beat - 0.5
	_last_beat = beat

	match phase:
		Phase.READY:
			_waited += delta
			if kicked or not Music.playing or _waited > WAIT_BEATS * beat_seconds:
				_lift()
		Phase.UP:
			turning = TAU / (TURN_BARS * bar_seconds)
			if Music.playing:
				var bar: float = Music.bar_phase
				var went: float = bar - _last_bar
				_last_bar = bar
				if went < -0.5:
					went += 1.0
				bars_up += maxf(went, 0.0)
			else:
				bars_up += delta / bar_seconds
			_quiet += delta
			if kicked:
				_quiet = 0.0
				_push(1.0)
			elif _quiet > NO_KICK_BEATS * beat_seconds:
				_free += delta
				if on_beat or (not Music.playing and _free >= beat_seconds * 2.0):
					_free = 0.0
					_push(0.6)
			if bars_up >= bars:
				stop()
		Phase.DOWN:
			_down_for += delta
			if _down_for > DOWN_TIME and not Gravity.is_changing():
				phase = Phase.OFF
				pulse = 0.0
				set_process(false)


func _lift() -> void:
	phase = Phase.UP
	up = true
	bars_up = 0.0
	_quiet = 0.0
	_free = 0.0
	_last_bar = Music.bar_phase
	_last_beat = Music.beat_phase
	turning = TAU / (TURN_BARS * 240.0 / maxf(Music.song.tempo, 20.0))
	pulse = 1.0
	Gravity.set_level(0.0, true)
	began.emit()


func _push(strength: float) -> void:
	pulse = strength
	pushed.emit(strength)
