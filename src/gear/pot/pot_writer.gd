class_name PotWriter
extends RefCounted
## What the Bop Pot does to its song: it writes grooves from a book
## (`GrooveBook`) into the eight drum tracks, puts a feel and a kit on them,
## brings blobs in and out, and says what the drums are playing now.
##
## When what it writes is heard is the player's choice (`at_once`, the pot's
## NOW and BAR switch). NOW, the default: at once, written into the tracks
## where they are, so the new groove is picked up at the same place in the
## bar from the next step on, as a drum machine jumps to another pattern in
## time. BAR: on the next bar line, never in the middle of a bar: it is
## handed over (`SongPlayer.hand_over`), all eight drum tracks at once; a
## change made while one is on its way calls that one off and goes instead,
## or, if it is already landing, goes on the bar line after; while the loop
## is stopped it lands at once.
##
## Bringing a blob in or out is a mute, and is at once: a slap is heard. The
## mutes are the player's, whatever is on its way: a landing never changes
## one.
##
## What the drums play is read from the song, not remembered: each blob's
## drums either play one of the book's grooves (its BUSY), play nothing
## (`EMPTY`), or play something else (`OWN`), because a hit was changed on
## the drum machine, a beat came from elsewhere, or a song was loaded. So
## the pot and the drum machine are always a pair: whatever the pot makes,
## the drum machine shows; whatever the drum machine changes, the pot shows
## as the beat's own, until BUSY is turned and the pot writes again, over
## what it is pointed at: every blob's drums, or the held blob's alone.
##
## The drums are those of the drum machine the pot is plugged into (`plug`,
## iteration 15's package B: the studio's; package E's cable another), each
## blob's known by what it is in its set (`Track.part_id`).

## Something of the pot's has been heard taking over (or, NOW, has been
## written): `blobs` has a bit for each blob whose notes it brought.
signal landed(blobs: int)

## What a blob's drums are playing, besides a BUSY of 1 to 5.
const EMPTY: int = 0
const OWN: int = -1
const BLOBS: int = 4
const ALL: int = (1 << BLOBS) - 1

## The song it writes into.
var music: SongPlayer
## What it is plugged into: the drum machine whose eight drums it writes.
var plug: GearPlug
## The styles there are, and the one BUSY turns through.
var books: Array[GrooveBook] = []
var style: int = 0
## The BUSY each blob is asked to play, 1 to 5, and the BUSY knob's own: the
## last one turned with no blob held.
var levels: PackedInt32Array = PackedInt32Array([3, 3, 3, 3])
var level: int = 3
## Which of the three feels (`GrooveBook.FEEL_NAMES`).
var feel: int = 0
## Whether a change is heard at once (NOW) or on the next bar line (BAR).
## Kept while the game runs. Switching to NOW with a change on its way
## brings it in at once.
var at_once: bool = true:
	set(on):
		at_once = on
		if on:
			_send()

## What is still to be handed over: the blobs whose notes are written again
## (a bit each), whether the feel goes too, the kit to put on ("" none), and
## a tempo (0 none).
var _notes_due: int = 0
var _feel_due: bool = false
var _kit_due: String = ""
var _tempo_due: float = 0.0
## The handover on its way (-1 none), and what it carries.
var _flight: int = -1
var _flight_notes: int = 0
var _flight_feel: bool = false
var _flight_kit: String = ""
var _flight_tempo: float = 0.0
## The drums' mutes as the song last had them, by track: put back when
## something lands.
var _mutes: Dictionary[int, bool] = {}
## What each blob plays, read from the song when it is next asked for.
var _heard: PackedInt32Array = PackedInt32Array([EMPTY, EMPTY, EMPTY, EMPTY])
## The drum tracks of each blob, as `tracks_of` gives them.
var _tracks: Array[Array] = []
var _stale: bool = true


func _init(plays: SongPlayer, into: GearPlug) -> void:
	music = plays
	plug = into
	plug.replugged.connect(_on_replugged)
	books = GrooveBook.library()
	if not books.is_empty():
		feel = books[0].default_feel
	music.song_changed.connect(_on_song_changed)
	music.song_loaded.connect(_on_song_loaded)
	music.handed_over.connect(_on_handed_over)
	_on_song_changed()
	_recognise()


