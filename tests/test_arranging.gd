extends GearCase
## Iteration 7, package B, in the game: the studio laptop's ARRANGE page,
## worked with real clicks and keys on its parts found by id. The page leans
## the camera in to the screen and back; a song of three sections is made
## by hand (copied, named from the list and typed, made longer, moved, a bar
## muted, a row dragged, the filter swept, the echo thrown, a block played
## again and taken out); FROM A LOOP makes a loop a whole song in its genre's
## shape; the chords page edits the chosen section; and a song is heard
## from a section, and held there.

const CROWD_SEED: int = 3
const KICK: int = 0
const CLAP: int = 2
const HAT: int = 3
## Where FROM A LOOP's song is written, for `tools/render.sh --song`.
const RENDER_FILE: String = "res://.shots/tests/arranging/from_a_loop.json"

var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop


## A loop of a bar: the kick on the beat, the clap on two and four, the hats
## on the eighths, a bass and a chord on the keys.
func _loop(tempo: float = 124.0) -> Song:
	var song: Song = Song.new()
	song.name = "Test loop"
	song.tempo = tempo
	for step: int in [0, 4, 8, 12]:
		song.tracks[KICK].put(Note.new(step))
	for step: int in [4, 12]:
		song.tracks[CLAP].put(Note.new(step))
	for step: int in range(0, 16, 2):
		song.tracks[HAT].put(Note.new(step))
	var bass: int = song.track_index(&"bass")
	for step: int in [0, 6, 10]:
		song.tracks[bass].put(Note.new(step, 45, 100, 2))
	var keys: int = song.track_index(&"keys")
	for pitch: int in [57, 60, 64]:
		song.tracks[keys].put(Note.new(0, pitch, 90, 12))
	return song


func test_the_page_leans_in_to_the_screen_and_back() -> void:
	await _start(_loop())
	check(_laptop.page == StudioLaptop.CHORDS_PAGE, "the laptop starts on its chords")
	check(not _laptop.arrange.surface.visible, "with its screen not to be touched")
	_click("page")
	check(_laptop.page == StudioLaptop.ARRANGE_PAGE, "the rocker turns the screen to ARRANGE")
	var view: Vector3 = _laptop.global_transform * _laptop.close_view.from
	var there: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view) < 0.05
	check(await _until(there), "and the camera leans in to it")
	var facing: Vector3 = _laptop.global_transform.basis * StudioLaptopBody.screen_facing()
	check(-_main.rig.camera.global_transform.basis.z.dot(facing) < -0.95, "square on to the screen")
	await _frames(2)
	for id: String in ["block:0", "chords", "loop", "new", "top", "here", "mute:0:0", "fx:4:0"]:
		check(_in_picture(_laptop.part(id).touch_point()), "%s is in the picture" % id)
	_click("chords")
	check(_laptop.page == StudioLaptop.CHORDS_PAGE, "CHORDS on the screen goes back")
	_key(KEY_A)
	check(_laptop.page == StudioLaptop.ARRANGE_PAGE, "and A flips it, on either page")
	_key(KEY_A)
	check(_laptop.page == StudioLaptop.CHORDS_PAGE, "back")
	var back: Vector3 = _laptop.global_transform * _laptop.close_view.from
	var over: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(back) < 0.05
	check(await _until(over), "the camera back over the keys")


