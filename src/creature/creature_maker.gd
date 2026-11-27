class_name CreatureMaker
extends RefCounted
## Makes a recipe from a seed: the same seed and the same ranges give the same
## creature, every time and on every machine.
##
##     var creature: Creature = Creature.new(CreatureMaker.random(42))
##
## What can come out is decided by `CreatureRanges`. Changing a range, or the
## order things are drawn in below, changes what every seed gives.

## Eyes this far apart, against their own width, touch.
const TOUCHING: float = 0.9


## What it wears comes by `dress`, the odds of where it is (`ItemRanges`; the
## plain ones if none are given).
static func random(
	seed: int, ranges: CreatureRanges = null, dress: ItemRanges = null
) -> CreatureRecipe:
	if ranges == null:
		ranges = CreatureRanges.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Neighbouring seeds must not give neighbouring creatures.
	rng.seed = seed * 2654435761 + 1013904223
	var recipe: CreatureRecipe = CreatureRecipe.new()
	recipe.seed = seed
	_body(recipe, ranges, rng)
	_colours(recipe, ranges, rng)
	_legs(recipe, ranges, rng)
	_arms(recipe, ranges, rng)
	_face(recipe, ranges, rng)
	_extras(recipe, ranges, rng)
	recipe.bounce = _in(rng, ranges.bounce)
	recipe.floppy = _in(rng, ranges.floppy)
	recipe.pace = _in(rng, ranges.pace)
	recipe.swagger = _in(rng, ranges.swagger)
	recipe.twitchy = _in(rng, ranges.twitchy)
	# What it wears comes from dice of its own, after everything else: the
	# body is what the seed always gave.
	recipe.worn = ItemMaker.random(seed, dress)
	return recipe


