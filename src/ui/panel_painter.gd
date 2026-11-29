class_name PanelPainter
extends RefCounted
## Draws the groovebox's faceplate onto its panel: the plates, and every
## button and encoder where `PanelLayout` puts them, with the lights that
## move with the music. The display has its own painter, `DisplayPainter`,
## and the pads draw themselves (`PadMatrix`).
##
## It only reads. What each thing looks like comes from `Music` and from the
## panel's parts (`grid`, `bank`, `keys`, `shelf`), every frame.

## How long a message about saving or loading stays on.
const MESSAGE_MSEC: int = 4000

var _panel: GrooveboxPanel
var _display: DisplayPainter


func _init(panel: GrooveboxPanel) -> void:
	_panel = panel
	_display = DisplayPainter.new(panel)


func paint() -> void:
	var layout: PanelLayout = _panel.layout
	var whole: Rect2 = Rect2(Vector2.ZERO, layout.size)
	Gear.fill(_panel, whole, Gear.CHASSIS, 14)
	Gear.outline(_panel, whole, Gear.EDGE, 14, 1)
	for plate: Rect2 in layout.plates:
		Gear.fill(_panel, plate, Gear.MODULE, 8)
	for engraving: PanelLayout.Engraving in layout.engravings:
		_text(engraving.rect, engraving.text, Gear.SMALL, Gear.INK, HORIZONTAL_ALIGNMENT_LEFT)
	for spot: PanelLayout.Spot in layout.controls:
		_paint_spot(spot)
	_display.paint()
	var patch: String = _track().patch
	_readout(layout.readouts[&"patch"], "no patch" if patch.is_empty() else patch, _track().color)
	if _panel.expanded:
		_paint_readouts(layout)


func _paint_spot(spot: PanelLayout.Spot) -> void:
	match spot.kind:
		PanelLayout.CELL:
			# The display is `DisplayPainter`'s.
			pass
		PanelLayout.TRACK:
			_paint_track(spot)
		PanelLayout.DIAL:
			_paint_dial(spot, _panel.bank.dial(spot.a), PanelLayout.ENCODER_RADIUS)
		PanelLayout.NOTE_DIAL:
			_paint_note_dial(spot)
		PanelLayout.FILTER:
			_paint_dial(spot, _panel.filter, PanelLayout.FILTER_RADIUS)
		PanelLayout.SOFT:
			_paint_soft(spot)
		_:
			if not _paint_console_button(spot):
				_paint_sequencer_button(spot)


# --- the console ---


func _paint_track(spot: PanelLayout.Spot) -> void:
	var track: Track = Music.song.tracks[spot.a]
	var chosen: bool = spot.a == Music.selected
	var level: float = Music.track_level(spot.a)
	# With many tracks the buttons are small: smaller letters, and no room
	# for the track's number.
	var small: bool = spot.rect.size.x < 70.0
	var glow: float = 1.0 if chosen else 0.1 + 0.3 * level
	Gear.button(_panel, spot.rect, track.title, track.color, glow, 9 if small else 13)
	if not small:
		var corner: Rect2 = Rect2(spot.rect.position + Vector2(5.0, 2.0), Vector2(12.0, 12.0))
		_text(corner, str(spot.a + 1), 9, Gear.DARK_TEXT if chosen else Gear.INK)
	# The light along the bottom is the track playing.
	var light: Rect2 = Rect2(spot.rect.position.x + 6.0, spot.rect.end.y - 7.0, 0.0, 3.0)
	light.size.x = (spot.rect.size.x - 12.0) * level
	_panel.draw_rect(light, Color.WHITE if chosen else track.color)


func _paint_dial(spot: PanelLayout.Spot, dial: Dial, radius: float) -> void:
	var held: bool = _panel.active == spot
	var position: float = -1.0
	var tint: Color = Gear.ACCENT
	if dial != null and dial.available():
		position = dial.position()
		if not dial.group.is_empty():
			tint = Gear.group_tint(dial.group)
	Gear.encoder(_panel, spot.rect.get_center(), radius, position, tint, held)


## One of the VELOCITY, LENGTH and CHANCE encoders, with its name above and
## its value below.
func _paint_note_dial(spot: PanelLayout.Spot) -> void:
	var dial: Dial = _panel.note_dials[spot.a]
	var tint: Color = _track().color
	var on: bool = dial.available()
	Gear.encoder(
		_panel,
		spot.rect.get_center(),
		PanelLayout.ENCODER_RADIUS,
		dial.position(),
		tint,
		_panel.active == spot
	)
	var above: Rect2 = Rect2(spot.rect.position.x - 20.0, spot.rect.position.y - 16.0, 100.0, 14.0)
	_text(above, dial.label, Gear.SMALL, Gear.INK)
	var below: Rect2 = Rect2(spot.rect.position.x - 20.0, spot.rect.end.y + 2.0, 100.0, 18.0)
	_text(below, dial.text(), Gear.LARGE, Gear.TEXT if on else Gear.INK)


