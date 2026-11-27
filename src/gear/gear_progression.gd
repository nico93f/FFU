class_name GearProgression
extends Node3D
## The CHORD PROGRESSION part, the same on every easy instrument that plays
## notes: a block for each bar of the chords the instrument follows, each in
## its chord's colour with the chord's number big on it and its name small,
## the bar being heard lit up; and one switch, SONG or OWN: the song's
## chords (the laptop's, the default) or chords of the instrument's own.
## Built once and put on any instrument, as the cartridge slot is.
##
## Tapping a block steps its bar to the next chord (1, 2, ... 7, 1; with
## Shift, back; the wheel either way). On SONG that changes the song's
## progression, as the laptop does, and everything that follows it; on OWN
## only this instrument's chords. A block past the progression's end shows a
## plus: tapping it makes the progression that long, repeating it. While the
## loop is stopped a tapped block lets its new chord be heard on the
## instrument's track. The switch flips SONG and OWN; OWN starts from the
## song's chords, so nothing is heard to change until a block is tapped.
##
## The player can always see what is followed. When the track's notes were
## written by hand (the keyboard, the drum machine, the booth) and do not
## follow any chords, the blocks go grey and the part says NOTES BY HAND; if
## the instrument's own part is still there, the switch says FOLLOW, and
## pressing it writes that part again over the chords (dropping the hand's
## changes: the player's choice).
##
## It shows and changes what the instrument's song player holds (the song's
## progression, the track's `ChordPart`), so it needs no state of its own.
## An instrument makes one for its track and attaches it (`attach`); the
## instrument then hands it every press and turn of the wheel on its parts
## before its own `_press` (`Instrument.progressions`). With no track (-1)
## it shows the song's progression only, with no switch: for the laptop.
## Its parts are `progression:0` to `progression:3` and `progression_source`
## (the tools: `tap=lug/progression:2`).
##
## Its origin is the middle of its footprint, on the surface it stands on;
## the player is on its +Z side.

## How many blocks: the most bars a progression has.
const BLOCKS: int = Progression.MOST
## The id of the blocks (`progression:2`) and of the switch.
const ID: String = "progression"
const SOURCE: String = "_source"
## A block, how far apart they are, and the switch.
const BLOCK: Vector3 = Vector3(0.078, 0.016, 0.064)
const PITCH: float = 0.088
const SWITCH: Vector3 = Vector3(0.084, 0.016, 0.064)
## How tall SONG and OWN are, and how far the rocker tips.
const WORD_HEIGHT: float = 0.0125
const ROCK: float = 0.13
const SWITCH_GAP: float = 0.032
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
## The lettering's colours where they are not the chord's.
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


## The switch: a rocker with SONG on its far half and OWN on its near half,
## tipped down on the one chosen, which is lit.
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
## The track whose chord part it shows, or -1 for the song's progression
## only. An instrument that switches tracks changes it (`show_track`).
var track: int = -1
## How the chords' names are written on the blocks: `Chord.PLAIN` (Dm),
## `WARM` (Dm7)... For an instrument that plays chords, its own colour.
var colour: StringName = Chord.PLAIN:
	set(to):
		colour = to
		_refresh()
var blocks: Array[Block] = []
## Null with no track.
var switch: Switch = null

var _prefix: String
var _caption: Label3D
var _switch_caption: Label3D = null
var _plinth: Vector3
## What is shown, to light it every frame without asking again: the chords,
## whether they are followed, and whether pressing the switch follows again.
var _chords: Progression = Progression.new()
var _following: bool = true
var _can_follow: bool = false


## A part for `on_track` (-1: the song's progression, no switch), with its
## parts' ids starting with `prefix` (`progression:2`, `progression_source`;
## an instrument with two of them gives the second another).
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
	if switch != null:
		to.add_part(switch, self, switch.position)
	to.progressions.append(self)
	_listen(true)
	_refresh()


## Show another track's part (an instrument that switches tracks).
func show_track(index: int) -> void:
	track = index
	_refresh()


## How wide and deep it is, for laying it out.
func size() -> Vector2:
	return Vector2(_plinth.x, _plinth.z)


