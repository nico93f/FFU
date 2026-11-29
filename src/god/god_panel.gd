class_name GodPanel
extends Control
## The god mode panel, drawn over the game at the right-hand side while the
## party goes on beside it: the pages of `GodBook` as tabs, the chosen page's
## sections and entries as rows (a switch, a button, a slider, a choice),
## what the chosen one is in a line under them, and the pinned entries at its
## foot. It is built from the book and knows nothing of what the entries do.
## It is as high as its page needs (never fewer than `ROWS_LEAST` rows, never
## more than the screen has room for: a long page scrolls).
##
## The pointer: a click on a row flips its switch or presses its button, a
## press on a slider's track drags it, the arrows of a choice step it, the
## HOLD pad of a switch that can be held holds it while the button is down,
## the wheel scrolls, a right click puts a row back to its default, a click on
## a section's heading folds it. The keys (`key`, given them by `GodMode`):
## up and down choose, left and right change (Shift: ten steps), Enter
## presses, Backspace is back to default (on a heading: its whole section),
## comma and full stop (or Page Up and Down) turn the page, slash finds by
## name across every page (type, Enter to go to what was found, Esc to give
## up).
##
## For `tools/shot.sh` and tests it answers to ids (`capture_point`):
## `god/ID` is the control of the entry with that id (its page is turned to,
## its section unfolded and the row scrolled into sight first), `god/ID:hold`
## its HOLD pad, `god/ID:less` and `god/ID:more` a choice's arrows,
## `god/ID:at:0.75` the point three quarters along a slider, `god/ID:row` its
## label, `god/tab:GLITCH` a tab, `god/head:Gravity` a section's heading.
##
## It is drawn by `GodPainter` (with `GodLook` and `Gear`). Closed it is
## hidden and does not process: it costs nothing.

const NAME: String = "god"
const CAPTURE_GROUP: StringName = &"capture_targets"
## How wide it is, the room kept from the screen's edges, and the room left
## under it (the frame rate is there).
const WIDE: float = 408.0
const MARGIN: float = 14.0
const BELOW: float = 58.0
const PAD: float = 12.0
## How high its parts are: the title, the tabs, a row, the line about the
## chosen entry, the pinned entries, the keys.
const HEAD: float = 44.0
const TABS: float = 30.0
const ROW: float = 28.0
const ABOUT: float = 40.0
const PINS: float = 34.0
const KEYS: float = 34.0
const FOOT: float = ABOUT + PINS + KEYS
## The fewest rows it shows, however short the page (a shorter page leaves
## the party more of the screen), and how fast it grows and shrinks.
const ROWS_LEAST: int = 8
const GROW: float = 18.0
## How fast it slides in (of the way, a second), how long a press glows,
## how fast a switch's knob moves, how long a refused press shakes its row,
## and how long after the last step of the keys a change counts as over.
const APPEAR: float = 11.0
const FLASH: float = 0.4
const KNOB_SPEED: float = 16.0
const SHAKE: float = 0.3
const SETTLE_AFTER: float = 0.35
const WHEEL_ROWS: int = 3
## How often what is changed from its default is counted, in seconds.
const TALLY_EVERY: float = 0.3
## The keys the panel takes while it is up (`key`).
const OURS: Array[Key] = [
	KEY_UP,
	KEY_DOWN,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_BACKSPACE,
	KEY_DELETE,
	KEY_PAGEUP,
	KEY_PAGEDOWN,
	KEY_COMMA,
	KEY_PERIOD,
	KEY_HOME,
	KEY_END,
	KEY_SLASH,
]

var book: GodBook
## Whether it is up.
var showing: bool = false
## The room left under it: more where something else stands in that corner
## (the tuner's line, with `--tune`).
var below: float = BELOW
## Which page it shows, which row is chosen, and what is being looked for
## (and whether the keys are typing it).
var page: int = 0
var chosen: int = -1
var finding: String = ""
var typing: bool = false
## For whoever draws it. The rows of the page (or of what was found), and
## the first of them in sight.
var rows: Array[Row] = []
var scroll: int = 0
## 0 away to 1 there, and seconds it has been up.
var there: float = 0.0
var clock: float = 0.0
## How many entries are not their defaults: in all, on each page, and in
## each section of this page (with how many entries it has): `_tally`.
var tally_all: int = 0
var tally_pages: PackedInt32Array = PackedInt32Array()
var tally_sections: Dictionary[String, Vector2i] = {}
## For measuring: the microseconds its script has taken (its frames and its
## drawing), and how many times it was drawn. Whoever measures sets them to 0.
var spent_usec: int = 0
var draws: int = 0
## The slider being dragged, or null.
var dragging: GodEntry = null
## By entry id: the glow of a press (1 falling to 0; a choice's is below 0
## for its left arrow), and where a switch's knob is.
var flash: Dictionary[StringName, float] = {}
var knobs: Dictionary[StringName, float] = {}
## Seconds left of the shake of a refused press.
var refused: float = 0.0

