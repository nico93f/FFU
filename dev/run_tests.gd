extends SceneTree
## Minimal test runner. Use through `tools/test.sh`.
##
## Runs every `test_*` method of every `test_*.gd` script under `res://tests`,
## or with `-- --only=drum` only the scripts whose file name contains that.
## A test fails if an assertion fails or if it makes no assertions at all
## (a GDScript runtime error aborts the method silently, so "no assertions"
## usually means the test crashed early).

const TESTS_DIR: String = "res://tests"
const ONLY: String = "--only="


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failed: Array[String] = []
	var total: int = 0
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ONLY):
			only = arg.trim_prefix(ONLY)
	for path: String in _find_tests(TESTS_DIR):
		if not only.is_empty() and not path.get_file().contains(only):
			continue
		var script: GDScript = load(path) as GDScript
		if script == null:
			failed.append("%s: could not load script" % path)
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var label: String = "%s::%s" % [path.trim_prefix(TESTS_DIR + "/"), method_name]
			var test: TestCase = script.new() as TestCase
			if test == null:
				failed.append("%s: script does not extend TestCase" % label)
				continue
			root.add_child(test)
			await test.call(method_name)
			if test.assertions == 0:
				test.failures.append("made no assertions (did it crash?)")
			for failure: String in test.failures:
				failed.append("%s: %s" % [label, failure])
			print("  %s %s" % ["FAIL" if not test.failures.is_empty() else "ok  ", label])
			test.queue_free()
	print("")
	for line: String in failed:
		print("FAILED ", line)
	print("%d tests, %d failures" % [total, failed.size()])
	# The game's music autoload is playing; let the mixer release it, or Godot
	# reports a leak at exit.
	var music: Node = root.get_node_or_null("Music")
	if music != null:
		await music.call("shut_down")
	quit(1 if not failed.is_empty() or total == 0 else 0)


func _find_tests(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return found
	for sub: String in dir.get_directories():
		found.append_array(_find_tests(dir_path.path_join(sub)))
	for file: String in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	found.sort()
	return found
