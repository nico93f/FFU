class_name Kit
extends RefCounted
## A drum kit: a name, and for each drum track the name of the patch it gets.
## Kept as a small JSON file, `{"name": "Dusty", "patches": {"kick": "Dusty
## kick", ...}}`. `Music.apply_kit` puts it on the drums in one call; after
## that the song carries the values and does not depend on the file.

## Kits that ship with the game, and kits the player saved.
const SHIPPED_DIR: String = "res://kits"
const USER_DIR: String = "user://kits"
## The styles a shipped kit is filed under (`"group"` in its file), in the
## order the list shows them; within one the common ones come first
## (`"rarity"`, as for a patch: `Patch.RARITIES`).
const GROUPS: PackedStringArray = ["lofi", "house", "beats", "chip"]

var name: String = ""
## The patch for each drum track, by the track's id. A patch is looked up
## among those for the track's kind (`Patch.find`).
var patches: Dictionary[StringName, String] = {}
## Where it was read from, or empty.
var path: String = ""
## One of `GROUPS`, and one of `Patch.RARITIES`, or empty (a kit the player
## saved).
var group: String = ""
var rarity: String = ""
## Words a shipped kit is marked with (`Patch.NEW`), or none.
var tags: PackedStringArray = PackedStringArray()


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
	kit.group = str(data["group"]) if data.get("group") is String else ""
	kit.rarity = str(data["rarity"]) if data.get("rarity") is String else ""
	kit.tags = Patch.read_tags(data.get("tags"))
	var listed: Dictionary = data["patches"]
	for track: Variant in listed:
		if track is String and listed[track] is String:
			kit.patches[StringName(track)] = listed[track]
	return kit


## Every kit: the shipped ones by `GROUPS`, the common ones first within a
## group, then by name; then the player's own, by name. It reads the files
## each time it is called.
static func library() -> Array[Kit]:
	var found: Array[Kit] = []
	for dir: String in [SHIPPED_DIR, USER_DIR]:
		var here: Array[Kit] = []
		for file_path: String in Song.list_files(dir):
			var kit: Kit = load_file(file_path)
			if kit != null:
				here.append(kit)
		here.sort_custom(_before)
		found.append_array(here)
	return found


static func _before(a: Kit, b: Kit) -> bool:
	var first: int = Patch.shelf_rank(GROUPS, a.group, a.rarity)
	var second: int = Patch.shelf_rank(GROUPS, b.group, b.rarity)
	if first != second:
		return first < second
	if a.group != b.group:
		return a.group < b.group
	return a.name.naturalnocasecmp_to(b.name) < 0


## The kit with that name, or null. A kit the player saved wins over a
## shipped one of the same name.
static func find(kit_name: String) -> Kit:
	var chosen: Kit = null
	for kit: Kit in library():
		if kit.name == kit_name:
			chosen = kit
	return chosen


## Whether it is a shipped kit new to the game (iteration 16, package F):
## the drum machine's KIT knob names a kit only, so nothing shows it yet.
func is_new() -> bool:
	return Patch.NEW in tags and not path.begins_with(USER_DIR)


func to_json() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for track: StringName in patches:
		parts.append("    %s: %s" % [JSON.stringify(String(track)), JSON.stringify(patches[track])])
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "name": %s,' % JSON.stringify(name))
	if not group.is_empty():
		lines.append('  "group": %s,' % JSON.stringify(group))
	if not rarity.is_empty():
		lines.append('  "rarity": %s,' % JSON.stringify(rarity))
	if not tags.is_empty():
		lines.append('  "tags": %s,' % JSON.stringify(tags))
	lines.append('  "patches": {\n%s\n  }' % ",\n".join(parts))
	lines.append("}")
	return "\n".join(lines) + "\n"


## Writes the kit as a kit file, creating the folder if needed.
func save_file(file_path: String) -> Error:
	var saved: Error = Song.write_text(file_path, to_json())
	if saved == OK:
		path = file_path
	return saved
