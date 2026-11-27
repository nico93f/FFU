extends MusicCase
## The song's chord progression and the parts written against it, through
## the real `Music`: a part following the song's chords, its key, a hand
## edit turning it plain with nothing lost, chords of its own, the song file,
## a cartridge poured over it. Songs are built in code.

const FILES: String = SCRATCH + "/chords"

var _chord_changes: int = 0
var _part_changes: Array[int] = []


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


func _listen() -> void:
	_chord_changes = 0
	_part_changes.clear()
	Music.chords_changed.connect(_on_chords_changed)
	Music.part_changed.connect(_on_part_changed)


func _stop_listening() -> void:
	Music.chords_changed.disconnect(_on_chords_changed)
	Music.part_changed.disconnect(_on_part_changed)


func _on_chords_changed() -> void:
	_chord_changes += 1


func _on_part_changed(track: int) -> void:
	_part_changes.append(track)


func test_a_part_follows_the_song_s_chords_and_its_key() -> void:
	await _start(_song())
	_listen()
	Music.set_part(BASS, _lug())
	check(Music.follows(BASS), "the bass follows its part")
	eq(_part_changes, [BASS] as Array[int], "and says so")
	eq(_played(BASS), "0:C2 6:G2", "over the song's one bar of chord 1")
	Music.set_progression(Progression.new([1, 4, 0, 5]))
	eq(_chord_changes, 1, "a new progression is said once")
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3 32:C2 38:G2 48:A2 54:E3", "written again at once")
	eq(Music.song.tracks[BASS].length, 64, "as long as the four chords")
	eq(Music.song.length, 64, "and so is the song")
	Music.set_chord(2, 3)
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3 32:F2 38:C3 48:A2 54:E3", "one bar")
	eq(Array(Music.song.progression.chords), [1, 4, 3, 5], "is changed in the song")
	Music.set_key(9, "minor")
	eq(_chord_changes, 3, "a new key changes the chords too")
	eq(_played(BASS), "0:B2 6:F3 16:E2 22:B2 32:D2 38:A2 48:F2 54:C3", "and they move with it")
	eq(Music.chord(0).name(), "Bdim", "chord 2 of A minor")
	eq(Music.chord(1, Chord.WARM).name(), "Em7", "in a colour")
	var heard: Callable = func() -> bool: return Music.voices(&"bass") > 0
	check(await _until(heard), "the engine plays what was written")
	var lit: Callable = func() -> bool: return Music.chord_bar() == 1
	check(await _until(lit), "and the bar of the progression heard goes round")
	_stop_listening()


func test_a_hand_edit_turns_a_part_plain_and_nothing_is_lost() -> void:
	await _start(_song())
	Music.set_progression(Progression.new([1, 4]))
	Music.set_part(BASS, _lug())
	_listen()
	Music.put_note(BASS, 3, 40, 90, 1)
	check(not Music.follows(BASS), "a note written by hand: the part no longer follows")
	eq(_part_changes, [BASS] as Array[int], "and says so")
	var by_hand: String = _played(BASS)
	eq(by_hand, "0:D2 3:E2 6:A2 16:G2 22:D3", "the notes are as they were, and the new one")
	Music.set_progression(Progression.new([0, 3]))
	eq(_played(BASS), by_hand, "a new progression does not touch them")
	var kept: ChordPart = Music.chord_part(BASS)
	check(kept != null and kept.hits.size() == 2, "the part is kept, as it was written")
	Music.set_part(BASS, kept)
	check(Music.follows(BASS), "given again, it follows again")
	eq(_played(BASS), "0:C2 6:G2 16:F2 22:C3", "written for the new chords, the hand's note gone")
	Music.remove_note(BASS, 6, 43)
	check(not Music.follows(BASS), "a note taken away by hand: plain")
	Music.set_part(BASS, Music.chord_part(BASS))
	Music.set_track_length(BASS, 16)
	check(not Music.follows(BASS), "a length set by hand: plain")
	Music.set_part(BASS, Music.chord_part(BASS))
	Music.set_mute(BASS, true)
	check(Music.follows(BASS), "its sound and its mute are not its notes")
	Music.set_mute(BASS, false)
	Music.clear_tracks([BASS])
	check(Music.chord_part(BASS) == null, "the red button takes the part away with the notes")
	eq(_played(BASS), "", "and nothing comes back when the chords change")
	Music.set_progression(Progression.new([5]))
	eq(_played(BASS), "", "nothing at all")
	_stop_listening()


