class_name KeyboardBody
extends Node3D
## The synth keyboard as an object: its stand, its case, three octaves of
## keys, and behind them a panel with the pads, the knobs, the buttons and
## the screen. It builds all of that and lights it; what the parts do is
## `SynthKeyboard`.
##
## Its origin is on the floor in the middle of the instrument, and the player
## stands on the +Z side. The case is a wedge. The keys lie on `deck`, which
## tips a little towards the player: its origin is the middle of the line
## where the keys end and the panel begins, at the height of the key tops,
## and the keys reach from there towards +Z. `panel` is hinged on that line
## and rises more steeply away from the player, so that it faces whoever
## plays; everything on it is placed in its space, where -Z is up the slope
## and +Y out of the surface. The screen stands steeper still.
##
## All measurements are metres. The instrument is built large, to the scale
## of the character's hands and of a pointer that has to hit its buttons.

const KEY_COUNT: int = 37
const WHITE_KEYS: int = 22
## Which of the twelve notes from C are black keys.
const BLACKS: Array[int] = [1, 3, 6, 8, 10]
## From one white key to the next.
const WHITE_PITCH: float = 0.058
const KEY_GAP: float = 0.005
const WHITE_SIZE: Vector3 = Vector3(WHITE_PITCH - KEY_GAP, 0.024, 0.21)
const BLACK_SIZE: Vector3 = Vector3(0.034, 0.02, 0.13)
const BLACK_RISE: float = 0.02

## The key tops above the floor, and how far the deck tips towards the
## player, in radians.
const TOP: float = 0.93
const TILT: float = 0.14
const HALF_WIDTH: float = 0.765
## Where the line between keys and panel is, from the middle of the
## instrument towards the player.
const HINGE_Z: float = 0.12
## The near edge of the case, from that line.
const NEAR_Z: float = WHITE_SIZE.z + 0.022
## The panel: how deep it is up its slope, how much steeper than the deck it
## rises, and how far its near edge stands above the key tops.
const PANEL_DEPTH: float = 0.5
const PANEL_TILT: float = 0.27
const PANEL_Y: float = 0.028
const CASE_DEPTH: float = 0.1

## The rows of the panel, from the keys up.
const STEP_Z: float = -0.05
const KNOB_Z: float = -0.16
const ROW_B_Z: float = -0.29
const ROW_A_Z: float = -0.39
## From a row of buttons to the lettering over it.
const CAPTION: float = 0.044
## The middle of the blocks of buttons left and right of the screen.
const SIDE_X: float = 0.605
const SIDE_PITCH: float = 0.097

const SCREEN_SIZE: Vector2 = Vector2(0.8, 0.3)
const SCREEN_PIXELS: Vector2i = Vector2i(800, 300)
const SCREEN_Z: float = -0.222
## How much steeper than the panel the screen stands.
const SCREEN_TILT: float = 0.45

const BUTTON: Vector3 = Vector3(0.086, 0.01, 0.055)
const SMALL_BUTTON: Vector3 = Vector3(0.06, 0.01, 0.055)
const STEP_PAD: Vector3 = Vector3(0.056, 0.012, 0.05)
const STEP_PITCH: float = 0.064
const BEAT_GAP: float = 0.01
const BAR_BUTTON: Vector3 = Vector3(0.054, 0.01, 0.05)
const BAR_PITCH: float = 0.062
const KNOB_PITCH: float = SCREEN_SIZE.x / KnobPages.SLOTS
const KNOB_RADIUS: float = 0.03

const LETTERS: float = 0.015
const IVORY: Color = Color(1.0, 0.96, 0.85)
const LAMP: Color = Color(1.0, 0.9, 0.78)

## The keys, lowest first.
var keys: Array[GearKey] = []
var steps: Array[GearPad] = []
## The running lights under the step pads: the one of the playing step is lit.
var step_lights: Array[GearLight] = []
var bars: Array[GearButton] = []
## One button for each synth track, in the song's order.
var tracks: Array[GearButton] = []
var knobs: Array[GearKnob] = []
## VELOCITY, LENGTH, CHANCE.
var note_knobs: Array[GearKnob] = []
var deck: Node3D
var panel: Node3D

