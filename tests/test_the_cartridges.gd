extends TestCase
## Cartridges: the file, fitting into a key, pouring into the instruments and
## capturing them through the real `Music`, the library and random finds.
##
## Every cartridge here is built in code, so nothing depends on what ships in
## `cartridges/`, except the last test, which only asks that every shipped
## file reads cleanly.

const SCRATCH: String = "res://.shots/tests/cartridges"
## A minor and its neighbours.
const A_MINOR: Array = [9, "minor"]
const KICK: StringName = &"kick"
const SNARE: StringName = &"snare"
const HAT: StringName = &"hat"

# --- building cartridges in code ---


## Every parameter a track has, at its default, from the engine's own
## description: what a cartridge captured from a fresh track would hold.
func _defaults(track: int) -> Dictionary[String, float]:
	var values: Dictionary[String, float] = {}
	for info: Dictionary in Music.describe()["tracks"][track]["params"]:
		values[info["name"]] = info["default"]
	return values


## A two-bar drum loop on the kick, snare and hat, with a ghost note, a flam
## and a lazy hat, and every knob written out.
func _drums() -> Cartridge:
	var cartridge: Cartridge = Cartridge.new()
	cartridge.kind = Cartridge.DRUMS
	cartridge.name = "Test breaks"
	cartridge.genre = "test"
	cartridge.bars = 2
	cartridge.kit = "Test kit"
	cartridge.song_params = {"tempo": 84.0, "swing": 0.45, "fill_length": 4.0, "roll_rate": 5.0}
	var song: Song = Music.song
	for track: int in song.drum_tracks():
		var part: Cartridge.Part = Cartridge.Part.new()
		part.patch = "Test %s" % song.tracks[track].id
		part.params = _defaults(track)
		cartridge.parts[song.tracks[track].id] = part
	cartridge.parts[KICK].params["level"] = 0.81
	cartridge.parts[KICK].params["decay"] = 0.4
	cartridge.parts[SNARE].params["offset"] = 0.125
	cartridge.parts[HAT].params["pan"] = 0.3
	cartridge.parts[HAT].params["swing"] = 0.2
	for step: int in [0, 10, 16, 23, 26]:
		cartridge.parts[KICK].notes.append(Note.new(step, Note.DRUM_PITCH, 110 - step))
	cartridge.parts[SNARE].notes.append(Note.new(4, Note.DRUM_PITCH, 100))
	cartridge.parts[SNARE].notes.append(Note.new(7, Note.DRUM_PITCH, 34, 1, 60, 12))
	cartridge.parts[SNARE].notes.append(Note.new(12, Note.DRUM_PITCH, 104, 1, 100, 0, 2))
	cartridge.parts[SNARE].notes.append(Note.new(20, Note.DRUM_PITCH, 100))
	cartridge.parts[SNARE].notes.append(Note.new(28, Note.DRUM_PITCH, 104))
	for step: int in range(0, 32, 2):
		cartridge.parts[HAT].notes.append(
			Note.new(step, Note.DRUM_PITCH, 90 if step % 4 == 0 else 60)
		)
	return cartridge


## A one-bar bass line in A minor with a blue note (an E flat, outside the
## scale) and a long note, on the bass track's own sound.
func _bass(bars: int = 1) -> Cartridge:
	var cartridge: Cartridge = Cartridge.new()
	cartridge.kind = Cartridge.BASS
	cartridge.name = "Test bass"
	cartridge.genre = "test"
	cartridge.bars = bars
	cartridge.key = SongKey.new(A_MINOR[0], A_MINOR[1])
	cartridge.changes = "i9 | iv9"
	var part: Cartridge.Part = Cartridge.Part.new()
	part.patch = "Test bass sound"
	var track: int = Music.song.track_index(&"bass")
	part.params = _defaults(track)
	part.params["cutoff"] = 420.0
	part.params["duck"] = 0.6
	# A1, C2, E flat 2 (the blue note), E2 held, G2 nudged and twice.
	var notes: Array[Note] = [
		Note.new(0, 33, 110, 3),
		Note.new(3, 36, 80, 1, 70),
		Note.new(6, 39, 90, 1),
		Note.new(7, 40, 100, 6),
		Note.new(14, 43, 70, 2, 100, -10, 2),
	]
	for bar: int in bars:
		for note: Note in notes:
			# Later bars are a fourth higher, so the loop does not repeat
			# itself bar by bar.
			part.notes.append(
				Note.new(
					note.step + bar * 16,
					note.pitch + 5 * bar,
					note.velocity,
					note.length,
					note.chance,
					note.nudge,
					note.repeat
				)
			)
	cartridge.parts[Cartridge.BASS] = part
	return cartridge


