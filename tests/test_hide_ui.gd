extends TestCase
## F1 hides everything drawn over the picture and shows it again (`Hud`),
## on foot and at a piece of gear.

const MAIN: PackedScene = preload("res://src/main.tscn")


func test_the_key_hides_everything_over_the_picture_and_shows_it_again() -> void:
	ClubLook.reset()
	Music.load_song(Song.new())
	var main: Node3D = MAIN.instantiate()
	main.alien_seed = 3
	add_child(main)
	main.room.crowd.populate(12, 3)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	var hud: Hud = main.hud
	check(hud.visible, "shown at the start")
	await _tap(Controls.HIDE_UI)
	check(not hud.visible, "hidden by the key")
	# What the game writes into it every frame does not bring it back.
	await get_tree().process_frame
	await get_tree().process_frame
	check(not hud.visible, "and stays hidden")
	await _tap(Controls.HIDE_UI)
	check(hud.visible, "shown again by the key")
	ClubLook.reset()


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
