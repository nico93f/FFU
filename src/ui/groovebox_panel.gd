class_name GrooveboxPanel
extends Control
## The core groovebox as you play it when seated: the front of a piece of
## fantasy hardware, drawn flat over the 3D view.
##
## The console along the bottom is always there: track buttons, a display
## over eight encoders that page through every parameter the engine has,
## transport, the held effect and the master filter. The pad matrix folds out
## above it for writing (`expanded`), and away again for performing with the
## room in view.
##
## This class is the hands: it turns the mouse and the keyboard into presses
## and turns of the things on the faceplate. Where those things are is
## `PanelLayout`; what the pads do is `NoteGrid`; what the encoders turn is
## `DialBank`; the computer keyboard as a piano is `LiveKeys`; loading and
## saving is `SongShelf`. `PanelPainter` draws the faceplate, `DisplayPainter`
## the display, and the pads light themselves (`PadMatrix`). Everything that
## plays or edits goes through `Music`.
##
## Docs: "How the core groovebox works" in docs/specs/02-notes-and-lofi.md.

const MARGIN: float = 8.0
## Encoder travel per pixel of drag: the whole range in 200 pixels.
const DRAG_TRAVEL: float = 0.005
## Filter travel per second while one of its keys is held.
const KEY_TURN_SPEED: float = 0.9
## Velocity per press of the velocity keys.
const KEY_VELOCITY: int = 10
## How long a button that asks "sure?" waits for the second press.
const CONFIRM_MSEC: int = 2500
## The engine parameter of the held effect: 0 is off, 1 the stutter.
const FX: String = "fx"
## The name the pad at the end of a row plays under in `LiveKeys`.
const AUDITION: StringName = &"row pad"
## The screenshot tool presses things on nodes in this group by id.
const CAPTURE_GROUP: StringName = &"capture_targets"

## Whether the pad matrix is out.
var expanded: bool = true
var layout: PanelLayout = PanelLayout.new()
var grid: NoteGrid = NoteGrid.new()
var keys: LiveKeys = LiveKeys.new()
var shelf: SongShelf = SongShelf.new()
var bank: DialBank
## The master filter's own encoder.
var filter: ParamDial
## The VELOCITY, LENGTH and CHANCE encoders.
var note_dials: Array[Dial] = []
## What the mouse is holding down, or null.
var active: PanelLayout.Spot = null
## What the pointer is over, or null: outlined (`GearPointer`) and named on
## the line under the hint (`pointed`), iteration 17's package A.
var hovered: PanelLayout.Spot = null

var _painter: PanelPainter
## The button waiting for its second press, and until when.
var _armed: StringName = &""
var _armed_until: int = 0
## What the layout was last built for.
var _laid_out: Vector2i = Vector2i(-1, -1)
## What each input action does, by action.
var _actions: Dictionary[StringName, Callable] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_to_group(CAPTURE_GROUP)


func _ready() -> void:
	bank = DialBank.new()
	filter = ParamDial.new(Music.param_info("cutoff"), Music.GLOBAL)
	_painter = PanelPainter.new(self)
	add_child(PadMatrix.new(self))
	var velocity: NumberDial = NumberDial.new(
		"VELOCITY", Note.MIN_VELOCITY, Note.MAX_VELOCITY, _note_velocity, grid.set_velocity
	)
	velocity.notch = NoteGrid.WHEEL_VELOCITY
	var length: NumberDial = NumberDial.new(
		"LENGTH", 1, Song.MAX_STEPS, _note_length, grid.set_length
	)
	var chance: NumberDial = NumberDial.new(
		"CHANCE", 1, Note.MAX_CHANCE, _note_chance, grid.set_chance
	)
	chance.notch = 5
	chance.suffix = "%"
	note_dials = [velocity, length, chance]
	_build_actions()
	Music.song_loaded.connect(_on_song_loaded)
	visibility_changed.connect(_on_visibility_changed)
	mouse_exited.connect(func() -> void: hovered = null)
	_fit()


func _process(delta: float) -> void:
	if not visible:
		return
	grid.update()
	# The filter can be played from the keyboard, leaving the mouse free.
	var turn: float = Input.get_axis(Controls.FILTER_DOWN, Controls.FILTER_UP)
	if turn != 0.0:
		filter.turn(turn * KEY_TURN_SPEED * delta)
	_fit()
	queue_redraw()


