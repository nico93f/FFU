class_name ArrangeLoops
extends RefCounted
## Loops shared between sections, or copied, on the studio laptop's ARRANGE
## page (iteration 15, package G). The page hands it the presses of its
## parts; which sections share a loop lives in the song (`SectionLoops`: the
## same pattern object), changed through the laptop's song player
## (`take_loops`, `own_loops`).
##
## - Every track's row has a button between its name and the button for the
##   bars it plays on (`link:T`): a faint pair of links while the loop is the
##   section's own; filled in the colour of the section it shares the loop
##   with, and that section's name, while it is shared ("VERSE", "VERSE +1"
##   for more). A tap brings its chooser up in place of the tools.
## - The chooser: SHARE WITH, a button for every other section (the same
##   loop: changed in one, changed in both; lit where it is shared already,
##   and a tap there makes it its own again), COPY FROM, a button for every
##   other section (a copy of that section's loop, its own from then on),
##   ITS OWN (a shared loop made a copy: nothing heard changes), EMPTY (a new
##   loop of its own with nothing in it), on a drum ALL 8 DRUMS (the drum
##   machine's loop as one, lit at first; off, the drum alone), and DONE.
## - Along the strip of blocks, every other block that shares loops with the
##   chosen section has a band along its foot, lit in the colour of each
##   track it shares (`draw_marks`), so that which sections share which
##   tracks with this one is seen at a glance.
##
## The tool SHARE (S), beside COPY, is on the page (`ArrangePage`): a new
## section after the chosen one that shares every loop of it.

const LINK: StringName = &"link"
const SHARE: StringName = &"share"
const TAKE: StringName = &"take"
const OWN_ID: String = "own"
const EMPTY_ID: String = "empty"
const DRUMS_ID: String = "all_drums"
const DONE_ID: String = "link_done"
const NONE: int = ArrangeLayout.NONE
## A loop of a section's own: the links of the button, faint.
const APART: float = 0.5

## Whose loop the chooser shows in place of the tools (a track), or `NONE`.
var choosing: int = NONE
## Whether the chooser of a drum works on all eight drums at once (the drum
## machine's loop), or on that drum alone.
var all_drums: bool = true

var _laptop: StudioLaptop
## The page, through the laptop (held here, the two would keep each other
## alive for ever).
var _page: ArrangePage:
	get:
		return _laptop.arrange


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop


## A press on a row's button or on the chooser: true if it was one.
func press(spot: ScreenSpot) -> bool:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	match spot.kind:
		LINK:
			choosing = NONE if choosing == spot.index else spot.index
			_page.knobs.choosing = ArrangeKnobs.NONE
			_page.mutes.choosing = ArrangeMutes.NONE
			_page.listing = false
		SHARE:
			if SectionLoops.all_shared_with(music.song, index, spot.index, tracks()):
				# Lit: shared already. Again: its own.
				music.own_loops(index, _shared_ones(index))
			else:
				music.take_loops(index, tracks(), spot.index)
		TAKE:
			music.take_loops(index, tracks(), spot.index, true)
		_:
			match spot.id:
				OWN_ID:
					music.own_loops(index, _shared_ones(index))
				EMPTY_ID:
					music.own_loops(index, tracks(), true)
				DRUMS_ID:
					all_drums = not all_drums
				DONE_ID:
					choosing = NONE
				_:
					return false
	return true


## A double click on a row's loop button: its chooser shows, and what of
## its loop is shared (with ALL 8 DRUMS, every drum's) is made the section's
## own.
func make_own(track: int) -> void:
	choosing = track
	_page.knobs.choosing = ArrangeKnobs.NONE
	_page.mutes.choosing = ArrangeMutes.NONE
	_page.listing = false
	var shared: Array[int] = _shared_ones(_page.section())
	if not shared.is_empty():
		_laptop.music.own_loops(_page.section(), shared)
	# Laid out again at once, so that the next press finds what it sees.
	_page.update()


## Let go of everything under way (the laptop was left, another block was
## chosen).
func stop() -> void:
	choosing = NONE


## The tracks the chooser works on: the track whose button opened it, or
## with ALL 8 DRUMS every drum of its set.
func tracks() -> Array[int]:
	var song: Song = _laptop.music.song
	if choosing < 0 or choosing >= song.tracks.size():
		return []
	var track: Track = song.tracks[choosing]
	if track.is_drum() and all_drums:
		return song.drum_tracks(track.set_index)
	return [choosing]


