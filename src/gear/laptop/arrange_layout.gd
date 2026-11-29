class_name ArrangeLayout
extends RefCounted
## Where everything is on the studio laptop's ARRANGE page, in the screen's
## pixels: what the screen draws (`ArrangeScreen`) and where the fingers go
## (`ArrangePage` puts a `ScreenSpot` on every rectangle in `spots`). Worked
## out again whenever the song or the page changes.
##
## From the top: a header (back to the chords, the song's length, the genre
## and FROM A LOOP); the song as blocks along it, one an entry of its
## arrangement, as wide as its bars (with a smallest width); the tools for
## the chosen section (or the names to choose from, or a lane's knobs); the
## chosen section's grid, a row for each track that plays in it (each with
## the button for its knobs' lane at its name's end, and that lane under it
## while it is open: `KnobLanes`), the MASTER row (its own lane, opened the
## same way) and one for each lane of the five effects, a column a bar;
## along the bottom, playing.

const WIDTH: float = 1080.0
const HEIGHT: float = 470.0
const HEADER: Rect2 = Rect2(0.0, 0.0, WIDTH, 46.0)
const STRIP: Rect2 = Rect2(12.0, 54.0, WIDTH - 24.0, 64.0)
## Where the chosen block's tab and the minutes are, under the blocks.
const UNDER_STRIP: Rect2 = Rect2(12.0, 120.0, WIDTH - 24.0, 16.0)
const TOOLS: Rect2 = Rect2(12.0, 142.0, WIDTH - 24.0, 38.0)
const GRID: Rect2 = Rect2(12.0, 188.0, WIDTH - 24.0, 244.0)
const FOOTER: Rect2 = Rect2(12.0, 436.0, WIDTH - 24.0, 30.0)
## The grid: the names down its left, the bar numbers along its top, the
## gap between the tracks and the lanes, how tall a row may be.
const NAMES_WIDE: float = 96.0
const NUMBERS_TALL: float = 16.0
const LANES_GAP: float = 8.0
const ROW_MOST: float = 26.0
const ROW_LEAST: float = 11.0
## A lane of knobs: how many rows tall, the least and the most it may be
## (a section with more rows than that leaves no room for another), and the
## button at a row's name's end that opens it.
const KNOB_ROWS: float = 2.5
const KNOB_LEAST: float = 22.0
const KNOB_MOST: float = 58.0
## Rows thinner than this with a lane open: they go down to `ROW_LEAST`, and
## the lanes take the rest.
const ROW_SHARE: float = 14.0
const OPEN_WIDE: float = 22.0
## The chooser of a lane's knob, in place of the tools: its title, and its
## three buttons at the right end.
const CHOOSER_TITLE: float = 128.0
const CHOOSER_ENDS: Array[Array] = [["clear_lane", 84.0], ["hide_lane", 76.0], ["done", 76.0]]
## No lane's chooser shows.
const NONE: int = -2
## The blocks: the gap between them, and the narrowest one.
const BLOCK_GAP: float = 4.0
const BLOCK_LEAST: float = 58.0
const GAP: float = 8.0
const GROUP_GAP: float = 18.0

## The tools for the chosen section, and the header's and footer's buttons,
## by id: their widths in order, a gap of `GROUP_GAP` before an empty id.
const TOOL_ROW: Array[Array] = [
	["new", 72.0],
	["copy", 72.0],
	["again", 84.0],
	["remove", 90.0],
	["", 0.0],
	["move:-1", 66.0],
	["move:1", 66.0],
	["", 0.0],
	["long:-8", 44.0],
	["long:-4", 44.0],
	["length", 98.0],
	["long:4", 44.0],
	["long:8", 44.0],
	["", 0.0],
	["name", 140.0],
	["type", 66.0],
]
const FOOTER_ROW: Array[Array] = [["top", 108.0], ["here", 136.0], ["hold", 118.0]]

