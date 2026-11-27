extends SceneTree
## Minimal test runner. Use through `tools/test.sh`, which runs it once for
## every test file (or part of one), several at a time.
##
## Runs every `test_*` method of every `test_*.gd` script under `res://tests`,
## or only some of them:
##
##     -- --only=drum           the scripts whose file name contains that
##     -- --file=test_music.gd  that script alone (its path under res://tests)
##     -- --test=lift           only the tests whose name contains that
##     -- --tests=test_a,test_b only those tests of it (tools/test.sh runs a
##                              long file in parts this way)
##
## A test fails if an assertion fails or if it makes no assertions at all
## (a GDScript runtime error aborts the method silently, so "no assertions"
## usually means the test crashed early). So does a run that finds no test.
##
## Each test prints a line as it starts (`  ..   label`, for finding the one
## that hangs) and one when it is over, with its time in seconds:
## `  ok   label  1.2 s` or `  FAIL label  1.2 s`. Each file says first how
## many tests it has (`  file test_x.gd has 9 tests`), so that the parts of
## a file run apart can be counted up.
##
## Without `--file` every file runs in this one process, one after another
## in the order of their names, all sharing the one `Music`: tools/test.sh
## never does that, and the tests no longer keep to the order it needs
## (`test_music.gd`'s first test looks at the song the game booted into).

const TESTS_DIR: String = "res://tests"
const ONLY: String = "--only="
const FILE: String = "--file="
const TEST: String = "--test="
const TESTS: String = "--tests="


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failed: Array[String] = []
	var total: int = 0
	var only: String = ""
	var file: String = ""
	var test_name: String = ""
	var wanted: PackedStringArray = PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ONLY):
			only = arg.trim_prefix(ONLY)
		elif arg.begins_with(FILE):
			file = arg.trim_prefix(FILE)
		elif arg.begins_with(TEST):
			test_name = arg.trim_prefix(TEST)
		elif arg.begins_with(TESTS):
			wanted = arg.trim_prefix(TESTS).split(",", false)
	for path: String in _find_tests(TESTS_DIR):
		if not only.is_empty() and not path.get_file().contains(only):
			continue
		if not file.is_empty() and path.trim_prefix(TESTS_DIR + "/") != file:
			continue
		var script: GDScript = load(path) as GDScript
		if script == null:
			failed.append("%s: could not load script" % path)
			continue
		var methods: Array[String] = []
		for method: Dictionary in script.get_script_method_list():
			if String(method["name"]).begins_with("test_"):
				methods.append(method["name"])
		print("  file %s has %d tests" % [path.trim_prefix(TESTS_DIR + "/"), methods.size()])
		for method_name: String in methods:
			if not test_name.is_empty() and not method_name.contains(test_name):
				continue
			if not wanted.is_empty() and not wanted.has(method_name):
				continue
			total += 1
			var label: String = "%s::%s" % [path.trim_prefix(TESTS_DIR + "/"), method_name]
			var test: TestCase = script.new() as TestCase
			if test == null:
				failed.append("%s: script does not extend TestCase" % label)
				continue
			print("  ..   %s" % label)
			var started: int = Time.get_ticks_usec()
			root.add_child(test)
			await test.call(method_name)
			var seconds: float = (Time.get_ticks_usec() - started) / 1000000.0
			if test.assertions == 0:
				test.failures.append("made no assertions (did it crash?)")
			for failure: String in test.failures:
				failed.append("%s: %s" % [label, failure])
			var status: String = "FAIL" if not test.failures.is_empty() else "ok  "
			print("  %s %s  %.1f s" % [status, label, seconds])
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
