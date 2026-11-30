@tool
class_name StudioPiece
extends LevelPiece
## The studio, as a whole room placed in a level: the quiet room with the
## library of cartridges and the instruments songs are built on. Its place
## is the middle of its doorway on the hall's inner wall; turned 0 it lies
## beyond that wall towards +Z (its window and door looking out along -Z),
## and a quarter turn at a time it goes on another wall of the hall: 90 at
## +X, 180 at -Z, -90 at -X.
##
## Since iteration 18's package B a studio is a file of its own (a level in
## `levels/studios/`, or the user's `my_levels/studios/`, drawn in Godot's
## editor like any level), and `room` names the one this piece opens onto:
## `studio`, the game's, unless it says otherwise, so every level written
## before opens onto today's studio. Its places by name (`marker` pieces:
## `studio` and `shelf`) are the level's too, where this piece puts them. In
## the editor it draws that studio in place, read again when its file
## changes; a click on any of it selects this piece.
##
## The hall leaves its front a hole in the wall; this piece frames that
## front in warm light on the hall's side, so that it is found across the
## crowd. A level has one.

const KIND: StringName = &"studio"

## The studios' facts read so far, by file: [when the file was written,
## its facts] (the editor asks a third of a second after every change).
static var _read: Dictionary[String, Array] = {}

## The studio it opens onto: a studio file's name (`studio`, the game's).
@export var room: String = Level.STUDIO


func _tell(facts: LevelFacts) -> void:
	facts.studios += 1
	facts.studio_door = transform
	facts.studio_room = room
	# The studio it opens onto: the one given (F6 on a studio's scene), or its
	# file; its room's front is the hole in the hall's wall (package D).
	var inner: LevelFacts = (
		facts.studio_given if facts.studio_given != null else StudioPiece.facts_of(room)
	)
	var box: StudioBox = StudioPiece._box_of(inner)
	facts.studio_box = box
	var front: Rect2 = box.front_wall()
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
	# The studio's places and cameras by name, where this piece puts them.
	if inner == null:
		return
	var turn: float = Level.turn_of(basis)
	for called: String in inner.markers:
		var mark: Vector4 = inner.markers[called]
		var there: Vector3 = out(Vector3(mark.x, mark.y, mark.z))
		facts.markers[called] = Vector4(there.x, there.y, there.z, mark.w + turn)
	for called: String in inner.views:
		var view: Array = inner.views[called].duplicate()
		view[0] = out(view[0])
		view[1] = out(view[1])
		facts.views[called] = view


func _check(facts: LevelFacts) -> PackedStringArray:
	var front: Rect2 = _front(facts)
	var found: PackedStringArray = on_a_wall_from(
		self, facts, front.position.x, front.end.x, "studio"
	)
	if Level.studio_file(room).is_empty() and facts.studio_given == null:
		found.append("there is no studio called %s: the game's own opens instead" % room)
	# Its room behind the hall's wall, against the lobby's (package D: a room
	# of any size).
	if facts.lobbies > 0:
		var box: StudioBox = facts.studio_box if facts.studio_box != null else StudioBox.new()
		if _room_in_level(box).grow(-0.05).intersects(facts.lobby):
			found.append(
				"the studio's room runs into the lobby: move one, or make the room smaller"
			)
	return found


## The studio's room in the level, the hall's wall's thickness and its own
## walls' included.
func _room_in_level(box: StudioBox) -> AABB:
	var front: Rect2 = box.front_wall()
	var far: float = PartyRoom.WALL + box.deep + Studio.SHELL
	var reach: AABB = AABB(out(Vector3(front.position.x, 0.0, 0.0)), Vector3.ZERO)
	for corner: Vector3 in [
		Vector3(front.end.x, 0.0, 0.0),
		Vector3(front.position.x, front.end.y, far),
		Vector3(front.end.x, front.end.y, far),
	]:
		reach = reach.expand(out(corner))
	return reach


## The front of the studio it opens onto: in the hall's wall, in this
## piece's own space (x across, y up).
func _front(level_facts: LevelFacts) -> Rect2:
	if level_facts != null and level_facts.studio_box != null:
		return level_facts.studio_box.front_wall()
	return StudioPiece._box_of(StudioPiece.facts_of(room)).front_wall()


