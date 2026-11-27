class_name SongPicker
extends Control
## The list of songs, drawn over the game: opened from anywhere with the key
## left of 1 (`Controls.SONG_LIST`, shown as `), on foot, seated, at any
## instrument. Up and down (or the wheel, or the pointer) choose, Enter or a
## click loads the song into both rooms, Esc or the same key closes it. While
## it is open it takes every key and click, so nothing behind it plays or
## walks.
##
## The songs are `SongList`'s, read again each time it opens: the ones that
## ship, the song factory's by category (NEW while the user has yet to
## judge them), the player's own. The one loaded from it last is marked.
## After a song is loaded a line says so for a moment, also after N.
##
## For `tools/shot.sh`: `key=QuoteLeft` opens it, `key=Down`, `key=Enter`;
## `tap=songs/row:3` clicks the fourth song of the list, `hover=songs/row:3`
## points at it (ids by place on the whole list, from 0).

## Rows shown at once; the list scrolls to keep the chosen one in sight.
const ROWS: int = 12
const ROW: float = 30.0
const HEADING: float = 26.0
const WIDTH: float = 620.0
## The least room left over it: the list is in the middle of the screen.
const TOP: float = 20.0
const TITLE: float = 64.0
const FOOT: float = 34.0
## How long the line saying what was loaded stays, in seconds.
const SAID_FOR: float = 2.5
const BACK: Color = Color(0.04, 0.03, 0.08, 0.93)
const CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.12)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.5)
const NEW: Color = Color(1.0, 0.42, 0.75)
const NAME: String = "songs"
const CAPTURE_GROUP: StringName = &"capture_targets"

## Where the songs come from, and what loads one: a function of its entry
## that loads it into both rooms and returns whether it could.
var list: SongList = SongList.new()
var load_song: Callable = Callable()
## Whether the list is showing.
var showing: bool = false
## Where the song playing in the party is on the list, or -1.
var playing: int = -1
## The songs as they were read when it opened, and the one chosen.
var entries: Array[SongList.Entry] = []
var chosen: int = 0

## The first row in sight, and the rows as laid out: an entry's index, or
## -1 for a heading, with its rectangle.
var _scroll: int = 0
var _said: String = ""
var _said_msec: int = -100000
var _mouse_was: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_to_group(CAPTURE_GROUP)


func _process(_delta: float) -> void:
	var saying: bool = Time.get_ticks_msec() - _said_msec < SAID_FOR * 1000.0
	visible = showing or saying
	if visible:
		queue_redraw()


## Show the list, read afresh, with the song playing chosen.
func open() -> void:
	if showing:
		return
	entries = list.entries()
	playing = list.index_playing(Music.song, entries)
	chosen = maxi(playing, 0)
	_scroll = 0
	_keep_in_sight()
	showing = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true


func close() -> void:
	if not showing:
		return
	showing = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mouse_was == Input.MOUSE_MODE_CAPTURED and not DevCapture.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Load the song chosen, into both rooms, and put the list away.
func choose(index: int = chosen) -> bool:
	if index < 0 or index >= entries.size():
		return false
	var entry: SongList.Entry = entries[index]
	close()
	var loaded: bool = load_song.is_valid() and load_song.call(entry)
	say(entry.title if loaded else "")
	return loaded


## A line over the game for a moment: the song that was just loaded.
func say(title: String) -> void:
	_said = (
		"NOW PLAYING   %s   IN THE PARTY AND THE STUDIO" % title.to_upper()
		if not title.is_empty()
		else "THAT SONG COULD NOT BE LOADED"
	)
	_said_msec = Time.get_ticks_msec()


## What the line says, while it shows; empty when it does not.
func said() -> String:
	return _said if Time.get_ticks_msec() - _said_msec < SAID_FOR * 1000.0 else ""


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event
		if not showing:
			if key.pressed and not key.echo and event.is_action(Controls.SONG_LIST, true):
				open()
				_swallow(event)
			return
		if key.pressed:
			_key(key)
		_swallow(event)


