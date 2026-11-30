extends GearCase
## Iteration 15, package D2, in the game (`docs/specs/19-real-instruments-
## easy-inputs.md`): SYNTH 4, a fourth synthesizer in the studio on a track
## of its own (`keys_3`), a full instrument like the other three, and the
## rest of the game knowing it by its track alone (`SongTracks`): a note
## drawn on its piano roll, heard on its track and no other; its row on the
## studio laptop's ARRANGE muted on a bar and on a beat, a lane of its cutoff
## drawn, a rule, its loop shared with another section and written there;
## FROM A LOOP over a song using it, shaped as the keys; the chords page
## fitting it while empty; the Lug plugged into it; written to a cartridge;
## saved, read back and played at the party, on the stage's second keyboard;
## the guided recipes' readings; the god mode panel. And a fifth
## synthesizer, added by one line in the line-up (`StudioSynths.lineup`).
## With real mouse and key events on parts found by id.

const CROWD_SEED: int = 3
## A bar is a second.
const TEMPO: float = 240.0
const SAVES_IN: String = "res://.shots/tests/fourth_synth_%d/"
## The piano roll's lowest row shown.
const LOW: int = 48
## Where the fifth synthesizer of the test stands: in the middle of the
## room, out of every way the test takes (it focuses, it does not walk).
const FIFTH: Array = [&"bass_3", Vector3(-1.4, 0.0, 17.0)]
## How many synthesizers the game's line-up has: what is put back.
const SYNTHS: int = 4

var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop
var _saves: String = ""
var _saved_dir: String = ""
## SYNTH 4's track, and the first set's synth tracks.
var _keys_3: int = -1
var _bass: int = -1
var _keys: int = -1
var _lead: int = -1


func test_synth_4_stands_in_the_studio_on_a_track_of_its_own() -> void:
	await _start()
	var song: Song = _music.song
	var synth: SynthKeyboard = _studio.synth_4
	eq(_studio.synths.size(), 4, "the studio has four synthesizers")
	check(synth != null and synth == _studio.synths[3], "SYNTH 4 is the fourth")
	if synth == null:
		return
	eq(synth.title, "SYNTH 4", "named on its body")
	eq(synth.gear_name, "studio_synth_4", "the tools' name")
	eq(synth.track, _keys_3, "it plays keys_3, a track of its own")
	eq(synth.playable_tracks(), [_keys_3] as Array[int], "that one alone")
	check(synth in _main.gear, "it can be walked up to")
	check(_studio.contains(synth.global_position + Vector3.UP), "in the studio")
	check(synth.global_position.x > _studio.synth_3.global_position.x, "right of SYNTH 3")
	check(synth.prompt().contains("SYNTH 4"), "its prompt names it")
	eq(
		_music.synthesizers,
		[_bass, _keys, _lead, _keys_3] as Array[int],
		"the studio's song player knows the tracks its synthesizers play"
	)
	eq(synth.slot.color(), song.tracks[_keys_3].color, "lit in its track's colour")
	check(_main.god.says(&"studio.synth_4").contains("keys 3"), "its line in the god mode panel")
	var gold: Vector3 = _rgb(song.tracks[_keys_3].color)
	for other: int in [_bass, _keys, _lead]:
		var apart: float = gold.distance_to(_rgb(song.tracks[other].color))
		check(apart > 0.4, "a colour apart from %s's (%.2f)" % [song.tracks[other].id, apart])
	# A key held: its track sounds, and no other synth track.
	await _sit(synth)
	_key(KEY_A, true)
	var sounding: Callable = func() -> bool: return _music.track_voices(_keys_3) > 0
	check(await _until(sounding), "a key held at SYNTH 4 sounds on keys_3")
	for other: int in [_bass, _keys, _lead]:
		eq(_music.track_voices(other), 0, "and not on %s" % song.tracks[other].id)
	_key(KEY_A, false)
	# Its piano roll: a note drawn goes into keys_3, nothing else changes.
	var before: PackedStringArray = _tracks_now()
	_key(KEY_N)
	synth.roll.low = LOW
	synth.stand.settle()
	_main.rig.snap()
	await _frames(3)
	check(synth.roll.open, "N: its piano roll is up")
	_click("cell:0:60")
	_click("cell:8:64")
	check(song.tracks[_keys_3].has_note(0, 60), "a note drawn on its piano roll, in keys_3")
	check(song.tracks[_keys_3].has_note(8, 64), "and another")
	var after: PackedStringArray = _tracks_now()
	for track: int in song.tracks.size():
		if track != _keys_3:
			eq(after[track], before[track], "%s untouched" % song.tracks[track].id)
	_key(KEY_ESCAPE)
	await _frames(2)
	# Heard: the loop played, keys_3 sounds.
	await wall_seconds(0.3)
	var quiet: Callable = func() -> bool: return _music.track_voices(_keys_3) == 0
	await _until(quiet)
	_music.set_playing(true)
	check(await _until(sounding), "played, SYNTH 4's notes are heard on keys_3")
	var lit: Callable = func() -> bool: return _music.track_level(_keys_3) > 0.0
	check(await _until(lit), "its level lights it")
	_music.set_playing(false)
	_finish()


