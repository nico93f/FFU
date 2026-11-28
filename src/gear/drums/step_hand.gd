class_name StepHand
extends RefCounted
## What the pointer does to the step pads of the drum machine's grid: a press
## that puts a hit or takes it away, a hold that chooses it, a drag that
## turns one of its values, a slide along the row that paints, and the wheel.
##
## A press is decided when it ends. An empty pad gets its hit at once; a
## pad that has a hit waits to see whether the press was short and still
## (the hit goes), long (it is chosen), or moved (a drag). While the pads
## show one value of every hit (`DrumMachine.mode`) a press steps that value
## instead and takes nothing away.
##
## A hit put or changed is heard when the playhead gets to it, not as it is
## written (the user, after playing: "it play the notes when you add them,
## that should be silent, the note should play on it's next tick"). Only
## while the loop is stopped does the hand get a sound of it at once.
##
## It writes through the machine's `BeatWriter`, and so through its song
## player.

## A press shorter than this takes a hit away; a longer one only chooses it.
const HOLD_MSEC: int = 350
## How far the pointer has to go on a pad before it is a drag, in pixels,
## and how far a drag goes for the whole range of a value.
const DRAG_START: float = 8.0
const DRAG_PIXELS: float = 200.0


## A press on a step pad that is still down.
class Touch:
	enum Kind { PRESS, VALUE, PAINT }

	var track: int
	var step: int
	var kind: Kind = Kind.PRESS
	## The press itself put the hit, or changed it: letting go leaves it.
	var fresh: bool = false
	var pressed_at: int = 0
	var moved: Vector2 = Vector2.ZERO
	var carry: float = 0.0


## Counts every hit put, taken away or changed here, for whoever wants to
## know whether anything was.
var edits: int = 0

var _machine: DrumMachine
var _touch: Touch = null
## While the pointer slides along a row: 1 puts hits, -1 takes them away.
var _painting: int = 0
var _sliding: bool = false


func _init(machine: DrumMachine) -> void:
	_machine = machine


## A step pad goes down.
func press(pad: GearPart) -> void:
	var at: Vector2i = _machine.place_of(pad)
	if at.y >= _machine.pager.length():
		return
	var writer: BeatWriter = _machine.writer
	var note: Note = writer.hit(at.x, at.y)
	var touch: Touch = Touch.new()
	touch.track = at.x
	touch.step = at.y
	touch.pressed_at = Time.get_ticks_msec()
	_touch = touch
	_machine.choose_voice(pad.index)
	edits += 1
	if _sliding:
		# Painting along the row.
		_sliding = false
		touch.kind = Touch.Kind.PAINT
		if _painting > 0 and note == null:
			writer.put(at.x, at.y, _machine.stamp())
			hear(at)
		elif _painting < 0 and note != null:
			writer.take(at.x, at.y)
		return
	var hard: int = _machine.stamp()
	if note == null:
		writer.put(at.x, at.y, hard)
		touch.fresh = true
		hear(at)
	elif _machine.mode == DrumMachine.HITS and hard != BeatWriter.PLAIN and note.velocity != hard:
		# With ACCENT or GHOST on, a press makes a hit one before it takes it
		# away.
		writer.change(at.x, at.y, BeatWriter.Field.VELOCITY, hard)
		touch.fresh = true
		hear(at)
	_machine.selected = at


## And comes up again, or the pointer slides off it on to the next.
func release() -> void:
	var touch: Touch = _touch
	_touch = null
	if touch == null:
		return
	var writer: BeatWriter = _machine.writer
	var at: Vector2i = Vector2i(touch.track, touch.step)
	if _sliding:
		if _painting < 0:
			writer.take(at.x, at.y)
		return
	if _painting != 0:
		_painting = 0
		return
	if touch.kind == Touch.Kind.VALUE:
		hear(at)
		return
	var quick: bool = Time.get_ticks_msec() - touch.pressed_at < HOLD_MSEC
	if touch.fresh or writer.hit(at.x, at.y) == null:
		return
	if _machine.mode != DrumMachine.HITS:
		if quick:
			writer.next_usual(at.x, at.y, _machine.mode as BeatWriter.Field)
			hear(at)
	elif quick or touch.kind == Touch.Kind.PAINT:
		writer.take(at.x, at.y)
		_machine.selected = DrumMachine.NO_HIT


## Whether the pointer may slide from one held pad on to another: along a
## row, once the drag has turned out to go that way. It then puts hits, or
## takes them away, as it goes.
func slides(from: GearPart, onto: GearPart) -> bool:
	if from.index != onto.index or _touch == null or _touch.kind != Touch.Kind.PAINT:
		return false
	if _painting == 0:
		_painting = 1 if _touch.fresh else -1
	_sliding = true
	return true


## The pointer moved by `by` pixels on the held pad. Up and down (in the
## nudge view, left and right) turns the value of its hit; along the row it
## starts painting. Returns whether the drag stays with this pad.
func drag(by: Vector2, fine: bool) -> bool:
	if _touch == null or _touch.kind == Touch.Kind.PAINT:
		return false
	_touch.moved += by
	if _touch.kind == Touch.Kind.PRESS:
		if _touch.moved.length() < DRAG_START:
			return true
		var along_row: bool = absf(_touch.moved.x) > absf(_touch.moved.y)
		if _machine.mode == DrumMachine.HITS and along_row:
			_touch.kind = Touch.Kind.PAINT
			return false
		_touch.kind = Touch.Kind.VALUE
	var field: BeatWriter.Field = _field()
	var along: float = by.x if field == BeatWriter.Field.NUDGE else -by.y
	var span: int = BeatWriter.high(field) - BeatWriter.low(field)
	_touch.carry += along / DRAG_PIXELS * span * (Dial.FINE if fine else 1.0)
	var whole: int = int(_touch.carry)
	if whole != 0:
		_touch.carry -= whole
		_machine.writer.add(_touch.track, _touch.step, field, whole)
	return true


## The wheel over a pad turns the value of its hit: how hard it is, or
## whatever the pads are showing.
func wheel(pad: GearPart, notches: int, fine: bool) -> void:
	var at: Vector2i = _machine.place_of(pad)
	var field: BeatWriter.Field = _field()
	var by: int = notches * (1 if fine else BeatWriter.NOTCH[field])
	if _machine.writer.add(at.x, at.y, field, by) != null:
		edits += 1
		_machine.selected = at
		_machine.choose_voice(pad.index)
		hear(at)


## Forget the press that is down, if any.
func let_go() -> void:
	_touch = null
	_painting = 0
	_sliding = false


## Sound the hit on a step as it is written, only while the loop is not
## there to play it: playing, the loop sounds it when it gets there.
func hear(at: Vector2i) -> void:
	var note: Note = _machine.writer.hit(at.x, at.y)
	if note != null and not _machine.music.playing:
		_machine.music.preview_note(at.x, note.pitch, note.velocity)


## What a drag or the wheel changes on a pad.
func _field() -> BeatWriter.Field:
	if _machine.mode == DrumMachine.HITS:
		return BeatWriter.Field.VELOCITY
	return _machine.mode as BeatWriter.Field
