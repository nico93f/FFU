class_name ShapeLayout
extends RefCounted
## Where everything is on a synthesizer's SHAPE page (iteration 15, package
## D), in the pixels of its big screen (`BigLayout`), under the row every
## page has: a line that says what the pointer would do; three rows of
## sections (`SynthSections`), each a box with its title, a picture of what
## its knobs do at its left and its knobs in a grid at its right; in the
## last row a box for the sound itself (SAVE AS MINE, AS IT WAS); along the
## foot the mouse in plain words.
##
## The rows: the oscillators and what colours them; the filter, the drive
## and the envelopes of the filter and the amp (the way the sound goes); the
## LFOs, the wavetable's envelope, the effects and the output (iteration 16,
## package A, when the drive came: the wavetable's envelope went down a row).
## The filter's and the drive's pictures have a row of buttons along their
## top (`SynthSections.CHOOSERS`), the curve or the shape under them.

const TOP: float = BigLayout.TOP
const SAYS: Rect2 = Rect2(12.0, TOP + 6.0, 1576.0, 40.0)
const FOOTER: Rect2 = Rect2(12.0, TOP + 752.0, 1576.0, 40.0)
## The rows' tops, and how tall each is.
const ROW_TOPS: Array[float] = [TOP + 54.0, TOP + 286.0, TOP + 518.0]
const ROW_HEIGHT: float = 226.0
const LEFT: float = 12.0
const GAP: float = 8.0
## A knob's place: its name over it, the knob, its value under it.
const CELL: Vector2 = Vector2(74.0, 94.0)
const KNOB_RADIUS: float = 21.0
## Inside a box: its title strip, and the margin round what is in it.
const TITLE: float = 28.0
const PAD: float = 8.0
## The boxes, row by row: [section, how wide its picture is, how many
## columns of knobs]. The last row ends with the sound's own box.
const BOXES: Array[Array] = [
	[["osc1", 150.0, 1], ["osc2", 140.0, 2], ["colour", 160.0, 4], ["wave", 190.0, 4]],
	[["filter", 290.0, 3], ["drive", 130.0, 2], ["filter_env", 148.0, 2], ["amp", 148.0, 3]],
	[["lfo", 140.0, 4], ["wave_lfo", 80.0, 2], ["wave_env", 84.0, 2], ["fx", 30.0, 3]],
]
## The row of buttons over a chooser's picture, and the gap under it.
const CHOOSER_HEIGHT: float = 28.0
const CHOOSER_GAP: float = 4.0
## The sound's own box, after the last row's: its id and its buttons.
const SOUND_BOX: String = "sound"
const SAVE_ID: String = "save"
const REVERT_ID: String = "revert"
const SOUNDS_ID: String = "browse"
const BUTTON_HEIGHT: float = 46.0

## The ids pressed: a knob is `param:NAME` (its engine name: `param:cutoff`);
## a section's picture `pic:SECTION` (`pic:osc1`, `pic:filter`); a
## chooser's button `choose:NAME:VALUE` (`choose:filter_type:4`, the vowel).
const PARAM_ID: String = "param"
const PICTURE_ID: String = "pic"
const CHOOSE_ID: String = "choose"

static var _boxes: Dictionary[String, Rect2] = {}
static var _spots: Dictionary[String, Rect2] = {}


## Every box by its section's id (and the sound's own, `SOUND_BOX`).
static func boxes() -> Dictionary[String, Rect2]:
	if not _boxes.is_empty():
		return _boxes
	for row: int in BOXES.size():
		var x: float = LEFT
		for entry: Array in BOXES[row]:
			var width: float = box_width(entry)
			_boxes[entry[0]] = Rect2(x, ROW_TOPS[row], width, ROW_HEIGHT)
			x += width + GAP
		if row == BOXES.size() - 1:
			_boxes[SOUND_BOX] = Rect2(x, ROW_TOPS[row], SAYS.end.x - x, ROW_HEIGHT)
	return _boxes


## How wide a box is, from its picture and its columns.
static func box_width(entry: Array) -> float:
	var picture: float = entry[1]
	var knobs: float = CELL.x * int(entry[2])
	return PAD + (picture + PAD if picture > 0.0 else 0.0) + knobs + PAD


