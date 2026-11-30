class_name ChoirScreen
extends Control
## The Mouth Choir's screen (iteration 16, package G): the notes of the
## synthesizer it is plugged into, read live from its track, a bar a column,
## as every easy machine shows its instrument's since iteration 15's package
## F. Over each column the song's chord there, in its colour (the bar heard
## outlined); under it the bar's notes as dashes, as high as they are and
## where and as long as they sound, orange where changed there by hand; and
## the notes spelled, lowest first, which are what the five heads sing.
##
## The white dashed box is what the next SING press writes over (A SING PAD
## WRITES ALL 4 BARS). Along the top the synthesizer's name in its colour,
## its track, its loop and the key, and what its plug says.
##
## Drawn at `ChoirBody.SCREEN_PIXELS`, again only when what it shows changes
## (`GearScreen.on_demand`).

const WIDTH: float = 900.0
const HEIGHT: float = 176.0
const HEAD: Rect2 = Rect2(12.0, 2.0, 876.0, 28.0)
const BARS: Rect2 = Rect2(14.0, 36.0, 872.0, 132.0)
const MEDIUM: int = 22
const SMALL: int = 17
const BACK: Color = Color(0.03, 0.02, 0.045)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const LANE: Color = Color(1.0, 1.0, 1.0, 0.04)

var _choir: MouthChoir
var _drawn: Array = []


func _init(choir: MouthChoir) -> void:
	_choir = choir


func _process(_delta: float) -> void:
	var music: SongPlayer = _choir.music
	var style: ChoirStyle = _choir.style
	var state: Array = [
		music.revision,
		music.song.section,
		music.track_bar(_choir.track) if music.playing else -1,
		music.song.progression.chords,
		music.song.key.label(),
		_choir.plug.state(),
		_choir.plug.title(),
		_choir.track,
		[style.rhythm, style.mouths, style.size],
	]
	if state != _drawn or _choir.is_wiping():
		_drawn = state
		queue_redraw()


# --- what it says, for tests ---


## What it says of the synthesizer it writes into: that what it wrote is
## there over chords that have changed since, or that it was changed there;
## that it is plugged into nothing; or nothing.
func status() -> String:
	match _choir.plug.state():
		GearPlug.LOOSE:
			return "NOT PLUGGED IN: ITS CABLE GOES INTO A SYNTH"
		GearPlug.OLD_CHORDS:
			return "OLD CHORDS: PRESS A SING PAD TO SING THE NEW"
		GearPlug.CHANGED:
			return "CHANGED ON %s" % _choir.plug.title()
	return ""


## The words of the dashed box: what the next SING press writes over.
func next_words() -> String:
	if _choir.plug.loose:
		return ""
	var bars: int = _choir.sing_bars()
	return "A SING PAD WRITES %s" % ("THE BAR" if bars == 1 else "ALL %d BARS" % bars)


## A bar's notes as the screen spells them, lowest first ("A C E G A").
func bar_notes(bar: int) -> String:
	return " ".join(_spelled(bar))


## Every note shown, as (step, pitch, 1 if orange: changed by hand there).
func drawn_notes() -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var mine: Track = _choir.music.song.tracks[_choir.track]
	for note: Note in mine.notes:
		if note.step < mine.length:
			var hand: bool = _choir.plug.by_hand(_choir.track, note)
			found.append(Vector3i(note.step, note.pitch, 1 if hand else 0))
	return found


# --- drawing ---


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _choir.music
	var mine: Track = music.song.tracks[_choir.track]
	var bars: int = _bars_shown(mine)
	_draw_head(music, mine, bars)
	var wide: float = BARS.size.x / bars
	var heard: int = music.track_bar(_choir.track) if music.playing else -1
	var span: Vector2i = _span(mine)
	for bar: int in bars:
		var column: Rect2 = Rect2(
			BARS.position + Vector2(bar * wide + 4.0, 0.0), Vector2(wide - 8.0, BARS.size.y)
		)
		_draw_bar(music, mine, bar, column, bar == heard, span)
	if _choir.plug.loose:
		Gear.fill(self, BARS.grow(-24.0), Color(BACK, 0.9), 10)
		Gear.text(self, BARS, status(), MEDIUM, PlugLook.BY_HAND)
	elif mine.is_empty():
		Gear.text(self, BARS, "PRESS A SING PAD: THE HEADS SING THE CHORDS", MEDIUM, DIM)
	if not _choir.plug.loose:
		PlugLook.next_box(self, BARS.grow(3.0), next_words(), SMALL - 3, PlugLook.NEXT, BACK)
	if _choir.is_wiping():
		_choir.wipe.draw_warning(
			self, Rect2(110.0, 30.0, WIDTH - 220.0, 120.0), _choir.wipe_question(), MEDIUM, SMALL
		)
	PlugLook.drew(started)


