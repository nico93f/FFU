class_name ArrangeKnobs
extends RefCounted
## The lanes of knobs on the studio laptop's ARRANGE page (iteration 14,
## package B; what a lane is, and how it is kept in a section's changes, is
## `KnobLanes`): which lanes are open, the chooser of a lane's knob, and a
## line drawn along a lane with the pointer.
##
## - The small knob at the end of a track's name (`open:T`), and the MASTER
##   row's (`open:-1`), opens the track's lane under its row and the chooser
##   of its knob in place of the tools; again, it hides the lane (what it
##   moves stays). A lane opens on the knob the section moves, or else on
##   the track's first that matters (a synth's CUTOFF, a drum's LEVEL, the
##   master's ECHO REPEATS). Lanes stay open from section to section; one
##   opens by itself, as a section is chosen, for a track whose knob it
##   moves. When there is no room for another, the one opened first closes.
## - The chooser: a button for each knob (`pick:N`, the ones the section
##   moves marked), CLEAR (what the lane does in this section goes), HIDE,
##   DONE. A tap on a lane's name (`knob:T`) brings it up; the wheel there
##   steps through the knobs.
## - Along a lane (`auto:T:B`) the pointer draws: pressed at one bar and one
##   height, let go at another, the knob goes in a straight line from the
##   one value to the other over those bars (the height is the knob's
##   travel: its foot the least, its top the most; near the dotted line of
##   the song's own value it is that). A tap holds it at that height over
##   the bar; at the song's own, the bar is cleared. The wheel over a line
##   bends it (`KnobLanes.bent`): up eases in, down eases out.
##
## Every edit goes through the laptop's song player, as the section's
## changes (`SongPlayer.set_changes`); a section has at most 64, and an
## edit that would pass that is refused and said on the screen.

## No track: no lane, chooser or line.
const NONE: int = ArrangeLayout.NONE
const OPEN: StringName = &"open"
const KNOB: StringName = &"knob"
const AUTO: StringName = &"auto"
const PICK: StringName = &"pick"
const CLEAR_ID: String = "clear_lane"
const HIDE_ID: String = "hide_lane"
const DONE_ID: String = "done"
## A press that moves less than this (in the screen's pixels) and stays on
## its bar is a tap.
const TAP_PIXELS: float = 5.0
## Near the song's own value (along the knob's travel) a height is that
## value; near the foot or the top, the end; two heights nearer than
## `FLAT` make a hold.
const SNAP_REST: float = 0.05
const SNAP_END: float = 0.03
const FLAT: float = 0.04
## How long the line saying a section is full stays, in msec.
const FULL_MSEC: int = 3000

## The knob each open lane shows, by track (`KnobLanes.MASTER` the master).
var open: Dictionary[int, String] = {}
## Whose knobs the chooser shows in place of the tools, or `NONE`.
var choosing: int = NONE
## A line being drawn: its lane's track (or `NONE`), where it was pressed
## and where the pointer is, in the screen's pixels.
var drawing: int = NONE
var drawn_from: Vector2 = Vector2.ZERO
var drawn_to: Vector2 = Vector2.ZERO

var _laptop: StudioLaptop
## The page, through the laptop: held here, the page and this would keep
## each other alive for ever.
var _page: ArrangePage:
	get:
		return _laptop.arrange
## The lanes in the order they were opened, the first to close for room.
var _order: Array[int] = []
## The song, the section and its revision the lanes were last opened for,
## and the knobs that section moved then.
var _seen: Array = []
var _moved_seen: Array[Array] = []
var _full_until: int = 0


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop


## Once a frame, before the page is laid out: lanes open by themselves for
## the knobs a section moves, the first time it is chosen, and for a knob it
## comes to move later (a knob recorded at an instrument with REC on,
## iteration 16's package E), unless that one's lane was hidden.
func update() -> void:
	var song: Song = _laptop.music.song
	var index: int = _page.section()
	var revision: int = _laptop.music.revision
	if _seen.size() == 3 and _seen[0] == song and _seen[1] == index and _seen[2] == revision:
		return
	var chosen: bool = _seen.size() != 3 or _seen[0] != song or _seen[1] != index
	if _seen.is_empty() or _seen[0] != song:
		open.clear()
		_order.clear()
		choosing = NONE
		drawing = NONE
	_seen = [song, index, revision]
	var moved: Array[Array] = KnobLanes.moved(song.sections[index].changes)
	if not chosen and moved == _moved_seen:
		return
	var rows: Array[int] = ArrangeLayout.tracks_of(song, index)
	for pair: Array in moved:
		var track: int = pair[0]
		var new: bool = chosen or not _moved_seen.has(pair)
		if new and not open.has(track) and (track == KnobLanes.MASTER or rows.has(track)):
			_open(track, pair[1])
	_moved_seen = moved
	_fit(NONE)


