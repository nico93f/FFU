class_name DrumScreen
extends Control
## What the drum machine's screen shows: all of its text.
##
## Top line: the chosen voice and its sound, the kit, the tempo, the bar on
## the pads, a light for playing and recording. Under it, on the left, the
## section whose loop it writes into (iteration 15, package A) and that loop
## in small (every bar, a row a voice: four bars wide, eight for a loop
## longer than four), with the bar on the pads picked out and the playhead;
## on the right, what the hand is on: the
## hit under the pointer or the chosen one with its five values, or what the
## button or knob under the pointer does. Then the page of voice knobs, and
## a place for each of the eight, laid out in two rows of four as the knobs
## are. A drum looping a length of its own (iteration 16, package D) is
## dark in the loop in small past its loop, with its own playhead, and the
## line over the knobs says it ("PERC LOOPS 3 STEPS").
##
## Drawn at `DrumBody.SCREEN_PIXELS` and shown on the instrument by a
## `GearScreen`.

const WIDTH: float = 560.0
const MARGIN: float = 8.0
const HEADER: Rect2 = Rect2(0.0, 0.0, WIDTH, 34.0)
## The section whose loop it writes into, over the loop in small.
const SECTION_LINE: Rect2 = Rect2(MARGIN, 38.0, 192.0, 22.0)
const MAP: Rect2 = Rect2(MARGIN, 63.0, 192.0, 66.0)
const FOCUS: Rect2 = Rect2(208.0, 38.0, WIDTH - 208.0 - MARGIN, 92.0)
const STATUS: Rect2 = Rect2(MARGIN, 133.0, WIDTH - MARGIN * 2.0, 24.0)
const CELLS: Rect2 = Rect2(0.0, 158.0, WIDTH, 82.0)
## Where the red button's question is asked, over the pattern and the hand.
const WARNING: Rect2 = Rect2(MARGIN, 37.0, WIDTH - MARGIN * 2.0, 95.0)
const BIG: int = 22
const MEDIUM: int = 19
const SMALL: int = 17
const BACK: Color = Color(0.02, 0.03, 0.045)
const SHOWN_BAR: Color = Color(1.0, 1.0, 1.0, 0.09)
const IN_PATTERN: Color = Color(1.0, 1.0, 1.0, 0.05)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.14)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.6)
## The one rate of a roll that a pattern cannot hold: three hits over two
## steps, and a step holds one. The song player records nothing for it.
const UNWRITTEN_RATE: String = "1/16T"
## What the parts are called and what they do, by id or by kind.
const TOLD: Dictionary[String, String] = {
	"play": "PLAY|start and stop the loop",
	"record": "RECORD|write what is played",
	"clear": "CLEAR|press twice: empty the voice",
	"follow": "FOLLOW|the pads follow the song",
	"length": "LENGTH|then a BAR, or a pad: one drum",
	"wipe": "WIPE DRUMS|press twice: every hit goes",
	"ghost": "GHOST|new hits are soft",
	"accent": "ACCENT|new hits are hard",
	"roll": "ROLL|a held voice rolls",
	"fill": "FILL|hold: the bar ends in a fill",
	"bar": "BAR|the bar on the pads",
	"page": "KNOBS|the next page of knobs",
	"mode": "PADS|show it on the pads",
	"mute": "MUTE|silence the voice",
	"solo": "SOLO|hear only this voice",
	"voice": "PLAY IT|hit the voice",
}

var _machine: DrumMachine
## What the picture showed when it was last drawn (`_state`).
var _shown: int = 0


func _init(machine: DrumMachine) -> void:
	_machine = machine


## Drawn again only when what it shows has changed (iteration 17, package F:
## its `GearScreen` is `on_demand`), not every frame. Something new it shows
## goes into `_state`, or it lags.
func _process(_delta: float) -> void:
	var state: int = _state()
	if state != _shown:
		_shown = state
		queue_redraw()