var _keyboard: SynthKeyboard
## The little readouts over the note knobs.
var _readouts: Array[Label3D] = []
var _glow: OmniLight3D
var _strip: StandardMaterial3D
## The step whose notes last made their pad flash.
var _fired: int = -1


func _init(keyboard: SynthKeyboard, screen_face: Control) -> void:
	_keyboard = keyboard
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, HINGE_Z)
	deck.rotation.x = TILT
	add_child(deck)
	panel = Node3D.new()
	panel.position.y = PANEL_Y
	panel.rotation.x = PANEL_TILT
	deck.add_child(panel)
	_build_stand()
	_build_case()
	_build_keys()
	_build_steps()
	_build_left()
	_build_right()
	_build_knobs()
	_build_screen(screen_face)


func _process(_delta: float) -> void:
	var mine: Track = Music.song.tracks[_keyboard.track]
	_light_keys(mine)
	_light_steps(mine)
	_light_buttons(mine)
	for slot: int in knobs.size():
		var dial: Dial = _keyboard.pages.dial(_keyboard.track, slot)
		knobs[slot].dial = dial
		if dial != null:
			knobs[slot].tint = Gear.group_tint(dial.group)
	for index: int in note_knobs.size():
		var dial: Dial = note_knobs[index].dial
		if dial != null:
			_readouts[index].text = dial.text()
			note_knobs[index].tint = mine.color


# --- where the keys are ---


static func is_black(key: int) -> bool:
	return key % 12 in BLACKS


## Where a key is across the instrument: the middle of a white key, or the
## line between two white keys for a black one.
static func key_x(key: int) -> float:
	var whites: int = (key / 12) * 7
	for note: int in key % 12:
		if not note in BLACKS:
			whites += 1
	var from_left: float = whites if is_black(key) else whites + 0.5
	return (from_left - WHITE_KEYS / 2.0) * WHITE_PITCH


# --- lights ---


## In the key: lit. The root: lit in the track's colour. Played by the
## pattern, held by a hand, or written on the chosen step: bright.
func _light_keys(mine: Track) -> void:
	var song: Song = Music.song
	var playing: Dictionary[int, bool] = {}
	if Music.playing:
		for note: Note in mine.notes:
			if note.step < song.length and note.covers(Music.step, song.length):
				playing[note.pitch] = true
	var written: Dictionary[int, bool] = {}
	for note: Note in _keyboard.writer.notes(_keyboard.track):
		written[note.pitch] = true
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 130.0)
	for index: int in keys.size():
		var key: GearKey = keys[index]
		var pitch: int = _keyboard.base + index
		key.held = _keyboard.live.is_holding(_keyboard.track, pitch) or key == _keyboard.active
		if key.held:
			key.show_as(1.0, mine.color.lerp(Color.WHITE, 0.3), 1.7)
		elif playing.has(pitch):
			key.show_as(1.0, mine.color.lerp(Color.WHITE, 0.2), 1.5)
		elif written.has(pitch):
			key.show_as(1.0, mine.color, 1.3 * pulse)
		elif song.key.is_root(pitch):
			key.show_as(1.0, mine.color, 0.55)
		elif song.key.contains(pitch):
			key.show_as(1.0, IVORY if not key.black else mine.color, 0.1)
		else:
			key.show_as(0.45, Color.BLACK, 0.0)


