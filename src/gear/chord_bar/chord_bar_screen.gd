class_name ChordBarScreen
extends Control
## What the Chord Bar's screen shows: the chord sounding, for anyone who
## wants to check it. Its name big in its colour (Dm9, Bbmaj7), its number
## and its word, its notes by name, the song's key and the bar; and across
## the screen a keyboard with the very notes that sound lit in the chord's
## colour, the root marked, each lit key's name under it and every C's
## octave, so that a keyboard player can say at a glance "that is the chord,
## voiced like that". Under it a line for what REC will do, or what is
## wrong.
##
## The chord sounding is the one struck by hand for a moment after it is
## struck, otherwise the song's chord of the bar being heard, and the notes
## its synthesizer plays there (`ChordBar.shown_chord`, `shown_pitches`).
##
## Drawn at `ChordBarBody.SCREEN_PIXELS` and shown on the bar by a
## `GearScreen`.

const WIDTH: float = 480.0
const HEIGHT: float = 180.0
const MARGIN: float = 8.0
const TITLE: Rect2 = Rect2(MARGIN, 0.0, 150.0, 46.0)
const ABOUT: Rect2 = Rect2(160.0, 2.0, 150.0, 44.0)
const WHERE: Rect2 = Rect2(310.0, 2.0, WIDTH - 310.0 - MARGIN, 44.0)
const KEYS: Rect2 = Rect2(MARGIN, 50.0, WIDTH - MARGIN * 2.0, 68.0)
## Where the lit keys' names go, in two rows if they crowd.
const NAMES_Y: float = 120.0
const NAME_ROW: float = 16.0
const STATUS: Rect2 = Rect2(MARGIN, 156.0, WIDTH - MARGIN * 2.0, 22.0)
const WARNING: Rect2 = Rect2(40.0, 30.0, WIDTH - 80.0, 110.0)
const BIG: int = 38
const MEDIUM: int = 18
const SMALL: int = 16
const OCTAVE: int = 11
const BACK: Color = Color(0.02, 0.03, 0.045)
const IVORY: Color = Color(0.86, 0.85, 0.82)
const EBONY: Color = Color(0.07, 0.07, 0.09)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const BY_HAND: Color = Color(1.0, 0.68, 0.25)

var _bar: ChordBar
## What it showed when it was last drawn.
var _drawn: Array = []


func _init(chord_bar: ChordBar) -> void:
	_bar = chord_bar


## Drawn again only when what it shows changed (or every frame while the
## red button's question, with its bar running out, is up).
func _process(_delta: float) -> void:
	var chord: Chord = _bar.shown_chord()
	var style: ChordBarStyle = _bar.style
	var state: Array = [
		chord.name() if chord != null else "",
		chord.degree if chord != null else -1,
		_bar.shown_pitches(),
		status(),
		_bar.music.song.key.label(),
		[style.rhythm, style.strum, style.strum_up, style.height],
	]
	if state != _drawn or _bar.is_wiping():
		_drawn = state
		queue_redraw()


# --- what it says, for tests ---


## The chord's name as it is shown, or "" with none.
func title() -> String:
	var chord: Chord = _bar.shown_chord()
	return chord.name() if chord != null else ""


## The notes that are lit, by name, lowest first: "D3 A3 C4 D4 F4".
func notes() -> String:
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in _bar.shown_pitches():
		out.append(_spelled(pitch) + str(pitch / SongKey.NOTES_PER_OCTAVE - 1))
	return " ".join(out)


## The line at the bottom: what REC does, or that what the Chord Bar wrote
## into its synthesizer is over chords that have changed since, or was
## changed there.
func status() -> String:
	var music: SongPlayer = _bar.music
	if _bar.recording and music.playing:
		return "REC: A CHORD STRUCK IS ITS BAR'S CHORD"
	if _bar.recording:
		return "REC: STRIKE CHORDS IN ORDER. NEXT: BAR %d" % (_bar.next_bar() + 1)
	match _bar.plug.state():
		GearPlug.LOOSE:
			return "NOT PLUGGED IN: ITS CABLE GOES INTO A SYNTH"
		GearPlug.OLD_CHORDS:
			return "OLD CHORDS: PRESS A RHYTHM TO WRITE THE NEW"
		GearPlug.CHANGED:
			return "CHANGED ON %s" % _bar.plug.title()
	var into: String = _bar.plug.title()
	return "PLAYING INTO %s" % into if music.playing else "STOPPED: WRITES INTO %s" % into


