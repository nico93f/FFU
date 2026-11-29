class_name Tuning
extends RefCounted
## The tuning file, as text (desk mode, `--tune`: docs/desk-mode.md): what it
## says, line by line, and the numbers in it read and written. What is
## tunable, and applying it, is `Tunables`; watching the file in the game is
## `Tuner`.
##
## The file is plain text a person edits, like an INI file:
##
##     # a comment (or ; a comment), also after a value
##     [Gaze]
##     GLANCE_RATE = 1.5
##     GLANCE_FOR = 0.3, 1.0          two numbers: a Vector2
##     [DanceRanges]
##     skills = PLAIN 11, GOOD 6, GREAT 3
##
## A group is a `[section]` (a class's name, any case), a number `NAME =
## value` (any case) under it, or `Group.NAME = value` anywhere. A value is
## one number, or several separated by commas or spaces, with or without the
## brackets the code writes them in (`Vector2(0.3, 1.0)` and `[0.75, 1.0]`
## are read too); a list of moves is names, each with how many times it is
## in the bag.
##
## It also holds what the file gives the objects of a class as they are
## made (`given`, `fill`): a class tuned that way calls `fill(self)` in its
## `_init`. It names no other class, so that such a class can.

## What the tuning file gives each class whose objects are tuned as they
## are made (`Tunables.made`), by the script's path: {name: value}. Empty
## unless the game was started with `--tune` and the file says so.
static var given: Dictionary = {}


## Gives an object just made the numbers the tuning file has for its class.
## Does nothing (one look at an empty dictionary) unless there are any.
static func fill(made: Object) -> void:
	if given.is_empty():
		return
	var script: Script = made.get_script()
	var mine: Variant = given.get(script.resource_path if script != null else "")
	if mine == null:
		return
	for name: StringName in mine:
		made.set(name, copied(mine[name]))


## The lines of a tuning file that say something: each a dictionary with
## `line` (from 1), `section` (the group's name as written, or ""), `name`
## and `text` (the value as written). What is not a line of the file's kind
## goes into `problems`, as "line N: why".
static func entries(text: String, problems: PackedStringArray) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var section: String = ""
	var number: int = 0
	for raw: String in text.split("\n"):
		number += 1
		var line: String = _without_comment(raw).strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("[") and line.ends_with("]"):
			section = line.substr(1, line.length() - 2).strip_edges()
			continue
		var equals: int = line.find("=")
		if equals <= 0:
			problems.append("line %d: not a number to set (NAME = value): %s" % [number, line])
			continue
		var name: String = line.substr(0, equals).strip_edges()
		var group: String = section
		if group.is_empty() and name.contains("."):
			group = name.get_slice(".", 0)
			name = name.substr(group.length() + 1)
		(
			found
			. append(
				{
					"line": number,
					"section": group,
					"name": name,
					"text": line.substr(equals + 1).strip_edges(),
				}
			)
		)
	return found


## Reads a value written in the file as a value of the kind `like` is (a
## number, a vector, a list of numbers: `like` is the default, and the
## result has its type). `moves` is the enum a list holds the values of
## (written as names), or empty; `any_length` lets a list grow or shrink
## (a bag), where otherwise it keeps its length. Returns [true, the value],
## or [false, why not] in words for the person who wrote it.
static func read(text: String, like: Variant, moves: Dictionary, any_length: bool) -> Array:
	if text.is_empty():
		return [false, "has no value"]
	if not moves.is_empty():
		return _read_moves(text, like, moves, any_length)
	var words: PackedStringArray = _words(text)
	var numbers: PackedFloat64Array = PackedFloat64Array()
	for word: String in words:
		if not word.is_valid_float():
			return [false, "wants %s, and %s is not a number" % [_wants(like), word]]
		numbers.append(word.to_float())
	match typeof(like):
		TYPE_FLOAT:
			if numbers.size() != 1:
				return [false, "wants one number, not %d" % numbers.size()]
			return [true, numbers[0]]
		TYPE_INT:
			if numbers.size() != 1 or numbers[0] != roundf(numbers[0]):
				return [false, "wants one whole number"]
			return [true, int(numbers[0])]
		TYPE_BOOL:
			return _read_yes(text)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR:
			return _read_vector(numbers, like, false)
		TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			return _read_vector(numbers, like, true)
		TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			return _read_list(numbers, like, any_length)
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return _read_list(numbers, like, any_length)
	return [false, "is not a number the tuning file can set"]