var _stale: bool = true
var _held: GodEntry = null
var _why: String = ""
## An entry changed by the keys, to be settled once they are still.
var _unsettled: GodEntry = null
var _settle_in: float = 0.0
## How high the panel is now (it grows and shrinks to its page).
var _high: float = 0.0
## What it showed when it was last drawn (a hash), and when it next counts
## what is changed.
var _seen: int = 0
var _tallied: int = 0
var _tally_in: float = 0.0
var _pulse: Pulse = Pulse.new()


## A row of the list: an entry, or a section's heading.
class Row:
	extends RefCounted
	var entry: GodEntry = null
	var heading: String = ""
	## A heading of what was found, which cannot be folded.
	var fixed: bool = false


## The mark beside the title: a dot in a ring that beats with the kick. The
## one part of the panel that is drawn again every frame.
class Pulse:
	extends Control
	var beat: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(GodPanel.PAD + 10.0, GodPanel.HEAD / 2.0 + 1.0)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 4.0, GodLook.ACCENT)
		draw_arc(
			Vector2.ZERO,
			7.0 + beat * 4.0,
			0.0,
			TAU,
			24,
			Color(GodLook.ACCENT, 0.35 + 0.5 * beat),
			1.5,
			true
		)


func _init(of: GodBook) -> void:
	book = of
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -(WIDE + MARGIN)
	offset_right = -MARGIN
	offset_top = MARGIN
	offset_bottom = MARGIN + HEAD + TABS + FOOT + 8.0 + ROWS_LEAST * ROW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group(CAPTURE_GROUP)
	add_child(_pulse)


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	# By the clock on the wall: the world's speed is one of its sliders.
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	there = move_toward(there, 1.0 if showing else 0.0, real * APPEAR)
	visible = there > 0.0
	if not visible:
		set_process(false)
		return
	_work(real)
	spent_usec += Time.get_ticks_usec() - began


## A frame of it while it is up: its little motions, what is settled, how
## high it is, and whether it is to be drawn again.
func _work(real: float) -> void:
	clock += real
	_pulse.beat = lerpf(_pulse.beat, Music.level(&"kick"), 1.0 - exp(-18.0 * real))
	_pulse.queue_redraw()
	# Whatever moves by itself has it drawn again every frame; otherwise it
	# is drawn again only when what it shows has changed (`_state`).
	var moving: bool = there < 1.0 or refused > 0.0 or not flash.is_empty() or typing
	refused = maxf(refused - real, 0.0)
	for id: StringName in flash.keys():
		flash[id] = move_toward(flash[id], 0.0, real / FLASH)
		if flash[id] == 0.0:
			flash.erase(id)
	if _unsettled != null and dragging == null:
		_settle_in -= real
		if _settle_in <= 0.0:
			_unsettled.settle()
			_unsettled = null
			_stale = true
	_refresh()
	_tally_in -= real
	if _tally_in <= 0.0:
		_tally()
	var state: Array = [chosen, scroll, page, finding, size.y, tally_all, dragging != null]
	for index: int in range(scroll, mini(scroll + fits(), rows.size())):
		var entry: GodEntry = rows[index].entry
		if entry == null:
			continue
		state.append(entry.now())
		state.append(entry.text())
		state.append(entry.blocked())
		state.append(entry.is_held())
		if entry.kind == GodEntry.Kind.SWITCH:
			var goal: float = 1.0 if entry.now() else 0.0
			var at: float = knobs.get(entry.id, goal)
			at = lerpf(at, goal, 1.0 - exp(-KNOB_SPEED * real))
			knobs[entry.id] = goal if absf(at - goal) < 0.01 else at
			moving = moving or at != goal
	var high: float = _high
	_fit(real)
	modulate.a = 1.0 - pow(1.0 - there, 3.0)
	var seen: int = state.hash()
	if moving or seen != _seen or high != _high:
		_seen = seen
		queue_redraw()


