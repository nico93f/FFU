@tool
class_name LevelKinds
extends RefCounted
## The kit's kinds of pieces (iteration 10): the one table that says which
## script is which kind, and the one place where a piece of a level's data
## becomes a node and a node becomes data again.
##
## **Adding a kind** is one small file in `kinds/` (a `@tool` script that
## extends `LevelPiece`, with a `KIND` constant for its name in the files and
## an `@export` variable for each thing it holds) and its line in `SCRIPTS`
## here. Old levels are untouched: they simply have none of it.
##
## A field is read by its type, from the kind's own list of fields: a number,
## a whole number, yes or no, words, `[x, y]`, `[x, y, z]`, a colour as
## `[r, g, b]` (or with a fourth, how solid). What a file says that the kind
## does not hold is kept on the piece (`LevelPiece.extra`) and written back.
## A kind this game does not know becomes an `unknown` piece that carries its
## data whole, so nothing of a newer level is lost by opening it.

const SCRIPTS: Array[GDScript] = [
	preload("res://src/level/kinds/hall.gd"),
	preload("res://src/level/kinds/studio.gd"),
	preload("res://src/level/kinds/lobby.gd"),
	preload("res://src/level/kinds/platform.gd"),
	preload("res://src/level/kinds/ramp.gd"),
	preload("res://src/level/kinds/wall.gd"),
	preload("res://src/level/kinds/neon.gd"),
	preload("res://src/level/kinds/truss.gd"),
	preload("res://src/level/kinds/dance_floor.gd"),
	preload("res://src/level/kinds/speaker.gd"),
	preload("res://src/level/kinds/equalizer.gd"),
	preload("res://src/level/kinds/light_bars.gd"),
	preload("res://src/level/kinds/house_lights.gd"),
	preload("res://src/level/kinds/show_light.gd"),
	preload("res://src/level/kinds/light_socket.gd"),
	preload("res://src/level/kinds/light_store.gd"),
	preload("res://src/level/kinds/spawn.gd"),
	preload("res://src/level/kinds/guests.gd"),
	preload("res://src/level/kinds/keep_clear.gd"),
	preload("res://src/level/kinds/star_spot.gd"),
	preload("res://src/level/kinds/gear.gd"),
	preload("res://src/level/kinds/stage_side.gd"),
	preload("res://src/level/kinds/thing.gd"),
	preload("res://src/level/kinds/marker.gd"),
	preload("res://src/level/kinds/view.gd"),
	# A studio's (iteration 18, package B: `StudioGearPiece`, `levels/kit/studio/`).
	preload("res://src/level/kinds/studio_room.gd"),
	preload("res://src/level/kinds/synth.gd"),
	preload("res://src/level/kinds/drum_machine.gd"),
	preload("res://src/level/kinds/easy_machine.gd"),
	preload("res://src/level/kinds/studio_laptop.gd"),
	preload("res://src/level/kinds/master.gd"),
	preload("res://src/level/kinds/party_fader.gd"),
	preload("res://src/level/kinds/furniture.gd"),
	preload("res://src/level/kinds/crate.gd"),
	preload("res://src/level/kinds/book_stand.gd"),
	preload("res://src/level/kinds/library.gd"),
	# Package D: the room's windows.
	preload("res://src/level/kinds/window.gd"),
	preload("res://src/level/kinds/unknown.gd"),
]
## Where the shelf of a studio's pieces is (`tools/level.sh kit`), and the
## presets of the kinds that have a `what` there: a scene each.
const STUDIO_SHELF: String = "studio"
const PRESETS: Dictionary[StringName, Array] = {
	&"easy_machine": ["lug", "chord_bar", "crank", "pot", "mouth_choir"],
	&"furniture":
	[
		"sofa",
		"table",
		"plant",
		"floor_lamp",
		"monitor",
		"rug",
		"bed",
		"desk",
		"ceiling_lamp",
		"cloth_panel",
	],
}
## The kind that stands in for one this game does not know.
const UNKNOWN: StringName = &"unknown"
## What a piece has besides its kind's own fields.
const OWN: PackedStringArray = ["extra"]

static var _by_name: Dictionary[StringName, GDScript] = {}


