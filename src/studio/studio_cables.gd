class_name StudioCables
extends Node3D
## The studio's cables (iteration 15, package E): a real cable from each
## easy machine into the real instrument it writes into, plugged at the
## start into its usual one (the Lug into SYNTH 1, the Chord Bar into SYNTH
## 2, the Crank into SYNTH 3: `Studio.USUAL_SYNTH`; the Bop Pot into the drum
## machine), and a jack on every synthesizer of the line-up and on the drum
## machine. It is `studio.cables`.
##
## Re-plugging, with the hands the player grabs things with:
## - F at a plug (in a jack or lying about) takes it: out of its jack, the
##   machine writes nowhere from then on and says so;
## - carried (the cable trailing and stretching, `CableRope`), it is let go
##   of (R) beside a jack within reach (`NEAR`), or E there: it goes in;
##   thrown (R held) at a jack in the middle of the picture (`AIM`), it flies
##   there; let go of anywhere else it falls and lies;
## - a synthesizer's jack takes the cables that write notes, the drum
##   machine's the Bop Pot's: a plug of the other kind is refused, plainly
##   (it bounces off, and the jack's sign says so in red);
## - one plug a jack: another sent there knocks the first out, which falls.
## H plugs every plug that is in no jack back where it started; the god
## mode panel plugs them all back (`studio.cables.back`). Nothing of it is
## saved: every game starts with the usual cables, and a song does not
## carry them.
##
## Everything here is in the studio's own space: a child of the studio.

## Where each easy machine's sign and socket stand, in the machine's own
## space (on its far edge, on the side its usual instrument is), and what
## it is called on its cable.
## Since iteration 15's package F each stands over the machine's lamps and
## TAKE BACK (`PlugPanel`), as `auditions/2026-11-29-easy-inputs/` draws it.
## The Mouth Choir's (iteration 16, package G) stands on its heads' riser at
## the right, over its lamps.
const OUTS: Dictionary[String, Array] = {
	"lug": [Vector3(0.335, 1.08, -0.5), "LUG"],
	"chord_bar": [Vector3(0.575, 0.88, -0.52), "CHORD BAR"],
	"crank": [Vector3(-0.47, 0.9, -0.335), "CRANK"],
	"pot": [Vector3(-0.735, 0.885, -0.32), "BOP POT"],
	"mouth_choir": [ChoirBody.INTO_AT, "MOUTH CHOIR"],
}
## The synthesizer (an index into the line-up) the Mouth Choir is plugged
## into at the start: SYNTH 4, the one the others leave free; and the way its
## cable is laid there along the floor, in the studio's own space: behind the
## drum machine's table, down the room's right side past its end, and across
## in front of SYNTH 4 (`GearCable.via`): a straight line there goes through
## the drum machine's table.
const CHOIR_SYNTH: int = 3
const CHOIR_VIA: Array[Vector3] = [Vector3(4.2, 0.0, 18.75), Vector3(4.35, 0.0, 16.6)]
## Where a synthesizer's jack stands, in its own space: at its left end,
## beside the keys, its socket to the player's side. The drum machine's, on
## the right front corner of its table.
const SYNTH_JACK: Vector3 = Vector3(-KeyboardBody.HALF_WIDTH - 0.068, 0.74, 0.2)
## Its sign stands this far outwards of the box's middle: clear of the
## synthesizer's case and of the one beside it.
const SYNTH_SIGN_ASIDE: float = -0.03
const DRUMS_JACK: Vector3 = Vector3(DrumBody.TABLE.x / 2.0 - 0.075, DrumBody.TABLE_TOP, 0.43)
## What the god mode panel's button says it does.
const BACK_SAYS: String = (
	"The Lug's into SYNTH 1, the Chord Bar's into SYNTH 2, the Crank's into SYNTH 3,"
	+ " the Bop Pot's into the drum machine, the Mouth Choir's into SYNTH 4."
)

# gdlint: disable=class-variable-name
## A plug let go of (R, or E) within this of a jack, across the floor from
## the player, goes in; no further up or down than `NEAR_HIGH`.
static var NEAR: float = 1.5
static var NEAR_HIGH: float = 1.6
## A plug thrown goes to the jack nearest the middle of the picture, within
## this angle of it (radians) and this far from the hands.
static var AIM: float = 0.3
static var THROW_REACH: float = 9.0
## The flight into a jack: metres a second, never shorter or longer than
## these (seconds), how firmly it is kept on its way, and how near the mouth
## it is caught.
static var FLIGHT_PACE: float = 8.0
static var FLIGHT_LEAST: float = 0.22
static var FLIGHT_MOST: float = 0.9
static var STEER: float = 12.0
static var CATCH: float = 0.12
# gdlint: enable=class-variable-name


