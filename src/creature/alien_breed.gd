class_name AlienBreed
extends RefCounted
## A recipe for aliens, in the user's word: a rule (`AlienRule`) for each
## parameter, and one overall amount of variation for the rules that say
## "near". Rolled with a seed it gives an alien (`AlienDesign`), the same one
## for the same seed: "tiny guys with long arms" is a recipe whose hips are
## narrow, whose legs are short and whose arms are long, and that leaves
## everything else to the kit.
##
## (In code it is a breed, so that it cannot be mixed up with
## `CreatureRecipe`, which is one creature's body. See `AlienDesign`.)
##
## How a roll works: the kit's own maker makes the alien of that seed
## (`AlienDesign.from_seed`), and then every parameter with a rule takes a
## value by its rule instead. So whatever a recipe leaves free is exactly
## what the kit would have made, with the kit's own tastes (most aliens have
## two eyes, a third have a tail), and a recipe with no rules at all is the
## kit's maker. Every parameter has dice of its own, from the seed and its
## name: changing the rule for arms does not change the legs of the aliens
## a seed gives.
##
## Sizes are against other parts, as in `CreatureParams`, so a free leg on a
## recipe of giants is as thick for a giant as the kit makes it for anyone.
## Two things are mended after the rules: a free colour keeps its distance
## round the wheel from the colour it follows (`KitParam.follows`) when only
## that one has a rule, and free eyes are made smaller to fit the face if
## the rules made the face crowded, as the maker does.
##
## The body's segments: a rule for `segments` says how many. Each segment's
## own parameters (shape, width, height...) have rules for every segment
## (`every`), and a position counted from the hips (`at[0]` is the hips) can
## have rules of its own instead. A segment the maker did not make is made as
## the kit would make one.

## A near rule with this much variation keeps a number within an eighth of
## the kit's usual range either side.
const VARIATION: float = 0.25
## Eyes are not made smaller than this to fit, against the head: below it an
## eye is a dot.
const EYE_LEAST: float = 0.075
const EYES_TOUCH: float = 0.9

var name: String = ""
## 0 to 1: how far a near rule may go. 0 makes every near rule a fixed one.
var variation: float = VARIATION
## By parameter name. A parameter with no rule is free.
var rules: Dictionary[StringName, AlienRule] = {}
## Rules for every segment, by the name of a segment's parameter.
var every: Dictionary[StringName, AlienRule] = {}
## Rules for one segment, from the hips up, which win over `every`.
var at: Array[Dictionary] = []
## What was wrong with the file it was read from, if anything.
var warnings: PackedStringArray = PackedStringArray()


func _init() -> void:
	for position: int in roundi(CreatureParams.find(&"segments").most):
		at.append({})


## The rule for a parameter: free if there is none.
func rule(param_name: StringName) -> AlienRule:
	return rules.get(param_name, AlienRule.anything())


## Give a parameter a rule; a free one takes its rule away.
func set_rule(param_name: StringName, to: AlienRule) -> void:
	if to == null or to.how == AlienRule.How.FREE:
		rules.erase(param_name)
	else:
		rules[param_name] = to


## The rule for a segment's parameter at a position from the hips (0): its
## own if it has one, else the one for every segment, else free.
func segment_rule(position: int, param_name: StringName) -> AlienRule:
	if position >= 0 and position < at.size() and at[position].has(param_name):
		return at[position][param_name]
	return every.get(param_name, AlienRule.anything())


## Give a segment's parameter a rule at a position, or for every segment
## with `position` -1. At a position, null goes back to the rule for every
## segment.
func set_segment_rule(position: int, param_name: StringName, to: AlienRule) -> void:
	if position < 0:
		if to == null or to.how == AlienRule.How.FREE:
			every.erase(param_name)
		else:
			every[param_name] = to
	elif position < at.size():
		if to == null:
			at[position].erase(param_name)
		else:
			at[position][param_name] = to


## Whether the recipe says anything at all.
func is_empty() -> bool:
	if not rules.is_empty() or not every.is_empty():
		return false
	for position: Dictionary in at:
		if not position.is_empty():
			return false
	return true


## The alien this recipe gives for a seed.
func roll(from_seed: int) -> AlienDesign:
	var kit: AlienDesign = AlienDesign.from_seed(from_seed)
	var made: AlienDesign = kit.copy()
	made.name = "%s %d" % [name, from_seed] if not name.is_empty() else ""
	if is_empty():
		return made
	for param: KitParam in AlienParams.all():
		if param.kind == KitParam.Kind.LIST:
			made.values[param.name] = _roll_segments(param, from_seed, kit.values[param.name])
			continue
		var ruled: AlienRule = rule(param.name)
		if ruled.how != AlienRule.How.FREE:
			var dice: RandomNumberGenerator = _dice(from_seed, String(param.name))
			made.values[param.name] = ruled.roll(param, dice, variation, kit.values[param.name])
	_keep_colours_apart(made, kit)
	_fit_eyes(made)
	return made