## The room of a studio's facts (today's, if there are none).
static func _box_of(inner: LevelFacts) -> StudioBox:
	if inner != null and inner.studio != null:
		return inner.studio.box
	return StudioBox.new()


## The facts of the studio called `name` (its file read once, and again when
## it changed on disk), or null if there is none.
static func facts_of(name: String) -> LevelFacts:
	var path: String = Level.studio_file(name)
	if path.is_empty():
		return null
	var written: int = FileAccess.get_modified_time(path)
	var kept: Array = _read.get(path, [])
	if not kept.is_empty() and kept[0] == written:
		return kept[1]
	var level: Level = Level.open(path)
	if level == null:
		return null
	var inner: LevelFacts = LevelFacts.of(level, false)
	_read[path] = [written, inner]
	return inner


## What is wrong with where a room that opens onto the hall stands: `piece`
## its door (the middle of its doorway on the hall's inner wall, +Z into the
## room), `half` how far its front reaches either side of that.
static func on_a_wall(
	piece: LevelPiece, facts: LevelFacts, half: float, called: String
) -> PackedStringArray:
	return on_a_wall_from(piece, facts, -half, half, called)


## The same, for a front from `from` to `to` (x, the piece's own space) on
## the hall's wall: a studio's room that is not round its door's middle.
static func on_a_wall_from(
	piece: LevelPiece, facts: LevelFacts, from: float, to: float, called: String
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
	for end: float in [from, to]:
		if not hall.grow(0.05).has_point(piece.out(Vector3(end, 0.5, -0.02))):
			found.append("the %s's front is wider than the wall it stands on" % called)
			break
	return found


func _build() -> void:
	# A warm frame round the studio's front, on the hall's side.
	var warm: StandardMaterial3D = Shapes.paint(PartyRoom.LOBBY_LAMP, 2.6, 0.4)
	var front: Rect2 = _front(facts)
	for x: float in [front.position.x + 0.04, front.end.x - 0.04]:
		add_part(
			Shapes.box(Vector3(0.07, front.size.y, 0.05), warm),
			Vector3(x, front.size.y / 2.0, -0.03)
		)
	add_part(
		Shapes.box(Vector3(front.size.x, 0.07, 0.05), warm),
		Vector3(front.get_center().x, front.size.y - 0.04, -0.03)
	)


## In the editor: the studio it opens onto, drawn in place as its own scene
## draws it (read only: a click on it selects this piece), its name over it;
## a see-through box if there is no such studio.
func _sketch() -> void:
	_build()
	var front: Rect2 = Studio.FRONT_WALL
	var path: String = Level.studio_file(room)
	var level: Level = Level.open(path) if not path.is_empty() else null
	if level == null:
		var wall: float = PartyRoom.WALL
		var deep: float = Studio.DEPTH + wall
		ghost_box(
			Vector3(front.size.x, front.size.y, deep),
			Vector3(0.0, front.size.y * 0.5, wall + deep * 0.5),
			Color(1.0, 0.75, 0.4, 0.25)
		)
		ghost_words("NO STUDIO CALLED %s" % room.to_upper(), Vector3(0.0, front.size.y + 0.6, 2.0))
		return
	var made: Array[LevelPiece] = LevelKinds.pieces_of(level)
	var inner: LevelFacts = LevelFacts.from(made, level.name, 0, false, true)
	front = inner.studio.box.front_wall()
	for piece: LevelPiece in made:
		if piece.belongs_in(true):
			piece.sketching = true
			piece.facts = inner
			if piece is StudioRoomPiece:
				(piece as StudioRoomPiece).hall_ghost = false
			piece.sketch()
			var drawn: Node3D = piece.take_sketch()
			if drawn != null:
				for shape: Node in drawn.find_children("*", "Node", true, false):
					shape.owner = null
				add_part(drawn)
				drawn.transform = piece.transform
		piece.free()
	ghost_words(
		"STUDIO: %s" % level.name.to_upper(),
		Vector3(front.get_center().x, front.size.y + 0.6, 2.0),
		Color(1.0, 0.85, 0.6)
	)


## Its look changes with its own fields, and with the studio's file.
func _state() -> int:
	var path: String = Level.studio_file(room)
	return hash([super(), path, FileAccess.get_modified_time(path) if not path.is_empty() else 0])
