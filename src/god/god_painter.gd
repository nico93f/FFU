class_name GodPainter
extends Object
## Draws the god mode panel (`GodPanel`, in its `_draw`): the plate, the
## title with a ring that beats with the kick, the tabs (or what is being
## looked for, in their place), the rows in sight, the bar that says how far
## the list is scrolled, and the foot (what the chosen entry is, the pinned
## entries, the keys). The panel says what is where and what state it is in;
## `GodLook` draws each control.

const KEYS_HELP: PackedStringArray = [
	"UP DOWN  choose     LEFT RIGHT  change     ENTER  press     <  >  page",
	"BACKSPACE  default     /  find     WASD  walk     RIGHT DRAG  look",
]
const FOLD_HELP: String = "ENTER folds it away and brings it back. BACKSPACE: all of it to default."
## How far it slides in from, in pixels.
const SLIDE: float = 46.0


static func paint(panel: GodPanel) -> void:
	var ease_in: float = 1.0 - pow(1.0 - panel.there, 3.0)
	panel.draw_set_transform(Vector2((1.0 - ease_in) * SLIDE, 0.0))
	var plate: Rect2 = Rect2(Vector2.ZERO, panel.size)
	Gear.fill(panel, plate.grow(2.0).grow_individual(0.0, -4.0, 0.0, 4.0), GodLook.SHADOW, 16)
	Gear.fill(panel, plate, GodLook.PLATE, GodLook.RADIUS)
	Gear.outline(panel, plate, Color(GodLook.ACCENT, 0.2 + 0.25 * panel.beat), GodLook.RADIUS, 1)
	_head(panel)
	if panel.typing or not panel.finding.is_empty():
		_finding(panel)
	else:
		_tabs(panel)
	var fits: int = panel.fits()
	var count: int = panel.rows.size()
	for index: int in range(panel.scroll, mini(panel.scroll + fits, count)):
		var rect: Rect2 = panel.row_rect(index)
		if panel.rows[index].entry == null:
			_heading(panel, panel.rows[index], rect, index == panel.chosen)
		else:
			_row(panel, panel.rows[index].entry, rect, index == panel.chosen)
	if count > fits:
		var list: Rect2 = panel.list_rect()
		var long: float = list.size.y * fits / count
		var top: float = list.position.y + (list.size.y - long) * panel.scroll / (count - fits)
		Gear.fill(panel, Rect2(GodPanel.WIDE - 5.0, top, 3.0, long), GodLook.FAINT, 2)
	_foot(panel)


