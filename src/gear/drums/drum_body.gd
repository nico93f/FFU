class_name DrumBody
extends Node3D
## The drum machine as an object: a table, and on it a slab that leans
## towards whoever plays it. It builds the object and says where every part
## is; what the parts do is `DrumMachine`, and how they are lit `DrumLights`.
##
## Its origin is on the floor in the middle of the table, and the player
## stands on the +Z side. Everything to press is on `deck`: its origin is the
## middle of the near edge of the faceplate, -Z is up the slope and +Y out of
## the surface. From the near edge up:
##
## - a row of buttons: transport, the bars and how many there are, how hard
##   a hit is, roll and fill
## - the grid: nine rows, the kick nearest (eight until iteration 16's
##   package D gave the drums a second cymbal, in the same depth of deck).
##   Each row is a voice: a pad to play it, its mute and solo, and its
##   sixteen steps in four beats. Right of the grid, a button for each of
##   the five things a hit has
## - a running light over every column
## - the screen, the eight knobs of the voice, the knobs of the whole
##   machine, and in the far right corner, out of the way of everything, the
##   red button that wipes the drums
##
## All measurements are metres. It is built large, to the scale of the
## character's hands and of a pointer that has to hit one pad of 144.

const VOICES: int = 9
const COLUMNS: int = Song.STEPS_PER_BAR
## The bar buttons: eight (iteration 15, package A), over the grid's first
## beat in two rows of four, bars 1 to 4 up the deck and 5 to 8 nearer the
## player, each row half as deep as the row's other buttons.
const BARS: int = Song.MAX_BARS
const BARS_A_ROW: int = 4
const BAR_BUTTON: Vector3 = Vector3(0.052, 0.01, 0.03)
const BAR_ROWS: Array[float] = [-0.06, -0.024]

## Where the slot for cartridges is, in the instrument's space: on the table
## behind the far edge of the faceplate, over the voice knobs, raised a
## little and leaning towards the player, its WRITE button beside it.
const SLOT_AT: Vector3 = Vector3(0.3, 1.07, -0.49)
const SLOT_LEAN: float = 0.5
const TABLE_TOP: float = 0.8
const TABLE: Vector3 = Vector3(1.74, 0.05, 1.02)
const WIDTH: float = 1.4
const DEPTH: float = 0.81
const THICK: float = 0.05
## How far the faceplate leans towards the player, in radians.
const TILT: float = 0.21
## The near edge of the faceplate: its height, and how far it is from the
## middle of the table towards the player.
const DECK_Y: float = TABLE_TOP + 0.053
const NEAR: float = 0.4

## Across the deck: the key that plays a voice, its three pads, its steps,
## and right of the grid the buttons for what the pads show.
const LETTER_X: float = -0.687
const LIVE_X: float = -0.624
const LIVE_STRETCH: Vector2 = Vector2(1.62, 1.0)
const MUTE_X: float = -0.556
const SOLO_X: float = -0.5
const STEP_X: float = -0.424
const STEP_PITCH: float = 0.06
const BEAT_GAP: float = 0.012
const PAD: Vector3 = Vector3(0.052, 0.012, 0.041)
const MODE_X: float = 0.615

## Up the deck: the nine rows of the grid take the depth the eight did.
const BUTTON_Z: float = -0.045
const CAPTION_Z: float = -0.088
const ROW_Z: float = -0.13
const ROW_PITCH: float = 0.048
const RUN_Z: float = -0.549
## The buttons of what the pads show, along the grid's right: the far one
## first, from the far edge of the far row to the near edge of the near.
const MODES_FAR: float = -0.5345
const MODES_NEAR: float = -0.1095
## The two rows of knobs at the top, the far one first.
const KNOB_ROWS: Array[float] = [-0.738, -0.622]
const VOICE_KNOB_X: float = 0.035
const KNOB_PITCH: float = 0.082
const KNOB_RADIUS: float = 0.027
## The knobs of the whole machine, right of the voice's, and right of those
## the red button that wipes the drums.
const WHOLE_X: float = 0.385
const WHOLE_PITCH: float = 0.092
const WIPE_X: float = 0.652
## What is printed on the red button under WIPE: what it empties.
const WIPES: String = "DRUMS"
## From a knob to its name, up the deck.
const KNOB_NAME: float = 0.052

const SCREEN_SIZE: Vector2 = Vector2(0.66, 0.283)
## Lettering on a lit pad is drawn this much bolder, in pixels of the font.
const BOLD: int = 7
const SCREEN_PIXELS: Vector2i = Vector2i(560, 240)
const SCREEN_X: float = -0.35
const SCREEN_Z: float = -0.575
## How much steeper than the deck the screen stands.
const SCREEN_TILT: float = 0.85

