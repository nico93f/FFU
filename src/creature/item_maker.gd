class_name ItemMaker
extends RefCounted
## What an alien of a seed wears, drawn by the odds in `ItemRanges`.
##
## The dice are a stream of their own, made from the seed: nothing here
## draws from the body's dice (`CreatureMaker`), so every seed has the body
## it always had, bare or dressed, and changing these odds never changes a
## body. The same seed and the same ranges give the same items.
##
## Where an alien is decides the odds: whoever makes it hands them in
## (`ranges`). With none, the plain odds (`ItemRanges.new()`, one in five);
## the party's crowd hands in `ItemRanges.party()` (`Crowd.dress`).
##
## For pictures and trying things, the command line changes whatever odds a
## place uses:
## - `--items=all` everybody wears something; `--items=none` nobody does;
## - `--item-kind=CROWN` whatever is worn is that (one thing each);
## - `--item-finish=GLOWING` whatever is worn is finished so.
## In a screenshot run: `tools/shot.sh --arg items=all --arg item-finish=neon`.

static var _command_line: Dictionary = {}
static var _read_command_line: bool = false


static func random(seed: int, ranges: ItemRanges = null) -> Array[Item]:
	ranges = _as_the_command_line_says(ranges if ranges != null else ItemRanges.new())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Its own stream: another multiplier and offset than the body's.
	rng.seed = seed * 2246822519 + 3266489917
	var worn: Array[Item] = []
	if rng.randf() >= ranges.wear_chance:
		return worn
	var count: int = _pick(rng, ranges.how_many)
	var taken: Array[Item.Slot] = []
	for index: int in count:
		# A slot that is taken is drawn again, a few times: two hats are for
		# the lab, not for the maker.
		var kind: Item.Kind = Item.Kind.NONE
		for attempt: int in 6:
			var drawn: Item.Kind = _weighted(rng, ranges.kinds)
			if not taken.has(Item.SLOTS[drawn - 1]):
				kind = drawn
				break
		if kind == Item.Kind.NONE:
			continue
		taken.append(Item.SLOTS[kind - 1])
		worn.append(_dress(kind, ranges, rng))
	return worn


## One item of a kind, finished so, in colours the odds would give it for
## that finish: for the line-up, the lab and the sandbox, which choose the
## item and the finish themselves.
static func make(
	kind: Item.Kind, finish: Item.Finish, seed: int = 0, ranges: ItemRanges = null
) -> Item:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed * 2246822519 + 3266489917
	return _dress(kind, ranges if ranges != null else ItemRanges.new(), rng, finish)


static func _dress(
	kind: Item.Kind, ranges: ItemRanges, rng: RandomNumberGenerator, given: int = -1
) -> Item:
	var item: Item = Item.new()
	item.kind = kind
	item.finish = _weighted(rng, ranges.finishes)
	if given >= 0:
		item.finish = given as Item.Finish
	var own: Array = ranges.colours.get(kind, ranges.plain)
	var other: Array = ranges.seconds.get(kind, ranges.plain)
	item.colour = _pick(rng, own)
	item.second = _pick(rng, other)
	# A second colour the same as the first shows nothing: the next one.
	if item.second.is_equal_approx(item.colour):
		item.second = other[(other.find(item.second) + 1) % other.size()]
	item.pattern = _pick(rng, ranges.patterns)
	match item.finish:
		Item.Finish.METALLIC:
			item.colour = _pick(rng, ranges.metals)
		Item.Finish.SHINY:
			item.colour = _pick(rng, ranges.pearls)
		Item.Finish.GLOWING:
			item.colour = _pick(rng, ranges.glows)
		Item.Finish.NEON:
			var pair: PackedColorArray = _pick(rng, ranges.neon_pairs)
			item.colour = pair[0]
			item.second = pair[1]
		Item.Finish.LIGHTS:
			item.colour = _pick(rng, ranges.bulb_backs)
	item.size = rng.randf_range(ranges.size.x, ranges.size.y)
	if rng.randf() < ranges.silly_chance:
		var silly: Vector2 = ranges.too_small if rng.randf() < 0.5 else ranges.too_big
		item.size = rng.randf_range(silly.x, silly.y)
	return item


## These odds as they are, or a copy changed by `--items=`, `--item-kind=`
## and `--item-finish=` if the command line gives any.
static func _as_the_command_line_says(ranges: ItemRanges) -> ItemRanges:
	if not _read_command_line:
		_read_command_line = true
		_command_line = _read_from(OS.get_cmdline_user_args())
	if _command_line.is_empty():
		return ranges
	var changed: ItemRanges = ranges.copy()
	for field: String in _command_line:
		changed.set(field, _command_line[field])
	return changed


## What `--items=`, `--item-kind=` and `--item-finish=` change, by field of
## `ItemRanges`.
static func _read_from(args: PackedStringArray) -> Dictionary:
	var fields: Dictionary = {}
	for arg: String in args:
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=")
		if pieces.size() < 2:
			continue
		var value: String = pieces[1].to_upper()
		match pieces[0]:
			"items":
				fields["wear_chance"] = 0.0 if value == "NONE" else 1.0
			"item-kind":
				if Item.Kind.has(value):
					var only: Dictionary[Item.Kind, float] = {Item.Kind[value]: 1.0}
					fields["kinds"] = only
					var one: Array[int] = [1]
					fields["how_many"] = one
			"item-finish":
				if Item.Finish.has(value):
					var only: Dictionary[Item.Finish, float] = {Item.Finish[value]: 1.0}
					fields["finishes"] = only
	return fields


static func _weighted(rng: RandomNumberGenerator, odds: Dictionary) -> Variant:
	var total: float = 0.0
	for key: Variant in odds:
		total += float(odds[key])
	var roll: float = rng.randf() * total
	var last: Variant = null
	for key: Variant in odds:
		last = key
		roll -= float(odds[key])
		if roll < 0.0:
			return key
	return last


static func _pick(rng: RandomNumberGenerator, bag: Array) -> Variant:
	return bag[rng.randi_range(0, bag.size() - 1)]
