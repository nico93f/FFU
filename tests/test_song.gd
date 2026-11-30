extends TestCase
## The song as data: notes, tracks, the key and its chords, and the song,
## patch and kit files. Nothing here needs the engine to make a sound.

## Scratch files go here: inside the project, and ignored by git.
const SCRATCH: String = "res://.shots/tests"
const C: int = 60
const A: int = 57
## A song that uses everything iteration 3 added to a song file. The engine's
## own tests read the same file (audio/core/tests/songs.rs).
const FEEL: String = "res://tests/data/feel.json"
## A song of sections, for the renderer, with tracks of their own lengths.
const SECTIONS: String = "res://tests/data/sections.json"
## A song file as iteration 2 wrote them: six tracks, and notes of four or
## five numbers.
const OLD_SONG: String = """{
  "format": 1,
  "name": "From before",
  "tempo": 96,
  "swing": 0.2,
  "length": 32,
  "key": {"root": 2, "scale": "dorian"},
  "params": {"cutoff": 7000, "reverb_time": 2.5},
  "tracks": [
    {"id": "kick", "patch": "Dusty kick", "params": {"level": 0.8, "pitch": 52},
     "notes": [[0, 60, 110, 1], [10, 60, 96, 1, 60]]},
    {"id": "snare", "patch": "Rim", "params": {"body": 0.8}, "notes": [[4, 60, 100, 1]]},
    {"id": "hat", "patch": "Soft hat", "params": {"pan": 0.35, "metal": 0.5},
     "notes": [[2, 60, 100, 1], [6, 60, 64, 1, 50]]},
    {"id": "bass", "patch": "Round bass", "params": {"duck": 0.45},
     "notes": [[0, 38, 104, 6]]},
    {"id": "keys", "patch": "Dusty keys", "params": {"level": 0.21},
     "notes": [[0, 53, 92, 14], [0, 57, 88, 14], [16, 60, 84, 9, 70]]},
    {"id": "lead", "patch": "Soft lead", "params": {"pan": 0.25},
     "notes": [[6, 76, 92, 3]]}
  ]
}
"""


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


## What the booth's list and the instruments show of a template: a name of
## its own, a kit that exists, and for every track a sound that exists, so
## that the sound buttons have somewhere to step on from.
func test_shipped_songs_have_a_name_and_sounds_that_exist() -> void:
	var names: Array[String] = []
	for path: String in Song.list_files(Song.TEMPLATE_DIR):
		var song: Song = Song.load_file(path)
		check(song != null, "%s should load" % path)
		if song == null:
			continue
		check(not song.name.is_empty(), "%s has a name" % path)
		check(not song.name in names, "%s: no other template is called %s" % [path, song.name])
		names.append(song.name)
		check(Kit.find(song.kit) != null, "%s: the kit %s exists" % [path, song.kit])
		# The first set: the second (the stage's) is not in song files.
		for index: int in song.set_tracks(0):
			var track: Track = song.tracks[index]
			var found: bool = Patch.find(track.kind, track.patch) != null
			# A track the file does not list (the second cymbal, iteration 16's
			# package D) has the engine's own sound.
			var unlisted: bool = track.patch.is_empty() and track.params.is_empty()
			check(found or unlisted, "%s: the %s patch %s exists" % [path, track.id, track.patch])
		check(song.length % Song.STEPS_PER_BAR == 0, "%s is a whole number of bars long" % path)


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
	check(Song.from_json('{"format": 3}') == null, "another format is not read")
	check(Song.load_file(SCRATCH.path_join("no-such-song.json")) == null, "nor a missing file")


