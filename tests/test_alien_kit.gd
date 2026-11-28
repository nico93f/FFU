extends TestCase
## The kit's description of its own parameters (`CreatureParams`,
## `DanceParams`), aliens as the lab holds them (`AlienDesign`), recipes for
## aliens (`AlienBreed`) and their files (`AlienFiles`).

const SEEDS: int = 300
const FINGERPRINTS: String = "res://tests/data/kit_seeds.txt"
## `RECORD_DANCES=1 tools/test.sh --only alien_kit --test makes_from_every_seed`
## writes the dances' fingerprints again, the bodies' kept as they are (and
## still checked): only when what seeds dance is meant to change, as it was
## by iteration 9's package C (more moves, and good dancers).
const RECORD: String = "RECORD_DANCES"
const SCRATCH: String = "res://.shots/tests/aliens"
const FRAME: float = 1.0 / 60.0


func test_the_kit_makes_from_every_seed_what_it_made_before_the_lab() -> void:
	var file: FileAccess = FileAccess.open(FINGERPRINTS, FileAccess.READ)
	check(file != null, "the fingerprints are there")
	if file == null:
		return
	var recording: bool = OS.get_environment(RECORD) == "1"
	var lines: PackedStringArray = PackedStringArray()
	var compared: int = 0
	while not file.eof_reached():
		var line: PackedStringArray = file.get_line().split(" ", false)
		if line.size() != 3:
			continue
		var seed: int = line[0].to_int()
		# The body alone: what it wears came later, from dice of its own
		# (`ItemMaker`), and is fingerprinted apart (`kit_items.txt`).
		var bare: Dictionary = CreatureMaker.random(seed).to_dict()
		bare.erase("worn")
		var body: String = var_to_str(bare).md5_text()
		var dance: String = var_to_str(DanceStyle.random(seed).to_dict()).md5_text()
		if body != line[1]:
			check(false, "seed %d has a different body" % seed)
		if dance != line[2] and not recording:
			check(false, "seed %d has a different dance" % seed)
		lines.append("%s %s %s" % [line[0], line[1], dance])
		compared += 1
	file.close()
	check(compared >= 400, "a few hundred seeds compared (%d)" % compared)
	if recording:
		var out: FileAccess = FileAccess.open(FINGERPRINTS, FileAccess.WRITE)
		out.store_string("\n".join(lines) + "\n")
		out.close()


func test_the_description_and_the_maker_agree_on_names_and_limits() -> void:
	for pair: Array in [
		[CreatureRanges.new(), CreatureParams.described(), CreatureParams.NOT_PARAMETERS],
		[DanceRanges.new(), DanceParams.described(), DanceParams.NOT_PARAMETERS],
	]:
		var ranges: Object = pair[0]
		var described: KitParams = pair[1]
		var named: Dictionary = {}
		var everything: Array[KitParam] = described.params.duplicate()
		for param: KitParam in described.params:
			everything.append_array(param.items)
		for param: KitParam in everything:
			for entry: String in param.ranges:
				named[entry] = true
			if param.usual != Vector2.INF:
				check(
					param.least <= param.usual.x + 0.0001 and param.usual.y <= param.most + 0.0001,
					"%s: the maker's %s is inside the limits" % [param.name, param.usual]
				)
			for value: Variant in param.bag:
				var inside: bool = (
					KitParam.among(param.options, value)
					if param.kind == KitParam.Kind.CHOICE
					else float(value) >= param.least and float(value) <= param.most
				)
				check(inside, "%s: the maker's %s is allowed" % [param.name, value])
			check(param.tidy(param.default) == param.default, "%s: its default fits" % param.name)
		for property: Dictionary in ranges.get_property_list():
			if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				continue
			var entry: String = property["name"]
			check(
				named.has(entry) or (pair[2] as Dictionary).has(entry),
				"the maker's %s is a parameter, or says why not" % entry
			)
	# And what the maker makes is inside the limits, as it is.
	for seed: int in SEEDS:
		var recipe: CreatureRecipe = CreatureMaker.random(seed)
		var style: DanceStyle = DanceStyle.random(seed)
		for param: KitParam in AlienParams.all():
			var target: Object = style if param.part == KitParam.Part.DANCE else recipe
			var raw: Variant = param.read(target, false)
			if param.kind == KitParam.Kind.LIST:
				for item: Dictionary in raw:
					for one: KitParam in param.items:
						if not _same(one.tidy(item[one.name]), item[one.name]):
							check(
								false,
								"seed %d: %s %s is outside" % [seed, one.name, item[one.name]]
							)
			elif not _same(param.tidy(raw), raw):
				check(false, "seed %d: %s %s is outside its limits" % [seed, param.name, raw])