## Whether the chooser works on all the drums (a drum's, ALL 8 DRUMS lit).
func on_the_drums() -> bool:
	var song: Song = _laptop.music.song
	return choosing >= 0 and choosing < song.tracks.size() and _drum(song) and all_drums


## What the chooser works on, in words: DRUMS, or the track's name.
func whose() -> String:
	var song: Song = _laptop.music.song
	if choosing < 0 or choosing >= song.tracks.size():
		return ""
	return "DRUMS" if on_the_drums() else song.tracks[choosing].title.to_upper()


## What a part does, in a few words, for the line along the bottom; "" if it
## is not one of these.
func says(spot: ScreenSpot) -> String:
	var song: Song = _laptop.music.song
	var index: int = _page.section()
	var here: String = song.sections[index].name
	var words: String = ""
	match spot.kind:
		LINK:
			words = _says_row(song, index, spot.index)
		SHARE:
			var other: String = song.sections[spot.index].name
			words = (
				"%s  ONE LOOP WITH  %s:  AN EDIT IN EITHER IS HEARD IN BOTH%s"
				% [whose(), other, _lost(song, index, spot.index)]
			)
			if SectionLoops.all_shared_with(song, index, spot.index, tracks()):
				words = "%s SHARED WITH  %s:  CLICK TO MAKE IT ITS OWN AGAIN" % [whose(), other]
		TAKE:
			words = (
				"A COPY OF  %s'S  %s  INTO  %s,  ITS OWN FROM THEN ON%s"
				% [song.sections[spot.index].name, whose(), here, _lost(song, index, spot.index)]
			)
	match spot.id:
		OWN_ID:
			words = "%s IN  %s  ITS OWN: A COPY, CHANGED WITH NO OTHER SECTION" % [whose(), here]
			if _shared_ones(index).is_empty():
				words = "%s IN  %s  IS ITS OWN ALREADY" % [whose(), here]
		EMPTY_ID:
			words = "A NEW, EMPTY LOOP OF  %s  IN  %s:  PLAY SOMETHING NEW ON IT" % [whose(), here]
		DRUMS_ID:
			words = "THIS DRUM ALONE.  CLICK: ALL THE DRUMS AS ONE"
			if all_drums:
				words = "ALL THE DRUMS AS ONE (THE DRUM MACHINE'S LOOP).  CLICK: THIS DRUM ALONE"
		DONE_ID:
			words = "BACK TO THE TOOLS"
	return words


# --- drawing ---


## The button at a row's name for its loop: two links apart, faint, while it
## is the section's own; filled in the colour of the first other section
## that shares it, with its name (and how many more), while shared. Framed
## in white while its chooser shows.
static func draw_pill(
	on: CanvasItem, song: Song, index: int, track: int, rect: Rect2, open: bool
) -> void:
	if rect.size == Vector2.ZERO:
		return
	var pill: Rect2 = rect.grow_individual(-1.0, -1.5, -2.0, -1.5)
	var tint: Color = song.tracks[track].color
	var sharing: PackedInt32Array = shared_in_order(song, index, track)
	if sharing.is_empty():
		Gear.outline(on, pill, Color(tint, 0.4), 4, 1)
		_links(on, pill.get_center(), minf(pill.size.y * 0.32, 5.0), Color(tint, 0.75), true)
	else:
		var first: String = song.sections[sharing[0]].name
		Gear.fill(on, pill, ArrangeScreen.color_of(first), 4)
		var words: String = first if sharing.size() == 1 else "%s +%d" % [first, sharing.size() - 1]
		var size: int = mini(11, int(pill.size.y * 0.78))
		Gear.text(on, pill.grow_individual(-2.0, 0.0, -2.0, 0.0), words, size, Gear.DARK_TEXT)
	if open:
		Gear.outline(on, pill.grow(1.5), Color.WHITE, 5, 2)


