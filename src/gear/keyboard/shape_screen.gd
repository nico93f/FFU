class_name ShapeScreen
extends Control
## What a synthesizer's SHAPE page shows on its big screen (iteration 15,
## package D), where `ShapeLayout` says: every knob of its sound in the
## sections a synthesizer has (`SynthSections`), each section a box in its
## colour with a picture that follows its knobs (`SynthPictures`): the
## oscillators' waves, the wave they make together, the wavetable's frames,
## the filter's curve (any type, the vowel's formants: the engine's own), the
## drive's shape, the envelopes, the LFOs' waves, the level. The filter's
## type and the drive's shape are rows of buttons over their pictures as
## well as knobs; on the vowel filter the cutoff is called VOWEL and says
## which. The section the panel's eight knobs are on is marked KNOBS.
##
## Iteration 16, package B: the envelopes share a box by tabs (AMP, FILTER,
## ENV 2, WAVE) as the LFOs share another (LFO 1, LFO 2, WAVE LFO); the
## matrix's box, MODULATION, is `ShapeRoutes`'; and every knob a route moves
## has a ring round it in its source's colour, as far as the route reaches.
##
## In pieces (`ScreenPiece`): a box is drawn again only when a knob it shows
## (or one its picture follows, or a route) turns, its tab changes, or one
## of its spots is pointed at; the line over the page when what it says
## changes; the background and the foot once. What moves by itself (where
## the LFOs are, where the wavetable is read, the level, the noodles and the
## rings' dots) is drawn over it every frame by `ShapeOverlay`.

const BACK: Color = Color(0.02, 0.024, 0.04)
const BOX: Color = Color(0.055, 0.06, 0.085)
const MEDIUM: int = 19
const SMALL: int = 14
const TINY: int = 12
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
## How many of a wavetable's frames are drawn behind the one read.
const FRAMES_SHOWN: int = 10
const FRAME_POINTS: int = 64
## How many points the drive's shape is drawn with.
const DRIVE_POINTS: int = 65
## The sections that act only on the wavetable, and an oscillator's wave
## that reads it.
const WAVE_ONLY: Array[String] = ["wave", "wave_env", "wave_lfo"]
const TABLE: int = SynthPictures.TABLE
## The knobs every box follows: the routes (a ring on any knob), and the two
## knobs that ring the cutoff.
const ROUTED: Array[String] = [
	"mod1_source",
	"mod1_target",
	"mod1_amount",
	"mod2_source",
	"mod2_target",
	"mod2_amount",
	"mod3_source",
	"mod3_target",
	"mod3_amount",
	"mod4_source",
	"mod4_target",
	"mod4_amount",
	"filter_env",
	"lfo_filter",
]
## The knobs a section's picture follows besides its own.
const FOLLOWS: Dictionary[String, Array] = {
	"osc1": ["wave_table", "wave_position", "wave_snap"],
	"osc2": ["wave_table", "wave_position", "wave_snap"],
	"sub":
	[
		"osc1_shape",
		"osc1_level",
		"osc1_semi",
		"osc1_detune",
		"wave_table",
		"wave_position",
		"wave_snap"
	],
	"colour":
	[
		"osc1_shape",
		"osc1_level",
		"osc1_semi",
		"osc1_detune",
		"osc2_shape",
		"osc2_level",
		"osc2_semi",
		"osc2_detune",
		"osc2_table",
		"sub_level",
		"sub_octave",
		"sub_shape",
		"wave_table",
		"wave_position",
		"wave_snap"
	],
	"wave": ["osc1_shape", "osc2_shape"],
	"wave_env": ["osc1_shape", "osc2_shape"],
	"wave_lfo": ["osc1_shape", "osc2_shape"],
	"lfo": ["song_tempo"],
	"lfo2": ["song_tempo"],
}

## A wavetable's frames as drawn, by table.
static var _tables: Dictionary[int, Array] = {}

var over: ShapeOverlay

