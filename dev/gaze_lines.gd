class_name GazeLines
extends MeshInstance3D
## Dev-only: a line from the head of every guest that dances as itself to
## what it looks at, drawn over everything, for judging where the eyes go
## (`rave-gaze` in `dev/rave.gd`). Red: the player. Yellow: the stand (in the
## lobby, the middle of the ring). Green: a friend. Blue: the lights.
## Orange: where a blow came from. Magenta: a star on a star spot. A guest
## looking about as it pleases has no line.

const COLORS: Dictionary[int, Color] = {
	Gaze.Target.STAGE: Color(1.0, 0.85, 0.1),
	Gaze.Target.FRIEND: Color(0.2, 1.0, 0.35),
	Gaze.Target.LIGHTS: Color(0.3, 0.6, 1.0),
	Gaze.Target.PLAYER: Color(1.0, 0.1, 0.1),
	Gaze.Target.BLOW: Color(1.0, 0.5, 0.0),
	Gaze.Target.STAR: Color(1.0, 0.3, 1.0),
}

## How wide a line is at the head, metres.
const WIDTH: float = 0.04

var crowd: Crowd
var player: Node3D
var _lines: ImmediateMesh = ImmediateMesh.new()


func _ready() -> void:
	mesh = _lines
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.no_depth_test = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.render_priority = 10
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	_lines.clear_surfaces()
	if crowd == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = camera.global_position if camera != null else Vector3.UP * 10.0
	var drawn: bool = false
	for alien: Alien in crowd.split.running:
		if not alien.watching or not alien.built:
			continue
		var to: Vector3 = alien.get("_watch_point")
		var color: Color = COLORS[Gaze.Target.STAGE]
		var gaze: Gaze = alien.get("gaze") as Gaze
		if gaze != null:
			color = COLORS.get(gaze.target, Color.WHITE)
		elif player != null and to.distance_to(player.global_position) < 2.0:
			# An alien of before package A: it only ever watched the player.
			color = COLORS[Gaze.Target.PLAYER]
		var from: Vector3 = alien.global_transform * (alien.crown() - Vector3(0.0, 0.15, 0.0))
		to = from + (to - from) * 0.85
		if not drawn:
			_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			drawn = true
		# A spike turned to the camera, wide at the head, pointing at the
		# target.
		var side: Vector3 = (to - from).cross(eye - from).normalized() * WIDTH
		for corner: Vector3 in [from - side, from + side, to]:
			_lines.surface_set_color(color)
			_lines.surface_add_vertex(corner)
	if drawn:
		_lines.surface_end()
