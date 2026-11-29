class_name StudioLaptopBody
extends Node3D
## The studio's laptop as an object: a table, and on it a laptop with the
## party laptop's look (`LaptopBody`: its shell, its keys, its strip of light
## along the front), its lid up like a laptop's so that its screen faces
## whoever works it. It builds the parts and lights them; what they do is
## `StudioLaptop`.
##
## On the keyboard, from the screen towards the player:
## - the song's CHORD PROGRESSION (`GearProgression`, no track): a block a
##   bar, a mark under the bar the next chord goes into; KEY - and KEY + and
##   SCALE to its left; BARS - and BARS + and the red button to its right;
## - the seven chords, each a block in its colour with its number and name,
##   the one being heard framed;
## - ten named progressions, five lo-fi and five house;
## - SLOWER, PLAY (the space bar) and FASTER, between two rockers: NOW / BAR
##   for the named progressions, and the screen's page, CHORDS / ARRANGE;
## - the trackpad, which is the tempo too: drag it, or tap it in time.
##
## On the ARRANGE page the screen is a touchscreen: its parts
## (`ScreenSpot`s, made by `ArrangePage`) lie on `surface`, over the glass.
##
## Its origin is on the floor in the middle of the table, the player on its
## +Z side. The keys lie on `deck`, the top of the laptop: its origin is the
## middle of that surface, -Z away from the player, +Y up. Metres.

const TABLE_TOP: float = LaptopBody.TABLE_TOP
const TABLE: Vector3 = Vector3(1.44, 0.05, 0.9)
const BASE: Vector3 = Vector3(1.18, 0.032, 0.64)
## Where the laptop's middle is on the table, towards the player.
const BASE_Z: float = 0.03
const TOP: float = TABLE_TOP + BASE.y
## The laptop's near edge, in the instrument's space.
const NEAR_Z: float = BASE_Z + BASE.z / 2.0

## The rows of the keyboard, on the deck, from the far one.
const ROW_SONG: float = -0.21
const ROW_CHORDS: float = -0.09
const ROW_NAMED: float = 0.008
const ROW_PLAY: float = 0.104
const PAD_Z: float = 0.228
## The CHORD PROGRESSION part, made bigger than on an instrument.
const STRIP_SCALE: float = 1.3
## It leans towards the player, so that its caption is seen over its blocks.
const STRIP_LEAN: float = 0.3
## Where its blocks' row is in its own space, made bigger.
const STRIP_ROW: float = 0.015 * STRIP_SCALE
## The chord keys: blocks of the same kind as the part's, a little bigger.
const CHORD_SCALE: float = 1.16
const CHORD_PITCH: float = 0.1
## How much darker a chord key's cap is than its colour, so that its white
## lettering reads.
const CHORD_SHADE: float = 0.25
## How tall a chord's name is on its key (before the key is made bigger).
const NAME_LETTERS: float = 0.0135
## The small keys: KEY, SCALE, BARS, and the named progressions.
const SMALL_KEY: Vector3 = Vector3(0.07, 0.013, 0.056)
const SMALL_PITCH: float = 0.078
const NAMED_KEY: Vector3 = Vector3(0.078, 0.013, 0.062)
const NAMED_PITCH: float = 0.086
const NAMED_GAP: float = 0.02
const PLAY_KEY: Vector3 = Vector3(0.36, 0.013, 0.062)
const TEMPO_KEY: Vector3 = Vector3(0.11, 0.013, 0.062)
const PAD: Vector3 = Vector3(0.32, 0.003, 0.13)
## Lettering: on the small keys, the computer key in front of a part, the
## captions over groups.
const KEY_LETTERS: float = 0.0115
const HINT_LETTERS: float = 0.011
const CAPTION_LETTERS: float = 0.0115

## The lid, hinged along the far edge and opened this far from lying flat
## behind the laptop, with the screen in it.
const LID: Vector3 = Vector3(1.16, 0.02, 0.53)
const LID_OPEN: float = 1.06
const SCREEN_SIZE: Vector2 = Vector2(1.08, 0.47)
const SCREEN_PIXELS: Vector2i = Vector2i(1080, 470)

## The song's progression on the back of the lid, for the room to see: a
## light a bar, this big, this far apart, and how bright.
const BACK_LIGHT: Vector2 = Vector2(0.2, 0.2)
const BACK_PITCH: float = 0.25
const BACK_GLOW: float = 0.5
const BACK_HEARD: float = 2.4

