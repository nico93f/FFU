extends GearCase
## The Mouth Choir (iteration 16, package G; `docs/specs/20-sounds-that-move.md`,
## the design in `auditions/2026-11-27-instruments/`), in the real game with
## real presses: five heads that sing the song's chords, an easy machine
## plugged into SYNTH 4 at the start, writing the chords' notes and its choir
## sound there; VOWEL moving SYNTH 4's cutoff on the vowel filter; MOUTHS and
## SIZE; the chord buttons that only sing; TAKE BACK; its cable carried into
## another synthesizer; its god mode section.

const CROWD_SEED: int = 3
const TEMPO: float = 140.0
## The player's side of a jack, a little to its side (as `test_cables.gd`).
const BESIDE: Vector3 = Vector3(0.25, 0.0, 1.0)

var _studio: Studio
var _music: SongPlayer
var _choir: MouthChoir
var _keys_3: int = -1


func test_a_chord_sung_is_written_into_synth_4() -> void:
	await _start()
	var others: Array[String] = [_notes(_track(&"bass")), _notes(_track(&"keys"))]
	await _go(_choir)
	eq(_choir.plug.instrument, _studio.synth_4, "plugged into SYNTH 4 at the start")
	eq(_choir.screen.next_words(), "A SING PAD WRITES ALL 4 BARS", "the dashed box: every bar")
	eq(_choir.body.lamps.says(), "", "nothing sent: no lamp")
	_click("sing:0")
	var mine: Track = _music.song.tracks[_keys_3]
	eq(mine.length, 64, "HOLD over four chords: four bars")
	eq(mine.notes.size(), 20, "five voices a bar")
	var key: SongKey = _music.song.key
	for bar: int in 4:
		var pitches: Array[int] = _pitches_in(_keys_3, bar)
		var chord: Chord = Chord.new(key, _music.song.progression.at(bar), Chord.WARM)
		eq(pitches.size(), 5, "bar %d: five heads, five notes" % (bar + 1))
		eq(posmod(pitches[0], 12), chord.root(), "bar %d: the root low" % (bar + 1))
		check(pitches[0] >= 43 and pitches[0] < 55, "under the voices (%d)" % pitches[0])
		for pitch: int in pitches.slice(1):
			check(posmod(pitch, 12) in chord.tones(), "%d is a note of %s" % [pitch, chord.name()])
			check(pitch >= 55 and pitch <= 74, "in the middle size's span (%d)" % pitch)
		eq(_choir.screen.bar_notes(bar), _spelled(pitches), "the screen spells bar %d" % (bar + 1))
	var patch: Patch = Patch.find(Track.SYNTH, "Mouth choir")
	eq(mine.patch, "Mouth choir", "its choir sound on SYNTH 4")
	near(
		_music.get_param("level", _keys_3),
		float(patch.params["level"]) * db_to_linear(MouthChoir.SOUNDS[0][2]),
		0.0001,
		"at the choir's level for five voices"
	)
	near(_music.get_param("filter_type", _keys_3), MouthChoir.VOWEL_TYPE, 0.01, "the vowel filter")
	eq([_notes(_track(&"bass")), _notes(_track(&"keys"))], others, "the others left alone")
	await _frames(2)
	check(_choir.body.lamps.lit(GearPlug.SENT), "AS SENT lit")
	eq(
		_main.god.says(&"studio.into.mouth_choir"),
		"The Mouth Choir: into SYNTH 4, as written, 1 to take back",
		"the god mode panel's line"
	)
	# Played: five heads sing the bar heard, their mouths open, its notes
	# under them.
	_click("play")
	var all_five: Callable = func() -> bool: return _sung() == 5
	check(await _until(all_five), "five heads sing (%s)" % _choir.singers.pitches)
	var written: Array[int] = []
	for note: Note in mine.notes:
		written.append(note.pitch)
	for index: int in 5:
		var pitch: int = _choir.singers.pitches[index]
		check(pitch in written, "head %d sings a note SYNTH 4 plays (%d)" % [index, pitch])
	var opened: Callable = func() -> bool: return _choir.body.heads[2].open > 0.3
	check(await _until(opened), "the middle head's mouth open")
	var low: int = _choir.singers.pitches[0]
	eq(_choir.body.letters[0].text, key.spell(low), "its note printed under the first head")
	check(low < _choir.singers.pitches[4], "the lowest at the left, the highest at the right")
	check(_main.god.says(&"choir.sings").contains("HOLD, 5 mouths"), "the god mode panel's line")


