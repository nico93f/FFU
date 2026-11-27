extends GearCase
## The rack (iteration 5, package F), in the game itself: cartridges carried
## up to it going into the slot they are held over, and grabbed out of it by
## looking; playing, each section poured into the party's instruments on its
## bar line and the song going round; an empty slot carrying on what came
## before, with what was played on top; changes to the section playing coming
## in on the next bar line; the spin-back, the slowdown and the tape stop;
## another song loaded, H, the rack kept between games, its song written out
## for the renderer, its buttons and keys, the pedal, and an instrument's own
## slot while the rack holds its track.
##
## Sections land when the engine says so: the tests wait for the rack's
## `moved_on` and for conditions, never for frames or times. Synth
## cartridges keep the tempo the test sets (a drum cartridge brings its own).
##
## (Named to sort after `test_music.gd`: it loads songs.)

const ALIEN_SEED: int = 31
const TEMPO: float = 180.0
const BASS: String = "Organ donor"
const OTHER_BASS: String = "Offbeat sub"
const THIRD_BASS: String = "Deep gallop"
const KEYS: String = "Midnight pads"
const OTHER_KEYS: String = "Chord memory stabs"
const LEAD: String = "Marimba steps"
const DRUMS: String = "Four to the floor"
## How long a section may take to land, in seconds of real time.
const HEARD_SECONDS: float = 14.0
const KEPT: String = "res://.shots/tests/rack.json"

var _rack: Rack
var _carts: Cartridges
var _player: Player
## Every section heard beginning: (column, bar).
var _landed: Array[Vector2i] = []
## What the instruments held as each section began: notes by track id.
var _held: Array[Dictionary] = []


func test_a_cartridge_goes_into_the_slot_it_is_held_over() -> void:
	await _start()
	var bass: CartridgeThing = _carts.named(BASS)[0]
	var keys_notes: int = _track(&"bass").notes.size()
	_stand_at(2)
	await _physics(5)
	_hand(bass)
	await _grab(bass)
	var slot: RackSlot = _rack.song.slots[1][2]
	check(
		await _until(func() -> bool: return _rack.aimed == slot),
		"held over section 3: the bass's slot there"
	)
	check(await _until(func() -> bool: return slot.beckoning), "it beckons")
	check(not _rack.song.slots[1][1].beckoning, "its neighbour does not")
	check(not _rack.song.slots[0][2].beckoning, "nor the drums' slot under it")
	check(_main.hud.prompt().contains("drop it in"), "the hints say it goes in")
	await _tap(Controls.LET_GO)
	check(
		await _until(func() -> bool: return bass.slot == slot), "let go of, it is slammed in there"
	)
	eq(_rack.song.thing(1, 2), bass, "the rack holds it in section 3")
	check(bass.freeze, "standing in it")
	check(not _rack.transport.playing, "the rack is not playing")
	eq(_track(&"bass").notes.size(), keys_notes, "and the song is as it was")
	# A lead held over section 1 goes onto the lead's shelf there.
	var lead: CartridgeThing = _carts.named(LEAD)[0]
	_stand_at(0)
	await _physics(5)
	_hand(lead)
	await _grab(lead)
	check(
		await _until(func() -> bool: return _rack.aimed == _rack.song.slots[3][0]),
		"a lead: its own shelf"
	)
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return lead.slot != null), "it goes in")
	eq(_rack.song.thing(3, 0), lead, "in section 1")


func test_a_cartridge_in_it_is_grabbed_by_looking_at_it() -> void:
	await _start()
	var bass: CartridgeThing = _put(BASS, 4)
	var lead: CartridgeThing = _put(LEAD, 4)
	_stand_at(4)
	_main.rig.pitch = -0.75
	await _physics(10)
	check(
		await _until(func() -> bool: return _player.grabber.target == bass), "looking low: the bass"
	)
	_main.rig.pitch = 0.3
	check(
		await _until(func() -> bool: return _player.grabber.target == lead), "looking up: the lead"
	)
	await _grab(lead)
	check(lead.held, "grabbed out")
	eq(_rack.song.thing(3, 4), null, "the slot is empty")
	eq(_rack.song.thing(1, 4), bass, "the other stays")