func test_every_seed_read_through_the_description_is_the_same_creature() -> void:
	for seed: int in SEEDS:
		var design: AlienDesign = AlienDesign.from_seed(seed)
		var body: String = _unlike(design.recipe().to_dict(), CreatureMaker.random(seed).to_dict())
		if not body.is_empty():
			check(false, "seed %d: the body differs at %s" % [seed, body])
		var dance: String = _unlike(design.style().to_dict(), DanceStyle.random(seed).to_dict())
		if not dance.is_empty():
			check(false, "seed %d: the dance differs at %s" % [seed, dance])
	check(true, "looked")


func test_every_parameter_goes_through_a_recipe_and_a_file_and_comes_back() -> void:
	var tried: int = 0
	for param: KitParam in AlienParams.all():
		for value: Variant in _values_to_try(param):
			var design: AlienDesign = _base()
			design.set_value(param.name, value)
			var through: AlienDesign = AlienDesign.from_parts(design.recipe(), design.style())
			if not AlienDesign.same_value(param, through.value(param.name), value, 0.00001):
				check(
					false, "%s %s came back as %s" % [param.name, value, through.value(param.name)]
				)
			var text: String = JSON.stringify(design.to_file())
			var back: AlienDesign = AlienDesign.from_file(JSON.parse_string(text))
			if not AlienDesign.same_value(param, back.value(param.name), value, 0.00002):
				check(
					false,
					"%s %s came out of a file as %s" % [param.name, value, back.value(param.name)]
				)
			tried += 1
	check(tried > 250, "every parameter, at its limits and between (%d)" % tried)


func test_every_parameter_at_its_limits_builds_a_creature_that_moves() -> void:
	for param: KitParam in AlienParams.all():
		for value: Variant in _values_to_try(param):
			var design: AlienDesign = _base()
			design.set_value(param.name, value)
			var creature: Creature = Creature.new(design.recipe())
			creature.self_driven = false
			creature.add_motion(Dance.new(design.style(), creature.recipe))
			add_child(creature)
			for frame: int in 3:
				creature.position.z -= 0.05
				creature.advance(FRAME)
			if not creature.crown().is_finite():
				check(false, "%s at %s put its head nowhere" % [param.name, value])
			creature.free()
	check(true, "built")


func test_a_recipe_keeps_to_its_rules_and_gives_the_same_alien_for_a_seed() -> void:
	var breed: AlienBreed = AlienBreed.new()
	breed.variation = 0.4
	breed.set_rule(&"legs", AlienRule.among([3, 6]))
	breed.set_rule(&"leg_length", AlienRule.between(0.2, 0.3))
	breed.set_rule(&"arms", AlienRule.fixed(4))
	breed.set_rule(&"arm_length", AlienRule.near(1.2, AlienRule.Spread.LOTS))
	breed.set_rule(&"eyes", AlienRule.near(3))
	breed.set_rule(&"eye_layout", AlienRule.among([CreatureRecipe.EyeLayout.STALKS]))
	breed.set_rule(&"nose", AlienRule.near(CreatureRecipe.Nose.TRUNK))
	breed.set_rule(&"skin", AlienRule.around_colour(Color(0.2, 0.8, 0.3), Vector3(0.05, 0.2, 0.1)))
	breed.set_rule(&"accent", AlienRule.near(Color(0.9, 0.2, 0.6), AlienRule.Spread.LITTLE))
	breed.set_rule(&"headphones", AlienRule.fixed(true))
	breed.set_rule(&"segments", AlienRule.between(2, 3))
	breed.set_segment_rule(-1, &"shape", AlienRule.among([CreatureRecipe.Shape.BOX]))
	breed.set_segment_rule(-1, &"tall", AlienRule.between(0.6, 0.9))
	breed.set_segment_rule(1, &"shape", AlienRule.fixed(CreatureRecipe.Shape.BALL))
	breed.set_rule(&"groove", AlienRule.among([DanceStyle.Groove.HOP, DanceStyle.Groove.STOMP]))
	breed.set_rule(&"groove_beats", AlienRule.fixed(2.0))
	breed.set_rule(&"accent_move", AlienRule.fixed(DanceStyle.Accent.SPIN))
	var counts: Dictionary = {}
	for seed: int in SEEDS:
		var alien: AlienDesign = breed.roll(seed)
		var problems: PackedStringArray = breed.problems(alien)
		if not problems.is_empty():
			check(false, "seed %d: %s" % [seed, ", ".join(problems)])
		var segments: Array = alien.value(&"segments")
		eq(segments[1][&"shape"], CreatureRecipe.Shape.BALL, "the second segment's own rule wins")
		counts[segments.size()] = true
		if seed < 20:
			check(
				alien.differences(breed.roll(seed)).is_empty(), "seed %d twice is one alien" % seed
			)
		check(alien.style().groove_beats == 2.0, "and the dance keeps to it")
	check(counts.has(2) and counts.has(3), "both counts of segments come up")
	check(not breed.roll(1).differences(breed.roll(2)).is_empty(), "two seeds, two aliens")


