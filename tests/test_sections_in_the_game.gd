extends GearCase
## Iteration 7, package A: a song of sections in the game. The studio's own
## song of sections plays through its sections on the party's clock
## (package H: the studio no longer takes the party's song); and an
## instrument edits the section heard.

const CROWD_SEED: int = 3
## A section a second, at 240.
const TEMPO: float = 240.0
const KICK: int = 0
const CLAP: int = 2
const HAT: int = 3

var _studio: Studio


## INTRO (a bar: the kick), VERSE (two bars: the snare), DROP (a bar: the
## hat).
func _three() -> Song:
	var song: Song = Song.new()
	song.name = "Three in the game"
	song.tempo = TEMPO
	song.sections[0].name = "INTRO"
	song.sections[0].bars = 1
	song.add_section("VERSE", 2)
	song.add_section("DROP", 1)
	song.section = 0
	for step: int in [0, 4, 8, 12]:
		song.tracks[KICK].put(Note.new(step))
	song.section = 1
	for step: int in [4, 12]:
		song.tracks[1].put(Note.new(step))
	song.section = 2
	for step: int in range(0, 16, 2):
		song.tracks[HAT].put(Note.new(step))
	song.section = 0
	song.arrangement = PackedInt32Array([0, 1, 2])
	return song


func _start() -> void:
	Music.recording = false
	Music.load_song(Song.new())
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	await get_tree().process_frame
	await get_tree().physics_frame


func _on(music: SongPlayer, index: int) -> bool:
	return await _until(func() -> bool: return music.playing and music.song.section == index)


func test_the_studio_s_own_song_of_sections_plays_on_the_party_s_clock() -> void:
	await _start()
	# The party plays a loop of its own; the studio, a song of sections.
	var loop: Song = Song.new()
	loop.tempo = TEMPO
	for step: int in [0, 4, 8, 12]:
		loop.tracks[KICK].put(Note.new(step))
	Music.load_song(loop)
	Music.set_playing(true)
	_studio.music.load_song(_three())
	_studio.music.set_playing(true)
	check(await _until(_studio.music.is_following), "the studio's song follows the party's clock")
	for index: int in [1, 2, 0]:
		check(await _on(_studio.music, index), "and moves on through its sections: %d" % index)
	eq(Music.song.sections.size(), 1, "the party's song is its own, as it was")
	_studio.music.set_playing(false)


func test_an_instrument_edits_the_section_heard() -> void:
	await _start()
	_studio.music.load_song(_three())
	_studio.music.set_playing(true)
	_gear = _studio.drums
	_main.focus(_studio.drums)
	_main.rig.snap()
	await _frames(2)
	check(await _on(_studio.music, 1), "the studio's song in the verse")
	var row: int = _studio.drums.tracks().find(CLAP)
	_click("step:%d:%d" % [row, 6])
	await _frames(2)
	var heard: int = _studio.music.song.section
	check(
		_studio.music.song.sections[heard].patterns[CLAP].has_note(6),
		"the pad wrote into the section heard (%d)" % heard
	)
	var elsewhere: int = 0
	for index: int in 3:
		if index != heard and _studio.music.song.sections[index].patterns[CLAP].has_note(6):
			elsewhere += 1
	eq(elsewhere, 0, "and into no other")
	check(await _on(_studio.music, 2), "on to the drop")
	await _frames(2)
	check(not _studio.drums.music.song.tracks[CLAP].has_note(6), "the drop has no clap")
	_main.leave()
