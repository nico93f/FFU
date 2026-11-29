class_name GearProgression
extends Node3D
## The CHORD PROGRESSION part, the same on every easy instrument that plays
## notes: a block for each bar of the song's chords (the section's: the
## laptop's), each in its chord's colour with the chord's number big on it
## and its name small, the bar being heard lit up. They are the chords the
## instrument writes over. Built once and put on any instrument, as the
## cartridge slot is.
##
## Tapping a block steps its bar to the next chord (1, 2, ... 7, 1; with
## Shift, back; the wheel either way): that changes the song's progression,
## as the laptop does. Nothing already written moves with it (iteration 15,
## package B): the instrument used again writes over its notes on the new
## chords. A block past the progression's end shows a plus: tapping it makes
## the progression that long, repeating it. While the loop is stopped a
## tapped block lets its new chord be heard on the instrument's track.
##
## Until iteration 15's package B it had a switch, SONG or OWN (chords of
## the instrument's own), and went grey with NOTES BY HAND over a track
## edited by hand; both went with the parts that followed the chords. Now,
## given the instrument's plug (`plug`), its caption says WRITTEN OVER OLD
## CHORDS while what the instrument wrote is still in its synthesizer but
## the chords have changed since.
##
## It shows and changes the song's progression, so it needs no state of its
## own. An instrument makes one for its track and attaches it (`attach`);
## the instrument then hands it every press and turn of the wheel on its
## parts before its own `_press` (`Instrument.progressions`). With no track
## (-1) it previews nothing: for the laptop. Its parts are `progression:0`
## to `progression:3` (the tools: `tap=lug/progression:2`).
##
## Its origin is the middle of its footprint, on the surface it stands on;
## the player is on its +Z side.

## How many blocks: the most bars a progression has.
const BLOCKS: int = Progression.MOST
## The id of the blocks (`progression:2`).
const ID: String = "progression"
## What the caption says, and says while what the instrument wrote is over
## chords that have changed since.
const CAPTION: String = "CHORD PROGRESSION"
const OLD_CHORDS: String = "WRITTEN OVER OLD CHORDS"
## A block, how far apart they are, and a switch (the laptop's rockers are
## of its kind).
const BLOCK: Vector3 = Vector3(0.078, 0.016, 0.064)
const PITCH: float = 0.088
const SWITCH: Vector3 = Vector3(0.084, 0.016, 0.064)
## How tall SONG and OWN are, and how far the rocker tips.
const WORD_HEIGHT: float = 0.0125
const ROCK: float = 0.13
## The plinth they stand on: the margin round them, and the strip of it on
## the far side the caption is printed on.
const MARGIN: float = 0.016
const CAPTION_DEPTH: float = 0.03
const PLINTH_HEIGHT: float = 0.018
## Lettering: a chord's number, its name, the caption.
const NUMBER_HEIGHT: float = 0.024
const NAME_HEIGHT: float = 0.0105
const CAPTION_HEIGHT: float = 0.0105
## How far a block goes down when pressed, and how fast.
const TRAVEL: float = 0.005
const SPEED: float = 0.1
## How bright a block is: the bar being heard (and how much more on the
## beat), the others, and the hand's grey.
const PLAYING_GLOW: float = 0.3
const BEAT_GLOW: float = 0.3
## How far the block of the bar heard stands up, so it is seen from aside.
const RAISED: float = 0.006
const RESTING_GLOW: float = 0.22
## How much darker a block not being heard is.
const RESTING_SHADE: float = 0.5
## Lettering on a block not being heard.
const LIGHT_INK: Color = Color(1.0, 1.0, 1.0, 0.97)
const OUTLINE: Color = Color(0.03, 0.02, 0.05, 0.6)
const GREY: Color = Color(0.42, 0.42, 0.46)
## The lettering's colours where they are not the chord's: a warning (the
## caption over old chords, an easy machine's screen saying its notes were
## changed on the synthesizer), and a lit word.
const BY_HAND: Color = Color(1.0, 0.68, 0.25)
const SONG_LIGHT: Color = Color(1.0, 0.92, 0.78)
## A chord heard when a block is tapped while the loop is stopped: how many
## steps it rings.
const PREVIEW_STEPS: int = 6
const PREVIEW_VELOCITY: int = 84


