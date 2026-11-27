extends TestCase
## Iteration 7, package B, as data: the lanes of changes over time on the
## studio laptop's ARRANGE page (`SectionLanes`: stretches drawn, tapped and
## cleared, written as a section's changes and read back), and FROM A
## LOOP's recipes (`SongShapes`: every genre as long as package F0 wrote it,
## its mutes inside its sections, the genre guessed).

## What the lanes' knobs are at rest: the filter open, the effects off.
const OPEN: float = 18000.0


func _rest() -> PackedFloat32Array:
	var rest: PackedFloat32Array = PackedFloat32Array()
	rest.resize(SectionLanes.COUNT)
	rest[SectionLanes.FILTER] = OPEN
	return rest


func test_a_stretch_drawn_along_the_filter_is_a_sweep_that_opens_it() -> void:
	var spans: Array[SectionLanes.Span] = SectionLanes.paint([], SectionLanes.FILTER, 7, 0)
	eq(spans.size(), 1, "one stretch")
	eq([spans[0].start, spans[0].end], [0.0, 8.0], "over the eight bars, whichever way it is drawn")
	var changes: Array[Section.Change] = SectionLanes.write([], spans, _rest(), 8.0)
	eq(changes.size(), 1, "one change: it ends where the song's filter is, and the section ends")
	var sweep: Section.Change = changes[0]
	eq([sweep.param, sweep.bar, sweep.bars], ["cutoff", 0.0, 8.0], "the master filter, swept")
	eq([sweep.from, sweep.to], [SectionLanes.SHUT_HZ, OPEN], "from shut to open")
	var back: Array[SectionLanes.Span] = SectionLanes.read(changes, _rest(), 8.0)
	eq(back.size(), 1, "read back as one stretch")
	eq(
		[back[0].lane, back[0].start, back[0].end, back[0].shape],
		[0, 0.0, 8.0, SectionLanes.UP],
		"the same"
	)
	check(SectionLanes.amount(back[0], 0.0) < SectionLanes.amount(back[0], 8.0), "drawn rising")


func test_a_tap_changes_a_stretch_and_the_last_one_takes_it_away() -> void:
	var spans: Array[SectionLanes.Span] = SectionLanes.paint([], SectionLanes.FILTER, 2, 3)
	var words: PackedStringArray = PackedStringArray()
	for tap: int in 3:
		spans = SectionLanes.tap(spans, SectionLanes.FILTER, 3)
		words.append(
			SectionLanes.word(SectionLanes.FILTER, spans[0].shape) if not spans.is_empty() else "-"
		)
	spans = SectionLanes.tap(spans, SectionLanes.FILTER, 3)
	eq(" ".join(words), "CLOSES SHUT -", "OPENS, then CLOSES, SHUT, and gone")
	eq(spans.size(), 1, "a tap on an empty bar makes one")
	eq([spans[0].start, spans[0].end], [3.0, 4.0], "of that bar")
	var echo: Array[SectionLanes.Span] = SectionLanes.tap([], SectionLanes.ECHO, 3)
	eq(
		[echo[0].start, echo[0].end, echo[0].shape],
		[3.75, 4.0, SectionLanes.BEAT],
		"the echo: its last beat"
	)
	eq(SectionLanes.word(SectionLanes.ECHO, echo[0].shape), "LAST BEAT", "so it says")
	eq(SectionLanes.tap(echo, SectionLanes.ECHO, 3).size(), 0, "tapped again, gone")


func test_a_stretch_lets_go_where_it_ends_unless_another_follows() -> void:
	var spans: Array[SectionLanes.Span] = SectionLanes.paint([], SectionLanes.LOWS, 0, 5)
	spans = SectionLanes.paint(spans, SectionLanes.GATE, 2, 2)
	var changes: Array[Section.Change] = SectionLanes.write([], spans, _rest(), 8.0)
	var lows: Array = changes.filter(
		func(change: Section.Change) -> bool: return change.param == "lows"
	)
	eq(lows.size(), 2, "LOWS come in over six bars, then let go")
	eq([lows[1].bar, lows[1].to], [6.0, 0.0], "on bar 7, back to nothing")
	var gate: Array = changes.filter(
		func(change: Section.Change) -> bool: return change.param == "gate"
	)
	eq(
		[gate[0].bar, gate[0].to, gate[1].bar, gate[1].to],
		[2.0, 1.0, 3.0, 0.0],
		"the gate on for bar 3"
	)
	# The house break: LOWS in over six bars, out over two, no letting go
	# between them.
	var two: Array[SectionLanes.Span] = [
		SectionLanes.Span.new(SectionLanes.LOWS, 0, 6, SectionLanes.UP),
		SectionLanes.Span.new(SectionLanes.LOWS, 6, 8, SectionLanes.DOWN),
	]
	var swept: Array[Section.Change] = SectionLanes.write([], two, _rest(), 8.0)
	eq(swept.size(), 2, "two sweeps, nothing between them")
	var back: Array[SectionLanes.Span] = SectionLanes.read(swept, _rest(), 8.0)
	eq(
		back.map(func(span: SectionLanes.Span) -> int: return span.shape),
		[SectionLanes.UP, SectionLanes.DOWN],
		"read back"
	)
	var held: Array[SectionLanes.Span] = SectionLanes.read(changes, _rest(), 8.0)
	eq(held.size(), 2, "the stretches read back, not the changes that let go")


