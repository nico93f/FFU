class_name PianoRoll
extends RefCounted
## A synthesizer's piano roll (iteration 15, package C): its track's loop on
## a big screen that rises out of the synthesizer (`RollStand`), worked with
## the pointer as a producer works Ableton's.
##
## On the screen (`RollLayout` says where): the loop's bars across (as many
## as it has, up to eight, with the song's chord over each bar), twenty-five
## pitches up (every one shown, the key's notes lit and its root in the
## track's colour; the wheel scrolls), a little keyboard at their left that
## sounds a pitch and selects every note of it, the velocities in a lane
## under the notes, the playhead, and plain words for what everything does.
##
## With the pointer (what a press does is decided by where it lands):
## - on empty space: a click draws a note there, as long as the grid (1/16
##   at first), as hard as the VELOCITY knob; a drag selects with a box
##   (Shift adds to the selection).
## - on a note: a drag moves it, and the selection with it, in time (by the
##   grid; Alt by single steps) and in pitch; Ctrl while dragging copies.
##   On its end (the last third, at least five pixels), a drag stretches it.
##   Shift and a click adds it to the selection or takes it out. A double
##   click, or the right button, deletes it (the right button held deletes
##   every note it passes).
## - in the lane: a press and a drag sets the velocities of the notes on the
##   steps passed, as high as the pointer is over each (a chord's together);
##   the wheel steps a step's.
## - on the ruler: a bar's number selects the bar (drag for several): COPY
##   then copies it whole, and a PASTE goes into the bar clicked last.
## - the buttons: GRID, the loop's length (- + and LOOP X2), HEAR, SELECT
##   ALL, COPY, PASTE, DUPLICATE, DELETE, UNDO, REDO, BACK TO KEYS.
## Every note is heard as it is drawn, clicked or moved to another pitch
## (unless HEAR is off).
##
## The keys, as in Ableton: Delete or Backspace delete the selection, the
## arrows move it by the grid or a semitone (Shift and up or down an octave;
## Shift and left or right make it longer or shorter), Ctrl A, C, X, V, D,
## Z and Y (or Ctrl Shift Z), Esc back to the keys. The letters still play.
##
## It edits the synthesizer's track in the section its screen names, through
## its song player: what it changes is `edits` (`RollEdits`), what is chosen
## `picks` (`RollPicks`), copying `clipboard` (`RollClipboard`).

enum Gesture { NONE, EMPTY, MOVE, STRETCH, BOX, LANE, PIANO, RULER, SCROLL, ERASE }

## The grid, in steps: what a note drawn is long, and what moving snaps to.
const GRIDS: Array[int] = [1, 2, 4, 8, 16]
const GRID_NAMES: Array[String] = ["1/16", "1/8", "1/4", "1/2", "1 BAR"]
## How far a press on empty space goes, in the picture's pixels, before it
## is a box and not a note drawn.
const BOX_FROM: float = 8.0
## Pitches a notch of the wheel scrolls, and with Shift.
const SCROLL_NOTCH: int = 2
const SCROLL_OCTAVE: int = 12
## Velocity a notch of the wheel over the lane, and with Shift.
const VELOCITY_NOTCH: int = 6
## How long a note is heard as it is placed, clicked or moved, and a key of
## the little keyboard, in steps.
const HEAR_STEPS: int = 3
const KEY_STEPS: int = 4
## A double click lands on the note its first click drew: that one stays.
const DOUBLE_MSEC: int = 700

## Whether notes are heard as they are drawn and moved: HEAR, the same on
## every synthesizer.
static var hears: bool = true

## Whether the roll is open (its screen up, the camera leaning in).
var open: bool = false
## Which of `GRIDS`.
var grid: int = 0
## The lowest pitch shown.
var low: int = 48
var edits: RollEdits
var picks: RollPicks
var clipboard: RollClipboard
## Where the pointer is on the picture, in its pixels, or `Vector2.INF`.
var pointer: Vector2 = Vector2.INF
var gesture: Gesture = Gesture.NONE
## The box being dragged, in pixels.
var box: Rect2 = Rect2()
## The pitch held down on the little keyboard, or -1.
var keyed: int = -1