func test_its_row_on_arrange_is_muted_automated_ruled_and_shared() -> void:
	await _start()
	_music.load_song(_two_bars())
	_music.set_playing(false)
	await _arrange()
	var song: Song = _music.song
	var page: ArrangePage = _laptop.arrange
	check(_keys_3 in ArrangeLayout.tracks_of(song, 0), "SYNTH 4's track has a row")
	check(_laptop.part("mute:%d:1" % _keys_3) != null, "with a cell on every bar")
	# A bar muted, with a tap.
	_click("mute:%d:1" % _keys_3)
	check(song.sections[0].is_muted(_keys_3, 1), "a tap mutes it on bar 2")
	check(not song.sections[0].is_muted(_keys_3, 0), "not on bar 1")
	# A beat muted (BARS / BEATS), on bar 1's last beat.
	_click("beats")
	_click("mute:%d:0@3" % _keys_3)
	check(song.sections[0].is_beat_muted(_keys_3, 3), "counting beats: its fourth beat muted")
	_click("beats")
	# Its cutoff drawn along a lane.
	_click("open:%d" % _keys_3)
	eq(page.knobs.open.get(_keys_3, ""), "cutoff", "its knob opens a lane of its cutoff")
	_press("auto:%d:0@0.05" % _keys_3)
	_move("auto:%d:1@0.97" % _keys_3)
	_release("auto:%d:1@0.97" % _keys_3)
	var lane: Array = song.sections[0].changes.filter(
		func(change: Section.Change) -> bool:
			return change.track == _keys_3 and change.param == "cutoff"
	)
	eq(lane.size(), 1, "a sweep of keys_3's cutoff, the section's own")
	_click("done")
	# A rule: it plays only on the section's first bar.
	_click("only:%d" % _keys_3)
	_click("where:1")
	_click("only_done")
	check(song.sections[0].only.has(_keys_3), "FIRST BAR: a rule of its own")
	# COPY, then its loop shared with the verse.
	_click("copy")
	eq(song.sections.size(), 2, "COPY: a second section")
	check(not SectionLoops.is_shared(song, 1, _keys_3), "its loop a copy")
	_click("link:%d" % _keys_3)
	eq(page.loops.whose(), "KEYS 3", "its loop's chooser names its track")
	_click("share:0")
	check(SectionLoops.is_shared(song, 1, _keys_3), "SHARE WITH VERSE: one loop")
	check(not SectionLoops.is_shared(song, 1, _bass), "the bass still a copy")
	_click("link_done")
	check(
		_main.god.says(&"arrange.loops").contains("KEYS 3"),
		"the god mode panel says it: %s" % _main.god.says(&"arrange.loops")
	)
	# At SYNTH 4, in the copy: its screen says both, and a note written there
	# is the verse's too.
	await _go(_studio.synth_4)
	check(
		_studio.synth_4.screen.section_line().begins_with("SECTION VERSE 2 + VERSE"),
		"its screen: %s" % _studio.synth_4.screen.section_line()
	)
	_click("step:6")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(6 in _starts_of(song.sections[1].patterns[_keys_3]), "a note in VERSE 2")
	check(6 in _starts_of(song.sections[0].patterns[_keys_3]), "and in VERSE: one loop")
	_main.leave()
	await _frames(2)
	_finish()


