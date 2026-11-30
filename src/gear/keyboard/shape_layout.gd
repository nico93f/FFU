class_name ShapeLayout
extends RefCounted
## Where everything is on a synthesizer's SHAPE page (iteration 15, package
## D), in the pixels of its big screen (`BigLayout`), under the row every
## page has: a line that says what the pointer would do; three rows of
## boxes, each a section of the synth (`SynthSections`) or a few of them by
## tabs, each with its title, a picture of what its knobs do at its left and
## its knobs in a grid at its right; in the last row a box for the sound
## itself (SAVE AS MINE, AS IT WAS); along the foot the mouse in plain words.
##
## The rows: the oscillators and what colours them; the filter, the drive
## and the envelopes (the way the sound goes); the LFOs, the modulation
## matrix, the effects and the output. Iteration 16, package A put the drive
## in; package B the envelopes in one box by tabs (AMP, FILTER, ENV 2,
## WAVE: each with a delay and a hold now), the three LFOs in another (LFO
## 1, LFO 2, WAVE LFO), and MODULATION, laid out by `ShapeRoutes`; package C
## the oscillators in one (OSC 1, OSC 2, SUB: each oscillator with its pitch
## and its unison now). The filter's, the drive's, the LFOs' and the sub's
## pictures have a row of buttons along their top
## (`SynthSections.CHOOSERS`), the picture under them.

const TOP: float = BigLayout.TOP
const SAYS: Rect2 = Rect2(12.0, TOP + 6.0, 1576.0, 40.0)
const FOOTER: Rect2 = Rect2(12.0, TOP + 752.0, 1576.0, 40.0)
## The rows' tops, and how tall each is.
const ROW_TOPS: Array[float] = [TOP + 54.0, TOP + 286.0, TOP + 518.0]
const ROW_HEIGHT: float = 226.0
const LEFT: float = 12.0
const GAP: float = 8.0
## A knob's place: its name over it, the knob, its value under it (a box may
## have narrower ones).
const CELL: Vector2 = Vector2(74.0, 94.0)
const KNOB_RADIUS: float = 21.0
## Inside a box: its title strip, and the margin round what is in it.
const TITLE: float = 28.0
const PAD: float = 8.0
## The boxes, row by row: [box, how wide its picture is, how many columns
## of knobs, how wide a knob's place is]. A box is a section's, or a few
## sections' by tabs (`SynthSections.TABS`); MODULATION's picture is its
## list of routes. The last row ends with the sound's own box.
const BOXES: Array[Array] = [
	[["oscs", 200.0, 4, 74.0], ["colour", 160.0, 4, 74.0], ["wave", 190.0, 4, 74.0]],
	[["filter", 300.0, 4, 74.0], ["drive", 120.0, 2, 74.0], ["envelopes", 328.0, 4, 74.0]],
	[["lfos", 150.0, 6, 66.0], ["mod", 380.0, 0, 74.0], ["fx", 30.0, 3, 74.0]],
]
## The row of buttons over a chooser's picture, and the gap under it.
const CHOOSER_HEIGHT: float = 28.0
const CHOOSER_GAP: float = 4.0
## A tab along a tabbed box's title strip.
const TAB_SIZE: Vector2 = Vector2(92.0, 22.0)
## The sound's own box, after the last row's: its id and its buttons.
const SOUND_BOX: String = "sound"
const SAVE_ID: String = "save"
const REVERT_ID: String = "revert"
const SOUNDS_ID: String = "browse"
const BUTTON_HEIGHT: float = 34.0

## The ids pressed: a knob is `param:NAME` (its engine name: `param:cutoff`);
## a section's picture `pic:SECTION` (`pic:osc1`, `pic:filter`); a
## chooser's button `choose:NAME:VALUE` (`choose:filter_type:4`, the vowel);
## a tab `show:SECTION` (`show:lfo2`); the matrix's jacks and its routes'
## OFF buttons are `ShapeRoutes`' (`jack:2`, `unroute:0`).
const PARAM_ID: String = "param"
const PICTURE_ID: String = "pic"
const CHOOSE_ID: String = "choose"
const TAB_ID: String = "show"

static var _boxes: Dictionary[String, Rect2] = {}
static var _spots: Dictionary[String, Rect2] = {}


## Every box by its id, and by the id of each section in it (and the sound's
## own, `SOUND_BOX`).
static func boxes() -> Dictionary[String, Rect2]:
	if not _boxes.is_empty():
		return _boxes
	for row: int in BOXES.size():
		var x: float = LEFT
		for entry: Array in BOXES[row]:
			var width: float = box_width(entry)
			var rect: Rect2 = Rect2(x, ROW_TOPS[row], width, ROW_HEIGHT)
			_boxes[entry[0]] = rect
			for section: String in SynthSections.TABS.get(entry[0], []):
				_boxes[section] = rect
			x += width + GAP
		if row == BOXES.size() - 1:
			_boxes[SOUND_BOX] = Rect2(x, ROW_TOPS[row], SAYS.end.x - x, ROW_HEIGHT)
	return _boxes


## The boxes' ids, row by row, the sound's own not among them.
static func box_ids() -> Array[String]:
	var found: Array[String] = []
	for row: Array in BOXES:
		for entry: Array in row:
			found.append(entry[0])
	return found


