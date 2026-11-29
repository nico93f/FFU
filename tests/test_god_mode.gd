extends GearCase
## The god mode panel (iteration 12, package A): Tab opens it on foot over a
## game that goes on; its rows are pressed with a real pointer and real keys;
## every entry of the sandbox does what its key does; a slider turns a tuned
## number and goes back to its default; "all as it was" undoes it all; a
## level is loaded in a running game; and a game that never opens it is as
## before. The glitches have a file of their own (`test_glitches.gd`).

const CROWD_SEED: int = 3
const GUESTS: int = 24
const SCRATCH: String = "res://.shots/tests/god_mode"
const IN_THE_STUDIO: Vector3 = Vector3(0.0, 0.0, 16.6)


## A feature that adds itself to the panel, as any node may: one entry of
## each kind, on a page of its own.
class Feature:
	extends Node
	var on: bool = false
	var level: float = 2.0
	var option: int = 1
	var pressed: int = 0
	var held: bool = false
	var settled: int = 0

	func _init() -> void:
		add_to_group(GodBook.GROUP)

	func god_entries(book: GodBook) -> void:
		book.page("TEST", "A page a test added.")
		book.section("A section")
		book.switch(&"test.switch", "A switch", is_on, turn).keyed("K").held(hold).said("About.")
		book.slider(&"test.slider", "A slider", 0.0, 10.0, get_level, set_level).after(settle)
		book.choice(&"test.choice", "A choice", ["ONE", "TWO", "THREE"], get_option, set_option)
		book.button(&"test.button", "A button", press).called("DO").when(why_not)
		book.section("Folded", true)
		book.info(&"test.info", "Some words", words)

	func is_on() -> bool:
		return on

	func turn(to: bool) -> void:
		on = to

	func hold(down: bool) -> void:
		held = down

	func get_level() -> float:
		return level

	func set_level(to: float) -> void:
		level = to

	func settle() -> void:
		settled += 1

	func get_option() -> int:
		return option

	func set_option(to: int) -> void:
		option = to

	func press() -> void:
		pressed += 1

	func why_not() -> String:
		return "the switch is on" if on else ""

	func words() -> String:
		return "pressed %d" % pressed


var _god: GodMode
var _feature: Feature
var _sandbox: Sandbox
var _crowd: Crowd
var _player: Player


func test_tab_opens_it_on_foot_over_a_game_that_goes_on_and_gear_keeps_it_away() -> void:
	await _start()
	check(not _god.is_open(), "shut at the start")
	check(not _god.panel.is_processing(), "and it costs nothing: the panel does not process")
	check(not _god.is_processing(), "nor does the god mode")
	var hinted: Callable = func() -> bool: return _main.hud.prompt().contains("TAB  god mode")
	check(await _until(hinted), "the hint line names its key")
	check(not _main.hud.prompt().contains("\n"), "and is one line now")
	await _tap(Controls.GOD_MODE)
	check(_god.is_open(), "Tab opens it")
	check(_god.panel.visible, "and it shows")
	eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "the pointer is free for it")
	# The game goes on: the song plays, and the player walks.
	var step: int = Music.step
	check(await _until(func() -> bool: return Music.step != step), "the song goes on")
	var from: Vector3 = _player.global_position
	Input.action_press(Controls.MOVE_FORWARD)
	var walked: Callable = func() -> bool: return _player.global_position.distance_to(from) > 0.3
	check(await _until(walked), "and the player still walks")
	Input.action_release(Controls.MOVE_FORWARD)
	# An arrow is the panel's: it chooses, and nobody walks on it.
	var chosen: GodEntry = _god.panel.chosen_entry()
	for down: bool in [true, false]:
		var arrow: InputEventKey = InputEventKey.new()
		arrow.keycode = KEY_DOWN
		arrow.physical_keycode = KEY_DOWN
		arrow.pressed = down
		Input.parse_input_event(arrow)
		await _frames(2)
		if down:
			check(_god.panel.chosen_entry() != chosen, "the down arrow moves to the next row")
			check(not Input.is_action_pressed(Controls.MOVE_BACK), "and is not a step back")
	# The sandbox's keys still work while it is up.
	var things: int = _sandbox.pool.things.size()
	await _tap(Controls.NEW_THING)
	eq(_sandbox.pool.things.size(), things + 1, "T still drops a thing while it is up")
	_key(KEY_ESCAPE)
	check(not _god.is_open(), "Esc closes it")
	await _tap(Controls.GOD_MODE)
	await _tap(Controls.GOD_MODE)
	check(not _god.is_open(), "and so does Tab")
	check(await _until(func() -> bool: return not _god.panel.visible), "it goes away")
	check(not _god.panel.is_processing(), "and rests again")
	# At a piece of gear Tab is the gear's.
	_main.focus(_main.studio.drums)
	await _frames(2)
	await _tap(Controls.GOD_MODE)
	check(not _god.is_open(), "at an instrument Tab does not open it")
	_main.leave()
	await _frames(2)
	_god.open("WORLD")
	eq(_god.panel.page_name(), "WORLD", "it opens on a page by name")
	_main.focus(_main.studio.drums)
	check(await _until(func() -> bool: return not _god.is_open()), "focusing on gear puts it away")
	_main.leave()
	# With everything over the picture hidden it is gone too.
	_god.open()
	await _tap(Controls.HIDE_UI)
	check(await _until(func() -> bool: return not _god.is_open()), "F1 hides it with the rest")
	check(not _god.may_open(), "and Tab does not open what would not be seen")
	await _tap(Controls.HIDE_UI)
	check(_god.may_open(), "until F1 shows everything again")
	_end()


