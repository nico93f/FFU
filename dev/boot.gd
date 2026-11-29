extends SceneTree
## Starts the game (the main scene) headless, lets it run for a few seconds of
## the wall's clock, and takes it down again: for `tools/quick.sh`, which
## fails on any error printed meanwhile (a script that parses can still die
## in `_ready` or in its first frames).
##
##     -- --boot-seconds=3   how long it runs (3 if not given)

const SECONDS_OPTION: String = "--boot-seconds="


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seconds: float = 3.0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(SECONDS_OPTION):
			seconds = arg.trim_prefix(SECONDS_OPTION).to_float()
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		print("boot: the main scene did not load: %s" % path)
		quit(1)
		return
	var began: int = Time.get_ticks_usec()
	var game: Node = scene.instantiate()
	root.add_child(game)
	var frames: int = 0
	var until: int = Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await process_frame
		frames += 1
	var took: float = (Time.get_ticks_usec() - began) / 1000000.0
	game.queue_free()
	await process_frame
	await process_frame
	print("boot: ran %s for %.1f s, %d frames" % [path, took, frames])
	# The game's music autoload is playing; let the mixer release it, or Godot
	# reports a leak at exit.
	var music: Node = root.get_node_or_null("Music")
	if music != null:
		await music.call("shut_down")
	quit()