func test_a_recipe_with_no_rules_is_the_kit_and_one_rule_changes_only_its_own() -> void:
	var breed: AlienBreed = AlienBreed.new()
	for seed: int in 40:
		var kit: AlienDesign = AlienDesign.from_seed(seed)
		eq(breed.roll(seed).differences(kit), PackedStringArray(), "seed %d is the kit's" % seed)
	breed.set_rule(&"arm_length", AlienRule.between(1.5, 1.8))
	for seed: int in 40:
		var kit: AlienDesign = AlienDesign.from_seed(seed)
		var differs: PackedStringArray = breed.roll(seed).differences(kit)
		check(
			differs.size() <= 1 and (differs.is_empty() or differs[0] == "arm_length"),
			"a rule for the arms leaves the rest of seed %d alone (%s)" % [seed, differs]
		)


func test_like_this_one_makes_a_recipe_around_an_alien() -> void:
	for seed: int in [3, 17, 88, 140]:
		var liked: AlienDesign = AlienDesign.from_seed(seed)
		var exact: AlienBreed = AlienBreed.around(liked, 0.0)
		for roll: int in 10:
			var again: AlienDesign = exact.roll(roll * 31 + 5)
			eq(again.differences(liked), PackedStringArray(), "no variation is that alien")

		var loose: AlienBreed = AlienBreed.around(liked, 0.3)
		loose.set_rule(&"leg_length", AlienRule.fixed(liked.value(&"leg_length")))
		loose.set_rule(&"skin", AlienRule.fixed(liked.value(&"skin")))
		loose.set_rule(&"eyes", AlienRule.fixed(liked.value(&"eyes")))
		loose.set_rule(&"tail", AlienRule.near(liked.value(&"tail"), AlienRule.Spread.LITTLE))
		loose.set_rule(&"bounce", AlienRule.anything())
		var moved: Dictionary = {}
		for roll: int in 60:
			var near: AlienDesign = loose.roll(roll)
			var problems: PackedStringArray = loose.problems(near)
			check(problems.is_empty(), "near it: %s" % ", ".join(problems))
			for name: String in near.differences(liked):
				moved[name] = true
			_near_enough(near, liked, &"arm_length", 0.3)
		for locked: String in ["leg_length", "skin", "eyes"]:
			check(not moved.has(locked), "%s is locked and stays" % locked)
		for free: String in ["hips", "arm_length", "glow", "lazy"]:
			check(moved.has(free), "%s varies" % free)

	# Centring keeps what kind of rule each is.
	var breed: AlienBreed = AlienBreed.around(AlienDesign.from_seed(5), 0.3)
	breed.set_rule(&"legs", AlienRule.fixed(2))
	breed.set_rule(&"arm_length", AlienRule.near(0.5, AlienRule.Spread.LOTS))
	breed.set_rule(&"tail", AlienRule.anything())
	var other: AlienDesign = AlienDesign.from_seed(6)
	breed.centre_on(other)
	eq(breed.rule(&"legs").how, AlienRule.How.FIXED, "a lock stays a lock")
	eq(breed.rule(&"legs").value, other.value(&"legs"), "at the new alien's value")
	eq(breed.rule(&"arm_length").spread, AlienRule.Spread.LOTS, "lots stays lots")
	eq(breed.rule(&"tail").how, AlienRule.How.FREE, "free stays free")


func _near_enough(one: AlienDesign, other: AlienDesign, name: StringName, most: float) -> void:
	var apart: float = absf(float(one.value(name)) - float(other.value(name)))
	check(apart <= most, "%s stays near (%s apart)" % [name, apart])


