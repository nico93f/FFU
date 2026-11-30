extends GearCase
## The Chord Bar (`ChordBar`) in the real game, in the studio: reached from
## the room and focused, its chord buttons slapped, its COLOUR, RHYTHM,
## HIGH / LOW and STRUM worked, each writing SYNTH 2's notes over what they
## were, REC writing the song's chords and that bar of SYNTH 2, and the notes
## staying as they are when the song's chords change (iteration 15, package
## B). Real mouse and key events on parts found by id.

const CROWD_SEED: int = 3
## The walkway behind the sofa, in front of the back row.
const BEHIND_SOFA: float = 20.8

var _studio: Studio
var _music: SongPlayer
var _bar: ChordBar
var _keys: int


func test_it_is_reached_from_the_room_and_played_from_behind() -> void:
	await _start(false)
	check(
		_bar.global_position.is_equal_approx(Playground.STUDIO_CHORD_BAR_AT),
		"it stands at the Chord Bar's place"
	)
	_main.player.global_position = Vector3(Playground.STUDIO_CHORD_BAR_AT.x, 0.0, BEHIND_SOFA)
	await _physics(5)
	check(_main.nearest_in_reach() == _bar, "from the walkway behind the sofa it is in reach")
	await _tap(Controls.INTERACT)
	check(_main.focused == _bar, "E: the player is at the Chord Bar")
	check(
		_main.player.global_position.z > Playground.STUDIO_CHORD_BAR_AT.z,
		"standing behind it, facing the room"
	)
	_main.rig.snap()
	await _frames(3)
	var ids: Array[String] = ["height", "play", "record", "wipe", "strum:0", "strum:15"]
	ids.append(PlugPanel.TAKE_BACK)
	for index: int in 7:
		ids.append("chord:%d" % index)
	for index: int in 5:
		ids.append("rhythm:%d" % index)
	for index: int in 4:
		ids.append("colour:%d" % index)
	for index: int in 6:
		ids.append("sound:%d" % index)
	for id: String in ids:
		check(_in_picture(_bar.part(id).touch_point()), "%s is in the picture" % id)
	check(_bar.hint().contains("1-7  chords"), "the hint says what the keys do")
	await _tap(Controls.INTERACT)
	check(_main.focused == null, "E again leaves")
	check(
		_main.player.global_position.z < Playground.STUDIO_CHORD_BAR_AT.z,
		"put down on the room's side of it, not shut in behind the back row"
	)


func test_a_slapped_button_plays_its_chord_voiced_well() -> void:
	await _start()
	_press("chord:1")
	eq(_bar.hand.name(), "Dm7", "chord 2 of C major, a seventh: WARM is where it starts")
	var struck: PackedInt32Array = _bar.hand_pitches
	eq(posmod(struck[0], 12), 2, "the root first, a D")
	check(struck[0] < _bar.style.span().x, "low under the hands")
	eq(_classes(struck.slice(1)), [0, 2, 5, 9], "over it D F A C")
	check(await _until(func() -> bool: return _music.voices(&"keys") >= 4), "it sounds")
	await _frames(3)
	eq(_bar.screen.title(), "Dm7", "the screen names it")
	eq(_bar.screen.notes().split(" ").size(), 5, "and lights its five notes")
	var pad: ChordBarPad = _bar.body.pads[1]
	check(pad.depth() > 0.5, "the button squashes under the slap")
	# Pressed by the pointer alone (iteration 17, package A).
	check(not _bar.held_parts().is_empty(), "it is down under the pointer")
	check(_no_hands(_bar), "with no hand on it")
	check(pad.glow() > _bar.body.pads[0].glow(), "it glows")
	_release("chord:1")
	await _frames(2)
	check(pad.depth() < 0.9, "let go, it springs back up")
	var before: PackedInt32Array = struck.slice(1)
	_click("chord:4")
	eq(_bar.hand.name(), "G7", "chord 5")
	var after: PackedInt32Array = _bar.hand_pitches.slice(1)
	check(Chord.movement(before, after) <= 4, "the voices move little: %s to %s" % [before, after])
	check(
		await _until(func() -> bool: return _music.voices(&"keys") == 0),
		"a quick slap rings a moment and stops"
	)


