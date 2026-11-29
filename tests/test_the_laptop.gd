extends GearCase
## The laptop and its whole-song effects, in the game itself: walking up to
## it and seeing the party, its keys holding the effects through `Music`
## (with the pointer, the computer keyboard and fingers on them), the
## pictures coming and going with the sound, the crowd held still and spun
## back, the spin-back starting the song again, and the number keys on foot.

const CROWD_SEED: int = 3
## How long the engine may take to report something, in seconds: it runs in
## real time, mixes about a tenth of a second at a time headless, and
## `Music` holds its reports back by the output delay.
const HEARD_SECONDS: float = 3.0

var _laptop: Laptop
var _deck: Deck


func test_walking_up_to_the_laptop_the_camera_shows_the_whole_party() -> void:
	await _start()
	var player: Player = _main.player
	player.global_position = _laptop.global_transform * Vector3(0.0, 0.0, 1.4)
	await _physics(5)
	check(_main.nearest_in_reach() == _laptop, "the laptop is in reach behind it")
	var prompted: Callable = func() -> bool: return _main.hud.prompt().contains("play the effects")
	check(await _until(prompted), "and the prompt says what E does there")
	await _tap(Controls.INTERACT)
	check(_main.focused == _laptop and _laptop.focused, "E focuses on it")
	var view: Vector3 = _laptop.global_transform * _laptop.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(arrived), "the camera goes behind the player")
	check(
		_main.rig.camera.global_position.y > Playground.STAND_HEIGHT + 2.0,
		"over their head, up on the stand"
	)
	for point: Vector3 in [
		Playground.DANCE_FLOOR_CENTER,
		Playground.DANCE_FLOOR_CENTER + Vector3(-4.0, 0.0, 2.0),
		Playground.DANCE_FLOOR_CENTER + Vector3(3.0, 0.0, -3.0),
		Playground.ramp_end(0.0, false),
	]:
		check(
			_in_picture(point + Vector3(0.0, 1.0, 0.0)), "the party is in the picture: %s" % point
		)
	for effect: StringName in [&"lows", &"glitch", &"rewind"]:
		check(_in_picture(_laptop.key(effect).touch_point()), "and the laptop's keys: %s" % effect)
	var settled: Callable = func() -> bool: return PostFx.steady < 0.05
	check(await _until(settled), "the picture is not held steady: the effects are to be seen")
	_key(KEY_TAB)
	check(_laptop.daw, "Tab moves in to the screen")
	_key(KEY_TAB)
	check(not _laptop.daw, "and Tab again back out to the party")
	_key(KEY_ESCAPE)
	await _frames(3)
	check(_main.focused == null, "Esc leaves")
	await _physics(10)
	near(player.global_position.y, Playground.STAND_HEIGHT, 0.05, "back on their feet on the stand")


func test_its_keys_hold_the_effects_with_the_pointer_and_the_keyboard() -> void:
	await _start()
	await _focus()
	# The pointer: held while the button is down.
	_press("slow")
	near(Music.get_param("slow"), 0.0, 0.0, "nothing is said to the engine before a frame passes")
	await _frames(2)
	near(Music.get_param("slow"), 1.0, 0.0, "pressing SLOW holds the slowdown")
	check(_laptop.key(&"slow").held, "and the key goes down")
	_release("slow")
	await _frames(2)
	near(Music.get_param("slow"), 0.0, 0.0, "letting go lets go of it")

	# The computer keyboard: several at once, a finger on each.
	_key(KEY_6, true)
	_key(KEY_1, true)
	_key(KEY_MINUS, true)
	await _frames(3)
	near(Music.get_param("gate"), 1.0, 0.0, "6 holds the gate")
	near(Music.get_param("lows"), 1.0, 0.0, "1 the lows, at the same time")
	near(Music.get_param("rewind"), 1.0, 0.0, "and minus the spin-back")
	for effect: StringName in [&"gate", &"lows", &"rewind"]:
		check(_laptop.key(effect).held, "the %s key is down" % effect)
	var fingers: Callable = func() -> bool: return _laptop.hands.out() >= 3
	check(await _until(fingers), "a finger on each (%d)" % _laptop.hands.out())
	eq(_laptop.held(), [&"lows", &"gate", &"rewind"] as Array[StringName], "the laptop knows")
	var reported: Callable = func() -> bool:
		return Music.deck(&"lows") > 0.9 and Music.deck(&"gate") > 0.9
	check(await _until_heard(reported), "the engine says they are going")
	_key(KEY_6, false)
	_key(KEY_1, false)
	await _frames(2)
	near(Music.get_param("gate"), 0.0, 0.0, "up, the gate goes")
	near(Music.get_param("lows"), 0.0, 0.0, "and the lows")
	near(Music.get_param("rewind"), 1.0, 0.0, "the one still down stays")
	# Leaving lets go of whatever is still held.
	_key(KEY_ESCAPE)
	await _frames(3)
	near(Music.get_param("rewind"), 0.0, 0.0, "leaving lets go of it")
	check(_deck.held().is_empty(), "and of everything")


func test_the_glitch_and_the_filter_are_on_the_laptop_too() -> void:
	await _start()
	await _focus()
	await _frames(5)
	_key(KEY_5, true)
	await _frames(2)
	near(Music.get_param("fx"), 1.0, 0.0, "5 holds the glitch, the held stutter")
	_key(KEY_5, false)
	await _frames(2)
	near(Music.get_param("fx"), 0.0, 0.0, "and lets it go")
	var open: float = Music.get_param("cutoff")
	_key(KEY_3, true)
	var shut: Callable = func() -> bool:
		return absf(Music.get_param("cutoff") - Deck.FILTER_CLOSED) < 1.0
	check(await _until(shut), "3 closes the master filter")
	_key(KEY_3, false)
	var opened: Callable = func() -> bool: return Music.get_param("cutoff") == open
	check(await _until(opened), "and it opens to where it was")


