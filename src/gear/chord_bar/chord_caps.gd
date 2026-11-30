class_name ChordCaps
extends Node
## The little screens in the Chord Bar's seven chord buttons (iteration 15,
## package F, as page 03 of `auditions/2026-11-29-easy-inputs/` draws them:
## the user's "I would like to see the keyboard notes"): in each cap the
## chord's name, its very notes lit on a keyboard, and the notes spelled,
## the root first. They are the notes a slap plays now: voiced from the
## chord before, at the Chord Bar's height, in its colour (`ChordBar.
## voicing_of`), so a keyboard player can say "that is the chord, voiced
## like that" before striking it.
##
## One picture for all seven (an atlas a cell a chord, `CELL`), drawn again
## only when what it shows changes (the key, the colour, the height, the
## chord it leads from: at most once a bar while the loop plays) and only
## while the camera is near; each cap shows its cell of it on a quad that
## squashes with the cap.

## A cap's picture, in pixels, and the seven side by side.
const CELL: Vector2i = Vector2i(200, 116)
const CELLS: int = Progression.DEGREES
## Within `DRAWN_WITHIN` of the camera it is drawn when it changes.
const DRAWN_WITHIN: float = 9.0
const LOOK_EVERY: int = 8

## How many times the picture was drawn, for measuring.
var drawn: int = 0
## Its viewport's texture, and each cap's quad.
var quads: Array[MeshInstance3D] = []

var _bar: ChordBar
var _viewport: SubViewport
var _face: Face
var _near: bool = true
var _frames: int = 0


## What draws the seven cells.
class Face:
	extends Control
	var caps: ChordCaps
	var bar: ChordBar
	var shown: Array = []

	func _process(_delta: float) -> void:
		var wanted: Array = caps.state()
		if wanted != shown:
			shown = wanted
			queue_redraw()

	func _draw() -> void:
		var started: int = Time.get_ticks_usec()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.04))
		for degree: int in CELLS:
			caps.draw_cell(self, degree, Rect2(Vector2(degree * CELL.x, 0.0), Vector2(CELL)))
		PlugLook.drew(started)


func _init(bar: ChordBar) -> void:
	_bar = bar
	name = "ChordCaps"
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(CELL.x * CELLS, CELL.y)
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_face = Face.new()
	_face.caps = self
	_face.bar = bar
	_face.size = Vector2(_viewport.size)
	_face.draw.connect(_on_drawn)
	_viewport.add_child(_face)
	add_child(_viewport)


## A quad showing cap `degree`'s cell, `size` across and up, for a cap to
## carry.
func quad(degree: int, size: Vector2) -> MeshInstance3D:
	var picture: StandardMaterial3D = StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.albedo_texture = _viewport.get_texture()
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	picture.uv1_scale = Vector3(1.0 / CELLS, 1.0, 1.0)
	picture.uv1_offset = Vector3(float(degree) / CELLS, 0.0, 0.0)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = plane
	made.material_override = picture
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quads.append(made)
	return made


func _process(_delta: float) -> void:
	_frames += 1
	if _frames % LOOK_EVERY != 0 or quads.is_empty() or not quads[0].is_inside_tree():
		return
	var camera: Camera3D = quads[0].get_viewport().get_camera_3d()
	var near: bool = camera == null
	if camera != null:
		near = camera.global_position.distance_to(quads[0].global_position) < DRAWN_WITHIN
	if near == _near:
		return
	_near = near
	_face.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	if near:
		_face.shown = []


## What the caps show, as data: when it changes they are drawn again.
func state() -> Array:
	var music: SongPlayer = _bar.music
	var voicings: Array = []
	for degree: int in CELLS:
		voicings.append(_bar.voicing_of(degree))
	return [music.song.key.root, music.song.key.scale, _bar.style.colour, voicings]


## The notes cap `degree` shows, spelled, the root first: "A C E G".
func spelled(degree: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in _bar.voicing_of(degree):
		out.append(_bar.music.song.key.spell(pitch))
	return " ".join(out)


## One cap's picture: the chord's name, its notes on a keyboard, spelled.
func draw_cell(on: CanvasItem, degree: int, rect: Rect2) -> void:
	var music: SongPlayer = _bar.music
	var chord: Chord = Chord.new(music.song.key, degree, _bar.style.colour)
	var tint: Color = chord.color()
	var cell: Rect2 = rect.grow(-3.0)
	Gear.fill(on, cell, Color(0.03, 0.035, 0.055), 8)
	Gear.outline(on, cell, Color(tint, 0.55), 8, 2)
	var top: Rect2 = Rect2(cell.position + Vector2(6.0, 2.0), Vector2(cell.size.x - 12.0, 34.0))
	Gear.text(on, top, chord.name(), 30, tint.lightened(0.15))
	var pitches: PackedInt32Array = _bar.voicing_of(degree)
	var span: Vector2i = _bar.style.span()
	var low: int = ChordKeys.c_under(span.x)
	var lit: Dictionary = {}
	for pitch: int in pitches:
		lit[pitch] = tint
	var keys: Rect2 = Rect2(cell.position + Vector2(8.0, 38.0), Vector2(cell.size.x - 16.0, 40.0))
	ChordKeys.draw(on, keys, low, span.y + 1, lit)
	var names: Rect2 = Rect2(cell.position + Vector2(4.0, 80.0), Vector2(cell.size.x - 8.0, 26.0))
	Gear.text(on, names, spelled(degree).replace(" ", "  "), 20, Gear.TEXT)


func _on_drawn() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	drawn += 1