func test_a_song_of_three_sections_is_made_by_hand() -> void:
	await _start(_loop())
	await _arrange()
	var screen: ArrangeScreen = _laptop.screen.arrange
	eq(screen.says(), "[LOOP 1]  1 BAR 0:02", "a loop is one block")
	_click("copy")
	eq(screen.says(), "LOOP 1 [LOOP 2 1]  2 BARS 0:04", "COPY puts a copy after it, chosen")
	_click("name")
	await _frames(1)
	_click("name:4")
	eq(_music.song.sections[1].name, "DROP", "named from the list")
	_click("long:4")
	_click("long:4")
	eq(_music.song.sections[1].bars, 8, "four bars longer, twice: to 4, then 8")
	_key(KEY_N)
	await _frames(1)
	eq(_laptop.arrange.chosen, 2, "N: a new section after it, chosen")
	check(
		_music.song.sections[2].patterns.all(func(p: TrackPattern) -> bool: return p.is_empty()),
		"empty"
	)
	_key(KEY_T)
	for code: Key in [KEY_B, KEY_U, KEY_I, KEY_L, KEY_D]:
		_key(code)
	_key(KEY_ENTER)
	eq(_music.song.sections[2].name, "BUILD", "T, a name typed on the keyboard, Enter")
	_key(KEY_BRACKETLEFT)
	eq(screen.says(), "LOOP 1 [BUILD 8] DROP 8  17 BARS 0:33", "[ moves it earlier")
	_click("block:0")
	await _frames(1)
	_key(KEY_1)
	_key(KEY_EQUAL)
	eq(
		screen.says(),
		"[INTRO 4] BUILD 8 DROP 8  20 BARS 0:39",
		"named INTRO by its key, = makes it 4"
	)
	# A mute on a bar of the drop, and the keys dragged out of three.
	_click("block:2")
	await _frames(1)
	_click("mute:%d:3" % KICK)
	var drop: Section = _music.song.sections[_laptop.arrange.section()]
	check(drop.is_muted(KICK, 3), "a tap mutes the kick on bar 4 of the drop")
	check(not drop.is_muted(KICK, 2), "and only there")
	var keys: int = _music.song.track_index(&"keys")
	_press("mute:%d:0" % keys)
	for bar: int in [1, 2]:
		_move("mute:%d:%d" % [keys, bar])
	_release("mute:%d:2" % keys)
	eq(Array(drop.muted_bars(keys)), [0, 1, 2], "dragged along its row, the keys out of three bars")
	_click("row:%d" % HAT)
	eq(drop.muted_bars(HAT).size(), 8, "a tap on a track's name mutes it all through")
	_click("row:%d" % HAT)
	eq(drop.muted_bars(HAT).size(), 0, "and again lets it play")
	# The build: the filter opening over its eight bars, the echo thrown on
	# its last beat.
	_click("block:1")
	await _frames(1)
	_press("fx:%d:0" % SectionLanes.FILTER)
	for bar: int in range(1, 8):
		_move("fx:%d:%d" % [SectionLanes.FILTER, bar])
	_release("fx:%d:7" % SectionLanes.FILTER)
	_click("fx:%d:7" % SectionLanes.ECHO)
	var build: Section = _music.song.sections[_laptop.arrange.section()]
	eq(build.name, "BUILD", "on the build")
	var sweeps: Array = build.changes.filter(
		func(c: Section.Change) -> bool: return c.param == "cutoff"
	)
	eq(sweeps.size(), 1, "dragged along the filter's lane, one sweep")
	if sweeps.size() == 1:
		eq([sweeps[0].bar, sweeps[0].bars], [0.0, 8.0], "over the eight bars")
		check(sweeps[0].to > sweeps[0].from * 10.0, "opening")
	var throws: Array = build.changes.filter(
		func(c: Section.Change) -> bool: return c.param == "throw"
	)
	eq(
		throws.map(func(c: Section.Change) -> float: return c.bar),
		[7.75],
		"the echo thrown on the last beat"
	)
	# The drop again, and out.
	_click("block:2")
	await _frames(1)
	_click("again")
	eq(screen.says(), "INTRO 4 BUILD 8 DROP 8 [DROP 8]  28 BARS 0:54", "AGAIN plays it once more")
	eq(_music.song.arrangement[2], _music.song.arrangement[3], "the same section")
	_key(KEY_X)
	eq(screen.says(), "INTRO 4 BUILD 8 [DROP 8]  20 BARS 0:39", "X takes the block out")
	eq(_music.song.sections.size(), 3, "keeping the section, which plays before it")
	check(_music.song.sections[_laptop.arrange.section()].is_muted(KICK, 3), "with its mute")
	await _frames(3)
	# No hand at the screen (iteration 17, package A): the page names what
	# the pointer is on along its own foot, and the line at the foot of the
	# picture leaves it to the page.
	check(_no_hands(_laptop), "no hand reaches for the screen")
	_hover("block:0")
	await _frames(2)
	check(_laptop.says("block:0").begins_with("INTRO"), "the page names the block under it")
	eq(_pointed_line(), "", "and the line at the foot says nothing over it")