## A plain song in a key, four bars long, with a few notes on every track so
## that pouring has something to replace.
func _song(root: int, scale: String, length: int = 64) -> Song:
	var song: Song = Song.new()
	song.name = "Cartridge test"
	song.tempo = 100.0
	song.length = length
	song.key = SongKey.new(root, scale)
	for index: int in song.tracks.size():
		song.tracks[index].put(Note.new(5, 60 + index, 77, 1))
		song.tracks[index].params["level"] = 0.123
		song.tracks[index].patch = "Before"
	return song


func _pitches(track: StringName) -> Array[int]:
	var found: Array[int] = []
	for note: Note in Music.song.track(track).notes:
		found.append(note.pitch)
	return found


# --- the file ---


func test_a_cartridge_file_round_trips() -> void:
	for cartridge: Cartridge in [_drums(), _bass(2)]:
		var text: String = cartridge.to_json()
		var read: Cartridge = Cartridge.from_json(text)
		check(read != null, "%s reads back" % cartridge.name)
		if read == null:
			continue
		eq(read.warnings, PackedStringArray(), "%s without complaint" % cartridge.name)
		check(read.same_as(cartridge), "%s holds the same" % cartridge.name)
		eq(read.to_json(), text, "%s writes the same file again" % cartridge.name)
		var path: String = SCRATCH.path_join("round-trip-%s.json" % cartridge.kind)
		eq(cartridge.save_file(path), OK, "%s is written" % cartridge.name)
		var loaded: Cartridge = Cartridge.load_file(path)
		check(loaded != null and loaded.same_as(cartridge), "%s loads back" % cartridge.name)
		eq(loaded.path if loaded != null else "", path, "and knows where it came from")
	var bass: Cartridge = Cartridge.from_json(_bass().to_json())
	eq(bass.key.root, 9, "a melodic cartridge keeps the key it was written in")
	eq(bass.key.scale, "minor", "and its scale")
	eq(bass.changes, "i9 | iv9", "and the chords it was written over")
	var drums: Cartridge = Cartridge.from_json(_drums().to_json())
	near(drums.song_params["tempo"], 84.0, 0.0, "a drum cartridge keeps the tempo")
	near(drums.song_params["swing"], 0.45, 0.0, "and the swing")
	eq(drums.kit, "Test kit", "and the kit's name")
	var flam: Note = drums.parts[SNARE].notes[2]
	eq([flam.step, flam.velocity, flam.repeat], [12, 104, 2], "a hit keeps its repeats")
	var ghost: Note = drums.parts[SNARE].notes[1]
	eq([ghost.chance, ghost.nudge], [60, 12], "and its chance and nudge")