## Every rectangle a finger can press, by id.
var spots: Dictionary[String, Rect2] = {}
## Rectangles drawn but not pressed (the line of help).
var shown: Dictionary[String, Rect2] = {}
## The blocks, by entry of the arrangement.
var blocks: Array[Rect2] = []
## Where the song starts and ends along the strip, and how many pixels a bar
## is (for the playhead and the minutes).
var strip_x: PackedFloat32Array = PackedFloat32Array()
## The tracks with a row, in order, and each row's rectangle (names and
## cells together).
var tracks: Array[int] = []
var track_rows: Array[Rect2] = []
var lane_rows: Array[Rect2] = []
## The lanes of knobs open, by track (`KnobLanes.MASTER` the master's: the
## MASTER row itself, grown), each lane's rectangle (names and cells); and
## the MASTER row.
var knob_rows: Dictionary[int, Rect2] = {}
var master_row: Rect2 = Rect2()
## Whether every lane open has its room (`KNOB_LEAST`).
var fits: bool = true
## The knobs in the chooser, by `pick:N`, for the lane of `choosing`.
var choosing: int = NONE
var choices: Array[Array] = []
## The cells: where the first bar starts, how wide a bar is, how many.
var cells_x: float = 0.0
var bar_wide: float = 0.0
var bars: int = 1
var numbers: Rect2 = Rect2()


## The page's layout for `song`, with entry `chosen` chosen, the list of
## names showing in place of the tools or not, the lanes of knobs `open`
## (by track, `KnobLanes.MASTER` the master: see `knob_rows`), and the
## chooser of a lane's knob for track `chooser` showing (or `NONE`).
func _init(
	song: Song = null,
	chosen: int = 0,
	naming: bool = false,
	open: Dictionary[int, String] = {},
	chooser: int = NONE
) -> void:
	if song == null:
		return
	_header()
	_strip(song)
	if chooser != NONE:
		_chooser(song, chooser)
	elif naming:
		_names()
	else:
		_tools()
	_grid(song, song.arrangement[clampi(chosen, 0, song.arrangement.size() - 1)], open)
	_footer()


## The bar (from 0, with its fraction) at an x of the screen, inside the
## section; and where along a lane a y is, 0 at its foot and 1 at its top.
func bar_at(x: float) -> float:
	return clampf((x - cells_x) / maxf(bar_wide, 1.0), 0.0, bars - 0.001)


static func height_in(row: Rect2, y: float) -> float:
	var inside: Rect2 = lane_inside(row)
	return clampf((inside.end.y - y) / maxf(inside.size.y, 1.0), 0.0, 1.0)


## Where a lane's line is drawn, inside its row: a little in from its top
## and foot.
static func lane_inside(row: Rect2) -> Rect2:
	var margin: float = clampf(row.size.y * 0.12, 2.0, 5.0)
	return row.grow_individual(0.0, -margin, 0.0, -margin)


## The tracks that have a row for section `index`: those with notes there,
## or muted on any bar of it, in the engine's order.
static func tracks_of(song: Song, index: int) -> Array[int]:
	var here: Section = song.sections[index]
	var found: Array[int] = []
	for track: int in song.tracks.size():
		if not here.patterns[track].is_empty() or here.mutes[track] != 0:
			found.append(track)
	return found


## The x along the strip of a place in the song, in steps from its top.
func x_of(place: float, song: Song) -> float:
	var total: int = maxi(song.total_steps(), 1)
	var entry: int = 0
	var at: int = 0
	while entry < song.arrangement.size() - 1:
		var steps: int = song.sections[song.arrangement[entry]].steps()
		if place < at + steps:
			break
		at += steps
		entry += 1
	if entry >= blocks.size():
		return STRIP.position.x + STRIP.size.x * clampf(place / total, 0.0, 1.0)
	var steps_here: int = maxi(song.sections[song.arrangement[entry]].steps(), 1)
	var block: Rect2 = blocks[entry]
	return block.position.x + block.size.x * clampf((place - at) / steps_here, 0.0, 1.0)


## The rectangle of a bar's cell on a row.
func cell(row: Rect2, bar: int) -> Rect2:
	return Rect2(cells_x + bar * bar_wide, row.position.y, bar_wide, row.size.y)


# --- inside ---


func _header() -> void:
	spots["chords"] = Rect2(12.0, 7.0, 124.0, 32.0)
	spots["genre"] = Rect2(WIDTH - 12.0 - 214.0 - GAP - 176.0, 7.0, 176.0, 32.0)
	spots["loop"] = Rect2(WIDTH - 12.0 - 214.0, 7.0, 214.0, 32.0)


