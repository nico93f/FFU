class_name DisplayPainter
extends RefCounted
## Draws the groovebox's display: a line about the song and what the
## encoders are on, and under it one place for each of the eight encoders
## with the name and value of what it turns. While the list of songs is open
## the eight places are songs instead, each over the button that loads it.

const SEPARATOR: Color = Color(1.0, 1.0, 1.0, 0.06)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.6)

var _panel: GrooveboxPanel


func _init(panel: GrooveboxPanel) -> void:
	_panel = panel


func paint() -> void:
	var glass: Rect2 = _panel.layout.display
	Gear.fill(_panel, glass, Gear.GLASS, 6)
	Gear.outline(_panel, glass, Gear.EDGE, 6, 1)
	if _panel.shelf.open:
		_paint_song_list(glass)
	else:
		_paint_header(glass)
		for slot: int in PanelLayout.SLOTS:
			_paint_dial(_cell(slot), _panel.bank.dial(slot), slot)


## The top line: what the encoders are on, the page, and the song as it
## plays.
func _paint_header(glass: Rect2) -> void:
	var bank: DialBank = _panel.bank
	var song: Song = Music.song
	var track: Track = _panel.grid.track()
	var tint: Color = Gear.ACCENT if bank.master else track.color
	var line: Rect2 = Rect2(glass.position + Vector2(6.0, 4.0), Vector2(glass.size.x - 12.0, 16.0))
	var chip: Rect2 = Rect2(line.position, Vector2(62.0, 16.0))
	Gear.fill(_panel, chip, tint, 3)
	_text(chip, "MASTER" if bank.master else track.title, Gear.SMALL + 1, Gear.DARK_TEXT)
	var page: String = (
		"%s   %d/%d" % [bank.page().title, bank.page_index() + 1, bank.pages().size()]
	)
	_text(_part(line, 70.0, 250.0), page, Gear.NORMAL, tint, HORIZONTAL_ALIGNMENT_LEFT)
	var about: String = (
		"%s      swing %d%%      %s      bar %d/%d"
		% [
			ParamDial.format(Music.param_info("tempo"), song.tempo),
			roundi(song.swing * 100.0),
			song.key.label(),
			Music.bar + 1,
			song.bars()
		]
	)
	_text(_part(line, 300.0, 596.0), about, Gear.NORMAL, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_paint_lights(Vector2(line.end.x - 70.0, line.position.y))


## The lights at the end of the top line: one that jumps with each track,
## and four that count the beats of the bar.
func _paint_lights(corner: Vector2) -> void:
	for index: int in Music.song.set_tracks(0):
		var track: Track = Music.song.tracks[index]
		var height: float = 2.0 + 14.0 * Music.track_level(index)
		var bar: Rect2 = Rect2(corner.x + index * 5.0, corner.y + 16.0 - height, 3.0, height)
		_panel.draw_rect(bar, track.color)
	var beats: int = Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT
	var beat: int = (Music.step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT
	for index: int in beats:
		var lit: bool = Music.playing and index == beat
		var dot: Vector2 = corner + Vector2(38.0 + index * 9.0, 8.0)
		var glow: Color = Color(Gear.ACCENT, 1.0 - 0.6 * Music.beat_phase)
		_panel.draw_circle(dot, 3.0, glow if lit else Gear.RING)


## One encoder's place: its group, its name, its value, and a bar that
## follows it.
func _paint_dial(cell: Rect2, dial: Dial, slot: int) -> void:
	if slot > 0:
		var top: Vector2 = cell.position + Vector2(0.0, 4.0)
		_panel.draw_line(top, top + Vector2(0.0, cell.size.y - 10.0), SEPARATOR)
	if dial == null:
		return
	var tint: Color = Gear.group_tint(dial.group)
	var active: PanelLayout.Spot = _panel.active
	var turning: bool = active != null and active.kind in [PanelLayout.DIAL, PanelLayout.CELL]
	var held: bool = turning and active.a == slot
	if held:
		_panel.draw_rect(cell.grow(-1.0), Color(1.0, 1.0, 1.0, 0.07))
	var inside: Rect2 = cell.grow_individual(-6.0, 0.0, -6.0, 0.0)
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	_text(_row(inside, 2.0, 12.0), dial.group.to_upper(), 9, Color(tint, 0.75), left)
	_text(_row(inside, 14.0, 16.0), dial.label, Gear.NORMAL, DIM, left)
	_text(_row(inside, 31.0, 20.0), dial.text(), Gear.LARGE, Gear.TEXT, left)
	var groove: Rect2 = _row(inside, 55.0, 4.0)
	_panel.draw_rect(groove, Gear.RING)
	groove.size.x *= clampf(dial.position(), 0.0, 1.0)
	_panel.draw_rect(groove, tint)


## The list of songs: each over the button that loads it.
func _paint_song_list(glass: Rect2) -> void:
	var shelf: SongShelf = _panel.shelf
	var line: Rect2 = Rect2(glass.position + Vector2(8.0, 4.0), Vector2(glass.size.x - 16.0, 16.0))
	var title: String = "LOAD A SONG      press the button under it"
	if shelf.has_more_pages():
		# The last button turns the page here, not CANCEL: say which page
		# this is and how to put the list away.
		var pages: Array = [shelf.page + 1, shelf.page_count()]
		title = "LOAD A SONG   %d/%d      press the button under it" % pages
		title += "      LOAD again to close"
	_text(line, title, Gear.NORMAL, Gear.WARN, HORIZONTAL_ALIGNMENT_LEFT)
	var font: Font = ThemeDB.fallback_font
	var shown: Array[SongShelf.Entry] = shelf.shown()
	for slot: int in shown.size():
		var inside: Rect2 = _cell(slot).grow_individual(-6.0, 0.0, -6.0, 0.0)
		var saved: bool = shown[slot].tag == "SAVED"
		var tint: Color = Gear.ACCENT if saved else Gear.WARN
		_text(_row(inside, 2.0, 12.0), shown[slot].tag, 9, tint, HORIZONTAL_ALIGNMENT_LEFT)
		var origin: Vector2 = inside.position + Vector2(0.0, 28.0)
		_panel.draw_multiline_string(
			font,
			origin,
			shown[slot].title,
			HORIZONTAL_ALIGNMENT_LEFT,
			inside.size.x,
			Gear.NORMAL,
			3,
			Gear.TEXT
		)
	var last: Rect2 = _cell(PanelLayout.SLOTS - 1)
	_text(last, "more" if shelf.has_more_pages() else "cancel", Gear.NORMAL, DIM)


func _cell(slot: int) -> Rect2:
	return _panel.layout.spot("cell:%d" % slot).rect


## A strip of a rectangle, from `top` below its top edge.
func _row(rect: Rect2, top: float, height: float) -> Rect2:
	return Rect2(rect.position.x, rect.position.y + top, rect.size.x, height)


## A stretch of a line, from `from` to `to` along it.
func _part(line: Rect2, from: float, to: float) -> Rect2:
	return Rect2(line.position.x + from, line.position.y, to - from, line.size.y)


func _text(
	rect: Rect2,
	string: String,
	size: int,
	color: Color,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	Gear.text(_panel, rect, string, size, color, align)
