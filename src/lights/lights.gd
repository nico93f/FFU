class_name Lights
extends Node3D
## The lights that are things (`main.lights`, iteration 13): the store's
## lights, the level's sockets, and getting one into the other.
##
## The level says where lights may hang (`light_socket` pieces) and where
## the ones that are not hung wait (`light_store`). Every socket has a light
## of its own, of the kind it is meant for (`stock`): hung in it when the
## game starts if the socket says so (the level's default show), otherwise
## lying in the store. With `--all-lights` (or `install_all`) every one of
## them starts hung.
##
## Hanging one. A light that leaves the player's hands is followed for a
## moment (as a cartridge is for the slots, a guest for the star spots):
## - let go of (R) beside a socket within a hand's reach (`DROP_REACH`,
##   `HAND_HIGH`), it is tossed up into it;
## - thrown (R held), it goes to the socket nearest the middle of the
##   picture (`AIM_CONE`, within `THROW_REACH`): its throw is made a throw
##   that gets there, and it is kept on its way (`STEER`);
## - thrown anywhere else it is a thing, and one that happens to fly past an
##   empty socket is caught all the same.
## The socket catches it (`LightSocket.catch`) and lights it on the next bar
## line. While a light is in the hands every empty socket's ring breathes,
## and the one it would go to now is bright (`target`).
##
## Taking one down. Grabbed (F) out of a socket in reach, it is a thing
## again and its light is out of the show at once. A socket out of reach
## gives its light up to anything thrown at it (aimed at like a light, more
## narrowly: `KNOCK_CONE`), or to another light sent there, which takes its
## place.
##
## Putting everything back (H: the sandbox's key, heard here too) lays every
## light that is not hung back in the store; hung ones stay.
##
## Everything here is in the room's space: a child of the game at the origin.

## The command line: the game starts with every light hung.
const ALL_OPTION: String = "--all-lights"
## How many short beams of lights in the hands are drawn at once.
const TORCHES: int = 6
## How often the lights that hang take the kinds' numbers again (frames):
## they may have been tuned.
const DRESS_EVERY: int = 30
## Where a light the god mode panel gives drops from: this far in front of
## the player, this high.
const GIVE_AHEAD: float = 1.7
const GIVE_HEIGHT: float = 2.4
## The kinds' strengths in the god mode panel: each kind's number of
## `LightRig` (its group in `Tunables`) and how far its slider goes.
const GROUP: String = "LightRig"
const STRENGTHS: Array[Array] = [
	[&"mover", "MOVER_LEAD", 24.0],
	[&"wash", "WASH_KICK", 6.0],
	[&"blinder", "BLINDER_FLASH", 36.0],
	[&"laser", "LINE_GLOW", 2.0],
	[&"dancer", "FAN_HAT", 2.5],
	[&"ball", "BALL_KEYS", 4.0],
]

# gdlint: disable=class-variable-name
## Let go of this near a socket across the floor (metres), the socket no
## higher than this over the player's feet: it goes in.
static var DROP_REACH: float = 2.6
static var HAND_HIGH: float = 3.4
## A throw goes to the socket nearest the middle of the picture, if it is
## within this angle of it (radians; up and down count for `AIM_UP` of what
## across does) and no further than `THROW_REACH` from the hands; a socket
## that has a light already counts as this much further from the middle.
static var AIM_CONE: float = 0.4
static var AIM_UP: float = 0.5
static var THROW_REACH: float = 13.0
static var TAKEN_COST: float = 0.15
## Something that is no light, thrown: it goes for a hung light within this
## angle of the middle of the picture, to knock it out.
static var KNOCK_CONE: float = 0.14
## The flight to a socket: metres a second (its time is the distance over
## this, never less than `FLIGHT_LEAST` nor more than `FLIGHT_MOST` seconds),
## and how firmly it is kept on its way (a second's share).
static var FLIGHT_PACE: float = 12.0
static var FLIGHT_LEAST: float = 0.3
static var FLIGHT_MOST: float = 1.2
static var STEER: float = 10.0
## A light this near a socket is caught, and one that left the hands is
## followed for this long (seconds).
static var CATCH_REACH: float = 0.5
static var WATCH_FOR: float = 3.0
## A thing this near a hung light (between their surfaces, about) knocks it
## out, if it flies at least this fast.
static var KNOCK_REACH: float = 0.3
static var KNOCK_PACE: float = 1.5
## A light's lens: how bright in the store, and in the hands at rest and on
## a hit of its part.
static var STORE_GLOW: float = 0.5
static var HAND_GLOW: Vector2 = Vector2(0.6, 3.2)
## The short beam of a light in the hands: how long, how wide at its far
## end, how bright.
static var TORCH: Vector3 = Vector3(2.4, 0.5, 0.75)
# gdlint: enable=class-variable-name


