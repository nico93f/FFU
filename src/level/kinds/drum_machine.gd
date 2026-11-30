@tool
class_name DrumMachinePiece
extends StudioGearPiece
## A drum machine of a studio (iteration 18, package B; the instrument is a
## `DrumMachine`, on its table): it plays a set of drums of the studio's song,
## the first set, or the third (`drum_set`: the stage's right side's second
## drum machine's, so that a song made with two plays on both there). For
## now the first drum machine of a studio is built (package C builds a
## second). Its player stands at its +Z; its jack is on the table's right
## front corner.

const KIND: StringName = &"drum_machine"
const COLOURS: Array[Color] = [Color(1.0, 0.36, 0.3), Color(1.0, 0.48, 0.43)]

## Which set of drums it plays.
@export_enum("auto", "1", "3") var drum_set: String = "auto"


func _body() -> Rect2:
	return Rect2(
		-DrumBody.TABLE.x / 2.0, -DrumBody.TABLE.z / 2.0, DrumBody.TABLE.x, DrumBody.TABLE.z
	)


func _high() -> float:
	return 1.1


func _stands() -> Vector3:
	return Vector3(0.0, 0.0, 0.87)


func _title(_as: StudioFacts.Placed) -> String:
	return "DRUM MACHINE"


func _tint(placed: StudioFacts.Placed) -> Color:
	var third: bool = placed != null and placed.drum_set == StudioFacts.DRUM_SETS[1]
	return Color(COLOURS[1 if third else 0], 0.6)