func test_a_feature_adds_itself_and_its_rows_are_worked_with_the_pointer_and_the_keys() -> void:
	await _start()
	var page: GodBook.Page = _god.book.page_called("test")
	check(page != null, "a node of the group has its page")
	eq(page.sections, PackedStringArray(["A section", "Folded"]), "with its sections")
	eq(_god.book.entries_in(page, "A section").size(), 4, "and its entries")
	eq(_god.says(&"test.switch"), "A switch: OFF  [K]", "an entry says itself in a line")
	_god.open()
	# A switch: a click flips it, and its HOLD pad holds while the button is down.
	_click_on("test.switch")
	check(_feature.on, "a click on a switch flips it")
	eq(_god.panel.page_name(), "TEST", "its page was turned to")
	eq(_god.value(&"test.switch"), true, "and the book reads it")
	_mouse_at("test.switch:hold", MOUSE_BUTTON_LEFT, true)
	check(_feature.held, "the HOLD pad holds while the button is down")
	check(_feature.on, "without flipping the switch")
	_mouse_at("test.switch:hold", MOUSE_BUTTON_LEFT, false)
	check(not _feature.held, "and lets go with it")
	# A button that cannot be used now says why, and does nothing.
	_click_on("test.button")
	eq(_feature.pressed, 0, "a button that cannot be used is not pressed")
	eq(_god.says(&"test.button"), "A button:   (the switch is on)", "and says why")
	_click_on("test.switch")
	_click_on("test.button")
	eq(_feature.pressed, 1, "once it can, a click presses it")
	# A slider: dragged along its track, and settled when it is let go of.
	_mouse_at("test.slider:at:0.2", MOUSE_BUTTON_LEFT, true)
	near(_feature.level, 2.0, 0.15, "a press on a slider's track puts it there")
	_drag_to("test.slider:at:0.8")
	near(_feature.level, 8.0, 0.15, "and it follows the pointer")
	eq(_feature.settled, 0, "nothing is settled while it is dragged")
	_mouse_at("test.slider:at:0.8", MOUSE_BUTTON_LEFT, false)
	eq(_feature.settled, 1, "but once, as it is let go of")
	check(_god.book.find(&"test.slider").is_changed(), "it is marked as changed")
	_mouse_at("test.slider:row", MOUSE_BUTTON_RIGHT, true)
	near(_feature.level, 2.0, 0.001, "a right click puts it back to its default")
	# A choice: its arrows step it, round and round.
	_click_on("test.choice:more")
	eq(_feature.option, 2, "a choice's right arrow is the next option")
	_click_on("test.choice:more")
	eq(_feature.option, 0, "round to the first")
	_click_on("test.choice:less")
	eq(_feature.option, 2, "and its left arrow back")
	# The keys alone.
	check(_god.panel.choose(_god.book.find(&"test.switch")), "the keys are put on a row")
	_key(KEY_ENTER)
	check(_feature.on, "Enter flips a switch")
	_key(KEY_LEFT)
	check(not _feature.on, "left switches it off")
	_key(KEY_DOWN)
	eq(_god.panel.chosen_entry().id, &"test.slider", "down is the next row")
	_key(KEY_RIGHT)
	near(_feature.level, 2.5, 0.001, "right is a step up (a twentieth of its travel)")
	_key_with_shift(KEY_RIGHT)
	near(_feature.level, 7.5, 0.001, "with Shift ten of them")
	_key(KEY_BACKSPACE)
	near(_feature.level, 2.0, 0.001, "Backspace is back to default")
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	eq(_feature.option, 0, "right on a choice is its next option")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	eq(_feature.pressed, 2, "Enter presses a button")
	# A folded section opens on its heading; the page turns on comma and full stop.
	check(_god.panel.point_of("test.info:row") != Vector2.INF, "an entry folded away is found")
	eq(_god.panel.chosen_entry().id, &"test.info", "its section unfolded")
	eq(_god.says(&"test.info"), "Some words: pressed 2", "and says its words")
	_key(KEY_COMMA)
	eq(_god.panel.page_name(), "TUNE", "comma is the page before")
	_key(KEY_PERIOD)
	_key(KEY_PERIOD)
	eq(_god.panel.page_name(), "THINGS", "full stop the next, round to the first")
	_click_on("tab:GUESTS")
	eq(_god.panel.page_name(), "GUESTS", "and a click on a tab turns to it")
	# Slash finds by name across every page.
	_key(KEY_SLASH)
	for code: Key in [KEY_S, KEY_L, KEY_I, KEY_D]:
		_key(code)
	check(_god.panel.typing, "slash types what to find")
	eq(_god.panel.finding, "slid", "the letters go to it")
	check(not Input.is_action_pressed(Controls.MOVE_BACK), "and nobody walks on them")
	_key(KEY_ENTER)
	eq(_god.panel.chosen_entry().id, &"test.slider", "what was found is chosen")
	_key(KEY_ESCAPE)
	eq(_god.panel.finding, "", "Esc gives the search up")
	check(_god.is_open(), "and only then closes")
	_end()


