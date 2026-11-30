class_name MasterBody
extends Node3D
## The studio's master as an object: a low table of the studio's dark wood
## in front of the sofa, and on it a long box like a desk's master section.
## It builds the parts and lights them; what they do is `MasterBox`.
##
## On the box, from the back: a bridge leaning towards the player with the
## readout (two lines on dark glass) and a VU meter whose needle follows the
## studio song's output; the knobs in their groups, captioned; and the row
## of buttons: PLAY, the eight STARTING POINTS in their colours (the one the
## master is lit up), and BYPASS.
##
## Its origin is on the floor in the middle of the table, the player on its
## +Z side. The parts lie on `deck`, the box's top: its origin is the middle
## of that surface, -Z away from the player, +Y up. Metres.

const TABLE_TOP: float = 0.42
const TABLE: Vector3 = Vector3(1.34, 0.04, 0.56)
const BOX: Vector3 = Vector3(1.16, 0.05, 0.44)
const TOP: float = TABLE_TOP + BOX.y
## Where the rows are on the deck, from the back: the knobs, the buttons.
const KNOB_Z: float = -0.035
const BUTTON_Z: float = 0.1
## The knobs: their size, how far apart, and the room between two groups;
## the volume's is bigger.
const KNOB_RADIUS: float = 0.024
const VOLUME_RADIUS: float = 0.033
const KNOB_PITCH: float = 0.07
const GROUP_GAP: float = 0.04
## The buttons: a starting point's, PLAY's and BYPASS's, how far apart, and
## the room between the starting points and the other two.
const START_KEY: Vector3 = Vector3(0.092, 0.014, 0.052)
const SIDE_KEY: Vector3 = Vector3(0.1, 0.014, 0.052)
const BUTTON_PITCH: float = 0.1
const BUTTON_GAP: float = 0.035
## The bridge at the back: how high its face's middle is over the deck, how
## far back, how far it leans towards the player, and its face's size.
const BRIDGE_Y: float = 0.045
const BRIDGE_Z: float = -0.165
const BRIDGE_LEAN: float = 0.95
const FACE: Vector2 = Vector2(1.14, 0.13)
## The readout's glass and the VU meter's face, across the bridge's face.
const READOUT_X: float = -0.16
const READOUT: Vector2 = Vector2(0.6, 0.085)
const METER_X: float = 0.36
const METER: Vector2 = Vector2(0.2, 0.09)
## The needle's swing either side of upright, in radians, and the range of
## the meter in dB of the output (its top is 0 dB, full scale).
const NEEDLE_SWING: float = 0.78
const METER_FLOOR_DB: float = -36.0
const METER_TOP_DB: float = 3.0
## How fast the needle rises and falls (per second): a VU meter's slow
## ballistics, so that it shows loudness rather than every peak.
const NEEDLE_RISE: float = 9.0
const NEEDLE_FALL: float = 3.0
## Lettering: the knobs' names, the groups' captions, the buttons, the keys
## printed under them, the readout.
const LABEL_LETTERS: float = 0.0105
const CAPTION_LETTERS: float = 0.012
const BUTTON_LETTERS: float = 0.0105
const HINT_LETTERS: float = 0.0095
const READOUT_LETTERS: float = 0.017
## The colour of each starting point, on its button.
const START_COLORS: Dictionary[StringName, Color] = {
	MasterBook.PLAIN: Color(0.85, 0.87, 0.95),
	SongShapes.LOFI: Color(1.0, 0.68, 0.38),
	SongShapes.BOOM_BAP: Color(0.95, 0.48, 0.22),
	SongShapes.DUB: Color(0.35, 0.95, 0.45),
	SongShapes.HOUSE: Color(0.45, 0.65, 1.0),
	SongShapes.TECHNO: Color(0.3, 0.92, 0.95),
	SongShapes.SYNTHWAVE: Color(1.0, 0.35, 0.85),
	SongShapes.DRUM_AND_BASS: Color(1.0, 0.3, 0.32),
}
## The colour of each group's knobs' rings.
const GROUP_COLORS: Dictionary[String, Color] = {
	"FILTER": Color(0.35, 0.55, 1.0),
	"ECHO": Color(0.2, 1.0, 0.75),
	"REVERB": Color(0.72, 0.55, 1.0),
	"TAPE": Color(1.0, 0.7, 0.35),
	"": Color(0.92, 0.92, 0.96),
}
const READOUT_INK: Color = Color(1.0, 0.72, 0.36)
const BYPASS_LIGHT: Color = Color(1.0, 0.82, 0.3)
const SHELL: Color = Color(0.11, 0.1, 0.12)
const PANEL: Color = Color(0.07, 0.07, 0.085)

