extends GearCase
## The easy machines redesigned as inputs plugged into the real instruments
## (iteration 15, package F; `docs/specs/19-real-instruments-easy-inputs.md`,
## the pictures in `auditions/2026-11-29-easy-inputs/`), in the real game
## with real presses: each machine's screen shows its instrument's notes as
## they are, a note changed by hand there orange, the white dashed box round
## what the next press writes over; the Bop Pot's blobs that the next turn of
## BUSY writes are awake and the others asleep, its lip screen saying it; the
## lamps; and TAKE BACK putting the last write back, never over a hand edit.

const CROWD_SEED: int = 3
const TEMPO: float = 170.0

var _studio: Studio
var _music: SongPlayer


func test_the_lug_s_screen_is_synth_1_s_bass_and_a_note_by_hand_is_orange() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	_music.set_progression(Progression.new([0, 5, 3, 6]))
	var lug: Lug = _studio.lug
	await _go(lug)
	eq(lug.screen.next_words(), "NEXT GROOVE WRITES ALL 4 BARS", "the dashed box: all four bars")
	eq(lug.body.lamps.says(), "", "nothing sent: no lamp")
	_click("groove:1")
	await _frames(2)
	eq(lug.screen.drawn_notes().size(), _music.song.tracks[bass].notes.size(), "SYNTH 1's notes")
	eq(_orange(lug.screen.drawn_notes()), 0, "none orange")
	check(lug.body.lamps.lit(GearPlug.SENT), "AS SENT lit")
	check(_music.song.tracks[bass].length == 64, "BOUNCE over four bars")
	# At SYNTH 1 a note moved by hand: orange on the Lug's screen.
	await _go(_studio.synth_1)
	_click("step:0")
	_key(KEY_BACKSPACE)
	_key(KEY_RIGHT)
	_key(KEY_A)
	_key(KEY_ENTER)
	await _go(lug)
	eq(_orange(lug.screen.drawn_notes()), 1, "the note moved by hand: orange")
	check(lug.body.lamps.lit(GearPlug.CHANGED), "CHANGED ON SYNTH 1 lit")
	eq(lug.body.lamps.says(), "CHANGED ON SYNTH 1", "and says so")
	check(not lug.plug.can_take_back(), "TAKE BACK dark over a hand edit")
	var moved: String = _notes(bass)
	_click("take_back")
	eq(_notes(bass), moved, "and a press of it takes nothing back")


func test_take_back_puts_the_lug_s_last_writes_back() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	_music.set_progression(Progression.new([0, 5, 3, 6]))
	# A bass line of the player's own on SYNTH 1, in its own sound.
	await _go(_studio.synth_1)
	_click("step:3")
	_key(KEY_A)
	_key(KEY_ENTER)
	var own: String = _notes(bass)
	var sound: String = _music.song.tracks[bass].patch
	var cutoff: float = _music.get_param("cutoff", bass)
	await _go(_studio.lug)
	_click("groove:2")
	var walk: String = _notes(bass)
	check(walk != own, "WALK written over it")
	check(_music.song.tracks[bass].patch.begins_with("Lug, "), "in the Lug's sound")
	_click("groove:3")
	check(_notes(bass) != walk, "OFFBEAT over WALK")
	check(_studio.lug.plug.can_take_back(), "TAKE BACK lit")
	_hover("take_back")
	check(_studio.lug.pointed().begins_with("TAKE BACK  what the last press"), "and named so")
	_click("take_back")
	eq(_notes(bass), walk, "TAKE BACK: WALK again")
	eq(_studio.lug.groove(), LugGrooves.WALK, "and the Lug shows WALK")
	_key(KEY_BACKSPACE)
	eq(_notes(bass), own, "again (Backspace): the player's own line")
	eq(_music.song.tracks[bass].patch, sound, "in its own sound")
	near(_music.get_param("cutoff", bass), cutoff, 0.0001, "every knob of it")
	check(not _studio.lug.plug.can_take_back(), "nothing more to take back")
	await _frames(2)
	eq(_studio.lug.body.lamps.says(), "", "nothing of the Lug's in SYNTH 1")


