extends TestCase
## The prototype's loop: walk around, sit at the groovebox, get up while the
## song keeps playing. The groovebox itself is tested in test_panel.gd.

const MAIN: PackedScene = preload("res://src/main.tscn")


func test_sitting_and_standing_switch_modes() -> void:
	var main: Node3D = await _start()
	check(not main.player.seated, "starts on foot")
	check(not main.hud.panel.visible, "panel hidden on foot")

	main.sit_down()
	await get_tree().process_frame
	check(main.player.seated, "seated after sitting down")
	eq(main.rig.mode, CameraRig.Mode.SEATED, "camera mode")
	check(main.hud.panel.visible, "panel shown while seated")
	var seat: Vector3 = main.station.seat().origin
	near(main.player.global_position.distance_to(seat), 0.0, 0.001, "player is on the seat")

	main.stand_up()
	await get_tree().process_frame
	check(not main.player.seated, "on foot after standing up")
	eq(main.rig.mode, CameraRig.Mode.FOLLOW, "camera mode")
	check(not main.hud.panel.visible, "panel hidden again")
	check(Music.playing, "the loop keeps playing after getting up")


func test_interact_only_sits_when_near_the_booth() -> void:
	var main: Node3D = await _start()
	await _tap(Controls.INTERACT)
	check(not main.player.seated, "too far away to sit")

	# Behind the booth, on the DJ's side.
	main.player.global_position = main.station.global_position + Vector3(0.0, 0.0, -2.0)
	await _tap(Controls.INTERACT)
	check(main.player.seated, "sits when in range")
	await _tap(Controls.INTERACT)
	check(not main.player.seated, "the same key gets up")


func test_walking_forward_moves_towards_the_booth() -> void:
	var main: Node3D = await _start()
	var before: Vector3 = main.player.global_position
	Input.action_press(Controls.MOVE_FORWARD)
	for i: int in 30:
		await get_tree().physics_frame
	Input.action_release(Controls.MOVE_FORWARD)
	var moved: Vector3 = main.player.global_position - before
	check(moved.z < -1.0, "moved %s, expected well along -Z" % moved)
	near(moved.x, 0.0, 0.05, "walks straight")


func test_seated_player_does_not_walk() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	var before: Vector3 = main.player.global_position
	Input.action_press(Controls.MOVE_FORWARD)
	for i: int in 20:
		await get_tree().physics_frame
	Input.action_release(Controls.MOVE_FORWARD)
	near(main.player.global_position.distance_to(before), 0.0, 0.001, "stays put")


## The game with a one-bar loop playing: drums, and nothing on step 3 or 7.
func _start() -> Node3D:
	var song: Song = Song.new()
	song.key = SongKey.new(9, "minor_pentatonic")
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	for step: int in [4, 12]:
		song.tracks[1].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	var main: Node3D = MAIN.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	return main


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
