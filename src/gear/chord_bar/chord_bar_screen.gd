class_name ChordBarScreen
extends Control
## The Chord Bar's big screen (iteration 15, package F, as page 03 of
## `auditions/2026-11-29-easy-inputs/` draws it): the chord part of the
## synthesizer it is plugged into, read live from its notes, a bar a column.
## Over each column the song's chord there, in its colour; under it a
## keyboard with the very notes that synthesizer plays in that bar lit, the
## notes spelled, lowest first, and a dash for each hit of the bar where it
## falls: so "even someone with deep music theory knowledge" can say "oh
## yes, that's the chord, that's exactly what it's sounding". A note added
## or changed by hand on the synthesizer is orange (+ C BY HAND), one taken
## away there is said (- E BY HAND).
##
## The white dashed box is what the next press writes over: every bar (A
## RHYTHM WRITES ALL 4 BARS); with REC on, the bar the next chord struck
## goes to, in red (REC: NEXT CHORD). Along the top the synthesizer's name,
## its track, its loop and the key, and what its plug says.
##
## Drawn at `ChordBarBody.SCREEN_PIXELS`, again only when what it shows
## changes (`GearScreen.on_demand`).

const WIDTH: float = 960.0
const HEIGHT: float = 264.0
const HEAD: Rect2 = Rect2(14.0, 4.0, 932.0, 30.0)
const BARS: Rect2 = Rect2(16.0, 42.0, 928.0, 196.0)
const WARNING: Rect2 = Rect2(120.0, 50.0, WIDTH - 240.0, 160.0)
const MEDIUM: int = 24
const SMALL: int = 18
const BACK: Color = Color(0.02, 0.03, 0.045)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)

var _bar: ChordBar
## What it showed when it was last drawn.
var _drawn: Array = []


func _init(chord_bar: ChordBar) -> void:
	_bar = chord_bar


## Drawn again only when what it shows changed (or every frame while the
## red button's question, with its bar running out, is up).
func _process(_delta: float) -> void:
	var music: SongPlayer = _bar.music
	var style: ChordBarStyle = _bar.style
	var state: Array = [
		music.revision,
		music.song.section,
		music.track_bar(_bar.track) if music.playing else -1,
		music.song.progression.chords,
		music.song.key.label(),
		_bar.plug.state(),
		_bar.plug.title(),
		_bar.track,
		_bar.recording,
		_bar.next_bar(),
		music.playing and _bar.recording and music.bar_phase >= ChordBar.LATE,
		[style.rhythm, style.colour, style.height, style.strum, style.strum_up],
	]
	if state != _drawn or _bar.is_wiping():
		_drawn = state
		queue_redraw()


# --- what it says, for tests ---


## The chord's name the Chord Bar shows as sounding (in the hands for a
## moment after a slap, else the song's chord heard), or "" with none.
func title() -> String:
	var chord: Chord = _bar.shown_chord()
	return chord.name() if chord != null else ""


## Its notes by name, lowest first: "D3 A3 C4 D4 F4".
func notes() -> String:
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in _bar.shown_pitches():
		out.append(_spelled(pitch) + str(pitch / SongKey.NOTES_PER_OCTAVE - 1))
	return " ".join(out)


## What REC does, or that what the Chord Bar wrote into its synthesizer is
## over chords that have changed since, or was changed there.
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


## The words of the dashed box: what the next press writes over.
func next_words() -> String:
	if _bar.plug.loose:
		return ""
	if _bar.recording:
		return "REC: NEXT CHORD, BAR %d" % (_next_recorded() + 1)
	var bars: int = _bar.rhythm_bars()
	return "A RHYTHM WRITES %s" % ("THE BAR" if bars == 1 else "ALL %d BARS" % bars)


## A bar's notes as the screen spells them, lowest first ("A C E G"), and
## those changed by hand there after a plus ("+ C BY HAND").
func bar_notes(bar: int) -> String:
	var found: Dictionary = _notes_in(bar)
	var out: PackedStringArray = PackedStringArray()
	for pitch: int in found["pitches"]:
		out.append(_spelled(pitch))
	var hand: String = _by_hand_line(found)
	return " ".join(out) + ("  " + hand if not hand.is_empty() else "")


## Every note shown, as (step, pitch, 1 if orange: changed by hand there).
func drawn_notes() -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var mine: Track = _bar.music.song.tracks[_bar.track]
	for note: Note in mine.notes:
		if note.step < mine.length:
			var hand: bool = _bar.plug.by_hand(_bar.track, note)
			found.append(Vector3i(note.step, note.pitch, 1 if hand else 0))
	return found