func test_working_the_rack_the_pointer_reaches_every_slot() -> void:
	await _start()
	var bass: CartridgeThing = _put(BASS, 0)
	var drums: CartridgeThing = _carts.named(DRUMS)[0]
	_stand_at(3)
	await _physics(5)
	_hand(drums)
	await _grab(drums)
	await _focus()
	eq(_rack.in_hands.thing, drums, "carried up, the drums come along into the hands")
	eq(_player.grabber.held, null, "out of the player's own")
	# Into the bottom row of the last section, from the pointer.
	_click("slot:3:7")
	check(
		await _until(func() -> bool: return drums.slot != null), "a click on section 8 puts it in"
	)
	eq(_rack.song.thing(0, 7), drums, "into the drums' row there, wherever the click was")
	eq(_rack.in_hands.thing, null, "the hands are empty")
	# Out of the top of the first section... the bass, second row.
	_click("slot:1:0")
	eq(_rack.in_hands.thing, bass, "a click on a cartridge takes it into the hands")
	eq(_rack.song.thing(1, 0), null, "out of its slot")
	_click("slot:0:5")
	check(
		await _until(func() -> bool: return bass.slot != null), "and another click puts it back in"
	)
	eq(_rack.song.thing(1, 5), bass, "in the bass's row of section 6")
	# Swapping: with one in the hands, a click where another stands.
	_click("slot:0:7")
	eq(_rack.in_hands.thing, drums, "the drums in the hands")
	var other: CartridgeThing = _put(OTHER_BASS, 2)
	_click("slot:1:5")
	check(await _until(func() -> bool: return drums.slot != null), "the drums go in")
	eq(_rack.song.thing(0, 5), drums, "in section 6")
	_click("slot:1:2")
	eq(_rack.in_hands.thing, other, "the bass of section 3 in the hands")
	# Leaving with it: over the player's head.
	_key(KEY_ESCAPE)
	check(
		await _until(func() -> bool: return _player.grabber.held == other),
		"leaving, the player holds it"
	)


func test_playing_pours_each_section_on_its_bar_line() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	_put(LEAD, 2)
	_rack.song.bars[0] = 1
	_rack.song.bars[1] = 1
	_rack.song.bars[2] = 2
	_rack.song.set_stop(1, 2, true)
	check(_rack.transport.play(), "PLAY")
	check(await _until_landed(4), "four sections heard beginning")
	if _landed.size() < 4:
		return
	eq(
		[_landed[0].x, _landed[1].x, _landed[2].x, _landed[3].x],
		[0, 1, 2, 0],
		"1, 2, 3, then 1 again"
	)
	var first: int = _landed[0].y
	eq(_landed[1].y, first + 1, "section 2 a bar after section 1")
	eq(_landed[2].y, first + 2, "section 3 a bar after that")
	eq(_landed[3].y, first + 4, "and round again after section 3's two bars")
	var bass_notes: int = _part(BASS, &"bass")
	var keys_notes: int = _part(KEYS, &"keys")
	var lead_notes: int = _part(LEAD, &"lead")
	eq(
		_held[0],
		{&"bass": bass_notes, &"keys": 0, &"lead": 0, &"kick": 0},
		"section 1: only the bass"
	)
	eq(
		_held[1],
		{&"bass": bass_notes, &"keys": keys_notes, &"lead": 0, &"kick": 0},
		"2: the bass goes on, the keys come in"
	)
	eq(
		_held[2],
		{&"bass": 0, &"keys": keys_notes, &"lead": lead_notes, &"kick": 0},
		"3: the bass stops, the lead comes in"
	)
	eq(
		_held[3],
		{&"bass": bass_notes, &"keys": 0, &"lead": 0, &"kick": 0},
		"round again: as at the top"
	)
	eq(
		_track(&"bass").length,
		_rack.song.thing(1, 0).cartridge.steps(),
		"the bass loops its own bars"
	)