## Every kind's name, in the table's order.
static func names() -> Array[StringName]:
	var found: Array[StringName] = []
	for script: GDScript in SCRIPTS:
		found.append(script.get_script_constant_map().get("KIND", &""))
	return found


## The script of a kind, or null if the kit has none of that name.
static func script_of(kind: StringName) -> GDScript:
	if _by_name.is_empty():
		for script: GDScript in SCRIPTS:
			_by_name[script.get_script_constant_map().get("KIND", &"")] = script
	return _by_name.get(kind)


## A new piece of a kind, as the kind starts it.
static func make(kind: StringName) -> LevelPiece:
	var script: GDScript = script_of(kind)
	if script == null:
		return null
	var piece: LevelPiece = script.new()
	piece.name = String(kind).capitalize()
	return piece


## The piece a level's data says: of its kind, named, placed and turned, its
## fields read by their types. What could not be read is said in `problems`.
static func piece_of(data: Dictionary, problems: PackedStringArray) -> LevelPiece:
	var kind: StringName = StringName(str(data.get(Level.KIND, "")))
	var piece: LevelPiece = make(kind)
	if piece == null:
		problems.append("no kind called %s in this game: kept as it is" % kind)
		piece = make(UNKNOWN)
		piece.extra = data.duplicate(true)
		piece.name = str(data.get(Level.NAME, kind))
		_place(piece, data)
		return piece
	if data.has(Level.NAME):
		piece.name = str(data[Level.NAME])
	_place(piece, data)
	var fields: Dictionary[String, int] = fields_of(piece)
	for key: Variant in data:
		var field: String = str(key)
		if field in [Level.KIND, Level.NAME, Level.AT, Level.TURN]:
			continue
		if not fields.has(field):
			piece.extra[field] = data[key]
			continue
		var value: Variant = _read(data[key], fields[field])
		if value == null:
			problems.append("%s: %s is not what a %s holds" % [piece.name, field, kind])
		else:
			piece.set(field, value)
	return piece


## The pieces of a level, as nodes (in no tree: whoever asks keeps or frees
## them).
static func pieces_of(level: Level, problems: Array[String] = []) -> Array[LevelPiece]:
	var made: Array[LevelPiece] = []
	for data: Dictionary in level.pieces:
		var found: PackedStringArray = PackedStringArray()
		made.append(piece_of(data, found))
		problems.append_array(found)
	return made


## A piece as a level's data.
static func data_of(piece: LevelPiece) -> Dictionary:
	return data_at(piece, piece.transform)


## A piece as a level's data, placed and turned as `frame` says (where the
## level has it: a piece in a folder, iteration 18's package E2, is placed
## in its folder's space).
static func data_at(piece: LevelPiece, frame: Transform3D) -> Dictionary:
	if piece.kind() == UNKNOWN:
		var kept: Dictionary = piece.extra.duplicate(true)
		kept[Level.NAME] = String(piece.name)
		kept[Level.AT] = _write(frame.origin)
		return kept
	var data: Dictionary = {
		Level.KIND: String(piece.kind()),
		Level.NAME: String(piece.name),
		Level.AT: _write(frame.origin),
	}
	var turn: float = Level.turn_of(frame.basis.orthonormalized())
	if turn != 0.0:
		data[Level.TURN] = turn
	data.merge(held_by(piece))
	for key: Variant in piece.extra:
		if not data.has(key):
			data[key] = piece.extra[key]
	return data


## What a piece holds besides its place: its kind's fields, as data.
static func held_by(piece: LevelPiece) -> Dictionary:
	var held: Dictionary = {}
	var fields: Dictionary[String, int] = fields_of(piece)
	for field: String in fields:
		held[field] = _write(piece.get(field))
	return held


## The fields a piece's kind holds: each one's name and its type
## (`Variant.Type`), in the order the kind declares them.
static func fields_of(piece: LevelPiece) -> Dictionary[String, int]:
	var fields: Dictionary[String, int] = {}
	var script: Script = piece.get_script()
	for property: Dictionary in script.get_script_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_STORAGE == 0 or usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		if OWN.has(property["name"]):
			continue
		fields[property["name"]] = property["type"]
	return fields


