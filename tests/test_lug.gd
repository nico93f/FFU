extends GearCase
## The Lug in the real game, in the studio: walked up to and focused on, its
## knob turned, its grooves chosen, its pads tapped and recorded, its PUMP
## and OCTAVE, with real mouse and key events on parts found by id. Since
## iteration 15's package B it writes plain notes into SYNTH 1 over what is
## there, and they stay when the chords change until it is used again.

const CROWD_SEED: int = 3
## ii V I vi in C major.
const CHANGES: Array[int] = [1, 4, 0, 5]

var _studio: Studio
var _music: SongPlayer
var _lug: Lug
var _player: Player
var _bass: int = 0


func test_the_lug_stands_in_the_studio_and_is_walked_up_to() -> void:
	await _start(false)
	check(_lug != null, "the studio has a Lug")
	eq(_lug.global_position, Studio.LUG_AT, "at its place")
	eq(_lug.gear_name, Studio.LUG_NAME, "the tools call it lug")
	check(_lug.music == _music, "it plays the studio's song")
	check(_lug in _main.gear, "it is gear the player can focus on")
	# From behind the sofa, round the side of it, to where its player stands.
	_player.global_position = Vector3(-3.3, 0.0, 20.8)
	await _physics(5)
	var stand: Vector3 = _lug.global_transform * _lug.stand_at
	var walked: bool = await _walk_to(Vector3(-3.3, 0.0, stand.z))
	walked = walked and await _walk_to(stand)
	check(walked, "walked round to the Lug")
	check(_main.nearest_in_reach() == _lug, "the Lug is the gear in reach there")
	await _tap(Controls.INTERACT)
	check(_lug.focused, "E: playing the Lug")
	check(_lug.hands.visible, "with the hands at it")
	await _tap(Controls.INTERACT)
	check(not _lug.focused, "E again: left")


func test_a_groove_is_written_over_the_chords_and_stays_when_they_change() -> void:
	await _start()
	check(_lug.plug.instrument == _studio.synth_1, "the Lug is plugged into SYNTH 1")
	_music.set_progression(Progression.new(CHANGES))
	_click("groove:1")
	eq(_lug.groove(), LugGrooves.BOUNCE, "BOUNCE: the Lug hears its groove in SYNTH 1's notes")
	eq(_music.song.tracks[_bass].length, 64, "a bar of groove over four chords: four bars")
	eq(_first_note(0), 38, "bar 1 on Dm: D2")
	eq(_first_note(1), 43, "bar 2 on G: G2")
	eq(_first_note(2), 36, "bar 3 on C: C2")
	eq(_first_note(3), 45, "bar 4 on Am: A2, over C2, the key's home at the bottom")
	var into: Note = _music.song.tracks[_bass].note_at(14, 42)
	check(into != null, "the last eighth of bar 1 leads into G: F#")
	eq(_lug.screen.status(), "", "as written")
	_music.set_chord(1, 3)
	eq(_first_note(1), 43, "the song's bar 2 becomes F: the bass stays on G2")
	await _frames(1)
	eq(_lug.screen.status(), "OLD CHORDS: PRESS A GROOVE", "the screen says it was older chords")
	eq(_lug.body.lamps.says(), "OLD CHORDS", "and so does its lamp")
	eq(_lug.groove(), LugGrooves.BOUNCE, "the groove it wrote is still lit")
	_click("groove:1")
	eq(_first_note(1), 41, "BOUNCE again: written over, F2 on the new bar 2")
	eq(_lug.screen.status(), "", "as written again")
	_click("groove:0")
	eq(_music.song.tracks[_bass].notes.size(), 4, "HOLD: one long root a bar")
	eq(_music.song.tracks[_bass].notes[0].length, 15, "held for the bar")
	_click("groove:3")
	var steps: Array[int] = []
	for note: Note in _music.song.tracks[_bass].notes:
		if note.step < 16:
			steps.append(note.step)
	eq(steps, [2, 6, 10, 14], "OFFBEAT: on every and")
	_click("groove:2")
	eq(_lug.groove(), LugGrooves.WALK, "WALK")
	eq(_music.song.tracks[_bass].note_at(12, 40) != null, true, "walking into F: E2 on beat four")