func test_from_a_loop_shapes_it_as_the_keys() -> void:
	await _start()
	var loop: Song = _two_bars()
	loop.name = "House loop"
	loop.sections[0].bars = 0
	_music.load_song(loop)
	_music.set_playing(false)
	await _arrange()
	_key(KEY_L)
	await _frames(2)
	var song: Song = _music.song
	check(song.sections.size() >= 4, "a whole song")
	eq(_laptop.arrange.genre, SongShapes.HOUSE, "in the house shape")
	for index: int in song.sections.size():
		var here: Section = song.sections[index]
		eq(
			here.mutes[_keys_3],
			here.mutes[_keys],
			"%s: keys_3 muted where the keys are" % here.name
		)
		eq(
			SectionLoops.sharers(song, index, _keys_3).size(),
			song.sections.size(),
			"%s: its loop one loop in every section" % here.name
		)
	var intro: Section = song.sections[song.index_of_section("INTRO")]
	check(intro.silent_on(_keys_3, 0), "silent on the intro's first bar")
	var drop: Section = song.sections[song.index_of_section("DROP")]
	check(not drop.silent_on(_keys_3, 0), "and heard in the drop")
	_finish()


func test_the_chords_page_fits_it_and_the_lug_plugs_into_it() -> void:
	await _start()
	var song: Song = _music.song
	# Four chords typed on the laptop: the empty synth tracks, its too, are as
	# long as them.
	await _go(_laptop)
	_key(KEY_Y)
	eq(song.progression.size(), 4, "four chords")
	await _frames(2)
	for track: int in [_bass, _keys, _lead, _keys_3]:
		eq(
			song.tracks[track].length,
			64,
			"%s, empty, as long as the chords" % song.tracks[track].id
		)
	# The Lug plugged into SYNTH 4 (as package E's cable will): its groove
	# goes into keys_3, SYNTH 1's bass is left alone.
	var lug: Lug = _studio.lug
	lug.plug.instrument = _studio.synth_4
	eq(lug.track, _keys_3, "the Lug writes SYNTH 4's track")
	eq(lug.plug.title(), "SYNTH 4", "and says so")
	await _go(lug)
	_click("groove:3")
	eq(_starts(_keys_3), [2, 6, 10, 14], "OFFBEAT, on SYNTH 4's track")
	check(song.tracks[_bass].is_empty(), "SYNTH 1's bass left alone")
	eq(lug.plug.state(), GearPlug.SENT, "as sent")
	# Moved on SYNTH 4 by hand: the Lug says so.
	await _go(_studio.synth_4)
	_click("step:2")
	_key(KEY_BACKSPACE)
	await _frames(2)
	eq(lug.plug.state(), GearPlug.CHANGED, "changed on SYNTH 4")
	eq(lug.screen.status(), "CHANGED ON SYNTH 4", "the Lug's face says where")
	lug.plug.instrument = _studio.synth_1
	_main.leave()
	await _frames(2)
	_finish()