func test_a_song_has_the_tracks_the_engine_describes() -> void:
	var described: Array = GrooveboxStream.new().describe()["tracks"]
	var song: Song = Song.new()
	eq(song.tracks.size(), described.size(), "a track for every track of the engine")
	eq(Song.layout().size(), described.size(), "the layout is the engine's")
	var colors: Array[Color] = []
	var ids: Array[String] = []
	for index: int in described.size():
		var entry: Dictionary = described[index]
		var track: Track = song.tracks[index]
		ids.append(String(track.id))
		eq(String(track.id), entry["id"], "track %d has the engine's id" % index)
		eq(String(track.kind), entry["kind"], "%s has the engine's kind" % track.id)
		eq(track.color, entry["color"], "%s has the engine's colour" % track.id)
		eq(track.title, String(entry["label"]).to_upper(), "%s has a title" % track.id)
		eq(track.home_pitch, entry["home_pitch"], "%s has its home pitch" % track.id)
		eq(track.is_drum(), entry["kind"] != "synth", "%s knows whether it is a drum" % track.id)
		eq(song.track_index(track.id), index, "%s is found by its id" % track.id)
		check(not track.color in colors, "%s has a colour of its own" % track.id)
		colors.append(track.color)
		eq(track.set_index, entry["set"], "%s is in the engine's set" % track.id)
		eq(
			track.twin,
			(index + 12) % described.size(),
			"%s and its twin in the next set" % track.id
		)
		eq(song.tracks[track.twin].part_id, track.part_id, "%s is the same part" % track.id)
		eq(track.side, entry["side"], "%s is on the engine's side of the stage" % track.id)
	var drums: Array[String] = [
		"kick", "snare", "clap", "hat", "open_hat", "tom", "perc", "cymbal", "cymbal_b"
	]
	var synths: Array[String] = ["bass", "keys", "lead"]
	var first: Array[String] = drums + synths
	var others: Array[String] = []
	for number: int in [2, 3, 4]:
		for id: String in first:
			others.append("%s_%d" % [id, number])
	eq(
		ids,
		first + others,
		(
			"nine drums (a second cymbal since iteration 16's package D), then the bass, the keys and"
			+ " the lead; and three more sets"
		)
	)
	eq(song.drum_tracks(), [0, 1, 2, 3, 4, 5, 6, 7, 8] as Array[int], "the drums come first")
	eq(song.drum_tracks(1), [12, 13, 14, 15, 16, 17, 18, 19, 20] as Array[int], "in each set")
	eq(song.track(&"cymbal_b").kind, &"cymbal", "the second cymbal is a cymbal")
	eq(song.track(&"cymbal_b_2").part_id, &"cymbal_b", "and in another set the second cymbal")
	eq(Song.strips().size(), 16, "a strip for each part of each set")
	eq(song.strip_tracks(0), song.drum_tracks(), "the first drum machine's strip")
	eq(song.strip_tracks(5), [song.track_index(&"bass_2")] as Array[int], "the second bass's")
	eq(song.track(&"keys_3").part_id, &"keys", "a part of the third set is its part")
	eq(song.track(&"kick").side, Track.RIGHT, "the first set is the stage's right side")
	eq(song.track(&"kick_2").side, Track.LEFT, "the second its left")
	eq(song.track(&"keys_3").side, Track.RIGHT, "the third the right's again")
	eq(song.track(&"keys_4").side, Track.LEFT, "and the fourth the left's")
	eq(song.track(&"hat").chokes, &"open_hat", "the closed hat cuts off the open hat")
	eq(song.track(&"kick").chokes, &"", "and the kick cuts off nothing")
	eq(song.track(&"open_hat").title, "OPEN HAT", "a title is the label in capitals")
	eq(song.track(&"bass").home_pitch, 24, "the bass lives low")
	eq(song.track_index(&"cowbell"), -1, "a track the engine does not have is not found")


func test_a_note_can_be_nudged_and_repeated() -> void:
	var note: Note = Note.new(3, C, 90, 2, 80, -20, 3)
	eq([note.nudge, note.repeat], [-20, 3], "a note keeps its nudge and its repeats")
	eq(note.to_array(), [3, C, 90, 2, 80, -20, 3], "and writes them after the chance")
	# A note is written only as long as it needs to be.
	eq(Note.new(3, C, 90, 2).to_array(), [3, C, 90, 2], "a plain note")
	eq(Note.new(3, C, 90, 2, 50).to_array(), [3, C, 90, 2, 50], "one with a chance")
	eq(Note.new(3, C, 90, 2, 100, 5).to_array(), [3, C, 90, 2, 100, 5], "a nudged one")
	eq(Note.new(3, C, 90, 2, 100, 0, 2).to_array(), [3, C, 90, 2, 100, 0, 2], "a repeated one")
	var plain: Note = Note.new(3, C, 90, 2)
	eq([plain.nudge, plain.repeat], [0, 1], "a note is on its step, once, unless told otherwise")

	var wild: Note = Note.new(0, C, 100, 1, 100, -99, 99)
	eq([wild.nudge, wild.repeat], [-Note.MAX_NUDGE, Note.MAX_REPEAT], "both are clamped")
	eq(Note.new(0, C, 100, 1, 100, 99, 0).to_array(), [0, C, 100, 1, 100, 50], "at both ends")
	check(note.same_as(note.copy()), "a copy is the same note")
	check(not note.same_as(Note.new(3, C, 90, 2, 80, -19, 3)), "another nudge is another note")
	check(not note.same_as(Note.new(3, C, 90, 2, 80, -20, 2)), "and so is another repeat")
	eq(note.moved_to(9).to_array(), [9, C, 90, 2, 80, -20, 3], "a note can be moved whole")

	# A drum hit has no length of its own, its pitch is its tune (iteration
	# 16, package D), and it keeps these.
	var song: Song = Song.new()
	var stored: Note = song.track(&"snare").put(Note.new(4, 72, 110, 8, 100, 15, 2))
	eq(stored.to_array(), [4, 72, 110, 1, 100, 15, 2], "a flam on the snare, an octave up")