func test_the_sandbox_s_entries_do_what_its_keys_do() -> void:
	await _start()
	# Things: the kind and the number chosen are what T drops too.
	var before: int = _sandbox.pool.things.size()
	check(_god.press(&"things.drop"), "drop things")
	eq(_sandbox.pool.things.size(), before + 1, "one thing, as T")
	var kegs: int = ThingKinds.IDS.find(&"keg") + 1
	check(_god.set_value(&"things.kind", kegs), "a kind is chosen")
	check(_god.set_value(&"things.count", 3.0), "and how many")
	eq(_god.says(&"things.kind"), "Which: keg", "the panel says which")
	await _tap(Controls.NEW_THING)
	var dropped: Array[Thing] = _sandbox.pool.things.slice(before + 1)
	eq(dropped.size(), 3, "T drops as many as the panel chose")
	for thing: Thing in dropped:
		eq(thing.kind.id, &"keg", "of the kind it chose")
	check(_god.press(&"things.rain"), "it rains")
	var rained: Callable = func() -> bool: return _sandbox.pool.things.size() >= before + 8
	check(await _until(rained), "a rain of things")
	check(_god.press(&"things.rain"), "it stops")
	await _frames(3)
	var after_rain: int = _sandbox.pool.things.size()
	await wall_seconds(0.5)
	eq(_sandbox.pool.things.size(), after_rain, "and no more fall")
	check(not _sandbox.is_processing(), "the sandbox rests again")
	# Guests.
	check(_god.press(&"guests.drop"), "a guest drops in")
	eq(_crowd.invited(), 1, "as Y")
	eq(_god.says(&"guests.drop"), "Drop a guest in: 1 of 40  [Y]", "and the panel counts them")
	check(_god.press(&"guests.knock"), "everybody is knocked over")
	# (All but the few a thing lies against, who are lent no body.)
	check(_crowd.bodies_loose() > GUESTS / 2, "off their feet (%d)" % _crowd.bodies_loose())
	check(_god.press(&"guests.home"), "the extras are sent away")
	eq(_crowd.invited(), 0, "and are gone")
	eq(_crowd.bodies_loose(), 0, "everybody on their feet again")
	check(_god.set_value(&"guests.count", 40.0), "how many guests")
	eq(_crowd.aliens.size(), 40, "the crowd is made again with as many")
	eq(_crowd.crowd_seed, CROWD_SEED, "from its seed")
	check(_god.press(&"guests.seed"), "other guests")
	check(_crowd.crowd_seed != CROWD_SEED, "from another seed")
	eq(_crowd.aliens.size(), 40, "as many")
	# Gravity, with G, and the lift-off, with L.
	check(_god.set_value(&"gravity", 1), "gravity is chosen")
	near(Gravity.wanted, Gravity.LOW, 0.001, "low")
	await _tap(Controls.GRAVITY_NEXT)
	eq(_god.value(&"gravity"), 2, "G moves the same choice on")
	check(_god.set_value(&"liftoff.bars", 4.0), "the lift-off's length")
	await _tap(Controls.LIFT_OFF)
	check(Liftoff.active, "L starts the moment")
	near(Liftoff.bars, 4.0, 0.001, "of the length the panel chose")
	eq(_god.value(&"liftoff"), true, "the switch is on")
	check(not _god.set_value(&"gravity", 0), "gravity is the moment's meanwhile")
	check(_god.press(&"liftoff"), "and the switch ends it")
	check(not Liftoff.active, "as L does")
	# The hall's light.
	check(_god.set_value(&"lights", 0.6), "the dimmer")
	near(ClubLook.dimmer, 0.6, 0.001, "is the hall's")
	await _tap(Controls.LIGHTS_UP)
	near(float(_god.value(&"lights")), 0.7, 0.001, "and its keys move the slider")
	check(_god.press(&"lights.house"), "house lights")
	near(ClubLook.dimmer, 1.0, 0.001, "all the way up")
	check(_god.press(&"lights.house"), "and off")
	near(ClubLook.dimmer, 0.7, 0.001, "back to where the dimmer was")
	# The laptop's effects: latched, and held.
	check(_god.press(&"fx.crush"), "an effect is latched")
	check(_main.deck.is_held(&"crush"), "it is held")
	await _frames(3)
	near(Music.get_param("crush"), 1.0, 0.001, "and on")
	await wall_seconds(0.3)
	check(_main.deck.is_held(&"crush"), "and stays on")
	_god.open()
	_mouse_at("fx.gate:hold", MOUSE_BUTTON_LEFT, true)
	check(_main.deck.is_held(&"gate"), "the HOLD pad holds another while the button is down")
	_mouse_at("fx.gate:hold", MOUSE_BUTTON_LEFT, false)
	check(not _main.deck.is_held(&"gate"), "and lets it go")
	check(_main.deck.is_held(&"crush"), "the latched one is still on")
	_god.close()
	check(_god.press(&"fx.crush"), "switched off")
	check(not _main.deck.is_held(&"crush"), "it is let go of")
	# From the studio the party's effects are out of reach, but one that was
	# latched can be switched off from anywhere.
	check(_god.press(&"fx.lows"), "one latched in the hall")
	_player.stand(IN_THE_STUDIO)
	await _frames(3)
	check(not _god.press(&"fx.highs"), "from the studio no effect is latched")
	check(_god.says(&"fx.highs").contains("not in here"), "and its row says why")
	check(_god.press(&"fx.lows"), "but the one that is latched is switched off from in there")
	check(not _main.deck.is_held(&"lows"), "and let go of")
	_player.stand(Vector3(0.0, 0.0, 8.0))
	await _frames(3)
	# The stage's side, the song, and everything over the picture.
	check(_god.set_value(&"stage.side", Track.LEFT), "the stage's side")
	check(Music.switch_waiting(), "is switched on the next bar line, as X")
	check(_god.set_value(&"stage.side", Track.RIGHT), "asked back")
	check(not Music.switch_waiting(), "it is called off")
	var song: String = Music.song.name
	_sandbox.songs.shipped_dir = SCRATCH.path_join("songs")
	_sandbox.songs.factory_dir = SCRATCH.path_join("none")
	_sandbox.songs.own_dir = SCRATCH.path_join("none")
	var next: Song = Song.new()
	next.name = "The next one"
	eq(next.save_file(SCRATCH.path_join("songs/the-next-one.json")), OK, "a song to find")
	check(_god.press(&"song.next"), "the next song")
	check(Music.song.name != song, "is loaded, as N")
	check(_god.press(&"song.list"), "the list of songs")
	check(_main.picker.showing, "opens")
	_main.picker.close()
	check(_god.press(&"hide_ui"), "everything over the picture")
	check(not _main.hud.visible, "is hidden, as F1")
	check(_god.press(&"hide_ui"), "and back")
	check(_main.hud.visible, "shown again")
	# Put everything back, pinned at the foot of every page.
	check(_god.book.find(&"put_back").pinned, "put everything back is pinned")
	_god.open()
	_click_on("put_back")
	eq(_sandbox.gravity, 0, "a click on it does what H does")
	_end()


