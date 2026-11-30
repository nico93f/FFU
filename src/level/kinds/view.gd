@tool
class_name ViewPiece
extends LevelPiece
## A camera with a name: where it stands (its place) and what it looks at.
## The game shows nothing through it by itself; the tools take pictures and
## clips from one by its name (`--arg rave-view=NAME` in `dev/rave.tscn`).
## A cutscene's camera would be one of these with more to say.
##
## What the tools call it is its name without the `view ` in front (a piece
## named `view top` is the view `top`), so that a view and a place can be
## called the same.

const KIND: StringName = &"view"
const PREFIX: String = "view "

## The point it looks at.
@export var aim: Vector3 = Vector3.ZERO
## Its lens, in degrees up and down.
@export_range(10.0, 120.0) var lens: float = 60.0
## The ceilings are taken away for it (a view from above).
@export var roofless: bool = false


## In a club's level and in a studio's (iteration 18, package B).
func belongs() -> int:
	return EITHER


func _tell(facts: LevelFacts) -> void:
	facts.views[String(name).trim_prefix(PREFIX)] = [position, aim, lens, roofless]


func _build() -> void:
	pass


func _sketch() -> void:
	var tint: Color = Color(0.7, 0.8, 1.0, 0.8)
	ghost_box(Vector3(0.4, 0.3, 0.3), Vector3.ZERO, tint)
	ghost_words(String(name), Vector3(0.0, 0.5, 0.0), Color(0.8, 0.9, 1.0))