## A button under the display: a page of encoders, or a song to load.
func _paint_soft(spot: PanelLayout.Spot) -> void:
	var bank: DialBank = _panel.bank
	var shelf: SongShelf = _panel.shelf
	var label: String = ""
	var tint: Color = _target_tint()
	var glow: float = 0.0
	if shelf.open:
		tint = Gear.WARN
		if spot.a < shelf.shown().size():
			label = "LOAD"
			glow = 0.35
		elif spot.a == PanelLayout.SLOTS - 1:
			label = "MORE" if shelf.has_more_pages() else "CANCEL"
	else:
		var page: int = bank.page_on_button(spot.a)
		if page == DialBank.MORE:
			label = "MORE"
		elif page != DialBank.NO_PAGE:
			label = bank.pages()[page].title
			glow = 1.0 if page == bank.page_index() else 0.0
	if label.is_empty():
		Gear.fill(_panel, spot.rect, Color(Gear.BUTTON, 0.4), 5)
	else:
		Gear.button(_panel, spot.rect, label, tint, glow, Gear.SMALL)


## Returns false if the spot is not one of the console's buttons.
func _paint_console_button(spot: PanelLayout.Spot) -> bool:
	var rect: Rect2 = spot.rect
	var beat: float = 1.0 - Music.beat_phase
	match spot.kind:
		PanelLayout.MASTER:
			Gear.button(_panel, rect, "MASTER", Gear.ACCENT, 1.0 if _panel.bank.master else 0.0)
		PanelLayout.PATCH:
			Gear.button(_panel, rect, "", _track().color, 0.0)
			Gear.arrow(_panel, rect, Vector2(spot.a, 0.0), Gear.TEXT)
		PanelLayout.PLAY:
			var glow: float = 0.55 + 0.45 * beat if Music.playing else 0.0
			_big_button(rect, "STOP" if Music.playing else "PLAY", "space", Gear.GO, glow)
		PanelLayout.RECORD:
			var glow: float = 0.0
			if Music.recording:
				# Steady with the beat while it records; blinking while it
				# waits for the loop to start.
				var blink: float = float(Time.get_ticks_msec() % 600 < 300)
				glow = 0.6 + 0.4 * beat if Music.playing else 0.25 + 0.6 * blink
			_big_button(rect, "REC", "R", Gear.RECORD, glow)
		PanelLayout.KEYS:
			Gear.button(_panel, rect, "KEYS   M", Gear.ACCENT, float(_panel.keys.on))
		PanelLayout.PADS:
			Gear.button(_panel, rect, "PADS   enter", Gear.ACCENT, float(_panel.expanded))
		PanelLayout.FX:
			Gear.fill(_panel, rect, Color(Gear.ACCENT, 0.16).lerp(Gear.ACCENT, Music.fx), 10)
			Gear.outline(_panel, rect, Color(Gear.ACCENT, 0.5), 10, 1)
			var ink: Color = Gear.TEXT.lerp(Gear.DARK_TEXT, Music.fx)
			_text(rect.grow_individual(0.0, -14.0, 0.0, -34.0), "FX", 22, ink)
			_text(rect.grow_individual(0.0, -48.0, 0.0, -12.0), "hold  F  or  B", Gear.SMALL, ink)
		_:
			return false
	return true


# --- beside the matrix ---


func _paint_sequencer_button(spot: PanelLayout.Spot) -> void:
	var rect: Rect2 = spot.rect
	var grid: NoteGrid = _panel.grid
	var tint: Color = _track().color
	var song: Song = Music.song
	# Pitch, fold and chords mean nothing to a drum: those buttons go dark.
	var pitched: Color = Gear.BUTTON if _track().is_drum() else tint
	match spot.kind:
		PanelLayout.BAR:
			_paint_bar_button(spot)
		PanelLayout.FOLLOW:
			Gear.button(_panel, rect, "FOLLOW", tint, float(grid.follow))
		PanelLayout.BARS:
			var on: bool = song.length == spot.a * Song.STEPS_PER_BAR
			Gear.button(
				_panel, rect, "%d bar%s" % [spot.a, "" if spot.a == 1 else "s"], tint, float(on)
			)
		PanelLayout.DOUBLE:
			var can: bool = song.length * 2 <= PanelLayout.BAR_BUTTONS * Song.STEPS_PER_BAR
			Gear.button(_panel, rect, "DOUBLE IT", tint if can else Gear.BUTTON, 0.0)
		PanelLayout.OCTAVE:
			Gear.button(_panel, rect, "OCT -  Z" if spot.a < 0 else "OCT +  X", pitched, 0.0)
		PanelLayout.SCROLL:
			# An arrow glows when the track has notes out of sight that way.
			Gear.button(_panel, rect, "", pitched, 0.45 if grid.has_notes_beyond(spot.a) else 0.0)
			Gear.arrow(_panel, rect, Vector2(0.0, -spot.a), Gear.TEXT)
		PanelLayout.ROOT, PanelLayout.SCALE:
			Gear.button(_panel, rect, "", Gear.ACCENT, 0.0)
			Gear.arrow(_panel, rect, Vector2(spot.a, 0.0), Gear.TEXT)
		PanelLayout.FOLD:
			Gear.button(_panel, rect, "FOLD", pitched, float(grid.fold))
		PanelLayout.CHORD:
			var names: Dictionary[int, String] = {3: "TRIAD", 4: "7TH", 5: "9TH"}
			Gear.button(_panel, rect, names[spot.a], pitched, float(grid.chord == spot.a))
		PanelLayout.CLEAR:
			_paint_asking(spot, "CLEAR %s" % _track().title)
		PanelLayout.NEW:
			_paint_asking(spot, "NEW")
		PanelLayout.LOAD:
			Gear.button(_panel, rect, "LOAD", Gear.WARN, float(_panel.shelf.open))
		PanelLayout.SAVE:
			Gear.button(_panel, rect, "SAVE", Gear.WARN, 0.0)


