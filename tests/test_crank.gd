extends GearCase
## The Crank in the studio, used the way a person uses it: the player put at
## its place, focused on it, and its parts pressed with real mouse and key
## events found by id. The crank is turned with its key, dragged round by
## the pointer and spun with the wheel; what it plays is read from the lane
## it hands the studio's song player, and what REC keeps from the lead's
## chord part.

const CROWD_SEED: int = 3
## Fast, so that bars go by quickly.
const TEMPO: float = 220.0
## A hand turning the crank: once a second, in radians a second.
const HAND_SPEED: float = TAU

var _studio: Studio
var _music: SongPlayer
var _crank: Crank
var _lead: int


func test_walking_up_and_focusing() -> void:
	await _start(false)
	_main.player.global_position = _crank.global_transform * Vector3(0.0, 0.0, 1.0)
	await _physics(4)
	check(_main.nearest_in_reach() == _crank, "standing at its place it is in reach")
	check(_crank.prompt().contains("crank"), "and the prompt says what it is")
	_main.focus(_crank)
	await _frames(2)
	check(_crank.focused and _main.player.seated, "focused on, the player stays put")
	check(_studio.contains(_main.rig.camera.global_position), "the camera is in the studio")
	check(_crank.hint().contains("hold C"), "the hint says how to turn it")


func test_turning_plays_the_arpeggio_and_stopping_stops_it() -> void:
	await _start()
	check(not _music.playing, "the studio's song is stopped to begin with")
	_key(KEY_C, true)
	check(await _until(func() -> bool: return _crank.turning), "holding C turns the crank")
	check(_music.lane_held(_lead), "turning holds the lead's lane")
	check(_music.playing, "and starts the song")
	eq(_music.song.tracks[_lead].patch, "Music box", "an empty lead takes the music box's sound")
	check(not _crank.lane().is_empty(), "the lane has the arpeggio")
	var sounding: Callable = func() -> bool: return _music.voices(&"lead") > 0
	check(await _until(sounding), "and the lead plays it")
	var angle: float = _crank.angle
	await _frames(3)
	check(_crank.angle != angle, "the crank goes round")
	_key(KEY_C, false)
	check(await _until(func() -> bool: return not _crank.turning), "let go, it runs down and stops")
	check(not _music.lane_held(_lead), "and lets go of the lane")
	check(_music.song.tracks[_lead].is_empty(), "turning without REC writes nothing")
	var quiet: Callable = func() -> bool: return _music.voices(&"lead") == 0
	check(await _until(quiet), "the lead falls silent")
	check(_music.playing, "and the song plays on")


func test_dragging_the_handle_round_turns_it() -> void:
	await _start()
	_grab_handle()
	# A hand that turns it once a second for half a second, by the game's
	# clock, which is what the crank measures its speed by: however long the
	# frames take. (A step a frame is a speed only on frames of one length.)
	var at: float = _crank.angle
	var turned_for: float = 0.0
	while turned_for < 0.5:
		await _frames(1)
		var delta: float = get_process_delta_time()
		var going: float = HAND_SPEED * delta
		# A mouse moved far in one frame sends several motions.
		var pieces: int = ceili(going / 0.5)
		for piece: int in pieces:
			at += going / pieces
			_drag_handle(at)
		turned_for += delta
	check(_crank.turning, "dragged round, it turns")
	check(absf(_crank.speed) > Crank.TURNING, "fast enough to play")
	# No hand on it (iteration 17, package A): the pointer holds it, lit.
	check(_no_hands(_crank), "no hand reaches for it")
	check(_crank.body.handle.held, "the handle shows it is held")
	check(await _until(_outlined.bind(_crank.body.handle)), "the pointer's outline is on it")
	var before: PackedVector2Array = _main.pointer.outline
	var round: Callable = func() -> bool:
		_drag_handle(_crank.angle + 0.3)
		return _main.pointer.outline != before
	check(await _until(round), "and goes round with the handle")
	check(await _until(func() -> bool: return not _crank.turning), "held still, it stops")
	_release("crank")


