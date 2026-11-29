@tool
class_name StudioPiece
extends LevelPiece
## The studio, as a whole room placed in a level: the quiet room with the
## library of cartridges and the instruments songs are built on (`Studio`,
## which builds itself, as it is). Its place is the middle of its doorway on
## the hall's inner wall; turned 0 it lies beyond that wall towards +Z (its
## window and door looking out along -Z), and a quarter turn at a time it
## goes on another wall of the hall: 90 at +X, 180 at -Z, -90 at -X.
##
## The hall leaves its front a hole in the wall; this piece frames that
## front in warm light on the hall's side, so that it is found across the
## crowd. A level has one.

const KIND: StringName = &"studio"


func _tell(facts: LevelFacts) -> void:
	facts.studios += 1
	facts.studio_door = transform
	var front: Rect2 = Studio.FRONT_WALL
	var opening: LevelOpening = LevelOpening.new()
	opening.from = out(Vector3(front.position.x, 0.0, 0.0))
	opening.to = out(Vector3(front.end.x, 0.0, 0.0))
	opening.top = front.end.y
	facts.openings.append(opening)
	facts.doorways.append(position)
	facts.doorway_halves.append(Studio.DOOR_HALF)
	# Its door swings out into the hall: nobody stands there.
	var before: Vector3 = out(Vector3(0.0, 0.0, -1.6))
	facts.keep_clear.append(Vector3(before.x, PartyRoom.DOOR_CLEAR, before.z))
	facts.markers["studio"] = _marker(Vector3(0.0, 0.0, -0.8), 180.0)
	facts.markers["shelf"] = _marker(Vector3(-4.6, 0.0, 4.7), 90.0)


func _check(facts: LevelFacts) -> PackedStringArray:
	return on_a_wall(self, facts, Studio.FRONT_WALL.size.x * 0.5, "studio")


## What is wrong with where a room that opens onto the hall stands: `piece`
## its door (the middle of its doorway on the hall's inner wall, +Z into the
## room), `half` how far its front reaches either side of that.
static func on_a_wall(
	piece: LevelPiece, facts: LevelFacts, half: float, called: String
) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls == 0:
		return found
	var hall: AABB = facts.hall
	var inside: Vector3 = piece.out(Vector3(0.0, 0.5, -0.3))
	var outside: Vector3 = piece.out(Vector3(0.0, 0.5, 0.3))
	if not hall.has_point(inside) or hall.has_point(outside):
		found.append(
			(
				(
					"the %s is not on a wall of the hall: put its door on the hall's inner wall,"
					+ " turned so that the room lies outside (0, 90, 180 or -90)"
				)
				% called
			)
		)
		return found
	if not hall.grow(0.05).has_point(piece.out(Vector3(0.0, 0.5, 0.0))):
		found.append("the %s's door is not on the hall's wall" % called)
	for side: float in [-1.0, 1.0]:
		if not hall.grow(0.05).has_point(piece.out(Vector3(side * half, 0.5, -0.02))):
			found.append("the %s's front is wider than the wall it stands on" % called)
			break
	return found


func _build() -> void:
	# A warm frame round the studio's front, on the hall's side.
	var warm: StandardMaterial3D = Shapes.paint(PartyRoom.LOBBY_LAMP, 2.6, 0.4)
	var front: Rect2 = Studio.FRONT_WALL
	for side: float in [-1.0, 1.0]:
		add_part(
			Shapes.box(Vector3(0.07, front.size.y, 0.05), warm),
			Vector3(side * (front.end.x - 0.04), front.size.y / 2.0, -0.03)
		)
	add_part(
		Shapes.box(Vector3(front.size.x, 0.07, 0.05), warm),
		Vector3(0.0, front.size.y - 0.04, -0.03)
	)


## In the editor: the room as a see-through box, its front and its door.
func _sketch() -> void:
	_build()
	var front: Rect2 = Studio.FRONT_WALL
	var wall: float = PartyRoom.WALL
	var deep: float = Studio.DEPTH + wall
	ghost_box(
		Vector3(front.size.x, front.size.y, deep),
		Vector3(0.0, front.size.y * 0.5, wall + deep * 0.5),
		Color(1.0, 0.75, 0.4, 0.25)
	)
	ghost_box(
		Vector3(Studio.DOOR_HALF * 2.0, Studio.DOOR_TOP, wall),
		Vector3(0.0, Studio.DOOR_TOP * 0.5, wall * 0.5),
		Color(1.0, 0.85, 0.5, 0.6)
	)
	ghost_words("STUDIO", Vector3(0.0, front.size.y + 0.6, 2.0), Color(1.0, 0.85, 0.6))


## A place of the studio's own space (from its door) as the tools have it.
func _marker(at: Vector3, degrees: float) -> Vector4:
	var there: Vector3 = out(at)
	return Vector4(there.x, there.y, there.z, degrees + Level.turn_of(basis))
