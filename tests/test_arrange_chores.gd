extends GearCase
## Iteration 14, package C, in the game: arranging without the chores, on
## the studio laptop's ARRANGE page with real clicks on its parts found by
## id. A track only on a section's first bar, or its last of every four
## (`only:T`, then the chooser's `where:N` and `every:N`); the kick muted on
## one beat and the whole song silent on another (`beats`, then
## `mute:T:B@b` and `column:B@b`, the beat under the pointer); a riser drawn
## along its lane (`fx:5:B`). Each saved, read back, loaded and heard: the
## engine's levels bar by bar or beat by beat, the riser off the studio's
## bus. And the house loop's build written for the renderer, without and
## with the riser and the beat of silence.

const CROWD_SEED: int = 3
## A bar is a second at 240: bars are heard bar by bar in seconds. Beats are
## heard at 120, half a second each.
const FAST: float = 240.0
const SLOW: float = 120.0
const KICK: int = 0
const SNARE: int = 1
const CYMBAL: int = 7
const BASS: int = 9
const BEATS: int = Section.BEATS_PER_BAR
## Where the songs are written, for `tools/render.sh --song`.
const SAVES: String = "res://.shots/tests/chores/"


## What `_loudest_by` heard of each track asked for, a number for each bar
## (or beat), by two measures.
class Heard:
	## The loudest of the frames read on a place in it: what it plays, its
	## hits and their tails. On long frames that holds a moment of what the
	## bar before left over the line too, so it says only what plays.
	var played: Array[PackedFloat32Array] = []
	## The loudest of only the frames whose levels are all of it (the place
	## two before the one read inside it too, past its first step), or -1
	## where no frame was: what is quiet.
	var alone: Array[PackedFloat32Array] = []


var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop


## Eight bars of one section, the cymbal on each bar's downbeat and the
## snare on each bar's last beat (a one-bar loop), at 240.
func _crash_song() -> Song:
	var song: Song = Song.new()
	song.name = "Crash and fill"
	song.tempo = FAST
	song.sections[0].name = "DROP"
	song.sections[0].bars = 8
	song.tracks[CYMBAL].put(Note.new(0, Note.DRUM_PITCH, 120))
	song.tracks[SNARE].put(Note.new(12, Note.DRUM_PITCH, 120))
	return song


## Two bars of the kick on every beat, short and dry, at 120.
func _kick_song() -> Song:
	var song: Song = Song.new()
	song.name = "Kick"
	song.tempo = SLOW
	song.sections[0].name = "BUILD"
	song.sections[0].bars = 2
	song.tracks[KICK].params["decay"] = 0.25
	song.tracks[KICK].params["reverb"] = 0.3
	song.params["reverb_level"] = 0.8
	for step: int in range(0, Song.STEPS_PER_BAR, Song.STEPS_PER_BEAT):
		song.tracks[KICK].put(Note.new(step, Note.DRUM_PITCH, 120))
	return song


## Four bars with nothing in them, at 240: only the riser will be heard.
func _empty_song() -> Song:
	var song: Song = Song.new()
	song.name = "Riser"
	song.tempo = FAST
	song.sections[0].name = "BUILD"
	song.sections[0].bars = 4
	return song


