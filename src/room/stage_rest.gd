class_name StageRest
extends Node
## The hall's instruments (the stage's twelve, the laptop, the booth) light
## themselves, move their parts and draw their screens only while they can
## be seen, as the studio's do (`Studio._rest_unless_seen`), and only a frame
## in `SLOW_EVERY` while they are seen from across the hall. Iteration 9,
## package F: the instruments were most of the frame wherever the stage was
## near or in the picture (17 ms of 22 on the stand at 400 guests, with the
## camera looking out over the crowd and the instruments behind it; 10 of 17
## from the dance floor, 15 m off, where a pad is a few pixels).
##
## Seen is: the camera within `ALWAYS` of it (it is all but inside it), or it
## in the picture, as a ball round it, with a margin. Within `FULL_WITHIN`
## and seen it is awake, as it always was. Seen from further off it is slow:
## everything of it is run one frame in `SLOW_EVERY` (they take turns), so
## its lights follow the song a third as often and what fades fades slower,
## at a distance where nobody can tell. Not seen it rests: it is not run at
## all, and its screens are not drawn (it shows what it last showed). Woken,
## it lights itself again at once (everything it shows it reads from the
## song), and its screens come back as near as `GearScreen` draws them.
##
## Its screen, a picture of the song's state drawn afresh each time (about a
## millisecond a frame each), is drawn every frame only while it is being
## played (`Instrument.focused`); seen from anywhere else, near enough to be
## drawn at all (`GearScreen.DRAWN_WITHIN`), one frame in `SCREEN_EVERY`,
## by turns: it shows the same, a step of the song at a time.
##
## Whatever it is, its slot goes on every frame (a cartridge on its way in
## lands, and pours: `GearSlot`) and so do its solids (switched off they
## would leave the physics world, and the player could walk through it).
## What it plays is the song's and never stops: this is only the picture.

enum State { AWAKE, SLOW, RESTING }

## How often it looks again, in frames: an instrument turned to is lit
## again within that (its screen shows what it last showed meanwhile).
const LOOK_EVERY: int = 2
## An instrument this near the camera (its middle, in metres) is awake
## whichever way the camera looks: the camera is all but inside it.
const ALWAYS: float = 1.0
## How much wider than the picture the cone is that counts as seen, in
## radians, and how much bigger than its parts the ball round an
## instrument is, in metres: whatever is about to come into the picture is
## awake before it does.
const VIEW_MARGIN: float = 0.2
const BALL_MARGIN: float = 0.5

# gdlint: disable=class-variable-name
## Seen from within this (metres) it is awake; from further off, slow.
static var FULL_WITHIN: float = 9.0
## A slow instrument is run one frame in this many, and the screen of one
## nobody is playing is drawn one frame in this many (1: every frame).
static var SLOW_EVERY: int = 3
static var SCREEN_EVERY: int = 3
## The screen of a calm instrument looks for a change one frame in this many.
static var CALM_SCREEN_EVERY: int = 6
## Within this of the player (metres, to the instrument's middle) an
## instrument mirrors every note while only the near ones do (`near_only`).
static var MIRROR_WITHIN: float = 3.3
# gdlint: enable=class-variable-name

## The instruments it looks after.
var instruments: Array[Node3D] = []:
	set(value):
		instruments = value
		_found = false
## How many rest and how many are slow right now, for measuring and tests.
var resting: int = 0
var slow: int = 0
## Whether the screens of instruments nobody plays are drawn by turns (off
## for measuring what that saves: `rave-off=screen-turns`).
var screens_by_turns: bool = true
## Whether only the instrument the player is at and those within
## `MIRROR_WITHIN` of them mirror every note, the others going with the
## music cheaply (`Instrument.calm`: iteration 17, package F; god mode's
## "Only the near instruments mirror every note").
var near_only: bool = true:
	set(on):
		near_only = on
		if is_inside_tree():
			_look()
## How many are calm right now, for measuring and tests.
var calm: int = 0
## The simplifications of the stage's instruments and their switches
## (`StageCost`: their own lights, from far away).
var cost: StageCost

var _frames: int = 0
var _found: bool = false
## Each instrument's slot and solids (what goes on whatever it is), its
## screens, its middle and its size (in its own space), and what it is.
var _kept: Array[Array] = []
var _screens: Array[Array] = []
var _middles: PackedVector3Array = PackedVector3Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
var _states: PackedByteArray = PackedByteArray()


func _init() -> void:
	# Before the instruments, so that a slow one's turn is this frame.
	process_priority = -100


