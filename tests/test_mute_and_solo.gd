extends GearCase
## MUTE and SOLO, the pair every instrument has beside its red button
## (`GearMix`; iteration 11, package B, on the user's word): there on every
## instrument, in the picture and under the pointer; in the studio they mute
## and solo the part the instrument plays, in the studio's own song (the
## drum machine and the Bop Pot their eight drums as one, the keyboard the
## track it is on); on the stage they are the instrument's strip, so that
## the laptop's DAW and the buttons say the same.

const CROWD_SEED: int = 3

var _studio: Studio
var _music: SongPlayer


func test_every_instrument_has_the_pair_beside_its_red_button() -> void:
	await _start()
	var seen: int = 0
	for thing: Focusable in _main.gear:
		var instrument: Instrument = thing as Instrument
		if instrument == null or instrument.wipe == null:
			continue
		if instrument is StudioLaptop:
			check(instrument.mix == null, "the studio's laptop plays no part: no pair")
			continue
		seen += 1
		var called: String = instrument.gear_name
		var mix: GearMix = instrument.mix
		check(mix != null, "%s has the pair" % called)
		check(instrument.part(GearMix.MUTE_ID) == mix.mute, "%s: MUTE is a part of it" % called)
		check(instrument.part(GearMix.SOLO_ID) == mix.solo, "%s: and SOLO" % called)
		await _sit(instrument)
		for button: GearButton in [mix.mute, mix.solo]:
			var where: String = "%s, %s" % [called, button.id]
			check(_in_picture(button.touch_point()), "%s is in the picture" % where)
			var point: Vector2 = instrument.point_of(button.id)
			check(instrument.part_at(point) == button, "%s is what a click there hits" % where)
			var apart: float = button.global_position.distance_to(instrument.wipe.global_position)
			check(apart < 0.3, "%s is by the red button (%.2f m)" % [where, apart])
			# Under the pointer (iteration 17, package A: no hands, the pointer
			# alone): outlined, and named with whether it is on.
			_hover(button.id)
			check(await _until(_outlined.bind(button)), "%s is outlined under the pointer" % where)
			var word: String = "MUTE  off" if button == mix.mute else "SOLO  off"
			var named: Callable = func() -> bool: return _pointed_line() == word
			check(await _until(named), "%s is named %s (%s)" % [where, word, _pointed_line()])
		check(_no_hands(instrument), "%s: no hands" % called)
		eq(mix.mute.glow(), GearMix.IDLE, "%s: MUTE is dark while off" % called)
		_main.leave()
	check(seen >= 18, "six in the studio and the stage's twelve (%d)" % seen)


func test_in_the_studio_they_mute_and_solo_the_instruments_own_part() -> void:
	await _start()
	var song: Song = _music.song
	var bass: int = song.track_index(&"bass")
	var keys: int = song.track_index(&"keys")
	var lead: int = song.track_index(&"lead")
	# The Lug: the bass.
	await _sit(_studio.lug)
	_click(GearMix.MUTE_ID)
	check(_music.is_muted(bass), "MUTE on the Lug mutes the bass, in the studio's song")
	check(not _music.is_muted(keys) and not _music.is_muted(lead), "and nothing else")
	check(_studio.lug.mix.is_muted(), "the pair says so")
	check(await _lit(_studio.lug.mix.mute), "and MUTE is lit")
	check(not Music.is_muted(Music.song.track_index(&"bass")), "the party's bass is not touched")
	_click(GearMix.MUTE_ID)
	check(not _music.is_muted(bass), "again: back in")
	check(await _dark(_studio.lug.mix.mute), "and dark")
	_click(GearMix.SOLO_ID)
	check(_music.is_solo(bass), "SOLO on the Lug solos the bass")
	check(_music.is_audible(bass) and not _music.is_audible(keys), "the others are silent")
	check(await _lit(_studio.lug.mix.solo), "and SOLO is lit")
	check(not _studio.chord_bar.mix.is_soloed(), "the Chord Bar's is not")
	_click(GearMix.SOLO_ID)
	check(_music.is_audible(keys), "again: everybody back")
	# The Chord Bar: the keys. The Crank: the lead.
	await _sit(_studio.chord_bar)
	_click(GearMix.MUTE_ID)
	check(_music.is_muted(keys) and not _music.is_muted(bass), "the Chord Bar's MUTE: the keys")
	_click(GearMix.MUTE_ID)
	await _sit(_studio.crank)
	_click(GearMix.SOLO_ID)
	check(_music.is_solo(lead) and not _music.is_solo(keys), "the Crank's SOLO: the lead")
	_click(GearMix.SOLO_ID)
	# The drum machine and the Bop Pot: the eight drums as one.
	await _sit(_studio.drums)
	_click(GearMix.MUTE_ID)
	for track: int in song.drum_tracks():
		check(_music.is_muted(track), "the drum machine's MUTE: %s" % song.tracks[track].id)
	check(not _music.is_muted(bass), "and no synth")
	check(_studio.pot.mix.is_muted(), "the Bop Pot's pair is the same drums: it says so too")
	check(await _lit(_studio.pot.mix.mute), "and is lit")
	# Its own M for one voice is another thing: one drum back in, and the
	# instrument is no longer muted as a whole.
	_click("mute:0")
	check(not _music.is_muted(song.drum_tracks()[0]), "the kick's own M lets the kick back in")
	check(not _studio.drums.mix.is_muted(), "so the drums are not all muted")
	check(await _dark(_studio.drums.mix.mute), "and MUTE goes dark")
	_click(GearMix.MUTE_ID)
	check(_studio.drums.mix.is_muted(), "MUTE again mutes them all")
	_click(GearMix.MUTE_ID)
	for track: int in song.drum_tracks():
		check(not _music.is_muted(track), "and once more lets them all back in")
	# A synthesizer: its own track (iteration 15, package A).
	await _sit(_studio.synth_2)
	var on: int = _studio.synth_2.track
	eq(on, keys, "SYNTH 2 plays the keys track")
	_click(GearMix.SOLO_ID)
	check(_music.is_solo(on), "the synthesizer's SOLO: its track")
	for track: int in [bass, keys, lead]:
		eq(_music.is_solo(track), track == on, "and only that one (%s)" % song.tracks[track].id)
	check(not _studio.synth_1.mix.is_soloed(), "another synthesizer's pair shows its own track")
	check(await _dark(_studio.synth_1.mix.solo), "dark")
	_music.clear_solo()


