class_name LabStage
extends Node3D
## The lab's little stage: one alien on a lit platform in the middle, or a
## sheet of them (four rows on steps, like a class photo, each row higher
## than the one in front, spaced for the biggest of them), a camera that
## orbits the one alien, and two kinds of light. Studio light is plain (a
## key, a fill and a rim on a grey stage, with a pole marked every half
## metre), for judging shape and colour. Party light is the dark room with
## coloured lights that follow the song and the crowd's glow on the alien,
## to see it as it will be seen in the game.

## The sheet: how many in a row, how many rows, and how far down the camera
## looks at it.
const SHEET_COLUMNS: int = 4
const SHEET_ROWS: int = 4
const SHEET_PITCH: float = 0.26
const VIEW_ANGLE: float = 34.0
const PITCH_LIMITS: Vector2 = Vector2(-0.15, 1.35)
const ZOOM_LIMITS: Vector2 = Vector2(0.25, 3.5)
## How fast the camera catches up with where it is told to be.
const CAMERA_FOLLOW: float = 10.0
const STUDIO_BACK: Color = Color(0.2, 0.215, 0.25)
const PARTY_BACK: Color = Color(0.015, 0.01, 0.03)
## The party's glow on the crowd, as the room's crowd has it: a little all
## the time and more with the keys.
const PARTY_GLOW: float = 0.3
const KEYS_GLOW: float = 1.1
const GLOW_GLOBAL: StringName = &"crowd_glow"

const GRID_SHADER: String = """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.2);
uniform vec3 line : source_color = vec3(0.3);
uniform float glow = 0.0;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 cell = world.xz / 0.5;
	vec2 near_line = abs(fract(cell - 0.5) - 0.5) / max(fwidth(cell), vec2(0.0001));
	float on = 1.0 - min(min(near_line.x, near_line.y), 1.0);
	float fade = clamp(1.0 - length(world.xz) / 9.0, 0.0, 1.0);
	ALBEDO = mix(base, line, on * fade);
	EMISSION = line * on * fade * glow;
	ROUGHNESS = 0.85;
}
"""

var alien: LabAlien = null
var sheet: Array[LabAlien] = []
var sheet_showing: bool = false
var party: bool = false
var mode: LabAlien.Mode = LabAlien.Mode.STAND
## Where the camera looks from: round the alien (0 in front), how far down,
## and how near against what fits it in the picture.
var yaw: float = 0.35
var pitch: float = 0.18
var zoom: float = 1.0

var camera: Camera3D
var _environment: Environment
var _studio: Array[Node3D] = []
var _party_lights: Array[OmniLight3D] = []
var _floor: ShaderMaterial
var _sheet_root: Node3D
var _steps: Node3D
var _labels: Array[Label3D] = []
## How far apart the sheet's aliens stand across and back, and how much
## higher each row is; the biggest of them, tall and wide.
var _cell: Vector3 = Vector3(1.6, 1.4, 1.0)
var _biggest: Vector2 = Vector2(1.0, 1.0)
## How wide and tall the one alien is.
var _size: Vector2 = Vector2(1.0, 1.0)
var _ring: MeshInstance3D
var _pole: Node3D
var _target: Vector3 = Vector3(0.0, 0.6, 0.0)
var _distance: float = 4.0
var _time: float = 0.0


func _ready() -> void:
	_build_world()
	_build_lights()
	camera = Camera3D.new()
	camera.fov = VIEW_ANGLE
	camera.current = true
	add_child(camera)
	_sheet_root = Node3D.new()
	add_child(_sheet_root)
	_steps = Node3D.new()
	_sheet_root.add_child(_steps)
	set_party(false)
	_place_camera(1.0)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(GLOW_GLOBAL, 0.0)


## Put this alien on the stage in place of the one there.
func show_alien(design: AlienDesign) -> void:
	if alien != null:
		alien.free()
	alien = LabAlien.new(design)
	add_child(alien)
	alien.place(Vector3.ZERO, PI)
	for frame: int in 4:
		alien.advance(0.05)
	_size = alien.footprint()
	alien.set_mode(mode)
	alien.set_shine(1.0 if party else 0.0)
	alien.visible = not sheet_showing


