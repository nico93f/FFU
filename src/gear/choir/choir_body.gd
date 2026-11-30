class_name ChoirBody
extends Node3D
## The Mouth Choir as an object (iteration 16, package G), as the design of
## 2026-11-27 draws it (`auditions/2026-11-27-instruments/`, its sheet and
## the user's "I love it"): a long box at hip height, five alien heads on a
## riser along its far edge, and its face laid out as every easy machine's
## since iteration 15's package F, an input plugged into a synthesizer. On
## it, from the far edge to the near one:
##
## - the riser with the five heads (`ChoirHead`), each with the note it sings
##   printed under it; at the right the INTO plate (the cable's sign,
##   `StudioCables`)
## - the screen of the synthesizer's notes (`ChoirScreen`), lying nearly flat
##   so that it hides no mouth; at the right, under the plate, the lamps and
##   TAKE BACK (`PlugPanel`)
## - the VOWEL slider (`ChoirVowel`), MOUTHS and SIZE
## - the seven chord buttons, the four SING pads, PLAY
## - the SOUND buttons, the name, the red button (and MUTE and SOLO)
##
## It builds all of that and lights it; what the parts do is `MouthChoir`.
## Its origin is on the floor in the middle of the box, and the player
## stands on the +Z side. Everything on top is placed on `deck`, whose origin
## is the middle of the top surface and which tips a little towards the
## player. The box stands on short feet, its body clear of the floor, so
## that a cable on the floor passes under it.

## The top of the box over the floor, and how far it tips towards the player.
const TOP: float = 0.84
const TILT: float = 0.12
## The top surface: across, and from its far edge to its near one; and how
## thick the slab is.
const WIDTH: float = 1.52
const FAR_Z: float = -0.44
const NEAR_Z: float = 0.42
const THICK: float = 0.07
## How far the body is off the floor, on its feet.
const CLEAR: float = 0.11
## The riser the heads stand on: how high over the deck, its near edge, and
## from where to where across (the INTO plate stands at its right, on the
## deck); where the heads stand on it, and where the note each sings is
## printed on its top in front of it.
const RISER_HIGH: float = 0.1
const RISER_NEAR: float = -0.2
const RISER_X: Vector2 = Vector2(-0.78, 0.41)
const HEADS_Z: float = -0.35
const LETTERS_Z: float = -0.218
## What of the instrument's own space the heads take, standing, turned up to
## the camera, an eye on a stalk: the face frames it whole.
const HEADS_BOX: AABB = AABB(Vector3(-0.8, 0.9, -0.5), Vector3(1.26, 0.44, 0.3))
const HEADS_X: Array[float] = [-0.64, -0.41, -0.18, 0.05, 0.28]
## The INTO plate, in the instrument's own space: on the deck at the far
## right corner (worked out from the deck's tilt: deck (0.59, 0, -0.40)).
const INTO_AT: Vector3 = Vector3(0.59, 0.888, -0.397)
## The screen: across its middle, where its foot is, how big, its pixels,
## how far it leans back.
const SCREEN_SIZE: Vector2 = Vector2(0.98, 0.19)
const SCREEN_PIXELS: Vector2i = Vector2i(900, 176)
const SCREEN_AT: Vector3 = Vector3(-0.2, 0.0, -0.02)
const SCREEN_TILT: float = 0.3
## The lamps and TAKE BACK, under the plate.
const LAMPS_AT: Vector2 = Vector2(0.59, -0.215)
const LAMPS_WIDE: float = 0.3
## The rows, from the far edge.
const VOWEL_ROW: float = 0.06
const PLAY_ROW: float = 0.205
const NEAR_ROW: float = 0.345
const VOWEL_X: float = -0.24
const KNOB_RADIUS: float = 0.03
const MOUTHS_X: float = 0.4
const SIZE_X: float = 0.62
const CHORD_BUTTON: Vector3 = Vector3(0.078, 0.012, 0.05)
const CHORD_X: float = -0.67
const CHORD_PITCH: float = 0.088
const SING_BUTTON: Vector3 = Vector3(0.108, 0.012, 0.056)
const SING_X: float = 0.0
const SING_PITCH: float = 0.124
const PLAY_X: float = 0.62
const SOUND_BUTTON: Vector3 = Vector3(0.1, 0.01, 0.046)
const SOUND_X: float = -0.65
const SOUND_PITCH: float = 0.112
const NAME_X: float = -0.06
const WIPE_X: float = 0.48
const LETTERS: float = 0.0135
const CAPTIONS: float = 0.0145
## The colours of its parts.
const BODY: Color = Color(0.16, 0.12, 0.2)
const LIP: Color = Color(0.55, 0.42, 0.62)
const SING_LIGHT: Color = Color(1.0, 0.45, 0.72)
const SOUND_LIGHT: Color = Color(0.72, 0.68, 1.0)
const NAME_COLOUR: Color = Color(1.0, 0.5, 0.78)

