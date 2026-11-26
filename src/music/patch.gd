class_name Patch
extends RefCounted
## A named sound for one kind of track: a set of engine parameter values, kept
## as a small JSON file. Choosing one (`Music.load_patch`) copies its values
## onto a track; after that the song carries them and does not depend on the
## file.

## Patches that ship with the game, and patches the player saved. Each has a
## folder per kind of track.
const SHIPPED_DIR: String = "res://patches"
const USER_DIR: String = "user://patches"
## A patch is a sound, not a place in the mix or in time: it leaves these to
## the song.
const NOT_IN_A_PATCH: Array[String] = ["pan", "duck", "mute", "swing", "offset"]

var name: String = ""
## The kind of track it fits: `synth`, or a kind of drum (`kick`, `snare`,
## `clap`, `hat`, `open_hat`, `tom`, `perc`, `cymbal`).
var kind: StringName = Track.SYNTH
var params: Dictionary[String, float] = {}
## Where it was read from, or empty.
var path: String = ""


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
	Song.read_params(data.get("params"), patch.params)
	return patch


## Every patch for a kind of track, shipped ones first, each group in
## alphabetical order. It reads the files each time it is called.
static func library(for_kind: StringName) -> Array[Patch]:
	var found: Array[Patch] = []
	for dir: String in [SHIPPED_DIR, USER_DIR]:
		for file_path: String in Song.list_files(dir.path_join(for_kind)):
			var patch: Patch = load_file(file_path)
			if patch != null and patch.kind == for_kind:
				found.append(patch)
	return found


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
	return USER_DIR.path_join(for_kind).path_join(file)


func to_json() -> String:
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "name": %s,' % JSON.stringify(name))
	lines.append('  "for": %s,' % JSON.stringify(String(kind)))
	lines.append('  "params": %s' % Song.params_text(params, "  "))
	lines.append("}")
	return "\n".join(lines) + "\n"


## Writes the patch as a patch file, creating the folder if needed.
func save_file(file_path: String) -> Error:
	var saved: Error = Song.write_text(file_path, to_json())
	if saved == OK:
		path = file_path
	return saved