## Show a sheet of these, in rows on steps, each with its seed under it, in
## place of the one alien.
func show_sheet(designs: Array[AlienDesign]) -> void:
	for made: LabAlien in sheet:
		made.free()
	for label: Label3D in _labels:
		label.free()
	sheet.clear()
	_labels.clear()
	# Each stands a moment on its own first, to see how much room it takes.
	var sizes: Array[Vector2] = []
	for index: int in designs.size():
		var made: LabAlien = LabAlien.new(designs[index])
		_sheet_root.add_child(made)
		made.place(Vector3(0.0, -50.0, 0.0), PI)
		for frame: int in 4:
			made.advance(0.05)
		sizes.append(made.footprint())
		sheet.append(made)
	_lay_out_sheet(sizes)
	for index: int in sheet.size():
		var made: LabAlien = sheet[index]
		made.place(_sheet_spot(index), PI)
		made.set_mode(mode)
		made.set_shine(1.0 if party else 0.0)
		# On the front of its step, under its feet.
		var label: Label3D = Label3D.new()
		label.text = "%d\n%.2f m" % [designs[index].seed, made.recipe.height()]
		label.font_size = 48
		label.line_spacing = -8.0
		label.pixel_size = 0.003 * _letters()
		label.outline_size = 8
		label.modulate = Color(1.0, 1.0, 1.0, 0.9)
		label.position = _sheet_spot(index) + Vector3(0.0, -_base() * 0.5, _cell.y * 0.5 + 0.005)
		_sheet_root.add_child(label)
		_labels.append(label)
	set_sheet_showing(true)


## Space the sheet for the biggest on it, and build its steps.
func _lay_out_sheet(sizes: Array[Vector2]) -> void:
	_biggest = Vector2(0.3, 0.3)
	var usual_height: float = 0.0
	for size: Vector2 in sizes:
		_biggest = Vector2(maxf(_biggest.x, size.x), maxf(_biggest.y, size.y))
		usual_height += size.y / maxf(sizes.size(), 1.0)
	var across: float = clampf(maxf(_biggest.x * 1.08, _biggest.y * 0.6), 0.5, 6.0)
	# Each row a step up, so that most of the row behind shows over the heads
	# of the row in front.
	var rise: float = maxf(usual_height * 0.85, _biggest.y * 0.55) + 0.04
	_cell = Vector3(across, maxf(across * 0.75, 0.5), rise)
	for step: Node in _steps.get_children():
		step.free()
	var width: float = SHEET_COLUMNS * _cell.x + _cell.x * 0.4
	for tier: int in SHEET_ROWS:
		var height: float = _base() + tier * _cell.z
		var step: MeshInstance3D = Shapes.box(
			Vector3(width, height, _cell.y), Shapes.paint(Color(0.3, 0.31, 0.35))
		)
		step.position = Vector3(0.0, height * 0.5, -tier * _cell.y)
		_steps.add_child(step)


## How high the front step is: enough to write the seeds on.
func _base() -> float:
	return 0.34 * _letters()


## How big the writing on the steps is: for what fits the picture.
func _letters() -> float:
	return maxf(_cell.x, _biggest.y * 0.55)


func set_sheet_showing(on: bool) -> void:
	sheet_showing = on and not sheet.is_empty()
	_sheet_root.visible = sheet_showing
	if alien != null:
		alien.visible = not sheet_showing
	_ring.visible = false
	_pole.visible = not sheet_showing and not party
	_place_camera(1.0)


func set_mode(to: LabAlien.Mode) -> void:
	mode = to
	if alien != null:
		alien.set_mode(to)
	for made: LabAlien in sheet:
		made.set_mode(to)


func set_party(on: bool) -> void:
	party = on
	_environment.background_color = PARTY_BACK if on else STUDIO_BACK
	_environment.ambient_light_color = Color(0.4, 0.34, 0.62) if on else Color(0.78, 0.8, 0.9)
	_environment.ambient_light_energy = 0.55 if on else 0.45
	_environment.glow_enabled = on
	_environment.tonemap_mode = (
		Environment.TONE_MAPPER_ACES if on else Environment.TONE_MAPPER_FILMIC
	)
	for light: Node3D in _studio:
		light.visible = not on
	for light: OmniLight3D in _party_lights:
		light.visible = on
	_floor.set_shader_parameter("base", Color(0.03, 0.025, 0.05) if on else Color(0.27, 0.28, 0.31))
	_floor.set_shader_parameter("line", Color(0.5, 0.2, 0.9) if on else Color(0.36, 0.37, 0.41))
	_floor.set_shader_parameter("glow", 0.0)
	_pole.visible = not on and not sheet_showing
	if alien != null:
		alien.set_shine(1.0 if on else 0.0)
	for made: LabAlien in sheet:
		made.set_shine(1.0 if on else 0.0)
	RenderingServer.global_shader_parameter_set(GLOW_GLOBAL, PARTY_GLOW if on else 0.0)


