extends GearCase
## The drum machine on its table, used the way a person uses it: walked up
## to, focused on, and worked with real mouse and key events sent to where
## its parts are on the screen (see `GearCase`).
##
## Songs are built here in code, so nothing depends on the shipped templates.
## Voices are found by what the song says its drum tracks are, never by
## number: `_t(&"snare")` is a track, `_v(&"snare")` its row on the machine.

const VELOCITY: int = BeatWriter.Field.VELOCITY
const CHANCE: int = BeatWriter.Field.CHANCE
const REPEAT: int = BeatWriter.Field.REPEAT
const NUDGE: int = BeatWriter.Field.NUDGE

var _drums: DrumMachine


func test_walking_up_focusing_and_leaving_while_the_song_plays() -> void:
	await _start(false)
	Music.put_note(_t(&"kick"), 0)
	Music.set_playing(true)
	# Walk up to it from behind, where its player stands, from out of reach
	# on the stand: the camera turned to it, as a person turns it. (From the
	# side away from the booth.)
	_main.player.global_position = _drums.global_transform * Vector3(-1.3, 0.0, 2.7)
	_main.rig.yaw = _drums.global_rotation.y
	await get_tree().process_frame
	check(_main.nearest_in_reach() == null, "a few steps away it is out of reach")
	Input.action_press(Controls.MOVE_FORWARD)
	var near: Callable = func() -> bool: return _main.nearest_in_reach() == _drums
	check(await _until(near), "walking towards the table brings it into reach")
	Input.action_release(Controls.MOVE_FORWARD)
	await get_tree().process_frame
	check(_main.hud.prompt().contains("drum"), "and the prompt names it")
	await _tap(Controls.INTERACT)
	check(_main.focused == _drums and _drums.focused, "the interact key focuses on it")
	check(_main.player.seated and not _main.hud.panel.visible, "the player stays put, no panel")
	var close: Vector3 = _drums.global_transform * _drums.close_view.from
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(close) < 0.02
	check(await _until(arrived), "the camera moves in over the machine")
	check(_main.rig.camera.global_transform.basis.z.y > 0.5, "looking down on it")
	check(_drums.hands.visible and not _main.player.body.visible, "with the player's hands on it")
	for id: String in ["step:0:0", "step:7:15", "voice:7", "mute:0", "solo:7", "fill", "kit"]:
		check(_in_picture(_drums.part(id).touch_point()), "%s is in the picture" % id)
		check(_drums.part_at(_drums.point_of(id)) == _drums.part(id), "the pointer finds %s" % id)

	await _tap(Controls.INTERACT)
	check(_main.focused == null and not _drums.focused, "the same key leaves: E is no note here")
	check(_main.player.body.visible and Music.playing, "on foot again, the loop still playing")
	_main.focus(_drums)
	_key(KEY_TAB)
	check(_drums.looking_at_room, "Tab looks up at the room")
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	check(_main.focused == null, "Esc leaves too")
	Music.set_playing(false)


func test_a_press_puts_a_hit_and_another_takes_it_away() -> void:
	await _start()
	var kick: Track = Music.song.track(&"kick")
	var pad: GearCell = _drums.part(_step(&"kick", 4)) as GearCell
	await _frames(2)
	var dark: float = pad.glow()
	_click(_step(&"kick", 4))
	eq(kick.note_at(4).to_array(), [4, 60, 100, 1], "a press puts a plain hit on the step")
	check(await _heard(&"kick"), "and, the loop stopped, it is heard at once")
	await _frames(2)
	check(pad.glow() > dark * 3.0, "the pad lights up: %f from %f" % [pad.glow(), dark])
	eq(_drums.voice, _v(&"kick"), "its voice is the chosen one")
	check(_drums.screen.says().contains("KICK  1.2.1"), "the screen names the hit")
	_click(_step(&"kick", 4))
	check(not kick.has_note(4), "a second press takes it away")

	# Held, a pad chooses its hit instead of taking it away.
	_click(_step(&"kick", 8))
	_press(_step(&"kick", 8))
	await wall_seconds(StepHand.HOLD_MSEC / 1000.0 + 0.05)
	_release(_step(&"kick", 8))
	check(kick.has_note(8), "a long press leaves the hit")
	eq(_drums.selected, Vector2i(_t(&"kick"), 8), "and chooses it")

	# Along a row the pointer paints, and takes away again.
	var hat: Track = Music.song.track(&"hat")
	_press(_step(&"hat", 0))
	_move(_step(&"hat", 0), Vector2(12.0, 0.0))
	for column: int in [1, 2, 3]:
		_move(_step(&"hat", column))
	_release(_step(&"hat", 3))
	eq(hat.notes.size(), 4, "sliding along a row puts a hit on every pad passed")
	_press(_step(&"hat", 3))
	_move(_step(&"hat", 3), Vector2(-12.0, 0.0))
	_move(_step(&"hat", 2))
	_move(_step(&"hat", 1))
	_release(_step(&"hat", 1))
	eq(hat.notes.size(), 1, "sliding from a hit takes them away")
	check(hat.has_note(0), "as far as the pointer went")

	# The loop plays what was written.
	Music.set_param("tempo", 240.0)
	_click("play")
	check(await _heard(&"hat"), "the loop plays the hat")
	var playing: Callable = func() -> bool: return _drums.body.running[Music.step].glow > 0.0
	check(await _until(playing), "and the light over the playing step is lit")
	_key(KEY_SPACE)
	check(not Music.playing, "Space stops it")