## The heads, the player's left first; the notes printed under them.
var heads: Array[ChoirHead] = []
var letters: Array[Label3D] = []
var deck: Node3D
var vowel: ChoirVowel
var lamps: PlugPanel
var screen: GearScreen
var chords: Array[GearButton] = []

var _choir: MouthChoir
var _sings: Array[GearButton] = []
var _sounds: Array[GearButton] = []
var _sound_caption: Label3D
var _captioned: String = ""
var _named: String = ""


func _init(choir: MouthChoir, screen_face: Control) -> void:
	_choir = choir
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, 0.0)
	deck.rotation.x = TILT
	add_child(deck)
	_build_box()
	_build_riser()
	_build_screen(screen_face)
	_build_vowel_row()
	_build_play_row()
	_build_near_row()
	lamps = PlugPanel.new(_choir, _choir.plug, LAMPS_WIDE)
	lamps.position = Vector3(LAMPS_AT.x, 0.0, LAMPS_AT.y)
	deck.add_child(lamps)
	# Everything on the top lies on it: casting shadows under the lamp would
	# only draw it all twice. The box itself and the heads' riser still do.
	for flat: Node in deck.find_children("*", "GeometryInstance3D", true, false):
		(flat as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var music: SongPlayer = _choir.music
	var style: ChoirStyle = _choir.style
	_name_chords(music.song.key)
	var heard: int = music.song.progression.at(music.bar) if music.playing else -1
	var held: int = _choir.hand.degree if _choir.hand != null else -1
	var beat: float = 1.0 - music.beat_phase
	for index: int in chords.size():
		var glow: float = 0.2
		if index == held and not _choir.singing_hand().is_empty():
			glow = 1.3
		elif index == heard:
			glow = 0.55 + 0.4 * beat * beat
		chords[index].light(Chord.color_of(index), glow)
	for index: int in _sings.size():
		_sings[index].light(SING_LIGHT, 1.15 if index == style.rhythm else 0.12)
	var sound: String = music.song.tracks[_choir.track].patch
	for index: int in _sounds.size():
		_sounds[index].light(SOUND_LIGHT, 1.0 if MouthChoir.SOUNDS[index][1] == sound else 0.1)
	var caption: String = "SOUND ON %s" % _choir.plug.title()
	if caption != _captioned:
		_captioned = caption
		_sound_caption.text = caption
	var play: GearButton = _choir.part(MouthChoir.PLAY) as GearButton
	play.light(Gear.GO, 0.9 + beat * 1.2 if music.playing else 0.18)
	vowel.place(_choir.vowel())
	var on_cap: bool = _choir.active == vowel.cap or _choir.active == vowel.slot
	vowel.light(on_cap, _choir.hovered == vowel.cap or _choir.hovered == vowel.slot)


# --- building ---


## The box: a slab with a lip round its top, a body under it down to short
## feet, something solid to walk into (clear of the floor, so that a cable
## lies under it), and a lamp over it.
func _build_box() -> void:
	var shell: StandardMaterial3D = Shapes.paint(BODY, 0.0, 0.55)
	var depth: float = NEAR_Z - FAR_Z
	var middle: float = (NEAR_Z + FAR_Z) / 2.0
	var slab: MeshInstance3D = Shapes.box(Vector3(WIDTH, THICK, depth), shell)
	slab.position = Vector3(0.0, -THICK / 2.0 - 0.001, middle)
	deck.add_child(slab)
	var lip: StandardMaterial3D = Shapes.paint(LIP, 0.0, 0.4)
	for side: float in [-1.0, 1.0]:
		var long: MeshInstance3D = Shapes.box(Vector3(WIDTH + 0.02, 0.016, 0.02), lip)
		long.position = Vector3(0.0, -0.004, middle + side * (depth / 2.0 + 0.005))
		deck.add_child(long)
		var short: MeshInstance3D = Shapes.box(Vector3(0.02, 0.016, depth + 0.02), lip)
		short.position = Vector3(side * (WIDTH / 2.0 + 0.005), -0.004, middle)
		deck.add_child(short)
	# The body under the deck, a little narrower: a cabinet on four feet.
	var high: float = TOP - THICK - CLEAR - 0.02
	var cabinet: MeshInstance3D = Shapes.box(Vector3(WIDTH - 0.08, high, depth - 0.1), shell)
	cabinet.position = Vector3(0.0, CLEAR + high / 2.0, middle * 0.9)
	add_child(cabinet)
	var band: MeshInstance3D = Shapes.box(
		Vector3(WIDTH - 0.06, 0.03, depth - 0.08), Shapes.paint(LIP.darkened(0.3), 0.0, 0.5)
	)
	band.position = Vector3(0.0, CLEAR + 0.015, middle * 0.9)
	add_child(band)
	var metal: StandardMaterial3D = Shapes.paint(Color(0.22, 0.2, 0.26), 0.0, 0.35)
	metal.metallic = 0.5
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var foot: MeshInstance3D = Shapes.cylinder(0.035, CLEAR, metal)
		foot.position = Vector3(
			corner.x * (WIDTH / 2.0 - 0.1),
			CLEAR / 2.0,
			middle * 0.9 + corner.y * (depth / 2.0 - 0.1)
		)
		add_child(foot)
	# The back, facing the room: its name.
	var back: Label3D = GearLook.print_on("MOUTH CHOIR", 0.05, NAME_COLOUR)
	back.rotation = Vector3(0.0, PI, 0.0)
	back.position = Vector3(0.0, TOP * 0.6, middle * 0.9 - (depth - 0.1) / 2.0 - 0.003)
	add_child(back)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDTH + 0.04, TOP + 0.1 - CLEAR, depth + 0.04)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, CLEAR + shape.size.y / 2.0, middle)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)
	var lamp: SpotLight3D = GearLook.lamp(31.0, 1.5)
	lamp.position = Vector3(0.0, 3.1, middle + 0.12)
	add_child(lamp)