func test_the_chord_bar_shows_synth_2_bar_by_bar_and_its_caps_the_notes() -> void:
	await _start()
	var keys: int = _music.song.track_index(&"keys")
	_music.set_key(9, "minor")
	_music.set_progression(Progression.new([0, 5, 3, 6]))
	var bar: ChordBar = _studio.chord_bar
	await _go(bar)
	# Every cap: the chord's very notes, as a slap plays them now.
	for degree: int in Progression.DEGREES:
		var chord: Chord = Chord.new(_music.song.key, degree, bar.style.colour)
		var spelled: PackedStringArray = bar.caps.spelled(degree).split(" ")
		eq(
			spelled[0],
			_music.song.key.spell(chord.root_pitch(bar.style.root_low())),
			"its root first"
		)
		for name: String in spelled:
			check(name in chord.note_names(), "%s is a note of %s" % [name, chord.name()])
	check(bar.caps.drawn > 0, "the caps drawn")
	_click("rhythm:3")
	await _frames(2)
	eq(bar.screen.next_words(), "A RHYTHM WRITES ALL 4 BARS", "the dashed box: every bar")
	var first: String = bar.screen.bar_notes(0)
	eq(first, _spelled_bar(keys, 0), "bar 1 on the screen: SYNTH 2's notes there")
	check(not first.contains("BY HAND"), "none by hand")
	# A ninth added by hand on SYNTH 2's first chord: orange, and said.
	await _go(_studio.synth_2)
	_click("step:0")
	_key(KEY_D)
	_key(KEY_ENTER)
	await _go(bar)
	check(bar.screen.bar_notes(0).ends_with("BY HAND"), "+ ... BY HAND under bar 1")
	check(_orange(bar.screen.drawn_notes()) >= 1, "the note added by hand orange")
	eq(bar.screen.status(), "CHANGED ON SYNTH 2", "the screen says so")
	check(bar.body.lamps.lit(GearPlug.CHANGED), "and the lamp")
	# REC: the dashed box goes round the bar the next chord goes to.
	_click("record")
	eq(bar.screen.next_words(), "REC: NEXT CHORD, BAR 1", "REC: the next chord's bar")
	_click("chord:3")
	eq(bar.screen.next_words(), "REC: NEXT CHORD, BAR 2", "and on to the next")
	_click("record")


func test_take_back_on_the_chord_bar_puts_the_chords_played_in_back() -> void:
	await _start()
	var keys: int = _music.song.track_index(&"keys")
	var bar: ChordBar = _studio.chord_bar
	await _go(bar)
	_click("rhythm:1")
	var pulse: String = _notes(keys)
	var chords: Array = Array(_music.song.progression.chords)
	_click("record")
	for chord: int in [0, 5, 3, 6]:
		_click("chord:%d" % chord)
	_click("record")
	eq(Array(_music.song.progression.chords), [0, 5, 3, 6], "four chords played in")
	_click("take_back")
	eq(Array(_music.song.progression.chords), chords, "TAKE BACK: the chords as they were")
	eq(_notes(keys), pulse, "and SYNTH 2 as PULSE wrote it")
	_click("colour:2")
	eq(bar.style.colour, Chord.LUSH, "COLOUR: LUSH")
	_click("take_back")
	eq(bar.style.colour, Chord.WARM, "taken back: WARM again")
	eq(_notes(keys), pulse, "and its notes")


func test_the_crank_s_roll_is_synth_3_s_loop_punched_as_it_turns() -> void:
	await _start()
	var lead: int = _music.song.track_index(&"lead")
	var crank: Crank = _studio.crank
	await _go(crank)
	eq(crank.roll.holes().size(), 0, "an empty roll")
	await _turn_with_rec(lead, 16)
	var holes: Array[Vector3i] = crank.roll.holes()
	eq(holes.size(), _music.song.tracks[lead].notes.size(), "a hole a note of SYNTH 3")
	check(holes.all(func(hole: Vector3i) -> bool: return hole.z == 1), "all just punched")
	check(crank.roll.drawn > 0, "the paper drawn")
	check(crank.plug.can_take_back(), "TAKE BACK lit")
	_ctrl_z()
	check(_music.song.tracks[lead].is_empty(), "Ctrl Z: the turning taken back, SYNTH 3 empty")
	await _turn_with_rec(lead, 16)
	# At SYNTH 3 a note added by hand: an orange hole.
	await _go(_studio.synth_3)
	var empty: int = -1
	for step: int in 16:
		if _music.song.tracks[lead].notes_at(step).is_empty():
			empty = step
			break
	_click("step:%d" % empty)
	_key(KEY_A)
	_key(KEY_ENTER)
	await _go(crank)
	var orange: int = 0
	for hole: Vector3i in crank.roll.holes():
		orange += 1 if hole.z == 2 else 0
	eq(orange, 1, "the note added by hand: an orange hole")
	check(crank.roll.lamps.lit(GearPlug.CHANGED), "CHANGED ON SYNTH 3 lit")