## Something that left the hands a moment ago: where it is going, if
## anywhere, and how long it has been on its way.
class Flight:
	extends RefCounted
	## (A `Variant`: a guest's body may be freed while it is still followed,
	## and a freed thing may not be kept as a `Thing`.)
	var thing: Variant
	var goal: LightSocket = null
	var clock: float = 0.0
	var time: float = 0.0


var pool: LightPool
var player: Player
## The show the sockets light.
var club: ClubShow
## The level's sockets, in its order, and its store (null: it has none).
var sockets: Array[LightSocket] = []
var store: LightStorePiece = null
## Whether the game started with every light hung.
var full: bool = false
## The socket the light in the hands would go to now if thrown, and if let
## go of (null: none).
var target: LightSocket = null
var near: LightSocket = null
## The camera a throw is aimed with: not set, the one that follows the
## player.
var eye: Camera3D = null

var _flying: Array[Flight] = []
var _torch: ClubBeams
var _frame: int = 0
## Which kind the god mode panel's "give me a light" gives (in `LightKinds.IDS`).
var _give: int = 0


func _init(of: Player, room: PartyRoom) -> void:
	player = of
	club = room.club
	pool = LightPool.new()
	add_child(pool)
	for piece: LevelPiece in room.pieces:
		if piece is LightSocketPiece and (piece as LightSocketPiece).socket != null:
			var socket: LightSocket = (piece as LightSocketPiece).socket
			socket.club = club
			socket.number = sockets.size()
			sockets.append(socket)
		elif piece is LightStorePiece and store == null:
			store = piece
	_torch = ClubBeams.new(TORCHES)
	add_child(_torch)
	full = OS.get_cmdline_user_args().has(ALL_OPTION)
	add_to_group(GodBook.GROUP)


func _ready() -> void:
	player.grabber.grabbed.connect(_on_grabbed)
	player.grabber.released.connect(_on_released)
	set_physics_process(false)
	stock()


func _unhandled_input(event: InputEvent) -> void:
	if not player.seated and event.is_action_pressed(Controls.PUT_BACK):
		put_back()


func _process(_delta: float) -> void:
	_frame += 1
	var held: Variant = player.grabber.held
	var in_hands: Thing = held as Thing if is_instance_valid(held) else null
	var light: LightThing = in_hands as LightThing
	target = null
	near = null
	if light != null and not player.seated:
		target = _aimed(light, AIM_CONE, false)
		near = _near(light)
	elif in_hands != null and player.aiming:
		target = _aimed(in_hands, KNOCK_CONE, true)
	for socket: LightSocket in sockets:
		if socket == target or socket == near:
			socket.calling = LightSocket.Call.HOT
		elif light != null:
			socket.calling = LightSocket.Call.OPEN
		else:
			socket.calling = LightSocket.Call.NONE
	_torch.begin()
	for thing: LightThing in pool.lights():
		if thing.socket != null:
			continue
		if thing == light or _in_flight(thing):
			_blink(thing)
		else:
			thing.shine(_glow_of(thing.light), STORE_GLOW)
	# A light that has just come on: a flash of white the way it looks.
	var showing: float = ClubLook.show()
	for socket: LightSocket in sockets:
		var burst: float = socket.coming_on()
		if burst > 0.0 and socket.docked != null and showing > 0.01:
			var out: Vector3 = Vector3.DOWN if socket.docked.light.hangs else socket.aim()
			var flash: Vector2 = LightSocket.BURST_FLASH
			var long: float = ClubShow.reach(socket.mouth(), out, flash.x * (1.5 - burst * 0.5))
			_torch.add(to_local(socket.mouth()), out, long, flash.y, Color.WHITE, burst * showing)
	_torch.end()
	if _frame % DRESS_EVERY == 0:
		for socket: LightSocket in sockets:
			if socket.entry != null and socket.docked != null:
				LightRig.dress(socket.entry, socket.docked.light.id)


