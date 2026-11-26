extends TestCase
## The song as data: notes, tracks, the key and its chords, and the song and
## patch files. Nothing here needs the engine.

## Scratch files go here: inside the project, and ignored by git.
const SCRATCH: String = "res://.shots/tests"
const C: int = 60
const A: int = 57


func test_shipped_songs_round_trip_through_load_and_save() -> void:
	var paths: PackedStringArray = Song.list_files(Song.TEMPLATE_DIR)
	check(paths.size() >= 3, "the templates should be found: %s" % [paths])
	for path: String in paths:
		var original: String = FileAccess.get_file_as_string(path)
		var song: Song = Song.load_file(path)
		check(song != null, "%s should load" % path)
		if song == null:
			continue
		eq(song.warnings, PackedStringArray(), "%s loads without complaint" % path)
		var written: String = song.to_json()
		# Compared as data: the same names, numbers and notes in the same
		# order, whatever the spacing and however a whole number is written.
		check(JSON.parse_string(written) == JSON.parse_string(original), "%s is unchanged" % path)
		eq(Song.from_json(written).to_json(), written, "%s is stable once written" % path)


func test_a_song_saved_to_a_file_loads_back_the_same() -> void:
	var song: Song = Song.new()
	song.name = 'Round "trip"'
	song.tempo = 91.5
	song.swing = 0.35
	song.length = 32
	song.key = SongKey.new(9, "dorian")
	song.params["reverb_time"] = 2.25
	song.params["cutoff"] = 6000.0
	var keys: Track = song.track(&"keys")
	keys.patch = "Warm pad"
	keys.params["level"] = 0.2
	for pitch: int in [C, C + 4, C + 7]:
		keys.put(Note.new(17, pitch, 90, 12, 100))
	keys.put(Note.new(3, C + 12, 127, 64, 35))
	song.track(&"kick").put(Note.new(31, C, 1, 1, 50))

	var path: String = SCRATCH.path_join("round-trip.json")
	eq(song.save_file(path), OK, "the song is written")
	var loaded: Song = Song.load_file(path)
	check(loaded != null, "and read back")
	if loaded == null:
		return
	eq(loaded.warnings, PackedStringArray(), "without complaint")
	eq(loaded.name, song.name, "name")
	near(loaded.tempo, 91.5, 0.0, "tempo")
	near(loaded.swing, 0.35, 0.0, "swing")
	eq(loaded.length, 32, "length")
	check(loaded.key.same_as(song.key), "key")
	eq(loaded.params, song.params, "song parameters")
	var loaded_keys: Track = loaded.track(&"keys")
	eq(loaded_keys.patch, "Warm pad", "the patch label")
	eq(loaded_keys.params, keys.params, "track parameters")
	eq(loaded_keys.notes.size(), 4, "every note of the keys")
	for index: int in keys.notes.size():
		check(loaded_keys.notes[index].same_as(keys.notes[index]), "note %d" % index)
	var hit: Note = loaded.track(&"kick").note_at(31)
	check(hit != null and hit.velocity == 1 and hit.chance == 50, "the kick with its chance")
	eq(loaded.to_json(), song.to_json(), "the same file again")
	check(loaded.track(&"lead").is_empty(), "tracks that were not written are empty")