# --- what the pot asks for ---


## The book of the style chosen.
func book() -> GrooveBook:
	return books[style] if style < books.size() else null


## Turn BUSY: the blobs given (each 0 to 3) play the groove of that BUSY,
## from the next bar line. With every blob, the BUSY knob stands there too.
func turn(to: int, blobs: Array[int] = [0, 1, 2, 3]) -> void:
	_begin()
	to = clampi(to, 1, GrooveBook.LEVELS)
	if blobs.size() == BLOBS:
		level = to
	for blob: int in blobs:
		levels[blob] = to
		_notes_due |= 1 << blob
	_start_if_fresh()
	_send()


## Choose a style: every blob plays its BUSY from that book, on the book's
## kit, from the next bar line.
func choose_style(index: int) -> void:
	if index < 0 or index >= books.size():
		return
	_begin()
	style = index
	_notes_due = ALL
	_feel_due = true
	_kit_due = books[index].kit
	if _only_drums():
		_tempo_due = books[index].tempo
	_send()


## Choose a feel: the song's swing, and how late the snare is, from the next
## bar line. The notes stay as they are.
func choose_feel(index: int) -> void:
	_begin()
	feel = clampi(index, 0, GrooveBook.FEEL_NAMES.size() - 1)
	_feel_due = true
	_send()


## Put a kit on the drums, from the next bar line. The notes stay.
func choose_kit(kit_name: String) -> void:
	_begin()
	_kit_due = kit_name
	_send()


## The next kit after the one the song has (`by` -1 the one before), round
## the end of the list.
func step_kit(by: int) -> String:
	var kits: Array[Kit] = Kit.library()
	if kits.is_empty():
		return ""
	var shown: String = _kit_due if not _kit_due.is_empty() else music.song.kit
	var at: int = -1
	for index: int in kits.size():
		if kits[index].name == shown:
			at = index
	var next: String = kits[posmod(at + by, kits.size())].name
	choose_kit(next)
	return next


## Write every blob's groove, as the pot shows it: what PLAY does to drums
## that are empty.
func write_all() -> void:
	_begin()
	_notes_due = ALL
	_start_if_fresh()
	_send()


## A slap on a blob. Drums that play nothing are given its groove (from the
## next bar line); otherwise the blob goes out if any of its drums is heard,
## and in if none is: at once. Returns whether it is in afterwards.
func slap(blob: int) -> bool:
	if is_empty(blob):
		_begin()
		_notes_due |= 1 << blob
		_start_if_fresh()
		bring_in(blob)
		_send()
		return true
	var going: bool = is_in(blob)
	for track: int in tracks_of(blob):
		music.set_mute(track, going)
	return not going


## Every drum of a blob is heard again.
func bring_in(blob: int) -> void:
	for track: int in tracks_of(blob):
		if music.is_muted(track):
			music.set_mute(track, false)


# --- what the drums play ---


## The drum tracks a blob plays, as indices into the song's tracks: the
## plugged drum machine's that are its drums. Every song has the engine's
## tracks in the engine's order, so this is worked out once a plug.
func tracks_of(blob: int) -> Array[int]:
	if _tracks.is_empty():
		var drums: Array[int] = plug.tracks()
		for each: int in BLOBS:
			var found: Array[int] = []
			for index: int in drums:
				if music.song.tracks[index].part_id in GrooveBook.BLOBS[each]:
					found.append(index)
			_tracks.append(found)
	return _tracks[blob]


## Every drum it writes: the plugged drum machine's eight.
func drums() -> Array[int]:
	return plug.tracks()


## What a blob's drums play now: a BUSY of 1 to 5, `EMPTY` or `OWN`.
func heard(blob: int) -> int:
	if _stale:
		_hear()
	return _heard[blob]


## Whether any blob plays a beat of its own, not one of the book's.
func is_own() -> bool:
	for blob: int in BLOBS:
		if heard(blob) == OWN:
			return true
	return false