## What left the hands: kept on its way to the socket it was sent to, caught
## there, or caught by luck; and what it knocks out.
func _physics_process(delta: float) -> void:
	for flight: Flight in _flying.duplicate():
		if not _valid(flight.thing):
			_flying.erase(flight)
			continue
		var thing: Thing = flight.thing
		var light: LightThing = thing as LightThing
		if thing.held or (light != null and light.socket != null):
			_flying.erase(flight)
			continue
		flight.clock += delta
		if flight.clock > WATCH_FOR or (flight.clock > 0.3 and thing.sleeping):
			_flying.erase(flight)
			continue
		if flight.goal != null and light == null and flight.goal.docked == null:
			flight.goal = null
		if flight.goal != null:
			if _fly_on(flight, delta):
				_flying.erase(flight)
		elif _by_luck(thing):
			_flying.erase(flight)
	if _flying.is_empty():
		set_physics_process(false)


# --- what others ask ---


## A light for every socket, of the kind the socket is meant for: hung in
## it, if the socket starts with it (or the game with every light), or
## lying in its place in the store. Like lies by like there.
func stock() -> void:
	var order: Array[int] = []
	for index: int in sockets.size():
		order.append(index)
	order.sort_custom(_by_kind)
	for place: int in order.size():
		var socket: LightSocket = sockets[order[place]]
		var kind: LightKind = LightKinds.named(socket.suits)
		if kind == null:
			continue
		var thing: LightThing = pool.take_light(kind, Transform3D(Basis.IDENTITY, socket.mouth()))
		if store != null:
			thing.home = store.home_of(place, order.size(), kind.thing.bounds)
		if socket.starts or full:
			socket.insert(thing, true)
		elif thing.has_home():
			thing.go_home()
		else:
			# No store: its light waits nowhere (the level's check says so).
			pool.park(thing)


## Every light that is not hung goes back to its place in the store,
## whatever was being done with it. Hung ones stay.
func put_back() -> void:
	_flying.clear()
	for thing: LightThing in pool.lights():
		if thing.socket != null or not thing.has_home():
			continue
		var held: Variant = player.grabber.held
		if is_instance_valid(held) and held == thing:
			player.grabber.forget()
		if thing.held:
			thing.let_go()
		thing.go_home()


## Every socket gets a light (one of the kind it is meant for, if one is
## free; else any): lit at once, or with `at_once` false on the next bar
## line. For the god mode and the tools.
func install_all(at_once: bool = true) -> void:
	for socket: LightSocket in sockets:
		if socket.docked != null:
			continue
		var thing: LightThing = spare(socket.suits)
		if thing == null:
			thing = spare(&"")
		if thing != null:
			_out_of_hands(thing)
			socket.insert(thing, at_once)


## Every light out of its socket and back in the store (one with no place
## there falls where it hung).
func take_all_down() -> void:
	for socket: LightSocket in sockets:
		var thing: LightThing = socket.docked
		if thing == null:
			continue
		socket.let_out(thing)
		if thing.has_home():
			thing.go_home()
		else:
			thing.let_go()


## A light of that kind (`&""`: of any) that is not hung, or null: one in
## the store before one lying about, never the one in the hands.
func spare(kind: StringName) -> LightThing:
	var lying: LightThing = null
	for thing: LightThing in pool.lights():
		if thing.socket != null or thing.held or (kind != &"" and thing.light.id != kind):
			continue
		if thing.is_home():
			return thing
		if lying == null:
			lying = thing
	return lying


## The socket called that in the level, or null.
func socket_called(called: StringName) -> LightSocket:
	for socket: LightSocket in sockets:
		if socket.called == called:
			return socket
	return null


## How many sockets have a light that is lit.
func lit() -> int:
	var count: int = 0
	for socket: LightSocket in sockets:
		count += 1 if socket.state == LightSocket.State.LIT else 0
	return count


