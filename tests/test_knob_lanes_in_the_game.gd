extends GearCase
## Iteration 14, package B, in the game: lanes of knobs on the studio
## laptop's ARRANGE page, worked with real clicks and drags on its parts
## found by id (`auto:8:3@0.9` is the bass's lane on bar 4, nine tenths up).
## A line drawn on the bass's cutoff over a section is written, saved,
## loaded and heard (the bass brighter bar by bar, off the studio's bus);
## the master's reverb lane the same (its tail growing); the chooser, the
## wheel's bend, a lane opening by itself, room for lanes; and the lanes
## following a knob turned and a starting point pressed on the master
## (package A's gotcha, closed).

const CROWD_SEED: int = 3
## A bar is a second: four bars are heard in four.
const TEMPO: float = 240.0
const BARS: int = 4
const BASS: int = 9
const KEYS: int = 10
## Where the songs are written, for `tools/render.sh --song`.
const SAVES: String = "res://.shots/tests/knob_lanes/"

var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop


## A section of four bars: the bass holding a low A, bright (a saw, no
## envelope on its filter), every bar.
func _bass_song() -> Song:
	var song: Song = Song.new()
	song.name = "Bass build"
	song.tempo = TEMPO
	song.sections[0].name = "BUILD"
	song.sections[0].bars = BARS
	var bass: Track = song.tracks[BASS]
	for param: String in ["filter_env", "osc2_level", "resonance", "duck"]:
		bass.params[param] = 0.0
	bass.params["osc1_shape"] = 2.0
	bass.params["sustain"] = 1.0
	bass.params["release"] = 0.02
	bass.params["cutoff"] = 300.0
	bass.params["level"] = 0.7
	bass.put(Note.new(0, 45, 110, Song.STEPS_PER_BAR))
	return song


## The same, with a short chord on the keys every bar, sent all to a long
## reverb, and nothing else.
func _keys_song() -> Song:
	var song: Song = Song.new()
	song.name = "Room grows"
	song.tempo = TEMPO
	song.sections[0].name = "BREAK"
	song.sections[0].bars = BARS
	song.params["reverb_time"] = 3.0
	song.params["reverb_damp"] = 0.2
	var keys: Track = song.tracks[KEYS]
	keys.params["reverb"] = 1.0
	keys.params["decay"] = 0.12
	keys.params["sustain"] = 0.0
	keys.params["release"] = 0.05
	for pitch: int in [60, 64, 67]:
		keys.put(Note.new(0, pitch, 110, 1))
	return song


func test_a_line_on_the_bass_s_cutoff_is_drawn_saved_loaded_and_heard() -> void:
	await _start(_bass_song())
	await _arrange()
	var knobs: ArrangeKnobs = _laptop.arrange.knobs
	check(_laptop.part("open:%d" % BASS) != null, "the bass's row has its knob")
	_click("open:%d" % BASS)
	eq(knobs.open.get(BASS, ""), "cutoff", "a synth's lane opens on its cutoff")
	eq(_laptop.arrange.layout.choosing, BASS, "and its knobs show in place of the tools")
	check(_in_picture(_laptop.part("auto:%d:3" % BASS).touch_point()), "its lane is in the picture")
	# A line from near the foot on bar 1 to near the top at the end of bar 4.
	_press("auto:%d:0@0.05" % BASS)
	_move("auto:%d:1@0.4" % BASS)
	_move("auto:%d:3@0.97" % BASS)
	check(knobs.drawing_says().begins_with("BASS CUTOFF:"), "the line says what it draws")
	_release("auto:%d:3@0.97" % BASS)
	var build: Section = _music.song.sections[0]
	var mine: Array = build.changes.filter(
		func(c: Section.Change) -> bool: return c.track == BASS and c.param == "cutoff"
	)
	eq(mine.size(), 1, "one change: a sweep to the section's end")
	if mine.size() != 1:
		return
	var sweep: Section.Change = mine[0]
	eq([sweep.bar, sweep.bars], [0.0, 4.0], "over the four bars")
	check(sweep.from < 70.0 and sweep.to > 12000.0, "dark to bright (%s)" % sweep)
	eq(knobs.pieces(BASS).size(), 1, "drawn as one line")
	# Saved and loaded, it is the same.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var path: String = SAVES + "bass-build-with-a-cutoff-lane.json"
	eq(_music.save_song(path), path, "saved")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.sections[0].changes.size() == 1, "read back")
	if loaded == null:
		return
	var back: Section.Change = loaded.sections[0].changes[0]
	check(
		(
			back.track == BASS
			and back.param == "cutoff"
			and [back.bar, back.bars] == [sweep.bar, sweep.bars]
			and is_equal_approx(back.from, sweep.from)
			and is_equal_approx(back.to, sweep.to)
		),
		"the same sweep (%s)" % back
	)
	_music.load_song(loaded)
	_music.set_playing(false)
	await _frames(2)
	eq(knobs.pieces(BASS).size(), 1, "and drawn again")
	# Heard: the bass brighter bar by bar.
	var bright: PackedFloat32Array = await _heard_by_bar(_brightness)
	_note("bass brightness by bar", bright)
	check(
		bright[1] > bright[0] and bright[2] > bright[1] and bright[3] > bright[2],
		"brighter every bar: %s" % bright
	)
	check(bright[3] > bright[0] * 4.0, "much brighter by the end: %s" % bright)


