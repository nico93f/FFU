class_name RollLayout
extends RefCounted
## Where everything is on a synthesizer's piano roll (`PianoRoll`, iteration
## 15's package C), in the pixels of its big screen's picture
## (`RollStand`): the header, the row of buttons, the ruler with the bars and
## their chords, the notes (a row a pitch, a column a step of the loop), the
## little keyboard at their left, the strip that scrolls the pitches at
## their right, the lane of velocities under them, and the plain labels at
## the foot.
##
## The notes are as wide as the loop, whatever its length: a loop of one bar
## gives a step 90 pixels, one of eight 11. Twenty-five rows of pitches are
## shown, `low` the lowest, scrolled to any of the 128.
##
## Everything here is a number or a static function: the roll and its screen
## ask it the same things. Since iteration 15's package D the roll is the
## NOTES page of the big screen, under the row every page has
## (`BigLayout.TOP`): everything is that much further down.

const WIDTH: float = BigLayout.WIDTH
const HEIGHT: float = BigLayout.HEIGHT
const PIXELS: Vector2i = BigLayout.PIXELS
## How many pitches are shown, and how tall each row is.
const ROWS: int = 25
const ROW: float = 20.0
const TOP: float = BigLayout.TOP
const HEADER: Rect2 = Rect2(12.0, TOP + 6.0, 1576.0, 46.0)
const TOOLS: Rect2 = Rect2(12.0, TOP + 56.0, 1576.0, 44.0)
const RULER: Rect2 = Rect2(128.0, TOP + 104.0, 1432.0, 42.0)
const NOTES: Rect2 = Rect2(128.0, TOP + 150.0, 1432.0, ROWS * ROW)
const PIANO: Rect2 = Rect2(12.0, TOP + 150.0, 110.0, ROWS * ROW)
const SCROLL: Rect2 = Rect2(1566.0, TOP + 150.0, 22.0, ROWS * ROW)
const LANE: Rect2 = Rect2(128.0, TOP + 658.0, 1432.0, 90.0)
const LANE_LABEL: Rect2 = Rect2(12.0, TOP + 658.0, 110.0, 90.0)
const FOOTER: Rect2 = Rect2(12.0, TOP + 754.0, 1576.0, 40.0)
## The ruler: the bars' numbers along its top, their chords along its foot.
const RULER_NUMBERS: float = 22.0
## How far inside the lane of velocities its top (127) and foot (1) are.
const LANE_INSET: float = 8.0
## The handle at a note's end that stretches it: this share of the note,
## between these many pixels.
const END_SHARE: float = 0.3
const END_LEAST: float = 5.0
const END_MOST: float = 14.0
## The least width a note is drawn, and hit, at.
const NOTE_LEAST: float = 5.0

## The parts of the screen that are pressed, by id (`ScreenSpot`s).
const NOTES_ID: String = "notes"
const LANE_ID: String = "lane"
const PIANO_ID: String = "piano"
const RULER_ID: String = "ruler"
const SCROLL_ID: String = "scroll"
const SNAP_ID: String = "snap"
const SHORTER_ID: String = "loop:-1"
const LONGER_ID: String = "loop:1"
const DOUBLE_ID: String = "double"
const HEAR_ID: String = "hear"
const ALL_ID: String = "all"
const COPY_ID: String = "copy"
const PASTE_ID: String = "paste"
const DUPLICATE_ID: String = "duplicate"
const DELETE_ID: String = "delete"
const UNDO_ID: String = "undo"
const REDO_ID: String = "redo"
const KEYS_ID: String = "keys"
## The buttons along the row of tools, left to right: id, width, its name
## and the keys that do the same.
const BUTTONS: Array[Array] = [
	[SNAP_ID, 150.0, "GRID", ""],
	[SHORTER_ID, 46.0, "-", ""],
	[LONGER_ID, 46.0, "+", ""],
	[DOUBLE_ID, 96.0, "LOOP X2", ""],
	[HEAR_ID, 104.0, "HEAR", ""],
	[ALL_ID, 104.0, "SELECT ALL", "CTRL A"],
	[COPY_ID, 96.0, "COPY", "CTRL C"],
	[PASTE_ID, 96.0, "PASTE", "CTRL V"],
	[DUPLICATE_ID, 124.0, "DUPLICATE", "CTRL D"],
	[DELETE_ID, 104.0, "DELETE", "DEL"],
	[UNDO_ID, 92.0, "UNDO", "CTRL Z"],
	[REDO_ID, 92.0, "REDO", "CTRL Y"],
	[KEYS_ID, 150.0, "BACK TO KEYS", "ESC  N"],
]
## Where the loop's length is said, between - and + (not pressed: in
## `buttons()` only).
const LOOP_SAYS_ID: String = "loop"
const LOOP_SAYS: float = 112.0
const GAP: float = 8.0
## A wider gap between the loop's buttons and the edits'; BACK TO KEYS is
## at the far right.
const GROUP_GAP: float = 26.0

static var _buttons: Dictionary[String, Rect2] = {}
static var _spots: Dictionary[String, Rect2] = {}