## Everything the picture is drawn from, as one number.
func _state() -> int:
	var music: SongPlayer = _machine.music
	var pager: BarPager = _machine.pager
	var track: int = _machine.track()
	var on: GearPart = _machine.active if _machine.active != null else _machine.hovered
	var playing: bool = _heads()
	var said: Array = [
		music.revision,
		music.song.get_instance_id(),
		music.song.section,
		track,
		_machine.voice,
		_machine.mode,
		_machine.roll,
		pager.bar(),
		pager.bars(),
		pager.length(),
		pager.first_step(),
		pager.sets_length,
		pager.section(),
		music.playing,
		pager.step() if playing else -1,
		_beat() if not _machine.is_recording() else 0.0,
		_machine.is_recording(),
		_machine.is_armed(),
		_machine.knobs.index(track),
		_machine.knobs.first,
		on.get_instance_id() if on != null else 0,
		says(),
	]
	for index: int in _machine.tracks():
		said.append(music.is_audible(index))
		said.append(music.track_step(index) if playing else -1)
	for slot: int in DrumKnobs.SLOTS:
		var dial: Dial = _machine.knobs.dial(track, slot)
		said.append(dial.get_instance_id() if dial != null else 0)
		said.append(dial.position() if dial != null and dial.available() else -1.0)
	var slot_of: GearSlot = _machine.slot
	# The red button's question runs out, and the slot's words come and go:
	# every frame while either is up.
	if _machine.is_wiping() or (slot_of != null and slot_of.says_something()):
		said.append(Time.get_ticks_msec())
	return hash(said)


## Where the light of a playing loop is in its fade, in steps of the beat
## (`KeyboardScreen.BEAT_STEPS`); steady while calm or stopped.
func _beat() -> float:
	if not _heads():
		return 0.0
	var steps: float = KeyboardScreen.BEAT_STEPS
	return floorf(_machine.music.beat_phase * steps) / steps


## Whether the playheads are drawn: while it plays, unless it goes with the
## music cheaply (`Instrument.calm`: the picture changes on the bar alone).
func _heads() -> bool:
	return _machine.music.playing and not _machine.calm


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var mine: Track = _machine.music.song.tracks[_machine.track()]
	_draw_header(mine)
	_draw_map()
	_draw_focus()
	_draw_status(mine)
	for slot: int in DrumKnobs.SLOTS:
		_draw_cell(slot, mine)
	if _machine.is_wiping():
		_machine.wipe.draw_warning(self, WARNING, _machine.wipe_question(), BIG, MEDIUM)
	elif _machine.slot != null:
		_machine.slot.draw(self, WARNING, BIG, MEDIUM)


## The two lines about what the hand is on: its name, and what it is set to
## or what it does.
func focus_lines() -> PackedStringArray:
	var at: Vector2i = _machine.shown_hit()
	var on: GearPart = _machine.active if _machine.active != null else _machine.hovered
	var knob: GearKnob = on as GearKnob
	var lines: PackedStringArray = PackedStringArray(["WRITE HITS", "click a pad, drag: louder"])
	if _machine.is_wiping():
		return PackedStringArray([_machine.wipe_question(), _machine.wipe.how()])
	if _machine.mode != DrumMachine.HITS:
		lines = PackedStringArray([_mode_name(), "click a hit, drag, wheel"])
	if _machine.pager.sets_length:
		lines = PackedStringArray(
			["LENGTH  %s" % _bars(_machine.pager.bars()), "a BAR: all drums, a pad: one"]
		)
		if on != null and on.kind == DrumMachine.STEP and on.index < _machine.tracks().size():
			# A pad of a row: that drum alone loops to there (iteration 16,
			# package D).
			var to: Vector2i = _machine.place_of(on)
			var called: String = _machine.music.song.tracks[to.x].title
			return PackedStringArray(
				["%s  %s" % [called, _steps(to.y + 1)], "press: it loops that long"]
			)
	if at != DrumMachine.NO_HIT:
		var note: Note = _machine.writer.hit(at.x, at.y)
		var values: PackedStringArray = PackedStringArray()
		for field: int in BeatWriter.FIELDS:
			var amount: int = BeatWriter.value(note, field as BeatWriter.Field)
			values.append(BeatWriter.describe(field as BeatWriter.Field, amount))
		lines = PackedStringArray([_place(at), "   ".join(values)])
	elif knob != null and (knob.dial == null or not knob.dial.available()):
		lines = PackedStringArray(["KNOB", "choose a hit first"])
	elif knob != null:
		lines = PackedStringArray([knob.dial.label.to_upper(), knob.dial.text()])
	elif on != null and on.kind == DrumMachine.STEP:
		lines = PackedStringArray([_place(_machine.place_of(on)), "empty: press for a hit"])
	elif on != null:
		lines = _told(on)
	elif _machine.is_armed():
		lines = PackedStringArray(["CLEAR?", "press CLEAR again"])
	return lines


## Everything the screen says about what the hand is on, as one line.
func says() -> String:
	return "  ".join(focus_lines())


## What the line over the loop in small says: the section it writes into.
## For tests, which cannot see the screen.
func section_line() -> String:
	return "SECTION %s" % _machine.pager.section()


