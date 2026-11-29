@tool
class_name LevelSide
extends RefCounted
## The lit floor of one side of the stage, as a level's facts have it
## (`LevelFacts.sides`, from a `stage_side` piece; `StageSides` builds it).

## Which side: 0 the left, 1 the right.
var side: int = 1
## Its middle, on the floor it lights, and how big it is (across, along).
var at: Vector3 = Vector3.ZERO
var size: Vector2 = Vector2.ONE
## Whether a wall of light stands at its far edge.
var wall: bool = true