func test_an_empty_slot_carries_on_with_what_was_played_on_top() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	_rack.song.bars[0] = 1
	_rack.song.bars[1] = 1
	_rack.transport.play()
	check(await _until_landed(1), "section 1 begins")
	var bass: int = Music.song.track_index(&"bass")
	var step: int = _free_step(bass)
	check(Music.put_note(bass, step, 30, 100) != null, "a note played on top of the bass")
	check(await _until_landed(2), "section 2 begins")
	check(_track(&"bass").note_at(step, 30) != null, "the bass carries on, with it")
	check(await _until_landed(3), "back to section 1")
	eq(_landed[2].x, 0, "it is section 1")
	check(_track(&"bass").note_at(step, 30) != null, "the same cartridge goes on: still with it")
	# Section 1's button: as written, poured afresh.
	var asked: int = _landed.size()
	_rack.transport.launch(0)
	check(await _until_landed(asked + 1), "section 1 launched")
	check(_track(&"bass").note_at(step, 30) == null, "launched, it is as the cartridge has it")


func test_changes_to_the_section_playing_come_in_on_the_next_bar_line() -> void:
	await _start()
	_put(BASS, 0)
	_rack.song.bars[0] = 8
	_rack.transport.play()
	check(await _until_landed(1), "section 1 begins")
	var began: int = _landed[0].y
	var heard: Array[int] = []
	var listen: Callable = func(_id: int, bar: int) -> void: heard.append(bar)
	Music.handed_over.connect(listen)
	var asked: int = Music.bar_count
	var keys: CartridgeThing = _put(KEYS, 0)
	var in_keys: Callable = func() -> bool:
		return _track(&"keys").notes.size() == _part(KEYS, &"keys")
	check(await _until_heard(in_keys), "the keys slammed into the section playing come in")
	check(
		not heard.is_empty() and heard[-1] > asked and heard[-1] <= asked + 2,
		"on a bar line to come (%s, asked in %d)" % [heard, asked]
	)
	eq(_rack.transport.column, 0, "the section goes on")
	eq(_rack.transport.began, began, "from where it began: nothing starts again")
	# Out again: silent from the next bar line.
	_rack.song.slots[2][0].eject()
	check(keys.slot == null, "knocked out")
	var out_keys: Callable = func() -> bool: return _track(&"keys").notes.is_empty()
	check(await _until_heard(out_keys), "and the keys go silent")
	# A cartridge slammed into the next section before its bar line: in it.
	var lead: CartridgeThing = _put(LEAD, 1)
	_rack.song.bars[0] = 1
	check(await _until_landed(2), "section 2 begins (section 1 now a bar long)")
	eq(_held[1][&"lead"], _part(LEAD, &"lead"), "with the lead slammed in meanwhile")
	check(lead.slot != null, "which stays in its slot")
	Music.handed_over.disconnect(listen)


func test_the_spin_back_plays_the_section_again_from_its_top() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	_rack.song.bars[0] = 1
	_rack.song.bars[1] = 4
	_rack.transport.play()
	check(await _until_landed(2), "section 2 begins")
	_main.deck.hold(&"rewind", self)
	check(await _until_heard(func() -> bool: return Music.deck(&"rewind") > 0.9), "the spin-back")
	_main.deck.let_go(&"rewind", self)
	var restarted: Callable = func() -> bool: return Music.bar_count == 0 and Music.step < 8
	check(await _until_heard(restarted), "let go, the song drops in from the top")
	eq(_rack.transport.column, 1, "the rack is still in section 2")
	eq(_rack.transport.began, 0, "from its top")
	eq(_track(&"keys").notes.size(), _part(KEYS, &"keys"), "playing what it did")
	var landed: int = _landed.size()
	check(await _until_landed(landed + 1), "the next section comes")
	if _landed.size() > landed:
		eq(_landed[landed], Vector2i(0, 4), "section 1, four bars after the drop")


