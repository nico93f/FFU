class_name NoteGrid
extends RefCounted
## The groovebox's pad matrix: which step and pitch each pad stands for, and
## what pressing, holding and dragging pads does to the song. It draws
## nothing and knows nothing about pixels; pads are (column, row), row 0 at
## the top.
##
## A synth track gets sixteen rows of pitches: every semitone, or only the
## notes of the key when folded. The drum tracks share one view, a row each.
## Columns are the sixteen steps of the bar being shown.
##
## Pressing an empty pad writes a note and plays it. Pressing a note and
## letting go removes it. Holding one instead (or turning the wheel over it,
## or dragging) keeps it and selects it: the selected notes are what the
## VELOCITY, LENGTH and CHANCE encoders turn. Dragging along the row from a
## synth note sets its length; on a drum row it paints or erases hits.

const ROWS: int = 16
const COLUMNS: int = Song.STEPS_PER_BAR
## A pad held this long is being held, not tapped: letting go keeps the note.
const HOLD_MSEC: int = 350
## How long a note just written sounds, in steps.
const PREVIEW_STEPS: int = 2
## Velocity per click of the mouse wheel over a pad.
const WHEEL_VELOCITY: int = 4
## The highest octave the computer keyboard goes to: its top key is then the
## C at 120.
const TOP_OCTAVE: int = 9
## The chord sizes the CHORD buttons offer. 0 is off.
const CHORDS: Array[int] = [SongKey.TRIAD, SongKey.SEVENTH, SongKey.NINTH]

## The bar of the pattern the pads show.
var bar: int = 0
## Fold: leave only the rows of the key.
var fold: bool = false:
	set(on):
		fold = on
		_read_rows()
## The chord helper: 0 for off, or how many notes a pad places.
var chord: int = 0
## Follow: the view moves with the bar that is playing.
var follow: bool = false
## How hard new notes are hit: what the VELOCITY encoder shows when no note
## is selected. Changing a note's velocity changes this with it.
var velocity: int = Note.DEFAULT_VELOCITY

## The lowest row of each synth track's view, as a pitch, by track index.
var _low: Dictionary[int, int] = {}
## The C the A key of the computer keyboard plays, by track index.
var _octaves: Dictionary[int, int] = {}
## The pitch of each row of a synth track's view, lowest first, and the track
## they were worked out for.
var _pitches: PackedInt32Array = PackedInt32Array()
var _pitches_of: int = -1
## The selected notes: a track, a step, and one pitch or the pitches of a
## chord.
var _selected_track: int = -1
var _selected_step: int = 0
var _selected_pitches: PackedInt32Array = PackedInt32Array()
## The press in progress: whether there is one, the track and step of the
## note it is on, and the columns it started on and was last over.
var _held: bool = false
var _held_track: int = 0
var _held_step: int = 0
var _held_column: int = 0
var _last_column: int = 0
var _held_since: int = 0
## Whether the press wrote the note, has moved to another pad, has changed
## the note.
var _wrote: bool = false
var _moved: bool = false
var _edited: bool = false


## Call once a frame: keeps the view inside the song as it changes.
func update() -> void:
	if follow and Music.playing:
		bar = Music.bar
	bar = clampi(bar, 0, Music.song.bars() - 1)
	if _selected_track != Music.selected or selection().is_empty():
		_deselect()
	_read_rows()


## Forget everything about the song that was playing: a new one is loaded.
func reset() -> void:
	_low.clear()
	_octaves.clear()
	bar = 0
	_held = false
	_deselect()
	_read_rows()


# --- what the pads stand for ---


func track() -> Track:
	return Music.song.tracks[Music.selected]


## How many rows of pads are in use: one per drum, or all sixteen.
func rows() -> int:
	return _drum_tracks().size() if track().is_drum() else ROWS


## The indices of the drum tracks, in order: the rows of the drum view.
func _drum_tracks() -> Array[int]:
	var found: Array[int] = []
	for index: int in Music.song.tracks.size():
		if Music.song.tracks[index].is_drum():
			found.append(index)
	return found


## The track a row edits: its own drum, or the selected synth track.
func row_track(row: int) -> int:
	return _drum_tracks()[row] if track().is_drum() else Music.selected


## The pitch of a row. The top row is the highest. A drum row has none of its
## own.
func row_pitch(row: int) -> int:
	if track().is_drum():
		return Note.DRUM_PITCH
	if _pitches_of != Music.selected:
		_read_rows()
	return _pitches[ROWS - 1 - row]


## The step of the pattern a column stands for, in the bar being shown. It
## can be past the end of a pattern that stops inside the bar.
func step_at(column: int) -> int:
	return bar * COLUMNS + column


