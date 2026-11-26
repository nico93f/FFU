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
	Music.selected = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var kick: Track = Music.song.tracks[0]
	check(not kick.has_note(3), "step 3 starts empty")

	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(kick.has_note(3), "click turns the step on")
	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(not kick.has_note(3), "second click turns it off")

	# The second row of the drum grid is the snare.
	await _click(panel, panel._cell_rect(6, 1).get_center())
	check(Music.song.tracks[1].has_note(6), "each drum has its own row")
	eq(Music.selected, 1, "and clicking a row points the groovebox at that drum")


func test_clicking_a_note_cell_places_a_note_in_key() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	var lead_index: int = Music.song.track_index(&"lead")
	Music.selected = lead_index
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var lead: Track = Music.song.tracks[lead_index]
	var bottom: int = GrooveboxPanel.NOTE_ROWS - 1
	var high: int = panel._pitch_for_row(0)
	var low: int = panel._pitch_for_row(bottom)
	check(high > low, "the top row is the highest note")
	check(not lead.has_note(7, high) and not lead.has_note(7, low), "step 7 starts empty")

	await _click(panel, panel._cell_rect(7, 0).get_center())
	check(lead.has_note(7, high), "a click on the top row places the highest note")
	check(Music.song.key.contains(high), "which is in key")
	eq(lead.note_at(7, high).length, 1, "as a short note")
	await _click(panel, panel._cell_rect(7, bottom).get_center())
	check(lead.has_note(7, low) and lead.has_note(7, high), "a step can hold a chord")
	await _click(panel, panel._cell_rect(7, bottom).get_center())
	check(not lead.has_note(7, low), "clicking a note again clears it")
	check(lead.has_note(7, high), "and leaves the others")


func test_note_rows_follow_the_key() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	var panel: GrooveboxPanel = main.hud.panel
	for id: StringName in [&"bass", &"keys", &"lead"]:
		Music.selected = Music.song.track_index(id)
		var track: Track = Music.song.tracks[Music.selected]
		var bottom: int = panel._pitch_for_row(GrooveboxPanel.NOTE_ROWS - 1)
		check(bottom >= track.home_pitch, "%s: the grid starts at the track's home" % id)
		check(bottom < track.home_pitch + 12, "%s: on the first note of the key there" % id)
		for row: int in GrooveboxPanel.NOTE_ROWS:
			var pitch: int = panel._pitch_for_row(row)
			check(Music.song.key.contains(pitch), "%s: row %d is in key" % [id, row])
			check(row == 0 or pitch < panel._pitch_for_row(row - 1), "%s: rows go down" % id)


func test_the_grid_shows_one_bar_at_a_time() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	Music.set_length(2 * Song.STEPS_PER_BAR)
	Music.selected = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var kick: Track = Music.song.tracks[0]
	var second_bar: int = Song.STEPS_PER_BAR + 3
	check(not kick.has_note(3) and not kick.has_note(second_bar), "step 3 is empty in both bars")

	await _click(panel, panel._bar_rect().get_center())
	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(kick.has_note(second_bar), "after the bar button, the grid writes into bar 2")
	check(not kick.has_note(3), "and not into bar 1")
	await _click(panel, panel._bar_rect().get_center())
	await _click(panel, panel._cell_rect(3, 0).get_center())
	check(kick.has_note(3), "the button comes back round to bar 1")


func test_the_panel_knobs_turn_engine_parameters() -> void:
	var main: Node3D = await _start()
	main.sit_down()
	await get_tree().process_frame
	var panel: GrooveboxPanel = main.hud.panel
	var before: float = Music.get_param("cutoff")
	panel._nudge_knob(0, -0.5)
	check(Music.get_param("cutoff") < before * 0.2, "the filter knob closes the filter")
	panel._nudge_knob(0, 2.0)
	near(Music.get_param("cutoff"), Music.param_info("cutoff")["max"], 0.01, "and opens it")
	var tempo: float = Music.song.tempo
	panel._nudge_knob(2, 0.1)
	check(Music.song.tempo > tempo, "the tempo knob speeds the song up")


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


func _click(control: Control, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = control.global_position + at
		event.global_position = event.position
		get_viewport().push_input(event, true)
		await get_tree().process_frame
