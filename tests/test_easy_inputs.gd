extends GearCase
## The easy machines are inputs plugged into the real instruments
## (iteration 15, package B; `docs/specs/19-real-instruments-easy-inputs.md`),
## in the real game with real presses: each writes plain notes into its
## instrument over what was there (the Lug into SYNTH 1, the Chord Bar into
## SYNTH 2, the Crank into SYNTH 3, the Bop Pot into the drum machine, all
## eight drums or the held blob's); a note moved by hand on the synthesizer
## is kept, nothing on the easy machine fights it, and a change of the
## chords on the laptop leaves it; the easy machine used again writes over
## it on the new chords. And the one seam (`GearPlug`) that package E's cable
## will plug into, and the god mode panel's lines.

const CROWD_SEED: int = 3
const TEMPO: float = 170.0

var _studio: Studio
var _music: SongPlayer


func test_the_lug_writes_into_synth_1_which_keeps_what_is_done_there() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	check(_studio.lug.plug.instrument == _studio.synth_1, "the Lug is plugged into SYNTH 1")
	eq(_studio.lug.track, _studio.synth_1.track, "and writes its track")
	# A note written on SYNTH 1 by steps first.
	await _go(_studio.synth_1)
	_click("step:3")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(_music.song.tracks[bass].has_note(3, _pitch_on(bass, 3)), "a note on SYNTH 1's step 4")
	# At the Lug, OFFBEAT: over it, in the Lug's sound.
	await _go(_studio.lug)
	_click("groove:3")
	eq(_starts(bass, 0), [2, 6, 10, 14], "OFFBEAT, on SYNTH 1's track")
	check(_music.song.tracks[bass].notes_at(3).is_empty(), "written over what was there")
	check(_music.song.tracks[bass].patch.begins_with("Lug, "), "in the Lug's sound")
	eq(_studio.lug.screen.status(), "", "as written")
	# At SYNTH 1: the same notes, one moved a step by hand.
	await _go(_studio.synth_1)
	_click("step:2")
	_key(KEY_BACKSPACE)
	_key(KEY_RIGHT)
	_key(KEY_A)
	_key(KEY_ENTER)
	eq(_starts(bass, 0), [3, 6, 10, 14], "the first note moved from step 3 to step 4")
	await _frames(2)
	eq(_studio.lug.screen.status(), "CHANGED ON SYNTH 1", "the Lug says so, and does nothing")
	eq(_studio.lug.groove(), -1, "no groove of its own now")
	var edited: String = _notes(bass)
	# The chords changed on the laptop: the bass stays as it is.
	await _go(_studio.laptop)
	_key(KEY_Y)
	eq(Array(_music.song.progression.chords), [0, 5, 3, 6], "Y: TOP FOUR")
	await _frames(2)
	eq(_notes(bass), edited, "the bass is SYNTH 1's: as it was, the moved note too")
	# The Lug again: over it, on the new chords.
	await _go(_studio.lug)
	_key(KEY_4)
	eq(_music.song.tracks[bass].length, 64, "OFFBEAT written over the four chords")
	eq(_starts(bass, 0), [2, 6, 10, 14], "the moved note gone")
	eq(_firsts(bass), [36, 44, 41, 46], "roots of Cm, Ab, Fm and Bb")
	eq(_studio.lug.screen.status(), "", "as written")
	# The chords changed with no hand edit: the face says the chords are old.
	_music.set_chord(1, 4)
	await _frames(2)
	eq(_studio.lug.screen.status(), "OLD CHORDS: PRESS A GROOVE", "older chords than the song's")
	eq(_studio.lug.strip.caption(), "WRITTEN OVER OLD CHORDS", "on its CHORD PROGRESSION too")
	eq(_firsts(bass), [36, 44, 41, 46], "and the bass as written")


