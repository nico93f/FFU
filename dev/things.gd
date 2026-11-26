extends Node3D
## Dev-only: for looking at the things that can be grabbed, at the grabbing
## itself, and at what a heap of things costs.
##
##     tools/shot.sh res://dev/things.tscn
##
## shows one of every kind in plain light with its name and weight. What
## `--arg` can set:
## - `things-stage=side|front|back|high`: the real `Player` on a tiled floor
##   with a camera that does not move, and a thing in front of them to grab.
##   Drive it with `--input` (`grab`, `let_go`, `let_go+` ... `let_go-`,
##   `move_forward+`, `jump`, `new_thing`, `gravity_next`, `put_back`):
##   `tools/shot.sh --arg things-stage=side --arg things-kind=chair`
##   `    --input 20:grab,60:let_go+,100:let_go- --frames 20,22,24,26,28,30`
##   `    res://dev/things.tscn`
## - `things-kind=chair`: which thing lies in front of the player on the
##   stage (default: the plastic chair). `things-kind=all` lays out one of
##   each in a row to walk along.
## - `things-far=6`: how far away the stage's camera is. `things-aim=-3`: how
##   far in front of the player (along -Z) it looks.
## - `things-wall=2`: a wall that far in front of the player.
## - `things-gravity=0.25`: the world's gravity, against normal.
## - `things-rest=200`: no player, that many things standing about at rest.
## - `things-heap=200`: no player, that many things dropped in a heap.
## - `things-room=200`: the game itself, with that many things dropped into
##   the room.
## - `things-measure`: every second, add a line to
##   `.shots/things_measure.txt`: frame time, the physics engine's share of
##   it, how many bodies are awake, draw calls, nodes. Run it without
##   `--realtime`:
##   `tools/shot.sh --frames 600 --arg things-heap=200 --arg things-measure`
##   `    res://dev/things.tscn`

const BACKDROP: Color = Color(0.1, 0.105, 0.14)
const FLOOR: Color = Color(0.2, 0.2, 0.25)
const SPACING: float = 1.7
const MAIN: String = "res://src/main.tscn"
const MEASURE_FILE: String = "res://.shots/things_measure.txt"
## Where the stage's camera is from the player's starting place, for a
## camera one metre away.
const VIEWS: Dictionary[String, Vector3] = {
	"side": Vector3(1.0, 0.16, 0.0),
	"front": Vector3(0.12, 0.2, -1.0),
	"back": Vector3(0.0, 0.3, 1.0),
	"high": Vector3(0.75, 0.6, 0.45),
}

var _stage: String = ""
var _kind: String = "chair"
var _far: float = 6.0
var _aim: float = -0.6
var _wall: float = 0.0
var _gravity: float = 1.0
var _rest: int = 0
var _heap: int = 0
var _room: int = 0
var _measure: bool = false
var _measured_frames: int = 0
var _measured_since: int = 0
var _seconds: int = 0
var _pool: ThingPool = null
var _count: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=")
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"things-stage":
				_stage = value
			"things-kind":
				_kind = value
			"things-far":
				_far = value.to_float()
			"things-aim":
				_aim = value.to_float()
			"things-wall":
				_wall = value.to_float()
			"things-gravity":
				_gravity = value.to_float()
			"things-rest":
				_rest = value.to_int()
			"things-heap":
				_heap = value.to_int()
			"things-room":
				_room = value.to_int()
			"things-measure":
				_measure = true
	if _measure:
		_measured_since = Time.get_ticks_usec()
		var file: FileAccess = FileAccess.open(MEASURE_FILE, FileAccess.WRITE)
		if file != null:
			file.store_string("")
	if _gravity != 1.0:
		Gravity.set_level(_gravity, true)
	if _room > 0:
		_build_room()
		return
	_build_studio()
	if not _stage.is_empty():
		_build_stage()
	elif _rest > 0 or _heap > 0:
		_build_crowd()
	else:
		_build_row()


func _exit_tree() -> void:
	Gravity.set_level(Gravity.NORMAL, true)


func _process(_delta: float) -> void:
	if _measure:
		_measure_frame()


# --- one of each ---


func _build_row() -> void:
	_add_floor()
	_pool = ThingPool.new()
	add_child(_pool)
	var kinds: Array[ThingKind] = ThingKinds.all()
	var columns: int = 4
	for index: int in kinds.size():
		var kind: ThingKind = kinds[index]
		var x: float = (index % columns - (columns - 1) * 0.5) * SPACING
		var z: float = (index / columns) * 2.2 - 1.6
		var at: Vector3 = Vector3(x, -kind.bounds.position.y + 0.01, z)
		_pool.take(kind, Transform3D(Basis(Vector3.UP, PI - 0.55), at))
		var text: Label3D = Label3D.new()
		text.text = "%s  %s kg" % [kind.title, kind.mass]
		text.font_size = 40
		text.pixel_size = 0.004
		text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		text.no_depth_test = true
		text.position = Vector3(x, 0.1, z + 0.85)
		add_child(text)
	# The player beside them, for size.
	var body: PlayerBody = PlayerBody.new()
	body.self_driven = true
	body.position = Vector3(columns * 0.5 * SPACING + 0.5, 0.0, 0.0)
	body.rotation.y = PI
	add_child(body)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.5, 3.6, 9.6), Vector3(0.5, 0.4, -0.3))
	camera.current = true


# --- the stage ---