const BUTTON: Vector3 = Vector3(0.066, 0.01, 0.05)
const WIDE_BUTTON: Vector3 = Vector3(0.088, 0.01, 0.05)
const SMALL_BUTTON: Vector3 = Vector3(0.052, 0.01, 0.05)
const MODE_BUTTON: Vector3 = Vector3(0.11, 0.01, 0.074)
const LETTERS: float = 0.0135
## How wide a letter is for how tall it is, more or less.
const LETTER_WIDTH: float = 0.9
## The lights on the back of the case, one for each voice, facing the room.
const METER: Vector3 = Vector3(0.14, 0.17, 0.012)

## The pads, by voice: the kick is voice 0. `steps` is every voice's sixteen
## pads one after another (see `step_pad`).
var steps: Array[GearCell] = []
var lives: Array[GearCell] = []
var mutes: Array[GearCell] = []
var solos: Array[GearCell] = []
## The lettering on those pads, which has to be dark on a lit pad.
var names: Array[Label3D] = []
var mute_marks: Array[Label3D] = []
var solo_marks: Array[Label3D] = []
## One light over each column: the one of the playing step is lit.
var running: Array[GearLight] = []
var bars: Array[GearButton] = []
## VELOCITY, CHANCE, REPEAT, NUDGE, TUNE: the buttons that show one on the
## pads.
var modes: Array[GearButton] = []
## The eight knobs of the voice: the far row first, left to right.
var knobs: Array[GearKnob] = []
var meters: Array[MeshInstance3D] = []
var meter_paint: Array[StandardMaterial3D] = []
## The strip of light round the foot of the case, and the light the pads
## throw on what is around them: a little on the hands, and more from under
## the table on the floor and the wall.
var strip: StandardMaterial3D
var glow: OmniLight3D
var under: OmniLight3D
var deck: Node3D
var field: GearPadField

var _machine: DrumMachine


func _init(machine: DrumMachine, screen_face: Control) -> void:
	_machine = machine
	deck = Node3D.new()
	deck.position = Vector3(0.0, DECK_Y, NEAR)
	deck.rotation.x = TILT
	add_child(deck)
	_build_table()
	_build_case()
	_build_grid()
	_build_buttons()
	_build_modes()
	_build_knobs()
	_build_screen(screen_face)
	add_child(DrumLights.new(machine, self))


# --- where things are ---


## Where a column of the grid is, across the deck.
static func step_x(column: int) -> float:
	return STEP_X + column * STEP_PITCH + (column / Song.STEPS_PER_BEAT) * BEAT_GAP


## Where a voice's row is, up the deck.
static func row_z(voice: int) -> float:
	return ROW_Z - voice * ROW_PITCH


## A point of the deck (across it, up it) in the instrument's space.
static func on_deck(at: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(0.0, DECK_Y, NEAR) + Basis(Vector3.RIGHT, TILT) * Vector3(at.x, lift, at.y)


## The pad of a voice on a column.
func step_pad(voice: int, column: int) -> GearCell:
	return steps[voice * COLUMNS + column]


# --- building ---


func _build_table() -> void:
	var wood: StandardMaterial3D = Shapes.paint(Color(0.12, 0.1, 0.13), 0.0, 0.55)
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.4)
	var top: MeshInstance3D = Shapes.box(TABLE, wood)
	top.position.y = TABLE_TOP - TABLE.y / 2.0
	add_child(top)
	var leg_height: float = TABLE_TOP - TABLE.y
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var leg: MeshInstance3D = Shapes.box(Vector3(0.06, leg_height, 0.06), metal)
			leg.position = Vector3(
				side * (TABLE.x / 2.0 - 0.09), leg_height / 2.0, end * (TABLE.z / 2.0 - 0.09)
			)
			add_child(leg)
		var rail: MeshInstance3D = Shapes.box(Vector3(0.04, 0.04, TABLE.z - 0.24), metal)
		rail.position = Vector3(side * (TABLE.x / 2.0 - 0.09), 0.22, 0.0)
		add_child(rail)

	# Something to walk into, the size of the table and what is on it.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(TABLE.x, TABLE_TOP + 0.3, TABLE.z)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y / 2.0
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)

	var lamp: SpotLight3D = GearLook.lamp(19.0, 1.9)
	lamp.position = Vector3(0.0, 5.0, 0.15)
	add_child(lamp)
	glow = OmniLight3D.new()
	glow.omni_range = 2.5
	glow.light_energy = 0.0
	glow.position = on_deck(Vector2(0.0, -DEPTH * 0.3), 0.85)
	add_child(glow)
	under = OmniLight3D.new()
	under.omni_range = 3.8
	under.light_energy = 0.0
	under.position = Vector3(0.0, 0.42, 0.0)
	add_child(under)


