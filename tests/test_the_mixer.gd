extends GearCase
## The stage's mixer (iteration 7, package C), in the game itself: a
## cartridge taken off the studio's shelf and dropped into a mouth playing
## from the next bar line, pulled out and the track going quiet, a fader
## and a mute, the cued rack built and the switch landing on the next bar
## line, an instrument of the stage showing its track and its line changed
## on it live, a loaded song filling both racks and playing through its
## sections by itself, taking a rack over and a song loaded giving it back,
## and (polish round 1) a song loaded after building in the racks playing
## from its top, and the box in the corner saying where the song is.
##
## The engine says when things land: the tests wait for `handed_over`,
## `section_started` and conditions, never for frames or times. The song is
## fast (180 BPM, a bar is 1.3 s) and a phrase two bars (`racks.phrase`).
## The player is put where they need to be, not walked: the way from the
## studio is the playground's (its own test walks it).

const ALIEN_SEED: int = 31
const TEMPO: float = 180.0
const KEYS: String = "Night drive Rhodes"
const OTHER_KEYS: String = "Midnight pads"
const BASS: String = "Organ donor"
const DRUMS: String = "Four to the floor"
## How long something may take to land, in seconds of real time.
const HEARD_SECONDS: float = 12.0

var _mixer: Mixer
var _racks: MixerRacks
var _carts: Cartridges
var _player: Player
## What was heard landing: (handover id, bar).
var _landed: Array[Vector2i] = []
## Entries heard starting, with the bar they started on.
var _started: Array[Vector2i] = []


func test_a_cartridge_from_the_shelf_dropped_into_a_mouth_plays_from_the_next_bar() -> void:
	await _start()
	var keys: CartridgeThing = _carts.named(KEYS)[0]
	check(keys.home.origin.is_finite(), "it stands on the studio's shelf")
	# Taken off the shelf and over the head, at the mixer's front, in front
	# of rack 1's keys.
	_player.stand(Vector3(-4.6, 0.0, 17.7))
	await _physics(5)
	_player.grabber.reach_for(keys)
	check(await _until(func() -> bool: return keys.held), "taken off the shelf")
	_stand_front(MixerBody.mouth_at(0, 4).x)
	await _physics(10)
	var mouth: MixerMouth = _mixer.mouth(0, 4)
	check(mouth.keeps, "H leaves the mixer's cartridges where they are")
	check(await _until(func() -> bool: return _mixer.aimed == mouth), "aimed at rack 1's KEYS 1")
	check(await _until(func() -> bool: return mouth.beckoning), "which beckons")
	check(_main.hud.prompt().contains("drop it in"), "the hints say it goes in")
	var keys_track: int = Music.song.track_index(&"keys")
	eq(_track(&"keys").notes.size(), 0, "the song has no keys yet")
	var asked_at: int = Music.bar_count
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return keys.slot == mouth), "let go of, it slams in")
	check(not _racks.auto, "the player has the racks now")
	check(_racks.yours[0], "rack 1 is the player's")
	check(Music.holds_section, "the section playing goes round")
	check(
		await _until_heard(func() -> bool: return not _landed.is_empty()), "it is heard taking over"
	)
	check(_landed[0].y >= asked_at + 1, "on a bar line after it went in")
	eq(_track(&"keys").notes.size(), _part(KEYS, &"keys"), "the keys play its notes")
	check(
		Music.song.tracks[keys_track].patch == keys.cartridge.parts[&"keys"].patch, "with its sound"
	)
	# Pulled out: the keys go quiet, at once.
	_player.grabber.reach_for(keys)
	check(await _until(func() -> bool: return keys.held), "grabbed out of the mouth")
	eq(mouth.docked, null, "the mouth is empty")
	eq(_track(&"keys").notes.size(), 0, "and the keys are quiet")


