extends TestCase
## Looking through the shelf of cartridges in the studio (iteration 5,
## package G), in the game itself, with the keys and the pointer a person
## uses: walking up to it and focusing on it, every board in the picture,
## hovering a cartridge to hear it and moving off to stop it, clicking one
## on the bottom board and one on the top board to take it, bringing one
## back and putting it where it belongs, and leaving with one. Parts of the
## shelf are found by id (`ShelfFocus.point_of`) and real mouse events are
## sent there. Waiting for things to happen, never counting on when.
##
## (Named to sort after `test_music.gd`: it loads songs.)

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 900
const ALIEN_SEED: int = 31
## Where the player's own cartridges are while these tests run.
const SAVES: String = "res://.shots/tests/shelf_cartridges"
const MINE: String = "My shelf test bass"
## In front of the shelf, facing it.
const IN_FRONT: Vector3 = Vector3(-4.6, 0.0, 17.2)

var _main: Node3D
var _player: Player
var _carts: Cartridges
var _browser: ShelfFocus
var _preview: CartridgePreview
var _saved_dir: String = ""


func test_walking_up_to_the_shelf_and_looking_through_it() -> void:
	await _start()
	_place(IN_FRONT + Vector3(2.0, 0.0, 0.0))
	await _physics(5)
	check(_main.nearest_in_reach() != _browser, "two metres back the shelf is out of reach")
	_place(IN_FRONT)
	await _physics(5)
	eq(_main.nearest_in_reach(), _browser, "in front of it, it is what is in reach")
	check(_browser.prompt().contains("look through the cartridges"), "and the prompt says so")
	await _tap(Controls.INTERACT)
	eq(_main.focused, _browser, "the interact key looks through it")
	check(not _player.body.visible, "the player is not in the picture")
	check(_player.seated, "and stands still")
	# Every board is in the picture, its first and last cartridge, the top
	# (the player's own) and the bottom (the drum machine's).
	var seen: Callable = func() -> bool:
		for board: int in CartridgeShelf.BOARD_TOPS.size():
			var row: Array[CartridgeThing] = _browser.on_board(board)
			if row.is_empty():
				return false
			if not _in_picture(row[0].center()) or not _in_picture(row[-1].center()):
				return false
		return true
	check(await _until(seen), "every board is in the picture, from end to end")
	check(_browser.on_board(4).size() >= 1, "the player's own stand on the top board")
	check(_browser.thing_of("cart:0:0").cartridge.is_drums(), "drums on the bottom board")
	check(_browser.point_of("cart:4:0") != Vector2.INF, "the top board can be pointed at")
	check(_browser.hint().contains("point at a cartridge"), "the hint says what to do")
	_key(KEY_ESCAPE)
	await _frames(3)
	eq(_main.focused, null, "Esc leaves")
	check(_player.body.visible, "and the player is back")
	check(not _player.seated, "on their feet")
	await _physics(5)
	check(_carts.shelf.board_of(_player.global_position) < 0, "in front of the shelf, not in it")
	_finish()


