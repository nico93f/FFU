class_name AlienRule
extends RefCounted
## What a recipe for aliens (`AlienBreed`) allows for one parameter:
##
## - FREE: whatever the kit's own maker makes (the default for a parameter a
##   recipe does not mention);
## - FIXED: this one value (the lab says "lock");
## - NEAR: close to this value, by the recipe's overall amount of variation
##   times a little, some or lots. A number stays within a share of the
##   kit's usual range either side; a colour within a turn of the hue wheel,
##   and a share of saturation and brightness, either side; a choice or a
##   switch is kept most of the time and otherwise is another one;
## - RANGE: anything between two numbers, or for a colour anything within
##   so far of a colour in hue, saturation and brightness;
## - CHOICES: one of these values (choices, whole numbers, counts).

enum How { FREE, FIXED, NEAR, RANGE, CHOICES }
enum Spread { LITTLE, SOME, LOTS }

## What each spread multiplies the recipe's variation by.
const SPREADS: Array[float] = [0.4, 1.0, 2.5]
const SPREAD_WORDS: PackedStringArray = ["little", "some", "lots"]
const HOW_WORDS: PackedStringArray = ["free", "fixed", "near", "range", "choices"]
## How far a near colour may go either way at full variation, in hue (turns
## of the wheel), saturation and brightness.
const COLOUR_REACH: Vector3 = Vector3(0.2, 0.5, 0.4)
## How often a near choice is changed at full variation.
const CHOICE_REACH: float = 0.6
const SLACK: float = 0.0001

var how: How = How.FREE
## FIXED and NEAR: the value. RANGE for a colour: its middle.
var value: Variant = null
var spread: Spread = Spread.SOME
## RANGE for numbers.
var least: float = 0.0
var most: float = 0.0
## RANGE for a colour: how far hue, saturation and brightness may go either
## way.
var reach: Vector3 = Vector3.ZERO
var choices: Array = []


static func anything() -> AlienRule:
	return AlienRule.new()


static func fixed(to: Variant) -> AlienRule:
	var rule: AlienRule = AlienRule.new()
	rule.how = How.FIXED
	rule.value = to
	return rule


static func near(to: Variant, how_far: Spread = Spread.SOME) -> AlienRule:
	var rule: AlienRule = AlienRule.new()
	rule.how = How.NEAR
	rule.value = to
	rule.spread = how_far
	return rule


static func between(from: float, to: float) -> AlienRule:
	var rule: AlienRule = AlienRule.new()
	rule.how = How.RANGE
	rule.least = minf(from, to)
	rule.most = maxf(from, to)
	return rule


static func around_colour(middle: Color, hue_saturation_brightness: Vector3) -> AlienRule:
	var rule: AlienRule = AlienRule.new()
	rule.how = How.RANGE
	rule.value = middle
	rule.reach = hue_saturation_brightness
	return rule


static func among(values: Array) -> AlienRule:
	var rule: AlienRule = AlienRule.new()
	rule.how = How.CHOICES
	rule.choices = values.duplicate()
	return rule


func copy() -> AlienRule:
	var made: AlienRule = AlienRule.new()
	made.how = how
	made.value = value.duplicate(true) if value is Array else value
	made.spread = spread
	made.least = least
	made.most = most
	made.reach = reach
	made.choices = choices.duplicate()
	return made


## A value for `param` by this rule: `kit` is what the kit's maker made, which
## a free rule keeps. The same dice give the same value.
func roll(param: KitParam, rng: RandomNumberGenerator, variation: float, kit: Variant) -> Variant:
	param = counted(param)
	match how:
		How.FIXED:
			return param.tidy(value)
		How.CHOICES:
			if choices.is_empty():
				return kit
			return param.tidy(choices[rng.randi_range(0, choices.size() - 1)])
		How.NEAR:
			return _roll_near(param, rng, variation)
		How.RANGE:
			return _roll_range(param, rng)
	return kit