func test_a_crash_only_on_the_first_bar_and_a_fill_on_the_last_of_every_four() -> void:
	await _start(_crash_song())
	await _arrange()
	var page: ArrangePage = _laptop.arrange
	_click("only:%d" % CYMBAL)
	eq(page.layout.ruling, CYMBAL, "the button at the cymbal's name brings its bars")
	check(_laptop.part("where:1").is_visible_in_tree(), "FIRST BAR in place of the tools")
	_click("where:1")
	var drop: Section = _music.song.sections[0]
	eq(drop.only.get(CYMBAL, Vector2i.ZERO), Vector2i(Section.FIRST, 0), "the first bar only")
	eq(drop.heard_mutes(CYMBAL), 0b11111110, "the other seven kept quiet")
	eq(drop.mutes[CYMBAL], 0, "with no mute of its own")
	_click("only:%d" % SNARE)
	eq(page.layout.ruling, SNARE, "the snare's now")
	_click("where:2")
	_click("every:4")
	eq(drop.only.get(SNARE, Vector2i.ZERO), Vector2i(Section.LAST, 4), "the last of every four")
	eq(drop.heard_mutes(SNARE), 0b01110111, "bars 4 and 8")
	_click(ArrangeMutes.DONE_ID)
	check(_laptop.part("new").is_visible_in_tree(), "DONE: the tools are back")
	# Said once: made sixteen bars long, it holds for them.
	_click("long:8")
	eq(drop.bars, 16, "sixteen bars")
	eq(drop.heard_mutes(CYMBAL), 0xFFFE, "the crash still only on the first")
	eq(drop.heard_mutes(SNARE), 0x7777, "the fill on 4, 8, 12 and 16")
	_click("long:-8")
	# Saved and loaded, it is the same.
	var path: String = _saved("crash-first-fill-last-of-every-four.json")
	var text: String = FileAccess.get_file_as_string(path)
	check(text.contains('"only": {'), "the file says it once")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.warnings.is_empty(), "read back without a word")
	if loaded == null:
		return
	eq(loaded.sections[0].only, drop.only, "the same rules")
	_music.load_song(loaded)
	_music.set_playing(false)
	await _frames(2)
	# Heard: the engine's levels, bar by bar.
	var heard: Heard = await _loudest_by(1, [CYMBAL, SNARE], 8)
	_note("cymbal by bar", heard.played[0])
	_note("snare by bar", heard.played[1])
	check(heard.played[0][0] > 0.05, "the crash on bar 1: %s" % heard.played[0])
	for bar: int in range(1, 8):
		var crash: float = heard.alone[0][bar]
		check(crash >= 0.0 and crash < 0.01, "and on no other (bar %d: %s)" % [bar + 1, crash])
	for bar: int in 8:
		if bar == 3 or bar == 7:
			check(
				heard.played[1][bar] > 0.05, "the snare on bar %d: %s" % [bar + 1, heard.played[1]]
			)
		else:
			var snare: float = heard.alone[1][bar]
			check(snare >= 0.0 and snare < 0.05, "the snare quiet on bar %d: %s" % [bar + 1, snare])
	# A tap on a bar its rule keeps quiet makes the rule plain mutes, and
	# that bar plays.
	_music.set_playing(false)
	await _frames(2)
	_click("mute:%d:4" % CYMBAL)
	var now: Section = _music.song.sections[0]
	check(not now.only.has(CYMBAL), "the rule became mutes")
	eq(now.heard_mutes(CYMBAL), 0b11101110, "and bar 5 plays too")


func test_a_kick_out_for_a_beat_and_a_beat_of_silence() -> void:
	await _start(_kick_song())
	await _arrange()
	var page: ArrangePage = _laptop.arrange
	_click(ArrangeMutes.BEATS_ID)
	check(page.mutes.by_beat, "the corner's switch: taps count beats")
	# The kick out on the third beat of the second bar.
	_click("mute:%d:1@2" % KICK)
	var build: Section = _music.song.sections[0]
	eq(Array(build.muted_beats(KICK)), [6], "beat 7 of the section, from its top 6")
	eq(build.mutes[KICK], 0, "its bar plays")
	# The whole song silent on the last beat, on the bar's number.
	_click("column:1@3")
	eq(Array(build.muted_beats(Section.WHOLE)), [7], "the beat before the next section's one")
	# B back to bars: a tap mutes a bar again.
	_key(KEY_B)
	check(not page.mutes.by_beat, "B: bars again")
	var path: String = _saved("kick-out-for-a-beat-and-a-beat-of-silence.json")
	var text: String = FileAccess.get_file_as_string(path)
	check(text.contains('"beats": {"kick": [6]}'), "the file says the kick's beat")
	check(text.contains('"silent": [7]'), "and the silent one")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.warnings.is_empty(), "read back without a word")
	if loaded == null:
		return
	eq(Array(loaded.sections[0].muted_beats(KICK)), [6], "the kick's")
	eq(Array(loaded.sections[0].muted_beats(Section.WHOLE)), [7], "the silence")
	_music.load_song(loaded)
	_music.set_playing(false)
	await _frames(2)
	# Heard, beat by beat: the kick, and the whole output after the master.
	var heard: Heard = await _loudest_by(BEATS, [KICK, -1], 2)
	var kick: PackedFloat32Array = heard.played[0]
	var output: PackedFloat32Array = heard.played[1]
	_note("kick by beat", kick)
	_note("output by beat", output)
	for beat: int in 8:
		if beat == 6 or beat == 7:
			continue
		check(kick[beat] > 0.02, "the kick on beat %d: %s" % [beat + 1, kick])
	check(kick[6] < kick[5] * 0.1, "out for its beat: %s" % kick)
	check(output[6] > 0.001, "the room still rings there: %s" % output)
	eq(output[7], 0.0, "and on the silent beat, nothing at all: %s" % output)


