class_name ChordKeys
extends Object
## A little keyboard drawn flat on a screen, some keys lit, for the Chord
## Bar's screens (iteration 15, package F: its big screen, a keyboard a bar
## of its synthesizer's chord part, and the keyboard in every chord
## button's cap). A keyboard player reads at a glance which notes those are.

const IVORY: Color = Color(0.86, 0.85, 0.82)
const EBONY: Color = Color(0.07, 0.07, 0.09)
const GAP: float = 1.0


## A keyboard from `low` to `high` (MIDI pitches) in `rect`, the keys of
## `lit` (pitch to colour) in their colours.
static func draw(on: CanvasItem, rect: Rect2, low: int, high: int, lit: Dictionary) -> void:
	var whites: Array[int] = []
	for pitch: int in range(low, high + 1):
		if not black(pitch):
			whites.append(pitch)
	if whites.is_empty():
		return
	var wide: float = rect.size.x / whites.size()
	for index: int in whites.size():
		var pitch: int = whites[index]
		var key: Rect2 = Rect2(
			rect.position + Vector2(index * wide, 0.0), Vector2(maxf(wide - GAP, 1.0), rect.size.y)
		)
		on.draw_rect(key, lit.get(pitch, IVORY))
	for index: int in whites.size():
		var pitch: int = whites[index] + 1
		if pitch > high or not black(pitch):
			continue
		var key: Rect2 = Rect2(
			rect.position + Vector2((index + 0.66) * wide, 0.0),
			Vector2(wide * 0.68, rect.size.y * 0.6)
		)
		var colour: Color = lit.get(pitch, EBONY)
		on.draw_rect(key, colour.darkened(0.12) if lit.has(pitch) else colour)


## The C at or under a pitch.
static func c_under(pitch: int) -> int:
	return pitch - posmod(pitch, SongKey.NOTES_PER_OCTAVE)


static func black(pitch: int) -> bool:
	return posmod(pitch, SongKey.NOTES_PER_OCTAVE) in [1, 3, 6, 8, 10]