## What the hands can do, as the grabber says it (`hands`), said for a light
## carried where a socket would take it.
func hint_for(hands: String) -> String:
	var held: Variant = player.grabber.held
	if not is_instance_valid(held) or not held is LightThing:
		return hands
	if near != null:
		hands = hands.replace("R  drop it", "R  hang it up").replace(
			"R  put it down", "R  hang it up"
		)
	if target != null:
		hands = hands.replace("hold R  throw it", "hold R  throw it into the socket")
		hands = hands.replace("hold R  kick it", "hold R  kick it into the socket")
	return hands


## In the god mode panel (`GodBook`): every light hung or taken down at
## once, a light of a kind dropped in front of the player, and how strong
## each kind is (the kinds' numbers of `LightRig`, which the TUNE page has in
## full).
func god_entries(book: GodBook) -> void:
	if sockets.is_empty():
		return
	book.page("WORLD")
	book.section("Lights to hang")
	(
		book
		. button(&"lights.hang", "Hang every light", install_all)
		. called("HANG")
		. shown(_hung_says)
		. said("Every socket gets its light at once: the whole show.")
	)
	book.button(&"lights.down", "Take every light down", take_all_down).called("DOWN").said(
		"Every light out of its socket and back in the store."
	)
	book.button(&"lights.give", "Give me a light", give).called("GIVE").when(_give_why).said(
		"A light of the kind chosen below drops in front of you, out of the store."
	)
	book.choice(&"lights.kind", "Which", _kind_names(), _kind, _set_kind).back_to(0).under().said(
		"The kind of light the button above gives."
	)
	for strength: Array in STRENGTHS:
		var kind: LightKind = LightKinds.named(strength[0])
		(
			book
			. slider(
				StringName("lights.strength.%s" % kind.id),
				"How strong: %s" % kind.title,
				0.0,
				strength[2],
				_strength.bind(strength[1]),
				_set_strength.bind(strength[1])
			)
			. apart()
			. said("%s (%s on the TUNE page, with its other numbers)." % [kind.says, strength[1]])
		)


## A light of the kind the god mode panel has chosen (or of `kind`) drops in
## front of the player: one out of the store, or one lying about. Null if
## every one of that kind hangs.
func give(kind: StringName = &"") -> LightThing:
	var thing: LightThing = spare(kind if kind != &"" else LightKinds.IDS[_give])
	if thing == null:
		return null
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * GIVE_AHEAD + Vector3.UP * GIVE_HEIGHT
	# Out of the world and back in where it drops from: a body that is simply
	# moved sweeps what is on its way along.
	pool.remove_child(thing)
	thing.freeze = false
	thing.put(Transform3D(facing, at), Vector3.ZERO, Vector3(1.5, 0.0, 0.8))
	pool.add_child(thing)
	return thing


func _hung_says() -> String:
	return "%d of %d hung" % [lit(), sockets.size()]


func _give_why() -> String:
	var kind: LightKind = LightKinds.named(LightKinds.IDS[_give])
	return "" if spare(kind.id) != null else "every %s hangs" % kind.title


func _kind_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for kind: LightKind in LightKinds.all():
		names.append(kind.title)
	return names


func _kind() -> int:
	return _give


func _set_kind(which: int) -> void:
	_give = clampi(which, 0, LightKinds.IDS.size() - 1)


## One of `LightRig`'s numbers, read and set as the tuning file would
## (`Tunables`), so that the TUNE page's slider of it agrees.
static func _strength(number: String) -> float:
	return float(Tunables.value(GROUP, number))


static func _set_strength(to: float, number: String) -> void:
	Tunables.set_value(GROUP, number, to)


# --- the hands ---


func _on_grabbed(thing: Thing) -> void:
	for flight: Flight in _flying.duplicate():
		if flight.thing == thing:
			_flying.erase(flight)
	var light: LightThing = thing as LightThing
	if light != null and light.socket != null:
		light.socket.let_out(light)