## A recipe for aliens like this one: every parameter near its value, by
## `amount` of variation and some (`AlienRule.Spread.SOME`) of it, each
## segment near its own.
static func around(design: AlienDesign, amount: float = VARIATION) -> AlienBreed:
	var made: AlienBreed = AlienBreed.new()
	made.variation = amount
	for param: KitParam in AlienParams.all():
		var value: Variant = design.value(param.name)
		if param.kind != KitParam.Kind.LIST:
			made.set_rule(param.name, AlienRule.near(value))
			continue
		made.set_rule(param.name, AlienRule.near((value as Array).size()))
		for position: int in mini((value as Array).size(), made.at.size()):
			for item: KitParam in param.items:
				made.at[position][item.name] = AlienRule.near(value[position][item.name])
	return made


## Move every rule to this alien and keep what kind of rule it is: a fixed
## rule is fixed at its value, a near one is near it by as much as before, a
## free one stays free, and a range or a set of choices becomes "near, some".
func centre_on(design: AlienDesign) -> void:
	for param: KitParam in AlienParams.all():
		var value: Variant = design.value(param.name)
		if param.kind == KitParam.Kind.LIST:
			_centre_segments(param, value)
			value = (value as Array).size()
		set_rule(param.name, _centred(rule(param.name), value))


## What in an alien is outside the rules: the names of the parameters (a
## segment's as "segments 2 tall"). For tests.
func problems(design: AlienDesign) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for param: KitParam in AlienParams.all():
		var got: Variant = design.value(param.name)
		if param.kind == KitParam.Kind.LIST:
			if not rule(param.name).allows(param, (got as Array).size(), variation):
				found.append("%s: %d" % [param.name, (got as Array).size()])
			for position: int in (got as Array).size():
				for item: KitParam in param.items:
					if position == 0 and (item.name == &"step" or item.name == &"sink"):
						continue
					var value: Variant = got[position][item.name]
					if not segment_rule(position, item.name).allows(item, value, variation):
						found.append("segments %d %s: %s" % [position + 1, item.name, value])
		elif not rule(param.name).allows(param, got, variation):
			found.append("%s: %s" % [param.name, got])
	return found


func copy() -> AlienBreed:
	var made: AlienBreed = AlienBreed.new()
	made.name = name
	made.variation = variation
	for key: StringName in rules:
		made.rules[key] = rules[key].copy()
	for key: StringName in every:
		made.every[key] = every[key].copy()
	for position: int in at.size():
		for key: StringName in at[position]:
			made.at[position][key] = (at[position][key] as AlienRule).copy()
	return made


## As a file keeps it: the rules by parameter name, free ones left out.
func to_file() -> Dictionary:
	var written: Dictionary = {}
	for param: KitParam in AlienParams.all():
		if rules.has(param.name):
			written[String(param.name)] = rules[param.name].to_file(param)
	var segments: Dictionary = {}
	for item: KitParam in CreatureParams.segment_params():
		if every.has(item.name):
			segments[String(item.name)] = every[item.name].to_file(item)
	var positions: Array = []
	for position: Dictionary in at:
		var own: Dictionary = {}
		for item: KitParam in CreatureParams.segment_params():
			if position.has(item.name):
				own[String(item.name)] = (position[item.name] as AlienRule).to_file(item)
		positions.append(own)
	while not positions.is_empty() and (positions[-1] as Dictionary).is_empty():
		positions.pop_back()
	var data: Dictionary = {
		"kind": "recipe", "name": name, "variation": snappedf(variation, 0.001), "rules": written
	}
	if not segments.is_empty():
		data["every segment"] = segments
	if not positions.is_empty():
		data["segment"] = positions
	return data


## A recipe from a file. Rules for parameters the kit does not know are
## skipped; parameters it does not mention are free. Problems are in
## `warnings`.
static func from_file(data: Dictionary) -> AlienBreed:
	var made: AlienBreed = AlienBreed.new()
	made.name = str(data.get("name", ""))
	var amount: Variant = data.get("variation", VARIATION)
	made.variation = clampf(float(amount), 0.0, 1.0) if (amount is float or amount is int) else 0.25
	var given: Variant = data.get("rules", {})
	if given is Dictionary:
		for key: Variant in given:
			var param: KitParam = AlienParams.find(StringName(str(key)))
			if param == null:
				made.warnings.append("no such parameter %s, its rule skipped" % key)
				continue
			made.set_rule(param.name, AlienRule.from_file(param, given[key], made.warnings))
	made.every = _segment_rules(data.get("every segment", {}), made.warnings, "every segment ")
	var positions: Variant = data.get("segment", [])
	if positions is Array:
		for position: int in mini((positions as Array).size(), made.at.size()):
			var where: String = "segment %d " % (position + 1)
			made.at[position] = _segment_rules(positions[position], made.warnings, where)
	return made


