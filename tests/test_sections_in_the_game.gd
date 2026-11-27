extends GearCase
## Iteration 7, package A: a song of sections in the game. The studio plays
## the party's song of sections as it is (package I), following its
## sections without making it its own; going its own way, it carries on in
## step from the same section, and keeps its place by the clock while
## nobody hears it; and an instrument edits the section heard.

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
	# At its end the party's song stops here, rather than the stage's mixer
	# loading the next of the list into both rooms under the test's feet.
	_main.mixer.next_song = Callable()
	await get_tree().process_frame
	await get_tree().physics_frame


func _on(music: SongPlayer, index: int) -> bool:
	return await _until(func() -> bool: return music.playing and music.song.section == index)


func test_the_studio_follows_the_party_s_sections_without_owning_the_song() -> void:
	await _start()
	Music.load_song(_three())
	Music.set_playing(true)
	check(_studio.plays_party_song(), "the studio takes the party's song")
	# (Once the room has settled on the new song: the laptop's filter is
	# said again a frame after a load.)
	check(await _on(Music, 1), "the party in the verse")
	var taken: int = Music.revision
	# (At its end the party goes on to the next song: up to its last.)
	for index: int in [2]:
		check(await _on(Music, index), "the party moves on to section %d" % index)
		check(await _on(_studio.music, index), "and so does the studio")
		eq(_studio.music.section_name(), Music.section_name(), "the same section")
		eq(_studio.music.entry, Music.entry, "the same entry")
	check(_studio.plays_party_song(), "still the party's: a section heard is not an edit")
	eq(Music.revision, taken, "nor a change to the song")


func test_going_its_own_way_the_studio_carries_on_in_step_from_its_section() -> void:
	await _start()
	Music.load_song(_three())
	Music.set_playing(true)
	check(await _on(Music, 1), "the party in the verse")
	check(await _on(_studio.music, 1), "the studio with it")
	# A change made in the studio: the song is its own, where it is.
	_studio.music.put_note(CLAP, 6)
	check(not _studio.plays_party_song(), "the studio's own now")
	eq(_studio.music.song.section, 1, "still in the verse")
	check(_studio.music.song.sections[1].patterns[CLAP].has_note(6), "with the clap, in the verse")
	check(not Music.song.sections[1].patterns[CLAP].has_note(6), "and not in the party's")
	# It plays on in step with the party until either changes.
	check(await _on(_studio.music, 2), "the studio's song moves on by itself")
	check(await _on(Music, 2), "as the party's does")
	var apart: int = absi(_studio.music.song_place - Music.song_place)
	check(apart <= 2, "in step: %d steps apart" % apart)
	check(await _on(_studio.music, 0), "round to its top, on its own")
	eq(_studio.music.entry, 0, "its first entry")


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