## The chooser in place of the tools: whose loop, SHARE WITH and COPY FROM
## a button for every other section, ITS OWN, EMPTY, ALL 8 DRUMS on a drum,
## DONE.
static func draw_chooser(on: CanvasItem, laptop: StudioLaptop) -> void:
	var page: ArrangePage = laptop.arrange
	var layout: ArrangeLayout = page.layout
	var loops: ArrangeLoops = page.loops
	var song: Song = laptop.music.song
	var index: int = page.section()
	var track: int = layout.linking
	var tint: Color = song.tracks[track].color
	var title: Rect2 = layout.shown["link_title"]
	Gear.fill(on, title, Color(tint, 0.16), 6)
	var top: Rect2 = Rect2(title.position, Vector2(title.size.x, title.size.y * 0.62))
	Gear.text(on, top, loops.whose(), 18, tint.lightened(0.2))
	var under: Rect2 = Rect2(
		title.position + Vector2(0.0, title.size.y * 0.55), title.size * Vector2(1.0, 0.45)
	)
	Gear.text(on, under, "ITS LOOP IN  %s" % song.sections[index].name, 10, ArrangeScreen.DIM)
	var chosen: Array[int] = loops.tracks()
	if layout.link_sections.is_empty():
		var none: Rect2 = layout.shown.get("link_none", Rect2())
		var words: String = "NO OTHER SECTION YET:  NEW, COPY OR SHARE MAKES ONE"
		Gear.text(on, none, words, 15, ArrangeScreen.DIM)
	else:
		Gear.text(on, layout.shown["share_label"], "SHARE WITH", 12, Gear.TEXT)
		Gear.text(on, layout.shown["take_label"], "COPY FROM", 12, ArrangeScreen.DIM)
	for other: int in layout.link_sections:
		var name: String = song.sections[other].name
		var color: Color = ArrangeScreen.color_of(name)
		var empty: bool = chosen.all(
			func(each: int) -> bool: return song.sections[other].patterns[each].is_empty()
		)
		var shared: bool = SectionLoops.all_shared_with(song, index, other, chosen)
		var share: Rect2 = layout.spots["%s:%d" % [SHARE, other]]
		_section_button(on, share, name, color, 1.0 if shared else 0.0, empty)
		if shared:
			_links(on, share.position + Vector2(9.0, share.size.y / 2.0), 3.2, Gear.DARK_TEXT)
		var take: Rect2 = layout.spots["%s:%d" % [TAKE, other]]
		_section_button(on, take, name, color, 0.0, empty)
	var any: bool = SectionLoops.any_shared(song, index, chosen)
	_button(on, layout.spots[OWN_ID], "ITS OWN", Gear.WARN, 0.0, not any)
	_button(on, layout.spots[EMPTY_ID], "EMPTY", Color(1.0, 0.45, 0.45), 0.0)
	if layout.spots.has(DRUMS_ID):
		_button(on, layout.spots[DRUMS_ID], "ALL DRUMS", tint, 0.9 if loops.all_drums else 0.0)
	_button(on, layout.spots[DONE_ID], "DONE", Gear.GO, 0.0)


## On the strip of blocks: along the foot of every other block whose section
## shares loops with the chosen one, a band with a slot for each track the
## song plays, lit in the track's colour where the two share its loop.
static func draw_marks(on: CanvasItem, song: Song, layout: ArrangeLayout, chosen: int) -> void:
	var used: Array[int] = ArrangeLayout.used_tracks(song)
	if used.is_empty():
		return
	for entry: int in layout.blocks.size():
		var other: int = song.arrangement[entry]
		if other == chosen:
			continue
		var lit: PackedByteArray = PackedByteArray()
		lit.resize(used.size())
		var any: bool = false
		for at: int in used.size():
			var track: int = used[at]
			if song.sections[other].patterns[track] == song.sections[chosen].patterns[track]:
				lit[at] = 1
				any = true
		if not any:
			continue
		var block: Rect2 = layout.blocks[entry]
		var band: Rect2 = Rect2(block.position.x + 6.0, block.end.y - 9.0, block.size.x - 12.0, 5.0)
		Gear.fill(on, band.grow(1.0), Color(0.0, 0.0, 0.0, 0.55), 2)
		var slot: float = band.size.x / used.size()
		for at: int in used.size():
			var cell: Rect2 = Rect2(
				band.position.x + at * slot, band.position.y, maxf(slot - 1.0, 1.0), band.size.y
			)
			var tint: Color = song.tracks[used[at]].color
			on.draw_rect(cell, tint.lightened(0.25) if lit[at] == 1 else Color(tint, 0.12))