## The riser along the far edge, the five heads on it, and under each the
## note it sings.
func _build_riser() -> void:
	var depth: float = RISER_NEAR - FAR_Z
	var wide: float = RISER_X.y - RISER_X.x
	var across: float = (RISER_X.x + RISER_X.y) / 2.0
	var riser: MeshInstance3D = Shapes.box(
		Vector3(wide, RISER_HIGH, depth), Shapes.paint(BODY.lightened(0.08), 0.0, 0.5)
	)
	riser.position = Vector3(across, RISER_HIGH / 2.0, (FAR_Z + RISER_NEAR) / 2.0)
	deck.add_child(riser)
	var edge: MeshInstance3D = Shapes.box(Vector3(wide, 0.012, 0.012), Shapes.paint(LIP, 0.0, 0.4))
	edge.position = Vector3(across, RISER_HIGH, RISER_NEAR)
	deck.add_child(edge)
	for index: int in HEADS_X.size():
		var head: ChoirHead = ChoirHead.new(index)
		_choir.add_part(head, deck, Vector3(HEADS_X[index], RISER_HIGH, HEADS_Z))
		heads.append(head)
		# The note it sings, on the riser's top in front of it.
		var letter: Label3D = GearLook.print_on("", 0.022, Color(1.0, 0.92, 0.7))
		letter.position = Vector3(HEADS_X[index], RISER_HIGH + GearLook.PRINT_LIFT, LETTERS_Z)
		deck.add_child(letter)
		letters.append(letter)