static func _segment_rules(
	data: Variant, warnings: PackedStringArray, where: String
) -> Dictionary[StringName, AlienRule]:
	var found: Dictionary[StringName, AlienRule] = {}
	if not data is Dictionary:
		return found
	for key: Variant in data:
		var item: KitParam = _segment_param(str(key))
		if item == null:
			warnings.append("%sno such parameter %s, its rule skipped" % [where, key])
			continue
		var made: AlienRule = AlienRule.from_file(item, data[key], warnings, where)
		if made.how != AlienRule.How.FREE:
			found[item.name] = made
	return found


static func _segment_param(key: String) -> KitParam:
	for item: KitParam in CreatureParams.segment_params():
		if String(item.name) == key:
			return item
	return null


## Dice for one parameter of one seed: the same every time, and their own.
static func _dice(from_seed: int, what: String) -> RandomNumberGenerator:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash("%d %s" % [from_seed, what])
	return dice


func _roll_segments(param: KitParam, from_seed: int, kit: Array) -> Array:
	var count: int = kit.size()
	var ruled: AlienRule = rule(param.name)
	if ruled.how != AlienRule.How.FREE:
		count = ruled.roll(param, _dice(from_seed, "segments"), variation, count)
	var list: Array = []
	for position: int in count:
		var item: Dictionary
		if position < kit.size():
			item = (kit[position] as Dictionary).duplicate()
		else:
			item = {}
			for one: KitParam in param.items:
				item[one.name] = one.like_the_kit(
					_dice(from_seed, "new %d %s" % [position, one.name])
				)
		for one: KitParam in param.items:
			if position == 0 and (one.name == &"step" or one.name == &"sink"):
				continue
			var own: AlienRule = segment_rule(position, one.name)
			if own.how != AlienRule.How.FREE:
				var dice: RandomNumberGenerator = _dice(
					from_seed, "segment %d %s" % [position, one.name]
				)
				item[one.name] = own.roll(one, dice, variation, item[one.name])
		list.append(item)
	return list


## A free colour that follows another (the second colour follows the skin)
## turns round the wheel as far as that one was turned by its rule.
func _keep_colours_apart(made: AlienDesign, kit: AlienDesign) -> void:
	for param: KitParam in AlienParams.all():
		if param.follows.is_empty() or rule(param.name).how != AlienRule.How.FREE:
			continue
		var leader_kit: Color = kit.value(param.follows)
		var leader: Color = made.value(param.follows)
		var own: Color = made.value(param.name)
		var turned: float = leader.h - leader_kit.h
		if absf(turned) > 0.0001 and own.s > 0.02:
			made.values[param.name] = Color.from_hsv(fposmod(own.h + turned, 1.0), own.s, own.v)


## Free eyes made smaller (and closer, if they are free too) when the rules
## have crowded the face, as `CreatureMaker` does for the kit's own.
func _fit_eyes(made: AlienDesign) -> void:
	if rule(&"eye_size").how != AlienRule.How.FREE:
		return
	var layout: int = made.value(&"eye_layout")
	var across: int = made.value(&"eyes")
	var room: float = 2.4 if layout == CreatureRecipe.EyeLayout.STALKS else 1.9
	if layout == CreatureRecipe.EyeLayout.RING:
		across = 3
	elif layout == CreatureRecipe.EyeLayout.STACK:
		var list: Array = made.value(&"segments")
		room = 1.5 * float(list[-1][&"tall"])
	across = maxi(across, 1)
	var gap: float = made.value(&"eye_gap")
	var fits: float = room / (4.0 * gap * across)
	if fits < EYE_LEAST and rule(&"eye_gap").how == AlienRule.How.FREE:
		gap = clampf(room / (4.0 * EYE_LEAST * across), EYES_TOUCH, gap)
		made.set_value(&"eye_gap", gap)
		fits = room / (4.0 * gap * across)
	if float(made.value(&"eye_size")) > fits:
		made.set_value(&"eye_size", fits)


func _centre_segments(param: KitParam, list: Array) -> void:
	for position: int in at.size():
		if position >= list.size():
			at[position].clear()
			continue
		for item: KitParam in param.items:
			var was: AlienRule = segment_rule(position, item.name)
			at[position][item.name] = _centred(was, list[position][item.name])


static func _centred(was: AlienRule, value: Variant) -> AlienRule:
	match was.how:
		AlienRule.How.FREE:
			return was
		AlienRule.How.FIXED:
			return AlienRule.fixed(value)
		AlienRule.How.NEAR:
			return AlienRule.near(value, was.spread)
	return AlienRule.near(value)