## Whether none of a blob's drums has a note.
func is_empty(blob: int) -> bool:
	for track: int in tracks_of(blob):
		if _has_notes(music.song.tracks[track]):
			return false
	return true


## Whether a blob is in: one of its drums has notes and is not muted.
func is_in(blob: int) -> bool:
	for track: int in tracks_of(blob):
		if _has_notes(music.song.tracks[track]) and not music.is_muted(track):
			return true
	return false


## Whether a blob's notes are on their way, to land on the next bar line.
func is_due(blob: int) -> bool:
	return (_notes_due | _flight_notes) & (1 << blob) != 0


## Whether anything of the pot's is on its way.
func is_waiting() -> bool:
	return _flight >= 0 or _anything_due()


## Whether every drum is empty.
func drums_empty() -> bool:
	for blob: int in BLOBS:
		if not is_empty(blob):
			return false
	return true


# --- handing over ---


## Hand over what is due, if anything is: on the next bar line. One already
## on its way is called off and goes along, unless it is landing; then this
## goes when it has landed.
func _send() -> void:
	if not _anything_due() and not (at_once and _flight >= 0):
		return
	# Its cable out (iteration 15, package E): nothing goes anywhere; what was
	# due is read again from the drums when it is plugged in.
	if plug.loose:
		plug.history.drop()
		return
	if _flight >= 0:
		if not music.cancel_hand_over(_flight):
			return
		_notes_due |= _flight_notes
		_feel_due = _feel_due or _flight_feel
		if _kit_due.is_empty():
			_kit_due = _flight_kit
		if _tempo_due <= 0.0:
			_tempo_due = _flight_tempo
		_flight = -1
		_flight_notes = 0
	if at_once:
		_write_now()
		return
	# On its way to the bar line: a light down the cable now, and the press
	# kept for TAKE BACK once it has landed (`_on_handed_over`).
	plug.pulse()
	var source: Song = _staged()
	var settings: PackedStringArray = PackedStringArray()
	if _feel_due:
		settings.append("swing")
	if not _kit_due.is_empty():
		settings.append(SongPlayer.KIT_LABEL)
	if _tempo_due > 0.0:
		settings.append("tempo")
	var id: int = music.hand_over(source, drums(), SongPlayer.NEXT_BAR, settings)
	if id < 0:
		# A drum is on its way in someone else's handover: try again when
		# that has landed.
		return
	_flight = id
	_flight_notes = _notes_due
	_flight_feel = _feel_due
	_flight_kit = _kit_due
	_flight_tempo = _tempo_due
	_notes_due = 0
	_feel_due = false
	_kit_due = ""
	_tempo_due = 0.0


## The song as it is to be from the next bar line: a copy of what plays,
## with the grooves, the feel, the kit and the tempo that are due.
func _staged() -> Song:
	var source: Song = music.song.copy()
	var every: Array[int] = drums()
	var written: GrooveBook = book()
	if not _kit_due.is_empty():
		_put_kit(source, every, Kit.find(_kit_due))
	var steps: int = _groove_steps(source, every)
	for blob: int in BLOBS:
		if _notes_due & (1 << blob) == 0 or written == null:
			continue
		for index: int in tracks_of(blob):
			var target: Track = source.tracks[index]
			target.clear()
			target.length = steps
			for note: Note in written.notes(levels[blob], target.part_id, steps):
				target.put(note)
	if _feel_due and written != null:
		source.swing = written.swings[feel]
		for track: int in every:
			var drum: Track = source.tracks[track]
			drum.params["offset"] = written.lates[feel].get(drum.part_id, 0.0)
	if _tempo_due > 0.0:
		source.tempo = _tempo_due
	source.update_length()
	return source