func test_melodic_notes_are_steps_of_the_scale_it_was_written_in() -> void:
	var text: String = """{"format": 1, "for": "lead", "name": "By hand", "bars": 1,
		"key": {"root": 9, "scale": "minor"},
		"tracks": {"lead": {"patch": "", "params": {}, "notes": [
			[0, 0, 1, 0, 100, 4],
			[4, 6, 1, 1, 90, 2, 50],
			[8, 2, 3, 0, 80, 1, 100, -20, 3],
			[12, 7, 1, 0, 70, 1]
		]}}}"""
	var cartridge: Cartridge = Cartridge.from_json(text)
	check(cartridge != null, "a cartridge written by hand reads")
	if cartridge == null:
		return
	eq(cartridge.warnings, PackedStringArray(), "without complaint")
	var notes: Array[Note] = cartridge.parts[Cartridge.LEAD].notes
	eq(notes.size(), 4, "every note")
	eq(notes[0].pitch, 33, "the root in octave 1 of A minor is A1")
	eq(notes[1].pitch, 44, "the seventh degree, a semitone up, is G sharp 2: outside the scale")
	eq(notes[2].pitch, 60, "the third degree in octave 3 is C4")
	eq([notes[2].nudge, notes[2].repeat], [-20, 3], "a note keeps its nudge and repeats")
	eq(notes[3].pitch, 45, "a degree past the scale counts on into the next octave")
	eq(cartridge.to_json().count("[4, 6, 1, 1, 90, 2, 50]"), 1, "and is written as it was read")


func test_every_pitch_is_a_step_of_every_scale_and_back() -> void:
	for scale: String in SongKey.scale_names():
		for root: int in SongKey.NOTES_PER_OCTAVE:
			var in_key: SongKey = SongKey.new(root, scale)
			var wrong: int = 0
			for pitch: int in range(0, Note.MAX_PITCH + 1):
				var step: Array[int] = Cartridge.as_degree(pitch, in_key)
				var back: int = Cartridge.from_degree(step[0], step[1], step[2], in_key)
				var inside: bool = in_key.contains(pitch) == (step[2] == 0)
				if back != pitch or step[2] < 0 or step[2] > 2 or not inside:
					wrong += 1
			eq(wrong, 0, "%s: every pitch as a degree and back" % in_key.label())


func test_a_cartridge_with_mistakes_is_put_right_with_warnings() -> void:
	var text: String = """{"format": 1, "for": "drums", "name": 7, "bars": 9,
		"params": {"tempo": 90, "cutoff": 300, "swing": "lots"},
		"tracks": {
			"kick": {"patch": "K", "params": {"level": 0.5}, "notes": [[0, 100], [0, 90],
				[130, 100], [3], [5, 100, 100, 0, 1, 9, 2], [6, "loud"]]},
			"snare": "not a track"
		}}"""
	var cartridge: Cartridge = Cartridge.from_json(text)
	check(cartridge != null, "a cartridge with mistakes still reads")
	if cartridge == null:
		return
	check(cartridge.warnings.size() >= 5, "each mistake is reported: %s" % [cartridge.warnings])
	eq(cartridge.bars, Cartridge.MAX_BARS, "the bars are clamped")
	eq(cartridge.name, "", "a name that is not text is left out")
	eq(cartridge.song_params, {"tempo": 90.0}, "only the knobs a drum cartridge holds")
	eq(cartridge.parts[KICK].notes.size(), 1, "a step holds one hit, and bad hits are left out")
	eq(cartridge.parts[KICK].notes[0].velocity, 100, "the first hit on a step is kept")
	check(not cartridge.parts.has(SNARE), "a track that is not an object is left out")
	check(
		Cartridge.from_json('{"format": 1, "for": "kazoo"}') == null, "an unknown kind is not one"
	)
	check(Cartridge.from_json('{"format": 2, "for": "bass"}') == null, "nor another format")
	check(Cartridge.from_json("[]") == null, "nor a list")
	check(Cartridge.load_file(SCRATCH.path_join("nothing-here.json")) == null, "nor no file")
	var stray: Cartridge = Cartridge.from_json(
		(
			'{"format": 1, "for": "bass", "bars": 1, "key": {"root": 0, "scale": "major"},'
			+ ' "tracks": {"bass": {"notes": []}, "keys": {"notes": []}}}'
		)
	)
	eq(stray.parts.keys(), [Cartridge.BASS], "a synth cartridge holds its own track only")


# --- fitting ---