func test_old_song_files_still_load() -> void:
	var song: Song = Song.from_json(OLD_SONG)
	check(song != null, "a song from before the drums grew still loads")
	if song == null:
		return
	eq(song.warnings, PackedStringArray(), "without complaint")
	eq(song.tracks.size(), Song.layout().size(), "into a song with every track there is now")
	eq([song.name, song.length, song.key.label()], ["From before", 32, "D dorian"], "the song")
	near(song.tempo, 96.0, 0.0, "its tempo")
	near(song.swing, 0.2, 0.0, "its swing")
	eq(song.params, {"cutoff": 7000.0, "reverb_time": 2.5}, "its parameters")
	eq(song.kit, "", "it names no kit")
	# Tracks are matched by id, wherever they now sit.
	eq(song.track(&"kick").note_at(10).to_array(), [10, 60, 96, 1, 60], "the kick's notes")
	eq(song.track(&"hat").notes.size(), 2, "the hat's")
	eq(song.track(&"hat").patch, "Soft hat", "its patch label")
	eq(song.track(&"hat").params, {"pan": 0.35, "metal": 0.5}, "and its parameters")
	eq(song.track(&"bass").note_at(0, 38).length, 6, "the bass line")
	eq(song.track(&"keys").notes_at(0).size(), 2, "the keys' chord")
	eq(song.track(&"keys").note_at(16, 60).chance, 70, "a note with a chance")
	eq(song.track(&"lead").note_at(6, 76).velocity, 92, "the lead")
	for id: StringName in [&"clap", &"open_hat", &"tom", &"perc", &"cymbal"]:
		var added: Track = song.track(id)
		check(added.is_empty() and added.params.is_empty(), "%s is there, and empty" % id)
	for track: Track in song.tracks:
		for note: Note in track.notes:
			eq([note.nudge, note.repeat], [0, 1], "an old note is plain")
	# Written again it is the same song, and still has no need of the new
	# fields.
	var again: Song = Song.from_json(song.to_json())
	check(JSON.parse_string(again.to_json()) == JSON.parse_string(OLD_SONG), "it is unchanged")


func test_a_song_with_feel_is_written_back_exactly() -> void:
	var text: String = FileAccess.get_file_as_string(FEEL)
	var song: Song = Song.load_file(FEEL)
	check(song != null, "the song loads")
	if song == null:
		return
	eq(song.warnings, PackedStringArray(), "without complaint")
	# Byte for byte: so what the game saves is what the engine's own reader
	# is tested on, and the two play the same song.
	eq(song.to_json(), text, "it is written back exactly as it was")
	eq(song.track(&"hat").note_at(2).nudge, -12, "an early hat")
	eq(song.track(&"hat").note_at(14).repeat, 3, "a triplet on the hat")
	eq(song.track(&"snare").note_at(12).to_array(), [12, 60, 105, 1, 100, 0, 2], "a drag")
	eq(song.track(&"tom").note_at(15).to_array(), [15, 60, 100, 1, 100, -20, 2], "a tom pickup")
	eq(song.track(&"keys").note_at(8, 64).to_array(), [8, 64, 90, 4, 80, -10, 2], "a synth note")
	near(song.track(&"hat").params["swing"], 0.3, 0.0, "a track's own swing")
	near(song.track(&"snare").params["offset"], 0.08, 0.0, "a lazy snare")
	near(song.track(&"perc").params["mute"], 1.0, 0.0, "a muted track")
	near(song.params["fill_length"], 4.0, 0.0, "how long a fill is")
	near(song.params["roll_rate"], 5.0, 0.0, "how fast a roll is")

	# Numbers that are out of range are put right, and said to be.
	var wrong: String = text.replace("[2, 60, 90, 1, 100, -12]", "[2, 60, 90, 1, 100, -80, 40]")
	check(wrong != text, "the file has the note this test changes")
	var fixed: Song = Song.from_json(wrong)
	eq(fixed.track(&"hat").note_at(2).to_array(), [2, 60, 90, 1, 100, -50, 8], "clamped")
	eq(fixed.warnings.size(), 1, "and reported: %s" % [fixed.warnings])
	var long: String = text.replace("[7, 60, 80, 1]", "[7, 60, 80, 1, 100, 0, 1, 5]")
	check(
		Song.from_json(long).track(&"open_hat").is_empty(),
		"a note with too many numbers is not one"
	)