func test_a_fader_and_a_mute_through_the_pointer_and_the_keys() -> void:
	await _start()
	await _focus()
	var fader: String = Mixer.strip_param(4, "fader")
	near(Music.get_param(fader), 1.0, 0.001, "the keys' fader starts up")
	_wheel("fader:4", -5)
	check(Music.get_param(fader) < 0.9, "the wheel pulls it down")
	var down: float = Music.get_param(fader)
	_press("fader:4")
	_move("fader:4", Vector2(0.0, -60.0))
	_release("fader:4")
	check(Music.get_param(fader) > down, "dragged away from the player, it goes up")
	# A: the first drum machine out of the rack playing (rack 1).
	var kick: int = Music.song.track_index(&"kick")
	check(
		await _until_heard(func() -> bool: return Music.track_level(kick) > 0.05), "the kick plays"
	)
	_key(KEY_A)
	check(_racks.is_muted(0, 0), "A: the drums out of rack 1")
	check(not _racks.is_muted(1, 0), "and not out of rack 2")
	check(not _racks.auto, "the player has the racks")
	check(
		await _until_heard(func() -> bool: return Music.track_level(kick) < 0.01),
		"from the next bar line it is not heard"
	)
	check(
		Music.song.tracks[kick].params.get("mute", 0.0) == 0.0, "the song's own mute is untouched"
	)
	_key(KEY_A)
	check(not _racks.is_muted(0, 0), "A again: back in the rack playing")
	check(await _until_heard(func() -> bool: return Music.track_level(kick) > 0.05), "it is heard")
	# The MUTE by rack 2's first drum mouth (in the narrow window of the
	# tests, rack 1's drums are out of the picture), and Shift A.
	var pointed: GearPart = _mixer.part_at(_mixer.point_of("mute:1:0"))
	eq(pointed.id if pointed != null else "", "mute:1:0", "rack 2's MUTE is pointed at")
	_click("mute:1:0")
	check(_racks.is_muted(1, 0), "MUTE: the drums out of rack 2")
	check(not _racks.is_muted(0, 0), "and still in the one playing")
	_key(KEY_SHIFT, true)
	_key(KEY_A)
	_key(KEY_SHIFT, false)
	check(not _racks.is_muted(1, 0), "Shift A: back in the cued rack")
	# The laptop's effects on pads by the SWITCH: held as long as held.
	_press("fx:3")
	check(_main.deck.is_held(&"glitch"), "GLITCH held on the mixer")
	_release("fx:3")
	check(not _main.deck.is_held(&"glitch"), "and let go")
	# FILTER, ECHO, SPACE are knobs on the strip.
	_wheel("filter:0", -4)
	check(Music.get_param(Mixer.strip_param(0, "filter")) < 0.0, "FILTER down: a low-pass")
	_wheel("echo:2", 3)
	check(Music.get_param(Mixer.strip_param(2, "echo")) > 0.0, "ECHO up on the first bass")
	# The laptop's effects are held from the number row here too.
	Input.action_press(Controls.DECK[4])
	check(await _until(func() -> bool: return _main.deck.is_held(&"glitch")), "5: the glitch")
	Input.action_release(Controls.DECK[4])
	check(await _until(func() -> bool: return not _main.deck.is_held(&"glitch")), "let go")
	# A new song leaves the mixer as it is.
	Music.load_song(_song([0, 8]))
	check(Music.get_param(Mixer.strip_param(0, "filter")) < 0.0, "the filter stays where it is")


