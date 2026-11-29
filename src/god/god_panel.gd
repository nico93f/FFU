class_name GodPanel
extends Control
## The god mode panel, drawn over the game at the right-hand side while the
## party goes on beside it: the pages of `GodBook` as tabs, the chosen page's
## sections and entries as rows (a switch, a button, a slider, a choice),
## what the chosen one is in a line under them, and the pinned entries at its
## foot. It is built from the book and knows nothing of what the entries do.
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
## Everything is drawn in `_draw` (`GodLook`, `Gear`). Closed it is hidden and
## does not process: it costs nothing.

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
const KEYS: float = 22.0
## A row's controls, from its right-hand edge.
const EDGE: float = 10.0
const TRACK: float = 104.0
const PILL: Vector2 = Vector2(38.0, 18.0)
const HOLD: Vector2 = Vector2(46.0, 18.0)
const BUTTON: Vector2 = Vector2(76.0, 20.0)
const CHOICE: Vector2 = Vector2(150.0, 20.0)
const NUMBER: float = 62.0
## How fast it slides in (of the way, a second), how long a press glows,
## how fast a switch's knob moves, how long a refused press shakes its row,
## and how long after the last step of the keys a change counts as over.
const APPEAR: float = 11.0
const FLASH: float = 0.4
const KNOB_SPEED: float = 16.0
const SHAKE: float = 0.3
const SETTLE_AFTER: float = 0.35
const WHEEL_ROWS: int = 3
const KEYS_HELP: String = (
	"UP DOWN  choose    LEFT RIGHT  change    ENTER  press    BACKSPACE  default"
	+ "    , .  page    /  find"
)

var book: GodBook
## Whether it is up.
var showing: bool = false
## Which page it shows, which row is chosen, and what is being looked for
## (and whether the keys are typing it).
var page: int = 0
var chosen: int = 0
var finding: String = ""
var typing: bool = false

var _rows: Array[Row] = []
var _stale: bool = true
var _scroll: int = 0
## 0 away to 1 there, and seconds it has been up.
var _there: float = 0.0
var _clock: float = 0.0
var _dragging: GodEntry = null
var _held: GodEntry = null
## By entry id: the glow of a press (1 falling to 0; a choice's is below 0
## for its left arrow), and where a switch's knob is.
var _flash: Dictionary[StringName, float] = {}
var _knobs: Dictionary[StringName, float] = {}
## Seconds left of the shake of a refused press, and why it was refused.
var _refused: float = 0.0
var _why: String = ""
## An entry changed by the keys, to be settled once they are still.
var _unsettled: GodEntry = null
var _settle_in: float = 0.0
var _beat: float = 0.0


## A row of the list: an entry, or a section's heading.
class Row:
	extends RefCounted
	var entry: GodEntry = null
	var heading: String = ""
	## A heading of what was found, which cannot be folded.
	var fixed: bool = false


func _init(of: GodBook) -> void:
	book = of
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -(WIDE + MARGIN)
	offset_right = -MARGIN
	offset_top = MARGIN
	offset_bottom = -BELOW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group(CAPTURE_GROUP)


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	# By the clock on the wall: the world's speed is one of its sliders.
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	_there = move_toward(_there, 1.0 if showing else 0.0, real * APPEAR)
	visible = _there > 0.0
	if not visible:
		set_process(false)
		return
	_clock += real
	_beat = lerpf(_beat, Music.level(&"kick"), 1.0 - exp(-18.0 * real))
	_refused = maxf(_refused - real, 0.0)
	for id: StringName in _flash.keys():
		_flash[id] = move_toward(_flash[id], 0.0, real / FLASH)
		if _flash[id] == 0.0:
			_flash.erase(id)
	if _unsettled != null and _dragging == null:
		_settle_in -= real
		if _settle_in <= 0.0:
			_unsettled.settle()
			_unsettled = null
			_stale = true
	_ease_knobs(real)
	queue_redraw()


# --- what `GodMode` asks ---


func open(on_page: String = "") -> void:
	if not on_page.is_empty():
		show_page(on_page)
	_stale = true
	showing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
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
		chosen = 0
		_scroll = 0
	finding = ""
	typing = false
	_stale = true


func page_name() -> String:
	return book.pages[page].name if page < book.pages.size() else ""