func test_hovering_a_cartridge_plays_it_and_moving_off_stops_it() -> void:
	await _start()
	await _look()
	var rhodes: CartridgeThing = _browser.thing_of("cart:2:0")
	check(rhodes != null and rhodes.cartridge != null, "a keys cartridge on the keys board")
	if rhodes == null:
		_finish()
		return
	_hover("cart:2:0")
	eq(_browser.pointer.pointed, rhodes, "the pointer is on it")
	eq(_browser.pointer.heard(), null, "not heard the moment the pointer is on it")
	await _until(func() -> bool: return _preview.plays(rhodes.cartridge))
	check(_preview.plays(rhodes.cartridge), "a moment later it plays")
	check(_preview.player != null and _preview.player.playing, "its own song player plays")
	# (The studio's song is stopped: it plays with the party's, heard
	# through the glass and under the headphones since package H.)
	check(not _preview.alone, "with the party's song: the studio's is stopped")
	eq(_preview.leader, Music, "the party's")
	near(_bus_db(), CartridgePreview.VOLUME_DB, 0.01, "under it")
	var keys: int = _preview.player.song.track_index(&"keys")
	eq(
		_preview.player.song.tracks[keys].notes.size(),
		rhodes.cartridge.parts[&"keys"].notes.size(),
		"what it plays is that cartridge"
	)
	check(not rhodes.visible, "it tipped out: its double is seen, not it")
	check(_browser.hint().contains(rhodes.cartridge.name), "the hint names it")
	check(_browser.hint().contains("KEYS"), "and says what it is")
	# Another one: it takes over, in the same song player.
	var same: SongPlayer = _preview.player
	var bass: CartridgeThing = _browser.thing_of("cart:1:0")
	_hover("cart:1:0")
	await _until(func() -> bool: return _preview.plays(bass.cartridge))
	check(_preview.plays(bass.cartridge), "the next one plays")
	eq(_preview.player, same, "in the same song player, kept while looking")
	eq(_preview.player.song.tracks[keys].notes.size(), 0, "and the last one's notes went with it")
	await _until(func() -> bool: return rhodes.visible)
	check(rhodes.visible, "the first one is back in its place")
	# Off the shelf: nothing.
	_hover_at(Vector2(1.0, 1.0))
	eq(_browser.pointer.pointed, null, "off the shelf the pointer is on nothing")
	await _until(func() -> bool: return _preview.cartridge == null)
	eq(_preview.cartridge, null, "moving off it stops it")
	check(_preview.player != null and not _preview.player.playing, "its song player waits")
	await _until(func() -> bool: return bass.visible)
	check(bass.visible, "and puts it back")
	# The studio's song playing, it follows that.
	_main.studio.music.set_playing(true)
	_hover("cart:2:0")
	await _until(func() -> bool: return _preview.plays(rhodes.cartridge) and not _preview.alone)
	check(not _preview.alone, "with the studio's song playing, it plays with it")
	check(_preview.player.is_following(), "following its clock")
	eq(_preview.leader, _main.studio.music, "the studio's")
	near(_bus_db(), CartridgePreview.VOLUME_DB, 0.01, "under it")
	_key(KEY_ESCAPE)
	await _frames(3)
	eq(_main.focused, null, "left")
	await _until(func() -> bool: return _preview.player == null)
	eq(_preview.player, null, "leaving stops it and lets its song player go")
	check(rhodes.visible, "and every cartridge is itself again")
	_main.studio.music.set_playing(false)
	_finish()


func test_a_click_takes_one_from_the_bottom_board_and_it_goes_back() -> void:
	await _start()
	await _look()
	var drums: CartridgeThing = _browser.thing_of("cart:0:0")
	var home: Transform3D = drums.home
	check(drums.has_home(), "it has a place on the shelf")
	_hover("cart:0:0")
	await _until(func() -> bool: return _preview.plays(drums.cartridge))
	_click("cart:0:0")
	await _frames(2)
	eq(_main.focused, null, "a click takes it, and the player is back on their feet")
	await _until(func() -> bool: return _player.grabber.held == drums)
	eq(_player.grabber.held, drums, "it is in the hands")
	check(drums.held, "held")
	await _until(func() -> bool: return _preview.held_up() == drums.cartridge)
	eq(_preview.held_up(), drums.cartridge, "up over the head")
	check(_preview.plays(drums.cartridge), "where it goes on playing")
	await _until(func() -> bool: return _preview.pointed == null)
	eq(_preview.pointed, null, "as the one held up, not the one pointed at")
	check(_preview.plays(drums.cartridge), "without a break")
	check(_player.body.visible, "the player is seen again")
	# Back at the shelf with it: it stays in the hands, and goes home.
	await _physics(10)
	eq(_main.nearest_in_reach(), _browser, "the shelf is in reach")
	check(_browser.prompt().contains("put it back"), "the prompt says it can go back")
	await _tap(Controls.INTERACT)
	eq(_main.focused, _browser, "looking through the shelf with it")
	eq(_browser.in_hand, drums, "it was not tossed over the shoulder: it is in the hands")
	eq(_player.grabber.held, null, "(the shelf's hands, not the grabber's)")
	check(_browser.place.origin.distance_to(home.origin) < 0.01, "it goes where it was")
	check(_browser.point_of("home") != Vector2.INF, "and that place can be pointed at")
	check(_browser.hint().contains("put"), "the hint says a click puts it back")
	_click("home")
	await _until(func() -> bool: return not drums.held and drums.sleeping)
	check(not drums.held, "a click puts it back")
	eq(_browser.in_hand, null, "out of the hands")
	check(drums.global_position.distance_to(home.origin) < 0.02, "where it belongs")
	check(drums.sleeping, "asleep there like the rest")
	eq(_main.focused, _browser, "and the player goes on looking")
	_key(KEY_ESCAPE)
	await _frames(3)
	_finish()


