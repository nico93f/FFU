class_name LugBody
extends Node3D
## The Lug as an object: a chunky box on a short fat post, with a rubber
## bumper all round it, its top a faceplate that leans towards whoever plays
## it. It builds the object, says where every part is and lights it; what
## the parts do is `Lug`.
##
## Since iteration 15's package F it is laid out as page 02 of
## `auditions/2026-11-29-easy-inputs/` draws it: a remote for the
## synthesizer it is plugged into. Its origin is on the floor in the middle,
## and the player stands on the +Z side. Everything to press is on `face`:
## its origin is the middle of the faceplate, -Z up the slope, +Y out of the
## surface. From the far edge:
##
## - the screen on the left (the synthesizer's bass line, `LugScreen`); on
##   the right the lamps and TAKE BACK (`PlugPanel`), under the INTO plate
##   that stands on the far edge (the cable's, `StudioCables`)
## - THE KNOB on the left, the five words round it, "SYNTH 1'S SOUND" under
##   it; on the right the four GROOVE cards (`LugCard`), and under them the
##   eight note pads in two rows
## - along the near edge PLAY, REC, OCTAVE down and up, PUMP and the kick's
##   light, the name, and the red button that wipes the synthesizer
##
## The bumper glows in the colour of the synthesizer it is plugged into. The
## box (`box`, the post's top and everything on it) bounces a little on the
## kick while PUMP is on. All measurements are metres.

## The faceplate: how wide and deep, how high its middle is, and how far it
## leans towards the player, in radians.
const FACE: Vector2 = Vector2(1.1, 0.9)
const FACE_Y: float = 0.98
const TILT: float = 0.3
## The box under the faceplate, the bumper round it, and the post.
const BOX_THICK: float = 0.34
const BUMPER: float = 0.055
const POST_RADIUS: float = 0.15
const FOOT_RADIUS: float = 0.36
## The bumper's rubber, before it takes the colour of what it is plugged
## into.
const RUBBER: Color = Color(0.2, 0.42, 1.0)

## Where the parts are, across and up the faceplate.
const KNOB_AT: Vector2 = Vector2(-0.25, 0.078)
const WORD_RADIUS: float = 0.218
const WORD_HEIGHT: float = 0.021
## The screen: its middle across, where its foot is, its size and pixels,
## and how far it stands up from the face.
const SCREEN_AT: Vector2 = Vector2(-0.215, -0.185)
const SCREEN_SIZE: Vector2 = Vector2(0.64, 0.25)
const SCREEN_PIXELS: Vector2i = Vector2i(768, 300)
const SCREEN_TILT: float = 0.38
## The lamps and TAKE BACK, at the top right.
const LAMPS_AT: Vector2 = Vector2(0.355, -0.432)
const LAMPS_WIDE: float = 0.34
## The right half: GROOVE cards, two by two, over the eight pads.
const CARDS_X: Array[float] = [0.17, 0.39]
const CARDS_Z: Array[float] = [-0.1, -0.015]
const COLUMN_X: float = 0.122
const COLUMN_PITCH: float = 0.106
const PAD_ROWS: Array[float] = [0.105, 0.205]
const PAD: Vector3 = Vector3(0.096, 0.014, 0.086)
## The near row.
const ROW_Z: float = 0.335
const HINT_Z: float = 0.39
const BUTTON: Vector3 = Vector3(0.085, 0.012, 0.05)
const SMALL: Vector3 = Vector3(0.056, 0.012, 0.05)
const PLAY_X: float = -0.48
const RECORD_X: float = -0.385
const OCTAVE_X: float = -0.22
const PUMP_X: float = -0.04
const KICK_X: float = 0.048
const NAME_X: float = 0.21
const WIPE_X: float = 0.47
## From a row of buttons to the lettering over it.
const CAPTION: float = 0.043
const AMBER: Color = Color(0.91, 0.63, 0.3)
const PUMP_PINK: Color = Color(1.0, 0.45, 0.75)
const NEXT_AMBER: Color = Color(1.0, 0.7, 0.28)
## How much the bumper glows by itself, and how much more with the bass at
## its loudest: from across the room the Lug pulses with the bass.
const BUMPER_GLOW: float = 0.12
const BUMPER_BASS: float = 0.45
## How far the box sinks on a kick at its loudest with PUMP on, and its
## spring back.
const BOUNCE: float = 0.016
const BOUNCE_SPEED: float = 26.0
const BOUNCE_DAMPING: float = 0.35