func test_from_a_loop_makes_a_whole_song_in_the_genre_s_shape() -> void:
	await _start(_loop(124.0))
	await _arrange()
	eq(_laptop.arrange.genre, SongShapes.HOUSE, "at 124 the genre is guessed as house")
	_click("loop")
	var song: Song = _music.song
	var names: Array = Array(song.arrangement).map(
		func(i: int) -> String: return song.sections[i].name
	)
	eq(names, ["INTRO", "BUILD", "DROP", "BREAK", "DROP", "OUTRO"], "house's shape")
	eq(_music.song_bars(), 72, "72 bars")
	near(_music.song_seconds(), 72 * 4 * 60.0 / 124.0, 0.01, "about two minutes and a quarter")
	eq(song.arrangement[2], song.arrangement[4], "the drop twice, one section")
	var bass: int = song.track_index(&"bass")
	var intro: Section = song.sections[song.arrangement[0]]
	eq(intro.muted_bars(bass).size(), 16, "the intro has no bass")
	eq(intro.muted_bars(KICK).size(), 0, "and the kick all through")
	eq(intro.muted_bars(CLAP).size(), 8, "the clap from its ninth bar")
	var build: Section = song.sections[song.arrangement[1]]
	var sweep: Array = build.changes.filter(func(c: Section.Change) -> bool: return c.is_sweep())
	eq(sweep.size(), 2, "the build sweeps: the filter, and (iteration 14) the riser")
	if sweep.size() == 2:
		eq([sweep[0].param, sweep[0].bars], ["cutoff", 8.0], "the filter, over its eight bars")
		eq(
			[sweep[1].param, sweep[1].bar, sweep[1].bars],
			["riser", 4.0, 4.0],
			"the riser, its last four"
		)
	eq(Array(build.muted_beats(Section.WHOLE)), [31], "and silent on its last beat")
	var breakdown: Section = song.sections[song.arrangement[3]]
	eq(breakdown.muted_bars(KICK).size(), 8, "the break has no kick")
	for index: int in song.sections.size():
		check(
			not song.sections[index].patterns[KICK].is_empty(), "%d keeps the loop's notes" % index
		)
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(RENDER_FILE.get_base_dir())
	)
	eq(_music.save_song(RENDER_FILE), RENDER_FILE, "written for the renderer")
	# Another genre, over a song of sections: it asks first.
	_key(KEY_G)
	eq(_laptop.arrange.genre, SongShapes.TECHNO, "G: the next genre")
	_key(KEY_L)
	check(_laptop.arrange.confirming(), "over a song of sections FROM A LOOP asks")
	eq(_music.song_bars(), 72, "and changes nothing yet")
	_click("loop")
	eq(_music.song_bars(), 80, "pressed again: techno's 80 bars")
	eq(_music.song.sections[_music.song.arrangement[0]].name, "INTRO", "from its intro")
	_key(KEY_L)
	_click("block:1")
	check(not _laptop.arrange.confirming(), "anything else pressed stands it down")