func _draw() -> void:
	_painter.paint()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		hovered = layout.spot_at(motion.position)
	if motion != null and active != null:
		_drag(motion)
		accept_event()
	elif button != null and button.button_index == MOUSE_BUTTON_LEFT:
		var spot: PanelLayout.Spot = layout.spot_at(button.position) if button.pressed else active
		if spot == null:
			return
		if button.pressed:
			_press(spot, button.double_click)
		else:
			_release()
		accept_event()
	elif button != null and button.pressed:
		var notches: int = 0
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			notches = 1
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			notches = -1
		if notches != 0 and _wheel(layout.spot_at(button.position), notches, button.shift_pressed):
			accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and keys.handle(key, grid.keyboard_base(), grid.velocity, grid.chord):
		get_viewport().set_input_as_handled()
	elif _act(event):
		get_viewport().set_input_as_handled()


# --- for the rest of the game, tests and the screenshot tool ---


## The one line the HUD shows about what the keys and the mouse do now.
func hint() -> String:
	if keys.on:
		return (
			"A-K  play      Z X  octave      C V  velocity      R  record"
			+ "      M  keys off      Esc  get up"
		)
	if not expanded:
		return (
			"Enter  open the pads      1-6  track      Space  play      F  effect"
			+ "      , .  filter      M  keys      E  get up      right mouse  look"
		)
	var drums: bool = grid.track().is_drum()
	var pads: String = "pad  hit      drag  paint" if drums else "pad  note      drag  length"
	var arrows: String = "arrows  bar" if drums else "arrows  bar, pitch"
	return (
		"%s      wheel  velocity      hold  select      %s      Enter  fold away      E  get up"
		% [pads, arrows]
	)


## Where on the screen the middle of something on the faceplate is, by its
## id ("play", "track:4", "pad:3:0"; see `PanelLayout`), or `Vector2.INF` if
## it is not there at the moment.
func center_of(id: String) -> Vector2:
	_fit()
	var spot: PanelLayout.Spot = layout.spot(id)
	return global_position + spot.rect.get_center() if spot != null else Vector2.INF


## The same, under the name the screenshot tool asks for.
func capture_point(id: String) -> Vector2:
	return center_of(id)


## What the pointer is on (or holds), by name, and its value, for the line
## under the hint (iteration 17, package A): an encoder what it turns and
## where that stands, a track button its track, the rest by what they are.
func pointed() -> String:
	var spot: PanelLayout.Spot = active if active != null else hovered
	if spot == null or not visible:
		return ""
	var dial: Dial = _dial_at(spot)
	if dial != null and dial.available():
		return "%s  %s" % [dial.label.to_upper(), dial.text()]
	if spot.kind == PanelLayout.TRACK and spot.a >= 0 and spot.a < Music.song.tracks.size():
		return "TRACK  %s" % Music.song.tracks[spot.a].title.to_upper()
	var words: String = String(spot.kind).replace("_", " ").to_upper()
	for number: int in [spot.a, spot.b]:
		if number != PanelLayout.Spot.NONE:
			words += " %d" % (number + 1 if number >= 0 else number)
	return words


## What the control the pointer is on (or holds) does, as a key of the table
## of words (`GearWords`, iteration 17's package D): an encoder by the engine
## parameter it turns, the rest "booth/" and its id ("booth/track:4").
func about() -> String:
	var spot: PanelLayout.Spot = active if active != null else hovered
	if spot == null or not visible:
		return ""
	var param: ParamDial = _dial_at(spot) as ParamDial
	if param != null:
		return GearWords.param_key(param.name, param.track, Music)
	return "%s/%s" % [GearWords.BOOTH, spot.id()]


## Whether a button that asks "sure?" is waiting for its second press.
func is_armed(kind: StringName) -> bool:
	return _armed == kind and Time.get_ticks_msec() < _armed_until


# --- the mouse ---


func _press(spot: PanelLayout.Spot, double_click: bool) -> void:
	active = spot
	if spot.kind != _armed:
		_armed = &""
	var dial: Dial = _dial_at(spot)
	if dial != null:
		# An encoder is turned by dragging. A double click puts it back.
		if double_click:
			dial.reset()
	elif spot.kind == PanelLayout.PAD:
		grid.press(spot.a, spot.b)
	elif spot.kind == PanelLayout.KEY:
		_start_audition(spot.a)
	elif not _press_console(spot):
		_press_sequencer(spot)


## What an encoder is turning, or what the place on the display above it
## shows: both take the wheel and a drag. Null if the spot is neither, or the
## encoder is free.
func _dial_at(spot: PanelLayout.Spot) -> Dial:
	match spot.kind:
		PanelLayout.DIAL:
			return bank.dial(spot.a)
		PanelLayout.CELL:
			return null if shelf.open else bank.dial(spot.a)
		PanelLayout.NOTE_DIAL:
			return note_dials[spot.a]
		PanelLayout.FILTER:
			return filter
	return null