func test_the_chord_bar_writes_into_synth_2_and_a_voicing_by_hand_stays() -> void:
	await _start()
	var keys: int = _music.song.track_index(&"keys")
	check(_studio.chord_bar.plug.instrument == _studio.synth_2, "plugged into SYNTH 2")
	await _go(_studio.synth_2)
	_click("step:5")
	_key(KEY_A)
	_key(KEY_ENTER)
	check(not _music.song.tracks[keys].notes_at(5).is_empty(), "a note on SYNTH 2's step 6")
	await _go(_studio.chord_bar)
	_click("rhythm:3")
	eq(_starts(keys, 0), [0, 6], "LAZY TWO on SYNTH 2")
	check(_music.song.tracks[keys].notes_at(5).is_empty(), "written over the note there")
	# At SYNTH 2, a note added to the chord on the one: voiced by hand.
	await _go(_studio.synth_2)
	var before: int = _music.song.tracks[keys].notes_at(0).size()
	_click("step:0")
	_key(KEY_D)
	_key(KEY_ENTER)
	eq(_music.song.tracks[keys].notes_at(0).size(), before + 1, "a ninth, D, on the chord")
	var voiced: String = _notes(keys)
	await _go(_studio.laptop)
	_key(KEY_Y)
	await _frames(2)
	eq(_notes(keys), voiced, "new chords: SYNTH 2 as it was voiced")
	await _go(_studio.chord_bar)
	await _frames(2)
	eq(_studio.chord_bar.screen.status(), "CHANGED ON SYNTH 2", "the Chord Bar says so")
	_click("rhythm:3")
	eq(_music.song.tracks[keys].notes_at(0).size(), before, "LAZY TWO again: over it")
	eq(_classes(keys, 0), [0, 3, 7, 10], "on the new chords: Cm7")
	eq(_classes(keys, Song.STEPS_PER_BAR), [0, 3, 7, 8], "Abmaj7 on the next")


func test_the_chord_bar_s_rec_plays_the_chords_in_as_a_chord_part() -> void:
	await _start()
	var keys: int = _music.song.track_index(&"keys")
	await _go(_studio.chord_bar)
	_click("rhythm:1")
	_click("record")
	for chord: int in [0, 5, 3, 6]:
		_click("chord:%d" % chord)
	_click("record")
	eq(Array(_music.song.progression.chords), [0, 5, 3, 6], "the song's chords, played in")
	eq(_music.song.tracks[keys].length, 64, "and SYNTH 2 four bars of them")
	for bar: int in 4:
		eq(_starts(keys, bar), [0, 4, 8, 12], "bar %d in PULSE" % (bar + 1))
	eq(_classes(keys, Song.STEPS_PER_BAR), [0, 4, 7, 9], "bar 2 on Am7")


func test_the_crank_writes_into_synth_3_with_its_rec() -> void:
	await _start()
	var lead: int = _music.song.track_index(&"lead")
	check(_studio.crank.plug.instrument == _studio.synth_3, "plugged into SYNTH 3")
	await _go(_studio.crank)
	await _turn_with_rec(lead, 16)
	check(not _music.song.tracks[lead].is_empty(), "turned with REC: SYNTH 3 has the arpeggio")
	# At SYNTH 3 the first note taken away by hand.
	await _go(_studio.synth_3)
	var first: int = _music.song.tracks[lead].notes[0].step
	_click("step:%d" % first)
	_key(KEY_BACKSPACE)
	_key(KEY_ENTER)
	check(_music.song.tracks[lead].notes_at(first).is_empty(), "its first note taken away")
	var edited: String = _notes(lead)
	await _go(_studio.laptop)
	_key(KEY_Y)
	await _frames(2)
	eq(_notes(lead), edited, "new chords: SYNTH 3 as it was left")
	await _go(_studio.crank)
	await _frames(2)
	eq(_studio.crank.card().split("\n")[1], "CHANGED ON SYNTH 3", "the Crank's card says so")
	await _turn_with_rec(lead, 64)
	eq(_music.song.tracks[lead].length, 64, "turned again with REC: over the four chords")
	check(not _music.song.tracks[lead].notes_at(first).is_empty(), "that step has a note again")
	var lane: Dictionary[String, bool] = {}
	for note: Note in _studio.crank.lane():
		lane["%d %d" % [note.step, note.pitch]] = true
	for note: Note in _music.song.tracks[lead].notes:
		check(lane.has("%d %d" % [note.step, note.pitch]), "what was turned: %s" % note)


