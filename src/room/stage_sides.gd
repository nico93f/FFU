class_name StageSides
extends Node3D
## The stage's two sides lit by which one is heard (iteration 7, package J:
## "some basic level changes to show very clearly what side is playing at
## that moment"). Each side has a warm spot over each of its instruments
## (hung by the level's `gear` pieces and handed over), and, where the level
## has a `stage_side` piece for it, a lit frame and floor round them and a
## wall of light at the far edge of that floor. The side heard is lit up;
## the other is dimmed, its spots low, its frame and wall a glow. A switch
## on its way makes the coming side blink on the beat; when it lands, it
## flashes up and the other goes down.
##
## It reads `Music` (the side heard, a switch waiting, the beat) once a
## frame and changes only materials and light energies.

## Each side's colour: the right warm pink, the left cyan (the room's neon).
const COLORS: Array[Color] = [Color(0.15, 0.85, 1.0), Color(1.0, 0.3, 0.65)]
## How many upright bars of light fill the wall of light behind a side (no
## words: the user wants "less text, more lights").
const WALL_BARS: int = 9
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
const FRAME_WIDTH: float = 0.1
## How high over its floor the middle of a side's wall of light is, and how
## far behind the floor's far edge it stands.
const WALL_HIGH: float = 3.6
const WALL_BEHIND: float = 0.19

## How lit each side is now, 0 to 1 (and over, in a flash).
var lit: Array[float] = [0.0, 1.0]

var _spots: Array[Array] = [[], []]
var _frames: Array[Array] = [[], []]
var _floors: Array[Array] = [[], []]
var _walls: Array[Array] = [[], []]
var _flash: Array[float] = [0.0, 0.0]
var _heard: int = PartyRoom.RIGHT_SIDE


## The lights of a level's stage: the lit floors its facts list, and the
## spots over each side's instruments (`spots`: the left's, the right's).
func _init(facts: LevelFacts, spots: Array[Array]) -> void:
	for side: int in 2:
		for spot: SpotLight3D in spots[side]:
			spot.light_color = Color(1.0, 0.82, 0.62).lerp(COLORS[side], 0.25)
			_spots[side].append(spot)
	for floor_of: LevelSide in facts.sides:
		_build_side(floor_of)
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
		for frame: StandardMaterial3D in _frames[side]:
			frame.albedo_color = tint
			frame.emission_energy_multiplier = (
				lerpf(FRAME_DIMMED, FRAME_HEARD, amount) + flash * 6.0
			)
		for floor_paint: StandardMaterial3D in _floors[side]:
			floor_paint.emission_energy_multiplier = (
				lerpf(FLOOR_DIMMED, FLOOR_HEARD, amount) + flash
			)
			floor_paint.albedo_color.a = lerpf(0.0, 0.5, amount)
		for wall: StandardMaterial3D in _walls[side]:
			wall.albedo_color = tint
			wall.emission_energy_multiplier = lerpf(WALL_DIMMED, WALL_HEARD, amount) + flash * 4.0


## The frame and the floor of one side's lit floor, and its wall of light.
func _build_side(floor_of: LevelSide) -> void:
	var side: int = clampi(floor_of.side, 0, 1)
	var color: Color = COLORS[side]
	var middle: Vector2 = Vector2(floor_of.at.x, floor_of.at.z)
	var size: Vector2 = floor_of.size
	var y: float = floor_of.at.y + 0.008
	var frame: StandardMaterial3D = _glow(color)
	_frames[side].append(frame)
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
	_floors[side].append(floor_paint)
	_box(Vector3(size.x, 0.004, size.y), Vector3(middle.x, y - 0.004, middle.y), floor_paint)
	if not floor_of.wall:
		return
	# The wall of light behind it, high on the wall at its far edge: a frame
	# filled with upright bars of its colour, lit up with the side heard. No
	# words (the user, of a sign that said LEFT and RIGHT: "less text, more
	# lights").
	var wall: StandardMaterial3D = _glow(color)
	_walls[side].append(wall)
	var wall_at: Vector3 = Vector3(
		middle.x, floor_of.at.y + WALL_HIGH, middle.y - size.y * 0.5 - WALL_BEHIND
	)
	_box(Vector3(size.x, 0.16, 0.04), wall_at + Vector3(0.0, 1.0, 0.0), wall)
	_box(Vector3(size.x, 0.16, 0.04), wall_at - Vector3(0.0, 1.0, 0.0), wall)
	for end: float in [-1.0, 1.0]:
		_box(Vector3(0.16, 2.16, 0.04), wall_at + Vector3(end * size.x * 0.5, 0.0, 0.0), wall)
	for bar: int in WALL_BARS:
		var across: float = (float(bar) + 1.0) / float(WALL_BARS + 1) - 0.5
		_box(Vector3(0.1, 1.7, 0.03), wall_at + Vector3(across * size.x, 0.0, 0.02), wall)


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
