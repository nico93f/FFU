class_name RollScreen
extends Control
## What a synthesizer's piano roll shows on its big screen (iteration 15,
## package C): drawn at `RollLayout.PIXELS` and shown by the `GearScreen` of
## its `RollStand`, where `RollLayout` says.
##
## Readable at a glance, as a producer's: every pitch a row, the key's lit
## and its root in the track's colour, the others darker but there (a piano
## roll never hides a note); the bars with the song's chord over each; the
## notes in the track's colour, brighter the harder they are hit, named
## when there is room, white-edged when selected; what is off the rows
## shown marked at their edges and along the strip at the right; the
## velocities under them; the playhead; and a line that says what a press
## would do, or what was just done.

const BACK: Color = Color(0.02, 0.024, 0.04)
const FIELD: Color = Color(0.045, 0.05, 0.075)
const IN_KEY: Color = Color(1.0, 1.0, 1.0, 0.05)
const OUT_OF_KEY: Color = Color(0.0, 0.0, 0.0, 0.32)
const OCTAVE: Color = Color(1.0, 1.0, 1.0, 0.16)
const BAR_LINE: Color = Color(1.0, 1.0, 1.0, 0.34)
const BEAT_LINE: Color = Color(1.0, 1.0, 1.0, 0.13)
const STEP_LINE: Color = Color(1.0, 1.0, 1.0, 0.045)
const WHITE_KEY: Color = Color(0.8, 0.8, 0.78)
const BLACK_KEY: Color = Color(0.16, 0.16, 0.19)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const HINT: Color = Color(0.55, 0.85, 1.0, 0.8)
const BIG: int = 26
const MEDIUM: int = 20
const SMALL: int = 15
const TINY: int = 12

var _keyboard: SynthKeyboard
var _roll: PianoRoll


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_roll = _keyboard.roll
	var music: SongPlayer = _keyboard.music
	var mine: Track = music.song.tracks[_keyboard.track]
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	_draw_header(mine)
	_draw_tools(mine)
	_draw_ruler(mine)
	_draw_rows(mine)
	_draw_grid()
	_draw_notes(mine)
	_draw_piano(mine)
	_draw_scroll(mine)
	_draw_lane(mine)
	_draw_footer()
	if _keyboard.is_wiping():
		var warning: Rect2 = Rect2(400.0, 300.0, 800.0, 200.0)
		_keyboard.wipe.draw_warning(self, warning, _keyboard.wipe_question(), BIG, MEDIUM)


# --- the top ---


func _draw_header(mine: Track) -> void:
	var line: Rect2 = RollLayout.HEADER
	var chip: Rect2 = Rect2(line.position, Vector2(150.0, line.size.y))
	Gear.fill(self, chip, mine.color, 6)
	Gear.text(self, chip.grow(-5.0), _keyboard.called(), BIG, Gear.DARK_TEXT)
	var sound: String = mine.patch if not mine.patch.is_empty() else "no name"
	_left(
		Rect2(line.position.x + 162.0, line.position.y, 250.0, line.size.y), sound, BIG, mine.color
	)
	var section: Rect2 = Rect2(line.position.x + 420.0, line.position.y + 7.0, 250.0, 32.0)
	BarPager.draw_section(self, section, _keyboard.writer.pager.section(), SMALL, MEDIUM)
	var key: String = _keyboard.music.song.key.upper_label()
	_left(
		Rect2(line.position.x + 680.0, line.position.y, 220.0, line.size.y), key, MEDIUM, Gear.TEXT
	)
	# What a press would do here, or what was just done.
	var says: Rect2 = Rect2(line.position.x + 900.0, line.position.y, 500.0, line.size.y)
	Gear.fill(self, says, Color(1.0, 1.0, 1.0, 0.05), 6)
	Gear.text(self, says.grow(-8.0), _roll.says(), MEDIUM, Gear.ACCENT)
	var pager: BarPager = _keyboard.writer.pager
	var bar: String = "BAR %d/%d" % [pager.playing_bar() + 1, pager.bars()]
	var at: Rect2 = Rect2(line.end.x - 170.0, line.position.y, 130.0, line.size.y)
	Gear.text(self, at, bar if _keyboard.music.playing else "%d BARS" % pager.bars(), MEDIUM)
	var light: Color = Gear.RING
	if _keyboard.is_recording():
		light = Gear.RECORD
	elif _keyboard.music.playing:
		light = Color(Gear.GO, 1.0 - 0.6 * _keyboard.music.beat_phase)
	draw_circle(Vector2(line.end.x - 18.0, line.get_center().y), 9.0, light)


