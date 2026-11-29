class_name ArrangeGrid
extends RefCounted
## The chosen section's grid on the studio laptop's ARRANGE page, drawn
## (moved out of `ArrangeScreen` in iteration 14's package C): the bar
## numbers, with the BARS / BEATS switch in the corner over the names; a row
## for each track that plays (its name, the button for the bars it plays on,
## the small knob for its lane; a cell a bar with its hits in its colour,
## dark where muted: flat with a dash by hand, hatched where its rule keeps
## it quiet, a quarter dark for a beat muted); under a track its lane of
## knobs while open, a line over the bars in its colour with the song's own
## value dotted across; the MASTER row; the six lanes of changes as ramps
## and blocks in their colours; and every beat of silence, a dark column
## through it all.
##
## Static functions drawing on the canvas they are given: the screen's still
## layer, and for a line being drawn, its live one.

## A track muted on a bar, and kept quiet there by its rule.
const MUTED: Color = Color(0.09, 0.09, 0.11)
const RULED: Color = Color(0.06, 0.06, 0.08)
## A beat of silence: through the whole grid, and on its bar's number.
const SILENT: Color = Color(0.0, 0.0, 0.0, 0.88)
const SILENT_EDGE: Color = Color(1.0, 1.0, 1.0, 0.85)
## What an empty lane says, faintly.
const LANE_HINTS: Array[String] = [
	"DRAG ALONG THE BARS IT OPENS OVER: A BUILD",
	"DRAG ALONG: BASS ONLY, MUFFLED, COMING IN",
	"DRAG ALONG: HIGHS ONLY, THIN",
	"TAP A BAR: AN ECHO THROWN ON ITS LAST BEAT.  DRAG: HELD ON",
	"DRAG ALONG: THE GATE CHOPS IT IN TIME",
	"DRAG ALONG THE BARS IT RISES OVER: NOISE SWEEPING UP INTO THE DROP",
]
## What an empty lane of knobs says, faintly.
const KNOB_HINT: String = "DRAG: A LINE OVER THE BARS.   TAP: HOLD IT.   DOTS: THE SONG'S OWN"
## What the first empty row of a section says, faintly.
const EMPTY_HINT: String = "EMPTY HERE:  PLAY IT, OR ITS BUTTON BRINGS ANOTHER SECTION'S LOOP"
## How many points a bent line is drawn with.
const CURVE_POINTS: int = 18


## The whole grid of the chosen section, on `on`.
static func draw(on: CanvasItem, laptop: StudioLaptop) -> void:
	var music: SongPlayer = laptop.music
	var page: ArrangePage = laptop.arrange
	var layout: ArrangeLayout = page.layout
	var song: Song = music.song
	var here: Section = song.sections[page.section()]
	var top: float = layout.numbers.position.y
	var bottom: float = layout.lane_rows[-1].end.y
	# Every other group of four bars a shade lighter, for counting.
	for bar: int in layout.bars:
		if (bar / 4) % 2 == 1:
			on.draw_rect(
				Rect2(layout.cells_x + bar * layout.bar_wide, top, layout.bar_wide, bottom - top),
				ArrangeScreen.FAINT
			)
		var number: Rect2 = Rect2(
			layout.cells_x + bar * layout.bar_wide, top, layout.bar_wide, layout.numbers.size.y
		)
		var bright: bool = bar % 4 == 0
		Gear.text(
			on,
			number,
			str(bar + 1),
			12 if layout.bar_wide > 22.0 else 10,
			Gear.TEXT if bright else ArrangeScreen.DIM
		)
		if page.mutes.by_beat:
			_beat_ticks(on, number, 0.6, true)
	_switch(on, layout, page.mutes.by_beat)
	if layout.tracks.is_empty():
		Gear.text(
			on,
			layout.track_rows[0],
			"NOTHING PLAYS IN  %s  YET:  PLAY SOMETHING ON THE INSTRUMENTS" % here.name,
			16,
			ArrangeScreen.DIM
		)
	var hinted: bool = false
	for row_index: int in layout.tracks.size():
		var track: int = layout.tracks[row_index]
		var row: Rect2 = layout.track_rows[row_index]
		_track(on, here, song.tracks[track], track, row, layout, page.mutes.by_beat)
		if here.patterns[track].is_empty() and not hinted:
			# Where another section's loop comes in, said once.
			hinted = true
			_empty_hint(on, row, layout, song.tracks[track].color)
		var link: Rect2 = layout.spots.get("%s:%d" % [ArrangeLoops.LINK, track], Rect2())
		var linking: bool = layout.linking == track
		ArrangeLoops.draw_pill(on, song, page.section(), track, link, linking)
		_only(on, here, layout, track, song.tracks[track].color, page.mutes.choosing == track)
		_open(on, layout, track, song.tracks[track].color)
	_master(on, page, layout)
	for track: int in layout.knob_rows:
		_knob_lane(on, music, page.knobs, track, layout.knob_rows[track], layout)
	var spans: Array[SectionLanes.Span] = page.spans()
	for lane: int in SectionLanes.COUNT:
		_lane(on, lane, spans, layout.lane_rows[lane], layout)
	_silences(on, here, layout, top, bottom)