## The blocks along the song: each as wide as its bars, none narrower than
## `BLOCK_LEAST` (if all fit).
func _strip(song: Song) -> void:
	var count: int = song.arrangement.size()
	var room: float = STRIP.size.x - BLOCK_GAP * (count - 1)
	var least: float = minf(BLOCK_LEAST, room / count)
	var lengths: PackedFloat32Array = PackedFloat32Array()
	for entry: int in count:
		lengths.append(song.sections[song.arrangement[entry]].length_in_bars())
	# Blocks too short for their share are made the least; the others share
	# what is left by their bars.
	var at_least: PackedByteArray = PackedByteArray()
	at_least.resize(count)
	var per_bar: float = 0.0
	for _pass: int in count + 1:
		var left: float = room
		var bars_left: float = 0.0
		for entry: int in count:
			if at_least[entry] == 1:
				left -= least
			else:
				bars_left += lengths[entry]
		per_bar = left / maxf(bars_left, 0.001)
		var changed: bool = false
		for entry: int in count:
			if at_least[entry] == 0 and lengths[entry] * per_bar < least:
				at_least[entry] = 1
				changed = true
		if not changed:
			break
	var x: float = STRIP.position.x
	strip_x = PackedFloat32Array([x])
	for entry: int in count:
		var wide: float = least if at_least[entry] == 1 else lengths[entry] * per_bar
		var block: Rect2 = Rect2(x, STRIP.position.y, wide, STRIP.size.y)
		blocks.append(block)
		spots["block:%d" % entry] = block
		x += wide + BLOCK_GAP
		strip_x.append(x - BLOCK_GAP)


func _tools() -> void:
	var x: float = TOOLS.position.x
	for item: Array in TOOL_ROW:
		if item[0].is_empty():
			x += GROUP_GAP - GAP
			continue
		spots[item[0]] = Rect2(x, TOOLS.position.y, item[1], TOOLS.size.y)
		x += item[1] + GAP


## The names to choose from in place of the tools: the eight of
## `Section.NAMES`, TYPE, and the list's button again to close it.
func _names() -> void:
	var count: int = Section.NAMES.size()
	var close: float = 92.0
	var typing: float = 80.0
	var wide: float = (TOOLS.size.x - close - typing - GAP * (count + 1)) / count
	var x: float = TOOLS.position.x
	for index: int in count:
		spots["name:%d" % index] = Rect2(x, TOOLS.position.y, wide, TOOLS.size.y)
		x += wide + GAP
	spots["type"] = Rect2(x, TOOLS.position.y, typing, TOOLS.size.y)
	x += typing + GAP
	spots["name"] = Rect2(x, TOOLS.position.y, close, TOOLS.size.y)


## The knobs of a lane to choose from, in place of the tools: a button each
## (`pick:N`, by its place in `KnobLanes.knobs`), then CLEAR (its changes in
## this section go), HIDE (the lane closes, its changes stay) and DONE.
func _chooser(song: Song, track: int) -> void:
	choosing = track
	choices = KnobLanes.knobs(song, track)
	shown["chooser"] = Rect2(TOOLS.position, Vector2(CHOOSER_TITLE, TOOLS.size.y))
	var right: float = TOOLS.end.x
	for item: Array in CHOOSER_ENDS:
		right -= item[1] + GAP
	var x: float = TOOLS.position.x + CHOOSER_TITLE + GAP
	var count: int = maxi(choices.size(), 1)
	var wide: float = (right - GROUP_GAP - x - GAP * (count - 1)) / count
	for index: int in choices.size():
		spots["pick:%d" % index] = Rect2(x, TOOLS.position.y, wide, TOOLS.size.y)
		x += wide + GAP
	x = right + GAP
	for item: Array in CHOOSER_ENDS:
		spots[item[0]] = Rect2(x, TOOLS.position.y, item[1], TOOLS.size.y)
		x += item[1] + GAP


