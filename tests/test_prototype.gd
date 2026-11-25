extends TestCase
## The prototype's loop: walk around, sit at the groovebox, edit the song, get
## up while it keeps playing.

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

	main.player.global_position = main.station.global_position + Vector3(0.0, 0.0, 2.0)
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


func test_clicking_a_drum_cell_toggles_the_step() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	Music.select(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var kick: Track = Music.song.tracks[0]
	check(not kick.is_on(3), "step 3 starts empty")

	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(kick.is_on(3), "click turns the step on")
	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(not kick.is_on(3), "second click turns it off")


func test_clicking_a_note_cell_places_a_note_in_key() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	var lead_index: int = Music.song.track_index(&"lead")
	Music.select(lead_index)
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var lead: Track = Music.song.tracks[lead_index]

	# Top row of the grid is the highest note row.
	await _click(panel, panel._cell_rect(7, 0).get_center())
	eq(lead.steps[7], Song.NOTE_ROWS - 1, "top row places the highest note")
	await _click(panel, panel._cell_rect(7, Song.NOTE_ROWS - 1).get_center())
	eq(lead.steps[7], 0, "a step holds one note: the new one replaces it")
	await _click(panel, panel._cell_rect(7, Song.NOTE_ROWS - 1).get_center())
	eq(lead.steps[7], Track.EMPTY, "clicking the note again clears it")


func test_note_rows_follow_the_scale() -> void:
	var song: Song = Song.new()
	var lead: Track = song.tracks[song.track_index(&"lead")]
	eq(song.note_for(lead, 0), lead.base_note, "bottom row is the root")
	eq(song.note_for(lead, 1), lead.base_note + 3, "second row")
	eq(song.note_for(lead, Song.SCALE.size()), lead.base_note + 12, "one octave up")
	for row: int in Song.NOTE_ROWS:
		var interval: int = (song.note_for(lead, row) - lead.base_note) % 12
		check(interval in Song.SCALE, "row %d is in the scale" % row)


func _start() -> Node3D:
	Music.load_song(Song.starter())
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


func _click(control: Control, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = control.global_position + at
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await get_tree().process_frame
