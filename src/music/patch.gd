class_name Patch
extends RefCounted
## A named sound for one kind of track: a set of engine parameter values, kept
## as a small JSON file. Choosing one (`Music.load_patch`) copies its values
## onto a track; after that the song carries them and does not depend on the
## file.

## Patches that ship with the game, and patches the player saved. Each has a
## folder per kind of track. A screenshot run or a clip keeps the player's
## in `LOOKING_DIR` instead (`user_dir`), never in their own folder.
const SHIPPED_DIR: String = "res://patches"
const USER_DIR: String = "user://patches"
const LOOKING_DIR: String = "res://.shots/patches"
## A patch is a sound, not a place in the mix or in time: it leaves these to
## the song.
const NOT_IN_A_PATCH: Array[String] = ["pan", "duck", "mute", "swing", "offset"]
## What sort of sound a shipped patch is, in the order the lists show them:
## basses together, then keys, and so on (for the drums, the sorts within a
## kind: a snare, a rim, a brush). A patch file says its own (`"group"`); one
## that says none, or another word, comes after these.
const GROUPS: PackedStringArray = [
	"bass",
	"keys",
	"organ",
	"chords",
	"pad",
	"pluck",
	"mallet",
	"lead",
	"brass",
	"choir",
	"kick",
	"snare",
	"rim",
	"brush",
	"clap",
	"hat",
	"open hat",
	"shaker",
	"tom",
	"hand drum",
	"wood",
	"ride",
	"crash",
]
## The synth's knobs a sound saved before iteration 16 (packages A, B and C)
## could not have, at the engine's defaults: a synth patch file without one
## of them plays it so (a low pass of 12 dB, no drive; no delay or hold on
## an envelope, a free LFO 1 at no phase, no accent, no route in the
## matrix; OSC 1 at the note, no stack on OSC 2, no sub, the track's table,
## no key tracking or snap of the position), rather than keep what the
## track had (a vowel, a drive, a route, a sub) when it is taken.
## `test_filters_and_drive`, `test_modulation` and `test_oscillators` hold
## them to the engine's own.
const ADDED_LATER: Dictionary[String, float] = {
	"filter_type": 0.0,
	"filter_slope": 0.0,
	"drive": 0.0,
	"drive_shape": 0.0,
	"drive_place": 1.0,
	"wave_delay": 0.0,
	"wave_hold": 0.0,
	"filter_delay": 0.0,
	"filter_hold": 0.0,
	"filter_vel": 0.0,
	"accent": 0.0,
	"accent_from": 100.0,
	"amp_delay": 0.0,
	"amp_hold": 0.0,
	"lfo_trigger": 0.0,
	"lfo_phase": 0.0,
	"lfo_delay": 0.0,
	"lfo_fade": 0.0,
	"lfo2_shape": 0.0,
	"lfo2_rate": 1.0,
	"lfo2_sync": 0.0,
	"lfo2_trigger": 0.0,
	"lfo2_phase": 0.0,
	"lfo2_delay": 0.0,
	"lfo2_fade": 0.0,
	"env2_delay": 0.0,
	"env2_attack": 0.001,
	"env2_hold": 0.0,
	"env2_decay": 0.8,
	"env2_sustain": 0.0,
	"env2_release": 0.5,
	"mod1_source": 0.0,
	"mod1_target": 2.0,
	"mod1_amount": 0.0,
	"mod2_source": 0.0,
	"mod2_target": 2.0,
	"mod2_amount": 0.0,
	"mod3_source": 0.0,
	"mod3_target": 2.0,
	"mod3_amount": 0.0,
	"mod4_source": 0.0,
	"mod4_target": 2.0,
	"mod4_amount": 0.0,
	"osc1_semi": 0.0,
	"osc1_detune": 0.0,
	"osc2_unison": 1.0,
	"osc2_unison_detune": 20.0,
	"osc2_unison_width": 0.6,
	"osc2_table": 0.0,
	"sub_level": 0.0,
	"sub_octave": 0.0,
	"sub_shape": 0.0,
	"wave_key": 0.0,
	"wave_snap": 0.0,
}
## The same for the snare's and the percussion's knobs of iteration 16's
## package D, the jingles: a drum sound saved before plays none, rather than
## keep a tambourine's when it is taken. `test_tuned_drums` holds them to the
## engine's own.
const DRUMS_ADDED_LATER: Dictionary[String, float] = {
	"jingle": 0.0,
	"jingle_hz": 5600.0,
	"shake": 0.0,
}
## The kinds of drum that have those knobs (the snare's generator).
const JINGLING: Array[StringName] = [&"snare", &"perc"]
## How rare a sound is, commonest first (`"rarity"` in a patch or kit file):
## within a group the common ones come first, and a synthesizer's SOUNDS
## page marks the rare ones (iteration 15, package D).
const RARITIES: PackedStringArray = ["common", "uncommon", "rare"]
## The tag a shipped sound or kit new to the game carries (`"tags"` in its
## file): a synthesizer's SOUNDS page marks it NEW (iteration 16, package
## F). Taken off once the user has given it a verdict on the listening page.
const NEW: String = "new"

## Where the player's own patches are written and read: `USER_DIR`, or
## another folder (a test's, a screenshot run's `LOOKING_DIR`).
static var user_dir: String = USER_DIR