## A block: one bar's chord.
class Block:
	extends GearPart
	var cap: MeshInstance3D
	var rim: MeshInstance3D
	var paint: StandardMaterial3D
	var rim_paint: StandardMaterial3D
	var number: Label3D
	var title: Label3D
	var _shown: Array = []

	## Light it: its cap's colour, its glow in `tint`, and the frame round
	## it. Only what changed is set: a material told anything is sent again.
	func light_up(albedo: Color, tint: Color, glow: float, rim_glow: float) -> void:
		var wanted: Array = [albedo, tint, glow, rim_glow]
		if wanted == _shown:
			return
		_shown = wanted
		paint.albedo_color = albedo
		GearLook.light(paint, tint, glow)
		GearLook.light(rim_paint, Color.WHITE, rim_glow)

	func _init(block_id: String) -> void:
		id = block_id
		# Matt, so that a lamp over the instrument does not wash it pale.
		paint = GearLook.plastic(GearLook.CAP, 0.8)
		cap = Shapes.box(BLOCK, paint)
		cap.position.y = BLOCK.y / 2.0
		add_child(cap)
		# A frame round it, lit white while its bar is heard.
		rim_paint = GearLook.plastic(GearLook.CHASSIS, 0.4)
		rim = Shapes.box(Vector3(BLOCK.x + 0.01, BLOCK.y * 0.6, BLOCK.z + 0.01), rim_paint)
		rim.position.y = BLOCK.y * 0.3
		add_child(rim)
		# White letters edged in dark read on every colour, lit or not.
		number = GearLook.print_on("1", NUMBER_HEIGHT, LIGHT_INK)
		number.outline_size = 10
		number.outline_modulate = OUTLINE
		number.position = Vector3(0.0, BLOCK.y / 2.0 + GearLook.PRINT_LIFT, -0.007)
		cap.add_child(number)
		title = GearLook.print_on("", NAME_HEIGHT, LIGHT_INK)
		title.outline_size = 12
		title.outline_modulate = OUTLINE
		title.position = Vector3(0.0, BLOCK.y / 2.0 + GearLook.PRINT_LIFT, BLOCK.z * 0.32)
		cap.add_child(title)
		hit = AABB(Vector3(-BLOCK.x / 2.0, 0.0, -BLOCK.z / 2.0), BLOCK).grow(0.004)
		touch = Vector3(0.0, BLOCK.y, 0.0)


## A rocker with a word on its far half (SONG) and one on its near half
## (OWN), tipped down on the one chosen, which is lit: the CHORD PROGRESSION
## part's own until iteration 15's package B, and still the studio laptop's
## NOW / BAR and CHORDS / ARRANGE, which say other words on it.
class Switch:
	extends GearPart
	var cap: MeshInstance3D
	var paint: StandardMaterial3D
	var song_word: Label3D
	var own_word: Label3D

	func _init(switch_id: String) -> void:
		id = switch_id
		paint = GearLook.plastic(GearLook.CAP, 0.45)
		cap = Shapes.box(SWITCH, paint)
		cap.position.y = SWITCH.y / 2.0
		add_child(cap)
		var face: float = SWITCH.y / 2.0 + GearLook.PRINT_LIFT
		song_word = GearLook.print_on("SONG", WORD_HEIGHT, GearLook.INK)
		song_word.position = Vector3(0.0, face, -SWITCH.z * 0.24)
		cap.add_child(song_word)
		own_word = GearLook.print_on("OWN", WORD_HEIGHT, GearLook.INK)
		own_word.position = Vector3(0.0, face, SWITCH.z * 0.24)
		cap.add_child(own_word)
		hit = AABB(Vector3(-SWITCH.x / 2.0, 0.0, -SWITCH.z / 2.0), SWITCH).grow(0.004)
		touch = Vector3(0.0, SWITCH.y, 0.0)


## The song player it shows and changes: the instrument's.
var music: SongPlayer
## The track a chord is heard on when a block is tapped while the loop is
## stopped, or -1 (the laptop: none). An instrument plugged into another
## changes it (`show_track`).
var track: int = -1
## How the chords' names are written on the blocks: `Chord.PLAIN` (Dm),
## `WARM` (Dm7)... For an instrument that plays chords, its own colour.
var colour: StringName = Chord.PLAIN:
	set(to):
		colour = to
		_refresh()
