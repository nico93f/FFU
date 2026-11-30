class_name ChordBarBody
extends Node3D
## The Chord Bar as an object: a long low bar on two legs at hip height,
## laid out since iteration 15's package F as page 03 of
## `auditions/2026-11-29-easy-inputs/` draws it, an input plugged into its
## synthesizer. On it, from the far edge to the near one:
##
## - the big screen on the left (its synthesizer's chord part, a bar a
##   column, `ChordBarScreen`), standing up on a wedge; on the right the
##   lamps and TAKE BACK (`PlugPanel`), under the INTO plate that stands on
##   the far edge (the cable's, `StudioCables`)
## - the seven chord buttons, a little screen in each cap (`ChordCaps`)
## - the STRUM strip
## - the RHYTHM buttons, the COLOUR buttons and HIGH / LOW
## - the SOUND buttons, PLAY, REC, the name and the red button
##
## On its back, facing the room, seven lights in the chords' colours: the
## chord being heard lit. It builds all of that and lights it; what the
## parts do is `ChordBar`.
##
## Its origin is on the floor in the middle of the instrument, and the player
## stands on the +Z side. Everything on top is placed on `deck`, whose origin
## is the middle of the top surface and which tips a little towards the
## player.

## The top of the bar over the floor, and how far it tips towards the
## player, in radians.
const TOP: float = 0.86
const TILT: float = 0.1
## The top surface: across, and from its far edge to its near one; and how
## thick the bar is.
const WIDTH: float = 1.66
const FAR_Z: float = -0.47
const NEAR_Z: float = 0.4
const THICK: float = 0.075
## The rows, from the far edge.
const PAD_ROW: float = -0.103
const STRIP_ROW: float = 0.046
const STYLE_ROW: float = 0.16
const NEAR_ROW: float = 0.318
## The seven chord buttons: from the middle of one to the next.
const PAD_PITCH: float = 0.2
## The big screen: its middle across, where its foot is, how big, its
## pixels and how far it stands up.
const SCREEN_SIZE: Vector2 = Vector2(1.1, 0.302)
const SCREEN_PIXELS: Vector2i = Vector2i(960, 264)
const SCREEN_AT: Vector3 = Vector3(-0.255, 0.0, -0.245)
const SCREEN_TILT: float = 0.76
## The lamps and TAKE BACK, at the top right.
const LAMPS_AT: Vector2 = Vector2(0.575, -0.458)
const LAMPS_WIDE: float = 0.4
## The style row: RHYTHM, COLOUR, HIGH / LOW.
const BUTTON: Vector3 = Vector3(0.112, 0.012, 0.056)
const RHYTHM_X: float = -0.73
const RHYTHM_PITCH: float = 0.124
const COLOUR_BUTTON: Vector3 = Vector3(0.1, 0.012, 0.05)
const COLOUR_X: float = -0.07
const COLOUR_PITCH: float = 0.11
const KNOB_X: float = 0.62
const KNOB_RADIUS: float = 0.034
## The near row: SOUND, PLAY, REC, the name, the red button.
const SOUND_BUTTON: Vector3 = Vector3(0.082, 0.01, 0.046)
const SOUND_X: float = -0.765
const SOUND_PITCH: float = 0.09
const PLAY_X: float = -0.15
const RECORD_X: float = -0.02
const NAME_X: float = 0.3
const WIPE_X: float = 0.75
## The legs, either side of the middle.
const LEG_X: float = 0.6
const LETTERS: float = 0.0135
const CAPTIONS: float = 0.0155
## The colours of its parts.
const BODY: Color = Color(0.14, 0.145, 0.17)
const LIP: Color = Color(0.45, 0.52, 0.5)
const RHYTHM_LIGHT: Color = Color(1.0, 0.62, 0.25)
const COLOUR_LIGHT: Color = Color(0.35, 0.95, 0.85)
const SOUND_LIGHT: Color = Color(0.72, 0.68, 1.0)
## How bright a chord button is: resting, the chord being heard (and how much
## more on the beat), the chord in the hands while the loop is stopped, and
## slapped.
const RESTING: float = 0.24
const HEARD: float = 0.42
const ON_BEAT: float = 0.22
const IN_HAND: float = 0.45
const SLAPPED: float = 0.75
## The white rim round the button of the chord being heard (twice as bright
## on the beat).
const RIM: float = 0.9
## A point on the strip flashes this bright when its note sounds, and fades
## over this long (milliseconds).
const FLASH: float = 3.2
const FLASH_MSEC: float = 380.0
const POINT_GLOW: float = 0.9
## A slap sinks the whole top this fast (metres a second), and it springs
## back this fast.
const THUMP: float = 0.16
const SINK_SPRING: float = 38.0
## The longest step the springs here are moved on in, in seconds.
const SPRING_STEP: float = 1.0 / 60.0
## The lights on the back, facing the room.
const BACK_LIGHT: float = 0.034

