extends SceneTree
## Loads every script, scene and resource in the project, so parse errors show
## up even in files nothing references yet. Use through `tools/check.sh`.

const EXTENSIONS: Array[String] = ["gd", "tscn", "tres"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# A broken script still loads as a non-null resource, so there is nothing
	# to count here: the engine prints the errors and tools/_lib.sh looks for them.
	var paths: Array[String] = _find("res://")
	for path: String in paths:
		load(path)
	print("loaded %d files" % paths.size())
	# The game's music autoload is playing; let the mixer release it, or Godot
	# reports a leak at exit.
	var music: Node = root.get_node_or_null("Music")
	if music != null:
		await music.call("shut_down")
	quit()


func _find(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return found
	for sub: String in dir.get_directories():
		found.append_array(_find(dir_path.path_join(sub)))
	for file: String in dir.get_files():
		if file.get_extension() in EXTENSIONS:
			found.append(dir_path.path_join(file))
	return found