## Its instruments are given before it enters the tree (`Main`): the
## simplifications find theirs among them.
func _ready() -> void:
	cost = StageCost.new(self)
	add_child(cost)


func _process(_delta: float) -> void:
	_frames += 1
	if instruments.is_empty():
		return
	if _frames % LOOK_EVERY == 0:
		_look()
	var camera: Camera3D = get_viewport().get_camera_3d()
	for index: int in _states.size():
		var instrument: Node3D = instruments[index]
		if not is_instance_valid(instrument):
			continue
		# The slow ones take turns.
		if _states[index] == State.SLOW:
			var turn: bool = (_frames + index) % maxi(SLOW_EVERY, 1) == 0
			instrument.process_mode = (
				Node.PROCESS_MODE_INHERIT if turn else Node.PROCESS_MODE_DISABLED
			)
		elif _states[index] == State.AWAKE and camera != null:
			_draw_screens(index, _played(instrument) or not screens_by_turns, camera)


## Whether this is what the player is at (`Main.focused`: the booth has no
## `focused` of its own).
func _played(instrument: Node3D) -> bool:
	return (
		instrument.get("focused") == true
		or (get_parent() != null and get_parent().get("focused") == instrument)
	)


## Whether a ball of `radius` round `middle` is in a cone from `eye` along
## `ahead`, `half` wide (radians), or within `ALWAYS` of the eye.
static func sees(eye: Vector3, ahead: Vector3, half: float, middle: Vector3, radius: float) -> bool:
	var to: Vector3 = middle - eye
	var away: float = to.length()
	if away < ALWAYS or away <= radius:
		return true
	var off: float = acos(clampf(to.dot(ahead) / away, -1.0, 1.0))
	return off <= half + asin(clampf(radius / away, 0.0, 1.0))


## This instrument is about to be played: awake now, before the first key or
## click reaches it, whatever the camera last saw (and while it is played,
## `_look` keeps it so).
func wake(instrument: Node3D) -> void:
	var index: int = instruments.find(instrument)
	if index < 0 or index >= _states.size():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	_become(index, State.AWAKE, camera.global_position if camera != null else Vector3.ZERO)


## Whether this instrument rests now (not seen), and whether it is slow.
func rests(instrument: Node3D) -> bool:
	return _state_of(instrument) == State.RESTING


func is_slow(instrument: Node3D) -> bool:
	return _state_of(instrument) == State.SLOW


func _state_of(instrument: Node3D) -> int:
	var index: int = instruments.find(instrument)
	return _states[index] if index >= 0 and index < _states.size() else State.AWAKE


## The screens of an awake instrument: every frame while it is played, a
## frame in `SCREEN_EVERY` otherwise (by turns), as near as `GearScreen`
## draws them at all (further off it has them off itself). A calm one's
## (`Instrument.calm`, which change on the bar) a frame in `CALM_SCREEN_EVERY`:
## their bar's change spread over a few frames, not all twelve in one.
func _draw_screens(index: int, played: bool, camera: Camera3D) -> void:
	var every: int = SCREEN_EVERY
	if instruments[index].get("calm") == true:
		every = CALM_SCREEN_EVERY
	var turn: bool = played or (_frames + index) % maxi(every, 1) == 0
	var eye: Vector3 = camera.global_position
	for viewport: Variant in _screens[index]:
		if not is_instance_valid(viewport):
			continue
		var screen: GearScreen = (viewport as Node).get_parent() as GearScreen
		if screen == null or eye.distance_to(screen.global_position) >= GearScreen.DRAWN_WITHIN:
			continue
		# Its face draws the picture as it is processed; the viewport keeps it.
		screen.face.process_mode = (
			Node.PROCESS_MODE_INHERIT if turn else Node.PROCESS_MODE_DISABLED
		)
		if screen.on_demand:
			# Its face asks for the picture when what it shows changes
			# (iteration 17, package F): it only looks on its turns.
			continue
		var mode: SubViewport.UpdateMode = SubViewport.UPDATE_DISABLED
		if turn:
			mode = SubViewport.UPDATE_ALWAYS if played else SubViewport.UPDATE_ONCE
		(viewport as SubViewport).render_target_update_mode = mode