func _light_steps(mine: Track) -> void:
	var writer: StepWriter = _keyboard.writer
	var first: int = writer.bar() * Song.STEPS_PER_BAR
	var pulse: float = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 130.0)
	var playing: int = Music.step if Music.playing else -1
	for index: int in steps.size():
		var at: int = first + index
		var pad: GearPad = steps[index]
		var written: bool = at < Music.song.length and not mine.notes_at(at).is_empty()
		if at >= Music.song.length:
			pad.light(Color.BLACK, 0.0)
		elif at == writer.step:
			pad.light(Color.WHITE, 1.6 * pulse)
		elif written:
			pad.light(mine.color, 0.95)
		else:
			pad.light(Color.WHITE, 0.16 if index % Song.STEPS_PER_BEAT == 0 else 0.05)
		# A pad flashes as the notes on it fire.
		if written and at == playing and at != _fired:
			pad.flash()
		step_lights[index].light(Color.WHITE, 3.0 if at == playing else 0.0)
	_fired = playing
	for index: int in bars.size():
		var beat: float = 1.0 - Music.beat_phase if Music.playing and Music.bar == index else 0.0
		if index >= Music.song.bars():
			bars[index].light(Color.BLACK, 0.0)
		elif index == writer.bar():
			bars[index].light(Gear.ACCENT, 1.0 + beat)
		else:
			bars[index].light(Gear.ACCENT, 0.12 + beat * 0.4)


func _light_buttons(mine: Track) -> void:
	var beat: float = 1.0 - Music.beat_phase
	var synths: Array[int] = _keyboard.synth_tracks()
	for index: int in tracks.size():
		var track: Track = Music.song.tracks[synths[index]]
		var chosen: bool = synths[index] == _keyboard.track
		tracks[index].light(track.color, (0.95 if chosen else 0.1) + Music.level(track.id) * 1.4)
	_button("play").light(Gear.GO, 0.9 + beat * 1.2 if Music.playing else 0.18)
	var recording: float = 1.4 + beat * 1.4 if Music.playing else 1.2
	_button("record").light(Gear.RECORD, recording if Music.recording else 0.18)
	_button("clear").light(Gear.WARN, 1.3 if _keyboard.is_armed() else 0.12)
	for size: int in [SongKey.TRIAD, SongKey.SEVENTH, SongKey.NINTH]:
		_button("chord:%d" % size).light(Gear.ACCENT, 1.1 if _keyboard.chord == size else 0.1)
	for id: String in ["sound:-1", "sound:1", "octave:-1", "octave:1", "page:-1", "page:1"]:
		_button(id).light(Color.WHITE, 0.1)
	var level: float = Music.level(mine.id)
	_glow.light_color = mine.color
	_glow.light_energy = 0.15 + level * 1.2
	GearLook.light(_strip, mine.color, 1.2 + level * 5.0)


func _button(id: String) -> GearButton:
	return _keyboard.part(id) as GearButton


# --- building ---


func _build_stand() -> void:
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.4)
	var far: float = -PANEL_DEPTH * cos(PANEL_TILT)
	var middle: float = HINGE_Z + (NEAR_Z + far) / 2.0
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = Shapes.box(Vector3(0.05, TOP - 0.1, 0.05), metal)
		leg.position = Vector3(side * 0.56, (TOP - 0.1) / 2.0, middle)
		add_child(leg)
		var foot: MeshInstance3D = Shapes.box(Vector3(0.07, 0.04, 0.66), metal)
		foot.position = Vector3(side * 0.56, 0.02, middle)
		add_child(foot)
	var brace: MeshInstance3D = Shapes.box(Vector3(1.12, 0.04, 0.04), metal)
	brace.position = Vector3(0.0, 0.35, middle)
	add_child(brace)

	# Something to walk into, the size of the whole instrument.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(HALF_WIDTH * 2.0, TOP + 0.2, NEAR_Z - far)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, shape.size.y / 2.0, middle)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)

	# A lamp over the instrument, so it can be found from across the room and
	# read close up, and the instrument's own glow in its track's colour.
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.light_color = LAMP
	lamp.light_energy = 2.6
	lamp.spot_range = 5.5
	lamp.spot_angle = 17.0
	lamp.spot_attenuation = 0.6
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 5.0
	lamp.position = Vector3(0.0, 5.0, middle + 0.2)
	lamp.rotation.x = -PI / 2.0
	add_child(lamp)
	_glow = OmniLight3D.new()
	_glow.omni_range = 3.2
	_glow.position = Vector3(0.0, 0.6, middle)
	add_child(_glow)