## The screen, lying nearly flat on a low wedge.
func _build_screen(face: Control) -> void:
	var run: float = SCREEN_SIZE.y * cos(SCREEN_TILT)
	var rise: float = SCREEN_SIZE.y * sin(SCREEN_TILT)
	var width: float = SCREEN_SIZE.x + GearScreen.BEZEL * 2.0
	var support: MeshInstance3D = Shapes.wedge(
		Vector3(width, rise, run), Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	)
	support.position = Vector3(SCREEN_AT.x, rise / 2.0, SCREEN_AT.z - run / 2.0)
	deck.add_child(support)
	screen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, face)
	screen.position = SCREEN_AT
	screen.rotation.x = SCREEN_TILT
	screen.translate_object_local(Vector3(0.0, GearScreen.THICKNESS + 0.001, 0.0))
	deck.add_child(screen)
	screen.on_demand = true


## VOWEL, MOUTHS and SIZE.
func _build_vowel_row() -> void:
	vowel = ChoirVowel.new()
	vowel.position = Vector3(VOWEL_X, 0.0, VOWEL_ROW)
	deck.add_child(vowel)
	_choir.add_part(vowel.slot, vowel, Vector3.ZERO)
	_choir.add_part(vowel.cap, vowel, Vector3.ZERO)
	vowel.print_marks(deck)
	var left: float = VOWEL_X - ChoirVowel.TRAVEL / 2.0
	_print("VOWEL", Vector2(left - 0.03, VOWEL_ROW + 0.005), GearLook.INK, -1, CAPTIONS)
	_print("Q W", Vector2(left - 0.03, VOWEL_ROW + 0.03), GearLook.HINT, -1, 0.0105)
	var knobs: Array[Array] = [
		[MouthChoir.MOUTHS_ID, MOUTHS_X, "MOUTHS", "D F", Color(1.0, 0.6, 0.8)],
		[MouthChoir.SIZE_ID, SIZE_X, "SIZE", "A S", Color(0.55, 0.85, 1.0)],
	]
	for knob: Array in knobs:
		var made: GearKnob = GearKnob.new(knob[0], KNOB_RADIUS, 0.034)
		made.tint = knob[4]
		_choir.add_part(made, deck, Vector3(knob[1], 0.0, VOWEL_ROW))
		_print(knob[2], Vector2(knob[1], VOWEL_ROW + 0.058), GearLook.INK, 0, CAPTIONS)
		_print(knob[3], Vector2(knob[1], VOWEL_ROW + 0.082), GearLook.HINT, 0, 0.0105)
	_print("1", Vector2(MOUTHS_X - 0.05, VOWEL_ROW + 0.03), GearLook.INK, 0, 0.011)
	_print("5", Vector2(MOUTHS_X + 0.05, VOWEL_ROW + 0.03), GearLook.INK, 0, 0.011)
	_print("TINY", Vector2(SIZE_X - 0.058, VOWEL_ROW + 0.03), GearLook.INK, 0, 0.0095)
	_print("GIANT", Vector2(SIZE_X + 0.062, VOWEL_ROW + 0.03), GearLook.INK, 0, 0.0095)