func test_the_slowdown_and_the_tape_stop_slow_and_stop_the_sections() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	_rack.song.bars[0] = 1
	_rack.song.bars[1] = 1
	_rack.transport.play()
	check(await _until_landed(1), "section 1 begins")
	_main.deck.hold(&"slow", self)
	check(await _until_heard(func() -> bool: return Music.deck(&"slow") > 0.9), "slowed down")
	var at: int = _landed.size()
	check(await _until_landed(at + 1), "slowed, the next section comes")
	if _landed.size() > at:
		eq(_landed[at].y, _landed[at - 1].y + 1, "a bar of the song's later")
	_main.deck.hold(&"stop", self)
	check(await _until_heard(func() -> bool: return Music.deck(&"speed") < 0.01), "the tape stops")
	var stood: int = Music.bar_count
	var landed: int = _landed.size()
	await _seconds(1.5)
	eq(Music.bar_count, stood, "the song stands still")
	eq(_landed.size(), landed, "and so does the rack")
	_main.deck.let_go(&"stop", self)
	_main.deck.let_go(&"slow", self)
	check(await _until_landed(landed + 1), "let go, it goes on")
	if _landed.size() > landed:
		eq(_landed[landed].y, _landed[landed - 1].y + 1, "on the next section's bar line")
	await _until_heard(func() -> bool: return Music.deck(&"slow") < 0.01)


func test_another_song_lets_the_rack_go() -> void:
	await _start()
	_put(BASS, 0)
	_rack.song.bars[0] = 1
	_rack.transport.play()
	check(await _until_landed(1), "playing")
	_main.sandbox.next_song()
	check(not _rack.transport.playing, "N: the rack lets go")
	check(_rack.transport.flight == null, "with nothing on its way")
	check(Music.playing, "and the new song plays")
	eq(_rack.song.thing(1, 0).cartridge.name, BASS, "the rack still holds its cartridges")
	await _physics(30)
	var landed: int = _landed.size()
	_rack.transport.play()
	check(await _until_landed(landed + 1), "PLAY takes the song over again")
	eq(_track(&"bass").notes.size(), _part(BASS, &"bass"), "with the bass")


func test_put_everything_back_leaves_the_rack_alone() -> void:
	await _start()
	var bass: CartridgeThing = _put(BASS, 0)
	_put(KEYS, 3)
	_rack.song.set_stop(0, 2, true)
	var keyboard_slot: GearSlot = _main.keyboard.slot
	keyboard_slot.insert(_carts.named(OTHER_KEYS)[0])
	await _tap(Controls.PUT_BACK)
	await _physics(3)
	eq(_rack.song.thing(1, 0), bass, "H: the bass stays in the rack")
	eq(_rack.song.thing(2, 3).cartridge.name, KEYS, "and the keys")
	check(_rack.song.is_stopped(0, 2), "and its stop")
	eq(_carts.named(BASS).size(), 1, "the shelf does not get another")
	eq(keyboard_slot.docked, null, "an instrument's slot is emptied, as before")
	eq(_carts.named(OTHER_KEYS).size(), 1, "its cartridge is on the shelf")


func test_the_rack_is_kept_between_games() -> void:
	var was: String = Rack.save_path
	Rack.save_path = KEPT
	DirAccess.remove_absolute(KEPT)
	await _start()
	_put(BASS, 2)
	_rack.song.set_stop(0, 4, true)
	_rack.song.bars[2] = 2
	_rack.save()
	check(FileAccess.file_exists(KEPT), "written (%s)" % KEPT)
	_main.free()
	await _start()
	eq(
		_rack.song.thing(1, 2).cartridge.name if _rack.song.thing(1, 2) else "",
		BASS,
		"the bass is back in section 3"
	)
	check(_rack.song.is_stopped(0, 4), "the stop too")
	eq(_rack.song.bars[2], 2, "and the section's length")
	eq(_carts.named(BASS).size(), 1, "taken off the shelf, not copied")
	Rack.save_path = was
	DirAccess.remove_absolute(KEPT)