## The line being drawn along a lane of knobs: the bars it covers lit, and
## the line itself as it will go in (on the live layer).
static func draw_line_drawn(on: CanvasItem, knobs: ArrangeKnobs, layout: ArrangeLayout) -> void:
	var ends: PackedVector2Array = knobs.line_drawn()
	if ends.is_empty():
		return
	var row: Rect2 = layout.knob_rows[knobs.drawing]
	var band: Rect2 = Rect2(
		ends[0].x, row.position.y + 1.0, ends[1].x - ends[0].x, row.size.y - 2.0
	)
	Gear.fill(on, band, Color(1.0, 1.0, 1.0, 0.12), 3)
	on.draw_line(ends[0], ends[1], Color.WHITE, 3.0, true)
	for end: Vector2 in ends:
		on.draw_circle(end, 4.5, Color.WHITE)


# --- the rows ---


## A track's row: its name in its colour; a cell a bar, lit with its hits
## where it plays, dark where it is muted (with a dash), darker and hatched
## where its rule keeps it quiet, outlined where its rule lets it play; a
## beat muted dark in its quarter of the cell.
static func _track(
	on: CanvasItem,
	here: Section,
	track: Track,
	index: int,
	row: Rect2,
	layout: ArrangeLayout,
	by_beat: bool
) -> void:
	var pattern: TrackPattern = here.patterns[index]
	var named: Color = track.color.lightened(0.2)
	Gear.text(
		on,
		Rect2(row.position + Vector2(4.0, 0.0), Vector2(ArrangeLayout.NAME_WIDE - 6.0, row.size.y)),
		track.title.to_upper(),
		mini(15, int(row.size.y * 0.7)),
		named if not pattern.is_empty() else Color(named, 0.5),
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var hits: PackedByteArray = PackedByteArray()
	hits.resize(maxi(pattern.length, 1))
	for note: Note in pattern.notes:
		if note.step >= 0 and note.step < hits.size():
			hits[note.step] = 1
	var loop: int = maxi(here.loop_steps(), 1)
	var own: int = here.mutes[index]
	var ruled: int = here.only_mutes(index)
	var ruling: bool = here.only.has(index)
	var ticks: PackedVector2Array = PackedVector2Array()
	for bar: int in layout.bars:
		var cell: Rect2 = layout.cell(row, bar).grow(-1.0)
		if (own >> bar) & 1 == 1:
			on.draw_rect(cell, MUTED)
			_dash(on, cell, Color(1.0, 1.0, 1.0, 0.18))
			continue
		if (ruled >> bar) & 1 == 1:
			on.draw_rect(cell, RULED)
			_hatch(on, cell, Color(track.color, 0.22))
			continue
		# An empty loop's cells darker: nothing plays there.
		on.draw_rect(cell, track.color.darkened(0.88 if pattern.is_empty() else 0.74))
		var step_wide: float = cell.size.x / Song.STEPS_PER_BAR
		for step: int in Song.STEPS_PER_BAR:
			var beat: int = bar * Section.BEATS_PER_BAR + step / Song.STEPS_PER_BEAT
			var at: int = posmod(bar * Song.STEPS_PER_BAR + step, loop) % hits.size()
			if hits[at] == 1 and not here.is_beat_muted(index, beat):
				var x: float = cell.position.x + (step + 0.5) * step_wide
				ticks.append(Vector2(x, cell.position.y + cell.size.y * 0.22))
				ticks.append(Vector2(x, cell.end.y - cell.size.y * 0.22))
		_muted_beats(on, here, index, bar, cell)
		if by_beat:
			_beat_ticks(on, cell, 0.12)
		if ruling:
			# Where its rule lets it play.
			on.draw_rect(cell.grow(-0.5), track.color.lightened(0.3), false, 1.5)
	if not ticks.is_empty():
		var ink: Color = track.color.lightened(0.45)
		on.draw_multiline(ticks, ink, maxf(1.5, minf(2.5, layout.bar_wide / 22.0)))


## Over the first empty row: what it is for, faintly (iteration 15, package
## G: a loop shared or copied in from another section by the button at its
## name).
static func _empty_hint(on: CanvasItem, row: Rect2, layout: ArrangeLayout, tint: Color) -> void:
	var box: Rect2 = Rect2(
		layout.cells_x, row.position.y, layout.bar_wide * layout.bars, row.size.y
	)
	Gear.text(on, box, EMPTY_HINT, mini(12, int(row.size.y * 0.66)), Color(tint, 0.55))


## The beats of a bar a track is muted on: their quarter of its cell dark,
## with a short dash.
static func _muted_beats(on: CanvasItem, here: Section, track: int, bar: int, cell: Rect2) -> void:
	var quarter: float = cell.size.x / Section.BEATS_PER_BAR
	for beat: int in Section.BEATS_PER_BAR:
		if here.is_beat_muted(track, bar * Section.BEATS_PER_BAR + beat):
			var part: Rect2 = Rect2(
				cell.position.x + beat * quarter, cell.position.y, quarter, cell.size.y
			)
			on.draw_rect(part, MUTED)
			_dash(on, part, Color(1.0, 1.0, 1.0, 0.3))


## Faint lines between the beats of a cell (while taps count beats); on a
## bar's number only short ones at its foot.
static func _beat_ticks(on: CanvasItem, cell: Rect2, alpha: float, foot: bool = false) -> void:
	var quarter: float = cell.size.x / Section.BEATS_PER_BAR
	var from: float = cell.end.y - 5.0 if foot else cell.position.y + 2.0
	for beat: int in range(1, Section.BEATS_PER_BAR):
		var x: float = cell.position.x + beat * quarter
		on.draw_line(
			Vector2(x, from), Vector2(x, cell.end.y - 1.0), Color(1.0, 1.0, 1.0, alpha), 1.0
		)


## A short dash across the middle of a dark cell.
static func _dash(on: CanvasItem, cell: Rect2, color: Color) -> void:
	var mid: float = cell.get_center().y
	on.draw_line(
		Vector2(cell.position.x + cell.size.x * 0.3, mid),
		Vector2(cell.end.x - cell.size.x * 0.3, mid),
		color,
		2.0
	)


## Slanted lines across a cell kept quiet by a rule.
static func _hatch(on: CanvasItem, cell: Rect2, color: Color) -> void:
	var lines: PackedVector2Array = PackedVector2Array()
	var step: float = 7.0
	var x: float = cell.position.x - cell.size.y
	while x < cell.end.x:
		var from: Vector2 = Vector2(x, cell.end.y)
		var to: Vector2 = Vector2(x + cell.size.y, cell.position.y)
		# Kept inside the cell.
		if from.x < cell.position.x:
			from = Vector2(cell.position.x, cell.end.y - (cell.position.x - x))
		if to.x > cell.end.x:
			to = Vector2(cell.end.x, cell.position.y + (to.x - cell.end.x))
		if from.x < to.x:
			lines.append(from)
			lines.append(to)
		x += step
	if not lines.is_empty():
		on.draw_multiline(lines, color, 1.0)


## The button at a track's name for the bars it plays on: lit in the
## track's colour with its rule (1ST, LAST, 1ST/8) when it has one, else a
## faint outline with four little bars.
static func _only(
	on: CanvasItem, here: Section, layout: ArrangeLayout, track: int, tint: Color, open: bool
) -> void:
	var rect: Rect2 = layout.spots.get("%s:%d" % [ArrangeMutes.ONLY, track], Rect2())
	if rect.size == Vector2.ZERO:
		return
	var pill: Rect2 = rect.grow_individual(-1.0, -1.5, -2.0, -1.5)
	var short: String = ArrangeMutes.rule_short(here.only.get(track, Vector2i.ZERO))
	if not short.is_empty():
		Gear.fill(on, pill, tint, 4)
		Gear.text(on, pill, short, mini(11, int(pill.size.y * 0.8)), Gear.DARK_TEXT)
	else:
		Gear.outline(on, pill, Color(tint, 0.45), 4, 1)
		var middle: float = pill.get_center().y
		var tall: float = minf(pill.size.y * 0.5, 7.0)
		for bar: int in 4:
			var x: float = pill.position.x + pill.size.x * (0.26 + bar * 0.16)
			on.draw_line(
				Vector2(x, middle - tall / 2.0),
				Vector2(x, middle + tall / 2.0),
				Color(tint, 0.7),
				1.5
			)
	if open:
		Gear.outline(on, pill.grow(1.5), Color.WHITE, 5, 2)


## The small knob at the end of a row's name that opens its lane: lit in
## the track's colour while the lane is open.
static func _open(on: CanvasItem, layout: ArrangeLayout, track: int, tint: Color) -> void:
	var rect: Rect2 = layout.spots.get("open:%d" % track, Rect2())
	if rect.size == Vector2.ZERO:
		return
	var middle: Vector2 = rect.get_center()
	var radius: float = maxf(minf(rect.size.x, rect.size.y) * 0.34, 3.5)
	var lit: bool = layout.knob_rows.has(track)
	if lit:
		on.draw_circle(middle, radius, tint)
	else:
		on.draw_circle(middle, radius, Color(tint, 0.18))
		on.draw_arc(middle, radius, 0.0, TAU, 20, Color(tint, 0.85), 1.5, true)
	# Its pointer, as on a knob, turned up and right.
	var pointer: Vector2 = Vector2.from_angle(-PI * 0.3) * radius * 0.95
	on.draw_line(
		middle, middle + pointer, Gear.DARK_TEXT if lit else tint.lightened(0.3), 2.0, true
	)


## The switch in the grid's corner: whether a tap mutes a bar or a beat.
static func _switch(on: CanvasItem, layout: ArrangeLayout, by_beat: bool) -> void:
	var rect: Rect2 = layout.spots.get(ArrangeMutes.BEATS_ID, Rect2())
	if rect.size == Vector2.ZERO:
		return
	var box: Rect2 = rect.grow_individual(-1.0, -1.0, 0.0, -1.0)
	Gear.fill(on, box, Color(0.0, 0.0, 0.0, 0.6), 5)
	var half: float = box.size.x / 2.0
	for side: int in 2:
		var part: Rect2 = Rect2(box.position + Vector2(half * side, 0.0), Vector2(half, box.size.y))
		var lit: bool = (side == 1) == by_beat
		if lit:
			Gear.fill(on, part.grow(-1.5), Gear.ACCENT, 4)
		var ink: Color = Gear.DARK_TEXT if lit else ArrangeScreen.DIM
		Gear.text(on, part, "BEATS" if side == 1 else "BARS", 11, ink)
	Gear.outline(on, box, Color(Gear.ACCENT, 0.6), 5, 1)


## Every beat the whole song is silent on: a dark column through the grid,
## edged in white, and its beat on the bar's number filled.
static func _silences(
	on: CanvasItem, here: Section, layout: ArrangeLayout, top: float, bottom: float
) -> void:
	var quarter: float = layout.bar_wide / Section.BEATS_PER_BAR
	for beat: int in here.muted_beats(Section.WHOLE):
		if beat >= layout.bars * Section.BEATS_PER_BAR:
			continue
		var x: float = layout.cells_x + beat * quarter
		var column: Rect2 = Rect2(
			x, top + layout.numbers.size.y, quarter, bottom - top - layout.numbers.size.y
		)
		on.draw_rect(column, SILENT)
		on.draw_rect(column, SILENT_EDGE, false, 1.5)
		var mark: Rect2 = Rect2(x, top + 1.0, quarter, layout.numbers.size.y - 2.0)
		Gear.fill(on, mark, SILENT_EDGE, 3)
		# A rest, as music writes one: a little block hanging from a line.
		var middle: Vector2 = mark.get_center()
		var wide: float = minf(mark.size.x * 0.6, 10.0)
		on.draw_line(
			middle + Vector2(-wide * 0.75, -3.0), middle + Vector2(wide * 0.75, -3.0), SILENT, 1.0
		)
		on.draw_rect(Rect2(middle + Vector2(-wide / 2.0, -3.0), Vector2(wide, 4.0)), SILENT)


## The MASTER row: its name and its knob; closed, what it is for, faintly
## (open, its lane is drawn over it).
static func _master(on: CanvasItem, page: ArrangePage, layout: ArrangeLayout) -> void:
	var row: Rect2 = layout.master_row
	var tall: float = minf(row.size.y, ArrangeLayout.ROW_MOST)
	var name: Rect2 = Rect2(
		row.position + Vector2(4.0, 0.0),
		Vector2(ArrangeLayout.NAMES_WIDE - ArrangeLayout.OPEN_WIDE - 6.0, tall)
	)
	if layout.knob_rows.has(KnobLanes.MASTER):
		name.size.y = row.size.y * 0.45
	var tint: Color = ArrangeScreen.MASTER_TINT
	Gear.text(on, name, "MASTER", mini(15, int(name.size.y * 0.7)), tint, HORIZONTAL_ALIGNMENT_LEFT)
	_open(on, layout, KnobLanes.MASTER, tint)
	if not page.knobs.open.has(KnobLanes.MASTER):
		var box: Rect2 = Rect2(
			layout.cells_x, row.position.y + 1.0, layout.bar_wide * layout.bars, row.size.y - 2.0
		)
		on.draw_rect(box, Color(tint, 0.04))
		var hint: String = "THE MASTER'S ECHO, REVERB AND VOLUME OVER THE BARS:  THE KNOB ON THE LEFT"
		Gear.text(on, box, hint, mini(13, int(row.size.y * 0.62)), Color(tint, 0.4))


## A lane: its name in its colour; its stretches as ramps (a sweep), blocks
## (a hold) or a slim block on a bar's last beat.
static func _lane(
	on: CanvasItem, lane: int, spans: Array[SectionLanes.Span], row: Rect2, layout: ArrangeLayout
) -> void:
	var tint: Color = SectionLanes.tint(lane)
	var name: Rect2 = Rect2(
		row.position + Vector2(4.0, 0.0), Vector2(ArrangeLayout.NAMES_WIDE - 8.0, row.size.y)
	)
	Gear.text(
		on,
		name,
		SectionLanes.NAMES[lane],
		mini(15, int(row.size.y * 0.7)),
		tint,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var lane_box: Rect2 = Rect2(
		layout.cells_x, row.position.y + 1.0, layout.bar_wide * layout.bars, row.size.y - 2.0
	)
	on.draw_rect(lane_box, Color(tint, 0.06))
	for bar: int in range(1, layout.bars):
		var x: float = layout.cells_x + bar * layout.bar_wide
		on.draw_line(
			Vector2(x, lane_box.position.y), Vector2(x, lane_box.end.y), ArrangeScreen.FAINT, 1.0
		)
	var letters: int = mini(13, int(row.size.y * 0.62))
	if not spans.any(func(span: SectionLanes.Span) -> bool: return span.lane == lane):
		# An empty lane says, faintly, what it is for.
		Gear.text(on, lane_box, LANE_HINTS[lane], letters, Color(tint, 0.4))
	for span: SectionLanes.Span in spans:
		if span.lane != lane:
			continue
		var x0: float = layout.cells_x + span.start * layout.bar_wide
		var x1: float = layout.cells_x + minf(span.end, layout.bars) * layout.bar_wide
		var y0: float = lane_box.end.y
		var height: float = lane_box.size.y
		var from: float = SectionLanes.amount(span, span.start)
		var to: float = SectionLanes.amount(span, span.end)
		var shape: PackedVector2Array = PackedVector2Array(
			[
				Vector2(x0 + 1.0, y0),
				Vector2(x0 + 1.0, y0 - height * maxf(from, 0.12)),
				Vector2(x1 - 1.0, y0 - height * maxf(to, 0.12)),
				Vector2(x1 - 1.0, y0),
			]
		)
		on.draw_colored_polygon(shape, Color(tint, 0.7))
		on.draw_polyline(PackedVector2Array([shape[1], shape[2]]), tint.lightened(0.4), 2.0)
		# The word where the ramp is low, so that it reads on the dark.
		var wide: float = x1 - x0
		if wide > 34.0:
			var words: Rect2 = Rect2(x0 + 6.0, lane_box.position.y, wide * 0.5, lane_box.size.y)
			var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
			var ink: Color = Color.WHITE
			if span.shape == SectionLanes.DOWN:
				words.position.x = x1 - 6.0 - wide * 0.5
				align = HORIZONTAL_ALIGNMENT_RIGHT
			elif span.shape == SectionLanes.HOLD:
				words = Rect2(x0, lane_box.position.y, wide, lane_box.size.y)
				align = HORIZONTAL_ALIGNMENT_CENTER
				ink = Gear.DARK_TEXT
			Gear.text(on, words, SectionLanes.word(lane, span.shape), letters, ink, align)


# --- a lane of knobs ---


## A lane of knobs: its knob's name (and the song's own value) down the
## left, which opens the chooser; along the bars, the song's own value
## dotted across and the knob's line where the section moves it, filled
## under in the track's colour, its values at its ends where there is room.
static func _knob_lane(
	on: CanvasItem,
	music: SongPlayer,
	knobs: ArrangeKnobs,
	track: int,
	row: Rect2,
	layout: ArrangeLayout
) -> void:
	var info: Dictionary = knobs.info_of(track)
	if info.is_empty():
		return
	var tint: Color = tint_of(music.song, track)
	var rest: float = knobs.rest_of(track)
	var name: Rect2 = layout.spots["knob:%d" % track]
	Gear.fill(on, name.grow(-1.0), Color(tint, 0.16), 5)
	var label: String = KnobLanes.label_of(music, track, knobs.open[track])
	var two_lines: bool = name.size.y >= 26.0
	var upper: Rect2 = Rect2(
		name.position + Vector2(5.0, 0.0),
		Vector2(name.size.x - 16.0, name.size.y * (0.6 if two_lines else 1.0))
	)
	Gear.text(
		on,
		upper,
		label,
		mini(13, int(upper.size.y * 0.75)),
		tint.lightened(0.35),
		HORIZONTAL_ALIGNMENT_LEFT
	)
	if two_lines:
		var lower: Rect2 = Rect2(
			upper.position + Vector2(0.0, upper.size.y - 2.0),
			Vector2(upper.size.x, name.size.y * 0.4)
		)
		var own: String = "SONG  %s" % ArrangeKnobs.value_text(info, rest)
		Gear.text(on, lower, own, 9, ArrangeScreen.DIM, HORIZONTAL_ALIGNMENT_LEFT)
	# A small mark at its right: a tap chooses another knob.
	var tip: Vector2 = Vector2(name.end.x - 8.0, name.get_center().y)
	on.draw_colored_polygon(
		PackedVector2Array(
			[tip + Vector2(-4.0, -2.5), tip + Vector2(4.0, -2.5), tip + Vector2(0.0, 3.0)]
		),
		Color(tint, 0.85)
	)
	var box: Rect2 = Rect2(
		layout.cells_x, row.position.y + 1.0, layout.bar_wide * layout.bars, row.size.y - 2.0
	)
	on.draw_rect(box, Color(tint.darkened(0.72), 0.6))
	for bar: int in range(1, layout.bars):
		var x: float = layout.cells_x + bar * layout.bar_wide
		on.draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), ArrangeScreen.FAINT, 1.0)
	var inside: Rect2 = ArrangeLayout.lane_inside(box)
	var rest_y: float = _y_of(info, rest, inside)
	on.draw_dashed_line(
		Vector2(box.position.x, rest_y),
		Vector2(box.end.x, rest_y),
		Color(1.0, 1.0, 1.0, 0.4),
		1.5,
		5.0
	)
	var pieces: Array[KnobLanes.Piece] = knobs.pieces(track)
	if pieces.is_empty():
		# What it is for, in the half away from the dotted line.
		var half: Rect2 = Rect2(box.position, Vector2(box.size.x, box.size.y * 0.5))
		if rest_y < box.get_center().y:
			half.position.y += box.size.y * 0.5
		Gear.text(on, half, KNOB_HINT, mini(12, int(box.size.y * 0.38)), Color(tint, 0.7))
		return
	var ink: Color = tint.lightened(0.4)
	for index: int in pieces.size():
		var piece: KnobLanes.Piece = pieces[index]
		var line: PackedVector2Array = _piece_line(piece, info, inside, layout)
		var fill: PackedVector2Array = line.duplicate()
		fill.append(Vector2(line[-1].x, box.end.y))
		fill.append(Vector2(line[0].x, box.end.y))
		on.draw_colored_polygon(fill, Color(tint, 0.42))
		# Joined to the song's own where it starts and ends away from it.
		var before: bool = index > 0 and absf(pieces[index - 1].end - piece.start) < KnobLanes.NEAR
		var after: bool = (
			index + 1 < pieces.size() and absf(pieces[index + 1].start - piece.end) < KnobLanes.NEAR
		)
		if not before:
			on.draw_line(Vector2(line[0].x, rest_y), line[0], Color(ink, 0.6), 1.5)
		if not after and piece.end < layout.bars - KnobLanes.NEAR:
			on.draw_line(line[-1], Vector2(line[-1].x, rest_y), Color(ink, 0.6), 1.5)
		on.draw_polyline(line, ink, 2.5, true)
		_piece_values(on, piece, info, line, box)