## Every button's rectangle by its id, and the place between - and + where
## the loop's length is said (`"loop"`).
static func buttons() -> Dictionary[String, Rect2]:
	if not _buttons.is_empty():
		return _buttons
	var x: float = TOOLS.position.x
	for button: Array in BUTTONS:
		var id: String = button[0]
		if id == KEYS_ID:
			x = TOOLS.end.x - float(button[1])
		var rect: Rect2 = Rect2(x, TOOLS.position.y, button[1], TOOLS.size.y)
		_buttons[id] = rect
		x = rect.end.x + GAP
		if id == SHORTER_ID:
			_buttons[LOOP_SAYS_ID] = Rect2(x, TOOLS.position.y, LOOP_SAYS, TOOLS.size.y)
			x += LOOP_SAYS + GAP
		elif id == HEAR_ID:
			x += GROUP_GAP
	return _buttons


## Every part pressed on the screen, by id: the notes, the lane, the
## keyboard, the ruler, the strip and the buttons.
static func spots() -> Dictionary[String, Rect2]:
	if not _spots.is_empty():
		return _spots
	_spots = {NOTES_ID: NOTES, LANE_ID: LANE, PIANO_ID: PIANO, RULER_ID: RULER, SCROLL_ID: SCROLL}
	for id: String in buttons():
		if id != LOOP_SAYS_ID:
			_spots[id] = buttons()[id]
	return _spots


# --- time, across ---


## How wide a step of a loop `steps` long is.
static func step_width(steps: int) -> float:
	return NOTES.size.x / maxi(steps, 1)


## Where a step (or a fraction of one) is across the screen.
static func x_of(step: float, steps: int) -> float:
	return NOTES.position.x + step * step_width(steps)


## Which step a point across the screen is on, with the fraction.
static func step_at(x: float, steps: int) -> float:
	return (x - NOTES.position.x) / step_width(steps)


## The bar under a point across the ruler, from 0.
static func bar_at(x: float, steps: int) -> int:
	var bars: int = ceili(steps / float(Song.STEPS_PER_BAR))
	return clampi(floori(step_at(x, steps) / Song.STEPS_PER_BAR), 0, maxi(bars - 1, 0))


# --- pitch, up ---


## The highest pitch shown when `low` is the lowest.
static func top_of(low: int) -> int:
	return low + ROWS - 1


## The top of a pitch's row (above the notes for one higher than shown,
## below them for one lower).
static func row_top(pitch: int, low: int) -> float:
	return NOTES.position.y + (top_of(low) - pitch) * ROW


## Which pitch a point up the screen is on: beyond the rows shown above or
## below as if they went on.
static func pitch_at(y: float, low: int) -> int:
	return top_of(low) - floori((y - NOTES.position.y) / ROW)


static func shows(pitch: int, low: int) -> bool:
	return pitch >= low and pitch <= top_of(low)


## The lowest pitch shown that keeps `low` inside the 128.
static func fit_low(low: int) -> int:
	return clampi(low, 0, Note.MAX_PITCH + 1 - ROWS)


# --- notes ---


## Where a note is drawn, and hit: its row, from its step for as long as it
## is held (to the loop's end at most). A rectangle of no size if its pitch
## is not shown or it starts past the loop.
static func note_rect(note: Note, steps: int, low: int) -> Rect2:
	if not shows(note.pitch, low) or note.step >= steps:
		return Rect2()
	var width: float = step_width(steps)
	var held: int = mini(note.length, steps - note.step)
	return Rect2(
		x_of(note.step, steps) + 1.0,
		row_top(note.pitch, low) + 1.0,
		maxf(held * width - 2.0, NOTE_LEAST),
		ROW - 2.0
	)


## How wide the handle at a note's end is.
static func end_width(rect: Rect2) -> float:
	return clampf(rect.size.x * END_SHARE, END_LEAST, END_MOST)


## Whether a point on a note is on the handle at its end.
static func on_end(rect: Rect2, at: Vector2) -> bool:
	return rect.has_point(at) and at.x >= rect.end.x - end_width(rect)


## The middle of a cell, or a point `along` its step (0 its left edge, 1 its
## right): for the tools and tests.
static func cell(step: int, pitch: int, steps: int, low: int, along: float = 0.5) -> Vector2:
	return Vector2(x_of(step + along, steps), row_top(pitch, low) + ROW / 2.0)


# --- velocity ---


## A velocity from a height in the lane: 1 at its foot, 127 at its top.
static func velocity_at(y: float) -> int:
	var foot: float = LANE.end.y - LANE_INSET
	var top: float = LANE.position.y + LANE_INSET
	var share: float = clampf((foot - y) / (foot - top), 0.0, 1.0)
	return clampi(roundi(lerpf(Note.MIN_VELOCITY, Note.MAX_VELOCITY, share)), 1, 127)


## How high a velocity stands in the lane.
static func velocity_y(velocity: int) -> float:
	var foot: float = LANE.end.y - LANE_INSET
	var top: float = LANE.position.y + LANE_INSET
	var share: float = (velocity - Note.MIN_VELOCITY) / float(Note.MAX_VELOCITY - Note.MIN_VELOCITY)
	return lerpf(foot, top, share)


# --- the strip that scrolls ---


## Where a pitch is along the strip at the right (all 128, the highest at
## its top).
static func scroll_y(pitch: float) -> float:
	return SCROLL.end.y - (pitch / float(Note.MAX_PITCH + 1)) * SCROLL.size.y


## The pitch at a point along the strip.
static func scroll_pitch(y: float) -> int:
	var share: float = clampf((SCROLL.end.y - y) / SCROLL.size.y, 0.0, 1.0)
	return clampi(floori(share * (Note.MAX_PITCH + 1)), 0, Note.MAX_PITCH)
