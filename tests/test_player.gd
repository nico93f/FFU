extends TestCase
## The player on foot: steering, the jump, gravity that belongs to the world,
## and the body keeping up. Sitting and standing at the booth are in
## test_prototype.gd.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 900
## The same guests every time: with others, now and then one stood just off
## the door where the first test walks, and held the player up.
const CROWD_SEED: int = 3


func test_the_body_turns_to_where_it_walks_and_steps() -> void:
	var main: Node3D = await _start()
	var player: Player = main.player
	var stepped: bool = false
	Input.action_press(Controls.MOVE_RIGHT)
	for frame: int in 40:
		await get_tree().physics_frame
		stepped = stepped or player.body.foot_lifted(0) or player.body.foot_lifted(1)
	Input.action_release(Controls.MOVE_RIGHT)
	check(
		player.velocity.x > Player.WALK_SPEED * 0.9,
		(
			"up to speed in two thirds of a second (%s m/s at %s, on the floor %s)"
			% [player.velocity, player.global_position, player.is_on_floor()]
		)
	)
	near(angle_difference(player.body.rotation.y, -PI / 2.0), 0.0, 0.1, "the body faces +X")
	check(stepped, "its feet stepped")
	check(player.body.walk > 0.8, "the body knows it is walking")
	for frame: int in 40:
		await get_tree().physics_frame
	near(player.velocity.length(), 0.0, 0.05, "it stops within two thirds of a second")


func test_a_jump_leaves_the_floor_and_lands() -> void:
	var main: Node3D = await _start()
	var player: Player = main.player
	check(player.is_on_floor(), "starts on the floor")
	var flight: Dictionary = await _jump(player)
	check(flight["top"] > 0.6, "it rose (%s m)" % flight["top"])
	check(flight["top"] < 1.5, "but not to the ceiling")
	check(flight["frames"] < 60, "and was down within a second (%s frames)" % flight["frames"])
	check(flight["airborne"], "the body knew it was in the air")
	check(not player.body.airborne, "and knows it has landed")


func test_gravity_is_the_worlds() -> void:
	var main: Node3D = await _start()
	var player: Player = main.player
	# In the hall: the lobby, where the player comes in, keeps a weight of its
	# own (`PartyRoom`), which a hand on the space's gravity does not touch.
	player.global_position = Vector3(0.0, 0.0, Playground.HALL_END - 3.0)
	for frame: int in 10:
		await get_tree().physics_frame
	var normal: Dictionary = await _jump(player)
	var space: RID = main.get_world_3d().space
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, usual * 0.25)
	await get_tree().physics_frame
	var low: Dictionary = await _jump(player)
	check(low["top"] > normal["top"] * 2.5, "a jump in low gravity goes much higher")
	check(low["frames"] > normal["frames"] * 2.5, "and takes much longer")

	# Walking does not care.
	var before: Vector3 = player.global_position
	var left_the_floor: bool = false
	Input.action_press(Controls.MOVE_LEFT)
	for frame: int in 40:
		await get_tree().physics_frame
		left_the_floor = left_the_floor or player.body.airborne
	Input.action_release(Controls.MOVE_LEFT)
	check(before.x - player.global_position.x > 1.5, "it still walks")
	check(not left_the_floor, "with its feet on the floor")
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, usual)


func test_at_the_booth_the_body_sits_on_the_stool() -> void:
	var main: Node3D = await _start()
	var player: Player = main.player
	var standing: float = player.body.crown().y
	main.sit_down()
	for frame: int in 60:
		await get_tree().physics_frame
	check(player.body.seated, "the body is told it sits")
	var seated: float = player.body.crown().y
	var rise: float = PlayerBody.STOOL - player.body.recipe.hip_height()
	near(seated - standing, rise, 0.06, "its hips are on the stool")
	check(player.body.hand_position(0).y > 0.9, "and its hands are up on the groovebox")
	main.stand_up()
	# The body stands up over its own drawn frames, and a busy machine draws
	# fewer of them for each physics frame: wait for it to be up, by the
	# wall's clock, not for a number of frames.
	for wait: int in 60:
		await wall_seconds(0.05)
		if not player.body.seated and absf(player.body.crown().y - standing) < 0.04:
			break
	check(not player.body.seated, "standing again")
	near(player.body.crown().y, standing, 0.04, "at its own height")


## Press jump and hold it until the player is down again. Returns how high
## they got, how many frames it took and whether the body was told.
func _jump(player: Player) -> Dictionary:
	var floor_y: float = player.global_position.y
	var top: float = 0.0
	var frames: int = 0
	var airborne: bool = false
	Input.action_press(Controls.JUMP)
	while frames < TIMEOUT_FRAMES:
		await get_tree().physics_frame
		frames += 1
		top = maxf(top, player.global_position.y - floor_y)
		airborne = airborne or player.body.airborne
		if frames > 4 and player.is_on_floor():
			break
	Input.action_release(Controls.JUMP)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return {"top": top, "frames": frames, "airborne": airborne}


## The game with a short loop playing, as in test_prototype.gd.
func _start() -> Node3D:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	var main: Node3D = MAIN.instantiate()
	main.alien_seed = CROWD_SEED
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	return main