func test_the_bass_sits_where_the_key_puts_it() -> void:
	await _start()
	_click("groove:0")
	eq(_first_note(0), 36, "C major: the home chord's root at the bottom, C2")
	_music.set_key(9, "minor")
	eq(_first_note(0), 36, "another key: the notes stay where they were")
	_click("groove:0")
	eq(_first_note(0), 33, "HOLD again in A minor: A1")
	_music.set_progression(Progression.new([0, 5, 2, 6]))
	_click("groove:0")
	var roots: Array[int] = [_first_note(0), _first_note(1), _first_note(2), _first_note(3)]
	eq(roots, [33, 41, 36, 43], "Am F C G: every root from A1 up")
	_music.set_key(7, "major")
	_click("groove:0")
	eq(_first_note(0), 31, "G major: G1")
	_click("octave:1")
	eq(_first_note(0), 43, "an octave up, written again: G2")
	_music.set_key(0, "major")
	_click("groove:0")
	eq(_first_note(0), 48, "the octave kept in another key: C3")


func test_the_knob_moves_the_whole_sound_along_its_path() -> void:
	await _start()
	var before: float = _lug.knob
	_turn("knob", -100.0)
	near(_lug.knob, before + 0.4, 0.001, "a drag up of 100 pixels: four tenths of the way")
	var sound: Dictionary[String, float] = LugPath.at(_lug.knob)
	for param: String in ["cutoff", "resonance", "osc1_level", "osc2_level", "sustain"]:
		near(_music.get_param(param, _bass), sound[param], sound[param] * 0.002 + 0.0001, param)
	check(_music.song.tracks[_bass].patch.begins_with("Lug, "), "the bass's sound is the Lug's")
	check(_lug.sound_is_mine(), "and the Lug says so")
	near(
		_music.get_param("level", _bass),
		LugPath.level(),
		0.0001,
		"SYNTH 1 had another sound: the Lug's comes with its level, as a sound chosen would"
	)
	eq(_lug.screen.groove_text(), "NO GROOVE", "no groove yet")
	_music.set_param("level", 0.3, _bass)
	_turn("knob", -50.0)
	near(_music.get_param("level", _bass), 0.3, 0.0001, "turned again: the level is SYNTH 1's")
	_turn("knob", -1000.0)
	eq(_lug.knob, 1.0, "it stops at GROWL")
	eq(_music.song.tracks[_bass].patch, "Lug, growl", "named after the nearest word")
	near(_music.get_param("osc2_detune", _bass), 24.0, 0.01, "GROWL: the second saw detuned")
	eq(int(_music.get_param("osc2_shape", _bass)), 2, "a saw")
	_wheel("knob", -4)
	near(_lug.knob, 0.9, 0.001, "four notches of the wheel back")
	_key(KEY_BRACKETLEFT)
	near(_lug.knob, 0.85, 0.001, "[ turns it back a little more")
	_turn("knob", 1000.0)
	eq(_lug.knob, 0.0, "a drag down: SUB")
	eq(int(_music.get_param("osc2_shape", _bass)), 0, "SUB: the second oscillator a sine")
	near(_music.get_param("osc2_level", _bass), 1.0, 0.001, "and the whole of it")
	# A sound chosen on the keyboard is not the knob's until it is turned.
	_music.apply_patch(_bass, Patch.find(Track.SYNTH, "Reese bass"))
	check(not _lug.sound_is_mine(), "another sound: not the Lug's")
	await _frames(2)
	check(not _lug.body.knob.owned, "the knob's ring goes dim")
	_wheel("knob", 1)
	check(_lug.sound_is_mine(), "turned again, it is")


