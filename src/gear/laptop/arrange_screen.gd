class_name ArrangeScreen
extends Control
## The studio laptop's screen on the ARRANGE page (see `ArrangePage`): the
## song as blocks along it in the colours of their names, the block heard lit
## with the playhead moving through it, the chosen one framed and its
## repeats outlined; the tools; the chosen section's grid (its tracks' hits a
## bar, dark where muted) and its lanes of changes as ramps and blocks in the
## laptop's effects' colours; along the bottom, playing, and what the
## pointer is on.
##
## Two layers: this one draws what changes when the song or the page does,
## `live` (a child) what moves with the music and the pointer, so the grid is
## not drawn again sixteen times a bar.

const BACK: Color = Color(0.02, 0.02, 0.04)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.12)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const FAINT: Color = Color(1.0, 1.0, 1.0, 0.06)
const MUTED: Color = Color(0.09, 0.09, 0.11)
## The colours of sections, by the first word of their names. Others get one
## of their own from the name.
const COLORS: Dictionary[String, Color] = {
	"INTRO": Color(0.2, 0.78, 0.86),
	"VERSE": Color(0.33, 0.52, 1.0),
	"RIDDIM": Color(0.33, 0.52, 1.0),
	"GROOVE": Color(0.33, 0.52, 1.0),
	"CHORUS": Color(1.0, 0.76, 0.2),
	"HOOK": Color(1.0, 0.76, 0.2),
	"MELODY": Color(1.0, 0.76, 0.2),
	"BUILD": Color(1.0, 0.5, 0.16),
	"DROP": Color(1.0, 0.24, 0.42),
	"BREAK": Color(0.64, 0.4, 1.0),
	"DUB": Color(0.64, 0.4, 1.0),
	"BRIDGE": Color(0.36, 0.88, 0.42),
	"THIN": Color(0.36, 0.88, 0.42),
	"OUTRO": Color(0.46, 0.6, 0.72),
	"LOOP": Color(0.62, 0.62, 0.68),
}
## How the chosen block is marked.
const CHOSEN: Color = Color.WHITE
## What an empty lane says, faintly.
const LANE_HINTS: Array[String] = [
	"DRAG ALONG THE BARS IT OPENS OVER: A BUILD",
	"DRAG ALONG: BASS ONLY, MUFFLED, COMING IN",
	"DRAG ALONG: HIGHS ONLY, A RISER",
	"TAP A BAR: AN ECHO THROWN ON ITS LAST BEAT.  DRAG: HELD ON",
	"DRAG ALONG: THE GATE CHOPS IT IN TIME",
]
## The FROM A LOOP button's colour.
const LOOP_TINT: Color = Color(1.0, 0.78, 0.3)

## What moves: the playhead, the pointer, what is held.
var live: Live

var _laptop: StudioLaptop
var _shown: Array = []


## The layer that moves with the music and the pointer.
class Live:
	extends Control
	var _screen: ArrangeScreen
	var _shown: Array = []

	func _init(screen: ArrangeScreen) -> void:
		_screen = screen
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		var wanted: Array = _screen.moving()
		if wanted != _shown:
			_shown = wanted
			queue_redraw()

	func _draw() -> void:
		_screen.draw_live(self)


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	live = Live.new(self)
	add_child(live)


func _ready() -> void:
	live.size = size


func _process(_delta: float) -> void:
	var music: SongPlayer = _laptop.music
	var page: ArrangePage = _laptop.arrange
	var wanted: Array = [
		music.revision,
		music.song,
		page.layout,
		page.genre,
		page.genre_chosen,
		music.playing,
		music.holds_section,
		music.shares != null,
	]
	if wanted != _shown:
		_shown = wanted
		queue_redraw()


## The colour of a section by its name: DROP and DROP 2 alike.
static func color_of(name: String) -> Color:
	var first: String = name.get_slice(" ", 0)
	if COLORS.has(first):
		return COLORS[first]
	return Color.from_hsv(float(hash(first) % 360) / 360.0, 0.55, 0.95)