## A plug on its way to a jack.
class Flight:
	extends RefCounted
	var thing: PlugThing
	var goal: CableJack
	var clock: float = 0.0
	var time: float = 0.3


var studio: Studio
var pool: PlugPool
var room: CableRoom = CableRoom.new()
## Every cable, and every jack.
var cables: Array[GearCable] = []
var jacks: Array[CableJack] = []
## The jack the plug in the hands would go into if let go of now, and if
## thrown (null: none).
var near: CableJack = null
var target: CableJack = null
## Whose hands: set once the player is made.
var player: Player = null:
	set(who):
		player = who
		for cable: GearCable in cables:
			cable.player = who
		if who != null:
			who.grabber.grabbed.connect(_on_grabbed)
			who.grabber.released.connect(_on_released)
## Other nodes whose furniture the cables lie round (the library of
## cartridges), besides the studio: given before the first physics frame.
var also_solid: Array[Node] = []
## The camera a throw is aimed with: not set, the viewport's.
var eye: Camera3D = null

var _flights: Array[Flight] = []
var _gathered: bool = false


func _init(of: Studio) -> void:
	studio = of
	name = "Cables"
	pool = PlugPool.new()
	add_child(pool)


func _ready() -> void:
	room.floor_y = studio.global_position.y
	for synth: SynthKeyboard in studio.synths:
		var tint: Color = synth.music.song.tracks[synth.track].color
		_jack(synth, CableJack.Kind.SYNTH, synth.called(), SYNTH_JACK, tint, SYNTH_SIGN_ASIDE)
	var drums: DrumMachine = studio.drums
	var kick: Color = drums.music.song.tracks[drums.wipes()[0]].color
	_jack(drums, CableJack.Kind.DRUMS, "DRUM MACHINE", DRUMS_JACK, kick, 0.0)
	var easy: Array = [studio.lug, studio.chord_bar, studio.crank, studio.pot]
	var usual: Array[CableJack] = []
	for index: int in Studio.USUAL_SYNTH.size():
		usual.append(jacks[Studio.USUAL_SYNTH[index]])
	usual.append(jacks[jacks.size() - 1])
	var keys: Array[String] = ["lug", "chord_bar", "crank", "pot"]
	# The Mouth Choir, into SYNTH 4 (in a studio of fewer synthesizers it has
	# no cable, and writes SYNTH 4's track by its id).
	if is_instance_valid(studio.mouth_choir) and CHOIR_SYNTH < studio.synths.size():
		easy.append(studio.mouth_choir)
		usual.append(jacks[CHOIR_SYNTH])
		keys.append("mouth_choir")
	for index: int in easy.size():
		var machine: Instrument = easy[index]
		var kind: CableJack.Kind = (
			CableJack.Kind.DRUMS if machine is BopPot else CableJack.Kind.SYNTH
		)
		var made: GearCable = GearCable.new(
			machine, machine.get("plug"), OUTS[keys[index]][1], kind
		)
		made.out.position = OUTS[keys[index]][0]
		machine.add_child(made.out)
		made.room = room
		made.usual = usual[index]
		if keys[index] == "mouth_choir":
			for point: Vector3 in CHOIR_VIA:
				made.via.append(studio.transform * point)
		made.process_physics_priority = 10
		add_child(made)
		made.lay(made.usual, pool)
		cables.append(made)
	set_process(true)


func _unhandled_input(event: InputEvent) -> void:
	if player == null or player.seated:
		return
	if event.is_action_pressed(Controls.PUT_BACK):
		put_back_loose()
	elif event.is_action_pressed(Controls.INTERACT) and held() != null and near != null:
		# E with a plug in the hands beside a jack: into it, as a let go
		# would, and the gear in reach is not sat at (the plug would be tossed
		# over the shoulder).
		var thing: PlugThing = held()
		player.grabber.forget()
		thing.let_go(player.velocity)
		_send(thing, near)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not _gathered:
		_gathered = true
		var roots: Array[Node] = [studio]
		roots.append_array(also_solid)
		room.gather(roots)
	_let_go_of_orphans()
	for flight: Flight in _flights.duplicate():
		if _fly_on(flight, delta):
			_flights.erase(flight)


func _process(_delta: float) -> void:
	var thing: PlugThing = held()
	near = null
	target = null
	if thing != null and player != null:
		near = _near(thing.cable)
		target = _aimed(thing)
	for jack: CableJack in jacks:
		if thing == null or not jack.takes(thing.cable):
			jack.call_for(CableJack.Call.NONE)
		elif jack == near or jack == target:
			jack.call_for(CableJack.Call.HOT)
		else:
			jack.call_for(CableJack.Call.OPEN)


