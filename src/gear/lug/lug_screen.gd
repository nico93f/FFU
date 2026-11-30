class_name LugScreen
extends Control
## The Lug's screen (iteration 15, package F, as page 02 of
## `auditions/2026-11-29-easy-inputs/` draws it): the bass line of the
## synthesizer it is plugged into, read live from its notes, under the
## song's chords. So the Lug is a remote for SYNTH 1, and what SYNTH 1 plays
## is in front of whoever plays the Lug.
##
## Along the top the synthesizer's name in its colour, and its track and how
## long its loop is; then a block a bar of the loop, the song's chord on it
## in its colour; then every note of the loop across the bars, as high as it
## is and as long, in the track's colour, orange where it was changed by
## hand on the synthesizer (and a hollow orange mark where a note the Lug
## sent was taken away there), the one sounding lit, the playhead running
## along. Round the notes the white dashed box of what the next press writes
## over: NEXT GROOVE WRITES ALL 4 BARS (and with the synthesizer's REC on,
## the step a pad would write). While the knob is turned its word is over
## the notes for a moment; while the red button is armed it asks.
##
## Drawn again only when what it shows changes (`GearScreen.on_demand`):
## the song, the step heard, the plug's state, the knob.

const WIDTH: float = 768.0
const HEIGHT: float = 300.0
const HEAD: Rect2 = Rect2(14.0, 4.0, 740.0, 38.0)
const CHORDS: Rect2 = Rect2(18.0, 48.0, 732.0, 34.0)
const NOTES: Rect2 = Rect2(18.0, 90.0, 732.0, 178.0)
const BIG: int = 54
const MEDIUM: int = 32
const SMALL: int = 24
const BACK: Color = Color(0.015, 0.02, 0.035)
const LANE: Color = Color(1.0, 1.0, 1.0, 0.035)
const BAR_LINE: Color = Color(1.0, 1.0, 1.0, 0.16)
const BEAT: Color = Color(1.0, 1.0, 1.0, 0.06)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
## How many semitones the notes show at least, from under the register up.
const SPAN: int = 26
## How long the knob's word stays after it was turned, in milliseconds.
const KNOB_SHOWN_MSEC: int = 900

var _lug: Lug
var _drawn: Array = []


func _init(lug: Lug) -> void:
	_lug = lug


func _process(_delta: float) -> void:
	var music: SongPlayer = _lug.music
	var at: int = _lug.track
	var knob_shown: bool = Time.get_ticks_msec() - _lug.knob_turned_at < KNOB_SHOWN_MSEC
	var state: Array = [
		music.revision,
		music.song.section,
		music.track_step(at) if music.playing else -1,
		_lug.plug.state(),
		_lug.plug.title(),
		at,
		music.song.progression.chords,
		music.song.key.label(),
		knob_shown,
		_lug.knob if knob_shown else 0.0,
		_lug.is_wiping(),
		music.records(at),
	]
	if state != _drawn or _lug.is_wiping():
		_drawn = state
		queue_redraw()


# --- what it says, for tests ---


## What it says of the synthesizer it writes into: that what it wrote is
## there over chords that have changed since, or that the notes were changed
## there; or nothing. With its cable out (iteration 15, package E), that it
## is plugged into nothing.
func status() -> String:
	match _lug.plug.state():
		GearPlug.LOOSE:
			return "NOT PLUGGED IN"
		GearPlug.OLD_CHORDS:
			return "OLD CHORDS: PRESS A GROOVE"
		GearPlug.CHANGED:
			return "CHANGED ON %s" % _lug.plug.title()
	return ""


## The words of the dashed box: what the next GROOVE writes over.
func next_words() -> String:
	if _lug.plug.loose:
		return ""
	var bars: int = _lug.groove_bars()
	return "NEXT GROOVE WRITES %s" % ("THE BAR" if bars == 1 else "ALL %d BARS" % bars)


## Every note shown, as (step, pitch, 1 if orange: changed by hand there).
func drawn_notes() -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var music: SongPlayer = _lug.music
	var mine: Track = music.song.tracks[_lug.track]
	for note: Note in mine.notes:
		if note.step < mine.length:
			var hand: bool = _lug.plug.by_hand(_lug.track, note)
			found.append(Vector3i(note.step, note.pitch, 1 if hand else 0))
	return found