## The chord buttons, chord 1 first.
var pads: Array[ChordBarPad] = []
## The COLOUR buttons, PLAIN first.
var colours: Array[GearButton] = []
var strip: ChordBarStrip
var deck: Node3D
## The lights on its back, chord 1 first, as seen from the player's side.
var back_lights: Array[GearLight] = []
## The lamps and TAKE BACK.
var lamps: PlugPanel
var screen: GearScreen

var _bar: ChordBar
var _named: String = ""
## How far a slap has sunk the whole top, and how fast it is moving.
var _sink: float = 0.0
var _sink_speed: float = 0.0
var _rhythms: Array[GearButton] = []
var _sounds: Array[GearButton] = []
var _flashed: Dictionary[int, int] = {}
var _last_step: int = -1
var _sound_caption: Label3D
var _captioned: String = ""


func _init(chord_bar: ChordBar, screen_face: Control) -> void:
	_bar = chord_bar
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, 0.0)
	deck.rotation.x = TILT
	add_child(deck)
	_build_bar()
	_build_pads()
	_build_strip()
	_build_style_row()
	_build_near_row()
	_build_screen(screen_face)
	_build_back()
	lamps = PlugPanel.new(_bar, _bar.plug, LAMPS_WIDE)
	lamps.position = Vector3(LAMPS_AT.x, 0.0, LAMPS_AT.y)
	deck.add_child(lamps)


func _process(delta: float) -> void:
	var music: SongPlayer = _bar.music
	_wobble(minf(delta, 0.05))
	_name_pads(music.song.key)
	_light_pads(music)
	_light_strip(music)
	for index: int in colours.size():
		var chosen: bool = Chord.COLOURS[index] == _bar.style.colour
		colours[index].light(COLOUR_LIGHT, 1.1 if chosen else 0.12)
	for index: int in _rhythms.size():
		var chosen: bool = index == _bar.style.rhythm
		_rhythms[index].light(RHYTHM_LIGHT, 1.15 if chosen else 0.12)
	var sound: String = music.song.tracks[_bar.track].patch
	for index: int in _sounds.size():
		var chosen: bool = ChordBar.SOUNDS[index][1] == sound
		_sounds[index].light(SOUND_LIGHT, 1.0 if chosen else 0.1)
	var caption: String = "SOUND ON %s" % _bar.plug.title()
	if caption != _captioned:
		_captioned = caption
		_sound_caption.text = caption
	var beat: float = 1.0 - music.beat_phase
	_button("play").light(Gear.GO, 0.9 + beat * 1.2 if music.playing else 0.18)
	var blink: bool = (Time.get_ticks_msec() / 300) % 2 == 0
	var recording: float = 1.6 + beat * 1.2 if music.playing else (1.6 if blink else 0.5)
	_button("record").light(Gear.RECORD, recording if _bar.recording else 0.16)


## A slap: the whole top gives a little and wobbles back.
func thump() -> void:
	_sink_speed += THUMP


## Where the far edge of the top is, across at `x`, in the instrument's
## space: the INTO plate stands just behind it.
func far_edge(x: float) -> Vector3:
	return deck.transform * Vector3(x, 0.0, FAR_Z)


func _wobble(delta: float) -> void:
	if _sink == 0.0 and _sink_speed == 0.0:
		return
	# A spring this stiff moved on in one long step swings wider each frame
	# (from about 40 ms a frame): in steps of a 60th of a second at most.
	var left: float = delta
	while left > 0.0:
		var step: float = minf(left, SPRING_STEP)
		left -= step
		_sink_speed += (-_sink * SINK_SPRING * SINK_SPRING - _sink_speed * 0.5 * SINK_SPRING) * step
		_sink += _sink_speed * step
	if absf(_sink) < 0.0002 and absf(_sink_speed) < 0.002:
		_sink = 0.0
		_sink_speed = 0.0
	deck.position.y = TOP - _sink