func test_a_cartridge_fits_a_key_by_moving_whole() -> void:
	var a_minor: SongKey = SongKey.new(9, "minor")
	var cases: Array[Array] = [
		[a_minor, 0, "into itself, nowhere"],
		[SongKey.new(0, "minor"), 3, "into C minor, root to root: up 3"],
		[SongKey.new(4, "minor"), -5, "into E minor, the shorter way: down 5"],
		[SongKey.new(3, "minor"), 6, "into D sharp minor: up 6, not down 6"],
		[SongKey.new(0, "major"), 0, "into C major, the same notes: nowhere"],
		[SongKey.new(2, "dorian"), 0, "into D dorian, the same notes: nowhere"],
		[SongKey.new(4, "dorian"), 2, "into E dorian: up 2, to B minor, E dorian's notes"],
		[SongKey.new(9, "major"), -3, "into A major: down 3, to F sharp minor"],
		[SongKey.new(9, "harmonic_minor"), 0, "harmonic minor counts as minor"],
		[SongKey.new(0, "minor_pentatonic"), 3, "a minor pentatonic counts as minor"],
		[SongKey.new(0, "major_pentatonic"), 0, "a major pentatonic counts as major"],
	]
	for case: Array in cases:
		eq(Cartridge.shift_to(a_minor, case[0]), case[1], case[2])
	var bass: Cartridge = _bass()
	var in_c: Array[int] = []
	for note: Note in bass.fitted(Cartridge.BASS, SongKey.new(0, "minor")):
		in_c.append(note.pitch)
	eq(in_c, [36, 39, 42, 43, 46] as Array[int], "every note moves, the blue note with them")
	var drums: Cartridge = _drums()
	var hits: Array[Note] = drums.fitted(KICK, SongKey.new(4, "minor"))
	eq(hits[0].pitch, Note.DRUM_PITCH, "a drum hit has no pitch to move")


func test_pouring_fits_the_notes_to_the_song_key_and_mode() -> void:
	var slot: CartridgeSlot = CartridgeSlot.new()
	var bass: Cartridge = _bass()
	var written: Array[int] = [33, 36, 39, 40, 43]
	var cases: Array[Array] = [
		[9, "minor", 0, "A minor"],
		[0, "minor", 3, "C minor"],
		[0, "major", 0, "C major, A minor's notes"],
		[7, "dorian", 5, "G dorian, whose notes are D minor's"],
	]
	for case: Array in cases:
		Music.load_song(_song(case[0], case[1]))
		check(slot.pour(bass), "the bass line pours into %s" % case[3])
		# Written once: the track loops its one bar.
		var wanted: Array[int] = []
		for pitch: int in written:
			wanted.append(pitch + case[2])
		wanted.sort()
		var heard: Array[int] = _pitches(&"bass")
		heard.sort()
		eq(heard, wanted, "in %s every note is moved by %d" % [case[3], case[2]])
	Music.open_song(Music.DEFAULT_SONG)


# --- pouring and capturing ---