## The user, after playing: "it play the notes when you add them, that
## should be silent, the note should play on it's next tick". With the loop
## playing, a hit put on a step is heard when the playhead gets there, and
## not as it is put.
func test_a_hit_put_while_the_loop_plays_is_heard_when_the_playhead_gets_to_it() -> void:
	await _start()
	Music.set_param("tempo", 60.0)
	Music.set_playing(true)
	var early: Callable = func() -> bool: return Music.step >= 1 and Music.step <= 3
	check(await _until(early), "the loop goes round, nothing in it")
	var put_on: int = 11
	_click(_step(&"kick", put_on))
	check(Music.song.track(&"kick").has_note(put_on), "a press puts the hit")
	var loud: Array[float] = [0.0]
	var until: int = Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < until:
		loud[0] = maxf(loud[0], Music.level(&"kick"))
		await get_tree().process_frame
	eq(loud[0], 0.0, "it is not heard as it is put")
	check(Music.step < put_on - 1, "(the playhead is still short of it: step %d)" % Music.step)
	check(await _heard(&"kick"), "it is heard when the playhead gets to it")
	check(absi(Music.step - put_on) <= 1, "on its step (heard on %d)" % Music.step)
	# Turned up with the wheel while the loop plays: quiet too.
	_wheel(_step(&"kick", put_on), 2)
	var quiet: Callable = func() -> bool: return Music.level(&"kick") == 0.0
	check(await _until(quiet), "the hit has rung out")
	_wheel(_step(&"kick", put_on), 2)
	loud[0] = 0.0
	until = Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < until:
		loud[0] = maxf(loud[0], Music.level(&"kick"))
		await get_tree().process_frame
	check(absi(Music.step - put_on) > 2, "(away from its step: %d)" % Music.step)
	eq(loud[0], 0.0, "changing it is not heard either")
	Music.set_playing(false)


func test_loud_and_soft_accents_and_ghost_notes() -> void:
	await _start()
	var snare: Track = Music.song.track(&"snare")
	var id: String = _step(&"snare", 4)
	_click(id)
	_wheel(id, 1)
	eq(snare.note_at(4).velocity, 108, "the wheel over a hit makes it louder")
	_wheel(id, -3)
	eq(snare.note_at(4).velocity, 84, "or softer")
	_press(id)
	_move(id, Vector2(0.0, -60.0))
	_release(id)
	check(snare.note_at(4).velocity > 110, "dragging up on the pad too: %s" % snare.note_at(4))
	check(snare.has_note(4), "a drag does not take the hit away")

	_key(KEY_SHIFT, true)
	_click(_step(&"snare", 12))
	_key(KEY_SHIFT, false)
	eq(snare.note_at(12).velocity, BeatWriter.ACCENT, "Shift and a press: an accent")
	_key(KEY_CTRL, true)
	_click(_step(&"snare", 7))
	_key(KEY_CTRL, false)
	eq(snare.note_at(7).velocity, BeatWriter.GHOST, "Ctrl and a press: a ghost note")
	await _frames(2)
	var accent: GearCell = _drums.part(_step(&"snare", 12)) as GearCell
	var ghost: GearCell = _drums.part(_step(&"snare", 7)) as GearCell
	check(accent.glow() > ghost.glow() * 2.0, "the accent glows far brighter than the ghost")
	check(_drums.screen.says().contains("GHOST"), "and the screen calls a ghost a ghost")

	# ACCENT and GHOST stay on for those without a hand for Shift.
	_click("accent")
	_click(_step(&"snare", 0))
	eq(snare.note_at(0).velocity, BeatWriter.ACCENT, "with ACCENT lit a press puts an accent")
	_click(_step(&"snare", 7))
	eq(snare.note_at(7).velocity, BeatWriter.ACCENT, "and makes a hit that is there one")
	_click(_step(&"snare", 7))
	check(not snare.has_note(7), "before the next press takes it away")
	_key(KEY_C)
	eq(_drums.stamp(), BeatWriter.PLAIN, "C is softer: back to plain hits")
	_key(KEY_C)
	eq(_drums.stamp(), BeatWriter.GHOST, "and softer again: ghosts")
	_key(KEY_V)
	_key(KEY_V)
	eq(_drums.stamp(), BeatWriter.ACCENT, "V is harder")
	_click("accent")
	eq(_drums.stamp(), BeatWriter.PLAIN, "the lit button turns it off")