func _draw_tools(mine: Track) -> void:
	var buttons: Dictionary[String, Rect2] = RollLayout.buttons()
	var hints: Dictionary[String, String] = {}
	var names: Dictionary[String, String] = {}
	for button: Array in RollLayout.BUTTONS:
		names[button[0]] = button[2]
		hints[button[0]] = button[3]
	names[RollLayout.SNAP_ID] = "GRID %s" % PianoRoll.GRID_NAMES[_roll.grid]
	hints[RollLayout.SNAP_ID] = "CLICK OR WHEEL"
	names[RollLayout.HEAR_ID] = "HEAR %s" % ("ON" if PianoRoll.hears else "OFF")
	hints[RollLayout.HEAR_ID] = "NOTES AS PLACED"
	var picked: bool = not _roll.picks.selected.is_empty() or _roll.picks.bars.x >= 0
	for id: String in buttons:
		if id == RollLayout.LOOP_SAYS_ID:
			continue
		var tint: Color = Gear.ACCENT
		var glow: float = 0.0
		var usable: bool = true
		match id:
			RollLayout.HEAR_ID:
				glow = 0.85 if PianoRoll.hears else 0.0
			RollLayout.SNAP_ID, RollLayout.DOUBLE_ID, RollLayout.SHORTER_ID, RollLayout.LONGER_ID:
				tint = BarPager.LENGTH_COLOR
			RollLayout.COPY_ID, RollLayout.DUPLICATE_ID, RollLayout.DELETE_ID:
				usable = picked
			RollLayout.PASTE_ID:
				usable = RollClipboard.has_clip()
			RollLayout.UNDO_ID:
				usable = _roll.edits.can_undo()
			RollLayout.REDO_ID:
				usable = _roll.edits.can_redo()
			RollLayout.KEYS_ID:
				tint = mine.color
		var part: GearPart = _keyboard.part(id)
		if part != null and part.held:
			glow = 1.0
		elif part != null and part.hovered:
			glow = maxf(glow, 0.3)
		_button(buttons[id], names[id], hints[id], tint, glow, usable)
	var loop: Rect2 = buttons[RollLayout.LOOP_SAYS_ID]
	var bars: int = _keyboard.writer.pager.bars()
	Gear.text(self, Rect2(loop.position, Vector2(loop.size.x, 26.0)), "LOOP", TINY, DIM)
	var count: String = "1 BAR" if bars == 1 else "%d BARS" % bars
	Gear.text(
		self,
		Rect2(loop.position + Vector2(0.0, 14.0), Vector2(loop.size.x, 30.0)),
		count,
		MEDIUM,
		BarPager.LENGTH_COLOR
	)


func _button(
	rect: Rect2, label: String, hint: String, tint: Color, glow: float, usable: bool
) -> void:
	var lit: float = clampf(glow, 0.0, 1.0)
	Gear.fill(self, rect, Gear.BUTTON.lerp(tint, lit * 0.85), 6)
	Gear.outline(self, rect, Color(tint, 0.3 + 0.4 * lit), 6, 1)
	var ink: Color = Gear.DARK_TEXT if lit > Gear.LIT_ENOUGH else Gear.TEXT
	if not usable:
		ink = Color(ink, 0.35)
	if hint.is_empty():
		Gear.text(self, rect.grow(-4.0), label, MEDIUM, ink)
		return
	var top: Rect2 = Rect2(rect.position + Vector2(4.0, 3.0), Vector2(rect.size.x - 8.0, 24.0))
	Gear.text(self, top, label, SMALL + 1, ink)
	var under: Rect2 = Rect2(rect.position + Vector2(4.0, 25.0), Vector2(rect.size.x - 8.0, 16.0))
	Gear.text(self, under, hint, TINY - 1, Color(ink, 0.6) if lit > 0.5 else Color(HINT, 0.7))