func test_the_cued_rack_is_built_and_the_switch_lands_on_the_next_bar() -> void:
	await _start()
	var bass: CartridgeThing = _carts.named(BASS)[0]
	eq(_racks.playing(), 0, "rack 1 plays")
	check(_mixer.mouth(1, 2).insert(bass), "a bass into rack 2's BASS 1")
	check(not _racks.auto, "the player has the racks")
	var cued: int = _racks.section_of(1)
	check(cued >= 0 and cued != _racks.section_of(0), "rack 2 is a section of its own")
	check(not Music.song.sections[cued].patterns[_index(&"bass")].is_empty(), "with the bass in it")
	eq(_track(&"bass").notes.size(), 0, "the section playing has none")
	await _focus()
	# Polish round 1: one SWITCH, always on the next bar line; no AUTO.
	eq(_mixer.part("lands"), null, "no BAR / PHRASE / NOW on the mixer")
	eq(_mixer.part("auto"), null, "no AUTO")
	eq(_mixer.body.player_states[0].text, "PLAYING", "rack 1 says it plays")
	eq(_mixer.body.player_states[1].text, "NEXT", "rack 2 that it is next")
	eq(_mixer.body.states[1].text, "NEXT", "on its face too, for the crowd")
	_key(KEY_B)
	_key(KEY_ENTER)
	eq(_racks.lands, MixerRacks.BAR, "B and Enter change nothing")
	var asked: int = Music.bar_count
	_click("switch")
	check(_racks.queued == 1, "the switch is on its way")
	var says: Callable = func(word: String) -> bool:
		return _mixer.body.player_states[1].text == word
	check(await _until(says.bind("COMING IN")), "rack 2 says it is coming in")
	check(await _until_heard(func() -> bool: return _racks.playing() == 1), "rack 2 comes in")
	check(_started[-1].y <= asked + 2, "on the next bar line (asked in %d)" % asked)
	check(await _until(says.bind("PLAYING")), "and that it plays")
	eq(Music.song.section, cued, "its section plays")
	eq(_track(&"bass").notes.size(), _part(BASS, &"bass"), "and the bass is heard")
	eq(_track(&"bass").patch, bass.cartridge.parts[&"bass"].patch, "with its own sound")
	# The racks can still land a switch on the phrase line or at once, with
	# nothing on the mixer to choose it.
	_racks.lands = MixerRacks.PHRASE
	_key(KEY_SPACE)
	var due: int = _racks.lands_at
	eq(posmod(due - _racks.came_in, _racks.phrase), 0, "PHRASE: to a phrase line")
	check(await _until_heard(func() -> bool: return _racks.playing() == 0), "back to rack 1")
	eq(_started[-1].y, due, "on that phrase line")
	eq(_track(&"bass").notes.size(), 0, "without the bass")
	eq(_track(&"bass").patch, "", "and the song's own sound back on the bass")
	_racks.lands = MixerRacks.NOW
	asked = Music.bar_count
	_key(KEY_SPACE)
	check(await _until_heard(func() -> bool: return _racks.playing() == 1), "NOW: rack 2 again")
	check(_started[-1].y <= asked + 1, "at once")


func test_an_instrument_of_the_stage_shows_its_track_and_its_line_is_changed_live() -> void:
	await _start()
	var keys: CartridgeThing = _carts.named(OTHER_KEYS)[0]
	var written: int = keys.cartridge.parts[&"keys"].notes.size()
	check(_mixer.mouth(0, 5).insert(keys), "a keys cartridge into rack 1's KEYS 2")
	check(await _until_heard(func() -> bool: return not _landed.is_empty()), "it comes in")
	var second: SynthKeyboard = _main.keyboard_2
	eq(second.track, _index(&"keys_2"), "the second keys keyboard plays KEYS 2")
	eq(second.slot, null, "it has no slot: cartridges go into the mixer")
	eq(Music.song.tracks[second.track].notes.size(), written, "and holds what it plays")
	check(_main.drums_2.slot == null and _main.drums.slot == null, "nor do the drum machines")
	eq(_main.drums_2.tracks(), Music.song.drum_tracks(1), "the second plays the second drums")
	# Its line changed on it, live: a note written on a step.
	_gear = second
	await _focus(second)
	var free: int = _free_step(second.track)
	var before: int = Music.song.tracks[second.track].notes.size()
	_click("step:%d" % (free % Song.STEPS_PER_BAR))
	_key(KEY_A)
	_key(KEY_ENTER)
	check(
		await _until(func() -> bool: return Music.song.tracks[second.track].notes.size() > before),
		"a note written on a step is in the line"
	)
	eq(keys.cartridge.parts[&"keys"].notes.size(), written, "the cartridge is as it was")
	_click("record")
	check(not Music.recording, "REC does nothing on the stage: live only")


## (The user: a song from the list is "a special case of 'i just want to
## hear this song in the party'": it plays through its sections as it did
## before the stage, and the racks only show where it is.)
func test_a_loaded_song_plays_through_its_sections_and_goes_round() -> void:
	await _start()
	Music.load_song(_three())
	eq(_racks.name_of(0), "A", "rack 1 shows the first section")
	eq(_racks.name_of(1), "B", "rack 2 the next")
	check(_racks.auto, "the song plays by itself")
	check(await _until_heard(func() -> bool: return Music.entry == 1), "B comes in")
	eq(_racks.playing(), 1, "in rack 2")
	check(await _until_heard(func() -> bool: return Music.entry == 2), "then C")
	check(await _until_heard(func() -> bool: return Music.entry == 0), "and round to A")
	eq(Music.song.name, "Three", "the same song")