func test_its_song_is_written_out_for_the_renderer() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	_put(LEAD, 2)
	_rack.song.set_stop(1, 2, true)
	_rack.song.bars[1] = 2
	var data: Variant = JSON.parse_string(_rack.sections_text())
	check(data is Dictionary, "a song file")
	if not data is Dictionary:
		return
	var sections: Array = data["sections"]
	eq(sections.size(), 4, "three sections, and the first again")
	eq(int(sections[1]["bars"]), 2, "with their lengths")
	eq(_ids(sections[0]).size(), Music.song.tracks.size(), "the first sets every track")
	eq(_ids(sections[1]), ["keys"], "then only what changes: the keys come in")
	eq(_ids(sections[2]), ["bass", "lead"], "the bass stops, the lead comes in")
	eq(_ids(sections[3]), ["bass", "keys", "lead"], "round again: the bass back, they go")
	for entry: Dictionary in sections[2]["tracks"]:
		if entry["id"] == "bass":
			eq(entry["notes"].size(), 0, "a stop is a track with no notes")


func test_its_buttons_and_keys() -> void:
	await _start()
	_put(BASS, 0)
	_put(KEYS, 1)
	await _focus()
	_click("bars:0:2")
	eq(_rack.song.bars[0], 2, "section 1's 2: two bars long")
	_click("stop:2:3")
	check(_rack.song.is_stopped(2, 3), "a STOP under an empty slot stops the part there")
	_click("stop:1:0")
	check(not _rack.song.is_stopped(1, 0), "not under a cartridge")
	_click("bars:1:1")
	_key(KEY_L)
	check(_rack.transport.looping, "L: the section goes round")
	_key(KEY_L)
	check(not _rack.transport.looping, "and again: it moves on")
	_click("play")
	check(_rack.transport.playing, "PLAY")
	check(await _until_landed(1), "section 1 begins")
	_key(KEY_2)
	eq(_rack.transport.coming(), 1, "2: section 2 is coming")
	check(await _until_landed(2), "and it comes")
	eq(_landed[1].x, 1, "section 2")
	_click("loop")
	check(_rack.transport.looping, "LOOP")
	check(await _until_landed(3), "the section ends")
	eq(_landed[2].x, 1, "and goes round")
	_key(KEY_SPACE)
	check(not _rack.transport.playing and not Music.playing, "Space stops the song")
	eq(_track(&"keys").notes.size(), _part(KEYS, &"keys"), "the instruments keep what they had")
	_key(KEY_ESCAPE)
	await _frames(2)
	check(_main.focused == null, "Esc leaves")


func test_an_empty_rack_does_not_play() -> void:
	await _start()
	var notes: int = _track(&"kick").notes.size()
	check(not _rack.transport.play(), "PLAY with nothing in it")
	check(not _rack.transport.playing, "nothing plays")
	eq(_track(&"kick").notes.size(), notes, "the song is as it was")


func test_jumping_on_the_pedal_plays_and_stops() -> void:
	await _start()
	_put(BASS, 0)
	var pedal: Vector3 = (
		_rack.global_transform
		* Vector3(-RackBody.WIDTH / 2.0 + RackBody.WING / 2.0, 0.0, RackBody.PEDAL_Z)
	)
	_player.stand(pedal + Vector3(0.0, 0.7, 0.0))
	check(
		await _until(func() -> bool: return _rack.transport.playing), "landing on the pedal plays"
	)
	await _physics(10)
	check(_rack.transport.playing, "standing on it does nothing more")
	_player.stand(pedal + Vector3(0.0, 0.7, 0.0))
	check(await _until(func() -> bool: return not _rack.transport.playing), "landing again stops")