func _grid(song: Song, index: int, open: Dictionary[int, String]) -> void:
	var here: Section = song.sections[index]
	bars = maxi(ceili(here.length_in_bars()), 1)
	tracks = tracks_of(song, index)
	cells_x = GRID.position.x + NAMES_WIDE + 4.0
	bar_wide = (GRID.end.x - cells_x) / bars
	numbers = Rect2(cells_x, GRID.position.y, GRID.end.x - cells_x, NUMBERS_TALL)
	for bar: int in bars:
		spots["column:%d" % bar] = Rect2(
			cells_x + bar * bar_wide, numbers.position.y, bar_wide, numbers.size.y
		)
	# A row each for the tracks, the MASTER and the five effects; a lane of
	# knobs is `KNOB_ROWS` of them, and gets what is left if that is less.
	var lanes: int = tracks.filter(func(track: int) -> bool: return open.has(track)).size()
	var master_open: bool = open.has(KnobLanes.MASTER)
	if master_open:
		lanes += 1
	var rows: int = maxi(tracks.size(), 1) + (0 if master_open else 1) + SectionLanes.COUNT
	var room: float = GRID.size.y - NUMBERS_TALL - 2.0 - LANES_GAP
	var tall: float = clampf(room / (rows + KNOB_ROWS * lanes), ROW_LEAST, ROW_MOST)
	if lanes > 0 and tall < ROW_SHARE:
		# Crowded: the rows as thin as they go, what is left to the lanes.
		tall = ROW_LEAST
	var lane_tall: float = minf(tall * KNOB_ROWS, KNOB_MOST)
	if lanes > 0:
		lane_tall = minf((room - rows * tall) / lanes, KNOB_MOST)
	fits = lanes == 0 or lane_tall >= KNOB_LEAST - 0.01
	lane_tall = maxf(lane_tall, KNOB_LEAST)
	var y: float = numbers.end.y + 2.0
	if tracks.is_empty():
		# Room for a line saying the section has nothing in it yet.
		track_rows.append(Rect2(GRID.position.x, y, GRID.size.x, tall))
		y += tall
	for track: int in tracks:
		var row: Rect2 = Rect2(GRID.position.x, y, GRID.size.x, tall)
		track_rows.append(row)
		spots["row:%d" % track] = Rect2(row.position, Vector2(NAMES_WIDE - OPEN_WIDE, tall))
		spots["open:%d" % track] = Rect2(
			row.position + Vector2(NAMES_WIDE - OPEN_WIDE, 0.0), Vector2(OPEN_WIDE, tall)
		)
		for bar: int in bars:
			spots["mute:%d:%d" % [track, bar]] = cell(row, bar)
		y += tall
		if open.has(track):
			_knob_lane(track, Rect2(GRID.position.x, y, GRID.size.x, lane_tall))
			y += lane_tall
	y += LANES_GAP
	master_row = Rect2(GRID.position.x, y, GRID.size.x, lane_tall if master_open else tall)
	spots["open:%d" % KnobLanes.MASTER] = Rect2(
		master_row.position + Vector2(NAMES_WIDE - OPEN_WIDE, 0.0), Vector2(OPEN_WIDE, tall)
	)
	if master_open:
		_knob_lane(KnobLanes.MASTER, master_row)
	y += master_row.size.y
	for lane: int in SectionLanes.COUNT:
		var row: Rect2 = Rect2(GRID.position.x, y, GRID.size.x, tall)
		lane_rows.append(row)
		spots["lane:%d" % lane] = Rect2(row.position, Vector2(NAMES_WIDE, tall))
		for bar: int in bars:
			spots["fx:%d:%d" % [lane, bar]] = cell(row, bar)
		y += tall


## A lane of knobs of `track` on `row`: its name (`knob:T`, which opens the
## chooser) down the left, a cell a bar (`auto:T:B`) along it. The master's
## name is under the MASTER row's own.
func _knob_lane(track: int, row: Rect2) -> void:
	knob_rows[track] = row
	var name: Rect2 = Rect2(row.position, Vector2(NAMES_WIDE - OPEN_WIDE, row.size.y))
	if track == KnobLanes.MASTER:
		name = name.grow_individual(0.0, -minf(ROW_MOST, row.size.y * 0.45), 0.0, 0.0)
	spots["knob:%d" % track] = name
	for bar: int in bars:
		spots["auto:%d:%d" % [track, bar]] = cell(row, bar)


func _footer() -> void:
	var x: float = FOOTER.position.x
	for item: Array in FOOTER_ROW:
		spots[item[0]] = Rect2(x, FOOTER.position.y, item[1], FOOTER.size.y)
		x += item[1] + GAP
	shown["help"] = Rect2(x + GAP, FOOTER.position.y, FOOTER.end.x - x - GAP, FOOTER.size.y)