func test_colour_and_rhythm_write_into_its_synthesizer() -> void:
	await _start()
	check(_bar.plug.instrument == _studio.synth_2, "the Chord Bar is plugged into SYNTH 2")
	_click("rhythm:2")
	eq(_steps(), [2, 6, 10, 14], "STABS: SYNTH 2's notes off the beat")
	eq(_pitches_at(2).size(), 4, "four voices and no root")
	eq(_classes(_pitches_at(2)), [0, 4, 7, 11], "C E G B on the and of one")
	_click("colour:2")
	eq(_bar.style.colour, Chord.LUSH, "COLOUR: LUSH")
	check(_bar.caps.spelled(0).split(" ").has("D"), "chord 1's cap spells the ninth, D")
	eq(_classes(_pitches_at(2)), [2, 4, 7, 11], "E G B D: the ninth, the root left to the bass")
	_click("colour:0")
	eq(_pitches_at(2).size(), 3, "PLAIN: three notes")
	await _frames(2)
	check(_bar.body.colours[0].glow() > 0.9, "PLAIN lit")
	check(_bar.body.colours[2].glow() < 0.5, "LUSH not")
	check(_no_hands(_bar), "no finger on COLOUR: the pointer pressed it")
	_key(KEY_X)
	eq(_steps(), [0, 4, 8, 12], "X: PULSE, every beat")
	_key(KEY_W)
	eq(_bar.style.colour, Chord.WARM, "W: the next colour")
	_key(KEY_V)
	eq(_steps(), [0, 6], "V: LAZY TWO")
	eq(ChordBarStyle.rhythm_heard(_music.song.tracks[_keys]), ChordBarStyle.LAZY_TWO, "heard so")
	_key(KEY_B)
	eq(_steps(), [0, 1, 2, 3, 4], "B: ROLL, a note a sixteenth")


func test_rec_while_stopped_writes_the_song_s_chords_in_order() -> void:
	await _start()
	_click("record")
	check(_bar.recording, "REC is on")
	for chord: int in [1, 4, 0, 5]:
		_click("chord:%d" % chord)
	eq(Array(_music.song.progression.chords), [1, 4, 0, 5], "2 5 1 6: the song's progression")
	eq(_bar.screen.bar_notes(1).split(" ")[0], "G", "its screen's bar 2 on G7, from G")
	eq(_music.song.tracks[_keys].length, 64, "and SYNTH 2 four bars of it")
	eq(_classes(_pitches_at(0)), [0, 2, 5, 9], "bar 1 plays Dm7")
	eq(_classes(_pitches_at(Song.STEPS_PER_BAR)), [2, 5, 7, 11], "bar 2 plays G7")
	eq(_classes(_pitches_at(Song.STEPS_PER_BAR * 3)), [0, 4, 7, 9], "bar 4 plays Am7")
	eq(_bar.screen.status(), "REC: STRIKE CHORDS IN ORDER. NEXT: BAR 1", "round again")
	_click("record")
	_click("chord:2")
	eq(Array(_music.song.progression.chords), [1, 4, 0, 5], "REC off: a chord only sounds")


func test_rec_while_playing_writes_the_bar_heard() -> void:
	await _start()
	_music.set_param("tempo", 200.0)
	_music.set_progression(Progression.new([0, 0, 0, 0]))
	_click("play")
	check(_music.playing, "PLAY starts the studio's song")
	check(not _music.song.tracks[_keys].is_empty(), "and SYNTH 2, empty, is written to play")
	_click("record")
	var early_in_third: Callable = func() -> bool: return _music.bar == 2 and _music.bar_phase < 0.5
	check(await _until(early_in_third), "bar 3 comes round")
	_click("chord:5")
	eq(Array(_music.song.progression.chords), [0, 0, 5, 0], "chord 6 struck in bar 3 is bar 3's")
	eq(_bar.recorded_bar, 2, "and the bar it went to is known")
	eq(_classes(_pitches_at(Song.STEPS_PER_BAR * 2)), [0, 4, 7, 9], "and SYNTH 2 plays Am7 there")
	eq(_classes(_pitches_at(Song.STEPS_PER_BAR * 3)), [0, 4, 7, 11], "and Cmaj7 on the others")
	_click("play")


func test_the_chord_heard_is_lit_before_it_plays_anything() -> void:
	await _start()
	_music.set_param("tempo", 200.0)
	_music.set_track_length(_music.song.track_index(&"kick"), 64)
	_music.set_progression(Progression.new([1, 4, 0, 5]))
	_music.set_playing(true)
	var third: Callable = func() -> bool: return _music.bar == 2 and _music.bar_phase < 0.5
	check(await _until(third), "bar 3 of a four-bar beat comes round")
	check(_music.song.tracks[_keys].is_empty(), "SYNTH 2 has no notes yet")
	eq(_bar.heard_degree(), 0, "the song's chord of bar 3 is the one heard: chord 1")
	await _frames(2)
	check(_bar.body.pads[0].rim() > 0.0, "its button has the rim")
	_music.set_playing(false)