## The case: a slab that leans on a wedge, rails along its sides, a strip of
## light round its foot, and on its back a light for each voice.
func _build_case() -> void:
	var shell: StandardMaterial3D = Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	var plate: StandardMaterial3D = Shapes.paint(GearLook.DECK, 0.0, 0.6)
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.35)
	var slab: MeshInstance3D = Shapes.box(Vector3(WIDTH, THICK, DEPTH), plate)
	slab.position = Vector3(0.0, -THICK / 2.0, -DEPTH / 2.0)
	deck.add_child(slab)
	for side: float in [-1.0, 1.0]:
		var rail: MeshInstance3D = Shapes.box(Vector3(0.022, THICK + 0.016, DEPTH + 0.02), metal)
		rail.position = Vector3(side * (WIDTH / 2.0 + 0.011), -THICK / 2.0 + 0.004, -DEPTH / 2.0)
		deck.add_child(rail)

	var run: float = DEPTH * cos(TILT)
	var rise: float = DEPTH * sin(TILT)
	var back: float = NEAR - run
	var wedge: MeshInstance3D = Shapes.wedge(Vector3(WIDTH - 0.02, rise, run), shell)
	wedge.position = Vector3(0.0, TABLE_TOP + rise / 2.0, NEAR - run / 2.0 - 0.01)
	add_child(wedge)
	var wall: MeshInstance3D = Shapes.box(Vector3(WIDTH + 0.04, rise + 0.02, 0.03), shell)
	wall.position = Vector3(0.0, TABLE_TOP + (rise + 0.02) / 2.0, back - 0.012)
	add_child(wall)

	strip = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
	var front: MeshInstance3D = Shapes.box(Vector3(WIDTH - 0.06, 0.012, 0.005), strip)
	front.position = Vector3(0.0, -THICK * 0.55, 0.003)
	deck.add_child(front)
	var foot: MeshInstance3D = Shapes.box(Vector3(WIDTH + 0.05, 0.012, 0.006), strip)
	foot.position = Vector3(0.0, TABLE_TOP + 0.008, back - 0.03)
	add_child(foot)

	# The back of the case faces the room: a tall light for each voice.
	var pitch: float = (WIDTH - 0.04) / VOICES
	for voice: int in VOICES:
		var paint: StandardMaterial3D = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
		var meter: MeshInstance3D = Shapes.box(METER, paint)
		# The kick is on the left as the room sees it.
		meter.position = Vector3(
			((VOICES - 1) / 2.0 - voice) * pitch, TABLE_TOP + 0.02 + METER.y / 2.0, back - 0.03
		)
		add_child(meter)
		meters.append(meter)
		meter_paint.append(paint)


## The grid: for each voice a pad to play it, its mute and solo, and sixteen
## steps. All of them are one `GearPadField`.
func _build_grid() -> void:
	field = GearPadField.new(VOICES * (COLUMNS + 3), PAD)
	deck.add_child(field)
	var tracks: Array[int] = _machine.tracks()
	var margin: float = (STEP_PITCH - PAD.x) / 2.0
	for voice: int in VOICES:
		var z: float = row_z(voice)
		for column: int in COLUMNS:
			var at: Vector3 = Vector3(step_x(column), 0.0, z)
			var id: String = "step:%d:%d" % [voice, column]
			steps.append(field.add_pad(_machine, id, at, Vector2.ONE, margin))
		lives.append(
			field.add_pad(
				_machine, "voice:%d" % voice, Vector3(LIVE_X, 0.0, z), LIVE_STRETCH, margin
			)
		)
		mutes.append(field.add_pad(_machine, "mute:%d" % voice, Vector3(MUTE_X, 0.0, z)))
		solos.append(field.add_pad(_machine, "solo:%d" % voice, Vector3(SOLO_X, 0.0, z)))
		var song: Song = _machine.music.song
		var title: String = song.tracks[tracks[voice]].title if voice < tracks.size() else ""
		# A long name is printed smaller, to stay on its pad.
		var fits: float = PAD.x * LIVE_STRETCH.x * 0.9 / (maxi(title.length(), 1) * LETTER_WIDTH)
		names.append(_on_pad(title, Vector2(LIVE_X, z), minf(LETTERS, fits)))
		mute_marks.append(_on_pad("M", Vector2(MUTE_X, z), LETTERS))
		solo_marks.append(_on_pad("S", Vector2(SOLO_X, z), LETTERS))
		# The key of the computer keyboard that plays the voice.
		var letter: String = OS.get_keycode_string(LiveKeys.DRUM_KEYS[voice])
		_print(letter, Vector2(LETTER_X, z), GearLook.HINT)
	for column: int in COLUMNS:
		var light: GearLight = GearLight.new(0.007)
		light.position = Vector3(step_x(column), 0.002, RUN_Z)
		deck.add_child(light)
		running.append(light)
	# The keys that mute and solo the chosen voice, over their columns.
	_print("M", Vector2(MUTE_X, RUN_Z), GearLook.HINT)
	_print("N", Vector2(SOLO_X, RUN_Z), GearLook.HINT)
	_print("UP DOWN", Vector2(LIVE_X - 0.01, RUN_Z), GearLook.HINT)