func test_a_slider_turns_a_tuned_number_and_goes_back_to_its_default() -> void:
	await _start()
	var default: float = Player.JUMP_SPEED
	eq(Tunables.tuned(), 0, "nothing is tuned to begin with")
	# The page is filled when it is first looked at.
	_god.open("TUNE")
	var entry: GodEntry = _god.book.find(&"tune.Player.JUMP_SPEED")
	check(entry != null, "every tuned number has an entry")
	if entry == null:
		_end()
		return
	near(float(entry.first), default, 0.0001, "whose default is the code's")
	check(not entry.about.is_empty(), "and which says what the code says of it")
	_mouse_at("tune.Player.JUMP_SPEED:at:1.0", MOUSE_BUTTON_LEFT, true)
	_mouse_at("tune.Player.JUMP_SPEED:at:1.0", MOUSE_BUTTON_LEFT, false)
	near(Player.JUMP_SPEED, entry.highest, 0.001, "dragged to its top, the number is the game's")
	check(Player.JUMP_SPEED > default, "which is more than it was")
	eq(Tunables.tuned(), 1, "one number is tuned")
	check(entry.is_changed(), "and marked")
	eq(_god.says(&"tune.count"), "Not their defaults: 1 number", "the page counts them")
	# Kept: written as the tuning file writes it.
	_god.tuning.keep_path = SCRATCH.path_join("kept-%d.ini" % OS.get_process_id())
	check(_god.press(&"tune.keep"), "keep them")
	var kept: String = FileAccess.get_file_as_string(_god.tuning.keep_path)
	check(kept.contains("[Player]"), "the file has its group")
	check(kept.contains("JUMP_SPEED = "), "and the number")
	eq(Tunables.diff_text(kept).count("->"), 1, "which the tuning tools read as one change")
	_key(KEY_BACKSPACE)
	near(Player.JUMP_SPEED, default, 0.0001, "Backspace on it is the code's default again")
	eq(Tunables.tuned(), 0, "and nothing is tuned")
	# A range is a slider for each end.
	check(_god.set_value(&"tune.Gaze.GLANCE_FOR.1", 2.5), "the second number of a range")
	near(Gaze.GLANCE_FOR.y, 2.5, 0.0001, "is set")
	near(Gaze.GLANCE_FOR.x, 0.3, 0.0001, "and the first left alone")
	# A number the crowd copies when it is made: the crowd is made again once
	# the change is over, not on the way.
	var first: Alien = _crowd.aliens[0]
	var apart: GodEntry = _god.book.find(&"tune.GuestFloor.PACKED_ASIDE")
	check(apart != null, "a number of where the guests stand")
	if apart != null:
		check(apart.set_to(float(apart.first) * 0.5), "is changed")
		check(is_instance_valid(first), "the crowd is not made again on the way")
		apart.settle()
		check(not is_instance_valid(first), "but when the change is over")
		eq(_crowd.aliens.size(), GUESTS, "as many guests")
		eq(_crowd.crowd_seed, CROWD_SEED, "from the same seed")
	check(_god.press(&"tune.reset"), "all numbers back")
	eq(Tunables.tuned(), 0, "none is tuned")
	near(Gaze.GLANCE_FOR.y, 1.0, 0.0001, "the range is as the code has it")
	# What a slider left is put back when the game goes.
	check(_god.set_value(&"tune.Player.JUMP_SPEED", default + 1.0), "left tuned")
	_end()
	await _frames(2)
	near(Player.JUMP_SPEED, default, 0.0001, "the game gone, the number is the code's again")