## The entry the keys and the pointer are on, or null (a heading).
func chosen_entry() -> GodEntry:
	_refresh()
	return _rows[chosen].entry if chosen >= 0 and chosen < _rows.size() else null


## Put the keys on an entry: its page turned to, its section unfolded, its
## row in sight. Whether it is there.
func choose(entry: GodEntry) -> bool:
	if entry == null or entry.pinned:
		return entry != null
	finding = ""
	typing = false
	show_page(entry.page)
	var of_page: GodBook.Page = book.pages[page]
	of_page.folded[entry.section] = false
	_stale = true
	_refresh()
	for index: int in _rows.size():
		if _rows[index].entry == entry:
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
	var ours: Array[Key] = [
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
	if code == KEY_ESCAPE and not finding.is_empty():
		if event.pressed:
			finding = ""
			_stale = true
		return true
	if not ours.has(code):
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
			_move(-_rows.size())
		KEY_END:
			_move(_rows.size())
		KEY_LEFT:
			_nudge(-1, event.shift_pressed)
		KEY_RIGHT:
			_nudge(1, event.shift_pressed)
		KEY_PAGEUP, KEY_COMMA:
			if not event.echo:
				show_page("", -1)
		KEY_PAGEDOWN, KEY_PERIOD:
			if not event.echo:
				show_page("", 1)
		KEY_ENTER, KEY_KP_ENTER:
			if not event.echo:
				_enter()
		KEY_BACKSPACE, KEY_DELETE:
			if not event.echo:
				_back_to_default(chosen)
		KEY_SLASH:
			typing = true
			finding = ""
			_stale = true
	return true


## Where on the screen something of the panel is, for `tools/shot.sh`
## (`god/ID`: see the top of this file), or `Vector2.INF`.
func capture_point(id: String) -> Vector2:
	if not showing or not id.begins_with(NAME + "/"):
		return Vector2.INF
	var at: Vector2 = point_of(id.trim_prefix(NAME + "/"))
	return get_global_transform() * at if at != Vector2.INF else Vector2.INF


## The same in the panel's own space, by what follows `god/`.
func point_of(what: String) -> Vector2:
	if what.begins_with("tab:"):
		var called: String = what.trim_prefix("tab:").to_lower()
		for index: int in book.pages.size():
			if book.pages[index].name.to_lower() == called:
				finding = ""
				return _tab_rect(index).get_center()
		return Vector2.INF
	if what.begins_with("head:"):
		_refresh()
		for index: int in _rows.size():
			if _rows[index].entry == null and _rows[index].heading == what.trim_prefix("head:"):
				chosen = index
				_keep_in_sight()
				return _row_rect(index).get_center()
		return Vector2.INF
	var pieces: PackedStringArray = what.split(":")
	var entry: GodEntry = book.find(StringName(pieces[0]))
	if entry == null:
		return Vector2.INF
	var part: String = pieces[1] if pieces.size() > 1 else ""
	if entry.pinned:
		return _pin_rect(book.pinned().find(entry)).get_center()
	if not choose(entry):
		return Vector2.INF
	var row: Rect2 = _row_rect(chosen)
	match part:
		"hold":
			return _hold_rect(row).get_center()
		"less":
			return _choice_rect(row).position + Vector2(CHOICE.y, CHOICE.y) / 2.0
		"more":
			return _choice_rect(row).end - Vector2(CHOICE.y, CHOICE.y) / 2.0
		"row":
			return Vector2(row.position.x + 40.0, row.get_center().y)
		"at":
			var along: float = pieces[2].to_float() if pieces.size() > 2 else 0.5
			var track: Rect2 = _track_rect(row)
			return Vector2(track.position.x + track.size.x * along, track.get_center().y)
	return _control_rect(entry, row).get_center()


# --- the rows ---


## The rows of the page (or of what was found), made again when stale.
func _refresh() -> void:
	if not _stale:
		return
	_stale = false
	_rows.clear()
	if page >= book.pages.size():
		return
	if not finding.is_empty():
		var where: String = ""
		for entry: GodEntry in book.search(finding):
			var here: String = "%s  /  %s" % [entry.page, entry.section]
			if here != where:
				where = here
				_rows.append(_heading(here, true))
			_rows.append(_row(entry))
	else:
		var of_page: GodBook.Page = book.page_called(book.pages[page].name)
		var sections: PackedStringArray = PackedStringArray([""])
		sections.append_array(of_page.sections)
		for section: String in sections:
			var entries: Array[GodEntry] = book.entries_in(of_page, section)
			if entries.is_empty():
				continue
			if not section.is_empty():
				_rows.append(_heading(section, false))
				if of_page.folded.get(section, false):
					continue
			for entry: GodEntry in entries:
				_rows.append(_row(entry))
	chosen = clampi(chosen, 0, maxi(_rows.size() - 1, 0))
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


func _fits() -> int:
	return maxi(floori(_list_rect().size.y / ROW), 1)


func _keep_in_sight() -> void:
	var fits: int = _fits()
	if chosen < _scroll:
		_scroll = chosen
	elif chosen >= _scroll + fits:
		_scroll = chosen - fits + 1
	# A heading just over the first row in sight stays with it.
	if _scroll > 0 and _rows[_scroll - 1].entry == null and chosen - (_scroll - 1) < fits:
		_scroll -= 1
	_scroll = clampi(_scroll, 0, maxi(_rows.size() - fits, 0))


func _move(by: int) -> void:
	if _rows.is_empty():
		return
	var count: int = _rows.size()
	var to: int = chosen + by
	# One step past an end goes round; a jump stops at it.
	if absi(by) == 1:
		to = posmod(to, count)
	chosen = clampi(to, 0, count - 1)
	_keep_in_sight()


func _nudge(direction: int, big: bool) -> void:
	var row: Row = _rows[chosen] if chosen < _rows.size() else null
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
	_flash[entry.id] = float(direction)
	_settle_later(entry)


func _enter() -> void:
	var row: Row = _rows[chosen] if chosen < _rows.size() else null
	if row == null:
		return
	if row.entry == null:
		_fold(row, not _is_folded(row))
	elif row.entry.kind != GodEntry.Kind.SLIDER:
		_press(row.entry)


## Pressed, by the pointer or Enter: done at once, and settled at once (a
## choice stepped through is settled when the steps are over).
func _press(entry: GodEntry) -> void:
	if not entry.press():
		_refuse(entry)
		return
	_flash[entry.id] = 1.0
	if entry.kind == GodEntry.Kind.CHOICE:
		_settle_later(entry)
	else:
		entry.settle()
	_stale = true


func _refuse(entry: GodEntry) -> void:
	_refused = SHAKE
	_why = entry.blocked()


func _settle_later(entry: GodEntry) -> void:
	if _unsettled != null and _unsettled != entry:
		_unsettled.settle()
	_unsettled = entry
	_settle_in = SETTLE_AFTER


## Back to default: an entry, or every entry of a section on its heading.
func _back_to_default(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	var row: Row = _rows[index]
	var entries: Array[GodEntry] = []
	if row.entry != null:
		entries.append(row.entry)
	elif not row.fixed:
		entries = book.entries_in(book.pages[page], row.heading)
	for entry: GodEntry in entries:
		if entry.reset():
			_flash[entry.id] = 1.0
	for entry: GodEntry in entries:
		entry.settle()
	_stale = true


func _is_folded(row: Row) -> bool:
	return not row.fixed and book.pages[page].folded.get(row.heading, false)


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
			chosen = 1 if _rows.size() > 1 else 0
		KEY_BACKSPACE:
			finding = finding.substr(0, finding.length() - 1)
		_:
			var letter: String = char(event.unicode) if event.unicode >= 32 else ""
			# A key sent by a tool or a test has no letter of its own.
			if letter.is_empty():
				if code >= KEY_A and code <= KEY_Z or code >= KEY_0 and code <= KEY_9:
					letter = OS.get_keycode_string(code).to_lower()
				elif code == KEY_SPACE:
					letter = " "
				elif code == KEY_MINUS:
					letter = "_"
			if not letter.is_empty() and finding.length() < 24:
				finding += letter
	chosen = 0
	_scroll = 0
	_stale = true


func _ease_knobs(real: float) -> void:
	for row: Row in _rows:
		var entry: GodEntry = row.entry
		if entry == null or entry.kind != GodEntry.Kind.SWITCH:
			continue
		var goal: float = 1.0 if entry.now() else 0.0
		var at: float = _knobs.get(entry.id, goal)
		_knobs[entry.id] = lerpf(at, goal, 1.0 - exp(-KNOB_SPEED * real))


# --- the pointer ---


func _gui_input(event: InputEvent) -> void:
	if not showing:
		return
	accept_event()
	_refresh()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if _dragging != null:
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


func _scroll_by(rows: int) -> void:
	_scroll = clampi(_scroll + rows, 0, maxi(_rows.size() - _fits(), 0))
	chosen = clampi(chosen, _scroll, _scroll + _fits() - 1)
	chosen = clampi(chosen, 0, maxi(_rows.size() - 1, 0))


func _press_at(at: Vector2) -> void:
	if finding.is_empty() and not typing:
		for index: int in book.pages.size():
			if _tab_rect(index).has_point(at):
				show_page(book.pages[index].name)
				return
	var pins: Array[GodEntry] = book.pinned()
	for index: int in pins.size():
		if _pin_rect(index).has_point(at):
			_press(pins[index])
			return
	var over: int = _row_at(at)
	if over < 0:
		return
	chosen = over
	typing = false
	var row: Row = _rows[over]
	if row.entry == null:
		_fold(row, not _is_folded(row))
		return
	var entry: GodEntry = row.entry
	var rect: Rect2 = _row_rect(over)
	match entry.kind:
		GodEntry.Kind.BUTTON:
			_press(entry)
		GodEntry.Kind.SWITCH:
			if entry.can_hold() and _hold_rect(rect).grow(3.0).has_point(at):
				if entry.blocked().is_empty():
					_held = entry
					entry.hold(true)
				else:
					_refuse(entry)
			else:
				_press(entry)
		GodEntry.Kind.SLIDER:
			if _track_rect(rect).grow_individual(10.0, 0.0, 10.0, 0.0).has_point(at):
				if entry.blocked().is_empty():
					_dragging = entry
					_drag_to(at.x)
				else:
					_refuse(entry)
		GodEntry.Kind.CHOICE:
			var box: Rect2 = _choice_rect(rect)
			var back: bool = at.x < box.position.x + CHOICE.y + 8.0
			if entry.nudge(-1 if back else 1):
				_flash[entry.id] = -1.0 if back else 1.0
				_settle_later(entry)
			else:
				_refuse(entry)


func _drag_to(x: float) -> void:
	var track: Rect2 = _track_rect(_row_rect(chosen))
	var along: float = clampf((x - track.position.x) / track.size.x, 0.0, 1.0)
	_dragging.set_to(lerpf(_dragging.lowest, _dragging.highest, along))


## The button came up: a slider that was dragged is settled, an entry that
## was held is let go of.
func _let_go() -> void:
	if _dragging != null:
		_dragging.settle()
		_dragging = null
		_stale = true
	if _held != null:
		_held.hold(false)
		_held = null


# --- where everything is, in the panel's own space ---


func _list_rect() -> Rect2:
	var top: float = HEAD + TABS + 4.0
	return Rect2(0.0, top, WIDE, size.y - top - ABOUT - PINS - KEYS - 4.0)


func _row_rect(index: int) -> Rect2:
	if index < _scroll or index >= _scroll + _fits() or index >= _rows.size():
		return Rect2()
	var list: Rect2 = _list_rect()
	return Rect2(6.0, list.position.y + (index - _scroll) * ROW, WIDE - 12.0, ROW)


func _row_at(at: Vector2) -> int:
	if not _list_rect().has_point(at):
		return -1
	var index: int = _scroll + floori((at.y - _list_rect().position.y) / ROW)
	return index if index >= 0 and index < _rows.size() and index < _scroll + _fits() else -1


func _tab_rect(index: int) -> Rect2:
	var each: float = (WIDE - PAD * 2.0) / maxi(book.pages.size(), 1)
	return Rect2(PAD + index * each, HEAD, each - 4.0, 22.0)


func _pin_rect(index: int) -> Rect2:
	var count: int = maxi(book.pinned().size(), 1)
	var each: float = (WIDE - PAD * 2.0 - 8.0 * (count - 1)) / count
	return Rect2(PAD + index * (each + 8.0), size.y - KEYS - PINS + 2.0, each, PINS - 8.0)


func _pill_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - PILL.x, row.get_center().y - PILL.y / 2.0), PILL)