## A value as the file writes it: "1.5", "0.3, 1.0", or a list of moves as
## names and counts ("PLAIN 11, GOOD 6, GREAT 3").
static func written(value: Variant, moves: Dictionary = {}) -> String:
	if not moves.is_empty():
		var counts: Dictionary = {}
		for one: Variant in value:
			counts[one] = counts.get(one, 0) + 1
		var parts: PackedStringArray = PackedStringArray()
		for one: Variant in counts:
			parts.append("%s %d" % [_move_name(moves, one), counts[one]])
		return ", ".join(parts)
	match typeof(value):
		TYPE_FLOAT:
			return _number(value)
		TYPE_INT, TYPE_BOOL:
			return str(value)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR:
			return ", ".join(_parts(value).map(_number))
		TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			return ", ".join(_parts(value).map(str))
	if is_list(value):
		var parts: PackedStringArray = PackedStringArray()
		for one: Variant in value:
			parts.append(_number(one) if one is float else str(one))
		return ", ".join(parts)
	return str(value)


## A value as GDScript writes it, to paste into the code: "1.5",
## "Vector2(0.3, 1.0)", "[0.75, 1.0]"; a list of moves as names and counts.
static func code(value: Variant, moves: Dictionary = {}) -> String:
	if not moves.is_empty():
		return written(value, moves)
	match typeof(value):
		TYPE_FLOAT:
			var text: String = _number(value)
			return text if text.contains(".") or text.contains("e") else text + ".0"
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR, TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			var parts: Array = _parts(value).map(code)
			return "%s(%s)" % [type_string(typeof(value)), ", ".join(parts)]
	if is_list(value):
		var parts: PackedStringArray = PackedStringArray()
		for one: Variant in value:
			parts.append(code(one))
		return "[%s]" % ", ".join(parts)
	return str(value)


## Whether two values are the same for the tuning file: of a type, and
## floats as near as the file writes them. `bag`: lists alike in what they
## hold, in any order.
static func same(a: Variant, b: Variant, bag: bool = false) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT:
			return is_equal_approx(a, b)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_COLOR:
			return a.is_equal_approx(b)
	if is_list(a):
		if a.size() != b.size():
			return false
		var left: Array = Array(a)
		var right: Array = Array(b)
		if bag:
			left.sort()
			right.sort()
		for index: int in left.size():
			if not same(left[index], right[index]):
				return false
		return true
	return a == b


## A value of its own: lists copied, so that nothing shares one.
static func copied(value: Variant) -> Variant:
	if is_list(value):
		return value.duplicate()
	return value


static func _without_comment(line: String) -> String:
	var cut: int = line.length()
	for mark: String in ["#", ";"]:
		var at: int = line.find(mark)
		if at >= 0:
			cut = mini(cut, at)
	return line.substr(0, cut)


## The words of a value: what is between commas and spaces, without the
## brackets the code writes round it or the name of its type.
static func _words(text: String) -> PackedStringArray:
	var bare: String = text.strip_edges()
	var opening: int = bare.find("(")
	if opening > 0 and bare.substr(0, opening).strip_edges().is_valid_ascii_identifier():
		bare = bare.substr(opening)
	for bracket: String in ["(", ")", "[", "]"]:
		bare = bare.replace(bracket, " ")
	return bare.replace(",", " ").split(" ", false)


static func _wants(like: Variant) -> String:
	match typeof(like):
		TYPE_FLOAT:
			return "a number"
		TYPE_INT:
			return "a whole number"
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return "two numbers"
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return "three numbers"
		TYPE_VECTOR4, TYPE_VECTOR4I:
			return "four numbers"
		TYPE_COLOR:
			return "three or four numbers (red, green, blue, alpha)"
	return "numbers"