func test_chance_repeats_and_nudge_are_set_on_the_pads() -> void:
	await _start()
	var snare: Track = Music.song.track(&"snare")
	var id: String = _step(&"snare", 4)
	var pad: GearCell = _drums.part(id) as GearCell
	_click(id)
	_wheel(id, -1)

	_click("mode:%d" % CHANCE)
	eq(_drums.mode, CHANCE, "CHANCE shows every hit's chance on the pads")
	_click(id)
	eq(snare.note_at(4).chance, 75, "there a press steps a hit's chance: three times in four")
	_click(id)
	eq(snare.note_at(4).chance, 50, "then half the time")
	_wheel(id, 2)
	eq(snare.note_at(4).chance, 60, "the wheel sets it finely")
	_press(id)
	_move(id, Vector2(0.0, 40.0))
	_release(id)
	check(snare.note_at(4).chance < 50, "and so does a drag: %d" % snare.note_at(4).chance)
	await _frames(2)
	check(pad.look().b < 0.6, "the pad shows it as a bar that is not full: %s" % pad.look())
	check(_drums.screen.says().contains("%d%%" % snare.note_at(4).chance), "the screen in numbers")
	_click(_step(&"snare", 6))
	eq(snare.note_at(6).to_array(), [6, 60, 100, 1], "an empty pad still gets a plain hit")

	_click("mode:%d" % REPEAT)
	_click(id)
	eq(snare.note_at(4).repeat, 2, "REPEAT: a press makes the hit a flam")
	check(_drums.screen.says().contains("FLAM"), "which is what the screen calls it")
	_wheel(id, 2)
	eq(snare.note_at(4).repeat, 4, "and the wheel a roll")
	check(_drums.screen.says().contains("ROLL"), "by name")
	await _frames(2)
	eq(floori(pad.look().a), 4, "the pad is cut into as many blocks")

	_key(KEY_4)
	eq(_drums.mode, NUDGE, "the 4 key shows NUDGE")
	_click(id)
	eq(snare.note_at(4).nudge, 20, "a press makes the hit late")
	_press(id)
	_move(id, Vector2(-80.0, 0.0))
	_release(id)
	check(
		snare.note_at(4).nudge < 0, "dragging it left makes it early: %d" % snare.note_at(4).nudge
	)
	check(_drums.screen.says().contains("EARLY"), "and the screen says so")
	await _frames(2)
	check(pad.look().g < 0.7, "the lit part of the pad ends in the middle: %s" % pad.look())
	check(pad.look().r < 0.3, "and reaches out to the left")
	var note: Note = snare.note_at(4)
	eq([note.velocity, note.repeat], [92, 4], "each change left the rest of the hit alone")
	check(note.chance < 50, "its chance too")
	_key(KEY_4)
	eq(_drums.mode, DrumMachine.HITS, "the key again goes back to the hits")

	# Held, a number key is a function button: its view lasts as long as it
	# is down.
	_key(KEY_2, true)
	eq(_drums.mode, CHANCE, "holding 2 shows chance")
	_wheel(_step(&"snare", 6), -2)
	_key(KEY_2, false)
	eq(snare.note_at(6).chance, 90, "the wheel turned the chance meanwhile")
	eq(_drums.mode, DrumMachine.HITS, "and letting go shows the hits again")
	_click(_step(&"snare", 6))
	check(not snare.has_note(6), "where a press takes a hit away, as before")