## The case: a slab under everything, a wedge under the panel, cheeks at the
## ends of the keys and a lip along the front.
func _build_case() -> void:
	var shell: StandardMaterial3D = Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	var plate: StandardMaterial3D = Shapes.paint(GearLook.DECK, 0.0, 0.6)
	var width: float = HALF_WIDTH * 2.0
	var bed_y: float = -WHITE_SIZE.y - 0.006
	var far: float = -PANEL_DEPTH * cos(PANEL_TILT)
	var rise: float = PANEL_DEPTH * sin(PANEL_TILT)
	var bottom: MeshInstance3D = Shapes.box(Vector3(width, CASE_DEPTH, NEAR_Z - far), shell)
	bottom.position = Vector3(0.0, bed_y - CASE_DEPTH / 2.0, (NEAR_Z + far) / 2.0)
	deck.add_child(bottom)
	var block: MeshInstance3D = Shapes.box(Vector3(width, PANEL_Y - bed_y, -far), shell)
	block.position = Vector3(0.0, (PANEL_Y + bed_y) / 2.0, far / 2.0)
	deck.add_child(block)
	var slope: MeshInstance3D = _wedge(Vector3(width, rise, -far), plate)
	slope.position = Vector3(0.0, PANEL_Y + rise / 2.0, far / 2.0)
	deck.add_child(slope)

	var keys_width: float = WHITE_KEYS * WHITE_PITCH
	var cheek_width: float = HALF_WIDTH - keys_width / 2.0
	for side: float in [-1.0, 1.0]:
		var cheek: MeshInstance3D = Shapes.box(Vector3(cheek_width, 0.012 - bed_y, NEAR_Z), shell)
		cheek.position = Vector3(
			side * (HALF_WIDTH - cheek_width / 2.0), (0.012 + bed_y) / 2.0, NEAR_Z / 2.0
		)
		deck.add_child(cheek)
	var keys_end: float = WHITE_SIZE.z + 0.003
	var lip: MeshInstance3D = Shapes.box(Vector3(width, 0.02, NEAR_Z - keys_end), shell)
	lip.position = Vector3(0.0, bed_y + 0.01, (NEAR_Z + keys_end) / 2.0)
	deck.add_child(lip)

	# Strips of light along the front and the back, in the track's colour.
	_strip = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
	var front: MeshInstance3D = Shapes.box(Vector3(width - 0.08, 0.014, 0.004), _strip)
	front.position = Vector3(0.0, bed_y - 0.03, NEAR_Z + 0.002)
	deck.add_child(front)
	var back: MeshInstance3D = Shapes.box(Vector3(width - 0.08, 0.02, 0.004), _strip)
	back.position = Vector3(0.0, PANEL_Y + rise / 2.0, far - 0.002)
	deck.add_child(back)


func _build_keys() -> void:
	for index: int in KEY_COUNT:
		var black: bool = is_black(index)
		var size: Vector3 = BLACK_SIZE if black else WHITE_SIZE
		var key: GearKey = GearKey.new(
			"key:%d" % index, black, size, 0.0 if black else KEY_GAP / 2.0
		)
		var rise: float = BLACK_RISE if black else 0.0
		_keyboard.add_part(key, deck, Vector3(key_x(index), rise, 0.0))
		keys.append(key)
		# The key of the computer keyboard that plays it, printed on it.
		var letter: String = _keyboard.letter_for(index)
		if not letter.is_empty():
			var ink: Color = GearLook.INK if black else GearLook.DARK_INK
			var mark: Label3D = GearLook.print_on(letter, 0.017, ink)
			mark.position.z = size.z * (0.84 if black else 0.9)
			key.add_child(mark)