## NOW: what is due, written into the song where it plays. The notes go in
## step by step, each step whole (a step that keeps a hit never plays
## empty), heard from the next step the engine has not read yet; the
## playhead goes on where it is. The mutes are not touched.
func _write_now() -> void:
	var written: GrooveBook = book()
	var every: Array[int] = drums()
	if not _kit_due.is_empty():
		var kit: Kit = Kit.find(_kit_due)
		if kit != null and not every.is_empty():
			music.apply_kit(kit, music.song.tracks[every[0]].set_index)
	if _tempo_due > 0.0:
		music.set_param("tempo", _tempo_due)
	if _feel_due and written != null:
		music.set_param("swing", written.swings[feel])
		for track: int in every:
			var late: float = written.lates[feel].get(music.song.tracks[track].part_id, 0.0)
			if not is_equal_approx(music.get_param("offset", track), late):
				music.set_param("offset", late, track)
	var brought: int = _notes_due if written != null else 0
	if brought != 0:
		var steps: int = _groove_steps(music.song, every)
		for blob: int in BLOBS:
			if brought & (1 << blob) == 0:
				continue
			for track: int in tracks_of(blob):
				var drum: StringName = music.song.tracks[track].part_id
				_rewrite(track, written.notes(levels[blob], drum, steps), steps)
	_notes_due = 0
	_feel_due = false
	_kit_due = ""
	_tempo_due = 0.0
	_stale = true
	_kept(brought)
	landed.emit(brought)


## What was written is what the pot sent (the drums of the blobs it brought
## notes to), and the press is kept for TAKE BACK; a light down the cable.
func _kept(brought: int) -> void:
	var written: Array[int] = []
	for blob: int in BLOBS:
		if brought & (1 << blob) != 0:
			written.append_array(tracks_of(blob))
	if written.is_empty():
		plug.done()
	else:
		plug.sent(written)


## What TAKE BACK gives back to the pot: its style, feel and BUSYs as they
## were before a press.
func memo() -> Array:
	return [style, feel, levels.duplicate(), level]


## A press begins: what it is about to replace is kept (`GearPlug.writing`).
func _begin() -> void:
	plug.writing(&"", memo())


## TAKE BACK (`BopPot.take_back`): a change still on its way is called off,
## as if it had never been pressed; else the last press's write is put back
## (`GearPlug.take_back`) and the pot's style, feel and BUSYs with it.
## Returns whether anything was taken back.
func take_back() -> bool:
	if _flight >= 0 and music.cancel_hand_over(_flight):
		_flight = -1
		_flight_notes = 0
		_notes_due = 0
		_feel_due = false
		_kit_due = ""
		_tempo_due = 0.0
		plug.history.drop()
		_stale = true
		return true
	var given: Variant = plug.take_back()
	if given is Array:
		style = given[0]
		feel = given[1]
		levels = given[2]
		level = given[3]
	_stale = true
	return given != null


## One drum track made to play exactly these notes over `steps` steps,
## changing only the steps that differ.
func _rewrite(track: int, wanted: Array[Note], steps: int) -> void:
	var drum: Track = music.song.tracks[track]
	if drum.length != steps:
		music.set_track_length(track, steps)
	var by_step: Dictionary[int, Note] = {}
	for note: Note in wanted:
		by_step[note.step] = note
	for note: Note in drum.notes.duplicate():
		if not by_step.has(note.step):
			music.remove_note(track, note.step)
	for step: int in by_step:
		var note: Note = by_step[step]
		if not note.same_as(drum.note_at(step)):
			music.put_note(
				track, step, Note.DRUM_PITCH, note.velocity, 1, note.chance, note.nudge, note.repeat
			)


## How long the pot writes the drums: its two bars, or as long as the drums
## already are if they are longer (the two bars again and again), in whole
## bars.
static func _groove_steps(song: Song, drum_tracks: Array[int]) -> int:
	var steps: int = GrooveBook.STEPS
	for track: int in drum_tracks:
		steps = maxi(steps, ceili(song.tracks[track].length / 16.0) * Song.STEPS_PER_BAR)
	return mini(steps, Song.MAX_STEPS)


static func _put_kit(source: Song, drum_tracks: Array[int], kit: Kit) -> void:
	if kit == null:
		return
	for track: int in drum_tracks:
		var drum: Track = source.tracks[track]
		if not kit.patches.has(drum.part_id):
			continue
		var patch: Patch = Patch.find(drum.kind, kit.patches[drum.part_id])
		if patch == null:
			continue
		for param: String in patch.params:
			if not param in Patch.NOT_IN_A_PATCH:
				drum.params[param] = patch.params[param]
		drum.patch = patch.name
	source.kit = kit.name


