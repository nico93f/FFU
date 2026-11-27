class_name SongShapes
extends RefCounted
## FROM A LOOP: how the studio laptop turns one loop into a whole song of
## about two minutes, in the shape songs of a genre have, by mutes and
## changes over time only (no new notes). One recipe a genre, after the
## "From a loop" sections of `factory/categories/<genre>/knowledge.md`
## (package F0 of iteration 7), in bars.
##
## A recipe is its sections in order. Each is a name, a length in bars, the
## stretches of bars on which tracks are muted, and stretches on the
## laptop's lanes (`SectionLanes`); or `"again"`, the name of a section
## before it, played once more (the same section: change one, both change).
##
## Where F0's recipe moves something a section cannot (the slowdown, which
## holds the song's own clock; the echo's repeats), it is given a lane that
## can: the echo thrown, LOWS coming in.
##
## Data, and the genre a song is likely to be in (`guess`).

## The genres, in the order the page offers them.
const LOFI: StringName = &"lofi"
const BOOM_BAP: StringName = &"boom_bap"
const DUB: StringName = &"dub"
const HOUSE: StringName = &"house"
const TECHNO: StringName = &"techno"
const SYNTHWAVE: StringName = &"synthwave"
const DRUM_AND_BASS: StringName = &"drum_and_bass"
const GENRES: Array[StringName] = [LOFI, BOOM_BAP, DUB, HOUSE, TECHNO, SYNTHWAVE, DRUM_AND_BASS]
const LABELS: Dictionary[StringName, String] = {
	LOFI: "LO-FI",
	BOOM_BAP: "BOOM BAP",
	DUB: "DUB",
	HOUSE: "HOUSE",
	TECHNO: "TECHNO",
	SYNTHWAVE: "SYNTHWAVE",
	DRUM_AND_BASS: "DRUM AND BASS",
}
## Words in a song's name that say its genre, first match wins.
const NAME_WORDS: Array[Array] = [
	["drum and bass", DRUM_AND_BASS],
	["dnb", DRUM_AND_BASS],
	["jungle", DRUM_AND_BASS],
	["boom", BOOM_BAP],
	["synth", SYNTHWAVE],
	["techno", TECHNO],
	["house", HOUSE],
	["dub", DUB],
	["lo-fi", LOFI],
	["lofi", LOFI],
]
## Otherwise by the tempo: the genre of the first band the tempo is under.
const TEMPO_BANDS: Array[Array] = [
	[84.0, LOFI], [96.0, BOOM_BAP], [117.0, SYNTHWAVE], [127.0, HOUSE], [150.0, TECHNO]
]

## Groups of tracks a recipe names, by the engine's track ids.
const GROUPS: Dictionary[String, Array] = {
	"drums": [&"kick", &"snare", &"clap", &"hat", &"open_hat", &"tom", &"perc", &"cymbal"],
	"hats": [&"hat", &"open_hat"],
	"kick": [&"kick"],
	"snare": [&"snare"],
	"clap": [&"clap"],
	"tom": [&"tom"],
	"perc": [&"perc"],
	"cymbal": [&"cymbal"],
	"bass": [&"bass"],
	"keys": [&"keys"],
	"lead": [&"lead"],
}

const F: int = SectionLanes.FILTER
const L: int = SectionLanes.LOWS
const H: int = SectionLanes.HIGHS
const E: int = SectionLanes.ECHO
const UP: int = SectionLanes.UP
const DOWN: int = SectionLanes.DOWN
const HOLD: int = SectionLanes.HOLD
const BEAT: int = SectionLanes.BEAT