## The row of buttons nearest the player.
func _build_buttons() -> void:
	var transport: Array[String] = ["play", "record", "clear"]
	var texts: Array[String] = ["PLAY", "REC", "CLEAR"]
	var hints: Array[String] = ["SPACE", "R", "BKSP"]
	for index: int in transport.size():
		var x: float = LIVE_X - 0.014 + index * 0.072
		_button(transport[index], BUTTON, texts[index], x, hints[index])
	for index: int in BARS:
		var bar: GearButton = GearButton.new(
			"bar:%d" % index, BAR_BUTTON, "%d" % (index + 1), 0.0135
		)
		var at: Vector3 = Vector3(step_x(index % BARS_A_ROW), 0.0, BAR_ROWS[index / BARS_A_ROW])
		_machine.add_part(bar, deck, at)
		bars.append(bar)
	_caption("BAR", "LEFT RIGHT", (step_x(0) + step_x(BARS_A_ROW - 1)) / 2.0)
	# LENGTH stands close to the bars it counts; then the others in their
	# groups, with a wider gap between groups.
	_button(BarPager.LENGTH_ID, WIDE_BUTTON, "LENGTH", -0.16, "B")
	_button("follow", WIDE_BUTTON, "FOLLOW", -0.052, "P")
	_button("ghost", WIDE_BUTTON, "GHOST", 0.068, "CTRL")
	_button("accent", WIDE_BUTTON, "ACCENT", 0.17, "SHIFT")
	_button("roll", WIDE_BUTTON, "ROLL", 0.29, "Q")
	var fill: Vector3 = Vector3(step_x(15) - step_x(13) + PAD.x, BUTTON.y, BUTTON.z)
	_button("fill", fill, "FILL", step_x(14), "HOLD ENTER")
	_print("THUMP 8", Vector2(MODE_X, BUTTON_Z - 0.008), Gear.ACCENT, 0, 0.019)
	_print("BEAT ENGINE", Vector2(MODE_X, BUTTON_Z + 0.02), GearLook.INK, 0, 0.0085)


## Right of the grid: VELOCITY, CHANCE, REPEAT, NUDGE and TUNE, the far one
## first. Each shows that one thing about every hit on the pads.
func _build_modes() -> void:
	var digits: PackedStringArray = PackedStringArray()
	var each: float = (MODES_NEAR - MODES_FAR) / BeatWriter.FIELDS
	for index: int in BeatWriter.FIELDS:
		var z: float = MODES_FAR + (index + 0.5) * each
		var button: GearButton = GearButton.new(
			"mode:%d" % index, MODE_BUTTON, BeatWriter.NAMES[index], LETTERS
		)
		_machine.add_part(button, deck, Vector3(MODE_X, 0.0, z))
		modes.append(button)
		digits.append("%d" % (index + 1))
	_print("PADS SHOW", Vector2(MODE_X, RUN_Z - 0.022), GearLook.INK, 0, 0.012)
	_print("  ".join(digits), Vector2(MODE_X, RUN_Z), GearLook.HINT)