func _on_handed_over(id: int, _bar: int) -> void:
	if id != _flight:
		# Someone else's: if it was in the way, try again now.
		if _flight < 0:
			_send()
		return
	var brought: int = _flight_notes
	_flight = -1
	_flight_notes = 0
	_flight_feel = false
	_flight_kit = ""
	_flight_tempo = 0.0
	# The mutes are the player's: whatever was set while this was on its way
	# stands. (A copy: each mute put back tells `_on_song_changed`.)
	var wanted: Dictionary[int, bool] = _mutes.duplicate()
	for track: int in wanted:
		if music.is_muted(track) != wanted[track]:
			music.set_mute(track, wanted[track])
	_stale = true
	_kept(brought)
	landed.emit(brought)
	_send()


func _on_song_changed() -> void:
	_stale = true
	for track: int in drums():
		_mutes[track] = music.is_muted(track)


## Plugged into another drum machine: its drums are worked out again, and
## what they play read from the song.
func _on_replugged() -> void:
	_tracks.clear()
	_mutes.clear()
	_on_song_loaded()


func _on_song_loaded() -> void:
	_flight = -1
	_flight_notes = 0
	_notes_due = 0
	_feel_due = false
	_kit_due = ""
	_tempo_due = 0.0
	_on_song_changed()
	_recognise()


# --- reading the song ---


func _hear() -> void:
	_stale = false
	var written: GrooveBook = book()
	for blob: int in BLOBS:
		if is_empty(blob):
			_heard[blob] = EMPTY
		elif written == null:
			_heard[blob] = OWN
		else:
			var found: int = written.level_of(tracks_of(blob), music.song, levels[blob])
			_heard[blob] = found if found > 0 else OWN
			# What it plays is what it was asked for, unless something else
			# is asked for and on its way.
			if found > 0 and not is_due(blob):
				levels[blob] = found


## A song that came from elsewhere: the style whose grooves its drums play
## most of, and the feel nearest its swing.
func _recognise() -> void:
	var best: int = style
	var most: int = 0
	for index: int in books.size():
		var matched: int = 0
		for blob: int in BLOBS:
			var at: Array[int] = tracks_of(blob)
			if not is_empty(blob) and books[index].level_of(at, music.song, levels[blob]) > 0:
				matched += 1
		if matched > most:
			best = index
			most = matched
	style = best
	_stale = true
	_hear()
	var written: GrooveBook = book()
	if written == null:
		return
	# Nothing in the drums: a fresh start, on the style's own feel, whatever
	# the song before was swung.
	if drums_empty():
		feel = written.default_feel
		return
	var nearest: float = INF
	for index: int in written.swings.size():
		var off: float = absf(written.swings[index] - music.song.swing)
		if off < nearest - 0.001:
			nearest = off
			feel = index
	var late: float = 0.0
	for index: int in drums():
		if music.song.tracks[index].part_id == &"snare":
			late = music.song.tracks[index].params.get("offset", 0.0)
	if late > 0.02:
		feel = GrooveBook.FEEL_NAMES.size() - 1


func _anything_due() -> bool:
	return _notes_due != 0 or _feel_due or not _kit_due.is_empty() or _tempo_due > 0.0


## The first thing written into empty drums brings the style's kit, the
## feel, and, while nothing else is in the song, the style's tempo.
func _start_if_fresh() -> void:
	if not drums_empty() or book() == null:
		return
	_kit_due = book().kit
	_feel_due = true
	if _only_drums():
		_tempo_due = book().tempo


## Whether the song has no notes but the drums'.
func _only_drums() -> bool:
	for track: Track in music.song.tracks:
		if not track.is_drum() and _has_notes(track):
			return false
	return true


static func _has_notes(track: Track) -> bool:
	for note: Note in track.notes:
		if note.step < track.length:
			return true
	return false