func test_the_bop_pot_shows_its_aim_and_a_hit_by_hand() -> void:
	await _start()
	var pot: BopPot = _studio.pot
	await _go(pot)
	await _frames(30)
	var lip: PotScreen = pot.body.lip.face as PotScreen
	eq(lip.says(), "NEXT TURN OF BUSY WRITES ALL 8 DRUMS", "hands off: all")
	for blob: int in PotWriter.BLOBS:
		near(pot.body.blobs[blob].eyes_open(), 1.0, 0.01, "blob %d awake" % blob)
		check(not pot.body.blobs[blob].ringed, "no ring hands off")
	# TAK held: it alone is awake, ringed in white, and the lip says it.
	_key(KEY_S, true)
	await _frames(30)
	eq(lip.says(), "NEXT TURN OF BUSY WRITES TAK: SNARE AND CLAP", "TAK held")
	near(pot.body.blobs[1].eyes_open(), 1.0, 0.01, "TAK awake")
	for blob: int in [0, 2, 3]:
		near(pot.body.blobs[blob].eyes_open(), 0.0, 0.01, "blob %d asleep" % blob)
	check(pot.body.blobs[1].ringed, "TAK ringed in white")
	check(not pot.body.blobs[0].ringed, "BOOM not")
	_key(KEY_S, false)
	_key(KEY_3)
	await _frames(2)
	check(pot.body.lamps.lit(GearPlug.SENT), "BUSY 3 written: AS SENT")
	eq(pot.body.lamps.says(), "AS SENT", "two lamps: no OLD CHORDS for drums")
	check(not pot.lights.by_hand(0), "BOOM: no hit by hand")
	# A kick added by hand on the drum machine: BOOM tagged BY HAND.
	var kick: int = _music.song.track_index(&"kick")
	var step: int = _empty_step(kick)
	await _go(_studio.drums)
	_click("step:0:%d" % step)
	await _go(pot)
	await _frames(2)
	check(pot.lights.by_hand(0), "BOOM: BY HAND")
	check(pot.body.blobs[0].by_hand, "its tag shows")
	check(not pot.lights.by_hand(1), "TAK not")
	eq(pot.body.lamps.says(), "CHANGED ON DRUM MACHINE", "the lamp")
	# BUSY 2 over it, and TAKE BACK: BUSY 3 and the kick by hand again.
	var with_hand: String = _notes(kick)
	_key(KEY_2)
	check(not _music.song.tracks[kick].has_note(step), "BUSY 2 over the kick by hand")
	await _frames(2)
	check(not pot.lights.by_hand(0), "BOOM as sent: no tag")
	_click("take_back")
	eq(_notes(kick), with_hand, "TAKE BACK: the kick by hand back")
	await _frames(2)
	check(pot.lights.by_hand(0), "and orange again: BY HAND")
	eq(pot.writer.level, 3, "the pot on BUSY 3 again")


func test_what_was_sent_is_kept_section_by_section() -> void:
	await _start()
	var bass: int = _music.song.track_index(&"bass")
	var song: Song = Song.new()
	song.name = "Two sections"
	song.sections[0].name = "VERSE"
	song.add_section("DROP", 4)
	song.arrangement = PackedInt32Array([0, 1])
	_music.load_song(song)
	_music.set_playing(false)
	await _go(_studio.lug)
	await _frames(3)
	_studio.laptop.arrange.choose(0)
	await _frames(3)
	_click("groove:0")
	await _frames(2)
	eq(_studio.lug.body.lamps.says(), "AS SENT", "written in VERSE")
	var hold: String = _notes(bass)
	_studio.laptop.arrange.choose(1)
	await _frames(3)
	eq(_music.song.section, 1, "DROP chosen on ARRANGE")
	eq(_studio.lug.body.lamps.says(), "", "nothing sent into DROP")
	check(not _studio.lug.plug.can_take_back(), "nothing to take back there")
	_studio.laptop.arrange.choose(0)
	await _frames(3)
	eq(_studio.lug.body.lamps.says(), "AS SENT", "the first again: as sent")
	check(_studio.lug.plug.can_take_back(), "and its press to take back")
	eq(_notes(bass), hold, "HOLD there")


func test_the_god_mode_panel_takes_back_and_says_how_many() -> void:
	await _start()
	await _go(_studio.lug)
	_click("groove:0")
	_click("groove:1")
	check(_main.god.says(&"studio.into.lug").contains("2 to take back"), "two presses to take back")
	check(_main.god.press(&"studio.take_back"), "the panel's TAKE BACK")
	eq(_studio.lug.groove(), LugGrooves.HOLD, "the Lug's last press taken back: HOLD")
	check(_main.god.says(&"studio.into.lug").contains("1 to take back"), "one left")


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


## At the Crank: REC, C held until the lead is `steps` long and has notes in
## every bar, let go, REC off.
func _turn_with_rec(lead: int, steps: int) -> void:
	_click("record")
	_key(KEY_C, true)
	var lap: Callable = func() -> bool:
		var track: Track = _music.song.tracks[lead]
		return track.length >= steps and track.notes.size() >= 4
	check(await _until_long(lap), "turned round %d steps" % steps)
	_key(KEY_C, false)
	check(await _until(func() -> bool: return not _studio.crank.turning), "let go")
	_click("record")


## Ctrl Z at the instrument sat at.
func _ctrl_z() -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = KEY_Z
		event.physical_keycode = KEY_Z
		event.ctrl_pressed = true
		event.pressed = down
		get_viewport().push_input(event, true)


func _until_long(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + 20000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()


static func _orange(notes: Array[Vector3i]) -> int:
	var count: int = 0
	for note: Vector3i in notes:
		count += 1 if note.z == 1 else 0
	return count


## A bar's notes of a track spelled in the key, lowest first, each once.
func _spelled_bar(track: int, bar: int) -> String:
	var pitches: Array[int] = []
	for note: Note in _music.song.tracks[track].notes:
		if note.step / Song.STEPS_PER_BAR == bar and not note.pitch in pitches:
			pitches.append(note.pitch)
	pitches.sort()
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in pitches:
		out.append(_music.song.key.spell(pitch))
	return " ".join(out)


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