func test_the_master_s_reverb_lane_grows_the_room() -> void:
	await _start(_keys_song())
	await _arrange()
	var knobs: ArrangeKnobs = _laptop.arrange.knobs
	_click("open:%d" % KnobLanes.MASTER)
	eq(knobs.open.get(KnobLanes.MASTER, ""), "echo_feedback", "the master's opens on its echo")
	_click("pick:3")
	eq(knobs.open[KnobLanes.MASTER], "reverb_level", "the chooser puts it on the reverb's level")
	eq(knobs.title(KnobLanes.MASTER), "MASTER REVERB LEVEL", "and says so")
	_press("auto:%d:0@0.0" % KnobLanes.MASTER)
	_move("auto:%d:3@1.0" % KnobLanes.MASTER)
	_release("auto:%d:3@1.0" % KnobLanes.MASTER)
	var changes: Array[Section.Change] = _music.song.sections[0].changes
	eq(changes.size(), 1, "one change")
	if changes.size() != 1:
		return
	eq(
		[changes[0].track, changes[0].param, changes[0].from, changes[0].to, changes[0].bars],
		[-1, "reverb_level", 0.0, 1.0, 4.0],
		"the master's reverb from nothing to all over the four bars"
	)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var path: String = SAVES + "room-grows-with-a-reverb-lane.json"
	eq(_music.save_song(path), path, "saved")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.sections[0].changes[0].same_as(changes[0]), "and read back")
	_music.load_song(loaded)
	_music.set_playing(false)
	await _frames(2)
	# Heard: the tail after each chord, in the second half of every bar.
	var tails: PackedFloat32Array = await _heard_by_bar(_tail)
	_note("reverb tail by bar", tails)
	check(tails[3] > tails[0] * 4.0 and tails[2] > tails[1], "the room grows: %s" % tails)


func test_the_chooser_the_wheel_and_lanes_that_open_by_themselves() -> void:
	var song: Song = _bass_song()
	song.add_section("DROP", BARS, 0)
	song.arrangement = PackedInt32Array([0, 1])
	song.sections[1].changes = [Section.set_at("level", 0.3, 2.0, BASS)]
	await _start(song)
	await _arrange()
	var knobs: ArrangeKnobs = _laptop.arrange.knobs
	check(knobs.open.is_empty(), "no lane while the build moves no knob")
	_click("block:1")
	await _frames(2)
	eq(knobs.open.get(BASS, ""), "level", "the drop moves the bass's level: its lane opens on it")
	var held: Array[KnobLanes.Piece] = knobs.pieces(BASS)
	eq(held.size(), 1, "held from bar 3")
	if held.size() == 1:
		eq([held[0].start, held[0].end, held[0].to], [2.0, 4.0, 0.3], "to the drop's end")
	# The name opens the chooser; the wheel there steps the knob.
	_click("knob:%d" % BASS)
	eq(_laptop.arrange.layout.choosing, BASS, "a tap on the lane's name brings its knobs")
	_wheel("knob:%d" % BASS, 1)
	eq(knobs.open[BASS], "cutoff", "the wheel steps to the next knob")
	# A line, bent with the wheel.
	_press("auto:%d:0@0.2" % BASS)
	_move("auto:%d:3@0.9" % BASS)
	_release("auto:%d:3@0.9" % BASS)
	_wheel("auto:%d:1" % BASS, 2)
	var bent: Array[KnobLanes.Piece] = knobs.pieces(BASS)
	check(bent.size() == 1 and absf(bent[0].bend - 0.5) < 0.01, "two notches bend it: %s" % [bent])
	var cutoffs: Array = _music.song.sections[1].changes.filter(
		func(c: Section.Change) -> bool: return c.param == "cutoff"
	)
	eq(cutoffs.size(), KnobLanes.BEND_PIECES, "written as sweeps along its curve")
	# A tap at the song's own clears a bar; CLEAR the lane; HIDE closes it.
	_click("pick:0")
	eq(knobs.open[BASS], "level", "back on the level")
	eq(knobs.pieces(BASS).size(), 1, "its hold still there")
	_click("clear_lane")
	eq(knobs.pieces(BASS).size(), 0, "CLEAR takes it away")
	eq(_music.song.sections[1].changes.size(), KnobLanes.BEND_PIECES, "the cutoff's line stays")
	_click("hide_lane")
	check(not knobs.open.has(BASS), "HIDE closes the lane")
	eq(_laptop.arrange.layout.choosing, ArrangeLayout.NONE, "and the chooser")
	check(_laptop.part("new").is_visible_in_tree(), "the tools are back")


