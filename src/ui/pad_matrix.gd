class_name PadMatrix
extends Control
## The pads of the groovebox's matrix, as lights: the notes of the bar being
## shown, the rows of the key, the step that is playing, and the pad at the
## left end of each row that names and plays it.
##
## It lies over the panel and only draws; the panel takes the mouse. Drawing
## several hundred pads is the dearest thing the panel does, so the pads of
## a synth track are only drawn again when something they show has changed
## (see `_state`), not every frame.

const PAD_OFF: Color = Color(1.0, 1.0, 1.0, 0.05)
const PAD_DEAD: Color = Color(0.0, 0.0, 0.0, 0.25)

var _panel: GrooveboxPanel
## The pads of the bar being shown that have a note on them, as last drawn.
var _cells: Dictionary[int, Note] = {}
## The colour of an empty pad on each row of a synth track, as last drawn.
var _row_fills: Array[Color] = []
## What the pads showed when they were last drawn.
var _drawn: Array = []
## Counts the changes to the song.
var _edits: int = 0


func _init(panel: GrooveboxPanel) -> void:
	_panel = panel
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Music.song_changed.connect(func() -> void: _edits += 1)


func _process(_delta: float) -> void:
	visible = _panel.expanded
	if not is_visible_in_tree():
		return
	size = _panel.size
	var state: Array = _state()
	# The drum rows glow with their drums, so they are drawn every frame;
	# there are few of them.
	if state != _drawn or _track().is_drum():
		_drawn = state
		queue_redraw()


func _draw() -> void:
	var layout: PanelLayout = _panel.layout
	if not layout.readouts.has(&"header"):
		return
	_cells = _read_cells()
	_row_fills = _read_row_fills()
	_paint_header(layout.readouts[&"header"])
	var drums: bool = _track().is_drum()
	for spot: PanelLayout.Spot in layout.pads:
		if spot.kind == PanelLayout.KEY:
			_paint_key(spot)
		elif spot.kind == PanelLayout.PAD and drums:
			_paint_drum_pad(spot)
		elif spot.kind == PanelLayout.PAD:
			_paint_note_pad(spot)


## Everything the pads show, in a form that can be compared with last time.
func _state() -> Array:
	var grid: NoteGrid = _panel.grid
	var keys: LiveKeys = _panel.keys
	var selected: Array = []
	for note: Note in grid.selection():
		selected.append(note.to_array())
	return [
		_edits,
		Music.song,
		Music.selected,
		Music.step if Music.playing else -1,
		grid.bar,
		grid.fold,
		grid.rows(),
		grid.row_pitch(0),
		grid.row_pitch(grid.rows() - 1),
		grid.keyboard_base(),
		keys.on,
		keys.changes,
		_panel.active,
		selected,
	]


func _track() -> Track:
	return _panel.grid.track()


