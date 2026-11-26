class_name Kit
extends RefCounted
## A drum kit: a name, and for each drum track the name of the patch it gets.
## Kept as a small JSON file, `{"name": "Dusty", "patches": {"kick": "Dusty
## kick", ...}}`. `Music.apply_kit` puts it on the drums in one call; after
## that the song carries the values and does not depend on the file.

## Kits that ship with the game, and kits the player saved.
const SHIPPED_DIR: String = "res://kits"
const USER_DIR: String = "user://kits"

var name: String = ""
## The patch for each drum track, by the track's id. A patch is looked up
## among those for the track's kind (`Patch.find`).
var patches: Dictionary[StringName, String] = {}
## Where it was read from, or empty.
var path: String = ""


## Reads a kit file. Returns null if it cannot be opened or is not a kit.
static func load_file(file_path: String) -> Kit:
	if not FileAccess.file_exists(file_path):
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	if not data.get("name") is String or not data.get("patches") is Dictionary:
		return null
	var kit: Kit = Kit.new()
	kit.name = data["name"]
	kit.path = file_path
	var listed: Dictionary = data["patches"]
	for track: Variant in listed:
		if track is String and listed[track] is String:
			kit.patches[StringName(track)] = listed[track]
	return kit


## Every kit, shipped ones first, each group in alphabetical order. It reads
## the files each time it is called.
static func library() -> Array[Kit]:
	var found: Array[Kit] = []
	for dir: String in [SHIPPED_DIR, USER_DIR]:
		for file_path: String in Song.list_files(dir):
			var kit: Kit = load_file(file_path)
			if kit != null:
				found.append(kit)
	return found


## The kit with that name, or null. A kit the player saved wins over a
## shipped one of the same name.
static func find(kit_name: String) -> Kit:
	var chosen: Kit = null
	for kit: Kit in library():
		if kit.name == kit_name:
			chosen = kit
	return chosen


func to_json() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for track: StringName in patches:
		parts.append("    %s: %s" % [JSON.stringify(String(track)), JSON.stringify(patches[track])])
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "name": %s,' % JSON.stringify(name))
	lines.append('  "patches": {\n%s\n  }' % ",\n".join(parts))
	lines.append("}")
	return "\n".join(lines) + "\n"


## Writes the kit as a kit file, creating the folder if needed.
func save_file(file_path: String) -> Error:
	var saved: Error = Song.write_text(file_path, to_json())
	if saved == OK:
		path = file_path
	return saved
