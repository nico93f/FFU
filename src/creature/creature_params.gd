class_name CreatureParams
extends RefCounted
## The description of every parameter of a creature's body: what the alien
## lab shows a control for, what a recipe for aliens can make rules about,
## and what an alien's file keeps. THIS IS THE FILE TO EDIT when the kit
## gains a parameter: a field on `CreatureRecipe` that the build reads, and
## one line here, and it is in the lab, in recipes and in files.
##
##     shape.number(&"wobble", "wobble", 0.0, 2.0, "", "", "How much it wobbles.")
##
## A line names the field (or, with `.via(read, write)`, says how to work it
## out), its group, its limits and the entries of `CreatureRanges` the kit's
## maker draws it from. Its default is what `CreatureRecipe.new()` has.
##
## Sizes are given as the maker gives them: against another part (a leg's
## thickness against the hips' width, an eye against the head's), so that a
## bigger body keeps its proportions and a recipe that only says "big" does
## not leave it on hair-thin legs. The parameters are written in the order
## they are listed: the segments first, then the hips' width, which the
## others are measured against.
##
## The maker (`CreatureMaker`) is not built from this: it stays as it was, so
## that every seed gives the creature it always gave. A test holds the two
## to agreeing on names and limits.

## Entries of `CreatureRanges` that no parameter stands for, and why.
const NOT_PARAMETERS: Dictionary[String, String] = {}

static var _described: KitParams = null


## Every parameter of the body, in the order they are shown and written.
static func all() -> Array[KitParam]:
	return described().params


static func find(name: StringName) -> KitParam:
	return described().find(name)


## The body's segments' own parameters: what each item of the `segments`
## list holds.
static func segment_params() -> Array[KitParam]:
	return find(&"segments").items


static func described() -> KitParams:
	if _described == null:
		_described = _describe()
	return _described


## Every parameter's value on a recipe, by name.
static func read(recipe: CreatureRecipe) -> Dictionary:
	var values: Dictionary = {}
	for param: KitParam in all():
		values[param.name] = param.read(recipe)
	return values


## A recipe with these values; a parameter missing from them takes its
## default.
static func write(values: Dictionary, from_seed: int = 0) -> CreatureRecipe:
	var recipe: CreatureRecipe = CreatureRecipe.new()
	recipe.seed = from_seed
	for param: KitParam in all():
		param.write(recipe, param.tidy(values.get(param.name, param.default)))
	return recipe