func _draw() -> void:
	var began: int = Time.get_ticks_usec()
	_refresh()
	GodPainter.paint(self)
	spent_usec += Time.get_ticks_usec() - began
	draws += 1


## How much is changed from its default, counted a few times a second (it
## asks every entry of the book): on every page, on each, and in each
## section of this one, with how many entries the section has.
func _tally() -> void:
	_tally_in = TALLY_EVERY
	tally_pages.resize(book.pages.size())
	tally_all = 0
	for index: int in book.pages.size():
		tally_pages[index] = book.changed(book.pages[index])
		tally_all += tally_pages[index]
	tally_sections.clear()
	if page >= book.pages.size() or not finding.is_empty():
		return
	for entry: GodEntry in book.pages[page].entries:
		var count: Vector2i = tally_sections.get(entry.section, Vector2i.ZERO)
		count.x += 1
		count.y += 1 if entry.is_changed() else 0
		tally_sections[entry.section] = count
	# Drawn again if the count is another.
	var tallied: int = [tally_pages, tally_sections].hash()
	if tallied != _tallied:
		_tallied = tallied
		queue_redraw()


# --- what `GodMode` asks ---


func open(on_page: String = "") -> void:
	if not on_page.is_empty():
		show_page(on_page)
	_stale = true
	showing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh()
	_fit(1.0)
	set_process(true)


func close() -> void:
	if not showing:
		return
	_let_go()
	if _unsettled != null:
		_unsettled.settle()
		_unsettled = null
	showing = false
	typing = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Turn to a page by its name, or by how many pages on from this one.
func show_page(called: String, by: int = 0) -> void:
	var count: int = book.pages.size()
	if count == 0:
		return
	var index: int = posmod(page + by, count)
	for at: int in count:
		if not called.is_empty() and book.pages[at].name.to_lower() == called.to_lower():
			index = at
	if index != page:
		page = index
		chosen = -1
		scroll = 0
	finding = ""
	typing = false
	_stale = true


func page_name() -> String:
	return book.pages[page].name if page < book.pages.size() else ""


## The entry the keys and the pointer are on, or null (a heading).
func chosen_entry() -> GodEntry:
	_refresh()
	return rows[chosen].entry if chosen >= 0 and chosen < rows.size() else null


## Put the keys on an entry: its page turned to, its section unfolded, its
## row in sight. Whether it is there.
func choose(entry: GodEntry) -> bool:
	if entry == null or entry.pinned:
		return entry != null
	finding = ""
	typing = false
	show_page(entry.page)
	book.pages[page].folded[entry.section] = false
	_stale = true
	_refresh()
	for index: int in rows.size():
		if rows[index].entry == entry:
			chosen = index
			_keep_in_sight()
			return true
	return false


## A key that went down or came up while the panel is up. Whether the panel
## took it (otherwise the game gets it: the player walks on WASD, the hands,
## the sandbox's keys and the laptop's effects go on working).
func key(event: InputEventKey) -> bool:
	var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if typing:
		if event.pressed:
			_type(event, code)
		return true
	if code == KEY_ESCAPE and not finding.is_empty():
		if event.pressed:
			finding = ""
			_stale = true
		return true
	if not OURS.has(code):
		return false
	if not event.pressed:
		return true
	_refresh()
	match code:
		KEY_UP:
			_move(-1)
		KEY_DOWN:
			_move(1)
		KEY_HOME:
			_move(-rows.size())
		KEY_END:
			_move(rows.size())
		KEY_LEFT:
			_nudge(-1, event.shift_pressed)
		KEY_RIGHT:
			_nudge(1, event.shift_pressed)
		KEY_SLASH:
			typing = true
			finding = ""
			_stale = true
	if event.echo:
		return true
	match code:
		KEY_PAGEUP, KEY_COMMA:
			show_page("", -1)
		KEY_PAGEDOWN, KEY_PERIOD:
			show_page("", 1)
		KEY_ENTER, KEY_KP_ENTER:
			_enter()
		KEY_BACKSPACE, KEY_DELETE:
			_back_to_default(chosen)
	return true