## The chord buttons, the SING pads and PLAY.
func _build_play_row() -> void:
	for index: int in Progression.DEGREES:
		var x: float = CHORD_X + index * CHORD_PITCH
		# Named for its chord once the key is known (`_name_chords`).
		var button: GearButton = GearButton.new(
			"%s:%d" % [MouthChoir.CHORD, index], CHORD_BUTTON, str(index + 1), LETTERS
		)
		_choir.add_part(button, deck, Vector3(x, 0.0, PLAY_ROW))
		chords.append(button)
		_print(str(index + 1), Vector2(x, PLAY_ROW + 0.042), GearLook.HINT, 0, 0.0105)
	var over: float = PLAY_ROW - SING_BUTTON.z / 2.0 - 0.016
	var middle: float = CHORD_X + 3.0 * CHORD_PITCH
	_print("CHORDS: TRY ONE", Vector2(middle, over), GearLook.INK, 0, CAPTIONS)
	var keys: Array[String] = ["Z", "X", "C", "V"]
	for index: int in ChoirStyle.RHYTHMS.size():
		var x: float = SING_X + index * SING_PITCH
		var button: GearButton = GearButton.new(
			"%s:%d" % [MouthChoir.SING, index], SING_BUTTON, ChoirStyle.RHYTHMS[index], 0.0145
		)
		_choir.add_part(button, deck, Vector3(x, 0.0, PLAY_ROW))
		_sings.append(button)
		_print(keys[index], Vector2(x, PLAY_ROW + 0.044), GearLook.HINT, 0, 0.0105)
	var sing_middle: float = SING_X + 1.5 * SING_PITCH
	_print("SING: PRESS TO SEND", Vector2(sing_middle, over), GearLook.INK, 0, CAPTIONS)
	var play: GearButton = GearButton.new(MouthChoir.PLAY, SING_BUTTON, "PLAY", 0.017)
	_choir.add_part(play, deck, Vector3(PLAY_X, 0.0, PLAY_ROW))
	_print("SPACE", Vector2(PLAY_X, PLAY_ROW + 0.044), GearLook.HINT, 0, 0.0105)


## The SOUND buttons, the name, and the red button.
func _build_near_row() -> void:
	for index: int in MouthChoir.SOUNDS.size():
		var x: float = SOUND_X + index * SOUND_PITCH
		var button: GearButton = GearButton.new(
			"%s:%d" % [MouthChoir.SOUND, index], SOUND_BUTTON, MouthChoir.SOUNDS[index][0], 0.0125
		)
		_choir.add_part(button, deck, Vector3(x, 0.0, NEAR_ROW))
		_sounds.append(button)
	var middle: float = SOUND_X + SOUND_PITCH
	var over: float = NEAR_ROW - SOUND_BUTTON.z / 2.0 - 0.016
	_sound_caption = _print("", Vector2(middle, over), GearLook.INK, 0, CAPTIONS)
	_print("[ ]", Vector2(middle, NEAR_ROW + 0.04), GearLook.HINT, 0, 0.0105)
	var title: Label3D = GearLook.print_at(
		deck, "MOUTH CHOIR", Vector2(NAME_X, NEAR_ROW - 0.006), NAME_COLOUR, 0, 0.032
	)
	title.outline_size = 0
	_print("FIVE HEADS SING THE CHORDS", Vector2(NAME_X, NEAR_ROW + 0.035), GearLook.INK, 0, 0.0105)
	_choir.add_part(WipeButton.new("SYNTH"), deck, Vector3(WIPE_X, 0.0, NEAR_ROW))
	_print(WipeButton.KEY_HINT, Vector2(WIPE_X, NEAR_ROW - 0.047), GearLook.HINT)
	_print(WipeButton.UNDER, Vector2(WIPE_X, NEAR_ROW + 0.047), GearLook.INK, 0, 0.0095)


## The chords' names on their buttons, written again only when the key
## changes.
func _name_chords(key: SongKey) -> void:
	var named: String = "%d %s" % [key.root, key.scale]
	if named == _named:
		return
	_named = named
	for index: int in chords.size():
		chords[index].relabel(Chord.new(key, index, ChoirStyle.COLOUR).name())


## Lettering on the deck: see `GearLook.print_at`.
func _print(
	text: String, at: Vector2, color: Color = GearLook.INK, side: int = 0, height: float = LETTERS
) -> Label3D:
	return GearLook.print_at(deck, text, at, color, side, height)