var _keyboard: SynthKeyboard
var _pieces: Array[ScreenPiece] = []
## Every knob of the track, read again when the song changes.
var _values: Dictionary = {}
var _read_at: int = -1
## The knobs drawn where they move by themselves, as last followed.
var _moving: Dictionary = {}


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	_add(_says_state, _draw_says)
	for box: String in ShapeLayout.box_ids():
		_add(_box_state.bind(box), _draw_box.bind(box))
	_add(_sound_state, _draw_sound_box)
	over = ShapeOverlay.new(keyboard)
	over.size = Vector2(BigLayout.PIXELS)
	add_child(over)


## What drawing it has taken, all told, in millionths of a second, and how
## many pieces were drawn (for measuring: `dev/chords.gd`); the layer of
## what moves apart.
func spent() -> Vector2i:
	var found: Vector2i = Vector2i.ZERO
	for piece: ScreenPiece in _pieces:
		found += Vector2i(piece.spent_usec, piece.draws)
	return found


func _add(state: Callable, paint: Callable) -> void:
	var piece: ScreenPiece = ScreenPiece.new(state, paint)
	piece.size = Vector2(BigLayout.PIXELS)
	_pieces.append(piece)
	add_child(piece)


## The knobs read again, once a frame at most, when the song has changed
## (before the pieces ask: a node is run before its children).
func _process(_delta: float) -> void:
	var music: SongPlayer = _keyboard.music
	var now: int = hash([music.revision, music.song.get_instance_id(), _keyboard.track])
	if now != _read_at:
		_read_at = now
		_values.clear()
		_moving = {}
		for info: Dictionary in music.describe()["tracks"][_keyboard.track]["params"]:
			_values[info["name"]] = music.get_param(info["name"], _keyboard.track)
		_values["song_tempo"] = music.song.tempo
	_follow_moving(music)


## The knobs that move by themselves now (iteration 16, package E: a hand,
## the section's lane or a recording, `SongPlayer.moving_knobs`) are drawn
## where they are heard, every frame; one that stops is the song's again.
func _follow_moving(music: SongPlayer) -> void:
	var moving: Dictionary = music.moving_knobs(_keyboard.track)
	if moving.is_empty() and _moving.is_empty():
		return
	for param: String in _moving:
		if not moving.has(param):
			_values[param] = music.get_param(param, _keyboard.track)
	for param: String in moving:
		_values[param] = moving[param]
	_moving = moving


## The track's knobs as the page last read them, by engine name (for what
## is drawn over it).
func values() -> Dictionary:
	return _values


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	_draw_footer()


func _ready_to_draw() -> bool:
	return _keyboard.big.shape.dial("cutoff") != null and not _values.is_empty()


# --- the line over the page ---


func _says_state() -> int:
	return hash([_keyboard.big.said(), _keyboard.big.shape.says(_keyboard.hovered)])


func _draw_says(on: CanvasItem) -> void:
	var line: Rect2 = ShapeLayout.SAYS
	Gear.fill(on, line, Color(1.0, 1.0, 1.0, 0.05), 6)
	var said: String = _keyboard.big.said()
	if said.is_empty():
		said = _keyboard.big.shape.says(_keyboard.hovered)
	var words: Rect2 = line.grow_individual(-12.0, 0.0, -12.0, 0.0)
	Gear.text(on, words, said, MEDIUM, Gear.ACCENT, HORIZONTAL_ALIGNMENT_LEFT)


# --- a box ---


## A box's state: the section its tabs show, that section's, the tabs'
## hover, the routes' (rings on any knob), and the matrix's spots.
func _box_state(box: String) -> int:
	var shown: String = _keyboard.big.shape.shown(box)
	var state: Array = [shown, _section_state(SynthSections.section(shown))]
	for tabbed: String in SynthSections.TABS.get(box, []):
		state.append(_lit("%s:%s" % [ShapeLayout.TAB_ID, tabbed]))
	if box == ShapeRoutes.SECTION:
		state.append(_routes_lit())
	for param: String in ROUTED:
		state.append(_values.get(param, 0.0))
	return hash(state)