func _hold_rect(row: Rect2) -> Rect2:
	var pill: Rect2 = _pill_rect(row)
	return Rect2(Vector2(pill.position.x - 8.0 - HOLD.x, pill.position.y), HOLD)


func _button_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - BUTTON.x, row.get_center().y - BUTTON.y / 2.0), BUTTON)


func _track_rect(row: Rect2) -> Rect2:
	return Rect2(row.end.x - EDGE - 4.0 - TRACK, row.position.y, TRACK, row.size.y)


func _choice_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - EDGE - CHOICE.x, row.get_center().y - CHOICE.y / 2.0), CHOICE)


## The part of a row that a plain click on it is aimed at.
func _control_rect(entry: GodEntry, row: Rect2) -> Rect2:
	match entry.kind:
		GodEntry.Kind.SWITCH:
			return _pill_rect(row)
		GodEntry.Kind.BUTTON:
			return _button_rect(row)
		GodEntry.Kind.SLIDER:
			return _track_rect(row)
		GodEntry.Kind.CHOICE:
			return _choice_rect(row)
	return row


# --- drawing ---


func _draw() -> void:
	_refresh()
	var ease_in: float = 1.0 - pow(1.0 - _there, 3.0)
	modulate.a = ease_in
	draw_set_transform(Vector2((1.0 - ease_in) * 46.0, 0.0))
	var plate: Rect2 = Rect2(Vector2.ZERO, size)
	Gear.fill(self, plate.grow(2.0).grow_individual(0.0, -4.0, 0.0, 4.0), GodLook.SHADOW, 16)
	Gear.fill(self, plate, GodLook.PLATE, GodLook.RADIUS)
	Gear.outline(
		self, plate, Color(GodLook.ACCENT, 0.2 + 0.25 * _beat), GodLook.RADIUS, 1
	)
	_draw_head()
	if typing or not finding.is_empty():
		_draw_finding()
	else:
		_draw_tabs()
	var fits: int = _fits()
	for index: int in range(_scroll, mini(_scroll + fits, _rows.size())):
		var rect: Rect2 = _row_rect(index)
		if _rows[index].entry == null:
			_draw_heading(_rows[index], rect, index == chosen)
		else:
			_draw_row(_rows[index].entry, rect, index == chosen)
	if _rows.size() > fits:
		var list: Rect2 = _list_rect()
		var long: float = list.size.y * fits / _rows.size()
		var top: float = list.position.y + (list.size.y - long) * _scroll / (_rows.size() - fits)
		Gear.fill(self, Rect2(WIDE - 5.0, top, 3.0, long), GodLook.FAINT, 2)
	_draw_foot()


