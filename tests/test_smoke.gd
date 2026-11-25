extends TestCase


func test_main_scene_runs_a_frame() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(path) as PackedScene
	check(scene != null, "main scene should load: %s" % path)
	if scene == null:
		return
	var node: Node = scene.instantiate()
	add_child(node)
	await get_tree().process_frame
	check(node.is_inside_tree(), "main scene should survive a frame in the tree")
