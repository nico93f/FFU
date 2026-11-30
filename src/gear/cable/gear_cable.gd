class_name GearCable
extends MeshInstance3D
## A real cable from an easy machine into a real instrument (iteration 15,
## package E): the one way an easy machine learns where its notes go. It
## comes out of the machine at its sign (`CableOut`, INTO SYNTH 1), lies on
## the floor as a rope does (`CableRope`, drawn by `CableLook`), and ends in
## a plug (`PlugThing`) that sits in a jack (`CableJack`, FROM LUG) or in
## the player's hands, or lies where it fell.
##
## Plugged in (`plug_in`) it tells the machine's plug (`GearPlug.plug_into`):
## from then on the machine writes there, with nothing else to change.
## Pulled out (grabbed out of its jack, or knocked out by another plug) it
## tells it the other thing (`GearPlug.pull_out`): the machine writes
## nowhere and takes no press until it is plugged in again, and says so.
##
## Every time the machine writes, a light runs down it from the machine to
## the jack (`GearPlug.wrote`), in the instrument's colour; the jack's lamp
## flashes as it arrives.
##
## Carried further than it stretches (`CableRope.most`), it pulls: out of
## the hands, or back along the floor.

## How long a light takes down the whole cable (seconds).
const RUN_TIME: float = 0.55
## A cable is this much longer than the way from its machine to its usual
## jack along the floor, and stretches to twice that, and to this at least.
const SLACK_AT_FIRST: float = 1.06
const MOST_AT_LEAST: float = 14.0
## The slack lies in waves this long, along the floor (metres).
const WAVE: float = 2.5
## A plug in its jack is reached for last (`Thing.reach_cost`, metres): at
## a synthesizer, F takes a cartridge out of its slot before the cable out
## of its jack, which is taken from beside the jack.
const REACHED_LAST: float = 0.6
## Past its stretch, it pulls the plug out of the hands this hard (metres a
## second back along it, and up), and drags a loose one back this hard.
const YANK: Vector2 = Vector2(4.0, 1.5)
const DRAG: float = 6.0

## The machine it comes out of, its plug, and its sign.
var machine: Instrument
var plug: GearPlug
var out: CableOut
## What the machine is called on the plug's flag and the jack's sign (LUG),
## and the kind of jack it goes into.
var called: String = ""
var kind: CableJack.Kind = CableJack.Kind.SYNTH
## Its usual jack, the one it starts in, and the one it is in (null: none).
var usual: CableJack = null
var jack: CableJack = null
## The plug at its end.
var thing: PlugThing = null
var rope: CableRope = CableRope.new()
## The room it lies in.
var room: CableRoom = null
## How it finds its way along the floor round what stands there (iteration
## 18, package B: `CableWay`, through `StudioCables.way_along`): a function
## of the two points of the floor it runs between, in the world, giving the
## corners of the way (both ends among them; the two alone when the straight
## line is clear, nothing when there is no way, and then it lies straight).
## Not set: straight. (Before, a way round given by hand to its usual jack,
## `via`: the Mouth Choir's.)
var way_along: Callable = Callable()
## The corners it was last laid through (the world's), for the tests.
var way: PackedVector3Array = PackedVector3Array()
## Whose body it is kept out of.
var player: Player = null
## How many times its plug was pulled out of the hands for going too far.
var yanked: int = 0
## Its own script's time, all told (microseconds), for measuring.
var spent_usec: int = 0

var _paint: ShaderMaterial
## The lights on their way down it: how far along each is.
var _runs: PackedFloat32Array = PackedFloat32Array()
var _shown_at: int = -1


func _init(
	from: Instrument, machine_plug: GearPlug, name_text: String, takes: CableJack.Kind
) -> void:
	machine = from
	plug = machine_plug
	called = name_text
	kind = takes
	top_level = true
	mesh = CableLook.mesh()
	_paint = CableLook.paint(rope.radius)
	material_override = _paint
	out = CableOut.new()
	plug.wrote.connect(_on_wrote)
	plug.refused.connect(_on_refused)
	machine.refuses = plug.refuses.bind(machine)


## Make its plug and plug it into `to`, the cable laid out to it: down to
## the floor and along it, as long as that and a little more. It stretches
## to twice that (to `MOST_AT_LEAST` at least).
func lay(to: CableJack, pool: PlugPool) -> void:
	thing = pool.take_plug(self, Transform3D(Basis.IDENTITY, to.mouth() + to.out() * 0.3))
	plug_in(to)
	lay_out_again()