## The loops two sections share, in words: "THE DRUMS AND BASS", "KICK, HAT";
## "" for none (or the same section). Of the tracks the song uses (`tracks`,
## or as `SongTracks.used` says: SYNTH 4's too since iteration 15's D2).
static func shared_words(song: Song, index: int, other: int, tracks: Array[int] = []) -> String:
	if index == other:
		return ""
	var drums: Array[int] = song.drum_tracks()
	var names: PackedStringArray = PackedStringArray()
	var all_drums: bool = SectionLoops.all_shared_with(song, index, other, drums)
	if all_drums:
		names.append("THE DRUMS")
	for track: int in tracks if not tracks.is_empty() else SongTracks.used(song):
		if all_drums and track in drums:
			continue
		if song.sections[index].patterns[track] == song.sections[other].patterns[track]:
			names.append(song.tracks[track].title.to_upper())
	if names.size() > 1:
		return "%s AND %s" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]
	return "" if names.is_empty() else names[0]


## The other sections that share section `index`'s loop of `track`, in the
## order they first play in the song.
static func shared_in_order(song: Song, index: int, track: int) -> PackedInt32Array:
	var others: PackedInt32Array = SectionLoops.others(song, index, track)
	var found: PackedInt32Array = PackedInt32Array()
	for other: int in SectionLoops.in_song_order(song):
		if other in others:
			found.append(other)
	return found


# --- inside ---


func _drum(song: Song) -> bool:
	return song.tracks[choosing].is_drum()


## Of the tracks the chooser works on, those whose loop in section `index`
## is shared.
func _shared_ones(index: int) -> Array[int]:
	var song: Song = _laptop.music.song
	var found: Array[int] = []
	for track: int in tracks():
		if SectionLoops.is_shared(song, index, track):
			found.append(track)
	return found


## What taking another section's loops would lose, said after the rest: the
## section's own notes of those tracks, if it has any that differ.
func _lost(song: Song, index: int, other: int) -> String:
	for track: int in tracks():
		var mine: TrackPattern = song.sections[index].patterns[track]
		if (
			not mine.is_empty()
			and not SectionLoops.same(mine, song.sections[other].patterns[track])
		):
			return "  (WHAT %s HAD GOES)" % song.sections[index].name
	return ""


func _says_row(song: Song, index: int, track: int) -> String:
	var title: String = song.tracks[track].title.to_upper()
	var here: String = song.sections[index].name
	var sharing: PackedInt32Array = shared_in_order(song, index, track)
	if sharing.is_empty():
		return "%s IN  %s:  ITS OWN LOOP.  CLICK TO SHARE OR COPY ANOTHER SECTION'S" % [title, here]
	var names: PackedStringArray = PackedStringArray()
	for other: int in sharing:
		names.append(song.sections[other].name)
	return (
		"%s IN  %s:  ONE LOOP WITH  %s  (AN EDIT CHANGES ALL).  CLICK: CHANGE IT,  TWICE: ITS OWN"
		% [title, here, ", ".join(names)]
	)


## A section's button in the chooser: its name, in its colour; lit where the
## loop is shared with it; faint where its loop of these tracks is empty.
static func _section_button(
	on: CanvasItem, rect: Rect2, name: String, color: Color, glow: float, empty: bool
) -> void:
	Gear.button(on, rect, "", color, glow)
	if empty and glow < Gear.LIT_ENOUGH:
		on.draw_rect(rect.grow(-1.0), Color(0.0, 0.0, 0.0, 0.35))
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else color.lightened(0.35)
	if empty and glow < Gear.LIT_ENOUGH:
		ink = Color(ink, 0.5)
	var words: Rect2 = rect.grow_individual(-4.0, 0.0, -4.0, 0.0)
	if glow > Gear.LIT_ENOUGH:
		words = words.grow_individual(-12.0, 0.0, 0.0, 0.0)
	Gear.text(on, words, name, mini(13, int(rect.size.y * 0.72)), ink)


static func _button(
	on: CanvasItem, rect: Rect2, label: String, tint: Color, glow: float, faint: bool = false
) -> void:
	Gear.button(on, rect, "", tint, glow)
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	if faint:
		ink = Color(ink, 0.35)
	Gear.text(on, rect.grow_individual(-4.0, 0.0, -4.0, 0.0), label, 15, ink)


## Two links of a chain around `middle`, `radius` the size of each: joined,
## or a little apart.
static func _links(
	on: CanvasItem, middle: Vector2, radius: float, color: Color, apart: bool = false
) -> void:
	var gap: float = radius * (0.95 + (APART if apart else 0.0))
	for side: float in [-1.0, 1.0]:
		var centre: Vector2 = middle + Vector2(side * gap * 0.75, 0.0)
		on.draw_arc(centre, radius, 0.0, TAU, 16, color, 1.4, true)
