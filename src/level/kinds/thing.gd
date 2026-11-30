@tool
class_name ThingPiece
extends LevelPiece
## Something lying about when the party starts, to grab, carry, throw and
## kick: one of the things of `ThingKinds` (a chair, a keg, a cone, a beach
## ball, a disco ball, a pool ring, a pizza box, a bass bin). Its place is
## where it stands, on the floor or on what is under it; it is moved a
## little if a guest's spot is there. H puts it back here.

const KIND: StringName = &"thing"

## Which thing.
@export_enum(
	"chair", "keg", "cone", "beach_ball", "disco_ball", "pool_ring", "pizza_box", "bass_bin"
)
var what: String = "chair"


## Lying about in a club or in a studio (iteration 18, package B).
func belongs() -> int:
	return EITHER


func _tell(facts: LevelFacts) -> void:
	facts.things.append([StringName(what), position, deg_to_rad(Level.turn_of(basis))])


func _check(_facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not ThingKinds.IDS.has(StringName(what)):
		found.append("the game has no thing called %s" % what)
	return found


## The things are made by the sandbox, from its pool.
func _build() -> void:
	pass


func _sketch() -> void:
	ghost_box(Vector3(0.6, 0.6, 0.6), Vector3(0.0, 0.3, 0.0), Color(1.0, 0.6, 0.2, 0.6))
	ghost_words(what.replace("_", " "), Vector3(0.0, 0.9, 0.0), Color(1.0, 0.7, 0.3))