# --- lights ---


## Each chord button in its colour: bright while slapped, lit while its
## chord is heard (pulsing with the beat), and resting otherwise. The lights
## on the back show the progression to the room: its chords lit, the one
## heard bright, the others dark.
func _light_pads(music: SongPlayer) -> void:
	var heard: int = _bar.heard_degree()
	var beat: float = 1.0 - music.beat_phase
	var held: int = -1
	if _bar.hand != null and not music.playing:
		held = _bar.hand.degree
	var chords: Progression = music.song.progression
	for index: int in pads.size():
		var pad: ChordBarPad = pads[index]
		var glow: float = RESTING + (0.2 if pad.hovered else 0.0)
		var rim: float = 0.0
		if index == heard:
			glow = HEARD + ON_BEAT * beat * beat
			rim = RIM + RIM * beat
		elif index == held:
			glow = IN_HAND
			rim = RIM * 0.5
		if pad.held:
			glow = SLAPPED
		pad.light(Chord.color_of(index), glow, rim)
		var back: float = 0.08
		if index == heard:
			back = 3.0 + beat * 2.0
		elif pad.held:
			back = 2.0
		elif index in chords.chords:
			back = 0.7
		back_lights[index].light(Chord.color_of(index), back)


## The chord's notes on the strip where their pitches are, in its colour,
## each flashing as it sounds (from the hands, or from the loop).
func _light_strip(music: SongPlayer) -> void:
	var pitches: PackedInt32Array = _bar.shown_pitches()
	var chord: Chord = _bar.shown_chord()
	var tint: Color = chord.color() if chord != null else Color(0.85, 0.85, 0.9)
	var now: int = Time.get_ticks_msec()
	var mine: Track = music.song.tracks[_bar.track]
	var at: int = music.track_step(_bar.track) if music.playing else -1
	if at != _last_step and at >= 0:
		for note: Note in mine.notes_at(at):
			_flashed[note.pitch] = now
	_last_step = at
	var along: Array[float] = []
	var tints: Array[Color] = []
	var glows: Array[float] = []
	for pitch: int in pitches.slice(0, ChordBarStrip.POINTS):
		var last: int = maxi(_flashed.get(pitch, -100000), _bar.sounded.get(pitch, -100000))
		var fade: float = clampf(1.0 - (now - last) / FLASH_MSEC, 0.0, 1.0)
		along.append(_bar.strip_place(pitch))
		tints.append(tint)
		glows.append(POINT_GLOW + FLASH * fade * fade)
	var band: Color = mine.color
	band.a = 0.06 + music.track_level(_bar.track) * 0.5
	strip.show_notes(along, tints, glows, band)
	var active: GearPart = _bar.active
	var on_strip: bool = active != null and active.kind == ChordBar.STRUM
	strip.show_finger((active.index + 0.5) / ChordBarStrip.SEGMENTS if on_strip else -1.0)


## The chords' words on the buttons, written again only when the key changes.
func _name_pads(key: SongKey) -> void:
	var named: String = "%d %s" % [key.root, key.scale]
	if named == _named:
		return
	_named = named
	var moods: Array[String] = ChordBarStyle.moods(key)
	for index: int in pads.size():
		pads[index].word.text = moods[index]


func _button(id: String) -> GearButton:
	return _bar.part(id) as GearButton


# --- building ---


