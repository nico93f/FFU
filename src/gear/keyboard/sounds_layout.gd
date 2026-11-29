class_name SoundsLayout
extends RefCounted
## Where everything is on a synthesizer's SOUNDS page (iteration 15, package
## D), in the pixels of its big screen (`BigLayout`), under the row every
## page has: a line that says what the pointer would do or what was done;
## at the left the families, a tile each; in the middle the sounds of the
## family shown, a card each, down the columns as a list wraps; at the right
## the sound the synthesizer plays now (and the one being heard), its
## pictures and what can be done with it; along the foot the mouse and the
## keys in plain words.

const TOP: float = BigLayout.TOP
const SAYS: Rect2 = Rect2(12.0, TOP + 6.0, 1576.0, 40.0)
const FAMILIES: Rect2 = Rect2(12.0, TOP + 54.0, 214.0, 690.0)
const CARDS: Rect2 = Rect2(238.0, TOP + 54.0, 880.0, 690.0)
const NOW: Rect2 = Rect2(1130.0, TOP + 54.0, 458.0, 690.0)
const FOOTER: Rect2 = Rect2(12.0, TOP + 752.0, 1576.0, 40.0)
## The family tiles, top down.
const FAMILY_HEIGHT: float = 56.0
const FAMILY_GAP: float = 6.0
const MOST_FAMILIES: int = 11
## The cards: so many rows a column, so many columns; and the strip under
## them that pages a family of more.
const ROWS: int = 10
const COLUMNS: int = 3
const CARD_GAP: Vector2 = Vector2(8.0, 6.0)
const CARD_HEIGHT: float = 58.0
const PAGER: Rect2 = Rect2(238.0, TOP + 704.0, 880.0, 40.0)
## How many cards are shown at once.
const CARDS_SHOWN: int = ROWS * COLUMNS

## The ids of what is pressed (`ScreenSpot`s): `family:N` (the family
## shown Nth, from 0), `card:N` (the Nth card shown, down the first column
## and on), the pager's two buttons, and the buttons of the right. Every id
## of the synthesizer is one part's: none of these is a panel's or the
## piano roll's.
const FAMILY_ID: String = "family"
const CARD_ID: String = "card"
const EARLIER_ID: String = "more:-1"
const LATER_ID: String = "more:1"
const TAKE_ID: String = "take"
const AGAIN_ID: String = "again"
const UNDO_ID: String = "takeback"
const SHAPE_ID: String = "shape"
const SAVE_ID: String = "save"
## The buttons of the right, along its foot: id, what it says, its keys.
const BUTTONS: Array[Array] = [
	[TAKE_ID, "TAKE IT", "ENTER"],
	[AGAIN_ID, "HEAR IT AGAIN", "SPACE PLAYS"],
	[UNDO_ID, "TAKE BACK", "CTRL Z"],
	[SHAPE_ID, "SHAPE IT", "I"],
	[SAVE_ID, "SAVE AS MINE", "CTRL S"],
]
const BUTTON_SIZE: Vector2 = Vector2(218.0, 52.0)

static var _spots: Dictionary[String, Rect2] = {}


## Where the Nth family's tile is.
static func family(index: int) -> Rect2:
	return Rect2(
		FAMILIES.position.x,
		FAMILIES.position.y + index * (FAMILY_HEIGHT + FAMILY_GAP),
		FAMILIES.size.x,
		FAMILY_HEIGHT
	)


## Where the Nth card shown is: down the first column, then the next.
static func card(index: int) -> Rect2:
	var width: float = (CARDS.size.x - CARD_GAP.x * (COLUMNS - 1)) / COLUMNS
	var column: int = index / ROWS
	var row: int = index % ROWS
	return Rect2(
		CARDS.position.x + column * (width + CARD_GAP.x),
		CARDS.position.y + row * (CARD_HEIGHT + CARD_GAP.y),
		width,
		CARD_HEIGHT
	)


## Where a button of the right is, by its id: two columns along the foot of
## the panel.
static func button(id: String) -> Rect2:
	var index: int = 0
	for at: int in BUTTONS.size():
		if BUTTONS[at][0] == id:
			index = at
	var rows: int = ceili(BUTTONS.size() / 2.0)
	var top: float = NOW.end.y - rows * (BUTTON_SIZE.y + 8.0) + 8.0
	var x: float = NOW.position.x + 6.0 + (index % 2) * (BUTTON_SIZE.x + 10.0)
	return Rect2(Vector2(x, top + (index / 2) * (BUTTON_SIZE.y + 8.0)), BUTTON_SIZE)


## The pager's buttons: earlier at its left, later at its right.
static func pager(id: String) -> Rect2:
	var size: Vector2 = Vector2(200.0, PAGER.size.y)
	if id == EARLIER_ID:
		return Rect2(PAGER.position, size)
	return Rect2(Vector2(PAGER.end.x - size.x, PAGER.position.y), size)


## Every spot of the page, by id.
static func spots() -> Dictionary[String, Rect2]:
	if not _spots.is_empty():
		return _spots
	for index: int in MOST_FAMILIES:
		_spots["%s:%d" % [FAMILY_ID, index]] = family(index)
	for index: int in CARDS_SHOWN:
		_spots["%s:%d" % [CARD_ID, index]] = card(index)
	for id: String in [EARLIER_ID, LATER_ID]:
		_spots[id] = pager(id)
	for entry: Array in BUTTONS:
		_spots[entry[0]] = button(entry[0])
	return _spots