## The least and the most a number (a whole number, a count) can be by this
## rule, or `Vector2.INF` if it is free or not about numbers.
func limits(param: KitParam, variation: float) -> Vector2:
	param = counted(param)
	var found: Vector2 = Vector2.INF
	if how == How.RANGE and param.kind != KitParam.Kind.COLOUR:
		found = Vector2(maxf(least, param.least), minf(most, param.most))
	elif how == How.NEAR and _numeric(param):
		var half: float = _half(param, variation)
		found = Vector2(
			maxf(float(value) - half, param.least), minf(float(value) + half, param.most)
		)
		if param.kind != KitParam.Kind.NUMBER:
			found = Vector2(roundf(found.x), roundf(found.y))
	elif how == How.FIXED and _numeric(param):
		found = Vector2(float(value), float(value))
	return found


## For a colour: how far hue, saturation and brightness may go either way.
func colour_reach(variation: float) -> Vector3:
	if how == How.RANGE:
		return reach
	if how == How.NEAR:
		return COLOUR_REACH * clampf(variation * SPREADS[spread], 0.0, 1.0)
	return Vector3.ZERO


## Whether `got` is something this rule could have given.
func allows(param: KitParam, got: Variant, variation: float) -> bool:
	param = counted(param)
	if how == How.FREE or (how == How.NEAR and not _numeric(param) and not _colour(param)):
		return true
	if how == How.CHOICES:
		return KitParam.among(choices, got)
	if _colour(param):
		return _colour_allows(got, variation)
	if how == How.FIXED:
		return KitParam.among([param.tidy(value)], got)
	var span: Vector2 = limits(param, variation)
	return float(got) >= span.x - SLACK and float(got) <= span.y + SLACK


## The rule as a file keeps it, by `param`'s kind ("#rrggbb" for colours,
## words for the kit's enums).
func to_file(param: KitParam) -> Dictionary:
	param = counted(param)
	var data: Dictionary = {}
	match how:
		How.FIXED:
			data["fixed"] = param.to_file(value)
		How.NEAR:
			data["near"] = param.to_file(value)
			data["spread"] = SPREAD_WORDS[spread]
		How.RANGE:
			if _colour(param):
				data["range"] = param.to_file(value)
				data["hue"] = snappedf(reach.x, 0.001)
				data["saturation"] = snappedf(reach.y, 0.001)
				data["brightness"] = snappedf(reach.z, 0.001)
			else:
				data["range"] = [param.to_file(least), param.to_file(most)]
		How.CHOICES:
			var written: Array = []
			for choice: Variant in choices:
				written.append(param.to_file(choice))
			data["choices"] = written
	return data


## A rule from a file. What cannot be read is free, and said in `warnings`.
static func from_file(
	param: KitParam, data: Variant, warnings: PackedStringArray, where: String = ""
) -> AlienRule:
	var here: String = where + String(param.name) + " "
	param = counted(param)
	if not data is Dictionary or (data as Dictionary).is_empty():
		return anything()
	var given: Dictionary = data
	var rule: AlienRule = anything()
	if given.has("fixed"):
		rule = fixed(param.from_file(given["fixed"], warnings, here))
	elif given.has("near"):
		rule = near(param.from_file(given["near"], warnings, here))
		rule.spread = maxi(SPREAD_WORDS.find(str(given.get("spread", "some"))), 0) as Spread
	elif given.has("range") and param.kind == KitParam.Kind.COLOUR:
		rule = around_colour(param.from_file(given["range"], warnings, here), Vector3.ZERO)
		rule.reach = Vector3(
			float(given.get("hue", 0.0)),
			float(given.get("saturation", 0.0)),
			float(given.get("brightness", 0.0))
		)
	elif given.has("range") and given["range"] is Array and given["range"].size() == 2:
		var ends: Array = given["range"]
		rule = between(
			param.from_file(ends[0], warnings, here), param.from_file(ends[1], warnings, here)
		)
	elif given.has("choices") and given["choices"] is Array:
		var values: Array = []
		for choice: Variant in given["choices"]:
			values.append(param.from_file(choice, warnings, here))
		rule = among(values)
	elif not given.has("free"):
		warnings.append(here + "has a rule that is not one: %s" % JSON.stringify(given))
	return rule


## Words for the rule: "0.30 to 0.50", "near 4 (some)", "ball, pill".
func describe(param: KitParam, variation: float) -> String:
	param = counted(param)
	var text: String = "free"
	match how:
		How.FIXED:
			text = param.word_of(value)
		How.NEAR:
			text = "near %s, %s" % [param.word_of(value), SPREAD_WORDS[spread]]
		How.RANGE:
			if _colour(param):
				text = "around %s" % param.word_of(value)
			else:
				var span: Vector2 = limits(param, variation)
				text = "%s to %s" % [param.word_of(span.x), param.word_of(span.y)]
		How.CHOICES:
			var words: PackedStringArray = PackedStringArray()
			for choice: Variant in choices:
				words.append(param.word_of(choice))
			text = ", ".join(words) if not words.is_empty() else "anything"
	return text


