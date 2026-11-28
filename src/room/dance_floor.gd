class_name DanceFloor
extends MultiMeshInstance3D
## A grid of floor tiles that light up with the song: a sweep that follows the
## playhead across the whole floor once a bar, a flash on every kick, and a
## slow drift of colour across the bar.

const GLOW_SHADER: Shader = preload("res://src/room/shaders/glow_instance.gdshader")
const GRID: int = 8
const TILE_SIZE: float = 1.0
const TILE_GAP: float = 0.1
## How bright a tile is at rest, on a kick and under the sweep, at the
## house lights (`ClubLook` has the dark club's).
const IDLE_GLOW: float = 0.14
const KICK_GLOW: float = 0.6
const SWEEP_GLOW: float = 0.5
## The sweep crosses the floor once in this many steps.
const SWEEP_STEPS: int = 16

## How many tiles across (x) and along (z).
var tiles: Vector2i
## How bright a tile at rest is now (the dimmer's doing).
var resting: float = IDLE_GLOW

var _hue: float = 0.0


func _init(count: Vector2i = Vector2i(GRID, GRID)) -> void:
	tiles = count
	var tile: BoxMesh = BoxMesh.new()
	tile.size = Vector3(TILE_SIZE, 0.06, TILE_SIZE)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GLOW_SHADER
	tile.material = material

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = tile
	multimesh.instance_count = tiles.x * tiles.y
	var pitch: float = TILE_SIZE + TILE_GAP
	var offset: Vector2 = Vector2(tiles.x - 1, tiles.y - 1) * pitch / 2.0
	for i: int in tiles.x * tiles.y:
		var column: int = i % tiles.x
		var row: int = i / tiles.x
		var spot: Vector3 = Vector3(column * pitch - offset.x, 0.03, row * pitch - offset.y)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
		multimesh.set_instance_color(i, Color(1.0, 1.0, 1.0, IDLE_GLOW))


## How big the whole floor is in metres, across and along, before scaling.
func extent() -> Vector2:
	return Vector2(tiles) * (TILE_SIZE + TILE_GAP)


func _process(delta: float) -> void:
	var kick: float = Music.level(&"kick")
	# The floor's colours follow the bass line: each bass note pulls the whole
	# floor towards its own colour.
	var wanted: float = Music.pitch(&"bass") * 0.7
	_hue = lerp_angle(_hue * TAU, wanted * TAU, 1.0 - exp(-6.0 * delta)) / TAU
	var sweep: int = Music.step % SWEEP_STEPS
	var spread: float = float(tiles.x + tiles.y)
	# In the dark club the tiles glow low and pulse; at the house lights
	# they flood the room as they always did.
	var steep: float = ClubLook.FLOOR_STEEP
	var idle: float = ClubLook.blend(IDLE_GLOW, ClubLook.FLOOR_IDLE, steep)
	resting = idle
	var on_kick: float = ClubLook.blend(KICK_GLOW, ClubLook.FLOOR_KICK, steep)
	# (In the silence the dark club has no sweep: the floor waits.)
	var swept: float = ClubLook.blend(SWEEP_GLOW, ClubLook.FLOOR_SWEEP * ClubLook.heat, steep)
	for i: int in tiles.x * tiles.y:
		var column: int = i % tiles.x
		var row: int = i / tiles.x
		var hue: float = fposmod((column + row) / spread + _hue, 1.0)
		var glow: float = idle
		if Music.playing:
			var checker: float = 1.0 if (column + row) % 2 == Music.step / 4 % 2 else 0.35
			glow += kick * on_kick * checker
			if column * SWEEP_STEPS / tiles.x == sweep:
				glow += swept
		var color: Color = Color.from_hsv(hue, 0.9, 1.0)
		color.a = glow
		multimesh.set_instance_color(i, color)
