extends TestCase
## What creatures wear (`Item`, `ItemMaker`, `ItemFit`; cosmetics package
## P1): a seed keeps its looks, items come by the odds, every item fits every
## kind of body, a saved alien keeps its items, a far alien carries the same
## ones, and the player can wear one.

const MAIN: PackedScene = preload("res://src/main.tscn")
const FINGERPRINTS: String = "res://tests/data/kit_items.txt"
## `RECORD_ITEMS=1 tools/test.sh --only items --test every_seed_wears` writes
## the fingerprints again: only when what seeds wear is meant to change.
const RECORD: String = "RECORD_ITEMS"
const SEEDS: int = 400
const ODDS_SEEDS: int = 6000
const FRAME: float = 1.0 / 60.0

var _main: Node3D


## Each seed: what it wears by the plain odds, and at the party.
func test_every_seed_wears_what_it_wore_when_items_came_in() -> void:
	var lines: PackedStringArray = PackedStringArray()
	var party: ItemRanges = ItemRanges.party()
	for seed: int in range(SEEDS) + [4242, 99991, 123456, 777777, 1000003]:
		lines.append("%d %s %s" % [seed, _fingerprint(seed), _fingerprint(seed, party)])
	if OS.get_environment(RECORD) == "1":
		var file: FileAccess = FileAccess.open(FINGERPRINTS, FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
		check(true, "recorded")
		return
	var text: String = FileAccess.get_file_as_string(FINGERPRINTS)
	check(not text.is_empty(), "the fingerprints are there")
	var kept: PackedStringArray = text.strip_edges().split("\n")
	eq(kept.size(), lines.size(), "one for every seed")
	for index: int in mini(kept.size(), lines.size()):
		if kept[index] != lines[index]:
			check(false, "seed %s wears something else" % kept[index].split(" ")[0])


func test_a_bare_seed_is_the_creature_it_always_was() -> void:
	# The body comes first and its dice are its own: whatever the items are,
	# a seed's body is the same (the kit's fingerprints, `kit_seeds.txt`,
	# hold that for 405 seeds; here the dressed and the bare agree).
	var dressed: int = 0
	for seed: int in 300:
		var recipe: CreatureRecipe = CreatureMaker.random(seed)
		var data: Dictionary = recipe.to_dict()
		var wears: bool = not Item.worn_of(recipe.worn).is_empty()
		check(data.has("worn") == wears, "worn only if any")
		if data.has("worn"):
			dressed += 1
		data.erase("worn")
		var bare: CreatureRecipe = CreatureMaker.random(seed)
		bare.worn.clear()
		if data != bare.to_dict():
			check(false, "seed %d: its body changed with what it wears" % seed)
	check(dressed > 30 and dressed < 90, "some of them wear something (%d of 300)" % dressed)


func test_items_come_by_the_odds() -> void:
	var wearing: int = 0
	var items: int = 0
	var rare: int = 0
	var glowing_or_more: int = 0
	var kinds: Dictionary = {}
	var finishes: Dictionary = {}
	var doubled: int = 0
	for seed: int in ODDS_SEEDS:
		var worn: Array[Item] = ItemMaker.random(seed)
		if worn.is_empty():
			continue
		wearing += 1
		var slots: Dictionary = {}
		for item: Item in worn:
			items += 1
			kinds[item.kind] = true
			finishes[item.finish] = true
			if item.finish >= Item.Finish.SHINY:
				rare += 1
			if item.finish >= Item.Finish.GLOWING:
				glowing_or_more += 1
			if slots.has(item.slot()):
				doubled += 1
			slots[item.slot()] = true
			check(
				item.size >= Item.SIZE_LIMITS.x and item.size <= Item.SIZE_LIMITS.y,
				"a size inside its limits"
			)
	var share: float = wearing / float(ODDS_SEEDS)
	check(share > 0.18 and share < 0.22, "about one in five wears something (%.3f)" % share)
	var per_hundred: float = rare * 100.0 / ODDS_SEEDS
	check(
		per_hundred > 0.6 and per_hundred < 1.5,
		"a rare finish about once in a crowd of a hundred (%.2f)" % per_hundred
	)
	check(
		glowing_or_more < rare,
		"glowing and better rarer still (%d of %d)" % [glowing_or_more, rare]
	)
	eq(kinds.size(), Item.Kind.size() - 1, "every item turns up")
	eq(finishes.size(), Item.Finish.size(), "and every finish")
	eq(doubled, 0, "the maker never puts two things in one place")
	check(items > wearing, "now and then more than one thing (%d on %d)" % [items, wearing])


func test_at_the_party_nearly_everybody_is_dressed() -> void:
	var party: ItemRanges = ItemRanges.party()
	var wearing: int = 0
	var items: int = 0
	var rare: int = 0
	var several: int = 0
	var doubled: int = 0
	for seed: int in ODDS_SEEDS:
		var worn: Array[Item] = ItemMaker.random(seed, party)
		if worn.is_empty():
			continue
		wearing += 1
		items += worn.size()
		several += 1 if worn.size() >= 2 else 0
		var slots: Dictionary = {}
		for item: Item in worn:
			rare += 1 if item.finish >= Item.Finish.SHINY else 0
			doubled += 1 if slots.has(item.slot()) else 0
			slots[item.slot()] = true
	var share: float = wearing / float(ODDS_SEEDS)
	check(share > 0.88 and share < 0.92, "nine in ten are dressed (%.3f)" % share)
	var each: float = items / float(wearing)
	check(each > 1.9 and each < 2.4, "in two things or so each (%.2f)" % each)
	check(several > wearing * 0.65, "most in two or more (%d of %d)" % [several, wearing])
	eq(doubled, 0, "never two in one place")
	var per_item: float = rare / float(items)
	check(per_item > 0.03 and per_item < 0.05, "a rare finish as rare per thing (%.3f)" % per_item)
	# And the room's crowd, and whoever drops in, are dressed so.
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	var crowd: Crowd = _main.room.crowd
	var dressed: int = 0
	for alien: Alien in crowd.aliens:
		dressed += 0 if Item.worn_of(alien.recipe.worn).is_empty() else 1
	check(
		dressed >= crowd.aliens.size() * 0.75,
		"most of the party's guests wear something (%d of %d)" % [dressed, crowd.aliens.size()]
	)
	var guest: Alien = crowd.invite(Vector3(0.0, 2.0, 4.0))
	var expected: Array[Item] = ItemMaker.random(guest.recipe.seed, party)
	eq(guest.recipe.worn.size(), expected.size(), "a guest dropped in is dressed for the party")
	_main.free()
	_main = null
	var elsewhere: Alien = Alien.new(3)
	eq(elsewhere.recipe.worn.size(), ItemMaker.random(3).size(), "elsewhere, the plain odds")
	elsewhere.free()


func test_every_item_fits_every_kind_of_body() -> void:
	# Bodies of every kind: eyes in a row, stacked, in a ring, on stalks; with
	# and without antennae, horns, ears, noses, trunks; one blob or four.
	var tried: int = 0
	for seed: int in 60:
		for kind: int in range(1, Item.Kind.size()):
			var recipe: CreatureRecipe = CreatureMaker.random(seed)
			var item: Item = ItemMaker.make(kind, (seed + kind) % Item.Finish.size(), seed)
			recipe.worn = [item]
			var creature: Creature = Creature.new(recipe)
			creature.self_driven = false
			add_child(creature)
			var worn: Array[GeometryInstance3D] = _worn_parts(creature)
			if worn.is_empty():
				check(false, "seed %d: %s put nothing on" % [seed, item.describe()])
			for frame: int in 3:
				creature.position.z -= 0.05
				creature.advance(FRAME)
			var top: float = recipe.height() + recipe.segments[-1].size.x * 2.5 + 0.8
			for part: GeometryInstance3D in worn:
				var at: Vector3 = creature.to_local(part.global_position)
				if (
					not at.is_finite()
					or at.y > top
					or at.y < -0.1
					or Vector2(at.x, at.z).length() > 1.6
				):
					check(false, "seed %d: %s has a part at %s" % [seed, item.describe(), at])
			creature.free()
			tried += 1
	check(tried == 60 * (Item.Kind.size() - 1), "tried them all (%d)" % tried)


func test_a_second_hat_sits_on_the_first() -> void:
	var black: Color = Color(0.1, 0.1, 0.1)
	var gold: Color = Color(1.0, 0.8, 0.2)
	var recipe: CreatureRecipe = CreatureMaker.random(30)
	recipe.worn = [
		Item.of(Item.Kind.TOP_HAT, Item.Finish.SOLID, black, black),
		Item.of(Item.Kind.CROWN, Item.Finish.SOLID, gold, gold),
	]
	var creature: Creature = Creature.new(recipe)
	add_child(creature)
	var hat_top: float = -INF
	var crown_low: float = INF
	for part: GeometryInstance3D in _worn_parts(creature):
		var y: float = creature.to_local(part.global_position).y
		if part.get_instance_shader_parameter(CreatureParts.TINT) == black:
			hat_top = maxf(hat_top, y)
		else:
			crown_low = minf(crown_low, y)
	check(hat_top > recipe.height(), "the top hat, put on first, sits on the head")
	check(crown_low > hat_top, "and the crown on top of it (%.2f over %.2f)" % [crown_low, hat_top])
	creature.free()


func test_a_saved_alien_keeps_its_items() -> void:
	var recipe: CreatureRecipe = CreatureMaker.random(7)
	recipe.worn = [
		Item.of(Item.Kind.SHADES, Item.Finish.NEON, Color(1.0, 0.1, 0.6), Color(0.1, 0.8, 1.0)),
		Item.of(
			Item.Kind.TOP_HAT,
			Item.Finish.PATTERN,
			Color(0.1, 0.1, 0.1),
			Color(1.0, 0.8, 0.2),
			Item.Pattern.LEOPARD,
			1.7
		),
	]
	var design: AlienDesign = AlienDesign.from_parts(recipe, DanceStyle.random(7))
	var text: String = JSON.stringify(design.to_file())
	var back: AlienDesign = AlienDesign.from_file(JSON.parse_string(text))
	eq(back.warnings, PackedStringArray(), "read back with nothing to say")
	var worn: Array[Item] = Item.worn_of(back.recipe().worn)
	eq(worn.size(), 2, "both things it wore")
	eq(worn[0].kind, Item.Kind.SHADES, "the shades")
	eq(worn[0].finish, Item.Finish.NEON, "in neon")
	eq(worn[1].pattern, Item.Pattern.LEOPARD, "a leopard top hat")
	near(worn[1].size, 1.7, 0.001, "too big, as it was")
	var second: Color = worn[0].second
	check(
		absf(second.g - 0.8) < 0.003 and absf(second.b - 1.0) < 0.003,
		"its colours, to a file's step"
	)
	var again: CreatureRecipe = CreatureRecipe.from_dict(recipe.to_dict())
	eq(again.to_dict(), recipe.to_dict(), "and a recipe's dictionary keeps them")
	# A file from before there were items loads bare, and says so.
	var old: Dictionary = design.to_file()
	for key: String in (old["body"] as Dictionary).keys():
		if key.begins_with("item_"):
			(old["body"] as Dictionary).erase(key)
	var bare: AlienDesign = AlienDesign.from_file(old)
	check(Item.worn_of(bare.recipe().worn).is_empty(), "an older alien wears nothing")


func test_a_far_alien_carries_the_same_items() -> void:
	var recipe_seed: int = 7
	var alien: Alien = Alien.new(recipe_seed)
	alien.recipe.worn = [
		Item.of(Item.Kind.HALO, Item.Finish.GLOWING),
		Item.of(Item.Kind.PROPELLER_CAP, Item.Finish.LIGHTS),
		Item.of(Item.Kind.BOPPERS, Item.Finish.NEON),
	]
	alien.built = false
	alien.built = true
	var worn: Array[GeometryInstance3D] = _worn_parts(alien)
	var far: FarAlien = FarAlien.read(alien)
	check(far.fits, "the card can dance it")
	var carried: int = 0
	var spinning: int = 0
	var rings: int = 0
	var vec4s: int = FarAlien.PART_VEC4
	for part: int in far.kinds.size():
		var colour_a: float = far.parts[(part * vec4s + 3) * 4 + 3]
		var split: float = far.parts[(part * vec4s + 4) * 4 + 1]
		var kind: int = far.kinds[part]
		if kind == FarAlien.Kind.NOODLE and colour_a >= 16.0:
			carried += 1
		elif kind != FarAlien.Kind.NOODLE and kind != FarAlien.Kind.EYE and split <= -2.0:
			carried += 1
			var code: float = -split - 2.0
			if floori(code / 64.0) - 8 != 0:
				spinning += 1
		if kind == FarAlien.Kind.RING:
			rings += 1
	eq(carried, worn.size(), "every worn part has a place on the card, finish and all")
	eq(spinning, 1, "the propeller turns there too")
	eq(rings, 1, "the halo is drawn as a ring")
	alien.free()


func test_in_the_party_far_and_near_aliens_wear_the_same() -> void:
	# A crowd bigger than the near ones, in the real game: an alien that goes
	# far keeps its place on the card with its items, and built again it has
	# them on.
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	var crowd: Crowd = _main.room.crowd
	crowd.populate(200, 3)
	await get_tree().process_frame
	for frame: int in 60:
		await get_tree().physics_frame
	var dressed_far: Alien = null
	for alien: Alien in crowd.aliens:
		if not alien.built and not Item.worn_of(alien.recipe.worn).is_empty():
			dressed_far = alien
			break
	check(dressed_far != null, "a far alien wears something")
	if dressed_far != null:
		check(crowd.split.far.has(dressed_far), "it has a place on the card")
		crowd.split.near(dressed_far)
		check(dressed_far.built, "made near")
		check(not _worn_parts(dressed_far).is_empty(), "built, it has its items on")
	_main.free()
	_main = null


func test_the_player_can_wear_something() -> void:
	PlayerBody.wearing = [ItemMaker.make(Item.Kind.PARTY_HAT, Item.Finish.GLOWING, 1)]
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	var body: Creature = _main.player.body
	eq(Item.worn_of(body.recipe.worn).size(), 1, "the player's body wears it")
	var parts: Array[GeometryInstance3D] = _worn_parts(body)
	check(not parts.is_empty(), "and it is on")
	var glowing: bool = true
	for part: GeometryInstance3D in parts:
		var look: float = part.get_instance_shader_parameter(CreatureParts.FINISH)
		glowing = glowing and roundi(look) == Item.Finish.GLOWING + 1
	check(glowing, "glowing")
	PlayerBody.wearing = []
	_main.free()
	_main = null
	var plain: PlayerBody = PlayerBody.new()
	check(Item.worn_of(plain.recipe.worn).is_empty(), "and by default wears nothing")
	plain.free()


func test_what_is_worn_moves_with_the_song() -> void:
	var clock: DanceClock = DanceClock.now()
	var before: float = clock.whirl
	clock.tick(0.1)
	clock.tick(0.1)
	check(clock.whirl > before, "the whirl turns, frame by frame")
	var seen: Variant = RenderingServer.global_shader_parameter_get(DanceClock.WEAR_CLOCK)
	if seen is Vector4:
		near((seen as Vector4).w, clock.whirl, 0.001, "and the shaders are told")
	else:
		check(true, "headless, the shader globals are not kept to read back")


## The parts of what a creature wears: those with a finish.
func _worn_parts(creature: Creature) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	for node: Node in creature.find_children("*", "GeometryInstance3D", true, false):
		var part: GeometryInstance3D = node as GeometryInstance3D
		var look: Variant = part.get_instance_shader_parameter(CreatureParts.FINISH)
		if look != null and float(look) > 0.5:
			found.append(part)
	return found


func _fingerprint(seed: int, ranges: ItemRanges = null) -> String:
	var worn: Array = []
	for item: Item in Item.worn_of(ItemMaker.random(seed, ranges)):
		worn.append(item.to_dict())
	return var_to_str(worn).md5_text()