# --- drawing ---


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var music: SongPlayer = _bar.music
	var mine: Track = music.song.tracks[_bar.track]
	var bars: int = _bars_shown(mine)
	_draw_head(music, mine, bars)
	var wide: float = BARS.size.x / bars
	var heard: int = music.track_bar(_bar.track) if music.playing else -1
	for bar: int in bars:
		var column: Rect2 = Rect2(
			BARS.position + Vector2(bar * wide + 4.0, 0.0), Vector2(wide - 8.0, BARS.size.y)
		)
		_draw_bar(music, mine, bar, column, bar == heard)
	if _bar.plug.loose:
		Gear.fill(self, BARS.grow(-40.0), Color(BACK, 0.9), 10)
		Gear.text(
			self, BARS, "NOT PLUGGED IN: ITS CABLE GOES INTO A SYNTH", MEDIUM, PlugLook.BY_HAND
		)
	elif mine.is_empty():
		Gear.text(self, BARS, "PRESS A RHYTHM, OR REC AND STRIKE CHORDS", MEDIUM, DIM)
	if not _bar.plug.loose:
		if _bar.recording:
			var at: int = _next_recorded() % bars
			var column: Rect2 = Rect2(
				BARS.position + Vector2(at * wide, -4.0), Vector2(wide, BARS.size.y + 8.0)
			)
			PlugLook.next_box(self, column, "REC: NEXT CHORD", SMALL - 4, Gear.RECORD, BACK)
		else:
			PlugLook.next_box(self, BARS.grow(4.0), next_words(), SMALL - 3, PlugLook.NEXT, BACK)
	if _bar.is_wiping():
		_bar.wipe.draw_warning(self, WARNING, _bar.wipe_question(), MEDIUM + 4, SMALL + 2)
	PlugLook.drew(started)