## On a machine that draws 20 frames a second a plucked tooth of the comb
## still rings down to rest. (Moved on in one step of the frame's length, from
## about 34 ms it swung wider every frame.)
func test_a_plucked_tooth_rings_down_on_frames_of_fifty_milliseconds() -> void:
	await _start()
	var drum: PinDrum = _crank.body.drum
	drum._pluck(0, Color.WHITE)
	var furthest: float = 0.0
	for frame: int in 60:
		drum._ring_teeth(0.05)
		furthest = maxf(furthest, absf(drum._bend[0]))
	check(furthest < PinDrum.FLICK, "it flicks and rings, no wider than the flick (%s)" % furthest)
	eq(drum._bend[0], 0.0, "and comes to rest")


func test_the_wheel_spins_it() -> void:
	await _start()
	_wheel("crank", 3)
	await _frames(1)
	check(_crank.turning, "three clicks of the wheel spin it")
	check(await _until(func() -> bool: return not _crank.turning), "and it runs down by itself")


func test_shape_rate_and_range_change_what_it_plays() -> void:
	await _start()
	eq(_steps(), [0, 2, 4, 6, 8, 10, 12, 14], "UP at 1/8: a note every second step")
	var up: Array[int] = _pitches()
	eq(up.size(), 8, "the chord's four notes over two octaves")
	check(_rising(up), "rising")
	_click("shape:1")
	eq(_crank.arp.shape, CrankArp.Shape.DOWN, "DOWN")
	var down: Array[int] = _pitches()
	up.reverse()
	eq(down, up, "the same notes from the top")
	_click("rate:3")
	eq(_steps().size(), 16, "1/16: a note on every step")
	_click("rate:4")
	eq(_crank.lane().size(), 24, "1/16T: twenty-four to the bar")
	var nudges: Array[int] = []
	for note: Note in _crank.lane():
		if note.step == 1:
			nudges.append(note.nudge)
	nudges.sort()
	eq(nudges, [-33, 33], "the triplets nudged off the grid, two on one step")
	_click("rate:0")
	eq(_steps(), [0, 4, 8, 12], "1/4: on the beats")
	_click("range:1")
	_click("rate:1")
	_click("shape:0")
	var one: Array[int] = _pitches()
	check(one.max() - one.min() < 12, "RANGE 1: within an octave")
	eq(one.slice(0, 4), one.slice(4, 8), "the four notes twice to the bar")
	_click("range:3")
	_click("rate:3")
	check(_pitches().max() - _pitches().min() > 24, "RANGE 3: over two octaves")
	_click("shape:3")
	var bounce: Array[int] = _pitches()
	eq(
		[bounce[0], bounce[2], bounce[4]],
		[bounce[0], bounce[0], bounce[0]],
		"BOUNCE comes back down"
	)
	check(bounce[3] > bounce[1], "between ever higher notes")
	_key(KEY_W)
	eq(_crank.arp.shape, CrankArp.Shape.DICE, "W: the next shape")
	var thrown: Array[int] = _pitches()
	_click("shape:4")
	check(_pitches() != thrown, "DICE again throws a new order")
	_key(KEY_Z)
	eq(_crank.arp.rate, 2, "Z: slower")
	_key(KEY_2)
	eq(_crank.arp.octaves, 2, "2: two octaves")


func test_pins_set_by_hand() -> void:
	await _start()
	_click("shape:5")
	eq(_crank.arp.shape, CrankArp.Shape.PINS, "PINS")
	eq(_steps(), [0, 2, 4, 6, 8, 10, 12, 14], "it starts from the pins of what was playing")
	await _frames(1)
	check(_crank.body.drum.holes, "the drum shows where pins go")
	check(_crank.arp.has_pin(3, 6), "UP at 1/8: the fourth note on the seventh step")
	_click("pin:3:6")
	check(not _crank.arp.has_pin(3, 6), "a pin that was there comes out")
	_click("pin:0:3")
	check(_crank.arp.has_pin(0, 3), "a click on the drum puts a pin in")
	check(_steps().has(3), "and it plays there")
	var root: int = Chord.new(_music.song.key, 0).root_pitch(CrankArp.LOW)
	var at_three: Array[Note] = _crank.lane().filter(
		func(note: Note) -> bool: return note.step == 3
	)
	eq(at_three[0].pitch, root, "row 0 is the chord's root")