## Turn the camera round by a drag of the pointer, in pixels.
func orbit(drag: Vector2) -> void:
	yaw -= drag.x * 0.008
	pitch = clampf(pitch + drag.y * 0.006, PITCH_LIMITS.x, PITCH_LIMITS.y)


## Nearer (positive steps) or further.
func zoom_by(steps: float) -> void:
	zoom = clampf(zoom * pow(0.88, steps), ZOOM_LIMITS.x, ZOOM_LIMITS.y)


## The usual view: a little from the side, a little from above.
func frame() -> void:
	yaw = 0.35
	pitch = 0.18
	zoom = 1.0


## Which of the sheet is at a point of the picture, or -1.
func sheet_at(point: Vector2) -> int:
	var nearest: int = -1
	var best: float = INF
	for index: int in sheet.size():
		var apart: float = point.distance_to(sheet_point(index))
		if apart < best:
			best = apart
			nearest = index
	var cell: float = sheet_point(0).distance_to(sheet_point(1)) if sheet.size() > 1 else 200.0
	return nearest if best < cell * 0.9 else -1


## Where on the picture one of the sheet is: the middle of its body.
func sheet_point(index: int) -> Vector2:
	if index < 0 or index >= sheet.size():
		return Vector2.INF
	var made: LabAlien = sheet[index]
	var middle: Vector3 = made.global_position + Vector3(0.0, made.recipe.height() * 0.5, 0.0)
	return camera.unproject_position(middle)


## Ring the one of the sheet at this point, or nothing; which one it is, or
## -1.
func hover(point: Vector2) -> int:
	var index: int = sheet_at(point) if sheet_showing else -1
	_ring.visible = index >= 0
	if index >= 0:
		_ring.position = _sheet_spot(index) + Vector3(0.0, 0.01, 0.0)
		_ring.scale = Vector3(_cell.x * 0.6, 0.1, _cell.x * 0.6)
	return index


func _process(delta: float) -> void:
	_time += delta
	DanceClock.now().tick(delta)
	if alien != null and alien.visible:
		alien.update(delta)
	if sheet_showing:
		for made: LabAlien in sheet:
			made.update(delta)
	if party:
		_light_the_party()
	_place_camera(1.0 - exp(-CAMERA_FOLLOW * delta))


func _place_camera(follow: float) -> void:
	var goal: Vector3 = Vector3(0.0, 0.6, 0.0)
	var distance: float = 4.0
	var look_yaw: float = yaw
	var look_pitch: float = pitch
	var half_high: float = tan(deg_to_rad(VIEW_ANGLE) * 0.5)
	var picture: Vector2 = Vector2(get_viewport().get_visible_rect().size)
	var half_wide: float = half_high * picture.x / maxf(picture.y, 1.0)
	if sheet_showing:
		# From the front and a little above, all of it in the picture.
		var high: float = _base() + (SHEET_ROWS - 1) * _cell.z + _biggest.y
		var deep: float = (SHEET_ROWS - 1) * _cell.y
		goal = Vector3(0.0, high * 0.42, -deep * 0.5)
		var wide: float = SHEET_COLUMNS * _cell.x
		distance = maxf(wide * 0.57 / half_wide, high * 0.66 / half_high) + deep * 0.5
		look_yaw = 0.0
		look_pitch = SHEET_PITCH
	elif alien != null:
		goal = Vector3(0.0, _size.y * 0.5, 0.0)
		distance = maxf(_size.y * 0.62 / half_high, _size.x * 0.62 / half_wide) * 1.1 + 0.5
	_target = _target.lerp(goal, follow)
	_distance = lerpf(_distance, distance * zoom, follow)
	var away: Vector3 = Vector3(
		sin(look_yaw) * cos(look_pitch), sin(look_pitch), cos(look_yaw) * cos(look_pitch)
	)
	camera.look_at_from_position(_target + away * _distance, _target)