## The bars' numbers, their beats, the bars chosen, where a paste goes, the
## playhead, and under them the song's chord of each bar.
func _draw_ruler(mine: Track) -> void:
	var ruler: Rect2 = RollLayout.RULER
	var steps: int = _roll.steps()
	var bars: int = ceili(steps / float(Song.STEPS_PER_BAR))
	draw_rect(ruler, Color(0.0, 0.0, 0.0, 0.4))
	var numbers: float = RollLayout.RULER_NUMBERS
	var chosen: Vector2i = _roll.picks.bars
	var song: Song = _keyboard.music.song
	for bar: int in bars:
		var left: float = RollLayout.x_of(bar * Song.STEPS_PER_BAR, steps)
		var right: float = RollLayout.x_of(mini((bar + 1) * Song.STEPS_PER_BAR, steps), steps)
		var cell: Rect2 = Rect2(left, ruler.position.y, right - left, numbers)
		var picked: bool = chosen.x >= 0 and bar >= chosen.x and bar <= chosen.y
		if picked:
			draw_rect(cell, Color(Gear.ACCENT, 0.35))
		elif _keyboard.part(RollLayout.RULER_ID).hovered and _hovered_bar() == bar:
			draw_rect(cell, Color(1.0, 1.0, 1.0, 0.08))
		draw_line(Vector2(left, ruler.position.y), Vector2(left, ruler.end.y), BAR_LINE, 1.0)
		var number: Rect2 = Rect2(left + 6.0, ruler.position.y, 60.0, numbers)
		_left(number, "%d" % (bar + 1), MEDIUM, Gear.DARK_TEXT if picked else Gear.TEXT)
		for beat: int in range(1, Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT):
			var x: float = RollLayout.x_of(
				bar * Song.STEPS_PER_BAR + beat * Song.STEPS_PER_BEAT, steps
			)
			if x < right:
				draw_line(
					Vector2(x, ruler.position.y + numbers - 7.0),
					Vector2(x, ruler.position.y + numbers),
					DIM,
					1.0
				)
		# The song's chord over the bar (the section's, going round).
		var chord: Chord = Chord.new(song.key, song.progression.at(bar), Chord.PLAIN)
		var block: Rect2 = Rect2(
			left + 2.0,
			ruler.position.y + numbers + 2.0,
			right - left - 4.0,
			ruler.size.y - numbers - 4.0
		)
		var colour: Color = Chord.color_of(chord.degree)
		Gear.fill(self, block, Color(colour, 0.38), 4)
		Gear.text(self, block.grow(-3.0), chord.name(), SMALL, Gear.TEXT)
	# Where a paste goes.
	if RollClipboard.has_clip():
		var paste: int = _roll.clipboard_bar()
		if paste < Song.MAX_BARS:
			var x: float = RollLayout.x_of(paste * Song.STEPS_PER_BAR, steps)
			if paste >= bars:
				x = ruler.end.x - 4.0
			var top: float = ruler.position.y
			var mark: PackedVector2Array = PackedVector2Array(
				[Vector2(x, top + 14.0), Vector2(x - 8.0, top), Vector2(x + 8.0, top)]
			)
			draw_colored_polygon(mark, Gear.WARN)
			var words: String = "PASTE" if paste < bars else "PASTE: BAR %d" % (paste + 1)
			_left(Rect2(x + 10.0, top, 140.0, 14.0), words, TINY, Gear.WARN)
	if _keyboard.music.playing:
		var head: float = RollLayout.x_of(_keyboard.writer.pager.step() + 0.5, steps)
		var tip: PackedVector2Array = PackedVector2Array(
			[
				Vector2(head, ruler.position.y + numbers),
				Vector2(head - 7.0, ruler.position.y + 4.0),
				Vector2(head + 7.0, ruler.position.y + 4.0)
			]
		)
		draw_colored_polygon(tip, Color.WHITE)
	Gear.text(
		self,
		Rect2(RollLayout.PIANO.position.x, ruler.position.y, RollLayout.PIANO.size.x, numbers),
		"BAR",
		SMALL,
		DIM
	)
	Gear.text(
		self,
		Rect2(
			RollLayout.PIANO.position.x,
			ruler.position.y + numbers,
			RollLayout.PIANO.size.x,
			ruler.size.y - numbers
		),
		"CHORD",
		SMALL,
		DIM
	)
	draw_rect(ruler, Color(mine.color, 0.25), false, 1.0)


# --- the notes ---


