class_name GearScreen
extends Node3D
## The screen of an instrument: where its text is. A flat picture, drawn by
## any `Control`, shown on a sheet of glass that is a part of the object.
##
## Its origin is the middle of its bottom edge. It lies flat and faces up,
## with the top of the picture towards -Z; tip it up towards the player with
## `rotation.x`.
##
## The picture is drawn at `pixels`. Choose that close to the size the screen
## has in the focused view: much larger and small text shimmers, smaller and
## it is soft.
##
## It is drawn again every frame only while the camera is within
## `DRAWN_WITHIN` of it: from further off it could not be read, and an
## instrument's screen costs about 0.4 ms a frame to draw. It keeps showing
## what it last showed.

const GLASS: Color = Color(0.01, 0.012, 0.018)
const BEZEL: float = 0.012
const THICKNESS: float = 0.012
## How near the camera has to be for the picture to be drawn again, in
## metres, and how often that is looked at, in frames.
const DRAWN_WITHIN: float = 9.0
const LOOK_EVERY: int = 8

## What draws the picture.
var face: Control
## While near, it is drawn one frame in this many, or every frame (1): the
## studio's real instruments that nobody is at take turns (iteration 15,
## package A: three synthesizers and a drum machine, each screen about 0.4
## ms a frame). Its `face` is run only on its turn. `turn` is which of the
## frames is its own.
var every: int = 1:
	set(to):
		every = maxi(to, 1)
		if every == 1 and _drawing:
			if not on_demand:
				_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			face.process_mode = Node.PROCESS_MODE_INHERIT
var turn: int = 0
## Drawn only when its `face` draws itself again (`queue_redraw`), not every
## frame: an easy machine's screen, which changes only with the song and a
## step of the playhead (iteration 15, package F); since iteration 17's
## package F every synthesizer's and drum machine's too, whose faces draw
## themselves again only when what they show changes. The picture is kept
## between. Drawn by turns as well (`every`), its face is run only on its
## turn: it looks for a change a frame in so many.
var on_demand: bool = false:
	set(to):
		on_demand = to
		if to and not face.draw.is_connected(_on_face_drawn):
			face.draw.connect(_on_face_drawn)
		if to and _drawing:
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
## How many times its picture has been drawn (on demand), for measuring.
var drawn: int = 0
## Not drawn at all, whoever is near: a screen put away (a synthesizer's
## piano roll sunk into its body, iteration 15's package C). Its `face` is
## not run meanwhile, and it shows what it last showed.
var shut: bool = false:
	set(to):
		shut = to
		if to:
			_hold_shut()
		else:
			# Drawn again at once if the camera is near.
			_drawing = false
			_look()

var _viewport: SubViewport
var _drawing: bool = true
var _frames: int = 0


func _init(size: Vector2, pixels: Vector2i, drawn_by: Control) -> void:
	face = drawn_by
	var viewport: SubViewport = SubViewport.new()
	_viewport = viewport
	viewport.size = pixels
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	face.size = Vector2(pixels)
	viewport.add_child(face)
	add_child(viewport)

	var picture: StandardMaterial3D = StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.albedo_texture = viewport.get_texture()
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = plane
	sheet.material_override = picture
	sheet.position = Vector3(0.0, 0.0, -size.y / 2.0)
	add_child(sheet)

	# The housing: a dark slab the glass is set into.
	var slab: Vector3 = Vector3(size.x + BEZEL * 2.0, THICKNESS, size.y + BEZEL * 2.0)
	var housing: MeshInstance3D = Shapes.box(slab, Shapes.paint(GLASS, 0.0, 0.25))
	housing.position = Vector3(0.0, -THICKNESS / 2.0 - 0.0005, -size.y / 2.0)
	add_child(housing)


func _process(_delta: float) -> void:
	_frames += 1
	if shut:
		# Whatever else woke it this frame (a room that wakes its screens).
		_hold_shut()
		return
	if _frames % LOOK_EVERY == 0:
		_look()
	if _drawing and every > 1:
		var now: bool = (_frames + turn) % every == 0
		if not on_demand:
			_viewport.render_target_update_mode = (
				SubViewport.UPDATE_ONCE if now else SubViewport.UPDATE_DISABLED
			)
		face.process_mode = Node.PROCESS_MODE_INHERIT if now else Node.PROCESS_MODE_DISABLED


func _hold_shut() -> void:
	if _viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	face.process_mode = Node.PROCESS_MODE_DISABLED


## Whether the camera is near enough for the picture to be drawn.
func _look() -> void:
	if shut or not is_inside_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var near: bool = camera == null
	if camera != null:
		near = camera.global_position.distance_to(global_position) < DRAWN_WITHIN
	if near == _drawing:
		return
	_drawing = near
	var wanted: SubViewport.UpdateMode = (
		SubViewport.UPDATE_ALWAYS if near else SubViewport.UPDATE_DISABLED
	)
	if on_demand and near:
		# Once now, for whatever it was asked while it was far; then as asked.
		wanted = SubViewport.UPDATE_ONCE
		face.queue_redraw()
	_viewport.render_target_update_mode = wanted
	face.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


## Its face drew itself again: the picture is made once more (on demand).
func _on_face_drawn() -> void:
	if _drawing and not shut:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		drawn += 1