## How the named progressions are lit, by style.
const STYLE_COLORS: Dictionary[StringName, Color] = {
	ChordBook.LOFI: Color(1.0, 0.72, 0.45), ChordBook.HOUSE: Color(0.55, 0.72, 1.0)
}
const PLAIN_LIGHT: Color = Color(0.78, 0.82, 0.95)
## How far a chord key goes down, and how fast.
const TRAVEL: float = 0.005
const SPEED: float = 0.1

## The seven chord keys, chord 1 first.
var chord_keys: Array[GearProgression.Block] = []
var named_keys: Array[GearButton] = []
var deck: Node3D
var lid: Node3D
## What the ARRANGE page's spots lie on: the screen's glass, in its space.
var surface: Node3D
## The mark under the bar the next chord goes into.
var cursor_mark: MeshInstance3D

var _laptop: StudioLaptop
var _buttons: Dictionary[String, GearButton] = {}
var _pad: Pad
var _landing: GearProgression.Switch
var _page_switch: GearProgression.Switch
var _glow: OmniLight3D
var _screen_light: OmniLight3D
var _strip_light: StandardMaterial3D
var _mark_paint: StandardMaterial3D
## The lights on the back of the lid, and what they showed last.
var _back: Array[StandardMaterial3D] = []
var _back_shown: Array = []


## The trackpad: a flat part that lights up under the finger.
class Pad:
	extends GearPart
	var paint: StandardMaterial3D

	func _init(part_id: String) -> void:
		id = part_id
		paint = GearLook.plastic(LaptopBody.PLAIN, 0.7)
		var face: MeshInstance3D = Shapes.box(PAD, paint)
		face.position.y = PAD.y / 2.0
		add_child(face)
		hit = AABB(Vector3(-PAD.x / 2.0, 0.0, -PAD.z / 2.0), PAD).grow(0.004)
		touch = Vector3(0.0, PAD.y, 0.0)


func _init(laptop: StudioLaptop, screen_face: Control) -> void:
	_laptop = laptop
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, BASE_Z)
	add_child(deck)
	_build_table()
	_build_base()
	_build_song_row()
	_build_chord_keys()
	_build_named_keys()
	_build_play_row()
	_build_lid(screen_face)


func _process(delta: float) -> void:
	var music: SongPlayer = _laptop.music
	var beat: float = 1.0 - music.beat_phase
	var pulse: float = beat * beat
	var heard: int = music.chord(-1).degree if music.playing else -1
	var now: int = Time.get_ticks_msec()
	for degree: int in chord_keys.size():
		_light_chord(chord_keys[degree], degree, degree == heard, pulse, delta)
	var current: int = ChordBook.find(music.song.progression, music.song.key)
	for index: int in named_keys.size():
		var tint: Color = STYLE_COLORS[ChordBook.entry(index).style]
		var glow: float = 0.14
		if index == _laptop.waiting:
			glow = 1.8 if (now / 160) % 2 == 0 else 0.15
		elif index == current:
			glow = 0.95
		named_keys[index].light(tint, glow)
	for id: String in _buttons:
		if id != StudioLaptop.PLAY_ID and id != WipeButton.ID:
			_buttons[id].light(PLAIN_LIGHT, 0.05)
	var play: GearButton = _buttons[StudioLaptop.PLAY_ID]
	play.light(Gear.GO, 0.45 + pulse * 0.5 if music.playing else 0.12)
	_light_pad()
	_light_landing(delta)
	_light_page(delta)
	var arranging: bool = _laptop.page == StudioLaptop.ARRANGE_PAGE
	if surface.visible != arranging:
		surface.visible = arranging
	_place_mark(pulse)
	_light_back(music, heard >= 0, pulse)
	var tint_now: Color = Chord.color_of(heard) if heard >= 0 else PLAIN_LIGHT
	_glow.light_color = tint_now
	_glow.light_energy = 0.2 + (0.5 + pulse * 0.6 if heard >= 0 else 0.0)
	_screen_light.light_energy = 0.4
	GearLook.light(_strip_light, tint_now, 0.8 + pulse * 1.5 if heard >= 0 else 0.4)