## The instrument's plug, if it has one: the caption says when what it
## wrote is over chords that have changed since (`GearPlug.OLD_CHORDS`).
var plug: GearPlug = null:
	set(into):
		plug = into
		_refresh()
## Where a chord tapped while the loop is stopped is heard: its root from
## `low` up, and the chord voiced within `voicing` over it, unless
## `roots_only` (the Lug's bass). The instrument says, as it writes.
var low: int = ChordPart.LOW
var voicing: Vector2i = ChordPart.VOICING
var roots_only: bool = false
var blocks: Array[Block] = []

var _prefix: String
var _caption: Label3D
var _plinth: Vector3
## What is shown, to light it every frame without asking again: the chords,
## and whether they are older than what was written.
var _chords: Progression = Progression.new()
var _old: bool = false


## A part for `on_track` (-1: none to hear a chord on), with its parts' ids
## starting with `prefix` (`progression:2`; an instrument with two of them
## gives the second another).
func _init(on_track: int = -1, prefix: String = ID) -> void:
	track = on_track
	_prefix = prefix
	_build()


func _exit_tree() -> void:
	_listen(false)


func _enter_tree() -> void:
	_listen(true)
	_refresh()


## Put it on an instrument: at `at` in the space of `onto` (the instrument
## or something on it), leaning towards the player by `lean` radians. Its
## parts become the instrument's, pressed by id, and it plays and shows the
## instrument's song player.
func attach(to: Instrument, onto: Node3D, at: Vector3, lean: float = 0.0) -> void:
	_listen(false)
	music = to.music
	position = at
	rotation.x = lean
	onto.add_child(self)
	for block: Block in blocks:
		to.add_part(block, self, block.position)
	to.progressions.append(self)
	_listen(true)
	_refresh()


## Hear a tapped chord on another track (an instrument plugged into another
## synthesizer).
func show_track(index: int) -> void:
	track = index
	_refresh()


## How wide and deep it is, for laying it out.
func size() -> Vector2:
	return Vector2(_plinth.x, _plinth.z)


# --- what it shows ---


## The chords it shows: the song's, of the section it is on.
func chords() -> Progression:
	return music.song.progression if music != null else Progression.new()


## Which block is the bar being heard, or -1 while the loop is stopped.
func playing_bar() -> int:
	if music == null or not music.playing:
		return -1
	return posmod(music.bar, _chords.size())


## How bright a block is lit right now (for tests: the bar heard is the
## brightest).
func glow(index: int) -> float:
	return blocks[index].paint.emission_energy_multiplier


## What a block says: its number and its name ("2 Dm7"), or "+" past the end.
func says(index: int) -> String:
	var block: Block = blocks[index]
	return ("%s %s" % [block.number.text, block.title.text]).strip_edges()


## What the caption says: CHORD PROGRESSION, or WRITTEN OVER OLD CHORDS.
func caption() -> String:
	return _caption.text


# --- pressing it ---


## A press on one of its parts, from the instrument: true if it was one.
## `backwards` (Shift) steps a block back.
func press(pressed: GearPart, backwards: bool = false) -> bool:
	if pressed is Block and pressed in blocks:
		step_block(pressed.index, -1 if backwards else 1)
		return true
	return false


## The wheel over one of its parts: true if it was one.
func wheel(over: GearPart, notches: int) -> bool:
	if over is Block and over in blocks:
		step_block(over.index, notches)
		return true
	return false


## Step a bar's chord on by `by` (back for a negative number): the song's
## progression changes, as on the laptop. A bar past the end makes the
## progression that long, repeating it, and changes no chord.
func step_block(bar: int, by: int) -> void:
	var shown: Progression = chords()
	var changed: Progression
	if bar >= shown.size():
		changed = shown.resized(bar + 1)
	else:
		changed = shown.with_chord(bar, shown.chords[bar] + by)
	music.set_progression(changed)
	if bar < changed.size() and not music.playing:
		_preview(changed.at(bar))


# --- drawn flat, on any screen ---


