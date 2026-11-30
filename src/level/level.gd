@tool
class_name Level
extends RefCounted
## A place for a party, as plain data (iteration 10, the level kit): what the
## game loads to know its building. A level is a name, how many guests it
## holds, and a list of **pieces**, each a small dictionary: its `kind` (one
## of the kit's, `LevelKinds`), its `name`, where it is (`at`, metres), how it
## is turned (`turn`, degrees about the vertical, left out when 0) and
## whatever else its kind holds.
##
##     {
##         "format": 1,
##         "name": "The playground",
##         "guests": 400,
##         "pieces": [
##             {"kind": "hall", "name": "hall", "at": [0, 0, -5.5], "size": [40, 9, 37]},
##             {"kind": "ramp", "name": "middle ramp", "at": [0, 0, -15], "size": [3.2, 1.3, 4.6]}
##         ]
##     }
##
## Nothing in a level can run: a kind is looked up by its name in the game's
## own table, and only the fields that kind declares are read, each by its
## type. So a level is safe to take from anybody.
##
## The format has a number (`FORMAT`). An older file is brought up to date as
## it is opened (`upgrade`); what this game does not know (a piece of a kind
## from a newer game, a field it has not heard of) is kept as it is and
## written back, so that opening and saving loses nothing.
##
## The game's own levels are in `GAME_DIR`; the ones the user makes in
## `OWN_DIR` (theirs: agents never write there); a player's, one day, in
## `PLAYER_DIR`. `--level=NAME` on the command line chooses one by its file's
## name from any of them, or by its path (`chosen`).
##
## A studio is a level of its own too (iteration 18, package B): a file in
## the folder `STUDIOS` of any of those (`levels/studios/studio.json` is the
## game's), whose pieces are a `studio_room` and what stands in it; a party
## level's `studio` piece names the one it opens onto (`studio_named`).

const FORMAT: int = 1
const GAME_DIR: String = "res://levels"
const OWN_DIR: String = "res://my_levels"
const PLAYER_DIR: String = "user://levels"
## The level the game starts on unless told.
const DEFAULT: String = "playground"
const OPTION: String = "--level="
## Where the studios are, in each folder of levels, and the game's own.
const STUDIOS: String = "studios"
const STUDIO: String = "studio"
## The keys of a piece that every kind has.
const KIND: String = "kind"
const NAME: String = "name"
const AT: String = "at"
const TURN: String = "turn"
## How fine a number is written: a tenth of a millimetre, a thousandth of a
## degree.
const FINE: float = 0.0001
const FINE_TURN: float = 0.001
## How a format is brought up to the next: for each format number, a function
## of the level's data (a `Dictionary`) that returns it one format on. None
## yet: 1 is the first. A new format adds its step here and raises `FORMAT`.
const STEPS: Dictionary[int, Callable] = {}

static var _default: Level = null

## What the place is called.
var name: String = "A place"
## The format the file was written in (after `upgrade`, this game's).
var format: int = FORMAT
## How many guests it starts with (`--aliens=N` says otherwise).
var guests: int = 100
## Its pieces, in the order of the file.
var pieces: Array[Dictionary] = []
## Whatever else the file says at its top that this game does not know.
var extra: Dictionary = {}
## Where it was read from, if it was.
var path: String = ""
## What was wrong with the file, in words (it was read all the same).
var problems: PackedStringArray = PackedStringArray()


## The level in a file, or null if the file is none.
static func open(file_path: String) -> Level:
	if not FileAccess.file_exists(file_path):
		return null
	var level: Level = from_text(FileAccess.get_file_as_string(file_path))
	if level != null:
		level.path = file_path
	return level


## The level a text says, or null if it is not one.
static func from_text(text: String) -> Level:
	# (Not `JSON.parse_string`, which prints an error for a text that is none.)
	var reader: JSON = JSON.new()
	if reader.parse(text) != OK or not reader.data is Dictionary:
		return null
	return from_data(reader.data)