## Where on the screen something of the panel is, for `tools/shot.sh`
## (`god/ID`: see the top of this file), or `Vector2.INF`.
func capture_point(id: String) -> Vector2:
	if not showing or not id.begins_with(NAME + "/"):
		return Vector2.INF
	var what: String = id.trim_prefix(NAME + "/")
	# Its page turned to and the panel as high as that page needs, at once:
	# the click comes in this frame.
	point_of(what)
	_high = 0.0
	_fit(1.0)
	var at: Vector2 = point_of(what)
	return get_global_transform() * at if at != Vector2.INF else Vector2.INF


## The same in the panel's own space, by what follows `god/`.
func point_of(what: String) -> Vector2:
	var found: Rect2 = Rect2()
	if what.begins_with("tab:"):
		var called: String = what.trim_prefix("tab:").to_lower()
		for index: int in book.pages.size():
			if book.pages[index].name.to_lower() == called:
				finding = ""
				found = tab_rect(index)
	elif what.begins_with("head:"):
		_refresh()
		for index: int in rows.size():
			if rows[index].entry == null and rows[index].heading == what.trim_prefix("head:"):
				chosen = index
				_keep_in_sight()
				found = row_rect(index)
	else:
		var pieces: PackedStringArray = what.split(":")
		var entry: GodEntry = book.find(StringName(pieces[0]))
		if entry != null and entry.pinned:
			found = pin_rect(book.pinned().find(entry))
		elif entry != null and choose(entry):
			var along: float = pieces[2].to_float() if pieces.size() > 2 else 0.5
			found = _part_rect(entry, pieces[1] if pieces.size() > 1 else "", along)
	return found.get_center() if found.has_area() else Vector2.INF


# --- where everything is, in the panel's own space ---


## How many rows are in sight: as many as the page has, between the fewest
## the panel shows and the most the screen has room for.
func fits() -> int:
	var room: float = get_parent_area_size().y - MARGIN - below - (HEAD + TABS + FOOT + 8.0)
	return clampi(rows.size(), ROWS_LEAST, maxi(floori(room / ROW), ROWS_LEAST))


func list_rect() -> Rect2:
	return Rect2(0.0, HEAD + TABS + 4.0, WIDE, fits() * ROW)


## A row's place, or an empty rectangle while it is out of sight.
func row_rect(index: int) -> Rect2:
	if index < scroll or index >= scroll + fits() or index >= rows.size():
		return Rect2()
	return Rect2(6.0, list_rect().position.y + (index - scroll) * ROW, WIDE - 12.0, ROW)


func tab_rect(index: int) -> Rect2:
	var each: float = (WIDE - PAD * 2.0) / maxi(book.pages.size(), 1)
	return Rect2(PAD + index * each, HEAD, each - 4.0, 22.0)


func pin_rect(index: int) -> Rect2:
	var count: int = maxi(book.pinned().size(), 1)
	var each: float = (WIDE - PAD * 2.0 - 8.0 * (count - 1)) / count
	return Rect2(PAD + index * (each + 8.0), size.y - KEYS - PINS + 2.0, each, PINS - 8.0)


## Whether a heading's section is folded away.
func is_folded(row: Row) -> bool:
	return not row.fixed and book.pages[page].folded.get(row.heading, false)


## Why the last press was refused, while its row still shakes.
func why_refused() -> String:
	return _why if refused > 0.0 else ""


## A part of the chosen row, as a small rectangle round the point to press.
func _part_rect(entry: GodEntry, part: String, along: float) -> Rect2:
	var row: Rect2 = row_rect(chosen)
	var point: Vector2 = GodLook.control_rect(entry, row).get_center()
	match part:
		"hold":
			point = GodLook.hold_rect(row).get_center()
		"less":
			point = GodLook.choice_rect(row).position + Vector2.ONE * GodLook.CHOICE.y / 2.0
		"more":
			point = GodLook.choice_rect(row).end - Vector2.ONE * GodLook.CHOICE.y / 2.0
		"row":
			point = Vector2(row.position.x + 40.0, row.get_center().y)
		"at":
			var track: Rect2 = GodLook.track_rect(row)
			point = Vector2(track.position.x + track.size.x * along, track.get_center().y)
	return Rect2(point - Vector2.ONE, Vector2.ONE * 2.0)


func _row_at(at: Vector2) -> int:
	var list: Rect2 = list_rect()
	if not list.has_point(at):
		return -1
	var index: int = scroll + floori((at.y - list.position.y) / ROW)
	return index if index >= 0 and index < rows.size() else -1