func test_a_track_can_have_a_length_of_its_own() -> void:
	# A song of sections (for the renderer) is read by the game as where it
	# starts: its own tracks, one of them a bar long under four.
	var song: Song = Song.load_file(SECTIONS)
	check(song != null, "the file loads")
	if song == null:
		return
	eq(song.warnings, PackedStringArray(), "cleanly")
	eq(song.length, 64, "four bars")
	eq(song.track(&"hat").length, 16, "the hat loops one of them")
	eq(song.track(&"keys").length, 64, "the keys all four")
	var text: String = song.to_json()
	check(text.contains('"length": 16,'), "and the hat says so when written: %s" % text)
	var again: Song = Song.from_json(text)
	eq(again.track(&"hat").length, 16, "read back the same")
	eq(again.to_json(), text, "and written the same")

	# The song is as long as its longest track; the song-wide length sets
	# all of them.
	song.set_track_length(song.track_index(&"bass"), 32)
	eq(song.length, 64, "a shorter track changes nothing else")
	song.length = 32
	for track: Track in song.tracks:
		eq(track.length, 32, "%s follows the song-wide length" % track.id)
	# A note past its own track's end is left out, with a warning.
	var bad: Song = Song.from_json(
		(
			'{"format": 1, "length": 64, "tracks": [{"id": "hat", "length": 16,'
			+ ' "notes": [[20, 60, 100, 1], [2, 60, 100, 1]]}]}'
		)
	)
	eq(bad.track(&"hat").notes.size(), 1, "a hat on step 20 of a 16-step track is left out")
	eq(bad.warnings.size(), 1, "and said so: %s" % bad.warnings)


func test_kits_name_a_patch_for_every_drum() -> void:
	var kits: Array[Kit] = Kit.library()
	var names: Array[String] = []
	var drums: Array[Track] = []
	var song: Song = Song.new()
	for index: int in song.drum_tracks():
		drums.append(song.tracks[index])
	for kit: Kit in kits:
		names.append(kit.name)
		eq(kit.patches.size(), drums.size(), "%s has a sound for every drum" % kit.name)
		for drum: Track in drums:
			check(kit.patches.has(drum.id), "%s has a %s" % [kit.name, drum.id])
			var patch: Patch = Patch.find(drum.kind, kit.patches.get(drum.id, ""))
			check(patch != null, "%s: the %s patch exists" % [kit.name, drum.id])
	check("Dusty" in names and "Punchy" in names, "the two kits are found: %s" % [names])
	eq(Kit.find("Dusty").patches[&"kick"], "Dusty kick", "a kit is found by name")
	check(Kit.find("No such kit") == null, "an unknown name finds nothing")
	check(Kit.load_file("res://songs/empty.json") == null, "a song is not a kit")
	for drum: Track in drums:
		check(Patch.library(drum.kind).size() >= 2, "there are %s patches to choose from" % drum.id)

	var kit: Kit = Kit.new()
	kit.name = "Test kit"
	kit.patches = {&"kick": "Dusty kick", &"tom": "Punchy tom"}
	var path: String = SCRATCH.path_join("test-kit.json")
	eq(kit.save_file(path), OK, "a kit is written")
	var loaded: Kit = Kit.load_file(path)
	check(loaded != null, "and read back")
	if loaded != null:
		eq([loaded.name, loaded.patches], ["Test kit", kit.patches], "with its name and patches")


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
	eq(kick.note_at(2).pitch, Note.DRUM_PITCH - Note.MAX_TUNE, "tuned two octaves down at most")
	kick.put(Note.new(2, 72, 64, 1, 50))
	eq(kick.notes.size(), 1, "a drum step holds one hit")
	eq(kick.note_at(2).to_array(), [2, 72, 64, 1, 50], "its pitch its tune, without length")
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
	var kinds: Array[StringName] = []
	for track: Track in Song.new().tracks:
		if not track.kind in kinds:
			kinds.append(track.kind)
	eq(kinds.size(), 9, "every drum is a kind of its own, and the synths share one")
	for kind: StringName in kinds:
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