## The level a dictionary (as the file has it) says, or null if it is none.
static func from_data(data: Dictionary, steps: Dictionary[int, Callable] = STEPS) -> Level:
	if not data.has("pieces") or not data["pieces"] is Array:
		return null
	var level: Level = Level.new()
	var written_in: int = int(data.get("format", FORMAT))
	if written_in > FORMAT:
		level.problems.append(
			"made by a newer game (format %d, this one reads %d)" % [written_in, FORMAT]
		)
	data = upgrade(data, steps)
	level.format = maxi(written_in, FORMAT)
	level.name = str(data.get("name", level.name))
	level.guests = maxi(int(data.get("guests", level.guests)), 0)
	for piece: Variant in data["pieces"]:
		if piece is Dictionary and piece.has(KIND):
			level.pieces.append((piece as Dictionary).duplicate(true))
		else:
			level.problems.append("a piece that says no kind was left out")
	for key: Variant in data:
		if not str(key) in ["format", "name", "guests", "pieces"]:
			level.extra[str(key)] = data[key]
	return level


## A level's data brought up to this game's format, a step at a time.
static func upgrade(data: Dictionary, steps: Dictionary[int, Callable] = STEPS) -> Dictionary:
	var at: int = int(data.get("format", FORMAT))
	while steps.has(at):
		data = steps[at].call(data)
		at += 1
		data["format"] = at
	return data


## The level the command line asks for (`--level=NAME` or a path), or the
## game's own (`DEFAULT`). Never null: a level that cannot be read is said so
## and the default is given.
static func chosen() -> Level:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(OPTION):
			var asked: String = arg.trim_prefix(OPTION)
			var level: Level = named(asked)
			if level != null:
				return level
			print("level: there is no level %s; the game's own instead" % asked)
	return standard()


## The game's own level (`DEFAULT`), read once.
static func standard() -> Level:
	if _default == null:
		_default = open(GAME_DIR.path_join(DEFAULT + ".json"))
		if _default == null:
			push_error("level: %s is missing from %s" % [DEFAULT, GAME_DIR])
			_default = Level.new()
	return _default


## The level called `asked`: a file's path, or the name of a file in one of
## the folders of levels (the user's own first, then the game's, then a
## player's). Null if there is none.
static func named(asked: String) -> Level:
	return open(find(asked))


## The file of the level called `asked` (see `named`), or "".
static func find(asked: String) -> String:
	if asked.contains("/"):
		return asked if FileAccess.file_exists(asked) else ""
	var file: String = asked if asked.ends_with(".json") else asked + ".json"
	for folder: String in [OWN_DIR, GAME_DIR, PLAYER_DIR]:
		if FileAccess.file_exists(folder.path_join(file)):
			return folder.path_join(file)
	return ""


## The studio called `asked` (a file's name in a folder of studios, the
## user's own first, then the game's, then a player's; or a file's path), or
## null if there is none.
static func studio_named(asked: String) -> Level:
	return open(studio_file(asked))


## The file of the studio called `asked` (see `studio_named`), or "".
static func studio_file(asked: String) -> String:
	if asked.contains("/"):
		return asked if FileAccess.file_exists(asked) else ""
	var file: String = asked if asked.ends_with(".json") else asked + ".json"
	for folder: String in [OWN_DIR, GAME_DIR, PLAYER_DIR]:
		var path: String = folder.path_join(STUDIOS).path_join(file)
		if FileAccess.file_exists(path):
			return path
	return ""


## The studios there are, by the names a club's studio piece gives them
## (`room`): today's first, then the game's others, then the user's own and
## a player's that are not called as one of those (iteration 18's package
## E2: the Inspector's list).
static func studio_names() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray([STUDIO])
	for folder: String in [GAME_DIR, OWN_DIR, PLAYER_DIR]:
		var where: String = folder.path_join(STUDIOS)
		if not DirAccess.dir_exists_absolute(where):
			continue
		var names: PackedStringArray = PackedStringArray()
		for file: String in DirAccess.get_files_at(where):
			var called: String = file.get_basename()
			if file.get_extension() == "json" and not found.has(called) and not names.has(called):
				names.append(called)
		names.sort()
		found.append_array(names)
	return found