## A press on one of the lanes' parts: true if it was one.
func press(pressed: ScreenSpot) -> bool:
	match pressed.kind:
		OPEN:
			_toggle(pressed.index)
		KNOB:
			_page.listing = false
			choosing = NONE if choosing == pressed.index else pressed.index
		AUTO:
			drawing = pressed.index
			drawn_from = screen_pixel()
			if drawn_from == Vector2.INF:
				drawn_from = _page.layout.spots[pressed.id].get_center()
			drawn_to = drawn_from
			_follow_finger(pressed)
		PICK:
			_pick(pressed.index)
		_:
			match pressed.id:
				CLEAR_ID:
					_write(choosing, [])
				HIDE_ID:
					_close(choosing)
					choosing = NONE
				DONE_ID:
					choosing = NONE
				_:
					return false
	return true


## The pointer moves with a line being drawn: true while there is one.
func drag(held: GearPart) -> bool:
	if drawing == NONE or not held is ScreenSpot or held.kind != AUTO:
		return false
	var at: Vector2 = screen_pixel()
	if at != Vector2.INF:
		drawn_to = at
		# The finger goes along with the line, on the cell it is over: the
		# hand nearer it takes over, as along a row of mutes.
		var bar: int = floori(_page.layout.bar_at(at.x))
		var cell: GearPart = _laptop.part("%s:%d:%d" % [AUTO, drawing, bar])
		if cell != null and cell.is_visible_in_tree():
			_follow_finger(cell)
			_laptop.hold(Instrument.POINTER, [cell])
	return true


## The pointer came up: the line drawn goes in. True if there was one.
func release() -> bool:
	if drawing == NONE:
		return false
	var line: Array = _line()
	var track: int = drawing
	drawing = NONE
	if line.is_empty():
		return true
	var made: Array[KnobLanes.Piece] = KnobLanes.paint(
		pieces(track), line[0], line[1] + 1.0, line[2], line[3], rest_of(track), info_of(track)
	)
	_write(track, made)
	return true


## The line being drawn as it would go in, in the screen's pixels: its two
## ends, on the edges of its first and last bars, at the knob's values;
## empty while none is.
func line_drawn() -> PackedVector2Array:
	var line: Array = _line()
	if line.is_empty():
		return PackedVector2Array()
	var layout: ArrangeLayout = _page.layout
	var inside: Rect2 = ArrangeLayout.lane_inside(layout.knob_rows[drawing])
	var info: Dictionary = info_of(drawing)
	var ends: PackedVector2Array = PackedVector2Array()
	for end: int in 2:
		var x: float = layout.cells_x + (line[0] if end == 0 else line[1] + 1.0) * layout.bar_wide
		var along: float = Param.position(info, line[2 + end])
		ends.append(Vector2(x, inside.end.y - along * inside.size.y))
	return ends


## The wheel over a lane bends its line there, over its name steps its
## knob: true if it was one of the lanes' parts.
func wheel(over: ScreenSpot, notches: int, fine: bool) -> bool:
	match over.kind:
		AUTO:
			var by: float = notches * KnobLanes.BEND_STEP * (0.25 if fine else 1.0)
			_write(over.index, KnobLanes.bent(pieces(over.index), over.second, by))
		KNOB:
			var knobs: Array[Array] = KnobLanes.knobs(_laptop.music.song, over.index)
			var at: int = _index_of(over.index, open.get(over.index, ""))
			_set_knob(over.index, knobs[posmod(at + notches, knobs.size())][1])
		_:
			return false
	return true


