class_name EqualizerWall
extends MultiMeshInstance3D
## A wall of bars behind the booth, one group per track: each group jumps when
## its track plays, in that track's colour. Origin at floor level, faces +Z.
## (A group a part of the first set: each jumps with the louder of its two
## instruments on the stage, `Music.level`.)

const GLOW_SHADER: Shader = preload("res://src/room/shaders/glow_instance.gdshader")
const BARS_PER_TRACK: int = 5
const BAR_WIDTH: float = 0.42
const BAR_GAP: float = 0.14
const MIN_HEIGHT: float = 0.25
const MAX_HEIGHT: float = 4.6
const FALL_SPEED: float = 5.0

var _heights: PackedFloat32Array = PackedFloat32Array()
var _shape: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(BAR_WIDTH, 1.0, 0.12)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GLOW_SHADER
	bar.material = material

	var count: int = Music.song.set_tracks(0).size() * BARS_PER_TRACK
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = bar
	multimesh.instance_count = count
	_heights.resize(count)
	_shape.resize(count)
	for i: int in count:
		# Each bar in a group peaks at a different height, so a hit reads as
		# a little mountain instead of a block.
		var within: float = float(i % BARS_PER_TRACK) / (BARS_PER_TRACK - 1)
		_shape[i] = 0.45 + 0.55 * sin(within * PI)
		_heights[i] = 0.0
	_layout()


func _process(delta: float) -> void:
	var tracks: Array[Track] = Music.song.tracks
	for i: int in multimesh.instance_count:
		var level: float = Music.level(tracks[i / BARS_PER_TRACK].id) * _shape[i]
		_heights[i] = maxf(level, _heights[i] - FALL_SPEED * delta)
	_layout()


func _layout() -> void:
	var tracks: Array[Track] = Music.song.tracks
	var count: int = multimesh.instance_count
	var pitch: float = BAR_WIDTH + BAR_GAP
	var offset: float = (count - 1) * pitch / 2.0
	for i: int in count:
		var height: float = lerpf(MIN_HEIGHT, MAX_HEIGHT, _heights[i])
		var shape: Basis = Basis.from_scale(Vector3(1.0, height, 1.0))
		var spot: Vector3 = Vector3(offset - i * pitch, height / 2.0, 0.0)
		multimesh.set_instance_transform(i, Transform3D(shape, spot))
		var color: Color = tracks[i / BARS_PER_TRACK].color
		color.a = 0.12 + _heights[i] * 0.5
		multimesh.set_instance_color(i, color)
