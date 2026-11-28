class_name LightBars
extends Node3D
## Rows of ceiling strips that follow the lead: every note sends a pulse
## travelling down the room, coloured by how high the note is.

## How many strips and how long, unless the room says otherwise.
const BAR_COUNT: int = 9
const BAR_SIZE: Vector3 = Vector3(11.0, 0.08, 0.16)
const SPACING: float = 1.6
## How long a pulse takes over `BAR_COUNT` strips: the speed it travels at,
## however many there are.
const TRAVEL_SECONDS: float = 0.5
## How bright a strip is at rest and on a note of the lead, at the house
## lights (`ClubLook` has the dark club's).
const REST_GLOW: float = 0.25
const LEAD_GLOW: float = 6.0

var _count: int
var _materials: Array[StandardMaterial3D] = []
var _history: PackedFloat32Array = PackedFloat32Array()
var _hues: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0


## `count` strips across the room, each `length` long, `SPACING` apart, the
## first at -Z.
func _init(count: int = BAR_COUNT, length: float = BAR_SIZE.x) -> void:
	_count = count
	_history.resize(count)
	_hues.resize(count)
	for i: int in count:
		var material: StandardMaterial3D = Shapes.paint(Color.WHITE, 0.2, 0.3)
		var bar: MeshInstance3D = Shapes.box(Vector3(length, BAR_SIZE.y, BAR_SIZE.z), material)
		bar.position.z = (i - (count - 1) / 2.0) * SPACING
		add_child(bar)
		_materials.append(material)


func _process(delta: float) -> void:
	# Bar 0 shows the lead right now; each bar after it shows what the one
	# before showed a moment earlier.
	_clock += delta
	var hop: float = TRAVEL_SECONDS / BAR_COUNT
	while _clock >= hop:
		_clock -= hop
		for i: int in range(_count - 1, 0, -1):
			_history[i] = _history[i - 1]
			_hues[i] = _hues[i - 1]
	_history[0] = Music.level(&"lead")
	_hues[0] = 0.55 + Music.pitch(&"lead") * 0.45

	for i: int in _count:
		var color: Color = Color.from_hsv(fposmod(_hues[i], 1.0), 0.8, 1.0)
		_materials[i].albedo_color = color * 0.2
		_materials[i].emission = color
		_materials[i].emission_energy_multiplier = (
			ClubLook.blend(REST_GLOW, ClubLook.BARS_REST)
			+ _history[i] * ClubLook.blend(LEAD_GLOW, ClubLook.BARS_LEAD)
		)