func test_the_sliders_and_the_tuning_file_live_together() -> void:
	var default: float = Player.JUMP_SPEED
	# (A file of this process's own: the test may run several times side by side.)
	var file: String = "tuning-%d.ini" % OS.get_process_id()
	var path: String = _write(file, "[Player]\nJUMP_SPEED = 8\n")
	var tuner: Tuner = Tuner.wanted(PackedStringArray(["--tune=" + path]))
	await _start()
	tuner.join(_main)
	near(Player.JUMP_SPEED, 8.0, 0.0001, "with --tune the file's number is the game's")
	# A slider speaks after the file: its number holds while the file is not saved.
	check(_god.set_value(&"tune.Player.JUMP_SPEED", 9.0), "a slider moves the same number")
	near(Player.JUMP_SPEED, 9.0, 0.0001, "and it is the game's")
	eq(tuner.look(), -1, "the file, looked at again unchanged, is not applied")
	near(Player.JUMP_SPEED, 9.0, 0.0001, "so it does not fight the slider")
	# The file, saved again, speaks last.
	_write(file, "[Player]\nJUMP_SPEED = 7\n")
	check(tuner.look() >= 1, "saved again, the file is applied")
	near(Player.JUMP_SPEED, 7.0, 0.0001, "and every number is as it says")
	near(float(_god.value(&"tune.Player.JUMP_SPEED")), 7.0, 0.0001, "the slider shows it")
	# All as it was: the numbers the game started with are the file's.
	check(_god.set_value(&"tune.Player.JUMP_SPEED", 9.0), "the slider again")
	_god.all_as_it_was()
	near(Player.JUMP_SPEED, 7.0, 0.0001, "all as it was is as the file has it")
	# Back to default on the slider itself is the code's default.
	check(_god.book.find(&"tune.Player.JUMP_SPEED").reset(), "back to default on the slider")
	near(Player.JUMP_SPEED, default, 0.0001, "is the code's number")
	check(tuner.look(true) >= 1, "until the file is read again (F5)")
	near(Player.JUMP_SPEED, 7.0, 0.0001, "which sets what it says")
	_end()
	await _frames(2)
	near(Player.JUMP_SPEED, default, 0.0001, "the game gone, the tuner has put every number back")


