extends GearCase
## Iteration 16, package E, in the game: a knob turned by hand while the
## loop plays with REC on is recorded into the section, and plays back from
## the next pass; with real mouse and key events on parts found by id. At
## SYNTH 1 the cutoff turned up over a pass of a two-bar loop is written as
## the section's changes and heard opening on the next pass, its knob moving
## by itself; turned again over the middle of a four-bar lane only that is
## written over, the hand heard over the lane while it has the knob; with
## REC off a turn is live only, and wins over a lane while held; the
## recording is a lane on ARRANGE, which CLEAR takes away; the drum
## machine's voice knob, the SHAPE page's and the studio master's knobs
## record too, each on its own REC.

const CROWD_SEED: int = 3
## A bar is a second.
const TEMPO: float = 240.0
const BASS: int = 9
const KICK: int = 0
## Where the song has the bass's cutoff.
const DARK: float = 300.0
## How long a wait for a place in the song may take, in seconds of the wall.
const PLACE_SECONDS: float = 12.0
## Where the songs for the renderer are written.
const SAVES: String = "res://.shots/tests/knob_recording/"

var _studio: Studio
var _music: SongPlayer
var _capture: AudioEffectCapture = null


## The bass holding a low A every bar, bright (a saw, nothing on its
## filter's envelope) under a dark cutoff: what the cutoff does is all
## there is to hear. A loop of `bars` bars, or a section of them.
func _bass_song(bars: int, plain: bool = true) -> Song:
	var song: Song = Song.new()
	song.name = "Bass loop"
	song.tempo = TEMPO
	song.length = bars * Song.STEPS_PER_BAR
	if not plain:
		song.sections[0].name = "BUILD"
		song.sections[0].bars = bars
	var bass: Track = song.tracks[BASS]
	for param: String in ["filter_env", "osc2_level", "resonance", "duck"]:
		bass.params[param] = 0.0
	bass.params["osc1_shape"] = 2.0
	bass.params["sustain"] = 1.0
	bass.params["release"] = 0.02
	bass.params["cutoff"] = DARK
	bass.params["level"] = 0.7
	for bar: int in bars:
		bass.put(Note.new(bar * Song.STEPS_PER_BAR, 45, 110, Song.STEPS_PER_BAR))
	return song


func test_a_cutoff_turned_with_rec_is_written_and_heard_on_the_next_pass() -> void:
	await _start(_bass_song(2))
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	var knob: GearKnob = synth.part("knob:0") as GearKnob
	var dial: ParamDial = knob.dial as ParamDial
	eq(dial.name, "cutoff", "the panel's first knob is the cutoff")
	_key(KEY_R)
	check(_music.records(BASS), "SYNTH 1's REC arms its track")
	check(_music.song.is_plain(), "a plain loop to begin with")
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	# Up over a whole pass of the two bars, by the pointer dragging the knob.
	await _drag_along("knob:0", 0.5, 32.0)
	eq(_music.get_param("cutoff", BASS), DARK, "the song keeps its own cutoff")
	var loop: Section = _music.song.sections[0]
	var mine: Array[Section.Change] = _of(loop, BASS, "cutoff")
	check(not mine.is_empty() and loop.changes.size() <= Section.MOST_CHANGES, "%s" % [mine])
	check(not _music.song.is_plain(), "the loop moves a knob now")
	var info: Dictionary = _music.param_info("cutoff", BASS)
	var early: float = KnobTakes.value_at(KnobTakes.in_order(mine), 6.0, DARK, info)
	var late: float = KnobTakes.value_at(KnobTakes.in_order(mine), 28.0, DARK, info)
	check(late > early * 4.0, "it opens across the pass: %.0f Hz to %.0f Hz" % [early, late])
	# Played back on the next pass: the knob moves by itself, and is heard.
	check(await _place_is(1, 2), "the next pass")
	var first: float = dial.value()
	eq(dial.moving(), GearKnob.MOVED, "the knob moves by itself")
	check(await _until_pointed(knob, "MOVES BY ITSELF"), "and says so under the pointer")
	var bright: PackedFloat32Array = PackedFloat32Array()
	bright.append(await _bright_in(0))
	bright.append(await _bright_in(1))
	var second: float = dial.value()
	check(second > first * 2.0, "its ring follows the recording: %.0f to %.0f" % [first, second])
	eq(_music.get_param("cutoff", BASS), DARK, "while the song's own stays")
	check(bright[1] > bright[0] * 2.0, "heard opening on the next pass: %s" % bright)