## Make its plug and leave it lying on the floor at `at`, in no jack (a
## machine whose cable has nowhere to go at the start: iteration 18, package
## B): its machine writes nowhere and says NOT PLUGGED IN.
func lay_loose(at: Vector3, pool: PlugPool) -> void:
	thing = pool.take_plug(self, Transform3D(Basis.IDENTITY, at))
	pull_out()
	lay_out_again()


## Laid out afresh along its way, as long as that and a little more, and
## stretching to twice that: as it is first laid, and again once the room
## knows more of what stands in it (the library's shelves).
func lay_out_again() -> void:
	rope.natural = 0.0
	relay()
	rope.most = maxf(rope.natural * 2.0, MOST_AT_LEAST)


## Whether the way it lies along now is still the way it would be laid (the
## room learnt of something in it since).
func lies_along_its_way() -> bool:
	if way.size() < 2 or not way_along.is_valid():
		return true
	var again: PackedVector3Array = way_along.call(way[0], way[way.size() - 1])
	return again.size() == way.size()


## Lay it again from its sign to where its plug is: down to the floor, along
## it and up, its slack in gentle waves along the floor, so that it lies
## there at rest from the first frame (put back in its jack from across the
## room, it does not drag itself there). Along the floor it goes straight,
## or round what stands in the way (`way_along`), into whatever jack it is in
## or to wherever its plug lies.
func relay() -> void:
	_follow_ends()
	var start: Vector3 = rope.start
	var end: Vector3 = rope.end
	var low: float = room.floor_y + rope.radius
	var flat: Vector3 = Vector3(rope.start_out.x, 0.0, rope.start_out.z)
	var away: Vector3 = Vector3(rope.end_out.x, 0.0, rope.end_out.z)
	var head: PackedVector3Array = PackedVector3Array(
		[start, start + rope.start_out * 0.15, Vector3(start.x, low, start.z) + flat * 0.3]
	)
	var tail: PackedVector3Array = PackedVector3Array(
		[Vector3(end.x, low, end.z) + away * 0.3, end + rope.end_out * 0.12, end]
	)
	# Along the floor: straight, or round what stands in the way.
	var floor_way: PackedVector3Array = PackedVector3Array([head[2]])
	way = PackedVector3Array([head[2], tail[0]])
	if way_along.is_valid():
		var found: PackedVector3Array = way_along.call(head[2], tail[0])
		if found.size() > 2:
			way = found
			for corner: int in range(1, found.size() - 1):
				floor_way.append(Vector3(found[corner].x, low, found[corner].z))
	floor_way.append(tail[0])
	var straight: PackedVector3Array = head + floor_way.slice(1, floor_way.size() - 1) + tail
	var fixed: float = _length_of(straight)
	if rope.natural <= 0.0:
		rope.natural = fixed * SLACK_AT_FIRST
	var wanted: float = maxf(fixed, rope.natural)
	# The slack in waves along each stretch, as much as its share of the way.
	var laid: PackedVector3Array = head
	var along: float = maxf(_length_of(floor_way), 0.001)
	for leg: int in floor_way.size() - 1:
		var from: Vector3 = floor_way[leg]
		var to: Vector3 = floor_way[leg + 1]
		var extra: float = (wanted - fixed) * from.distance_to(to) / along
		var waves: PackedVector3Array = _waves(from, to, extra)
		laid.append_array(waves.slice(1, waves.size() - 1))
		if leg < floor_way.size() - 2:
			laid.append(to)
	var natural: float = rope.natural
	rope.lay(laid + tail, wanted)
	rope.natural = natural


## The way along the floor from `from` to `to`, with `extra` metres more of
## it laid in gentle waves from side to side (a wave every 2.5 m or so).
static func _waves(from: Vector3, to: Vector3, extra: float) -> PackedVector3Array:
	var span: float = from.distance_to(to)
	if span < 0.3 or extra < 0.01:
		return PackedVector3Array([from, to])
	var ahead: Vector3 = (to - from) / span
	var side: Vector3 = ahead.cross(Vector3.UP).normalized()
	var count: float = maxf(1.0, roundf(span / WAVE))
	var high: float = span * sqrt(extra / span) / (PI * count)
	var made: PackedVector3Array = PackedVector3Array()
	# Twice: how high the waves are is set by how much longer they come out.
	for attempt: int in 3:
		made.clear()
		var pieces: int = int(count) * 10
		for piece: int in pieces + 1:
			var share: float = float(piece) / pieces
			made.append(from + ahead * span * share + side * high * sin(TAU * count * share))
		var more: float = _length_of(made) - span
		if more > 0.0001:
			high *= sqrt(extra / more)
	return made


static func _length_of(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, path.size()):
		total += path[index].distance_to(path[index - 1])
	return total


