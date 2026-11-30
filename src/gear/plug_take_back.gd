class_name PlugTakeBack
extends RefCounted
## TAKE BACK on an easy machine (iteration 15, package F): every press that
## sends something down its cable writes at once (as package B built it),
## and TAKE BACK puts back what the last one replaced in its instrument:
## the notes of its tracks and their length, and the sound, the chords, the
## swing, the tempo and the kit if that press changed them. Then the one
## before, and so on, up to `MOST` in each section of the song.
##
## Only while the instrument still plays exactly what the machine wrote:
## after a hand edit there (a note moved on the synthesizer, a hit added on
## the drum machine) TAKE BACK is dark, and stays so until the edit is undone
## where it was made. It never throws away what a hand did on the
## instrument. Taken back, the machine's own memory of what it sent is as it
## was before the press too (so notes changed by hand before it are orange
## again), and the machine gets back what it gave to remember (`memo`: its
## rhythm, its groove...).
##
## A gesture of several writes is one: the Crank's beats while it is turned
## with REC, the Chord Bar's chords struck with REC on, HIGH / LOW turned
## notch by notch (`open` with the same `gesture`). Data only: `GearPlug`
## keeps one.

## How many presses it keeps, a section.
const MOST: int = 16


## One press: what it replaced.
class Write:
	extends RefCounted
	var section: int = 0
	var gesture: StringName = &""
	## By track: [the notes as copies, the length], as they were before.
	var notes: Dictionary[int, Array] = {}
	## By track: [the patch's name, its knobs], kept as they were before, and
	## only those whose sound the press changed once it is done.
	var sounds: Dictionary[int, Array] = {}
	## The song's chords, swing, tempo and kit before.
	var chords: Progression = null
	var swing: float = 0.0
	var tempo: float = 0.0
	var kit: String = ""
	## What the machine kept of what it sent, in this section, before (null:
	## nothing).
	var sent: PlugSent.Kept = null
	## By track: everything it plays, as one number, after the press.
	var after: Dictionary[int, int] = {}
	## What the machine gave to remember.
	var memo: Variant = null


## By section: the presses, the last last.
var writes: Dictionary[int, Array] = {}
## The press being made (between `open` and `close`), or null.
var _open: Write = null
var _reopened: bool = false
var _fresh_chords: bool = false


## A press begins: what it is about to replace is kept. The same `gesture`
## as the last press of this section, with nothing changed since, goes on
## being that one.
func open(
	song: Song, tracks: Array[int], sent: PlugSent, gesture: StringName, memo: Variant
) -> void:
	if _open != null:
		return
	var last: Write = _last(song.section)
	if last != null and not gesture.is_empty() and last.gesture == gesture:
		if _matches(song, last):
			_open = last
			_reopened = true
			# Chords the gesture had not changed yet are kept as they are now,
			# for a write of it that does (a chord struck with REC).
			_fresh_chords = last.chords == null
			if _fresh_chords:
				last.chords = song.progression.copy()
			return
	var made: Write = Write.new()
	made.section = song.section
	made.gesture = gesture
	made.memo = memo
	for track: int in tracks:
		var item: Track = song.tracks[track]
		var copies: Array[Note] = []
		for note: Note in item.notes:
			copies.append(note.copy())
		made.notes[track] = [copies, item.length]
		made.sounds[track] = [item.patch, _sound_of(item)]
	made.chords = song.progression.copy()
	made.swing = song.swing
	made.tempo = song.tempo
	made.kit = song.kit
	var kept: PlugSent.Kept = sent.shown(song)
	made.sent = kept.copy() if kept != null else null
	_open = made
	_reopened = false


## The press is done: kept if it changed anything, and what its tracks play
## now noted.
func close(song: Song) -> void:
	var made: Write = _open
	_open = null
	if made == null:
		return
	for track: int in made.notes:
		made.after[track] = PlugSent.hash_of(song.tracks[track])
	if _reopened:
		if _fresh_chords and made.chords.chords == song.progression.chords:
			made.chords = null
		return
	var sounds: Dictionary[int, Array] = {}
	for track: int in made.sounds:
		var item: Track = song.tracks[track]
		if item.patch != made.sounds[track][0] or _sound_of(item) != made.sounds[track][1]:
			sounds[track] = made.sounds[track]
	made.sounds = sounds
	if made.chords.chords == song.progression.chords:
		made.chords = null
	var changed: bool = not sounds.is_empty() or made.chords != null
	changed = changed or made.swing != song.swing or made.tempo != song.tempo
	changed = changed or made.kit != song.kit
	for track: int in made.notes:
		var before: Array = made.notes[track]
		if PlugSent.hash_of(song.tracks[track]) != _hash_before(before):
			changed = true
	if not changed:
		return
	var list: Array = writes.get(made.section, [])
	list.append(made)
	if list.size() > MOST:
		list.remove_at(0)
	writes[made.section] = list


## A press opened is let go of without being kept (nothing was written).
func drop() -> void:
	_open = null


## Whether the last press of the section shown can be taken back: its
## tracks play now exactly what it left.
func can(song: Song) -> bool:
	var last: Write = _last(song.section)
	return last != null and _matches(song, last)


## How many presses of the section shown could be taken back one after
## another, as things stand (each the one before's, nothing changed between).
func depth(song: Song) -> int:
	var list: Array = writes.get(song.section, [])
	if list.is_empty() or not can(song):
		return 0
	var count: int = 1
	for index: int in range(list.size() - 1, 0, -1):
		var later: Write = list[index]
		var earlier: Write = list[index - 1]
		if not _follows(earlier, later):
			break
		count += 1
	return count


## The last press of the section shown, taken off the list to be put back
## (`GearPlug.take_back` does the putting back), or null.
func pop(song: Song) -> Write:
	if not can(song):
		return null
	var list: Array = writes[song.section]
	return list.pop_back()


func forget() -> void:
	writes.clear()
	_open = null


func _last(section: int) -> Write:
	var list: Array = writes.get(section, [])
	return list.back() if not list.is_empty() else null


## Whether the tracks play now what a press left.
static func _matches(song: Song, made: Write) -> bool:
	for track: int in made.after:
		if PlugSent.hash_of(song.tracks[track]) != made.after[track]:
			return false
	return true


## Whether `later` was made over exactly what `earlier` left.
static func _follows(earlier: Write, later: Write) -> bool:
	for track: int in earlier.after:
		if not later.notes.has(track):
			continue
		if _hash_before(later.notes[track]) != earlier.after[track]:
			return false
	return true


## A track's sound: its knobs, but its mute (a slap on the Bop Pot is not a
## write, and a mute is the player's).
static func _sound_of(item: Track) -> Dictionary:
	var knobs: Dictionary = item.params.duplicate()
	knobs.erase("mute")
	return knobs


## The number `PlugSent.hash_of` gives for notes and a length kept.
static func _hash_before(kept: Array) -> int:
	var fields: PackedInt32Array = PackedInt32Array([kept[1]])
	for note: Note in kept[0]:
		fields.append_array(PackedInt32Array(note.to_array()))
	return hash(fields)