func test_turned_again_only_the_steps_the_hand_moved_through_are_written_over() -> void:
	var song: Song = _bass_song(4, false)
	# A line on ARRANGE: the cutoff opening from 200 Hz to 8 kHz over the four
	# bars.
	song.sections[0].changes = [Section.sweep("cutoff", 200.0, 8000.0, 0.0, 4.0, BASS)]
	await _start(song)
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	_key(KEY_R)
	_music.set_playing(true)
	check(await _at_top(), "the section comes round")
	var before: float = await _bright_in(2)
	# Bars 2 and 3: the knob taken, pulled right down and held there.
	check(await _place_is(1, 1), "bar 2")
	_press("knob:0")
	_move("knob:0", Vector2(0.0, 0.35 / Instrument.DRAG_TRAVEL))
	var held: float = await _bright_in(2)
	check(await _place_is(2, 14), "to the end of bar 3")
	_release("knob:0")
	await _frames(2)
	check(
		held < before * 0.5,
		"the hand wins over the lane while it has it: %.4f, %.4f" % [before, held]
	)
	var mine: Array[Section.Change] = KnobTakes.in_order(
		_of(_music.song.sections[0], BASS, "cutoff")
	)
	var info: Dictionary = _music.param_info("cutoff", BASS)
	var old: Callable = func(place: float) -> float: return 200.0 * pow(40.0, place / 64.0)
	var at: Callable = func(place: float) -> float:
		return KnobTakes.value_at(mine, place, DARK, info)
	near(at.call(8.0), old.call(8.0), old.call(8.0) * 0.02, "bar 1 as the lane had it")
	check(at.call(30.0) < old.call(30.0) * 0.4, "bar 2 the hand's: %.0f Hz" % at.call(30.0))
	check(at.call(44.0) < old.call(44.0) * 0.4, "bar 3 the hand's: %.0f Hz" % at.call(44.0))
	near(at.call(52.0), old.call(52.0), old.call(52.0) * 0.05, "bar 4 the lane's again")
	near(at.call(62.0), old.call(62.0), old.call(62.0) * 0.05, "to its end")


func test_with_rec_off_a_turn_is_live_only_and_wins_over_a_lane_while_held() -> void:
	await _start(_bass_song(2))
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	check(not _music.records(BASS), "REC off")
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	await _drag_along("knob:0", 0.3, 8.0)
	check(_music.song.is_plain(), "nothing written: still a plain loop")
	check(_music.get_param("cutoff", BASS) > DARK * 2.0, "the knob turned, as it always was")
	# A lane holding the cutoff dark over the whole loop; the hand opens it.
	_music.set_param("cutoff", DARK, BASS)
	_music.set_changes(0, [Section.set_at("cutoff", 150.0, 0.0, BASS)])
	check(await _at_top(), "round again")
	var lane: float = await _bright_in(0)
	check(await _place_is(1, 1), "bar 2")
	_press("knob:0")
	_move("knob:0", Vector2(0.0, -0.45 / Instrument.DRAG_TRAVEL))
	var hand: float = await _bright_in(1)
	_release("knob:0")
	check(hand > lane * 3.0, "the hand heard over the lane: %.4f, %.4f" % [lane, hand])
	var changes: Array[Section.Change] = _music.song.sections[0].changes
	eq(changes.size(), 1, "nothing recorded")
	if changes.size() == 1:
		eq([changes[0].param, changes[0].to], ["cutoff", 150.0], "the lane as it was")
	check(await _at_top(), "round again")
	var after: float = await _bright_in(1)
	check(after < hand * 0.5, "let go of, the lane is heard again: %.4f" % after)