## The sounds the user kept from the listening page are in the game, and the
## lists are shelved: by sort of sound, the common ones first in each.
func test_the_kept_sounds_are_shelved_by_sort_and_the_common_ones_first() -> void:
	var kinds: Array[StringName] = []
	for track: Track in Song.new().tracks:
		if not track.kind in kinds:
			kinds.append(track.kind)
	var highest: int = -1
	for kind: StringName in kinds:
		var library: Array[Patch] = Patch.library(kind)
		var last: int = -1
		var groups: Array[String] = []
		for patch: Patch in library:
			check(patch.group in Patch.GROUPS, "%s is filed under a known sort" % patch.name)
			check(patch.rarity in Patch.RARITIES, "%s says how rare it is" % patch.name)
			var rank: int = Patch.shelf_rank(Patch.GROUPS, patch.group, patch.rarity)
			check(rank >= last, "%s comes after the sounds before it" % patch.name)
			last = rank
			highest = maxi(highest, rank)
			if groups.is_empty() or groups[-1] != patch.group:
				check(not patch.group in groups, "the %ss of %s are together" % [patch.group, kind])
				groups.append(patch.group)
	var synths: Array[String] = _names(Patch.library(Track.SYNTH))
	for name: String in ["Thumb upright", "Suitcase Rhodes", "Drift pad", "Hum pad", "Theremin"]:
		check(name in synths, "%s, from the listening page, can be chosen" % name)
	check(synths.find("Round bass") < synths.find("Wobble bass"), "a plain bass before a wild one")
	check(synths.find("Wobble bass") < synths.find("Warm pad"), "and the basses before the pads")
	var rides: Array[String] = _names(Patch.library(&"cymbal"))
	check("Lo-fi ride" in rides and "Jazz ride" in rides, "the rides made again: %s" % [rides])

	var kits: Array[Kit] = Kit.library()
	var last_kit: int = -1
	var kit_names: Array[String] = []
	for kit: Kit in kits:
		kit_names.append(kit.name)
		check(kit.group in Kit.GROUPS and kit.rarity in Patch.RARITIES, "%s is shelved" % kit.name)
		var rank: int = Patch.shelf_rank(Kit.GROUPS, kit.group, kit.rarity)
		check(rank >= last_kit, "%s comes after the kits before it" % kit.name)
		last_kit = rank
	for name: String in ["Vinyl", "Brushes", "Warehouse", "Hand percussion", "Chip"]:
		check(name in kit_names, "the %s kit can be chosen" % name)
	var lofi: Kit = Kit.find("Dusty")
	eq(lofi.patches[&"cymbal"], "Lo-fi ride", "the lo-fi kits ride the new ride")
	eq(Kit.find("Brushes").patches[&"cymbal"], "Jazz ride", "and the brushes the jazz one")
	var ride: Patch = Patch.find(&"cymbal", "Lo-fi ride")
	check(ride.params.get("ping", 0.0) > 0.0, "which pings like metal")

	# A patch or kit the player saves is listed after the shipped ones, as it
	# was: it has no sort of its own.
	var mine: Patch = Patch.new()
	mine.params = {"level": 0.5}
	check(Patch.shelf_rank(Patch.GROUPS, mine.group, mine.rarity) > highest, "and goes last")


func _names(library: Array) -> Array[String]:
	var names: Array[String] = []
	for item: Object in library:
		names.append(str(item.get("name")))
	return names


func _cells(track: Track) -> Array:
	var cells: Array = []
	for note: Note in track.notes:
		cells.append([note.step, note.pitch])
	return cells