## Write the chords' names on their keys again: the key or the keys' colour
## changed.
func rename_chords() -> void:
	var music: SongPlayer = _laptop.music
	for degree: int in chord_keys.size():
		var chord: Chord = Chord.new(music.song.key, degree, _laptop.strip.colour)
		var key: GearProgression.Block = chord_keys[degree]
		key.number.text = str(chord.number())
		key.title.text = chord.name()
		var room: float = GearProgression.BLOCK.x * 0.86
		var wide: float = chord.name().length() * NAME_LETTERS * 0.78
		var tall: float = NAME_LETTERS * minf(1.0, room / maxf(wide, 0.0001))
		key.title.pixel_size = tall / (GearLook.FONT_SIZE * GearLook.CAP_HEIGHT)


## A key by its id (not the chords, the named progressions or the pad).
func button(id: String) -> GearButton:
	return _buttons.get(id)


## The middle of the screen's picture, in the instrument's space.
static func screen_middle() -> Vector3:
	var on_lid: Vector3 = Vector3(0.0, GearScreen.THICKNESS * 0.5, -LID.z / 2.0)
	return _lid_origin() + Basis(Vector3.RIGHT, LID_OPEN) * on_lid


## The way the screen faces, in the instrument's space.
static func screen_facing() -> Vector3:
	return Basis(Vector3.RIGHT, LID_OPEN) * Vector3.UP


## Where the lid's hinge is, in the instrument's space.
static func _lid_origin() -> Vector3:
	return Vector3(0.0, TOP, BASE_Z - BASE.z / 2.0)


# --- lighting ---


func _light_chord(
	key: GearProgression.Block, degree: int, heard: bool, pulse: float, delta: float
) -> void:
	var down: float = GearProgression.BLOCK.y / 2.0 - (TRAVEL if key.held else 0.0)
	key.cap.position.y = move_toward(key.cap.position.y, down, SPEED * delta)
	var tint: Color = Chord.color_of(degree)
	var hover: float = 0.3 if key.hovered else 0.0
	# Always lit, like paint in pots; the chord being heard framed in white.
	var glow: float = 0.2 + hover + (pulse * 0.3 if heard else 0.0)
	var cap: Color = tint.darkened(CHORD_SHADE).lerp(tint, hover)
	key.light_up(cap, tint, glow, 1.0 + pulse if heard else 0.0)
	key.number.modulate = GearProgression.LIGHT_INK
	key.title.modulate = GearProgression.LIGHT_INK


func _light_pad() -> void:
	var taps: int = _laptop.taps()
	var glow: float = 0.06 + (0.25 if _pad.hovered else 0.0)
	if _pad.held:
		glow = 0.8
	elif taps > 0:
		glow += 0.3 * taps
	GearLook.light(_pad.paint, Color(0.6, 0.75, 1.0), glow)


## The back of the lid: the bars' chords in their colours, the bar heard
## bright on the beat. Set only when it changes.
func _light_back(music: SongPlayer, playing: bool, pulse: float) -> void:
	var chords: Progression = music.song.progression
	var heard: int = music.chord_bar() if playing else -1
	var shown: Array = [chords.chords, heard, snappedf(pulse, 0.1) if heard >= 0 else 0.0]
	if shown == _back_shown:
		return
	_back_shown = shown
	for bar: int in _back.size():
		if bar >= chords.size():
			_back[bar].albedo_color = LaptopBody.PLAIN
			GearLook.light(_back[bar], Color.BLACK, 0.0)
			continue
		var tint: Color = Chord.color_of(chords.chords[bar])
		_back[bar].albedo_color = tint.darkened(0.3)
		var glow: float = BACK_HEARD * (0.6 + 0.4 * pulse) if bar == heard else BACK_GLOW
		GearLook.light(_back[bar], tint, glow)


## The mark under the bar the next chord goes into: white, breathing.
func _place_mark(pulse: float) -> void:
	var block: GearProgression.Block = _laptop.strip.blocks[_laptop.cursor]
	cursor_mark.position = Vector3(
		block.position.x, 0.0025, block.position.z + GearProgression.BLOCK.z / 2.0 + 0.01
	)
	GearLook.light(_mark_paint, Color.WHITE, 1.6 + pulse * 1.4)


# --- building ---