## Where one of the sheet stands: the first at the top left, read like a
## page, the top row on the highest step at the back.
func _sheet_spot(index: int) -> Vector3:
	var column: int = index % SHEET_COLUMNS
	var tier: int = SHEET_ROWS - 1 - index / SHEET_COLUMNS
	return Vector3(
		(column - (SHEET_COLUMNS - 1) * 0.5) * _cell.x, _base() + tier * _cell.z, -tier * _cell.y
	)


func _light_the_party() -> void:
	var kick: float = Music.level(&"kick")
	var hat: float = Music.level(&"hat")
	var bass: float = Music.level(&"bass")
	var turn: float = _time * 0.35
	for index: int in _party_lights.size():
		var light: OmniLight3D = _party_lights[index]
		var angle: float = turn + index * TAU / _party_lights.size()
		light.position = Vector3(sin(angle) * 3.2, 2.6, cos(angle) * 3.2)
		light.light_energy = 1.4 + [kick, hat, bass][index] * 2.5
	_floor.set_shader_parameter("glow", 0.6 + kick * 1.4)
	var glow: float = PARTY_GLOW + Music.level(&"keys") * KEYS_GLOW
	RenderingServer.global_shader_parameter_set(GLOW_GLOBAL, glow)


func _build_world() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.glow_bloom = 0.1
	_environment.glow_intensity = 0.8
	_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)

	var shader: Shader = Shader.new()
	shader.code = GRID_SHADER
	_floor = ShaderMaterial.new()
	_floor.shader = shader
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	ground.mesh = plane
	ground.material_override = _floor
	add_child(ground)
	var platform: MeshInstance3D = Shapes.cylinder(
		1.25, 0.04, Shapes.paint(Color(0.34, 0.35, 0.39))
	)
	platform.position.y = -0.018
	add_child(platform)
	_studio.append(platform)

	_ring = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.7
	_ring.mesh = torus
	_ring.scale = Vector3(1.0, 0.1, 1.0)
	_ring.material_override = Shapes.paint(LabTheme.ACCENT, 1.5)
	_ring.visible = false
	add_child(_ring)
	_build_pole()


## A pole beside the alien marked every half metre, for judging its size.
func _build_pole() -> void:
	_pole = Node3D.new()
	_pole.position = Vector3(-1.1, 0.0, -1.1)
	add_child(_pole)
	var stick: MeshInstance3D = Shapes.cylinder(0.012, 3.0, Shapes.paint(Color(0.75, 0.76, 0.8)))
	stick.position.y = 1.5
	_pole.add_child(stick)
	for mark: int in range(1, 7):
		var height: float = mark * 0.5
		var notch: MeshInstance3D = Shapes.box(
			Vector3(0.12 if mark % 2 == 0 else 0.07, 0.012, 0.012), Shapes.paint(Color.WHITE)
		)
		notch.position.y = height
		_pole.add_child(notch)
		var label: Label3D = Label3D.new()
		label.text = ("%d m" % (mark / 2)) if mark % 2 == 0 else ("%.1f" % height)
		label.font_size = 28
		label.pixel_size = 0.0028
		label.outline_size = 6
		label.modulate = Color(1.0, 1.0, 1.0, 0.75)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position = Vector3(0.1, height, 0.0)
		_pole.add_child(label)


func _build_lights() -> void:
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(32.0), 0.0)
	key.light_energy = 1.05
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	add_child(key)
	_studio.append(key)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-15.0), deg_to_rad(-62.0), 0.0)
	fill.light_energy = 0.4
	fill.light_color = Color(0.75, 0.84, 1.0)
	add_child(fill)
	_studio.append(fill)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(180.0), 0.0)
	rim.light_energy = 0.55
	add_child(rim)
	_studio.append(rim)
	for colour: Color in [Color(1.0, 0.25, 0.7), Color(0.2, 0.85, 1.0), Color(1.0, 0.6, 0.15)]:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = colour
		light.omni_range = 7.0
		light.light_energy = 1.5
		light.visible = false
		add_child(light)
		_party_lights.append(light)