func _draw_box(on: CanvasItem, box: String) -> void:
	_draw_section(on, SynthSections.section(_keyboard.big.shape.shown(box)), box)


## Whether a spot is pointed at (1), held (2, 3), or neither (0).
func _lit(id: String) -> int:
	var part: GearPart = _keyboard.part(id)
	return 0 if part == null else int(part.hovered) + 2 * int(part.held)


## The matrix's spots that are pointed at or held, by id.
func _routes_lit() -> Dictionary:
	var found: Dictionary = {}
	var ids: Array[String] = []
	ids.assign(ShapeRoutes.spots().keys())
	for param: String in SynthSections.section(ShapeRoutes.SECTION)[2]:
		ids.append("%s:%s" % [ShapeLayout.PARAM_ID, param])
	for id: String in ids:
		var state: int = _lit(id)
		if state > 0:
			found[id] = state
	return found


# --- a section ---


func _section_state(each: Array) -> int:
	var id: String = each[0]
	var read: Array = []
	var shown: Array[String] = []
	shown.assign(each[2])
	shown.append_array(FOLLOWS.get(id, []))
	for param: String in shown:
		read.append(_values.get(param, 0.0))
	var shape: SynthShape = _keyboard.big.shape
	var lit: Array[int] = []
	for param: String in each[2]:
		var part: GearPart = _keyboard.part("%s:%s" % [ShapeLayout.PARAM_ID, param])
		var state: int = 0 if part == null else int(part.hovered) + 2 * int(part.held)
		var dial: ParamDial = shape.dial(param)
		var moving: int = dial.moving() if dial != null else 0
		lit.append(state + 4 * int(shape.touched == param) + 8 * moving)
	var picture: GearPart = _keyboard.part("%s:%s" % [ShapeLayout.PICTURE_ID, id])
	if picture != null:
		lit.append(int(picture.hovered) + 2 * int(picture.held))
	if SynthSections.CHOOSERS.has(id):
		var held: Array = SynthSections.CHOOSERS[id]
		for value: int in int(held[1]):
			var button: GearPart = _keyboard.part(_chooser_id(held[0], value))
			lit.append(0 if button == null else int(button.hovered) + 2 * int(button.held))
	return hash([read, lit, id in _panel_sections(), shape.dial("cutoff") != null])


