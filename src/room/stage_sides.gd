class_name StageSides
extends Node3D
## The stage's two sides lit by which one is heard (iteration 7, package J:
## "some basic level changes to show very clearly what side is playing at
## that moment"). Each side has a warm spot over each of its six
## instruments, a lit frame and floor round them on the stand, and a wall
## of light on the back wall behind them with its name on it. The side heard
## is lit up; the other is dimmed, its spots low, its frame and wall a
## glow. A switch on its way makes the coming side blink on the beat; when
## it lands, it flashes up and the other goes down.
##
## It reads `Music` (the side heard, a switch waiting, the beat) once a
## frame and changes only materials and light energies.

## Each side's colour: the right warm pink, the left cyan (the room's neon).
const COLORS: Array[Color] = [Color(0.15, 0.85, 1.0), Color(1.0, 0.3, 0.65)]
const NAMES: Array[String] = ["LEFT", "RIGHT"]
## How bright, heard and not.
const SPOT_HEARD: float = 6.5
const SPOT_DIMMED: float = 0.6
const FRAME_HEARD: float = 4.0
const FRAME_DIMMED: float = 0.25
const FLOOR_HEARD: float = 0.55
const FLOOR_DIMMED: float = 0.0
const WALL_HEARD: float = 2.6
const WALL_DIMMED: float = 0.12
## How quickly a side comes up or goes down (a second's share), and the
## flash as a switch lands.
const FADE: float = 9.0
const FLASH: float = 2.5
## The stand's floor each side's light covers, on x out from the middle.
const INNER: float = 1.75
const OUTER: float = 10.5
const FRAME_WIDTH: float = 0.1

## How lit each side is now, 0 to 1 (and over, in a flash).
var lit: Array[float] = [0.0, 1.0]

var _spots: Array[Array] = [[], []]
var _frames: Array[StandardMaterial3D] = []
var _floors: Array[StandardMaterial3D] = []
var _walls: Array[StandardMaterial3D] = []
var _names: Array[Label3D] = []
var _flash: Array[float] = [0.0, 0.0]
var _heard: int = PartyRoom.RIGHT_SIDE


func _init() -> void:
	for side: int in 2:
		_build_side(side)
	_show()


func _process(delta: float) -> void:
	var heard: int = Music.side_heard()
	if heard != _heard:
		_heard = heard
		_flash[heard] = 1.0
	var coming: bool = Music.switch_waiting()
	var beat: float = 1.0 - Music.beat_phase
	for side: int in 2:
		var goal: float = 1.0 if side == heard else 0.0
		# The side coming in blinks on the beat until it lands.
		if coming and side != heard:
			goal = 0.25 + 0.5 * beat * beat
		lit[side] = lerpf(lit[side], goal, 1.0 - exp(-FADE * delta))
		_flash[side] = maxf(_flash[side] - delta * FLASH, 0.0)
	_show()


## The lights and the materials as `lit` and the flash say.
func _show() -> void:
	for side: int in 2:
		var amount: float = clampf(lit[side], 0.0, 1.0)
		var flash: float = _flash[side]
		for spot: SpotLight3D in _spots[side]:
			spot.light_energy = lerpf(SPOT_DIMMED, SPOT_HEARD, amount) + flash * 4.0
		# Unshaded, the colour itself shows: it is dimmed too.
		var tint: Color = COLORS[side] * lerpf(0.3, 1.0, minf(amount + flash, 1.0))
		_frames[side].albedo_color = tint
		_walls[side].albedo_color = tint
		_frames[side].emission_energy_multiplier = (
			lerpf(FRAME_DIMMED, FRAME_HEARD, amount) + flash * 6.0
		)
		_floors[side].emission_energy_multiplier = lerpf(FLOOR_DIMMED, FLOOR_HEARD, amount) + flash
		_floors[side].albedo_color.a = lerpf(0.0, 0.5, amount)
		_walls[side].emission_energy_multiplier = (
			lerpf(WALL_DIMMED, WALL_HEARD, amount) + flash * 4.0
		)
		_names[side].modulate = Color(1.0, 1.0, 1.0, lerpf(0.2, 1.0, amount))


func _build_side(side: int) -> void:
	var sign: float = 1.0 if side == PartyRoom.RIGHT_SIDE else -1.0
	var color: Color = COLORS[side]
	var hung: float = PartyRoom.STAND_HEIGHT + 5.3
	for part: StringName in PartyRoom.RIGHT_PLACES:
		var at: Vector3 = PartyRoom.place(part, side)
		var spot: SpotLight3D = SpotLight3D.new()
		spot.light_color = Color(1.0, 0.82, 0.62).lerp(color, 0.25)
		spot.spot_range = 12.0
		spot.spot_angle = 30.0
		spot.position = Vector3(at.x, hung, at.z + 2.2)
		spot.rotation.x = deg_to_rad(-68.0)
		add_child(spot)
		_spots[side].append(spot)

	# The frame and the floor round the side's six places, on the stand.
	var near: float = PartyRoom.STAND_FRONT - 0.35
	var far: float = PartyRoom.HALL_BACK + 0.25
	var middle: Vector2 = Vector2(sign * (INNER + OUTER) / 2.0, (near + far) / 2.0)
	var size: Vector2 = Vector2(OUTER - INNER, near - far)
	var y: float = PartyRoom.STAND_HEIGHT + 0.008
	var frame: StandardMaterial3D = _glow(color)
	_frames.append(frame)
	for along: float in [-1.0, 1.0]:
		_box(
			Vector3(size.x, 0.014, FRAME_WIDTH),
			Vector3(middle.x, y, middle.y + along * size.y * 0.5),
			frame
		)
		_box(
			Vector3(FRAME_WIDTH, 0.014, size.y),
			Vector3(middle.x + along * size.x * 0.5, y, middle.y),
			frame
		)
	var floor_paint: StandardMaterial3D = _glow(color)
	floor_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	floor_paint.albedo_color = Color(color, 0.5)
	_floors.append(floor_paint)
	_box(Vector3(size.x, 0.004, size.y), Vector3(middle.x, y - 0.004, middle.y), floor_paint)

	# The wall of light behind it, high on the back wall, with its name.
	var wall: StandardMaterial3D = _glow(color)
	_walls.append(wall)
	var high: float = PartyRoom.STAND_HEIGHT + 2.6
	var wall_at: Vector3 = Vector3(middle.x, high + 1.0, PartyRoom.HALL_BACK + 0.06)
	_box(Vector3(size.x, 0.16, 0.04), wall_at + Vector3(0.0, 1.0, 0.0), wall)
	_box(Vector3(size.x, 0.16, 0.04), wall_at - Vector3(0.0, 1.0, 0.0), wall)
	for end: float in [-1.0, 1.0]:
		_box(Vector3(0.16, 2.16, 0.04), wall_at + Vector3(end * size.x * 0.5, 0.0, 0.0), wall)
	var name: Label3D = Label3D.new()
	name.text = NAMES[side]
	name.font_size = 220
	name.pixel_size = 0.006
	name.outline_size = 0
	name.modulate = Color.WHITE
	name.no_depth_test = false
	name.shaded = false
	name.double_sided = false
	name.position = wall_at + Vector3(0.0, 0.0, 0.05)
	var label_color: Color = color.lightened(0.55)
	name.modulate = label_color
	add_child(name)
	_names.append(name)


static func _glow(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.emission_enabled = true
	paint.emission = color
	return paint


func _box(size: Vector3, at: Vector3, paint: StandardMaterial3D) -> void:
	var box: MeshInstance3D = Shapes.box(size, paint)
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)