var name: String = ""
## The kind of track it fits: `synth`, or a kind of drum (`kick`, `snare`,
## `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`).
var kind: StringName = Track.SYNTH
var params: Dictionary[String, float] = {}
## Where it was read from, or empty.
var path: String = ""
## One of `GROUPS`, and one of `RARITIES`, or empty (a patch the player saved).
var group: String = ""
var rarity: String = ""
## Words a shipped patch is marked with (`NEW`), or none.
var tags: PackedStringArray = PackedStringArray()


## Reads a patch file. Returns null if it cannot be opened or is not a patch.
static func load_file(file_path: String) -> Patch:
	if not FileAccess.file_exists(file_path):
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	if not data.get("name") is String or not data.get("for") is String:
		return null
	var patch: Patch = Patch.new()
	patch.name = data["name"]
	patch.kind = StringName(data["for"])
	patch.path = file_path
	patch.group = str(data["group"]) if data.get("group") is String else ""
	patch.rarity = str(data["rarity"]) if data.get("rarity") is String else ""
	patch.tags = read_tags(data.get("tags"))
	Song.read_params(data.get("params"), patch.params)
	if patch.kind == Track.SYNTH and not patch.params.is_empty():
		for param: String in ADDED_LATER:
			if not patch.params.has(param):
				patch.params[param] = ADDED_LATER[param]
	if patch.kind in JINGLING and not patch.params.is_empty():
		for param: String in DRUMS_ADDED_LATER:
			if not patch.params.has(param):
				patch.params[param] = DRUMS_ADDED_LATER[param]
	return patch


## A file's `"tags"`: its words, lower case; anything else is none. Kits
## read theirs so too.
static func read_tags(listed: Variant) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if listed is Array:
		for tag: Variant in listed:
			if tag is String:
				found.append(str(tag).to_lower())
	return found


## Every patch for a kind of track: the shipped ones by `GROUPS`, the common
## ones first within a group, then by name; then the player's own, by name.
## It reads the files each time it is called.
static func library(for_kind: StringName) -> Array[Patch]:
	var found: Array[Patch] = []
	for dir: String in [SHIPPED_DIR, user_dir]:
		var here: Array[Patch] = []
		for file_path: String in Song.list_files(dir.path_join(for_kind)):
			var patch: Patch = load_file(file_path)
			if patch != null and patch.kind == for_kind:
				here.append(patch)
		here.sort_custom(_before)
		found.append_array(here)
	return found


## Where a sound stands on a shelf of them: by its group, in the order of
## `groups` (unknown ones after), then by its rarity. Lower is sooner. Kits
## are shelved the same way, by groups of their own.
static func shelf_rank(groups: PackedStringArray, of_group: String, of_rarity: String) -> int:
	var place: int = groups.find(of_group)
	var rare: int = RARITIES.find(of_rarity)
	if place < 0:
		place = groups.size()
	if rare < 0:
		rare = RARITIES.size()
	return place * (RARITIES.size() + 1) + rare


static func _before(a: Patch, b: Patch) -> bool:
	var first: int = shelf_rank(GROUPS, a.group, a.rarity)
	var second: int = shelf_rank(GROUPS, b.group, b.rarity)
	if first != second:
		return first < second
	if a.group != b.group:
		return a.group < b.group
	return a.name.naturalnocasecmp_to(b.name) < 0


## The patch with that name for a kind of track, or null. A patch the player
## saved wins over a shipped one of the same name.
static func find(for_kind: StringName, patch_name: String) -> Patch:
	var chosen: Patch = null
	for patch: Patch in library(for_kind):
		if patch.name == patch_name:
			chosen = patch
	return chosen


## Where a patch the player saves under this name goes.
static func user_path(for_kind: StringName, patch_name: String) -> String:
	var file: String = "%s.%s" % [Song.file_name(patch_name), Song.EXTENSION]
	return user_dir.path_join(for_kind).path_join(file)


## Whether it is one of the player's own: read from their folder.
func is_mine() -> bool:
	return not path.is_empty() and path.begins_with(user_dir)


## Whether it is a shipped sound new to the game, marked NEW where sounds
## are chosen (never the player's own).
func is_new() -> bool:
	return NEW in tags and not is_mine()


## Whether a track's sound is this patch's, knob for knob (what a patch
## leaves to the song aside, and its level: how loud it sits in the mix,
## which a song and the easy machines set as they like): false once a knob
## of it has been turned.
func sounds_as(params: Dictionary[String, float]) -> bool:
	for param: String in self.params:
		if not params.has(param) or param == "level":
			continue
		var mine: float = self.params[param]
		if absf(params[param] - mine) > maxf(absf(mine), 1.0) * 0.0001:
			return false
	return true


func to_json() -> String:
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "name": %s,' % JSON.stringify(name))
	lines.append('  "for": %s,' % JSON.stringify(String(kind)))
	if not group.is_empty():
		lines.append('  "group": %s,' % JSON.stringify(group))
	if not rarity.is_empty():
		lines.append('  "rarity": %s,' % JSON.stringify(rarity))
	if not tags.is_empty():
		lines.append('  "tags": %s,' % JSON.stringify(tags))
	lines.append('  "params": %s' % Song.params_text(params, "  "))
	lines.append("}")
	return "\n".join(lines) + "\n"


## Writes the patch as a patch file, creating the folder if needed.
func save_file(file_path: String) -> Error:
	var saved: Error = Song.write_text(file_path, to_json())
	if saved == OK:
		path = file_path
	return saved