func test_the_recording_is_a_lane_on_arrange_that_clear_takes_away() -> void:
	await _start(_bass_song(2))
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	_key(KEY_R)
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	await _drag_along("knob:0", 0.45, 24.0)
	var written: int = _of(_music.song.sections[0], BASS, "cutoff").size()
	check(written > 0, "recorded: %d changes" % written)
	_music.set_playing(false)
	var laptop: StudioLaptop = _studio.laptop
	await _sit(laptop)
	_key(KEY_A)
	_main.rig.snap()
	await _frames(3)
	var knobs: ArrangeKnobs = laptop.arrange.knobs
	eq(knobs.open.get(BASS, ""), "cutoff", "the bass's lane opens by itself on its cutoff")
	var pieces: Array[KnobLanes.Piece] = knobs.pieces(BASS)
	check(not pieces.is_empty(), "the recording drawn as its line: %d pieces" % pieces.size())
	_click("knob:%d" % BASS)
	eq(laptop.arrange.layout.choosing, BASS, "its knobs in place of the tools")
	_click("clear_lane")
	eq(_of(_music.song.sections[0], BASS, "cutoff").size(), 0, "CLEAR takes the recording away")
	eq(knobs.pieces(BASS).size(), 0, "and its line")


func test_a_drum_machine_s_voice_knob_records_on_its_rec() -> void:
	var song: Song = Song.new()
	song.tempo = TEMPO
	for beat: int in 4:
		song.tracks[KICK].put(Note.new(beat * Song.STEPS_PER_BEAT))
	await _start(song)
	var drums: DrumMachine = _studio.drums
	await _sit(drums)
	_key(KEY_R)
	check(_music.records(KICK), "the drum machine's REC arms its drums")
	var decay: ParamDial = drums.knobs.dial(KICK, 3) as ParamDial
	eq(decay.name, "decay", "its fourth knob is the kick's decay")
	var own: float = _music.get_param("decay", KICK)
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	# The wheel, a notch a frame or so over a beat: the hand rests on it.
	_hover("knob:3")
	for notch: int in 8:
		_wheel("knob:3", -1)
		await _frames(2)
	check(_music.knob_value("decay", KICK) < own, "turned down")
	eq(decay.moving(), GearKnob.RECORDED, "recording while the hand is on it")
	check(_pointed_says("RECORDING"), "and the line says so: %s" % _pointed_line())
	check(await _until_let_go(KICK, "decay"), "let go of a moment after the wheel stops")
	eq(_music.get_param("decay", KICK), own, "the song keeps its own decay")
	check(not _of(_music.song.sections[0], KICK, "decay").is_empty(), "the kick's decay written")


func test_the_shape_page_s_knobs_record_too() -> void:
	await _start(_bass_song(2))
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	_key(KEY_R)
	_key(KEY_I)
	synth.stand.settle()
	_main.rig.snap()
	await _frames(3)
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	var own: float = _music.get_param("resonance", BASS)
	await _drag_along("param:resonance", 0.4, 12.0)
	eq(_music.get_param("resonance", BASS), own, "the song keeps its own resonance")
	var mine: Array[Section.Change] = _of(_music.song.sections[0], BASS, "resonance")
	check(not mine.is_empty(), "SHAPE's RESONANCE recorded: %s" % [mine])


func test_the_master_s_knobs_record_on_its_own_rec() -> void:
	await _start(_bass_song(2))
	var master: MasterBox = _studio.master
	await _sit(master)
	check(master.part(MasterBox.REC_ID) != null, "the master has a REC")
	_click(MasterBox.REC_ID)
	check(master.is_recording(), "and it arms the master's knobs")
	check(not _music.records(BASS), "only those")
	var own: float = _music.get_param("reverb_level")
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	await _drag_along("reverb_level", 0.3, 12.0)
	eq(_music.get_param("reverb_level"), own, "the song keeps its own")
	check(not _of(_music.song.sections[0], -1, "reverb_level").is_empty(), "REVERB LEVEL written")
	_key(KEY_R)
	check(not master.is_recording(), "R takes it off")


func test_the_god_mode_panel_switches_it_and_says_what_moves() -> void:
	await _start(_bass_song(2))
	var god: GodMode = _main.god
	check(god.value(&"studio.rec.knobs"), "REC records knobs, to begin with")
	check(god.says(&"studio.rec.moved").contains("nothing"), god.says(&"studio.rec.moved"))
	god.set_value(&"studio.rec.knobs", false)
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	_key(KEY_R)
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	await _drag_along("knob:0", 0.3, 6.0)
	check(_music.song.is_plain(), "switched off, REC records notes only")
	check(_music.get_param("cutoff", BASS) > DARK, "and the knob turns as with REC off")
	god.set_value(&"studio.rec.knobs", true)
	check(SongPlayer.records_knobs, "back on")
	await _drag_along("knob:0", 0.2, 6.0)
	check(not _music.song.is_plain(), "and recorded again")
	check(god.says(&"studio.rec.moved").contains("bass cutoff"), god.says(&"studio.rec.moved"))
	god.set_value(&"master.rec", true)
	check(_music.records(SongPlayer.GLOBAL), "the master's REC from the panel")
	god.set_value(&"master.rec", false)