## The top of the deck, right of the screen: the eight knobs of the voice in
## two rows of four, as they are on the screen, and the knobs of the whole
## machine.
func _build_knobs() -> void:
	for slot: int in DrumKnobs.SLOTS:
		var x: float = VOICE_KNOB_X + (slot % 4) * KNOB_PITCH
		var knob: GearKnob = GearKnob.new("knob:%d" % slot, KNOB_RADIUS)
		_machine.add_part(knob, deck, Vector3(x, 0.0, KNOB_ROWS[slot / 4]))
		knobs.append(knob)
	var voice_x: float = VOICE_KNOB_X + 1.5 * KNOB_PITCH
	_print("THE VOICE", Vector2(voice_x, KNOB_ROWS[0] - KNOB_NAME), GearLook.INK, 0, 0.012)

	var whole: Array[String] = ["kit", "tempo", "swing", "", "rate", "fill_length"]
	var titles: Array[String] = ["KIT", "TEMPO", "SWING", "KNOBS", "ROLL", "FILL LEN"]
	var hints: Array[String] = ["", "", "", ", .", "Z X", ""]
	for index: int in whole.size():
		var x: float = WHOLE_X + (index % 3) * WHOLE_PITCH
		var z: float = KNOB_ROWS[index / 3]
		if not whole[index].is_empty():
			_machine.add_part(GearKnob.new(whole[index], KNOB_RADIUS), deck, Vector3(x, 0.0, z))
		if hints[index].is_empty():
			_print(titles[index], Vector2(x, z - KNOB_NAME), GearLook.INK, 0, 0.012)
		else:
			_print(titles[index], Vector2(x + 0.004, z - KNOB_NAME), GearLook.INK, -1, 0.012)
			_print(hints[index], Vector2(x + 0.014, z - KNOB_NAME), GearLook.HINT, 1, 0.012)
	# The red button, alone in the far corner.
	_machine.add_part(WipeButton.new(WIPES), deck, Vector3(WIPE_X, 0.0, KNOB_ROWS[0]))
	_print(WipeButton.KEY_HINT, Vector2(WIPE_X, KNOB_ROWS[0] - KNOB_NAME), GearLook.HINT, 0, 0.012)
	var under: float = KNOB_ROWS[0] + WipeButton.SIZE.z / 2.0 + 0.014
	_print(WipeButton.UNDER, Vector2(WIPE_X, under), GearLook.INK, 0, 0.011)
	# The voice's knobs have more pages than the first.
	for direction: int in [-1, 1]:
		var button: GearButton = GearButton.new(
			"page:%d" % direction, SMALL_BUTTON, "<" if direction < 0 else ">", 0.022
		)
		_machine.add_part(
			button, deck, Vector3(WHOLE_X + direction * 0.029, 0.0, KNOB_ROWS[1] + 0.004)
		)


## The screen stands up from the deck on a wedge of its own.
func _build_screen(face: Control) -> void:
	var run: float = SCREEN_SIZE.y * cos(SCREEN_TILT)
	var rise: float = SCREEN_SIZE.y * sin(SCREEN_TILT)
	var width: float = SCREEN_SIZE.x + GearScreen.BEZEL * 2.0
	var support: MeshInstance3D = Shapes.wedge(
		Vector3(width, rise, run), Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	)
	support.position = Vector3(SCREEN_X, rise / 2.0, SCREEN_Z - run / 2.0)
	deck.add_child(support)
	var screen: GearScreen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, face)
	# Drawn only when what it shows changes (`DrumScreen._state`).
	screen.on_demand = true
	screen.position = Vector3(SCREEN_X, 0.0, SCREEN_Z)
	screen.rotation.x = SCREEN_TILT
	screen.translate_object_local(Vector3(0.0, GearScreen.THICKNESS + 0.001, 0.0))
	deck.add_child(screen)


## A button of the near row, with the key that does the same over it.
func _button(id: String, size: Vector3, text: String, x: float, hint: String = "") -> GearButton:
	var button: GearButton = GearButton.new(id, size, text, 0.0135)
	_machine.add_part(button, deck, Vector3(x, 0.0, BUTTON_Z))
	if not hint.is_empty():
		_print(hint, Vector2(x, CAPTION_Z), GearLook.HINT, 0, 0.012)
	return button


## Lettering over a group of buttons of the near row: what they are, and
## after it the keys that do the same.
func _caption(text: String, hint: String, x: float) -> void:
	_print(text, Vector2(x - 0.03, CAPTION_Z), GearLook.INK, -1, 0.012)
	_print(hint, Vector2(x - 0.02, CAPTION_Z), GearLook.HINT, 1, 0.012)


## Lettering that lies on a pad of the field.
func _on_pad(text: String, at: Vector2, height: float) -> Label3D:
	var label: Label3D = _print(text, at, GearLook.DARK_INK, 0, height)
	label.position.y = PAD.y + GearLook.PRINT_LIFT
	label.outline_size = BOLD
	return label


func _print(
	text: String, at: Vector2, color: Color = GearLook.INK, side: int = 0, height: float = LETTERS
) -> Label3D:
	return GearLook.print_at(deck, text, at, color, side, height)