## Whether two pieces say the same.
static func same(a: LevelPiece, b: LevelPiece) -> bool:
	return Level.line(data_of(a)) == Level.line(data_of(b))


## The shelf's scenes of a kind, inside the kit's folder, each with the
## `what` it is preset to ("" for none): a party's kind on the shelf, a
## studio's on the studio's shelf (`STUDIO_SHELF`, a scene a `what` for the
## kinds that have one), a kind of either on both.
static func shelf_files(kind: StringName) -> Array[Array]:
	var piece: LevelPiece = make(kind)
	if piece == null:
		return []
	var where: int = piece.belongs()
	piece.free()
	var found: Array[Array] = []
	if where != LevelPiece.STUDIO:
		found.append(["%s.tscn" % kind, ""])
	if where != LevelPiece.PARTY:
		if PRESETS.has(kind):
			for what: String in PRESETS[kind]:
				found.append([STUDIO_SHELF.path_join("%s.tscn" % what), what])
		else:
			found.append([STUDIO_SHELF.path_join("%s.tscn" % kind), ""])
	return found


static func _place(piece: LevelPiece, data: Dictionary) -> void:
	var at: Variant = _read(data.get(Level.AT, [0.0, 0.0, 0.0]), TYPE_VECTOR3)
	if at != null:
		piece.position = at
	var turn: Variant = data.get(Level.TURN, 0.0)
	if turn is float or turn is int:
		piece.basis = Level.turned(float(turn))


## A value of a file as the type a field wants, or null if it is none.
static func _read(value: Variant, type: int) -> Variant:
	match type:
		TYPE_FLOAT:
			return float(value) if value is float or value is int else null
		TYPE_INT:
			return int(value) if value is float or value is int else null
		TYPE_BOOL:
			return value if value is bool else null
		TYPE_STRING:
			return str(value) if value is String else null
		TYPE_STRING_NAME:
			return StringName(str(value)) if value is String else null
		TYPE_VECTOR2:
			var pair: PackedFloat64Array = _numbers(value, 2, 2)
			return Vector2(pair[0], pair[1]) if not pair.is_empty() else null
		TYPE_VECTOR2I:
			var pair: PackedFloat64Array = _numbers(value, 2, 2)
			return Vector2i(int(pair[0]), int(pair[1])) if not pair.is_empty() else null
		TYPE_VECTOR3:
			var three: PackedFloat64Array = _numbers(value, 3, 3)
			return Vector3(three[0], three[1], three[2]) if not three.is_empty() else null
		TYPE_COLOR:
			var parts: PackedFloat64Array = _numbers(value, 3, 4)
			if parts.is_empty():
				return null
			return Color(parts[0], parts[1], parts[2], parts[3] if parts.size() > 3 else 1.0)
	return null


## A list of `least` to `most` numbers, or nothing.
static func _numbers(value: Variant, least: int, most: int) -> PackedFloat64Array:
	var found: PackedFloat64Array = PackedFloat64Array()
	if not value is Array or value.size() < least or value.size() > most:
		return found
	for one: Variant in value:
		if not (one is float or one is int):
			return PackedFloat64Array()
		found.append(float(one))
	return found


## A field's value as a file has it: numbers as fine as a level writes them.
static func _write(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			return snappedf(value, Level.FINE)
		TYPE_INT, TYPE_BOOL:
			return value
		TYPE_STRING, TYPE_STRING_NAME:
			return str(value)
		TYPE_VECTOR2:
			return [snappedf(value.x, Level.FINE), snappedf(value.y, Level.FINE)]
		TYPE_VECTOR2I:
			return [value.x, value.y]
		TYPE_VECTOR3:
			return [
				snappedf(value.x, Level.FINE),
				snappedf(value.y, Level.FINE),
				snappedf(value.z, Level.FINE)
			]
		TYPE_COLOR:
			var parts: Array = [
				snappedf(value.r, Level.FINE),
				snappedf(value.g, Level.FINE),
				snappedf(value.b, Level.FINE)
			]
			if value.a < 0.9999:
				parts.append(snappedf(value.a, Level.FINE))
			return parts
	return null