func test_mouths_and_size_write_again_and_the_quiet_heads_sleep() -> void:
	await _start()
	await _go(_choir)
	_click("sing:1")
	var tops: Array[int] = []
	for bar: int in 4:
		var pitches: Array[int] = _pitches_in(_keys_3, bar)
		tops.append(pitches[pitches.size() - 1])
	# MOUTHS down to one: the top voice alone, the tune of the chords.
	_wheel("mouths", -4)
	eq(_choir.style.mouths, 1, "one mouth")
	for bar: int in 4:
		eq(_pitches_in(_keys_3, bar), [tops[bar]] as Array[int], "bar %d: its top note" % (bar + 1))
	await _frames(3)
	for index: int in 5:
		check(
			_choir.body.heads[index].asleep == (index != 2),
			"head %d asleep, but the middle" % index
		)
	# SIZE: bigger is lower.
	_key(KEY_A)
	eq(ChoirStyle.SIZE_NAMES[_choir.style.size], "BIG", "A: a size bigger")
	check(_pitches_in(_keys_3, 0)[0] < tops[0], "written again, lower")
	var grown: Callable = func() -> bool: return _choir.body.heads[2].scale.x > 1.08
	check(await _until(grown), "the heads grow")
	_key(KEY_F)
	eq(_choir.style.mouths, 2, "F: a mouth more")
	eq(_pitches_in(_keys_3, 0).size(), 2, "two voices a chord")


func test_the_vowel_slider_moves_synth_4_s_cutoff() -> void:
	await _start()
	await _go(_choir)
	_click("sing:0")
	var info: Dictionary = _music.param_info("cutoff", _keys_3)
	near(_choir.vowel(), 0.0, 0.01, "Mouth choir sings ah: VOWEL at A")
	# Dragged from A to O.
	_press("vowel")
	_move("vowel_at:0.75")
	_release("vowel_at:0.75")
	near(_choir.vowel(), 0.75, 0.03, "VOWEL at O")
	near(
		_music.get_param("cutoff", _keys_3) / Param.value(info, 0.75),
		1.0,
		0.12,
		(
			"SYNTH 4's cutoff where the vowel knob has O (%.0f Hz)"
			% _music.get_param("cutoff", _keys_3)
		)
	)
	_hover("vowel")
	check(await _until(_pointed_says.bind("VOWEL  OH")), "the line names it: %s" % _pointed_line())
	# A click on the slot puts the cap there; Q a vowel back.
	_click("vowel_at:0.25")
	near(_choir.vowel(), 0.25, 0.03, "a click on E: VOWEL at E")
	_key(KEY_Q)
	near(_choir.vowel(), 0.0, 0.01, "Q: back to A")
	near(_music.get_param("cutoff", _keys_3), Param.value(info, 0.0), 0.5, "the cutoff at A")
	# On a sound with another filter, it puts the vowel filter on.
	_music.apply_patch(_keys_3, Patch.find(Track.SYNTH, "Warm pad"))
	_key(KEY_W)
	near(
		_music.get_param("filter_type", _keys_3), MouthChoir.VOWEL_TYPE, 0.01, "the vowel filter on"
	)


func test_the_vowel_is_recorded_with_synth_4_s_rec() -> void:
	await _start()
	await _go(_choir)
	_click("sing:0")
	_music.arm([_keys_3], true)
	_music.set_playing(true)
	check(await _until(func() -> bool: return _music.frames_heard > 0), "the loop plays")
	_press("vowel")
	for along: float in [0.2, 0.4, 0.6, 0.8]:
		_move("vowel_at:%.2f" % along)
		await wall_seconds(0.15)
	eq(_music.knob_state("cutoff", _keys_3), 2, "a hand records the cutoff")
	check(_choir.vowel() > 0.6, "heard where the hand took it (%.2f)" % _choir.vowel())
	_release("vowel_at:0.80")
	var written: Callable = func() -> bool:
		for change: Section.Change in _music.song.current().changes:
			if change.track == _keys_3 and change.param == "cutoff":
				return true
		return false
	check(await _until(written), "let go of: the vowel's way written into the section")
	_music.arm([_keys_3], false)


