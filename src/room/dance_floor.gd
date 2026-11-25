class_name DanceFloor
extends MultiMeshInstance3D
## A grid of floor tiles that light up with the song: a sweep that follows the
## playhead, a flash on every kick, and a slow drift of colour across the bar.

const GLOW_SHADER: Shader = preload("res://src/room/shaders/glow_instance.gdshader")
const GRID: int = 8
const TILE_SIZE: float = 1.0
const TILE_GAP: float = 0.1
const IDLE_GLOW: float = 0.14

var _hue: float = 0.0


func _init() -> void:
	var tile: BoxMesh = BoxMesh.new()
	tile.size = Vector3(TILE_SIZE, 0.06, TILE_SIZE)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GLOW_SHADER
	tile.material = material

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = tile
	multimesh.instance_count = GRID * GRID
	var pitch: float = TILE_SIZE + TILE_GAP
	var offset: float = (GRID - 1) * pitch / 2.0
	for i: int in GRID * GRID:
		var column: int = i % GRID
		var row: int = i / GRID
		var spot: Vector3 = Vector3(column * pitch - offset, 0.03, row * pitch - offset)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
		multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, IDLE_GLOW))


## Width of the whole floor in metres.
static func extent() -> float:
	return GRID * (TILE_SIZE + TILE_GAP)


func _process(delta: float) -> void:
	var kick: float = Music.level(&"kick")
	# The floor's colours follow the bass line: each bass note pulls the whole
	# floor towards its own colour.
	var wanted: float = Music.pitch(&"bass") * 0.7
	_hue = lerp_angle(_hue * TAU, wanted * TAU, 1.0 - exp(-6.0 * delta)) / TAU
	var sweep_column: int = Music.step % GRID
	for i: int in GRID * GRID:
		var column: int = i % GRID
		var row: int = i / GRID
		var hue: float = fposmod((column + row) / float(GRID * 2) + _hue, 1.0)
		var glow: float = IDLE_GLOW
		if Music.playing:
			var checker: float = 1.0 if (column + row) % 2 == Music.step / 4 % 2 else 0.35
			glow += kick * 0.6 * checker
			if column == sweep_column:
				glow += 0.5
		var color: Color = Color.from_hsv(hue, 0.9, 1.0)
		color.a = glow
		multimesh.set_instance_color(i, color)