## The title, a ring that beats with the kick, how much is changed and the
## key that closes it.
static func _head(panel: GodPanel) -> void:
	var high: float = GodPanel.HEAD + 2.0
	var middle: Vector2 = Vector2(GodPanel.PAD + 10.0, high / 2.0)
	panel.draw_circle(middle, 4.0, GodLook.ACCENT)
	panel.draw_arc(
		middle,
		7.0 + panel.beat * 4.0,
		0.0,
		TAU,
		24,
		Color(GodLook.ACCENT, 0.35 + 0.5 * panel.beat),
		1.5,
		true
	)
	Gear.text(
		panel,
		Rect2(GodPanel.PAD + 26.0, 0.0, 170.0, high),
		"GOD MODE",
		GodLook.TITLE_SIZE,
		GodLook.ACCENT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var right: float = GodPanel.WIDE - GodPanel.PAD
	Gear.text(
		panel,
		Rect2(right - 40.0, 0.0, 40.0, high),
		"close",
		GodLook.SMALL_SIZE,
		GodLook.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	right -= GodLook.width("close", GodLook.SMALL_SIZE) + 6.0
	var key: String = GodEntry.key_of(Controls.GOD_MODE)
	right -= GodLook.chip(panel, Vector2(right, high / 2.0), key, 1.0) + 12.0
	var changed: int = panel.book.changed()
	if changed > 0:
		Gear.text(
			panel,
			Rect2(right - 110.0, 0.0, 110.0, high),
			"%d changed" % changed,
			GodLook.SMALL_SIZE,
			GodLook.CHANGED,
			HORIZONTAL_ALIGNMENT_RIGHT
		)


static func _tabs(panel: GodPanel) -> void:
	for index: int in panel.book.pages.size():
		var rect: Rect2 = panel.tab_rect(index)
		var one: GodBook.Page = panel.book.pages[index]
		if index == panel.page:
			Gear.fill(panel, rect, GodLook.ACCENT, 6)
			Gear.text(panel, rect, one.name, GodLook.SMALL_SIZE + 1, GodLook.DARK_TEXT)
		else:
			Gear.fill(panel, rect, Color(1.0, 1.0, 1.0, 0.06), 6)
			Gear.text(panel, rect, one.name, GodLook.SMALL_SIZE + 1, Color(1.0, 1.0, 1.0, 0.72))
		if panel.book.changed(one) > 0:
			panel.draw_circle(rect.position + Vector2(rect.size.x - 5.0, 5.0), 2.5, GodLook.CHANGED)


## In place of the tabs while something is looked for: what was typed.
static func _finding(panel: GodPanel) -> void:
	var box: Rect2 = Rect2(GodPanel.PAD, GodPanel.HEAD, GodPanel.WIDE - GodPanel.PAD * 2.0, 22.0)
	Gear.fill(panel, box, Color(1.0, 1.0, 1.0, 0.08), 6)
	Gear.outline(panel, box, Color(GodLook.ACCENT, 0.6 if panel.typing else 0.25), 6, 1)
	var caret: String = "_" if panel.typing and fmod(panel.clock, 0.8) < 0.5 else ""
	Gear.text(
		panel,
		box.grow_individual(-10.0, 0.0, -100.0, 0.0),
		"FIND  %s%s" % [panel.finding, caret],
		GodLook.VALUE_SIZE,
		GodLook.TEXT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	Gear.text(
		panel,
		box.grow_individual(-10.0, 0.0, -10.0, 0.0),
		"ESC  give up",
		GodLook.SMALL_SIZE,
		GodLook.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


static func _heading(panel: GodPanel, row: GodPanel.Row, rect: Rect2, chosen: bool) -> void:
	if chosen:
		Gear.fill(panel, rect.grow_individual(0.0, -2.0, 0.0, -2.0), GodLook.CHOSEN, 6)
	var folded: bool = panel.is_folded(row)
	var mark: String = "" if row.fixed else ("+  " if folded else "-  ")
	var words: Rect2 = Rect2(rect.position.x + 8.0, rect.position.y + 5.0, 250.0, rect.size.y - 5.0)
	Gear.text(
		panel,
		words,
		mark + row.heading.capitalize().to_upper(),
		GodLook.SMALL_SIZE,
		GodLook.DIM if row.fixed else GodLook.CHANGED.lerp(GodLook.TEXT, 0.35),
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var line: float = rect.end.y - 3.0
	panel.draw_line(
		Vector2(rect.position.x + 8.0, line), Vector2(rect.end.x - 8.0, line), GodLook.LINE
	)
	if row.fixed:
		return
	var entries: Array[GodEntry] = panel.book.entries_in(panel.book.pages[panel.page], row.heading)
	var changed: int = 0
	for entry: GodEntry in entries:
		if entry.is_changed():
			changed += 1
	var said: String = "%d" % entries.size() if folded else ""
	if changed > 0:
		said = "%d changed" % changed
	Gear.text(
		panel,
		Rect2(rect.end.x - 128.0, rect.position.y + 5.0, 120.0, rect.size.y - 5.0),
		said,
		GodLook.SMALL_SIZE,
		GodLook.CHANGED if changed > 0 else GodLook.FAINT,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


static func _row(panel: GodPanel, entry: GodEntry, rect: Rect2, chosen: bool) -> void:
	var alpha: float = 1.0 if entry.blocked().is_empty() else GodLook.BLOCKED
	if chosen:
		Gear.fill(panel, rect.grow_individual(0.0, -1.0, 0.0, -1.0), GodLook.CHOSEN, 6)
		var bar: Rect2 = Rect2(rect.position.x, rect.position.y + 6.0, 3.0, rect.size.y - 12.0)
		Gear.fill(panel, bar, GodLook.ACCENT, 1)
		if panel.refused > 0.0:
			rect.position.x += sin(panel.refused * 60.0) * 4.0 * panel.refused / GodPanel.SHAKE
	if entry.is_changed():
		panel.draw_circle(Vector2(rect.position.x + 9.0, rect.get_center().y), 2.5, GodLook.CHANGED)
	# The control at the right, what it says beside it, the key, the name.
	var said: String = entry.text()
	var left: float = _control(panel, entry, rect, alpha)
	if entry.kind == GodEntry.Kind.CHOICE:
		said = ""
	elif entry.kind == GodEntry.Kind.SWITCH and (said == "ON" or said == "OFF"):
		said = ""
	if not said.is_empty():
		var wide: float = GodLook.NUMBER
		if entry.kind != GodEntry.Kind.SLIDER:
			wide = minf(170.0, GodLook.width(said, GodLook.VALUE_SIZE) + 4.0)
		Gear.text(
			panel,
			Rect2(left - 8.0 - wide, rect.position.y, wide, rect.size.y),
			said,
			GodLook.VALUE_SIZE,
			Color(1.0, 1.0, 1.0, 0.8 * alpha),
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		left -= 8.0 + wide
	left -= 8.0
	left -= GodLook.chip(panel, Vector2(left, rect.get_center().y), entry.key, alpha)
	var from: float = rect.position.x + (32.0 if entry.indented else 18.0)
	Gear.text(
		panel,
		Rect2(from, rect.position.y, maxf(left - from - 6.0, 20.0), rect.size.y),
		entry.label,
		GodLook.LABEL_SIZE - (1 if entry.indented else 0),
		Color(GodLook.TEXT, (0.72 if entry.indented else GodLook.TEXT.a) * alpha),
		HORIZONTAL_ALIGNMENT_LEFT
	)


## An entry's control, at the right of its row: returns how far left it
## reaches.
static func _control(panel: GodPanel, entry: GodEntry, rect: Rect2, alpha: float) -> float:
	var flash: float = panel.flash.get(entry.id, 0.0)
	match entry.kind:
		GodEntry.Kind.SWITCH:
			var pill: Rect2 = GodLook.pill_rect(rect)
			var on: float = 1.0 if entry.now() else 0.0
			GodLook.switch(panel, pill, panel.knobs.get(entry.id, on), absf(flash), alpha)
			if not entry.can_hold():
				return pill.position.x
			var pad: Rect2 = GodLook.hold_rect(rect)
			GodLook.button(panel, pad, "HOLD", 1.0 if entry.is_held() else 0.0, alpha)
			return pad.position.x
		GodEntry.Kind.BUTTON:
			var box: Rect2 = GodLook.button_rect(rect)
			GodLook.button(panel, box, entry.verb, flash, alpha)
			return box.position.x
		GodEntry.Kind.SLIDER:
			var track: Rect2 = GodLook.track_rect(rect)
			var home: float = -1.0
			if entry.first != null and entry.highest > entry.lowest:
				home = (float(entry.first) - entry.lowest) / (entry.highest - entry.lowest)
				home = home if home >= 0.0 and home <= 1.0 else -1.0
			var tint: Color = GodLook.CHANGED if entry.is_changed() else GodLook.ACCENT
			var grabbed: float = 1.0 if panel.dragging == entry else 0.0
			GodLook.slider(panel, track, entry.along(), home, grabbed, Color(tint, alpha))
			return track.position.x - 8.0
		GodEntry.Kind.CHOICE:
			var box: Rect2 = GodLook.choice_rect(rect)
			GodLook.choice(panel, box, entry.text(), flash, alpha)
			return box.position.x
	return rect.end.x - GodLook.EDGE


## Under the list: what the chosen entry is (or why it cannot be used), the
## pinned entries, and the keys.
static func _foot(panel: GodPanel) -> void:
	var pad: float = GodPanel.PAD
	var wide: float = GodPanel.WIDE - pad * 2.0
	var top: float = panel.size.y - GodPanel.FOOT
	panel.draw_line(Vector2(pad, top), Vector2(GodPanel.WIDE - pad, top), GodLook.LINE)
	var row: GodPanel.Row = panel.rows[panel.chosen] if panel.chosen < panel.rows.size() else null
	var about: String = ""
	var ink: Color = GodLook.DIM
	if row != null and row.entry != null:
		about = row.entry.about
		var why: String = row.entry.blocked()
		if not why.is_empty():
			about = "Not now: %s." % why
			ink = GodLook.REFUSED if panel.refused > 0.0 else GodLook.CHANGED
	elif row != null and not row.fixed:
		about = panel.book.pages[panel.page].notes.get(row.heading, FOLD_HELP)
	var lines: PackedStringArray = GodLook.wrap(about, GodLook.SMALL_SIZE + 1, wide, 2)
	for line: int in lines.size():
		Gear.text(
			panel,
			Rect2(pad, top + 5.0 + line * 15.0, wide, 15.0),
			lines[line],
			GodLook.SMALL_SIZE + 1,
			ink,
			HORIZONTAL_ALIGNMENT_LEFT
		)
	var pins: Array[GodEntry] = panel.book.pinned()
	for index: int in pins.size():
		var pin: GodEntry = pins[index]
		var word: String = pin.label.to_upper()
		if not pin.key.is_empty():
			word = "%s   %s" % [word, pin.key]
		GodLook.button(panel, panel.pin_rect(index), word, panel.flash.get(pin.id, 0.0), 1.0)
	for line: int in KEYS_HELP.size():
		Gear.text(
			panel,
			Rect2(pad, panel.size.y - GodPanel.KEYS + 1.0 + line * 14.0, wide, 14.0),
			KEYS_HELP[line],
			GodLook.SMALL_SIZE - 1,
			GodLook.FAINT
		)