func _build_table() -> void:
	var wood: StandardMaterial3D = Shapes.paint(LaptopBody.WOOD, 0.0, 0.6)
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.4)
	var top: MeshInstance3D = Shapes.box(TABLE, wood)
	top.position.y = TABLE_TOP - TABLE.y / 2.0
	add_child(top)
	var leg_height: float = TABLE_TOP - TABLE.y
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg: MeshInstance3D = Shapes.box(
				Vector3(LaptopBody.TABLE_LEG, leg_height, LaptopBody.TABLE_LEG), metal
			)
			leg.position = Vector3(
				x * (TABLE.x / 2.0 - 0.07), leg_height / 2.0, z * (TABLE.z / 2.0 - 0.07)
			)
			add_child(leg)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(TABLE.x, TABLE_TOP + 0.3, TABLE.z)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y / 2.0
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)
	var lamp: SpotLight3D = GearLook.lamp(28.0, 0.9)
	lamp.position = Vector3(0.0, 3.25, 0.15)
	add_child(lamp)
	_glow = OmniLight3D.new()
	_glow.omni_range = 2.4
	_glow.position = Vector3(0.0, 0.45, 0.0)
	add_child(_glow)


func _build_base() -> void:
	var shell: StandardMaterial3D = Shapes.paint(LaptopBody.SHELL, 0.0, 0.35)
	var base: MeshInstance3D = Shapes.box(BASE, shell)
	base.position = Vector3(0.0, -BASE.y / 2.0, 0.0)
	deck.add_child(base)
	_strip_light = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
	var strip: MeshInstance3D = Shapes.box(Vector3(BASE.x - 0.1, 0.008, 0.004), _strip_light)
	strip.position = Vector3(0.0, -BASE.y * 0.5, BASE.z / 2.0 + 0.002)
	deck.add_child(strip)


## The far row: KEY and SCALE, the song's progression, BARS and the red
## button.
func _build_song_row() -> void:
	var strip: GearProgression = _laptop.strip
	strip.music = _laptop.music
	strip.position = Vector3(0.0, 0.0, ROW_SONG)
	strip.rotation.x = STRIP_LEAN
	strip.scale = Vector3.ONE * STRIP_SCALE
	deck.add_child(strip)
	for block: GearProgression.Block in strip.blocks:
		_laptop.add_part(block, strip, block.position)
	_mark_paint = GearLook.plastic(Color.WHITE, 0.4)
	cursor_mark = Shapes.box(Vector3(GearProgression.BLOCK.x, 0.005, 0.009), _mark_paint)
	strip.add_child(cursor_mark)
	var row: float = ROW_SONG + STRIP_ROW
	var left: Array[Array] = [["root:-1", "KEY -"], ["root:1", "KEY +"], ["scale", "SCALE"]]
	for index: int in left.size():
		var x: float = -0.52 + index * SMALL_PITCH + (0.008 if index == 2 else 0.0)
		_small_key(left[index][0], left[index][1], Vector2(x, row))
	_caption("THE KEY", Vector2(-0.442, ROW_SONG - 0.05))
	var right: Array[Array] = [["bars:-1", "BARS -"], ["bars:1", "BARS +"]]
	for index: int in right.size():
		_small_key(right[index][0], right[index][1], Vector2(0.33 + index * SMALL_PITCH, row))
	_caption("HOW MANY BARS", Vector2(0.369, ROW_SONG - 0.05))
	var wipe: WipeButton = WipeButton.new("SONG")
	_laptop.add_part(wipe, deck, Vector3(0.515, 0.0, row))
	_hint(WipeButton.KEY_HINT, Vector2(0.515, row + 0.046))


## The seven chords: blocks in their colours, as on the part, to put into
## the bars. Their numbers are the computer's 1 to 7.
func _build_chord_keys() -> void:
	for degree: int in Progression.DEGREES:
		var key: GearProgression.Block = GearProgression.Block.new(
			"%s:%d" % [StudioLaptop.CHORD, degree]
		)
		key.scale = Vector3.ONE * CHORD_SCALE
		var x: float = (degree - (Progression.DEGREES - 1) / 2.0) * CHORD_PITCH
		_laptop.add_part(key, deck, Vector3(x, 0.0, ROW_CHORDS))
		chord_keys.append(key)
	_caption("CHORDS", Vector2(-0.47, ROW_CHORDS), 1)
	rename_chords()