func test_rec_keeps_what_is_turned() -> void:
	await _start()
	_music.set_progression(Progression.new([0, 3]))
	_click("record")
	check(_music.records(_lead) and _music.armed.has(_lead), "REC: SYNTH 3's own")
	check(_studio.synth_3.is_recording(), "lit on SYNTH 3 as well")
	_key(KEY_C, true)
	var bars: Callable = func() -> bool: return _covered() >= 14
	check(await _until(bars), "turned while recording, SYNTH 3's track takes what it plays")
	_key(KEY_C, false)
	check(await _until(func() -> bool: return not _crank.turning), "stopped")
	_click("record")
	check(not _music.records(_lead), "REC off")
	eq(_music.song.tracks[_lead].length, 32, "as long as the arpeggio over the two chords")
	var lane: Dictionary[String, bool] = {}
	for note: Note in _crank.lane():
		lane["%d %d %d" % [note.step, note.pitch, note.nudge]] = true
	var kept: Array[Note] = _music.song.tracks[_lead].notes
	check(not kept.is_empty(), "with notes")
	for note: Note in kept:
		check(
			lane.has("%d %d %d" % [note.step, note.pitch, note.nudge]), "what was played: %s" % note
		)
	var sounding: Callable = func() -> bool: return _music.voices(&"lead") > 0
	check(await _until(sounding), "and it plays by itself, crank or not")
	var still: float = _crank.drum_place
	await _frames(10)
	check(absf(_crank.drum_place - roundf(still)) < 0.5, "at the crank, its drum stays still")
	_main.leave()
	var place: float = _crank.drum_place
	var moved: Callable = func() -> bool: return _crank.drum_place > place + 2.0
	check(await _until(moved), "the drum turns with it")
	var written: String = _lead_notes()
	_music.set_progression(Progression.new([5, 4]))
	eq(_lead_notes(), written, "new chords: what was recorded stays as it is")
	await _frames(2)
	eq(_crank.card().split("\n")[1], "OLD CHORDS: REC AND TURN", "and the card says how to")


func test_the_arpeggio_plays_the_song_s_chords() -> void:
	await _start()
	_music.set_progression(Progression.new([0, 3]))
	eq(_crank.lane_steps(), 32, "two chords: two bars")
	var key: SongKey = _music.song.key
	eq(
		_first_of_bar(1),
		Chord.new(key, 3).root_pitch(CrankArp.LOW),
		"bar 2 starts on chord 4's root"
	)
	_music.set_chord(1, 4)
	eq(_first_of_bar(1), Chord.new(key, 4).root_pitch(CrankArp.LOW), "chord 5 there: chord 5's")
	check(_crank.part("progression:1") == null, "no CHORD PROGRESSION part: its roll shows them")
	_music.set_chord(0, 5)
	eq(_first_of_bar(0), Chord.new(key, 5).root_pitch(CrankArp.LOW), "changed on the song: chord 6")
	check(_crank.part("progression_source") == null, "and no chords of its own: OWN is gone")


func test_sounds_come_from_the_library() -> void:
	await _start()
	_click("sound:0")
	eq(_music.song.tracks[_lead].patch, "Music box", "MUSIC BOX: the music box")
	_click("sound:0")
	eq(_music.song.tracks[_lead].patch, "Kalimba", "again: the next of its sounds")
	_click("sound:2")
	eq(_music.song.tracks[_lead].patch, "Glass bell", "GLASS")
	eq(_crank.family(), 2, "lit")
	_key(KEY_BRACKETRIGHT)
	eq(_music.song.tracks[_lead].patch, "Glass pluck", "] the next")
	_click("sound:3")
	eq(_music.song.tracks[_lead].patch, "Soft lead", "SYNTH")
	await _frames(1)
	check(_crank.card().contains("SOFT LEAD"), "the card says which")