# --- what others ask ---


## The plug in the player's hands, or null.
func held() -> PlugThing:
	if player == null:
		return null
	var thing: Variant = player.grabber.held
	return thing as PlugThing if is_instance_valid(thing) else null


## The cable that comes out of that machine, or null.
func cable_of(machine: Instrument) -> GearCable:
	for cable: GearCable in cables:
		if cable.machine == machine:
			return cable
	return null


## The jack on that instrument, or null.
func jack_on(instrument: Instrument) -> CableJack:
	for jack: CableJack in jacks:
		if jack.instrument == instrument:
			return jack
	return null


## Every cable back where it started (the god mode panel).
func put_back_all() -> void:
	for cable: GearCable in cables:
		_home(cable)


## Every plug that is in no jack (lying about, flying, in the hands) back
## where it started (H): ones plugged in somewhere stay.
func put_back_loose() -> void:
	for cable: GearCable in cables:
		if cable.jack == null:
			_home(cable)


## How many cables are where they started.
func at_home() -> int:
	var count: int = 0
	for cable: GearCable in cables:
		count += 1 if cable.is_home() else 0
	return count


## What the hands can do, as the grabber says it (`hands`), said for a plug
## in them beside a jack or aimed at one, or a plug in a jack in reach.
func hint_for(hands: String) -> String:
	var thing: PlugThing = held()
	if thing == null:
		# (A `Variant`: what the hands aimed at may be a guest freed since.)
		var aimed: Variant = player.grabber.target if player != null else null
		if is_instance_valid(aimed) and aimed is PlugThing and (aimed as PlugThing).jack != null:
			return hands.replace("F  grab", "F  unplug")
		return hands
	if near != null:
		var into: String = "R  plug it into %s" % near.called
		if not near.takes(thing.cable):
			var only: String = "drum cables" if near.kind == CableJack.Kind.DRUMS else "no drums"
			into = "R  drop it (%s takes %s)" % [near.called, only]
		hands = hands.replace("R  drop it", into).replace("R  put it down", into)
	if target != null and target.takes(thing.cable):
		hands = hands.replace("hold R  throw it", "hold R  throw it into %s" % target.called)
		hands = hands.replace("hold R  kick it", "hold R  kick it into %s" % target.called)
	return hands


## In the god mode panel (`GodBook`), in the section the studio opened ("The
## easy machines"): every cable back where it started, and where they are.
func god_entries(book: GodBook) -> void:
	(
		book
		. button(&"studio.cables.back", "The cables", put_back_all)
		. called("PLUG BACK")
		. shown(_where)
		. said(BACK_SAYS)
	)


# --- inside ---


func _jack(
	on: Instrument, kind: CableJack.Kind, called: String, at: Vector3, tint: Color, aside: float
) -> void:
	var made: CableJack = CableJack.new(on, kind, called, tint, aside)
	made.position = at
	on.add_child(made)
	jacks.append(made)


func _where() -> String:
	return "%d of %d where they start" % [at_home(), cables.size()]


## A cable back into its usual jack: out of the hands first, and whatever
## other cable is in that jack back into its own.
func _home(cable: GearCable) -> void:
	_out_of_hands(cable.thing)
	for flight: Flight in _flights.duplicate():
		if flight.thing == cable.thing:
			_flights.erase(flight)
	var home: CableJack = cable.usual
	var other: GearCable = home.docked
	if other != null and other != cable:
		other.pull_out()
		cable.plug_in(home)
		cable.relay()
		_home(other)
		return
	cable.plug_in(home)
	cable.relay()


func _out_of_hands(thing: PlugThing) -> void:
	if player != null and is_instance_valid(player.grabber.held) and player.grabber.held == thing:
		player.grabber.forget()
	if thing.held:
		thing.let_go()


## A plug the hands were made to forget without letting go of (the sandbox's
## H, the god mode's put back) would hang in the air for ever: it is let go.
func _let_go_of_orphans() -> void:
	for cable: GearCable in cables:
		var thing: PlugThing = cable.thing
		if thing == null or not thing.held:
			continue
		if (
			player == null
			or not is_instance_valid(player.grabber.held)
			or player.grabber.held != thing
		):
			thing.let_go()


## The jack nearest the player across the floor, within reach (not the one
## that cable is in already).
func _near(of: GearCable) -> CableJack:
	var feet: Vector3 = player.global_position
	var best: CableJack = null
	var closest: float = NEAR
	for jack: CableJack in jacks:
		var mouth: Vector3 = jack.mouth()
		if absf(mouth.y - feet.y) > NEAR_HIGH:
			continue
		var across: float = Vector2(mouth.x - feet.x, mouth.z - feet.z).length()
		if across < closest and jack.docked != of:
			closest = across
			best = jack
	return best


