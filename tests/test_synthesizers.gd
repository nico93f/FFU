extends GearCase
## The studio's synthesizers (iteration 15, package A; four since D2), each on one
## track of the studio's song, named on its body. At any one of them
## everything pressed touches only its own track: its keys, its steps, its
## knobs, its red button, its LENGTH and its own REC (the drum machine's REC
## its eight drums). Loops of up to eight bars, written, saved, loaded and
## heard. Every real instrument's screen names the section it writes into.
## Any synth cartridge goes into any synthesizer, in the studio and on the
## stage. In the game itself, with real mouse and key events.

const CROWD_SEED: int = 3
const SAVES_IN: String = "res://.shots/tests/synthesizers_%d"
## How long the wait for the eighth bar may take, in seconds of the wall.
const EIGHT_BARS_SECONDS: float = 20.0

var _studio: Studio
var _music: SongPlayer
var _saved_dir: String = ""
var _saves: String = ""


func test_four_synthesizers_each_on_a_track_of_its_own() -> void:
	await _start()
	var song: Song = _music.song
	var tracks: Array[int] = [
		song.track_index(&"bass"),
		song.track_index(&"keys"),
		song.track_index(&"lead"),
		song.track_index(&"keys_3")
	]
	# Three since package A, four since D2 (SYNTH 4 on keys_3).
	eq(_studio.synths.size(), 4, "the studio has four synthesizers")
	for index: int in 4:
		var synth: SynthKeyboard = _studio.synths[index]
		var called: String = "SYNTH %d" % (index + 1)
		eq(synth.title, called, "%s is named on its body" % called)
		eq(synth.track, tracks[index], "%s plays one track" % called)
		eq(synth.playable_tracks(), [tracks[index]] as Array[int], "%s: that one alone" % called)
		eq(synth.gear_name, "studio_synth_%d" % (index + 1), "%s: the tools' name" % called)
		check(synth in _main.gear, "%s can be walked up to" % called)
		check(_studio.contains(synth.global_position + Vector3.UP), "%s is in the studio" % called)
		check(synth.part("track:1") == null, "%s has no buttons to switch tracks" % called)
		check(synth.prompt().contains(called), "%s: its prompt names it" % called)
	eq(_studio.synth_2, _studio.synths[1], "the recipes name them synth_1 to synth_4")
	eq(_studio.synth_4, _studio.synths[3], "SYNTH 4 too")

	# At each one, a key, a note written by steps and a knob: its track's alone.
	for index: int in 4:
		var synth: SynthKeyboard = _studio.synths[index]
		var called: String = synth.title
		await _sit(synth)
		var before: PackedStringArray = _tracks_now()
		eq(synth.screen.section_line().split(" ")[1], "LOOP", "%s: the screen says LOOP" % called)
		# The last one's notes ring out first (the one written by steps sounds
		# a mix or two after it was written).
		await wall_seconds(0.3)
		check(await _until(_synths_quiet.bind(tracks)), "%s: quiet to begin with" % called)
		_key(KEY_A, true)
		# (One track's voices: `voices(&"keys")` is the loudest of the keys
		# and its twins, SYNTH 4's keys_3 among them.)
		var at: int = tracks[index]
		var sounding: Callable = func() -> bool: return _music.track_voices(at) > 0
		check(await _until(sounding), "%s: a key held sounds on its track" % called)
		for other: int in tracks:
			if other != tracks[index]:
				eq(_music.track_voices(other), 0, "%s: no other track sounds" % called)
		_key(KEY_A, false)
		_key(KEY_ENTER)
		_key(KEY_S)
		_key(KEY_ENTER)
		_turn("knob:0", -40.0)
		var after: PackedStringArray = _tracks_now()
		for track: int in song.tracks.size():
			if track == tracks[index]:
				check(after[track] != before[track], "%s: its own track changed" % called)
			else:
				eq(
					after[track],
					before[track],
					"%s: %s untouched" % [called, song.tracks[track].id]
				)
		_main.leave()
		await _frames(2)
	_finish()