func test_a_song_file_with_mistakes_is_put_right_with_warnings() -> void:
	var seven: PackedStringArray = PackedStringArray()
	for pitch: int in range(C, C + 7):
		seven.append("[0, %d, 100, 1]" % pitch)
	var text: String = (
		"""{"format": 1, "name": "Broken", "tempo": "fast", "length": 16,
		"key": {"root": 14, "scale": "wobbly"},
		"params": {"cutoff": 900, "volume": "loud"},
		"tracks": [
			{"id": "organ", "notes": [[0, 60, 100, 1]]},
			{"id": "keys", "notes": [%s, [16, 60, 100, 1], [4, 300, 999, 1], [5, 60]]},
			{"id": "kick", "notes": [[2, 60, 100, 1], [2, 60, 90, 1]]}
		]}"""
		% ", ".join(seven)
	)
	var song: Song = Song.from_json(text)
	check(song != null, "a song with mistakes still loads")
	if song == null:
		return
	check(song.warnings.size() >= 6, "each kind of mistake is reported: %s" % [song.warnings])
	near(song.tempo, 120.0, 0.0, "a tempo that is not a number is left at the default")
	eq(song.key.scale, SongKey.DEFAULT_SCALE, "an unknown scale becomes the default")
	eq(song.key.root, 2, "the root is brought into the octave")
	eq(song.params, {"cutoff": 900.0}, "only numbers are kept")
	var keys: Track = song.track(&"keys")
	eq(keys.notes_at(0).size(), Song.NOTES_PER_STEP, "a step keeps as many notes as it can hold")
	check(keys.notes_at(5).is_empty(), "a note with missing numbers is left out")
	var clamped: Note = keys.notes_at(4)[0]
	eq([clamped.pitch, clamped.velocity], [127, 127], "values are clamped")
	eq(song.track(&"kick").note_at(2).velocity, 100, "a drum step holds one hit: the first")

	check(Song.from_json("not json at all") == null, "nonsense is not a song")
	check(Song.from_json("[1, 2, 3]") == null, "a list is not a song")
	check(Song.from_json('{"format": 2}') == null, "another format is not read")
	check(Song.load_file(SCRATCH.path_join("no-such-song.json")) == null, "nor a missing file")


func test_notes_on_a_track() -> void:
	var song: Song = Song.new()
	var keys: Track = song.track(&"keys")
	check(not keys.is_drum(), "the keys are a synth track")
	check(keys.put(Note.new(4, C + 7)) != null, "a note goes in")
	check(keys.put(Note.new(4, C)) != null, "and another on the same step")
	check(keys.put(Note.new(0, C + 4, 80, 8)) != null, "and an earlier one")
	eq(_cells(keys), [[0, C + 4], [4, C], [4, C + 7]], "notes are sorted by step, then pitch")
	eq(keys.notes_at(4).size(), 2, "both notes of step 4")
	check(keys.has_note(4, C) and not keys.has_note(4, C + 1), "found by step and pitch")

	var louder: Note = keys.put(Note.new(4, C, 120, 3, 40))
	eq(keys.notes.size(), 3, "the same step and pitch replaces")
	eq(keys.note_at(4, C).to_array(), [4, C, 120, 3, 40], "with the new values")
	check(keys.note_at(4, C) == louder, "put returns the note as stored")

	check(keys.note_over(5, C, 16) == louder, "a held note covers the steps after its first")
	check(keys.note_over(7, C, 16) == null, "and no further than its length")
	keys.put(Note.new(14, C + 2, 100, 4))
	check(keys.note_over(1, C + 2, 16) != null, "a note held over the loop point covers the start")
	check(keys.note_over(2, C + 2, 16) == null, "for as long as it lasts")
	eq(keys.pitch_range(), Vector2i(C, C + 7), "lowest and highest pitch")

	for pitch: int in range(40, 40 + Song.NOTES_PER_STEP):
		check(keys.put(Note.new(9, pitch)) != null, "six notes fit on a step")
	check(keys.put(Note.new(9, 90)) == null, "a seventh does not")
	check(keys.put(Note.new(9, 40, 50)) != null, "but one of the six can still be replaced")

	check(keys.remove(4, C), "a note is removed")
	check(not keys.remove(4, C), "once")
	check(keys.clear_step(9) and keys.notes_at(9).is_empty(), "a step is cleared")
	keys.clear()
	check(keys.is_empty() and keys.note_at(0, C + 4) == null, "and the whole track")

	var kick: Track = song.track(&"kick")
	check(kick.is_drum(), "the kick is a drum")
	kick.put(Note.new(2, 33, 100, 8))
	kick.put(Note.new(2, 72, 64, 1, 50))
	eq(kick.notes.size(), 1, "a drum step holds one hit")
	eq(kick.note_at(2).to_array(), [2, Note.DRUM_PITCH, 64, 1, 50], "without pitch or length")
	check(kick.remove(2) and kick.is_empty(), "removed by step alone")

	var wild: Note = Note.new(900, -5, 0, 0, 0)
	eq(wild.to_array(), [Song.MAX_STEPS - 1, 0, 1, 1, 1], "a note is clamped into range")