## The buttons of the console. Returns false if the spot is not one of them.
func _press_console(spot: PanelLayout.Spot) -> bool:
	match spot.kind:
		PanelLayout.TRACK:
			Music.selected = spot.a
			bank.master = false
		PanelLayout.MASTER:
			bank.master = not bank.master
		PanelLayout.PATCH:
			_step_patch(spot.a)
		PanelLayout.SOFT, PanelLayout.CELL:
			_press_soft(spot)
		PanelLayout.PLAY:
			Music.set_playing(not Music.playing)
		PanelLayout.RECORD:
			Music.recording = not Music.recording
		PanelLayout.KEYS:
			keys.on = not keys.on
		PanelLayout.PADS:
			expanded = not expanded
		PanelLayout.FX:
			Music.set_param(FX, 1.0)
		_:
			return false
	return true


## The buttons beside the pad matrix.
func _press_sequencer(spot: PanelLayout.Spot) -> void:
	var key: SongKey = Music.song.key
	match spot.kind:
		PanelLayout.BAR:
			if spot.a < Music.song.bars():
				grid.bar = spot.a
				grid.follow = false
		PanelLayout.FOLLOW:
			grid.follow = not grid.follow
		PanelLayout.BARS:
			Music.set_length(spot.a * Song.STEPS_PER_BAR)
		PanelLayout.DOUBLE:
			if Music.song.length * 2 <= PanelLayout.BAR_BUTTONS * Song.STEPS_PER_BAR:
				Music.set_length(Music.song.length * 2, true)
		PanelLayout.OCTAVE:
			grid.shift_octave(spot.a)
		PanelLayout.SCROLL:
			grid.scroll(spot.a)
		PanelLayout.FOLD:
			grid.fold = not grid.fold
		PanelLayout.CHORD:
			grid.chord = 0 if grid.chord == spot.a else spot.a
		PanelLayout.ROOT:
			Music.set_key(key.root + spot.a, key.scale)
		PanelLayout.SCALE:
			var names: PackedStringArray = SongKey.scale_names()
			var next: int = posmod(names.find(key.scale) + spot.a, names.size())
			Music.set_key(key.root, names[next])
		PanelLayout.CLEAR:
			if _confirm(spot.kind):
				Music.clear_track(Music.selected)
		PanelLayout.NEW:
			if _confirm(spot.kind):
				shelf.start_new()
		PanelLayout.LOAD:
			shelf.browse()
		PanelLayout.SAVE:
			shelf.save()


## A button under the display, or the place on the display above it: a page
## of encoders, or a song while the list of songs is showing.
func _press_soft(spot: PanelLayout.Spot) -> void:
	if not shelf.open:
		if spot.kind == PanelLayout.SOFT:
			bank.press_button(spot.a)
	elif spot.a < shelf.shown().size():
		shelf.choose(spot.a)
	elif spot.a == PanelLayout.SLOTS - 1:
		if shelf.has_more_pages():
			shelf.next_page()
		else:
			shelf.browse()


func _drag(motion: InputEventMouseMotion) -> void:
	var dial: Dial = _dial_at(active)
	if dial != null:
		var travel: float = -motion.relative.y * DRAG_TRAVEL
		dial.turn(travel * (Dial.FINE if motion.shift_pressed else 1.0))
	elif active.kind == PanelLayout.PAD:
		var over: PanelLayout.Spot = layout.spot_at(motion.position)
		if over != null and over.kind == PanelLayout.PAD:
			grid.drag(over.a)


func _release() -> void:
	if active == null:
		return
	match active.kind:
		PanelLayout.PAD:
			grid.release()
		PanelLayout.KEY:
			keys.stop(AUDITION)
		PanelLayout.FX:
			Music.set_param(FX, 0.0)
	active = null


## Returns whether there was something under the wheel to turn.
func _wheel(spot: PanelLayout.Spot, notches: int, fine: bool) -> bool:
	if spot == null:
		return false
	if spot.kind == PanelLayout.PAD:
		return grid.wheel(spot.a, spot.b, notches)
	var dial: Dial = _dial_at(spot)
	if dial != null:
		dial.click(notches, fine)
	return dial != null


# --- the keyboard ---