## How many steps the small picture of the loop is wide: four bars, or
## eight for a loop longer than four.
func map_steps() -> int:
	return Song.MAX_STEPS if _machine.pager.length() > Song.MAX_STEPS / 2 else Song.MAX_STEPS / 2


## Where a hit of the pattern is drawn in the small picture of the pattern.
func map_box(voice: int, step: int) -> Rect2:
	var column: float = MAP.size.x / map_steps()
	var lane: float = MAP.size.y / DrumBody.VOICES
	return Rect2(
		MAP.position.x + step * column,
		MAP.end.y - (voice + 1) * lane + 1.0,
		maxf(column - 1.0, 2.0),
		lane - 2.0
	)


## "SNARE 2.3.1": the voice, and the bar, beat and sixteenth of a step.
func _place(at: Vector2i) -> String:
	return (
		"%s  %d.%d.%d"
		% [
			_machine.music.song.tracks[at.x].title,
			at.y / Song.STEPS_PER_BAR + 1,
			(at.y % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT + 1,
			at.y % Song.STEPS_PER_BEAT + 1
		]
	)


func _mode_name() -> String:
	return "HITS" if _machine.mode == DrumMachine.HITS else BeatWriter.NAMES[_machine.mode]


## What a button or a pad that is not a step is, and how it stands.
func _told(on: GearPart) -> PackedStringArray:
	var entry: String = TOLD.get(on.id, TOLD.get(String(on.kind), "|"))
	var lines: PackedStringArray = entry.split("|")
	var tracks: Array[int] = _machine.tracks()
	match on.kind:
		DrumMachine.MODE:
			lines[0] = BeatWriter.NAMES[on.index]
		DrumMachine.BAR:
			lines[0] = "BAR %d" % (on.index + 1)
			if _machine.pager.sets_length:
				lines[1] = "press: the pattern is %s" % _bars(on.index + 1).to_lower()
		DrumMachine.VOICE, DrumMachine.MUTE, DrumMachine.SOLO:
			if on.index < tracks.size():
				var drum: Track = _machine.music.song.tracks[tracks[on.index]]
				lines[0] = "%s  %s" % [lines[0], drum.title]
				if on.kind == DrumMachine.VOICE and drum.length != _machine.pager.length():
					lines[1] = "its own loop: %s" % _steps(drum.length).to_lower()
	if on.id == BarPager.LENGTH_ID:
		lines[0] = "LENGTH  %s" % _bars(_machine.pager.bars())
	elif on.id == "roll":
		lines[0] = "ROLL  %s" % _roll_rate()
	elif on.id == "fill":
		lines[0] = "FILL  %d steps" % int(_machine.music.get_param("fill_length"))
	return lines


## "1 BAR", "3 BARS".
func _bars(count: int) -> String:
	return "%d %s" % [count, "BAR" if count == 1 else "BARS"]


## A drum's own loop: "3 STEPS", "1 STEP", and in whole bars "2 BARS".
func _steps(count: int) -> String:
	if count % Song.STEPS_PER_BAR == 0:
		return _bars(count / Song.STEPS_PER_BAR)
	return "%d %s" % [count, "STEP" if count == 1 else "STEPS"]


## How fast a roll is, as the engine calls it: "1/16".
func _roll_rate() -> String:
	return Param.choice(
		_machine.music.param_info("roll_rate"), _machine.music.get_param("roll_rate")
	)


func _draw_header(mine: Track) -> void:
	var song: Song = _machine.music.song
	var chip: Rect2 = Rect2(MARGIN, 4.0, 118.0, 27.0)
	Gear.fill(self, chip, mine.color, 6)
	Gear.text(self, chip.grow(-3.0), mine.title, BIG, Gear.DARK_TEXT)
	var sound: String = mine.patch if not mine.patch.is_empty() else "no name"
	_left(Rect2(132.0, 4.0, 150.0, 27.0), sound, MEDIUM, mine.color)
	var kit: String = song.kit if not song.kit.is_empty() else "no kit"
	_left(Rect2(288.0, 4.0, 78.0, 27.0), kit, SMALL, Gear.WARN)
	var tempo: String = ParamDial.format(_machine.music.param_info("tempo"), song.tempo)
	_left(Rect2(370.0, 4.0, 84.0, 27.0), tempo, SMALL, Gear.TEXT)
	var bar: String = "BAR %d/%d" % [_machine.pager.bar() + 1, _machine.pager.bars()]
	var lengthening: bool = _machine.pager.sets_length
	var bar_tint: Color = BarPager.LENGTH_COLOR if lengthening else Gear.TEXT
	_left(Rect2(456.0, 4.0, 78.0, 27.0), bar, SMALL, bar_tint)
	var light: Color = Gear.RING
	if _machine.is_recording():
		light = Gear.RECORD
	elif _machine.music.playing:
		light = Color(Gear.GO, 1.0 - 0.6 * _beat())
	draw_circle(Vector2(WIDTH - 15.0, 17.0), 7.0, light)
	draw_line(Vector2(0.0, HEADER.end.y), Vector2(WIDTH, HEADER.end.y), LINE, 1.0)


## The whole pattern in small: a row a voice, the kick lowest, as on the
## pads; over it, the section it is the loop of.
func _draw_map() -> void:
	BarPager.draw_section(self, SECTION_LINE, _machine.pager.section(), SMALL - 3, SMALL)
	var song: Song = _machine.music.song
	var loop: int = _machine.pager.length()
	var column: float = MAP.size.x / map_steps()
	draw_rect(MAP, Color(0.0, 0.0, 0.0, 0.5))
	# As far as the pattern goes the picture is a little lighter.
	draw_rect(Rect2(MAP.position, Vector2(loop * column, MAP.size.y)), IN_PATTERN)
	var shown: float = MAP.position.x + _machine.pager.first_step() * column
	draw_rect(Rect2(shown, MAP.position.y, Song.STEPS_PER_BAR * column, MAP.size.y), SHOWN_BAR)
	var lane: float = MAP.size.y / DrumBody.VOICES
	var chosen: float = MAP.end.y - (_machine.voice + 1) * lane
	draw_rect(Rect2(MAP.position.x, chosen, loop * column, lane), SHOWN_BAR)
	for step: int in range(0, loop + 1, Song.STEPS_PER_BAR):
		var x: float = MAP.position.x + step * column
		draw_line(Vector2(x, MAP.position.y), Vector2(x, MAP.end.y), LINE, 1.0)
	var tracks: Array[int] = _machine.tracks()
	for voice: int in mini(tracks.size(), DrumBody.VOICES):
		var track: Track = song.tracks[tracks[voice]]
		var heard: bool = _machine.music.is_audible(tracks[voice])
		var own: int = mini(track.length, loop)
		if own < loop:
			# A drum with a loop of its own (iteration 16, package D): dark
			# past it, its own playhead a tick in its lane.
			var lane_box: Rect2 = map_box(voice, own)
			lane_box.size.x = (loop - own) * column
			draw_rect(lane_box, Color(0.0, 0.0, 0.0, 0.55))
			if _heads():
				var at: Rect2 = map_box(voice, _machine.music.track_step(tracks[voice]))
				draw_rect(Rect2(at.position, Vector2(2.0, at.size.y)), Color.WHITE)
		for note: Note in track.notes:
			if note.step >= own:
				continue
			var strength: float = 0.45 + 0.55 * note.velocity / float(Note.MAX_VELOCITY)
			var color: Color = (track.color if heard else DrumLights.MUTED) * strength
			color.a = 1.0 if note.chance >= Note.MAX_CHANCE else 0.55
			draw_rect(map_box(voice, note.step), color)
	if _heads():
		var head: float = MAP.position.x + (_machine.pager.step() + 0.5) * column
		draw_line(Vector2(head, MAP.position.y), Vector2(head, MAP.end.y), Color.WHITE, 2.0)


## What the hand is on: a hit with its four values, each in the colour of its
## button, or two lines about a button or a knob.
func _draw_focus() -> void:
	var lines: PackedStringArray = focus_lines()
	var at: Vector2i = _machine.shown_hit()
	var title: Rect2 = Rect2(FOCUS.position, Vector2(FOCUS.size.x, 30.0))
	if at == DrumMachine.NO_HIT:
		_left(title, lines[0], BIG, Gear.TEXT)
		var told: Rect2 = Rect2(FOCUS.position + Vector2(0.0, 34.0), Vector2(FOCUS.size.x, 28.0))
		_left(told, lines[1], MEDIUM, Gear.ACCENT)
		return
	var track: Track = _machine.music.song.tracks[at.x]
	_left(title, lines[0], BIG, track.color)
	var note: Note = _machine.writer.hit(at.x, at.y)
	var width: float = FOCUS.size.x / BeatWriter.FIELDS
	for field: int in BeatWriter.FIELDS:
		var tile: Rect2 = Rect2(
			FOCUS.position.x + field * width, FOCUS.position.y + 32.0, width - 6.0, 58.0
		)
		var tint: Color = DrumLights.FIELD_COLORS[field]
		var on_pads: bool = _machine.mode == field
		Gear.fill(self, tile, Color(tint, 0.3 if on_pads else 0.1), 5)
		var name_line: Rect2 = Rect2(
			tile.position + Vector2(3.0, 2.0), Vector2(tile.size.x - 6.0, 24.0)
		)
		Gear.text(self, name_line, BeatWriter.NAMES[field], SMALL, tint)
		var amount: int = BeatWriter.value(note, field as BeatWriter.Field)
		var value_line: Rect2 = Rect2(
			tile.position + Vector2(3.0, 28.0), Vector2(tile.size.x - 6.0, 28.0)
		)
		var said: String = BeatWriter.describe(field as BeatWriter.Field, amount)
		Gear.text(self, value_line, said, MEDIUM)


## The line over the knobs' places: which voice and page they are on, and
## what the pads show.
func _draw_status(mine: Track) -> void:
	var track: int = _machine.track()
	var page: String = (
		"%s KNOBS  %s  %d/%d"
		% [
			mine.title,
			_machine.knobs.title(track),
			_machine.knobs.index(track) + 1,
			_machine.knobs.count(track)
		]
	)
	_left(Rect2(STATUS.position, Vector2(330.0, STATUS.size.y)), page, SMALL, DIM)
	var pads: String = "PADS: %s" % _mode_name()
	if mine.length != _machine.pager.length():
		pads = "%s LOOPS %s  %s" % [mine.title, _steps(mine.length), pads]
	if _machine.pager.sets_length:
		pads = "LENGTH: A BAR, OR A PAD"
	elif _machine.is_armed():
		pads = "CLEAR %s? AGAIN" % mine.title
	elif _machine.is_recording() and _machine.roll and _roll_rate() == UNWRITTEN_RATE:
		pads = "%s ROLLS: NOT WRITTEN" % UNWRITTEN_RATE
	elif _machine.is_recording():
		pads = "RECORDING" if _machine.music.playing else "REC ARMED: PLAY"
	var tint: Color = Gear.TEXT
	if _machine.pager.sets_length:
		tint = BarPager.LENGTH_COLOR
	elif _machine.is_armed() or _machine.is_recording():
		tint = Gear.WARN
	elif _machine.mode != DrumMachine.HITS:
		tint = DrumLights.FIELD_COLORS[_machine.mode]
	var right: Rect2 = Rect2(
		STATUS.position + Vector2(336.0, 0.0), STATUS.size - Vector2(336.0, 0.0)
	)
	Gear.text(self, right, pads, SMALL, tint, HORIZONTAL_ALIGNMENT_RIGHT)


## One knob's place: its name and its value side by side, and a bar under
## them.
func _draw_cell(slot: int, mine: Track) -> void:
	var width: float = CELLS.size.x / 4.0
	var height: float = CELLS.size.y / 2.0
	var cell: Rect2 = Rect2(
		CELLS.position.x + (slot % 4) * width, CELLS.position.y + (slot / 4) * height, width, height
	)
	draw_line(cell.position, Vector2(cell.end.x, cell.position.y), LINE, 1.0)
	draw_line(cell.position, Vector2(cell.position.x, cell.end.y), LINE, 1.0)
	var dial: Dial = _machine.knobs.dial(_machine.track(), slot)
	if dial == null:
		return
	var tint: Color = mine.color if _machine.knobs.first else Gear.group_tint(dial.group)
	# The place of the knob under the hand is lit, so that it is plain which
	# knob is which.
	var on: GearPart = _machine.active if _machine.active != null else _machine.hovered
	if on != null and on.id == "knob:%d" % slot:
		draw_rect(cell.grow(-1.0), Color(tint, 0.28))
	var inner: Rect2 = cell.grow_individual(-6.0, 0.0, -6.0, 0.0)
	var half: Vector2 = Vector2(inner.size.x * 0.42, 28.0)
	_left(Rect2(inner.position + Vector2(0.0, 2.0), half), dial.label, SMALL, tint)
	var value: Rect2 = Rect2(
		inner.position + Vector2(half.x, 2.0), Vector2(inner.size.x - half.x, 28.0)
	)
	Gear.text(self, value, dial.text(), MEDIUM, Gear.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	var track: Rect2 = Rect2(inner.position + Vector2(0.0, 31.0), Vector2(inner.size.x, 5.0))
	draw_rect(track, Gear.RING)
	var filled: float = track.size.x * clampf(dial.position(), 0.0, 1.0)
	draw_rect(Rect2(track.position, Vector2(filled, track.size.y)), tint)


func _left(rect: Rect2, string: String, font_size: int, color: Color) -> void:
	Gear.text(self, rect, string, font_size, color, HORIZONTAL_ALIGNMENT_LEFT)
