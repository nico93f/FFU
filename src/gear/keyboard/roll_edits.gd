class_name RollEdits
extends RefCounted
## What a synthesizer's piano roll (`PianoRoll`, iteration 15's package C)
## does to the notes of its track, in the section its screen names: every
## change, written through the synthesizer's song player
## (`SongPlayer.change_notes`), and undo and redo. What is chosen is `picks`
## (`RollPicks`), the clipboard `RollClipboard`.
##
## Only the notes inside the loop are edited; notes past its end (kept,
## unplayed, by a shorter loop) are left as they are.
##
## A drag is one edit however long it goes on: `begin` keeps the track as
## it was, each step of the drag is worked out from that again (`held`,
## then `apply`), and `end` keeps it for undo if anything changed. A press
## of a key or a button is one edit the same way.

## How many edits can be taken back.
const MOST_UNDO: int = 100
## How long what was just done is said, in frames (of the game's time, so
## that a clip shows it as long as the game does).
const SAID_FRAMES: int = 170
## What `move` gives back when the notes could not go there.
const REFUSED: Vector2i = Vector2i(-1000, -1000)


## A track as it was: its notes (every one, those past the loop too), its
## length, the section it was in and what was chosen.
class Snapshot:
	var section: int = 0
	var notes: Array[Note] = []
	var length: int = Song.STEPS_PER_BAR
	var selected: Array[Vector2i] = []
	var bars: Vector2i = Vector2i(-1, -1)


## The song player it writes through.
var music: SongPlayer
## What is chosen.
var picks: RollPicks

## The track's index in the song, asked each time.
var _track: Callable
var _undo: Array[Snapshot] = []
var _redo: Array[Snapshot] = []
## The track as it was when an edit began, or null.
var _held: Snapshot = null
var _said: String = ""
var _said_until: int = 0


func _init(plays: SongPlayer, track_of: Callable) -> void:
	music = plays
	_track = track_of
	picks = RollPicks.new(plays, track_of)


# --- reading ---


func track() -> int:
	return _track.call()


## How many steps the loop is.
func length() -> int:
	return music.song.tracks[track()].length


## The notes that start inside the loop, by step and then pitch.
func notes() -> Array[Note]:
	var steps: int = length()
	var found: Array[Note] = []
	for note: Note in music.song.tracks[track()].notes:
		if note.step < steps:
			found.append(note)
	return found


## The note that starts at a place, or null.
func note_at(at: Vector2i) -> Note:
	return music.song.tracks[track()].note_at(at.x, at.y)


## What it last did, while that is fresh: "COPIED BAR 1".
func said() -> String:
	return _said if Engine.get_process_frames() < _said_until else ""


func say(words: String) -> void:
	_said = words
	_said_until = Engine.get_process_frames() + SAID_FRAMES


# --- one edit ---


## An edit begins: the track as it is now is kept, for `held` to give back
## and for undo.
func begin() -> void:
	_held = _snapshot()


## The notes inside the loop as they were when the edit began.
func held() -> Array[Note]:
	if _held == null:
		begin()
	var steps: int = length()
	var found: Array[Note] = []
	for note: Note in _held.notes:
		if note.step < steps:
			found.append(note)
	return found


## The notes inside the loop become `given`: what is no longer there goes,
## and what is new is put (two at one place: the later). False (and nothing
## changed) if a step would start more notes than a step can
## (`Song.NOTES_PER_STEP`).
func apply(given: Array[Note]) -> bool:
	var made: Array[Note] = _on_top(given)
	if not _fits(made):
		say("%d NOTES CAN START ON A STEP, NO MORE" % Song.NOTES_PER_STEP)
		return false
	var wanted: Dictionary[Vector2i, Note] = {}
	for note: Note in made:
		wanted[Vector2i(note.step, note.pitch)] = note
	var taken: Array[Vector2i] = []
	for note: Note in notes():
		var at: Vector2i = Vector2i(note.step, note.pitch)
		var keep: Note = wanted.get(at)
		if keep != null and keep.same_as(note):
			wanted.erase(at)
		else:
			taken.append(at)
	var put: Array[Note] = []
	put.assign(wanted.values())
	if not taken.is_empty() or not put.is_empty():
		music.change_notes(track(), taken, put)
	return true