func test_take_back_puts_synth_4_back() -> void:
	await _start()
	# A note of the player's own on SYNTH 4, in its own sound.
	await _go(_studio.synth_4)
	_click("step:3")
	_key(KEY_A)
	_key(KEY_ENTER)
	var own: String = _notes(_keys_3)
	var sound: String = _music.song.tracks[_keys_3].patch
	var cutoff: float = _music.get_param("cutoff", _keys_3)
	check(not _music.song.tracks[_keys_3].is_empty(), "a note written by steps")
	await _go(_choir)
	_click("sing:0")
	var hold: String = _notes(_keys_3)
	check(hold != own, "HOLD written over it, in the choir's sound")
	_click("sing:2")
	check(_notes(_keys_3) != hold, "STABS over HOLD")
	check(_choir.plug.can_take_back(), "TAKE BACK lit")
	_click("take_back")
	eq(_notes(_keys_3), hold, "TAKE BACK: HOLD again")
	eq(_choir.style.rhythm, ChoirStyle.HOLD, "and the choir shows HOLD")
	_key(KEY_BACKSPACE)
	eq(_notes(_keys_3), own, "again (Backspace): the player's own note")
	eq(_music.song.tracks[_keys_3].patch, sound, "in its own sound")
	near(_music.get_param("cutoff", _keys_3), cutoff, 0.0001, "every knob of it")
	check(not _choir.plug.can_take_back(), "nothing more to take back")


func test_a_chord_tried_is_sung_and_not_written() -> void:
	await _start()
	await _go(_choir)
	_press("chord:4")
	var singing: Callable = func() -> bool: return _sung() == 5
	check(await _until(singing), "five heads sing the chord tried")
	var heard: Callable = func() -> bool: return _music.track_voices(_keys_3) >= 4
	check(await _until(heard), "heard on SYNTH 4's track (%d)" % _music.track_voices(_keys_3))
	var chord: Chord = Chord.new(_music.song.key, 4, Chord.WARM)
	for pitch: int in _choir.singers.pitches:
		check(posmod(pitch, 12) in chord.tones(), "%d is a note of %s" % [pitch, chord.name()])
	_release("chord:4")
	check(_music.song.tracks[_keys_3].is_empty(), "nothing written")
	var hushed: Callable = func() -> bool: return _sung() == 0
	check(await _until(hushed), "let go of: they stop")
	# A head clicked sings its note alone.
	_click("head:1")
	var alone: Callable = func() -> bool: return _choir.singers.pitches[1] >= 0
	check(await _until(alone), "the second head sings alone")
	eq(_sung(), 1, "and only it")
	check(_music.song.tracks[_keys_3].is_empty(), "nothing written")


func test_walked_up_to_from_the_door() -> void:
	await _start()
	var player: Player = _main.player
	player.global_position = Playground.SPAWN_POSITION
	await _physics(5)
	# In by the door, down the room's right side past the drum machine, along
	# the way behind the sofa to behind the choir (as to the back row).
	var way: Array[Vector3] = [
		Vector3(0.0, 0.0, 16.6),
		Vector3(4.0, 0.0, 16.6),
		Vector3(4.0, 0.0, 20.8),
		Vector3(Playground.STUDIO_MOUTH_CHOIR_AT.x, 0.0, 20.8)
	]
	for at: Vector3 in way:
		check(await _walk_to(Playground.in_studio(at, _studio)), "walked to %s" % at)
	eq(_main.nearest_in_reach(), _choir, "the choir in reach from the way behind the sofa")
	await _tap(Controls.INTERACT)
	check(_main.focused == _choir and _choir.focused, "E sits at it")