func _key(key: InputEventKey) -> void:
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if key.is_action(Controls.SONG_LIST, true) and not key.echo:
		close()
		return
	match code:
		KEY_UP:
			_move(-1)
		KEY_DOWN:
			_move(1)
		KEY_PAGEUP:
			_move(-ROWS)
		KEY_PAGEDOWN:
			_move(ROWS)
		KEY_HOME:
			_move(-entries.size())
		KEY_END:
			_move(entries.size())
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				choose()
		KEY_ESCAPE:
			close()


## Nothing behind the list sees the key: not as an event, nor as an action
## something polls (walking, the laptop's effects held on foot).
func _swallow(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	for action: StringName in InputMap.get_actions():
		if event.is_action(action, true) and Input.is_action_pressed(action):
			Input.action_release(action)


func _gui_input(event: InputEvent) -> void:
	if not showing:
		return
	accept_event()
	if event is InputEventMouseMotion:
		var over: int = _row_at((event as InputEventMouseMotion).position)
		if over >= 0:
			chosen = over
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button: InputEventMouseButton = event
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_move(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_move(1)
			MOUSE_BUTTON_LEFT:
				var over: int = _row_at(button.position)
				if over >= 0:
					choose(over)
				elif not _panel().has_point(button.position):
					close()


func _move(by: int) -> void:
	if entries.is_empty():
		return
	chosen = clampi(chosen + by, 0, entries.size() - 1)
	_keep_in_sight()


func _keep_in_sight() -> void:
	var rows: Array = _rows_from(0)
	var line: int = 0
	for index: int in rows.size():
		if rows[index] == chosen:
			line = index
	if line < _scroll:
		_scroll = line
	elif line >= _scroll + ROWS:
		_scroll = line - ROWS + 1
	# A heading over the first song in sight stays with it.
	if _scroll > 0 and rows[_scroll - 1] == -1 and line - (_scroll - 1) < ROWS:
		_scroll -= 1


## Every line of the list from the top: an entry's index, or -1 for the
## heading of its group.
func _rows_from(_from: int) -> Array:
	var rows: Array = []
	var group: String = ""
	for index: int in entries.size():
		if entries[index].group() != group:
			group = entries[index].group()
			rows.append(-1)
		rows.append(index)
	return rows


func _panel() -> Rect2:
	var shown: int = mini(_rows_from(0).size(), ROWS)
	var high: float = TITLE + shown * ROW + FOOT + 12.0
	var top: float = maxf((size.y - high) / 2.0, TOP)
	return Rect2(Vector2((size.x - WIDTH) / 2.0, top), Vector2(WIDTH, high))


## The rows in sight as [line on screen, entry index or -1, heading text].
func _visible_rows() -> Array[Array]:
	var rows: Array = _rows_from(0)
	var shown: Array[Array] = []
	for line: int in range(_scroll, mini(_scroll + ROWS, rows.size())):
		var index: int = rows[line]
		var heading: String = ""
		if index < 0:
			heading = entries[rows[line + 1]].group() if line + 1 < rows.size() else ""
		shown.append([line - _scroll, index, heading])
	return shown


func _row_rect(line: int) -> Rect2:
	var panel: Rect2 = _panel()
	return Rect2(panel.position + Vector2(10.0, TITLE + line * ROW), Vector2(WIDTH - 20.0, ROW))


func _row_at(point: Vector2) -> int:
	for row: Array in _visible_rows():
		if row[1] >= 0 and _row_rect(row[0]).has_point(point):
			return row[1]
	return -1


## Where an entry's row is on the screen, for `tools/shot.sh`
## (`songs/row:N`), or `Vector2.INF` while it is not showing.
func capture_point(id: String) -> Vector2:
	if not showing or not id.begins_with(NAME + "/row:"):
		return Vector2.INF
	var index: int = id.trim_prefix(NAME + "/row:").to_int()
	if index < 0 or index >= entries.size():
		return Vector2.INF
	chosen = index
	_keep_in_sight()
	for row: Array in _visible_rows():
		if row[1] == index:
			return _row_rect(row[0]).get_center()
	return Vector2.INF


func _draw() -> void:
	if showing:
		_draw_list()
	var line: String = said()
	if not line.is_empty() and not showing:
		var wide: float = minf(size.x - 40.0, 760.0)
		var box: Rect2 = Rect2(Vector2((size.x - wide) / 2.0, size.y - 120.0), Vector2(wide, 44.0))
		var fade: float = clampf(
			(SAID_FOR * 1000.0 - (Time.get_ticks_msec() - _said_msec)) / 400.0, 0.0, 1.0
		)
		Gear.fill(self, box, Color(BACK, BACK.a * fade), 10)
		Gear.text(self, box, line, 18, Color(Gear.TEXT, fade))


func _draw_list() -> void:
	var panel: Rect2 = _panel()
	Gear.fill(self, panel, BACK, 12)
	Gear.outline(self, panel, Color(1.0, 1.0, 1.0, 0.1), 12, 1)
	var head: Rect2 = Rect2(panel.position + Vector2(22.0, 8.0), Vector2(WIDTH - 44.0, 30.0))
	Gear.text(self, head, "SONGS", 22, Gear.ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	Gear.text(
		self, head, "LOADS INTO THE PARTY AND THE STUDIO", 12, DIM, HORIZONTAL_ALIGNMENT_RIGHT
	)
	var rows: Array = _rows_from(0)
	for row: Array in _visible_rows():
		var rect: Rect2 = _row_rect(row[0])
		var index: int = row[1]
		if index < 0:
			var title: Rect2 = Rect2(
				rect.position + Vector2(12.0, 6.0), rect.size - Vector2(24.0, 6.0)
			)
			Gear.text(self, title, row[2], 12, Gear.WARN, HORIZONTAL_ALIGNMENT_LEFT)
			continue
		var entry: SongList.Entry = entries[index]
		if index == chosen:
			Gear.fill(self, rect, CHOSEN, 6)
		var name: Rect2 = Rect2(rect.position + Vector2(24.0, 0.0), Vector2(300.0, rect.size.y))
		Gear.text(self, name, entry.title, 17, Gear.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		var about: Rect2 = Rect2(rect.position + Vector2(330.0, 0.0), Vector2(170.0, rect.size.y))
		Gear.text(self, about, entry.about, 12, DIM, HORIZONTAL_ALIGNMENT_LEFT)
		var tag: Rect2 = Rect2(rect.end.x - 92.0, rect.position.y + 5.0, 80.0, rect.size.y - 10.0)
		if index == playing:
			Gear.fill(self, tag, Gear.GO, 5)
			Gear.text(self, tag, "PLAYING", 11, Gear.DARK_TEXT)
		elif entry.new:
			Gear.outline(self, tag, NEW, 5, 1)
			Gear.text(self, tag, "NEW", 11, NEW)
	if _scroll > 0:
		Gear.text(
			self, Rect2(panel.end.x - 60.0, panel.position.y + 40.0, 40.0, 16.0), "MORE", 9, DIM
		)
	var foot: Rect2 = Rect2(
		panel.position + Vector2(22.0, panel.size.y - FOOT - 4.0), Vector2(WIDTH - 44.0, FOOT)
	)
	var more: String = (
		"      %d MORE BELOW" % (rows.size() - _scroll - ROWS)
		if rows.size() > _scroll + ROWS
		else ""
	)
	Gear.text(
		self,
		foot,
		"UP DOWN  choose      ENTER  load      ESC  close%s" % more,
		12,
		DIM,
		HORIZONTAL_ALIGNMENT_LEFT
	)