func test_the_key_knows_its_notes() -> void:
	var c_major: SongKey = SongKey.new(0, "major")
	for pitch: int in [C, 62, 64, 65, 67, 69, 71, C + 12, C - 12, 0, 127]:
		check(c_major.contains(pitch), "%d is in C major" % pitch)
	for pitch: int in [61, 63, 66, 68, 70, 1]:
		check(not c_major.contains(pitch), "%d is not in C major" % pitch)
	check(c_major.is_root(C) and c_major.is_root(C - 24) and not c_major.is_root(67), "roots")
	eq(c_major.degree(67), 4, "G is the fifth note of C major")
	eq(c_major.degree(66), -1, "F sharp is none of them")
	eq(c_major.pitches(C, C + 12), PackedInt32Array([60, 62, 64, 65, 67, 69, 71, 72]), "an octave")
	eq(c_major.nearest(61), 60, "the nearest note in key, the lower on a tie")
	eq(c_major.nearest(66), 65, "likewise")
	eq(c_major.nearest(64), 64, "a note in key stays")
	eq(c_major.label(), "C major", "its name")

	var a_minor: SongKey = SongKey.new(9, "minor")
	for pitch: int in [A, 59, 60, 62, 64, 65, 67]:
		check(a_minor.contains(pitch), "%d is in A minor" % pitch)
	check(not a_minor.contains(68), "G sharp is not in A natural minor")
	check(SongKey.new(9, "harmonic_minor").contains(68), "but it is in the harmonic minor")
	check(a_minor.is_root(A) and not a_minor.is_root(C), "A is the root")

	var pentatonic: SongKey = SongKey.new(9, "minor_pentatonic")
	eq(pentatonic.pitches(A, A + 12), PackedInt32Array([57, 60, 62, 64, 67, 69]), "five notes")
	eq(SongKey.new(3, "nonsense").scale, SongKey.DEFAULT_SCALE, "an unknown scale is major")
	eq(SongKey.new(-1).root, 11, "the root wraps into the octave")
	for wanted: String in ["major", "minor", "dorian", "mixolydian"]:
		check(wanted in SongKey.scale_names(), "there is a %s scale" % wanted)
	for wanted: String in ["major_pentatonic", "minor_pentatonic"]:
		check(wanted in SongKey.scale_names(), "there is a %s scale" % wanted)
	for scale: String in SongKey.scale_names():
		check(SongKey.SCALE_LABELS.has(scale), "%s has a label" % scale)
		eq(SongKey.SCALES[scale][0], 0, "%s starts on its root" % scale)
	eq(SongKey.pitch_name(60), "C4", "middle C")
	eq(SongKey.pitch_name(33), "A1", "a low A")
	eq(SongKey.pitch_name(70), "A#4", "a black key")