func test_the_choir_is_played_from_behind_it() -> void:
	await _start()
	var player: Player = _main.player
	# From the way behind the sofa, behind it: E is the choir's.
	player.stand(
		Playground.in_studio(Playground.STUDIO_MOUTH_CHOIR_AT + Vector3(0.0, 0.0, 1.0), _studio)
	)
	await _frames(3)
	eq(_main.nearest_in_reach(), _choir, "behind it, the choir is in reach")
	check(_main.hud.prompt().contains("Mouth Choir"), "and the prompt names it")
	# From in front, behind the drum machine's table: the drum machine's.
	player.stand(Playground.in_studio(Playground.STUDIO_DRUMS_AT + Vector3(0.0, 0.0, 1.4), _studio))
	await _frames(3)
	eq(_main.nearest_in_reach(), _studio.drums, "behind the drum machine, the drum machine")
	# Sat at: the camera square on to its face, every part in the picture.
	await _go(_choir)
	for id: String in ["sing:0", "chord:6", "vowel", "mouths", "size", "take_back", "head:4"]:
		check(_in_picture(_choir.part(id).touch_point()), "%s is in the picture" % id)
		check(_choir.part_at(_choir.point_of(id)) == _choir.part(id), "the pointer finds %s" % id)
	var faces: Callable = func() -> bool: return _facing_the_camera(_choir.body.heads[0])
	check(await _until(faces), "the heads turn up to the player")
	_main.leave()
	await _frames(3)
	var out: Vector3 = _choir.global_transform.affine_inverse() * player.global_position
	check(out.z > ChoirBody.NEAR_Z, "put down behind it (%s)" % out)


func test_the_cable_carried_into_synth_2() -> void:
	await _start()
	var cables: StudioCables = _studio.cables
	var cable: GearCable = cables.cable_of(_choir)
	var four: CableJack = cables.jack_on(_studio.synth_4)
	var two: CableJack = cables.jack_on(_studio.synth_2)
	eq(cable.jack, four, "in SYNTH 4's jack at the start")
	eq(four.sign.says(), "MOUTH CHOIR", "SYNTH 4: FROM MOUTH CHOIR")
	var keys: int = _track(&"keys")
	var empty_keys_3: String = _notes(_keys_3)
	# F at SYNTH 4's jack: out; carried to SYNTH 2's, R: in.
	await _beside(four)
	check(_main.player.grabber.target == cable.thing, "the choir's plug is what F would take")
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _main.player.grabber.held == cable.thing), "taken")
	check(_choir.plug.loose, "out: the choir writes nowhere")
	eq(_choir.screen.status(), "NOT PLUGGED IN: ITS CABLE GOES INTO A SYNTH", "and says so")
	_main.player.stand(_spot_by(two))
	await _frames(6)
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return cable.jack == two), "into SYNTH 2's jack")
	eq(_choir.plug.instrument, _studio.synth_2, "the choir writes into SYNTH 2")
	eq(cable.out.sign.says(), "SYNTH 2", "its sign: INTO SYNTH 2")
	eq(two.sign.says(), "MOUTH CHOIR", "SYNTH 2's: FROM MOUTH CHOIR")
	check(_studio.chord_bar.plug.loose, "the Chord Bar's knocked out")
	# At the choir, HOLD: into SYNTH 2's track, SYNTH 4's left alone.
	await _go(_choir)
	_click("sing:0")
	eq(_music.song.tracks[keys].notes.size(), 20, "HOLD sung into SYNTH 2: five a bar")
	eq(_notes(_keys_3), empty_keys_3, "SYNTH 4 left alone")
	eq(_choir.screen.status(), "", "as written")
	check(_choir.body.lamps.says() == "AS SENT", "AS SENT")
	check(cable.running() > 0, "a light runs down the cable")


