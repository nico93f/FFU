class_name KeyboardScreen
extends Control
## What the synth keyboard's screen shows: all of its text.
##
## Top line: its name (or its track's), its sound, the song's key, where the
## loop is. Under it the section whose loop it writes into (iteration 15,
## package A), the track it plays and the keys' range. Middle: the track's
## notes over the whole loop, a column a step and a row a key of the
## keyboard, with the bar the step pads stand for picked out, the playhead,
## and the chosen step. A line about what the keys do now. Bottom: one place
## over each of the eight knobs, with the name and value of what it turns.
##
## Drawn at `KeyboardBody.SCREEN_PIXELS` and shown on the instrument by a
## `GearScreen`.

const WIDTH: float = 800.0
const MARGIN: float = 10.0
## The second line: the section, the track, the keys' range.
const SECTION_LINE: Rect2 = Rect2(MARGIN, 44.0, WIDTH - MARGIN * 2.0, 24.0)
const ROLL: Rect2 = Rect2(MARGIN, 72.0, WIDTH - MARGIN * 2.0, 108.0)
const STATUS: Rect2 = Rect2(MARGIN, 183.0, WIDTH - MARGIN * 2.0, 30.0)
const CELLS: Rect2 = Rect2(0.0, 216.0, WIDTH, 84.0)
## Where the red button's question is asked, over the notes.
const WARNING: Rect2 = Rect2(180.0, 60.0, WIDTH - 360.0, 108.0)
## What a click opens the piano roll from (iteration 15, package C): the
## notes and the lines over and under them; the SOUNDS page from, the
## sound's name; the SHAPE page, the knobs' places (package D).
const OPENS_ROLL: Rect2 = Rect2(0.0, 42.0, WIDTH, 172.0)
const OPENS_SOUNDS: Rect2 = Rect2(140.0, 0.0, 316.0, 42.0)
const OPENS_SHAPE: Rect2 = Rect2(0.0, 216.0, WIDTH, 84.0)
## Where it says so, on the section's line, between the track and the keys'
## range.
const ROLL_HINT: Rect2 = Rect2(470.0, 46.0, 216.0, 20.0)
const BIG: int = 26
const MEDIUM: int = 21
const SMALL: int = 17
const BACK: Color = Color(0.02, 0.03, 0.045)
const LANE: Color = Color(1.0, 1.0, 1.0, 0.035)
const SHOWN_BAR: Color = Color(1.0, 1.0, 1.0, 0.07)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.14)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.6)
## The least height a note is drawn at, so that it can be seen.
const NOTE_HEIGHT: float = 5.0

## How many steps of the beat the light of a playing loop fades in: it is
## drawn again at each (iteration 17, package F), not every frame.
const BEAT_STEPS: float = 8.0

var _keyboard: SynthKeyboard
## What the picture showed when it was last drawn (`_state`).
var _shown: int = 0


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard


## Drawn again only when what it shows has changed (iteration 17, package F:
## its `GearScreen` is `on_demand`): a picture of the song's state was drawn
## afresh every frame, at about half a millisecond, on every instrument in
## view. Something new it shows goes into `_state`, or it lags.
func _process(_delta: float) -> void:
	var state: int = _state()
	if state != _shown:
		_shown = state
		queue_redraw()


## Everything the picture is drawn from, as one number.
func _state() -> int:
	var music: SongPlayer = _keyboard.music
	var writer: StepWriter = _keyboard.writer
	var pager: BarPager = writer.pager
	var slot: GearSlot = _keyboard.slot
	var said: Array = [
		music.revision,
		music.song.get_instance_id(),
		music.song.section,
		_keyboard.track,
		_keyboard.base,
		_keyboard.chord,
		writer.step,
		writer.bar(),
		pager.length(),
		pager.bars(),
		pager.sets_length,
		pager.section(),
		music.playing,
		_head(),
		_beat() if not _keyboard.is_recording() else 0.0,
		_keyboard.is_recording(),
		_keyboard.is_armed(),
		_keyboard.pages.index(_keyboard.track),
		music.song.key.get_instance_id(),
	]
	for slot_index: int in KnobPages.SLOTS:
		var dial: Dial = _keyboard.pages.dial(_keyboard.track, slot_index)
		said.append(dial.get_instance_id() if dial != null else 0)
		said.append(dial.position() if dial != null and dial.available() else -1.0)
	for id: String in [
		SynthKeyboard.SCREEN_ID, SynthKeyboard.SCREEN_SOUNDS_ID, SynthKeyboard.SCREEN_SHAPE_ID
	]:
		var spot: GearPart = _keyboard.part(id)
		said.append(spot != null and (spot.hovered or spot.held))
	# The red button's question runs out, and the slot's words come and go:
	# every frame while either is up.
	if _keyboard.is_wiping() or (slot != null and slot.says_something()):
		said.append(Time.get_ticks_msec())
	return hash(said)


