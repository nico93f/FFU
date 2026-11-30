class_name SoundFamilies
extends RefCounted
## The sounds a synthesizer can take, by family (iteration 15, package D),
## as its SOUNDS page shows them: the shipped patches by the sort each file
## says (`Patch.group`: the basses, the keys, the pads...), and the player's
## own, whatever they were made from, in a family of their own, MINE.
## Within a family the common ones come first and the rare ones last, as
## `Patch.library` lists them.
##
## It reads the files when it is made and when `read` is called again (the
## SOUNDS page does as it opens and after a sound is saved): never every
## frame (`Patch.library` reads every file each time).

const MINE: String = "mine"
const OTHER: String = "other"
const RARE: String = "rare"
const UNCOMMON: String = "uncommon"
## The families in the order they are shown, by the word their files say,
## with what each is called and its colour. MINE is always there (empty
## until a sound is saved); the others only when they have a sound.
const TITLES: Dictionary[String, String] = {
	"bass": "BASS",
	"keys": "KEYS",
	"organ": "ORGANS",
	"chords": "CHORDS",
	"pad": "PADS",
	"pluck": "PLUCKS",
	"mallet": "MALLETS",
	"lead": "LEADS",
	"brass": "BRASS",
	"choir": "CHOIRS",
	OTHER: "OTHERS",
	MINE: "MINE",
}
## A hue a family, round the wheel so that neighbours differ.
const HUES: Dictionary[String, float] = {
	"bass": 0.0,
	"brass": 0.075,
	"keys": 0.12,
	"lead": 0.165,
	"pluck": 0.3,
	"pad": 0.47,
	"chords": 0.58,
	"organ": 0.72,
	"choir": 0.8,
	"mallet": 0.87,
}
## How rare sounds are marked: their colour (a common one has no mark).
const RARE_COLOR: Color = Color(1.0, 0.78, 0.25)
const UNCOMMON_COLOR: Color = Color(0.45, 0.8, 1.0)
## How a sound new to the game is marked (iteration 16, package F): NEW on
## its card, in this colour, and how many a family has on its tile.
const NEW_COLOR: Color = Color(0.62, 1.0, 0.36)
const NEW_WORD: String = "NEW"


## One family: what it is called, its colour, its sounds.
class Family:
	## `Patch.GROUPS`' word (`bass`), `OTHER` or `MINE`.
	var id: String = ""
	var title: String = ""
	var color: Color = Color.WHITE
	var sounds: Array[Patch] = []

	## How many of its sounds are rare.
	func rare() -> int:
		var count: int = 0
		for sound: Patch in sounds:
			if sound.rarity == SoundFamilies.RARE:
				count += 1
		return count

	## How many of its sounds are new to the game (marked NEW).
	func fresh() -> int:
		var count: int = 0
		for sound: Patch in sounds:
			if sound.is_new():
				count += 1
		return count


var families: Array[Family] = []
## The kind of track the sounds are for.
var kind: StringName = Track.SYNTH


func _init(for_kind: StringName = Track.SYNTH) -> void:
	kind = for_kind
	read()


## The colour of a family, by its word.
static func color_of(id: String) -> Color:
	if id == MINE:
		return Color(0.9, 0.92, 1.0)
	if not HUES.has(id):
		return Color(0.7, 0.7, 0.75)
	return Color.from_hsv(HUES[id], 0.55, 1.0)


## The colour a sound's rarity is marked in, or clear for a common one.
static func rarity_color(rarity: String) -> Color:
	match rarity:
		RARE:
			return RARE_COLOR
		UNCOMMON:
			return UNCOMMON_COLOR
	return Color.TRANSPARENT


## What a sound is marked with where it is shown, in words: NEW for one new
## to the game, then UNCOMMON or RARE (a common one of old has none).
static func marks(sound: Patch) -> PackedStringArray:
	var said: PackedStringArray = PackedStringArray()
	if sound == null:
		return said
	if sound.is_new():
		said.append(NEW_WORD)
	if sound.rarity in [RARE, UNCOMMON]:
		said.append(sound.rarity.to_upper())
	return said


## The family a sound belongs in: MINE for the player's own.
static func family_id(sound: Patch) -> String:
	if sound.is_mine():
		return MINE
	return sound.group if TITLES.has(sound.group) and sound.group != MINE else OTHER


## The sort of sound a sound is, for what it is heard playing (`SoundPhrase`):
## its group, the player's own too (they keep the family they came from).
static func sort_of(sound: Patch) -> String:
	return sound.group if TITLES.has(sound.group) else OTHER


## Every sound read from the files again, into its family.
func read() -> void:
	var by_id: Dictionary[String, Family] = {}
	for sound: Patch in Patch.library(kind):
		var id: String = family_id(sound)
		if not by_id.has(id):
			by_id[id] = _family(id)
		by_id[id].sounds.append(sound)
	if not by_id.has(MINE):
		by_id[MINE] = _family(MINE)
	families.clear()
	for id: String in TITLES:
		if by_id.has(id):
			families.append(by_id[id])


## Where the sound of that name is, as (family, place in it), or (-1, -1).
## The player's own wins over a shipped one of the same name, as
## `Patch.find` has it.
func find(sound_name: String) -> Vector2i:
	var found: Vector2i = Vector2i(-1, -1)
	for at: int in families.size():
		for index: int in families[at].sounds.size():
			if families[at].sounds[index].name == sound_name:
				if found.x < 0 or families[at].id == MINE:
					found = Vector2i(at, index)
	return found


## The sound at (family, place), or null.
func sound_at(at: Vector2i) -> Patch:
	if at.x < 0 or at.x >= families.size():
		return null
	var sounds: Array[Patch] = families[at.x].sounds
	return sounds[at.y] if at.y >= 0 and at.y < sounds.size() else null


## The family by its word, or -1.
func index_of(id: String) -> int:
	for at: int in families.size():
		if families[at].id == id:
			return at
	return -1


## How many sounds there are, every family's.
func count() -> int:
	var total: int = 0
	for family: Family in families:
		total += family.sounds.size()
	return total


func _family(id: String) -> Family:
	var made: Family = Family.new()
	made.id = id
	made.title = TITLES.get(id, id.to_upper())
	made.color = color_of(id)
	return made