## Into that jack: the plug sits in it, the machine writes there, and both
## signs say so. One already in it is knocked out first.
func plug_in(into: CableJack) -> void:
	if into.docked != null and into.docked != self:
		into.docked.knock_out()
	if jack != null and jack != into:
		_leave_jack()
	jack = into
	into.docked = self
	thing.jack = into
	if thing.held:
		thing.let_go()
	thing.freeze = true
	thing.collision_layer = 0
	thing.collision_mask = 0
	thing.reach_cost = REACHED_LAST
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	thing.global_transform = PlugThing.seated(into.mouth(), into.out())
	plug.plug_into(into.instrument)
	into.show_what_is_in_it()
	show_into()
	rope.wake()


## Out of its jack: the machine writes nowhere from now on. The plug stays
## where it is (in the hands that took it, or wherever it is sent next).
func pull_out() -> void:
	if jack != null:
		_leave_jack()
	plug.pull_out()
	show_into()
	rope.wake()


## Knocked out of its jack by another plug: it pops out and falls.
func knock_out() -> void:
	var from: CableJack = jack
	pull_out()
	if from == null:
		return
	thing.let_go(from.out() * 1.6 + Vector3.UP * 1.8, Vector3(3.0, 1.0, 0.0))


## Whether it is plugged in where it starts.
func is_home() -> bool:
	return jack != null and jack == usual


## The machine's sign says where it goes, in that instrument's colour.
func show_into() -> void:
	var colour: Color = jack.colour if jack != null else CablePlate.NOTHING
	out.show_into(plug.into(), colour, jack != null)


## How many lights are on their way down it now.
func running() -> int:
	return _runs.size()


## Its points, as the rope has them (for the tests: where it lies).
func lies() -> PackedVector3Array:
	return rope.points


func _physics_process(delta: float) -> void:
	if thing == null or not is_instance_valid(thing) or not is_instance_valid(machine):
		return
	var started: int = Time.get_ticks_usec()
	if player != null:
		rope.body_at = player.global_position
		rope.body_radius = Player.RADIUS
		rope.body_height = Player.HEIGHT
	_follow_ends()
	rope.step(delta, room)
	if rope.strain > 0.0:
		_pull(delta)
	spent_usec += Time.get_ticks_usec() - started


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	if not _runs.is_empty():
		_run_lights(delta)
	var moved: int = 0 if rope.asleep else Engine.get_physics_frames()
	if moved != _shown_at or _shown_at < 0:
		_shown_at = moved
		CableLook.show(_paint, rope)
		custom_aabb = rope.box
	spent_usec += Time.get_ticks_usec() - started


func _follow_ends() -> void:
	rope.start = out.mouth()
	rope.start_out = out.out()
	if thing != null and is_instance_valid(thing) and thing.is_inside_tree():
		rope.end = thing.tail()
		rope.end_out = thing.tail_out()


## Further than it stretches: out of the hands, or a loose plug dragged
## back towards the rest of it.
func _pull(delta: float) -> void:
	var back: Vector3 = rope.points[CableRope.COUNT - 3] - rope.points[CableRope.COUNT - 1]
	if back.length() < 0.0001:
		back = out.mouth() - thing.global_position
	back = back.normalized()
	var hands: Grabber = player.grabber if player != null else null
	if thing.held and hands != null and hands.held == thing:
		hands.forget()
		thing.let_go(back * YANK.x + Vector3.UP * YANK.y, Vector3(4.0, 0.0, 2.0))
		yanked += 1
	elif not thing.held and not thing.freeze:
		thing.linear_velocity += back * DRAG * delta * minf(rope.strain, 1.0) * 10.0
		thing.sleeping = false


func _leave_jack() -> void:
	var from: CableJack = jack
	jack = null
	thing.jack = null
	thing.reach_cost = 0.0
	if from != null and from.docked == self:
		from.docked = null
		from.show_what_is_in_it()


func _on_wrote() -> void:
	if _runs.size() >= 4:
		return
	_runs.append(0.0)
	out.sign.flash()


func _on_refused() -> void:
	out.sign.refuse("NOT PLUGGED IN")


func _run_lights(delta: float) -> void:
	var lit: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)
	for index: int in range(_runs.size() - 1, -1, -1):
		_runs[index] += delta / RUN_TIME
		if _runs[index] >= 1.0:
			_runs.remove_at(index)
			if jack != null:
				jack.arrive()
	for index: int in _runs.size():
		lit[index] = _runs[index]
	_paint.set_shader_parameter(&"runs", lit)
	_paint.set_shader_parameter(&"glow", jack.colour if jack != null else Color.WHITE)
