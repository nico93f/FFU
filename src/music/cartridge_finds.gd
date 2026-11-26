class_name CartridgeFinds
extends RefCounted
## Picks found cartridges to drop in the room, so that what turns up plays
## well together: all of one genre, a spread of kinds (a drum loop, a bass
## line, chords, something on top, and round again), and every melodic part
## written over the same chords. A part with no `changes` fits over anything
## in its genre; drum loops have none.

## The order the kinds come out in, over and over.
const ORDER: Array[StringName] = [Cartridge.DRUMS, Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]


## Up to `count` cartridges from `from` (usually `Cartridge.found()`, read
## once by the caller), of `genre` or of one chosen at random. A kind comes
## round again only once every kind has had its turn, and a cartridge only
## once every other one of its kind that fits has come out. Fewer if nothing
## fits.
static func pick(
	from: Array[Cartridge], count: int, rng: RandomNumberGenerator, genre: String = ""
) -> Array[Cartridge]:
	var picked: Array[Cartridge] = []
	var chosen: String = genre if not genre.is_empty() else _genre(from, rng)
	var pool: Array[Cartridge] = []
	for cartridge: Cartridge in from:
		if cartridge.genre == chosen:
			pool.append(cartridge)
	var changes: String = _changes(pool, rng)
	var by_kind: Dictionary[StringName, Array] = {}
	for kind: StringName in ORDER:
		by_kind[kind] = []
	var turn: int = 0
	var dry: int = 0
	while picked.size() < count and dry < ORDER.size():
		var kind: StringName = ORDER[turn % ORDER.size()]
		turn += 1
		if by_kind[kind].is_empty():
			by_kind[kind] = _shuffled(_fitting(pool, kind, changes), rng)
		if by_kind[kind].is_empty():
			dry += 1
			continue
		dry = 0
		picked.append(by_kind[kind].pop_back())
	return picked


## The genres in a list, each as often as it has cartridges, so that a
## genre with more turns up more often.
static func _genre(from: Array[Cartridge], rng: RandomNumberGenerator) -> String:
	if from.is_empty():
		return ""
	return from[rng.randi_range(0, from.size() - 1)].genre


## The chords the melodic parts will share: those of a melodic cartridge
## chosen at random, so that changes more is written over come up more.
static func _changes(pool: Array[Cartridge], rng: RandomNumberGenerator) -> String:
	var written: PackedStringArray = PackedStringArray()
	for cartridge: Cartridge in pool:
		if not cartridge.is_drums() and not cartridge.changes.is_empty():
			written.append(cartridge.changes)
	return "" if written.is_empty() else written[rng.randi_range(0, written.size() - 1)]


static func _fitting(pool: Array[Cartridge], kind: StringName, changes: String) -> Array:
	var found: Array = []
	for cartridge: Cartridge in pool:
		var free: bool = cartridge.changes.is_empty() or cartridge.changes == changes
		if cartridge.kind == kind and free:
			found.append(cartridge)
	return found


static func _shuffled(items: Array, rng: RandomNumberGenerator) -> Array:
	var mixed: Array = items.duplicate()
	for index: int in range(mixed.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var held: Variant = mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed
