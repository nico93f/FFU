class_name PlugPanel
extends Node3D
## The lamps every easy machine has under its INTO plate (iteration 15,
## package F, as `auditions/2026-11-29-easy-inputs/` draws them), and its
## TAKE BACK button. Lit from its plug (`GearPlug.state`), the same on all
## four:
##
## - AS SENT, in the instrument's colour: it plays what the machine sent.
## - OLD CHORDS, amber: it does, over chords that have changed since (the
##   machine pressed again writes over them on the new ones). The Bop Pot has
##   none: drums have no chords.
## - CHANGED ON SYNTH 1 (DRUM MACHINE...), orange: changed there by hand.
##
## Under them TAKE BACK (Ctrl Z, or Backspace): the last press's write put
## back (`GearPlug.take_back`), lit while there is one to take back.
##
## Its origin is the middle of the lamps' top edge, lying on the machine's
## face; the player is on its +Z side. Every lamp is a dark pill with a lens
## at its left and its words; nothing of it casts a shadow.

## The TAKE BACK button's id, and the keys that press it.
const TAKE_BACK: String = "take_back"
## A lamp: across and up the face, how far apart, and its lettering.
const LAMP: Vector2 = Vector2(0.3, 0.046)
const LAMP_GAP: float = 0.008
const LETTERS: float = 0.0175
const LENS: float = 0.011
const BUTTON: Vector3 = Vector3(0.2, 0.012, 0.05)
const BUTTON_LETTERS: float = 0.019
## The colour TAKE BACK lights in while there is something to take back.
const TAKE_BACK_LIGHT: Color = Color(1.0, 0.86, 0.6)
## How bright a lamp is lit, and dark.
const LIT: float = 1.5
const DARK: float = 0.0
const SLOT: Color = Color(0.035, 0.035, 0.05)

## The lamps, AS SENT first: each [its lens, its slot's paint, its words].
var lamps: Array[Array] = []
var button: GearButton

var _plug: GearPlug
var _which: Array[int] = []
var _shown: Array = []
var _wide: float = LAMP.x


## Lamps for `plug`'s states on `machine`: three (`chordless`: two, no OLD
## CHORDS), each `wide` across; one under the other, or `across` side by
## side; TAKE BACK under them (or after them, across).
func _init(machine: Instrument, plug: GearPlug, wide: float = LAMP.x, across: bool = false) -> void:
	_plug = plug
	_wide = wide
	_which = [GearPlug.SENT, GearPlug.CHANGED]
	if not plug.chordless:
		_which.insert(1, GearPlug.OLD_CHORDS)
	var size: Vector2 = Vector2(wide, LAMP.y)
	for index: int in _which.size():
		var at: Vector3 = Vector3(0.0, 0.0, size.y / 2.0 + index * (size.y + LAMP_GAP))
		if across:
			at = Vector3(
				(index - (_which.size() - 1) / 2.0) * (size.x + LAMP_GAP), 0.0, size.y / 2.0
			)
		lamps.append(_lamp(size, at))
	var button_wide: float = minf(BUTTON.x, wide * 0.62)
	var place: Vector3 = Vector3(
		-wide / 2.0 + button_wide / 2.0,
		0.0,
		_which.size() * (size.y + LAMP_GAP) + BUTTON.z / 2.0 + 0.008
	)
	if across:
		# At the right end of the row.
		var row_end: float = _which.size() / 2.0 * (size.x + LAMP_GAP)
		place = Vector3(row_end + button_wide / 2.0 + 0.004, 0.0, size.y / 2.0)
	var narrow: bool = button_wide < 0.16
	button = GearButton.new(
		TAKE_BACK,
		Vector3(button_wide, BUTTON.y, BUTTON.z),
		"TAKE\nBACK" if narrow else "TAKE BACK",
		BUTTON_LETTERS * (0.8 if narrow else 1.0)
	)
	machine.add_part(button, self, place)
	var key: Label3D = GearLook.print_on("CTRL Z", 0.012, GearLook.HINT, HORIZONTAL_ALIGNMENT_LEFT)
	key.position = place + Vector3(button_wide / 2.0 + 0.014, GearLook.PRINT_LIFT, 0.0)
	add_child(key)
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var state: int = _plug.state()
	var can: bool = _plug.can_take_back()
	var title: String = _plug.title()
	var tint: Color = _instrument_colour()
	var wanted: Array = [state, can, title, tint]
	if wanted == _shown:
		return
	_shown = wanted
	for index: int in lamps.size():
		var which: int = _which[index]
		var on: bool = state == which
		var colour: Color = _colour_of(which, tint)
		var lens: GearLight = lamps[index][0]
		lens.light(colour, LIT if on else DARK)
		var slot: StandardMaterial3D = lamps[index][1]
		GearLook.light(slot, colour, 0.35 if on else 0.0)
		var words: Label3D = lamps[index][2]
		_fit(words, _words_of(which, title))
		words.modulate = colour.lightened(0.2) if on else Color(GearLook.INK, 0.45)
	button.light(TAKE_BACK_LIGHT, 1.0 if can else 0.0)


## A lamp's words at their height, or smaller if they would not fit its
## pill after the lens.
func _fit(label: Label3D, text: String) -> void:
	label.text = text
	var pixel: float = LETTERS / (GearLook.FONT_SIZE * GearLook.CAP_HEIGHT)
	var wide: float = (
		label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, GearLook.FONT_SIZE).x
		* pixel
	)
	var room: float = _wide - LAMP.y * 1.3
	if wide > room:
		pixel *= room / wide
	label.pixel_size = pixel


## Whether a key event is TAKE BACK's: Ctrl Z, or Backspace, going down.
static func is_take_back(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if key.physical_keycode == KEY_BACKSPACE:
		return true
	return key.physical_keycode == KEY_Z and (key.ctrl_pressed or key.meta_pressed)


## What each lamp says, for tests: the lit one's words, or "".
func says() -> String:
	var state: int = _plug.state()
	for index: int in lamps.size():
		if _which[index] == state:
			return _words_of(state, _plug.title())
	return ""


## What the line under the pointer says of TAKE BACK (iteration 17's
## `Instrument.pointed`): what a press of it would do.
func take_back_says() -> String:
	if _plug.can_take_back():
		return "TAKE BACK  what the last press wrote into %s, put back" % _plug.title()
	if _plug.state() == GearPlug.CHANGED:
		return "TAKE BACK  not over what was changed on %s by hand" % _plug.title()
	return "TAKE BACK  nothing to take back"


## Whether the lamp for that state (`GearPlug.SENT`...) is lit.
func lit(which: int) -> bool:
	var index: int = _which.find(which)
	return index >= 0 and (lamps[index][0] as GearLight).glow > 0.5


func _lamp(size: Vector2, at: Vector3) -> Array:
	var slot: StandardMaterial3D = GearLook.plastic(SLOT, 0.5)
	var pill: MeshInstance3D = Shapes.capsule(size.y / 2.0, size.x, slot)
	pill.rotation.z = PI / 2.0
	pill.scale = Vector3(0.22, 1.0, 1.0)
	pill.position = at + Vector3(0.0, 0.002, 0.0)
	add_child(pill)
	var lens: GearLight = GearLight.new(LENS)
	lens.position = at + Vector3(-size.x / 2.0 + size.y * 0.55, 0.008, 0.0)
	add_child(lens)
	var words: Label3D = GearLook.print_on("", LETTERS, GearLook.INK, HORIZONTAL_ALIGNMENT_LEFT)
	words.position = at + Vector3(-size.x / 2.0 + size.y * 1.05, 0.011, 0.0)
	add_child(words)
	return [lens, slot, words]


func _words_of(which: int, title: String) -> String:
	match which:
		GearPlug.SENT:
			return "AS SENT"
		GearPlug.OLD_CHORDS:
			return "OLD CHORDS"
	return "CHANGED ON %s" % title


func _colour_of(which: int, tint: Color) -> Color:
	match which:
		GearPlug.SENT:
			return tint
		GearPlug.OLD_CHORDS:
			return PlugLook.OLD_CHORDS
	return PlugLook.BY_HAND


## The colour of the instrument it is plugged into: its first track's.
func _instrument_colour() -> Color:
	var at: int = _plug.track()
	if at < 0:
		return Color.WHITE
	return _plug.music.song.tracks[at].color.lightened(0.15)