## What a rule is about for `param`: itself, or for a list how many items it
## has, as a whole number.
static func counted(param: KitParam) -> KitParam:
	if param.kind != KitParam.Kind.LIST:
		return param
	var count: KitParam = KitParam.new(param.name, KitParam.Kind.WHOLE, param.label)
	count.least = param.least
	count.most = param.most
	count.default = roundi(param.least)
	count.bag = param.bag
	count.usual = param.usual
	return count


static func _numeric(param: KitParam) -> bool:
	return (
		param.kind == KitParam.Kind.NUMBER
		or param.kind == KitParam.Kind.WHOLE
		or param.kind == KitParam.Kind.LIST
	)


static func _colour(param: KitParam) -> bool:
	return param.kind == KitParam.Kind.COLOUR


## Half the width of a near rule for a number: a share of the kit's usual
## span, so that "a little" is a little whatever the parameter measures.
func _half(param: KitParam, variation: float) -> float:
	var span: float = counted(param).span()
	return clampf(variation * SPREADS[spread], 0.0, 1.0) * span * 0.5


func _roll_near(param: KitParam, rng: RandomNumberGenerator, variation: float) -> Variant:
	if _colour(param):
		return _roll_colour(value, colour_reach(variation), rng)
	if _numeric(param):
		var span: Vector2 = limits(param, variation)
		if param.kind == KitParam.Kind.NUMBER:
			return rng.randf_range(span.x, span.y)
		# A whole number is drawn as a number and rounded, so that a little
		# variation changes it now and then rather than never or always.
		var half: float = _half(param, variation)
		var drawn: float = rng.randf_range(float(value) - half, float(value) + half)
		return clampi(roundi(drawn), roundi(span.x), roundi(span.y))
	var change: float = clampf(variation * SPREADS[spread] * CHOICE_REACH, 0.0, 1.0)
	if rng.randf() >= change:
		return param.tidy(value)
	if param.kind == KitParam.Kind.SWITCH:
		return not bool(value)
	var others: Array = []
	for option: Variant in param.bag if not param.bag.is_empty() else param.options:
		if not KitParam.among([value], option):
			others.append(option)
	return others[rng.randi_range(0, others.size() - 1)] if not others.is_empty() else value


func _roll_range(param: KitParam, rng: RandomNumberGenerator) -> Variant:
	if _colour(param):
		return _roll_colour(value, reach, rng)
	var span: Vector2 = limits(param, 0.0)
	if param.kind == KitParam.Kind.NUMBER:
		return rng.randf_range(span.x, span.y)
	return rng.randi_range(roundi(span.x), roundi(span.y))


static func _roll_colour(middle: Color, how_far: Vector3, rng: RandomNumberGenerator) -> Color:
	var hue: float = fposmod(middle.h + rng.randf_range(-how_far.x, how_far.x), 1.0)
	var saturation: float = clampf(middle.s + rng.randf_range(-how_far.y, how_far.y), 0.0, 1.0)
	var brightness: float = clampf(middle.v + rng.randf_range(-how_far.z, how_far.z), 0.0, 1.0)
	return Color.from_hsv(hue, saturation, brightness)


func _colour_allows(got: Variant, variation: float) -> bool:
	if not got is Color or not value is Color:
		return false
	var middle: Color = value
	var colour: Color = got
	var how_far: Vector3 = colour_reach(variation) + Vector3.ONE * 0.01
	# Near black there is no saturation or hue to speak of, and a grey has no
	# hue.
	var dark: bool = colour.v < 0.03 or middle.v < 0.03
	var grey: bool = dark or colour.s < 0.02 or middle.s < 0.02
	var hue_off: float = absf(wrapf(colour.h - middle.h, -0.5, 0.5))
	return (
		(grey or hue_off <= how_far.x)
		and (dark or absf(colour.s - middle.s) <= how_far.y)
		and absf(colour.v - middle.v) <= how_far.z
	)
