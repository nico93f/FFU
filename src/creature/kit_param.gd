class_name KitParam
extends RefCounted
## One parameter of the alien kit, described: its name, the group it is shown
## in, what kind of value it takes, its limits and default, what the kit's own
## random maker draws it from, and how to read and write it on what it belongs
## to (a `CreatureRecipe` or a `DanceStyle`).
##
## Everything that lists parameters works from these, never from a list of
## its own: the alien lab's controls, recipes for aliens (`AlienBreed`), and
## the files they are kept in (`AlienFiles`). The descriptions themselves are
## `CreatureParams` (the body) and `DanceParams` (the dance), each a
## `KitParams`; `AlienParams` has both.
##
## A value is what a parameter holds in an `AlienDesign`: a float for a
## NUMBER, an int for a WHOLE number, a bool for a SWITCH, a `Color`, one of
## `options` for a CHOICE, and for a LIST (the body's segments) an array of
## dictionaries, one per item, holding the values of `items` by name.

enum Kind { NUMBER, WHOLE, CHOICE, COLOUR, SWITCH, LIST }
## What a parameter is read from and written to: the body (`CreatureRecipe`),
## the dance (`DanceStyle`), or one item of a list (a dictionary).
enum Part { BODY, DANCE, ITEM }

## Numbers are kept in files to this many places: a hundred-thousandth of a
## metre is far below what shows.
const FILE_PLACES: float = 0.00001

var name: StringName
## What the lab calls it, in words.
var label: String = ""
## Which group of controls it is shown in.
var group: String = ""
var kind: Kind = Kind.NUMBER
var part: Part = Part.BODY
## The least and the most it can be: what the lab's control spans, and what
## a value read from a file is held inside. For a LIST, how many items.
var least: float = 0.0
var most: float = 1.0
var default: Variant = 0.0
## Where the kit's own maker draws it from (`CreatureRanges`,
## `DanceRanges`): a range for numbers, or `Vector2.INF` if it has none (the
## maker leaves it at its default). Taken from those files by the names in
## `ranges`, so the description and the maker cannot drift apart.
var usual: Vector2 = Vector2.INF
## Whole numbers, choices and lists: the kit's bag (a value written more
## often comes up more often), or empty.
var bag: Array = []
## How often the maker gives it a value other than its default at all (a
## tail, sleepy lids): 1 is always.
var chance: float = 1.0
## The entries of `CreatureRanges` or `DanceRanges` it stands for.
var ranges: PackedStringArray = PackedStringArray()
## Choices: the values, and a word for each.
var options: Array = []
var words: PackedStringArray = PackedStringArray()
## Whether files write a choice as its word (the kit's enums: the order of
## an enum may change, its names should not) or as its value (numbers).
var by_word: bool = true
## A LIST: the parameters of each item.
var items: Array[KitParam] = []
## What a number is measured in, in words: "m", "x hips".
var unit: String = ""
## One line about it, for the lab.
var doc: String = ""
## A colour: the colour whose hue this one keeps its distance from, when a
## recipe chooses that one and leaves this one to the kit.
var follows: StringName = &""

var _read: Callable
var _write: Callable


func _init(param_name: StringName, param_kind: Kind, words_for_it: String) -> void:
	name = param_name
	kind = param_kind
	label = words_for_it


## Read and write it with these instead of the property of its name:
## `read(target) -> value`, `write(target, value)`. For a parameter that is
## not a field as it is (a size given against another part's).
func via(read_with: Callable, write_with: Callable) -> KitParam:
	_read = read_with
	_write = write_with
	return self


## What it is on `target` (a `CreatureRecipe`, a `DanceStyle`, or an item's
## dictionary): held inside the limits, or with `tidied` false as it is.
func read(target: Variant, tidied: bool = true) -> Variant:
	var value: Variant
	if _read.is_valid():
		value = _read.call(target)
	elif part == Part.ITEM:
		value = (target as Dictionary).get(name, default)
	else:
		value = (target as Object).get(name)
	return tidy(value) if tidied else value