static func _describe() -> KitParams:
	var ranges: CreatureRanges = CreatureRanges.new()
	var each: KitParams = KitParams.new(ranges, KitParam.Part.ITEM)
	var paint: Dictionary = CreatureRecipe.Paint
	each.group("Body")
	each.pick(&"shape", "shape", CreatureRecipe.Shape, "shapes", "What the blob is.")
	each.number(
		&"step",
		"width",
		0.4,
		1.7,
		"x below",
		"segment_step",
		"How wide against the segment under it. The bottom one is as wide as the hips."
	)
	each.number(
		&"tall",
		"height",
		0.3,
		2.8,
		"x width",
		"segment_tall, single_tall",
		"How tall against its own width."
	)
	each.number(&"deep", "depth", 0.4, 1.5, "x width", "segment_deep", "How deep front to back.")
	each.number(
		&"taper",
		"taper",
		-0.6,
		0.7,
		"",
		"taper",
		"Above zero it narrows towards the top (a pear), below towards the bottom."
	)
	each.number(
		&"sink",
		"sinks in",
		0.0,
		0.6,
		"x height",
		"sink",
		"How far it sinks into the segment under it."
	)
	each.pick(&"paint", "colour", paint, "", "Which of the alien's colours it is painted in.")
	each.number(
		&"split",
		"trousers",
		0.0,
		1.0,
		"",
		"split, split_chance",
		"How much of it, from the bottom, wears the second colour."
	)
	var plain: CreatureRecipe = CreatureRecipe.new()
	plain.segments.append(CreatureRecipe.Segment.new())
	plain.segments.append(CreatureRecipe.Segment.new())
	each.defaults_from(_read_segments(plain)[0])

	var shape: KitParams = KitParams.new(ranges, KitParam.Part.BODY)
	shape.group("Body")
	(
		shape
		. list(
			&"segments",
			"segments",
			1,
			5,
			each,
			"segment_counts",
			"The body is a stack of blobs, the hips first and the head last."
		)
		. via(_read_segments, _write_segments)
	)
	(
		shape
		. number(&"hips", "hips width", 0.15, 1.2, "m", "body_width", "How wide the bottom is.")
		. via(_hips, _scale_to_hips)
	)

	shape.group("Legs")
	shape.whole(&"legs", "legs", 1, 8, "leg_counts")
	shape.number(&"leg_length", "length", 0.05, 1.6, "m", "leg_length", "Pulled straight.")
	shape.number(&"leg_thick", "thickness", 0.02, 0.25, "x hips", "leg_thick").via(
		func(r: CreatureRecipe) -> float: return r.leg_radius / _hips(r),
		func(r: CreatureRecipe, v: float) -> void: r.leg_radius = v * _hips(r)
	)
	shape.pick(&"leg_paint", "colour", paint)
	shape.number(&"stand", "straight", 0.5, 1.0, "", "stand", "How bent standing: 1 is straight.")
	shape.number(&"stance", "stance", 0.1, 1.3, "x hips", "stance", "How far apart the feet.")
	shape.number(&"knees", "knees", 0.0, 1.0, "", "knees", "0 forwards, 1 out to the sides.")
	shape.number(&"foot_wide", "foot width", 0.08, 0.7, "x hips", "foot_wide").via(
		func(r: CreatureRecipe) -> float: return r.foot.x / _hips(r),
		func(r: CreatureRecipe, v: float) -> void: r.foot.x = v * _hips(r)
	)
	shape.number(&"foot_long", "foot length", 0.6, 3.2, "x width", "foot_long").via(
		func(r: CreatureRecipe) -> float: return r.foot.z / r.foot.x,
		func(r: CreatureRecipe, v: float) -> void: r.foot.z = v * r.foot.x
	)
	shape.number(&"foot_high", "foot height", 0.25, 1.3, "x width", "foot_high").via(
		func(r: CreatureRecipe) -> float: return r.foot.y / r.foot.x,
		func(r: CreatureRecipe, v: float) -> void: r.foot.y = v * r.foot.x
	)
	shape.pick(&"foot_paint", "foot colour", paint)

	shape.group("Arms")
	shape.whole(&"arms", "arms", 0, 6, "arm_counts", "Two a pair; the second pair grows lower.")
	shape.number(&"arm_length", "length", 0.1, 2.0, "m", "arm_length")
	shape.number(&"arm_thick", "thickness", 0.02, 0.2, "x hips", "arm_thick").via(
		func(r: CreatureRecipe) -> float: return r.arm_radius / _hips(r),
		func(r: CreatureRecipe, v: float) -> void: r.arm_radius = v * _hips(r)
	)
	shape.number(&"hand_big", "hands", 1.0, 5.0, "x arm", "hand_big", "A hand against the arm.").via(
		func(r: CreatureRecipe) -> float: return r.hand_radius / r.arm_radius,
		func(r: CreatureRecipe, v: float) -> void: r.hand_radius = v * r.arm_radius
	)
	shape.pick(&"arm_paint", "colour", paint)
	shape.pick(&"hand_paint", "hand colour", paint)
	(
		shape
		. whole(
			&"arm_below_head",
			"grow from",
			0,
			4,
			"",
			"Which segment, counted down from the head: 0 the head, 1 the one under it."
		)
		. via(_read_arm_place, _write_arm_place)
	)
	shape.number(
		&"arm_height", "how high", -1.0, 1.0, "", "arm_height", "-1 its bottom, 1 its top."
	)

	shape.group("Eyes")
	shape.whole(&"eyes", "eyes", 1, 8, "eye_counts")
	shape.pick(&"eye_layout", "layout", CreatureRecipe.EyeLayout, "eye_layouts")
	shape.number(&"eye_size", "size", 0.03, 0.45, "x head", "eye_size, eye_least").via(
		func(r: CreatureRecipe) -> float: return r.eye_radius / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.eye_radius = v * _head(r)
	)
	(
		shape
		. number(
			&"eye_gap", "apart", 0.5, 2.6, "x size", "eye_gap", "1 they touch, 2 an eye apart."
		)
		. via(_read_eye_gap, _write_eye_gap)
	)
	shape.number(&"eye_height", "how high", -0.6, 1.2, "", "eye_height", "Up from straight ahead.")
	shape.number(&"eye_pop", "stand out", 0.0, 1.3, "", "eye_pop", "0 sunk in, 1 half out.")
	shape.number(
		&"eye_big",
		"first eye",
		0.4,
		3.0,
		"x others",
		"eye_big, eye_big_chance",
		"The first eye's size against the others."
	)
	shape.number(&"pupil", "pupils", 0.1, 0.9, "", "pupil", "0.2 a dot, 0.7 nearly all pupil.")
	shape.number(
		&"lid", "sleepy", 0.0, 0.85, "", "lid, lid_chance, lid_least", "How far lids hang."
	)
	shape.number(&"derp", "wall-eyed", 0.0, 0.7, "", "derp, derp_chance", "Each looks elsewhere.")
	shape.number(&"stalk", "stalks", 0.1, 1.6, "x head", "stalk", "For eyes on stalks.").via(
		func(r: CreatureRecipe) -> float: return r.stalk / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.stalk = v * _head(r)
	)

	shape.group("Face")
	shape.number(&"mouth", "mouth", 0.0, 0.9, "x head", "mouth, mouth_chance", "0 is no mouth.").via(
		func(r: CreatureRecipe) -> float: return r.mouth / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.mouth = v * _head(r)
	)
	shape.pick(&"nose", "nose", CreatureRecipe.Nose, "noses")
	shape.number(&"nose_size", "nose size", 0.04, 0.6, "x head", "nose_size").via(
		func(r: CreatureRecipe) -> float: return r.nose_size / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.nose_size = v * _head(r)
	)
	shape.pick(&"ears", "ears", CreatureRecipe.Ears, "ear_kinds")
	shape.number(&"ear_size", "ear size", 0.05, 0.7, "x head", "ear_size").via(
		func(r: CreatureRecipe) -> float: return r.ear_size / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.ear_size = v * _head(r)
	)

	shape.group("Extras")
	shape.whole(&"antennae", "antennae", 0, 5, "antenna_counts")
	shape.number(&"antenna_length", "antenna length", 0.1, 2.2, "x head", "antenna_length").via(
		func(r: CreatureRecipe) -> float: return r.antenna_length / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.antenna_length = v * _head(r)
	)
	shape.number(&"bobble", "bobble", 0.02, 0.4, "x head", "bobble", "The ball on an antenna.").via(
		func(r: CreatureRecipe) -> float: return r.bobble / _head(r),
		func(r: CreatureRecipe, v: float) -> void: r.bobble = v * _head(r)
	)
	shape.number(&"tail", "tail", 0.0, 2.5, "x hips", "tail, tail_chance", "0 is no tail.").via(
		func(r: CreatureRecipe) -> float: return r.tail / _hips(r),
		func(r: CreatureRecipe, v: float) -> void: r.tail = v * _hips(r)
	)
	shape.switch(&"headphones", "headphones", "", "With a lead that dangles.")

	shape.group("Colours")
	shape.colour(&"skin", "skin", "skin_saturation, skin_value")
	var second: KitParam = shape.colour(&"second", "second", "second_hue_steps", "Trousers.")
	second.follows = &"skin"
	shape.colour(&"accent", "accent", "accent_hue_steps", "Feet, noses, bobbles.").follows = &"skin"
	shape.colour(&"eye_white", "eye white", "tinted_eyes_chance").follows = &"accent"
	shape.colour(&"eye_dark", "pupil colour")
	shape.number(&"glow", "glow", 0.0, 1.5, "", "glow", "How much it shines by itself.")

	shape.group("Manner")
	shape.number(&"bounce", "bounce", 0.1, 3.0, "", "bounce", "Springy: bigger bounces, squashes.")
	shape.number(&"floppy", "floppy", 0.1, 3.0, "", "floppy", "How loose arms and extras are.")
	shape.number(&"pace", "pace", 0.4, 2.5, "", "pace", "How fast the legs go for a speed.")
	shape.number(&"swagger", "swagger", 0.0, 3.5, "", "swagger", "Waddle from foot to foot.")
	shape.number(&"twitchy", "twitchy", 0.1, 3.5, "", "twitchy", "How often it looks elsewhere.")

	shape.group("Items")
	for place: int in Item.PLACES:
		_describe_item(shape, place)

	shape.defaults_from(plain)
	return shape