func test_a_cartridge_into_the_playing_rack_takes_it_over_and_loading_gives_it_back() -> void:
	await _start()
	Music.load_song(_three(4))
	var drums: CartridgeThing = _carts.named(DRUMS)[0]
	check(_mixer.mouth(0, 1).insert(drums), "drums into rack 1's DRUMS 2, which plays")
	check(not _racks.auto, "the song stops moving on by itself")
	check(Music.holds_section, "its section goes round")
	var held: int = Music.entry
	check(await _until_heard(func() -> bool: return Music.section_bar >= 3), "four bars on")
	await _until_heard(func() -> bool: return Music.section_bar == 0)
	eq(Music.entry, held, "still in it")
	eq(Music.song.tempo, TEMPO, "the drums did not bring their tempo")
	# There is no AUTO: the song loaded again plays through by itself.
	Music.load_song(_three(1))
	check(_racks.auto and not Music.holds_section, "a song loaded plays by itself")
	check(
		await _until(func() -> bool: return _mixer.mouth(0, 1).docked == null),
		"and the mixer puts its cartridges out"
	)
	check(await _until_heard(func() -> bool: return Music.entry == 1), "the song carries on")


## (The user, polish round 1: "i feel the full songs were buggy when i
## loaded a song after messing with a blank song and playtesting writing a
## song from 0 with cartridges".) Built from an empty song in both racks,
## switched, a switch on its way: a song loaded from the list plays from its
## top and through its sections by itself.
func test_a_song_loaded_after_building_in_the_racks_plays_through_from_its_top() -> void:
	await _start()
	var dir: String = "res://.shots/tests/mixer_list"
	DirAccess.make_dir_recursive_absolute(dir)
	_three(2).save_file(dir.path_join("three.json"))
	_main.songs.shipped_dir = dir
	_main.songs.factory_dir = dir.path_join("none")
	_main.songs.own_dir = dir.path_join("none")
	# A song from scratch: both racks built, and switched.
	var empty: Song = Song.new()
	empty.tempo = TEMPO
	Music.load_song(empty)
	check(_mixer.mouth(0, 0).insert(_carts.named(DRUMS)[0]), "drums into rack 1")
	check(_mixer.mouth(1, 2).insert(_carts.named(BASS)[0]), "a bass into rack 2")
	check(not _racks.auto, "the player has the racks")
	await _focus()
	_key(KEY_SPACE)
	check(await _until_heard(func() -> bool: return _racks.playing() == 1), "rack 2 comes in")
	_key(KEY_SPACE)
	check(await _until_heard(func() -> bool: return _racks.playing() == 0), "and back to rack 1")
	# Straight after a bar line, SWITCH again: the engine has the jump to rack
	# 2 (the song's second entry) waiting for the next bar line when the song
	# is loaded.
	_key(KEY_SPACE)
	eq(_racks.queued, 1, "a switch on its way")
	await wall_seconds(0.25)
	_main.picker.open()
	check(_main.picker.choose(0), "loaded from the list")
	eq(Music.song.name, "Three", "the song")
	check(_racks.auto and not Music.holds_section, "it plays by itself")
	_started.clear()
	await wall_seconds(0.4)
	eq(Music.entry, 0, "from its first section")
	check(await _until_heard(func() -> bool: return Music.entry == 1), "B comes in")
	eq(_started[0], Vector2i(1, 2), "after A's two bars, the first thing that started")
	check(await _until_heard(func() -> bool: return Music.entry == 2), "then C")
	check(await _until_heard(func() -> bool: return Music.entry == 0), "and round to A")
	check(_racks.auto and not Music.holds_section, "still by itself")