func test_pouring_replaces_every_setting_of_the_instrument() -> void:
	var song: Song = _song(9, "minor", 32)
	song.tempo = 133.0
	song.swing = 0.0
	song.kit = "Before"
	for track: int in song.drum_tracks():
		song.tracks[track].params["pan"] = -0.7
		song.tracks[track].params["mute"] = 1.0
		song.tracks[track].params["offset"] = -0.25
	Music.load_song(song)
	var slot: CartridgeSlot = CartridgeSlot.new()
	var drums: Cartridge = _drums()
	# Something the cartridge does not say goes back to the track's default.
	drums.parts[SNARE].params.erase("decay")
	check(slot.pour(drums), "the drums pour in")
	eq(slot.warnings, PackedStringArray(), "with nothing left out")
	near(Music.song.tempo, 84.0, 0.0, "the tempo is the cartridge's")
	near(Music.song.swing, 0.45, 0.0001, "and the swing")
	near(Music.get_param("fill_length"), 4.0, 0.0, "and the fill length")
	near(Music.get_param("roll_rate"), 5.0, 0.0, "and the roll rate")
	eq(Music.song.kit, "Test kit", "the kit's name is the cartridge's")
	for track: int in Music.song.drum_tracks():
		var id: StringName = Music.song.tracks[track].id
		var part: Cartridge.Part = drums.parts[id]
		eq(Music.song.tracks[track].patch, part.patch, "%s takes the sound's name" % id)
		for info: Dictionary in Music.describe()["tracks"][track]["params"]:
			var param: String = info["name"]
			var wanted: float = part.params.get(param, info["default"])
			near(Music.get_param(param, track), wanted, 0.0001, "%s.%s" % [id, param])
		var steps: Array[int] = []
		for note: Note in Music.song.tracks[track].notes:
			steps.append(note.step)
		var cartridge_steps: Array[int] = []
		for note: Note in part.notes:
			cartridge_steps.append(note.step)
		eq(steps, cartridge_steps, "%s plays the cartridge's hits and nothing else" % id)
	check(not Music.is_muted(Music.song.track_index(HAT)), "a muted drum is heard again")
	var flam: Note = Music.song.track(SNARE).note_at(12)
	eq(flam.repeat if flam != null else 0, 2, "hits keep their repeats")
	var ghost: Note = Music.song.track(SNARE).note_at(7)
	eq([ghost.chance, ghost.nudge] if ghost != null else [], [60, 12], "and chance and nudge")
	for id: StringName in [&"bass", &"keys", &"lead"]:
		var other: Track = Music.song.track(id)
		eq(other.notes.size(), 1, "the %s keeps its notes" % id)
		near(other.params["level"], 0.123, 0.0, "and its knobs")
		eq(other.patch, "Before", "and its sound")
	eq(Music.song.key.label(), "A minor", "the key is the song's")
	Music.open_song(Music.DEFAULT_SONG)


func test_pouring_then_capturing_gives_back_the_same_cartridge() -> void:
	var slot: CartridgeSlot = CartridgeSlot.new()
	Music.load_song(_song(9, "minor"))
	var drums: Cartridge = _drums()
	drums.author = "Someone"
	check(slot.pour(drums), "the drums pour in")
	var again: Cartridge = slot.capture(Cartridge.DRUMS, drums.name, "Someone", "test")
	check(again != null, "the drums are captured")
	if again != null:
		eq(again.bars, 2, "two bars, though the song is four")
		check(
			again.same_as(drums), "the same cartridge:\n%s\n%s" % [again.to_json(), drums.to_json()]
		)

	for bars: int in [1, 3, 4]:
		var bass: Cartridge = _bass(bars)
		check(slot.pour(bass), "a bass line of %d bars pours in" % bars)
		var captured: Cartridge = slot.capture(Cartridge.BASS, bass.name, Cartridge.FOUND, "test")
		if captured == null:
			check(false, "and is captured")
			continue
		captured.changes = bass.changes
		eq(captured.bars, bars, "%d bars come back as %d" % [bars, bars])
		check(captured.same_as(bass), "the same %d-bar cartridge" % bars)

	# A lead poured into the keys, and captured from the keys as a lead.
	var lead: Cartridge = _bass()
	lead.kind = Cartridge.LEAD
	lead.parts[Cartridge.LEAD] = lead.parts[Cartridge.BASS]
	lead.parts.erase(Cartridge.BASS)
	var keys: int = Music.song.track_index(&"keys")
	check(slot.pour(lead, keys), "a lead pours into the keys")
	eq(Music.song.track(&"lead").notes.size(), 1, "and leaves the lead alone")
	var from_keys: Cartridge = slot.capture(
		Cartridge.LEAD, lead.name, Cartridge.FOUND, "test", keys
	)
	if from_keys != null:
		from_keys.changes = lead.changes
	check(from_keys != null and from_keys.same_as(lead), "and comes back the same from there")
	check(not slot.pour(lead, Music.song.track_index(KICK)), "a lead does not go into a drum")

	# Captured from a song in another key, the notes are kept as they sound
	# and the key is the song's.
	Music.load_song(_song(0, "minor"))
	slot.pour(_bass())
	var in_c: Cartridge = slot.capture(Cartridge.BASS, "In C", Cartridge.PLAYER)
	eq(in_c.key.label(), "C minor", "a capture is in the song's key")
	var pitches: Array[int] = []
	for note: Note in in_c.parts[Cartridge.BASS].notes:
		pitches.append(note.pitch)
	eq(pitches, [36, 39, 42, 43, 46] as Array[int], "with the notes as they sound")
	check(
		in_c.to_json().contains("[6, 3, 2, 1, 90, 1]"),
		"the blue note is an offset: %s" % in_c.to_json()
	)
	Music.open_song(Music.DEFAULT_SONG)


