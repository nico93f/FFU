class_name RaveBench
extends Node
## Dev-only, for `res://dev/rave.tscn`: what a frame of the party costs
## (`rave-bench`, which `tools/bench.sh` runs and reads), and the parts and
## tricks that can be switched off to see what each costs (`rave-off`).
## Iteration 9, package F took these out of `dev/rave.gd`, which is the
## scene's.
##
## `rave-bench=WARM:FRAMES`: let the room run WARM frames, then measure
## FRAMES frames and write what they cost, split as far as it goes (the
## frame and its spread, scripts, the crowd, physics, the renderer on the
## processor and on the graphics card, and pass by pass on the card when
## Godot times them, draw calls, nodes, the hall's instruments resting, what
## the card drew of the far crowd), to `.shots/rave_bench.txt`, one
## `name value` a line.

const OUT: String = "res://.shots/rave_bench.txt"
## Before everything else, and after: the frame split into the physics
## frame, the process frame and what comes after (drawing).
const FIRST: int = -2000000000
const LAST: int = 2000000000
## What `rave-off` knows: the parts (switched off at frame 3), and package
## F's tricks taken back (at once, before they act).
const PARTS: PackedStringArray = [
	"far",
	"near",
	"crowd",
	"show",
	"movers",
	"shadows",
	"screens",
	"gear",
	"gear-hidden",
	"gear-stopped",
	"fog",
	"glow",
	"post",
	"hud",
	"stars",
	"studio",
	"floor",
	"lights",
	"cartridges",
	"hung",
	"hung-mover",
	"hung-wash",
	"hung-blinder",
	"hung-laser",
	"hung-dancer",
	"hung-ball",
	# Iteration 17, package F: what the instruments cost, split. The stage's
	# twelve (`stage`: hidden, stopped and their screens not drawn;
	# `stage-hidden`: only not drawn; `stage-stopped`: their scripts and
	# screens stopped, still drawn), the studio's the same, and every
	# instrument's own lights (`gear-lights`) or only their shadows.
	"stage",
	"stage-hidden",
	"stage-stopped",
	"studio-gear",
	"studio-gear-hidden",
	"studio-gear-stopped",
	"gear-lights",
	"gear-shadows",
	"laptop",
]
const TRICKS: PackedStringArray = ["rest", "screen-turns", "fewer-near", "far-cull", "far-rough"]


## A stopwatch that notes when its turn in the frame came: the physics
## frame's first, or the process frame's first or last.
class Mark:
	extends Node
	var now: int = 0
	var before: int = 0

	func _process(_delta: float) -> void:
		before = now
		now = Time.get_ticks_usec()

	func _physics_process(_delta: float) -> void:
		before = now
		now = Time.get_ticks_usec()


var _game: Node3D
var _crowd: Crowd
var _from: int = 1
var _count: int = 300
var _frame: int = 0
var _last: int = 0
var _bench: Dictionary[String, PackedFloat32Array] = {}
## The renderer's passes timed so far (`_gpu_passes`).
var _gpu_seen: Dictionary[String, bool] = {}
var _physics_starts: Mark
var _process_starts: Mark
var _process_ends: Mark


func _init(game: Node3D, crowd: Crowd, warm: int, frames: int) -> void:
	_game = game
	_crowd = crowd
	_from = maxi(warm, 1)
	_count = maxi(frames, 1)


func _ready() -> void:
	time_the_renderer(get_viewport())
	_physics_starts = _mark(true, FIRST)
	_process_starts = _mark(false, FIRST)
	_process_ends = _mark(false, LAST)


func _process(_delta: float) -> void:
	_frame += 1
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last) / 1000.0
	_last = now
	if _frame <= _from or _bench.get("frame_ms", PackedFloat32Array()).size() >= _count:
		return
	var numbers: Dictionary[String, float] = _numbers(took)
	for name: String in numbers:
		if not _bench.has(name):
			_bench[name] = PackedFloat32Array()
		_bench[name].append(numbers[name])
	if _bench["frame_ms"].size() == _count:
		_write()


