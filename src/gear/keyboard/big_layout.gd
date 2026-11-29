class_name BigLayout
extends RefCounted
## The big screen that rises out of a synthesizer (`RollStand`), as its
## pages share it (iteration 15, package D): the whole picture, in its
## pixels, and along its top the row every page has: the synthesizer's
## name, the tabs of the three pages (NOTES, the piano roll; SOUNDS, the
## sounds by family; SHAPE, every knob of the sound), the sound it plays
## now, and BACK TO KEYS. Each page draws and is pressed below that row
## (`PAGE`), in the same pixels (`RollLayout`, `SoundsLayout`,
## `ShapeLayout`).

## What the screen shows: the keys (it is down), or a page.
enum Page { KEYS, NOTES, SOUNDS, SHAPE }

const WIDTH: float = 1600.0
const HEIGHT: float = 860.0
const PIXELS: Vector2i = Vector2i(1600, 860)
## The row along the top, and what is under it.
const TOP: float = 60.0
const TABS: Rect2 = Rect2(0.0, 0.0, WIDTH, TOP)
const PAGE: Rect2 = Rect2(0.0, TOP, WIDTH, HEIGHT - TOP)
## Along the row: the name's chip, the tabs, the sound, BACK TO KEYS.
const CHIP: Rect2 = Rect2(12.0, 8.0, 150.0, 44.0)
const TAB_FROM: float = 172.0
const TAB: Vector2 = Vector2(138.0, 44.0)
const TAB_GAP: float = 8.0
const SOUND: Rect2 = Rect2(624.0, 8.0, 760.0, 44.0)
const BACK: Rect2 = Rect2(1398.0, 8.0, 190.0, 44.0)

## The tabs' ids (`ScreenSpot`s on the stand, whatever page is up), by page,
## and BACK TO KEYS.
const TAB_IDS: Dictionary[int, String] = {
	Page.NOTES: "tab:notes",
	Page.SOUNDS: "tab:sounds",
	Page.SHAPE: "tab:shape",
}
const BACK_ID: String = "tab:keys"
## What each tab says, and the key that brings its page up.
const TAB_NAMES: Dictionary[int, String] = {
	Page.NOTES: "NOTES",
	Page.SOUNDS: "SOUNDS",
	Page.SHAPE: "SHAPE",
}
const TAB_KEYS: Dictionary[int, String] = {
	Page.NOTES: "N",
	Page.SOUNDS: "M",
	Page.SHAPE: "I",
}


## Where a page's tab is.
static func tab(page: int) -> Rect2:
	var index: int = page - Page.NOTES
	return Rect2(TAB_FROM + index * (TAB.x + TAB_GAP), CHIP.position.y, TAB.x, TAB.y)


## The spots of the row, by id: the three tabs and BACK TO KEYS.
static func spots() -> Dictionary[String, Rect2]:
	var found: Dictionary[String, Rect2] = {}
	for page: int in TAB_IDS:
		found[TAB_IDS[page]] = tab(page)
	found[BACK_ID] = BACK
	return found


## The page a tab's id stands for, or `Page.KEYS` (BACK TO KEYS, or no tab).
static func page_of(id: String) -> int:
	for page: int in TAB_IDS:
		if TAB_IDS[page] == id:
			return page
	return Page.KEYS