## Since iteration 15's package B the path's loudness is in the oscillators,
## not the level: at the Lug's level every point is as loud as when the path
## set the level itself (the synth is linear from its oscillators on). The
## old path is worked out here from its anchors, and a song of each, the
## same bass line, is written to `res://.shots/tests/lug_path/` for
## `tools/render.sh` (`--solo bass`) to compare.
func test_every_point_sounds_as_it_did_at_the_lug_s_level() -> void:
	var out: String = "res://.shots/tests/lug_path/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for t: float in [0.0, 0.25, 0.4, 0.5, 0.62, 0.75, 1.0]:
		var place: float = t * (LugPath.LEVEL_DB.size() - 1)
		var from: int = mini(LugPath.LEVEL_DB.size() - 2, int(place))
		var old_db: float = lerpf(LugPath.LEVEL_DB[from], LugPath.LEVEL_DB[from + 1], place - from)
		var now: Dictionary[String, float] = LugPath.at(t)
		check(not now.has("level"), "%.2f: the path sets no level" % t)
		for param: String in LugPath.OSC_LEVELS:
			var anchors: Array = LugPath.ANCHORS[param]
			var old_osc: float = lerpf(anchors[from], anchors[from + 1], place - from)
			near(
				now[param] * LugPath.level(),
				old_osc * db_to_linear(old_db),
				0.00001,
				"%.2f: %s at the Lug's level is what it was at its own" % [t, param]
			)
		for era: String in ["before", "after"]:
			var song: Song = Song.new()
			song.name = "Lug %.2f %s" % [t, era]
			song.tempo = 100.0
			var bass: Track = song.track(&"bass")
			var sound: Dictionary[String, float] = now.duplicate()
			sound["level"] = LugPath.level()
			if era == "before":
				for param: String in LugPath.OSC_LEVELS:
					var anchors: Array = LugPath.ANCHORS[param]
					sound[param] = lerpf(anchors[from], anchors[from + 1], place - from)
				sound["level"] = db_to_linear(old_db)
			for param: String in sound:
				bass.params[param] = sound[param]
			for step: int in [0, 6, 10, 14]:
				bass.put(Note.new(step, 36 + (7 if step == 6 else 0), 104, 3))
			eq(song.save_file(out + "lug-%02d-%s.json" % [roundi(t * 100.0), era]), OK, "written")


func test_a_hand_closes_round_the_knob_and_the_arm_winds_up() -> void:
	await _start()
	var hands: LugHands = _lug.hands as LugHands
	_press("knob")
	check(await _until(func() -> bool: return hands.fingers_on_knob() == 5), "five fingers on it")
	eq(hands.gripping_hand(), GearHands.LEFT_HAND, "the left hand, under it")
	eq(hands.digits(GearHands.RIGHT_HAND), 0, "the other hand is free")
	_move("knob", Vector2(0.0, -120.0))
	await _frames(3)
	check(hands.wind > 1.5, "turned: the arm is wound up (%.2f)" % hands.wind)
	var fingertip: Vector3 = hands.fingertip(GearHands.LEFT_HAND)
	var middle: Vector3 = _lug.body.knob.touch_point()
	var off: float = Vector2(fingertip.x - middle.x, fingertip.z - middle.z).length()
	check(off > LugKnob.RADIUS * 0.6, "a finger is out on the rim (%.3f)" % off)
	_release("knob")
	check(
		await _until(func() -> bool: return hands.wind < -0.05), "let go: it unwinds past straight"
	)
	check(await _until(func() -> bool: return hands.wind == 0.0), "and settles")
	check(await _until(func() -> bool: return hands.fingers_on_knob() == 0), "the fingers let go")
	# The wheel takes it too, for a moment.
	_wheel("knob", 2)
	check(await _until(func() -> bool: return hands.fingers_on_knob() == 5), "the wheel: a grip")
	check(await _until(func() -> bool: return hands.fingers_on_knob() == 0), "and it lets go after")