## The bar itself: a slab with a lip round its top, on two legs with feet,
## and something solid to walk into; a lamp over it.
func _build_bar() -> void:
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
	var under: MeshInstance3D = Shapes.box(
		Vector3(WIDTH - 0.1, 0.03, depth - 0.12), Shapes.paint(Color(0.06, 0.06, 0.07), 0.0, 0.6)
	)
	under.position = Vector3(0.0, -THICK - 0.015, middle)
	deck.add_child(under)
	var metal: StandardMaterial3D = Shapes.paint(Color(0.22, 0.23, 0.26), 0.0, 0.35)
	metal.metallic = 0.5
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = Shapes.cylinder(0.042, TOP - THICK - 0.03, metal)
		leg.position = Vector3(side * LEG_X, (TOP - THICK - 0.03) / 2.0, middle * 0.9)
		add_child(leg)
		var foot: MeshInstance3D = Shapes.cylinder(0.13, 0.03, shell)
		foot.position = Vector3(side * LEG_X, 0.015, middle * 0.9)
		(foot.mesh as CylinderMesh).top_radius = 0.1
		add_child(foot)
		var collar: MeshInstance3D = Shapes.cylinder(0.07, 0.04, lip)
		collar.position = Vector3(side * LEG_X, TOP - THICK - 0.04, middle * 0.9)
		add_child(collar)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDTH + 0.04, TOP + 0.1, depth + 0.04)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, shape.size.y / 2.0, middle)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)
	var lamp: SpotLight3D = GearLook.lamp(31.0, 1.5)
	lamp.position = Vector3(0.0, 3.1, middle + 0.12)
	add_child(lamp)


## The seven chord buttons, each carrying its cap's screen.
func _build_pads() -> void:
	for index: int in Progression.DEGREES:
		var x: float = (index - (Progression.DEGREES - 1) / 2.0) * PAD_PITCH
		var pad: ChordBarPad = ChordBarPad.new("chord:%d" % index)
		_bar.add_part(pad, deck, Vector3(x, 0.0, PAD_ROW))
		pad.carry(_bar.caps.quad(index, ChordBarPad.SCREEN))
		pads.append(pad)
	_print("1 - 7", Vector2(pads[0].position.x - 0.112, PAD_ROW + 0.06), GearLook.HINT, 0, 0.012)


func _build_strip() -> void:
	strip = ChordBarStrip.new()
	strip.position = Vector3(0.0, 0.0, STRIP_ROW)
	deck.add_child(strip)
	for segment: GearPart in strip.segments:
		_bar.add_part(segment, strip, segment.position)
	var after: float = ChordBarStrip.LENGTH / 2.0 + 0.035
	_print("STRUM", Vector2(after, STRIP_ROW - 0.012), GearLook.INK, 1, CAPTIONS)
	_print("SWIPE IT", Vector2(after, STRIP_ROW + 0.013), GearLook.HINT, 1, 0.011)


## RHYTHM, COLOUR and HIGH / LOW, each with its keys.
func _build_style_row() -> void:
	var keys: Array[String] = ["Z", "X", "C", "V", "B"]
	for index: int in ChordBarStyle.RHYTHMS.size():
		var x: float = RHYTHM_X + index * RHYTHM_PITCH
		var button: GearButton = GearButton.new(
			"rhythm:%d" % index, BUTTON, ChordBarStyle.RHYTHMS[index], LETTERS
		)
		_bar.add_part(button, deck, Vector3(x, 0.0, STYLE_ROW))
		_rhythms.append(button)
		_print(keys[index], Vector2(x, STYLE_ROW + 0.044), GearLook.HINT, 0, 0.0105)
	var over: float = STYLE_ROW - BUTTON.z / 2.0 - 0.017
	_print("RHYTHM", Vector2(RHYTHM_X + 2.0 * RHYTHM_PITCH, over), GearLook.INK, 0, CAPTIONS)
	var words: Array[String] = ["PLAIN", "WARM", "LUSH", "FLOATY"]
	for index: int in words.size():
		var x: float = COLOUR_X + index * COLOUR_PITCH
		var button: GearButton = GearButton.new(
			"%s:%d" % [ChordBar.COLOUR, index], COLOUR_BUTTON, words[index], 0.0125
		)
		_bar.add_part(button, deck, Vector3(x, 0.0, STYLE_ROW))
		colours.append(button)
	var colour_middle: float = COLOUR_X + 1.5 * COLOUR_PITCH
	_print("COLOUR", Vector2(colour_middle - 0.01, over), GearLook.INK, -1, CAPTIONS)
	_print("Q W", Vector2(colour_middle + 0.01, over), GearLook.HINT, 1, 0.0115)
	var knob: GearKnob = GearKnob.new(ChordBar.HEIGHT_ID, KNOB_RADIUS, 0.036)
	_bar.add_part(knob, deck, Vector3(KNOB_X, 0.0, STYLE_ROW - 0.005))
	knob.tint = Color(0.55, 0.85, 1.0)
	_print("HIGH / LOW", Vector2(KNOB_X + 0.09, over + 0.012), GearLook.INK, 1, CAPTIONS)
	_print("LOW", Vector2(KNOB_X - 0.07, STYLE_ROW + 0.01), GearLook.INK, 0, 0.0115)
	_print("HIGH", Vector2(KNOB_X + 0.075, STYLE_ROW + 0.01), GearLook.INK, 0, 0.0115)
	_print("A S", Vector2(KNOB_X, STYLE_ROW + 0.05), GearLook.HINT, 0, 0.0105)


