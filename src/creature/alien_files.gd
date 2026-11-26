class_name AlienFiles
extends RefCounted
## Saved aliens and saved recipes for aliens, as named JSON files in the
## repository: `aliens/singles/` for aliens (`AlienDesign`), `aliens/recipes/`
## for recipes (`AlienBreed`). Plain text by parameter name, read with
## `FileAccess` like songs and patches, so that a file written today still
## loads when the kit has gained or lost parameters: names the kit does not
## know are skipped and missing ones take their defaults, and both are said
## (a printed line starting `aliens:`, and the loaded thing's `warnings`).
##
## For the game, one call:
##
##     var design: AlienDesign = AlienFiles.make("tiny-guys-with-long-arms", 42)
##     var body: Creature = Creature.new(design.recipe())  # dance: design.style()
##
## Recipes are read once and kept; `forget()` reads them again.

const SINGLES: String = "res://aliens/singles"
const RECIPES: String = "res://aliens/recipes"
const EXTENSION: String = "json"

static var _recipes: Dictionary[String, AlienBreed] = {}


## The alien a named recipe gives for a seed: the same every time. A recipe
## that is not there gives the kit's own alien of that seed, and says so.
static func make(recipe_name: String, from_seed: int) -> AlienDesign:
	var key: String = Song.file_name(recipe_name)
	if not _recipes.has(key):
		var opened: AlienBreed = open_recipe(recipe_name)
		_recipes[key] = opened if opened != null else AlienBreed.new()
	return _recipes[key].roll(from_seed)


## Read the recipes again: after one was saved or changed on disk.
static func forget() -> void:
	_recipes.clear()


## The names of what is in a folder (`SINGLES` or `RECIPES`), as the files
## call themselves, with the path of each: [[name, path], ...] in order of
## the file names.
static func listing(dir: String) -> Array[PackedStringArray]:
	var found: Array[PackedStringArray] = []
	for path: String in Song.list_files(dir):
		var data: Variant = _read(path, PackedStringArray())
		var title: String = path.get_file().get_basename()
		if data is Dictionary and str(data.get("name", "")) != "":
			title = str(data["name"])
		found.append(PackedStringArray([title, path]))
	return found


static func save_alien(design: AlienDesign, dir: String = SINGLES) -> String:
	return _write(dir, design.name, design.to_file())


static func save_recipe(breed: AlienBreed, dir: String = RECIPES) -> String:
	var path: String = _write(dir, breed.name, breed.to_file())
	forget()
	return path


## An alien by its name, its file's name or its path, or null.
static func open_alien(name_or_path: String, dir: String = SINGLES) -> AlienDesign:
	var warnings: PackedStringArray = PackedStringArray()
	var path: String = _path(name_or_path, dir)
	var data: Variant = _read(path, warnings)
	if not data is Dictionary:
		_say(path, warnings)
		return null
	var design: AlienDesign = AlienDesign.from_file(data)
	warnings.append_array(design.warnings)
	design.warnings = warnings
	_say(path, warnings)
	return design


## A recipe by its name, its file's name or its path, or null.
static func open_recipe(name_or_path: String, dir: String = RECIPES) -> AlienBreed:
	var warnings: PackedStringArray = PackedStringArray()
	var path: String = _path(name_or_path, dir)
	var data: Variant = _read(path, warnings)
	if not data is Dictionary:
		_say(path, warnings)
		return null
	var breed: AlienBreed = AlienBreed.from_file(data)
	warnings.append_array(breed.warnings)
	breed.warnings = warnings
	_say(path, warnings)
	return breed


static func _path(name_or_path: String, dir: String) -> String:
	if name_or_path.begins_with("res://") or name_or_path.begins_with("user://"):
		return name_or_path
	return dir.path_join("%s.%s" % [Song.file_name(name_or_path), EXTENSION])


static func _read(path: String, warnings: PackedStringArray) -> Variant:
	if not FileAccess.file_exists(path):
		warnings.append("there is no file")
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		warnings.append("not a JSON object")
	return data


static func _write(dir: String, title: String, data: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("%s.%s" % [Song.file_name(title), EXTENSION])
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		print("aliens: could not write %s" % path)
		return ""
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()
	return path


static func _say(path: String, warnings: PackedStringArray) -> void:
	for warning: String in warnings:
		print("aliens: %s: %s" % [path.get_file(), warning])
