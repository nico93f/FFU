class_name LugScreen
extends Control
## The Lug's strip screen: the bar's bass line as a little line of light,
## and the chord it writes over.
##
## On the left the song's chord being heard, big in its colour, and under it
## the groove and the octave. On the right the bar of the synthesizer's bass
## that is playing: a dash a note, as high as the note and as long, the one
## sounding lit, joined by a thin line; the playhead running along it; and
## under it, in amber, when what the Lug wrote is over chords that have
## changed since, or was changed on the synthesizer (`status`). While the
## knob is turned its word takes over the line for a moment; while the red
## button is armed it asks. Drawn at `LugBody.SCREEN_PIXELS` and shown by a
## `GearScreen`.

const WIDTH: float = 440.0
const HEIGHT: float = 110.0
const CHORD_BOX: Rect2 = Rect2(8.0, 4.0, 122.0, 52.0)
const GROOVE_BOX: Rect2 = Rect2(8.0, 56.0, 122.0, 25.0)
const OCTAVE_BOX: Rect2 = Rect2(8.0, 81.0, 122.0, 25.0)
const LINE_BOX: Rect2 = Rect2(140.0, 8.0, 292.0, 94.0)
const BIG: int = 40
const MEDIUM: int = 22
const SMALL: int = 18
const BACK: Color = Color(0.015, 0.02, 0.035)
const LANE: Color = Color(1.0, 1.0, 1.0, 0.04)
const BEAT: Color = Color(1.0, 1.0, 1.0, 0.1)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
## How many semitones the line shows, from the bottom of the register up.
const SPAN: int = 26
## How long the knob's word stays after it was turned, in milliseconds.
const KNOB_SHOWN_MSEC: int = 900

var _lug: Lug


func _init(lug: Lug) -> void:
	_lug = lug


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _lug.music
	var chord: Chord = _lug.chord_now()
	Gear.text(self, CHORD_BOX, chord.name(), BIG, chord.color())
	Gear.text(self, GROOVE_BOX, groove_text(), SMALL, Gear.WARN)
	Gear.text(
		self, OCTAVE_BOX, "OCTAVE %+d" % _lug.octave if _lug.octave != 0 else "OCTAVE 0", SMALL, DIM
	)
	if _lug.is_wiping():
		_lug.wipe.draw_warning(
			self, Rect2(4.0, 4.0, WIDTH - 8.0, HEIGHT - 8.0), _lug.wipe_question(), MEDIUM, SMALL
		)
		return
	if Time.get_ticks_msec() - _lug.knob_turned_at < KNOB_SHOWN_MSEC:
		_draw_knob()
		return
	_draw_line(music)
	var said: String = status()
	if _lug.plug.loose:
		Gear.text(self, LINE_BOX, said, MEDIUM, GearProgression.BY_HAND)
	elif music.song.tracks[_lug.track].is_empty():
		Gear.text(self, LINE_BOX, "PRESS A GROOVE", MEDIUM, DIM)
	elif not said.is_empty():
		Gear.text(
			self,
			Rect2(LINE_BOX.position.x, LINE_BOX.end.y - 22.0, LINE_BOX.size.x, 22.0),
			said,
			SMALL,
			GearProgression.BY_HAND
		)


## What the screen says under the chord: the groove, or how the bass came to
## be what it is.
func groove_text() -> String:
	var groove: int = _lug.groove()
	if groove >= 0:
		return LugGrooves.NAMES[groove]
	if not _lug.music.song.tracks[_lug.track].is_empty():
		return "YOUR OWN"
	return "NO GROOVE"


## What it says under the bass line about the synthesizer it writes into:
## that what it wrote is there over chords that have changed since, or that
## the notes were changed there; or nothing. With its cable out (iteration
## 15, package E), that it is plugged into nothing, over the line.
func status() -> String:
	match _lug.plug.state():
		GearPlug.LOOSE:
			return "NOT PLUGGED IN"
		GearPlug.OLD_CHORDS:
			return "OLD CHORDS: PRESS A GROOVE"
		GearPlug.CHANGED:
			return "CHANGED ON %s" % _lug.plug.title()
	return ""