func test_pads_play_the_notes_of_the_chord_heard() -> void:
	await _start()
	_music.set_progression(Progression.new(CHANGES))
	eq(_lug.pad_pitch(0, 0), 38, "pad 1 over Dm: D2, HOME")
	eq(_lug.pad_pitch(1, 0), 41, "pad 2: the third, F")
	eq(_lug.pad_pitch(2, 0), 45, "pad 3: the fifth, A")
	eq(_lug.pad_pitch(3, 0), 48, "pad 4: the seventh, C")
	eq(_lug.pad_pitch(4, 0), 50, "pad 5: D an octave up, HOME")
	eq(_lug.pad_pitch(6, 0), 42, "pad 7: a half step under G")
	eq(_lug.pad_pitch(7, 0), 45, "pad 8: the note over G")
	eq(_lug.pad_pitch(0, 1), 43, "over bar 2, G: pad 1 is G")
	await _frames(2)
	eq(_lug.pad_name(0), "D HOME", "the pad says so")
	eq(_lug.pad_name(6), "F# NEXT", "and the one into the next chord")
	_click("pad:0")
	check(await _until(func() -> bool: return _music.voices(&"bass") > 0), "a tap: the bass sounds")
	eq(_music.song.tracks[_bass].notes.size(), 0, "and nothing is written while not recording")
	_key(KEY_S, true)
	await _frames(2)
	check(_lug.part("pad:1").held, "S holds pad 2 down")
	check(_lug.hands.digits() >= 1, "a finger on it")
	_key(KEY_S, false)
	await _frames(1)
	check(not _lug.part("pad:1").held, "and lets it go")


func test_record_writes_pads_over_a_groove() -> void:
	await _start()
	_music.set_progression(Progression.new(CHANGES))
	_music.set_param("tempo", 160.0)
	_click("groove:1")
	_click("play")
	_click("record")
	check(_music.playing and _music.records(_bass), "PLAY, and REC: SYNTH 1's own")
	check(_music.armed.has(_bass), "its track armed, as SYNTH 1's REC arms it")
	check(_studio.synth_1.is_recording(), "lit on SYNTH 1 too")
	check(not _music.recording, "not REC for every track")
	check(await _until(func() -> bool: return _music.step > 2), "the loop is running")
	var notes_before: int = _music.song.tracks[_bass].notes.size()
	_click("pad:1")
	var written: Callable = func() -> bool: return _thirds() > 0
	check(await _until(written), "a tap of pad 2 is written into the bass")
	eq(_thirds(), 1, "once")
	eq(_music.song.tracks[_bass].length, 64, "the bass as long as it was")
	check(_music.song.tracks[_bass].notes.size() <= notes_before + 1, "the rest of it as it was")
	eq(_lug.groove(), -1, "no longer BOUNCE as it was")
	eq(_lug.screen.groove_text(), "YOUR OWN", "the screen says it is the player's own")
	eq(_lug.screen.status(), "", "and the Lug wrote it: nothing changed elsewhere")
	var at: int = _third_at()
	var thirds_before: Array[int] = [41, 47, 40, 48]
	var bar: int = at / 16
	var pitch: int = _note_on(at)
	eq(pitch, thirds_before[bar], "the third of that bar's chord")
	eq(_music.song.tracks[_bass].notes_at(at).size(), 1, "in place of what was on that step")
	_music.set_chord(bar, 4 if CHANGES[bar] != 4 else 3)
	eq(_note_on(at), pitch, "the chord changes: the recorded note stays where it is")
	_click("record")
	check(not _music.records(_bass), "REC off")
	var count: int = _music.song.tracks[_bass].notes.size()
	var shape: String = _notes()
	_click("pad:2")
	await wall_seconds(0.4)
	eq(_notes(), shape, "REC off: nothing more is written (%d notes)" % count)