## The note a pad shows: one that starts there or is held over it. Null for
## an empty pad, and for a pad past the end of the pattern.
func _note_at(column: int, row: int) -> Note:
	var step: int = step_at(column)
	if step >= Music.song.length:
		return null
	var on_track: Track = Music.song.tracks[row_track(row)]
	return on_track.note_over(step, row_pitch(row), Music.song.length)


## The C that the A key of the computer keyboard plays on the selected track.
## It starts on the C under the track's lowest note, or at the track's home,
## and moves with `shift_octave`.
func keyboard_base() -> int:
	var index: int = Music.selected
	if not _octaves.has(index):
		_octaves[index] = _home_c()
	return _octaves[index]


## Whether the track has notes above the top row (1) or below the bottom
## row (-1): notes that are out of sight.
func has_notes_beyond(direction: int) -> bool:
	if track().is_drum():
		return false
	var used: Vector2i = track().pitch_range()
	if direction > 0:
		return used.y > row_pitch(0)
	return used.x >= 0 and used.x < row_pitch(ROWS - 1)


# --- moving the view ---


## Move the rows up or down by that many rows.
func scroll(rows_up: int) -> void:
	if track().is_drum():
		return
	_read_rows()
	if fold:
		var in_key: PackedInt32Array = Music.song.key.pitches(0, Note.MAX_PITCH)
		var first: int = in_key.bsearch(_pitches[0])
		_set_low(in_key[clampi(first + rows_up, 0, in_key.size() - 1)])
	else:
		_set_low(_pitches[0] + rows_up)


## Move the computer keyboard up or down by octaves, and bring the rows to
## it: the bottom row becomes the C the A key plays.
func shift_octave(octaves: int) -> void:
	if track().is_drum():
		return
	var octave: int = keyboard_base() / SongKey.NOTES_PER_OCTAVE + octaves
	_octaves[Music.selected] = clampi(octave, 0, TOP_OCTAVE) * SongKey.NOTES_PER_OCTAVE
	_set_low(_octaves[Music.selected])


# --- the pads ---


## A pad goes down.
func press(column: int, row: int) -> void:
	_held = false
	var step: int = step_at(column)
	if step >= Music.song.length:
		return
	var index: int = row_track(row)
	var pitch: int = row_pitch(row)
	var on_track: Track = Music.song.tracks[index]
	Music.selected = index
	var note: Note = on_track.note_over(step, pitch, Music.song.length)
	_wrote = note == null
	if note == null:
		var placed: PackedInt32Array = _write(index, step, pitch)
		if placed.is_empty():
			return
		_select(index, step, placed)
	else:
		_select(index, note.step, _with_chord(on_track, note))
	_held = true
	_held_track = index
	_held_step = _selected_step
	_held_column = column
	_last_column = column
	_held_since = Time.get_ticks_msec()
	_moved = false
	_edited = false


## The pointer moves over another pad while one is held.
func drag(column: int) -> void:
	if not _held or (column == _held_column and not _moved):
		return
	var first_move: bool = not _moved
	_moved = true
	var step: int = step_at(column)
	if Music.song.tracks[_held_track].is_drum():
		# A stroke that started on a hit erases, and starts with that hit.
		if first_move and not _wrote:
			Music.remove_note(_held_track, _held_step)
		# A fast stroke skips pads: do every pad since the last one it was on.
		for between: int in range(mini(_last_column, column), maxi(_last_column, column) + 1):
			_paint(step_at(between))
		_last_column = column
	elif step >= _held_step and step_at(_held_column) >= _held_step:
		set_length(step - _held_step + 1)


## The pad comes back up. A note that was only tapped is removed.
func release() -> void:
	if not _held:
		return
	_held = false
	var tapped: bool = Time.get_ticks_msec() - _held_since < HOLD_MSEC
	if tapped and not (_wrote or _moved or _edited):
		for note: Note in selection():
			Music.remove_note(_selected_track, note.step, note.pitch)
		_deselect()


## The mouse wheel turns over a pad: the velocity of its note. Returns false
## if the pad is empty.
func wheel(column: int, row: int, notches: int) -> bool:
	var note: Note = _note_at(column, row)
	if note == null:
		return false
	var index: int = row_track(row)
	Music.selected = index
	if not is_selected(index, note):
		_select(index, note.step, PackedInt32Array([note.pitch]))
	set_velocity(note.velocity + notches * WHEEL_VELOCITY)
	return true


# --- the selected notes ---


## The selected notes as they are in the song now, lowest first.
func selection() -> Array[Note]:
	var found: Array[Note] = []
	if _selected_track < 0 or _selected_track >= Music.song.tracks.size():
		return found
	var on_track: Track = Music.song.tracks[_selected_track]
	for pitch: int in _selected_pitches:
		var note: Note = on_track.note_at(_selected_step, pitch)
		if note != null:
			found.append(note)
	return found