## A bar button is lit for the bar the pads show, pulses for the bar that is
## playing, and is dark for a bar the pattern does not have.
func _paint_bar_button(spot: PanelLayout.Spot) -> void:
	var tint: Color = _track().color
	if spot.a >= Music.song.bars():
		Gear.fill(_panel, spot.rect, Color(Gear.BUTTON, 0.4), 5)
		_text(spot.rect, str(spot.a + 1), Gear.NORMAL, Color(Gear.INK, 0.2))
		return
	var playing: bool = Music.playing and Music.bar == spot.a
	var glow: float = 1.0 if spot.a == _panel.grid.bar else 0.0
	if playing:
		glow = maxf(glow, 0.2 + 0.25 * (1.0 - Music.beat_phase))
	Gear.button(_panel, spot.rect, str(spot.a + 1), tint, glow, Gear.NORMAL)
	if playing:
		_panel.draw_circle(spot.rect.position + Vector2(8.0, 8.0), 2.5, Color.WHITE)


## A button that throws work away asks first: it blinks and waits for a
## second press.
func _paint_asking(spot: PanelLayout.Spot, label: String) -> void:
	if _panel.is_armed(spot.kind):
		var blink: float = float(Time.get_ticks_msec() % 400 < 200)
		Gear.button(_panel, spot.rect, "SURE?", Gear.RECORD, 0.5 + 0.5 * blink)
	else:
		Gear.button(_panel, spot.rect, label, Gear.RECORD, 0.0)


## The small readouts beside the matrix: the key, the selected note, the song.
func _paint_readouts(layout: PanelLayout) -> void:
	var key: SongKey = Music.song.key
	_readout(layout.readouts[&"root"], key.root_name(), Gear.ACCENT)
	_readout(layout.readouts[&"scale"], SongKey.SCALE_LABELS[key.scale], Gear.ACCENT)
	var chosen: Array[Note] = _panel.grid.selection()
	var about: String = "new notes"
	if not chosen.is_empty():
		var first: Note = chosen[0]
		var what: String = "hit" if _track().is_drum() else SongKey.pitch_name(first.pitch)
		if chosen.size() > 1:
			what += " +%d" % (chosen.size() - 1)
		var beat: int = first.step % Song.STEPS_PER_BAR
		about = "%s   bar %d  step %d" % [what, first.step / Song.STEPS_PER_BAR + 1, beat + 1]
	_text(layout.readouts[&"note"], about, Gear.NORMAL, _track().color, HORIZONTAL_ALIGNMENT_RIGHT)
	var shelf: SongShelf = _panel.shelf
	var status: String = Music.song.name
	if Time.get_ticks_msec() - shelf.message_msec < MESSAGE_MSEC and not shelf.message.is_empty():
		status = shelf.message
	_text(layout.readouts[&"status"], status, Gear.NORMAL, Gear.WARN, HORIZONTAL_ALIGNMENT_RIGHT)


# --- helpers ---


func _track() -> Track:
	return _panel.grid.track()


## The colour of what the encoders are on: the track's, or the master's.
func _target_tint() -> Color:
	return Gear.ACCENT if _panel.bank.master else _track().color


## A button with a second, smaller line under its name: the key that
## presses it.
func _big_button(rect: Rect2, label: String, hint: String, tint: Color, glow: float) -> void:
	Gear.button(_panel, rect, "", tint, glow)
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	_text(rect.grow_individual(0.0, -4.0, 0.0, -16.0), label, Gear.LARGE, ink)
	_text(rect.grow_individual(0.0, -26.0, 0.0, -4.0), hint, Gear.SMALL, Color(ink, 0.7))


## A little window that shows a name.
func _readout(rect: Rect2, string: String, tint: Color) -> void:
	Gear.fill(_panel, rect, Gear.GLASS, 3)
	_text(rect.grow_individual(-4.0, 0.0, -4.0, 0.0), string, Gear.NORMAL, tint)


func _text(
	rect: Rect2,
	string: String,
	size: int,
	color: Color,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	Gear.text(_panel, rect, string, size, color, align)