## Sixteen step pads along the front of the panel, in beats, and the four
## bar buttons after them.
func _build_steps() -> void:
	var left: float = -SIDE_X - SIDE_PITCH - BUTTON.x / 2.0 + STEP_PAD.x / 2.0
	var over: float = STEP_Z - CAPTION
	for index: int in Song.STEPS_PER_BAR:
		var beat: int = index / Song.STEPS_PER_BEAT
		var x: float = left + index * STEP_PITCH + beat * BEAT_GAP
		var pad: GearPad = GearPad.new("step:%d" % index, STEP_PAD)
		_keyboard.add_part(pad, panel, Vector3(x, 0.0, STEP_Z))
		steps.append(pad)
		var running: GearLight = GearLight.new(0.007)
		running.position = Vector3(x, 0.002, STEP_Z + STEP_PAD.z / 2.0 + 0.013)
		panel.add_child(running)
		step_lights.append(running)
		if index % Song.STEPS_PER_BEAT == 0:
			_print("%d" % (beat + 1), Vector2(x, over))
	_print("ENTER   LEFT  RIGHT", Vector2(left + STEP_PITCH * 0.5, over), GearLook.HINT, 1)
	for index: int in Song.MAX_STEPS / Song.STEPS_PER_BAR:
		var button: GearButton = GearButton.new("bar:%d" % index, BAR_BUTTON, "%d" % (index + 1))
		var x: float = SIDE_X + (index - 1.5) * BAR_PITCH
		_keyboard.add_part(button, panel, Vector3(x, 0.0, STEP_Z))
		bars.append(button)
	_print("BAR", Vector2(SIDE_X, over))


## Left of the screen: which track, which sound, which octave, which page of
## knobs.
func _build_left() -> void:
	var synths: Array[int] = _keyboard.synth_tracks()
	var numbers: PackedStringArray = PackedStringArray()
	for index: int in synths.size():
		var title: String = Music.song.tracks[synths[index]].title
		var button: GearButton = GearButton.new("track:%d" % index, BUTTON, title)
		var x: float = -SIDE_X + (index - (synths.size() - 1) / 2.0) * SIDE_PITCH
		_keyboard.add_part(button, panel, Vector3(x, 0.0, ROW_A_Z))
		tracks.append(button)
		numbers.append("%d" % (index + 1))
	_caption("TRACK", " ".join(numbers), Vector2(-SIDE_X, ROW_A_Z))
	_pair("sound", "<", ">", -SIDE_X - 0.08, ROW_B_Z)
	_caption("SOUND", "[ ]", Vector2(-SIDE_X - 0.08, ROW_B_Z))
	_pair("octave", "-", "+", -SIDE_X + 0.08, ROW_B_Z)
	_caption("OCTAVE", "Z X", Vector2(-SIDE_X + 0.08, ROW_B_Z))
	_pair("page", "<", ">", -SIDE_X, KNOB_Z)
	_caption("KNOBS", ", .", Vector2(-SIDE_X, KNOB_Z))


## Right of the screen: transport, the chord helper, and the three knobs of
## a note.
func _build_right() -> void:
	var names: Array[String] = ["play", "record", "clear"]
	var texts: Array[String] = ["PLAY", "REC", "CLEAR"]
	var hints: Array[String] = ["SPACE", "R", "BKSP"]
	var chords: Array[int] = [SongKey.TRIAD, SongKey.SEVENTH, SongKey.NINTH]
	var chord_texts: Array[String] = ["TRIAD", "7TH", "9TH"]
	var note_texts: Array[String] = ["VELOCITY", "LENGTH", "CHANCE"]
	for index: int in 3:
		var x: float = SIDE_X + (index - 1) * SIDE_PITCH
		var button: GearButton = GearButton.new(names[index], BUTTON, texts[index])
		_keyboard.add_part(button, panel, Vector3(x, 0.0, ROW_A_Z))
		_print(hints[index], Vector2(x, ROW_A_Z - CAPTION), GearLook.HINT)
		var chord: GearButton = GearButton.new(
			"chord:%d" % chords[index], BUTTON, chord_texts[index]
		)
		_keyboard.add_part(chord, panel, Vector3(x, 0.0, ROW_B_Z))
		var knob: GearKnob = GearKnob.new("note:%d" % index, 0.026)
		_keyboard.add_part(knob, panel, Vector3(x, 0.0, KNOB_Z))
		note_knobs.append(knob)
		_print(note_texts[index], Vector2(x, KNOB_Z - 0.07), GearLook.INK, 0, 0.012)
		_readouts.append(_print("", Vector2(x, KNOB_Z - 0.049), Gear.ACCENT))
	_caption("CHORD", "Q", Vector2(SIDE_X, ROW_B_Z))