func test_lanes_go_back_to_where_the_song_has_the_knob() -> void:
	await _start(_bass_song())
	await _arrange()
	# The FILTER lane opening over the section, drawn before the master is
	# given a starting point (package A's gotcha).
	_press("fx:%d:0" % SectionLanes.FILTER)
	_move("fx:%d:3" % SectionLanes.FILTER)
	_release("fx:%d:3" % SectionLanes.FILTER)
	# The bass's cutoff over bar 2 only: it lets go at bar 3.
	_click("open:%d" % BASS)
	_press("auto:%d:1@0.9" % BASS)
	_release("auto:%d:1@0.9" % BASS)
	var build: Section = _music.song.sections[0]
	var filter: Section.Change = _of(build, -1, "cutoff")[0]
	eq(filter.to, 18000.0, "the filter opens to the song's own")
	_studio.master.start(SongShapes.LOFI)
	near(_music.get_param("cutoff"), 6500.0, 0.01, "LO-FI's master filter")
	eq(filter.to, 6500.0, "the lane opens to it now")
	var spans: Array[SectionLanes.Span] = _laptop.arrange.spans()
	eq(spans.size(), 1, "still one stretch on the page")
	if spans.size() == 1:
		eq([spans[0].shape, spans[0].end], [SectionLanes.UP, 4.0], "OPENS, over the four bars")
	var bass: Array = _of(build, BASS, "cutoff")
	eq(bass.size(), 2, "the bass's hold and its letting go")
	if bass.size() == 2:
		eq(bass[1].to, 300.0, "to where the bass's cutoff is")
		# A knob turned on the bass, as its keyboard's would.
		_music.set_param("cutoff", 900.0, BASS)
		eq(bass[1].to, 900.0, "it lets go to where the knob is now")
		var drawn: float = Param.value(_music.param_info("cutoff", BASS), 0.9)
		near(bass[0].to, drawn, drawn * 0.01, "its line kept")


## For the user's ears (`tools/render.sh --song`): the shipped house loop as
## an eight-bar BUILD and an eight-bar DROP, as it is and with the bass's
## cutoff drawn opening over the build, bent to come in late.
func test_the_house_loop_s_build_written_for_the_renderer() -> void:
	var song: Song = Song.load_file("res://songs/house.json")
	song.sections[0].name = "BUILD"
	song.sections[0].bars = 8
	song.add_section("DROP", 8, 0)
	song.arrangement = PackedInt32Array([0, 1])
	await _start(song)
	await _arrange()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var plain: String = SAVES + "house-build-and-drop-1-without-a-lane.json"
	eq(_music.save_song(plain), plain, "as it is")
	_click("open:%d" % BASS)
	_press("auto:%d:0@0.04" % BASS)
	_move("auto:%d:7@0.86" % BASS)
	_release("auto:%d:7@0.86" % BASS)
	_wheel("auto:%d:4" % BASS, 2)
	var drawn: Array[KnobLanes.Piece] = _laptop.arrange.knobs.pieces(BASS)
	check(drawn.size() == 1 and drawn[0].bend > 0.4, "a line over the build, bent: %s" % [drawn])
	var swept: String = SAVES + "house-build-and-drop-2-with-the-bass-cutoff-opening.json"
	eq(_music.save_song(swept), swept, "and with the bass's cutoff opening")
	# Its resonance rising with it: the sweep sings.
	_click("pick:2")
	eq(_laptop.arrange.knobs.open[BASS], "resonance", "the lane on the bass's RESO")
	_press("auto:%d:0@0.15" % BASS)
	_move("auto:%d:7@0.8" % BASS)
	_release("auto:%d:7@0.8" % BASS)
	var sings: String = SAVES + "house-build-and-drop-3-with-the-bass-cutoff-and-resonance.json"
	eq(_music.save_song(sings), sings, "and with its resonance rising too")
	# The keys' instead: the chords coming out of the muffle over the build.
	_click("clear_lane")
	_click("pick:1")
	_click("clear_lane")
	eq(_music.song.sections[0].changes.size(), 0, "both of the bass's lines cleared")
	_click("open:%d" % KEYS)
	eq(_laptop.arrange.knobs.open.get(KEYS, ""), "cutoff", "the keys' cutoff")
	_press("auto:%d:0@0.25" % KEYS)
	_move("auto:%d:7@1.0" % KEYS)
	_release("auto:%d:7@1.0" % KEYS)
	_wheel("auto:%d:4" % KEYS, 1)
	var keys: String = SAVES + "house-build-and-drop-4-with-the-keys-cutoff-opening.json"
	eq(_music.save_song(keys), keys, "and with the keys' cutoff opening")
	eq(_music.song.sections[0].changes.size(), KnobLanes.BEND_PIECES, "the keys' line alone")


