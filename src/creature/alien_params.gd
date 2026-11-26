class_name AlienParams
extends RefCounted
## Every parameter of an alien, the body's (`CreatureParams`) and then the
## dance's (`DanceParams`), in one list with one name each: what the lab,
## recipes and files go through.

static var _all: Array[KitParam] = []
static var _by_name: Dictionary[StringName, KitParam] = {}
static var _groups: PackedStringArray = PackedStringArray()


static func all() -> Array[KitParam]:
	if _all.is_empty():
		for param: KitParam in CreatureParams.all() + DanceParams.all():
			assert(not _by_name.has(param.name), "%s is in the body and the dance" % param.name)
			_all.append(param)
			_by_name[param.name] = param
			if not _groups.has(param.group):
				_groups.append(param.group)
	return _all


## A parameter by name, or null.
static func find(name: StringName) -> KitParam:
	all()
	return _by_name.get(name, null)


## The groups, in the order they come.
static func groups() -> PackedStringArray:
	all()
	return _groups


## The parameters of one group, in order.
static func in_group(title: String) -> Array[KitParam]:
	var found: Array[KitParam] = []
	for param: KitParam in all():
		if param.group == title:
			found.append(param)
	return found


## Every parameter at its default.
static func defaults() -> Dictionary:
	var values: Dictionary = {}
	for param: KitParam in all():
		values[param.name] = _copy(param.default)
	return values


static func _copy(value: Variant) -> Variant:
	if value is Array:
		return (value as Array).duplicate(true)
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return value
