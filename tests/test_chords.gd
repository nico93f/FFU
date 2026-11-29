extends TestCase
## The song's chords as data, without the engine: their names with the key's
## own letters, their notes, how they are voiced one after another, and a
## part written as roles of the chords rendered into notes over them
## (`Progression`, `Chord`, `ChordPart`, `SongKey.spelled`).


func test_the_seven_chords_of_a_key_have_the_names_a_musician_writes() -> void:
	var c_major: SongKey = SongKey.new(0, "major")
	eq(_names(c_major, Chord.PLAIN), "C Dm Em F G Am Bdim", "C major")
	eq(_names(c_major, Chord.WARM), "Cmaj7 Dm7 Em7 Fmaj7 G7 Am7 Bm7b5", "with sevenths")
	eq(_names(c_major, Chord.LUSH), "Cmaj9 Dm9 Em7 Fmaj9 G9 Am9 Bm7b5", "a ninth where it is sweet")
	eq(_names(c_major, Chord.FLOATY), "Csus2 Dsus2 Esus4 Fsus2 Gsus2 Asus2 B7sus4", "no thirds")
	eq(_names(SongKey.new(5, "major"), Chord.PLAIN), "F Gm Am Bb C Dm Edim", "F major has a B flat")
	eq(_names(SongKey.new(3, "major"), Chord.PLAIN), "Eb Fm Gm Ab Bb Cm Ddim", "E flat major")
	eq(
		_names(SongKey.new(1, "major"), Chord.PLAIN),
		"Db Ebm Fm Gb Ab Bbm Cdim",
		"D flat, not C sharp"
	)
	eq(_names(SongKey.new(6, "major"), Chord.PLAIN), "F# G#m A#m B C# D#m E#dim", "F sharp major")
	eq(_names(SongKey.new(9, "minor"), Chord.PLAIN), "Am Bdim C Dm Em F G", "A minor")
	eq(_names(SongKey.new(4, "minor"), Chord.PLAIN), "Em F#dim G Am Bm C D", "E minor")
	eq(_names(SongKey.new(3, "minor"), Chord.PLAIN), "Ebm Fdim Gb Abm Bbm Cb Db", "E flat minor")
	eq(
		_names(SongKey.new(1, "minor"), Chord.WARM),
		"C#m7 D#m7b5 Emaj7 F#m7 G#m7 Amaj7 B7",
		"C# minor"
	)
	eq(
		_names(SongKey.new(9, "harmonic_minor"), Chord.WARM),
		"Am(maj7) Bm7b5 Cmaj7#5 Dm7 E7 Fmaj7 G#dim7",
		"harmonic minor"
	)
	eq(_names(SongKey.new(2, "dorian"), Chord.PLAIN), "Dm Em F G Am Bdim C", "D dorian")
	eq(
		_names(SongKey.new(9, "minor_pentatonic"), Chord.PLAIN),
		"Am Bdim C Dm Em F G",
		"a pentatonic key"
	)
	eq(
		_names(SongKey.new(9, "minor"), Chord.LUSH),
		"Am9 Bm7b5 Cmaj9 Dm9 Em7 Fmaj9 G9",
		"lush in minor"
	)


func test_a_chord_knows_its_notes_number_and_colour() -> void:
	var dm7: Chord = Chord.new(SongKey.new(0, "major"), 1, Chord.WARM)
	eq(dm7.number(), 2, "chord 2")
	eq(dm7.root(), 2, "on D")
	eq(Array(dm7.note_names()), ["D", "F", "A", "C"], "D F A C")
	eq(Array(dm7.intervals()), [0, 3, 7, 10], "a minor seventh")
	eq(Array(dm7.pitches(48)), [50, 53, 57, 60], "on a small keyboard from C3")
	eq(dm7.color(), Chord.COLORS[1], "chord 2's colour")
	var bb: Chord = Chord.new(SongKey.new(5, "major"), 3, Chord.WARM)
	eq(Array(bb.note_names()), ["Bb", "D", "F", "A"], "B flat major seventh in F")
	var lush: Chord = Chord.new(SongKey.new(0, "major"), 1, Chord.LUSH)
	eq(Array(lush.upper()), [5, 9, 0, 4], "lush leaves the root to the bass: F A C E")
	for one: int in Chord.COLORS.size():
		for other: int in range(one + 1, Chord.COLORS.size()):
			var a: Color = Chord.COLORS[one]
			var b: Color = Chord.COLORS[other]
			var apart: float = absf(fposmod(a.h - b.h + 0.5, 1.0) - 0.5) * 360.0
			check(
				apart > 30.0,
				"chords %d and %d are told apart by hue (%.0f)" % [one + 1, other + 1, apart]
			)