## Where the light of a playing loop is in its fade, in steps of the beat:
## steady while it goes with the music cheaply (`Instrument.calm`, which
## changes the picture on the bar alone), or stopped.
func _beat() -> float:
	if _keyboard.calm or not _keyboard.music.playing:
		return 0.0
	return floorf(_keyboard.music.beat_phase * BEAT_STEPS) / BEAT_STEPS


## The step the playhead is drawn on, or -1 for none (stopped, or calm).
func _head() -> int:
	if _keyboard.calm or not _keyboard.music.playing:
		return -1
	return _keyboard.writer.pager.step()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	_draw_header(mine)
	_draw_roll(mine)
	_draw_status(mine)
	for slot: int in KnobPages.SLOTS:
		_draw_cell(slot, _keyboard.pages.dial(_keyboard.track, slot))
	_draw_ways()
	if _keyboard.is_wiping():
		_keyboard.wipe.draw_warning(self, WARNING, _keyboard.wipe_question(), BIG, MEDIUM)
	elif _keyboard.slot != null:
		_keyboard.slot.draw(self, WARNING, BIG, MEDIUM)


## Where a note of the track is drawn, or a rectangle of no size if its
## pitch is off the ends of the keyboard (those are drawn as marks along the
## top or bottom edge instead).
func note_box(note: Note) -> Rect2:
	var row: int = note.pitch - _keyboard.base
	if row < 0 or row >= KeyboardBody.KEY_COUNT or note.step >= _keyboard.writer.pager.length():
		return Rect2()
	var column: float = ROLL.size.x / _keyboard.writer.pager.length()
	var lane: float = ROLL.size.y / KeyboardBody.KEY_COUNT
	var steps: int = mini(note.length, _keyboard.writer.pager.length() - note.step)
	var top: float = ROLL.end.y - (row + 1) * lane
	return Rect2(
		ROLL.position.x + note.step * column,
		top - maxf(NOTE_HEIGHT - lane, 0.0) / 2.0,
		maxf(steps * column - 1.0, 2.0),
		maxf(lane, NOTE_HEIGHT)
	)