func _on_released(thing: Thing, way: Grabber.Way) -> void:
	if way == Grabber.Way.TOSS_BACK or not _valid(thing):
		return
	var thrown: bool = way in [Grabber.Way.THROW, Grabber.Way.KICK, Grabber.Way.HEAVE]
	var flight: Flight = Flight.new()
	flight.thing = thing
	var light: LightThing = thing as LightThing
	if light != null:
		flight.goal = _aimed(light, AIM_CONE, false) if thrown else null
		if flight.goal == null:
			flight.goal = _near(light)
	elif thrown:
		flight.goal = _aimed(thing, KNOCK_CONE, true)
	else:
		return
	if flight.goal != null:
		var to: Vector3 = _goal_point(flight) - thing.global_position
		flight.time = clampf(to.length() / FLIGHT_PACE, FLIGHT_LEAST, FLIGHT_MOST)
		thing.linear_velocity = _pace_for(to, flight.time, thing)
	_flying.append(flight)
	set_physics_process(true)


## Out of the player's hands without being let go of, if it is in them.
func _out_of_hands(thing: LightThing) -> void:
	var held: Variant = player.grabber.held
	if is_instance_valid(held) and held == thing:
		player.grabber.forget()
	if thing.held:
		thing.let_go()


# --- aiming ---


## The socket a throw of `thing` from the hands goes to: the one nearest
## the middle of the picture, within `cone` of it and in reach. For a light,
## an empty one before one that is taken; for anything else (`knocking`),
## only one whose light it could knock out.
func _aimed(thing: Thing, cone: float, knocking: bool) -> LightSocket:
	var camera: Camera3D = _eye()
	if camera == null:
		return null
	var place: Vector3 = camera.global_position
	var ahead: Vector3 = -camera.global_basis.z.normalized()
	var hands: Vector3 = thing.global_position
	var best: LightSocket = null
	var best_score: float = INF
	for socket: LightSocket in sockets:
		if socket.docked == thing or (knocking and socket.docked == null):
			continue
		if socket.mouth().distance_to(hands) > THROW_REACH:
			continue
		# How far off the middle of the picture it is: across counts in full,
		# up and down for less (the camera cannot look far up, and lights hang
		# high).
		var to: Vector3 = (socket.mouth() - place).normalized()
		var across: float = angle_difference(atan2(-ahead.x, -ahead.z), atan2(-to.x, -to.z))
		var up: float = asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(ahead.y, -1.0, 1.0))
		var angle: float = Vector2(across, up * AIM_UP).length()
		if angle > cone:
			continue
		var score: float = angle + (TAKEN_COST if socket.docked != null and not knocking else 0.0)
		if score < best_score:
			best_score = score
			best = socket
	return best


## The camera the player aims with: the one that follows them (the game's
## `rig`), whatever else is looking on, or the picture's own.
func _eye() -> Camera3D:
	if eye != null and is_instance_valid(eye):
		return eye
	var rig: CameraRig = get_parent().get("rig") as CameraRig if get_parent() != null else null
	if rig != null and rig.camera != null:
		return rig.camera
	return get_viewport().get_camera_3d() if is_inside_tree() else null


## The empty socket a light let go of here goes into: the nearest across
## the floor, within a hand's reach.
func _near(thing: Thing) -> LightSocket:
	var feet: Vector3 = player.global_position
	var best: LightSocket = null
	var closest: float = DROP_REACH
	for socket: LightSocket in sockets:
		if socket.docked != null:
			continue
		var over: float = socket.mouth().y - feet.y
		if over > HAND_HIGH or over < 0.5:
			continue
		var off: Vector3 = socket.mouth() - thing.global_position
		var across: float = Vector2(off.x, off.z).length()
		if across < closest:
			closest = across
			best = socket
	return best


## Where something sent to a socket is going: for a light, where its middle
## is once it hangs; for anything else, the light that hangs there.
func _goal_point(flight: Flight) -> Vector3:
	var socket: LightSocket = flight.goal
	var light: LightThing = flight.thing as LightThing
	if light == null:
		return socket.docked.global_position if socket.docked != null else socket.mouth()
	if light.light.hangs:
		return socket.mouth() + Vector3.DOWN * light.light.tail.y
	return socket.mouth() + socket.aim() * light.light.tail.z


## How fast something has to leave to be `to` from where it is in `time`
## seconds, with the world's weight on it.
static func _pace_for(to: Vector3, time: float, thing: Thing) -> Vector3:
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var fall: float = usual * Gravity.level * thing.gravity_scale
	return to / time + Vector3.UP * (0.5 * fall * time)


