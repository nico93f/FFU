class_name GodLook
extends Object
## How the god mode panel's parts are drawn, and where a row's controls are:
## its colours, and a switch, a slider, a choice, a button and a key's chip,
## each drawn by code on whatever CanvasItem is passed in, in the game's flat
## look (`Gear`). `GodPanel` says which rows there are and takes the pointer
## and the keys, `GodPainter` draws the panel with these.

## The plate over the party: dark enough to read on over moving lights, not
## so dark that the party is gone behind it.
const PLATE: Color = Color(0.045, 0.035, 0.085, 0.9)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.3)
const RADIUS: int = 14
const LINE: Color = Color(1.0, 1.0, 1.0, 0.08)
## A row the pointer or the keys are on.
const CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.09)
const TEXT: Color = Color(1.0, 1.0, 1.0, 0.94)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const FAINT: Color = Color(1.0, 1.0, 1.0, 0.34)
## The panel's own colour, a switch that is on, something changed from its
## default, something that cannot be done.
const ACCENT: Color = Color(0.3, 1.0, 0.9)
const ON: Color = Color(0.3, 1.0, 0.5)
const CHANGED: Color = Color(1.0, 0.7, 0.2)
const REFUSED: Color = Color(1.0, 0.4, 0.45)
const OFF: Color = Color(0.2, 0.2, 0.27)
const KNOB: Color = Color(0.96, 0.97, 1.0)
const DARK_TEXT: Color = Color(0.05, 0.04, 0.09)
## Sizes of the lettering.
const TITLE_SIZE: int = 20
const LABEL_SIZE: int = 14
const VALUE_SIZE: int = 13
const SMALL_SIZE: int = 11
## What something that cannot be used now is drawn at.
const BLOCKED: float = 0.38
## A row's controls, from its right-hand edge: the room kept from it, a
## slider's track, a switch's pill and its HOLD pad, a button, a choice, and
## the room for a slider's number.
const EDGE: float = 10.0
const TRACK: float = 104.0
const PILL: Vector2 = Vector2(38.0, 18.0)
const HOLD: Vector2 = Vector2(46.0, 18.0)
const BUTTON: Vector2 = Vector2(76.0, 20.0)
const CHOICE: Vector2 = Vector2(150.0, 20.0)
const NUMBER: float = 62.0

# --- where a row's controls are ---


static func pill_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - PILL.x, row.get_center().y - PILL.y / 2.0), PILL)


static func hold_rect(row: Rect2) -> Rect2:
	var pill: Rect2 = pill_rect(row)
	return Rect2(Vector2(pill.position.x - 8.0 - HOLD.x, pill.position.y), HOLD)


static func button_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - BUTTON.x, row.get_center().y - BUTTON.y / 2.0), BUTTON)


static func track_rect(row: Rect2) -> Rect2:
	return Rect2(row.end.x - EDGE - 4.0 - TRACK, row.position.y, TRACK, row.size.y)


static func choice_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - CHOICE.x, row.get_center().y - CHOICE.y / 2.0), CHOICE)


## The part of a row that a plain click on it is aimed at.
static func control_rect(entry: GodEntry, row: Rect2) -> Rect2:
	match entry.kind:
		GodEntry.Kind.SWITCH:
			return pill_rect(row)
		GodEntry.Kind.BUTTON:
			return button_rect(row)
		GodEntry.Kind.SLIDER:
			return track_rect(row)
		GodEntry.Kind.CHOICE:
			return choice_rect(row)
	return row


# --- how they are drawn ---


## A switch: a pill with a knob that is `along` from off (0) to on (1), and
## a ring that goes out from it for a moment after it was flipped (`flash`,
## 1 falling to 0).
static func switch(on: CanvasItem, pill: Rect2, along: float, flash: float, alpha: float) -> void:
	var part: float = clampf(along, 0.0, 1.0)
	var fill: Color = OFF.lerp(ON, part)
	Gear.fill(on, pill, Color(fill, alpha), int(pill.size.y / 2.0))
	Gear.outline(
		on, pill, Color(1.0, 1.0, 1.0, (0.12 + 0.2 * part) * alpha), int(pill.size.y / 2.0), 1
	)
	var reach: float = pill.size.y / 2.0
	var x: float = lerpf(pill.position.x + reach, pill.end.x - reach, part)
	var middle: Vector2 = Vector2(x, pill.position.y + reach)
	if flash > 0.0:
		var gone: float = 1.0 - flash
		on.draw_arc(
			middle,
			reach + gone * 12.0,
			0.0,
			TAU,
			24,
			Color(ON if part > 0.5 else KNOB, flash * 0.7 * alpha),
			2.0,
			true
		)
	on.draw_circle(middle, reach - 3.0 + 1.5 * flash, Color(KNOB, alpha))