func test_what_is_not_a_lane_is_kept_and_drawing_over_a_stretch_cuts_it() -> void:
	var other: Section.Change = Section.sweep("cutoff", 300.0, 4000.0, 0.0, 4.0, 9)
	var level: Section.Change = Section.set_at("reverb_level", 0.9, 2.0)
	var spans: Array[SectionLanes.Span] = SectionLanes.paint([], SectionLanes.HIGHS, 0, 7)
	spans = SectionLanes.paint(spans, SectionLanes.HIGHS, 2, 3)
	eq(spans.size(), 3, "a stretch drawn inside another cuts it in two")
	var changes: Array[Section.Change] = SectionLanes.write([other, level], spans, _rest(), 8.0)
	check(
		changes[0].same_as(other) and changes[1].same_as(level),
		"the keys' filter and the reverb kept"
	)
	var back: Array[SectionLanes.Span] = SectionLanes.read(changes, _rest(), 8.0)
	eq(back.size(), 3, "and only the lane read as stretches")
	eq(SectionLanes.cleared(back, SectionLanes.HIGHS).size(), 0, "cleared")


func test_every_genre_s_song_from_a_loop_is_as_long_as_its_recipe_says() -> void:
	var lengths: Dictionary[StringName, int] = {
		SongShapes.LOFI: 48,
		SongShapes.BOOM_BAP: 48,
		SongShapes.DUB: 40,
		SongShapes.HOUSE: 72,
		SongShapes.TECHNO: 80,
		SongShapes.SYNTHWAVE: 72,
		SongShapes.DRUM_AND_BASS: 112,
	}
	var song: Song = Song.new()
	for genre: StringName in SongShapes.GENRES:
		eq(SongShapes.bars_of(genre), lengths[genre], "%s: as long as package F0 wrote it" % genre)
		var names: Dictionary[String, bool] = {}
		for part: SongShapes.Part in SongShapes.parts(genre, song):
			if part.again:
				check(names.has(part.name), "%s: %s again comes after itself" % [genre, part.name])
				continue
			check(not names.has(part.name), "%s: %s once" % [genre, part.name])
			names[part.name] = true
			var past: int = ~((1 << part.bars) - 1)
			for track: int in part.mutes.size():
				eq(part.mutes[track] & past, 0, "%s %s: mutes inside its bars" % [genre, part.name])
			for span: SectionLanes.Span in part.spans:
				check(
					span.end <= part.bars and span.start < span.end,
					"%s %s: %s inside" % [genre, part.name, span]
				)
	var house: Array[SongShapes.Part] = SongShapes.parts(SongShapes.HOUSE, song)
	var bass: int = song.track_index(&"bass")
	var kick: int = song.track_index(&"kick")
	eq(house[0].mutes[bass], (1 << 16) - 1, "the house intro has no bass")
	eq(house[0].mutes[kick], 0, "but the kick all the way")
	var techno: Array[SongShapes.Part] = SongShapes.parts(SongShapes.TECHNO, song)
	var tom: int = song.track_index(&"tom")
	eq(techno[0].mutes[tom] & (1 << 15), 0, "the techno intro's fill only in its last bar")
	check(techno[0].mutes[tom] & (1 << 14) != 0, "and not before it")


func test_the_genre_is_guessed_from_the_name_or_the_tempo() -> void:
	var song: Song = Song.new()
	var cases: Array[Array] = [
		["Night bus, 174", 174.0, SongShapes.DRUM_AND_BASS],
		["Lo-fi loop", 80.0, SongShapes.LOFI],
		["One drop", 72.0, SongShapes.LOFI],
		["Dub, full", 70.0, SongShapes.DUB],
		["", 90.0, SongShapes.BOOM_BAP],
		["", 104.0, SongShapes.SYNTHWAVE],
		["", 124.0, SongShapes.HOUSE],
		["", 132.0, SongShapes.TECHNO],
		["Crate dust", 90.0, SongShapes.BOOM_BAP],
	]
	for item: Array in cases:
		song.name = item[0]
		song.tempo = item[1]
		eq(SongShapes.guess(song), item[2], "%s at %d" % [item[0], item[1]])
	eq(SongShapes.next(SongShapes.DRUM_AND_BASS), SongShapes.LOFI, "the genres go round")
	eq(SongShapes.next(SongShapes.LOFI, -1), SongShapes.DRUM_AND_BASS, "either way")
	eq(ArrangePage.lengthened(8, 4), 12, "4 longer")
	eq(ArrangePage.lengthened(6, 4), 8, "to the next four")
	eq(ArrangePage.lengthened(8, -8), 4, "8 shorter from 8: under it, halved")
	eq(ArrangePage.lengthened(2, -4), 1, "never under a bar")
	eq(ArrangePage.lengthened(64, 8), 64, "never over 64")
