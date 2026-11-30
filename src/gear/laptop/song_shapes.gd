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
## Since iteration 14's package C a recipe also says what a producer says
## once (`Section.only`, `Section.beats`): the crash only on the first bar
## of a section (of every 16, or 8), a fill only on the last (of every 8 or
## 16), for the tracks of the loop that are a crash or a fill (`CRASH`,
## `FILLS`, worked out from the loop's notes); a riser over the last bars
## before a drop (the RISER lane); a beat of silence before it, or the kick
## out for one beat at the end of a phrase.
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

## Groups of tracks a recipe names, by the first set's track ids: a track of
## another set the song uses is in its twin's group (SYNTH 4's `keys_3` is
## shaped as the keys: iteration 15, package D2).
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

## Groups a recipe names that are worked out from the loop: the cymbal when
## it is a crash (a hit or two, all in its pattern's first bar), and the
## drums that are a fill (not the kick or the hats; every hit in the last
## bar of a pattern two bars long or more).
const CRASH: String = "crash"
const FILLS: String = "fills"
## The most hits a bar the cymbal has to be a crash.
const CRASH_HITS: int = 2

const F: int = SectionLanes.FILTER
const L: int = SectionLanes.LOWS
const H: int = SectionLanes.HIGHS
const E: int = SectionLanes.ECHO
const R: int = SectionLanes.RISER
const UP: int = SectionLanes.UP
const DOWN: int = SectionLanes.DOWN
const HOLD: int = SectionLanes.HOLD
const BEAT: int = SectionLanes.BEAT
const FIRST: int = Section.FIRST
const LAST: int = Section.LAST

## What every section of a genre's song says once (`Section.only`), before
## what a section says itself: [group, FIRST or LAST, every (0: of the
## section)].
const ALWAYS: Dictionary[StringName, Array] = {
	LOFI: [[CRASH, FIRST, 16], [FILLS, LAST, 8]],
	BOOM_BAP: [[CRASH, FIRST, 16], [FILLS, LAST, 8]],
	DUB: [[CRASH, FIRST, 16], [FILLS, LAST, 8]],
	HOUSE: [[CRASH, FIRST, 16], [FILLS, LAST, 8]],
	TECHNO: [[CRASH, FIRST, 16], [FILLS, LAST, 16]],
	SYNTHWAVE: [[CRASH, FIRST, 8], [FILLS, LAST, 8]],
	DRUM_AND_BASS: [[CRASH, FIRST, 16], [FILLS, LAST, 8]],
}