func _draw_head(music: SongPlayer, mine: Track, bars: int) -> void:
	var tint: Color = mine.color.lightened(0.25)
	Gear.text(self, HEAD, _bar.plug.title(), MEDIUM, tint, HORIZONTAL_ALIGNMENT_LEFT)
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
	Gear.text(self, HEAD, right, SMALL, Gear.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	var said: String = status()
	if said.begins_with("OLD") or said.begins_with("CHANGED") or said.begins_with("REC"):
		var colour: Color = PlugLook.BY_HAND
		if said.begins_with("OLD"):
			colour = PlugLook.OLD_CHORDS
		elif said.begins_with("REC"):
			colour = Gear.RECORD
		var middle: Rect2 = Rect2(HEAD.position.x + 160.0, HEAD.position.y, 380.0, HEAD.size.y)
		Gear.text(self, middle, said, SMALL - 4, colour)


## One bar: the song's chord there, a keyboard with what the synthesizer
## plays in it lit, the notes spelled, what was changed by hand, its hits.
func _draw_bar(music: SongPlayer, mine: Track, bar: int, column: Rect2, heard: bool) -> void:
	var chord: Chord = Chord.new(music.song.key, music.song.progression.at(bar), _bar.style.colour)
	var tint: Color = chord.color()
	var head: Rect2 = Rect2(column.position, Vector2(column.size.x, 30.0))
	Gear.fill(self, head, tint if heard else tint.darkened(0.12), 6)
	if heard:
		Gear.outline(self, head.grow(2.0), Color.WHITE, 7, 2)
	Gear.text(self, head, chord.name(), SMALL + 4, Gear.DARK_TEXT)
	var found: Dictionary = _notes_in(bar)
	var pitches: PackedInt32Array = found["pitches"]
	var low: int = ChordKeys.c_under(mini(_bar.style.root_low(), _lowest(pitches)))
	var high: int = maxi(_bar.style.span().y, _highest(pitches))
	var lit: Dictionary = {}
	for pitch: int in pitches:
		lit[pitch] = PlugLook.BY_HAND if found["hand"].has(pitch) else tint
	var keys: Rect2 = Rect2(column.position + Vector2(0.0, 38.0), Vector2(column.size.x, 70.0))
	ChordKeys.draw(self, keys, low, high, lit)
	var spelled: PackedStringArray = PackedStringArray()
	for pitch: int in pitches:
		spelled.append(_spelled(pitch))
	var names: Rect2 = Rect2(column.position + Vector2(0.0, 112.0), Vector2(column.size.x, 26.0))
	Gear.text(self, names, "  ".join(spelled), SMALL + 2, Gear.TEXT)
	var hand: String = _by_hand_line(found)
	if not hand.is_empty():
		var under: Rect2 = Rect2(
			column.position + Vector2(0.0, 138.0), Vector2(column.size.x, 20.0)
		)
		Gear.text(self, under, hand, SMALL - 3, PlugLook.BY_HAND)
	_draw_hits(
		mine, bar, Rect2(column.position + Vector2(0.0, 164.0), Vector2(column.size.x, 14.0)), tint
	)


## A dash for each hit of the bar, where it starts and as long as it lasts.
func _draw_hits(mine: Track, bar: int, rect: Rect2, tint: Color) -> void:
	var first: int = bar * Song.STEPS_PER_BAR
	var step_wide: float = rect.size.x / Song.STEPS_PER_BAR
	var drawn: Dictionary = {}
	for note: Note in mine.notes:
		if note.step < first or note.step >= first + Song.STEPS_PER_BAR or note.step >= mine.length:
			continue
		var hand: bool = _bar.plug.by_hand(_bar.track, note)
		if drawn.has(note.step) and not hand:
			continue
		drawn[note.step] = true
		var long: float = minf(note.length, first + Song.STEPS_PER_BAR - note.step)
		var dash: Rect2 = Rect2(
			rect.position.x + (note.step - first) * step_wide + 1.0,
			rect.position.y,
			maxf(long * step_wide - 3.0, 6.0),
			rect.size.y * 0.6
		)
		Gear.fill(self, dash, PlugLook.note_colour(hand, tint.lightened(0.1)), 4)


## The pitches the synthesizer plays in a bar (lowest first), those changed
## by hand there, and those sent there that are gone.
func _notes_in(bar: int) -> Dictionary:
	var mine: Track = _bar.music.song.tracks[_bar.track]
	var first: int = bar * Song.STEPS_PER_BAR
	var pitches: PackedInt32Array = PackedInt32Array()
	var hand: Dictionary = {}
	for note: Note in mine.notes:
		if note.step < first or note.step >= first + Song.STEPS_PER_BAR or note.step >= mine.length:
			continue
		if not note.pitch in pitches:
			pitches.append(note.pitch)
		if _bar.plug.by_hand(_bar.track, note):
			hand[note.pitch] = true
	pitches.sort()
	var gone: PackedInt32Array = PackedInt32Array()
	for note: Note in _bar.plug.gone(_bar.track):
		var inside: bool = note.step >= first and note.step < first + Song.STEPS_PER_BAR
		if inside and not note.pitch in pitches and not note.pitch in gone:
			gone.append(note.pitch)
	gone.sort()
	return {"pitches": pitches, "hand": hand, "gone": gone}


func _by_hand_line(found: Dictionary) -> String:
	var words: PackedStringArray = PackedStringArray()
	var added: PackedStringArray = PackedStringArray()
	for pitch: int in found["pitches"]:
		if found["hand"].has(pitch):
			added.append(_spelled(pitch))
	if not added.is_empty():
		words.append("+ %s" % " ".join(added))
	var taken: PackedStringArray = PackedStringArray()
	for pitch: int in found["gone"]:
		taken.append(_spelled(pitch))
	if not taken.is_empty():
		words.append("- %s" % " ".join(taken))
	return "" if words.is_empty() else "%s BY HAND" % "  ".join(words)


## How many bars are shown: the synthesizer's loop's, or the chords' while
## it is empty.
func _bars_shown(mine: Track) -> int:
	if mine.is_empty():
		return maxi(_bar.music.song.progression.size(), 1)
	return clampi(ceili(mine.length / float(Song.STEPS_PER_BAR)), 1, Song.MAX_BARS)


## The bar a chord struck with REC goes to next: the one heard (or the next,
## struck late) while the loop plays, else the next from the first.
func _next_recorded() -> int:
	var music: SongPlayer = _bar.music
	if not music.playing:
		return _bar.next_bar()
	return music.bar + (1 if music.bar_phase >= ChordBar.LATE else 0)


static func _lowest(pitches: PackedInt32Array) -> int:
	return pitches[0] if not pitches.is_empty() else 127


static func _highest(pitches: PackedInt32Array) -> int:
	return pitches[pitches.size() - 1] if not pitches.is_empty() else 0


## A note as the song's key spells it: F#, Bb.
func _spelled(pitch: int) -> String:
	return _bar.music.song.key.spell(pitch)