# --- what it shows ---


## `ChordPart.SONG` or `ChordPart.OWN`: what the track's part follows (SONG
## while it has none).
func source() -> StringName:
	var part: ChordPart = _part()
	return part.source if part != null else ChordPart.SONG


## The chords it shows: the part's own on OWN, the song's otherwise.
func chords() -> Progression:
	var part: ChordPart = _part()
	if part != null and part.source == ChordPart.OWN and part.own != null:
		return part.own
	return music.song.progression if music != null else Progression.new()


## Whether the track's notes follow the chords shown: its part follows, or
## it has none and no notes either (nothing to follow yet).
func following() -> bool:
	if music == null or track < 0:
		return true
	var part: ChordPart = _part()
	if part != null:
		return part.following
	return music.song.tracks[track].is_empty()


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


## What the caption says: CHORD PROGRESSION, or NOTES BY HAND.
func caption() -> String:
	return _caption.text


# --- pressing it ---


## A press on one of its parts, from the instrument: true if it was one.
## `backwards` (Shift) steps a block back.
func press(pressed: GearPart, backwards: bool = false) -> bool:
	if pressed is Block and pressed in blocks:
		step_block(pressed.index, -1 if backwards else 1)
		return true
	if pressed != null and pressed == switch:
		flip()
		return true
	return false


## The wheel over one of its parts: true if it was one.
func wheel(over: GearPart, notches: int) -> bool:
	if over is Block and over in blocks:
		step_block(over.index, notches)
		return true
	return over != null and over == switch


## Step a bar's chord on by `by` (back for a negative number). A bar past
## the end makes the progression that long, repeating it, and changes no
## chord.
func step_block(bar: int, by: int) -> void:
	var shown: Progression = chords()
	var changed: Progression
	if bar >= shown.size():
		changed = shown.resized(bar + 1)
	else:
		changed = shown.with_chord(bar, shown.chords[bar] + by)
	if source() == ChordPart.OWN:
		var part: ChordPart = _part().copy()
		part.own = changed
		music.set_part(track, part, part.following)
	else:
		music.set_progression(changed)
	if bar < changed.size() and not music.playing:
		_preview(changed.at(bar))


## The switch: SONG to OWN and back, or, while the notes are by hand and the
## part is there, follow it again.
func flip() -> void:
	if switch == null or music == null:
		return
	var part: ChordPart = _part()
	if part != null and not part.following and not part.hits.is_empty():
		music.set_part(track, part)
		return
	var follow: bool = following()
	if part == null:
		part = ChordPart.new()
	else:
		part = part.copy()
	if part.source == ChordPart.SONG:
		part.go_own(music.song.progression)
	else:
		part.source = ChordPart.SONG
	music.set_part(track, part, follow)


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


func _part() -> ChordPart:
	if music == null or track < 0:
		return null
	return music.chord_part(track)


func _listen(on: bool) -> void:
	if music == null:
		return
	var connected: bool = music.chords_changed.is_connected(_refresh)
	if on and not connected:
		music.chords_changed.connect(_refresh)
		music.part_changed.connect(_on_part_changed)
		music.song_changed.connect(_on_song_changed)
	elif not on and connected:
		music.chords_changed.disconnect(_refresh)
		music.part_changed.disconnect(_on_part_changed)
		music.song_changed.disconnect(_on_song_changed)


func _on_part_changed(changed: int) -> void:
	if changed == track:
		_refresh()


## A note written by hand on a track without a part changes whether it
## follows: cheap to look again.
func _on_song_changed() -> void:
	if track >= 0 and _part() == null and following() != _following:
		_refresh()