static func _body(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var count: int = _pick(rng, ranges.segment_counts)
	var width: float = _in(rng, ranges.body_width)
	for index: int in count:
		var segment: CreatureRecipe.Segment = CreatureRecipe.Segment.new()
		segment.shape = _pick(rng, ranges.shapes)
		if index > 0:
			width *= _in(rng, ranges.segment_step)
			segment.sink = _in(rng, ranges.sink)
		var tall: float = _in(rng, ranges.single_tall if count == 1 else ranges.segment_tall)
		segment.size = Vector3(width, width * tall, width * _in(rng, ranges.segment_deep))
		segment.taper = _in(rng, ranges.taper)
		recipe.segments.append(segment)
	if rng.randf() < ranges.split_chance:
		recipe.segments[0].split = _in(rng, ranges.split)
	# Now and then a segment in the second colour, never the head alone.
	if count >= 3 and rng.randf() < 0.4:
		recipe.segments[rng.randi_range(0, count - 2)].paint = CreatureRecipe.Paint.SECOND


static func _colours(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var hue: float = rng.randf()
	var saturation: float = _in(rng, ranges.skin_saturation)
	var value: float = _in(rng, ranges.skin_value)
	recipe.skin = Color.from_hsv(hue, saturation, value)
	var second_hue: float = fposmod(hue + _pick(rng, ranges.second_hue_steps), 1.0)
	recipe.second = Color.from_hsv(
		second_hue, rng.randf_range(0.45, 0.9), rng.randf_range(0.35, 0.9)
	)
	var accent_hue: float = fposmod(hue + _pick(rng, ranges.accent_hue_steps), 1.0)
	recipe.accent = Color.from_hsv(
		accent_hue, rng.randf_range(0.2, 0.9), rng.randf_range(0.85, 1.0)
	)
	if rng.randf() < ranges.tinted_eyes_chance:
		recipe.eye_white = Color.from_hsv(accent_hue, 0.35, 1.0)
	recipe.glow = _in(rng, ranges.glow)


static func _legs(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var hips: float = recipe.segments[0].size.x
	recipe.legs = _pick(rng, ranges.leg_counts)
	recipe.leg_length = _in(rng, ranges.leg_length)
	recipe.leg_radius = hips * _in(rng, ranges.leg_thick)
	recipe.leg_paint = _paint(rng)
	recipe.stand = _in(rng, ranges.stand)
	recipe.stance = _in(rng, ranges.stance)
	recipe.knees = _in(rng, ranges.knees)
	var wide: float = hips * _in(rng, ranges.foot_wide)
	var long: float = wide * _in(rng, ranges.foot_long)
	recipe.foot = Vector3(wide, wide * _in(rng, ranges.foot_high), long)
	recipe.foot_paint = _paint(rng)


static func _arms(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var hips: float = recipe.segments[0].size.x
	recipe.arms = _pick(rng, ranges.arm_counts)
	recipe.arm_length = _in(rng, ranges.arm_length)
	recipe.arm_radius = hips * _in(rng, ranges.arm_thick)
	recipe.arm_paint = _paint(rng)
	recipe.hand_radius = recipe.arm_radius * _in(rng, ranges.hand_big)
	recipe.hand_paint = _paint(rng)
	# From the chest, if there is one: the segment under the head.
	recipe.arm_segment = maxi(recipe.segments.size() - 2, 0)
	recipe.arm_height = _in(rng, ranges.arm_height)


static func _face(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var head: float = recipe.segments[-1].size.x
	recipe.eyes = _pick(rng, ranges.eye_counts)
	recipe.eye_layout = _pick(rng, ranges.eye_layouts)
	var size: float = _in(rng, ranges.eye_size)
	var gap: float = _in(rng, ranges.eye_gap)
	# A row of eyes has to fit across the face.
	var room: float = 2.4 if recipe.eye_layout == CreatureRecipe.EyeLayout.STALKS else 1.9
	var across: int = recipe.eyes
	if recipe.eye_layout == CreatureRecipe.EyeLayout.RING:
		across = 3
	elif recipe.eye_layout == CreatureRecipe.EyeLayout.STACK:
		# One above the other, they have to fit up the face instead.
		room = 1.5 * recipe.segments[-1].size.y / head
	var fits: float = room / (4.0 * gap * maxi(across, 1))
	if fits < ranges.eye_least:
		# Too many for this face at that distance apart: closer together,
		# and if they were one above the other, side by side.
		if (
			recipe.eye_layout == CreatureRecipe.EyeLayout.STACK
			and ranges.eye_layouts.has(CreatureRecipe.EyeLayout.ROW)
		):
			recipe.eye_layout = CreatureRecipe.EyeLayout.ROW
			room = 1.9
		gap = clampf(room / (4.0 * ranges.eye_least * maxi(across, 1)), TOUCHING, gap)
		fits = room / (4.0 * gap * maxi(across, 1))
	size = minf(size, fits)
	recipe.eye_radius = head * size
	recipe.eye_spread = 4.0 * size * gap
	recipe.eye_height = _in(rng, ranges.eye_height)
	recipe.eye_pop = _in(rng, ranges.eye_pop)
	if recipe.eyes != 2 and rng.randf() < ranges.eye_big_chance:
		recipe.eye_big = _in(rng, ranges.eye_big)
	recipe.pupil = _in(rng, ranges.pupil)
	if rng.randf() < ranges.lid_chance:
		recipe.lid = _in(rng, ranges.lid)
		if size < ranges.lid_least:
			recipe.lid = 0.0
	if rng.randf() < ranges.derp_chance:
		recipe.derp = _in(rng, ranges.derp)
	recipe.stalk = head * _in(rng, ranges.stalk)
	if rng.randf() < ranges.mouth_chance:
		recipe.mouth = head * _in(rng, ranges.mouth)
	recipe.nose = _pick(rng, ranges.noses)
	recipe.nose_size = head * _in(rng, ranges.nose_size)
	recipe.ears = _pick(rng, ranges.ear_kinds)
	recipe.ear_size = head * _in(rng, ranges.ear_size)


static func _extras(
	recipe: CreatureRecipe, ranges: CreatureRanges, rng: RandomNumberGenerator
) -> void:
	var head: float = recipe.segments[-1].size.x
	recipe.antennae = _pick(rng, ranges.antenna_counts)
	recipe.antenna_length = head * _in(rng, ranges.antenna_length)
	recipe.bobble = head * _in(rng, ranges.bobble)
	if rng.randf() < ranges.tail_chance:
		recipe.tail = recipe.segments[0].size.x * _in(rng, ranges.tail)


static func _in(rng: RandomNumberGenerator, limits: Vector2) -> float:
	return rng.randf_range(limits.x, limits.y)


static func _pick(rng: RandomNumberGenerator, bag: Array) -> Variant:
	return bag[rng.randi_range(0, bag.size() - 1)]


## Limbs are mostly skin, sometimes one of the other two colours.
static func _paint(rng: RandomNumberGenerator) -> CreatureRecipe.Paint:
	var roll: float = rng.randf()
	if roll < 0.55:
		return CreatureRecipe.Paint.SKIN
	return CreatureRecipe.Paint.SECOND if roll < 0.8 else CreatureRecipe.Paint.ACCENT