## A row a pitch: the key's lit, its root in the track's colour, the
## others darker; a line under every C.
func _draw_rows(mine: Track) -> void:
	var notes: Rect2 = RollLayout.NOTES
	draw_rect(notes, FIELD)
	var key: SongKey = _keyboard.music.song.key
	for row: int in RollLayout.ROWS:
		var pitch: int = RollLayout.top_of(_roll.low) - row
		var y: float = notes.position.y + row * RollLayout.ROW
		var lane: Rect2 = Rect2(notes.position.x, y, notes.size.x, RollLayout.ROW)
		if key.is_root(pitch):
			draw_rect(lane, Color(mine.color, 0.17))
		elif key.contains(pitch):
			draw_rect(lane, IN_KEY)
		else:
			draw_rect(lane, OUT_OF_KEY)
		if posmod(pitch, SongKey.NOTES_PER_OCTAVE) == 0:
			draw_line(Vector2(lane.position.x, lane.end.y), lane.end, OCTAVE, 1.0)


## The steps, the beats and the bars; the grid's lines; the step being
## written by the step pads; the box being dragged.
func _draw_grid() -> void:
	var notes: Rect2 = RollLayout.NOTES
	var steps: int = _roll.steps()
	var width: float = RollLayout.step_width(steps)
	var size: int = PianoRoll.GRIDS[_roll.grid]
	for step: int in steps + 1:
		var x: float = RollLayout.x_of(step, steps)
		var color: Color = STEP_LINE
		if step % Song.STEPS_PER_BAR == 0:
			color = BAR_LINE
		elif step % Song.STEPS_PER_BEAT == 0:
			color = BEAT_LINE
		elif step % size != 0 and width < 9.0:
			continue
		draw_line(Vector2(x, notes.position.y), Vector2(x, notes.end.y), color, 1.0)
	var writing: int = _keyboard.writer.step
	if writing != StepWriter.NONE and writing < steps:
		var column: Rect2 = Rect2(
			RollLayout.x_of(writing, steps), notes.position.y, width, notes.size.y
		)
		draw_rect(column, Color(1.0, 1.0, 1.0, 0.12))


func _draw_notes(mine: Track) -> void:
	var notes: Rect2 = RollLayout.NOTES
	var steps: int = _roll.steps()
	var low: int = _roll.low
	var playing: int = _keyboard.writer.pager.step() if _keyboard.music.playing else -1
	var above: Dictionary[int, bool] = {}
	var below: Dictionary[int, bool] = {}
	var hovered: Note = null
	if _roll.gesture == PianoRoll.Gesture.NONE and _keyboard.part(RollLayout.NOTES_ID).hovered:
		hovered = _roll.note_under(_roll.pointer)
	for note: Note in _roll.edits.notes():
		var rect: Rect2 = RollLayout.note_rect(note, steps, low)
		if not rect.has_area():
			if note.pitch > RollLayout.top_of(low):
				above[note.step] = true
			else:
				below[note.step] = true
			continue
		var place: Vector2i = Vector2i(note.step, note.pitch)
		var picked: bool = _roll.picks.selected.has(place)
		var strength: float = 0.42 + 0.58 * note.velocity / float(Note.MAX_VELOCITY)
		var fill: Color = mine.color.lerp(Color.WHITE, 0.12) * strength
		if picked:
			fill = mine.color.lerp(Color.WHITE, 0.6)
		if playing >= 0 and note.covers(playing, steps):
			fill = fill.lerp(Color.WHITE, 0.4)
		fill.a = 1.0 if note.chance >= Note.MAX_CHANCE else 0.6
		draw_rect(rect, fill)
		draw_rect(rect, Color(0.0, 0.0, 0.0, 0.55), false, 1.0)
		if picked:
			draw_rect(rect.grow(1.0), Color.WHITE, false, 2.0)
		if rect.size.x >= 34.0:
			var named: Rect2 = Rect2(
				rect.position + Vector2(4.0, 0.0), rect.size - Vector2(8.0, 0.0)
			)
			_left(named, _roll.name_of(note.pitch), TINY + 1, Color(0.04, 0.03, 0.08, 0.85))
		if note == hovered and RollLayout.on_end(rect, _roll.pointer):
			var handle: float = RollLayout.end_width(rect)
			draw_rect(
				Rect2(rect.end.x - handle, rect.position.y, handle, rect.size.y),
				Color(1.0, 1.0, 1.0, 0.75)
			)
		elif note == hovered:
			draw_rect(rect.grow(1.0), Color(1.0, 1.0, 1.0, 0.5), false, 1.0)
	_draw_ghost(mine, hovered)
	# Notes off the rows shown: marks on the edge they are beyond.
	for step: int in above:
		_edge_mark(RollLayout.x_of(step, steps), notes.position.y, 1.0, mine.color)
	for step: int in below:
		_edge_mark(RollLayout.x_of(step, steps), notes.end.y, -1.0, mine.color)
	if _roll.gesture == PianoRoll.Gesture.BOX:
		draw_rect(_roll.box, Color(1.0, 1.0, 1.0, 0.08))
		draw_rect(_roll.box, Color(1.0, 1.0, 1.0, 0.7), false, 1.0)
	if playing >= 0:
		var head: float = RollLayout.x_of(playing + 0.5, steps)
		draw_line(Vector2(head, notes.position.y), Vector2(head, notes.end.y), Color.WHITE, 2.0)
	draw_rect(notes, Color(mine.color, 0.3), false, 1.0)