var _keyboard: SynthKeyboard
## Where the press was, and the step and pitch under it then.
var _from: Vector2 = Vector2.ZERO
var _from_step: float = 0.0
var _from_pitch: int = 0
## The note pressed, the notes it took along, how far they have gone, and
## whether they were copied.
var _on: Vector2i = Vector2i(-1, -1)
var _moving: Array[Vector2i] = []
var _went: Vector2i = Vector2i.ZERO
var _copying: bool = false
var _stretched: int = 0
var _was_selected: bool = false
var _alt: bool = false
var _box_had: Array[Vector2i] = []
var _lane_at: Vector2 = Vector2.INF
var _ruler_from: int = 0
var _erased: int = 0
var _drawn: Vector2i = Vector2i(-1, -1)
var _drawn_at: int = 0
var _song: Song = null
var _section: int = -1


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	edits = RollEdits.new(keyboard.music, func() -> int: return keyboard.track)
	picks = edits.picks
	clipboard = RollClipboard.new(edits)


# --- for the synthesizer ---


## Once a frame while it is open: another section shown forgets what was
## chosen (and a drag going on); another song, the undo history too.
func update() -> void:
	var song: Song = _keyboard.music.song
	if song != _song or song.section != _section:
		if song != _song:
			edits.forget()
		elif gesture != Gesture.NONE:
			edits.end()
		_song = song
		_section = song.section
		picks.forget()
		gesture = Gesture.NONE
	low = RollLayout.fit_low(low)


## Opened: the pitches scrolled to the track's notes, or for an empty track
## two octaves up from where the A of the computer keyboard plays on the
## synthesizer's keys (its home register: C3 to C5 on the keys track); and
## nothing chosen.
func opened() -> void:
	open = true
	gesture = Gesture.NONE
	var notes: Array[Note] = edits.notes()
	if notes.is_empty():
		low = RollLayout.fit_low(_keyboard.base + SynthKeyboard.TYPING_FROM)
		return
	var lowest: int = Note.MAX_PITCH
	var highest: int = 0
	for note: Note in notes:
		lowest = mini(lowest, note.pitch)
		highest = maxi(highest, note.pitch)
	low = RollLayout.fit_low((lowest + highest + 1) / 2 - RollLayout.ROWS / 2)


func closed() -> void:
	if gesture != Gesture.NONE:
		release()
	open = false
	keyed = -1


## How many steps the loop is.
func steps() -> int:
	return edits.length()


## The note under a point of the picture (the one that starts latest, of
## two that overlap), or null.
func note_under(at: Vector2) -> Note:
	if not RollLayout.NOTES.has_point(at):
		return null
	var found: Note = null
	var loop: int = steps()
	for note: Note in edits.notes():
		if RollLayout.note_rect(note, loop, low).has_point(at):
			if found == null or note.step >= found.step:
				found = note
	return found


# --- the pointer ---


## The pointer goes down on a part of the screen, at a pixel of it: with
## Shift, with Alt, a double click.
func press(id: String, at: Vector2, shift: bool, alt: bool, double: bool) -> void:
	pointer = at
	_from = at
	_from_step = RollLayout.step_at(at.x, steps())
	_from_pitch = RollLayout.pitch_at(at.y, low)
	_alt = alt
	match id:
		RollLayout.NOTES_ID:
			_press_notes(at, shift, double)
		RollLayout.LANE_ID:
			edits.begin()
			gesture = Gesture.LANE
			_lane_at = Vector2.INF
			_paint(at)
		RollLayout.PIANO_ID:
			gesture = Gesture.PIANO
			_key_down(RollLayout.pitch_at(at.y, low))
			picks.select_pitch(keyed, shift)
			edits.say("%s: %s SELECTED" % [_name(keyed), _count(picks.selected.size())])
		RollLayout.RULER_ID:
			gesture = Gesture.RULER
			var bar: int = RollLayout.bar_at(at.x, steps())
			_ruler_from = picks.bars.x if shift and picks.bars.x >= 0 else bar
			picks.choose_bars(_ruler_from, bar)
			edits.say(_bars_chosen())
		RollLayout.SCROLL_ID:
			gesture = Gesture.SCROLL
			_scroll_to(at.y)
		_:
			do(id, shift)