## What the strip and the header say, for tests: every block's name and
## bars, the chosen one in brackets, then the song's length, as
## "[INTRO 4] BUILD 8 DROP 8  20 BARS 0:39".
func says() -> String:
	var music: SongPlayer = _laptop.music
	var song: Song = music.song
	var words: PackedStringArray = PackedStringArray()
	for entry: int in song.arrangement.size():
		var here: Section = song.sections[song.arrangement[entry]]
		var block: String = "%s %d" % [here.name, maxi(ceili(here.length_in_bars()), 1)]
		words.append("[%s]" % block if entry == _laptop.arrange.chosen else block)
	return (
		"%s  %s %s" % [" ".join(words), bars_text(music.song_bars()), clock(music.song_seconds())]
	)


## So many bars, as the screen writes it: 1 BAR, 8 BARS.
static func bars_text(bars: int) -> String:
	return "%d BAR%s" % [bars, "" if bars == 1 else "S"]


## A time as the screen writes it: 2:19.
static func clock(seconds: float) -> String:
	var whole: int = maxi(roundi(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _laptop.music
	var page: ArrangePage = _laptop.arrange
	var layout: ArrangeLayout = page.layout
	if layout.blocks.is_empty():
		return
	_draw_header(music, page, layout)
	_draw_strip(music.song, page, layout)
	_draw_tools(music.song, page, layout)
	_draw_grid(music, page, layout)
	_draw_footer(music, layout)


# --- what moves ---


## What the live layer shows, to draw it again only when that changes.
func moving() -> Array:
	var music: SongPlayer = _laptop.music
	var page: ArrangePage = _laptop.arrange
	var hovered: String = _laptop.hovered.id if _laptop.hovered is ScreenSpot else ""
	var held: PackedStringArray = PackedStringArray()
	for part: GearPart in _laptop.held_parts():
		if part is ScreenSpot:
			held.append(part.id)
	var now: int = Time.get_ticks_msec()
	return [
		music.playing,
		music.song_place,
		music.entry,
		int(music.bar_phase * 4.0) if music.playing else -1,
		hovered,
		held,
		page.drawing,
		page.drawn_from,
		page.drawn_to,
		page.confirming() and (now / 250) % 2 == 0,
		page.naming,
		page.typed,
		(now / 400) % 2 if page.naming else 0,
		snappedf(_laptop.wipe.time_left(), 0.02) if _laptop.is_wiping() else -1.0,
		page.layout,
	]


func draw_live(on: CanvasItem) -> void:
	var music: SongPlayer = _laptop.music
	var page: ArrangePage = _laptop.arrange
	var layout: ArrangeLayout = page.layout
	if layout.blocks.is_empty():
		return
	var song: Song = music.song
	if music.playing:
		_draw_heard(on, music, page, layout)
	for part: GearPart in _laptop.held_parts():
		if part is ScreenSpot and layout.spots.has(part.id):
			Gear.fill(on, layout.spots[part.id], Color(1.0, 1.0, 1.0, 0.28), 5)
	if _laptop.hovered is ScreenSpot and layout.spots.has(_laptop.hovered.id):
		Gear.outline(
			on, layout.spots[_laptop.hovered.id].grow(1.0), Color(1.0, 1.0, 1.0, 0.85), 5, 2
		)
	if page.drawing >= 0 and page.drawing < layout.lane_rows.size():
		var row: Rect2 = layout.lane_rows[page.drawing]
		var first: Rect2 = layout.cell(row, mini(page.drawn_from, page.drawn_to))
		var last: Rect2 = layout.cell(row, maxi(page.drawn_from, page.drawn_to))
		var span: Rect2 = first.merge(last).grow(-1.0)
		var tint: Color = Deck.color_of(SectionLanes.EFFECTS[page.drawing])
		Gear.fill(on, span, Color(tint, 0.35), 4)
		Gear.outline(on, span, tint, 4, 2)
	_draw_help(on, music, page, layout)
	if page.naming:
		_draw_naming(on, page)
	if page.confirming():
		_draw_confirm(on, song, page)
	if _laptop.is_wiping():
		var ask: Rect2 = Rect2(180.0, 150.0, ArrangeLayout.WIDTH - 360.0, 170.0)
		_laptop.wipe.draw_warning(on, ask, _laptop.wipe_question(), 48, 28)


## The block heard lit, the playhead through the strip, and through the grid
## when the chosen block is the one heard (with its bar's column lit).
func _draw_heard(
	on: CanvasItem, music: SongPlayer, page: ArrangePage, layout: ArrangeLayout
) -> void:
	var song: Song = music.song
	var entry: int = music.entry
	var x: float = layout.x_of(music.song_place, song)
	if entry >= 0 and entry < layout.blocks.size():
		# The block heard lights up as far as it has been played, and on the
		# beat.
		var block: Rect2 = layout.blocks[entry]
		var pulse: float = 1.0 - music.beat_phase
		var played: Rect2 = Rect2(block.position, Vector2(x - block.position.x, block.size.y))
		Gear.fill(on, played, Color(1.0, 1.0, 1.0, 0.16 + 0.1 * pulse * pulse), 8)
		var tint: Color = color_of(song.sections[song.arrangement[entry]].name)
		Gear.fill(on, Rect2(block.position, Vector2(block.size.x, 6.0)), tint.lightened(0.6), 3)
		var mark: Rect2 = Rect2(block.position + Vector2(3.0, 8.0), Vector2(20.0, 20.0))
		Gear.arrow(on, mark, Vector2.RIGHT, Color(1.0, 1.0, 1.0, 0.95))
	on.draw_line(
		Vector2(x, ArrangeLayout.STRIP.position.y - 4.0),
		Vector2(x, ArrangeLayout.STRIP.end.y + 4.0),
		Color.WHITE,
		3.0
	)
	if entry != page.chosen:
		return
	var bar: int = music.section_bar
	if bar >= layout.bars:
		return
	var top: float = layout.numbers.position.y
	var bottom: float = layout.lane_rows[-1].end.y if not layout.lane_rows.is_empty() else top
	var column: Rect2 = Rect2(
		layout.cells_x + bar * layout.bar_wide, top, layout.bar_wide, bottom - top
	)
	on.draw_rect(column, Color(1.0, 1.0, 1.0, 0.1))
	var along: float = (music.section_step % Song.STEPS_PER_BAR) / float(Song.STEPS_PER_BAR)
	var line_x: float = column.position.x + column.size.x * along
	on.draw_line(Vector2(line_x, top), Vector2(line_x, bottom), Color(1.0, 1.0, 1.0, 0.8), 2.0)


func _draw_help(
	on: CanvasItem, music: SongPlayer, page: ArrangePage, layout: ArrangeLayout
) -> void:
	var rect: Rect2 = layout.shown.get("help", Rect2())
	var words: String = ""
	if _laptop.hovered is ScreenSpot:
		words = page.says(_laptop.hovered.id)
	var color: Color = Gear.TEXT
	if words.is_empty():
		color = DIM
		var here: Section = music.song.sections[page.section()]
		words = "EDITING  %s:  TAP A BAR TO MUTE IT, DRAG ALONG A LANE FOR AN EFFECT" % here.name
		if music.playing and music.entry != page.chosen:
			words = "HEARD:  %s   EDITING:  %s" % [music.section_name(), here.name]
	Gear.text(on, rect, words, 19, color, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_naming(on: CanvasItem, page: ArrangePage) -> void:
	var box: Rect2 = ArrangeLayout.TOOLS.grow(2.0)
	Gear.fill(on, box, Color(0.05, 0.08, 0.1, 0.98), 8)
	Gear.outline(on, box, Gear.ACCENT, 8, 2)
	var caret: String = "_" if (Time.get_ticks_msec() / 400) % 2 == 0 else " "
	var words: String = "NAME:  %s%s" % [page.typed, caret]
	var line: Rect2 = Rect2(
		box.position + Vector2(16.0, 0.0), Vector2(box.size.x * 0.6, box.size.y)
	)
	Gear.text(on, line, words, 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var how: Rect2 = Rect2(
		box.position.x + box.size.x * 0.6, box.position.y, box.size.x * 0.4 - 16.0, box.size.y
	)
	Gear.text(on, how, "ENTER KEEPS IT   ESC DOES NOT", 18, DIM, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_confirm(on: CanvasItem, song: Song, page: ArrangePage) -> void:
	var box: Rect2 = Rect2(150.0, 150.0, ArrangeLayout.WIDTH - 300.0, 150.0)
	Gear.fill(on, box, Color(0.16, 0.1, 0.0, 0.97), 10)
	Gear.outline(on, box, LOOP_TINT, 10, 3)
	var here: String = song.sections[page.section()].name
	var ask: String = "A WHOLE  %s  SONG FROM  %s ?" % [SongShapes.label(page.genre), here]
	Gear.text(
		on,
		Rect2(box.position + Vector2(16.0, 18.0), Vector2(box.size.x - 32.0, 50.0)),
		ask,
		36,
		Color.WHITE
	)
	var how: String = "THE OTHER SECTIONS GO.  PRESS FROM A LOOP AGAIN"
	Gear.text(
		on,
		Rect2(box.position + Vector2(16.0, 80.0), Vector2(box.size.x - 32.0, 40.0)),
		how,
		24,
		Gear.WARN
	)


# --- what changes with the song ---


func _draw_header(music: SongPlayer, page: ArrangePage, layout: ArrangeLayout) -> void:
	var song: Song = music.song
	draw_rect(ArrangeLayout.HEADER, Color(1.0, 1.0, 1.0, 0.04))
	_button(layout.spots["chords"], "CHORDS", Gear.ACCENT, 0.0, "A", true)
	var title: String = song.name.to_upper() if not song.name.is_empty() else "NO NAME"
	var left: float = layout.spots["chords"].end.x + 16.0
	var right: float = layout.spots["genre"].position.x - 12.0
	var middle: float = left + (right - left) * 0.48
	Gear.text(
		self,
		Rect2(left, 0.0, middle - left, 46.0),
		title,
		26,
		Gear.ACCENT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var length: String = "%s  %s" % [bars_text(music.song_bars()), clock(music.song_seconds())]
	Gear.text(
		self,
		Rect2(middle, 0.0, right - middle, 46.0),
		length,
		30,
		Gear.TEXT,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	var genre: Rect2 = layout.spots["genre"]
	_button(genre, SongShapes.label(page.genre), Color(0.75, 0.8, 1.0), 0.0, "G")
	var caption: String = "GENRE" if page.genre_chosen else "GUESS"
	Gear.text(
		self,
		Rect2(genre.position + Vector2(6.0, 1.0), Vector2(60.0, 12.0)),
		caption,
		10,
		DIM,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	_button(layout.spots["loop"], "FROM A LOOP", LOOP_TINT, 0.85, "L")
	draw_line(
		Vector2(0.0, ArrangeLayout.HEADER.end.y),
		Vector2(ArrangeLayout.WIDTH, ArrangeLayout.HEADER.end.y),
		LINE,
		2.0
	)


## The blocks along the song, the minutes under them, the chosen one framed
## with a tab, its other entries (the same section) outlined.
func _draw_strip(song: Song, page: ArrangePage, layout: ArrangeLayout) -> void:
	_draw_minutes(song, layout)
	var chosen_section: int = page.section()
	for entry: int in layout.blocks.size():
		var block: Rect2 = layout.blocks[entry]
		var here: Section = song.sections[song.arrangement[entry]]
		var tint: Color = color_of(here.name)
		Gear.fill(self, block, tint.darkened(0.35), 8)
		Gear.fill(self, Rect2(block.position, Vector2(block.size.x, 6.0)), tint, 3)
		var ink: Color = Color(1.0, 1.0, 1.0, 0.95)
		var inner: Rect2 = block.grow_individual(-5.0, -8.0, -5.0, -4.0)
		var upper: Rect2 = Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.58))
		Gear.text(self, upper, here.name, 24, ink)
		var lower: Rect2 = Rect2(
			inner.position + Vector2(0.0, inner.size.y * 0.58),
			Vector2(inner.size.x, inner.size.y * 0.42)
		)
		var bars: int = maxi(ceili(here.length_in_bars()), 1)
		Gear.text(
			self, lower, bars_text(bars) if block.size.x > 72.0 else str(bars), 16, Color(ink, 0.75)
		)
		if entry == page.chosen:
			Gear.outline(self, block.grow(3.0), CHOSEN, 10, 4)
			var tab: Rect2 = Rect2(
				block.get_center().x - 46.0, ArrangeLayout.UNDER_STRIP.position.y, 92.0, 16.0
			)
			tab.position.x = clampf(
				tab.position.x,
				ArrangeLayout.STRIP.position.x,
				ArrangeLayout.STRIP.end.x - tab.size.x
			)
			Gear.fill(self, tab, CHOSEN, 5)
			Gear.text(self, tab, "EDITING", 12, Gear.DARK_TEXT)
		elif song.arrangement[entry] == chosen_section:
			Gear.outline(self, block.grow(1.0), Color(1.0, 1.0, 1.0, 0.55), 9, 2)


## A tick a quarter of a minute along under the strip, its time every half.
func _draw_minutes(song: Song, layout: ArrangeLayout) -> void:
	var total: float = song.seconds()
	var row: Rect2 = ArrangeLayout.UNDER_STRIP
	var every: float = 15.0 if total < 360.0 else 30.0
	var at: float = every
	while at < total:
		var place: float = at * song.tempo * Song.STEPS_PER_BEAT / 60.0
		var x: float = layout.x_of(place, song)
		var long: bool = fmod(at, every * 2.0) < 0.5
		draw_line(
			Vector2(x, row.position.y),
			Vector2(x, row.position.y + (6.0 if long else 3.0)),
			DIM,
			1.0
		)
		if long:
			Gear.text(self, Rect2(x - 30.0, row.position.y + 4.0, 60.0, 12.0), clock(at), 11, DIM)
		at += every


func _draw_tools(song: Song, page: ArrangePage, layout: ArrangeLayout) -> void:
	var here: Section = song.sections[page.section()]
	if page.listing:
		for index: int in Section.NAMES.size():
			var id: String = "name:%d" % index
			var name: String = Section.NAMES[index]
			var lit: float = 0.9 if here.name.get_slice(" ", 0) == name else 0.25
			_button(layout.spots[id], name, color_of(name), lit, str(index + 1))
		_button(layout.spots["type"], "TYPE", Gear.ACCENT, 0.0, "T")
		_button(layout.spots["name"], "CLOSE", Color(0.8, 0.8, 0.9), 0.0)
		return
	var plain: Color = Color(0.8, 0.84, 0.95)
	_button(layout.spots["new"], "NEW", plain, 0.0, ArrangePage.KEY_HINTS["new"])
	_button(layout.spots["copy"], "COPY", plain, 0.0, ArrangePage.KEY_HINTS["copy"])
	_button(layout.spots["again"], "AGAIN", plain, 0.0, ArrangePage.KEY_HINTS["again"])
	_button(
		layout.spots["remove"],
		"REMOVE",
		Color(1.0, 0.45, 0.45),
		0.0,
		ArrangePage.KEY_HINTS["remove"]
	)
	_button(layout.spots["move:-1"], "", plain, 0.0, "[")
	_arrow(layout.spots["move:-1"], Vector2.LEFT)
	_button(layout.spots["move:1"], "", plain, 0.0, "]")
	_arrow(layout.spots["move:1"], Vector2.RIGHT)
	for by: int in [-8, -4, 4, 8]:
		var id: String = "long:%d" % by
		_button(
			layout.spots[id],
			"%+d" % by,
			plain,
			0.0,
			ArrangePage.KEY_HINTS[id] if absi(by) == 4 else ""
		)
	var length: Rect2 = layout.spots.get("length", layout.shown.get("length", Rect2()))
	Gear.fill(self, length, Color(0.0, 0.0, 0.0, 0.6), 6)
	Gear.outline(self, length, color_of(here.name), 6, 2)
	var bars: int = maxi(ceili(here.length_in_bars()), 1)
	Gear.text(self, length.grow(-4.0), bars_text(bars), 22, Color.WHITE)
	_button(layout.spots["name"], "NAME  %s" % here.name, color_of(here.name), 0.3)
	_button(layout.spots["type"], "TYPE", Gear.ACCENT, 0.0, "T")


func _draw_grid(music: SongPlayer, page: ArrangePage, layout: ArrangeLayout) -> void:
	var song: Song = music.song
	var index: int = page.section()
	var here: Section = song.sections[index]
	var top: float = layout.numbers.position.y
	var bottom: float = layout.lane_rows[-1].end.y
	# Every other group of four bars a shade lighter, for counting.
	for bar: int in layout.bars:
		if (bar / 4) % 2 == 1:
			draw_rect(
				Rect2(layout.cells_x + bar * layout.bar_wide, top, layout.bar_wide, bottom - top),
				FAINT
			)
		var number: Rect2 = Rect2(
			layout.cells_x + bar * layout.bar_wide, top, layout.bar_wide, layout.numbers.size.y
		)
		var bright: bool = bar % 4 == 0
		Gear.text(
			self,
			number,
			str(bar + 1),
			12 if layout.bar_wide > 22.0 else 10,
			Gear.TEXT if bright else DIM
		)
	var caption: Rect2 = Rect2(
		ArrangeLayout.GRID.position.x, top, ArrangeLayout.NAMES_WIDE, layout.numbers.size.y
	)
	Gear.text(self, caption, here.name, 12, color_of(here.name), HORIZONTAL_ALIGNMENT_LEFT)
	if layout.tracks.is_empty():
		var row: Rect2 = layout.track_rows[0]
		Gear.text(
			self,
			row,
			"NOTHING PLAYS IN  %s  YET:  PLAY SOMETHING ON THE INSTRUMENTS" % here.name,
			16,
			DIM
		)
	for row_index: int in layout.tracks.size():
		_draw_track(
			here,
			song.tracks[layout.tracks[row_index]],
			layout.tracks[row_index],
			layout.track_rows[row_index],
			layout
		)
	var spans: Array[SectionLanes.Span] = page.spans()
	for lane: int in SectionLanes.COUNT:
		_draw_lane(lane, spans, layout.lane_rows[lane], layout)


## A track's row: its name in its colour; a cell a bar, lit with its hits
## where it plays, dark where it is muted.
func _draw_track(
	here: Section, track: Track, index: int, row: Rect2, layout: ArrangeLayout
) -> void:
	var name: Rect2 = Rect2(
		row.position + Vector2(4.0, 0.0), Vector2(ArrangeLayout.NAMES_WIDE - 8.0, row.size.y)
	)
	Gear.text(
		self,
		name,
		track.title.to_upper(),
		mini(15, int(row.size.y * 0.7)),
		track.color.lightened(0.2),
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var pattern: TrackPattern = here.patterns[index]
	var hits: PackedByteArray = PackedByteArray()
	hits.resize(maxi(pattern.length, 1))
	for note: Note in pattern.notes:
		if note.step >= 0 and note.step < hits.size():
			hits[note.step] = 1
	var loop: int = maxi(here.loop_steps(), 1)
	var ticks: PackedVector2Array = PackedVector2Array()
	for bar: int in layout.bars:
		var cell: Rect2 = layout.cell(row, bar).grow(-1.0)
		if here.is_muted(index, bar):
			draw_rect(cell, MUTED)
			var mid: float = cell.get_center().y
			draw_line(
				Vector2(cell.position.x + cell.size.x * 0.3, mid),
				Vector2(cell.end.x - cell.size.x * 0.3, mid),
				Color(1.0, 1.0, 1.0, 0.18),
				2.0
			)
			continue
		draw_rect(cell, track.color.darkened(0.74))
		var step_wide: float = cell.size.x / Song.STEPS_PER_BAR
		for step: int in Song.STEPS_PER_BAR:
			var at: int = posmod(bar * Song.STEPS_PER_BAR + step, loop) % hits.size()
			if hits[at] == 1:
				var x: float = cell.position.x + (step + 0.5) * step_wide
				ticks.append(Vector2(x, cell.position.y + cell.size.y * 0.22))
				ticks.append(Vector2(x, cell.end.y - cell.size.y * 0.22))
	if not ticks.is_empty():
		var ink: Color = track.color.lightened(0.45)
		draw_multiline(ticks, ink, maxf(1.5, minf(2.5, layout.bar_wide / 22.0)))


## A lane: its name in its effect's colour; its stretches as ramps (a
## sweep), blocks (a hold) or a slim block on a bar's last beat.
func _draw_lane(
	lane: int, spans: Array[SectionLanes.Span], row: Rect2, layout: ArrangeLayout
) -> void:
	var tint: Color = Deck.color_of(SectionLanes.EFFECTS[lane])
	var name: Rect2 = Rect2(
		row.position + Vector2(4.0, 0.0), Vector2(ArrangeLayout.NAMES_WIDE - 8.0, row.size.y)
	)
	Gear.text(
		self,
		name,
		SectionLanes.NAMES[lane],
		mini(15, int(row.size.y * 0.7)),
		tint,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var lane_box: Rect2 = Rect2(
		layout.cells_x, row.position.y + 1.0, layout.bar_wide * layout.bars, row.size.y - 2.0
	)
	draw_rect(lane_box, Color(tint, 0.06))
	for bar: int in range(1, layout.bars):
		var x: float = layout.cells_x + bar * layout.bar_wide
		draw_line(Vector2(x, lane_box.position.y), Vector2(x, lane_box.end.y), FAINT, 1.0)
	if not spans.any(func(span: SectionLanes.Span) -> bool: return span.lane == lane):
		# An empty lane says, faintly, what it is for.
		var letters: int = mini(13, int(row.size.y * 0.62))
		Gear.text(self, lane_box, LANE_HINTS[lane], letters, Color(tint, 0.4))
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
		draw_colored_polygon(shape, Color(tint, 0.7))
		draw_polyline(PackedVector2Array([shape[1], shape[2]]), tint.lightened(0.4), 2.0)
		# The word where the ramp is low, so that it reads on the dark.
		var wide: float = x1 - x0
		var word: String = SectionLanes.word(lane, span.shape)
		var letters: int = mini(13, int(row.size.y * 0.62))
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
			Gear.text(self, words, word, letters, ink, align)


func _draw_footer(music: SongPlayer, layout: ArrangeLayout) -> void:
	draw_line(
		Vector2(0.0, ArrangeLayout.FOOTER.position.y - 3.0),
		Vector2(ArrangeLayout.WIDTH, ArrangeLayout.FOOTER.position.y - 3.0),
		LINE
	)
	_button(
		layout.spots["top"],
		"STOP" if music.playing else "PLAY",
		Gear.GO,
		0.9 if music.playing else 0.0,
		"SPACE"
	)
	_button(layout.spots["here"], "FROM HERE", Gear.GO, 0.0, "ENTER")
	_button(layout.spots["hold"], "LOOP IT", Gear.WARN, 0.9 if music.holds_section else 0.0, "H")


## A button on the screen: dark, or lit in `tint`; the computer's key for it
## small in its corner.
func _button(
	rect: Rect2, label: String, tint: Color, glow: float, key: String = "", back: bool = false
) -> void:
	var inner: Rect2 = rect
	Gear.button(self, inner, "", tint, glow)
	var words: Rect2 = rect.grow_individual(-4.0, 0.0, -4.0, 0.0)
	if back:
		_arrow(Rect2(rect.position, Vector2(rect.size.y, rect.size.y)), Vector2.LEFT)
		words.position.x += rect.size.y * 0.7
		words.size.x -= rect.size.y * 0.7
	if not key.is_empty():
		words.size.x -= 8.0
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	Gear.text(self, words, label, 17, ink)
	if not key.is_empty():
		var corner: Rect2 = Rect2(rect.end.x - 40.0, rect.end.y - 11.0, 37.0, 10.0)
		Gear.text(self, corner, key, 9, Color(GearLook.HINT, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)


func _arrow(rect: Rect2, direction: Vector2) -> void:
	Gear.arrow(self, rect, direction, Gear.TEXT)