func _build_stage() -> void:
	_add_floor()
	var player: Player = Player.new()
	add_child(player)
	var sandbox: Sandbox = Sandbox.new(player)
	var start: Array[Array] = []
	if _kind == "all":
		for index: int in ThingKinds.IDS.size():
			start.append([ThingKinds.IDS[index], Vector3(index * 1.3 - 1.0, 0.0, -1.2), 0.4])
	elif _kind != "none":
		start.append([StringName(_kind), Vector3(0.0, 0.0, -1.25), 0.6])
	sandbox.start = start
	add_child(sandbox)
	if _wall > 0.0:
		var wall: StaticBody3D = Shapes.solid_box(
			Vector3(8.0, 4.0, 0.4), Shapes.paint(FLOOR.lightened(0.2))
		)
		wall.position = Vector3(0.0, 2.0, -_wall - 0.2)
		add_child(wall)
	var offset: Vector3 = VIEWS.get(_stage, VIEWS["side"])
	var look_at: Vector3 = Vector3(0.0, 1.4, _aim)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.look_at_from_position(look_at + offset * _far, look_at)
	camera.current = true


# --- many ---


func _build_crowd() -> void:
	_add_floor(false)
	# Walls, so that a heap stays one.
	for side: float in [-1.0, 1.0]:
		for turn: int in 2:
			var wall: StaticBody3D = StaticBody3D.new()
			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(12.0, 8.0, 0.5)
			var collider: CollisionShape3D = CollisionShape3D.new()
			collider.shape = shape
			wall.add_child(collider)
			wall.position = Vector3(0.0, 4.0, side * 6.25)
			if turn == 1:
				wall.position = Vector3(side * 6.25, 4.0, 0.0)
				wall.rotation.y = PI / 2.0
			add_child(wall)
	_pool = ThingPool.new()
	_count = maxi(_rest, _heap)
	_pool.cap = _count
	add_child(_pool)
	_scatter(_pool, _count, _heap > 0, Vector3.ZERO)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 8.0, 14.0), Vector3(0.0, 1.0, 0.0))
	camera.current = true


## Lay `count` things out on a grid at rest, or stack them in the air above
## the middle, `across` to a side, to fall in a heap.
func _scatter(pool: ThingPool, count: int, heap: bool, middle: Vector3, across: int = 3) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var kinds: Array[ThingKind] = ThingKinds.all()
	var columns: int = ceili(sqrt(float(count)))
	for index: int in count:
		var kind: ThingKind = kinds[index % kinds.size()]
		var place: Transform3D
		if heap:
			var layer: int = index / (across * across)
			var at: Vector3 = Vector3(
				(index % across - (across - 1) * 0.5) * 1.3 + rng.randf_range(-0.2, 0.2),
				1.0 + layer * (3.0 / across),
				((index / across) % across - (across - 1) * 0.5) * 1.3 + rng.randf_range(-0.2, 0.2)
			)
			var turn: Basis = Basis.from_euler(
				Vector3(
					rng.randf_range(-1.0, 1.0),
					rng.randf_range(0.0, TAU),
					rng.randf_range(-1.0, 1.0)
				)
			)
			place = Transform3D(turn, middle + at)
		else:
			var spread: float = minf(1.25, 11.0 / columns)
			var at: Vector3 = Vector3(
				(index % columns - (columns - 1) * 0.5) * spread,
				-kind.bounds.position.y + 0.01,
				(index / columns - (columns - 1) * 0.5) * spread
			)
			place = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)), middle + at)
		pool.take(kind, place)


# --- the game, with a lot of things in it ---


func _build_room() -> void:
	var scene: PackedScene = load(MAIN)
	var main: Node3D = scene.instantiate()
	add_child(main)
	var sandbox: Sandbox = main.get("sandbox")
	_count = _room
	sandbox.pool.cap = _room + sandbox.pool.things.size()
	_pool = sandbox.pool
	# Under the ceiling: a wide stack, not a tall one.
	_scatter(sandbox.pool, _room, true, Vector3(0.0, 0.0, 3.0), 6)


# --- shared ---


func _build_studio() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKDROP
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(28.0), 0.0)
	key.light_energy = 1.0
	key.shadow_enabled = true
	add_child(key)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(-70.0), 0.0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.7, 0.8, 1.0)
	add_child(fill)


## A floor to stand and fall on, tiled so that it shows how far things go:
## a tile is a metre.
func _add_floor(tiled: bool = true) -> void:
	var ground: StaticBody3D = Shapes.solid_box(Vector3(200.0, 1.0, 200.0), Shapes.paint(FLOOR))
	ground.position.y = -0.5
	add_child(ground)
	if not tiled:
		return
	var tile: StandardMaterial3D = Shapes.paint(FLOOR.lightened(0.12))
	for x: int in range(-14, 15):
		for z: int in range(-14, 15):
			if (x + z) % 2 == 0:
				continue
			var square: MeshInstance3D = Shapes.box(Vector3(1.0, 0.01, 1.0), tile)
			square.position = Vector3(x, 0.0, z)
			add_child(square)


## Average over a second what a frame costs, and add it to the file.
func _measure_frame() -> void:
	_measured_frames += 1
	if _measured_frames < 60:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _measured_since) / 1000.0 / _measured_frames
	_seconds += 1
	var awake: int = 0
	if _pool != null:
		for thing: Thing in _pool.things:
			if not thing.sleeping:
				awake += 1
	var line: String = (
		"second %d: things %d, frame %.2f ms, physics %.2f ms, awake %d, draw calls %d, nodes %d\n"
		% [
			_seconds,
			_pool.things.size() if _pool != null else 0,
			frame_ms,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			awake,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		]
	)
	var file: FileAccess = FileAccess.open(MEASURE_FILE, FileAccess.READ_WRITE)
	if file != null:
		file.seek_end()
		file.store_string(line)
	_measured_frames = 0
	_measured_since = now
