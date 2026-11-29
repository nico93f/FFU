class_name RollOverlay
extends Control
## What moves over a synthesizer's piano roll (iteration 15, package C),
## drawn over `RollScreen` and again whenever it changes: the playhead and
## the notes it is on, where a click would draw a note, the note under the
## pointer and the handle at its end, the box being dragged, the line that
## says what a press would do (or what was just done), where the loop is,
## and how hard the pointer is up the lane of velocities.
##
## It is cheap (a few shapes and a line or two of words), so that the
## picture under it is drawn again only when the notes or what is chosen
## change, not with every step of the playhead or move of the pointer.

const HEAD: Color = Color(1.0, 1.0, 1.0, 0.95)

## How long drawing it has taken, all told, in millionths of a second, and
## how many times (for `dev/chords.gd`).
var spent_usec: int = 0
var draws: int = 0

var _keyboard: SynthKeyboard
var _drawn_for: int = 0


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var roll: PianoRoll = _keyboard.roll
	var hovered: GearPart = _keyboard.hovered
	var now: int = hash(
		[
			_keyboard.writer.pager.step() if _keyboard.music.playing else -1,
			_keyboard.music.revision,
			roll.low,
			roll.grid,
			roll.gesture,
			roll.box,
			roll.pointer.round() if roll.pointer != Vector2.INF else Vector2(-1.0, -1.0),
			roll.says(),
			hovered.id if hovered != null else "",
			_keyboard.is_recording(),
		]
	)
	if now != _drawn_for:
		_drawn_for = now
		queue_redraw()


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	_draw_all()
	spent_usec += Time.get_ticks_usec() - started
	draws += 1


func _draw_all() -> void:
	var roll: PianoRoll = _keyboard.roll
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	_draw_header(roll)
	var notes: Rect2 = RollLayout.NOTES
	var steps: int = roll.steps()
	var hovered: Note = null
	if roll.gesture == PianoRoll.Gesture.NONE and _keyboard.part(RollLayout.NOTES_ID).hovered:
		hovered = roll.note_under(roll.pointer)
	if hovered != null:
		var rect: Rect2 = RollLayout.note_rect(hovered, steps, roll.low)
		if RollLayout.on_end(rect, roll.pointer):
			var handle: float = RollLayout.end_width(rect)
			draw_rect(Rect2(rect.end.x - handle, rect.position.y, handle, rect.size.y), HEAD)
		else:
			draw_rect(rect.grow(1.0), Color(1.0, 1.0, 1.0, 0.6), false, 1.0)
	else:
		_draw_ghost(roll, mine)
	if roll.gesture == PianoRoll.Gesture.BOX:
		draw_rect(roll.box, Color(1.0, 1.0, 1.0, 0.08))
		draw_rect(roll.box, Color(1.0, 1.0, 1.0, 0.7), false, 1.0)
	_draw_lane(roll)
	if not _keyboard.music.playing:
		return
	# The playhead, and the notes it is on lit.
	var playing: int = _keyboard.writer.pager.step()
	for note: Note in roll.edits.notes():
		if note.covers(playing, steps):
			var lit: Rect2 = RollLayout.note_rect(note, steps, roll.low)
			if lit.has_area():
				draw_rect(lit, Color(1.0, 1.0, 1.0, 0.35))
	var head: float = RollLayout.x_of(playing + 0.5, steps)
	draw_line(Vector2(head, notes.position.y), Vector2(head, notes.end.y), HEAD, 2.0)
	var lane: Rect2 = RollLayout.LANE
	draw_line(Vector2(head, lane.position.y), Vector2(head, lane.end.y), Color(HEAD, 0.5), 2.0)
	var top: float = RollLayout.RULER.position.y
	var tip: PackedVector2Array = PackedVector2Array(
		[
			Vector2(head, top + RollLayout.RULER_NUMBERS),
			Vector2(head - 7.0, top + 4.0),
			Vector2(head + 7.0, top + 4.0)
		]
	)
	draw_colored_polygon(tip, HEAD)


## What a press would do, or what was just done; where the loop is; the
## light that says it plays (or records).
func _draw_header(roll: PianoRoll) -> void:
	var line: Rect2 = RollLayout.HEADER
	var says: Rect2 = Rect2(line.position.x + 900.0, line.position.y, 500.0, line.size.y)
	Gear.fill(self, says, Color(1.0, 1.0, 1.0, 0.05), 6)
	Gear.text(self, says.grow(-8.0), roll.says(), RollScreen.MEDIUM, Gear.ACCENT)
	var pager: BarPager = _keyboard.writer.pager
	var playing: bool = _keyboard.music.playing
	var bar: String = "BAR %d/%d" % [pager.playing_bar() + 1, pager.bars()]
	var at: Rect2 = Rect2(line.end.x - 170.0, line.position.y, 130.0, line.size.y)
	Gear.text(self, at, bar if playing else "%d BARS" % pager.bars(), RollScreen.MEDIUM)
	var light: Color = Gear.RING
	if _keyboard.is_recording():
		light = Gear.RECORD
	elif playing:
		# A beat lit, the steps between dimmer.
		light = Color(Gear.GO, 1.0 if pager.step() % Song.STEPS_PER_BEAT == 0 else 0.5)
	draw_circle(Vector2(line.end.x - 18.0, line.get_center().y), 9.0, light)


## Where a click on empty space would draw a note: its outline.
func _draw_ghost(roll: PianoRoll, mine: Track) -> void:
	var at: Vector2 = roll.pointer
	if roll.gesture != PianoRoll.Gesture.NONE or at == Vector2.INF:
		return
	if not _keyboard.part(RollLayout.NOTES_ID).hovered or not RollLayout.NOTES.has_point(at):
		return
	var steps: int = roll.steps()
	var size: int = PianoRoll.GRIDS[roll.grid]
	var step: int = floori(RollLayout.step_at(at.x, steps) / size) * size
	var pitch: int = RollLayout.pitch_at(at.y, roll.low)
	var ghost: Note = Note.new(step, pitch, Note.DEFAULT_VELOCITY, mini(size, steps - step))
	var rect: Rect2 = RollLayout.note_rect(ghost, steps, roll.low)
	if rect.has_area():
		draw_rect(rect, Color(mine.color, 0.18))
		draw_rect(rect, Color(mine.color, 0.85), false, 1.0)


## How hard the pointer is, up the lane: a line across it and the number.
func _draw_lane(roll: PianoRoll) -> void:
	var lane: Rect2 = RollLayout.LANE
	var at: Vector2 = roll.pointer
	if at == Vector2.INF or not lane.has_point(at):
		return
	var line: Color = Color(RollScreen.HINT, 0.45)
	draw_line(Vector2(lane.position.x, at.y), Vector2(lane.end.x, at.y), line, 1.0)
	var label: Rect2 = RollLayout.LANE_LABEL
	var under: Rect2 = Rect2(label.position + Vector2(0.0, 34.0), Vector2(label.size.x, 30.0))
	var velocity: String = "%d" % RollLayout.velocity_at(at.y)
	Gear.text(self, under, velocity, RollScreen.MEDIUM, RollScreen.HINT)
