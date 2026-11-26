class_name PartyRoom
extends Node3D
## The party room: a box with a dance floor, a crowd, speakers and lights.
## The DJ booth sits at the -Z end and looks out over the room towards +Z.

const HALF_WIDTH: float = 10.0
const HALF_DEPTH: float = 9.0
const HEIGHT: float = 6.0
const WALL: float = 0.4
const DANCE_FLOOR_CENTER: Vector3 = Vector3(0.0, 0.0, 1.5)
const BOOTH_POSITION: Vector3 = Vector3(0.0, 0.0, -5.5)
const SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 6.6)
## Where the synth keyboard stands: beside the dance floor, its player with
## their back to the wall, looking across the floor.
const KEYBOARD_POSITION: Vector3 = Vector3(7.0, 0.0, 2.4)
const KEYBOARD_TURN: float = PI / 2.0
## Where the drum machine's table stands: a few steps along the same wall,
## its player looking across the floor too.
const DRUM_MACHINE_POSITION: Vector3 = Vector3(7.3, 0.0, -1.7)
const DRUM_MACHINE_TURN: float = PI / 2.0
const WALL_COLOR: Color = Color(0.1, 0.08, 0.16)
const NEON: Array[Color] = [Color(1.0, 0.2, 0.7), Color(0.15, 0.85, 1.0)]
const NEON_GLOW: float = 2.2

## The guests.
var crowd: Crowd

var _neon: Array[StandardMaterial3D] = []


func _init() -> void:
	add_child(Atmosphere.new())
	add_child(PostFx.new())
	_build_shell()
	_build_neon()

	var floor_tiles: DanceFloor = DanceFloor.new()
	floor_tiles.position = DANCE_FLOOR_CENTER
	add_child(floor_tiles)

	var lights: StageLights = StageLights.new()
	lights.position = DANCE_FLOOR_CENTER + Vector3(0.0, HEIGHT, 0.0)
	add_child(lights)

	var bars: LightBars = LightBars.new()
	bars.position = Vector3(0.0, HEIGHT - 0.25, 0.5)
	add_child(bars)

	for side: int in 2:
		var speaker: Speaker = Speaker.new(NEON[side])
		speaker.position = BOOTH_POSITION + Vector3((side * 2 - 1) * 4.2, 0.0, 0.3)
		speaker.rotation.y = (1 - side * 2) * 0.3
		add_child(speaker)

	var equalizer: EqualizerWall = EqualizerWall.new()
	equalizer.position = Vector3(0.0, 0.0, -HALF_DEPTH + 0.15)
	add_child(equalizer)

	_build_booth_light()
	_invite_guests()
	# Where everything turns and what nothing leaves while the world is
	# weightless.
	Liftoff.center = DANCE_FLOOR_CENTER
	Liftoff.room = AABB(
		Vector3(-HALF_WIDTH, 0.0, -HALF_DEPTH), Vector3(HALF_WIDTH * 2.0, HEIGHT, HALF_DEPTH * 2.0)
	)


func _build_shell() -> void:
	var wall: StandardMaterial3D = Shapes.paint(WALL_COLOR, 0.0, 0.85)
	var ground: StandardMaterial3D = Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
	var width: float = HALF_WIDTH * 2.0
	var depth: float = HALF_DEPTH * 2.0
	_place(Shapes.solid_box(Vector3(width, WALL, depth), ground), Vector3(0.0, -WALL / 2.0, 0.0))
	_place(
		Shapes.solid_box(Vector3(width, WALL, depth), wall), Vector3(0.0, HEIGHT + WALL / 2.0, 0.0)
	)
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.solid_box(Vector3(WALL, HEIGHT, depth), wall),
			Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, 0.0)
		)
		_place(
			Shapes.solid_box(Vector3(width, HEIGHT, WALL), wall),
			Vector3(0.0, HEIGHT / 2.0, side * (HALF_DEPTH + WALL / 2.0))
		)


## Thin glowing strips along the walls, so the room has edges in the dark.
func _build_neon() -> void:
	for level: int in 2:
		var material: StandardMaterial3D = Shapes.paint(NEON[level], NEON_GLOW, 0.3)
		_neon.append(material)
		var y: float = 0.12 if level == 0 else HEIGHT - 0.12
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(0.05, 0.05, HALF_DEPTH * 2.0), material),
				Vector3(side * (HALF_WIDTH - 0.04), y, 0.0)
			)
			_place(
				Shapes.box(Vector3(HALF_WIDTH * 2.0, 0.05, 0.05), material),
				Vector3(0.0, y, side * (HALF_DEPTH - 0.04))
			)


## The wall strips flash white with the snare.
func _process(_delta: float) -> void:
	var snare: float = Music.level(&"snare")
	for i: int in _neon.size():
		_neon[i].emission = NEON[i].lerp(Color.WHITE, snare * 0.8)
		_neon[i].emission_energy_multiplier = NEON_GLOW + snare * 7.0


func _build_booth_light() -> void:
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.62)
	light.light_energy = 5.0
	light.spot_range = 9.0
	light.spot_angle = 38.0
	light.position = BOOTH_POSITION + Vector3(0.0, HEIGHT - 0.4, 1.2)
	light.rotation.x = deg_to_rad(-68.0)
	add_child(light)


## The aliens: on the dance floor, with a lane down the middle so the way to
## the booth stays clear. A bigger crowd than the floor holds gets the whole
## room, apart from where the gear is and where the player comes in.
func _invite_guests() -> void:
	crowd = Crowd.new()
	var reach: float = DanceFloor.extent() / 2.0 - 0.6
	var center: Vector2 = Vector2(DANCE_FLOOR_CENTER.x, DANCE_FLOOR_CENTER.z)
	crowd.floor_area = Rect2(center - Vector2(reach, reach), Vector2(reach, reach) * 2.0)
	crowd.hall = Rect2(-HALF_WIDTH, -HALF_DEPTH, HALF_WIDTH * 2.0, HALF_DEPTH * 2.0).grow(-1.0)
	crowd.lane = Vector2(0.0, 1.1)
	crowd.stage = BOOTH_POSITION + Vector3(0.0, 1.4, 0.0)
	crowd.keep_clear = [
		Vector3(BOOTH_POSITION.x, 5.0, BOOTH_POSITION.z - 1.0),
		Vector3(KEYBOARD_POSITION.x + 0.8, 2.2, KEYBOARD_POSITION.z),
		Vector3(DRUM_MACHINE_POSITION.x + 0.8, 2.2, DRUM_MACHINE_POSITION.z),
		Vector3(SPAWN_POSITION.x, 1.4, SPAWN_POSITION.z),
	]
	add_child(crowd)


func _place(node: Node3D, at: Vector3) -> void:
	node.position = at
	# The shell of the room is what the camera stays in front of.
	var solid: StaticBody3D = node as StaticBody3D
	if solid != null:
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	add_child(node)