## The edit is over: kept for undo if anything changed.
func end() -> void:
	if _held == null:
		return
	var was: Snapshot = _held
	_held = null
	if _same(was, _snapshot()):
		return
	_undo.append(was)
	if _undo.size() > MOST_UNDO:
		_undo.remove_at(0)
	_redo.clear()


# --- what the roll does ---


## A note drawn at a place, `steps` long (to the loop's end at most), as
## hard as `velocity`: the only one selected. False if the step is full.
func draw(at: Vector2i, steps: int, velocity: int) -> bool:
	begin()
	var made: Array[Note] = held()
	made.append(Note.new(at.x, at.y, velocity, clampi(steps, 1, maxi(length() - at.x, 1))))
	var done: bool = apply(made)
	end()
	if done:
		picks.select([at])
	return done


## These notes taken away, as one edit.
func remove(places: Array[Vector2i]) -> void:
	if places.is_empty():
		return
	begin()
	var made: Array[Note] = []
	for note: Note in held():
		if not Vector2i(note.step, note.pitch) in places:
			made.append(note)
	apply(made)
	end()
	for at: Vector2i in places:
		picks.selected.erase(at)


## While an edit goes on (between `begin` and `end`): the notes at `moving`
## when it began moved by `by` (steps, semitones) from where they were, or
## copied there with `copy`, kept inside the loop and the 128 pitches. The
## selection follows them. Returns how far they went, or `REFUSED` (nothing
## changed) if a step would be too full.
func move(moving: Array[Vector2i], by: Vector2i, copy: bool) -> Vector2i:
	var going: Array[Note] = []
	var made: Array[Note] = []
	for note: Note in held():
		if Vector2i(note.step, note.pitch) in moving:
			going.append(note)
		else:
			made.append(note)
	if going.is_empty():
		return Vector2i.ZERO
	var fitted: Vector2i = _fit_move(going, by)
	if copy:
		made.append_array(going)
	var landed: Array[Vector2i] = []
	for note: Note in going:
		var moved: Note = _changed(note, note.step + fitted.x, note.pitch + fitted.y)
		made.append(moved)
		landed.append(Vector2i(moved.step, moved.pitch))
	if not apply(made):
		return REFUSED
	picks.select(landed)
	return fitted


## While an edit goes on: the notes at `stretching` when it began made `by`
## steps longer (or shorter), each at least a step and none past the loop's
## end.
func stretch(stretching: Array[Vector2i], by: int) -> void:
	var made: Array[Note] = []
	var steps: int = length()
	for note: Note in held():
		if not Vector2i(note.step, note.pitch) in stretching:
			made.append(note)
			continue
		var moved: Note = _changed(note, note.step, note.pitch)
		moved.length = clampi(note.length + by, 1, maxi(steps - note.step, 1))
		made.append(moved)
	apply(made)


## These notes as hard as `velocity` (as they are now: a lane painted
## along, column by column, in one edit).
func set_velocity(places: Array[Vector2i], velocity: int) -> void:
	var made: Array[Note] = []
	for note: Note in notes():
		var moved: Note = _changed(note, note.step, note.pitch)
		if Vector2i(note.step, note.pitch) in places:
			moved.velocity = clampi(velocity, Note.MIN_VELOCITY, Note.MAX_VELOCITY)
		made.append(moved)
	apply(made)


# --- undo ---


## Another song: nothing to take back, and no edit going on.
func forget() -> void:
	_undo.clear()
	_redo.clear()
	_held = null


func can_undo() -> bool:
	return _latest(_undo) >= 0