## What the groove words say under the chord, as before: the groove the
## notes are, YOUR OWN, or NO GROOVE.
func groove_text() -> String:
	var groove: int = _lug.groove()
	if groove >= 0:
		return LugGrooves.NAMES[groove]
	if not _lug.music.song.tracks[_lug.track].is_empty():
		return "YOUR OWN"
	return "NO GROOVE"


# --- drawing ---


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _lug.music
	var mine: Track = music.song.tracks[_lug.track]
	var bars: int = maxi(ceili(mine.length / float(Song.STEPS_PER_BAR)), 1)
	_draw_head(music, mine, bars)
	_draw_chords(music, bars)
	_draw_notes(music, mine, bars)
	if _lug.plug.loose:
		Gear.text(self, NOTES, "NOT PLUGGED IN", MEDIUM, PlugLook.BY_HAND)
	elif mine.is_empty():
		Gear.text(self, NOTES, "PRESS A GROOVE", MEDIUM, DIM)
	if not _lug.plug.loose:
		PlugLook.next_box(self, NOTES.grow(4.0), next_words(), SMALL - 2, PlugLook.NEXT, BACK)
		if music.records(_lug.track) and music.playing:
			_draw_pad_step(music, mine)
	if Time.get_ticks_msec() - _lug.knob_turned_at < KNOB_SHOWN_MSEC:
		_draw_knob()
	if _lug.is_wiping():
		_lug.wipe.draw_warning(
			self,
			Rect2(30.0, 50.0, WIDTH - 60.0, HEIGHT - 80.0),
			_lug.wipe_question(),
			MEDIUM,
			SMALL
		)
	PlugLook.drew(started)