var box: Node3D
var face: Node3D
var knob: LugKnob
var grooves: Array[GearButton] = []
var pads: Array[GearPad] = []
var kick_light: GearLight
var screen: GearScreen
## The lamps and TAKE BACK.
var lamps: PlugPanel

var _lug: Lug
var _pad_numbers: Array[Label3D] = []
var _pad_names: Array[Label3D] = []
var _glow: OmniLight3D
var _bumper: StandardMaterial3D
## LUG on the back of the box, for the room, and the knob's caption.
var _back_name: Label3D
var _sound_caption: Label3D
## The parts of the box on the faceplate that cast shadows.
var _casts: Array[GeometryInstance3D] = []
var _bounce: float = 0.0
var _bounce_speed: float = 0.0
## What the pads' names were written for (the bar of the chords, the chords,
## the key, the register), so they are written only when that changes.
var _named_for: String = ""
var _flashed: int = -1
var _captioned: String = ""


func _init(lug: Lug, screen_face: Control) -> void:
	_lug = lug
	box = Node3D.new()
	add_child(box)
	face = Node3D.new()
	face.position = Vector3(0.0, FACE_Y, 0.0)
	face.rotation.x = TILT
	box.add_child(face)
	_build_post()
	_build_box()
	_build_knob()
	_build_right()
	_build_near_row()
	_build_screen(screen_face)
	lamps = PlugPanel.new(_lug, _lug.plug, LAMPS_WIDE)
	lamps.position = Vector3(LAMPS_AT.x, 0.0, LAMPS_AT.y)
	face.add_child(lamps)


func _process(delta: float) -> void:
	var music: SongPlayer = _lug.music
	var mine: Track = music.song.tracks[_lug.track]
	var bass: float = music.track_level(_lug.track)
	knob.value = _lug.knob
	knob.tint = mine.color
	knob.swell = bass
	knob.owned = _lug.sound_is_mine()
	_glow.light_color = mine.color
	_glow.light_energy = 0.12 + bass * 0.9
	GearLook.light(_bumper, mine.color, BUMPER_GLOW + bass * BUMPER_BASS)
	_back_name.modulate = mine.color.lightened(0.2 + bass * 0.5)
	var caption: String = "%s'S SOUND" % _lug.plug.title()
	if caption != _captioned:
		_captioned = caption
		_sound_caption.text = caption
	_light_buttons(music)
	_light_pads(music, mine)
	_bounce_on_kick(music, delta)


## Where the hands wait, in the instrument's space: at the near edge, the
## left under the knob, the right under the pads.
func hand_rests() -> Array[Vector3]:
	var edge: Vector3 = face.transform * Vector3(0.0, -0.02, FACE.y / 2.0 + 0.07)
	return [edge + Vector3(KNOB_AT.x - 0.04, 0.0, 0.0), edge + Vector3(0.25, 0.0, 0.0)]


## Nothing lying flat on the faceplate casts a shadow (buttons, pads,
## lettering, the lamps): a shadow a centimetre long is not worth drawing
## everything again for the lamp's shadow, every frame. The knob does, and
## the box, the bumper and the post, and the hands.
func flat_shadows() -> void:
	for node: Node in face.find_children("*", "GeometryInstance3D", true, false):
		var shape: GeometryInstance3D = node as GeometryInstance3D
		if shape in _casts or knob.is_ancestor_of(shape):
			continue
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How far towards the player the near edge of the faceplate is, and how
## high, in the instrument's space.
func near_edge() -> Vector3:
	return face.transform * Vector3(0.0, 0.0, FACE.y / 2.0)


## Where the far edge of the faceplate is, across at `x`, in the
## instrument's space: the INTO plate stands just behind it.
func far_edge(x: float) -> Vector3:
	return face.transform * Vector3(x, 0.0, -FACE.y / 2.0)


# --- lights ---


func _light_buttons(music: SongPlayer) -> void:
	var beat: float = 1.0 - music.beat_phase
	var chosen: int = _lug.groove()
	for index: int in grooves.size():
		grooves[index].light(AMBER, 1.15 if index == chosen else 0.42)
	var play: GearButton = _lug.part("play") as GearButton
	play.light(Gear.GO, 0.9 + beat * 1.2 if music.playing else 0.18)
	var record: GearButton = _lug.part("record") as GearButton
	var recording: float = 1.4 + beat * 1.4 if music.playing else 1.2
	record.light(Gear.RECORD, recording if music.records(_lug.track) else 0.18)
	var kick: float = music.level(&"kick")
	var pump: GearButton = _lug.part("pump") as GearButton
	pump.light(PUMP_PINK, 1.0 + kick * 1.6 if _lug.pump_on() else 0.15)
	kick_light.light(Gear.RECORD, kick * 3.0 if _lug.pump_on() else kick * 0.8)
	for id: String in ["octave:-1", "octave:1"]:
		(_lug.part(id) as GearButton).light(Color.WHITE, 0.1)


## The pads in the synthesizer's colour, HOME brightest and the two into the
## next chord in amber; a pad flashes when the bass plays its note, and its
## name is the note it plays over the chord heard now.
func _light_pads(music: SongPlayer, mine: Track) -> void:
	var chords: Progression = music.song.progression
	var bar: int = posmod(music.bar if music.playing else 0, chords.size())
	var named: String = (
		"%d %s %s %d" % [bar, chords.to_array(), music.song.key.label(), _lug.register_low()]
	)
	if named != _named_for:
		_named_for = named
		for pad: int in pads.size():
			_pad_names[pad].text = _lug.pad_name(pad)
	var heard: Array[int] = _lug.pads_heard()
	var at: int = music.track_step(_lug.track) if music.playing else -1
	for pad: int in pads.size():
		var home: bool = LugGrooves.PAD_WORDS[pad] == "HOME"
		var next: bool = LugGrooves.PAD_WORDS[pad] == "NEXT"
		var tint: Color = NEXT_AMBER if next else mine.color
		var glow: float = 0.95 if home else (0.3 if next else 0.4)
		if pads[pad].held:
			glow = 2.2
		pads[pad].light(tint.lightened(0.25) if home else tint, glow)
		if at != _flashed and pad in heard:
			pads[pad].flash(0.8)
		var ink: Color = GearLook.DARK_INK if glow > GearLook.LIT_ENOUGH else GearLook.INK
		_pad_names[pad].modulate = ink
		_pad_numbers[pad].modulate = ink
	_flashed = at


## With PUMP on the box dips on the kick and springs back, past where it
## rests and back again.
func _bounce_on_kick(music: SongPlayer, delta: float) -> void:
	var goal: float = -BOUNCE * music.level(&"kick") if _lug.pump_on() else 0.0
	var step: float = minf(delta, 0.05)
	var pull: float = (goal - _bounce) * BOUNCE_SPEED * BOUNCE_SPEED
	_bounce_speed += (pull - _bounce_speed * 2.0 * BOUNCE_DAMPING * BOUNCE_SPEED) * step
	_bounce += _bounce_speed * step
	box.position.y = _bounce
	box.scale = Vector3(1.0 - _bounce * 0.6, 1.0 + _bounce * 1.2, 1.0 - _bounce * 0.6)


# --- building ---


func _build_post() -> void:
	var metal: StandardMaterial3D = Shapes.paint(Color(0.12, 0.12, 0.15), 0.0, 0.35)
	metal.metallic = 0.5
	var foot: MeshInstance3D = Shapes.cylinder(FOOT_RADIUS, 0.05, metal)
	foot.position.y = 0.025
	add_child(foot)
	var top: float = FACE_Y - BOX_THICK * 0.8
	var post: MeshInstance3D = Shapes.cylinder(POST_RADIUS, top, metal)
	post.position.y = top / 2.0
	add_child(post)
	var collar: MeshInstance3D = Shapes.cylinder(POST_RADIUS * 1.35, 0.05, metal)
	collar.position.y = top - 0.02
	add_child(collar)

	# Something to walk into, the size of the whole thing.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(FACE.x + BUMPER * 2.0, FACE_Y + 0.12, FACE.y * cos(TILT) + BUMPER * 2.0)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, shape.size.y / 2.0, 0.0)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)

	# A lamp over it, so it can be found from across the room and read close
	# up, and its own glow in the bass's colour.
	var lamp: SpotLight3D = GearLook.lamp(22.0, 2.2)
	lamp.position = Vector3(0.0, 2.9, 0.1)
	add_child(lamp)
	_glow = OmniLight3D.new()
	_glow.omni_range = 2.2
	_glow.position = Vector3(0.0, 0.45, 0.3)
	add_child(_glow)


## The box: a thick slab under the faceplate, a plate on top of it, and the
## bumper all round its edge.
func _build_box() -> void:
	var shell: StandardMaterial3D = Shapes.paint(Color(0.14, 0.16, 0.24), 0.0, 0.45)
	var slab: MeshInstance3D = Shapes.box(Vector3(FACE.x, BOX_THICK, FACE.y), shell)
	slab.position.y = -BOX_THICK / 2.0 - 0.002
	face.add_child(slab)
	_casts.append(slab)
	var plate: MeshInstance3D = Shapes.box(
		Vector3(FACE.x - 0.03, 0.006, FACE.y - 0.03),
		Shapes.paint(Color(0.145, 0.16, 0.22), 0.0, 0.6)
	)
	plate.position.y = -0.003
	face.add_child(plate)
	_bumper = GearLook.plastic(RUBBER, 0.85)
	var middle: float = -BOX_THICK * 0.42
	for side: float in [-1.0, 1.0]:
		var along: MeshInstance3D = Shapes.capsule(BUMPER, FACE.x + BUMPER * 2.0, _bumper)
		along.rotation.z = PI / 2.0
		along.position = Vector3(0.0, middle, side * FACE.y / 2.0)
		face.add_child(along)
		_casts.append(along)
		var across: MeshInstance3D = Shapes.capsule(BUMPER, FACE.y + BUMPER * 2.0, _bumper)
		across.rotation.x = PI / 2.0
		across.position = Vector3(side * FACE.x / 2.0, middle, 0.0)
		face.add_child(across)
		_casts.append(across)
	# Its name on the back, for whoever sees it from the room.
	_back_name = GearLook.print_on("LUG", 0.065, RUBBER)
	_back_name.rotation = Vector3(0.0, PI, 0.0)
	_back_name.position = Vector3(0.0, -BOX_THICK * 0.78, -FACE.y / 2.0 - 0.004)
	face.add_child(_back_name)
	# A thinner lip of the same rubber round the top edge of the faceplate.
	for side: float in [-1.0, 1.0]:
		var top_along: MeshInstance3D = Shapes.capsule(0.016, FACE.x + 0.02, _bumper)
		top_along.rotation.z = PI / 2.0
		top_along.position = Vector3(0.0, 0.002, side * (FACE.y / 2.0 - 0.004))
		face.add_child(top_along)
		var top_across: MeshInstance3D = Shapes.capsule(0.016, FACE.y + 0.02, _bumper)
		top_across.rotation.x = PI / 2.0
		top_across.position = Vector3(side * (FACE.x / 2.0 - 0.004), 0.002, 0.0)
		face.add_child(top_across)


## THE KNOB, the five words round it with a tick each, and under it whose
## sound it is.
func _build_knob() -> void:
	knob = LugKnob.new(Lug.KNOB)
	_lug.add_part(knob, face, Vector3(KNOB_AT.x, 0.0, KNOB_AT.y))
	for index: int in LugPath.WORDS.size():
		var angle: float = deg_to_rad(-135.0 + index * 67.5)
		var toward: Vector2 = Vector2(sin(angle), -cos(angle))
		var at: Vector2 = KNOB_AT + toward * WORD_RADIUS
		_print(LugPath.WORDS[index], at, GearLook.INK, 0, WORD_HEIGHT)
		var tick: MeshInstance3D = Shapes.box(
			Vector3(0.004, 0.002, 0.016), Shapes.paint(GearLook.INK, 0.4, 0.5)
		)
		var mark: Vector2 = KNOB_AT + toward * (LugKnob.RING_HALF * 0.97)
		tick.position = Vector3(mark.x, 0.001, mark.y)
		tick.rotation.y = -angle
		face.add_child(tick)
	_print("[ ]", KNOB_AT + Vector2(0.0, 0.158), GearLook.HINT, 0, 0.014)
	_sound_caption = _print("", KNOB_AT + Vector2(0.0, 0.198), GearLook.INK, 0, 0.019)


## GROOVE, as cards two by two, and the eight note pads under them.
func _build_right() -> void:
	for index: int in LugGrooves.NAMES.size():
		var card: LugCard = LugCard.new("%s:%d" % [Lug.GROOVE, index], index)
		var at: Vector3 = Vector3(CARDS_X[index % 2], 0.0, CARDS_Z[index / 2])
		_lug.add_part(card, face, at)
		grooves.append(card)
		var key: Label3D = GearLook.print_on("%d" % (index + 1), 0.011, GearLook.HINT)
		key.position = Vector3(
			LugCard.SIZE.x / 2.0 - 0.012,
			LugCard.SIZE.y + GearLook.PRINT_LIFT,
			-LugCard.SIZE.z / 2.0 + 0.012
		)
		card.add_child(key)
	var over: float = CARDS_Z[0] - LugCard.SIZE.z / 2.0 - 0.02
	var middle: float = (CARDS_X[0] + CARDS_X[1]) / 2.0
	_print("GROOVE: PRESS TO SEND", Vector2(middle, over), GearLook.INK, 0, 0.0145)
	var caption_z: float = PAD_ROWS[0] - PAD.z / 2.0 - 0.018
	_print("NOTES OF THE CHORD", Vector2(_column(1.5) - 0.02, caption_z), GearLook.INK, -1, 0.0135)
	_print("A - K", Vector2(_column(1.5) + 0.02, caption_z), GearLook.HINT, 1, 0.0135)
	var letters: String = "ASDFGHJK"
	for index: int in LugGrooves.PADS.size():
		var at: Vector3 = Vector3(_column(index % 4), 0.0, PAD_ROWS[index / 4])
		var pad: GearPad = GearPad.new("%s:%d" % [Lug.PAD, index], PAD)
		_lug.add_part(pad, face, at)
		pads.append(pad)
		var number: Label3D = GearLook.print_on("%d" % (index + 1), 0.026)
		number.position = Vector3(0.0, PAD.y + GearLook.PRINT_LIFT, -0.012)
		pad.add_child(number)
		_pad_numbers.append(number)
		var name_label: Label3D = GearLook.print_on("", 0.012)
		name_label.position = Vector3(0.0, PAD.y + GearLook.PRINT_LIFT, 0.026)
		pad.add_child(name_label)
		_pad_names.append(name_label)
		var letter: Label3D = GearLook.print_on(letters[index], 0.011, GearLook.HINT)
		letter.position = Vector3(
			PAD.x / 2.0 - 0.012, PAD.y + GearLook.PRINT_LIFT, -PAD.z / 2.0 + 0.012
		)
		pad.add_child(letter)


## PLAY, REC, OCTAVE, PUMP with the kick's light, the name, and the red
## button.
func _build_near_row() -> void:
	var play: GearButton = GearButton.new("play", BUTTON, "PLAY")
	_lug.add_part(play, face, Vector3(PLAY_X, 0.0, ROW_Z))
	_print("SPACE", Vector2(PLAY_X, HINT_Z), GearLook.HINT)
	var record: GearButton = GearButton.new("record", BUTTON, "REC")
	_lug.add_part(record, face, Vector3(RECORD_X, 0.0, ROW_Z))
	_print("R", Vector2(RECORD_X, HINT_Z), GearLook.HINT)
	for direction: int in [-1, 1]:
		var button: GearButton = GearButton.new(
			"%s:%d" % [Lug.OCTAVE, direction], SMALL, "-" if direction < 0 else "+", 0.022
		)
		_lug.add_part(button, face, Vector3(OCTAVE_X + direction * 0.032, 0.0, ROW_Z))
	_print("OCTAVE", Vector2(OCTAVE_X - 0.004, HINT_Z), GearLook.INK, -1)
	_print("Z X", Vector2(OCTAVE_X + 0.004, HINT_Z), GearLook.HINT, 1)
	var pump: GearButton = GearButton.new(Lug.PUMP, Vector3(0.1, 0.012, 0.05), "PUMP")
	_lug.add_part(pump, face, Vector3(PUMP_X, 0.0, ROW_Z))
	_print("P", Vector2(PUMP_X, HINT_Z), GearLook.HINT)
	kick_light = GearLight.new(0.011)
	kick_light.position = Vector3(KICK_X, 0.002, ROW_Z - 0.008)
	face.add_child(kick_light)
	_print("KICK", Vector2(KICK_X, ROW_Z + 0.026), GearLook.INK, 0, 0.01)
	_print("LUG", Vector2(NAME_X, ROW_Z - 0.004), RUBBER.lightened(0.35), 0, 0.05)
	_print("ONE-KNOB BASS", Vector2(NAME_X, ROW_Z + 0.044), RUBBER.lightened(0.2), 0, 0.012)
	_lug.add_part(WipeButton.new("SYNTH"), face, Vector3(WIPE_X, 0.0, ROW_Z))
	_print(WipeButton.KEY_HINT, Vector2(WIPE_X, ROW_Z - CAPTION), GearLook.HINT)
	_print(WipeButton.UNDER, Vector2(WIPE_X, ROW_Z + 0.045), GearLook.INK, 0, 0.011)


## The screen stands up from the faceplate on a wedge, along its far edge.
func _build_screen(screen_face: Control) -> void:
	var run: float = SCREEN_SIZE.y * cos(SCREEN_TILT)
	var rise: float = SCREEN_SIZE.y * sin(SCREEN_TILT)
	var near: float = SCREEN_AT.y
	var support: MeshInstance3D = Shapes.wedge(
		Vector3(SCREEN_SIZE.x + GearScreen.BEZEL * 2.0, rise, run),
		Shapes.paint(Color(0.1, 0.11, 0.16), 0.0, 0.5)
	)
	support.position = Vector3(SCREEN_AT.x, rise / 2.0, near - run / 2.0)
	face.add_child(support)
	screen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, screen_face)
	screen.position = Vector3(SCREEN_AT.x, 0.0, near)
	screen.rotation.x = SCREEN_TILT
	screen.translate_object_local(Vector3(0.0, GearScreen.THICKNESS + 0.001, 0.0))
	face.add_child(screen)
	screen.on_demand = true


static func _column(index: float) -> float:
	return COLUMN_X + index * COLUMN_PITCH


func _print(
	text: String,
	at: Vector2,
	color: Color = GearLook.INK,
	side: int = 0,
	height: float = GearLook.LETTERS
) -> Label3D:
	return GearLook.print_at(face, text, at, color, side, height)
