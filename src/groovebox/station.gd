class_name GrooveboxStation
extends Focusable
## The DJ booth: a table with the groovebox on it and a stool behind it.
## Origin at floor level. The DJ sits on the -Z side and faces +Z.
##
## Sitting down here brings up the flat groovebox (`panel`), the "mother
## groovebox" with every parameter of the engine.
##
## The device here is the "hardware" the player sees in the world. Its pads
## mirror the playhead and the bar that is playing, on the track the groovebox
## is pointed at.

const TABLE: Vector3 = Vector3(2.6, 0.95, 0.9)
const DEVICE: Vector3 = Vector3(1.36, 0.1, 0.62)
const DEVICE_TILT: float = -0.2
const PAD_COLUMNS: int = 8
const PAD_SPACING: float = 0.115
const PAD_SIZE: float = 0.09
const INTERACT_RANGE: float = 2.9
const SEAT_OFFSET: Vector3 = Vector3(0.0, 0.0, -0.98)
const EXIT_OFFSET: Vector3 = Vector3(1.5, 0.0, -1.1)
const VIEW_OFFSET: Vector3 = Vector3(0.95, 2.75, -2.7)
const VIEW_TARGET: Vector3 = Vector3(0.0, -0.45, 2.0)
const BODY_COLOR: Color = Color(0.85, 0.85, 0.8)
const PAD_OFF: Color = Color(0.2, 0.2, 0.24)
const TRIM_GLOW: float = 2.0

## The flat groovebox this booth opens. Set by whoever builds the room.
var panel: GrooveboxPanel = null

var _pads: Array[StandardMaterial3D] = []
var _screen: StandardMaterial3D
var _trim: StandardMaterial3D


func _init() -> void:
	reach = INTERACT_RANGE
	var table: StaticBody3D = Shapes.solid_box(TABLE, Shapes.paint(Color(0.09, 0.08, 0.12)))
	table.position.y = TABLE.y / 2.0
	add_child(table)
	_trim = Shapes.paint(Color(1.0, 0.75, 0.2), TRIM_GLOW)
	var trim: MeshInstance3D = Shapes.box(Vector3(TABLE.x, 0.04, 0.04), _trim)
	trim.position = Vector3(0.0, TABLE.y - 0.1, TABLE.z / 2.0 + 0.01)
	add_child(trim)

	var stool: MeshInstance3D = Shapes.cylinder(0.24, 0.5, Shapes.paint(Color(0.2, 0.18, 0.26)))
	stool.position = SEAT_OFFSET + Vector3(0.0, 0.25, 0.0)
	add_child(stool)

	var device: Node3D = Node3D.new()
	device.position = Vector3(0.0, TABLE.y + 0.1, -0.05)
	device.rotation.x = DEVICE_TILT
	add_child(device)
	device.add_child(Shapes.box(DEVICE, Shapes.paint(BODY_COLOR, 0.0, 0.4)))

	# Steps run left to right as the DJ sees them, which is +X to -X.
	var top: float = DEVICE.y / 2.0
	for i: int in Song.STEPS_PER_BAR:
		var material: StandardMaterial3D = Shapes.paint(PAD_OFF, 0.2, 0.4)
		var pad: MeshInstance3D = Shapes.box(Vector3(PAD_SIZE, 0.03, PAD_SIZE), material)
		var column: int = i % PAD_COLUMNS
		var row: int = i / PAD_COLUMNS
		pad.position = Vector3(0.56 - column * PAD_SPACING, top + 0.015, 0.1 - row * 0.2)
		device.add_child(pad)
		_pads.append(material)

	for i: int in 4:
		var knob: MeshInstance3D = Shapes.cylinder(
			0.04, 0.06, Shapes.paint(Color(0.15, 0.15, 0.18))
		)
		knob.position = Vector3(-0.44 - (i % 2) * 0.13, top + 0.03, 0.1 - (i / 2) * 0.2)
		device.add_child(knob)

	_screen = Shapes.paint(Color(0.2, 1.0, 0.8), 1.0)
	var screen: MeshInstance3D = Shapes.box(Vector3(0.3, 0.02, 0.1), _screen)
	screen.position = Vector3(-0.5, top + 0.01, -0.22)
	device.add_child(screen)


func _process(_delta: float) -> void:
	var track: Track = Music.song.tracks[Music.selected]
	var first_step: int = Music.bar * Song.STEPS_PER_BAR
	for i: int in _pads.size():
		var color: Color = PAD_OFF
		var glow: float = 0.2
		if not track.notes_at(first_step + i).is_empty():
			color = track.color
			glow = 1.6
		if Music.playing and i == Music.step - first_step:
			color = color.lerp(Color.WHITE, 0.75)
			glow = 4.0
		_pads[i].albedo_color = color
		_pads[i].emission = color
		_pads[i].emission_energy_multiplier = glow
	_screen.emission_energy_multiplier = 0.8 + Music.level(&"kick") * 2.0
	_trim.emission_energy_multiplier = TRIM_GLOW + Music.level(&"hat") * 9.0


func prompt() -> String:
	return "E  sit at the groovebox"


func hint() -> String:
	return panel.hint()


func pointed() -> String:
	return panel.pointed()


## What the faceplate's control under the pointer does, as a key of the table
## of words (iteration 17, package D).
func _words_key() -> String:
	return panel.about()


func enter(player: Player, rig: CameraRig) -> void:
	player.sit(seat())
	rig.enter_seated(view())
	panel.visible = true


func leave(player: Player, rig: CameraRig) -> void:
	var facing: float = player.global_rotation.y
	player.stand(exit_spot())
	rig.enter_follow(facing)
	panel.visible = false


## Where the player sits: floor level, facing out over the room.
func seat() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), global_position + SEAT_OFFSET)


func exit_spot() -> Vector3:
	return global_position + EXIT_OFFSET


## Where the seated camera sits: behind the DJ's shoulder, looking past the
## groovebox at the dance floor.
func view() -> Transform3D:
	var from: Vector3 = global_position + VIEW_OFFSET
	return Transform3D(Basis.IDENTITY, from).looking_at(global_position + VIEW_TARGET)