func test_the_god_mode_section() -> void:
	await _start()
	await _go(_choir)
	_click("sing:0")
	var info: Dictionary = _music.param_info("cutoff", _keys_3)
	_main.god.set_value(&"choir.vowel", 0.5)
	near(_choir.vowel(), 0.5, 0.01, "the panel's VOWEL: I")
	near(_music.get_param("cutoff", _keys_3), Param.value(info, 0.5), 1.0, "SYNTH 4's cutoff there")
	check(
		_main.god.says(&"choir.vowel").contains("ee"),
		"said as ee: %s" % _main.god.says(&"choir.vowel")
	)
	_click("sing:3")
	check(_choir.plug.can_take_back(), "CHOP to take back")
	_main.god.press(&"studio.take_back")
	eq(_choir.style.rhythm, ChoirStyle.HOLD, "the panel's TAKE BACK takes the choir's back too")
	# The heads' switch: off, nothing of them runs.
	_main.god.set_value(&"choir.heads", false)
	var spent: int = _choir.singers.spent_usec
	await _frames(10)
	eq(_choir.singers.spent_usec, spent, "off: the heads cost nothing")
	_main.god.set_value(&"choir.heads", true)
	await _frames(3)
	check(_choir.singers.spent_usec > spent, "on again")


# --- set up ---


func _start() -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_main.room.crowd.populate(12, CROWD_SEED)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	_music.set_param("tempo", TEMPO)
	_music.set_key(9, "minor")
	_music.set_progression(Progression.new([0, 5, 3, 6]))
	_choir = _studio.mouth_choir
	_keys_3 = _track(&"keys_3")
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame


## Sit down at a piece of gear, the camera there at once.
func _go(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


func _track(id: StringName) -> int:
	return _music.song.track_index(id)


## How many heads sing now.
func _sung() -> int:
	var count: int = 0
	for pitch: int in _choir.singers.pitches:
		count += 1 if pitch >= 0 else 0
	return count


## A bar's pitches of a track, lowest first, each once.
func _pitches_in(track: int, bar: int) -> Array[int]:
	var found: Array[int] = []
	for note: Note in _music.song.tracks[track].notes:
		if note.step / Song.STEPS_PER_BAR == bar and not note.pitch in found:
			found.append(note.pitch)
	found.sort()
	return found


func _spelled(pitches: Array[int]) -> String:
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in pitches:
		out.append(_music.song.key.spell(pitch))
	return " ".join(out)


func _notes(track: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in _music.song.tracks[track].notes:
		out.append("%d:%d:%d:%d" % [note.step, note.pitch, note.velocity, note.length])
	return " ".join(out)


## Whether a head's face looks back at the camera.
func _facing_the_camera(head: ChoirHead) -> bool:
	var face: Node3D = head.get_child(0)
	var looks: Vector3 = -face.global_basis.z.normalized()
	var to: Vector3 = (_main.rig.camera.global_position - face.global_position).normalized()
	return looks.dot(to) > 0.8


## Stand in front of a jack, looking at it (as `test_cables.gd`).
func _beside(jack: CableJack) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	var player: Player = _main.player
	player.stand(_spot_by(jack))
	for frame: int in 4:
		await get_tree().physics_frame
	var rig: CameraRig = _main.rig
	var from: Vector3 = player.global_position + Vector3(0.0, CameraRig.FOLLOW_HEIGHT, 0.0)
	var to: Vector3 = jack.mouth() - from
	rig.yaw = atan2(-to.x, -to.z)
	rig.pitch = clampf(
		atan2(to.y, Vector2(to.x, to.z).length()),
		CameraRig.FOLLOW_PITCH_MIN,
		CameraRig.FOLLOW_PITCH_MAX
	)
	player.view_yaw = rig.yaw
	player.body.rotation.y = rig.yaw
	await _frames(30)
	await _until(func() -> bool: return player.grabber.target is PlugThing)


func _spot_by(jack: CableJack) -> Vector3:
	var at: Vector3 = jack.global_transform * BESIDE
	return Vector3(at.x, _studio.global_position.y, at.z)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Walk to a point of the world with the walking key, facing it all the way
## (as `test_the_studio.gd`); whether the player got there.
func _walk_to(point: Vector3) -> bool:
	var player: Player = _main.player
	var flat: Callable = func() -> float:
		var off: Vector3 = point - player.global_position
		return Vector2(off.x, off.z).length()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < 900:
		var off: Vector3 = point - player.global_position
		_main.rig.yaw = atan2(-off.x, -off.z)
		player.view_yaw = _main.rig.yaw
		await get_tree().physics_frame
		frames += 1
	Input.action_release(Controls.MOVE_FORWARD)
	await _physics(20)
	return flat.call() < 0.5


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().physics_frame