func test_the_toys_are_switched_on_and_back() -> void:
	await _start()
	# The guest in front becomes a star.
	_player.stand(Vector3(0.0, 0.0, 6.0))
	var guest: Alien = _crowd.aliens[0]
	_crowd.move(guest, Vector3(0.0, 0.0, 5.2), PI)
	await _frames(3)
	eq(_god.toys.in_front(), guest, "the guest in front of the player")
	check(_god.press(&"guests.star"), "is made a star")
	check(_crowd.stars.spot_of(guest) >= 0, "of a star spot")
	check(guest.star != null, "and dances as one")
	# Everybody a great dancer, and as they come again.
	check(_god.set_value(&"guests.dancers", 3), "everybody dances great")
	var great: int = 0
	var dancers: int = 0
	for index: int in _crowd.aliens.size():
		# (The lobby's guests stand about: they do not dance.)
		if _crowd.plan.gathered[index] == Vector3.INF:
			dancers += 1
			great += 1 if _crowd.aliens[index].style.skill == DanceStyle.Skill.GREAT else 0
	eq(great, dancers, "every dancer is a great dancer")
	eq(_crowd.aliens.size(), GUESTS, "the same crowd, made again")
	check(_god.set_value(&"guests.dancers", 0), "as they come")
	var plain: int = 0
	for alien: Alien in _crowd.aliens:
		plain += 1 if alien.style.skill == DanceStyle.Skill.PLAIN else 0
	check(plain > 0, "there are plain dancers again (%d)" % plain)
	# The old stare.
	var again: Vector2 = Gaze.GLANCE_AGAIN
	_player.stand(Vector3(0.0, 0.0, 6.0))
	var near_one: Alien = _crowd.aliens[1]
	_crowd.move(near_one, Vector3(0.6, 0.0, 4.9), PI)
	check(_god.press(&"guests.stare"), "the old stare")
	var stared: Callable = func() -> bool: return near_one.gaze.on_player
	check(await _until(stared), "a guest near the player stares at them")
	await wall_seconds(1.5)
	check(near_one.gaze.on_player, "and goes on staring")
	check(_god.press(&"guests.stare"), "switched off")
	eq(Gaze.GLANCE_AGAIN, again, "the glances are as they were")
	check(await _until(func() -> bool: return not near_one.gaze.on_player), "and it looks away")
	# The world's speed: the song stays.
	check(_god.set_value(&"world.speed", 0.5), "the world at half speed")
	near(Engine.time_scale, 0.5, 0.001, "time is slower")
	# A bar of the song, from one bar line to the next, by the clock on the wall.
	var bar: Array[int] = [Music.bar_count]
	var next_bar: Callable = func() -> bool: return Music.bar_count > bar[0]
	check(await _until(next_bar), "the song plays on")
	var began: int = Time.get_ticks_msec()
	bar[0] = Music.bar_count
	check(await _until(next_bar), "and on")
	var took: float = (Time.get_ticks_msec() - began) / 1000.0 * Music.song.tempo / 240.0
	check(took < 1.5, "at its own speed (a bar took %.2f bars of time)" % took)
	check(_god.book.find(&"world.speed").reset(), "back to default")
	near(Engine.time_scale, 1.0, 0.001, "time is as it was")
	# What a frame costs, and the tricks that keep it short.
	check(_god.press(&"bench"), "the bench line")
	check(_god.toys.bench.visible, "shows")
	check(
		_god.toys.bench.says().contains("near"), "who is near and far: %s" % _god.toys.bench.says()
	)
	check(_god.press(&"bench"), "and is put away")
	check(not _god.toys.bench.visible, "hidden")
	check(not _god.toys.bench.is_processing(), "and at rest")
	check(_crowd.far.culls, "the far crowd is drawn only where it is seen")
	check(_god.press(&"cost.cull"), "that is switched off")
	check(not _crowd.far.culls, "to see what it saves")
	check(_god.book.find(&"cost.cull").is_changed(), "and marked")
	check(_god.press(&"cost.cull"), "and on again")
	check(_crowd.far.culls, "as it was")
	_end()