func test_a_riser_drawn_over_two_bars_rises() -> void:
	await _start(_empty_song())
	await _arrange()
	var riser: int = SectionLanes.RISER
	_press("fx:%d:2" % riser)
	_move("fx:%d:3" % riser)
	_release("fx:%d:3" % riser)
	var spans: Array[SectionLanes.Span] = _laptop.arrange.spans()
	eq(spans.size(), 1, "one stretch")
	if spans.size() == 1:
		eq(
			[spans[0].lane, spans[0].start, spans[0].end, spans[0].shape],
			[riser, 2.0, 4.0, SectionLanes.UP],
			"the riser RISES over bars 3 and 4"
		)
	var changes: Array[Section.Change] = _music.song.sections[0].changes
	eq(changes.size(), 1, "a sweep to the section's end")
	if changes.size() == 1:
		eq(
			[changes[0].param, changes[0].from, changes[0].to, changes[0].bar, changes[0].bars],
			["riser", 0.0, 1.0, 2.0, 2.0],
			"from nothing to all of it"
		)
	var path: String = _saved("riser-over-two-bars.json")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.sections[0].changes.size() == 1, "read back")
	if loaded == null:
		return
	_music.load_song(loaded)
	_music.set_playing(false)
	await _frames(2)
	var heard: Array[PackedVector2Array] = await _heard_by_bar(4)
	var loud: PackedFloat32Array = PackedFloat32Array(heard.map(_rms))
	var bright: PackedFloat32Array = PackedFloat32Array(heard.map(_brightness))
	_note("riser loudness by bar", loud)
	_note("riser brightness by bar", bright)
	check(loud[0] < 0.0001 and loud[1] < 0.0001, "nothing before it: %s" % loud)
	check(loud[2] > 0.002, "heard over its first bar: %s" % loud)
	check(loud[3] > loud[2] * 2.0, "louder over its second: %s" % loud)
	check(bright[3] > bright[2] * 1.5, "and brighter: %s" % bright)