## The bar of the bass being heard (the first while stopped): each note from
## its step for as long as it lasts, as high as it is, the one sounding lit,
## and a thin line from each to the next.
func _draw_line(music: SongPlayer) -> void:
	var mine: Track = music.song.tracks[_lug.track]
	var column: float = LINE_BOX.size.x / Song.STEPS_PER_BAR
	for beat: int in Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT:
		var x: float = LINE_BOX.position.x + beat * Song.STEPS_PER_BEAT * column
		draw_rect(Rect2(x, LINE_BOX.position.y, 1.0, LINE_BOX.size.y), BEAT)
	draw_rect(LINE_BOX, LANE)
	var at: int = music.track_step(_lug.track) if music.playing else -1
	var bar: int = maxi(at, 0) / Song.STEPS_PER_BAR
	var first: int = bar * Song.STEPS_PER_BAR
	var low: int = _lug.register_low()
	var tint: Color = mine.color
	var last: Vector2 = Vector2.INF
	for note: Note in mine.notes:
		if note.step < first or note.step >= first + Song.STEPS_PER_BAR:
			continue
		if note.step >= mine.length:
			continue
		var x: float = LINE_BOX.position.x + (note.step - first) * column
		var height: float = clampf(float(note.pitch - low) / SPAN, 0.0, 1.0)
		var y: float = LINE_BOX.end.y - 8.0 - height * (LINE_BOX.size.y - 16.0)
		var wide: float = maxf(
			minf(note.length, first + Song.STEPS_PER_BAR - note.step) * column - 3.0, 4.0
		)
		var sounding: bool = at >= note.step and at < note.step + note.length
		var head: Vector2 = Vector2(x + 2.0, y)
		if last != Vector2.INF:
			draw_line(last, head, Color(tint, 0.35), 2.0, true)
		var dash: Rect2 = Rect2(x + 1.0, y - 3.5, wide, 7.0)
		if sounding:
			Gear.fill(self, dash.grow(4.0), Color(tint.lightened(0.4), 0.35), 6)
			Gear.fill(self, dash, tint.lightened(0.55), 3)
		else:
			Gear.fill(self, dash, tint, 3)
		last = Vector2(x + 1.0 + wide, y)
	if at >= 0:
		var head_x: float = LINE_BOX.position.x + (at - first) * column
		draw_rect(
			Rect2(head_x, LINE_BOX.position.y, 2.0, LINE_BOX.size.y), Color(1.0, 1.0, 1.0, 0.5)
		)


## The knob's word, big, while it is being turned, with a bar for where it
## stands.
func _draw_knob() -> void:
	var word: String = LugPath.word(_lug.knob)
	var tint: Color = _lug.music.song.tracks[_lug.track].color.lightened(0.3)
	Gear.text(self, Rect2(LINE_BOX.position, Vector2(LINE_BOX.size.x, 64.0)), word, BIG, tint)
	var track: Rect2 = Rect2(
		LINE_BOX.position.x + 10.0, LINE_BOX.end.y - 20.0, LINE_BOX.size.x - 20.0, 8.0
	)
	draw_rect(track, Color(1.0, 1.0, 1.0, 0.12))
	draw_rect(Rect2(track.position, Vector2(track.size.x * _lug.knob, track.size.y)), tint)
	for mark: int in LugPath.WORDS.size():
		var x: float = track.position.x + track.size.x * mark / (LugPath.WORDS.size() - 1.0)
		draw_rect(
			Rect2(x - 1.0, track.position.y - 4.0, 2.0, track.size.y + 8.0),
			Color(1.0, 1.0, 1.0, 0.5)
		)
