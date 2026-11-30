extends TestCase
## The hall's instruments rest while nobody can see them (iteration 9,
## package F, `StageRest`): behind the camera they neither light themselves
## nor draw their screens, their slots go on, and turned to they are awake
## again. What they play never stops: resting is only the picture.

const MAIN: PackedScene = preload("res://src/main.tscn")
## How many frames a turn of the camera may take to wake or rest them.
const WITHIN: int = 30

var _main: Node3D


func test_what_is_behind_the_camera_rests_and_wakes_when_turned_to() -> void:
	await _start()
	var rest: StageRest = _main.stage_rest
	var behind: SynthKeyboard = _main.lead_keyboard
	# On the stand's front, looking out over the crowd: the stage is behind.
	_look_from(Vector3(2.6, Playground.STAND_HEIGHT, -16.0), PI)
	check(await _until(func() -> bool: return rest.rests(behind)), "the lead keyboard rests")
	check(rest.resting >= 6, "most of the stage rests behind the camera (%d)" % rest.resting)
	eq(behind.process_mode, Node.PROCESS_MODE_DISABLED, "it does nothing")
	check(not behind.can_process(), "nothing of it is processed")
	check(behind.slot.can_process(), "but its slot goes on: a cartridge on its way lands")
	var solids: Array[Node] = behind.find_children("*", "StaticBody3D", true, false)
	check(not solids.is_empty(), "it has a solid table")
	for solid: Node in solids:
		check(solid.can_process(), "which stays in the physics world: nobody walks through it")
	for viewport: SubViewport in _viewports(behind):
		eq(
			viewport.render_target_update_mode,
			SubViewport.UPDATE_DISABLED,
			"its screen is not drawn"
		)
	check(Music.playing, "the music plays on")

	# Turned round, close to it: awake again.
	_look_from(behind.global_transform * behind.stand_at, behind.global_rotation.y)
	check(await _until(func() -> bool: return not rest.rests(behind)), "it wakes when turned to")
	check(await _until(func() -> bool: return not rest.is_slow(behind)), "near, it is wholly awake")
	check(behind.can_process(), "and is processed again")
	eq(behind.slot.process_mode, Node.PROCESS_MODE_INHERIT, "its slot is its own again")
	var face: Control = (_viewports(behind)[0].get_parent() as GearScreen).face
	var drawn: int = await _count_frames(func() -> bool: return face.can_process())
	check(drawn > 0, "its screen is drawn again (%d of 30 frames: nobody plays it)" % drawn)
	_main.queue_free()


func test_seen_from_across_the_hall_it_is_lit_a_frame_in_three() -> void:
	await _start()
	var rest: StageRest = _main.stage_rest
	var keys: SynthKeyboard = _main.keyboard
	# Where the player comes in, facing the stand, 30 m off.
	_look_from(Playground.SPAWN_POSITION, 0.0)
	check(await _until(func() -> bool: return rest.is_slow(keys)), "the keyboard is slow")
	eq(rest.resting, 0, "nothing on the stage rests: it is all in the picture")
	var run: int = 0
	var slot_run: int = 0
	for frame: int in StageRest.SLOW_EVERY * 10:
		await get_tree().process_frame
		run += 1 if keys.can_process() else 0
		slot_run += 1 if keys.slot.can_process() else 0
	check(run >= 8 and run <= 12, "it is run about a frame in three (%d of 30)" % run)
	eq(slot_run, StageRest.SLOW_EVERY * 10, "its slot every frame")
	_main.queue_free()


func test_an_instrument_being_played_is_awake_and_its_screen_drawn_every_frame() -> void:
	await _start()
	var rest: StageRest = _main.stage_rest
	var drums: DrumMachine = _main.drums
	_main.player.stand(drums.global_transform * drums.stand_at)
	await _frames(3)
	var face: Control = (_viewports(drums)[0].get_parent() as GearScreen).face
	# Beside it, not playing it: its screen is drawn a frame in three.
	check(await _until(func() -> bool: return not rest.rests(drums)), "near, it is awake")
	var drawn: int = await _count_frames(func() -> bool: return face.can_process())
	check(
		drawn >= 8 and drawn <= 12, "its screen is drawn about a frame in three (%d of 30)" % drawn
	)
	_main.focus(drums)
	await _frames(WITHIN)
	check(drums.focused, "the player plays the drum machine")
	check(not rest.rests(drums), "it is awake")
	check(drums.can_process(), "and processed")
	var screen: GearScreen = _viewports(drums)[0].get_parent() as GearScreen
	var pictures: int = screen.drawn
	drawn = await _count_frames(func() -> bool: return face.can_process())
	eq(drawn, StageRest.SCREEN_EVERY * 10, "played, its screen looks every frame")
	# Since iteration 17's package F a screen is drawn when what it shows
	# changes (`GearScreen.on_demand`): the playhead moves on as it plays.
	check(screen.drawn > pictures, "and is kept up to date (%d)" % (screen.drawn - pictures))
	_main.queue_free()


func test_seen_is_a_ball_in_the_picture() -> void:
	var eye: Vector3 = Vector3.ZERO
	var ahead: Vector3 = Vector3.FORWARD
	var half: float = deg_to_rad(40.0)
	check(StageRest.sees(eye, ahead, half, Vector3(0.0, 0.0, -10.0), 1.0), "straight ahead")
	check(not StageRest.sees(eye, ahead, half, Vector3(0.0, 0.0, 10.0), 1.0), "behind")
	check(StageRest.sees(eye, ahead, half, Vector3(0.0, 0.0, 0.8), 0.2), "the eye all but in it")
	# Just outside the cone, but with a ball big enough to reach into it.
	var aside: Vector3 = Vector3(sin(deg_to_rad(50.0)), 0.0, -cos(deg_to_rad(50.0))) * 10.0
	check(not StageRest.sees(eye, ahead, half, aside, 0.5), "beside the picture")
	check(StageRest.sees(eye, ahead, half, aside, 2.5), "reaching into it")


func _start() -> void:
	PostFx.steady = 0.0
	Music.load_song(Song.new())
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	_main.room.crowd.populate(12, 3)
	await _frames(3)


## The player at `spot`, the camera behind them looking along `yaw` (0 faces
## the stand).
func _look_from(spot: Vector3, yaw: float) -> void:
	var player: Player = _main.player
	var rig: CameraRig = _main.rig
	player.stand(spot)
	rig.yaw = yaw
	player.view_yaw = yaw
	rig.snap()


func _until(done: Callable) -> bool:
	for frame: int in WITHIN:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


## In how many of `SCREEN_EVERY` times ten frames `what` holds.
func _count_frames(what: Callable) -> int:
	var count: int = 0
	for frame: int in StageRest.SCREEN_EVERY * 10:
		await get_tree().process_frame
		count += 1 if what.call() else 0
	return count


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _viewports(instrument: Node) -> Array[SubViewport]:
	var found: Array[SubViewport] = []
	for node: Node in instrument.find_children("*", "SubViewport", true, false):
		found.append(node)
	return found