func test_a_cartridge_loops_its_own_bars_and_a_longer_one_makes_the_song_longer() -> void:
	var slot: CartridgeSlot = CartridgeSlot.new()
	Music.load_song(_song(9, "minor", 64))
	var bass: int = Music.song.track_index(&"bass")
	slot.pour(_bass(1))
	var steps: Array[int] = []
	for note: Note in Music.song.tracks[bass].notes:
		if note.pitch == 33:
			steps.append(note.step)
	eq(steps, [0] as Array[int], "one bar is written once")
	eq(Music.song.tracks[bass].length, Song.STEPS_PER_BAR, "and the bass loops it")
	eq(Music.song.length, 64, "under a song that stays four bars")

	Music.load_song(_song(9, "minor", 16))
	slot.pour(_drums())
	for track: int in Music.song.drum_tracks():
		eq(Music.song.tracks[track].length, 32, "the eight drums are two bars long together")
	eq(Music.song.length, 32, "two bars of drums make a one-bar song two bars long")
	var lead: Track = Music.song.track(&"lead")
	eq(lead.notes.size(), 1, "the other tracks keep their notes")
	eq(lead.length, Song.STEPS_PER_BAR, "and loop their own bar in both")
	Music.open_song(Music.DEFAULT_SONG)


# --- the library and random finds ---


func test_the_library_reads_both_places() -> void:
	var found_dir: String = SCRATCH.path_join("found")
	var user_dir: String = SCRATCH.path_join("player")
	for dir: String in [found_dir, user_dir]:
		for file: String in Song.list_files(dir) + Song.list_files(dir.path_join("lofi")):
			DirAccess.remove_absolute(file)
	var drums: Cartridge = _drums()
	drums.save_file(found_dir.path_join("lofi").path_join("drums.json"))
	var bass: Cartridge = _bass()
	bass.save_file(found_dir.path_join("bass.json"))
	var mine: Cartridge = _bass()
	mine.name = "My sick bass"
	mine.author = Cartridge.PLAYER
	var path: String = Cartridge.free_path(mine.name, user_dir)
	eq(path.get_file(), "my-sick-bass.json", "a new cartridge is named after its name")
	mine.save_file(path)
	eq(Cartridge.free_path(mine.name, user_dir).get_file(), "my-sick-bass-2.json", "and numbered")
	Song.write_text(user_dir.path_join("not-a-cartridge.json"), '{"format": 1, "name": "A song"}')

	var library: Array[Cartridge] = Cartridge.library(PackedStringArray([found_dir, user_dir]))
	var names: Array[String] = []
	for cartridge: Cartridge in library:
		names.append(cartridge.name)
	eq(
		names,
		["Test bass", "Test breaks", "My sick bass"] as Array[String],
		"both places, in order"
	)
	eq(library[2].author, Cartridge.PLAYER, "the player's own is theirs")
	eq(library[1].path, found_dir.path_join("lofi").path_join("drums.json"), "folders inside count")
	eq(Cartridge.library(PackedStringArray([SCRATCH.path_join("nowhere")])).size(), 0, "none")