## The line of text under the notes: what the keys do now.
func status() -> String:
	var writer: StepWriter = _keyboard.writer
	if _keyboard.is_wiping():
		return "%s  %s" % [_keyboard.wipe_question(), _keyboard.wipe.how()]
	if writer.pager.sets_length:
		var bars: int = _keyboard.writer.pager.bars()
		return (
			"LENGTH: %d %s   PRESS BAR 1 TO %d"
			% [bars, "BAR" if bars == 1 else "BARS", BarPager.MAX_BARS]
		)
	if _keyboard.is_armed():
		return "CLEAR ALL OF %s?  PRESS CLEAR AGAIN" % _keyboard.called()
	if writer.step == StepWriter.NONE:
		var live: String = "LIVE"
		if _keyboard.is_recording():
			live = "RECORDING" if _keyboard.music.playing else "RECORD IS ARMED: PRESS PLAY"
		return live if _keyboard.chord == 0 else "%s   %s" % [live, _chord_name()]
	var names: PackedStringArray = PackedStringArray()
	for note: Note in writer.notes(_keyboard.track):
		names.append(SongKey.pitch_name(note.pitch))
	var where: String = (
		"STEP %d.%d.%d"
		% [
			writer.step / Song.STEPS_PER_BAR + 1,
			(writer.step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT + 1,
			writer.step % Song.STEPS_PER_BEAT + 1
		]
	)
	var holds: String = "EMPTY: PLAY A KEY" if names.is_empty() else " ".join(names)
	return "%s   %s" % [where, holds]


func _chord_name() -> String:
	match _keyboard.chord:
		SongKey.TRIAD:
			return "CHORD: TRIAD"
		SongKey.SEVENTH:
			return "CHORD: 7TH"
		SongKey.NINTH:
			return "CHORD: 9TH"
	return ""


## What the line under the header says: the section it writes into, the
## track, the keys' range. For tests, which cannot see the screen.
func section_line() -> String:
	return "SECTION %s   %s TRACK   %s" % [_keyboard.writer.pager.section(), _track(), _range()]


func _track() -> String:
	return _keyboard.music.song.tracks[_keyboard.track].title.to_upper()


func _range() -> String:
	var top: int = _keyboard.base + KeyboardBody.KEY_COUNT - 1
	return "%s to %s" % [SongKey.pitch_name(_keyboard.base), SongKey.pitch_name(top)]


func _draw_header(mine: Track) -> void:
	var song: Song = _keyboard.music.song
	var chip: Rect2 = Rect2(MARGIN, 6.0, 128.0, 34.0)
	Gear.fill(self, chip, mine.color, 6)
	Gear.text(self, chip.grow(-4.0), _keyboard.called(), BIG, Gear.DARK_TEXT)
	var sound: String = mine.patch if not mine.patch.is_empty() else "no name"
	_left(Rect2(150.0, 6.0, 262.0, 34.0), sound, BIG, mine.color)
	# The way to the SOUNDS page: a click on the name, or M.
	var key: Rect2 = Rect2(418.0, 10.0, 30.0, 26.0)
	Gear.outline(self, key, Color(Gear.ACCENT, 0.6), 4, 1)
	Gear.text(self, key, "M", SMALL, Gear.ACCENT)
	_left(Rect2(460.0, 6.0, 190.0, 34.0), song.key.label(), MEDIUM, Gear.TEXT)
	var bar: String = "BAR %d/%d" % [_keyboard.writer.bar() + 1, _keyboard.writer.pager.bars()]
	var lengthening: bool = _keyboard.writer.pager.sets_length
	var bar_tint: Color = BarPager.LENGTH_COLOR if lengthening else Gear.TEXT
	Gear.text(self, Rect2(660.0, 6.0, 100.0, 34.0), bar, MEDIUM, bar_tint)
	# The section whose loop it writes into, the track, the keys' range.
	var line: Rect2 = SECTION_LINE
	BarPager.draw_section(
		self,
		Rect2(line.position, Vector2(330.0, line.size.y)),
		_keyboard.writer.pager.section(),
		SMALL,
		MEDIUM
	)
	# A synthesizer with a name says its track (ARRANGE's row); a keyboard
	# called by its track says it already.
	if not _keyboard.title.is_empty():
		var track: Rect2 = Rect2(line.position + Vector2(340.0, 0.0), Vector2(230.0, line.size.y))
		_left(track, "%s TRACK" % _track(), SMALL, Color(mine.color, 0.9))
	Gear.text(self, line, _range(), SMALL, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var light: Color = Gear.RING
	if _keyboard.is_recording():
		light = Gear.RECORD
	elif _keyboard.music.playing:
		light = Color(Gear.GO, 1.0 - 0.6 * _beat())
	draw_circle(Vector2(WIDTH - 20.0, 24.0), 8.0, light)


func _draw_roll(mine: Track) -> void:
	var writer: StepWriter = _keyboard.writer
	var steps: int = writer.pager.length()
	var column: float = ROLL.size.x / steps
	var lane: float = ROLL.size.y / KeyboardBody.KEY_COUNT
	draw_rect(ROLL, Color(0.0, 0.0, 0.0, 0.5))
	var shown: float = ROLL.position.x + writer.bar() * Song.STEPS_PER_BAR * column
	var shown_width: float = minf(Song.STEPS_PER_BAR * column, ROLL.end.x - shown)
	draw_rect(Rect2(shown, ROLL.position.y, shown_width, ROLL.size.y), SHOWN_BAR)
	# A faint lane for every C, so the octaves can be told apart.
	for row: int in range(0, KeyboardBody.KEY_COUNT, SongKey.NOTES_PER_OCTAVE):
		var y: float = ROLL.end.y - (row + 1) * lane
		draw_rect(Rect2(ROLL.position.x, y, ROLL.size.x, lane), LANE)
	for step: int in range(0, steps + 1, Song.STEPS_PER_BEAT):
		var x: float = ROLL.position.x + step * column
		var strong: bool = step % Song.STEPS_PER_BAR == 0
		draw_line(
			Vector2(x, ROLL.position.y), Vector2(x, ROLL.end.y), LINE if strong else LANE, 1.0
		)
	if writer.step != StepWriter.NONE:
		var chosen: float = ROLL.position.x + writer.step * column
		draw_rect(Rect2(chosen, ROLL.position.y, column, ROLL.size.y), Color(1.0, 1.0, 1.0, 0.2))
	for note: Note in mine.notes:
		_draw_note(note, mine.color, column)
	if _head() >= 0:
		var head: float = ROLL.position.x + (_head() + 0.5) * column
		draw_line(Vector2(head, ROLL.position.y), Vector2(head, ROLL.end.y), Color.WHITE, 2.0)
	# The way to the piano roll: a click here, or N.
	var spot: ScreenSpot = _keyboard.body.screen_spot if _keyboard.body != null else null
	var lit: bool = spot != null and (spot.hovered or spot.held)
	Gear.fill(self, ROLL_HINT, Color(Gear.ACCENT, 0.85 if lit else 0.22), 4)
	Gear.text(
		self,
		ROLL_HINT.grow(-3.0),
		"PIANO ROLL: CLICK OR N",
		SMALL,
		Gear.DARK_TEXT if lit else Gear.ACCENT
	)
	if lit:
		draw_rect(OPENS_ROLL.grow(-2.0), Color(Gear.ACCENT, 0.6), false, 2.0)


func _draw_note(note: Note, tint: Color, column: float) -> void:
	if note.step >= _keyboard.writer.pager.length():
		return
	var strength: float = 0.45 + 0.55 * note.velocity / float(Note.MAX_VELOCITY)
	var color: Color = tint.lerp(Color.WHITE, 0.15) * strength
	color.a = 1.0 if note.chance >= Note.MAX_CHANCE else 0.55
	var box: Rect2 = note_box(note)
	if box.has_area():
		draw_rect(box, color)
		return
	# Off the ends of the keyboard: a mark on the edge it is beyond.
	var below: bool = note.pitch < _keyboard.base
	var y: float = ROLL.end.y - 2.0 if below else ROLL.position.y
	var x: float = ROLL.position.x + note.step * column
	draw_rect(Rect2(x, y, maxf(column - 1.0, 2.0), 2.0), Color(color, 0.6))


func _draw_status(mine: Track) -> void:
	var page: DialBank.Page = _keyboard.pages.page(_keyboard.track)
	var count: int = _keyboard.pages.pages(_keyboard.track).size()
	var knobs: String = (
		"%s  %d/%d   I: SHAPE" % [page.title, _keyboard.pages.index(_keyboard.track) + 1, count]
	)
	_left(Rect2(STATUS.position, Vector2(260.0, STATUS.size.y)), knobs, SMALL, DIM)
	var wiping: bool = _keyboard.is_wiping()
	var alarm: bool = wiping or _keyboard.is_armed() or _keyboard.is_recording()
	var tint: Color = Gear.WARN if alarm else mine.color
	if _keyboard.writer.pager.sets_length and not wiping:
		tint = BarPager.LENGTH_COLOR
	var line: Rect2 = Rect2(
		STATUS.position + Vector2(260.0, 0.0), STATUS.size - Vector2(260.0, 0.0)
	)
	Gear.text(self, line, status(), MEDIUM, tint, HORIZONTAL_ALIGNMENT_RIGHT)


## The ways to the big screen's other pages, outlined while the pointer is
## on them: the sound's name (SOUNDS), the knobs' places (SHAPE).
func _draw_ways() -> void:
	var ways: Dictionary[String, Rect2] = {
		SynthKeyboard.SCREEN_SOUNDS_ID: OPENS_SOUNDS, SynthKeyboard.SCREEN_SHAPE_ID: OPENS_SHAPE
	}
	for id: String in ways:
		var spot: GearPart = _keyboard.part(id)
		if spot != null and (spot.hovered or spot.held):
			draw_rect(ways[id].grow(-2.0), Color(Gear.ACCENT, 0.7), false, 2.0)
			var says: String = (
				"SOUNDS: CLICK OR M"
				if id == SynthKeyboard.SCREEN_SOUNDS_ID
				else "SHAPE: CLICK OR I"
			)
			var under: Rect2 = Rect2(ROLL_HINT.position, ROLL_HINT.size)
			Gear.fill(self, under, Gear.ACCENT, 4)
			Gear.text(self, under.grow(-3.0), says, SMALL, Gear.DARK_TEXT)


## One knob's place: its name, its value, and a bar that follows it.
func _draw_cell(slot: int, dial: Dial) -> void:
	var width: float = CELLS.size.x / KnobPages.SLOTS
	var cell: Rect2 = Rect2(CELLS.position.x + slot * width, CELLS.position.y, width, CELLS.size.y)
	draw_line(cell.position, Vector2(cell.position.x, cell.end.y), LINE, 1.0)
	if dial != null:
		Gear.dial_cell(self, cell, dial, SynthSections.tint_of(dial.group), SMALL, MEDIUM)


func _left(rect: Rect2, string: String, font_size: int, color: Color) -> void:
	Gear.text(self, rect, string, font_size, color, HORIZONTAL_ALIGNMENT_LEFT)
