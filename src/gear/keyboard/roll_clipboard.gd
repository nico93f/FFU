class_name RollClipboard
extends RefCounted
## Copy, cut, paste and duplicate on a synthesizer's piano roll
## (`PianoRoll`, iteration 15's package C).
##
## Two kinds of copy, as Ableton's piano roll has them. Bars chosen on the
## ruler (a click on a bar's number) are copied whole: pasted, they take the
## place of what the bars they go into had, so that "bar 1 into bar 3" makes
## bar 3 what bar 1 is. Selected notes are copied as notes: pasted, they go
## in among what is there. Either way they land on the bar line of the bar
## they are pasted into, as far into it as they were into theirs.
##
## A paste goes into the bar chosen on the ruler, or else the bar after
## what was copied, and the next paste after it: pasting again lays copies
## one after the other. The loop is made longer to hold what is pasted
## (eight bars at most).
##
## The clipboard is the same for every synthesizer (what is copied on SYNTH
## 2 pastes into SYNTH 3), kept as plain numbers (`Note.to_array`).

static var _clip: Array[Array] = []
static var _clip_steps: int = 0
static var _clip_whole: bool = false

var _edits: RollEdits
var _picks: RollPicks


func _init(edits: RollEdits) -> void:
	_edits = edits
	_picks = edits.picks


## Whether there is something to paste.
static func has_clip() -> bool:
	return _clip_steps > 0


## What is on the clipboard: "BAR 1", "2 BARS", "3 NOTES", or "".
static func says() -> String:
	if _clip_steps <= 0:
		return ""
	var count: int = _clip_steps / Song.STEPS_PER_BAR
	if _clip_whole:
		return "1 BAR" if count == 1 else "%d BARS" % count
	return _count(_clip.size())


## Nothing on the clipboard (for tests: it is shared, and outlives a game).
static func empty() -> void:
	_clip.clear()
	_clip_steps = 0
	_clip_whole = false


## Copy the bars chosen on the ruler, or else the selected notes. Then a
## paste goes into the bar after them, unless another is chosen.
func copy() -> bool:
	var going: Array[Note] = _going()
	if going.is_empty() and _picks.bars.x < 0:
		_edits.say("NOTHING TO COPY: CLICK A BAR NUMBER, OR SELECT NOTES")
		return false
	var span: Vector2i = _span(going)
	_clip.clear()
	for note: Note in going:
		_clip.append(note.moved_to(note.step - span.x * Song.STEPS_PER_BAR).to_array())
	_clip_steps = (span.y - span.x + 1) * Song.STEPS_PER_BAR
	_clip_whole = _picks.bars.x >= 0
	_picks.paste_at = span.y + 1
	var what: String = _bars_said(span.x, span.y) if _clip_whole else _count(going.size())
	_edits.say("COPIED %s" % what)
	return true


## Copy, then take the selection away.
func cut() -> bool:
	if not copy():
		return false
	_edits.remove(_picks.places())
	_edits.say("CUT %s" % says())
	return true


## Paste into the bar chosen, or the one after what was copied. What is
## pasted is selected after.
func paste() -> bool:
	if not has_clip():
		_edits.say("NOTHING TO PASTE: COPY FIRST")
		return false
	var pasted: Array[Note] = []
	for fields: Array in _clip:
		pasted.append(_note_from(fields))
	return _paste(pasted, _clip_steps, _clip_whole, _paste_bar())


## The bars chosen, or the selection, once more right after itself; the
## clipboard is left as it is.
func duplicate() -> bool:
	var going: Array[Note] = _going()
	if going.is_empty() and _picks.bars.x < 0:
		_edits.say("NOTHING TO DUPLICATE: CLICK A BAR NUMBER, OR SELECT NOTES")
		return false
	var span: Vector2i = _span(going)
	var shifted: Array[Note] = []
	for note: Note in going:
		shifted.append(note.moved_to(note.step - span.x * Song.STEPS_PER_BAR))
	var steps: int = (span.y - span.x + 1) * Song.STEPS_PER_BAR
	return _paste(shifted, steps, _picks.bars.x >= 0, span.y + 1)


# --- inside ---


## What a copy takes: the notes of the bars chosen, or the selected ones.
func _going() -> Array[Note]:
	if _picks.bars.x >= 0:
		return _picks.in_bars(_picks.bars.x, _picks.bars.y)
	return _picks.picked()


## The bars that hold what is copied, first and last: the bars chosen, or
## the bars the notes start in.
func _span(going: Array[Note]) -> Vector2i:
	if _picks.bars.x >= 0:
		return _picks.bars
	var first: int = Song.MAX_BARS
	var last: int = 0
	for note: Note in going:
		first = mini(first, note.step / Song.STEPS_PER_BAR)
		last = maxi(last, note.step / Song.STEPS_PER_BAR)
	return Vector2i(first, last)


## `pasted` (steps from the start of what was copied, `span` steps long)
## laid into the loop from bar `bar` on: over what those bars had (`whole`),
## or among it. One edit.
func _paste(pasted: Array[Note], span: int, whole: bool, bar: int) -> bool:
	var start: int = bar * Song.STEPS_PER_BAR
	var ends: int = start + span
	if ends > Song.MAX_STEPS:
		_edits.say("NO ROOM: A LOOP IS %d BARS AT MOST" % Song.MAX_BARS)
		return false
	var music: SongPlayer = _edits.music
	var track: int = _edits.track()
	var was: int = _edits.length()
	var steps: int = maxi(was, ends)
	var made: Array[Note] = []
	for note: Note in music.song.tracks[track].notes:
		if note.step >= steps or (whole and note.step >= start and note.step < ends):
			continue
		made.append(note)
	var landed: Array[Vector2i] = []
	for note: Note in pasted:
		var moved: Note = note.moved_to(note.step + start)
		made.append(moved)
		landed.append(Vector2i(moved.step, moved.pitch))
	_edits.begin()
	if steps > was:
		music.set_track_length(track, steps)
	if not _edits.apply(made):
		if steps > was:
			music.set_track_length(track, was)
		_edits.end()
		return false
	_edits.end()
	_picks.select(landed)
	var last: int = bar + span / Song.STEPS_PER_BAR - 1
	if whole:
		_picks.bars = Vector2i(bar, last)
	_picks.paste_at = last + 1
	_edits.say("PASTED INTO %s" % _bars_said(bar, last))
	return true


## The bar a paste goes into: the one chosen, or the one after the
## selection.
func _paste_bar() -> int:
	if _picks.paste_at >= 0:
		return _picks.paste_at
	var last: int = -1
	for note: Note in _picks.picked():
		last = maxi(last, note.step / Song.STEPS_PER_BAR)
	return last + 1 if last >= 0 else 0


static func _note_from(fields: Array) -> Note:
	var made: Note = Note.new(fields[0], fields[1], fields[2], fields[3])
	if fields.size() > 4:
		made.chance = fields[4]
	if fields.size() > 5:
		made.nudge = fields[5]
	if fields.size() > 6:
		made.repeat = fields[6]
	return made


static func _bars_said(first: int, last: int) -> String:
	if first == last:
		return "BAR %d" % (first + 1)
	return "BARS %d TO %d" % [first + 1, last + 1]


static func _count(count: int) -> String:
	return "1 NOTE" if count == 1 else "%d NOTES" % count