## Where a section's picture is, or a rectangle of no size for none: under
## its row of buttons, if it has one.
static func picture(id: String) -> Rect2:
	var whole: Rect2 = _picture_area(id)
	if whole.has_area() and SynthSections.CHOOSERS.has(id):
		return whole.grow_side(SIDE_TOP, -(CHOOSER_HEIGHT + CHOOSER_GAP))
	return whole


## A chooser's button for one value of its knob, in its section's row over
## the picture, or a rectangle of no size.
static func chooser(param: String, value: int) -> Rect2:
	for id: String in SynthSections.CHOOSERS:
		var held: Array = SynthSections.CHOOSERS[id]
		if held[0] != param:
			continue
		var count: int = held[1]
		var row: Rect2 = _picture_area(id)
		var width: float = (row.size.x - (count - 1) * CHOOSER_GAP) / count
		return Rect2(
			Vector2(row.position.x + value * (width + CHOOSER_GAP), row.position.y),
			Vector2(width, CHOOSER_HEIGHT)
		)
	return Rect2()


## A section's picture with the row of buttons over it.
static func _picture_area(id: String) -> Rect2:
	var box: Rect2 = boxes().get(id, Rect2())
	var width: float = _entry(id)[1] if not _entry(id).is_empty() else 0.0
	if width <= 0.0:
		return Rect2()
	return Rect2(
		box.position + Vector2(PAD, TITLE + 4.0), Vector2(width, box.size.y - TITLE - PAD - 4.0)
	)


## Where a knob's place is (its name, the knob, its value), by its engine
## name, or a rectangle of no size if no section has it.
static func cell(param: String) -> Rect2:
	var home: String = SynthSections.section_of(param)
	var entry: Array = _entry(home)
	if entry.is_empty():
		return Rect2()
	var knobs: Array = SynthSections.section(home)[2]
	var index: int = knobs.find(param)
	var columns: int = entry[2]
	var box: Rect2 = boxes()[home]
	var picture_width: float = entry[1]
	var from: float = box.position.x + PAD + (picture_width + PAD if picture_width > 0.0 else 0.0)
	var column: int = index % columns
	var row: int = index / columns
	return Rect2(Vector2(from + column * CELL.x, box.position.y + TITLE + row * CELL.y), CELL)


## The middle of a knob.
static func knob_at(param: String) -> Vector2:
	var place: Rect2 = cell(param)
	return Vector2(place.get_center().x, place.position.y + 45.0)


## The sound box's buttons, along its foot.
static func button(id: String) -> Rect2:
	var box: Rect2 = boxes()[SOUND_BOX]
	var ids: Array[String] = [SAVE_ID, REVERT_ID, SOUNDS_ID]
	var width: float = (box.size.x - PAD * 4.0) / 3.0
	var index: int = maxi(ids.find(id), 0)
	return Rect2(
		Vector2(box.position.x + PAD + index * (width + PAD), box.end.y - PAD - BUTTON_HEIGHT),
		Vector2(width, BUTTON_HEIGHT)
	)


## Every spot of the page, by id: each knob, each picture that does
## something when pressed, the sound box's buttons.
static func spots() -> Dictionary[String, Rect2]:
	if not _spots.is_empty():
		return _spots
	for each: Array in SynthSections.SECTIONS:
		for param: String in each[2]:
			_spots["%s:%s" % [PARAM_ID, param]] = cell(param)
		var shown: Rect2 = picture(each[0])
		if shown.has_area() and (not String(each[4]).is_empty() or each[0] == "filter"):
			_spots["%s:%s" % [PICTURE_ID, each[0]]] = shown
	for id: String in SynthSections.CHOOSERS:
		var held: Array = SynthSections.CHOOSERS[id]
		for value: int in int(held[1]):
			_spots["%s:%s:%d" % [CHOOSE_ID, held[0], value]] = chooser(held[0], value)
	for id: String in [SAVE_ID, REVERT_ID, SOUNDS_ID]:
		_spots[id] = button(id)
	return _spots


static func _entry(id: String) -> Array:
	for row: Array in BOXES:
		for entry: Array in row:
			if entry[0] == id:
				return entry
	return []
