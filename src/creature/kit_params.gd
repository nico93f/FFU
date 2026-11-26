class_name KitParams
extends RefCounted
## A described list of parameters (`KitParam`), in the order they are shown
## and written: what `CreatureParams` and `DanceParams` build theirs with.
## Each call adds one parameter to the group named last, and takes what the
## kit's maker draws it from out of `ranges` (a `CreatureRanges` or a
## `DanceRanges`) by the names in `from`, so that the description cannot
## disagree with the maker about where its values usually lie.
##
## Defaults are not written here: `defaults_from` reads them off a recipe or
## a style made with `new()`, so a parameter's default is the kit's own.

var params: Array[KitParam] = []
## What every parameter added from now on belongs to.
var part: KitParam.Part = KitParam.Part.BODY

var _group: String = ""
var _ranges: Object
var _by_name: Dictionary[StringName, KitParam] = {}


func _init(read_ranges_from: Object, belongs_to: KitParam.Part) -> void:
	_ranges = read_ranges_from
	part = belongs_to


## Everything added from now on is shown in this group.
func group(title: String) -> void:
	_group = title


## A number between `least` and `most`, measured in `unit` ("m", "x hips").
func number(
	name: StringName,
	label: String,
	least: float,
	most: float,
	unit: String = "",
	from: String = "",
	doc: String = ""
) -> KitParam:
	var param: KitParam = _add(name, KitParam.Kind.NUMBER, label, from, doc)
	param.least = least
	param.most = most
	param.unit = unit
	return param


## A whole number between `least` and `most`.
func whole(
	name: StringName, label: String, least: int, most: int, from: String = "", doc: String = ""
) -> KitParam:
	var param: KitParam = _add(name, KitParam.Kind.WHOLE, label, from, doc)
	param.least = least
	param.most = most
	return param


## One of an enum's values (`CreatureRecipe.Shape`), written in files by
## name.
func pick(
	name: StringName, label: String, values: Dictionary, from: String = "", doc: String = ""
) -> KitParam:
	var param: KitParam = _add(name, KitParam.Kind.CHOICE, label, from, doc)
	for key: String in values:
		param.options.append(values[key])
		param.words.append(key)
	param.most = param.options.size() - 1
	return param


## One of a few numbers, with words for each, written in files as the
## number.
func choose(
	name: StringName,
	label: String,
	values: Array,
	words: PackedStringArray,
	from: String = "",
	doc: String = ""
) -> KitParam:
	var param: KitParam = _add(name, KitParam.Kind.CHOICE, label, from, doc)
	param.options = values.duplicate()
	param.words = words
	param.by_word = false
	param.most = values.size() - 1
	return param


func colour(name: StringName, label: String, from: String = "", doc: String = "") -> KitParam:
	return _add(name, KitParam.Kind.COLOUR, label, from, doc)


func switch(name: StringName, label: String, from: String = "", doc: String = "") -> KitParam:
	return _add(name, KitParam.Kind.SWITCH, label, from, doc)


## A list of between `least` and `most` items, each with the parameters in
## `each` (whose part is made ITEM, and whose defaults must be set).
func list(
	name: StringName,
	label: String,
	least: int,
	most: int,
	each: KitParams,
	from: String = "",
	doc: String = ""
) -> KitParam:
	var param: KitParam = _add(name, KitParam.Kind.LIST, label, from, doc)
	param.least = least
	param.most = most
	for item: KitParam in each.params:
		item.part = KitParam.Part.ITEM
		param.items.append(item)
	return param


## Every parameter's default is what it reads on `target`: a recipe or a
## style just made with `new()`, or for a list's items, a dictionary.
func defaults_from(target: Variant) -> void:
	for param: KitParam in params:
		param.default = param.read(target, false)


func find(name: StringName) -> KitParam:
	return _by_name.get(name, null)


func _add(
	name: StringName, kind: KitParam.Kind, label: String, from: String, doc: String
) -> KitParam:
	assert(not _by_name.has(name), "%s is described twice" % name)
	var param: KitParam = KitParam.new(name, kind, label)
	param.group = _group
	param.part = part
	param.doc = doc
	for entry: String in from.split(",", false):
		param.ranges.append(entry.strip_edges())
	_take_from_ranges(param)
	params.append(param)
	_by_name[name] = param
	return param


## Where the maker draws it from: the union of the ranges named, and every
## value of the bags named (a bag of bags, as `DanceRanges.beats`, counts as
## all of them). A chance named (`tail_chance`: how often the maker gives it
## a value at all) is kept; the ranges of a colour are only noted.
func _take_from_ranges(param: KitParam) -> void:
	for entry: String in param.ranges:
		var found: Variant = _ranges.get(entry)
		assert(found != null, "%s: the ranges have no entry %s" % [param.name, entry])
		if entry.ends_with("_chance") and found is float:
			param.chance = found
		elif found is Vector2 and param.kind != KitParam.Kind.COLOUR:
			var limits: Vector2 = found
			if param.usual == Vector2.INF:
				param.usual = limits
			else:
				param.usual = Vector2(minf(param.usual.x, limits.x), maxf(param.usual.y, limits.y))
		elif found is Array and param.kind != KitParam.Kind.COLOUR:
			for value: Variant in found:
				if value is Array:
					param.bag.append_array(value)
				else:
					param.bag.append(value)