## Where a click on empty space would draw a note: its outline.
func _draw_ghost(mine: Track, hovered: Note) -> void:
	var at: Vector2 = _roll.pointer
	if hovered != null or _roll.gesture != PianoRoll.Gesture.NONE:
		return
	if not _keyboard.part(RollLayout.NOTES_ID).hovered or not RollLayout.NOTES.has_point(at):
		return
	var steps: int = _roll.steps()
	var size: int = PianoRoll.GRIDS[_roll.grid]
	var step: int = floori(RollLayout.step_at(at.x, steps) / size) * size
	var pitch: int = RollLayout.pitch_at(at.y, _roll.low)
	var ghost: Note = Note.new(step, pitch, Note.DEFAULT_VELOCITY, mini(size, steps - step))
	var rect: Rect2 = RollLayout.note_rect(ghost, steps, _roll.low)
	if rect.has_area():
		draw_rect(rect, Color(mine.color, 0.18))
		draw_rect(rect, Color(mine.color, 0.8), false, 1.0)


func _edge_mark(x: float, y: float, up: float, color: Color) -> void:
	var tip: Vector2 = Vector2(x + 6.0, y - up * 1.0)
	var mark: PackedVector2Array = PackedVector2Array(
		[tip, Vector2(x, y + up * 8.0), Vector2(x + 12.0, y + up * 8.0)]
	)
	draw_colored_polygon(mark, color)


## The little keyboard: a key a row, white or black as on a piano, its name
## on it; the key's notes marked by a bar of the track's colour (wider and
## brighter for the root); a key held, or sounding on the track, lit.
func _draw_piano(mine: Track) -> void:
	var piano: Rect2 = RollLayout.PIANO
	var key: SongKey = _keyboard.music.song.key
	var down: Dictionary[int, bool] = {}
	if _roll.keyed >= 0:
		down[_roll.keyed] = true
	for part: GearPart in _keyboard.held_parts():
		if part.kind == SynthKeyboard.KEY:
			down[_keyboard.base + part.index] = true
	for row: int in RollLayout.ROWS:
		var pitch: int = RollLayout.top_of(_roll.low) - row
		var rect: Rect2 = Rect2(
			piano.position.x, piano.position.y + row * RollLayout.ROW, piano.size.x, RollLayout.ROW
		)
		var black: bool = KeyboardBody.is_black(posmod(pitch, SongKey.NOTES_PER_OCTAVE))
		var face: Color = BLACK_KEY if black else WHITE_KEY
		if down.has(pitch):
			face = mine.color.lerp(Color.WHITE, 0.25)
		draw_rect(rect.grow_individual(0.0, -0.5, 0.0, -0.5), face)
		var mark: float = 0.0
		if key.is_root(pitch):
			mark = 14.0
		elif key.contains(pitch):
			mark = 6.0
		if mark > 0.0:
			var bar: Rect2 = Rect2(
				rect.end.x - mark, rect.position.y + 2.0, mark, rect.size.y - 4.0
			)
			draw_rect(bar, mine.color if key.is_root(pitch) else Color(mine.color, 0.7))
		var ink: Color = Gear.TEXT if black else Gear.DARK_TEXT
		if down.has(pitch):
			ink = Gear.DARK_TEXT
		var named: Rect2 = Rect2(rect.position + Vector2(6.0, 0.0), Vector2(70.0, rect.size.y))
		var octave: bool = posmod(pitch, SongKey.NOTES_PER_OCTAVE) == 0
		_left(named, _roll.name_of(pitch), TINY + (2 if octave else 0), ink)
		if octave:
			draw_line(
				Vector2(rect.position.x, rect.end.y), rect.end, Color(0.0, 0.0, 0.0, 0.6), 1.0
			)