## A progression drawn flat in `rect` the way the part shows it: a block a
## bar in the chords' colours, the bar `playing` framed (-1: none), the
## chord's number and name on each; `bars` blocks in all, those past the
## progression's end empty. Grey when `followed` is false. For an
## instrument's screen and the laptop's.
static func draw_blocks(
	on: CanvasItem,
	rect: Rect2,
	chords_shown: Progression,
	key: SongKey,
	playing: int = -1,
	name_colour: StringName = Chord.PLAIN,
	bars: int = BLOCKS,
	followed: bool = true
) -> void:
	var gap: float = rect.size.x * 0.025
	var wide: float = (rect.size.x - gap * (bars - 1)) / bars
	var big: int = maxi(Gear.SMALLEST, int(rect.size.y * 0.42))
	var small: int = maxi(Gear.SMALLEST, int(rect.size.y * 0.2))
	for bar: int in bars:
		var box: Rect2 = Rect2(
			rect.position + Vector2(bar * (wide + gap), 0.0), Vector2(wide, rect.size.y)
		)
		if bar >= chords_shown.size():
			Gear.outline(on, box.grow(-2.0), Gear.RING, 6, 2)
			continue
		var chord: Chord = Chord.new(key, chords_shown.chords[bar], name_colour)
		var tint: Color = chord.color() if followed else GREY
		var lit: bool = bar == playing
		Gear.fill(on, box, tint if lit else tint.darkened(0.45), 6)
		if lit:
			Gear.outline(on, box.grow(3.0), Color.WHITE, 8, 2)
		var ink: Color = Gear.DARK_TEXT if lit else Color(1.0, 1.0, 1.0, 0.85)
		var upper: Rect2 = Rect2(box.position, Vector2(box.size.x, box.size.y * 0.62))
		Gear.text(on, upper, str(chord.number()), big, ink)
		var lower: Rect2 = Rect2(
			box.position + Vector2(0.0, box.size.y * 0.58), Vector2(box.size.x, box.size.y * 0.36)
		)
		Gear.text(on, lower, chord.name(), small, ink)


## A small keyboard drawn flat in `rect`, from `low` to `high` (MIDI
## pitches, both included), with `pitches` lit in `tint`: the notes of a
## chord, for those who want to see them.
static func draw_keys(
	on: CanvasItem, rect: Rect2, pitches: PackedInt32Array, tint: Color, low: int, high: int
) -> void:
	var whites: Array[int] = []
	for pitch: int in range(low, high + 1):
		if not _is_black(pitch):
			whites.append(pitch)
	if whites.is_empty():
		return
	var wide: float = rect.size.x / whites.size()
	for index: int in whites.size():
		var key: Rect2 = Rect2(
			rect.position + Vector2(index * wide, 0.0), Vector2(wide - 1.0, rect.size.y)
		)
		on.draw_rect(key, tint if whites[index] in pitches else Color(0.86, 0.86, 0.9))
	for index: int in whites.size():
		var pitch: int = whites[index] + 1
		if pitch > high or not _is_black(pitch):
			continue
		var key: Rect2 = Rect2(
			rect.position + Vector2((index + 0.68) * wide, 0.0),
			Vector2(wide * 0.64, rect.size.y * 0.6)
		)
		on.draw_rect(key, tint.darkened(0.15) if pitch in pitches else Color(0.08, 0.08, 0.1))


static func _is_black(pitch: int) -> bool:
	return posmod(pitch, 12) in [1, 3, 6, 8, 10]


# --- inside ---


func _listen(on: bool) -> void:
	if music == null:
		return
	var connected: bool = music.chords_changed.is_connected(_refresh)
	if on and not connected:
		music.chords_changed.connect(_refresh)
		music.song_changed.connect(_on_song_changed)
	elif not on and connected:
		music.chords_changed.disconnect(_refresh)
		music.song_changed.disconnect(_on_song_changed)


## A note changed on the instrument's track may change whether what it wrote
## is still over the chords it was written on: cheap to look again.
func _on_song_changed() -> void:
	if plug != null and (plug.state() == GearPlug.OLD_CHORDS) != _old:
		_refresh()


## Write what the blocks and the caption say, from the song: only when it
## changes, not every frame.
func _refresh() -> void:
	if music == null or blocks.is_empty():
		return
	_chords = chords()
	_old = plug != null and plug.state() == GearPlug.OLD_CHORDS
	for index: int in blocks.size():
		var block: Block = blocks[index]
		if index >= _chords.size():
			block.number.text = "+"
			block.title.text = ""
			continue
		var chord: Chord = Chord.new(music.song.key, _chords.chords[index], colour)
		block.number.text = str(chord.number())
		_name(block.title, chord.name())
	_caption.text = OLD_CHORDS if _old else CAPTION
	_caption.modulate = BY_HAND if _old else GearLook.INK


