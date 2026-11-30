class_name GearKnob
extends GearPart
## A knob on an instrument: an encoder that turns without end stops, with a
## ring of light around it that shows where the thing it turns stands. Its
## origin is the middle of its foot, on the surface it stands on.
##
## What it turns is a `Dial` (an engine parameter, a number: see `src/ui/`).
## Give it another dial at any time and it shows that one; with none it is
## dark. `Instrument` does the turning: a drag up and down, the mouse wheel
## over it, a double click to put it back.

const RING_SHADER: Shader = preload("res://src/gear/shaders/ring.gdshader")
## The pointer's travel, from seven o'clock round to five o'clock.
const SWEEP: float = 1.5 * PI
const RING_GLOW: float = 1.1
const BODY: Color = Color(0.11, 0.11, 0.14)
const BODY_HOVER: Color = Color(0.2, 0.2, 0.26)
const BODY_HELD: Color = Color(0.3, 0.3, 0.38)
## What `Dial.moving` says: the section moves it, or a hand records it.
const MOVED: int = 1
const RECORDED: int = 2

## What the knob turns, or null.
var dial: Dial = null:
	set(value):
		if value == dial:
			return
		dial = value
		_listen()
		wake()
## The colour of its ring.
var tint: Color = GearLook.HINT:
	set(value):
		if value != tint:
			tint = value
			wake()

var _cap: Node3D
var _body: StandardMaterial3D
var _ring: ShaderMaterial
var _pointer: MeshInstance3D
var _shown: float = -2.0
var _shown_tint: Color = Color.BLACK
## The song player whose knob it shows (its dial's), whose changes wake it;
## and whether it looks every frame instead (a dial of no song player: a
## number of the instrument's own).
var _heard: SongPlayer = null
var _every_frame: bool = false


func _init(part_id: String, radius: float = 0.026, height: float = 0.032) -> void:
	id = part_id
	_cap = Node3D.new()
	add_child(_cap)
	_body = GearLook.plastic(BODY, 0.35)
	var body: MeshInstance3D = Shapes.cylinder(radius, height, _body)
	body.position.y = height / 2.0
	_cap.add_child(body)
	_pointer = Shapes.box(
		Vector3(radius * 0.16, 0.002, radius * 0.62), Shapes.paint(Color.WHITE, 1.0)
	)
	_pointer.position = Vector3(0.0, height + 0.001, -radius * 0.6)
	_cap.add_child(_pointer)

	_ring = ShaderMaterial.new()
	_ring.shader = RING_SHADER
	_ring.set_shader_parameter(&"glow", RING_GLOW)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 3.1
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = plane
	ring.material_override = _ring
	ring.position.y = 0.0015
	add_child(ring)

	var reach: float = radius * 1.45
	hit = AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, height, reach * 2.0))
	touch = Vector3(0.0, height, 0.0)


## What it turns and where that stands, for the line under the hint:
## "CUTOFF  5.00 kHz", and whether it moves by itself (iteration 16, package
## E): "CUTOFF  5.00 kHz  RECORDING" while a hand records it with REC on,
## "...  MOVES BY ITSELF" while the section moves it (its lane, a recording).
func says() -> String:
	if dial == null or not dial.available():
		return super()
	return "%s  %s%s" % [dial.label.to_upper(), dial.text(), moving_words(dial)]


## What follows a knob's value on the line naming it while it moves by
## itself or is recorded: "  MOVES BY ITSELF", "  RECORDING", or nothing.
static func moving_words(of: Dial) -> String:
	if of == null:
		return ""
	match of.moving():
		MOVED:
			return "  MOVES BY ITSELF"
		RECORDED:
			return "  RECORDING"
	return ""


func _ready() -> void:
	_paint_body()
	# Entering the tree switched it on: it looks once, then sleeps unless
	# something moves it.
	wake()


## Look at the dial again this frame (and every frame while it moves by
## itself, is held, or has no song player to say when it changed). What
## wakes it: a new dial or tint, the pointer, its song player's song
## changed (a knob set anywhere), loaded, or a step begun (a section's
## change of a knob starts on a bar line, a hand that records lets go
## between). Iteration 17, package F: the stage's 140 knobs each read where
## its parameter stood every frame.
func wake() -> void:
	set_process(true)


func _process(_delta: float) -> void:
	var moving: int = _show_dial()
	if moving == 0 and not held and not _every_frame:
		set_process(false)


## The ring and the pointer where the dial stands; what `Dial.moving` says.
func _show_dial() -> int:
	var stands: float = -1.0
	var moving: int = 0
	if dial != null and dial.available():
		stands = clampf(dial.position(), 0.0, 1.0)
		moving = dial.moving()
	# Recording: the ring in REC's red while the hand has it.
	var ring: Color = Gear.RECORD if moving == RECORDED else tint
	if is_equal_approx(stands, _shown) and ring == _shown_tint:
		return moving
	_shown = stands
	_shown_tint = ring
	_pointer.visible = stands >= 0.0
	_cap.rotation.y = -(maxf(stands, 0.0) - 0.5) * SWEEP
	_ring.set_shader_parameter(&"value", stands)
	_ring.set_shader_parameter(&"tint", Vector3(ring.r, ring.g, ring.b))
	return moving


func _hover_changed() -> void:
	_paint_body()
	wake()


func _held_changed() -> void:
	_paint_body()
	wake()


## Its dial's song player wakes it when its song changes; a dial of none
## (a number of the instrument's own) is looked at every frame.
func _listen() -> void:
	var param: ParamDial = dial as ParamDial
	var music: SongPlayer = param.music if param != null else null
	_every_frame = dial != null and music == null
	if music == _heard:
		return
	if is_instance_valid(_heard):
		_heard.song_changed.disconnect(wake)
		_heard.song_loaded.disconnect(wake)
		_heard.step_started.disconnect(_on_step)
	_heard = music
	if music != null:
		music.song_changed.connect(wake)
		music.song_loaded.connect(wake)
		music.step_started.connect(_on_step)


## A step begun: a section's change of a knob, or a recording played back,
## may start moving it now. Only while something of its track moves at all
## (`SongPlayer.moving_knobs`, worked out once a frame): otherwise a
## hundred knobs would look on every step for nothing.
func _on_step(_step: int) -> void:
	var param: ParamDial = dial as ParamDial
	if param == null or not _heard.moving_knobs(param.track).is_empty():
		set_process(true)


## Its body a shade lighter under the pointer and while held: painted when
## either changes, not every frame (iteration 17, package F).
func _paint_body() -> void:
	_body.albedo_color = BODY_HELD if held else (BODY_HOVER if hovered else BODY)