## Ask the renderer to time itself, on the processor and on the card.
static func time_the_renderer(viewport: Viewport) -> void:
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)


## What the renderer took last frame on the processor and on the graphics
## card, in milliseconds.
static func render_times(viewport: Viewport) -> Vector2:
	var rid: RID = viewport.get_viewport_rid()
	return Vector2(
		(
			RenderingServer.viewport_get_measured_render_time_cpu(rid)
			+ RenderingServer.get_frame_setup_time_cpu()
		),
		RenderingServer.viewport_get_measured_render_time_gpu(rid)
	)


## `rave-off`, the tricks: taken back at once, as the arguments are read,
## before they have done anything.
static func take_back(game: Node3D, crowd: Crowd, names: PackedStringArray) -> void:
	var rest: StageRest = game.get("stage_rest")
	if names.has("rest"):
		rest.process_mode = Node.PROCESS_MODE_DISABLED
	if names.has("screen-turns"):
		rest.screens_by_turns = false
	if names.has("fewer-near"):
		crowd.split.near_dark = crowd.split.near_most
	crowd.far.culls = not names.has("far-cull")
	crowd.far.roughens = not names.has("far-rough")


## `rave-off`, the parts: switched off (at frame 3, once everything is
## built), to measure what they cost.
static func switch_off(
	game: Node3D, crowd: Crowd, room: PartyRoom, names: PackedStringArray
) -> void:
	var everything: Array[Node] = game.find_children("*", "", true, false)
	for name: String in names:
		if TRICKS.has(name):
			continue
		if not PARTS.has(name):
			push_error("rave-off: nothing called %s" % name)
			continue
		match name:
			"far":
				crowd.far.process_mode = Node.PROCESS_MODE_DISABLED
				for instance: RID in crowd.far.get("_instances"):
					RenderingServer.instance_set_visible(instance, false)
			"crowd":
				crowd.process_mode = Node.PROCESS_MODE_DISABLED
			"show":
				var none: Array[ShowLight] = []
				room.club.lights = none
			"movers":
				for light: ShowLight in room.club.lights:
					light.on = light.on and light.kind != ShowLight.Kind.BEAMS
			"shadows":
				for node: Node in everything:
					if node is Light3D:
						(node as Light3D).shadow_enabled = false
			"screens":
				for node: Node in everything:
					if node is GearScreen:
						node.process_mode = Node.PROCESS_MODE_DISABLED
						for child: Node in node.get_children():
							if child is SubViewport:
								(child as SubViewport).render_target_update_mode = (
									SubViewport.UPDATE_DISABLED
								)
								child.process_mode = Node.PROCESS_MODE_DISABLED
			"gear", "gear-hidden", "gear-stopped":
				for focusable: Focusable in game.get("gear"):
					if name != "gear-stopped":
						focusable.visible = false
					if name != "gear-hidden":
						focusable.process_mode = Node.PROCESS_MODE_DISABLED
			"fog", "glow":
				for node: Node in room.get_children():
					if node is WorldEnvironment:
						var env: Environment = (node as WorldEnvironment).environment
						if name == "fog":
							env.volumetric_fog_enabled = false
						else:
							env.glow_enabled = false
			"post":
				for node: Node in room.get_children():
					if node is PostFx:
						(node as PostFx).visible = false
			"hud":
				(game.get("hud") as Hud).visible = false
			"stars":
				room.stars.visible = false
				room.stars.process_mode = Node.PROCESS_MODE_DISABLED
			"studio":
				var studio: Studio = game.get("studio")
				studio.visible = false
				studio.process_mode = Node.PROCESS_MODE_DISABLED
			"floor":
				for node: Node in room.get_children():
					if node is DanceFloor:
						(node as Node3D).visible = false
						node.process_mode = Node.PROCESS_MODE_DISABLED
			"lights":
				for node: Node in room.find_children("*", "Light3D", true, false):
					if not room.club.is_ancestor_of(node):
						(node as Light3D).visible = false
			"cartridges":
				var cartridges: Cartridges = game.get("cartridges")
				cartridges.visible = false
				cartridges.process_mode = Node.PROCESS_MODE_DISABLED
			"stage", "stage-hidden", "stage-stopped":
				var stage: Array[Node3D] = []
				stage.assign(game.get("stage_gear"))
				_instruments_off(game, stage, name.trim_prefix("stage"))
			"laptop":
				var laptop: Array[Node3D] = [game.get("laptop")]
				_instruments_off(game, laptop, "")
			"studio-gear", "studio-gear-hidden", "studio-gear-stopped":
				var studio: Array[Node3D] = []
				studio.assign((game.get("studio") as Studio).instruments())
				_instruments_off(game, studio, name.trim_prefix("studio-gear"))
			"gear-lights", "gear-shadows":
				for focusable: Focusable in game.get("gear"):
					for node: Node in focusable.find_children("*", "Light3D", true, false):
						if name == "gear-lights":
							(node as Light3D).visible = false
						else:
							(node as Light3D).shadow_enabled = false
				if name == "gear-lights":
					_stand_ins_off(game)
			_:
				# The lights that are things: every hung one taken down (`hung`),
				# or those of one kind (`hung-mover`...): what they cost.
				var lights: Lights = game.get("lights")
				for socket: LightSocket in lights.sockets:
					var thing: LightThing = socket.docked
					if thing == null or (name != "hung" and name != "hung-" + thing.light.id):
						continue
					socket.let_out(thing)
					thing.go_home()


