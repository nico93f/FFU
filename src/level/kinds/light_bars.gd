@tool
class_name LightBarsPiece
extends LevelPiece
## Strips of light under the ceiling that follow the lead: every note sends
## a pulse travelling from the first strip to the last, coloured by how high
## the note is (`LightBars`). Its place is the middle of the rows; the
## strips lie across (x), 1.6 m apart along z, the first at -Z.

const KIND: StringName = &"light_bars"

## How many strips, and how long each is.
@export_range(1, 60) var count: int = 9
@export var length: float = 11.0


func _build() -> void:
	add_part(LightBars.new(count, length))


func _sketch() -> void:
	var paint: StandardMaterial3D = Shapes.paint(Color.WHITE, 0.6, 0.3)
	for index: int in count:
		add_part(
			Shapes.box(Vector3(length, LightBars.BAR_SIZE.y, LightBars.BAR_SIZE.z), paint),
			Vector3(0.0, 0.0, (index - (count - 1) / 2.0) * LightBars.SPACING)
		)