## Does what an input action asks. Returns whether it was one of ours.
func _act(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventAction):
		return false
	if event.is_action_released(Controls.FX_HOLD):
		Music.set_param(FX, 0.0)
		return true
	for index: int in Controls.TRACKS.size():
		if event.is_action_pressed(Controls.TRACKS[index]):
			Music.selected = index
			bank.master = false
			return true
	for action: StringName in _actions:
		if event.is_action_pressed(action, action in Controls.REPEATING):
			_actions[action].call()
			return true
	return false


## What each input action does when its key goes down.
func _build_actions() -> void:
	_actions = {
		Controls.PLAY_TOGGLE: func() -> void: Music.set_playing(not Music.playing),
		Controls.FX_HOLD: func() -> void: Music.set_param(FX, 1.0),
		Controls.TRACK_NEXT: func() -> void: Music.selected += 1,
		Controls.TRACK_PREV: func() -> void: Music.selected -= 1,
		Controls.RECORD: func() -> void: Music.recording = not Music.recording,
		Controls.KEYS_TOGGLE: func() -> void: keys.on = not keys.on,
		Controls.PADS_TOGGLE: func() -> void: expanded = not expanded,
		Controls.OCTAVE_DOWN: grid.shift_octave.bind(-1),
		Controls.OCTAVE_UP: grid.shift_octave.bind(1),
		Controls.ROW_DOWN: grid.scroll.bind(-1),
		Controls.ROW_UP: grid.scroll.bind(1),
		Controls.BAR_PREV: _turn_bar.bind(-1),
		Controls.BAR_NEXT: _turn_bar.bind(1),
		Controls.VELOCITY_DOWN: func() -> void: grid.set_velocity(grid.velocity - KEY_VELOCITY),
		Controls.VELOCITY_UP: func() -> void: grid.set_velocity(grid.velocity + KEY_VELOCITY),
	}


func _turn_bar(bars: int) -> void:
	grid.bar = posmod(grid.bar + bars, Music.song.bars())
	grid.follow = false


# --- what the buttons do ---


## First press: ask. Second press in time: yes. For buttons that throw work
## away.
func _confirm(kind: StringName) -> bool:
	if is_armed(kind):
		_armed = &""
		return true
	_armed = kind
	_armed_until = Time.get_ticks_msec() + CONFIRM_MSEC
	return false


## Give the selected track the previous or next patch that fits it, and play
## it if the loop is not there to show it off.
func _step_patch(direction: int) -> void:
	var track: Track = grid.track()
	var library: Array[Patch] = Patch.library(track.kind)
	if library.is_empty():
		return
	var current: int = -1
	for index: int in library.size():
		if library[index].name == track.patch:
			current = index
	if current < 0 and direction < 0:
		current = 0
	Music.apply_patch(Music.selected, library[posmod(current + direction, library.size())])
	bank.master = false
	if not Music.playing:
		var pitch: int = track.home_pitch + SongKey.NOTES_PER_OCTAVE
		Music.preview_note(Music.selected, pitch, grid.velocity, Song.STEPS_PER_BEAT)


## The pad at the end of a row plays the row's note for as long as it is
## held, like a key: a chord with the chord helper on. It is recorded when
## record is on.
func _start_audition(row: int) -> void:
	var track: int = grid.row_track(row)
	Music.selected = track
	keys.start(AUDITION, track, grid.row_pitch(row), grid.velocity, grid.chord)


func _note_velocity() -> int:
	var chosen: Array[Note] = grid.selection()
	return grid.velocity if chosen.is_empty() else chosen[0].velocity


func _note_length() -> int:
	var chosen: Array[Note] = grid.selection()
	return 0 if chosen.is_empty() or grid.track().is_drum() else chosen[0].length


func _note_chance() -> int:
	var chosen: Array[Note] = grid.selection()
	return 0 if chosen.is_empty() else chosen[0].chance


# --- housekeeping ---


## Lay the faceplate out for what it shows now, and sit it at the bottom of
## the screen.
func _fit() -> void:
	var drum_rows: int = grid.rows() if grid.track().is_drum() else 0
	var wanted: Vector2i = Vector2i(int(expanded), drum_rows)
	if wanted == _laid_out:
		return
	_laid_out = wanted
	layout.build(expanded, drum_rows)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -layout.size.x / 2.0
	offset_right = layout.size.x / 2.0
	offset_bottom = -MARGIN
	offset_top = -MARGIN - layout.size.y


func _on_song_loaded() -> void:
	grid.reset()
	shelf.song_replaced()


func _on_visibility_changed() -> void:
	if visible:
		return
	hovered = null
	_release()
	keys.release_all()
	Music.set_param(FX, 0.0)