## A piece's values where there is room: a held one in its middle, a moving
## one at its end (and its start, if wide).
static func _piece_values(
	on: CanvasItem, piece: KnobLanes.Piece, info: Dictionary, line: PackedVector2Array, box: Rect2
) -> void:
	var wide: float = line[-1].x - line[0].x
	var size: int = mini(11, int(box.size.y * 0.42))
	if wide < 56.0 or size < 8:
		return
	var ink: Color = Color(1.0, 1.0, 1.0, 0.9)
	if piece.holds():
		var at: Rect2 = _beside(line[0].y, box, size)
		at.position.x = line[0].x
		at.size.x = wide
		Gear.text(on, at, ArrangeKnobs.value_text(info, piece.to), size, ink)
		return
	var end: Rect2 = _beside(line[-1].y, box, size)
	end.position.x = line[-1].x - 84.0
	end.size.x = 80.0
	Gear.text(
		on, end, ArrangeKnobs.value_text(info, piece.to), size, ink, HORIZONTAL_ALIGNMENT_RIGHT
	)
	if wide >= 200.0:
		var start: Rect2 = _beside(line[0].y, box, size)
		start.position.x = line[0].x + 4.0
		start.size.x = 80.0
		Gear.text(
			on,
			start,
			ArrangeKnobs.value_text(info, piece.from),
			size,
			ink,
			HORIZONTAL_ALIGNMENT_LEFT
		)


