@tool
class_name UnknownPiece
extends LevelPiece
## A piece of a kind this game does not know (the level was made with a
## newer one): it does nothing here, and carries everything its file said
## (`extra`) so that saving the level writes it back as it was.

const KIND: StringName = &"unknown"


## Kept wherever it is found.
func belongs() -> int:
	return EITHER


func _check(_facts: LevelFacts) -> PackedStringArray:
	return PackedStringArray(["this game has no kind called %s" % extra.get(Level.KIND, "?")])


func _build() -> void:
	pass


func _sketch() -> void:
	ghost_box(Vector3(0.6, 0.6, 0.6), Vector3(0.0, 0.3, 0.0), Color(1.0, 0.2, 0.2, 0.5))
	ghost_words("? %s" % extra.get(Level.KIND, ""), Vector3(0.0, 0.9, 0.0), Color(1.0, 0.4, 0.4))