## The pointer moves with the button held. Ctrl held (from the press or
## from any moment of the drag) copies what is moved.
func drag(at: Vector2, ctrl: bool, alt: bool) -> void:
	pointer = at
	_alt = alt
	match gesture:
		Gesture.EMPTY:
			if at.distance_to(_from) >= BOX_FROM:
				gesture = Gesture.BOX
				_drag_box(at)
		Gesture.BOX:
			_drag_box(at)
		Gesture.MOVE:
			_drag_move(at, ctrl)
		Gesture.STRETCH:
			_drag_stretch(at)
		Gesture.LANE:
			_paint(at)
		Gesture.PIANO:
			var pitch: int = clampi(RollLayout.pitch_at(at.y, low), 0, Note.MAX_PITCH)
			if pitch != keyed:
				_key_down(pitch)
		Gesture.RULER:
			picks.choose_bars(_ruler_from, RollLayout.bar_at(at.x, steps()))
			edits.say(_bars_chosen())
		Gesture.SCROLL:
			_scroll_to(at.y)


## The pointer comes up.
func release() -> void:
	match gesture:
		Gesture.EMPTY:
			_draw_at(_from)
		Gesture.MOVE:
			edits.end()
			# A click on one of several selected notes, not dragged: that one.
			if _went == Vector2i.ZERO and not _copying and _was_selected and _moving.size() > 1:
				picks.select([_on])
		Gesture.STRETCH, Gesture.LANE:
			edits.end()
	gesture = Gesture.NONE
	box = Rect2()
	keyed = -1


## The right button goes down: on a note it deletes it, and held, every
## note it passes. Returns whether it was on a note (otherwise it looks
## round, as everywhere at an instrument).
func right_press(at: Vector2) -> bool:
	pointer = at
	if gesture != Gesture.NONE or note_under(at) == null:
		return false
	edits.begin()
	gesture = Gesture.ERASE
	_erased = 0
	_erase(at)
	return true


func right_drag(at: Vector2) -> void:
	pointer = at
	if gesture == Gesture.ERASE:
		_erase(at)


func right_release() -> void:
	if gesture != Gesture.ERASE:
		return
	edits.end()
	gesture = Gesture.NONE
	edits.say("DELETED %s" % _count(_erased))


## The wheel over a part of the screen: the pitches scroll (an octave with
## Shift), the grid steps, the velocities of a step change. Returns whether
## it was one of those.
func wheel(id: String, at: Vector2, notches: int, shift: bool) -> bool:
	pointer = at
	match id:
		RollLayout.NOTES_ID, RollLayout.PIANO_ID, RollLayout.SCROLL_ID:
			low = RollLayout.fit_low(low + notches * (SCROLL_OCTAVE if shift else SCROLL_NOTCH))
		RollLayout.SNAP_ID:
			grid = clampi(grid + notches, 0, GRIDS.size() - 1)
		RollLayout.LANE_ID:
			var column: Array[Vector2i] = _column(floori(RollLayout.step_at(at.x, steps())))
			if column.is_empty():
				return true
			var was: Note = edits.note_at(column[0])
			var by: int = notches * (1 if shift else VELOCITY_NOTCH)
			edits.begin()
			edits.set_velocity(column, was.velocity + by)
			edits.end()
			edits.say("VELOCITY %d" % edits.note_at(column[0]).velocity)
		_:
			return false
	return true


# --- the buttons ---


## A button of the screen, by its id.
func do(id: String, shift: bool = false) -> void:
	match id:
		RollLayout.SNAP_ID:
			grid = posmod(grid + (-1 if shift else 1), GRIDS.size())
			edits.say("GRID %s: NOTES DRAWN THIS LONG, AND MOVED BY IT" % GRID_NAMES[grid])
		RollLayout.SHORTER_ID, RollLayout.LONGER_ID:
			_lengthen(-1 if id == RollLayout.SHORTER_ID else 1)
		RollLayout.DOUBLE_ID:
			_double()
		RollLayout.HEAR_ID:
			hears = not hears
			edits.say("NOTES HEARD AS THEY ARE PLACED" if hears else "NOTES PLACED IN SILENCE")
		RollLayout.ALL_ID:
			picks.select_all()
			edits.say("%s SELECTED" % _count(picks.selected.size()))
		RollLayout.COPY_ID:
			clipboard.copy()
		RollLayout.PASTE_ID:
			clipboard.paste()
		RollLayout.DUPLICATE_ID:
			clipboard.duplicate()
		RollLayout.DELETE_ID:
			_delete()
		RollLayout.UNDO_ID:
			edits.undo()
		RollLayout.REDO_ID:
			edits.redo()
		RollLayout.KEYS_ID:
			_keyboard.show_roll(false)