## Write what the blocks and the switch say, from the song: only when it
## changes, not every frame.
func _refresh() -> void:
	if music == null or blocks.is_empty():
		return
	_chords = chords()
	_following = following()
	var part: ChordPart = _part()
	_can_follow = part != null and not part.following and not part.hits.is_empty()
	for index: int in blocks.size():
		var block: Block = blocks[index]
		if index >= _chords.size():
			block.number.text = "+"
			block.title.text = ""
			continue
		var chord: Chord = Chord.new(music.song.key, _chords.chords[index], colour)
		block.number.text = str(chord.number())
		_name(block.title, chord.name())
	_caption.text = "CHORD PROGRESSION" if _following else "NOTES BY HAND"
	_caption.modulate = GearLook.INK if _following else BY_HAND
	if switch != null:
		var own: bool = source() == ChordPart.OWN
		var mine: Color = music.song.tracks[track].color
		switch.song_word.modulate = SONG_LIGHT if not own else Color(GearLook.INK, 0.35)
		switch.own_word.modulate = mine.lightened(0.3) if own else Color(GearLook.INK, 0.35)
		# Down at the far edge for SONG, at the near edge for OWN.
		switch.cap.rotation.x = ROCK if own else -ROCK
		_switch_caption.text = "FOLLOW" if _can_follow else "CHORDS FROM"
		_switch_caption.modulate = BY_HAND if _can_follow else GearLook.INK


func _process(delta: float) -> void:
	if music == null:
		return
	var heard: int = playing_bar()
	var beat: float = 1.0 - music.beat_phase
	var pulse: float = beat * beat
	var now: int = Time.get_ticks_msec()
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
		if not _following:
			tint = tint.lerp(GREY, 0.75)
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
	if switch != null:
		var down_switch: float = SWITCH.y / 2.0 - (TRAVEL if switch.held else 0.0)
		switch.cap.position.y = move_toward(switch.cap.position.y, down_switch, SPEED * delta)
		var blink: bool = _can_follow and (now / 300) % 2 == 0
		var glow_switch: float = 0.9 if blink else (0.25 if switch.hovered else 0.0)
		GearLook.light(switch.paint, BY_HAND if _can_follow else Color.WHITE, glow_switch)


## A chord's name on its block, smaller if it is long (Bbmaj7, F#m7b5) so
## that it stays on the block.
func _name(label: Label3D, title: String) -> void:
	label.text = title
	var room: float = BLOCK.x * 0.86
	var wide: float = title.length() * NAME_HEIGHT * 0.78
	var tall: float = NAME_HEIGHT * minf(1.0, room / maxf(wide, 0.0001))
	label.pixel_size = tall / (GearLook.FONT_SIZE * GearLook.CAP_HEIGHT)


## Let a chord be heard on the track, a moment: its root on a bass, the
## chord voiced as the part voices it on anything else.
func _preview(degree: int) -> void:
	if track < 0 or music == null:
		return
	var part: ChordPart = _part()
	var low: int = part.low if part != null else ChordPart.LOW
	var chord: Chord = Chord.new(music.song.key, degree, colour)
	var pitches: PackedInt32Array = PackedInt32Array([chord.root_pitch(low)])
	if music.song.tracks[track].id != &"bass":
		var range_of: Vector2i = part.voicing if part != null else ChordPart.VOICING
		pitches.append_array(chord.voiced(PackedInt32Array(), range_of.x, range_of.y))
	for pitch: int in pitches:
		music.preview_note(track, pitch, PREVIEW_VELOCITY, PREVIEW_STEPS)


func _build() -> void:
	var count: int = BLOCKS
	var row: float = (count - 1) * PITCH + BLOCK.x
	var wide: float = row + (SWITCH_GAP + SWITCH.x if track >= 0 else 0.0)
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
	_caption = GearLook.print_on("CHORD PROGRESSION", CAPTION_HEIGHT, GearLook.INK)
	_caption.position = Vector3(left + row / 2.0, GearLook.PRINT_LIFT, caption_z)
	add_child(_caption)
	if track >= 0:
		switch = Switch.new(_prefix + SOURCE)
		switch.position = Vector3(wide / 2.0 - SWITCH.x / 2.0, 0.0, row_z)
		_switch_caption = GearLook.print_on("CHORDS FROM", CAPTION_HEIGHT * 0.8, GearLook.INK)
		_switch_caption.position = Vector3(switch.position.x, GearLook.PRINT_LIFT, caption_z)
		add_child(_switch_caption)