# --- drawing ---


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _bar.music
	var chord: Chord = _bar.shown_chord()
	var pitches: PackedInt32Array = _bar.shown_pitches()
	var tint: Color = chord.color() if chord != null else Color(0.8, 0.8, 0.85)
	if chord != null:
		Gear.text(self, TITLE, chord.name(), BIG, tint, HORIZONTAL_ALIGNMENT_LEFT)
		var word: String = ChordBarStyle.moods(music.song.key)[chord.degree]
		var about: Rect2 = Rect2(ABOUT.position, Vector2(ABOUT.size.x, 22.0))
		Gear.text(
			self, about, "%d  %s" % [chord.number(), word], MEDIUM, tint, HORIZONTAL_ALIGNMENT_LEFT
		)
		var names: Rect2 = Rect2(ABOUT.position + Vector2(0.0, 22.0), Vector2(ABOUT.size.x, 22.0))
		var spelled: String = " ".join(chord.note_names())
		Gear.text(self, names, spelled, MEDIUM, Gear.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		Gear.text(self, TITLE, "BY HAND", MEDIUM + 4, BY_HAND, HORIZONTAL_ALIGNMENT_LEFT)
	var key: String = music.song.key.upper_label()
	var top: Rect2 = Rect2(WHERE.position, Vector2(WHERE.size.x, 22.0))
	Gear.text(self, top, key, SMALL + 1, Gear.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	var style: ChordBarStyle = _bar.style
	var strum: String = "NO STRUM"
	if style.strum > 0:
		strum = "STRUM %s %d" % ["UP" if style.strum_up else "DOWN", style.strum]
	var how: String = "%s  %s" % [ChordBarStyle.RHYTHMS[style.rhythm], strum]
	var under: Rect2 = Rect2(WHERE.position + Vector2(0.0, 22.0), Vector2(WHERE.size.x, 22.0))
	Gear.text(self, under, how, SMALL, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var low: int = _lowest_c()
	var high: int = low + SongKey.NOTES_PER_OCTAVE * 4
	var root: int = chord.root() if chord != null else -1
	_draw_keys(KEYS, low, high, pitches, tint, root)
	var line: String = status()
	var colour: Color = DIM
	if line.begins_with("REC"):
		colour = Gear.RECORD
	elif line.begins_with("OLD CHORDS") or line.begins_with("CHANGED"):
		colour = BY_HAND
	Gear.text(self, STATUS, line, SMALL, colour)
	if _bar.is_wiping():
		_bar.wipe.draw_warning(self, WARNING, _bar.wipe_question(), MEDIUM + 4, SMALL + 2)


## The C at or under the lowest root the Chord Bar plays at its height: the
## keyboard's first key, four octaves of keys from there.
func _lowest_c() -> int:
	var lowest: int = _bar.style.root_low()
	return lowest - posmod(lowest, SongKey.NOTES_PER_OCTAVE)


## A keyboard from `low` to `high` with `lit` in `tint`, the lit key that is
## the chord's root (`root`, a pitch class) marked; under it the lit keys'
## names and every C's octave.
func _draw_keys(
	rect: Rect2, low: int, high: int, lit: PackedInt32Array, tint: Color, root: int
) -> void:
	var whites: Array[int] = []
	for pitch: int in range(low, high + 1):
		if not _black(pitch):
			whites.append(pitch)
	var wide: float = rect.size.x / whites.size()
	var lowest_lit: int = -1
	for pitch: int in lit:
		if posmod(pitch, SongKey.NOTES_PER_OCTAVE) == root and lowest_lit < 0:
			lowest_lit = pitch
	var font: Font = ThemeDB.fallback_font
	var under: Array[Array] = []
	for index: int in whites.size():
		var pitch: int = whites[index]
		var key: Rect2 = Rect2(
			rect.position + Vector2(index * wide, 0.0), Vector2(wide - 1.5, rect.size.y)
		)
		draw_rect(key, tint if pitch in lit else IVORY)
		if pitch in lit:
			under.append([key.get_center().x, pitch])
		if posmod(pitch, SongKey.NOTES_PER_OCTAVE) == 0 and not pitch in lit:
			var octave: String = "C%d" % (pitch / SongKey.NOTES_PER_OCTAVE - 1)
			var at: Vector2 = Vector2(key.position.x - 4.0, rect.end.y - 4.0)
			draw_string(
				font,
				at,
				octave,
				HORIZONTAL_ALIGNMENT_CENTER,
				wide + 8.0,
				OCTAVE,
				Color(0.3, 0.3, 0.36)
			)
		if pitch == lowest_lit:
			draw_circle(Vector2(key.get_center().x, rect.end.y - 10.0), wide * 0.24, EBONY)
	for index: int in whites.size():
		var pitch: int = whites[index] + 1
		if pitch > high or not _black(pitch):
			continue
		var key: Rect2 = Rect2(
			rect.position + Vector2((index + 0.66) * wide, 0.0),
			Vector2(wide * 0.66, rect.size.y * 0.6)
		)
		draw_rect(key, tint.darkened(0.1) if pitch in lit else EBONY)
		if pitch in lit:
			under.append([key.get_center().x, pitch])
		if pitch == lowest_lit:
			draw_circle(Vector2(key.get_center().x, key.end.y - 7.0), wide * 0.2, Color.WHITE)
	under.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var last_x: float = -1000.0
	var row: int = 0
	for named: Array in under:
		# Two names too close for one row go one under the other.
		row = 1 - row if named[0] - last_x < 24.0 else 0
		last_x = named[0]
		var at: Vector2 = Vector2(named[0] - 20.0, NAMES_Y + 13.0 + row * NAME_ROW)
		draw_string(font, at, _spelled(named[1]), HORIZONTAL_ALIGNMENT_CENTER, 40.0, SMALL, tint)


## A note as the song's key spells it: F#, Bb.
func _spelled(pitch: int) -> String:
	return _bar.music.song.key.spell(pitch)


static func _black(pitch: int) -> bool:
	return posmod(pitch, SongKey.NOTES_PER_OCTAVE) in [1, 3, 6, 8, 10]