func test_each_picture_comes_with_its_sound_and_goes_with_it() -> void:
	await _start()
	var fx: DeckFx = _deck_fx()
	check(fx != null, "the room has the pass for the deck's pictures")
	# (What a test before held may still be going out, heard a moment late
	# on a busy machine.)
	var off: Callable = func() -> bool: return not fx.visible
	check(await _until_heard(off), "with nothing held it is off")
	var keys: Dictionary[StringName, Key] = {
		&"lows": KEY_1,
		&"highs": KEY_2,
		&"crush": KEY_4,
		&"gate": KEY_6,
		&"echo": KEY_7,
		&"freeze": KEY_8,
		&"slow": KEY_9,
		&"stop": KEY_0,
		&"rewind": KEY_MINUS,
	}
	await _focus()
	await _frames(5)
	for effect: StringName in keys:
		_key(keys[effect], true)
		var shows: Callable = func() -> bool: return fx.visible and fx.shown(effect) > 0.5
		check(await _until_heard(shows), "%s: held, its picture comes" % effect)
		_key(keys[effect], false)
		var gone: Callable = func() -> bool: return not fx.visible
		# The echo rings on for a while after it is let go, and so does its
		# picture.
		check(await _until_heard(gone, 12.0), "%s: let go, it goes again" % effect)


func test_the_crowd_holds_still_in_the_freeze_and_dances_on_after_it() -> void:
	await _start()
	var clock: DanceClock = DanceClock.now()
	await _focus()
	await _frames(5)
	_key(KEY_8, true)
	var frozen: Callable = func() -> bool: return Music.deck(&"freeze") > 0.5
	check(await _until_heard(frozen), "the freeze takes over")
	await _frames(2)
	var held: float = clock.beat
	await _frames(30)
	near(clock.beat, held, 0.0001, "and the dances stand still")
	_key(KEY_8, false)
	var going: Callable = func() -> bool: return absf(clock.beat - held) > 0.05
	check(await _until_heard(going), "let go, they dance on")


func test_letting_go_of_the_spin_back_starts_the_song_from_the_top() -> void:
	await _start()
	await _focus()
	var later: Callable = func() -> bool: return Music.step >= 6
	check(await _until_heard(later), "the song gets going")
	_key(KEY_MINUS, true)
	var spun: Callable = func() -> bool: return Music.deck(&"rewind") > 0.9
	check(await _until_heard(spun), "the spin-back takes the music away")
	var stepped: int = Music.step
	_key(KEY_MINUS, false)
	# On the one: the music is back before the first beat is out. (It used
	# to come back on the second, a sample past the one, and was seen with
	# the song in its first beat only a whole loop later.)
	var again: Callable = func() -> bool: return Music.step < 4 and Music.deck(&"rewind") < 0.1
	check(await _until_heard(again), "let go, it drops in from the top (was on step %d)" % stepped)


func test_on_foot_the_number_keys_hold_the_effects() -> void:
	await _start()
	# The keys are named in the god mode panel since iteration 12, each
	# beside its effect.
	eq(_main.god.says(&"fx.slow"), "Slow: OFF  [9]", "the panel names the keys")
	eq(_main.god.says(&"fx.rewind"), "Rewind: OFF  [-]", "all of them")
	eq(_main.god.says(&"fx.glitch"), "Glitch: OFF  [5  Q]", "and still Q")
	eq(_main.god.says(&"fx.filter"), "Filter: OFF  [3  Z]", "and Z")
	for index: int in Deck.IDS.size():
		var effect: StringName = Deck.IDS[index]
		var param: String = Deck.PARAMS[index]
		if effect == Deck.FILTER:
			continue
		_send(Controls.DECK[index], true)
		var on: Callable = func() -> bool: return Music.get_param(param) == 1.0
		check(await _until(on), "%s: holding its key on foot holds it" % effect)
		_send(Controls.DECK[index], false)
		var off: Callable = func() -> bool: return Music.get_param(param) == 0.0
		check(await _until(off), "%s: and letting go lets go" % effect)
	# Not at the gear: there the number keys are the gear's.
	_main.sit_down()
	await _frames(2)
	_send(Controls.DECK[8], true)
	await _frames(20)
	near(Music.get_param("slow"), 0.0, 0.0, "seated at the booth, 9 is not the slowdown")
	_send(Controls.DECK[8], false)
	await _frames(2)
	_main.stand_up()


# --- helpers ---


## The game with a short loop playing and the crowd it starts with, the same
## every time.
func _start() -> void:
	var song: Song = Song.new()
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	for step: int in [2, 6, 10, 14]:
		song.tracks[3].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_laptop = _main.laptop
	_deck = _main.deck
	_gear = _laptop
	await get_tree().process_frame
	await get_tree().physics_frame


## Focus on the laptop, and wait for the camera to get to its view: before
## that its keys may not be in the picture.
func _focus() -> void:
	_main.focus(_laptop)
	var view: Vector3 = _laptop.global_transform * _laptop.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(arrived), "the camera gets to the laptop's view")


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for what the engine reports, which takes longer than a frame.
func _until_heard(condition: Callable, seconds: float = HEARD_SECONDS) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _deck_fx() -> DeckFx:
	for child: Node in _main.room.get_children():
		if child is DeckFx:
			return child
	return null