func test_the_red_button_length_and_rec_are_its_own_track_s() -> void:
	await _start()
	var song: Song = _music.song
	var bass: int = song.track_index(&"bass")
	var keys: int = song.track_index(&"keys")
	var lead: int = song.track_index(&"lead")
	var kick: int = song.track_index(&"kick")
	for track: int in [bass, keys, lead]:
		_music.put_note(track, 0, 60, 100, 2)
	_music.put_note(kick, 0)
	await _sit(_studio.synth_1)
	_key(KEY_0)
	check(_studio.synth_1.is_wiping(), "SYNTH 1's red button asks first")
	check(_studio.synth_1.wipe_question().contains("SYNTH 1"), "naming it")
	_key(KEY_0)
	check(song.tracks[bass].is_empty(), "twice: the bass track is empty")
	for track: int in [keys, lead, kick]:
		check(not song.tracks[track].is_empty(), "and %s is not" % song.tracks[track].id)

	# LENGTH: eight bars, its track alone.
	_click("length")
	_key(KEY_8)
	eq(song.tracks[bass].length, 128, "LENGTH and 8: the bass is eight bars long")
	for track: int in [keys, lead, kick]:
		eq(song.tracks[track].length, 16, "%s keeps its one bar" % song.tracks[track].id)
	eq(_studio.synth_1.writer.pager.bars(), 8, "its pages are its eight bars")
	await _frames(2)
	check(_studio.synth_1.body.bars[7].glow() > 0.0, "and its eighth bar button is lit")
	eq(_studio.synth_2.writer.pager.bars(), 1, "SYNTH 2's own loop is still one bar")

	# REC: its own track.
	_music.set_param("tempo", 240.0)
	_click("play")
	_click("record")
	check(_music.records(bass), "SYNTH 1's REC arms the bass")
	check(not _music.recording, "not every track")
	for track: int in [keys, lead, kick]:
		check(not _music.records(track), "%s is not recorded" % song.tracks[track].id)
	_key(KEY_A, true)
	await wall_seconds(0.15)
	_key(KEY_A, false)
	var written: Callable = func() -> bool: return not song.tracks[bass].is_empty()
	check(await _until(written), "a note played on SYNTH 1 is written into the bass")
	await _sit(_studio.synth_2)
	await _frames(2)
	check(not _studio.synth_2.is_recording(), "at SYNTH 2 REC is off")
	var rec: GearButton = _studio.synth_2.part("record") as GearButton
	check(rec.glow() < 0.5, "and its REC button is dark (%.2f)" % rec.glow())
	var had: int = song.tracks[keys].notes.size()
	_key(KEY_A, true)
	await wall_seconds(0.15)
	_key(KEY_A, false)
	await wall_seconds(0.6)
	eq(song.tracks[keys].notes.size(), had, "a note played on SYNTH 2 is not written")
	_click("record")
	check(_music.records(keys) and _music.records(bass), "SYNTH 2's REC: the keys too")

	# The drum machine's REC: its eight drums and nothing else.
	await _sit(_studio.drums)
	_click("record")
	check(_studio.drums.tracks().all(_music.records), "the drum machine's REC: its eight drums")
	_click("record")
	check(not _studio.drums.tracks().any(_music.records), "off again")
	check(_music.records(bass) and _music.records(keys), "the synthesizers' stay as they are")
	_music.arm([bass, keys] as Array[int], false)
	_music.set_playing(false)
	_finish()