# --- the keys ---


## A key while the roll is open. Returns true if the roll used it. The
## letters are left to the synthesizer, which plays them.
func key(event: InputEvent) -> bool:
	if event.is_action_pressed(Controls.CANCEL) or event.is_action_pressed(Controls.PIANO_ROLL):
		_keyboard.show_roll(false)
		return true
	var pressed: InputEventKey = event as InputEventKey
	if pressed == null or not pressed.pressed:
		return false
	var code: Key = pressed.physical_keycode
	# Shift and Ctrl as the event says, or as their own keys left them.
	var shift: bool = pressed.shift_pressed or _keyboard.shift
	if pressed.ctrl_pressed or pressed.meta_pressed or _keyboard.ctrl:
		return not pressed.echo and _with_ctrl(code, shift)
	var used: bool = true
	match code:
		KEY_DELETE, KEY_BACKSPACE:
			if not pressed.echo:
				_delete()
		KEY_UP, KEY_DOWN:
			_arrow_up(1 if code == KEY_UP else -1, shift)
		KEY_LEFT, KEY_RIGHT:
			# With nothing selected: the step pads' writing by steps, if that
			# is going on.
			used = not picks.selected.is_empty() or _keyboard.writer.step == StepWriter.NONE
			if not picks.selected.is_empty():
				_arrow_along(1 if code == KEY_RIGHT else -1, shift)
		_:
			used = false
	return used


# --- what it says ---


## The line over the notes: what a drag is doing, what was just done, or
## what a press would do where the pointer is.
func says() -> String:
	match gesture:
		Gesture.MOVE:
			if _went != Vector2i.ZERO or _copying:
				return _moved_says()
		Gesture.STRETCH:
			var note: Note = edits.note_at(_on)
			if note != null:
				return "%s HELD %s" % [_name(note.pitch), _steps_said(note.length)]
		Gesture.BOX:
			return "%s SELECTED" % _count(picks.selected.size())
		Gesture.ERASE:
			return "DELETING: %s SO FAR" % _count(_erased)
	var said: String = edits.said()
	if not said.is_empty():
		return said
	return _here()


## What a press would do where the pointer is.
func _here() -> String:
	var at: Vector2 = pointer
	var words: String = ""
	if at == Vector2.INF:
		words = ""
	elif RollLayout.NOTES.has_point(at):
		words = _says_notes(at)
	elif RollLayout.LANE.has_point(at):
		var column: Array[Vector2i] = _column(floori(RollLayout.step_at(at.x, steps())))
		words = "VELOCITY: PRESS OVER A NOTE'S STEP AND DRAG UP OR DOWN"
		if not column.is_empty():
			var velocity: int = edits.note_at(column[0]).velocity
			words = "VELOCITY %d   DRAG UP OR DOWN, OR ALONG" % velocity
	elif RollLayout.PIANO.has_point(at):
		var pitch: String = _name(RollLayout.pitch_at(at.y, low))
		words = "%s: CLICK TO HEAR IT AND SELECT EVERY %s" % [pitch, pitch]
	elif RollLayout.RULER.has_point(at):
		var bar: int = RollLayout.bar_at(at.x, steps()) + 1
		words = "BAR %d: CLICK TO SELECT IT, THEN COPY IT, OR PASTE INTO IT" % bar
	else:
		for id: String in RollLayout.spots():
			if RollLayout.spots()[id].has_point(at):
				words = button_says(id)
	return words if not words.is_empty() else _chosen()