## A line of words `size` tall beside a height of a lane: over it where there
## is room, else under it.
static func _beside(y: float, box: Rect2, size: int) -> Rect2:
	var tall: float = size + 3.0
	var top: float = y - tall - 1.0 if y - tall - 1.0 >= box.position.y else y + 1.0
	return Rect2(box.position.x, minf(top, box.end.y - tall), box.size.x, tall)


## A piece of a lane as points along it: two for a straight one.
static func _piece_line(
	piece: KnobLanes.Piece, info: Dictionary, inside: Rect2, layout: ArrangeLayout
) -> PackedVector2Array:
	var count: int = 2 if absf(piece.bend) < KnobLanes.BEND_LEAST else CURVE_POINTS
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var bar: float = lerpf(piece.start, piece.end, index / float(count - 1))
		var x: float = layout.cells_x + minf(bar, layout.bars) * layout.bar_wide
		points.append(Vector2(x, _y_of(info, KnobLanes.value_in(piece, bar, info), inside)))
	return points


## Where a value of a knob is up a lane.
static func _y_of(info: Dictionary, value: float, inside: Rect2) -> float:
	return inside.end.y - Param.position(info, value) * inside.size.y


## A track's colour, or the master's.
static func tint_of(song: Song, track: int) -> Color:
	if track < 0 or track >= song.tracks.size():
		return ArrangeScreen.MASTER_TINT
	return song.tracks[track].color