## The recipes. A mute is [from bar, to bar (not counted), "mute" or "only",
## the groups]: "mute" mutes those, "only" mutes everything else. A lane is
## [lane, from, to, shape] (`SectionLanes`: the filter OPENS on UP).
const RECIPES: Dictionary[StringName, Array] = {
	LOFI:
	[
		{
			"name": "INTRO",
			"bars": 4,
			"mutes": [[0, 4, "only", ["keys"]]],
			"lanes": [[L, 0, 4, DOWN]]
		},
		{"name": "VERSE", "bars": 8, "mutes": [[0, 8, "mute", ["lead"]]]},
		{"name": "CHORUS", "bars": 8},
		{
			"name": "BREAK",
			"bars": 4,
			"mutes": [[0, 4, "mute", ["drums", "bass"]]],
			"lanes": [[E, 3.75, 4, BEAT]]
		},
		{"again": "CHORUS"},
		{
			"name": "THIN",
			"bars": 8,
			"mutes": [[0, 4, "mute", ["kick", "bass"]], [4, 8, "mute", ["lead"]]],
			"lanes": [[H, 0, 4, DOWN]]
		},
		{
			"name": "OUTRO",
			"bars": 8,
			"mutes": [[4, 6, "mute", ["drums"]], [6, 8, "only", ["keys"]]],
			"lanes": [[L, 4, 8, UP]]
		},
	],
	BOOM_BAP:
	[
		{
			"name": "INTRO",
			"bars": 4,
			"mutes": [[0, 4, "only", ["keys"]]],
			"lanes": [[H, 0, 4, HOLD]]
		},
		{
			"name": "VERSE",
			"bars": 16,
			"mutes": [[0, 16, "mute", ["lead"]], [15, 16, "mute", ["drums", "bass"]]]
		},
		{"name": "HOOK", "bars": 8},
		{
			"name": "VERSE 2",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["lead"]], [7, 8, "mute", ["drums", "bass"]]]
		},
		{"again": "HOOK"},
		{
			"name": "OUTRO",
			"bars": 4,
			"mutes": [[2, 4, "mute", ["drums"]]],
			"lanes": [[H, 0, 4, UP]]
		},
	],
	DUB:
	[
		{
			"name": "INTRO",
			"bars": 4,
			"mutes": [[0, 2, "only", ["drums"]], [2, 4, "only", ["drums", "keys"]]],
			"lanes": [[E, 3.75, 4, BEAT]]
		},
		{"name": "RIDDIM", "bars": 8, "mutes": [[0, 8, "mute", ["lead"]]]},
		{"name": "MELODY", "bars": 8, "lanes": [[E, 7.75, 8, BEAT]]},
		{
			"name": "DUB",
			"bars": 8,
			"mutes":
			[
				[0, 2, "only", ["drums", "bass"]],
				[2, 4, "only", ["bass", "snare", "perc"]],
				[4, 6, "mute", ["bass"]]
			],
			"lanes": [[E, 1.75, 2, BEAT], [E, 5.75, 6, BEAT]]
		},
		{"again": "MELODY"},
		{
			"name": "OUTRO",
			"bars": 4,
			"mutes": [[0, 2, "only", ["drums", "bass"]], [2, 4, "only", []]],
			"lanes": [[E, 1, 4, HOLD]]
		},
	],
	HOUSE:
	[
		{
			"name": "INTRO",
			"bars": 16,
			"mutes": [[0, 8, "only", ["kick", "hats"]], [8, 16, "only", ["drums"]]]
		},
		{"name": "BUILD", "bars": 8, "mutes": [[0, 8, "mute", ["lead"]]], "lanes": [[F, 0, 8, UP]]},
		{"name": "DROP", "bars": 16},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["kick", "clap", "bass"]]],
			"lanes": [[L, 0, 6, UP], [L, 6, 8, DOWN]]
		},
		{"again": "DROP"},
		{
			"name": "OUTRO",
			"bars": 8,
			"mutes": [[0, 4, "only", ["drums", "bass"]], [4, 8, "only", ["kick", "hats"]]]
		},
	],
	TECHNO:
	[
		{
			"name": "INTRO",
			"bars": 16,
			"mutes":
			[[0, 8, "only", ["kick", "hats"]], [8, 16, "only", ["drums"]], [8, 15, "mute", ["tom"]]]
		},
		{"name": "GROOVE", "bars": 16, "mutes": [[0, 16, "mute", ["keys", "lead"]]]},
		{"name": "BUILD", "bars": 16, "lanes": [[F, 0, 16, UP]]},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["kick", "bass"]]],
			"lanes": [[E, 7.75, 8, BEAT]]
		},
		{"name": "DROP", "bars": 16},
		{
			"name": "OUTRO",
			"bars": 8,
			"mutes": [[0, 4, "only", ["drums"]], [4, 8, "only", ["kick", "hats"]]]
		},
	],
	SYNTHWAVE:
	[
		{
			"name": "INTRO",
			"bars": 8,
			"mutes":
			[
				[0, 8, "mute", ["kick", "snare", "clap", "perc", "cymbal", "bass"]],
				[0, 4, "mute", ["hats"]],
				[0, 7, "mute", ["tom"]]
			],
			"lanes": [[L, 0, 8, DOWN]]
		},
		{
			"name": "VERSE",
			"bars": 16,
			"mutes":
			[[0, 8, "mute", ["lead"]], [0, 16, "mute", ["cymbal"]], [0, 15, "mute", ["tom"]]]
		},
		{
			"name": "CHORUS",
			"bars": 16,
			"mutes":
			[
				[1, 8, "mute", ["cymbal"]],
				[9, 16, "mute", ["cymbal"]],
				[0, 7, "mute", ["tom"]],
				[8, 15, "mute", ["tom"]]
			]
		},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["drums", "bass"]]],
			"lanes": [[L, 0, 4, UP], [L, 4, 8, DOWN]]
		},
		{"again": "CHORUS"},
		{
			"name": "OUTRO",
			"bars": 8,
			"mutes":
			[[2, 8, "mute", ["drums"]], [4, 8, "mute", ["bass"]], [7, 8, "mute", ["lead"]]],
			"lanes": [[L, 2, 8, UP]]
		},
	],
	DRUM_AND_BASS:
	[
		{
			"name": "INTRO",
			"bars": 16,
			"mutes":
			[
				[0, 8, "mute", ["drums", "bass"]],
				[8, 15, "mute", ["kick", "bass"]],
				[15, 16, "only", ["keys"]]
			],
			"lanes": [[H, 8, 15, UP]]
		},
		{"name": "DROP", "bars": 32, "mutes": [[16, 24, "mute", ["lead"]]]},
		{
			"name": "BREAK",
			"bars": 16,
			"mutes": [[0, 16, "mute", ["drums", "bass"]]],
			"lanes": [[H, 12, 16, UP]]
		},
		{"again": "DROP"},
		{
			"name": "OUTRO",
			"bars": 16,
			"mutes": [[0, 8, "only", ["drums", "bass"]], [8, 16, "only", ["drums"]]]
		},
	],
}
## Drum and bass's break brings the hats back for its last four bars.
const UNMUTES: Dictionary[StringName, Array] = {DRUM_AND_BASS: [["BREAK", 12, 16, ["hats"]]]}