func test_rec_writes_a_bar_over_what_is_there_and_keeps_the_rest() -> void:
	await _start()
	_music.set_progression(Progression.new([0, 3]))
	_click("rhythm:0")
	eq(_music.song.tracks[_keys].length, 32, "HOLD over C and F: two bars of SYNTH 2")
	_music.put_note(_keys, 20, 61, 90, 1)
	_click("record")
	_click("chord:4")
	eq(Array(_music.song.progression.chords), [4, 3], "REC: the first bar's chord is 5")
	eq(_classes(_pitches_at(0)), [2, 5, 7, 11], "and SYNTH 2's first bar is written over: G7")
	check(_music.song.tracks[_keys].has_note(20, 61), "the second bar kept, the note by hand too")
	eq(_classes(_pitches_at(Song.STEPS_PER_BAR)), [0, 4, 5, 9], "still Fmaj7")
	_click("record")


func test_the_notes_stay_when_the_song_s_chords_change() -> void:
	await _start()
	_click("rhythm:0")
	_music.set_progression(Progression.new([3]))
	eq(_classes(_pitches_at(0)), [0, 4, 7, 11], "the song's chord becomes 4: SYNTH 2 stays Cmaj7")
	await _frames(1)
	eq(_bar.screen.title(), "Fmaj7", "the screen names the song's chord")
	eq(_bar.screen.status(), "OLD CHORDS: PRESS A RHYTHM TO WRITE THE NEW", "and says how to")
	eq(_bar.body.lamps.says(), "OLD CHORDS", "as its lamp does")
	_click("rhythm:0")
	eq(_classes(_pitches_at(0)), [0, 4, 5, 9], "HOLD again: written over, Fmaj7")
	_music.set_key(9, "minor")
	eq(_classes(_pitches_at(0)), [0, 4, 5, 9], "a new key moves no note either")
	_click("rhythm:0")
	eq(_classes(_pitches_at(0)), [0, 2, 5, 9], "written again: chord 4 of A minor is Dm7")
	await _frames(1)
	eq(_bar.body.pads[3].word.text, "SAD", "in minor, chord 4 is SAD")
	eq(_bar.body.pads[2].word.text, "BRIGHT", "and chord 3 BRIGHT")


func test_the_strip_strums() -> void:
	await _start()
	_click("rhythm:0")
	_click("chord:0")
	await wall_seconds(0.5)
	_bar.sounded.clear()
	_press("strum:0")
	for at: int in [3, 6, 9, 12, 15]:
		await wall_seconds(0.07)
		_move("strum:%d" % at)
	_release("strum:15")
	await _frames(2)
	check(_bar.sounded.size() >= 4, "the swipe sounded the chord's notes as it passed them")
	check(_bar.style.strum > 10 and _bar.style.strum_up, "a slow swipe up: strummed up, wide")
	var first: Array[Note] = _music.song.tracks[_keys].notes_at(0)
	check(first[first.size() - 1].nudge > first[0].nudge, "written: the top voice after the root")
	_press("strum:15")
	_move("strum:0")
	_release("strum:0")
	await _frames(2)
	eq(_bar.style.strum, 0, "a flick: no strum")
	check(not _bar.style.strum_up, "and the way it went")


## On a machine that draws 20 frames a second, a slap still gives and
## springs back: the top and the button settle where they rest (and the
## COLOUR lever's handle did, until iteration 15's package F made COLOUR
## four buttons). (Each was moved on in one step of the frame's length, which
## from about 40 ms swung them wider every frame: the top, and the strip on
## it, flew off.)
func test_what_springs_settles_on_frames_of_fifty_milliseconds() -> void:
	await _start()
	var body: ChordBarBody = _bar.body
	_click("colour:2")
	var pad: ChordBarPad = body.pads[0]
	_press("chord:0")
	for frame: int in 4:
		pad._process(0.05)
	check(pad.touch.y < ChordBarPad.SIZE.y * 0.7, "(slapped down)")
	_release("chord:0")
	var furthest: float = 0.0
	for frame: int in 60:
		body._process(0.05)
		pad._process(0.05)
		furthest = maxf(furthest, absf(body.deck.position.y - ChordBarBody.TOP))
		furthest = maxf(furthest, absf(pad.touch.y - ChordBarPad.SIZE.y))
	check(furthest < 0.05, "nothing swings off (%s m at most)" % furthest)
	near(body.deck.position.y, ChordBarBody.TOP, 0.000001, "the top back where it rests")
	near(pad.touch.y, ChordBarPad.SIZE.y, 0.000001, "the button back up")
	check(body.colours[2].glow() > 0.9, "COLOUR 3 lit")