## The parameters of one of the places for something worn (`Item`): which
## item, its finish, its colours, its pattern and its size, named `item_1`,
## `item_1_finish`... The maker draws them from `ItemRanges`, not
## `CreatureRanges`, so they name no entry here.
static func _describe_item(shape: KitParams, place: int) -> void:
	var called: String = "item_%d" % (place + 1)
	var fields: Array[Array] = [
		[&"kind", "", "item %d" % (place + 1), "Something it wears, fitted to its body."],
		[&"finish", "_finish", "finish", "Plain, a pattern, metal, shiny, glowing, neon, lights."],
		[&"colour", "_colour", "colour", "Its colour."],
		[&"second", "_second", "second colour", "A pattern's other colour, a pompom, lenses."],
		[&"pattern", "_pattern", "pattern", "For a pattern finish."],
		[&"size", "_size", "size", "Against its usual size for this body."],
	]
	for field: Array in fields:
		var name: StringName = StringName(called + field[1])
		var param: KitParam
		match field[0]:
			&"kind":
				param = shape.pick(name, field[2], Item.Kind, "", field[3])
			&"finish":
				param = shape.pick(name, field[2], Item.Finish, "", field[3])
			&"pattern":
				param = shape.pick(name, field[2], Item.Pattern, "", field[3])
			&"size":
				var limits: Vector2 = Item.SIZE_LIMITS
				param = shape.number(name, field[2], limits.x, limits.y, "x usual", "", field[3])
			_:
				param = shape.colour(name, field[2], "", field[3])
		param.via(_read_item.bind(place, field[0]), _write_item.bind(place, field[0]))