## As high as the rows in sight need, growing and shrinking in a moment.
func _fit(real: float) -> void:
	var wanted: float = HEAD + TABS + FOOT + 8.0 + fits() * ROW
	_high = lerpf(_high, wanted, 1.0 - exp(-GROW * real)) if _high > 0.0 else wanted
	if absf(_high - wanted) < 0.5:
		_high = wanted
	offset_bottom = MARGIN + _high


# --- the rows ---


## The rows of the page (or of what was found), made again when stale.
func _refresh() -> void:
	if not _stale:
		return
	_stale = false
	_tally_in = 0.0
	queue_redraw()
	rows.clear()
	if page >= book.pages.size():
		return
	if not finding.is_empty():
		var where: String = ""
		for entry: GodEntry in book.search(finding):
			var here: String = "%s  /  %s" % [entry.page, entry.section]
			if here != where:
				where = here
				rows.append(_heading(here, true))
			rows.append(_row(entry))
	else:
		var of_page: GodBook.Page = book.page_called(book.pages[page].name)
		var sections: PackedStringArray = PackedStringArray([""])
		sections.append_array(of_page.sections)
		for section: String in sections:
			var entries: Array[GodEntry] = book.entries_in(of_page, section)
			if entries.is_empty():
				continue
			if not section.is_empty():
				rows.append(_heading(section, false))
				if of_page.folded.get(section, false):
					continue
			for entry: GodEntry in entries:
				rows.append(_row(entry))
	if chosen < 0:
		# A page just turned to: the keys start on its first entry.
		chosen = 0
		for index: int in rows.size():
			if rows[index].entry != null:
				chosen = index
				break
	chosen = clampi(chosen, 0, maxi(rows.size() - 1, 0))
	_keep_in_sight()


static func _row(entry: GodEntry) -> Row:
	var row: Row = Row.new()
	row.entry = entry
	return row


static func _heading(called: String, fixed: bool) -> Row:
	var row: Row = Row.new()
	row.heading = called
	row.fixed = fixed
	return row


func _keep_in_sight() -> void:
	var room: int = fits()
	if chosen < scroll:
		scroll = chosen
	elif chosen >= scroll + room:
		scroll = chosen - room + 1
	# A heading just over the first row in sight stays with it.
	if scroll > 0 and rows[scroll - 1].entry == null and chosen - (scroll - 1) < room:
		scroll -= 1
	scroll = clampi(scroll, 0, maxi(rows.size() - room, 0))


func _move(by: int) -> void:
	if rows.is_empty():
		return
	var to: int = chosen + by
	# One step past an end goes round; a jump stops at it.
	if absi(by) == 1:
		to = posmod(to, rows.size())
	chosen = clampi(to, 0, rows.size() - 1)
	_keep_in_sight()


func _nudge(direction: int, big: bool) -> void:
	var row: Row = rows[chosen] if chosen < rows.size() else null
	if row == null:
		return
	if row.entry == null:
		_fold(row, direction < 0)
		return
	var entry: GodEntry = row.entry
	if entry.kind == GodEntry.Kind.BUTTON or entry.kind == GodEntry.Kind.INFO:
		return
	if not entry.nudge(direction, big):
		_refuse(entry)
		return
	flash[entry.id] = float(direction)
	_tally_in = 0.0
	_settle_later(entry)


func _enter() -> void:
	var row: Row = rows[chosen] if chosen < rows.size() else null
	if row == null:
		return
	if row.entry == null:
		_fold(row, not is_folded(row))
	elif row.entry.kind != GodEntry.Kind.SLIDER:
		_press(row.entry)


## Pressed, by the pointer or Enter: done at once, and settled at once (a
## choice stepped through is settled when the steps are over).
func _press(entry: GodEntry) -> void:
	if not entry.press():
		_refuse(entry)
		return
	flash[entry.id] = 1.0
	if entry.kind == GodEntry.Kind.CHOICE:
		_settle_later(entry)
	else:
		entry.settle()
	_stale = true


func _refuse(entry: GodEntry) -> void:
	refused = SHAKE
	_why = entry.blocked()


func _settle_later(entry: GodEntry) -> void:
	if _unsettled != null and _unsettled != entry:
		_unsettled.settle()
	_unsettled = entry
	_settle_in = SETTLE_AFTER