func test_a_click_takes_one_from_the_top_board_and_leaving_keeps_it() -> void:
	await _start()
	await _look()
	var mine: CartridgeThing = _browser.thing_of("cart:4:0")
	check(mine != null and mine.cartridge != null, "the player's own stands on the top board")
	if mine == null:
		_finish()
		return
	eq(mine.cartridge.name, MINE, "it is the one written before")
	_hover("cart:4:0")
	_click("cart:4:0")
	await _until(func() -> bool: return _player.grabber.held == mine)
	eq(_player.grabber.held, mine, "taken off the top board")
	await _until(func() -> bool: return _preview.held_up() == mine.cartridge)
	eq(_preview.held_up(), mine.cartridge, "and held up, playing")
	# Brought back and taken away again: E leaves with it over the head.
	await _physics(10)
	await _tap(Controls.INTERACT)
	eq(_browser.in_hand, mine, "back at the shelf, in the hands")
	_key(KEY_ESCAPE)
	await _frames(2)
	eq(_main.focused, null, "left")
	eq(_browser.in_hand, null, "with it")
	await _until(func() -> bool: return _preview.held_up() == mine.cartridge)
	eq(_player.grabber.held, mine, "back in the grabber's hands")
	eq(_preview.held_up(), mine.cartridge, "over the head")
	_finish()


# --- the game ---


func _start() -> void:
	_saved_dir = Cartridge.save_dir
	Cartridge.save_dir = SAVES
	_clear_saves()
	# One of the player's own, for the top board.
	var own: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.kind == Cartridge.BASS:
			own = found.copy()
			break
	own.name = MINE
	own.author = Cartridge.PLAYER
	DirAccess.make_dir_recursive_absolute(SAVES)
	own.save_file(Cartridge.free_path(MINE, SAVES))
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_player = _main.player
	_carts = _main.cartridges
	_browser = _carts.browser
	_preview = _carts.preview
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	if _main.focused != null:
		_main.leave()
	Cartridge.save_dir = _saved_dir
	_clear_saves()
	_main.free()


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(SAVES):
		return
	for file: String in DirAccess.get_files_at(SAVES):
		DirAccess.remove_absolute(SAVES.path_join(file))


## Stand in front of the shelf and look through it, the camera settled.
func _look() -> void:
	_place(IN_FRONT)
	await _physics(5)
	await _tap(Controls.INTERACT)
	check(_main.focused == _browser, "looking through the shelf")
	# The camera glides there: wait until it stands still, so that what is
	# pointed at stays under the pointer.
	var camera: Camera3D = _main.rig.camera
	var last: Vector3 = Vector3.INF
	for frame: int in TIMEOUT_FRAMES:
		await get_tree().process_frame
		if camera.global_position.distance_to(last) < 0.0001:
			break
		last = camera.global_position


## Stand the player somewhere, facing the shelf.
func _place(spot: Vector3) -> void:
	_player.stand(spot)
	_player.body.rotation.y = PI / 2.0
	_main.rig.yaw = PI / 2.0
	_player.view_yaw = PI / 2.0


func _hover(id: String) -> void:
	var at: Vector2 = _browser.point_of(id)
	check(at != Vector2.INF, "%s is on the shelf and in view" % id)
	_hover_at(at)


func _hover_at(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)


func _click(id: String) -> void:
	var at: Vector2 = _browser.point_of(id)
	check(at != Vector2.INF, "%s is on the shelf and in view" % id)
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


## Whether a point of the world is inside the picture at the size the game
## is played at (headless the window has another shape).
func _in_picture(point: Vector3) -> bool:
	var camera: Camera3D = _main.rig.camera
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	var seen: Vector3 = camera.global_transform.affine_inverse() * point
	if seen.z >= 0.0:
		return false
	var reach: float = -seen.z * tan(deg_to_rad(camera.fov) / 2.0)
	return absf(seen.y) < reach * 0.96 and absf(seen.x) < reach * width / height * 0.98


func _bus_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(CartridgePreview.BUS))


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for something, in physics frames. Returns whether it came.
func _until(condition: Callable) -> bool:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return condition.call()


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().physics_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)
