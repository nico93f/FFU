@tool
class_name StarSpotPiece
extends LevelPiece
## A star spot: a round platform of its own with a spotlight over it, where
## a guest the player puts there dances its heart out (`StarSpot`,
## `StarStages`, `StarSpots`). Its place is the middle of its foot, on the
## floor it stands on; the way it is turned is the way its star faces at
## first (turned 0, towards -Z).
##
## One whose audience stands all `round` it gets a crowd packed round it in
## rings, and its star works the room; otherwise its audience is in front
## of it (a spot at the front of a stage, facing the dance floor).

const KIND: StringName = &"star_spot"

## How far its top reaches from its middle, and how high it is over its foot.
@export var radius: float = 1.0
@export var height: float = 2.0
## Its audience stands all round it.
@export var round: bool = true


func _tell(facts: LevelFacts) -> void:
	var top: Vector3 = position + Vector3(0.0, height, 0.0)
	var facing: float = deg_to_rad(Level.turn_of(basis))
	facts.star_spots.append(StarSpot.new(top, radius, facing, round, position.y))
	facts.add_disc(top, radius)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0:
		if not facts.hall.grow(0.05).has_point(position + Vector3(0.0, 0.1, 0.0)):
			found.append("it stands outside the hall")
		elif position.y + height + 1.6 > facts.hall.end.y:
			found.append("there is no room for a dancer between its top and the ceiling")
	return found


func _scaled(by: Vector3) -> void:
	radius = snappedf(radius * maxf(by.x, by.z), 0.05)
	height = snappedf(height * by.y, 0.1)


## The platforms are built together by the room (`StarStages`).
func _build() -> void:
	pass


func _sketch() -> void:
	var paint: StandardMaterial3D = Shapes.paint(Color(1.0, 0.75, 0.25), 0.8, 0.4)
	add_part(Shapes.cylinder(radius, height, paint), Vector3(0.0, height * 0.5, 0.0))
	ghost_arrow(radius + 0.8, Color(1.0, 0.8, 0.3, 0.8))
	ghost_words("STAR SPOT", Vector3(0.0, height + 0.5, 0.0), Color(1.0, 0.85, 0.4))