func is_selected(track_index: int, note: Note) -> bool:
	return (
		note != null
		and track_index == _selected_track
		and note.step == _selected_step
		and _selected_pitches.has(note.pitch)
	)


func _deselect() -> void:
	_selected_track = -1
	_selected_pitches = PackedInt32Array()


## Set how hard the selected notes are hit, and new notes after them.
func set_velocity(new_velocity: int) -> void:
	velocity = clampi(new_velocity, Note.MIN_VELOCITY, Note.MAX_VELOCITY)
	for note: Note in selection():
		_rewrite(note, velocity, note.length, note.chance)


## Set how many steps the selected notes are held.
func set_length(steps: int) -> void:
	for note: Note in selection():
		_rewrite(note, note.velocity, clampi(steps, 1, Song.MAX_STEPS), note.chance)


## Set how often the selected notes play, in percent.
func set_chance(percent: int) -> void:
	for note: Note in selection():
		_rewrite(note, note.velocity, note.length, clampi(percent, 1, Note.MAX_CHANCE))


func _rewrite(note: Note, new_velocity: int, length: int, chance: int) -> void:
	if note.velocity == new_velocity and note.length == length and note.chance == chance:
		return
	_edited = true
	# The note keeps the nudge and the repeats another instrument gave it.
	Music.put_note(
		_selected_track,
		note.step,
		note.pitch,
		new_velocity,
		length,
		chance,
		note.nudge,
		note.repeat
	)


func _select(track_index: int, step: int, pitches: PackedInt32Array) -> void:
	_selected_track = track_index
	_selected_step = step
	_selected_pitches = pitches


## Write the note of a pad, or its chord, and play it. Returns the pitches
## that went in: none if the step is full.
func _write(index: int, step: int, pitch: int) -> PackedInt32Array:
	var wanted: PackedInt32Array = PackedInt32Array([pitch])
	if chord > 0 and not Music.song.tracks[index].is_drum():
		wanted = Music.song.key.chord(pitch, chord)
	var placed: PackedInt32Array = PackedInt32Array()
	for each: int in wanted:
		if Music.put_note(index, step, each, velocity) != null:
			Music.preview_note(index, each, velocity, PREVIEW_STEPS)
			placed.append(each)
	return placed


## A note, and with the chord helper on the notes of its chord that start
## with it: a pad stands for the whole chord then.
func _with_chord(on_track: Track, note: Note) -> PackedInt32Array:
	var pitches: PackedInt32Array = PackedInt32Array([note.pitch])
	if chord > 0 and not on_track.is_drum():
		for each: int in Music.song.key.chord(note.pitch, chord):
			if each != note.pitch and on_track.has_note(note.step, each):
				pitches.append(each)
	return pitches


## One pad of a stroke along a drum row: the stroke places hits if it started
## on an empty pad and removes them if it started on a hit.
func _paint(step: int) -> void:
	if step >= Music.song.length:
		return
	if not _wrote:
		Music.remove_note(_held_track, step)
	elif not Music.song.tracks[_held_track].has_note(step):
		Music.put_note(_held_track, step, Note.DRUM_PITCH, velocity)


# --- rows ---


## The C at or under the track's lowest note, or the track's home if it has
## no notes.
func _home_c() -> int:
	var used: Vector2i = track().pitch_range()
	var from: int = track().home_pitch if used.x < 0 else used.x
	return from - from % SongKey.NOTES_PER_OCTAVE


func _low_pitch() -> int:
	var index: int = Music.selected
	if not _low.has(index):
		# Start on a C, the way the keyboard does. If the track's notes do not
		# all fit above it, put them in the middle of the rows instead.
		var used: Vector2i = track().pitch_range()
		var start: int = _home_c()
		if used.y > start + ROWS - 1:
			start = used.x - maxi((ROWS - 1 - (used.y - used.x)) / 2, 0)
		_low[index] = start
	return _low[index]


func _set_low(pitch: int) -> void:
	_low[Music.selected] = clampi(pitch, 0, Note.MAX_PITCH)
	_read_rows()


## Works out the pitch of every row, and keeps the view inside the range of
## pitches there are.
func _read_rows() -> void:
	if track().is_drum():
		return
	var low: int = _low_pitch()
	if fold:
		var in_key: PackedInt32Array = Music.song.key.pitches(0, Note.MAX_PITCH)
		var first: int = clampi(in_key.bsearch(low), 0, in_key.size() - ROWS)
		# The view keeps the pitch it was at, so that folding and unfolding
		# lands in the same place.
		_pitches = in_key.slice(first, first + ROWS)
	else:
		low = clampi(low, 0, Note.MAX_PITCH + 1 - ROWS)
		_pitches = PackedInt32Array(range(low, low + ROWS))
		_low[Music.selected] = low
	_pitches_of = Music.selected