## What it costs a frame and as a hand lets go (written beside the songs,
## `costs.txt`): every knob of the studio asking where it is heard and
## whether it moves (against what a knob asked before, the song's value),
## with nothing moving and with a section of forty changes playing; a take
## of eight bars written into a section.
func test_what_it_costs() -> void:
	var song: Song = _bass_song(4, false)
	await _start(song)
	await _sit(_studio.synth_1)
	var dials: Array[ParamDial] = []
	for gear: Instrument in [_studio.synth_1, _studio.synth_2, _studio.synth_3, _studio.drums]:
		for slot: int in 8:
			var knob: GearKnob = gear.part("knob:%d" % slot) as GearKnob
			if knob != null and knob.dial is ParamDial:
				dials.append(knob.dial)
	dials.append_array(_studio.master.dials.values())
	_music.set_playing(true)
	check(await _at_top(), "the section plays")
	var before: float = await _knobs_look(dials, true)
	var still: float = await _knobs_look(dials, false)
	var moves: Array[Section.Change] = []
	for index: int in 40:
		var from: float = 200.0 + index * 40.0
		moves.append(Section.sweep("cutoff", from, from + 40.0, index * 0.1, 0.1, BASS))
	_music.set_changes(0, moves)
	var first: Array[float] = []
	for frame: int in 30:
		await get_tree().process_frame
		var began: int = Time.get_ticks_usec()
		_music.moving_knobs(BASS)
		first.append(Time.get_ticks_usec() - began)
	first.sort()
	var moving: float = await _knobs_look(dials, false)
	# A hand's eight bars: a place every quarter step, wobbling.
	var points: Array[Vector2] = []
	var info: Dictionary = _music.param_info("cutoff", BASS)
	for slot: int in 128 * KnobTakes.SLOTS_PER_STEP:
		var place: float = slot / float(KnobTakes.SLOTS_PER_STEP)
		var along: float = 0.5 + 0.3 * sin(place / 7.0) + 0.04 * sin(place * 0.9)
		points.append(Vector2(place, Param.value(info, along)))
	var others: Array[Section.Change] = []
	for index: int in 20:
		others.append(Section.set_at("level", 0.5, index * 0.25, 9))
	var takes: Array[float] = []
	var written: Array[Section.Change] = []
	for round: int in 5:
		var began: int = Time.get_ticks_usec()
		written = KnobTakes.written(others, points, BASS, "cutoff", info, DARK, 128, 64)
		takes.append(Time.get_ticks_usec() - began)
	takes.sort()
	var lines: PackedStringArray = [
		"%d knobs (medians of 30 frames):" % dials.size(),
		"  as a knob read itself before (the song's value): %.0f us a frame" % before,
		"  where it is heard and whether it moves, nothing moving: %.0f us" % still,
		"  the same, a section of 40 changes of a knob playing: %.0f us" % moving,
		"  of which working that section's changes out once a frame: %.0f us" % first[15],
		(
			"a take of eight bars, %d places, written into a section of 20: %.0f us, %d changes"
			% [points.size(), takes[2], written.size()]
		),
	]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var file: FileAccess = FileAccess.open(SAVES + "costs.txt", FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	check(dials.size() > 30, "%d knobs" % dials.size())
	check(moving < 5000.0, lines[3])
	check(takes[2] < 200000.0 and written.size() <= 64, lines[5])


## The median, over 30 frames, of every knob asking what it shows: as the
## package does (`old` false: where it is heard, whether it moves), or as a
## knob read the song's value before it.
func _knobs_look(dials: Array[ParamDial], old: bool) -> float:
	var frames: Array[float] = []
	for frame: int in 30:
		await get_tree().process_frame
		var began: int = Time.get_ticks_usec()
		for dial: ParamDial in dials:
			if old:
				Param.position(
					_music.param_info(dial.name, dial.track),
					_music.get_param(dial.name, dial.track)
				)
			else:
				dial.position()
				dial.moving()
		frames.append(Time.get_ticks_usec() - began)
	frames.sort()
	return frames[15]


## For the user's ears (`tools/render.sh --song`) and the clip: an acid line
## on SYNTH 1 over a kick and hats, a section of four bars, as it is and with
## its cutoff turned by hand over them with REC on (the turn driven by the
## song's place: up, down and up again, never the same speed).
func test_an_acid_line_with_and_without_its_cutoff_turned_written_for_the_renderer() -> void:
	var song: Song = _acid_song()
	await _start(song)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var plain: String = SAVES + "acid-loop-1-as-it-is.json"
	eq(_music.save_song(plain), plain, "as it is")
	var synth: SynthKeyboard = _studio.synth_1
	await _sit(synth)
	_key(KEY_R)
	_music.set_playing(true)
	check(await _at_top(), "the loop comes round")
	await _drag_shape("knob:0", 64.0, _acid_turn)
	_music.set_playing(false)
	var mine: Array[Section.Change] = _of(_music.song.sections[0], BASS, "cutoff")
	check(mine.size() > 4, "the hand's turn written: %d changes" % mine.size())
	var turned: String = SAVES + "acid-loop-2-with-its-cutoff-turned-by-hand.json"
	eq(_music.save_song(turned), turned, "and with the cutoff turned")


# --- the songs ---


## Four bars at 128: a kick on the beat, closed hats off it, and a sixteenth
## acid line on the bass (the Acid line sound) over a bar, its cutoff low.
func _acid_song() -> Song:
	var song: Song = Song.new()
	song.name = "Acid loop"
	song.tempo = 128.0
	song.sections[0].name = "GROOVE"
	song.sections[0].bars = 4
	# Four times round, for the renderer, which plays a song of sections
	# once through.
	song.arrangement = PackedInt32Array([0, 0, 0, 0])
	var acid: Patch = Patch.load_file("res://patches/synth/acid-line.json")
	if acid != null:
		song.tracks[BASS].params.merge(acid.params, true)
		song.tracks[BASS].patch = acid.name
	song.tracks[BASS].params["cutoff"] = 320.0
	song.tracks[BASS].params["resonance"] = 0.75
	var line: Array[int] = [45, 45, 57, 45, 48, 45, 55, 57, 45, 45, 52, 45, 43, 45, 57, 50]
	var accents: Array[int] = [2, 6, 10, 14]
	for step: int in line.size():
		var velocity: int = 120 if step in accents else 90
		song.tracks[BASS].put(Note.new(step, line[step], velocity, 1))
	song.tracks[BASS].length = Song.STEPS_PER_BAR
	for beat: int in 4:
		song.tracks[KICK].put(Note.new(beat * Song.STEPS_PER_BEAT))
		song.tracks[3].put(Note.new(beat * Song.STEPS_PER_BEAT + 2, Note.DRUM_PITCH, 80))
	for track: Track in song.tracks:
		if track.length < Song.STEPS_PER_BAR:
			track.length = Song.STEPS_PER_BAR
	return song


## How far the hand has turned the acid's cutoff knob from where it was,
## along its travel, `along` of the way through the eight bars: opening,
## closing back, then wide.
static func _acid_turn(along: float) -> float:
	var swell: float = sin(along * PI * 1.5)
	return 0.3 * swell * swell + 0.25 * along * along


# --- helpers ---


func _start(song: Song) -> void:
	var party: Song = Song.new()
	party.name = "Party"
	Music.load_song(party)
	Music.set_playing(false)
	Music.recording = false
	Music.armed.clear()
	SongPlayer.records_knobs = true
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.armed.clear()
	await get_tree().process_frame
	await get_tree().physics_frame
	_music.load_song(song)
	_music.set_playing(false)
	var bus: int = AudioServer.get_bus_index(StudioSound.STUDIO_BUS)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, _capture)
	tree_exiting.connect(_stop_capturing, CONNECT_ONE_SHOT)