func can_redo() -> bool:
	return _latest(_redo) >= 0


## The last edit taken back (of the section shown: one made in another
## section waits until it is shown again).
func undo() -> bool:
	return _step_back(_undo, _redo, "UNDONE", "NOTHING TO UNDO")


func redo() -> bool:
	return _step_back(_redo, _undo, "DONE AGAIN", "NOTHING TO REDO")


# --- inside ---


## The notes, the later in the list over the earlier where two start at the
## same place.
static func _on_top(made: Array[Note]) -> Array[Note]:
	var by_place: Dictionary[Vector2i, Note] = {}
	for note: Note in made:
		by_place[Vector2i(note.step, note.pitch)] = note
	var found: Array[Note] = []
	found.assign(by_place.values())
	return found


## Whether no step starts more notes than a step can.
static func _fits(made: Array[Note]) -> bool:
	var counts: Dictionary[int, int] = {}
	for note: Note in made:
		counts[note.step] = counts.get(note.step, 0) + 1
		if counts[note.step] > Song.NOTES_PER_STEP:
			return false
	return true


func _snapshot() -> Snapshot:
	var made: Snapshot = Snapshot.new()
	var item: Track = music.song.tracks[track()]
	made.section = music.song.section
	made.length = item.length
	for note: Note in item.notes:
		made.notes.append(note.copy())
	made.selected = picks.places()
	made.bars = picks.bars
	return made


static func _same(a: Snapshot, b: Snapshot) -> bool:
	if a.length != b.length or a.notes.size() != b.notes.size():
		return false
	for index: int in a.notes.size():
		if not a.notes[index].same_as(b.notes[index]):
			return false
	return true


## The same note at another step and pitch, everything else kept.
static func _changed(note: Note, step: int, pitch: int) -> Note:
	return Note.new(step, pitch, note.velocity, note.length, note.chance, note.nudge, note.repeat)


## How far notes can go, of `by`, and stay inside the loop and the 128.
func _fit_move(going: Array[Note], by: Vector2i) -> Vector2i:
	var earliest: int = Song.MAX_STEPS
	var latest: int = 0
	var lowest: int = Note.MAX_PITCH
	var highest: int = 0
	for note: Note in going:
		earliest = mini(earliest, note.step)
		latest = maxi(latest, note.step)
		lowest = mini(lowest, note.pitch)
		highest = maxi(highest, note.pitch)
	return Vector2i(
		clampi(by.x, -earliest, length() - 1 - latest),
		clampi(by.y, -lowest, Note.MAX_PITCH - highest)
	)


## The newest snapshot of the section shown, or -1.
func _latest(stack: Array[Snapshot]) -> int:
	for index: int in range(stack.size() - 1, -1, -1):
		if stack[index].section == music.song.section:
			return index
	return -1


func _step_back(from: Array[Snapshot], to: Array[Snapshot], done: String, none: String) -> bool:
	var index: int = _latest(from)
	if index < 0:
		say(none)
		return false
	var was: Snapshot = from[index]
	from.remove_at(index)
	to.append(_snapshot())
	_restore(was)
	say(done)
	return true


## Put the track back as a snapshot has it: its notes (those past its loop
## too), its length and what was chosen.
func _restore(was: Snapshot) -> void:
	var index: int = track()
	var furthest: int = maxi(was.length, length())
	for note: Note in was.notes:
		furthest = maxi(furthest, note.step + 1)
	furthest = mini(furthest, Song.MAX_STEPS)
	if length() < furthest:
		music.set_track_length(index, furthest)
	var taken: Array[Vector2i] = []
	for note: Note in music.song.tracks[index].notes:
		taken.append(Vector2i(note.step, note.pitch))
	music.change_notes(index, taken, was.notes)
	if length() != was.length:
		music.set_track_length(index, was.length)
	picks.select(was.selected)
	picks.bars = was.bars