func test_feel_sound_kit_mute_and_solo() -> void:
	await _start()
	var snare: int = _t(&"snare")
	_click("voice:%d" % _v(&"snare"))
	eq(_drums.track(), snare, "a voice's own pad chooses the voice")
	check(await _heard(&"snare"), "and plays it")
	await _frames(2)

	# The eight knobs of the voice: its feel, and its sound.
	_wheel(_knob("swing"), 5)
	check(Music.get_param("swing", snare) > 0.05, "SWING swings this voice harder")
	near(Music.get_param("swing", _t(&"hat")), 0.0, 0.0, "and no other")
	_wheel(_knob("offset"), 4)
	check(Music.get_param("offset", snare) > 0.0, "FEEL up is lazy: behind the beat")
	check(_drums.knobs.dial(snare, _drums.knobs.slot_of(snare, "offset")).text().contains("lazy"))
	_wheel(_knob("offset"), -8)
	check(Music.get_param("offset", snare) < 0.0, "FEEL down is rushed")
	var tuned: float = Music.get_param("pitch", snare)
	_turn(_knob("pitch"), -40.0)
	check(Music.get_param("pitch", snare) > tuned, "TUNE tunes the drum up")
	var sound: String = Music.song.tracks[snare].patch
	_wheel("knob:0", 1)
	var changed: String = Music.song.tracks[snare].patch
	check(changed != sound and Patch.find(&"snare", changed) != null, "SOUND: another snare")
	_key(KEY_BRACKETRIGHT)
	check(Music.song.tracks[snare].patch != changed, "the bracket keys step the sound too")
	_click("page:1")
	await _frames(2)
	var first: ParamDial = (_drums.part("knob:0") as GearKnob).dial as ParamDial
	eq(first.name, Music.describe()["tracks"][snare]["params"][0]["name"], "more pages: all it has")
	_key(KEY_COMMA)
	check(_drums.knobs.first, "and back")

	# One knob for the whole kit.
	check(_drums.kit_names().size() >= 2, "there are kits: %s" % [_drums.kit_names()])
	_wheel("kit", 1)
	var kit: Kit = Kit.find(Music.song.kit)
	check(kit != null, "the KIT knob puts a kit on the drums: %s" % Music.song.kit)
	for id: StringName in kit.patches:
		eq(Music.song.track(id).patch, kit.patches[id], "the %s gets the kit's sound" % id)
	var swung: float = Music.get_param("swing", snare)
	_wheel("kit", 1)
	check(Music.song.kit != kit.name, "and the next click the next kit")
	near(Music.get_param("swing", snare), swung, 0.0, "a kit leaves the feel alone")
	_wheel("tempo", 3)
	near(Music.song.tempo, 123.0, 0.0, "TEMPO")
	_wheel("swing", 5)
	check(Music.song.swing > 0.05, "SWING for the whole song")
	_key(KEY_X)
	eq(int(Music.get_param("roll_rate")), 4, "X is a faster roll")
	_wheel("rate", -2)
	eq(int(Music.get_param("roll_rate")), 2, "and the ROLL knob sets it")

	# Mute and solo, beside every row.
	_click(_step(&"snare", 4))
	await _frames(2)
	var lit: float = (_drums.part(_step(&"snare", 4)) as GearCell).glow()
	_click("mute:%d" % _v(&"snare"))
	check(Music.is_muted(snare), "the M pad mutes the voice")
	await _frames(2)
	check((_drums.part("mute:%d" % _v(&"snare")) as GearCell).glow() > 1.0, "and lights")
	check((_drums.part(_step(&"snare", 4)) as GearCell).glow() < lit, "the row goes dim")
	_key(KEY_M)
	check(not Music.is_muted(snare), "M unmutes the chosen voice")
	_click("solo:%d" % _v(&"kick"))
	check(Music.is_solo(_t(&"kick")), "the S pad solos")
	check(not Music.is_audible(snare), "which silences the others")
	_key(KEY_N)
	check(Music.is_solo(snare) and Music.is_audible(snare), "N solos the chosen voice as well")
	_click("solo:%d" % _v(&"kick"))
	_click("solo:%d" % _v(&"snare"))
	check(Music.is_audible(_t(&"hat")), "and off again")