func _text(
	rect: Rect2,
	string: String,
	size_wanted: int,
	color: Color,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	Gear.text(self, rect, string, size_wanted, color, align)


## The strip over the pads: where each beat starts, and a light over the
## step that is playing.
func _paint_header(strip: Rect2) -> void:
	var grid: NoteGrid = _panel.grid
	for column: int in NoteGrid.COLUMNS:
		var step: int = grid.step_at(column)
		if step >= Music.song.length:
			break
		var x: float = PanelLayout.column_x(column)
		var place: Rect2 = Rect2(x, strip.position.y, PanelLayout.PAD_WIDTH, strip.size.y)
		if column % Song.STEPS_PER_BEAT == 0:
			var name: String = "%d.%d" % [grid.bar + 1, column / Song.STEPS_PER_BEAT + 1]
			_text(place, name, Gear.SMALL, Gear.INK, HORIZONTAL_ALIGNMENT_LEFT)
		var playing: bool = Music.playing and Music.step == step
		var light: Rect2 = Rect2(x, strip.end.y - 2.0, PanelLayout.PAD_WIDTH, 2.0)
		draw_rect(light, Color.WHITE if playing else Gear.RING)


## Finds the note on every pad of the bar being shown, in one pass over the
## notes. Keyed by row and column; a note's first pad wins over the pads it
## is held across.
func _read_cells() -> Dictionary[int, Note]:
	var found: Dictionary[int, Note] = {}
	if not _panel.expanded:
		return found
	var grid: NoteGrid = _panel.grid
	var length: int = Music.song.length
	var first: int = grid.step_at(0)
	for row: int in grid.rows():
		var track: Track = Music.song.tracks[grid.row_track(row)]
		var pitch: int = grid.row_pitch(row)
		for note: Note in track.notes:
			if note.step >= length or (note.pitch != pitch and not track.is_drum()):
				continue
			for held: int in mini(note.length, length):
				var column: int = (note.step + held) % length - first
				var cell: int = row * NoteGrid.COLUMNS + column
				if column >= 0 and column < NoteGrid.COLUMNS and (held == 0 or not found.has(cell)):
					found[cell] = note
	return found


func _paint_note_pad(spot: PanelLayout.Spot) -> void:
	var grid: NoteGrid = _panel.grid
	var step: int = grid.step_at(spot.a)
	var rect: Rect2 = spot.rect
	if step >= Music.song.length:
		Gear.pad(self, rect, PAD_DEAD)
		return
	var playhead: bool = Music.playing and Music.step == step
	var note: Note = _cells.get(spot.b * NoteGrid.COLUMNS + spot.a)
	if note == null:
		var fill: Color = _row_fills[spot.b]
		if spot.a % Song.STEPS_PER_BEAT == 0:
			fill.a += 0.05
		Gear.pad(self, rect, fill.lerp(Color.WHITE, 0.2) if playhead else fill)
		return
	var starts: bool = note.step == step
	var strength: float = 0.4 + 0.6 * note.velocity / Note.MAX_VELOCITY
	var lit: Color = _track().color.darkened(1.0 - strength)
	if not starts:
		# The pads a note is held across are lit too, a little dimmer.
		lit = lit.darkened(0.4)
	if playhead:
		lit = lit.lerp(Color.WHITE, 0.6)
	Gear.pad(self, rect, lit, grid.is_selected(Music.selected, note))
	if starts:
		_paint_note_marks(rect, note)


## What the empty pads of each row of a synth track look like: glowing
## faintly if the row's note is in the key, more on the key's root, and dark
## outside the key.
func _read_row_fills() -> Array[Color]:
	var fills: Array[Color] = []
	var track: Track = _track()
	if track.is_drum() or not _panel.expanded:
		return fills
	var key: SongKey = Music.song.key
	for row: int in NoteGrid.ROWS:
		var pitch: int = _panel.grid.row_pitch(row)
		if key.is_root(pitch):
			fills.append(Color(track.color, 0.34))
		elif key.contains(pitch):
			fills.append(Color(track.color, 0.17))
		else:
			fills.append(PAD_OFF)
	return fills


func _paint_drum_pad(spot: PanelLayout.Spot) -> void:
	var grid: NoteGrid = _panel.grid
	var index: int = grid.row_track(spot.b)
	var track: Track = Music.song.tracks[index]
	var step: int = grid.step_at(spot.a)
	var rect: Rect2 = spot.rect
	if step >= Music.song.length:
		Gear.fill(self, rect, PAD_DEAD, 5)
		return
	var playhead: bool = Music.playing and Music.step == step
	var note: Note = _cells.get(spot.b * NoteGrid.COLUMNS + spot.a)
	var base: Color = Color(track.color, 0.2 if spot.a % Song.STEPS_PER_BEAT == 0 else 0.11)
	if playhead:
		base = base.lerp(Color.WHITE, 0.2)
	Gear.fill(self, rect, base, 5)
	if note == null:
		return
	# A hit fills its pad from the bottom: the harder, the higher and brighter.
	var strength: float = float(note.velocity) / Note.MAX_VELOCITY
	var level: Rect2 = rect
	level.size.y = maxf(rect.size.y * strength, 8.0)
	level.position.y = rect.end.y - level.size.y
	var fill: Color = track.color.darkened(0.45 * (1.0 - strength))
	Gear.fill(self, level, fill.lerp(Color.WHITE, 0.6) if playhead else fill, 5)
	if note.chance < Note.MAX_CHANCE:
		var label: Rect2 = Rect2(rect.position.x, rect.end.y - 18.0, rect.size.x, 16.0)
		_text(label, "%d%%" % note.chance, Gear.SMALL, Gear.DARK_TEXT)
	if grid.is_selected(index, note):
		Gear.outline(self, rect, Color.WHITE, 5, 2)


## What a note's first pad says about it: a bar up its left edge for how
## hard it is hit, and its chance if that is not certain.
func _paint_note_marks(rect: Rect2, note: Note) -> void:
	var height: float = (rect.size.y - 6.0) * note.velocity / Note.MAX_VELOCITY
	var bar: Rect2 = Rect2(rect.position.x + 3.0, rect.end.y - 3.0 - height, 3.0, height)
	draw_rect(bar, Color(1.0, 1.0, 1.0, 0.85))
	if note.chance < Note.MAX_CHANCE:
		var label: Rect2 = rect.grow_individual(-8.0, 0.0, -2.0, 0.0)
		_text(label, "%d%%" % note.chance, Gear.SMALL, Gear.DARK_TEXT)


## The pad at the left end of a row. On a synth track it is the row's note,
## named, lit like the row; on the drums it is the drum.
func _paint_key(spot: PanelLayout.Spot) -> void:
	var grid: NoteGrid = _panel.grid
	var index: int = grid.row_track(spot.a)
	var track: Track = Music.song.tracks[index]
	var held: bool = _panel.active == spot
	if track.is_drum():
		var glow: float = 0.75 if index == Music.selected else 0.12
		glow += 0.25 * Music.track_level(index)
		Gear.button(self, spot.rect, track.title, track.color, 1.0 if held else glow)
		return
	var pitch: int = grid.row_pitch(spot.a)
	var key: SongKey = Music.song.key
	var in_key: bool = key.contains(pitch)
	var fill: Color = PAD_OFF
	if key.is_root(pitch):
		fill = Color(track.color, 0.6)
	elif in_key:
		fill = Color(track.color, 0.3)
	if held or _panel.keys.is_holding(index, pitch) or _sounding(spot.a):
		fill = fill.lerp(Color.WHITE, 0.7)
	Gear.pad(self, spot.rect, fill)
	var inside: Rect2 = spot.rect.grow_individual(-6.0, 0.0, -4.0, 0.0)
	var ink: Color = Gear.TEXT if in_key else Gear.INK
	_text(inside, SongKey.pitch_name(pitch), Gear.SMALL + 1, ink, HORIZONTAL_ALIGNMENT_LEFT)
	if _panel.keys.on:
		# Which key of the computer keyboard plays this row.
		var letter: String = LiveKeys.letter(pitch, grid.keyboard_base())
		_text(inside, letter, Gear.SMALL + 1, Gear.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)


## Whether the pattern is playing a note on a row right now.
func _sounding(row: int) -> bool:
	if not Music.playing or Music.bar != _panel.grid.bar:
		return false
	return _cells.has(row * NoteGrid.COLUMNS + Music.step % NoteGrid.COLUMNS)