## The pieces of a track's lane in the chosen section.
func pieces(track: int) -> Array[KnobLanes.Piece]:
	var music: SongPlayer = _laptop.music
	var here: Section = music.song.sections[_page.section()]
	return KnobLanes.read(
		here.changes,
		track,
		open.get(track, ""),
		rest_of(track),
		here.length_in_bars(),
		info_of(track)
	)


## Where the song has the knob of a track's lane.
func rest_of(track: int) -> float:
	return _laptop.music.get_param(open.get(track, ""), track)


func info_of(track: int) -> Dictionary:
	return _laptop.music.param_info(open.get(track, ""), track)


## What a lane is called: BASS CUTOFF, MASTER REVERB LEVEL.
func title(track: int) -> String:
	var whose: String = "MASTER"
	if track != KnobLanes.MASTER:
		whose = _laptop.music.song.tracks[track].title.to_upper()
	return "%s %s" % [whose, KnobLanes.label_of(_laptop.music, track, open.get(track, ""))]


## A knob's value as the page writes it, as the dials do: 2.40 kHz, 18 ms,
## 35%.
static func value_text(info: Dictionary, value: float) -> String:
	return ParamDial.format(info, value)


## What a lane's part does, in a few words, for the line along the bottom;
## "" if it is not one of them.
func says(spot: ScreenSpot) -> String:
	var song: Song = _laptop.music.song
	var words: String = ""
	match spot.kind:
		OPEN:
			var names: PackedStringArray = PackedStringArray()
			for knob: Array in KnobLanes.knobs(song, spot.index):
				names.append(knob[0])
			words = "A LANE FOR  %s:  %s" % [_whose(spot.index), ", ".join(names)]
			if open.has(spot.index):
				words = "HIDE THE LANE OF  %s  (WHAT IT MOVES STAYS)" % _whose(spot.index)
		KNOB:
			words = "%s:  ANOTHER KNOB, OR TURN THE WHEEL" % title(spot.index)
			words = _explained(words, spot.index, open.get(spot.index, ""))
		AUTO:
			words = _says_lane(spot.index, spot.second)
		PICK:
			var knobs: Array[Array] = KnobLanes.knobs(song, choosing)
			if spot.index < knobs.size():
				words = "MOVE THE  %s  OF  %s" % [knobs[spot.index][0], _whose(choosing)]
				words = _explained(words, choosing, knobs[spot.index][1])
	if choosing == NONE or not spot.id in [CLEAR_ID, HIDE_ID, DONE_ID]:
		return words
	var buttons: Dictionary[String, String] = {
		CLEAR_ID: "TAKE AWAY WHAT  %s  DOES IN  %s" % [title(choosing), _section_name()],
		HIDE_ID: "HIDE THE LANE:  WHAT IT DOES STAYS",
		DONE_ID: "BACK TO THE TOOLS",
	}
	return buttons[spot.id]


## What is said while a line is drawn, or a section is full: "" for none.
func drawing_says() -> String:
	if Time.get_ticks_msec() < _full_until:
		return "THAT IS ALL A SECTION HOLDS:  %d CHANGES" % Section.MOST_CHANGES
	var line: Array = _line()
	if line.is_empty():
		return ""
	var info: Dictionary = info_of(drawing)
	if line[0] == line[1] and KnobLanes.same(line[2], line[3], info):
		return (
			"%s:  HELD AT  %s  OVER BAR %d"
			% [title(drawing), value_text(info, line[2]), line[0] + 1]
		)
	return (
		"%s:  %s  FROM BAR %d  TO  %s  BY THE END OF BAR %d"
		% [
			title(drawing),
			value_text(info, line[2]),
			line[0] + 1,
			value_text(info, line[3]),
			line[1] + 1
		]
	)


## The knobs of `choosing`'s lane the chosen section moves, by `pick:N`.
func moved_here() -> PackedByteArray:
	var song: Song = _laptop.music.song
	var knobs: Array[Array] = KnobLanes.knobs(song, choosing)
	var found: PackedByteArray = PackedByteArray()
	found.resize(knobs.size())
	for change: Section.Change in song.sections[_page.section()].changes:
		if change.track == choosing:
			var at: int = _index_of(choosing, change.param)
			if at >= 0:
				found[at] = 1
	return found


## Let go of a line being drawn (the laptop was left).
func stop() -> void:
	drawing = NONE


