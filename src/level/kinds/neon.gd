@tool
class_name NeonPiece
extends LevelPiece
## A strip of light: a thin glowing bar, anywhere, in one of the room's two
## neon colours, that flashes white with the snare like the strips on the
## walls. Its place is its middle; `size` is the bar itself (make one side
## long). Nothing bumps into it.

const KIND: StringName = &"neon"

## The bar: across (x), thick (y), along (z).
@export var size: Vector3 = Vector3(4.0, 0.05, 0.05)
## Which of the room's two neon colours: 0 pink, 1 cyan.
@export_range(0, 1) var colour: int = 0


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.01)


func _build() -> void:
	add_part(Shapes.box(size, PartyRoom.neon_paint(party, colour)))