## Where the camera is, and what each instrument is from there.
func _look() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	if not _found:
		_find()
	var eye: Vector3 = camera.global_position
	var ahead: Vector3 = -camera.global_transform.basis.z
	var size: Vector2 = get_viewport().get_visible_rect().size
	var corner: float = sqrt(1.0 + pow(size.x / maxf(size.y, 1.0), 2.0))
	var half: float = atan(tan(deg_to_rad(camera.fov) * 0.5) * corner) + VIEW_MARGIN
	# Who is near is the player's, not the camera's: where they stand.
	var player: Node3D = get_parent().get("player") as Node3D if get_parent() != null else null
	var standing: Vector3 = player.global_position if player != null else eye
	resting = 0
	slow = 0
	calm = 0
	for index: int in instruments.size():
		var instrument: Node3D = instruments[index]
		if not is_instance_valid(instrument) or not instrument.is_inside_tree():
			continue
		var middle: Vector3 = instrument.global_transform * _middles[index]
		var state: State = State.RESTING
		var played: bool = _played(instrument)
		if played:
			state = State.AWAKE
		elif sees(eye, ahead, half, middle, _radii[index] + BALL_MARGIN):
			state = State.AWAKE if eye.distance_to(middle) < FULL_WITHIN else State.SLOW
		_become(index, state, eye)
		resting += 1 if state == State.RESTING else 0
		slow += 1 if state == State.SLOW else 0
		var played_instrument: Instrument = instrument as Instrument
		if played_instrument != null:
			var near: bool = played or _flat(standing).distance_to(_flat(middle)) < MIRROR_WITHIN
			played_instrument.calm = near_only and not near
			calm += 1 if played_instrument.calm else 0


func _become(index: int, state: State, eye: Vector3) -> void:
	var was: int = _states[index]
	if was == state:
		return
	_states[index] = state
	var instrument: Node3D = instruments[index]
	if not is_instance_valid(instrument):
		return
	var awake: bool = state == State.AWAKE
	# (A slow one is switched on and off by turns, in `_process`.)
	if state != State.SLOW:
		instrument.process_mode = (
			Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
		)
	if awake or was == State.AWAKE:
		for kept: Node in _kept[index]:
			if is_instance_valid(kept):
				kept.process_mode = (
					Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_PAUSABLE
				)
	# Its screens: not drawn while it rests, and woken as each would have it
	# (`GearScreen`: within `DRAWN_WITHIN` of the camera), which it goes on
	# deciding itself from then on.
	if state != State.RESTING and was != State.RESTING:
		return
	for viewport: Variant in _screens[index]:
		if not is_instance_valid(viewport):
			continue
		var screen: Node3D = (viewport as Node).get_parent() as Node3D
		var drawn: bool = (
			state != State.RESTING
			and screen != null
			and eye.distance_to(screen.global_position) < GearScreen.DRAWN_WITHIN
		)
		wake_screen(viewport as SubViewport, drawn)


## A screen woken (`on`, drawn every frame from now) or put to rest: one
## drawn on demand (`GearScreen.on_demand`) is drawn once now, for what
## changed while it rested, and then as its face asks (iteration 17,
## package F).
static func wake_screen(viewport: SubViewport, on: bool) -> void:
	var screen: GearScreen = viewport.get_parent() as GearScreen
	if not on:
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif screen != null and screen.on_demand:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		screen.face.queue_redraw()
	else:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Each instrument's slots, solids and screens, and the ball round its
## parts.
func _find() -> void:
	_found = true
	_kept.clear()
	_screens.clear()
	_middles.clear()
	_radii.clear()
	_states.clear()
	for instrument: Node3D in instruments:
		var kept: Array = []
		var screens: Array = []
		var box: AABB = AABB()
		var first: bool = true
		if is_instance_valid(instrument):
			var back: Transform3D = instrument.global_transform.affine_inverse()
			# Not what is only there while it is played: the hands, whose
			# noodles say they reach metres all round.
			var hands: Array[Node] = instrument.find_children("*", "GearHands", true, false)
			for node: Node in instrument.find_children("*", "", true, false):
				if node is GearSlot or node is CollisionObject3D:
					# (A slot's own parts follow it.)
					if not _within(node, kept):
						kept.append(node)
				elif node is SubViewport:
					screens.append(node)
				elif node is GeometryInstance3D and not _within(node, hands):
					var part: GeometryInstance3D = node
					var seen: AABB = back * part.global_transform * part.get_aabb()
					box = seen if first else box.merge(seen)
					first = false
		_kept.append(kept)
		_screens.append(screens)
		_middles.append(box.get_center())
		_radii.append(box.size.length() * 0.5)
		_states.append(State.AWAKE)


## A point on the floor's plane: how near the player is, not how high.
static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _within(node: Node, those: Array) -> bool:
	for other: Node in those:
		if other.is_ancestor_of(node):
			return true
	return false