## The named progressions: five lo-fi on Q to T, five house on Y to P.
func _build_named_keys() -> void:
	for index: int in ChordBook.size():
		var entry: ChordBook.Entry = ChordBook.entry(index)
		var side: float = -1.0 if entry.style == ChordBook.LOFI else 1.0
		var x: float = (index - (ChordBook.size() - 1) / 2.0) * NAMED_PITCH + side * NAMED_GAP
		var key: GearButton = GearButton.new(
			"%s:%d" % [StudioLaptop.PRESET, index], NAMED_KEY, entry.label, KEY_LETTERS
		)
		_laptop.add_part(key, deck, Vector3(x, 0.0, ROW_NAMED))
		named_keys.append(key)
		var letter: String = OS.get_keycode_string(StudioLaptop.PRESET_KEYS[index])
		_hint(letter, Vector2(x, ROW_NAMED + 0.043))
	var edge: float = (ChordBook.size() - 1) / 2.0 * NAMED_PITCH + NAMED_GAP + 0.05
	_caption("LO-FI", Vector2(-edge, ROW_NAMED), -1)
	_caption("HOUSE", Vector2(edge, ROW_NAMED), 1)


## SLOWER, PLAY, FASTER, and the trackpad: the tempo.
func _build_play_row() -> void:
	var play: GearButton = GearButton.new(StudioLaptop.PLAY_ID, PLAY_KEY, "PLAY", 0.014)
	_laptop.add_part(play, deck, Vector3(0.0, 0.0, ROW_PLAY))
	_buttons[StudioLaptop.PLAY_ID] = play
	_hint("SPACE", Vector2(0.0, ROW_PLAY + 0.043))
	var offset: float = PLAY_KEY.x / 2.0 + 0.02 + TEMPO_KEY.x / 2.0
	for side: int in [-1, 1]:
		var id: String = "%s:%d" % [StudioLaptop.TEMPO, side]
		var key: GearButton = GearButton.new(
			id, TEMPO_KEY, "SLOWER" if side < 0 else "FASTER", KEY_LETTERS
		)
		_laptop.add_part(key, deck, Vector3(side * offset, 0.0, ROW_PLAY))
		_buttons[id] = key
		_hint(StudioLaptop.KEY_HINTS[id], Vector2(side * offset, ROW_PLAY + 0.043))
	_build_landing(-offset - TEMPO_KEY.x / 2.0 - 0.1)
	_build_page_switch(offset + TEMPO_KEY.x / 2.0 + 0.1)
	_pad = Pad.new(StudioLaptop.PAD_ID)
	_laptop.add_part(_pad, deck, Vector3(0.0, 0.0, PAD_Z))
	var words: Array[Array] = [["TEMPO", -0.03, 0.014], ["DRAG IT, OR TAP IT IN TIME", 0.01, 0.009]]
	for line: Array in words:
		var label: Label3D = GearLook.print_at(
			_pad, line[0], Vector2(0.0, line[1]), GearLook.INK, 0, line[2]
		)
		label.position.y += PAD.y


## The NOW / BAR switch for the named progressions: a rocker of the kind
## the CHORD PROGRESSION part had for SONG / OWN (`GearProgression.Switch`),
## NOW on its far half.
func _build_landing(x: float) -> void:
	_landing = GearProgression.Switch.new(StudioLaptop.LAND_ID)
	_landing.song_word.text = "NOW"
	_landing.own_word.text = "BAR"
	_laptop.add_part(_landing, deck, Vector3(x, 0.0, ROW_PLAY))
	_hint(StudioLaptop.KEY_HINTS[StudioLaptop.LAND_ID], Vector2(x, ROW_PLAY + 0.043))
	var words: Label3D = GearLook.print_at(
		deck, "NAMED ONES\nLAND", Vector2(x - 0.052, ROW_PLAY), GearLook.INK, -1, CAPTION_LETTERS
	)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## The screen's page: a rocker like the other, CHORDS on its far half,