func _draw_head(music: SongPlayer, mine: Track, bars: int) -> void:
	var tint: Color = mine.color.lightened(0.25)
	Gear.text(self, HEAD, _choir.plug.title(), MEDIUM, tint, HORIZONTAL_ALIGNMENT_LEFT)
	var where: String = "LOOP" if music.song.is_plain() else music.section_name()
	var right: String = (
		"%s TRACK  %s %d BAR%s  %s"
		% [
			mine.title.to_upper(),
			where,
			bars,
			"" if bars == 1 else "S",
			music.song.key.upper_label()
		]
	)
	Gear.text(self, HEAD, right, SMALL - 2, Gear.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	var said: String = status()
	if not said.is_empty() and not _choir.plug.loose:
		var colour: Color = PlugLook.BY_HAND if said.begins_with("CHANGED") else PlugLook.OLD_CHORDS
		var middle: Rect2 = Rect2(HEAD.position.x + 120.0, HEAD.position.y, 400.0, HEAD.size.y)
		Gear.text(self, middle, said, SMALL - 4, colour)


## One bar: the song's chord there, the bar's notes as dashes across it as
## high as they are, and the notes spelled.
func _draw_bar(
	music: SongPlayer, mine: Track, bar: int, column: Rect2, heard: bool, span: Vector2i
) -> void:
	var chord: Chord = Chord.new(music.song.key, music.song.progression.at(bar), ChoirStyle.COLOUR)
	var tint: Color = chord.color()
	var head: Rect2 = Rect2(column.position, Vector2(column.size.x, 26.0))
	Gear.fill(self, head, tint if heard else tint.darkened(0.15), 6)
	if heard:
		Gear.outline(self, head.grow(2.0), Color.WHITE, 7, 2)
	Gear.text(self, head, chord.name(), SMALL + 2, Gear.DARK_TEXT)
	var roll: Rect2 = Rect2(column.position + Vector2(0.0, 32.0), Vector2(column.size.x, 70.0))
	draw_rect(roll, LANE)
	var first: int = bar * Song.STEPS_PER_BAR
	var step_wide: float = roll.size.x / Song.STEPS_PER_BAR
	for beat: int in 3:
		var x: float = roll.position.x + (beat + 1) * Song.STEPS_PER_BEAT * step_wide
		draw_rect(Rect2(x, roll.position.y, 1.0, roll.size.y), Color(1.0, 1.0, 1.0, 0.07))
	var light: Color = mine.color.lightened(0.2)
	for note: Note in _notes_in(bar):
		var hand: bool = _choir.plug.by_hand(_choir.track, note)
		var high: float = clampf(float(note.pitch - span.x) / maxf(span.y - span.x, 1.0), 0.0, 1.0)
		var long: float = minf(note.length, first + Song.STEPS_PER_BAR - note.step)
		var dash: Rect2 = Rect2(
			roll.position.x + (note.step - first) * step_wide + 1.0,
			roll.end.y - 6.0 - high * (roll.size.y - 12.0) - 2.5,
			maxf(long * step_wide - 3.0, 6.0),
			5.0
		)
		Gear.fill(self, dash, PlugLook.note_colour(hand, light), 2)
	var names: Rect2 = Rect2(column.position + Vector2(0.0, 106.0), Vector2(column.size.x, 24.0))
	Gear.text(self, names, "  ".join(_spelled(bar)), SMALL, Gear.TEXT)


## The notes of a bar, in order.
func _notes_in(bar: int) -> Array[Note]:
	var mine: Track = _choir.music.song.tracks[_choir.track]
	var first: int = bar * Song.STEPS_PER_BAR
	var found: Array[Note] = []
	for note: Note in mine.notes:
		if (
			note.step >= first
			and note.step < first + Song.STEPS_PER_BAR
			and note.step < mine.length
		):
			found.append(note)
	return found


## The pitches a bar sings, each once, lowest first, spelled in the key.
func _spelled(bar: int) -> PackedStringArray:
	var pitches: Array[int] = []
	for note: Note in _notes_in(bar):
		if not note.pitch in pitches:
			pitches.append(note.pitch)
	pitches.sort()
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in pitches:
		out.append(_choir.music.song.key.spell(pitch))
	return out


## The pitches the dashes span: the SIZE's, or wider for notes outside it.
func _span(mine: Track) -> Vector2i:
	var span: Vector2i = _choir.style.span()
	var low: int = _choir.style.root_low() - 2
	var high: int = span.y + 2
	for note: Note in mine.notes:
		low = mini(low, note.pitch - 1)
		high = maxi(high, note.pitch + 1)
	return Vector2i(low, high)


## How many bars are shown: the synthesizer's loop's, or the chords' while
## it is empty.
func _bars_shown(mine: Track) -> int:
	if mine.is_empty():
		return maxi(_choir.music.song.progression.size(), 1)
	return clampi(ceili(mine.length / float(Song.STEPS_PER_BAR)), 1, Song.MAX_BARS)