## Where the pointer is on the screen's picture, in its pixels (the laptop's
## `pointer` put through the camera onto the glass), or `Vector2.INF`.
func screen_pixel() -> Vector2:
	var camera: Camera3D = _laptop.get_viewport().get_camera_3d()
	var surface: Node3D = _page.surface
	if camera == null or surface == null or not surface.is_inside_tree():
		return Vector2.INF
	var inverse: Transform3D = surface.global_transform.affine_inverse()
	var from: Vector3 = inverse * camera.project_ray_origin(_laptop.pointer)
	var toward: Vector3 = inverse.basis * camera.project_ray_normal(_laptop.pointer)
	if absf(toward.y) < 0.000001:
		return Vector2.INF
	var local: Vector3 = from + toward * ((ScreenSpot.LIFT - from.y) / toward.y)
	var per: Vector2 = _per_pixel()
	return Vector2(
		local.x / per.x + ArrangeLayout.WIDTH / 2.0, local.z / per.y + ArrangeLayout.HEIGHT
	)


## A point of the screen's picture (in its pixels) in the world, or
## `Vector3.INF`.
func screen_point(pixel: Vector2) -> Vector3:
	var surface: Node3D = _page.surface
	if surface == null or not surface.is_inside_tree():
		return Vector3.INF
	var per: Vector2 = _per_pixel()
	return surface.to_global(
		Vector3(
			(pixel.x - ArrangeLayout.WIDTH / 2.0) * per.x,
			ScreenSpot.LIFT,
			(pixel.y - ArrangeLayout.HEIGHT) * per.y
		)
	)


## For the tools and tests: a lane's cell at a height, `auto:T:B@0.9` (0 at
## the lane's foot, 1 at its top), in the world; `Vector3.INF` if there is
## no such cell.
func point_at(id: String) -> Vector3:
	var pieces_of: PackedStringArray = id.split("@")
	var cell: Rect2 = _page.layout.spots.get(pieces_of[0], Rect2())
	if cell.size == Vector2.ZERO or pieces_of.size() != 2:
		return Vector3.INF
	var inside: Rect2 = ArrangeLayout.lane_inside(cell)
	var height: float = clampf(pieces_of[1].to_float(), 0.0, 1.0)
	return screen_point(Vector2(cell.get_center().x, inside.end.y - height * inside.size.y))


# --- inside ---


func _toggle(track: int) -> void:
	if open.has(track):
		_close(track)
		if choosing == track:
			choosing = NONE
		return
	var param: String = _first_knob(track)
	if param.is_empty():
		return
	_open(track, param)
	_fit(track)
	_page.listing = false
	choosing = track if open.has(track) else NONE


func _open(track: int, param: String) -> void:
	open[track] = param
	_order.erase(track)
	_order.append(track)


func _close(track: int) -> void:
	open.erase(track)
	_order.erase(track)
	if drawing == track:
		drawing = NONE


## Close the lanes opened first until those open have room, but `keep`.
func _fit(keep: int) -> void:
	var music: SongPlayer = _laptop.music
	while _order.size() > 1:
		var laid: ArrangeLayout = ArrangeLayout.new(music.song, _page.chosen, false, open)
		if laid.fits:
			return
		var oldest: int = _order[0] if _order[0] != keep else _order[1]
		_close(oldest)


## The knob a lane opens on: one the chosen section moves, or the track's
## first that matters.
func _first_knob(track: int) -> String:
	var song: Song = _laptop.music.song
	for pair: Array in KnobLanes.moved(song.sections[_page.section()].changes):
		if pair[0] == track:
			return pair[1]
	var knobs: Array[Array] = KnobLanes.knobs(song, track)
	if knobs.is_empty():
		return ""
	var synth: bool = track >= 0 and not song.tracks[track].is_drum()
	return knobs[1][1] if synth else knobs[0][1]


func _pick(index: int) -> void:
	var knobs: Array[Array] = KnobLanes.knobs(_laptop.music.song, choosing)
	if index >= 0 and index < knobs.size():
		_set_knob(choosing, knobs[index][1])


func _set_knob(track: int, param: String) -> void:
	if open.has(track):
		open[track] = param


func _index_of(track: int, param: String) -> int:
	var knobs: Array[Array] = KnobLanes.knobs(_laptop.music.song, track)
	for index: int in knobs.size():
		if knobs[index][1] == param:
			return index
	return -1


