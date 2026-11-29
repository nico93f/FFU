extends Node3D
## Dev-only: a level as Godot's editor draws it while it is being built (its
## pieces sketched, a dot for every guest, the way to the laptop), in a
## window an agent can take a picture of. The editor itself cannot be looked
## at by an agent; this is the same drawing, by the same code.
##
##     tools/shot.sh --arg level=shady_club res://dev/level_sketch.tscn
##     tools/shot.sh --arg level=playground --arg sketch-view=side res://dev/level_sketch.tscn
##
## - `level=NAME`: the level (by its name or its file); the playground if
##   none is given.
## - `sketch-view=plan|side`: from straight above (the default), or from
##   over a corner.

var _scene: LevelScene


func _ready() -> void:
	var level: Level = Level.chosen()
	var view: String = "plan"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sketch-view="):
			view = arg.trim_prefix("--sketch-view=")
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
	var middle: Vector3 = hall.get_center()
	var far: float = maxf(hall.size.x, hall.size.z)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	if view == "side":
		camera.fov = 50.0
		camera.look_at_from_position(
			middle + Vector3(far * 0.75, far * 0.7, far * 0.85), middle, Vector3.UP
		)
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = far * 1.45
		camera.far = 200.0
		camera.look_at_from_position(
			middle + Vector3(0.0, 80.0, 0.01), middle + Vector3(0.0, 0.0, 4.0), Vector3.BACK
		)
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