## The strip at the right: all 128 pitches, the rows shown, and a mark where
## each pitch with a note is.
func _draw_scroll(mine: Track) -> void:
	var strip: Rect2 = RollLayout.SCROLL
	Gear.fill(self, strip, Color(1.0, 1.0, 1.0, 0.06), 4)
	var top: float = RollLayout.scroll_y(RollLayout.top_of(_roll.low) + 1)
	var foot: float = RollLayout.scroll_y(_roll.low)
	Gear.fill(
		self, Rect2(strip.position.x, top, strip.size.x, foot - top), Color(1.0, 1.0, 1.0, 0.22), 4
	)
	var marked: Dictionary[int, bool] = {}
	for note: Note in _roll.edits.notes():
		marked[note.pitch] = true
	for pitch: int in marked:
		var y: float = RollLayout.scroll_y(pitch + 0.5)
		draw_line(
			Vector2(strip.position.x + 4.0, y), Vector2(strip.end.x - 4.0, y), mine.color, 2.0
		)


## The lane of velocities: a stem for every note from the lane's foot to as
## hard as it is hit, white when selected.
func _draw_lane(mine: Track) -> void:
	var lane: Rect2 = RollLayout.LANE
	draw_rect(lane, FIELD)
	var steps: int = _roll.steps()
	for bar: int in range(0, steps + 1, Song.STEPS_PER_BAR):
		var x: float = RollLayout.x_of(bar, steps)
		draw_line(Vector2(x, lane.position.y), Vector2(x, lane.end.y), BEAT_LINE, 1.0)
	var foot: float = lane.end.y - RollLayout.LANE_INSET
	draw_line(Vector2(lane.position.x, foot), Vector2(lane.end.x, foot), DIM, 1.0)
	var inset: float = minf(4.0, RollLayout.step_width(steps) * 0.3)
	for note: Note in _roll.edits.notes():
		var x: float = RollLayout.x_of(note.step, steps) + inset
		var y: float = RollLayout.velocity_y(note.velocity)
		var picked: bool = _roll.picks.selected.has(Vector2i(note.step, note.pitch))
		var color: Color = Color.WHITE if picked else mine.color
		draw_line(Vector2(x, foot), Vector2(x, y), color, 2.0)
		draw_circle(Vector2(x, y), 4.0, color)
	if _roll.gesture == PianoRoll.Gesture.LANE or _keyboard.part(RollLayout.LANE_ID).hovered:
		var at: Vector2 = _roll.pointer
		if lane.has_point(at):
			draw_line(
				Vector2(lane.position.x, at.y), Vector2(lane.end.x, at.y), Color(HINT, 0.4), 1.0
			)
	var label: Rect2 = RollLayout.LANE_LABEL
	Gear.text(self, Rect2(label.position, Vector2(label.size.x, 30.0)), "VELOCITY", SMALL, DIM)
	if _roll.pointer != Vector2.INF and lane.has_point(_roll.pointer):
		var under: String = "%d" % RollLayout.velocity_at(_roll.pointer.y)
		Gear.text(
			self,
			Rect2(label.position + Vector2(0.0, 34.0), Vector2(label.size.x, 30.0)),
			under,
			MEDIUM,
			HINT
		)
	draw_rect(lane, Color(mine.color, 0.3), false, 1.0)


## What the pointer does, in plain words, along the foot.
func _draw_footer() -> void:
	var pairs: Array[Array] = [
		["CLICK", "a note"],
		["DRAG", "move it"],
		["DRAG ITS END", "longer"],
		["RIGHT CLICK", "delete"],
		["DRAG ON EMPTY", "select"],
		["SHIFT", "add to it"],
		["CTRL DRAG", "copy"],
		["ARROWS", "move"],
		["WHEEL", "scroll"],
		["ESC", "back"],
	]
	var font: Font = ThemeDB.fallback_font
	var x: float = RollLayout.FOOTER.position.x + 6.0
	var y: float = RollLayout.FOOTER.get_center().y + SMALL * 0.36
	for pair: Array in pairs:
		var key: String = pair[0]
		var words: String = pair[1]
		draw_string(font, Vector2(x, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, HINT)
		x += font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 8.0
		draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, DIM)
		x += font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 26.0


func _hovered_bar() -> int:
	return RollLayout.bar_at(_roll.pointer.x, _roll.steps())


func _left(rect: Rect2, string: String, font_size: int, color: Color) -> void:
	Gear.text(self, rect, string, font_size, color, HORIZONTAL_ALIGNMENT_LEFT)