func test_random_finds_play_well_together() -> void:
	var library: Array[Cartridge] = []
	for genre: String in ["lofi", "house"]:
		for changes: String in ["one", "two"]:
			for kind: StringName in [Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]:
				for number: int in 2:
					var cartridge: Cartridge = Cartridge.new()
					cartridge.kind = kind
					cartridge.genre = genre
					cartridge.changes = changes
					cartridge.name = "%s %s %s %d" % [genre, changes, kind, number]
					library.append(cartridge)
		for number: int in 3:
			var drums: Cartridge = Cartridge.new()
			drums.genre = genre
			drums.name = "%s drums %d" % [genre, number]
			library.append(drums)
		var free: Cartridge = Cartridge.new()
		free.kind = Cartridge.LEAD
		free.genre = genre
		free.name = "%s free lead" % genre
		library.append(free)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for seed: int in 40:
		rng.seed = seed
		var picked: Array[Cartridge] = CartridgeFinds.pick(library, 8, rng)
		eq(picked.size(), 8, "eight finds")
		var kinds: Array[StringName] = []
		var changes: Dictionary[String, bool] = {}
		var names: Dictionary[String, bool] = {}
		for cartridge: Cartridge in picked:
			kinds.append(cartridge.kind)
			names[cartridge.name] = true
			if not cartridge.changes.is_empty():
				changes[cartridge.changes] = true
			check(cartridge.genre == picked[0].genre, "seed %d: all of one genre" % seed)
		eq(kinds.slice(0, 4), CartridgeFinds.ORDER, "seed %d: one of each kind first" % seed)
		eq(changes.size(), 1, "seed %d: every melodic part over the same chords" % seed)
		eq(names.size(), 8, "seed %d: none twice while others are left" % seed)
	rng.seed = 7
	var house: Array[Cartridge] = CartridgeFinds.pick(library, 30, rng, "house")
	eq(house.size(), 30, "more finds than there are come round again")
	check(house.all(func(c: Cartridge) -> bool: return c.genre == "house"), "of the genre asked")
	eq(CartridgeFinds.pick([], 4, rng).size(), 0, "nothing comes of nothing")


func test_the_cartridges_that_ship_read_cleanly() -> void:
	var found: Array[Cartridge] = Cartridge.found()
	for cartridge: Cartridge in found:
		var where: String = cartridge.path
		eq(cartridge.warnings, PackedStringArray(), "%s reads without complaint" % where)
		check(not cartridge.name.is_empty(), "%s has a name" % where)
		check(not cartridge.genre.is_empty(), "%s has a genre" % where)
		eq(cartridge.author, Cartridge.FOUND, "%s was found" % where)
		var original: Variant = JSON.parse_string(FileAccess.get_file_as_string(where))
		check(JSON.parse_string(cartridge.to_json()) == original, "%s writes back the same" % where)
		for id: StringName in cartridge.parts:
			var track: Track = Music.song.track(id)
			check(track != null, "%s: there is a %s track" % [where, id])
			if track != null:
				# A sound of the Lug's is a point along its path, not a file.
				var patch: String = cartridge.parts[id].patch
				var sound: bool = (
					Patch.find(track.kind, patch) != null or patch.begins_with("Lug, ")
				)
				check(sound, "%s: the %s sound %s exists" % [where, id, patch])
		if cartridge.is_drums():
			check(Kit.find(cartridge.kit) != null, "%s: the kit %s exists" % [where, cartridge.kit])
	check(true, "%d cartridges ship" % found.size())


## Every value in range and every loop as short as it can be: poured into a
## song in its own key and captured again, each comes back as it was.
func test_every_shipped_cartridge_pours_and_comes_back_the_same() -> void:
	var slot: CartridgeSlot = CartridgeSlot.new()
	for cartridge: Cartridge in Cartridge.found():
		Music.load_song(_song(cartridge.key.root, cartridge.key.scale, Song.STEPS_PER_BAR))
		check(slot.pour(cartridge), "%s pours" % cartridge.path)
		eq(slot.warnings, PackedStringArray(), "%s pours whole" % cartridge.path)
		var back: Cartridge = slot.capture(
			cartridge.kind, cartridge.name, cartridge.author, cartridge.genre
		)
		if back == null:
			check(false, "%s is captured" % cartridge.path)
			continue
		back.changes = cartridge.changes
		back.path = cartridge.path
		check(back.same_as(cartridge), "%s comes back the same" % cartridge.path)
	Music.open_song(Music.DEFAULT_SONG)