## One section of a song made from a loop: what `ArrangePage.from_a_loop`
## builds.
class Part:
	var name: String = ""
	var bars: int = 8
	## A bit for each bar muted, by track (as `Section.mutes`).
	var mutes: PackedInt64Array = PackedInt64Array()
	var spans: Array[SectionLanes.Span] = []
	## Whether it is a section before it played again (`name` is that one's).
	var again: bool = false


## The genre a song is likely to be in: by a word in its name, or else by its
## tempo.
static func guess(song: Song) -> StringName:
	var named: String = song.name.to_lower()
	for pair: Array in NAME_WORDS:
		if named.contains(pair[0]):
			return pair[1]
	for band: Array in TEMPO_BANDS:
		if song.tempo < band[0]:
			return band[1]
	return DRUM_AND_BASS


static func label(genre: StringName) -> String:
	return LABELS.get(genre, "")


## The genre after (or before, with -1) `genre` on the page.
static func next(genre: StringName, by: int = 1) -> StringName:
	return GENRES[posmod(GENRES.find(genre) + by, GENRES.size())]


## How long a song made from a loop in `genre` is, in bars.
static func bars_of(genre: StringName) -> int:
	var total: int = 0
	var lengths: Dictionary[String, int] = {}
	for item: Dictionary in RECIPES[genre]:
		if item.has("again"):
			total += lengths[item["again"]]
		else:
			lengths[item["name"]] = item["bars"]
			total += item["bars"]
	return total


## A genre's recipe for `song`'s tracks: its parts in the order they play.
static func parts(genre: StringName, song: Song) -> Array[Part]:
	var made: Array[Part] = []
	for item: Dictionary in RECIPES[genre]:
		var part: Part = Part.new()
		if item.has("again"):
			part.name = item["again"]
			part.again = true
			made.append(part)
			continue
		part.name = item["name"]
		part.bars = item["bars"]
		part.mutes.resize(song.tracks.size())
		for rule: Array in item.get("mutes", []):
			_mute(part, song, rule)
		for unmute: Array in UNMUTES.get(genre, []):
			if unmute[0] == part.name:
				_unmute(part, song, unmute[1], unmute[2], unmute[3])
		for lane: Array in item.get("lanes", []):
			part.spans.append(SectionLanes.Span.new(lane[0], lane[1], lane[2], lane[3]))
		made.append(part)
	return made


## The tracks of a few groups, as indices.
static func tracks_of(song: Song, groups: Array) -> Array[int]:
	var found: Array[int] = []
	for group: String in groups:
		for id: StringName in GROUPS[group]:
			var index: int = song.track_index(id)
			if index >= 0 and not found.has(index):
				found.append(index)
	return found


static func _mute(part: Part, song: Song, rule: Array) -> void:
	var named: Array[int] = tracks_of(song, rule[3])
	var muted: Array[int] = []
	# The first set: the stage's second instruments play nothing in a song
	# made from a loop.
	for track: int in song.set_tracks(0):
		if (track in named) == (rule[2] == "mute"):
			muted.append(track)
	for track: int in muted:
		for bar: int in range(rule[0], rule[1]):
			part.mutes[track] = part.mutes[track] | (1 << bar)


static func _unmute(part: Part, song: Song, from_bar: int, to_bar: int, groups: Array) -> void:
	for track: int in tracks_of(song, groups):
		for bar: int in range(from_bar, to_bar):
			part.mutes[track] = part.mutes[track] & ~(1 << bar)