func test_bars_are_pages_and_the_pads_follow_the_playhead() -> void:
	await _start()
	Music.set_length(32)
	var tom: Track = Music.song.track(&"tom")
	var pad: GearCell = _drums.part(_step(&"tom", 2)) as GearCell
	_click("bar:1")
	eq(_drums.pager.bar(), 1, "a bar button shows that bar on the pads")
	check(not _drums.pager.follow, "and stays on it")
	_click(_step(&"tom", 2))
	check(tom.has_note(18), "so a pad writes into the second bar")
	await _frames(2)
	var lit: float = pad.glow()
	_key(KEY_LEFT)
	eq(_drums.pager.bar(), 0, "Left is the bar before")
	await _frames(2)
	check(pad.glow() < lit, "where that pad is empty")
	_click("bar:3")
	eq(_drums.pager.bar(), 0, "a bar the pattern does not have cannot be shown")
	check(_drums.screen.map_box(_v(&"tom"), 18).position.x > DrumScreen.MAP.position.x + 40.0)

	_click("follow")
	check(_drums.pager.follow, "FOLLOW lets the pads follow the song")
	_hover("play")
	Music.set_param("tempo", 300.0)
	_click("play")
	var second: Callable = func() -> bool: return Music.bar == 1 and _drums.pager.bar() == 1
	check(await _until(second), "the pads turn to the second bar as it plays")
	await _frames(1)
	check(_drums.body.running[Music.step % 16].glow > 0.0, "with the playing step's light on")
	var back: Callable = func() -> bool: return Music.bar == 0 and _drums.pager.bar() == 0
	check(await _until(back), "and back to the first")
	# With the pointer on the pads they hold still.
	_hover(_step(&"tom", 9))
	await _frames(2)
	var held: int = _drums.pager.bar()
	check(await _until(func() -> bool: return Music.bar != held), "the song moves on")
	eq(_drums.pager.bar(), held, "but the pads under the pointer do not turn")
	_hover("play")
	check(await _until(func() -> bool: return _drums.pager.bar() != held), "until it is off them")
	_key(KEY_P)
	check(not _drums.pager.follow, "P stops following")
	_click("play")


func test_playing_live_rolling_recording_and_the_fill() -> void:
	await _start()
	var kick: Track = Music.song.track(&"kick")
	var hat: Track = Music.song.track(&"hat")
	_key(KEY_S, true)
	check(await _heard(&"snare"), "S plays the second voice, the snare")
	check(_drums.is_playing_voice(_v(&"snare")), "which shows as held")
	var on_it: Callable = func() -> bool:
		var at: Vector3 = _drums.body.lives[_v(&"snare")].touch_point()
		var left: float = _drums.hands.fingertip(0).distance_to(at)
		return minf(left, _drums.hands.fingertip(1).distance_to(at)) < 0.03
	check(await _until(on_it), "and a hand goes to its pad")
	_key(KEY_S, false)
	check(Music.song.track(&"snare").is_empty(), "nothing is written while record is off")

	# A held roll.
	_click("roll")
	check(_drums.roll, "ROLL is on")
	_press("voice:%d" % _v(&"hat"))
	check(Music.is_rolling(_t(&"hat")), "now a held pad rolls its voice")
	check(await _heard(&"hat"), "and is heard")
	_release("voice:%d" % _v(&"hat"))
	check(not Music.is_rolling(_t(&"hat")), "until it comes up")

	# Recording both. (On the stage it is played live only, see
	# `test_the_stage.gd`; the same drum machine records in the studio.)
	_drums.live_only = false
	Music.set_param("tempo", 240.0)
	_click("play")
	_click("record")
	check(_drums.tracks().all(Music.records), "REC arms recording on its eight drums")
	check(not Music.recording, "and no other track (iteration 15, package A)")
	check(not Music.records(Music.song.track_index(&"keys")), "the keys do not record")
	_key(KEY_Q)
	check(not _drums.roll, "Q takes ROLL off")
	_key(KEY_SHIFT, true)
	_key(KEY_A)
	_key(KEY_SHIFT, false)
	check(await _until(func() -> bool: return not kick.is_empty()), "a played kick is written")
	eq(kick.notes[0].velocity, BeatWriter.ACCENT, "as hard as it was hit: with Shift, an accent")
	_key(KEY_Q)
	_key(KEY_F, true)
	var rolled: Callable = func() -> bool: return hat.notes.size() >= 3
	check(await _until(rolled), "a held roll is written hit by hit: %d" % hat.notes.size())
	_key(KEY_F, false)
	_key(KEY_R)
	check(not _drums.tracks().any(Music.records), "R takes record off")

	# The fill is held, and is not written.
	var written: int = Music.song.track(&"snare").notes.size()
	_press("fill")
	check(Music.fill_held(), "FILL is a button to hold")
	check(await _until(func() -> bool: return Music.filling), "the end of the bar becomes a fill")
	_release("fill")
	check(not Music.fill_held(), "letting go ends it")
	_key(KEY_ENTER, true)
	check(Music.fill_held(), "Enter holds it too")
	_key(KEY_ENTER, false)
	check(not Music.fill_held(), "for as long as it is down")
	eq(Music.song.track(&"snare").notes.size(), written, "a fill writes nothing")

	_click("clear")
	check(not hat.is_empty() and _drums.is_armed(), "CLEAR asks first")
	_click("clear")
	check(hat.is_empty(), "and empties the chosen voice on the second press")
	check(not kick.is_empty(), "and no other")
	_key(KEY_SPACE)
	_main.leave()
	check(not Music.fill_held() and not Music.is_rolling(_t(&"hat")), "leaving lets go of all")