func test_all_as_it_was_puts_back_everything_the_panel_changed() -> void:
	await _start()
	var things: int = _sandbox.pool.things.size()
	var jump: float = Player.JUMP_SPEED
	_god.open("TUNE")
	for id: StringName in [&"things.rain", &"fx.lows", &"guests.stare", &"bench", &"cost.rough"]:
		check(_god.press(id), "%s is switched" % id)
	for id: StringName in [&"glitch.frames", &"glitch.lost", &"glitch.lag", &"glitch.trip"]:
		check(_god.press(id), "%s is switched on" % id)
	check(_god.set_value(&"gravity", 2), "gravity nearly none")
	check(_god.set_value(&"lights", 0.9), "the lights up")
	check(_god.set_value(&"world.speed", 2.0), "the world twice as fast")
	check(_god.set_value(&"things.count", 5.0), "five things at once")
	check(_god.set_value(&"liftoff.bars", 16.0), "a long lift-off")
	check(_god.set_value(&"tune.Player.JUMP_SPEED", jump + 2.0), "a number tuned")
	check(_god.set_value(&"glitch.frames.strength", 1.0), "a glitch as hard as it goes")
	check(_god.press(&"guests.drop"), "a guest dropped in")
	check(_god.press(&"things.drop"), "things dropped")
	await _frames(4)
	check(_god.book.changed() >= 14, "the panel counts what is changed (%d)" % _god.book.changed())
	check(DanceClock.now().hold > 0.0, "the bodies are on a few frames")
	check(_god.book.find(GodMode.ALL_BACK).pinned, "all as it was is pinned at the panel's foot")
	_click_on(String(GodMode.ALL_BACK))
	await _frames(3)
	eq(_god.book.changed(), 0, "nothing is changed any more")
	check(not _sandbox.raining, "the rain has stopped")
	check(not _main.deck.is_held(&"lows"), "the effect is let go of")
	check(not _god.toys.staring(), "nobody stares")
	check(not _god.toys.benching(), "the bench line is away")
	check(_crowd.far.roughens, "the trick is on again")
	check(not _god.glitches.anything(), "no glitch is going")
	near(DanceClock.now().hold, 0.0, 0.0001, "the dances' clock is the song's")
	near(DanceClock.now().behind, 0.0, 0.0001, "to the beat")
	check(not _god.glitches.fx.visible, "the picture's pass is hidden")
	eq(_sandbox.gravity, 0, "gravity is normal")
	near(ClubLook.dimmer, ClubLook.DEFAULT, 0.001, "the lights are where they started")
	near(Engine.time_scale, 1.0, 0.001, "time is as it was")
	eq(_sandbox.thing_count, 1, "one thing at a time")
	near(_sandbox.moment_bars, Sandbox.MOMENT_BARS, 0.001, "the lift-off as long as it was")
	near(Player.JUMP_SPEED, jump, 0.0001, "the number is the code's")
	eq(_crowd.invited(), 0, "the guest dropped in is gone")
	eq(_sandbox.pool.things.size(), things, "and the things are the ones that lay about")
	_end()