func test_saved_read_back_played_at_the_party_and_written_to_a_cartridge() -> void:
	await _start()
	var song: Song = _music.song
	await _sit(_studio.synth_4)
	for step: int in [0, 4, 8, 12]:
		_click("step:%d" % step)
		_key(KEY_A)
		_key(KEY_ENTER)
	eq(song.tracks[_keys_3].notes.size(), 4, "four notes written on SYNTH 4 by steps")
	var path: String = _saves.path_join("synth-4.json")
	eq(_music.save_song(path), path, "the song is saved")
	check(FileAccess.get_file_as_string(path).contains('"keys_3"'), "with SYNTH 4's track")
	var back: Song = Song.load_file(path)
	check(back != null, "read back")
	if back == null:
		return
	eq(back.warnings, PackedStringArray(), "nothing put right")
	eq(_notes(back.tracks[_keys_3]), _notes(song.tracks[_keys_3]), "its notes as they were")
	# At the party, as a song of the list goes (`Main.play_song`): the right
	# side heard, where the stage's second keyboard plays keys_3.
	var stage: SynthKeyboard = _main.synth
	eq(stage.track, _keys_3, "the stage's second keyboard plays keys_3")
	_main.leave()
	await _frames(2)
	back.tempo = TEMPO
	Music.load_song(back)
	Music.hear_side(Track.RIGHT)
	Music.set_playing(true)
	var heard: Callable = func() -> bool: return Music.track_voices(_keys_3) > 0
	check(await _until(heard), "SYNTH 4's part is heard at the party")
	var lit: Callable = func() -> bool: return Music.track_level(_keys_3) > 0.0
	check(await _until(lit), "on the stage's second keyboard's track")
	Music.set_playing(false)
	# Written to an empty cartridge at SYNTH 4: a keys cartridge of its notes.
	await _sit(_studio.synth_4)
	var synth: SynthKeyboard = _studio.synth_4
	var empty: CartridgeThing = _main.cartridges.pool.take_cartridge(
		null, Transform3D(Basis.IDENTITY, synth.slot.mouth() + Vector3.UP)
	)
	check(synth.slot.insert(empty), "an empty cartridge goes in")
	var made: Cartridge = synth.slot.write()
	synth.slot.finish_naming()
	check(made != null, "WRITE writes it")
	if made == null:
		_finish()
		return
	eq(made.kind, Cartridge.KEYS, "a keys cartridge (its track's part)")
	eq(made.parts[Cartridge.KEYS].notes.size(), 4, "with SYNTH 4's notes")
	# Carried to the stage, into its second keyboard: on keys_3 there too.
	_main.leave()
	await _frames(2)
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	var carried: CartridgeThing = _main.cartridges.pool.take_cartridge(
		made, Transform3D(Basis.IDENTITY, stage.slot.mouth() + Vector3.UP)
	)
	check(stage.slot.insert(carried), "it goes into the stage's second keyboard")
	var poured: Callable = func() -> bool: return Music.song.tracks[_keys_3].notes.size() == 4
	check(await _until(poured), "and pours into the party's keys_3, on the bar line")
	_finish()


func test_the_guided_recipes_see_it() -> void:
	await _start()
	var song: Song = _music.song
	check(GuideStep.gear_names().has("synth_4"), "a step can send the player to synth_4")
	eq(_main.guides.gear_called("synth_4"), _studio.synth_4, "found by that name")
	var before: Dictionary[String, int] = SongFacts.readings(song)
	_music.put_note(_keys_3, 0, 60, 100, 2)
	var after: Dictionary[String, int] = SongFacts.readings(song)
	check(before.has("notes:keys_3"), "its notes are read")
	check(before["notes:keys_3"] != after["notes:keys_3"], "a note on it changes the reading")
	# The song as built is put back with SYNTH 4's track too.
	var snapshot: GuideSnapshot = GuideSnapshot.new(song)
	_music.put_note(_keys_3, 4, 62, 100, 2)
	_music.set_playing(false)
	check(snapshot.restore(_music) >= 0, "put back")
	var back: Callable = func() -> bool: return not song.tracks[_keys_3].has_note(4, 62)
	check(await _until(back), "SYNTH 4's note since is gone again")
	check(_music.song.tracks[_keys_3].has_note(0, 60), "and the one before is there")
	_finish()


func test_a_fifth_synthesizer_is_a_line_in_the_line_up() -> void:
	await _start(true)
	var song: Song = _music.song
	var bass_3: int = song.track_index(&"bass_3")
	eq(_studio.synths.size(), 5, "one line more: five synthesizers")
	var fifth: SynthKeyboard = _studio.get("synth_5") as SynthKeyboard
	check(fifth != null and fifth == _studio.synths[4], "SYNTH 5, by the recipes' name")
	if fifth == null:
		_finish()
		return
	eq(fifth.title, "SYNTH 5", "named on its body")
	eq(fifth.gear_name, "studio_synth_5", "the tools' name")
	eq(fifth.track, bass_3, "on its track")
	check(fifth in _main.gear, "it can be walked up to")
	check(bass_3 in _music.synthesizers, "the song player knows it")
	check(_main.god.says(&"studio.synth_5").contains("bass 3"), "a line in the god mode panel")
	check(GuideStep.gear_names().has("synth_5"), "a step can send the player to it")
	eq(_main.guides.gear_called("synth_5"), fifth, "found by that name")
	# The chords page fits it while empty.
	_music.set_progression(Progression.new([0, 5, 3, 4]))
	await _frames(2)
	eq(song.tracks[bass_3].length, 64, "empty, as long as the four chords")
	# A note on it, by steps: its track's.
	await _sit(fifth)
	_click("step:0")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(not song.tracks[bass_3].is_empty(), "a note written at SYNTH 5 is on bass_3")
	# Its row on ARRANGE, and FROM A LOOP shapes it as the bass.
	await _arrange()
	check(bass_3 in ArrangeLayout.tracks_of(song, 0), "its row on ARRANGE")
	_key(KEY_L)
	await _frames(2)
	song = _music.song
	check(song.sections.size() >= 4, "FROM A LOOP: a whole song")
	for here: Section in song.sections:
		eq(here.mutes[bass_3], here.mutes[_bass], "%s: muted where the bass is" % here.name)
	check(
		_main.god.says(&"arrange.loops").contains("BASS 3"),
		"its loop shared: %s" % _main.god.says(&"arrange.loops")
	)
	_main.leave()
	await _frames(2)
	_finish()