func test_the_chords_page_edits_the_chosen_section() -> void:
	var song: Song = _loop()
	song.sections[0].name = "VERSE"
	song.add_section("CHORUS", 0, 0)
	song.arrangement = PackedInt32Array([0, 1])
	await _start(song)
	await _arrange()
	_click("block:1")
	await _frames(1)
	eq(_music.song.section, 1, "stopped, the chosen section is shown to the instruments")
	_key(KEY_A)
	_main.rig.snap()
	await _frames(2)
	eq(_laptop.screen.section_shown(), "CHORUS", "the chords page says whose chords")
	for code: Key in [KEY_2, KEY_5]:
		_key(code)
	eq(Array(_music.song.sections[1].progression.chords), [1, 4], "typed into the chorus")
	eq(Array(_music.song.sections[0].progression.chords), [0], "and not the verse")
	_key(KEY_A)
	_main.rig.snap()
	await _frames(2)
	_click("block:0")
	_key(KEY_A)
	_main.rig.snap()
	await _frames(2)
	eq(_laptop.screen.section_shown(), "VERSE", "the verse chosen, the verse's chords")
	_key(KEY_6)
	eq(Array(_music.song.sections[0].progression.chords), [5], "into the verse")


func test_a_song_is_heard_from_a_section_and_held_there() -> void:
	var song: Song = _loop(240.0)
	song.sections[0].name = "INTRO"
	song.sections[0].bars = 1
	song.add_section("VERSE", 1, 0)
	song.add_section("DROP", 1, 0)
	song.arrangement = PackedInt32Array([0, 1, 2])
	await _start(song)
	await _arrange()
	_click("block:2")
	_click("here")
	check(_music.playing, "FROM HERE plays")
	var on_drop: Callable = func() -> bool: return _music.entry == 2 and _music.frames_heard > 0
	check(await _until(on_drop), "from the drop")
	var round_again: Callable = func() -> bool: return _music.entry == 0
	check(await _until(round_again), "and on round to the top")
	_click("hold")
	check(_music.holds_section, "LOOP IT holds")
	check(await _until(on_drop), "the chosen block")
	await wall_seconds(1.5)
	eq(_music.entry, 2, "and stays there, round and round")
	_key(KEY_H)
	check(not _music.holds_section, "H lets it go")
	check(await _until(round_again), "on through the song")
	_key(KEY_SPACE)
	check(not _music.playing, "Space stops")
	_click("top")
	check(_music.playing and _music.entry == 0, "PLAY plays from the top")
	_press("block:1", true)
	_release("block:1")
	var on_verse: Callable = func() -> bool: return _music.entry == 1
	check(await _until(on_verse), "a double click on a block plays from it")
	eq(_laptop.arrange.chosen, 1, "and chooses it")


## Iteration 14, package B: the studio's song plays on the party's clock,
## where it would start wherever the party's count put it and take no jump;
## the page's starts play it on its own, from where they say.
func test_from_here_plays_from_the_block_while_the_party_plays() -> void:
	var song: Song = _loop(240.0)
	song.sections[0].name = "INTRO"
	song.sections[0].bars = 2
	song.add_section("VERSE", 2, 0)
	song.add_section("DROP", 2, 0)
	song.arrangement = PackedInt32Array([0, 1, 2])
	await _start(song)
	var party: Song = _loop(240.0)
	party.name = "Party"
	Music.load_song(party)
	Music.set_playing(true)
	await _arrange()
	_click("block:2")
	_click("here")
	check(_music.plays_alone, "FROM HERE plays on the studio's own clock")
	# The first step heard sounding says where it started.
	var sounding: Callable = func() -> bool: return _music.section_step > 0
	check(await _until(sounding), "it plays")
	eq([_music.entry, _music.section_bar], [2, 0], "from the drop's top")
	check(not _music.is_following(), "not on the party's clock")
	_key(KEY_SPACE)
	check(not _music.playing and not _music.plays_alone, "stopped, it is the party's again")
	await _frames(2)
	_click("top")
	# Two mixes after the press (headless, 4096 frames each), the song's
	# first bar is still heard.
	var pressed_at: int = _music.frames_heard
	var heard_since: Callable = func() -> bool:
		return _music.frames_heard > pressed_at + 8192 and _music.section_step > 0
	check(await _until(heard_since), "PLAY plays")
	eq([_music.entry, _music.song_bar], [0, 0], "from the song's top")
	Music.set_playing(false)
	_music.set_playing(false)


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