func test_the_screen_shows_what_the_hand_is_on() -> void:
	await _start()
	var screen: DrumScreen = _drums.screen
	eq(screen.size, Vector2(DrumBody.SCREEN_PIXELS), "the picture is as large as the screen")
	_click(_step(&"kick", 0))
	_hover("play")
	check(screen.says().contains("PLAY"), "over a button the screen says what it is")
	Music.put_note(_t(&"clap"), 4, 60, 120, 1, 75, -10, 2)
	_hover(_step(&"clap", 4))
	var said: String = screen.says()
	for part: String in ["CLAP  1.2.1", "120 ACCENT", "75%", "x2 FLAM", "-10 EARLY"]:
		check(said.contains(part), "over a hit the screen says %s: %s" % [part, said])
	_hover(_step(&"clap", 5))
	check(screen.says().contains("CLAP  1.2.2") and screen.says().contains("empty"), "or: empty")
	_hover("mute:%d" % _v(&"tom"))
	check(screen.says().contains("MUTE  TOM"), "over a mute pad, whose: %s" % screen.says())
	_hover("tempo")
	check(screen.says().contains("120 BPM"), "over a knob, its value: %s" % screen.says())
	_hover("fill")
	check(screen.says().contains("FILL  8 steps"), "over FILL, how long: %s" % screen.says())
	_hover("mode:%d" % NUDGE)
	check(screen.says().contains("NUDGE"), "over a view button, which: %s" % screen.says())
	var low: Rect2 = screen.map_box(_v(&"kick"), 0)
	var high: Rect2 = screen.map_box(_v(&"cymbal"), 0)
	check(DrumScreen.MAP.grow(1.0).encloses(low) and DrumScreen.MAP.grow(1.0).encloses(high))
	check(high.position.y < low.position.y, "the small pattern has the kick lowest, as the pads do")
	eq(_drums.capture_point("drums/fill"), _drums.point_of("fill"), "ids for the screenshot tool")


# --- helpers ---


## The game with an empty one-bar song that is not playing, and (unless
## `focus` is false) the player focused on the drum machine.
func _start(focus: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Test"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	Music.armed.clear()
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_drums = _main.drums
	_gear = _drums
	if focus:
		_main.focus(_drums)
		_main.rig.snap()
		await _frames(2)


## The index of a drum track in the song, by its id.
func _t(id: StringName) -> int:
	return Music.song.track_index(id)


## Its row on the machine.
func _v(id: StringName) -> int:
	return _drums.tracks().find(_t(id))


## The id of a step pad of a voice.
func _step(id: StringName, column: int) -> String:
	return "step:%d:%d" % [_v(id), column]


## The id of the knob that turns a parameter of the chosen voice, on the
## first page of knobs.
func _knob(param: String) -> String:
	var slot: int = _drums.knobs.slot_of(_drums.track(), param)
	check(slot >= 0, "the first page of knobs has %s" % param)
	return "knob:%d" % slot


func _heard(id: StringName) -> bool:
	return await _until(func() -> bool: return Music.level(id) > 0.0)