func test_high_and_low_and_the_sound() -> void:
	await _start()
	_click("rhythm:0")
	var top: int = _pitches_at(0)[-1]
	_turn("height", -80)
	eq(_bar.style.height, ChordBarStyle.MIDDLE + 1, "the knob turned up: higher")
	check(_pitches_at(0)[-1] > top, "the chord sits higher")
	var span: Vector2i = ChordBarStyle.HEIGHTS[ChordBarStyle.MIDDLE + 1]
	check(_pitches_at(0)[-1] <= span.y and _pitches_at(0)[1] >= span.x, "within that height")
	_key(KEY_A)
	_key(KEY_A)
	eq(_bar.style.height, ChordBarStyle.MIDDLE - 1, "A twice: lower")
	_click("sound:4")
	eq(_music.song.tracks[_keys].patch, "Deep stab", "STAB: the keys get the deep stab")
	_key(KEY_BRACKETRIGHT)
	eq(_music.song.tracks[_keys].patch, "House organ", "]: the next sound")


func test_keys_play_chords_and_space_plays() -> void:
	await _start()
	_key(KEY_3, true)
	eq(_bar.hand.name(), "Em7", "3 down: chord 3")
	check(_bar.body.pads[2].held, "its button is down")
	_key(KEY_3, false)
	check(not _bar.body.pads[2].held, "and up")
	_key(KEY_SPACE)
	check(_music.playing, "Space plays")
	check(not _music.song.tracks[_keys].is_empty(), "SYNTH 2, empty, written in its style")
	_key(KEY_SPACE)
	check(not _music.playing, "and stops")


func test_notes_by_hand_are_kept_until_it_writes_over_them() -> void:
	await _start()
	_click("rhythm:0")
	_music.put_note(_keys, 3, 61, 90, 1)
	await _frames(1)
	eq(_bar.screen.status(), "CHANGED ON SYNTH 2", "a note by hand: the screen says so")
	_music.set_progression(Progression.new([5]))
	check(_music.song.tracks[_keys].has_note(3, 61), "new chords: the note stays")
	_click("rhythm:1")
	eq(_steps(), [0, 4, 8, 12], "a rhythm writes over SYNTH 2, in its rhythm")
	check(not _music.song.tracks[_keys].has_note(3, 61), "over the hand's note")
	eq(_classes(_pitches_at(0)), [0, 4, 7, 9], "on the chords as they are: Am7")


func test_the_red_button_takes_the_keys_away() -> void:
	await _start()
	_click("rhythm:0")
	_click("wipe")
	_click("wipe")
	check(_music.song.tracks[_keys].is_empty(), "twice: the keys are empty")


func test_it_rests_while_nobody_looks() -> void:
	await _start(false)
	var away: Camera3D = Camera3D.new()
	add_child(away)
	away.look_at_from_position(Vector3(0.0, 2.0, -10.0), Vector3(0.0, 2.0, -20.0))
	_studio.camera = away
	await _frames(3)
	eq(_bar.process_mode, Node.PROCESS_MODE_DISABLED, "looked away from in the party: it rests")
	_studio.camera = _main.rig.camera
	_main.focus(_bar)
	_main.rig.snap()
	await _frames(3)
	eq(_bar.process_mode, Node.PROCESS_MODE_INHERIT, "played: awake")
	away.queue_free()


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
	_bar = _studio.chord_bar
	_gear = _bar
	_keys = _music.song.track_index(&"keys")
	await get_tree().process_frame
	await get_tree().physics_frame
	if focus:
		_main.focus(_bar)
		_main.rig.snap()
		await _frames(3)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## The pitch classes among some pitches, once each, in order.
func _classes(pitches: PackedInt32Array) -> Array[int]:
	var out: Array[int] = []
	for pitch: int in pitches:
		if not posmod(pitch, 12) in out:
			out.append(posmod(pitch, 12))
	out.sort()
	return out


## The pitches of the keys' notes on a step, lowest first.
func _pitches_at(step: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for note: Note in _music.song.tracks[_keys].notes_at(step):
		out.append(note.pitch)
	out.sort()
	return out


## Every step of SYNTH 2's first bar a note starts on, once each.
func _steps() -> Array[int]:
	var out: Array[int] = []
	for note: Note in _music.song.tracks[_keys].notes:
		if note.step < Song.STEPS_PER_BAR and not note.step in out:
			out.append(note.step)
	out.sort()
	return out