## Keep something on its way to its socket. Returns whether its flight is
## over: caught, its goal knocked out, or missed.
func _fly_on(flight: Flight, delta: float) -> bool:
	var thing: Thing = flight.thing
	var light: LightThing = thing as LightThing
	var to: Vector3 = _goal_point(flight) - thing.global_position
	var left: float = flight.time - flight.clock
	var reach: float = CATCH_REACH if light != null else KNOCK_REACH + thing.kind.radius
	if to.length() < reach or (left <= 0.0 and to.length() < reach * 2.5):
		if light != null:
			flight.goal.catch(light)
		else:
			flight.goal.knock_out(thing.linear_velocity * 0.4 + Vector3.UP * 1.5)
			thing.linear_velocity *= -0.25
		return true
	if left < -0.5:
		# It never got there: a thing like any other from here on.
		flight.goal = null
		return false
	var wanted: Vector3 = _pace_for(to, maxf(left, 0.06), thing).limit_length(30.0)
	thing.linear_velocity = thing.linear_velocity.lerp(wanted, 1.0 - exp(-STEER * delta))
	thing.sleeping = false
	return false


## Something flying with nowhere to go: a light that passes an empty socket
## is caught, and whatever hits a hung light knocks it out. Returns whether
## either happened.
func _by_luck(thing: Thing) -> bool:
	var light: LightThing = thing as LightThing
	var at: Vector3 = thing.global_position
	for socket: LightSocket in sockets:
		if socket.docked == null:
			if light != null and socket.mouth().distance_to(at) < CATCH_REACH:
				socket.catch(light)
				return true
			continue
		if socket.docked == thing or thing.linear_velocity.length() < KNOCK_PACE:
			continue
		var gap: float = socket.docked.global_position.distance_to(at)
		if gap < KNOCK_REACH + thing.kind.radius * 0.7 + socket.docked.kind.radius * 0.5:
			socket.knock_out(thing.linear_velocity * 0.4 + Vector3.UP * 1.5)
			thing.linear_velocity *= -0.25
			return true
	return false


func _in_flight(thing: Thing) -> bool:
	for flight: Flight in _flying:
		if flight.thing == thing:
			return true
	return false


# --- looks ---


## A light in the hands (or in the air): its lens blinks with its part of
## the song, and it throws a short beam of its own into the haze.
func _blink(thing: LightThing) -> void:
	var kind: LightKind = thing.light
	var level: float = 0.0
	if Music.playing:
		match kind.id:
			&"blinder":
				if posmod(Music.bar_count, maxi(LightRig.BLINDER_BARS, 1)) == 0:
					level = clampf(1.0 - Music.bar_phase * 3.0, 0.0, 1.0)
			&"laser":
				var bars: int = maxi(LightRig.LINE_BARS, 1)
				level = 1.0 if posmod(Music.bar_count, bars) == LightRig.LINE_BAR % bars else 0.0
			_:
				level = Music.level(kind.follows) if kind.follows != &"" else 0.0
	var tint: Color = _glow_of(kind)
	thing.shine(tint, lerpf(HAND_GLOW.x, HAND_GLOW.y, level))
	var showing: float = ClubLook.show() * ClubShow.in_hall(thing.global_position)
	if showing < 0.01:
		return
	if kind.id == &"dancer":
		tint = Color.from_hsv(fposmod(Music.beat_phase + Music.bar_count * 0.37, 1.0), 0.8, 1.0)
	var bright: float = (0.25 + 0.75 * level) * TORCH.z * showing
	_torch.add(to_local(thing.nose_at()), thing.looks(), TORCH.x, TORCH.y, tint, bright)


## The colour of a kind's lens off the wall: its own, or one of the show's
## two of the moment.
static func _glow_of(kind: LightKind) -> Color:
	if kind.glow != Color.BLACK:
		return kind.glow
	return ClubLook.colour(0 if kind.id == &"mover" else 1)


## Like by like in the store: the sockets in the order of the kinds they
## are meant for, and in the level's order among those.
func _by_kind(a: int, b: int) -> bool:
	var first: int = LightKinds.IDS.find(sockets[a].suits)
	var second: int = LightKinds.IDS.find(sockets[b].suits)
	return a < b if first == second else first < second


## Whether a thing this remembers is still in the room. (A `Variant`: a
## freed one may not be passed as a `Thing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as Thing).is_inside_tree()