## The title, a ring that beats with the kick, how much is changed and the
## key that closes it.
func _draw_head() -> void:
	var middle: Vector2 = Vector2(PAD + 10.0, HEAD / 2.0 + 1.0)
	draw_circle(middle, 4.0, GodLook.ACCENT)
	draw_arc(
		middle, 7.0 + _beat * 4.0, 0.0, TAU, 24, Color(GodLook.ACCENT, 0.35 + 0.5 * _beat), 1.5, true
	)
	Gear.text(
		self,
		Rect2(PAD + 26.0, 0.0, 170.0, HEAD + 2.0),
		"GOD MODE",
		GodLook.TITLE_SIZE,
		GodLook.ACCENT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var right: float = WIDE - PAD
	Gear.text(
		self,
		Rect2(right - 40.0, 0.0, 40.0, HEAD + 2.0),
		"close",
		GodLook.SMALL_SIZE,
		GodLook.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	right -= GodLook.width("close", GodLook.SMALL_SIZE) + 6.0
	right -= GodLook.chip(self, Vector2(right, HEAD / 2.0 + 1.0), "TAB", 1.0) + 12.0
	var changed: int = book.changed()
	if changed > 0:
		Gear.text(
			self,
			Rect2(right - 110.0, 0.0, 110.0, HEAD + 2.0),
			"%d changed" % changed,
			GodLook.SMALL_SIZE,
			GodLook.CHANGED,
			HORIZONTAL_ALIGNMENT_RIGHT
		)


func _draw_tabs() -> void:
	for index: int in book.pages.size():
		var rect: Rect2 = _tab_rect(index)
		var one: GodBook.Page = book.pages[index]
		if index == page:
			Gear.fill(self, rect, GodLook.ACCENT, 6)
			Gear.text(self, rect, one.name, GodLook.SMALL_SIZE + 1, GodLook.DARK_TEXT)
		else:
			Gear.fill(self, rect, Color(1.0, 1.0, 1.0, 0.06), 6)
			Gear.text(self, rect, one.name, GodLook.SMALL_SIZE + 1, Color(1.0, 1.0, 1.0, 0.72))
		if book.changed(one) > 0:
			draw_circle(rect.position + Vector2(rect.size.x - 5.0, 5.0), 2.5, GodLook.CHANGED)


## In place of the tabs while something is looked for: what was typed.
func _draw_finding() -> void:
	var box: Rect2 = Rect2(PAD, HEAD, WIDE - PAD * 2.0, 22.0)
	Gear.fill(self, box, Color(1.0, 1.0, 1.0, 0.08), 6)
	Gear.outline(self, box, Color(GodLook.ACCENT, 0.6 if typing else 0.25), 6, 1)
	var caret: String = "_" if typing and fmod(_clock, 0.8) < 0.5 else ""
	Gear.text(
		self,
		box.grow_individual(-10.0, 0.0, -90.0, 0.0),
		"FIND  %s%s" % [finding, caret],
		GodLook.VALUE_SIZE,
		GodLook.TEXT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	Gear.text(
		self,
		box.grow_individual(-10.0, 0.0, -10.0, 0.0),
		"ESC  give up",
		GodLook.SMALL_SIZE,
		GodLook.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


func _draw_heading(row: Row, rect: Rect2, is_chosen: bool) -> void:
	if is_chosen:
		Gear.fill(self, rect.grow_individual(0.0, -2.0, 0.0, -2.0), GodLook.CHOSEN, 6)
	var folded: bool = _is_folded(row)
	var mark: String = "" if row.fixed else ("+  " if folded else "-  ")
	var words: Rect2 = Rect2(rect.position.x + 8.0, rect.position.y + 5.0, 250.0, rect.size.y - 5.0)
	Gear.text(
		self,
		words,
		mark + row.heading.to_upper(),
		GodLook.SMALL_SIZE,
		GodLook.CHANGED if not row.fixed else GodLook.DIM,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var line: float = rect.end.y - 3.0
	draw_line(Vector2(rect.position.x + 8.0, line), Vector2(rect.end.x - 8.0, line), GodLook.LINE)
	if row.fixed:
		return
	var entries: Array[GodEntry] = book.entries_in(book.pages[page], row.heading)
	var changed: int = 0
	for entry: GodEntry in entries:
		if entry.is_changed():
			changed += 1
	var said: String = "%d" % entries.size() if folded else ""
	if changed > 0:
		said = "%d changed" % changed
	Gear.text(
		self,
		Rect2(rect.end.x - 128.0, rect.position.y + 5.0, 120.0, rect.size.y - 5.0),
		said,
		GodLook.SMALL_SIZE,
		GodLook.CHANGED if changed > 0 else GodLook.FAINT,
		HORIZONTAL_ALIGNMENT_RIGHT
	)


func _draw_row(entry: GodEntry, rect: Rect2, is_chosen: bool) -> void:
	var alpha: float = 1.0 if entry.blocked().is_empty() else GodLook.BLOCKED
	var flash: float = _flash.get(entry.id, 0.0)
	if is_chosen:
		Gear.fill(self, rect.grow_individual(0.0, -1.0, 0.0, -1.0), GodLook.CHOSEN, 6)
		Gear.fill(self, Rect2(rect.position.x, rect.position.y + 6.0, 3.0, rect.size.y - 12.0), GodLook.ACCENT, 1)
		if _refused > 0.0:
			rect.position.x += sin(_refused * 60.0) * 4.0 * _refused / SHAKE
	if entry.is_changed():
		draw_circle(Vector2(rect.position.x + 9.0, rect.get_center().y), 2.5, GodLook.CHANGED)
	# The control at the right, and how far left it reaches.
	var left: float = rect.end.x - EDGE
	var said: String = ""
	match entry.kind:
		GodEntry.Kind.SWITCH:
			var pill: Rect2 = _pill_rect(rect)
			var on: float = 1.0 if entry.now() else 0.0
			GodLook.switch(self, pill, _knobs.get(entry.id, on), absf(flash), alpha)
			left = pill.position.x
			if entry.can_hold():
				var pad: Rect2 = _hold_rect(rect)
				GodLook.button(self, pad, "HOLD", 1.0 if entry.is_held() else 0.0, alpha)
				left = pad.position.x
			said = entry.text() if entry.text() != "ON" and entry.text() != "OFF" else ""
		GodEntry.Kind.BUTTON:
			var box: Rect2 = _button_rect(rect)
			GodLook.button(self, box, entry.verb, flash, alpha)
			left = box.position.x
			said = entry.text()
		GodEntry.Kind.SLIDER:
			var track: Rect2 = _track_rect(rect)
			var home: float = -1.0
			if entry.first != null and entry.highest > entry.lowest:
				home = (float(entry.first) - entry.lowest) / (entry.highest - entry.lowest)
				home = home if home >= 0.0 and home <= 1.0 else -1.0
			var tint: Color = GodLook.CHANGED if entry.is_changed() else GodLook.ACCENT
			var grabbed: float = 1.0 if _dragging == entry else 0.0
			GodLook.slider(self, track, entry.along(), home, grabbed, Color(tint, alpha))
			left = track.position.x - 8.0
			said = entry.text()
		GodEntry.Kind.CHOICE:
			var box: Rect2 = _choice_rect(rect)
			GodLook.choice(self, box, entry.text(), flash, alpha)
			left = box.position.x
		GodEntry.Kind.INFO:
			said = entry.text()
	if not said.is_empty():
		var wide: float = NUMBER if entry.kind == GodEntry.Kind.SLIDER else 170.0
		wide = minf(wide, GodLook.width(said, GodLook.VALUE_SIZE) + 4.0)
		if entry.kind == GodEntry.Kind.SLIDER:
			wide = NUMBER
		Gear.text(
			self,
			Rect2(left - 8.0 - wide, rect.position.y, wide, rect.size.y),
			said,
			GodLook.VALUE_SIZE,
			Color(1.0, 1.0, 1.0, 0.8 * alpha),
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		left -= 8.0 + wide
	left -= 8.0
	left -= GodLook.chip(self, Vector2(left, rect.get_center().y), entry.key, alpha)
	var from: float = rect.position.x + 18.0
	Gear.text(
		self,
		Rect2(from, rect.position.y, maxf(left - from - 6.0, 20.0), rect.size.y),
		entry.label,
		GodLook.LABEL_SIZE,
		Color(GodLook.TEXT, GodLook.TEXT.a * alpha),
		HORIZONTAL_ALIGNMENT_LEFT
	)


## Under the list: what the chosen entry is (or why it cannot be used), the
## pinned entries, and the keys.
func _draw_foot() -> void:
	var top: float = size.y - KEYS - PINS - ABOUT
	draw_line(Vector2(PAD, top), Vector2(WIDE - PAD, top), GodLook.LINE)
	var entry: GodEntry = _rows[chosen].entry if chosen < _rows.size() else null
	var about: String = entry.about if entry != null else ""
	var ink: Color = GodLook.DIM
	var why: String = entry.blocked() if entry != null else ""
	if not why.is_empty():
		about = why
		ink = GodLook.REFUSED if _refused > 0.0 else GodLook.CHANGED
	if entry == null and chosen < _rows.size() and not _rows[chosen].fixed:
		about = "ENTER folds it away and brings it back. BACKSPACE: all of it back to default."
	var rows: PackedStringArray = GodLook.wrap(about, GodLook.SMALL_SIZE + 1, WIDE - PAD * 2.0, 2)
	for line: int in rows.size():
		Gear.text(
			self,
			Rect2(PAD, top + 5.0 + line * 15.0, WIDE - PAD * 2.0, 15.0),
			rows[line],
			GodLook.SMALL_SIZE + 1,
			ink,
			HORIZONTAL_ALIGNMENT_LEFT
		)
	var pins: Array[GodEntry] = book.pinned()
	for index: int in pins.size():
		var box: Rect2 = _pin_rect(index)
		var pin: GodEntry = pins[index]
		var word: String = pin.label.to_upper()
		if not pin.key.is_empty():
			word = "%s   %s" % [word, pin.key]
		GodLook.button(self, box, word, _flash.get(pin.id, 0.0), 1.0)
	Gear.text(
		self,
		Rect2(PAD, size.y - KEYS - 2.0, WIDE - PAD * 2.0, KEYS),
		KEYS_HELP,
		GodLook.SMALL_SIZE - 1,
		GodLook.FAINT
	)