func test_there_is_room_for_as_many_lanes_as_fit() -> void:
	var song: Song = _bass_song()
	for track: int in 11:
		song.tracks[track].put(Note.new(4, 60 if track >= BASS else Note.DRUM_PITCH))
	await _start(song)
	await _arrange()
	var knobs: ArrangeKnobs = _laptop.arrange.knobs
	for track: int in [0, 3, BASS]:
		_click("open:%d" % track)
		await _frames(1)
	check(_laptop.arrange.layout.fits, "the lanes open fit")
	check(knobs.open.has(BASS), "the last opened is open")
	check(not knobs.open.has(0), "with every track there, the first opened closed for room")
	for track: int in knobs.open:
		var row: Rect2 = _laptop.arrange.layout.knob_rows[track]
		check(row.size.y >= ArrangeLayout.KNOB_LEAST, "%d's lane %.0f pixels" % [track, row.size.y])


# --- helpers ---


func _start(song: Song) -> void:
	var party: Song = Song.new()
	party.name = "Party"
	Music.load_song(party)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_laptop = _studio.laptop
	_gear = _laptop
	await get_tree().process_frame
	await get_tree().physics_frame
	_music.load_song(song)
	_music.set_playing(false)
	_main.focus(_laptop)
	_main.rig.snap()
	await _frames(3)


## Turn the screen to ARRANGE, the camera at once where it leans in to.
func _arrange() -> void:
	_key(KEY_A)
	_main.rig.snap()
	await _frames(3)


## What was measured, written beside the songs for the record.
func _note(what: String, values: PackedFloat32Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var file: FileAccess = FileAccess.open(SAVES + "heard.txt", FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(SAVES + "heard.txt", FileAccess.WRITE)
	file.seek_end()
	file.store_line("%s: %s" % [what, values])


## The changes of a section on one knob.
static func _of(here: Section, track: int, param: String) -> Array:
	return here.changes.filter(
		func(c: Section.Change) -> bool: return c.track == track and c.param == param
	)


## Plays the song from its top and listens to the studio's bus through its
## four bars, giving `measure` each bar's sound (the middle of the bar, away
## from where what is heard and what is captured might disagree), and
## returns what it says of each.
func _heard_by_bar(measure: Callable) -> PackedFloat32Array:
	var bus: int = AudioServer.get_bus_index(StudioSound.STUDIO_BUS)
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, capture)
	var heard: Array[PackedVector2Array] = []
	for bar: int in BARS:
		heard.append(PackedVector2Array())
	_music.set_playing(true)
	var deadline: int = Time.get_ticks_msec() + (BARS + 4) * 1000
	var started: bool = false
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var frames: PackedVector2Array = capture.get_buffer(capture.get_frames_available())
		var bar: int = _music.section_bar
		var into: int = _music.section_step % Song.STEPS_PER_BAR
		started = started or (_music.frames_heard > 0 and _music.playing and bar == 0)
		if not started or _music.entry != 0:
			continue
		if into >= 3 and into <= 13:
			heard[bar].append_array(frames)
		if bar == BARS - 1 and into > 13:
			break
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	_music.set_playing(false)
	var found: PackedFloat32Array = PackedFloat32Array()
	for bar: int in BARS:
		found.append(measure.call(heard[bar]))
	return found


## How bright a stretch of sound is: how much of it is change from one
## sample to the next, against how much there is (a low-passed bass is
## nearly all slow swing, an open one has its harmonics' edges).
static func _brightness(frames: PackedVector2Array) -> float:
	var edges: float = 0.0
	var all: float = 0.0
	for index: int in range(1, frames.size()):
		var change: float = frames[index].x - frames[index - 1].x
		edges += change * change
		all += frames[index].x * frames[index].x
	return edges / maxf(all, 0.0000001)


## How loud the room is after each chord: the loudness of the second half of
## a stretch heard (the chord is a short one, gone by then).
static func _tail(frames: PackedVector2Array) -> float:
	var all: float = 0.0
	var half: int = frames.size() / 2
	for index: int in range(half, frames.size()):
		all += frames[index].length_squared()
	return sqrt(all / maxf(frames.size() - half, 1.0))