func _stop_capturing() -> void:
	var bus: int = AudioServer.get_bus_index(StudioSound.STUDIO_BUS)
	for index: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, index) == _capture:
			AudioServer.remove_bus_effect(bus, index)


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## The changes of a section on one knob.
static func _of(here: Section, track: int, param: String) -> Array[Section.Change]:
	var found: Array[Section.Change] = []
	for change: Section.Change in here.changes:
		if change.track == track and change.param == param:
			found.append(change)
	return found


## Waits until the song is heard at the top of its section (its first step
## or two).
func _at_top() -> bool:
	return await _place_is(0, 0)


## Waits until the song is heard on step `into` (or the one after) of bar
## `bar` of its section.
func _place_is(bar: int, into: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(PLACE_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var place: int = _music.section_step - bar * Song.STEPS_PER_BAR
		if _music.frames_heard > 0 and place >= into and place <= into + 2:
			return true
	return false


## Drags a knob up by `travel` of its travel, evenly over `steps` steps of
## the song, from where it is heard now: driven by the song's place, so that
## a slow frame turns it as far as a quick one.
func _drag_along(id: String, travel: float, steps: float) -> void:
	await _drag_shape(id, steps, func(along: float) -> float: return travel * along)


## Drags a knob over `steps` steps of the song, `shape` saying how far from
## where it started (along its travel) it is turned `along` of the way. The
## pointer goes up from where it was pressed, each move by what it adds
## (the panel's knobs turn by how far a move goes, SHAPE's by how far the
## pointer is from where it went down).
func _drag_shape(id: String, steps: float, shape: Callable) -> void:
	var from: Vector2 = _gear.point_of(id)
	_press(id)
	var turned: float = 0.0
	var gone: float = 0.0
	var last: float = _music.section_place()
	var length: float = _music.song.sections[_music.song.section].steps()
	var seconds: float = steps / Song.STEPS_PER_BEAT * 60.0 / _music.song.tempo + 8.0
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while gone < steps and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var now: float = _music.section_place()
		var moved: float = now - last
		if moved < -1.0:
			moved += length
		gone += maxf(moved, 0.0)
		last = now
		var wanted: float = shape.call(clampf(gone / steps, 0.0, 1.0))
		if not is_equal_approx(wanted, turned):
			var by: Vector2 = Vector2(0.0, -(wanted - turned) / Instrument.DRAG_TRAVEL)
			var motion: InputEventMouseMotion = InputEventMouseMotion.new()
			motion.position = from + Vector2(0.0, -wanted / Instrument.DRAG_TRAVEL)
			motion.global_position = motion.position
			motion.relative = by
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(motion, true)
			turned = wanted
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = from + Vector2(0.0, -turned / Instrument.DRAG_TRAVEL)
	up.global_position = up.position
	get_viewport().push_input(up, true)
	await _frames(2)


## How bright the studio's sound is over bar `bar` of the section, in its
## middle (steps 3 to 13), the next time it is heard there.
func _bright_in(bar: int) -> float:
	if not await _place_is(bar, 3):
		return 0.0
	_capture.clear_buffer()
	var heard: PackedVector2Array = PackedVector2Array()
	while true:
		await get_tree().process_frame
		var frames: PackedVector2Array = _capture.get_buffer(_capture.get_frames_available())
		var into: int = _music.section_step - bar * Song.STEPS_PER_BAR
		if into < 0 or into > 13:
			break
		heard.append_array(frames)
	return _brightness(heard)


## Whether the line naming the part under the pointer, with the pointer
## brought onto it, says `words`.
func _until_pointed(part: GearKnob, words: String) -> bool:
	_hover(part.id)
	var deadline: int = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		if _pointed_says(words):
			return true
		await get_tree().process_frame
	return _pointed_says(words)


## Waits until no hand has a knob.
func _until_let_go(track: int, param: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if _music.knob_state(param, track) != GearKnob.RECORDED:
			return true
	return false


## How bright a stretch of sound is: how much of it is change from one
## sample to the next, against how much there is.
static func _brightness(frames: PackedVector2Array) -> float:
	var edges: float = 0.0
	var all: float = 0.0
	for index: int in range(1, frames.size()):
		var change: float = frames[index].x - frames[index - 1].x
		edges += change * change
		all += frames[index].x * frames[index].x
	return edges / maxf(all, 0.0000001)