func test_the_bop_pot_writes_the_drum_machine_every_drum_or_the_held_blob_s() -> void:
	await _start()
	var pot: BopPot = _studio.pot
	check(pot.plug.instrument == _studio.drums, "the Bop Pot is plugged into the drum machine")
	eq(pot.writer.drums(), _studio.drums.tracks(), "and writes its eight drums")
	var kick: int = _music.song.track_index(&"kick")
	var snare: int = _music.song.track_index(&"snare")
	var hat: int = _music.song.track_index(&"hat")
	await _go(_studio.drums)
	_click("step:0:3")
	check(_music.song.tracks[kick].has_note(3), "a kick on step 4, by hand")
	await _go(pot)
	_key(KEY_3)
	eq([pot.writer.heard(0), pot.writer.heard(1), pot.writer.heard(2)], [3, 3, 3], "BUSY 3")
	eq(pot.writer.heard(0), 3, "the kick by hand written over: BOOM plays the book's")
	var kicks: String = _notes(kick)
	# A snare hit added on the drum machine: the pot reads TAK as the beat's own.
	await _go(_studio.drums)
	var empty: int = _empty_step(snare)
	_click("step:1:%d" % empty)
	check(_music.song.tracks[snare].has_note(empty), "a snare by hand")
	await _go(pot)
	await _frames(1)
	eq(pot.writer.heard(1), PotWriter.OWN, "TAK: OWN, the drum machine's own beat")
	# TSS held, BUSY 5: only the hats and the cymbal are written.
	var hats: String = _notes(hat)
	_key(KEY_D, true)
	_key(KEY_5)
	_key(KEY_D, false)
	await _frames(1)
	eq(pot.writer.heard(2), 5, "TSS at BUSY 5")
	check(_notes(hat) != hats, "the hats written over")
	check(_music.song.tracks[snare].has_note(empty), "the snare by hand kept")
	eq(pot.writer.heard(1), PotWriter.OWN, "TAK still its own")
	eq(_notes(kick), kicks, "and the kick as it was")
	# BUSY 2 with nothing held: every drum written over.
	_key(KEY_2)
	await _frames(1)
	eq([pot.writer.heard(0), pot.writer.heard(1), pot.writer.heard(2)], [2, 2, 2], "BUSY 2: all")


func test_one_seam_says_which_instrument_each_writes_into() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	var lead: int = _music.song.track_index(&"lead")
	var lug: Lug = _studio.lug
	# Package E's cable will do this: the Lug plugged into SYNTH 3.
	lug.plug.instrument = _studio.synth_3
	eq(lug.track, lead, "plugged into SYNTH 3, the Lug writes the lead track")
	eq(lug.strip.track, lead, "and its CHORD PROGRESSION is heard there")
	await _go(lug)
	_click("groove:0")
	eq(_starts(lead, 0), [0], "HOLD on SYNTH 3")
	check(_music.song.tracks[bass].is_empty(), "the bass untouched")
	_click("record")
	check(_music.armed.has(lead) and not _music.armed.has(bass), "REC: SYNTH 3's")
	_click("record")
	_music.put_note(lead, 7, 60)
	await _frames(2)
	eq(lug.screen.status(), "CHANGED ON SYNTH 3", "and it names it")
	lug.plug.instrument = _studio.synth_1
	eq(lug.track, bass, "plugged back into SYNTH 1")
	eq(lug.screen.status(), "", "which it has written nothing into")
	# Nothing plugged in: the usual track (an easy machine made alone).
	var alone: GearPlug = GearPlug.new(_music, [&"keys"])
	eq(alone.track(), _music.song.track_index(&"keys"), "the usual id's track")
	eq(alone.state(), GearPlug.NOTHING, "nothing sent")


func test_the_god_mode_panel_says_what_each_writes_into() -> void:
	await _start()
	check(_main.god.says(&"studio.into.lug").contains("into SYNTH 1"), "the Lug: into SYNTH 1")
	check(_main.god.says(&"studio.into.chord_bar").contains("into SYNTH 2"), "the Chord Bar")
	check(_main.god.says(&"studio.into.crank").contains("into SYNTH 3"), "the Crank")
	check(_main.god.says(&"studio.into.pot").contains("drum machine"), "the Bop Pot")
	await _go(_studio.lug)
	_click("groove:1")
	await _go(_studio.chord_bar)
	_click("rhythm:0")
	check(_main.god.says(&"studio.into.lug").contains("as written"), "as written")
	_music.set_progression(Progression.new([3, 4]))
	check(_main.god.says(&"studio.into.lug").contains("over old chords"), "over old chords")
	check(_main.god.press(&"studio.write_again"), "WRITE")
	check(_main.god.says(&"studio.into.lug").contains("as written"), "written again")
	check(_main.god.says(&"studio.into.chord_bar").contains("as written"), "both")
	eq(_music.song.tracks[_music.song.track_index(&"bass")].length, 32, "over the two chords")