func test_the_chord_helper_builds_chords_from_the_key() -> void:
	var c_major: SongKey = SongKey.new(0, "major")
	eq(c_major.chord(C), PackedInt32Array([60, 64, 67]), "C major triad")
	eq(c_major.chord(62, SongKey.TRIAD), PackedInt32Array([62, 65, 69]), "D minor triad")
	eq(c_major.chord(71, SongKey.TRIAD), PackedInt32Array([71, 74, 77]), "B diminished triad")
	eq(c_major.chord(C, SongKey.SEVENTH), PackedInt32Array([60, 64, 67, 71]), "C major seventh")
	eq(c_major.chord(67, SongKey.SEVENTH), PackedInt32Array([67, 71, 74, 77]), "G seventh")
	eq(c_major.chord(62, SongKey.NINTH), PackedInt32Array([62, 65, 69, 72, 76]), "D minor ninth")
	eq(c_major.chord(C - 24, SongKey.NINTH), PackedInt32Array([36, 40, 43, 47, 50]), "any octave")

	var a_minor: SongKey = SongKey.new(9, "minor")
	eq(a_minor.chord(A), PackedInt32Array([57, 60, 64]), "A minor triad")
	eq(a_minor.chord(60, SongKey.TRIAD), PackedInt32Array([60, 64, 67]), "C major triad")
	eq(a_minor.chord(59, SongKey.TRIAD), PackedInt32Array([59, 62, 65]), "B diminished triad")
	eq(a_minor.chord(A, SongKey.SEVENTH), PackedInt32Array([57, 60, 64, 67]), "A minor seventh")
	eq(a_minor.chord(55, SongKey.SEVENTH), PackedInt32Array([55, 59, 62, 65]), "G seventh")
	eq(a_minor.chord(A, SongKey.NINTH), PackedInt32Array([57, 60, 64, 67, 71]), "A minor ninth")
	eq(a_minor.chord(62, SongKey.NINTH), PackedInt32Array([62, 65, 69, 72, 76]), "D minor ninth")

	# Whatever the scale, every note of a chord built on a note of the key is
	# in the key, and the chord rises from its root.
	for scale: String in SongKey.scale_names():
		var key: SongKey = SongKey.new(5, scale)
		for root: int in key.pitches(48, 60):
			for size: int in [SongKey.TRIAD, SongKey.SEVENTH, SongKey.NINTH]:
				var chord: PackedInt32Array = key.chord(root, size)
				eq(chord.size(), size, "%s chord on %d has %d notes" % [scale, root, size])
				eq(chord[0], root, "%s chord starts on its root" % scale)
				for index: int in chord.size():
					check(key.contains(chord[index]), "%s: %d is in key" % [scale, chord[index]])
					check(index == 0 or chord[index] > chord[index - 1], "%s chord rises" % scale)

	eq(c_major.chord(61), PackedInt32Array([61, 64, 67]), "a root outside the key keeps its place")
	eq(c_major.chord(125, SongKey.NINTH), PackedInt32Array([125]), "nothing above the top note")


func test_patches_are_found_by_kind() -> void:
	for kind: StringName in [Track.KICK, Track.SNARE, Track.HAT, Track.SYNTH]:
		var library: Array[Patch] = Patch.library(kind)
		check(library.size() >= 2, "there are %s patches" % kind)
		for patch: Patch in library:
			eq(patch.kind, kind, "%s is filed under its kind" % patch.name)
			check(not patch.name.is_empty(), "%s has a name" % patch.path)
			check(patch.params.size() > 4, "%s has a sound" % patch.name)
			check(Patch.find(kind, patch.name) != null, "%s is found by name" % patch.name)
	check(Patch.find(Track.SYNTH, "No such patch") == null, "an unknown name finds nothing")
	check(Patch.load_file("res://songs/empty.json") == null, "a song is not a patch")

	var patch: Patch = Patch.new()
	patch.name = "Test tone"
	patch.kind = Track.HAT
	patch.params = {"decay": 0.125, "tone": 9000.0}
	var path: String = SCRATCH.path_join("test-tone.json")
	eq(patch.save_file(path), OK, "a patch is written")
	var loaded: Patch = Patch.load_file(path)
	check(loaded != null, "and read back")
	if loaded != null:
		eq([loaded.name, loaded.kind], ["Test tone", Track.HAT], "with its name and kind")
		eq(loaded.params, patch.params, "and its values")
	eq(Song.file_name("Lo-fi  starter!"), "lo-fi-starter", "names become file names")
	eq(Song.file_name("???"), "untitled", "even when nothing is left")
	check(Patch.user_path(Track.HAT, "Test tone").ends_with("/hat/test-tone.json"), "by kind")


func _cells(track: Track) -> Array:
	var cells: Array = []
	for note: Note in track.notes:
		cells.append([note.step, note.pitch])
	return cells