func test_a_hand_edit_is_kept_until_the_lug_writes_over_it() -> void:
	await _start()
	_click("groove:1")
	_music.put_note(_bass, 5, 30)
	await _frames(2)
	eq(_lug.screen.status(), "CHANGED ON SYNTH 1", "a note by hand: the Lug's screen says so")
	eq(_lug.body.lamps.says(), "CHANGED ON SYNTH 1", "and its lamp")
	_music.set_progression(Progression.new(CHANGES))
	check(_music.song.tracks[_bass].note_at(5, 30) != null, "new chords: the hand's note stays")
	_music.set_param("tempo", 160.0)
	_music.set_playing(true)
	_click("record")
	check(await _until(func() -> bool: return _music.step > 2), "running")
	_click("pad:1")
	check(await _until(func() -> bool: return _thirds() > 0), "the pads write over it too")
	_click("record")
	_click("groove:3")
	check(_music.song.tracks[_bass].note_at(5, 30) == null, "a GROOVE writes over it: gone")
	eq(_lug.groove(), LugGrooves.OFFBEAT, "OFFBEAT, on the new chords")
	eq(_lug.screen.status(), "", "as written")


## Since iteration 15's package F the Lug has no CHORD PROGRESSION part:
## the song's chords are along the top of its screen, changed on the laptop.
func test_the_song_s_chords_change_and_the_bass_stays() -> void:
	await _start()
	_click("groove:0")
	eq(_first_note(0), 36, "on chord 1 of C: C2")
	_music.set_chord(0, 1)
	eq(Array(_music.song.progression.chords), [1], "the song's chord 2")
	eq(_first_note(0), 36, "the bass stays: C2")
	await _frames(1)
	eq(_lug.body.lamps.says(), "OLD CHORDS", "its lamp says it was written over others")
	_click("groove:0")
	eq(_first_note(0), 38, "HOLD again: D2")
	eq(_lug.body.lamps.says(), "AS SENT", "on the chords as they are")
	_music.set_progression(Progression.new([1, 4]))
	eq(_music.song.tracks[_bass].length, 16, "two bars of chords: the bass still one")
	_click("groove:0")
	eq(_music.song.tracks[_bass].length, 32, "written again: two bars of bass")
	check(_lug.part("progression:0") == null, "and no CHORD PROGRESSION part")


func test_pump_ducks_the_bass_and_the_box_bounces_on_the_kick() -> void:
	await _start()
	_music.set_param("duck", 0.0, _bass)
	await _frames(1)
	check(not _lug.pump_on(), "PUMP off")
	_click("pump")
	near(
		_music.get_param("duck", _bass), Lug.PUMP_DUCK, 0.001, "PUMP: the bass ducks under the kick"
	)
	_key(KEY_P)
	check(not _lug.pump_on(), "P: off again")
	_key(KEY_P)
	check(_lug.pump_on(), "and on")
	var kick: int = _music.song.track_index(&"kick")
	for at: int in [0, 4, 8, 12]:
		_music.put_note(kick, at, Note.DRUM_PITCH, 120)
	_music.set_param("tempo", 140.0)
	_music.set_playing(true)
	var dipped: Callable = func() -> bool: return _lug.body.box.position.y < -0.003
	check(await _until(dipped), "the box dips on the kick")
	_click("pump")
	var still: Callable = func() -> bool: return absf(_lug.body.box.position.y) < 0.0005
	check(await _until(still), "PUMP off: it stays still")


func test_octave_moves_the_bass_an_octave() -> void:
	await _start()
	_click("groove:0")
	eq(_first_note(0), 36, "C2")
	_click("octave:1")
	eq(_first_note(0), 48, "OCTAVE +: HOLD written again an octave up, C3")
	eq(_lug.octave, 1, "octave 1")
	_click("octave:1")
	eq(_lug.octave, 1, "no higher")
	_key(KEY_Z)
	_key(KEY_Z)
	eq(_first_note(0), 24, "Z twice: C1")
	_click("groove:1")
	eq(_first_note(0), 24, "a new groove keeps the octave")