func _draw_section(on: CanvasItem, each: Array, box_id: String) -> void:
	if not _ready_to_draw():
		return
	var values: Dictionary = _values
	var id: String = each[0]
	var box: Rect2 = ShapeLayout.boxes()[id]
	var tint: Color = SynthSections.tint_of(id)
	var on_panel: bool = id in _panel_sections()
	# The wavetable's sections do nothing while no oscillator reads it.
	var idle: bool = (
		id in WAVE_ONLY and not TABLE in [int(values["osc1_shape"]), int(values["osc2_shape"])]
	)
	if idle:
		tint = tint.lerp(Color(0.45, 0.47, 0.52), 0.7)
	Gear.fill(on, box, BOX, 8)
	Gear.outline(on, box, Color(tint, 0.55 if on_panel else 0.25), 8, 2 if on_panel else 1)
	if SynthSections.TABS.has(box_id):
		_draw_tabs(on, box_id, id)
	else:
		var title: Rect2 = Rect2(
			box.position + Vector2(10.0, 2.0), Vector2(box.size.x - 20.0, ShapeLayout.TITLE)
		)
		Gear.text(on, title, each[1], SMALL + 1, tint, HORIZONTAL_ALIGNMENT_LEFT)
	if id == ShapeRoutes.SECTION:
		var hint: Rect2 = Rect2(
			Vector2(box.position.x + 130.0, box.position.y + 2.0),
			Vector2(box.size.x - 140.0 - (70.0 if on_panel else 0.0), ShapeLayout.TITLE)
		)
		Gear.text(on, hint, "DRAG A JACK ONTO A KNOB", TINY - 1, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	if on_panel:
		var tag: Rect2 = Rect2(Vector2(box.end.x - 66.0, box.position.y + 5.0), Vector2(58.0, 20.0))
		Gear.fill(on, tag, tint, 4)
		Gear.text(on, tag, "KNOBS", TINY - 1, Gear.DARK_TEXT)
	if id == ShapeRoutes.SECTION:
		ShapeRoutes.draw(on, values, _keyboard.music, _routes_lit(), tint)
		return
	var picture: Rect2 = ShapeLayout.picture(id)
	if picture.has_area():
		_draw_picture(on, id, each[3], picture, tint)
	if SynthSections.CHOOSERS.has(id):
		_draw_chooser(on, SynthSections.CHOOSERS[id], tint)
	if idle and picture.has_area():
		on.draw_rect(picture, Color(BOX, 0.72))
		var words: Rect2 = Rect2(
			picture.position.x, picture.get_center().y - 30.0, picture.size.x, 20.0
		)
		Gear.text(on, words, "OFF", SMALL + 2, Color(Gear.TEXT, 0.8))
		words.position.y += 24.0
		Gear.text(on, words, "SET AN OSC WAVE", TINY, Color(Gear.TEXT, 0.6))
		words.position.y += 18.0
		Gear.text(on, words, "TO WAVETABLE", TINY, Color(Gear.TEXT, 0.6))
	for param: String in each[2]:
		_draw_knob(on, param, tint)


func _draw_picture(on: CanvasItem, id: String, kind: int, rect: Rect2, tint: Color) -> void:
	var values: Dictionary = _values
	var pointed: GearPart = _keyboard.part("%s:%s" % [ShapeLayout.PICTURE_ID, id])
	if pointed != null and (pointed.hovered or pointed.held):
		Gear.outline(on, rect.grow(2.0), Color(tint, 0.7), 4, 1)
	match kind:
		SynthSections.Picture.WAVE:
			var number: int = 1 if id == "osc1" else 2
			var osc: String = "osc%d" % number
			var shape: int = int(values[osc + "_shape"])
			var level: float = maxf(values[osc + "_level"], 0.15)
			var spread: float = clampf(_cycles(number), 0.25, 16.0)
			SynthPictures.wave(on, rect, shape, level, tint, spread, _frame_of(number))
			var named: String = Param.choice(_info(osc + "_shape"), shape).to_upper()
			if shape == TABLE:
				named = Param.choice(_info("wave_table"), _table_of(number)).to_upper()
			var copies: int = int(values["wave_unison" if number == 1 else "osc2_unison"])
			if copies > 1:
				named += "   UNISON %d" % copies
			_caption(on, rect, named, tint)
		SynthSections.Picture.SUB:
			# OSC 1 faint behind, the sub under it as many cycles fewer.
			var first: int = int(values["osc1_shape"])
			var behind: float = clampf(_cycles(1), 0.25, 16.0)
			SynthPictures.wave(on, rect, first, 0.45, Color(tint, 0.55), behind, _frame_of(1))
			var level: float = values["sub_level"]
			var down: int = int(values["sub_octave"]) + 1
			var sub_wave: int = SynthPictures.SQUARE if values["sub_shape"] >= 0.5 else 0
			var cycles: float = 2.0 / pow(2.0, down)
			if level > 0.0:
				SynthPictures.trace(on, rect, sub_wave, maxf(level, 0.15), tint, cycles)
			var words: String = "OFF"
			if level > 0.0:
				words = (
					"%s, %d %s DOWN"
					% [
						"SQUARE" if sub_wave == SynthPictures.SQUARE else "SINE",
						down,
						"OCTAVE" if down == 1 else "OCTAVES"
					]
				)
			_caption(on, rect, words, tint)
		SynthSections.Picture.MIX:
			SynthPictures.mix(on, rect, values, [_frame_of(1, true), _frame_of(2, true)], tint)
			var mixed: String = "THE TWO TOGETHER"
			if values["sub_level"] > 0.0:
				mixed = "THE TWO AND THE SUB"
			_caption(on, rect, mixed, tint)
		SynthSections.Picture.TABLE:
			var table: int = int(values["wave_table"])
			var position: float = _snapped(table, values["wave_position"])
			SynthPictures.table(on, rect, _table(table), _frame_of(1), position, -1.0, tint)
			var named: String = Param.choice(_info("wave_table"), table).to_upper()
			if values["wave_snap"] >= 0.5:
				named += "   SNAPS TO ITS FRAMES"
			_caption(on, rect, named, tint)
		SynthSections.Picture.CURVE:
			SynthPictures.curve(on, rect, _keyboard.music, values, tint)
			var type: int = int(values["filter_type"])
			var named: String = Param.choice(_info("filter_type"), type).to_upper()
			if type == SynthSections.VOWEL_FILTER:
				var vowel: String = SynthSections.vowel_of(_travel("cutoff"))
				_caption(on, rect, "VOWEL %s   DRAG: THE VOWEL ACROSS, NARROWER UP" % vowel, tint)
			else:
				var slope: String = Param.choice(_info("filter_slope"), values["filter_slope"])
				_caption(
					on, rect, "%s %s   DRAG: CUTOFF ACROSS, RESONANCE UP" % [named, slope], tint
				)
		SynthSections.Picture.DRIVE:
			var amount: float = values["drive"]
			var points: PackedFloat32Array = _keyboard.music.drive_curve(
				amount, values["drive_shape"], DRIVE_POINTS
			)
			SynthPictures.drive(on, rect, points, tint if amount > 0.0 else Color(tint, 0.45))
			var where: String = Param.choice(_info("drive_place"), values["drive_place"])
			_caption(on, rect, where.to_upper() if amount > 0.0 else "OFF", tint)
		SynthSections.Picture.ENVELOPE:
			# Delay, attack, hold, decay, sustain, release.
			var names: Array = SynthSections.section(id)[2]
			var travels: Array[float] = [_travel(names[1]), _travel(names[3]), _travel(names[5])]
			SynthPictures.envelope(
				on,
				rect,
				travels,
				values[names[4]],
				tint,
				_travel(names[0]) if values[names[0]] > 0.0 else 0.0,
				_travel(names[2]) if values[names[2]] > 0.0 else 0.0
			)
			var waits: String = _waits(values[names[0]], values[names[2]])
			if not waits.is_empty():
				# Along the foot, where the curve is low by the end.
				var foot: Rect2 = Rect2(
					Vector2(rect.position.x, rect.end.y - 22.0), Vector2(rect.size.x - 6.0, 16.0)
				)
				Gear.text(on, foot, waits, TINY - 1, Color(tint, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
		SynthSections.Picture.LFO:
			var prefix: String = {"lfo": "lfo_", "lfo2": "lfo2_"}.get(id, "wave_lfo_")
			var lfo_shape: int = int(values[prefix + "shape"])
			var named: String = Param.choice(_info(prefix + "shape"), lfo_shape).to_upper()
			if id == "wave_lfo":
				SynthPictures.lfo(on, rect, lfo_shape, tint)
				_caption(on, rect, named, tint)
				return
			var start: float = values[prefix + "phase"] / 360.0
			var seconds: float = SynthPictures.cycle_seconds(
				values[prefix + "rate"], int(values[prefix + "sync"]), values["song_tempo"]
			)
			var comes_in: Vector2 = Vector2(values[prefix + "delay"], values[prefix + "fade"])
			SynthPictures.lfo(on, rect, lfo_shape, tint, start, comes_in / maxf(seconds, 0.001))
			var each_note: bool = values[prefix + "trigger"] >= 0.5
			_caption(on, rect, "%s   %s" % [named, "EACH NOTE" if each_note else "FREE"], tint)
		SynthSections.Picture.METER:
			SynthPictures.meter(on, rect, 0.0, tint)


func _draw_knob(on: CanvasItem, param: String, tint: Color) -> void:
	var dial: ParamDial = _keyboard.big.shape.dial(param)
	if dial == null:
		return
	var cell: Rect2 = ShapeLayout.cell(param)
	var part: GearPart = _keyboard.part("%s:%s" % [ShapeLayout.PARAM_ID, param])
	var hot: bool = part != null and (part.hovered or part.held)
	var touched: bool = _keyboard.big.shape.touched == param
	if hot or touched:
		Gear.fill(on, cell.grow(-2.0), Color(tint, 0.14 if hot else 0.07), 6)
	var vowel: bool = int(_values.get("filter_type", 0.0)) == SynthSections.VOWEL_FILTER
	var words: Array[String] = SynthSections.words_of(dial, vowel)
	# The slope does nothing on the vowel filter: dimmed.
	var shown: Color = Color(tint, 0.35) if vowel and param == "filter_slope" else tint
	# Recorded by the hand now (iteration 16, package E): in REC's red.
	if dial.moving() == GearKnob.RECORDED:
		shown = Gear.RECORD
	var label: Rect2 = Rect2(cell.position + Vector2(2.0, 2.0), Vector2(cell.size.x - 4.0, 18.0))
	Gear.text(on, label, words[0], TINY, Color(shown, 0.95))
	var center: Vector2 = ShapeLayout.knob_at(param)
	Gear.encoder(on, center, ShapeLayout.KNOB_RADIUS, dial.position(), shown, hot)
	# The routes that move it, each a ring as far as it reaches.
	var spans: PackedFloat32Array = _keyboard.music.describe().get(
		"mod_spans", PackedFloat32Array()
	)
	ShapeRoutes.draw_rings(on, param, center, dial.position(), _values, spans)
	var value: Rect2 = Rect2(Vector2(cell.position.x, center.y + 26.0), Vector2(cell.size.x, 18.0))
	Gear.text(on, value, words[1], TINY + 1, Gear.TEXT if hot or touched else DIM)


## A tabbed box's tabs along its title strip, the one shown lit.
func _draw_tabs(on: CanvasItem, box: String, shown: String) -> void:
	for section: String in SynthSections.TABS[box]:
		var rect: Rect2 = ShapeLayout.tab(section)
		var color: Color = SynthSections.tint_of(section)
		var glow: float = 1.0 if section == shown else 0.0
		var lit: int = _lit("%s:%s" % [ShapeLayout.TAB_ID, section])
		if section != shown and lit > 0:
			glow = 0.3
		Gear.button(on, rect, SynthSections.TAB_WORDS[section], color, glow, TINY)


## What an envelope's delay and hold are, when it has either: "WAITS 0.50 S
## HOLDS 1.00 S".
static func _waits(delay: float, hold: float) -> String:
	var said: PackedStringArray = PackedStringArray()
	if delay > 0.0:
		said.append("WAITS %.2f S" % delay)
	if hold > 0.0:
		said.append("HOLDS %.2f S" % hold)
	return "   ".join(said)


## A chooser's row of buttons over its picture (`held`: its knob and how
## many values): one a value, named by the engine's word for it, the one
## the knob is on lit.
func _draw_chooser(on: CanvasItem, held: Array, tint: Color) -> void:
	var param: String = held[0]
	var now: int = int(_values.get(param, 0.0))
	var info: Dictionary = _info(param)
	for value: int in int(held[1]):
		var part: GearPart = _keyboard.part(_chooser_id(param, value))
		var glow: float = 1.0 if value == now else 0.0
		if part != null and (part.hovered or part.held) and value != now:
			glow = 0.3
		var rect: Rect2 = ShapeLayout.chooser(param, value)
		Gear.button(on, rect, SynthSections.choice_word(info, value), tint, glow, TINY + 1)


static func _chooser_id(param: String, value: int) -> String:
	return "%s:%s:%d" % [ShapeLayout.CHOOSE_ID, param, value]


# --- the sound's own box ---


func _sound_state() -> int:
	var ids: Array[String] = [ShapeLayout.SAVE_ID, ShapeLayout.REVERT_ID, ShapeLayout.SOUNDS_ID]
	var lit: Array[int] = []
	for id: String in ids:
		var part: GearPart = _keyboard.part(id)
		lit.append(0 if part == null else int(part.hovered) + 2 * int(part.held))
	return hash(
		[
			_keyboard.music.song.tracks[_keyboard.track].patch,
			_keyboard.big.sounds.shaped(),
			lit,
			_keyboard.track,
		]
	)


## The sound's own box: its name, whether it was shaped, SAVE AS MINE, AS IT
## WAS, SOUNDS (one over the other since iteration 16's package B made the
## box narrower).
func _draw_sound_box(on: CanvasItem) -> void:
	var box: Rect2 = ShapeLayout.boxes()[ShapeLayout.SOUND_BOX]
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	Gear.fill(on, box, BOX, 8)
	Gear.outline(on, box, Color(mine.color, 0.5), 8, 1)
	var inside: float = box.size.x - 20.0
	var title: Rect2 = Rect2(box.position + Vector2(10.0, 2.0), Vector2(inside, ShapeLayout.TITLE))
	Gear.text(on, title, "THIS SOUND", SMALL + 1, mine.color, HORIZONTAL_ALIGNMENT_LEFT)
	var label: String = mine.patch if not mine.patch.is_empty() else "no name"
	var named: Rect2 = Rect2(box.position + Vector2(10.0, 30.0), Vector2(inside, 30.0))
	Gear.text(on, named, label, 22, mine.color.lerp(Color.WHITE, 0.2), HORIZONTAL_ALIGNMENT_LEFT)
	var shaped: bool = _keyboard.big.sounds.shaped()
	var said: Rect2 = Rect2(box.position + Vector2(10.0, 62.0), Vector2(inside, 18.0))
	Gear.text(
		on,
		said,
		"SHAPED: KNOBS TURNED SINCE IT WAS TAKEN" if shaped else "AS IT WAS TAKEN",
		TINY,
		Gear.WARN if shaped else DIM,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var buttons: Array[Array] = [
		[ShapeLayout.SAVE_ID, "SAVE AS MINE", "CTRL S", Gear.ACCENT],
		[ShapeLayout.REVERT_ID, "AS IT WAS", "", Gear.WARN],
		[ShapeLayout.SOUNDS_ID, "SOUNDS", "M", mine.color],
	]
	for entry: Array in buttons:
		var rect: Rect2 = ShapeLayout.button(entry[0])
		var part: GearPart = _keyboard.part(entry[0])
		var glow: float = 0.0
		if part != null and part.held:
			glow = 1.0
		elif part != null and part.hovered:
			glow = 0.3
		var usable: bool = entry[0] != ShapeLayout.REVERT_ID or shaped
		Gear.fill(on, rect, Gear.BUTTON.lerp(entry[3], glow * 0.85), 6)
		Gear.outline(on, rect, Color(entry[3], 0.4 + 0.4 * glow), 6, 1)
		var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
		var name: Rect2 = Rect2(
			rect.position + Vector2(8.0, 0.0), Vector2(rect.size.x - 80.0, rect.size.y)
		)
		Gear.text(
			on,
			name,
			entry[1],
			SMALL,
			ink if usable else Color(ink, 0.35),
			HORIZONTAL_ALIGNMENT_LEFT
		)
		var keys: Rect2 = Rect2(
			Vector2(rect.end.x - 72.0, rect.position.y), Vector2(64.0, rect.size.y)
		)
		Gear.text(
			on, keys, entry[2], TINY - 1, Color(RollScreen.HINT, 0.7), HORIZONTAL_ALIGNMENT_RIGHT
		)


# --- the foot, and helpers ---


func _draw_footer() -> void:
	var pairs: Array[Array] = [
		["DRAG A KNOB", "up or down"],
		["SHIFT", "fine"],
		["WHEEL", "a step"],
		["DOUBLE CLICK", "back to where it starts"],
		["DRAG A JACK", "onto a knob: it moves it"],
		["CLICK A WAVE", "the next one"],
		["ESC", "back"],
	]
	var font: Font = ThemeDB.fallback_font
	var x: float = ShapeLayout.FOOTER.position.x + 6.0
	var y: float = ShapeLayout.FOOTER.get_center().y + SMALL * 0.36
	for pair: Array in pairs:
		var key: String = pair[0]
		var words: String = pair[1]
		draw_string(font, Vector2(x, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, RollScreen.HINT)
		x += font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 8.0
		draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, DIM)
		x += font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 28.0


static func _caption(on: CanvasItem, rect: Rect2, words: String, tint: Color) -> void:
	var under: Rect2 = Rect2(rect.position + Vector2(6.0, 4.0), Vector2(rect.size.x - 12.0, 16.0))
	Gear.text(on, under, words, TINY - 1, Color(tint, 0.7), HORIZONTAL_ALIGNMENT_LEFT)


func _info(param: String) -> Dictionary:
	return _keyboard.music.param_info(param, _keyboard.track)


func _travel(param: String) -> float:
	var dial: ParamDial = _keyboard.big.shape.dial(param)
	return dial.position() if dial != null else 0.5


## The sections the panel's knobs are on now.
func _panel_sections() -> Array[String]:
	var found: Array[String] = []
	var page: DialBank.Page = _keyboard.pages.page(_keyboard.track)
	for dial: Dial in page.dials:
		var home: String = SynthSections.section_of((dial as ParamDial).name)
		if not home.is_empty() and not home in found:
			found.append(home)
	return found


## The table an oscillator (1 or 2) reads when its wave is the wavetable:
## the track's, or since iteration 16's package C OSC 2's own.
func _table_of(osc: int) -> int:
	var own: int = int(_values.get("osc2_table", 0.0)) if osc == 2 else 0
	return own - 1 if own > 0 else int(_values["wave_table"])


## Where a table is read at the knob's position: the nearest frame's while
## the position snaps to them (package C).
func _snapped(table: int, position: float) -> float:
	var frames: int = _keyboard.music.wave_frames(table)
	if _values.get("wave_snap", 0.0) < 0.5 or frames < 2:
		return position
	return roundf(clampf(position, 0.0, 1.0) * (frames - 1)) / (frames - 1)


## The frame an oscillator's table has at the knob's position (where it
## snaps to, while it does); with `only_read`, none unless its wave is the
## wavetable.
func _frame_of(osc: int, only_read: bool = false) -> PackedFloat32Array:
	if only_read and int(_values["osc%d_shape" % osc]) != SynthPictures.TABLE:
		return PackedFloat32Array()
	var table: int = _table_of(osc)
	var at: float = _snapped(table, _values["wave_position"])
	return _keyboard.music.wave_frame(table, at, FRAME_POINTS)


## How many cycles of an oscillator's wave its picture shows: two at the
## note, more or fewer by its own pitch.
func _cycles(osc: int) -> float:
	var semitones: float = _values["osc%d_semi" % osc] + _values["osc%d_detune" % osc] / 100.0
	return 2.0 * pow(2.0, semitones / 12.0)


## Some of a table's frames, first to last, made once.
func _table(table: int) -> Array:
	if not _tables.has(table):
		var frames: Array = []
		for index: int in FRAMES_SHOWN:
			var at: float = index / float(FRAMES_SHOWN - 1)
			frames.append(_keyboard.music.wave_frame(table, at, FRAME_POINTS))
		_tables[table] = frames
	return _tables[table]