## What a button does, in a few words.
func button_says(id: String) -> String:
	var said: Dictionary[String, String] = {
		RollLayout.SNAP_ID: "GRID %s: CLICK FOR THE NEXT" % GRID_NAMES[grid],
		RollLayout.SHORTER_ID: "THE LOOP A BAR SHORTER",
		RollLayout.LONGER_ID: "THE LOOP A BAR LONGER",
		RollLayout.DOUBLE_ID: "THE LOOP TWICE AS LONG, PLAYED TWICE",
		RollLayout.HEAR_ID: "HEAR NOTES AS THEY ARE PLACED: %s" % ("ON" if hears else "OFF"),
		RollLayout.ALL_ID: "SELECT EVERY NOTE OF THE LOOP",
		RollLayout.COPY_ID: "COPY THE BARS CHOSEN ON THE RULER, OR THE SELECTED NOTES",
		RollLayout.PASTE_ID: "PASTE: COPY SOMETHING FIRST",
		RollLayout.DUPLICATE_ID: "THE BARS CHOSEN, OR THE SELECTION, AGAIN RIGHT AFTER",
		RollLayout.DELETE_ID: "DELETE THE SELECTED NOTES",
		RollLayout.UNDO_ID: "TAKE BACK THE LAST CHANGE",
		RollLayout.REDO_ID: "DO AGAIN WHAT WAS TAKEN BACK",
		RollLayout.KEYS_ID: "BACK DOWN TO THE KEYS",
		RollLayout.SCROLL_ID: "CLICK OR DRAG: SCROLL THE PITCHES",
	}
	if id == RollLayout.PASTE_ID and RollClipboard.has_clip():
		return "PASTE %s INTO BAR %d" % [RollClipboard.says(), clipboard_bar() + 1]
	return said.get(id, "")


## The bar a paste would go into.
func clipboard_bar() -> int:
	if picks.paste_at >= 0:
		return picks.paste_at
	var last: int = -1
	for note: Note in picks.picked():
		last = maxi(last, note.step / Song.STEPS_PER_BAR)
	return last + 1 if last >= 0 else 0


## For the tools and tests: a point of the picture, in its pixels, by an id
## that is not a part: `cell:STEP:PITCH` (a cell's middle; `@0.1` after it,
## a share along its step), `end:STEP:PITCH` (the end of the note that
## starts there), `vel:STEP@VELOCITY` (the lane over a step, that high),
## `pitch:PITCH` (its key on the little keyboard), `ruler:BAR` (a bar's
## number, from 0). `Vector2.INF` if there is none, or it is not shown.
func point(id: String) -> Vector2:
	var at: PackedStringArray = id.split("@")
	var parts: PackedStringArray = at[0].split(":")
	var first: int = parts[1].to_int() if parts.size() > 1 else 0
	var second: int = parts[2].to_int() if parts.size() > 2 else -1
	var loop: int = steps()
	var found: Vector2 = Vector2.INF
	match parts[0]:
		"cell":
			var along: float = at[1].to_float() if at.size() > 1 else 0.5
			if RollLayout.shows(second, low):
				found = RollLayout.cell(first, second, loop, low, along)
		"end":
			var note: Note = edits.note_at(Vector2i(first, second))
			var rect: Rect2 = Rect2()
			if note != null:
				rect = RollLayout.note_rect(note, loop, low)
			if rect.has_area():
				found = Vector2(rect.end.x - RollLayout.END_LEAST * 0.5, rect.get_center().y)
		"vel":
			var velocity: int = at[1].to_int() if at.size() > 1 else Note.DEFAULT_VELOCITY
			found = Vector2(RollLayout.x_of(first + 0.5, loop), RollLayout.velocity_y(velocity))
		"pitch":
			if RollLayout.shows(first, low):
				var y: float = RollLayout.row_top(first, low) + RollLayout.ROW / 2.0
				found = Vector2(RollLayout.PIANO.get_center().x, y)
		"ruler":
			var x: float = RollLayout.x_of((first + 0.5) * Song.STEPS_PER_BAR, loop)
			found = Vector2(x, RollLayout.RULER.position.y + RollLayout.RULER_NUMBERS / 2.0)
	return found


## A pitch's name in the song's key, with its octave: "Eb4".
func name_of(pitch: int) -> String:
	return _name(pitch)


# --- inside: the notes ---


func _press_notes(at: Vector2, shift: bool, double: bool) -> void:
	var hit: Note = note_under(at)
	if hit == null:
		gesture = Gesture.EMPTY
		_box_had.clear()
		if shift:
			_box_had = picks.places()
		return
	var place: Vector2i = Vector2i(hit.step, hit.pitch)
	if double:
		gesture = Gesture.NONE
		var fresh: bool = Time.get_ticks_msec() - _drawn_at < DOUBLE_MSEC
		if place != _drawn or not fresh:
			edits.remove([place])
			edits.say("DELETED %s ON %s" % [_name(hit.pitch), _where(hit.step)])
		return
	if shift:
		gesture = Gesture.NONE
		picks.toggle(place)
		return
	_was_selected = picks.selected.has(place)
	if not _was_selected:
		picks.select([place])
	_on = place
	_moving = picks.places()
	_went = Vector2i.ZERO
	_copying = false
	_stretched = 0
	edits.begin()
	if RollLayout.on_end(RollLayout.note_rect(hit, steps(), low), at):
		gesture = Gesture.STRETCH
	else:
		gesture = Gesture.MOVE
		_hear_step(place.x)


