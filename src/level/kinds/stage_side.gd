@tool
class_name StageSidePiece
extends LevelPiece
## The lit floor of one side of the stage (`StageSides`): a frame of light
## on the floor round that side's instruments, a glow inside it, and a wall
## of bars of light standing at its far (-Z) edge, all in the side's colour.
## The side that is heard is lit up and the other dimmed, so that it is
## plain across the hall which one plays. Its place is the middle of that
## floor, on what the instruments stand on; `size` is across (x) and along
## (z). It is not turned.

const KIND: StringName = &"stage_side"

## Which side of the stage it lights.
@export_enum("left", "right") var side: String = "right"
## Across (x) and along (z), in metres.
@export var size: Vector2 = Vector2(8.0, 8.0)
## A wall of bars of light at its far edge (put that edge against a wall).
@export var wall: bool = true


func sits_on_floor() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	var lit: LevelSide = LevelSide.new()
	lit.side = GearPiece.SIDES.find(side)
	lit.at = position
	lit.size = size
	lit.wall = wall
	facts.sides.append(lit)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if Level.turn_of(basis) != 0.0:
		found.append("it is not turned: its wall of light stands at its -Z edge")
	if absf(facts.ground(position.x, position.z) - position.y) > 0.05:
		found.append("it is not on the floor: move it up or down onto what it lights")
	return found


func _scaled(by: Vector3) -> void:
	size = (size * Vector2(by.x, by.z)).snappedf(0.25)


## The lights are built together by the room (`StageSides`).
func _build() -> void:
	pass


func _sketch() -> void:
	var tint: Color = StageSides.COLORS[maxi(GearPiece.SIDES.find(side), 0)]
	ghost_box(Vector3(size.x, 0.03, size.y), Vector3(0.0, 0.03, 0.0), Color(tint, 0.2))
	if wall:
		ghost_box(Vector3(size.x, 2.2, 0.05), Vector3(0.0, 3.6, -size.y * 0.5), Color(tint, 0.35))
	ghost_words("%s SIDE" % side.to_upper(), Vector3(0.0, 0.4, size.y * 0.3), tint)