## Put a value on `target`. Values are taken as they are: `tidy` them first if
## they come from outside.
func write(target: Variant, value: Variant) -> void:
	if _write.is_valid():
		_write.call(target, value)
	elif part == Part.ITEM:
		(target as Dictionary)[name] = value
	else:
		(target as Object).set(name, value)


## A value made into this parameter's kind and held inside its limits. A
## choice that is not one of the options becomes the default.
func tidy(value: Variant) -> Variant:
	var numeric: bool = value is float or value is int
	var tidied: Variant = default
	match kind:
		Kind.NUMBER:
			if numeric:
				tidied = clampf(float(value), least, most)
		Kind.WHOLE:
			if numeric:
				tidied = clampi(roundi(float(value)), roundi(least), roundi(most))
		Kind.SWITCH:
			if numeric or value is bool:
				tidied = bool(value)
		Kind.COLOUR:
			if value is Color:
				tidied = value
		Kind.CHOICE:
			var at: int = _option_index(value)
			if at >= 0:
				tidied = options[at]
		Kind.LIST:
			tidied = _tidy_list(value)
	return tidied


## The value as a file keeps it: plain numbers, words for the kit's enums,
## "#rrggbb" for a colour, and a list of items by name.
func to_file(value: Variant) -> Variant:
	var written: Variant = value
	match kind:
		Kind.NUMBER:
			written = snappedf(float(value), FILE_PLACES)
		Kind.WHOLE:
			written = int(value)
		Kind.SWITCH:
			written = bool(value)
		Kind.COLOUR:
			written = "#" + (value as Color).to_html(false)
		Kind.CHOICE:
			if by_word:
				var at: int = _option_index(value)
				written = words[at if at >= 0 else _option_index(default)]
		Kind.LIST:
			var list: Array = []
			for item: Dictionary in value:
				var fields: Dictionary = {}
				for param: KitParam in items:
					fields[String(param.name)] = param.to_file(item.get(param.name, param.default))
				list.append(fields)
			written = list
	return written


## A value from a file. What cannot be read takes the default, and says so in
## `warnings`.
func from_file(data: Variant, warnings: PackedStringArray, where: String = "") -> Variant:
	var here: String = where + String(name)
	if kind == Kind.LIST:
		return _list_from_file(data, warnings, here)
	if kind == Kind.COLOUR:
		if data is String and Color.html_is_valid(data):
			return Color.html(data)
		warnings.append("%s: %s is not a colour" % [here, data])
		return default
	if kind == Kind.CHOICE:
		var at: int = -1
		if by_word and data is String:
			at = maxi(words.find(String(data).to_upper()), words.find(String(data)))
		elif not by_word:
			at = _option_index(data)
		if at < 0:
			warnings.append("%s: %s is not one of %s" % [here, data, ", ".join(words)])
		return options[at] if at >= 0 else default
	return _plain_from_file(data, warnings, here)


## The word for a choice's value, or the value written out.
func word_of(value: Variant) -> String:
	var text: String = "%.2f" % float(value) if (value is float or value is int) else str(value)
	match kind:
		Kind.CHOICE:
			var at: int = _option_index(value)
			text = words[at].to_lower() if at >= 0 else str(value)
		Kind.SWITCH:
			text = "on" if value else "off"
		Kind.COLOUR:
			text = "#" + (value as Color).to_html(false)
		Kind.WHOLE:
			text = str(int(value))
		Kind.LIST:
			text = str((value as Array).size())
	return text