func test_play_record_keys_and_the_red_button() -> void:
	await _start()
	_key(KEY_2)
	eq(_lug.groove(), LugGrooves.BOUNCE, "2: BOUNCE")
	_key(KEY_SPACE)
	check(_music.playing, "Space: playing")
	_key(KEY_R)
	check(_music.records(_bass) and _music.armed.has(_bass), "R: SYNTH 1 records")
	_key(KEY_R)
	check(not _music.records(_bass), "R again: not")
	_key(KEY_BRACKETRIGHT)
	near(_lug.knob, LugPath.HOME + Lug.KEY_TRAVEL, 0.001, "]: the knob a little towards GROWL")
	_click("play")
	check(not _music.playing, "PLAY: stopped")
	var keys: int = _music.song.track_index(&"keys")
	_music.put_note(keys, 0, 60)
	_click("wipe")
	check(not _music.song.tracks[_bass].is_empty(), "one press only arms the red button")
	_click("wipe")
	check(_music.song.tracks[_bass].is_empty(), "twice: the bass is gone")
	check(not _music.song.tracks[keys].is_empty(), "the keys are left alone")
	eq(_lug.screen.groove_text(), "NO GROOVE", "the screen says so")


func test_the_knob_is_read_back_from_a_song() -> void:
	await _start()
	_lug.set_knob(0.62)
	_click("groove:2")
	_click("octave:-1")
	var path: String = "res://.shots/tests/lug/song.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	check(not _music.save_song(path).is_empty(), "saved")
	_lug.set_knob(0.1)
	_click("octave:1")
	check(_music.open_song(path), "opened again")
	near(_lug.knob, 0.62, 0.006, "the knob where it was")
	eq(_lug.octave, -1, "the octave too")
	eq(_lug.groove(), LugGrooves.WALK, "and the groove")


func test_it_rests_while_nobody_looks_at_the_studio() -> void:
	await _start(false)
	_player.global_position = Playground.SPAWN_POSITION + Vector3(0.0, 0.0, -14.0)
	_main.rig.snap()
	var resting: Callable = func() -> bool: return _lug.process_mode == Node.PROCESS_MODE_DISABLED
	check(await _until(resting), "far off in the party, it rests with the studio")
	_main.focus(_lug)
	_main.rig.snap()
	var awake: Callable = func() -> bool: return _lug.process_mode == Node.PROCESS_MODE_INHERIT
	check(await _until(awake), "played, it is awake")


# --- helpers ---


func _start(focus: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_lug = _studio.lug
	_gear = _lug
	_player = _main.player
	_bass = _music.song.track_index(&"bass")
	await get_tree().process_frame
	await get_tree().physics_frame
	if not focus:
		return
	_main.focus(_lug)
	_main.rig.snap()
	await _frames(3)


## The pitch of the first note of a bar of the bass.
func _first_note(bar: int) -> int:
	for note: Note in _music.song.tracks[_bass].notes:
		if note.step >= bar * 16:
			return note.pitch
	return -1


## The pitch of the bass's note on a step, or -1.
func _note_on(step: int) -> int:
	var found: Array[Note] = _music.song.tracks[_bass].notes_at(step)
	return found[0].pitch if not found.is_empty() else -1


## How many of the bass's notes are the third of their bar's chord (pad 2).
func _thirds() -> int:
	var count: int = 0
	for note: Note in _music.song.tracks[_bass].notes:
		if note.pitch == _lug.pad_pitch(1, note.step / 16):
			count += 1
	return count


## The step of the first of them, or -1.
func _third_at() -> int:
	for note: Note in _music.song.tracks[_bass].notes:
		if note.pitch == _lug.pad_pitch(1, note.step / 16):
			return note.step
	return -1


## Every note of the bass, as step:pitch.
func _notes() -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in _music.song.tracks[_bass].notes:
		out.append("%d:%d" % [note.step, note.pitch])
	return " ".join(out)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Walk to a point as a person does: the camera turned to it, forward held.
func _walk_to(point: Vector3) -> bool:
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.2 and frames < 600:
		var off: Vector3 = point - _player.global_position
		_main.rig.yaw = atan2(-off.x, -off.z)
		_player.view_yaw = _main.rig.yaw
		await get_tree().physics_frame
		frames += 1
	Input.action_release(Controls.MOVE_FORWARD)
	await _physics(20)
	return flat.call() < 0.45
