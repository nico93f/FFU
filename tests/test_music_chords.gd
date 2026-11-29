extends MusicCase
## The song's chord progression and notes written over it, through the real
## `Music`. Since iteration 15's package B a track holds plain notes only:
## what an easy machine writes (`write_notes`, a `ChordPart` rendered over
## the chords as they are) stays as it is when the chords or the key change,
## and is written over when it is written again. A song file's old `"part"`
## is read as the notes it wrote. Songs are built in code.

const FILES: String = SCRATCH + "/chords"

var _chord_changes: int = 0


## The Lug's example: the root on beat one, the fifth on the and of two,
## its roots from C2.
func _lug() -> ChordPart:
	var part: ChordPart = ChordPart.new()
	part.low = 36
	part.add(0, ChordPart.ROOT, 110, 3)
	part.add(6, ChordPart.FIFTH, 96, 2)
	return part


func _song() -> Song:
	var song: Song = Song.new()
	song.name = "Chords"
	song.tempo = TEMPO
	return song


func _played(track: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in Music.song.tracks[track].notes:
		out.append("%d:%s" % [note.step, SongKey.pitch_name(note.pitch)])
	return " ".join(out)


## A part written over a track as an easy machine writes it.
func _write(track: int, part: ChordPart) -> void:
	Music.write_notes(track, part.render(Music.song), part.steps_in(Music.song))


func _on_chords_changed() -> void:
	_chord_changes += 1


func test_notes_written_over_the_chords_stay_when_they_change() -> void:
	await _start(_song())
	_chord_changes = 0
	Music.chords_changed.connect(_on_chords_changed)
	_write(BASS, _lug())
	eq(_played(BASS), "0:C2 6:G2", "written over the song's one bar of chord 1")
	Music.set_progression(Progression.new([1, 4, 0, 5]))
	eq(_chord_changes, 1, "a new progression is said once")
	eq(_played(BASS), "0:C2 6:G2", "and the notes stay as they were")
	eq(Music.song.tracks[BASS].length, 16, "one bar, still")
	_write(BASS, _lug())
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3 32:C2 38:G2 48:A2 54:E3", "written again: over them")
	eq(Music.song.tracks[BASS].length, 64, "as long as the four chords")
	eq(Music.song.length, 64, "and so is the song")
	Music.set_chord(2, 3)
	eq(Array(Music.song.progression.chords), [1, 4, 3, 5], "a chord changed in the song")
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3 32:C2 38:G2 48:A2 54:E3", "the notes stay")
	Music.set_key(9, "minor")
	eq(_chord_changes, 3, "a new key changes the chords too")
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3 32:C2 38:G2 48:A2 54:E3", "and moves no note")
	eq(Music.chord(0).name(), "Bdim", "chord 2 of A minor")
	eq(Music.chord(1, Chord.WARM).name(), "Em7", "in a colour")
	var heard: Callable = func() -> bool: return Music.voices(&"bass") > 0
	check(await _until(heard), "the engine plays what was written")
	var lit: Callable = func() -> bool: return Music.chord_bar() == 1
	check(await _until(lit), "and the bar of the progression heard goes round")
	Music.chords_changed.disconnect(_on_chords_changed)


func test_a_hand_edit_is_kept_until_it_is_written_over() -> void:
	await _start(_song())
	Music.set_progression(Progression.new([1, 4]))
	_write(BASS, _lug())
	Music.put_note(BASS, 3, 40, 90, 1)
	var by_hand: String = _played(BASS)
	eq(by_hand, "0:D2 3:E2 6:A2 16:G2 22:D3", "the written notes, and one by hand")
	Music.set_progression(Progression.new([0, 3]))
	eq(_played(BASS), by_hand, "a new progression does not touch them")
	_write(BASS, _lug())
	eq(_played(BASS), "0:C2 6:G2 16:F2 22:C3", "written again for the new chords, over them all")
	Music.clear_tracks([BASS])
	eq(_played(BASS), "", "the red button takes the notes away")
	Music.set_progression(Progression.new([5]))
	eq(_played(BASS), "", "and nothing comes back when the chords change")


func test_writing_over_some_bars_keeps_the_others() -> void:
	await _start(_song())
	Music.set_progression(Progression.new([0, 3]))
	_write(BASS, _lug())
	Music.put_note(BASS, 3, 40, 90, 1)
	Music.set_progression(Progression.new([0, 4]))
	var part: ChordPart = _lug()
	Music.write_notes(BASS, part.render(Music.song), 32, PackedInt32Array([1]))
	eq(_played(BASS), "0:C2 3:E2 6:G2 16:G2 22:D3", "bar 2 written over on G, bar 1 kept")
	Music.set_progression(Progression.new([0, 4, 5, 3]))
	Music.write_notes(BASS, part.render(Music.song), 64, PackedInt32Array([2]))
	eq(Music.song.tracks[BASS].length, 64, "made four bars long")
	eq(
		_played(BASS),
		"0:C2 3:E2 6:G2 16:G2 22:D3 32:A2 38:E3 48:G2 54:D3",
		"what it had repeated first, then bar 3 written over on Am"
	)
	_collect_warnings()
	Music.write_notes(99, [], 16)
	eq(_warnings.size(), 1, "a track the song has not: said, and nothing done")
	_stop_collecting_warnings()


func test_the_progression_is_kept_in_the_song_file_and_parts_are_not() -> void:
	await _start(_song())
	Music.set_key(5, "major")
	Music.set_progression(Progression.new([3, 0, 4, 5]))
	_write(BASS, _lug())
	Music.put_note(LEAD, 9, 72)
	var path: String = FILES + "/kept.json"
	eq(Music.save_song(path), path, "saved")
	var written: String = Music.song.to_json()
	check(not written.contains('"part"'), "notes, and no part")
	_collect_warnings()
	check(Music.open_song("res://songs/empty.json"), "another song")
	check(Music.song.progression.is_plain(), "a song file without a progression has chord 1")
	check(Music.open_song(path), "and back")
	_no_warnings("it reads back without a complaint")
	_stop_collecting_warnings()
	eq(Array(Music.song.progression.chords), [3, 0, 4, 5], "its progression")
	eq(Music.song.to_json(), written, "everything as it was")
	Music.set_progression(Progression.new([0]))
	eq(_played(BASS), "0:A#2 6:F3 16:F2 22:C3 32:C2 38:G2 48:D2 54:A2", "and the notes stay")


func test_a_song_file_with_a_part_plays_the_notes_it_wrote() -> void:
	await _start(_song())
	# A song saved before iteration 15's package B: a track that kept a
	# chord part alive beside the notes it had written.
	var text: String = (
		'{"format": 1, "name": "Old", "tempo": 120, "swing": 0, "length": 32,'
		+ ' "key": {"root": 0, "scale": "major"}, "progression": [1, 4], "params": {},'
		+ ' "tracks": [{"id": "bass", "params": {}, "part": {"bars": 1, "colour": "plain",'
		+ ' "hits": [[0, 0, 110, 3]], "low": 36, "source": "song", "voicing": [52, 72]},'
		+ ' "notes": [[0, 38, 110, 3], [16, 43, 110, 3], [5, 40, 90, 1]]}]}'
	)
	var path: String = FILES + "/old.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILES))
	eq(Song.write_text(path, text), OK, "(an old song file)")
	_collect_warnings()
	check(Music.open_song(path), "it opens")
	_no_warnings("with nothing to complain of: the part is passed over")
	_stop_collecting_warnings()
	eq(_played(BASS), "0:D2 5:E2 16:G2", "its notes, the one by hand among them")
	Music.set_progression(Progression.new([0, 3]))
	eq(_played(BASS), "0:D2 5:E2 16:G2", "and they stay when the chords change")
	check(not Music.song.to_json().contains('"part"'), "written again without the part")


func test_a_cartridge_poured_over_written_notes_takes_their_place() -> void:
	await _start(_song())
	_write(BASS, _lug())
	var bass: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.kind == Cartridge.BASS:
			bass = found
			break
	check(bass != null, "(a found bass line)")
	check(CartridgeSlot.new(Music).pour(bass), "it pours in")
	var poured: String = _played(BASS)
	check(poured != "0:C2 6:G2", "the bass is the cartridge's now")
	Music.set_progression(Progression.new([4, 5]))
	eq(_played(BASS), poured, "and the chords leave it alone")
	Music.set_playing(false)
	eq(Music.nearest_step(BASS), -1, "stopped, nothing is on its way into the pattern")