## ARRANGE on its near half.
func _build_page_switch(x: float) -> void:
	_page_switch = GearProgression.Switch.new(StudioLaptop.PAGE_ID)
	_page_switch.song_word.text = "CHORDS"
	_page_switch.own_word.text = "ARRANGE"
	for word: Label3D in [_page_switch.song_word, _page_switch.own_word]:
		word.pixel_size *= 0.8
	_laptop.add_part(_page_switch, deck, Vector3(x, 0.0, ROW_PLAY))
	_hint(StudioLaptop.KEY_HINTS[StudioLaptop.PAGE_ID], Vector2(x, ROW_PLAY + 0.043))
	var words: Label3D = GearLook.print_at(
		deck, "THE\nSCREEN", Vector2(x + 0.052, ROW_PLAY), GearLook.INK, 1, CAPTION_LETTERS
	)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _light_page(delta: float) -> void:
	var arranging: bool = _laptop.page == StudioLaptop.ARRANGE_PAGE
	var lit: Color = ArrangeScreen.LOOP_TINT
	var unlit: Color = Color(GearLook.INK, 0.35)
	_page_switch.song_word.modulate = unlit if arranging else GearProgression.SONG_LIGHT
	_page_switch.own_word.modulate = lit if arranging else unlit
	_page_switch.cap.rotation.x = GearProgression.ROCK if arranging else -GearProgression.ROCK
	var down: float = GearProgression.SWITCH.y / 2.0 - (TRAVEL if _page_switch.held else 0.0)
	_page_switch.cap.position.y = move_toward(_page_switch.cap.position.y, down, SPEED * delta)
	GearLook.light(_page_switch.paint, Color.WHITE, 0.25 if _page_switch.hovered else 0.0)


## The switch: tipped down on the one chosen, which is lit.
func _light_landing(delta: float) -> void:
	var bar: bool = _laptop.on_the_bar
	var lit: Color = GearProgression.SONG_LIGHT
	var unlit: Color = Color(GearLook.INK, 0.35)
	_landing.song_word.modulate = unlit if bar else lit
	_landing.own_word.modulate = lit if bar else unlit
	_landing.cap.rotation.x = GearProgression.ROCK if bar else -GearProgression.ROCK
	var down: float = GearProgression.SWITCH.y / 2.0 - (TRAVEL if _landing.held else 0.0)
	_landing.cap.position.y = move_toward(_landing.cap.position.y, down, SPEED * delta)
	GearLook.light(_landing.paint, Color.WHITE, 0.25 if _landing.hovered else 0.0)


## A small key with its name on it and its computer key printed in front.
func _small_key(id: String, title: String, at: Vector2) -> void:
	var key: GearButton = GearButton.new(id, SMALL_KEY, title, KEY_LETTERS)
	_laptop.add_part(key, deck, Vector3(at.x, 0.0, at.y))
	_buttons[id] = key
	_hint(StudioLaptop.KEY_HINTS[id], Vector2(at.x, at.y + 0.043))


func _hint(letter: String, at: Vector2) -> void:
	GearLook.print_at(deck, letter, at, GearLook.HINT, 0, HINT_LETTERS)


func _caption(words: String, at: Vector2, side: int = 0) -> void:
	GearLook.print_at(deck, words, at, GearLook.INK, side, CAPTION_LETTERS)


## The lid, up like a laptop's, with the screen in it facing the player.
func _build_lid(face: Control) -> void:
	lid = Node3D.new()
	lid.position = Vector3(0.0, 0.0, -BASE.z / 2.0)
	lid.rotation.x = LID_OPEN
	deck.add_child(lid)
	var back: MeshInstance3D = Shapes.box(LID, Shapes.paint(LaptopBody.SHELL, 0.0, 0.35))
	back.position = Vector3(0.0, -LID.y / 2.0, -LID.z / 2.0)
	lid.add_child(back)
	var screen: GearScreen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, face)
	screen.position = Vector3(0.0, GearScreen.THICKNESS * 0.5, -(LID.z - SCREEN_SIZE.y) / 2.0)
	lid.add_child(screen)
	surface = Node3D.new()
	surface.position = screen.position
	surface.visible = false
	lid.add_child(surface)
	_laptop.arrange.surface = surface
	# The song's progression on its back, facing the room: read from there,
	# so the first bar is on the room's left, the player's right.
	for bar: int in Progression.MOST:
		var paint: StandardMaterial3D = GearLook.plastic(LaptopBody.PLAIN, 0.4)
		var light: MeshInstance3D = Shapes.box(Vector3(BACK_LIGHT.x, 0.004, BACK_LIGHT.y), paint)
		var x: float = ((Progression.MOST - 1) / 2.0 - bar) * BACK_PITCH
		light.position = Vector3(x, -LID.y - 0.002, -LID.z * 0.55)
		lid.add_child(light)
		_back.append(paint)
	_screen_light = OmniLight3D.new()
	_screen_light.omni_range = 1.4
	_screen_light.light_color = Color(0.75, 0.8, 1.0)
	_screen_light.position = Vector3(0.0, 0.3, -LID.z * 0.5)
	lid.add_child(_screen_light)