# --- helpers ---


func _start() -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	_music.set_param("tempo", TEMPO)
	await get_tree().process_frame
	await get_tree().physics_frame


## Sit down at a piece of gear, the camera there at once.
func _go(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## At the Crank: REC (its synthesizer's own), C held until the lead is
## `steps` long and every bar of it plays what the crank turns and nothing
## else, let go, REC off.
func _turn_with_rec(lead: int, steps: int) -> void:
	_click("record")
	check(_music.records(lead), "REC: SYNTH 3 records")
	_key(KEY_C, true)
	var lap: Callable = func() -> bool:
		var track: Track = _music.song.tracks[lead]
		return track.length >= steps and _covers(track, steps) and _all_turned(track)
	# A lap and a step: the step heard first as it starts is the track's own.
	var deadline: int = Time.get_ticks_msec() + 20000
	while not lap.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(lap.call(), "turned round %d steps" % steps)
	_key(KEY_C, false)
	check(await _until(func() -> bool: return not _studio.crank.turning), "let go")
	_click("record")


## Whether every note of a track is one the crank plays, where it plays it.
func _all_turned(track: Track) -> bool:
	var lane: Dictionary[String, bool] = {}
	for note: Note in _studio.crank.lane():
		lane["%d %d" % [note.step, note.pitch]] = true
	for note: Note in track.notes:
		if not lane.has("%d %d" % [note.step, note.pitch]):
			return false
	return true


## Whether every bar of the first `steps` of a track has notes.
static func _covers(track: Track, steps: int) -> bool:
	for bar: int in steps / Song.STEPS_PER_BAR:
		var any: bool = false
		for note: Note in track.notes:
			if note.step / Song.STEPS_PER_BAR == bar:
				any = true
				break
		if not any:
			return false
	return true


## The pitch of the first note on a step, or -1.
func _pitch_on(track: int, step: int) -> int:
	var found: Array[Note] = _music.song.tracks[track].notes_at(step)
	return found[0].pitch if not found.is_empty() else -1


## The steps of a bar the track's notes start on, within the bar, once each.
func _starts(track: int, bar: int) -> Array[int]:
	var out: Array[int] = []
	for note: Note in _music.song.tracks[track].notes:
		var at: int = note.step - bar * Song.STEPS_PER_BAR
		if at >= 0 and at < Song.STEPS_PER_BAR and not at in out:
			out.append(at)
	out.sort()
	return out


## The pitch of the first note of each bar of a track.
func _firsts(track: int) -> Array[int]:
	var out: Array[int] = []
	var item: Track = _music.song.tracks[track]
	for bar: int in item.length / Song.STEPS_PER_BAR:
		for note: Note in item.notes:
			if note.step >= bar * Song.STEPS_PER_BAR:
				out.append(note.pitch)
				break
	return out


## The pitch classes on a step, once each, in order.
func _classes(track: int, step: int) -> Array[int]:
	var out: Array[int] = []
	for note: Note in _music.song.tracks[track].notes_at(step):
		if not posmod(note.pitch, 12) in out:
			out.append(posmod(note.pitch, 12))
	out.sort()
	return out


## Every note of a track, as step:pitch:velocity:length.
func _notes(track: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in _music.song.tracks[track].notes:
		out.append("%d:%d:%d:%d" % [note.step, note.pitch, note.velocity, note.length])
	return " ".join(out)


## A step of a bar with no hit on it.
func _empty_step(track: int) -> int:
	for step: int in [7, 9, 11, 13, 15, 5, 3, 1]:
		if not _music.song.tracks[track].has_note(step):
			return step
	return -1