func test_another_level_is_loaded_in_a_running_game() -> void:
	await _start()
	check(GodMode.level_names().has("shady_club"), "the levels there are")
	var song: String = Music.song.to_json()
	_god.open("WORLD")
	var levels: PackedStringArray = _god.book.find(&"level").options
	check(_god.set_value(&"level", levels.find("shady_club")), "a level is chosen")
	check(_god.says(&"level.load").contains("now: playground"), "the panel says where the game is")
	var old: int = _main.get_instance_id()
	check(_god.press(&"level.load"), "and loaded")
	var arrived: Callable = func() -> bool:
		for child: Node in get_children():
			if child.get_instance_id() != old and child.scene_file_path == MAIN.resource_path:
				return child.is_node_ready()
		return false
	check(await _until(arrived), "the game is built again")
	await _frames(2)
	check(not is_instance_id_valid(old), "the old game is gone")
	for child: Node in get_children():
		if child.scene_file_path == MAIN.resource_path:
			_main = child
	var level: Level = _main.get("level")
	eq(level.path.get_file(), "shady_club.json", "in the other place")
	check(_main.get("god").is_open(), "with the panel up again")
	eq(_main.get("god").panel.page_name(), "WORLD", "on the page it was on")
	check(Music.playing, "the party's song plays on")
	eq(Music.song.to_json(), song, "and is the same song")
	_end()


func test_a_game_that_never_opens_the_panel_is_as_before() -> void:
	await _start()
	await _frames(5)
	check(not _god.panel.visible, "the panel is hidden")
	check(not _god.panel.is_processing(), "and does not process")
	check(not _god.is_processing(), "nor does the god mode")
	check(not _god.glitches.is_processing(), "nor the glitches")
	check(not _god.glitches.fx.is_processing(), "nor their picture")
	check(not _god.glitches.fx.visible, "which is hidden")
	check(not _sandbox.is_processing(), "the sandbox has no frame of its own either")
	for page: GodBook.Page in _god.book.pages:
		if page.name == GodTuning.PAGE:
			eq(page.entries.size(), 0, "the tuned numbers' page is not filled")
	var clock: DanceClock = DanceClock.now()
	near(clock.hold, 0.0, 0.0001, "the bodies are given every frame")
	near(clock.beat, clock.song_beat, 0.0001, "of the song's own beat")
	check(clock.pose_step > 0.0, "a frame at a time")
	eq(clock.pose_steps, 1, "once")
	eq(Tunables.tuned(), 0, "no number is tuned")
	near(Engine.time_scale, 1.0, 0.0001, "time is the world's own")
	eq(_main.deck.held(), [] as Array[StringName], "no effect is held")
	eq(_god.book.changed(), 0, "and the panel has changed nothing")
	_end()


# --- helpers ---


func _start() -> void:
	ClubLook.reset()
	var song: Song = Song.new()
	song.name = "Party"
	for step: int in [0, 4, 8, 12]:
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	_feature = Feature.new()
	_main.add_child(_feature)
	add_child(_main)
	_god = _main.god
	_sandbox = _main.sandbox
	_crowd = _main.room.crowd
	_player = _main.player
	_crowd.populate(GUESTS, CROWD_SEED)
	# What "all as it was" goes back to is the crowd of this test.
	_god.book.find(&"guests.count").back_to(float(GUESTS))
	_player.stand(Vector3(0.0, 0.0, 8.0))
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame


func _end() -> void:
	if is_instance_valid(_main):
		_main.queue_free()
	ClubLook.reset()
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _write(file: String, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
	var path: String = SCRATCH.path_join(file)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	return path


## A mouse button on something of the panel, by its id (`GodPanel`).
func _mouse_at(what: String, button: MouseButton, pressed: bool) -> void:
	var at: Vector2 = _god.panel.capture_point("god/" + what)
	check(at != Vector2.INF, "%s is on the panel" % what)
	if at == Vector2.INF:
		return
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _click_on(what: String) -> void:
	_mouse_at(what, MOUSE_BUTTON_LEFT, true)
	_mouse_at(what, MOUSE_BUTTON_LEFT, false)


## The pointer moved onto something of the panel with the button held.
func _drag_to(what: String) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _god.panel.capture_point("god/" + what)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)


func _key_with_shift(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = true
		event.pressed = down
		get_viewport().push_input(event, true)