## The recipes. A mute is [from bar, to bar (not counted), "mute" or "only",
## the groups]: "mute" mutes those, "only" mutes everything else. A lane is
## [lane, from, to, shape] (`SectionLanes`: the filter OPENS on UP). "only"
## is [group, FIRST or LAST, every], as `ALWAYS`; "silent" the beats the
## whole song is silent on, and "beats" [group, beat] a group muted on one,
## a beat from 0 at the section's top or from -1 at its end (-1 its last).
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
		{
			"name": "BUILD",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["lead"]]],
			"lanes": [[F, 0, 8, UP], [R, 4, 8, UP]],
			"silent": [-1]
		},
		{"name": "DROP", "bars": 16},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["kick", "clap", "bass"]]],
			"lanes": [[L, 0, 6, UP], [L, 6, 8, DOWN], [R, 4, 8, UP]],
			"silent": [-1]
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
		{
			"name": "GROOVE",
			"bars": 16,
			"mutes": [[0, 16, "mute", ["keys", "lead"]]],
			"beats": [["kick", -1]]
		},
		{"name": "BUILD", "bars": 16, "lanes": [[F, 0, 16, UP]]},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["kick", "bass"]]],
			"lanes": [[R, 4, 8, UP]],
			"silent": [-1]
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
		{"name": "CHORUS", "bars": 16, "only": [["cymbal", FIRST, 8], ["tom", LAST, 8]]},
		{
			"name": "BREAK",
			"bars": 8,
			"mutes": [[0, 8, "mute", ["drums", "bass"]]],
			"lanes": [[L, 0, 4, UP], [L, 4, 8, DOWN], [R, 4, 8, UP]]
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
			"lanes": [[H, 8, 15, UP], [R, 12, 16, UP]]
		},
		{"name": "DROP", "bars": 32, "mutes": [[16, 24, "mute", ["lead"]]]},
		{
			"name": "BREAK",
			"bars": 16,
			"mutes": [[0, 16, "mute", ["drums", "bass"]]],
			"lanes": [[H, 12, 16, UP], [R, 12, 16, UP]],
			"silent": [-1]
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
	## The tracks that play only on some bars (as `Section.only`), and the
	## beats muted: (track, beat), the track `Section.WHOLE` for a beat of
	## silence.
	var only: Dictionary[int, Vector2i] = {}
	var beats: Array[Vector2i] = []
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
## The crash and the fills are worked out from section `loop`'s patterns
## (-1: the section the song is on). It shapes the tracks the song uses
## (`used`, or as `SongTracks.used` says: the first set and any other with
## notes; the studio's song player adds its synthesizers', empty or not).
static func parts(
	genre: StringName, song: Song, loop: int = -1, used: Array[int] = []
) -> Array[Part]:
	var made: Array[Part] = []
	var looped: Section = song.sections[loop] if loop >= 0 else song.current()
	var shaped: Array[int] = used if not used.is_empty() else SongTracks.used(song)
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
			_mute(part, song, rule, shaped)
		for unmute: Array in UNMUTES.get(genre, []):
			if unmute[0] == part.name:
				_unmute(part, unmute[1], unmute[2], tracks_of(song, unmute[3], null, shaped))
		for lane: Array in item.get("lanes", []):
			part.spans.append(SectionLanes.Span.new(lane[0], lane[1], lane[2], lane[3]))
		# What the genre says of every section first; the section's own after.
		var said: Array = (ALWAYS.get(genre, []) as Array) + (item.get("only", []) as Array)
		for rule: Array in said:
			for track: int in tracks_of(song, [rule[0]], looped, shaped):
				part.only[track] = Vector2i(rule[1], rule[2])
		for beat: int in item.get("silent", []):
			part.beats.append(Vector2i(Section.WHOLE, _beat(beat, part.bars)))
		for pair: Array in item.get("beats", []):
			for track: int in tracks_of(song, [pair[0]], looped, shaped):
				part.beats.append(Vector2i(track, _beat(pair[1], part.bars)))
		made.append(part)
	return made


## The tracks of a few groups, as indices, of the tracks the song uses
## (`used`, or as `SongTracks.used` says), each in its twin's group of the
## first set; the crash and the fills as section `looped` has them (none
## without one).
static func tracks_of(
	song: Song, groups: Array, looped: Section = null, used: Array[int] = []
) -> Array[int]:
	var shaped: Array[int] = used if not used.is_empty() else SongTracks.used(song)
	var found: Array[int] = []
	for group: String in groups:
		var ids: Array = GROUPS.get(group, [])
		if group == CRASH or group == FILLS:
			ids = _played_as(song, looped, group == CRASH)
		for id: StringName in ids:
			for track: int in shaped:
				if song.tracks[track].part_id == id and not found.has(track):
					found.append(track)
	return found


## The drums that loop `looped` plays as a crash (the cymbal: a hit or two,
## all in its pattern's first bar) or as a fill (every hit in the last bar of
## a pattern of two bars or more; not the kick or the hats).
static func _played_as(song: Song, looped: Section, crash: bool) -> Array:
	var found: Array = []
	if looped == null:
		return found
	var ids: Array = [&"cymbal"] if crash else [&"snare", &"clap", &"tom", &"perc", &"cymbal"]
	for id: StringName in ids:
		var index: int = song.track_index(id)
		if index < 0:
			continue
		var pattern: TrackPattern = looped.patterns[index]
		if pattern.notes.is_empty():
			continue
		var bars: int = ceili(pattern.length / float(Song.STEPS_PER_BAR))
		var last_bar: int = (bars - 1) * Song.STEPS_PER_BAR
		var first_only: bool = true
		var last_only: bool = bars >= 2
		var per_bar: PackedInt32Array = PackedInt32Array()
		per_bar.resize(bars)
		for note: Note in pattern.notes:
			first_only = first_only and note.step < Song.STEPS_PER_BAR
			last_only = last_only and note.step >= last_bar
			per_bar[mini(note.step / Song.STEPS_PER_BAR, bars - 1)] += 1
		var sparse: bool = Array(per_bar).max() <= CRASH_HITS
		if (crash and first_only and sparse) or (not crash and last_only):
			found.append(id)
	return found


## A beat of a recipe as a beat from the section's top: -1 is its last.
static func _beat(beat: int, bars: int) -> int:
	return beat if beat >= 0 else bars * Section.BEATS_PER_BAR + beat


## A recipe's mute over the tracks the song uses (`shaped`): the first set,
## and the others it uses (SYNTH 4's, shaped as the keys; iteration 15,
## package D2). The tracks it does not use (the stage's second instruments')
## play nothing in a song made from a loop.
static func _mute(part: Part, song: Song, rule: Array, shaped: Array[int]) -> void:
	var named: Array[int] = tracks_of(song, rule[3], null, shaped)
	var muted: Array[int] = []
	for track: int in shaped:
		if (track in named) == (rule[2] == "mute"):
			muted.append(track)
	for track: int in muted:
		for bar: int in range(rule[0], rule[1]):
			part.mutes[track] = part.mutes[track] | (1 << bar)


static func _unmute(part: Part, from_bar: int, to_bar: int, tracks: Array[int]) -> void:
	for track: int in tracks:
		for bar: int in range(from_bar, to_bar):
			part.mutes[track] = part.mutes[track] & ~(1 << bar)