func test_a_file_from_an_older_kit_loads() -> void:
	var design: AlienDesign = AlienDesign.from_seed(12)
	design.name = "Old one"
	var data: Dictionary = design.to_file()
	(data["body"] as Dictionary).erase("leg_thick")
	(data["dance"] as Dictionary).erase("groove")
	data["body"]["wings"] = 4
	var back: AlienDesign = AlienDesign.from_file(JSON.parse_string(JSON.stringify(data)))
	eq(back.value(&"leg_thick"), CreatureParams.find(&"leg_thick").default, "missing: default")
	eq(back.value(&"groove"), DanceParams.find(&"groove").default, "in the dance too")
	near(back.value(&"leg_length"), design.value(&"leg_length"), 0.00002, "the rest as written")
	check(not back.values.has(&"wings"), "an unknown parameter is skipped")
	check(_said(back.warnings, "wings"), "and said")
	check(_said(back.warnings, "leg_thick"), "a missing one is said too")
	var recipe: CreatureRecipe = back.recipe()
	check(recipe.leg_radius > 0.0, "and it builds")

	var breed_data: Dictionary = {
		"kind": "recipe",
		"name": "Old recipe",
		"rules": {"legs": {"fixed": 3}, "wings": {"fixed": 2}, "eyes": {"choices": [1, 2]}},
		"every segment": {"shape": {"choices": ["BOX"]}, "fins": {"fixed": 1}},
	}
	var breed: AlienBreed = AlienBreed.from_file(breed_data)
	eq(breed.rule(&"legs").how, AlienRule.How.FIXED, "a rule it knows")
	eq(breed.roll(4).value(&"legs"), 3, "is kept")
	check(_said(breed.warnings, "wings") and _said(breed.warnings, "fins"), "unknown ones said")
	eq(breed.roll(4).value(&"segments")[0][&"shape"], CreatureRecipe.Shape.BOX, "segments too")


func test_aliens_and_recipes_survive_their_files() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var design: AlienDesign = AlienDesign.from_seed(33)
	design.name = "Test alien"
	var path: String = AlienFiles.save_alien(design, SCRATCH)
	check(path.ends_with("test-alien.json"), "named after it")
	var back: AlienDesign = AlienFiles.open_alien("Test alien", SCRATCH)
	check(back != null, "it opens by name")
	if back == null:
		return
	eq(back.name, "Test alien", "with its name")
	eq(back.seed, 33, "and its seed")
	eq(back.differences(design, 0.00002), PackedStringArray(), "and everything else")
	eq(back.warnings, PackedStringArray(), "with nothing to say")

	var breed: AlienBreed = AlienBreed.around(design, 0.3)
	breed.name = "Test recipe"
	breed.set_rule(&"legs", AlienRule.among([2, 4]))
	breed.set_rule(&"skin", AlienRule.around_colour(Color(0.1, 0.5, 0.9), Vector3(0.1, 0.2, 0.1)))
	breed.set_rule(&"arm_length", AlienRule.between(0.5, 0.9))
	breed.set_rule(&"bounce", AlienRule.anything())
	breed.set_segment_rule(-1, &"taper", AlienRule.between(-0.1, 0.1))
	breed.set_segment_rule(1, &"shape", AlienRule.fixed(CreatureRecipe.Shape.PILL))
	AlienFiles.save_recipe(breed, SCRATCH.path_join("recipes"))
	var opened: AlienBreed = AlienFiles.open_recipe("Test recipe", SCRATCH.path_join("recipes"))
	check(opened != null, "the recipe opens")
	if opened == null:
		return
	eq(opened.warnings, PackedStringArray(), "with nothing to say")
	near(opened.variation, 0.3, 0.001, "its variation")
	for seed: int in 30:
		var original: AlienDesign = breed.roll(seed)
		var reopened: AlienDesign = opened.roll(seed)
		# A file keeps colours to a 255th, which the dice of a near colour
		# can stretch a little.
		var differs: PackedStringArray = original.differences(reopened, 0.01)
		check(differs.is_empty(), "seed %d rolls the same from the file (%s)" % [seed, differs])
	var listed: Array[PackedStringArray] = AlienFiles.listing(SCRATCH)
	check(listed.any(func(one: PackedStringArray) -> bool: return one[0] == "Test alien"), "listed")