func test_a_part_on_chords_of_its_own() -> void:
	await _start(_song())
	Music.set_progression(Progression.new([1, 4, 0, 5]))
	var part: ChordPart = _lug()
	part.go_own(Music.song.progression)
	eq(Array(part.own.chords), [1, 4, 0, 5], "it starts from the song's chords")
	part.own = Progression.new([0, 3])
	Music.set_part(BASS, part)
	eq(_played(BASS), "0:C2 6:G2 16:F2 22:C3", "and plays its own")
	Music.set_progression(Progression.new([5, 5]))
	eq(_played(BASS), "0:C2 6:G2 16:F2 22:C3", "which the song's do not change")
	Music.set_key(2, "dorian")
	eq(_played(BASS), "0:D2 6:A2 16:G2 22:D3", "but its key does")
	var keys: ChordPart = ChordPart.new()
	keys.add(0, ChordPart.ROOT)
	Music.set_part(KEYS, keys)
	eq(
		Music.song.tracks[KEYS].notes[0].pitch,
		59,
		"beside it, the keys follow the song's chord 6 (B)"
	)


func test_the_progression_and_the_parts_are_kept_in_the_song_file() -> void:
	await _start(_song())
	Music.set_key(5, "major")
	Music.set_progression(Progression.new([3, 0, 4, 5]))
	Music.set_part(BASS, _lug())
	var lead: ChordPart = ChordPart.new()
	lead.colour = Chord.WARM
	for voice: int in 4:
		lead.add(voice * 2, ChordPart.voice(voice), 80, 2)
	Music.set_part(LEAD, lead)
	Music.put_note(LEAD, 9, 72)
	var path: String = FILES + "/kept.json"
	eq(Music.save_song(path), path, "saved")
	var written: String = Music.song.to_json()
	_collect_warnings()
	check(Music.open_song("res://songs/empty.json"), "another song")
	check(Music.song.progression.is_plain(), "a song file without a progression has chord 1")
	check(Music.chord_part(BASS) == null, "and no parts")
	check(Music.open_song(path), "and back")
	_no_warnings("it reads back without a complaint")
	_stop_collecting_warnings()
	eq(Array(Music.song.progression.chords), [3, 0, 4, 5], "its progression")
	check(Music.follows(BASS), "the bass still follows")
	check(Music.chord_part(LEAD) != null and not Music.follows(LEAD), "the lead is still plain")
	eq(Music.song.to_json(), written, "everything as it was")
	Music.set_progression(Progression.new([0]))
	eq(_played(BASS), "0:F2 6:C3", "and it goes on following")


func test_a_cartridge_poured_over_a_part_takes_its_place() -> void:
	await _start(_song())
	Music.set_part(BASS, _lug())
	var bass: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.kind == Cartridge.BASS:
			bass = found
			break
	check(bass != null, "(a found bass line)")
	check(CartridgeSlot.new(Music).pour(bass), "it pours in")
	check(Music.chord_part(BASS) == null, "the bass is the cartridge's now, plain")
	var poured: String = _played(BASS)
	Music.set_progression(Progression.new([4, 5]))
	eq(_played(BASS), poured, "and the chords leave it alone")


func test_only_synth_tracks_follow_chords() -> void:
	await _start(_song())
	_collect_warnings()
	Music.set_part(KICK, _lug())
	check(Music.chord_part(KICK) == null, "a drum has no chords to follow")
	eq(_warnings.size(), 1, "and that is said")
	_stop_collecting_warnings()
	Music.set_playing(false)
	eq(Music.nearest_step(BASS), -1, "stopped, nothing is on its way into the pattern")
