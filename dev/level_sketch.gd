extends Node3D
## Dev-only: a level as Godot's editor draws it while it is being built (its
## pieces sketched, a dot for every guest, the way to the laptop), in a
## window an agent can take a picture of. The editor itself cannot be looked
## at by an agent; this is the same drawing, by the same code.
##
##     tools/shot.sh --arg level=shady_club res://dev/level_sketch.tscn
##     tools/shot.sh --arg level=playground --arg sketch-view=side res://dev/level_sketch.tscn
##     tools/shot.sh --arg sketch-studio=studio --arg sketch-view=side res://dev/level_sketch.tscn
##
## - `level=NAME`: the level (by its name or its file); the playground if
##   none is given.
## - `sketch-studio=NAME`: a studio's file instead (by its name or its file:
##   iteration 18, package B), as its own scene draws it (`StudioScene`: the
##   room without its ceiling, the instruments' stand-ins, the cables' ways).
## - `sketch-view=plan|side|front`: from straight above (the default), from
##   over a corner, or (a studio) from the door's side over the glass.

var _scene: LevelScene


func _ready() -> void:
	var level: Level = Level.chosen()
	var view: String = "plan"
	var studio: Level = null
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sketch-view="):
			view = arg.trim_prefix("--sketch-view=")
		elif arg.begins_with("--sketch-studio="):
			var asked: String = arg.trim_prefix("--sketch-studio=")
			studio = Level.studio_named(asked)
			if studio == null:
				studio = Level.open(asked)
	if studio != null:
		level = studio
		_scene = StudioScene.new()
	else:
		_scene = LevelScene.new()
	_scene.sketching = true
	_scene.snap = 0.0
	_scene.snap_turn = 0.0
	add_child(_scene)
	_scene.from_level(level)
	_scene.refresh()
	# Plain daylight, as the editor's view has.
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-60.0), deg_to_rad(30.0), 0.0)
	add_child(sun)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.22, 0.23, 0.27)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(sky)
	var hall: AABB = _scene.facts.hall
	if studio != null:
		var area: Rect2 = StudioFacts.floor_area()
		hall = AABB(
			Vector3(area.position.x, 0.0, area.position.y), Vector3(area.size.x, 3.4, area.size.y)
		)
	var middle: Vector3 = hall.get_center()
	var far: float = maxf(hall.size.x, hall.size.z)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	if view == "side":
		camera.fov = 50.0
		camera.look_at_from_position(
			middle + Vector3(far * 0.75, far * 0.7, far * 0.85), middle, Vector3.UP
		)
	elif view == "front":
		camera.fov = 55.0
		camera.look_at_from_position(
			Vector3(middle.x, far * 0.65, hall.position.z - far * 0.25), middle, Vector3.UP
		)
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = far * (1.45 if studio == null else 1.1)
		camera.far = 200.0
		var ahead: Vector3 = Vector3(0.0, 0.0, 4.0 if studio == null else 0.0)
		# A studio with its glass at the top and its +X on the right.
		var up: Vector3 = Vector3.BACK if studio == null else Vector3.FORWARD
		camera.look_at_from_position(middle + Vector3(0.0, 80.0, 0.01), middle + ahead, up)
	camera.make_current()
	Music.set_playing(false)
	print(
		(
			"level: sketched %s: %d pieces, %d dots, the run %d m, %d problems"
			% [
				level.name,
				_scene.pieces().size(),
				_scene.dots,
				roundi(_scene.run_length),
				_scene.problems.size()
			]
		)
	)
	for problem: String in _scene.problems:
		print("level:   %s" % problem)