func _process(delta: float) -> void:
	if music == null:
		return
	var heard: int = playing_bar()
	var beat: float = 1.0 - music.beat_phase
	var pulse: float = beat * beat
	for index: int in blocks.size():
		var block: Block = blocks[index]
		var down: float = BLOCK.y / 2.0 - (TRAVEL if block.held else 0.0)
		if index == heard and not block.held:
			down += RAISED
		block.cap.position.y = move_toward(block.cap.position.y, down, SPEED * delta)
		var hover: float = 0.25 if block.hovered else 0.0
		if index >= _chords.size():
			block.light_up(GearLook.CAP.lightened(hover), Color.WHITE, hover * 0.5, 0.0)
			block.number.modulate = Color(GearLook.INK, 0.5)
			continue
		var tint: Color = Chord.color_of(_chords.chords[index])
		var lit: bool = index == heard
		# The bar heard is bright with dark letters; the others a deep shade
		# of their colour with light ones, so every colour stays a colour.
		if lit:
			var glow_lit: float = PLAYING_GLOW + BEAT_GLOW * pulse + hover
			block.light_up(tint.lightened(hover * 0.3), tint, glow_lit, 1.2 + pulse)
		else:
			var resting: Color = tint.darkened(RESTING_SHADE).lerp(tint, hover)
			block.light_up(resting, tint, RESTING_GLOW + hover, 0.0)
		block.number.modulate = LIGHT_INK
		block.title.modulate = LIGHT_INK


## A chord's name on its block, smaller if it is long (Bbmaj7, F#m7b5) so
## that it stays on the block.
func _name(label: Label3D, title: String) -> void:
	label.text = title
	var room: float = BLOCK.x * 0.86
	var wide: float = title.length() * NAME_HEIGHT * 0.78
	var tall: float = NAME_HEIGHT * minf(1.0, room / maxf(wide, 0.0001))
	label.pixel_size = tall / (GearLook.FONT_SIZE * GearLook.CAP_HEIGHT)


## Let a chord be heard on the track, a moment: its root, and the chord
## voiced over it unless the instrument plays roots only (the Lug).
func _preview(degree: int) -> void:
	if track < 0 or music == null:
		return
	var chord: Chord = Chord.new(music.song.key, degree, colour)
	var pitches: PackedInt32Array = PackedInt32Array([chord.root_pitch(low)])
	if not roots_only:
		pitches.append_array(chord.voiced(PackedInt32Array(), voicing.x, voicing.y))
	for pitch: int in pitches:
		music.preview_note(track, pitch, PREVIEW_VELOCITY, PREVIEW_STEPS)


func _build() -> void:
	var count: int = BLOCKS
	var row: float = (count - 1) * PITCH + BLOCK.x
	var wide: float = row
	var left: float = -wide / 2.0
	var deep: float = BLOCK.z + CAPTION_DEPTH + MARGIN * 2.0
	_plinth = Vector3(wide + MARGIN * 2.0, PLINTH_HEIGHT, deep)
	# The blocks' row sits towards the player; the caption on the far side.
	var row_z: float = deep / 2.0 - MARGIN - BLOCK.z / 2.0
	var plinth: MeshInstance3D = Shapes.box(_plinth, Shapes.paint(GearLook.CHASSIS, 0.0, 0.5))
	plinth.position = Vector3(0.0, PLINTH_HEIGHT / 2.0 - PLINTH_HEIGHT, 0.0)
	add_child(plinth)
	for index: int in count:
		var block: Block = Block.new("%s:%d" % [_prefix, index])
		# Where it goes; `attach` hands it to the instrument there.
		block.position = Vector3(left + BLOCK.x / 2.0 + index * PITCH, 0.0, row_z)
		blocks.append(block)
	var caption_z: float = -deep / 2.0 + MARGIN + CAPTION_DEPTH / 2.0 - 0.002
	_caption = GearLook.print_on(CAPTION, CAPTION_HEIGHT, GearLook.INK)
	_caption.position = Vector3(left + row / 2.0, GearLook.PRINT_LIFT, caption_z)
	add_child(_caption)
