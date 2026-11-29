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


## In the editor: faint, so that the floor under them is seen from above.
func _sketch() -> void:
	for index: int in count:
		ghost_box(
			Vector3(length, LightBars.BAR_SIZE.y, LightBars.BAR_SIZE.z),
			Vector3(0.0, 0.0, (index - (count - 1) / 2.0) * LightBars.SPACING),
			Color(1.0, 1.0, 1.0, 0.22)
		)
