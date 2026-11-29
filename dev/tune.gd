extends SceneTree
## What `tools/tune.sh` runs (desk mode, docs/desk-mode.md): the tuning file
## against the code's defaults (`Tunables`), with no game started.
##
##     -- diff FILE    what FILE sets that differs from the defaults, by
##                     file and name, as the code writes the values
##     -- new FILE     writes a fresh FILE, every number at its default and
##                     commented (an old one is kept as FILE.bak)
##     -- list         every tunable number, by group, with its default
##
## `Tunables` is loaded when it runs, not named: a script run with `-s` is
## compiled before the autoloads exist, and the classes it lists name them.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var command: String = args[0] if args.size() > 0 else ""
	var path: String = args[1] if args.size() > 1 else "res://tuning.ini"
	var tunables: GDScript = load("res://src/core/tunables.gd")
	var code: int = 0
	match command:
		"diff":
			if not FileAccess.file_exists(path):
				print("there is no %s: every number is its default" % path)
			else:
				print(tunables.call("diff_text", FileAccess.get_file_as_string(path)))
		"new":
			if FileAccess.file_exists(path):
				DirAccess.rename_absolute(
					ProjectSettings.globalize_path(path),
					ProjectSettings.globalize_path(path + ".bak")
				)
				print("the old one is kept as %s.bak" % path)
			DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(path.get_base_dir())
			)
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				print("could not write %s" % path)
				code = 1
			else:
				file.store_string(tunables.call("fresh_text"))
				file.close()
				print("wrote %s: every tunable number at its default" % path)
		"list":
			print(_listed(tunables))
		_:
			print("tune: diff FILE, new FILE or list")
			code = 2
	var music: Node = root.get_node_or_null("Music")
	if music != null:
		await music.call("shut_down")
	quit(code)


func _listed(tunables: GDScript) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var total: int = 0
	for group: RefCounted in tunables.call("groups"):
		var names: Array = group.get("names")
		var defaults: Dictionary = group.get("defaults")
		var moves: Dictionary = group.get("moves")
		var remakes: String = ", the crowd made again" if group.get("remakes") else ""
		lines.append(
			(
				"[%s] %d numbers (%s%s)"
				% [group.get("section"), names.size(), group.get("file"), remakes]
			)
		)
		for name: StringName in names:
			lines.append("  %s = %s" % [name, Tuning.written(defaults[name], moves.get(name, {}))])
		total += names.size()
	lines.append("%d numbers in all" % total)
	return "\n".join(lines)
