extends GearCase
## The party laptop as a DAW (iteration 7, package K), in the game itself:
## in to the screen and back out to the party, the strips of the stage worked
## with real clicks, drags, the wheel and keys, an effect held on the FX tab,
## and SWITCH with an effect fired into it. The stage is reached through the
## laptop's `StageDesk`: package J's `Music` where it is there, the stand-in
## (which writes down what it was asked) where it is not; the tests read it
## back through the desk, and check the stand-in's calls too.

const CROWD_SEED: int = 3

var _laptop: Laptop
var _desk: StageDesk


func test_tab_or_a_click_on_the_screen_goes_in_to_the_daw_and_back() -> void:
	await _start()
	await _focus()
	check(not _laptop.daw, "focused, it starts at the glance: the party in view")
	check(_in_picture(Playground.DANCE_FLOOR_CENTER + Vector3(0.0, 1.0, 0.0)), "the crowd in it")
	_key(KEY_TAB)
	check(_laptop.daw, "Tab goes in to the screen")
	check(await _arrived(), "the camera moves in to it")
	check(_fills() > 0.8, "the screen nearly fills the picture (%.2f of its width)" % _fills())
	check(_whole_screen_in_picture(), "and the whole of it is in the picture")
	check(await _until(_steady), "the picture is held steady to read")
	_key(KEY_ESCAPE)
	await _frames(2)
	check(not _laptop.daw and _main.focused == _laptop, "Esc goes back to the glance, not away")
	check(await _arrived(), "the camera back over the laptop")
	_click("screen")
	check(_laptop.daw, "a click on the screen goes in to it as well")
	check(await _arrived(), "the camera moves in")
	_click("back")
	check(not _laptop.daw, "and THE PARTY on the screen goes back out")
	_key(KEY_TAB)
	check(_laptop.daw, "Tab, in")
	_key(KEY_TAB)
	check(not _laptop.daw, "Tab, out")
	_key(KEY_ESCAPE)
	await _frames(3)
	check(_main.focused == null, "Esc at the glance leaves the laptop")


func test_the_strips_set_level_mute_solo_filter_and_sends() -> void:
	await _start()
	await _in_to_the_daw()
	var tracks: Array[Dictionary] = _desk.tracks()
	check(tracks.size() >= 12, "a strip for every track of both sides (%d)" % tracks.size())
	var sides: Array[int] = []
	for track: Dictionary in tracks:
		if not sides.has(int(track["side"])):
			sides.append(int(track["side"]))
	eq(sides, [0, 1] as Array[int], "the left side's tracks first, then the right's")
	var one: Variant = tracks[7]["id"]
	var other: Variant = tracks[8]["id"]

	# A fader: dragged down, then the wheel up.
	var was: float = _desk.level(one)
	_press("fader:7")
	_move("fader:7", Vector2(0.0, 56.0))
	_release("fader:7")
	near(_desk.level(one), was - 0.2, 0.01, "dragging the fader down turns the track down")
	_wheel("fader:7", 2)
	near(_desk.level(one), was - 0.12, 0.01, "the wheel turns it up again a little")
	eq(_laptop.page.chosen, 7, "and that strip is the one the keys work on")

	# M and S, with the pointer.
	_click("mute:7")
	check(_desk.muted(one), "M mutes the track")
	_click("mute:7")
	check(not _desk.muted(one), "again lets it back in")
	_click("solo:8")
	check(_desk.soloed(other), "S solos one")
	_click("solo:8")
	check(not _desk.soloed(other), "and lets it go")

	# The filter and the sends, by the wheel; a double click puts one back.
	_wheel("filter:7", -3)
	check(_desk.filter(one) < -0.2, "the filter's wheel down closes a low-pass")
	_wheel("filter:7", 6)
	check(_desk.filter(one) > 0.0, "up through the middle, a high-pass")
	_press("filter:7", true)
	_release("filter:7")
	near(_desk.filter(one), 0.0, 0.0, "a double click puts it back to nothing")
	_wheel("echo:7", 4)
	near(_desk.send(one, StageDesk.ECHO), 0.32, 0.01, "the echo send")
	_wheel("space:7", 2)
	near(_desk.send(one, StageDesk.SPACE), 0.16, 0.01, "and the space send")

	# The keys: right chooses the next strip, M and S work it, up turns it up.
	_key(KEY_RIGHT)
	eq(_laptop.page.chosen, 8, "right chooses the next strip")
	_key(KEY_M)
	check(_desk.muted(other), "M mutes it")
	_key(KEY_M)
	_key(KEY_S)
	check(_desk.soloed(other), "S solos it")
	_key(KEY_S)
	var before: float = _desk.level(other)
	_key(KEY_DOWN)
	near(_desk.level(other), before - StageDesk.LEVEL * 0.05, 0.001, "down turns it down")
	if not _desk.real():
		for call: String in [
			"set_stage_level", "set_stage_mute", "set_stage_solo", "set_stage_filter"
		]:
			check(_said(call), "the stand-in was asked %s" % call)
		check(_said("set_stage_send %s echo 0.32" % one), "and for the echo send")