## For the user's ears (`tools/render.sh --song`): the shipped house loop as
## an eight-bar BUILD and an eight-bar DROP, as it is; with a riser over the
## build's last four bars and a beat of silence before the drop, pressed on
## the page; and the riser alone (every track muted through the build).
func test_the_house_build_written_for_the_renderer() -> void:
	var song: Song = Song.load_file("res://songs/house.json")
	song.sections[0].name = "BUILD"
	song.sections[0].bars = 8
	song.add_section("DROP", 8, 0)
	song.arrangement = PackedInt32Array([0, 1])
	await _start(song)
	await _arrange()
	_saved("house-build-and-drop-1-without.json")
	_press("fx:%d:4" % SectionLanes.RISER)
	_move("fx:%d:7" % SectionLanes.RISER)
	_release("fx:%d:7" % SectionLanes.RISER)
	_saved("house-build-and-drop-2-with-a-riser.json")
	_click(ArrangeMutes.BEATS_ID)
	_click("column:7@3")
	var build: Section = _music.song.sections[0]
	eq(Array(build.muted_beats(Section.WHOLE)), [31], "silent on the build's last beat")
	_saved("house-build-and-drop-3-with-a-riser-and-a-beat-of-silence.json")
	# The crash on the first bar of each, as the house loop's cymbal is every
	# four bars: two presses and IN EVERY SECTION.
	_click(ArrangeMutes.BEATS_ID)
	_click("only:%d" % CYMBAL)
	_click("where:1")
	_click(ArrangeMutes.ALL_ID)
	for here: Section in _music.song.sections:
		eq(
			here.only.get(CYMBAL, Vector2i.ZERO),
			Vector2i(Section.FIRST, 0),
			"%s: the crash on its top" % here.name
		)
	_click(ArrangeMutes.DONE_ID)
	_saved("house-build-and-drop-4-with-the-crash-on-each-top.json")
	# The riser alone: every track out of the build (a tap on each name).
	for track: int in ArrangeLayout.tracks_of(_music.song, 0):
		_click("row:%d" % track)
	check(
		ArrangeLayout.tracks_of(_music.song, 0).all(
			func(track: int) -> bool: return _music.song.sections[0].heard_mutes(track) == 0xFF
		),
		"every track out of the build"
	)
	_saved("house-build-the-riser-alone.json")