func test_chords_are_voiced_moving_as_little_as_they_can() -> void:
	var key: SongKey = SongKey.new(0, "major")
	var previous: PackedInt32Array = PackedInt32Array()
	var played: Array[PackedInt32Array] = []
	var total: int = 0
	for degree: int in [1, 4, 0, 5, 1, 4, 0, 5, 1, 4, 0, 5]:
		var chord: Chord = Chord.new(key, degree, Chord.WARM)
		var voicing: PackedInt32Array = chord.voiced(previous, 52, 72)
		eq(voicing.size(), 4, "%s has four voices" % chord.name())
		check(voicing[0] >= 52 and voicing[3] <= 72, "%s stays in its range" % chord.name())
		var classes: Array = []
		for pitch: int in voicing:
			classes.append(posmod(pitch, 12))
		classes.sort()
		var wanted: Array = Array(chord.tones())
		wanted.sort()
		eq(classes, wanted, "%s has its own notes" % chord.name())
		if not previous.is_empty():
			var moved: int = Chord.movement(previous, voicing)
			check(moved <= 8, "%s moves its voices %d semitones in all" % [chord.name(), moved])
			total += moved
		previous = voicing
		played.append(voicing)
	eq(
		played.slice(8),
		played.slice(4, 8),
		"round the loop a second time, it plays the same voicings"
	)
	# Falling fifths drift a close voicing down: once a loop it goes back up.
	check(
		total <= 4 * 11,
		"each change moves the voices four semitones or less on average (%d)" % total
	)


func test_a_part_written_as_roles_is_rendered_over_the_chords() -> void:
	var song: Song = Song.new()
	song.progression = Progression.new([1, 4, 0, 5])
	var part: ChordPart = ChordPart.new()
	part.low = 36
	part.add(0, ChordPart.ROOT, 110, 3)
	part.add(6, ChordPart.FIFTH, 96, 2)
	eq(
		_played(part.render(song)),
		"0:D2 6:A2 16:G2 22:D3 32:C2 38:G2 48:A2 54:E3",
		"over ii V I vi"
	)
	eq(part.bars_over(song.progression.size()), 4, "a one-bar groove over four chords is four bars")
	eq(part.steps_in(song), 64, "64 steps")
	song.key = SongKey.new(9, "minor")
	eq(
		_played(part.render(song)),
		"0:B2 6:F3 16:E2 22:B2 32:A2 38:E3 48:F2 54:C3",
		"the same part in A minor: its chords moved with the key"
	)
	song.progression = Progression.new([0, 3])
	eq(_played(part.render(song)), "0:A2 6:E3 16:D2 22:A2", "over other chords")
	var copy: ChordPart = part.copy()
	check(copy.same_as(part), "a copy is the same")
	copy.add(8, ChordPart.OCTAVE)
	check(not copy.same_as(part), "and its own: a hit added to it is not added to the other")


