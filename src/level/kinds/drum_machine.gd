@tool
class_name DrumMachinePiece
extends StudioGearPiece
## A drum machine of a studio (iteration 18, package B; the instrument is a
## `DrumMachine`, on its table): it plays a set of drums of the studio's song,
## the first set, or the third (`drum_set`: the stage's right side's second
## drum machine's, so that a song made with two plays on both there): on
## `auto` the first set no drum machine before it names or takes, then the
## third (package C builds two; a third on `auto` has no set left and stands
## dark, NO TRACK LEFT; naming a set another plays shares it). Its player
## stands at its +Z; its jack is on the table's right front corner.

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


func _title(placed: StudioFacts.Placed) -> String:
	if placed == null or placed.title.is_empty():
		return "DRUM MACHINE"
	var words: String = placed.title
	if placed.built and placed.of > 1:
		words += ", set %d" % (placed.drum_set + 1)
	return _dark_or(placed, words)


func _tint(placed: StudioFacts.Placed) -> Color:
	var third: bool = placed != null and placed.drum_set == StudioFacts.DRUM_SETS[1]
	return Color(COLOURS[1 if third else 0], 0.6)
