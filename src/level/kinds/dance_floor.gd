@tool
class_name DanceFloorPiece
extends LevelPiece
## The dance floor: a grid of lit tiles in the floor that light up with the
## song (`DanceFloor`): a sweep with the playhead, a flash on every kick,
## the colours following the bass. Its place is its middle; it is what the
## low-gravity moment turns about. Where the guests dance is said apart, by
## `guests` zones: the tiles are light, not a rule.

const KIND: StringName = &"dance_floor"

## How many tiles across (x) and along (z).
@export var tiles: Vector2i = Vector2i(8, 8)
## How big a tile is, with its gap, as a scale of the kit's own (1.1 m).
@export var tile: float = 1.0


func _tell(facts: LevelFacts) -> void:
	facts.center = position


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var half: Vector2 = _extent() * 0.5
	if facts.halls > 0:
		for corner: Vector2 in [half, -half]:
			if not facts.hall.grow(0.05).has_point(out(Vector3(corner.x, 0.2, corner.y))):
				found.append("it reaches outside the hall")
				break
	return found


func _build() -> void:
	var floor_tiles: DanceFloor = DanceFloor.new(tiles)
	floor_tiles.scale = Vector3(tile, 1.0, tile)
	add_part(floor_tiles)


## In the editor: where the tiles are, as one glowing sheet.
func _sketch() -> void:
	var extent: Vector2 = _extent()
	ghost_box(Vector3(extent.x, 0.06, extent.y), Vector3(0.0, 0.03, 0.0), Color(0.9, 0.3, 1.0, 0.3))
	ghost_words("DANCE FLOOR", Vector3(0.0, 0.5, 0.0), Color(1.0, 0.6, 1.0))


## How big it is, across and along, in metres.
func _extent() -> Vector2:
	return Vector2(tiles) * (DanceFloor.TILE_SIZE + DanceFloor.TILE_GAP) * tile