## Back to default: an entry, or every entry of a section on its heading.
func _back_to_default(index: int) -> void:
	if index < 0 or index >= rows.size():
		return
	var row: Row = rows[index]
	var entries: Array[GodEntry] = []
	if row.entry != null:
		entries.append(row.entry)
	elif not row.fixed:
		entries = book.entries_in(book.pages[page], row.heading)
	for entry: GodEntry in entries:
		if entry.reset():
			flash[entry.id] = 1.0
	for entry: GodEntry in entries:
		entry.settle()
	_stale = true


func _fold(row: Row, away: bool) -> void:
	if row.fixed:
		return
	book.pages[page].folded[row.heading] = away
	_stale = true


## A key while the keys type what to find.
func _type(event: InputEventKey, code: Key) -> void:
	match code:
		KEY_ESCAPE:
			finding = ""
			typing = false
		KEY_ENTER, KEY_KP_ENTER, KEY_DOWN:
			typing = false
		KEY_BACKSPACE:
			finding = finding.substr(0, finding.length() - 1)
		_:
			var letter: String = char(event.unicode) if event.unicode >= 32 else ""
			# A key sent by a tool or a test has no letter of its own.
			if letter.is_empty():
				if (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9):
					letter = OS.get_keycode_string(code).to_lower()
				elif code == KEY_SPACE:
					letter = " "
				elif code == KEY_MINUS:
					letter = "_"
			if not letter.is_empty() and finding.length() < 24:
				finding += letter
	chosen = -1
	scroll = 0
	_stale = true


# --- the pointer ---


func _gui_input(event: InputEvent) -> void:
	if not showing:
		return
	accept_event()
	_refresh()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if dragging != null:
			_drag_to(motion.position.x)
			return
		var over: int = _row_at(motion.position)
		if over >= 0 and _held == null:
			chosen = over
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if button.pressed:
				_scroll_by(-WHEEL_ROWS)
		MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				_scroll_by(WHEEL_ROWS)
		MOUSE_BUTTON_RIGHT:
			if button.pressed:
				_back_to_default(_row_at(button.position))
		MOUSE_BUTTON_LEFT:
			if button.pressed:
				_press_at(button.position)
			else:
				_let_go()


func _scroll_by(by: int) -> void:
	scroll = clampi(scroll + by, 0, maxi(rows.size() - fits(), 0))
	chosen = clampi(chosen, scroll, scroll + fits() - 1)
	chosen = clampi(chosen, 0, maxi(rows.size() - 1, 0))


func _press_at(at: Vector2) -> void:
	if finding.is_empty() and not typing:
		for index: int in book.pages.size():
			if tab_rect(index).has_point(at):
				show_page(book.pages[index].name)
				return
	var pins: Array[GodEntry] = book.pinned()
	for index: int in pins.size():
		if pin_rect(index).has_point(at):
			_press(pins[index])
			return
	var over: int = _row_at(at)
	if over < 0:
		return
	chosen = over
	typing = false
	if rows[over].entry == null:
		_fold(rows[over], not is_folded(rows[over]))
		return
	var entry: GodEntry = rows[over].entry
	if not entry.blocked().is_empty():
		_refuse(entry)
		return
	var rect: Rect2 = row_rect(over)
	match entry.kind:
		GodEntry.Kind.BUTTON:
			_press(entry)
		GodEntry.Kind.SWITCH:
			if entry.can_hold() and GodLook.hold_rect(rect).grow(3.0).has_point(at):
				_held = entry
				entry.hold(true)
			else:
				_press(entry)
		GodEntry.Kind.SLIDER:
			if GodLook.track_rect(rect).grow_individual(10.0, 0.0, 10.0, 0.0).has_point(at):
				dragging = entry
				_drag_to(at.x)
		GodEntry.Kind.CHOICE:
			var back: bool = at.x < GodLook.choice_rect(rect).position.x + GodLook.CHOICE.y + 8.0
			entry.nudge(-1 if back else 1)
			flash[entry.id] = -1.0 if back else 1.0
			_settle_later(entry)


func _drag_to(x: float) -> void:
	var track: Rect2 = GodLook.track_rect(row_rect(chosen))
	var along: float = clampf((x - track.position.x) / track.size.x, 0.0, 1.0)
	dragging.set_to(lerpf(dragging.lowest, dragging.highest, along))


## The button came up: a slider that was dragged is settled, an entry that
## was held is let go of.
func _let_go() -> void:
	if dragging != null:
		dragging.settle()
		dragging = null
		_stale = true
	if _held != null:
		_held.hold(false)
		_held = null
