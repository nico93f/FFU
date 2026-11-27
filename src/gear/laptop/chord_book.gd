class_name ChordBook
extends RefCounted
## The named starting progressions the studio's laptop offers, five for lo-fi
## and five for house, chosen by hand (never rolled at random). Each is a
## chord a bar as degrees of the key (`Progression`) and the scale it is
## written for: chord 2 is Dm in C major and Bdim in C minor, so a
## progression only sounds as meant in its own kind of key. Choosing one
## gives the song its chords and that scale, and leaves the song's root
## alone (`StudioLaptop`).
##
## Every chord is one of its key's seven: the progression holds nothing
## else (decision 1 of docs/specs/08-easy-instruments.md). "Two cups" is the
## N5 phrase's changes cut down to the key (its E7, and its Gm9 and C13
## sharing a bar, cannot be written: see "As built by package D" there);
## "Top four" is the N5 Crank's house phrase.
##
## Data only. To add one: a line in `ENTRIES`; the laptop has ten keys for
## them, the first five lo-fi and the next five house (Q to T, Y to P).

const LOFI: StringName = &"lofi"
const HOUSE: StringName = &"house"
## What each style is called on the screen.
const STYLE_NAMES: Dictionary[StringName, String] = {LOFI: "LO-FI", HOUSE: "HOUSE"}

## Name, the lines on its key, style, scale, degrees (0 is chord 1), the
## numerals for those who read them, and a word on what it is.
const ENTRIES: Array[Array] = [
	[
		"Sunday morning",
		"SUNDAY",
		LOFI,
		"major",
		[1, 4, 0, 5],
		"ii V I vi",
		"the turnaround every lo-fi beat leans on",
	],
	[
		"Two cups",
		"TWO\nCUPS",
		LOFI,
		"major",
		[3, 2, 5, 4],
		"IV iii vi V",
		"the coffee-shop changes, kept to the key",
	],
	[
		"Late train",
		"LATE\nTRAIN",
		LOFI,
		"major",
		[3, 4, 2, 5],
		"IV V iii vi",
		"climbs, then falls to the sad chord",
	],
	[
		"Coffee rings",
		"COFFEE",
		LOFI,
		"major",
		[0, 5, 1, 4],
		"I vi ii V",
		"the old turnaround, round and round",
	],
	[
		"Night bus",
		"NIGHT\nBUS",
		LOFI,
		"minor",
		[0, 3, 6, 2],
		"i iv VII III",
		"minor, falling in fifths",
	],
	[
		"Top four",
		"TOP\nFOUR",
		HOUSE,
		"minor",
		[0, 5, 3, 6],
		"i VI iv VII",
		"minor house: four chords that climb back home",
	],
	[
		"Up all night",
		"ALL\nNIGHT",
		HOUSE,
		"minor",
		[0, 6, 5, 6],
		"i VII VI VII",
		"the minor vamp of the big rooms",
	],
	[
		"Deep end",
		"DEEP\nEND",
		HOUSE,
		"minor",
		[0, 3],
		"i iv",
		"two bars, two chords, deep",
	],
	[
		"Hands up",
		"HANDS\nUP",
		HOUSE,
		"major",
		[0, 4, 5, 3],
		"I V vi IV",
		"piano house, arms in the air",
	],
	[
		"Disco ball",
		"DISCO\nBALL",
		HOUSE,
		"dorian",
		[0, 0, 3, 3],
		"i i IV IV",
		"dorian: a minor chord, then a major one a fourth up",
	],
]


## One of them.
class Entry:
	extends RefCounted
	var name: String
	## What is printed on its key, one or two lines.
	var label: String
	var style: StringName
	var scale: String
	var chords: Progression
	var numerals: String
	var about: String


## How many there are.
static func size() -> int:
	return ENTRIES.size()


## The one at `index`, in key order.
static func entry(index: int) -> Entry:
	var row: Array = ENTRIES[clampi(index, 0, ENTRIES.size() - 1)]
	var made: Entry = Entry.new()
	made.name = row[0]
	made.label = row[1]
	made.style = row[2]
	made.scale = row[3]
	made.chords = Progression.new(row[4])
	made.numerals = row[5]
	made.about = row[6]
	return made


## The index of the entry a song has now, chords and scale alike, or -1.
static func find(chords: Progression, key: SongKey) -> int:
	for index: int in ENTRIES.size():
		var row: Array = ENTRIES[index]
		if row[3] == key.scale and PackedInt32Array(row[4]) == chords.chords:
			return index
	return -1