func _draw_at(at: Vector2) -> void:
	var loop: int = steps()
	var along: float = RollLayout.step_at(at.x, loop)
	var pitch: int = RollLayout.pitch_at(at.y, low)
	if along < 0.0 or along >= loop or pitch < 0 or pitch > Note.MAX_PITCH:
		return
	var size: int = 1 if _alt else GRIDS[grid]
	var step: int = floori(along / size) * size
	var place: Vector2i = Vector2i(step, pitch)
	if not edits.draw(place, GRIDS[grid], _keyboard.writer.velocity):
		return
	_drawn = place
	_drawn_at = Time.get_ticks_msec()
	_hear([pitch])
	edits.say("%s ON %s" % [_name(pitch), _where(step)])


func _drag_box(at: Vector2) -> void:
	box = Rect2(_from, Vector2.ZERO).expand(at)
	var found: Array[Vector2i] = _box_had.duplicate()
	var loop: int = steps()
	for note: Note in edits.notes():
		var place: Vector2i = Vector2i(note.step, note.pitch)
		if RollLayout.note_rect(note, loop, low).intersects(box) and not place in found:
			found.append(place)
	picks.select(found)


func _drag_move(at: Vector2, ctrl: bool) -> void:
	var loop: int = steps()
	# Out past the top or the foot, the pitches scroll along.
	if at.y < RollLayout.NOTES.position.y:
		low = RollLayout.fit_low(low + 1)
	elif at.y > RollLayout.NOTES.end.y:
		low = RollLayout.fit_low(low - 1)
	var size: int = 1 if _alt else GRIDS[grid]
	var along: float = RollLayout.step_at(at.x, loop) - _from_step
	var wanted: Vector2i = Vector2i(
		roundi(along / size) * size, RollLayout.pitch_at(at.y, low) - _from_pitch
	)
	if wanted == _went and ctrl == _copying:
		return
	var went: Vector2i = edits.move(_moving, wanted, ctrl)
	if went == RollEdits.REFUSED:
		return
	var other_pitch: bool = went.y != _went.y
	_went = went
	_copying = ctrl
	if other_pitch:
		_hear_step(_on.x + went.x)


func _drag_stretch(at: Vector2) -> void:
	var loop: int = steps()
	var was: Note = null
	for note: Note in edits.held():
		if Vector2i(note.step, note.pitch) == _on:
			was = note
	if was == null:
		return
	var size: int = 1 if _alt else GRIDS[grid]
	var ends: int = roundi(RollLayout.step_at(at.x, loop) / size) * size
	ends = clampi(ends, was.step + 1, loop)
	var by: int = ends - (was.step + mini(was.length, loop - was.step))
	if by != _stretched:
		_stretched = by
		edits.stretch(_moving, by)


## The velocities of the steps from where the lane was last pressed to
## here, each as high as the pointer was over it.
func _paint(at: Vector2) -> void:
	var loop: int = steps()
	var to: int = floori(RollLayout.step_at(at.x, loop))
	var from: int = to if _lane_at == Vector2.INF else floori(RollLayout.step_at(_lane_at.x, loop))
	var from_y: float = at.y if _lane_at == Vector2.INF else _lane_at.y
	_lane_at = at
	# The places of each velocity: one change for each (the whole drag is
	# one edit).
	var by_velocity: Dictionary[int, Array] = {}
	var last: int = -1
	var count: int = absi(to - from)
	for index: int in count + 1:
		var column: int = from + index * signi(to - from)
		if column < 0 or column >= loop:
			continue
		var share: float = 1.0 if count == 0 else index / float(count)
		var velocity: int = RollLayout.velocity_at(lerpf(from_y, at.y, share))
		for place: Vector2i in _column(column):
			if not by_velocity.has(velocity):
				by_velocity[velocity] = []
			by_velocity[velocity].append(place)
			last = velocity
	for velocity: int in by_velocity:
		var places: Array[Vector2i] = []
		places.assign(by_velocity[velocity])
		edits.set_velocity(places, velocity)
	if last >= 0:
		edits.say("VELOCITY %d" % last)


