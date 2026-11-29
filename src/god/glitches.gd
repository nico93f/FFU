class_name Glitches
extends Node
## Glitch the world, on purpose (iteration 12, docs/specs/16-god-mode.md):
## experiments for the user to pick from, after a happy accident (the game
## stuttering under a busy machine while the music played on, "alien
## drugs"). Each is a switch of the god mode panel with a slider for how
## hard, and the trip runs a few of them for some bars and lets the world
## recover. The music is never touched by any of them, and each is fully
## off when switched off.
##
## - FRAMES, "bodies on a few frames": the guests' poses are held for a few
##   frames and snapped, like cheap fast animation, while the music, the
##   camera and the player stay smooth. The one place every dance reads the
##   song's place gives the bodies a beat that moves on only so many times a
##   second (`DanceClock.hold`); near aliens hold their whole pose between
##   (`Alien.update`) and the far crowd's springs stand still (`FarCrowd`).
## - LOST, "the picture loses its hold": the whole picture rolls, or is a
##   narrow block on a blank screen, in fits (`GlitchFx`).
## - LAG, "lag and snap": the bodies dance slower than the song, fall behind
##   it, and snap to where they should be (`DanceClock.behind`).
## - DROPS, "dropped frames, for real": what happened by accident, done on
##   purpose: in fits, every frame of the whole game is held back, so
##   everything (the camera and the player too) is on a few frames. Not in a
##   clip (a movie's time is fixed) nor headless.
##
## While nothing is on it does not process, and the dances' clock and the
## picture are exactly as without it.

enum Kind { FRAMES, LOST, LAG, DROPS }

const IDS: Array[StringName] = [&"glitch.frames", &"glitch.lost", &"glitch.lag", &"glitch.drops"]
const NAMES: PackedStringArray = [
	"Bodies on a few frames",
	"The picture loses its hold",
	"Lag and snap",
	"Dropped frames, for real",
]
const SLIDERS: PackedStringArray = ["Poses a second", "How often", "How far behind", "How slow"]
const ABOUTS: PackedStringArray = [
	"The guests hold a pose for a few frames and snap to the next, like cheap fast animation.",
	"The whole picture rolls, or is a narrow block on a blank screen, in fits, and recovers.",
	"The guests dance slower than the song, fall behind, and snap to where they should be.",
	"What happened by accident: in fits, the whole game runs on a few frames. The music plays on.",
]
## How hard each is until its slider is moved.
const AT_FIRST: Array[float] = [0.55, 0.5, 0.5, 0.45]
## FRAMES: poses a second, at the mildest and at the hardest.
const POSES: Vector2 = Vector2(12.0, 2.5)
## LAG: how many beats the bodies fall behind before they snap, at the
## mildest and the hardest; and how much slower than the song they dance
## meanwhile (of its speed).
const LAG_BEATS: Vector2 = Vector2(0.5, 4.0)
const LAG_DRAG: float = 0.45
## DROPS: how long every frame of a fit is held back (milliseconds, mildest
## and hardest), how long a fit lasts and how long until the next (seconds:
## the shortest and the longest; the harder, the nearer the shortest).
const DROP_MSEC: Vector2 = Vector2(45.0, 240.0)
const DROP_FOR: Vector2 = Vector2(0.5, 1.8)
const DROP_EVERY: Vector2 = Vector2(0.8, 5.0)
## The trip: how many bars it lasts unless told, the choice there is, and a
## bar's length while no song plays (seconds).
const TRIP_BARS: float = 8.0
const TRIP_CHOICE: Vector2 = Vector2(2.0, 16.0)
const SILENT_BAR: float = 2.0
## What the trip does over its length (0 to 1), each glitch as (from when,
## how hard at first, how hard at the end); DROPS joins for the last stretch.
const TRIP_PLAN: Array[Vector3] = [
	Vector3(0.0, 0.3, 0.9),
	Vector3(0.38, 0.35, 1.0),
	Vector3(0.2, 0.3, 0.8),
	Vector3(0.75, 0.3, 0.5),
]
## The show's light that flashes as the world recovers.
const RECOVERY_LIGHT: StringName = &"blinders"