## A slider: a track filled as far as `along` (0 to 1), a knob that grows
## while it is grabbed, and a tick where its default is (`home`, below 0 for
## none).
static func slider(
	on: CanvasItem, track: Rect2, along: float, home: float, grabbed: float, tint: Color
) -> void:
	var line: Rect2 = Rect2(
		track.position.x, track.position.y + track.size.y / 2.0 - 2.0, track.size.x, 4.0
	)
	Gear.fill(on, line, Color(1.0, 1.0, 1.0, 0.13 * tint.a), 2)
	var filled: Rect2 = Rect2(line.position, Vector2(line.size.x * along, line.size.y))
	if filled.size.x > 1.0:
		Gear.fill(on, filled, tint, 2)
	if home >= 0.0:
		var tick: float = line.position.x + line.size.x * home
		on.draw_line(
			Vector2(tick, line.position.y - 3.0),
			Vector2(tick, line.end.y + 3.0),
			Color(1.0, 1.0, 1.0, 0.4 * tint.a),
			1.0
		)
	var middle: Vector2 = Vector2(line.position.x + line.size.x * along, line.get_center().y)
	on.draw_circle(middle, 6.0 + 2.5 * grabbed, Color(KNOB, tint.a))
	if grabbed > 0.0:
		on.draw_arc(middle, 10.0 + 3.0 * grabbed, 0.0, TAU, 24, Color(tint, 0.5 * grabbed), 1.5)


## A choice: the option between two arrows, the arrow just pressed lit
## (`flash`: below 0 the left one, above the right).
static func choice(on: CanvasItem, box: Rect2, option: String, flash: float, alpha: float) -> void:
	Gear.fill(on, box, Color(1.0, 1.0, 1.0, 0.07 * alpha), 6)
	var arrow: float = box.size.y
	var left: Rect2 = Rect2(box.position, Vector2(arrow, arrow))
	var right: Rect2 = Rect2(box.end.x - arrow, box.position.y, arrow, arrow)
	var lit_left: float = clampf(-flash, 0.0, 1.0)
	var lit_right: float = clampf(flash, 0.0, 1.0)
	Gear.arrow(
		on, left, Vector2.LEFT, Color(DIM.lerp(ACCENT, lit_left), (0.6 + 0.4 * lit_left) * alpha)
	)
	Gear.arrow(
		on,
		right,
		Vector2.RIGHT,
		Color(DIM.lerp(ACCENT, lit_right), (0.6 + 0.4 * lit_right) * alpha)
	)
	var words: Rect2 = Rect2(
		box.position.x + arrow, box.position.y, box.size.x - arrow * 2.0, box.size.y
	)
	Gear.text(on, words, option.to_upper(), VALUE_SIZE, Color(TEXT, TEXT.a * alpha))


## A button: its word on a plate that lights up as it is pressed (`flash`).
static func button(on: CanvasItem, box: Rect2, word: String, flash: float, alpha: float) -> void:
	var lit: float = clampf(flash, 0.0, 1.0)
	Gear.fill(on, box, Color(Gear.BUTTON.lerp(ACCENT, lit), alpha), 6)
	Gear.outline(on, box, Color(ACCENT, (0.35 + 0.5 * lit) * alpha), 6, 1)
	var ink: Color = DARK_TEXT if lit > 0.5 else TEXT
	Gear.text(
		on, box.grow_individual(-4.0, 0.0, -4.0, 0.0), word, SMALL_SIZE + 1, Color(ink, alpha)
	)


## A key, as a small chip whose right edge is at `right`: returns how wide
## it was.
static func chip(on: CanvasItem, right: Vector2, key: String, alpha: float) -> float:
	if key.is_empty():
		return 0.0
	var wide: float = width(key, SMALL_SIZE) + 10.0
	var box: Rect2 = Rect2(right.x - wide, right.y - 9.0, wide, 18.0)
	Gear.outline(on, box, Color(1.0, 1.0, 1.0, 0.24 * alpha), 4, 1)
	Gear.text(on, box, key, SMALL_SIZE, Color(1.0, 1.0, 1.0, 0.66 * alpha))
	return wide


static func width(text: String, size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## Words put into rows no wider than `wide`, no more than `most` of them
## (the last cut short with dots).
static func wrap(text: String, size: int, wide: float, most: int) -> PackedStringArray:
	var rows: PackedStringArray = PackedStringArray()
	var row: String = ""
	for word: String in text.split(" ", false):
		var longer: String = word if row.is_empty() else "%s %s" % [row, word]
		if width(longer, size) <= wide or row.is_empty():
			row = longer
			continue
		rows.append(row)
		row = word
	if not row.is_empty():
		rows.append(row)
	if rows.size() > most:
		rows.resize(most)
		rows[most - 1] = rows[most - 1] + "..."
	return rows