## Something the kit could have made, for a value there is nothing to take
## from (a segment the maker did not make): from the bag, or inside the usual
## range, as often as the kit gives it one at all. Whatever the maker does
## not draw stays at its default.
func like_the_kit(rng: RandomNumberGenerator) -> Variant:
	var made: Variant = default
	if rng.randf() >= chance:
		return made
	if kind == Kind.NUMBER and usual != Vector2.INF:
		made = rng.randf_range(usual.x, usual.y)
	elif (kind == Kind.WHOLE or kind == Kind.CHOICE) and not bag.is_empty():
		made = bag[rng.randi_range(0, bag.size() - 1)]
	return made


## The span a "near" rule measures its variation against: the kit's usual
## range, or its bag of numbers, if it has one; its limits if not.
func span() -> float:
	if usual != Vector2.INF and usual.y > usual.x:
		return usual.y - usual.x
	if kind == Kind.WHOLE and bag.size() > 1 and float(bag.max()) > float(bag.min()):
		return float(bag.max()) - float(bag.min())
	return most - least


## What there is to pick from: the options of a choice, off and on, or every
## whole number (for a list, every count) inside the limits.
func choice_values() -> Array:
	if kind == Kind.CHOICE:
		return options
	if kind == Kind.SWITCH:
		return [false, true]
	var values: Array = []
	for value: int in range(roundi(least), roundi(most) + 1):
		values.append(value)
	return values


## Whether a value is one of `values`, numbers compared as numbers.
static func among(values: Array, value: Variant) -> bool:
	for one: Variant in values:
		if _same(one, value):
			return true
	return false


## An item of a list with every value at its default.
func new_item() -> Dictionary:
	var item: Dictionary = {}
	for param: KitParam in items:
		item[param.name] = param.default
	return item


static func _same(one: Variant, other: Variant) -> bool:
	if (one is int or one is float) and (other is int or other is float):
		return is_equal_approx(float(one), float(other))
	return typeof(one) == typeof(other) and one == other


func _option_index(value: Variant) -> int:
	for index: int in options.size():
		if _same(options[index], value):
			return index
	return -1


func _plain_from_file(data: Variant, warnings: PackedStringArray, here: String) -> Variant:
	var value: Variant = tidy(data)
	var numeric: bool = data is float or data is int
	if kind == Kind.SWITCH and not data is bool:
		warnings.append("%s: %s is not true or false" % [here, data])
	elif kind != Kind.SWITCH and not numeric:
		warnings.append("%s: %s is not a number" % [here, data])
	elif numeric and absf(float(value) - float(data)) > 0.0001:
		warnings.append("%s: %s is outside %s to %s, made %s" % [here, data, least, most, value])
	return value


func _tidy_list(value: Variant) -> Array:
	var list: Array = []
	if value is Array:
		for item: Variant in value:
			if item is Dictionary and list.size() < roundi(most):
				var tidied: Dictionary = {}
				for param: KitParam in items:
					tidied[param.name] = param.tidy(
						(item as Dictionary).get(param.name, param.default)
					)
				list.append(tidied)
	while list.size() < roundi(least):
		list.append(new_item())
	return list


func _list_from_file(data: Variant, warnings: PackedStringArray, here: String) -> Array:
	if not data is Array:
		warnings.append("%s: not a list" % here)
		return tidy(default)
	var list: Array = []
	for index: int in (data as Array).size():
		var place: String = "%s %d: " % [here, index + 1]
		var entry: Variant = data[index]
		if not entry is Dictionary:
			warnings.append(place + "not a set of values")
			continue
		var item: Dictionary = {}
		var known: Dictionary = {}
		for param: KitParam in items:
			var key: String = String(param.name)
			known[key] = true
			item[param.name] = (
				param.from_file(entry[key], warnings, place)
				if (entry as Dictionary).has(key)
				else param.default
			)
		for key: Variant in entry:
			if not known.has(str(key)):
				warnings.append(place + "no such parameter %s, skipped" % key)
		list.append(item)
	if list.size() > roundi(most) or list.size() < roundi(least):
		warnings.append("%s: %d of them, made %d to %d" % [here, list.size(), least, most])
	return _tidy_list(list)