## The eight knobs under the screen, each under its place on it.
func _build_knobs() -> void:
	for slot: int in KnobPages.SLOTS:
		var x: float = (slot - (KnobPages.SLOTS - 1) / 2.0) * KNOB_PITCH
		var knob: GearKnob = GearKnob.new("knob:%d" % slot, KNOB_RADIUS)
		_keyboard.add_part(knob, panel, Vector3(x, 0.0, KNOB_Z))
		knobs.append(knob)


## The screen stands up from the panel on a wedge of its own.
func _build_screen(face: Control) -> void:
	var run: float = SCREEN_SIZE.y * cos(SCREEN_TILT)
	var rise: float = SCREEN_SIZE.y * sin(SCREEN_TILT)
	var width: float = SCREEN_SIZE.x + GearScreen.BEZEL * 2.0
	var support: MeshInstance3D = _wedge(
		Vector3(width, rise, run), Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	)
	support.position = Vector3(0.0, rise / 2.0, SCREEN_Z - run / 2.0)
	panel.add_child(support)
	var screen: GearScreen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, face)
	screen.position = Vector3(0.0, 0.0, SCREEN_Z)
	screen.rotation.x = SCREEN_TILT
	screen.translate_object_local(Vector3(0.0, GearScreen.THICKNESS + 0.001, 0.0))
	panel.add_child(screen)


## A wedge `size.x` wide that rises by `size.y` over `size.z`, highest at
## its far (-Z) end. Its origin is the middle of the box around it.
func _wedge(size: Vector3, material: Material) -> MeshInstance3D:
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(size.z, size.y, size.x)
	prism.left_to_right = 1.0
	var wedge: MeshInstance3D = MeshInstance3D.new()
	wedge.mesh = prism
	wedge.material_override = material
	wedge.rotation.y = PI / 2.0
	return wedge


## Two small buttons side by side that step something down and up:
## `name:-1` and `name:1`.
func _pair(part_name: String, down: String, up: String, x: float, z: float) -> void:
	var texts: Array[String] = [down, up]
	for index: int in 2:
		var direction: int = index * 2 - 1
		var button: GearButton = GearButton.new(
			"%s:%d" % [part_name, direction], SMALL_BUTTON, texts[index], 0.022
		)
		_keyboard.add_part(button, panel, Vector3(x + direction * 0.034, 0.0, z))


## Lettering over a row of buttons: what they are, and after it the keys of
## the computer keyboard that do the same. `row` is the row's middle, across
## and up the panel.
func _caption(text: String, keys_hint: String, row: Vector2) -> void:
	var at: Vector2 = row + Vector2(0.0, -CAPTION)
	# Roughly centred as a pair: the name ends where the hint begins.
	var shift: float = (text.length() - keys_hint.length()) * LETTERS * 0.4
	_print(text, at + Vector2(shift - 0.006, 0.0), GearLook.INK, -1)
	_print(keys_hint, at + Vector2(shift + 0.006, 0.0), GearLook.HINT, 1)


## Lettering printed on the panel at `at` (across, up the panel). `side` is
## -1 for lettering that ends there, 1 for lettering that starts there and 0
## for centred.
func _print(
	text: String, at: Vector2, color: Color = GearLook.INK, side: int = 0, height: float = LETTERS
) -> Label3D:
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	if side < 0:
		align = HORIZONTAL_ALIGNMENT_RIGHT
	elif side > 0:
		align = HORIZONTAL_ALIGNMENT_LEFT
	var label: Label3D = GearLook.print_on(text, height, color, align)
	label.position = Vector3(at.x, GearLook.PRINT_LIFT, at.y)
	panel.add_child(label)
	return label