## The jack a throw goes to: the one that takes it nearest the middle of the
## picture, within `AIM` of it and in reach.
func _aimed(thing: PlugThing) -> CableJack:
	var camera: Camera3D = _eye()
	if camera == null:
		return null
	var from: Vector3 = camera.global_position
	var ahead: Vector3 = -camera.global_basis.z.normalized()
	var best: CableJack = null
	var best_angle: float = AIM
	for jack: CableJack in jacks:
		if not jack.takes(thing.cable) or jack.docked == thing.cable:
			continue
		if jack.mouth().distance_to(thing.global_position) > THROW_REACH:
			continue
		var angle: float = ahead.angle_to(jack.mouth() - from)
		if angle < best_angle:
			best_angle = angle
			best = jack
	return best


func _eye() -> Camera3D:
	if eye != null and is_instance_valid(eye):
		return eye
	var rig: CameraRig = (
		studio.get_parent().get("rig") as CameraRig if studio.get_parent() != null else null
	)
	if rig != null and rig.camera != null:
		return rig.camera
	return get_viewport().get_camera_3d() if is_inside_tree() else null


# --- the hands ---


## A plug taken: out of its jack, and on its way nowhere.
func _on_grabbed(thing: Thing) -> void:
	var plug_thing: PlugThing = thing as PlugThing
	if plug_thing == null:
		return
	for flight: Flight in _flights.duplicate():
		if flight.thing == plug_thing:
			_flights.erase(flight)
	plug_thing.cable.pull_out()


## A plug let go of: into the jack beside the player, or the one thrown at.
func _on_released(thing: Thing, way: Grabber.Way) -> void:
	var plug_thing: PlugThing = thing as PlugThing
	if plug_thing == null or way == Grabber.Way.TOSS_BACK:
		return
	var thrown: bool = way in [Grabber.Way.THROW, Grabber.Way.KICK, Grabber.Way.HEAVE]
	var goal: CableJack = _aimed(plug_thing) if thrown else null
	if goal == null and player != null:
		goal = _near(plug_thing.cable)
	if goal != null:
		_send(plug_thing, goal)


## Off to a jack: its throw made one that gets there.
func _send(thing: PlugThing, goal: CableJack) -> void:
	var flight: Flight = Flight.new()
	flight.thing = thing
	flight.goal = goal
	var to: Vector3 = goal.mouth() - thing.global_position
	flight.time = clampf(to.length() / FLIGHT_PACE, FLIGHT_LEAST, FLIGHT_MOST)
	thing.linear_velocity = _pace_for(to, flight.time, thing)
	thing.sleeping = false
	_flights.append(flight)


## Keep a plug on its way; caught (or refused) at the jack's mouth. Returns
## whether its flight is over.
func _fly_on(flight: Flight, delta: float) -> bool:
	var thing: PlugThing = flight.thing
	if not is_instance_valid(thing) or thing.held or thing.jack != null:
		return true
	flight.clock += delta
	# Aimed at the mouth from in front of it, so it goes in straight.
	var mouth: Vector3 = flight.goal.mouth() + flight.goal.out() * 0.02
	var to: Vector3 = mouth - thing.global_position
	if to.length() < CATCH or (flight.clock > flight.time and to.length() < CATCH * 3.0):
		_arrive(flight)
		return true
	if flight.clock > flight.time + 0.5:
		return true
	var left: float = maxf(flight.time - flight.clock, 0.05)
	var wanted: Vector3 = _pace_for(to, left, thing).limit_length(20.0)
	thing.linear_velocity = thing.linear_velocity.lerp(wanted, 1.0 - exp(-STEER * delta))
	thing.sleeping = false
	return false


## At the jack: in, or refused.
func _arrive(flight: Flight) -> void:
	var thing: PlugThing = flight.thing
	var goal: CableJack = flight.goal
	if goal.takes(thing.cable):
		thing.cable.plug_in(goal)
		return
	goal.refuse()
	thing.linear_velocity = goal.out() * 2.2 + Vector3.UP * 1.8
	thing.angular_velocity = Vector3(5.0, 2.0, 0.0)


## How fast something has to leave to be `to` from where it is in `time`
## seconds, with the world's weight on it.
static func _pace_for(to: Vector3, time: float, thing: Thing) -> Vector3:
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var fall: float = usual * Gravity.level * thing.gravity_scale
	return to / time + Vector3.UP * (0.5 * fall * time)