func test_gate_and_swing() -> void:
	await _start()
	_click("rate:0")
	var short: int = _crank.lane()[0].length
	_turn("gate", -120.0)
	check(_crank.lane()[0].length > short, "GATE up: longer notes")
	_turn("swing", -100.0)
	check(_music.get_param("swing", _lead) > 0.3, "SWING swings the lead")
	await _frames(1)
	check(_crank.card().contains("SWING"), "the card says how much")


func test_play_and_wipe() -> void:
	await _start()
	_click("play")
	check(_music.playing, "PLAY")
	_click("play")
	check(not _music.playing, "and again: stopped")
	_music.put_note(_lead, 0, 72)
	_click("wipe")
	await _frames(1)
	check(_crank.card().contains("WIPE SYNTH 3"), "the red button asks first")
	_click("wipe")
	check(_music.song.tracks[_lead].is_empty(), "twice: the lead is empty")


func test_it_rests_while_nobody_looks_at_the_studio() -> void:
	await _start(false)
	_main.player.global_position = Playground.SPAWN_POSITION + Vector3(0.0, 0.0, -6.0)
	_main.rig.yaw = 0.0
	_main.rig.snap()
	var resting: Callable = func() -> bool: return _crank.process_mode == Node.PROCESS_MODE_DISABLED
	check(await _until(resting), "out in the party facing the stand, it rests")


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
	_crank = _studio.crank
	_gear = _crank
	_lead = _music.song.track_index(&"lead")
	_music.set_param("tempo", TEMPO)
	await get_tree().process_frame
	await get_tree().physics_frame
	if not focus:
		return
	_main.focus(_crank)
	_main.rig.snap()
	await _frames(3)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Move the pointer, held down, to where the handle would be at `angle`.
## Press the handle where it meets the arm's plane, which is what the crank
## measures the pointer's angle round its post in: so from the press on the
## pointer's angle there is the crank's own. (The handle's touch point, on
## top of the knob, is seen against that plane a good way round the post,
## and a drag aimed at the crank's angle from there moves a sliver a frame.)
func _grab_handle() -> void:
	var at: Vector2 = _handle_point(_crank.angle)
	check(_crank.part_at(at) == _crank.body.handle, "the handle is under the pointer")
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


## Where on the screen the arm's end is at an angle round the post.
func _handle_point(angle: float) -> Vector2:
	var body: CrankBody = _crank.body
	var local: Vector3 = Vector3(cos(angle), 0.0, -sin(angle)) * CrankBody.ARM
	return _main.rig.camera.unproject_position(body.to_global(body.arm.position + local))


## Move the pointer, the button held, to the arm's end at an angle.
func _drag_handle(angle: float) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _handle_point(angle)
	motion.global_position = motion.position
	motion.relative = Vector2(1.0, 0.0)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)


func _steps() -> Array[int]:
	var out: Array[int] = []
	for note: Note in _crank.lane():
		if note.step < Song.STEPS_PER_BAR and not out.has(note.step):
			out.append(note.step)
	return out


## The pitches of the lane's first bar, in order.
func _pitches() -> Array[int]:
	var out: Array[int] = []
	for note: Note in _crank.lane():
		if note.step < Song.STEPS_PER_BAR:
			out.append(note.pitch)
	return out


func _first_of_bar(bar: int) -> int:
	for note: Note in _crank.lane():
		if note.step == bar * Song.STEPS_PER_BAR:
			return note.pitch
	return -1


static func _rising(pitches: Array[int]) -> bool:
	for index: int in range(1, pitches.size()):
		if pitches[index] <= pitches[index - 1]:
			return false
	return true


## Every note of the lead, as step:pitch.
func _lead_notes() -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in _music.song.tracks[_lead].notes:
		out.append("%d:%d" % [note.step, note.pitch])
	return " ".join(out)


## How many of the lead's steps have a note.
func _covered() -> int:
	var steps: Dictionary[int, bool] = {}
	for note: Note in _music.song.tracks[_lead].notes:
		steps[note.step] = true
	return steps.size()