## The line being drawn as it would go in: `[first bar, last bar, value at
## the first's start, value at the last's end]`, left to right (dragged
## leftwards, the ends swap); a tap holds one value; two values that near
## each other hold the first. Empty while none is drawn.
func _line() -> Array:
	if drawing == NONE or not open.has(drawing) or not _page.layout.knob_rows.has(drawing):
		return []
	var layout: ArrangeLayout = _page.layout
	var row: Rect2 = layout.knob_rows[drawing]
	var first: int = floori(layout.bar_at(drawn_from.x))
	var last: int = floori(layout.bar_at(drawn_to.x))
	var from: float = _value_at(drawing, ArrangeLayout.height_in(row, drawn_from.y))
	var to: float = _value_at(drawing, ArrangeLayout.height_in(row, drawn_to.y))
	if first == last and drawn_from.distance_to(drawn_to) < TAP_PIXELS:
		to = from
	var line: Array = [first, last, from, to] if first <= last else [last, first, to, from]
	var info: Dictionary = info_of(drawing)
	if absf(Param.position(info, line[2]) - Param.position(info, line[3])) < FLAT:
		line[3] = line[2]
	return line


## A height along a lane (0 its foot, 1 its top) as the knob's value: the
## song's own near its line, the ends near the ends.
func _value_at(track: int, height: float) -> float:
	var info: Dictionary = info_of(track)
	var rest: float = rest_of(track)
	if absf(height - Param.position(info, rest)) < SNAP_REST:
		return rest
	if height < SNAP_END:
		height = 0.0
	elif height > 1.0 - SNAP_END:
		height = 1.0
	return Param.value(info, height)


## The lane of `track` in the chosen section made `made`, unless that is more
## than a section holds.
func _write(track: int, made: Array[KnobLanes.Piece]) -> void:
	if not open.has(track):
		return
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	var here: Section = music.song.sections[index]
	var changes: Array[Section.Change] = KnobLanes.write(
		here.changes,
		track,
		open[track],
		made,
		rest_of(track),
		here.length_in_bars(),
		info_of(track)
	)
	if changes.size() > Section.MOST_CHANGES:
		_full_until = Time.get_ticks_msec() + FULL_MSEC
		return
	music.set_changes(index, changes)


## The finger on a lane goes where the pointer is.
func _follow_finger(spot: GearPart) -> void:
	var at: Vector3 = screen_point(drawn_to)
	if at != Vector3.INF:
		spot.touch = spot.to_local(at)


static func _per_pixel() -> Vector2:
	return StudioLaptopBody.SCREEN_SIZE / Vector2(ArrangeLayout.WIDTH, ArrangeLayout.HEIGHT)


## The words, and after them what the knob does (`GearWords`, iteration
## 17's package D), where it has a line.
func _explained(words: String, track: int, param: String) -> String:
	var whose: int = SongPlayer.GLOBAL if track == KnobLanes.MASTER else track
	var about: PackedStringArray = GearWords.about(GearWords.param_key(param, whose, _laptop.music))
	return words if about.is_empty() else "%s   %s" % [words, about[0].to_upper()]


func _whose(track: int) -> String:
	if track == KnobLanes.MASTER:
		return "THE MASTER"
	return _laptop.music.song.tracks[track].title.to_upper()


func _section_name() -> String:
	return _laptop.music.song.sections[_page.section()].name


func _says_lane(track: int, bar: int) -> String:
	if not open.has(track):
		return ""
	var info: Dictionary = info_of(track)
	var rest: float = rest_of(track)
	var words: String = "%s  BAR %d:  " % [title(track), bar + 1]
	var at: Vector2 = screen_pixel()
	var row: Rect2 = _page.layout.knob_rows.get(track, Rect2())
	if at != Vector2.INF and row.has_point(at):
		words += (
			"%s HERE  " % value_text(info, _value_at(track, ArrangeLayout.height_in(row, at.y)))
		)
	var piece: KnobLanes.Piece = KnobLanes.at(pieces(track), bar)
	if piece != null and not piece.holds():
		return words + "WHEEL: BEND IT"
	return words + "(THE SONG'S %s)  DRAG A LINE, TAP TO HOLD" % value_text(info, rest)