## Whether a studio's file is one of the game's own (`levels/studios/`), not
## to be drawn over: the user draws a copy of it (package E2).
static func is_the_games(file_path: String) -> bool:
	return file_path.begins_with(GAME_DIR + "/")


## Whether this level is a studio's: it has the room a studio stands in, or
## it was read from a folder of studios.
func is_studio() -> bool:
	if path.get_base_dir().get_file() == STUDIOS:
		return true
	for piece: Dictionary in pieces:
		if str(piece.get(KIND, "")) == "studio_room":
			return true
	return false


## The level as the file has it.
func to_data() -> Dictionary:
	var data: Dictionary = {"format": format, "name": name, "guests": guests}
	for key: String in extra:
		data[key] = extra[key]
	data["pieces"] = pieces.duplicate(true)
	return data


## The level as text: a piece a line, so that a change to one piece is a
## change to one line.
func to_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("{")
	lines.append('\t"format": %d,' % format)
	lines.append('\t"name": %s,' % JSON.stringify(name))
	lines.append('\t"guests": %d,' % guests)
	for key: String in extra:
		lines.append("\t%s: %s," % [JSON.stringify(key), JSON.stringify(extra[key])])
	lines.append('\t"pieces": [')
	for index: int in pieces.size():
		var comma: String = "," if index < pieces.size() - 1 else ""
		lines.append("\t\t%s%s" % [line(pieces[index]), comma])
	lines.append("\t]")
	lines.append("}")
	return "\n".join(lines) + "\n"


## Write it to a file. Returns whether that worked.
func save(file_path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_text())
	path = file_path
	return true


## Whether another level says the same (its name, its guests, its pieces in
## the same order).
func same_as(other: Level) -> bool:
	return other != null and to_text() == other.to_text()


## A quarter turn exactly, or any other turn as near as numbers go: the
## basis of something turned `degrees` about the vertical. Rooms are built
## square to each other, and a quarter turn that is a hair off shows.
static func turned(degrees: float) -> Basis:
	var quarters: float = degrees / 90.0
	if is_equal_approx(quarters, roundf(quarters)):
		match posmod(roundi(quarters), 4):
			0:
				return Basis.IDENTITY
			1:
				return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
			2:
				return Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
			3:
				return Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	return Basis(Vector3.UP, deg_to_rad(degrees))


## How far a basis is turned about the vertical, in degrees from -180 to 180,
## as fine as a level writes it.
static func turn_of(basis: Basis) -> float:
	var degrees: float = snappedf(rad_to_deg(basis.get_euler().y), FINE_TURN)
	if degrees <= -180.0:
		degrees += 360.0
	return 0.0 if is_zero_approx(degrees) else degrees


## A piece as one line of text: its kind, name, place and turn first, then
## the rest in the order they were given.
static func line(piece: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: String in [KIND, NAME, AT, TURN]:
		if piece.has(key):
			parts.append("%s: %s" % [JSON.stringify(key), _value(piece[key])])
	for key: Variant in piece:
		if not str(key) in [KIND, NAME, AT, TURN]:
			parts.append("%s: %s" % [JSON.stringify(str(key)), _value(piece[key])])
	return "{%s}" % ", ".join(parts)


## A value as text: whole numbers without a point, lists on one line.
static func _value(value: Variant) -> String:
	if value is float:
		var number: float = value
		if is_equal_approx(number, roundf(number)) and absf(number) < 1.0e9:
			return str(roundi(number))
		return String.num(number, 4)
	if value is Array:
		var parts: PackedStringArray = PackedStringArray()
		for one: Variant in value:
			parts.append(_value(one))
		return "[%s]" % ", ".join(parts)
	if value is Dictionary:
		var parts: PackedStringArray = PackedStringArray()
		for key: Variant in value:
			parts.append("%s: %s" % [JSON.stringify(str(key)), _value(value[key])])
		return "{%s}" % ", ".join(parts)
	return JSON.stringify(value)
