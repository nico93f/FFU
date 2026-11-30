class_name PlugLook
extends Object
## The marks every easy machine shares as an input plugged into a real
## instrument (iteration 15, package F, from the pictures in
## `auditions/2026-11-29-easy-inputs/`): the same on all four, so that each
## is read the same way.
##
## - Orange is always "changed by hand there": a note moved on SYNTH 1, a hit
##   added on the drum machine, the lamp CHANGED ON.
## - A white dashed box is always "what the next press writes over".
## - Amber is OLD CHORDS: what was written is still there, over chords that
##   have changed since.

## Changed by hand on the instrument.
const BY_HAND: Color = Color(1.0, 0.5, 0.14)
## Over old chords.
const OLD_CHORDS: Color = Color(1.0, 0.78, 0.24)
## What the next press writes over.
const NEXT: Color = Color(1.0, 1.0, 1.0, 0.85)
## A dash and the gap after it, and how thick, in pixels of a screen.
const DASH: float = 9.0
const DASH_WIDTH: float = 2.0

## What drawing the easy machines' screens has taken, all told (their
## `_draw`s, microseconds), and how many times one was drawn: for measuring
## (`dev/chords.gd`'s `chords-measure`).
static var drawn_usec: int = 0
static var drawn_times: int = 0


## A screen of an easy machine was drawn, starting at `started`
## (`Time.get_ticks_usec`).
static func drew(started: int) -> void:
	drawn_usec += Time.get_ticks_usec() - started
	drawn_times += 1


## A dashed box round `rect` on a screen: what the next press writes over.
## With `words`, they sit in a gap of the bottom edge, as the pictures have
## "NEXT GROOVE WRITES ALL 4 BARS".
static func next_box(
	on: CanvasItem,
	rect: Rect2,
	words: String = "",
	size: int = 14,
	colour: Color = NEXT,
	behind: Color = Color(0.015, 0.02, 0.035)
) -> void:
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	for side: int in 4:
		on.draw_dashed_line(corners[side], corners[(side + 1) % 4], colour, DASH_WIDTH, DASH)
	if words.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var wide: float = minf(
		font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, rect.size.x - 24.0
	)
	var gap: Rect2 = Rect2(
		rect.get_center().x - wide / 2.0 - 8.0, rect.end.y - size * 0.7, wide + 16.0, size * 1.4
	)
	on.draw_rect(gap, behind)
	Gear.text(on, gap, words, size, colour)


## The colour a note is drawn in on a machine's screen: orange if it was
## changed by hand on the instrument, else the track's.
static func note_colour(by_hand: bool, tint: Color) -> Color:
	return BY_HAND if by_hand else tint