func test_an_instruments_own_slot_waits_while_the_rack_holds_its_track() -> void:
	await _start()
	_put(BASS, 0)
	_put(OTHER_BASS, 1)
	_rack.song.bars[0] = 1
	_rack.song.bars[1] = 8
	_rack.transport.play()
	check(await _until_landed(1), "section 1 begins")
	var waiting: Callable = func() -> bool: return _rack.transport.flight != null
	check(await _until_heard(waiting), "section 2, with its bass, is on its way")
	var slot: GearSlot = _main.bass_keyboard.slot
	var poured: Array[Cartridge] = []
	slot.poured.connect(func(cartridge: Cartridge, _bar: int) -> void: poured.append(cartridge))
	var third: CartridgeThing = _carts.named(THIRD_BASS)[0]
	slot.insert(third)
	check(slot.is_pouring(), "slammed into the bass keyboard: it waits")
	check(await _until_landed(2), "section 2 begins")
	check(await _until_heard(func() -> bool: return not poured.is_empty()), "then it goes in")
	eq(_track(&"bass").notes.size(), _part(THIRD_BASS, &"bass"), "the bass keyboard plays it")
	eq(_rack.transport.column, 1, "while the rack plays on")


# --- the game ---


func _start() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_rack = _main.rack
	_carts = _main.cartridges
	_player = _main.player
	_gear = _rack
	_landed.clear()
	_held.clear()
	_rack.transport.moved_on.connect(_on_moved_on)
	await get_tree().process_frame
	await get_tree().physics_frame


func _on_moved_on(column: int, bar: int) -> void:
	_landed.append(Vector2i(column, bar))
	var held: Dictionary = {}
	for id: StringName in [&"bass", &"keys", &"lead", &"kick"]:
		held[id] = _track(id).notes.size()
	_held.append(held)


## A cartridge off the shelf, straight into its row's slot in a section.
func _put(title: String, column: int) -> CartridgeThing:
	var thing: CartridgeThing = _carts.named(title)[0]
	var row: int = RackSong.row_of(thing.cartridge)
	check(
		_rack.song.slots[row][column].insert(thing), "%s goes into section %d" % [title, column + 1]
	)
	return thing


## How many notes a cartridge brings its track.
func _part(title: String, id: StringName) -> int:
	return _carts.named(title)[0].cartridge.parts[id].notes.size()


func _track(id: StringName) -> Track:
	return Music.song.tracks[Music.song.track_index(id)]


## A step of a track with no note on it.
func _free_step(track: int) -> int:
	for step: int in Music.song.tracks[track].length:
		if Music.song.tracks[track].notes_at(step).is_empty():
			return step
	return 0


func _ids(section: Dictionary) -> Array:
	var found: Array = []
	for entry: Dictionary in section["tracks"]:
		found.append(entry["id"])
	return found


## Stand in front of a section of the rack, facing it.
func _stand_at(column: int) -> void:
	var spot: Vector3 = (
		_rack.global_transform * Vector3(RackBody.column_x(column), 0.0, RackBody.FRONT_Z + 0.85)
	)
	_player.stand(spot)
	var yaw: float = _rack.global_rotation.y
	_player.body.rotation.y = yaw
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Focus on the rack, and wait for the camera to get to its view.
func _focus() -> void:
	_main.focus(_rack)
	var view: Vector3 = _rack.global_transform * _rack.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(arrived), "the camera gets to the rack's view")


## A cartridge in front of the player's chest, to be grabbed.
func _hand(thing: CartridgeThing) -> void:
	var facing: Basis = _player.body.global_transform.basis
	var at: Vector3 = _player.global_position - facing.z * 0.7 + Vector3(0.0, 0.9, 0.0)
	thing.freeze = true
	thing.global_transform = Transform3D(facing, at)


func _grab(thing: Thing) -> void:
	await _physics(3)
	_send(Controls.GRAB, true)
	await _until(func() -> bool: return thing.held)
	_send(Controls.GRAB, false)
	await _physics(12)


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


## Wait for what the engine reports.
func _until_heard(condition: Callable, seconds: float = HEARD_SECONDS) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## Wait until this many sections have been heard beginning.
func _until_landed(count: int) -> bool:
	return await _until_heard(func() -> bool: return _landed.size() >= count)