## The game (`Main`).
var game: Node
## The picture's pass.
var fx: GlitchFx
## How many bars the trip lasts.
var trip_bars: float = TRIP_BARS
## Whether the frames of a fit of DROPS are really held back: not while a
## movie is written (its time is fixed) nor headless (the tests).
var delays: bool = true

var _on: Array[bool] = [false, false, false, false]
var _strength: Array[float] = AT_FIRST.duplicate()
## What the trip adds, by kind (0 while there is none), and how far it is.
var _tripped: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _trip_left: float = 0.0
var _behind: float = 0.0
## DROPS: seconds left of the fit, or until the next.
var _fit_left: float = 0.0
var _calm_left: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(of: Node) -> void:
	game = of
	add_to_group(GodBook.GROUP)
	fx = GlitchFx.new()
	add_child(fx)
	# A run that is being looked at has the same fits every time.
	if DevCapture.active or DisplayServer.get_name() == "headless":
		_dice.seed = 5
		fx.seed_dice(12)
	else:
		_dice.randomize()
	delays = Engine.get_write_movie_path().is_empty() and DisplayServer.get_name() != "headless"


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	_rest()


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	var clock: DanceClock = DanceClock.now()
	if _trip_left > 0.0:
		_trip_on(real, clock)
	var frames: float = power(Kind.FRAMES)
	clock.hold = 1.0 / lerpf(POSES.x, POSES.y, frames) if is_going(Kind.FRAMES) else 0.0
	if is_going(Kind.LAG) and clock.playing:
		_behind += delta * clock.beats_a_second * LAG_DRAG
		if _behind >= lerpf(LAG_BEATS.x, LAG_BEATS.y, power(Kind.LAG)):
			_behind = 0.0
	elif not is_going(Kind.LAG):
		_behind = 0.0
	clock.behind = _behind
	fx.power = maxf(power(Kind.LOST), 0.01) if is_going(Kind.LOST) else 0.0
	_drop(real)
	if not anything():
		_rest()


func god_entries(book: GodBook) -> void:
	book.page("GLITCH")
	book.section("The trip")
	book.switch(&"glitch.trip", "Trip", tripping, trip).back_to(false).shown(_trip_says).said(
		"A few of the glitches, building up over some bars; then the world recovers."
	)
	(
		book
		. slider(
			&"glitch.trip.bars", "For how many bars", TRIP_CHOICE.x, TRIP_CHOICE.y, bars, set_bars
		)
		. stepped(1.0)
		. back_to(TRIP_BARS)
		. under()
		. said("How many bars of the song the trip lasts.")
	)
	book.section("Glitches")
	for kind: int in Kind.size():
		book.switch(IDS[kind], NAMES[kind], is_on.bind(kind), turn.bind(kind)).back_to(false).said(
			ABOUTS[kind]
		)
		(
			book
			. slider(
				StringName("%s.strength" % IDS[kind]),
				SLIDERS[kind],
				0.0,
				1.0,
				strength.bind(kind),
				set_strength.bind(kind)
			)
			. back_to(AT_FIRST[kind])
			. under()
			. shown(_says.bind(kind))
			. said(ABOUTS[kind])
		)


# --- the switches ---


func is_on(kind: int) -> bool:
	return _on[kind]


## Switch a glitch on or off (`on` first, so that it can be bound to a kind).
func turn(on: bool, kind: int) -> void:
	if kind == Kind.LOST and on and not _on[kind]:
		# Switched on in the studio, on purpose, it shows there.
		fx.from_away = PostFx.away > 0.5
	_on[kind] = on
	if kind == Kind.LOST and not is_going(kind):
		fx.power = 0.0
	if anything():
		_wake()
	else:
		_rest()


func strength(kind: int) -> float:
	return _strength[kind]


func set_strength(to: float, kind: int) -> void:
	_strength[kind] = clampf(to, 0.0, 1.0)


## Whether a glitch is doing something now: switched on, or part of the trip.
func is_going(kind: int) -> bool:
	return _on[kind] or _tripped[kind] > 0.0


## How hard it is going, 0 to 1 (its slider, or what the trip asks if that
## is more).
func power(kind: int) -> float:
	return maxf(_strength[kind] if _on[kind] else 0.0, _tripped[kind])