## The notes that start on a step of the loop (a chord's, together).
func _column(step: int) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for note: Note in edits.notes():
		if note.step == step:
			all.append(Vector2i(note.step, note.pitch))
	return all


func _erase(at: Vector2) -> void:
	var hit: Note = note_under(at)
	if hit == null:
		return
	var made: Array[Note] = edits.notes()
	made.erase(hit)
	edits.apply(made)
	picks.selected.erase(Vector2i(hit.step, hit.pitch))
	_erased += 1


func _delete() -> void:
	var places: Array[Vector2i] = picks.places()
	if places.is_empty():
		edits.say("NOTHING SELECTED TO DELETE")
		return
	edits.remove(places)
	edits.say("DELETED %s" % _count(places.size()))


## Up or down: the selection a semitone (an octave with Shift), or with
## nothing selected the pitches scrolled.
func _arrow_up(up: int, shift: bool) -> void:
	if picks.selected.is_empty():
		low = RollLayout.fit_low(low + up * SCROLL_NOTCH)
	else:
		_nudge(Vector2i(0, up * (SongKey.NOTES_PER_OCTAVE if shift else 1)))


## Left or right: the selection a grid's step earlier or later, or with
## Shift shorter or longer.
func _arrow_along(way: int, shift: bool) -> void:
	var along: int = GRIDS[grid] * way
	if not shift:
		_nudge(Vector2i(along, 0))
		return
	var stretching: Array[Vector2i] = picks.places()
	edits.begin()
	edits.stretch(stretching, along)
	edits.end()


func _nudge(by: Vector2i) -> void:
	var moving: Array[Vector2i] = picks.places()
	edits.begin()
	var went: Vector2i = edits.move(moving, by, false)
	edits.end()
	if went != RollEdits.REFUSED and went.y != 0:
		var first: int = Song.MAX_STEPS
		for place: Vector2i in picks.selected:
			first = mini(first, place.x)
		_hear_step(first)


func _with_ctrl(code: Key, shift: bool) -> bool:
	match code:
		KEY_A:
			do(RollLayout.ALL_ID)
		KEY_C:
			clipboard.copy()
		KEY_X:
			clipboard.cut()
		KEY_V:
			clipboard.paste()
		KEY_D:
			clipboard.duplicate()
		KEY_Z:
			if shift:
				edits.redo()
			else:
				edits.undo()
		KEY_Y:
			edits.redo()
		_:
			return false
	return true


# --- inside: the loop ---


## The loop a bar longer or shorter, as LENGTH does (new bars repeat what is
## there, or bring back what they had): one edit.
func _lengthen(by: int) -> void:
	var pager: BarPager = _keyboard.writer.pager
	var bars: int = clampi(pager.bars() + by, 1, Song.MAX_BARS)
	if bars == pager.bars():
		edits.say("A LOOP IS 1 TO %d BARS" % Song.MAX_BARS)
		return
	edits.begin()
	pager.choose_length(bars)
	edits.end()
	edits.say("THE LOOP IS %s" % _bars_said(bars))


## The loop twice as long, what it has played twice (Ableton's duplicate
## loop): one edit.
func _double() -> void:
	var loop: int = steps()
	if loop * 2 > Song.MAX_STEPS:
		edits.say("A LOOP IS %d BARS AT MOST" % Song.MAX_BARS)
		return
	var made: Array[Note] = edits.notes()
	for note: Note in edits.notes():
		made.append(note.moved_to(note.step + loop))
	edits.begin()
	_keyboard.music.set_track_length(edits.track(), loop * 2)
	edits.apply(made)
	edits.end()
	edits.say("THE LOOP TWICE: %s" % _bars_said(loop * 2 / Song.STEPS_PER_BAR))


func _scroll_to(y: float) -> void:
	low = RollLayout.fit_low(RollLayout.scroll_pitch(y) - RollLayout.ROWS / 2)


# --- inside: hearing ---


func _hear(pitches: Array[int]) -> void:
	if not hears:
		return
	for pitch: int in pitches:
		_keyboard.music.preview_note(_keyboard.track, pitch, _keyboard.writer.velocity, HEAR_STEPS)


## The selected notes that start on a step (a chord moved), heard.
func _hear_step(step: int) -> void:
	if not hears:
		return
	for note: Note in edits.notes():
		if note.step == step and picks.selected.has(Vector2i(note.step, note.pitch)):
			_keyboard.music.preview_note(_keyboard.track, note.pitch, note.velocity, HEAR_STEPS)