## The SOUND buttons, PLAY and REC, the name, and the red button.
func _build_near_row() -> void:
	for index: int in ChordBar.SOUNDS.size():
		var x: float = SOUND_X + index * SOUND_PITCH
		var button: GearButton = GearButton.new(
			"sound:%d" % index, SOUND_BUTTON, ChordBar.SOUNDS[index][0], 0.0115
		)
		_bar.add_part(button, deck, Vector3(x, 0.0, NEAR_ROW))
		_sounds.append(button)
	var middle: float = SOUND_X + 2.5 * SOUND_PITCH
	var over: float = NEAR_ROW - SOUND_BUTTON.z / 2.0 - 0.017
	_sound_caption = _print("", Vector2(middle - 0.02, over), GearLook.INK, -1, CAPTIONS)
	_print("[ ]", Vector2(middle + 0.0, over), GearLook.HINT, 1, 0.0115)
	var names: Array[String] = ["play", "record"]
	var texts: Array[String] = ["PLAY", "REC"]
	var hints: Array[String] = ["SPACE", "R"]
	var at: Array[float] = [PLAY_X, RECORD_X]
	for index: int in 2:
		var button: GearButton = GearButton.new(names[index], BUTTON, texts[index], 0.017)
		_bar.add_part(button, deck, Vector3(at[index], 0.0, NEAR_ROW))
		_print(hints[index], Vector2(at[index], NEAR_ROW + 0.045), GearLook.HINT, 0, 0.0105)
	var mine: Color = _bar.music.song.tracks[_bar.track].color
	var title: Label3D = GearLook.print_at(
		deck, "CHORD BAR", Vector2(NAME_X, NEAR_ROW - 0.008), mine, 0, 0.03
	)
	title.outline_size = 0
	_print("SEVEN GOOD CHORDS", Vector2(NAME_X, NEAR_ROW + 0.035), GearLook.INK, 0, 0.0105)
	_bar.add_part(WipeButton.new("SYNTH"), deck, Vector3(WIPE_X, 0.0, NEAR_ROW))
	_print(WipeButton.KEY_HINT, Vector2(WIPE_X, NEAR_ROW - 0.047), GearLook.HINT)
	_print(WipeButton.UNDER, Vector2(WIPE_X, NEAR_ROW + 0.047), GearLook.INK, 0, 0.0095)


## The big screen standing up on a wedge along the far edge.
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


## On the back, facing the room: the name, and a light for each chord.
func _build_back() -> void:
	var face: float = FAR_Z - 0.012
	for index: int in Progression.DEGREES:
		var light: GearLight = GearLight.new(BACK_LIGHT)
		# The player's left is the room's right, seen from behind: chord 1 is
		# on the same end of the back as of the buttons.
		light.position = Vector3((index - 3) * PAD_PITCH * 0.83, -THICK * 0.5, face)
		light.rotation.x = -PI / 2.0
		deck.add_child(light)
		back_lights.append(light)
	var mine: Color = _bar.music.song.tracks[_bar.track].color
	var title: Label3D = GearLook.print_on("CHORD BAR", 0.03, mine)
	title.rotation = Vector3(0.0, PI, 0.0)
	title.position = Vector3(-0.62, -THICK * 0.5, face)
	deck.add_child(title)


## Lettering on the deck: see `GearLook.print_at`.
func _print(
	text: String, at: Vector2, color: Color = GearLook.INK, side: int = 0, height: float = LETTERS
) -> Label3D:
	return GearLook.print_at(deck, text, at, color, side, height)
