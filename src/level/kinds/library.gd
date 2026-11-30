@tool
class_name LibraryPiece
extends StudioGearPiece
## A run of the library's bays (iteration 18, package B; the bays are the
## cartridges' `CartridgeShelf`s): its back to a wall, its place the middle
## of the run on the wall's face, facing into the room along its +Z, `length`
## metres long along its own x. Its `genres` stand in the order written, left
## to right as the player faces them, packed against the run's right end; a
## genre's bay is as long as its cartridges need, and `yours` (the player's
## own) takes whatever the others leave. `rest` holds every genre no run in
## the studio names (one a studio wants; without it such a genre goes on the
## run with the most room). The player stands 0.9 m out from a bay to look
## through it.

const KIND: StringName = &"library"
## The player's own bay, and every genre no run names.
const YOURS: String = "yours"
const REST: String = "rest"
## How deep a bay is, and how high (`CartridgeShelf`).
const DEEP: float = 0.45
const HIGH: float = 2.24

## Its genres, left to right: lofi, boom-bap, dub, synthwave, house, techno,
## drum-and-bass, yours, rest.
@export var genres: String = "yours"
## How long the run is, along the wall.
@export_range(0.5, 20.0, 0.05, "or_greater") var length: float = 3.0


## The genres as a list, in order.
func genre_list() -> PackedStringArray:
	return LibraryPiece.list_of(genres)


## A run's genres, as written, as a list.
static func list_of(text: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for word: String in text.split(",", false):
		var genre: String = word.strip_edges().to_lower()
		if not genre.is_empty():
			found.append(genre)
	return found


func _body() -> Rect2:
	return Rect2(-length / 2.0, 0.0, length, DEEP)


func _high() -> float:
	return HIGH


func _title(_as: StudioFacts.Placed) -> String:
	return "LIBRARY: %s" % ", ".join(genre_list()).to_upper().replace("-", " ")


func _tint(_as: StudioFacts.Placed) -> Color:
	return Color(0.8, 0.6, 0.4, 0.45)


func _scaled(by: Vector3) -> void:
	length = maxf(length * by.x, 0.5)


func _on_a_wall() -> bool:
	return true


func _sketch() -> void:
	super()
	# Where the player stands to look through a bay.
	ghost_box(Vector3(length, 0.02, 0.3), Vector3(0.0, 0.01, 0.9), STANDS)