func _draw_head(music: SongPlayer, mine: Track, bars: int) -> void:
	var tint: Color = mine.color.lightened(0.25)
	Gear.text(self, HEAD, _lug.plug.title(), MEDIUM, tint, HORIZONTAL_ALIGNMENT_LEFT)
	var where: String = "LOOP" if music.song.is_plain() else music.section_name()
	var right: String = (
		"%s TRACK  %s %d BAR%s" % [mine.title.to_upper(), where, bars, "" if bars == 1 else "S"]
	)
	Gear.text(self, HEAD, right, SMALL, Gear.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	var said: String = status()
	if not said.is_empty() and not _lug.plug.loose:
		var middle: Rect2 = Rect2(HEAD.position.x + 170.0, HEAD.position.y, 290.0, HEAD.size.y)
		var colour: Color = PlugLook.BY_HAND if said.begins_with("CHANGED") else PlugLook.OLD_CHORDS
		Gear.text(self, middle, said, SMALL - 3, colour)


## A block a bar of the synthesizer's loop: the song's chord there, in its
## colour, the bar heard brighter.
func _draw_chords(music: SongPlayer, bars: int) -> void:
	var wide: float = CHORDS.size.x / bars
	var heard: int = music.track_bar(_lug.track) if music.playing else -1
	for bar: int in bars:
		var chord: Chord = Chord.new(music.song.key, music.song.progression.at(bar))
		var block: Rect2 = Rect2(
			CHORDS.position + Vector2(bar * wide + 2.0, 0.0), Vector2(wide - 4.0, CHORDS.size.y)
		)
		var colour: Color = chord.color()
		Gear.fill(self, block, colour if bar == heard else colour.darkened(0.15), 5)
		Gear.text(self, block, chord.name(), SMALL + 2, Gear.DARK_TEXT)


## Every note of the loop across the bars: as high as it is, as long as it
## lasts; orange where changed by hand on the synthesizer; a hollow mark
## where a note the Lug sent was taken away there.
func _draw_notes(music: SongPlayer, mine: Track, bars: int) -> void:
	draw_rect(NOTES, LANE)
	var steps: int = bars * Song.STEPS_PER_BAR
	var column: float = NOTES.size.x / steps
	for beat: int in steps / Song.STEPS_PER_BEAT + 1:
		var x: float = NOTES.position.x + beat * Song.STEPS_PER_BEAT * column
		var line: Color = BAR_LINE if beat % 4 == 0 else BEAT
		draw_rect(Rect2(x, NOTES.position.y, 1.0, NOTES.size.y), line)
	var span: Vector2i = _span(mine)
	var at: int = music.track_step(_lug.track) if music.playing else -1
	var tint: Color = mine.color.lightened(0.15)
	for note: Note in _lug.plug.gone(_lug.track):
		if note.step < steps:
			var dash: Rect2 = _dash(note, span, column, steps)
			Gear.outline(self, dash, PlugLook.BY_HAND, 3, 2)
	for note: Note in mine.notes:
		if note.step >= mine.length:
			continue
		var dash: Rect2 = _dash(note, span, column, steps)
		var colour: Color = PlugLook.note_colour(_lug.plug.by_hand(_lug.track, note), tint)
		var sounding: bool = at >= note.step and at < note.step + note.length
		if sounding:
			Gear.fill(self, dash.grow(3.0), Color(colour.lightened(0.4), 0.35), 6)
			colour = colour.lightened(0.45)
		Gear.fill(self, dash, colour, 3)
		draw_circle(Vector2(dash.position.x + 3.5, dash.get_center().y), 5.0, colour)
	if at >= 0:
		var head_x: float = NOTES.position.x + (at + 0.5) * column
		draw_rect(
			Rect2(head_x - 1.0, NOTES.position.y, 2.0, NOTES.size.y), Color(1.0, 1.0, 1.0, 0.6)
		)


## Where a note is drawn.
func _dash(note: Note, span: Vector2i, column: float, steps: int) -> Rect2:
	var x: float = NOTES.position.x + note.step * column
	var high: float = clampf(float(note.pitch - span.x) / maxf(span.y - span.x, 1.0), 0.0, 1.0)
	var y: float = NOTES.end.y - 12.0 - high * (NOTES.size.y - 24.0)
	var wide: float = maxf(minf(note.length, steps - note.step) * column - 3.0, 7.0)
	return Rect2(x + 1.0, y - 4.0, wide, 8.0)


## The pitches shown: from under the register (or the lowest note) up, at
## least `SPAN`.
func _span(mine: Track) -> Vector2i:
	var low: int = _lug.register_low() - 3
	var high: int = low + SPAN
	for note: Note in mine.notes:
		low = mini(low, note.pitch - 1)
		high = maxi(high, note.pitch + 1)
	return Vector2i(low, high)


## With the synthesizer's REC on, a pad writes the step heard: a dashed box
## round it.
func _draw_pad_step(music: SongPlayer, mine: Track) -> void:
	var bars: int = maxi(ceili(mine.length / float(Song.STEPS_PER_BAR)), 1)
	var column: float = NOTES.size.x / (bars * Song.STEPS_PER_BAR)
	var at: int = music.track_step(_lug.track)
	var box: Rect2 = Rect2(
		NOTES.position.x + at * column - 3.0,
		NOTES.position.y + 2.0,
		column + 6.0,
		NOTES.size.y - 18.0
	)
	PlugLook.next_box(self, box, "", SMALL, Gear.RECORD)
	Gear.text(
		self,
		Rect2(box.position.x - 40.0, NOTES.position.y - 2.0, box.size.x + 80.0, 16.0),
		"PAD",
		12,
		Gear.RECORD
	)


## The knob's word, big, while it is being turned, with a bar for where it
## stands, over the notes.
func _draw_knob() -> void:
	var box: Rect2 = Rect2(
		NOTES.position + Vector2(90.0, 20.0), Vector2(NOTES.size.x - 180.0, 110.0)
	)
	Gear.fill(self, box, Color(0.03, 0.04, 0.07, 0.94), 10)
	var word: String = LugPath.word(_lug.knob)
	var tint: Color = _lug.music.song.tracks[_lug.track].color.lightened(0.3)
	Gear.text(self, Rect2(box.position, Vector2(box.size.x, 66.0)), word, BIG, tint)
	var track: Rect2 = Rect2(box.position.x + 20.0, box.end.y - 30.0, box.size.x - 40.0, 10.0)
	draw_rect(track, Color(1.0, 1.0, 1.0, 0.12))
	draw_rect(Rect2(track.position, Vector2(track.size.x * _lug.knob, track.size.y)), tint)
	for mark: int in LugPath.WORDS.size():
		var x: float = track.position.x + track.size.x * mark / (LugPath.WORDS.size() - 1.0)
		draw_rect(
			Rect2(x - 1.0, track.position.y - 4.0, 2.0, track.size.y + 8.0),
			Color(1.0, 1.0, 1.0, 0.5)
		)