static func _read_yes(text: String) -> Array:
	var word: String = text.strip_edges().to_lower()
	if word in ["true", "yes", "on", "1"]:
		return [true, true]
	if word in ["false", "no", "off", "0"]:
		return [true, false]
	return [false, "wants true or false"]


static func _read_vector(numbers: PackedFloat64Array, like: Variant, whole: bool) -> Array:
	var count: int = _parts(like).size()
	var colour: bool = like is Color
	if numbers.size() != count and not (colour and numbers.size() == 3):
		return [false, "wants %s, not %d" % [_wants(like), numbers.size()]]
	if whole:
		for number: float in numbers:
			if number != roundf(number):
				return [false, "wants whole numbers"]
	var made: Variant = like
	for index: int in numbers.size():
		made[index] = int(numbers[index]) if whole else numbers[index]
	return [true, made]


static func _read_list(numbers: PackedFloat64Array, like: Variant, any_length: bool) -> Array:
	if numbers.is_empty():
		return [false, "wants at least one number"]
	if not any_length and numbers.size() != like.size():
		return [false, "wants %d numbers, not %d" % [like.size(), numbers.size()]]
	var whole: bool = like is PackedInt32Array or like is PackedInt64Array
	if like is Array:
		whole = (like as Array).get_typed_builtin() == TYPE_INT
	var values: Array = []
	for number: float in numbers:
		if whole and number != roundf(number):
			return [false, "wants whole numbers"]
		values.append(int(number) if whole else number)
	var made: Variant = like.duplicate()
	if made is Array:
		(made as Array).assign(values)
	else:
		made.resize(values.size())
		for index: int in values.size():
			made[index] = values[index]
	return [true, made]


static func _read_moves(text: String, like: Variant, moves: Dictionary, any_length: bool) -> Array:
	var values: Array = []
	for item: String in text.split(",", false):
		var words: PackedStringArray = item.replace("*", " ").strip_edges().split(" ", false)
		if words.is_empty():
			continue
		var called: String = words[0].to_upper()
		var known: PackedStringArray = PackedStringArray()
		for one: Variant in moves:
			known.append(String(one))
		if not known.has(called):
			return [false, "has no %s (it knows %s)" % [words[0], ", ".join(known)]]
		var times: int = 1
		if words.size() > 1:
			var count: String = words[1].trim_prefix("x").trim_prefix("X")
			if not count.is_valid_int() or count.to_int() < 0:
				return [false, "wants a name and how many times (%s 2), not %s" % [called, item]]
			times = count.to_int()
		for one: Variant in moves:
			if String(one) == called:
				for time: int in times:
					values.append(moves[one])
	if values.is_empty():
		return [false, "wants at least one of them"]
	if not any_length and values.size() != like.size():
		return [false, "wants %d of them, not %d" % [like.size(), values.size()]]
	var made: Array = (like as Array).duplicate()
	made.assign(values)
	return [true, made]


static func _move_name(moves: Dictionary, value: Variant) -> String:
	for called: Variant in moves:
		if moves[called] == value:
			return String(called)
	return str(value)


static func _parts(value: Variant) -> Array:
	var count: int = 4
	match typeof(value):
		TYPE_VECTOR2, TYPE_VECTOR2I:
			count = 2
		TYPE_VECTOR3, TYPE_VECTOR3I:
			count = 3
	var parts: Array = []
	for index: int in count:
		parts.append(value[index])
	return parts


## Whether a value is a list: an array, or a packed one.
static func is_list(value: Variant) -> bool:
	var type: int = typeof(value)
	return (
		type == TYPE_ARRAY or (type >= TYPE_PACKED_BYTE_ARRAY and type <= TYPE_PACKED_VECTOR4_ARRAY)
	)


## A number as a person writes it: no more than six decimals, so that what
## a 32-bit float keeps of 0.34 (0.34000000357628) is written 0.34.
static func _number(value: Variant) -> String:
	if value is int:
		return str(value)
	var number: float = value
	if number == roundf(number) and absf(number) < 1e9:
		return str(int(number))
	return String.num(number, 6)
