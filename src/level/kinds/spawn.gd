@tool
class_name SpawnPiece
extends LevelPiece
## Where the player comes in: standing here, facing the way this piece is
## turned (turned 0, towards -Z). The guests keep a circle round it clear,
## for the door that swings there and the few things that lie about. A level
## has one.

const KIND: StringName = &"spawn"

## Nobody stands within this far of it, in metres.
@export var clear: float = PartyRoom.SPAWN_CLEAR


func sits_on_floor() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	facts.spawns += 1
	facts.spawn = position
	facts.spawn_yaw = deg_to_rad(Level.turn_of(basis))
	if clear > 0.0:
		facts.keep_clear.append(Vector3(position.x, clear, position.z))
	facts.markers["door"] = Vector4(position.x, position.y, position.z, Level.turn_of(basis))


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if absf(facts.ground(position.x, position.z) - position.y) > 0.05:
		found.append("it is not on the floor: the player would start in the air or in a platform")
	return found


func _build() -> void:
	pass


func _sketch() -> void:
	var tint: Color = Color(0.4, 1.0, 0.5, 0.7)
	ghost_box(Vector3(0.6, 1.5, 0.6), Vector3(0.0, 0.75, 0.0), tint)
	ghost_arrow(1.6, tint)
	ghost_words("YOU COME IN HERE", Vector3(0.0, 1.9, 0.0), Color(0.5, 1.0, 0.6))