func test_an_effect_is_held_on_the_fx_tab_and_switch_brings_the_other_side_in() -> void:
	await _start()
	await _in_to_the_daw()
	_click("tab:fx")
	eq(_laptop.page.tab, DawPage.FX, "FX shows the effects")
	await _frames(2)
	_press("fx:glitch")
	await _frames(2)
	near(Music.get_param("fx"), 1.0, 0.0, "pressing GLITCH holds the glitch")
	_release("fx:glitch")
	await _frames(2)
	near(Music.get_param("fx"), 0.0, 0.0, "and letting go lets go")
	_key(KEY_9, true)
	await _frames(2)
	near(Music.get_param("slow"), 1.0, 0.0, "the number row holds its effect in here too")
	check(_laptop.page.pad(&"slow").held, "the pad is down")
	check(_no_hands(_laptop), "with no finger on it (iteration 17, package A)")
	_hover("fx:gate")
	var named: Callable = _pointed_says.bind("GATE")
	check(await _until(named), "the pad under the pointer is named: %s" % _pointed_line())
	_key(KEY_9, false)
	await _frames(2)
	near(Music.get_param("slow"), 0.0, 0.0, "up, it goes")
	_key(KEY_F)
	eq(_laptop.page.tab, DawPage.MIX, "F back to MIX")

	# SWITCH, with the glitch fired into it: held until the other side lands.
	var heard: int = _desk.side_heard()
	eq(heard, StageDesk.RIGHT, "the right side is heard at the start")
	_click("into:glitch")
	eq(_laptop.page.into, &"glitch", "GLITCH is chosen to go into the switch")
	_click("switch")
	check(_desk.switch_waiting(), "SWITCH waits for the next bar line")
	await _frames(2)
	near(Music.get_param("fx"), 1.0, 0.0, "with the glitch held into it")
	var landed: Callable = func() -> bool: return _desk.side_heard() != heard
	check(await _until(landed), "the other side comes in")
	var over: Callable = func() -> bool: return Music.get_param("fx") == 0.0
	check(await _until(over), "and the glitch lets go as it does")
	# Space is SWITCH too, on the keys.
	_click("into:none")
	_key(KEY_SPACE)
	check(_desk.switch_waiting(), "Space switches as well")
	var back: Callable = func() -> bool: return _desk.side_heard() == heard
	check(await _until(back), "and the right side is back")
	if not _desk.real():
		check(_said("switch_side false"), "the stand-in was asked to switch")


# --- helpers ---


func _start() -> void:
	var song: Song = Song.new()
	song.tempo = 150.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_laptop = _main.laptop
	_desk = _laptop.desk
	_gear = _laptop
	await get_tree().process_frame
	await get_tree().physics_frame


func _focus() -> void:
	_main.focus(_laptop)
	check(await _arrived(), "the camera gets to the laptop's view")


func _in_to_the_daw() -> void:
	await _focus()
	_laptop.show_daw(true)
	check(await _arrived(), "the camera gets in to the screen")
	await _frames(2)


## Wait for the camera to get to the view the laptop is in now.
func _arrived() -> bool:
	var reached: Callable = func() -> bool:
		var view: Vector3 = _laptop.global_transform * _laptop.close_view.from
		return _main.rig.camera.global_position.distance_to(view) < 0.03
	return await _until(reached)


func _steady() -> bool:
	return PostFx.steady > 0.5


## How much of the picture's width the screen takes, at the game's shape.
func _fills() -> float:
	var corners: Array[Vector2] = _corners()
	return absf(corners[1].x - corners[0].x) / 2.0


func _whole_screen_in_picture() -> bool:
	for corner: Vector2 in _corners():
		if absf(corner.x) > 1.0 or absf(corner.y) > 1.0:
			return false
	return true


## The screen's four corners through the lens, -1 to 1 across and up.
func _corners() -> Array[Vector2]:
	var camera: Camera3D = _main.rig.camera
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	var middle: Vector3 = LaptopBody.screen_middle()
	var up: Vector3 = Basis(Vector3.RIGHT, LaptopBody.LID_OPEN) * Vector3.FORWARD
	var half: Vector2 = LaptopBody.SCREEN_SIZE / 2.0
	var found: Array[Vector2] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var local: Vector3 = middle + Vector3.RIGHT * half.x * corner.x + up * half.y * corner.y
		var seen: Vector3 = (
			camera.global_transform.affine_inverse() * (_laptop.global_transform * local)
		)
		var reach: float = -seen.z * tan(deg_to_rad(camera.fov) / 2.0)
		found.append(Vector2(seen.x / (reach * width / height), seen.y / reach))
	return found


## Whether the stand-in was asked something starting so.
func _said(start: String) -> bool:
	for call: String in _desk.calls:
		if call.begins_with(start):
			return true
	return false
