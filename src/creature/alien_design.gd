class_name AlienDesign
extends RefCounted
## One alien as the lab and the files hold it: every parameter of the kit by
## name, the body's and the dance's (`AlienParams`), and the seed for what is
## not a parameter (when it blinks, a robot's poses).
##
## The words, which are easy to mix up:
## - `AlienDesign` is one alien. The lab calls it an "alien".
## - `CreatureRecipe` is the body alone, as a `Creature` builds itself from
##   it; `recipe()` makes one. It is the kit's word, older than the lab.
## - `DanceStyle` is the dance alone; `style()` makes one.
## - `AlienBreed` is a recipe for many aliens: a rule for each parameter. The
##   lab calls that a "recipe", as the user does.

var name: String = ""
var seed: int = 0
## Every parameter's value, by name. A LIST (the segments) is an array of
## dictionaries.
var values: Dictionary = AlienParams.defaults()
## What was wrong with the file it was read from, if anything.
var warnings: PackedStringArray = PackedStringArray()


## The alien the kit's own maker makes from a seed: the one in the party with
## that seed, as `Alien.new(seed)` is.
static func from_seed(from_seed: int) -> AlienDesign:
	return from_parts(CreatureMaker.random(from_seed), DanceStyle.random(from_seed))


## The alien with this body and this dance.
static func from_parts(recipe: CreatureRecipe, style: DanceStyle) -> AlienDesign:
	var made: AlienDesign = AlienDesign.new()
	made.seed = recipe.seed
	made.values = CreatureParams.read(recipe)
	made.values.merge(DanceParams.read(style), true)
	return made


## Its body, to build a `Creature` from.
func recipe() -> CreatureRecipe:
	return CreatureParams.write(values, seed)


## Its dance, for a `Dance`.
func style() -> DanceStyle:
	return DanceParams.write(values, seed)


func value(param_name: StringName) -> Variant:
	if values.has(param_name):
		return values[param_name]
	var param: KitParam = AlienParams.find(param_name)
	return param.default if param != null else null


## Change one parameter, held inside its limits.
func set_value(param_name: StringName, to: Variant) -> void:
	var param: KitParam = AlienParams.find(param_name)
	if param != null:
		values[param_name] = param.tidy(to)


func copy() -> AlienDesign:
	var made: AlienDesign = AlienDesign.new()
	made.name = name
	made.seed = seed
	made.values = values.duplicate(true)
	return made


## The parameters whose values differ from another alien's, by name: for
## tests, and for saying what changed.
func differences(other: AlienDesign, tolerance: float = 0.0001) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for param: KitParam in AlienParams.all():
		if not same_value(param, value(param.name), other.value(param.name), tolerance):
			found.append(String(param.name))
	return found


## As a file keeps it: the body's and the dance's parameters by name.
func to_file() -> Dictionary:
	var body: Dictionary = {}
	var dance: Dictionary = {}
	for param: KitParam in AlienParams.all():
		var part: Dictionary = dance if param.part == KitParam.Part.DANCE else body
		part[String(param.name)] = param.to_file(value(param.name))
	return {"kind": "alien", "name": name, "seed": seed, "body": body, "dance": dance}


## An alien from a file. Parameters it does not name take their defaults;
## names the kit does not know are skipped. Both are said in `warnings`.
static func from_file(data: Dictionary) -> AlienDesign:
	var made: AlienDesign = AlienDesign.new()
	made.name = str(data.get("name", ""))
	var seed_value: Variant = data.get("seed", 0)
	made.seed = int(seed_value) if (seed_value is float or seed_value is int) else 0
	var given: Dictionary = {}
	for section: String in ["body", "dance"]:
		var part: Variant = data.get(section, {})
		if part is Dictionary:
			given.merge(part)
	for key: Variant in given:
		var param: KitParam = AlienParams.find(StringName(str(key)))
		if param == null:
			made.warnings.append("no such parameter %s, skipped" % key)
		else:
			made.values[param.name] = param.from_file(given[key], made.warnings)
	for param: KitParam in AlienParams.all():
		if not given.has(String(param.name)):
			made.warnings.append("%s not given, it takes its default" % param.name)
	return made


## Whether two values of a parameter are the same: numbers within
## `tolerance`, colours within that or a step of a file's "#rrggbb".
static func same_value(param: KitParam, one: Variant, other: Variant, tolerance: float) -> bool:
	match param.kind:
		KitParam.Kind.NUMBER:
			return absf(float(one) - float(other)) <= tolerance
		KitParam.Kind.COLOUR:
			var a: Color = one
			var b: Color = other
			var apart: float = maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))
			return apart <= maxf(tolerance, 0.003)
		KitParam.Kind.LIST:
			if (one as Array).size() != (other as Array).size():
				return false
			for index: int in (one as Array).size():
				for item: KitParam in param.items:
					var mine: Variant = one[index].get(item.name, item.default)
					var theirs: Variant = other[index].get(item.name, item.default)
					if not same_value(item, mine, theirs, tolerance):
						return false
			return true
	return KitParam.among([one], other)