## (The user, polish round 1: "I don't like the big sign with Section 1 and
## Section 2 ... i prefer some basic UI elements to know what's being
## played".) The sign over the desk is gone; a box in the corner of the
## screen says where the song is: a full song's section, what is left of it,
## what is next and what is left of the song; the racks while building.
func test_a_box_in_the_corner_says_where_the_song_is() -> void:
	await _start()
	for label: Label3D in _mixer.find_children("*", "Label3D", true, false):
		check(
			_mixer.to_local(label.global_position).y < 1.5, "no sign over the desk: %s" % label.text
		)
	var status: SongStatus = _main.hud.status
	Music.load_song(_three(2))
	await _physics(2)
	check(status.visible, "it shows in the party")
	var says: PackedStringArray = status.words()
	eq(says[0], "A   2 bars left", "the section playing, and what is left of it")
	eq(says[1], "next  B", "what comes next")
	check(says[2].begins_with("Three   0:"), "the song and how long is left of it: %s" % says[2])
	check(says[2].ends_with("left of 0:08"), "of its six bars: %s" % says[2])
	check(
		await _until_heard(func() -> bool: return status.says().begins_with("A   last bar")),
		"A's last bar"
	)
	check(
		await _until_heard(func() -> bool: return status.says().begins_with("B   2 bars")), "then B"
	)
	check(
		await _until_heard(func() -> bool: return status.words()[1] == "next  A, from the top"),
		"C, then A"
	)
	# Building: which rack plays, which is next, a switch on its way.
	check(_mixer.mouth(1, 2).insert(_carts.named(BASS)[0]), "a bass into rack 2")
	await _until(func() -> bool: return status.says().begins_with("RACK"))
	says = status.words()
	check(says[0].begins_with("RACK 1 PLAYING   bar "), "the rack playing: %s" % says[0])
	check(says[1].begins_with("rack 2 next"), "the one next: %s" % says[1])
	await _focus()
	_key(KEY_SPACE)
	await _physics(2)
	eq(status.words()[1], "RACK 2 COMES IN ON THE NEXT BAR", "a switch on its way")
	check(
		await _until_heard(func() -> bool: return status.says().begins_with("RACK 2 PLAYING")),
		"it lands"
	)
	# In the studio the box is not shown: the studio has a song of its own.
	_main.leave()
	_player.stand(Vector3(0.0, 0.0, 17.0))
	check(
		await _until(
			func() -> bool: return _main.studio.contains(_main.rig.camera.global_position)
		),
		"the camera in the studio"
	)
	check(await _until(func() -> bool: return not status.visible), "not shown in the studio")


# --- setting up ---


func _start() -> void:
	Music.load_song(_song([0, 4, 8, 12]))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	_mixer = _main.mixer
	_racks = _mixer.racks
	_racks.phrase = 2
	_carts = _main.cartridges
	_player = _main.player
	_gear = _mixer
	_landed.clear()
	_started.clear()
	Music.handed_over.connect(func(id: int, bar: int) -> void: _landed.append(Vector2i(id, bar)))
	Music.section_started.connect(
		func(entry: int, _section: int) -> void: _started.append(Vector2i(entry, Music.bar_count))
	)
	await _physics(5)


## A song of one bar with a kick on these steps, at the test's tempo.
func _song(kicks: Array[int]) -> Song:
	var song: Song = Song.new()
	song.name = "Kicks"
	song.tempo = TEMPO
	for step: int in kicks:
		song.tracks[0].put(Note.new(step))
	return song


## A song of three sections of `bars` bars each (A, B, C), a kick in each.
func _three(bars: int = 1) -> Song:
	var song: Song = _song([0, 8])
	song.name = "Three"
	song.sections[0].name = "A"
	song.sections[0].bars = bars
	for called: String in ["B", "C"]:
		var made: int = song.add_section(called, bars, 0)
		song.section = made
	song.section = 0
	song.arrangement = PackedInt32Array([0, 1, 2])
	return song


## Focus on the mixer (or another instrument), and wait for the camera to
## get to its view.
func _focus(on: Instrument = null) -> void:
	var gear: Instrument = on if on != null else _mixer
	_main.focus(gear)
	var view: Vector3 = gear.global_transform * gear.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(arrived), "the camera gets to %s's view" % gear.gear_name)


## Stand in front of the mixer (on the crowd's side), across from `x` in its
## space, facing it.
func _stand_front(x: float) -> void:
	var spot: Vector3 = _mixer.global_transform * Vector3(x, 0.0, -MixerBody.DEPTH / 2.0 - 0.75)
	_player.stand(spot)
	var yaw: float = _mixer.global_rotation.y + PI
	_player.body.rotation.y = yaw
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


func _part(title: String, id: StringName) -> int:
	return _carts.named(title)[0].cartridge.parts[id].notes.size()


func _index(id: StringName) -> int:
	return Music.song.track_index(id)


func _track(id: StringName) -> Track:
	return Music.song.tracks[_index(id)]


func _free_step(track: int) -> int:
	for step: int in Music.song.tracks[track].length:
		if Music.song.tracks[track].notes_at(step).is_empty():
			return step
	return 0


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _until_heard(condition: Callable, seconds: float = HEARD_SECONDS) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()