func anything() -> bool:
	for kind: int in Kind.size():
		if is_going(kind):
			return true
	return _trip_left > 0.0


# --- the trip ---


func tripping() -> bool:
	return _trip_left > 0.0


## Start the trip, or end the one that is going (the world recovers at
## once).
func trip(on: bool = true) -> void:
	if on == tripping():
		return
	if on:
		_trip_left = trip_bars
		_wake()
	else:
		_recover()


func bars() -> float:
	return trip_bars


func set_bars(to: float) -> void:
	trip_bars = clampf(roundf(to), TRIP_CHOICE.x, TRIP_CHOICE.y)


## How many bars of the trip are left.
func trip_left() -> float:
	return _trip_left


func _trip_on(real: float, clock: DanceClock) -> void:
	var bar: float = SILENT_BAR
	if clock.playing and clock.beats_a_second > 0.0:
		bar = DanceClock.BEATS_A_BAR / clock.beats_a_second
	var was: float = _trip_left
	_trip_left -= real / bar
	if _trip_left <= 0.0:
		_recover()
		return
	var gone: float = 1.0 - _trip_left / maxf(trip_bars, 0.01)
	for kind: int in Kind.size():
		var plan: Vector3 = TRIP_PLAN[kind]
		_tripped[kind] = 0.0
		if gone >= plan.x:
			_tripped[kind] = lerpf(plan.y, plan.z, (gone - plan.x) / maxf(1.0 - plan.x, 0.01))
	# Into its last bar: the picture goes, whatever the dice say.
	if was > 1.0 and _trip_left <= 1.0:
		fx.power = maxf(_tripped[Kind.LOST], 0.01)
		fx.start(GlitchFx.Fit.BOTH)


## The trip is over: what it added is gone, and the lights flash once.
func _recover() -> void:
	_trip_left = 0.0
	_tripped = [0.0, 0.0, 0.0, 0.0]
	if not is_going(Kind.LOST):
		fx.power = 0.0
	if not anything():
		_rest()
	var room: PartyRoom = game.get("room")
	if room != null and room.club != null and PostFx.away < 0.5:
		room.club.fire(RECOVERY_LIGHT)


# --- inside ---


func _wake() -> void:
	if is_inside_tree() and anything():
		set_process(true)


## Nothing is on: the dances' clock and the picture are as without this.
func _rest() -> void:
	var clock: DanceClock = DanceClock.now()
	clock.hold = 0.0
	clock.behind = 0.0
	_behind = 0.0
	_fit_left = 0.0
	_calm_left = 0.0
	fx.power = 0.0
	set_process(false)


## DROPS: in a fit, this frame is held back; between fits, nothing.
func _drop(real: float) -> void:
	if not is_going(Kind.DROPS):
		_fit_left = 0.0
		_calm_left = 0.0
		return
	var hard: float = power(Kind.DROPS)
	if _fit_left > 0.0:
		_fit_left -= real
		if delays:
			OS.delay_msec(int(lerpf(DROP_MSEC.x, DROP_MSEC.y, hard) * _dice.randf_range(0.6, 1.2)))
		if _fit_left <= 0.0:
			_calm_left = lerpf(DROP_EVERY.y, DROP_EVERY.x, hard) * _dice.randf_range(0.6, 1.3)
		return
	_calm_left -= real
	if _calm_left <= 0.0:
		_fit_left = _dice.randf_range(DROP_FOR.x, DROP_FOR.y)


## Whether a fit of DROPS is going on now, for tests.
func dropping() -> bool:
	return _fit_left > 0.0


func _trip_says(_on_now: bool) -> String:
	return "%d bars left" % ceili(_trip_left) if tripping() else ""


func _says(value: float, kind: int) -> String:
	match kind:
		Kind.FRAMES:
			return "%.0f" % lerpf(POSES.x, POSES.y, value)
		Kind.LAG:
			return "%.1f beats" % lerpf(LAG_BEATS.x, LAG_BEATS.y, value)
		Kind.DROPS:
			return "%.0f fps" % (1000.0 / (lerpf(DROP_MSEC.x, DROP_MSEC.y, value) + 16.0))
	return "%d%%" % roundi(value * 100.0)