# --- helpers ---


## Two bars: the kick on every beat, and on SYNTH 4's track a note on every
## beat (C4).
func _two_bars() -> Song:
	var song: Song = Song.new()
	song.name = "Verse"
	song.tempo = TEMPO
	song.sections[0].name = "VERSE"
	song.sections[0].bars = 2
	var kick: int = song.track_index(&"kick")
	var keys_3: int = song.track_index(&"keys_3")
	for beat: int in 4:
		song.tracks[kick].put(Note.new(beat * 4, Note.DRUM_PITCH, 120))
		song.tracks[keys_3].put(Note.new(beat * 4, 60, 100, 2))
	return song


func _start(fifth: bool = false) -> void:
	_put_back_the_lineup()
	if fifth:
		StudioSynths.lineup.append(FIFTH)
	_saved_dir = Cartridge.save_dir
	_saves = SAVES_IN % OS.get_process_id()
	Cartridge.save_dir = _saves
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_saves))
	_clear_saves()
	RollClipboard.empty()
	PianoRoll.hears = true
	Music.recording = false
	Music.armed.clear()
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_laptop = _studio.laptop
	_music.armed.clear()
	_music.set_param("tempo", TEMPO)
	_keys_3 = _music.song.track_index(&"keys_3")
	_bass = _music.song.track_index(&"bass")
	_keys = _music.song.track_index(&"keys")
	_lead = _music.song.track_index(&"lead")
	await get_tree().process_frame
	await get_tree().physics_frame


func _finish() -> void:
	_put_back_the_lineup()
	Cartridge.save_dir = _saved_dir
	RollClipboard.empty()
	_clear_saves()


## The line-up as the game has it: a fifth added by a test taken away (the
## list is static, and outlives a game in the process).
func _put_back_the_lineup() -> void:
	while StudioSynths.lineup.size() > SYNTHS:
		StudioSynths.lineup.pop_back()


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


func _go(gear: Instrument) -> void:
	await _sit(gear)


## At the studio's laptop on ARRANGE, the camera where it leans in to.
func _arrange() -> void:
	await _sit(_laptop)
	_key(KEY_A)
	_main.rig.snap()
	await _frames(3)


## Every track of the studio's song as it stands now: its notes and its
## knobs, a line each.
func _tracks_now() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for track: Track in _music.song.tracks:
		var notes: Array = track.notes.map(func(note: Note) -> Array: return note.to_array())
		lines.append(JSON.stringify([notes, track.params, track.length]))
	return lines


func _notes(track: Track) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for note: Note in track.notes:
		lines.append(str(note.to_array()))
	return " ".join(lines)


## The steps SYNTH 4's track's notes start on, in its first bar.
func _starts(track: int) -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[track].notes:
		if note.step < Song.STEPS_PER_BAR and not note.step in found:
			found.append(note.step)
	found.sort()
	return found


func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)


## The steps a loop's notes start on, each once, in order.
func _starts_of(pattern: TrackPattern) -> Array[int]:
	var found: Array[int] = []
	for note: Note in pattern.notes:
		if not note.step in found:
			found.append(note.step)
	found.sort()
	return found