func test_notes_that_lead_into_the_next_chord() -> void:
	var song: Song = Song.new()
	song.progression = Progression.new([0, 3, 4, 0])
	var part: ChordPart = ChordPart.new()
	part.low = 36
	part.add(0, ChordPart.ROOT)
	part.add(12, ChordPart.OCTAVE)
	part.add(14, ChordPart.BELOW_NEXT)
	part.add(15, ChordPart.ABOVE_NEXT)
	eq(
		_played(part.render(song)),
		(
			"0:C2 12:C3 14:E2 15:G2 16:F2 28:F3 30:F#2 31:A2"
			+ " 32:G2 44:G3 46:B1 47:D2 48:C2 60:C3 62:B1 63:D2"
		),
		"a half step under the next root, or the key's note over it"
	)


func test_voices_of_a_chord_part_are_led_from_bar_to_bar() -> void:
	var song: Song = Song.new()
	song.progression = Progression.new([1, 4, 0, 5])
	var part: ChordPart = ChordPart.new()
	part.colour = Chord.WARM
	part.low = 40
	part.voicing = Vector2i(52, 72)
	part.add(0, ChordPart.ROOT, 90, 16)
	for voice: int in ChordPart.VOICES:
		part.add(0, ChordPart.voice(voice), 80, 15)
	var notes: Array[Note] = part.render(song)
	eq(
		notes.size(),
		20,
		"a root and four voices on each bar (the fifth and sixth voices are not there)"
	)
	var bass: Array[int] = []
	for note: Note in notes:
		if note.velocity == 90:
			bass.append(note.pitch)
	eq(bass, [50, 43, 48, 45] as Array[int], "the root low under them: D3 G2 C3 A2")


func test_a_progression_is_kept_in_the_song_file() -> void:
	var song: Song = Song.new()
	song.key = SongKey.new(5, "major")
	song.progression = Progression.new([3, 0, 4, 5])
	var part: ChordPart = ChordPart.new()
	part.colour = Chord.LUSH
	part.add(0, ChordPart.ROOT, 110, 3)
	part.add(6, ChordPart.FIFTH + ChordPart.OCTAVE, 90, 1, 80, -10, 2)
	var bass: int = song.track_index(&"bass")
	song.tracks[bass].rewrite(part.render(song))
	song.set_track_length(bass, part.steps_in(song))
	var text: String = song.to_json()
	check(text.contains('"progression": [3,0,4,5]'), "the progression is in the file")
	check(not text.contains('"part"'), "the notes are plain: no part")
	var back: Song = Song.from_json(text)
	check(back != null, "it reads back")
	eq(back.warnings, PackedStringArray(), "without a complaint")
	eq(Array(back.progression.chords), [3, 0, 4, 5], "with its chords")
	eq(back.tracks[bass].notes.size(), 8, "and the bass's notes")
	eq(back.to_json(), text, "and writes the same file again")
	var old: Song = Song.load_file("res://tests/data/sections.json")
	check(
		old != null and old.progression.is_plain(),
		"a file without a progression has one bar of chord 1"
	)
	check(not Song.new().to_json().contains("progression"), "which is not written")
	var bad: Song = Song.from_json(text.replace("[3,0,4,5]", "[3,9]"))
	check(bad != null and bad.progression.is_plain(), "a progression that is not one is left out")
	eq(bad.warnings.size(), 1, "and said so")


func test_a_progression_grows_by_repeating_itself() -> void:
	var two: Progression = Progression.new([1, 4])
	eq(Array(two.with_chord(3, 6).chords), [1, 4, 1, 6], "a chord past its end")
	eq(Array(two.resized(4).chords), [1, 4, 1, 4], "made longer")
	eq(Array(Progression.new([1, 4, 0, 5]).resized(2).chords), [1, 4], "and shorter")
	eq(Progression.new([]).size(), 1, "nothing is one bar")
	eq(two.at(5), 4, "it loops like a track")


func _names(key: SongKey, colour: StringName) -> String:
	var names: PackedStringArray = PackedStringArray()
	for degree: int in Progression.DEGREES:
		names.append(Chord.new(key, degree, colour).name())
	return " ".join(names)


func _played(notes: Array[Note]) -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in notes:
		out.append("%d:%s" % [note.step, SongKey.pitch_name(note.pitch)])
	return " ".join(out)