## How wide a box is, from its picture and its columns.
static func box_width(entry: Array) -> float:
	var picture: float = entry[1]
	var knobs: float = float(entry[3]) * int(entry[2])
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


## A tabbed section's tab along its box's title strip, or a rectangle of no
## size.
static func tab(section: String) -> Rect2:
	var box: String = SynthSections.box_of(section)
	var sections: Array = SynthSections.TABS.get(box, [])
	var index: int = sections.find(section)
	if index < 0:
		return Rect2()
	var rect: Rect2 = boxes()[box]
	return Rect2(rect.position + Vector2(PAD + index * (TAB_SIZE.x + 4.0), 3.0), TAB_SIZE)


## A section's picture with the row of buttons over it.
static func _picture_area(id: String) -> Rect2:
	var box: Rect2 = boxes().get(id, Rect2())
	var entry: Array = _entry(SynthSections.box_of(id))
	var width: float = entry[1] if not entry.is_empty() else 0.0
	if width <= 0.0:
		return Rect2()
	return Rect2(
		box.position + Vector2(PAD, TITLE + 4.0), Vector2(width, box.size.y - TITLE - PAD - 4.0)
	)


## Where a knob's place is (its name, the knob, its value), by its engine
## name, or a rectangle of no size if no section has it. The matrix's are
## its routes' cells (`ShapeRoutes.cell`).
static func cell(param: String) -> Rect2:
	var home: String = SynthSections.section_of(param)
	if home == ShapeRoutes.SECTION:
		return ShapeRoutes.cell(param)
	var entry: Array = _entry(SynthSections.box_of(home))
	if entry.is_empty():
		return Rect2()
	var knobs: Array = SynthSections.section(home)[2]
	var index: int = knobs.find(param)
	var columns: int = entry[2]
	var width: float = entry[3]
	var box: Rect2 = boxes()[home]
	var picture_width: float = entry[1]
	var from: float = box.position.x + PAD + (picture_width + PAD if picture_width > 0.0 else 0.0)
	var column: int = index % columns
	var row: int = index / columns
	return Rect2(
		Vector2(from + column * width, box.position.y + TITLE + row * CELL.y),
		Vector2(width, CELL.y)
	)


## The middle of a knob.
static func knob_at(param: String) -> Vector2:
	var place: Rect2 = cell(param)
	return Vector2(place.get_center().x, place.position.y + 45.0)


## The sound box's buttons, one over the other at its foot.
static func button(id: String) -> Rect2:
	var box: Rect2 = boxes()[SOUND_BOX]
	var ids: Array[String] = [SAVE_ID, REVERT_ID, SOUNDS_ID]
	var index: int = maxi(ids.find(id), 0)
	var from: float = box.end.y - PAD - (BUTTON_HEIGHT + 4.0) * ids.size() + 4.0
	return Rect2(
		Vector2(box.position.x + PAD, from + index * (BUTTON_HEIGHT + 4.0)),
		Vector2(box.size.x - PAD * 2.0, BUTTON_HEIGHT)
	)


## Every spot of the page, by id: each knob, each picture that does
## something when pressed, the choosers' buttons, the tabs, the matrix's
## jacks and OFF buttons, the sound box's buttons.
static func spots() -> Dictionary[String, Rect2]:
	if not _spots.is_empty():
		return _spots
	for each: Array in SynthSections.SECTIONS:
		for param: String in each[2]:
			_spots["%s:%s" % [PARAM_ID, param]] = cell(param)
		var shown: Rect2 = picture(each[0])
		if shown.has_area() and (not String(each[4]).is_empty() or each[0] == "filter"):
			_spots["%s:%s" % [PICTURE_ID, each[0]]] = shown
		if tab(each[0]).has_area():
			_spots["%s:%s" % [TAB_ID, each[0]]] = tab(each[0])
	for id: String in SynthSections.CHOOSERS:
		var held: Array = SynthSections.CHOOSERS[id]
		for value: int in int(held[1]):
			_spots["%s:%s:%d" % [CHOOSE_ID, held[0], value]] = chooser(held[0], value)
	var routes: Dictionary[String, Rect2] = ShapeRoutes.spots()
	for id: String in routes:
		_spots[id] = routes[id]
	for id: String in [SAVE_ID, REVERT_ID, SOUNDS_ID]:
		_spots[id] = button(id)
	return _spots


## The spot whose rectangle holds a pixel of the picture, among `ids`, or "".
static func spot_at(pixel: Vector2, ids: Array[String]) -> String:
	var all: Dictionary[String, Rect2] = spots()
	for id: String in ids:
		if all.get(id, Rect2()).has_point(pixel):
			return id
	return ""


## The section a spot belongs to (a knob's, a picture's, a chooser's, a
## tab's), or "".
static func section_of_spot(id: String) -> String:
	var spot: PackedStringArray = id.split(":")
	match spot[0]:
		PARAM_ID, CHOOSE_ID:
			return SynthSections.section_of(spot[1]) if spot.size() > 1 else ""
		PICTURE_ID, TAB_ID:
			return spot[1] if spot.size() > 1 else ""
	return ""


static func _entry(id: String) -> Array:
	for row: Array in BOXES:
		for entry: Array in row:
			if entry[0] == id:
				return entry
	return []