var deck: Node3D
## The bridge's face: things lie on it as on the deck, its -Z up the face.
var face: Node3D
## The buttons, by id, and the starting points in order.
var buttons: Dictionary[String, GearButton] = {}
var starts: Array[GearButton] = []
var needle: Node3D
## Where the needle stands now, 0 to 1.
var needle_at: float = 0.0
## What lighting it takes a frame, in microseconds, eased (for measuring:
## `dev/chords.gd`'s `chords-measure`).
var cost_usec: float = 0.0

var _box: MasterBox
var _lines: Array[Label3D] = []
var _shown: PackedStringArray = PackedStringArray()
var _meter_paint: StandardMaterial3D
var _readout_paint: StandardMaterial3D


func _init(box: MasterBox) -> void:
	_box = box
	_build_table()
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, 0.0)
	add_child(deck)
	_build_box()
	_build_bridge()
	_build_knobs()
	_build_buttons()
	# Everything on the top lies flat on it: casting shadows under the lamp
	# would only draw it all twice. The hands still do.
	for flat: Node in deck.find_children("*", "GeometryInstance3D", true, false):
		(flat as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	_light(delta)
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


## What the readout shows now, line by line.
func shown() -> PackedStringArray:
	return _shown


## The lights, the needle and the readout, once a frame.
func _light(delta: float) -> void:
	var music: SongPlayer = _box.music
	var beat: float = 1.0 - music.beat_phase
	var pulse: float = beat * beat
	var now: StringName = _box.current()
	var from: StringName = _box.from()
	for index: int in starts.size():
		var id: StringName = MasterBook.IDS[index]
		var glow: float = 0.05
		if id == now:
			# Bright enough for dark lettering, not so bright it blooms over it.
			glow = 0.95
		elif id == from:
			glow = 0.4
		starts[index].light(START_COLORS[id], glow)
	var play: GearButton = buttons[MasterBox.PLAY_ID]
	play.light(Gear.GO, 0.45 + pulse * 0.5 if music.playing else 0.12)
	var recording: float = 1.2 + pulse * 0.8 if music.playing else 1.0
	buttons[MasterBox.REC_ID].light(Gear.RECORD, recording if _box.is_recording() else 0.15)
	buttons[MasterBox.BYPASS_ID].light(BYPASS_LIGHT, 1.3 if _box.bypassed else 0.1)
	_move_needle(music, delta)
	var lines: PackedStringArray = _box.readout()
	if lines != _shown:
		_shown = lines
		for index: int in _lines.size():
			_lines[index].text = lines[index] if index < lines.size() else ""
	GearLook.light(_readout_paint, READOUT_INK, 0.05 + (0.1 if _box.bypassed else 0.0))


# --- the meter ---


## The needle follows the output's peak in dB, slowly, as a VU meter's does.
func _move_needle(music: SongPlayer, delta: float) -> void:
	var peak: float = music.output_peak if music.playing or music.output_peak > 0.0 else 0.0
	var db: float = 20.0 * log(maxf(peak, 0.00001)) / log(10.0)
	var goal: float = clampf(inverse_lerp(METER_FLOOR_DB, METER_TOP_DB, db), 0.0, 1.0)
	var rate: float = NEEDLE_RISE if goal > needle_at else NEEDLE_FALL
	needle_at = lerpf(needle_at, goal, 1.0 - exp(-rate * delta))
	needle.rotation.y = (0.5 - needle_at) * 2.0 * NEEDLE_SWING
	GearLook.light(_meter_paint, Color(1.0, 0.86, 0.6), 0.55 + needle_at * 0.4)


# --- building ---


## The low table it stands on: dark wood, solid.
func _build_table() -> void:
	var wood: Material = StudioLook.dark_wood()
	var top: StaticBody3D = Shapes.solid_box(TABLE, wood)
	top.position.y = TABLE_TOP - TABLE.y / 2.0
	# Down to the floor, so that nothing rolls under it and the player does
	# not walk through its legs.
	var under: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(TABLE.x - 0.1, TABLE_TOP - TABLE.y, TABLE.z - 0.1)
	under.shape = shape
	under.position.y = -(TABLE_TOP - TABLE.y) / 2.0 - TABLE.y / 2.0
	top.add_child(under)
	add_child(top)
	var legs: Material = StudioLook.wood()
	var height: float = TABLE_TOP - TABLE.y
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg: MeshInstance3D = Shapes.box(Vector3(0.05, height, 0.05), legs)
			leg.position = Vector3(
				x * (TABLE.x / 2.0 - 0.06), height / 2.0, z * (TABLE.z / 2.0 - 0.06)
			)
			add_child(leg)


## The box: a dark shell with a panel inset on its top.
func _build_box() -> void:
	var shell: StandardMaterial3D = Shapes.paint(SHELL, 0.0, 0.4)
	var case: MeshInstance3D = Shapes.box(BOX, shell)
	case.position.y = -BOX.y / 2.0
	deck.add_child(case)
	var panel: MeshInstance3D = Shapes.box(
		Vector3(BOX.x - 0.03, 0.002, BOX.z - 0.03), Shapes.paint(PANEL, 0.0, 0.6)
	)
	# Its top just under the deck's, so that the lettering stands over it.
	panel.position.y = -0.0006
	deck.add_child(panel)
	# A strip of warm light along its front edge, like the laptop's.
	var strip: MeshInstance3D = Shapes.box(
		Vector3(BOX.x - 0.12, 0.006, 0.004), Shapes.paint(READOUT_INK, 0.6, 0.4)
	)
	strip.position = Vector3(0.0, -BOX.y * 0.5, BOX.z / 2.0 + 0.002)
	deck.add_child(strip)
	GearLook.print_at(deck, "THE MASTER", Vector2(0.0, BOX.z / 2.0 - 0.024), GearLook.INK, 0, 0.012)


## The bridge at the back, its face leaning towards the player: the readout
## and the VU meter.
func _build_bridge() -> void:
	var shell: StandardMaterial3D = Shapes.paint(SHELL, 0.0, 0.4)
	face = Node3D.new()
	face.position = Vector3(0.0, BRIDGE_Y, BRIDGE_Z)
	face.rotation.x = BRIDGE_LEAN
	deck.add_child(face)
	var plate: MeshInstance3D = Shapes.box(Vector3(FACE.x, 0.016, FACE.y), shell)
	plate.position.y = -0.008
	face.add_child(plate)
	# What holds it up from behind, down to the deck.
	var back: MeshInstance3D = Shapes.box(Vector3(FACE.x, BRIDGE_Y + 0.02, 0.05), shell)
	back.position = Vector3(0.0, (BRIDGE_Y + 0.02) / 2.0 - 0.01, BRIDGE_Z - 0.035)
	deck.add_child(back)
	# Its name on the back, and a strip of warm light, for the room to find
	# it by from the door.
	var behind: float = BRIDGE_Z - 0.035 - 0.025 - 0.002
	var name: Label3D = GearLook.print_on("MASTER", 0.028, READOUT_INK)
	name.rotation = Vector3(0.0, PI, 0.0)
	name.position = Vector3(0.0, 0.032, behind)
	name.modulate = READOUT_INK
	deck.add_child(name)
	var strip: MeshInstance3D = Shapes.box(
		Vector3(FACE.x - 0.16, 0.005, 0.003), Shapes.paint(READOUT_INK, 0.9, 0.4)
	)
	strip.position = Vector3(0.0, 0.008, behind)
	deck.add_child(strip)
	# The readout: dark glass, and two lines on it.
	_readout_paint = GearLook.plastic(Color(0.03, 0.025, 0.02), 0.15)
	var glass: MeshInstance3D = Shapes.box(Vector3(READOUT.x, 0.003, READOUT.y), _readout_paint)
	glass.position = Vector3(READOUT_X, 0.0015, 0.0)
	face.add_child(glass)
	for line: int in 2:
		var tall: float = READOUT_LETTERS if line == 0 else READOUT_LETTERS * 0.72
		var label: Label3D = GearLook.print_at(
			face, "", Vector2(READOUT_X, -0.017 + line * 0.036), READOUT_INK, 0, tall
		)
		label.position.y = 0.004
		_lines.append(label)
	_build_meter()


## The VU meter: a cream face that glows, its scale, and the needle.
func _build_meter() -> void:
	_meter_paint = GearLook.plastic(Color(0.92, 0.86, 0.7), 0.5)
	var plate: MeshInstance3D = Shapes.box(Vector3(METER.x, 0.003, METER.y), _meter_paint)
	plate.position = Vector3(METER_X, 0.0015, 0.0)
	face.add_child(plate)
	var pivot: Vector3 = Vector3(METER_X, 0.004, METER.y / 2.0 - 0.012)
	var ink: StandardMaterial3D = Shapes.paint(Color(0.12, 0.1, 0.08), 0.0, 0.6)
	var red: StandardMaterial3D = Shapes.paint(Color(0.85, 0.12, 0.08), 0.3, 0.6)
	var ticks: int = 9
	for tick: int in ticks:
		var along: float = float(tick) / (ticks - 1)
		var turn: float = (0.5 - along) * 2.0 * NEEDLE_SWING
		var mark: MeshInstance3D = Shapes.box(
			Vector3(0.0022, 0.001, 0.009), red if along > 0.8 else ink
		)
		mark.position = pivot + Vector3(-sin(turn), 0.0, -cos(turn)) * 0.066
		mark.rotation.y = turn
		face.add_child(mark)
	GearLook.print_at(
		face, "VU", Vector2(METER_X, pivot.z - 0.022), Color(0.15, 0.12, 0.1), 0, 0.009
	)
	needle = Node3D.new()
	needle.position = pivot
	face.add_child(needle)
	var arm: MeshInstance3D = Shapes.box(
		Vector3(0.0016, 0.0015, 0.072), Shapes.paint(Color(0.1, 0.06, 0.05), 0.0, 0.5)
	)
	arm.position.z = -0.036
	needle.add_child(arm)
	var hub: MeshInstance3D = Shapes.cylinder(0.006, 0.004, ink)
	needle.add_child(hub)


## The knobs in their groups, each captioned, each with its name under it.
func _build_knobs() -> void:
	var places: Array[float] = []
	var x: float = 0.0
	for group: int in MasterBox.GROUPS.size():
		var first: int = MasterBox.GROUPS[group][1]
		for at: int in MasterBox.GROUPS[group][2]:
			if first + at > 0:
				x += KNOB_PITCH
			places.append(x)
		x += GROUP_GAP
	# The volume is bigger: a little more room before it.
	places[places.size() - 1] += 0.012
	var middle: float = (places[0] + places[places.size() - 1]) / 2.0
	for index: int in MasterBox.KNOBS.size():
		var knob_id: String = MasterBox.KNOBS[index]
		var group: String = _group_of(index)
		var big: bool = knob_id == MasterBook.VOLUME
		var knob: GearKnob = GearKnob.new(
			knob_id, VOLUME_RADIUS if big else KNOB_RADIUS, 0.03 if big else 0.024
		)
		knob.tint = GROUP_COLORS[group]
		var at: float = places[index] - middle
		_box.add_part(knob, deck, Vector3(at, 0.0, KNOB_Z))
		var under: float = KNOB_Z + (0.058 if big else 0.05)
		GearLook.print_at(
			deck, MasterBox.KNOB_LABELS[knob_id], Vector2(at, under), GearLook.INK, 0, LABEL_LETTERS
		)
	for group: Array in MasterBox.GROUPS:
		if String(group[0]).is_empty():
			continue
		var first: float = places[group[1]] - middle
		var last: float = places[group[1] + group[2] - 1] - middle
		var caption: Label3D = GearLook.print_at(
			deck,
			group[0],
			Vector2((first + last) / 2.0, KNOB_Z - 0.052),
			GROUP_COLORS[group[0]],
			0,
			CAPTION_LETTERS
		)
		caption.modulate = GROUP_COLORS[group[0]].lerp(GearLook.INK, 0.35)
		var rule: MeshInstance3D = Shapes.box(
			Vector3(last - first + KNOB_RADIUS * 2.4, 0.001, 0.0015),
			Shapes.paint(GROUP_COLORS[group[0]].darkened(0.4), 0.2, 0.6)
		)
		rule.position = Vector3((first + last) / 2.0, 0.0012, KNOB_Z - 0.04)
		deck.add_child(rule)


## PLAY, the starting points, BYPASS, with the computer's keys under them.
func _build_buttons() -> void:
	var count: int = MasterBook.IDS.size()
	var starts_wide: float = (count - 1) * BUTTON_PITCH
	var side: float = starts_wide / 2.0 + BUTTON_GAP + (START_KEY.x + SIDE_KEY.x) / 2.0
	# PLAY and REC share PLAY's place, half each (iteration 16, package E).
	var half: Vector3 = Vector3(SIDE_KEY.x / 2.0 - 0.004, SIDE_KEY.y, SIDE_KEY.z)
	var apart: float = SIDE_KEY.x / 4.0 + 0.001
	var play: GearButton = GearButton.new(MasterBox.PLAY_ID, half, "PLAY", BUTTON_LETTERS)
	_box.add_part(play, deck, Vector3(-side - apart, 0.0, BUTTON_Z))
	buttons[MasterBox.PLAY_ID] = play
	_hint("SPACE", -side - apart)
	var record: GearButton = GearButton.new(MasterBox.REC_ID, half, "REC", BUTTON_LETTERS)
	_box.add_part(record, deck, Vector3(-side + apart, 0.0, BUTTON_Z))
	buttons[MasterBox.REC_ID] = record
	_hint("R", -side + apart)
	for index: int in count:
		var id: StringName = MasterBook.IDS[index]
		var words: String = MasterBook.label(id).replace("DRUM AND BASS", "DRUM AND\nBASS")
		var key: GearButton = GearButton.new(
			"%s:%d" % [MasterBox.START, index], START_KEY, words, BUTTON_LETTERS
		)
		var x: float = index * BUTTON_PITCH - starts_wide / 2.0
		_box.add_part(key, deck, Vector3(x, 0.0, BUTTON_Z))
		starts.append(key)
		buttons[key.id] = key
		_hint(str(index + 1), x)
	GearLook.print_at(
		deck, "STARTING POINTS", Vector2(0.0, BUTTON_Z - 0.044), GearLook.INK, 0, CAPTION_LETTERS
	)
	var bypass: GearButton = GearButton.new(MasterBox.BYPASS_ID, SIDE_KEY, "BYPASS", BUTTON_LETTERS)
	_box.add_part(bypass, deck, Vector3(side, 0.0, BUTTON_Z))
	buttons[MasterBox.BYPASS_ID] = bypass
	_hint("B  HOLD", side)


func _hint(letters: String, x: float) -> void:
	GearLook.print_at(
		deck,
		letters,
		Vector2(x, BUTTON_Z + START_KEY.z / 2.0 + 0.017),
		GearLook.HINT,
		0,
		HINT_LETTERS
	)


func _group_of(index: int) -> String:
	for group: Array in MasterBox.GROUPS:
		if index >= group[1] and index < group[1] + group[2]:
			return group[0]
	return ""