func test_the_starter_recipes_roll_aliens_of_their_own_kind() -> void:
	var listed: Array[PackedStringArray] = AlienFiles.listing(AlienFiles.RECIPES)
	check(listed.size() >= 5, "five or more starter recipes (%d)" % listed.size())
	for entry: PackedStringArray in listed:
		var breed: AlienBreed = AlienFiles.open_recipe(entry[1])
		check(breed != null and breed.warnings.is_empty(), "%s opens cleanly" % entry[0])
		if breed == null:
			continue
		check(not breed.is_empty(), "%s says something" % entry[0])
		for seed: int in 40:
			var alien: AlienDesign = breed.roll(seed)
			var problems: PackedStringArray = breed.problems(alien)
			if not problems.is_empty():
				check(false, "%s %d: %s" % [entry[0], seed, ", ".join(problems)])
			var creature: Creature = Creature.new(alien.recipe())
			add_child(creature)
			creature.advance(FRAME)
			if not creature.crown().is_finite():
				check(false, "%s %d does not stand" % [entry[0], seed])
			creature.free()
	var tiny: AlienDesign = AlienFiles.make(listed[0][0], 7)
	check(tiny.differences(AlienFiles.make(listed[0][0], 7)).is_empty(), "make() repeats")
	var kit: AlienDesign = AlienFiles.make("no such recipe", 7)
	check(kit.differences(AlienDesign.from_seed(7)).is_empty(), "a missing recipe is the kit")


## A design with everything somewhere sensible, for trying one parameter at a
## time: five segments (so every place for the arms exists), no robot arms.
func _base() -> AlienDesign:
	var design: AlienDesign = AlienDesign.from_seed(21)
	var list: Array = []
	for index: int in 5:
		list.append(CreatureParams.find(&"segments").new_item())
	design.set_value(&"segments", list)
	design.set_value(&"arm_move", DanceStyle.Arms.PUMP)
	design.set_value(&"eye_size", 0.15)
	return design


## Each parameter at its least, its most and between, or every choice.
func _values_to_try(param: KitParam) -> Array:
	match param.kind:
		KitParam.Kind.NUMBER:
			return [param.least, param.most, lerpf(param.least, param.most, 0.37)]
		KitParam.Kind.COLOUR:
			return [Color(0.9, 0.3, 0.1), Color(0.05, 0.6, 0.95), Color.WHITE]
		KitParam.Kind.LIST:
			var lists: Array = []
			for count: int in range(roundi(param.least), roundi(param.most) + 1):
				var list: Array = []
				for index: int in count:
					var item: Dictionary = param.new_item()
					item[&"shape"] = index % 4
					item[&"tall"] = 0.6 + 0.3 * index
					item[&"step"] = 1.0 if index == 0 else 1.1 - 0.1 * index
					list.append(item)
				lists.append(list)
			return lists
	return param.choice_values()


func _same(one: Variant, other: Variant) -> bool:
	if one is float or other is float:
		return absf(float(one) - float(other)) < 0.000001
	return one == other


## Where two `to_dict()`s differ beyond rounding, or "" if they do not.
func _unlike(one: Variant, other: Variant, at: String = "") -> String:
	var keys: Array = []
	if one is Dictionary and other is Dictionary:
		if (one as Dictionary).size() != (other as Dictionary).size():
			return at + " (keys)"
		keys = (one as Dictionary).keys()
	elif one is Array and other is Array:
		if (one as Array).size() != (other as Array).size():
			return at + " (length)"
		keys = range((one as Array).size())
	else:
		return "" if _close_enough(one, other) else "%s (%s, %s)" % [at, one, other]
	for key: Variant in keys:
		var theirs: Variant = (other as Dictionary).get(key) if other is Dictionary else other[key]
		var found: String = _unlike(one[key], theirs, "%s/%s" % [at, key])
		if not found.is_empty():
			return found
	return ""


func _close_enough(one: Variant, other: Variant) -> bool:
	if one is Vector3 and other is Vector3:
		return ((one as Vector3) - (other as Vector3)).length() < 0.000001
	if one is Color and other is Color:
		var apart: Vector4 = Vector4(
			one.r - other.r, one.g - other.g, one.b - other.b, one.a - other.a
		)
		return apart.length() < 0.000001
	if one is float or other is float:
		return absf(float(one) - float(other)) < 0.000001
	return one == other


func _said(warnings: PackedStringArray, word: String) -> bool:
	for warning: String in warnings:
		if warning.contains(word):
			return true
	return false