## What it costs, for the record (`heard.txt`): the still layer drawn, a
## layout made, a beat muted (an edit, all of the song told to the engine
## again), on the house loop made a whole song (its rules, beats and risers
## in) and as it was before them; medians of twelve, headless.
func test_what_the_page_costs() -> void:
	await _start(Song.load_file("res://songs/house.json"))
	await _arrange()
	_key(KEY_L)
	await _frames(3)
	var page: ArrangePage = _laptop.arrange
	page.choose(1)
	await _frames(2)
	var drawn: PackedFloat32Array = PackedFloat32Array()
	var laid: PackedFloat32Array = PackedFloat32Array()
	var edits: PackedFloat32Array = PackedFloat32Array()
	for round: int in 12:
		_laptop.screen.arrange.queue_redraw()
		await _frames(2)
		drawn.append(_laptop.screen.arrange.cost_usec)
		var began: int = Time.get_ticks_usec()
		ArrangeLayout.new(_music.song, 1, false, {}, ArrangeLayout.NONE, ArrangeLayout.NONE)
		laid.append(Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		_music.set_beat_mute(page.section(), KICK, 2, round % 2 == 0)
		edits.append(Time.get_ticks_usec() - began)
	drawn.sort()
	laid.sort()
	edits.sort()
	var costs: PackedFloat32Array = PackedFloat32Array([drawn[6], laid[6], edits[6]])
	_note("still layer, layout, an edit (usec, the build of house made full)", costs)
	check(drawn[6] > 0.0 and laid[6] > 0.0 and edits[6] > 0.0, "measured: %s" % costs)
	# The same build without what package C put in it: as it was drawn before.
	var index: int = page.section()
	var build: Section = _music.song.sections[index]
	for track: int in build.only.keys():
		_music.set_only(index, track, Section.EVERY_BAR)
	for track: int in [KICK, Section.WHOLE]:
		for beat: int in build.muted_beats(track):
			_music.set_beat_mute(index, track, beat, false)
	var kept: Array[Section.Change] = []
	for change: Section.Change in build.changes:
		if change.param != "riser":
			kept.append(change)
	_music.set_changes(index, kept)
	var before: PackedFloat32Array = PackedFloat32Array()
	for round: int in 12:
		_laptop.screen.arrange.queue_redraw()
		await _frames(2)
		before.append(_laptop.screen.arrange.cost_usec)
	before.sort()
	_note("still layer without them (usec)", PackedFloat32Array([before[6]]))
	check(before[6] > 0.0, "measured: %s" % before[6])


# --- helpers ---


func _start(song: Song) -> void:
	if _main != null:
		_music.load_song(song)
		_music.set_playing(false)
		await _frames(2)
		return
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


## The studio's song written to `SAVES`, by name; its path.
func _saved(name: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var path: String = SAVES + name
	eq(_music.save_song(path), path, "%s saved" % name)
	return path


## What was measured, written beside the songs for the record.
func _note(what: String, values: PackedFloat32Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES))
	var file: FileAccess = FileAccess.open(SAVES + "heard.txt", FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(SAVES + "heard.txt", FileAccess.WRITE)
	file.seek_end()
	file.store_line("%s: %s" % [what, values])


## Plays the song from its top through `bars` bars and gives, for each of
## `tracks` (-1: the whole output after the master), the loudest the engine
## said it was in each bar (`per` 1) or beat (`per` 4), counting only the
## steps after the first of each (a mute comes in on its line, and what the
## step before left rings a moment into it), by two measures (`Heard`).
##
## What a frame reads is the loudest since the place two frames before, not
## at the place it reads (`SongPlayer._hear` adds the engine's reports that
## came due to the one it published last, so that no hit is skipped). On
## long frames that reaches back over the line: at 95 ms a frame the snare
## struck on bar 4's last beat read 0.08 on bar 5's second step, where on
## quick frames it had died down to below 0.05.
func _loudest_by(per: int, tracks: Array, bars: int) -> Heard:
	var heard: Heard = Heard.new()
	for track: Variant in tracks:
		var each: PackedFloat32Array = PackedFloat32Array()
		each.resize(bars * per)
		heard.played.append(each)
		var alone: PackedFloat32Array = PackedFloat32Array()
		alone.resize(bars * per)
		alone.fill(-1.0)
		heard.alone.append(alone)
	var steps: int = Song.STEPS_PER_BAR / per
	_music.set_playing(true)
	var bar_msec: float = 4.0 * 60000.0 / _music.song.tempo
	var deadline: int = Time.get_ticks_msec() + roundi((bars + 4) * bar_msec)
	var started: bool = false
	var last: int = -1
	# The places read, each once: a frame's levels began in the one two
	# before the newest (or later).
	var places: PackedInt32Array = PackedInt32Array()
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var place: int = _music.section_step
		started = started or (_music.frames_heard > 0 and _music.playing and place < steps)
		if not started or _music.entry != 0:
			continue
		if place < last:
			# Round from the top: heard through.
			break
		if place != last:
			places.append(place)
		last = place
		var slot: int = place / steps
		if place % steps < 1 or slot >= bars * per:
			continue
		var began: int = places[-3] if places.size() >= 3 else -1
		var alone: bool = began >= 0 and began / steps == slot and began % steps >= 1
		for index: int in tracks.size():
			var track: int = tracks[index]
			var now: float = _music.output_peak if track < 0 else _music.track_loudness(track)
			heard.played[index][slot] = maxf(heard.played[index][slot], now)
			if alone:
				heard.alone[index][slot] = maxf(heard.alone[index][slot], now)
	_music.set_playing(false)
	return heard


## Plays the song from its top and listens to the studio's bus through
## `bars` bars: what was heard in the middle of each bar.
func _heard_by_bar(bars: int) -> Array[PackedVector2Array]:
	var bus: int = AudioServer.get_bus_index(StudioSound.STUDIO_BUS)
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, capture)
	var heard: Array[PackedVector2Array] = []
	for bar: int in bars:
		heard.append(PackedVector2Array())
	_music.set_playing(true)
	var deadline: int = Time.get_ticks_msec() + (bars + 4) * 1000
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
		if bar == bars - 1 and into > 13:
			break
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	_music.set_playing(false)
	return heard


static func _rms(frames: PackedVector2Array) -> float:
	var all: float = 0.0
	for frame: Vector2 in frames:
		all += frame.length_squared()
	return sqrt(all / maxf(frames.size(), 1.0))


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