## Instruments switched off for measuring: hidden (`-hidden`), stopped with
## their screens (`-stopped`: taken from the resting's care first, which
## would wake them), or both (`""`).
static func _instruments_off(game: Node3D, instruments: Array[Node3D], how: String) -> void:
	var rest: StageRest = game.get("stage_rest")
	if how != "-stopped" and rest != null and instruments.has(game.get("drums")):
		_stand_ins_off(game)
	if how != "-hidden" and rest != null:
		var kept: Array[Node3D] = []
		for instrument: Node3D in rest.instruments:
			if not instrument in instruments:
				kept.append(instrument)
		rest.instruments = kept
	for instrument: Node3D in instruments:
		if not is_instance_valid(instrument):
			continue
		if how != "-stopped":
			instrument.visible = false
		if how == "-hidden":
			continue
		instrument.process_mode = Node.PROCESS_MODE_DISABLED
		for viewport: Node in instrument.find_children("*", "SubViewport", true, false):
			(viewport as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED


## What stands in for the stage's instruments' own lights (package F's
## pools and a light a side, `StageCost`), where the checkout has it.
static func _stand_ins_off(game: Node3D) -> void:
	var rest: Node = game.get("stage_rest")
	var cost: Node = rest.get("cost") if rest != null else null
	if cost == null:
		return
	cost.process_mode = Node.PROCESS_MODE_DISABLED
	for child: Node in cost.get_children():
		if child is Node3D:
			(child as Node3D).visible = false


## Every frame `near` is switched off, the built aliens are hidden.
static func hide_the_near(crowd: Crowd) -> void:
	for alien: Alien in crowd.split.running:
		alien.visible = false


## What the frame before this one cost: the stopwatches have seen all of it,
## its physics frame, its process frame, and what came after them (drawing
## it) until this frame's physics began.
func _numbers(took: float) -> Dictionary[String, float]:
	var render: Vector2 = render_times(get_viewport())
	# Who is built and run, and who is danced by the graphics card.
	var split: NearAndFar = _crowd.split
	var tiers: Dictionary = split.counts()
	var near: int = 0
	for alien: Alien in split.running:
		near += 1 if alien.interval == 0.0 else 0
	var numbers: Dictionary[String, float] = {
		"frame_ms": took,
		"process_ms": (_process_ends.now - _process_starts.before) / 1000.0,
		"physics_ms": (_process_starts.before - _physics_starts.before) / 1000.0,
		"after_ms": (_physics_starts.now - _process_ends.now) / 1000.0,
		"crowd_ms": _crowd.spent / 1000.0,
		"crowd_physics_ms": _crowd.spent_on_physics / 1000.0,
		"render_cpu_ms": render.x,
		"render_gpu_ms": render.y,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"aliens_run": _crowd.ran,
		"bodies": _crowd.bodies_lent(),
		"loose": _crowd.bodies_loose(),
		"full": tiers.get("full", _crowd.aliens.size()),
		"every_frame": near,
		"far": tiers.get("far", 0),
	}
	# How many of the hall's instruments rest and how many are slow.
	var rest: StageRest = _game.get("stage_rest")
	if rest != null:
		numbers["gear_resting"] = rest.resting
		numbers["gear_slow"] = rest.slow
	_gpu_passes(numbers)
	return numbers


## What each pass of the renderer took on the graphics card last frame, as
## `gpu:NAME` (milliseconds, the passes of a name added up), when Godot
## times them (`tools/shot.sh --godot --gpu-profile`, `tools/bench.sh
## --gpu`): where the card's time goes. A pass seen in no frame counts 0.
func _gpu_passes(numbers: Dictionary[String, float]) -> void:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	if device == null:
		return
	var count: int = device.get_captured_timestamps_count()
	if count < 3:
		return
	var passes: Dictionary[String, float] = {}
	for index: int in count - 1:
		var name: String = device.get_captured_timestamp_name(index)
		if name.begins_with("<") or name.begins_with(">") or name.begins_with("vp_"):
			continue
		var took: float = (
			(
				device.get_captured_timestamp_gpu_time(index + 1)
				- device.get_captured_timestamp_gpu_time(index)
			)
			/ 1e6
		)
		var key: String = "gpu:" + name.strip_edges().replace(" ", "_")
		passes[key] = passes.get(key, 0.0) + took
	for key: String in passes:
		_gpu_seen[key] = true
		numbers[key] = passes[key]
	for key: String in _gpu_seen:
		if not numbers.has(key):
			numbers[key] = 0.0


## The averages, and the frame's middle, worst twentieth and worst, as
## `name value` lines; and what the card drew of the far crowd.
func _write() -> void:
	var lines: PackedStringArray = ["aliens %d" % _crowd.aliens.size()]
	for name: String in _bench:
		var values: PackedFloat32Array = _bench[name]
		var total: float = 0.0
		for value: float in values:
			total += value
		lines.append("%s %.3f" % [name, total / values.size()])
	var sorted: PackedFloat32Array = _bench["frame_ms"].duplicate()
	sorted.sort()
	lines.append("frame_p50_ms %.3f" % sorted[sorted.size() / 2])
	lines.append("frame_p95_ms %.3f" % sorted[mini(int(sorted.size() * 0.95), sorted.size() - 1)])
	lines.append("frame_max_ms %.3f" % sorted[-1])
	# What the card drew of the far crowd in the last frame (it packs what it
	# draws, which the renderer's own count cannot see: that counts every
	# place in its MultiMeshes), read back once, after the frames measured.
	var drawn: PackedInt32Array = _crowd.far.drawn_parts()
	var full: int = 0
	var rough: int = 0
	for mesh: int in FarAlien.KINDS:
		full += drawn[mesh]
		rough += drawn[mesh + FarAlien.KINDS]
	lines.append("far_parts_full %d" % full)
	lines.append("far_parts_rough %d" % rough)
	lines.append("far_triangles %d" % drawn[-1])
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")


## A stopwatch at the start or end of the physics or the process frame.
func _mark(physics: bool, priority: int) -> Mark:
	var mark: Mark = Mark.new()
	mark.process_priority = priority
	mark.process_physics_priority = priority
	add_child(mark)
	mark.set_process(not physics)
	mark.set_physics_process(physics)
	return mark
