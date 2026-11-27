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
## the chosen section (or the names to choose from); the chosen section's
## grid, a row for each track that plays in it and one for each lane of
## changes, a column a bar; along the bottom, playing.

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
## The cells: where the first bar starts, how wide a bar is, how many.
var cells_x: float = 0.0
var bar_wide: float = 0.0
var bars: int = 1
var numbers: Rect2 = Rect2()


## The page's layout for `song`, with entry `chosen` chosen, and the list of
## names showing in place of the tools or not.
func _init(song: Song = null, chosen: int = 0, naming: bool = false) -> void:
	if song == null:
		return
	_header()
	_strip(song)
	if naming:
		_names()
	else:
		_tools()
	_grid(song, song.arrangement[clampi(chosen, 0, song.arrangement.size() - 1)])
	_footer()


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


func _grid(song: Song, index: int) -> void:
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
	var rows: int = maxi(tracks.size(), 1) + SectionLanes.COUNT
	var room: float = GRID.size.y - NUMBERS_TALL - 2.0 - LANES_GAP
	var tall: float = clampf(room / rows, ROW_LEAST, ROW_MOST)
	var y: float = numbers.end.y + 2.0
	if tracks.is_empty():
		# Room for a line saying the section has nothing in it yet.
		track_rows.append(Rect2(GRID.position.x, y, GRID.size.x, tall))
		y += tall
	for track: int in tracks:
		var row: Rect2 = Rect2(GRID.position.x, y, GRID.size.x, tall)
		track_rows.append(row)
		spots["row:%d" % track] = Rect2(row.position, Vector2(NAMES_WIDE, tall))
		for bar: int in bars:
			spots["mute:%d:%d" % [track, bar]] = cell(row, bar)
		y += tall
	y += LANES_GAP
	for lane: int in SectionLanes.COUNT:
		var row: Rect2 = Rect2(GRID.position.x, y, GRID.size.x, tall)
		lane_rows.append(row)
		spots["lane:%d" % lane] = Rect2(row.position, Vector2(NAMES_WIDE, tall))
		for bar: int in bars:
			spots["fx:%d:%d" % [lane, bar]] = cell(row, bar)
		y += tall


func _footer() -> void:
	var x: float = FOOTER.position.x
	for item: Array in FOOTER_ROW:
		spots[item[0]] = Rect2(x, FOOTER.position.y, item[1], FOOTER.size.y)
		x += item[1] + GAP
	shown["help"] = Rect2(x + GAP, FOOTER.position.y, FOOTER.end.x - x - GAP, FOOTER.size.y)