func test_on_the_stage_they_are_the_strip_and_the_laptops_daw_agrees() -> void:
	await _start()
	var keyboard: SynthKeyboard = _main.keyboard
	var strip: StringName = _strip_of(keyboard)
	check(strip != &"", "the stage's keys keyboard has a strip")
	await _sit(keyboard)
	_click(GearMix.MUTE_ID)
	check(Music.stage_muted(strip), "MUTE on a stage keyboard mutes its strip")
	check(not Music.is_muted(keyboard.track), "the song's own mute is another thing, untouched")
	check(await _lit(keyboard.mix.mute), "and MUTE is lit")
	# The DAW says the same, and takes it back.
	var laptop: Laptop = _main.laptop
	var at: int = -1
	var tracks: Array[Dictionary] = laptop.desk.tracks()
	for index: int in tracks.size():
		if StringName(str(tracks[index]["id"])) == strip:
			at = index
	check(at >= 0, "the DAW has a strip for it")
	check(laptop.desk.muted(strip), "and shows it muted")
	await _sit(laptop)
	laptop.show_daw(true)
	var arrived: Callable = func() -> bool:
		var view: Vector3 = laptop.global_transform * laptop.close_view.from
		return _main.rig.camera.global_position.distance_to(view) < 0.03
	check(await _until(arrived), "in to the DAW")
	await _frames(2)
	_click("mute:%d" % at)
	check(not Music.stage_muted(strip), "M on its strip in the DAW lets it back in")
	check(not keyboard.mix.is_muted(), "and the keyboard's pair says so")
	_click("solo:%d" % at)
	check(keyboard.mix.is_soloed(), "S in the DAW: the keyboard's SOLO is on")
	_main.leave()
	await _sit(keyboard)
	check(await _lit(keyboard.mix.solo), "lit")
	check(await _dark(keyboard.mix.mute), "and MUTE dark")
	_click(GearMix.SOLO_ID)
	check(not laptop.desk.soloed(strip), "SOLO off at the keyboard: the DAW agrees")
	# A stage drum machine: its strip, not its eight drums' own mutes.
	var drums: DrumMachine = _main.drums
	var drum_strip: StringName = _strip_of(drums)
	await _sit(drums)
	_click(GearMix.MUTE_ID)
	check(Music.stage_muted(drum_strip), "MUTE on a stage drum machine: its strip")
	for track: int in drums.tracks():
		check(not Music.is_muted(track), "its drums' own mutes are untouched")
	_click(GearMix.MUTE_ID)
	check(not Music.stage_muted(drum_strip), "and back")


# --- helpers ---


func _start() -> void:
	await get_tree().process_frame
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	await get_tree().process_frame
	await get_tree().physics_frame


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## The stage's strip of an instrument, or none.
func _strip_of(gear: Instrument) -> StringName:
	for entry: Stage.Entry in Music.stage.entries:
		if entry.gear == gear:
			return entry.id
	return &""


## Wait for a button of the pair to be lit, or dark (it is lit once a frame).
func _lit(button: GearButton) -> bool:
	return await _until(func() -> bool: return button.glow() == GearMix.LIT)


func _dark(button: GearButton) -> bool:
	return await _until(func() -> bool: return button.glow() == GearMix.IDLE)