func test_an_eight_bar_loop_is_written_saved_loaded_and_heard() -> void:
	await _start()
	var song: Song = _music.song
	var synth: SynthKeyboard = _studio.synth_3
	var lead: int = synth.track
	await _sit(synth)
	_click("length")
	_click("bar:7")
	eq(song.tracks[lead].length, 128, "LENGTH and BAR 8: SYNTH 3's loop is eight bars")
	eq(song.bars(), 8, "and so the song's")
	_click("bar:7")
	eq(synth.writer.bar(), 7, "BAR 8 shows the eighth bar on the step pads")
	_click("step:0")
	eq(synth.writer.step, 7 * Song.STEPS_PER_BAR, "its first step is chosen")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(song.tracks[lead].has_note(112), "a note on the eighth bar's one")
	eq(song.tracks[lead].notes.size(), 1, "and no other")

	# Heard when the loop gets there, and not before (once the note heard as
	# it was written has sounded and rung out: it is a mix or two away).
	var previewed: Callable = func() -> bool: return _music.voices(&"lead") > 0
	check(await _until(previewed), "the note is heard as it is written")
	check(await _until(_synths_quiet.bind([lead] as Array[int])), "quiet to begin with")
	# The party stopped, the studio's song starts from its top on its own
	# clock (on the party's it would join wherever the party's count is).
	Music.set_playing(false)
	_music.set_param("tempo", 300.0)
	_click("play")
	var early: Array[bool] = [false]
	var deadline: int = Time.get_ticks_msec() + int(EIGHT_BARS_SECONDS * 1000.0)
	var heard: bool = false
	while Time.get_ticks_msec() < deadline and not heard:
		await get_tree().process_frame
		if _music.step < 100 and _music.step > 4 and _music.voices(&"lead") > 0:
			early[0] = true
		heard = _music.step >= 112 and _music.voices(&"lead") > 0
	check(heard, "the note is heard on the eighth bar")
	check(not early[0], "and the lead is silent before it")
	_click("play")

	# Saved and loaded.
	var path: String = _saves.path_join("eight_bars.json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_saves))
	eq(_music.save_song(path), path, "the song is saved")
	var back: Song = Song.load_file(path)
	check(back != null, "and read back")
	if back == null:
		_finish()
		return
	eq(back.tracks[lead].length, 128, "with its eight-bar lead")
	check(back.tracks[lead].has_note(112), "and the note on its eighth bar")
	eq(back.warnings, PackedStringArray(), "nothing put right")
	# Into the party's engine, which knows nothing of the studio: heard there.
	Music.load_song(back)
	Music.set_param("tempo", 300.0)
	Music.set_playing(true)
	deadline = Time.get_ticks_msec() + int(EIGHT_BARS_SECONDS * 1000.0)
	heard = false
	while Time.get_ticks_msec() < deadline and not heard:
		await get_tree().process_frame
		heard = Music.step >= 112 and Music.voices(&"lead") > 0
	check(heard, "loaded into another song player, it is heard on the eighth bar too")
	Music.set_playing(false)

	# Written to a cartridge: eight bars, and back the same.
	var empty: CartridgeThing = _main.cartridges.pool.take_cartridge(
		null, Transform3D(Basis.IDENTITY, synth.slot.mouth() + Vector3.UP)
	)
	check(synth.slot.insert(empty), "an empty cartridge goes in")
	var made: Cartridge = synth.slot.write()
	synth.slot.finish_naming()
	check(made != null, "WRITE writes it")
	if made != null:
		eq(made.bars, 8, "eight bars of it")
		eq(made.parts[&"lead"].notes.size(), 1, "with the note")
		eq(made.parts[&"lead"].notes[0].step, 112, "on the eighth bar")
		var read: Cartridge = Cartridge.load_file(made.path)
		check(read != null and read.bars == 8, "and so is the file")
	_finish()


func test_every_real_instrument_s_screen_names_the_section_it_writes_into() -> void:
	await _start()
	var song: Song = Song.new()
	song.name = "Two sections"
	song.sections[0].name = "VERSE"
	song.add_section("DROP", 4)
	song.arrangement = PackedInt32Array([0, 1])
	_music.load_song(song)
	_music.set_playing(false)
	# In the studio, where the laptop is awake: it sees the new song (and
	# chooses its first block) before anything is chosen on it.
	await _sit(_studio.synth_2)
	await _frames(3)
	var screens: Array[Callable] = []
	for synth: SynthKeyboard in _studio.synths:
		screens.append(synth.screen.section_line)
	screens.append(_studio.drums.screen.section_line)
	for says: Callable in screens:
		check((says.call() as String).begins_with("SECTION VERSE"), "says VERSE: %s" % says.call())
	_studio.laptop.arrange.choose(1)
	await _frames(3)
	for says: Callable in screens:
		check((says.call() as String).begins_with("SECTION DROP"), "says DROP: %s" % says.call())
	# And what is written goes into that section's loop.
	var keys: int = _music.song.track_index(&"keys")
	await _sit(_studio.synth_2)
	_key(KEY_ENTER)
	_key(KEY_A)
	_key(KEY_ENTER)
	check(not _music.song.sections[1].patterns[keys].is_empty(), "a note written goes into DROP")
	check(_music.song.sections[0].patterns[keys].is_empty(), "and not into VERSE")
	await _sit(_studio.drums)
	var kick: int = _music.song.track_index(&"kick")
	_click("step:%d:4" % _studio.drums.tracks().find(kick))
	check(_music.song.sections[1].patterns[kick].has_note(4), "a hit put goes into DROP")
	check(_music.song.sections[0].patterns[kick].is_empty(), "not into VERSE")
	_finish()


func test_any_synth_cartridge_goes_into_any_synthesizer() -> void:
	await _start()
	var song: Song = _music.song
	var bass: int = song.track_index(&"bass")
	var lead: int = song.track_index(&"lead")
	var found: Cartridge = _found(Cartridge.BASS)
	check(found != null, "a found bass cartridge ships")
	if found == null:
		_finish()
		return
	# In the studio: a bass cartridge into SYNTH 3, on the lead track.
	var synth: SynthKeyboard = _studio.synth_3
	await _sit(synth)
	var thing: CartridgeThing = _main.cartridges.pool.take_cartridge(
		found, Transform3D(Basis.IDENTITY, synth.slot.mouth() + Vector3.UP)
	)
	check(synth.slot.accepts(thing), "SYNTH 3 takes a bass cartridge")
	check(synth.slot.insert(thing), "it goes in")
	var notes: int = found.parts[&"bass"].notes.size()
	var poured: Callable = func() -> bool:
		return not synth.slot.is_pouring() and song.tracks[lead].notes.size() == notes
	check(await _until(poured), "and pours into SYNTH 3's track, the lead, every note")
	eq(song.tracks[lead].patch, found.parts[&"bass"].patch, "its sound too")
	check(song.tracks[bass].is_empty(), "the bass track is left alone")
	eq(synth.track, lead, "SYNTH 3 stays on its track")
	eq(thing.cartridge.kind, Cartridge.BASS, "the cartridge is still a bass one, for the shelf")
	eq(synth.slot.color(), song.tracks[lead].color, "the slot is lit in its track's colour")
	var range_now: Vector2i = song.tracks[lead].pitch_range()
	check(
		range_now.x >= synth.base and range_now.y < synth.base + KeyboardBody.KEY_COUNT,
		"its keys moved to the cartridge's notes (%s from %d)" % [range_now, synth.base]
	)
	_main.leave()

	# On the stage: a lead cartridge into the bass keyboard.
	var lead_cartridge: Cartridge = _found(Cartridge.LEAD)
	var stage_bass: SynthKeyboard = _main.bass_keyboard
	var party_bass: int = Music.song.track_index(&"bass")
	var party_lead: int = Music.song.track_index(&"lead")
	var lead_thing: CartridgeThing = _main.cartridges.pool.take_cartridge(
		lead_cartridge, Transform3D(Basis.IDENTITY, stage_bass.slot.mouth() + Vector3.UP)
	)
	check(stage_bass.slot.accepts(lead_thing), "the stage's bass keyboard takes a lead cartridge")
	check(stage_bass.slot.insert(lead_thing), "it goes in")
	var lead_notes: int = lead_cartridge.parts[&"lead"].notes.size()
	var landed: Callable = func() -> bool:
		return Music.song.tracks[party_bass].notes.size() == lead_notes
	check(await _until(landed), "and pours into the bass track, on the bar line")
	check(Music.song.tracks[party_lead].is_empty(), "not into the lead's")
	_finish()


func test_the_god_mode_panel_has_the_studio_s_synthesizers() -> void:
	await _start()
	var god: GodMode = _main.god
	check(god.says(&"studio.synth_1").contains("bass"), "SYNTH 1's line says its track")
	god.set_value(&"studio.bars", 7)
	for synth: SynthKeyboard in _studio.synths:
		eq(synth.writer.pager.bars(), 8, "%s: every loop eight bars" % synth.title)
	eq(_studio.drums.pager.bars(), 8, "the drum machine's too")
	god.set_value(&"studio.rec", true)
	for track: int in _music.song.set_tracks(0):
		check(
			_music.records(track), "every real instrument's REC: %s" % _music.song.tracks[track].id
		)
	god.set_value(&"studio.rec", false)
	check(_music.armed.is_empty(), "and off again")
	_finish()


# --- helpers ---


func _start() -> void:
	_saved_dir = Cartridge.save_dir
	_saves = SAVES_IN % OS.get_process_id()
	Cartridge.save_dir = _saves
	_clear_saves()
	Music.recording = false
	Music.armed.clear()
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	Cartridge.save_dir = _saved_dir
	_clear_saves()


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(_saves):
		return
	for file: String in DirAccess.get_files_at(_saves):
		DirAccess.remove_absolute(_saves.path_join(file))


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## Every track of the studio's song as it stands now: its notes and its
## knobs, a line each.
func _tracks_now() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for track: Track in _music.song.tracks:
		var notes: Array = track.notes.map(func(note: Note) -> Array: return note.to_array())
		lines.append(JSON.stringify([notes, track.params, track.length]))
	return lines


## Whether none of these tracks of the studio's song has a voice sounding.
func _synths_quiet(tracks: Array[int]) -> bool:
	for track: int in tracks:
		if _music.track_voices(track) > 0:
			return false
	return true


## A found cartridge of a kind, with notes.
func _found(kind: StringName) -> Cartridge:
	for cartridge: Cartridge in Cartridge.found():
		if cartridge.kind == kind and cartridge.parts[kind].notes.size() > 0:
			return cartridge
	return null