## A key of the little keyboard: always heard.
func _key_down(pitch: int) -> void:
	keyed = clampi(pitch, 0, Note.MAX_PITCH)
	_keyboard.music.preview_note(_keyboard.track, keyed, _keyboard.writer.velocity, KEY_STEPS)


# --- inside: words ---


func _says_notes(at: Vector2) -> String:
	var hit: Note = note_under(at)
	if hit == null:
		var loop: int = steps()
		var size: int = GRIDS[grid]
		var step: int = floori(RollLayout.step_at(at.x, loop) / size) * size
		var pitch: int = RollLayout.pitch_at(at.y, low)
		return "CLICK: A NOTE %s ON %s   DRAG: SELECT WITH A BOX" % [_name(pitch), _where(step)]
	var where: String = "%s ON %s, VELOCITY %d" % [_name(hit.pitch), _where(hit.step), hit.velocity]
	if RollLayout.on_end(RollLayout.note_rect(hit, steps(), low), at):
		return "%s   DRAG: LONGER OR SHORTER" % where
	return "%s   DRAG: MOVE   RIGHT CLICK: DELETE" % where


func _moved_says() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("COPYING" if _copying else "MOVING")
	parts.append(_count(_moving.size()))
	if _went.y != 0:
		var octaves: bool = _went.y % SongKey.NOTES_PER_OCTAVE == 0
		var amount: int = absi(_went.y / SongKey.NOTES_PER_OCTAVE if octaves else _went.y)
		var unit: String = "OCTAVE" if octaves else "SEMITONE"
		parts.append(
			(
				"%s %d %s%s"
				% ["UP" if _went.y > 0 else "DOWN", amount, unit, "" if amount == 1 else "S"]
			)
		)
	if _went.x != 0:
		parts.append("%s %s" % ["LATER" if _went.x > 0 else "EARLIER", _steps_said(absi(_went.x))])
	return " ".join(parts)


## What is chosen, when nothing else is to be said.
func _chosen() -> String:
	if picks.bars.x >= 0:
		return _bars_chosen()
	if not picks.selected.is_empty():
		return "%s SELECTED" % _count(picks.selected.size())
	var count: int = edits.notes().size()
	if count == 0:
		return "EMPTY: CLICK ANYWHERE ON THE GRID FOR A NOTE"
	return "%s IN THE LOOP" % _count(count)


func _bars_chosen() -> String:
	var bars: Vector2i = picks.bars
	var which: String = (
		"BAR %d" % (bars.x + 1) if bars.x == bars.y else "BARS %d TO %d" % [bars.x + 1, bars.y + 1]
	)
	return "%s CHOSEN: COPY, OR PASTE HERE" % which


func _name(pitch: int) -> String:
	var octave: int = floori(pitch / float(SongKey.NOTES_PER_OCTAVE)) - 1
	return "%s%d" % [_keyboard.music.song.key.spell(pitch), octave]


## "BAR 2 BEAT 3", and the sixteenth after a beat when it is not on one.
static func _where(step: int) -> String:
	var bar: int = step / Song.STEPS_PER_BAR + 1
	var beat: int = (step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT + 1
	var past: int = step % Song.STEPS_PER_BEAT
	if past == 0:
		return "BAR %d BEAT %d" % [bar, beat]
	return "BAR %d BEAT %d.%d" % [bar, beat, past + 1]


## A length in steps in words: "1/16", "3/16", "1 BEAT", "1 BAR 2 BEATS".
static func _steps_said(count: int) -> String:
	var bars: int = count / Song.STEPS_PER_BAR
	var rest: int = count % Song.STEPS_PER_BAR
	var parts: PackedStringArray = PackedStringArray()
	if bars > 0:
		parts.append(_bars_said(bars))
	if rest % Song.STEPS_PER_BEAT == 0 and rest > 0:
		var beats: int = rest / Song.STEPS_PER_BEAT
		parts.append("%d BEAT%s" % [beats, "" if beats == 1 else "S"])
	elif rest > 0:
		parts.append("%d/16" % rest)
	return " ".join(parts)


static func _bars_said(count: int) -> String:
	return "1 BAR" if count == 1 else "%d BARS" % count


static func _count(count: int) -> String:
	return "1 NOTE" if count == 1 else "%d NOTES" % count