static func _read_item(recipe: CreatureRecipe, place: int, field: StringName) -> Variant:
	var item: Item = recipe.worn[place] if place < recipe.worn.size() else Item.new()
	return item.get(field)


static func _write_item(
	recipe: CreatureRecipe, value: Variant, place: int, field: StringName
) -> void:
	while recipe.worn.size() <= place:
		recipe.worn.append(Item.new())
	recipe.worn[place].set(field, value)


## The arms' segment, counted down from the head.
static func _read_arm_place(recipe: CreatureRecipe) -> int:
	return maxi(recipe.segments.size() - 1 - recipe.arm_segment, 0)


static func _write_arm_place(recipe: CreatureRecipe, below_head: int) -> void:
	var last: int = recipe.segments.size() - 1
	recipe.arm_segment = clampi(last - below_head, 0, last)


## How far apart the eyes are against their size: the angle between them is
## four eye sizes at 1.
static func _read_eye_gap(recipe: CreatureRecipe) -> float:
	return recipe.eye_spread / maxf(4.0 * recipe.eye_radius / _head(recipe), 0.0001)


static func _write_eye_gap(recipe: CreatureRecipe, gap: float) -> void:
	recipe.eye_spread = 4.0 * recipe.eye_radius / _head(recipe) * gap


static func _hips(recipe: CreatureRecipe) -> float:
	return maxf(recipe.segments[0].size.x, 0.0001) if not recipe.segments.is_empty() else 0.5


static func _head(recipe: CreatureRecipe) -> float:
	return maxf(recipe.segments[-1].size.x, 0.0001) if not recipe.segments.is_empty() else 0.5


## Every segment against itself and the one under it.
static func _read_segments(recipe: CreatureRecipe) -> Array:
	var list: Array = []
	for index: int in recipe.segments.size():
		var segment: CreatureRecipe.Segment = recipe.segments[index]
		var wide: float = maxf(segment.size.x, 0.0001)
		var under: float = maxf(recipe.segments[index - 1].size.x, 0.0001) if index > 0 else wide
		(
			list
			. append(
				{
					&"shape": segment.shape,
					&"step": wide / under,
					&"tall": segment.size.y / wide,
					&"deep": segment.size.z / wide,
					&"taper": segment.taper,
					&"sink": segment.sink,
					&"paint": segment.paint,
					&"split": segment.split,
				}
			)
		)
	return list


## The stack, one metre wide at the bottom: `hips` is written next and
## scales it.
static func _write_segments(recipe: CreatureRecipe, list: Array) -> void:
	recipe.segments.clear()
	var wide: float = 1.0
	for index: int in list.size():
		var item: Dictionary = list[index]
		var segment: CreatureRecipe.Segment = CreatureRecipe.Segment.new()
		if index > 0:
			wide *= item[&"step"]
		segment.shape = item[&"shape"]
		segment.size = Vector3(wide, wide * item[&"tall"], wide * item[&"deep"])
		segment.taper = item[&"taper"]
		segment.sink = item[&"sink"]
		segment.paint = item[&"paint"]
		segment.split = item[&"split"]
		recipe.segments.append(segment)


static func _scale_to_hips(recipe: CreatureRecipe, hips: float) -> void:
	var by: float = hips / _hips(recipe)
	for segment: CreatureRecipe.Segment in recipe.segments:
		segment.size *= by
