class_name PlugSent
extends RefCounted
## What an easy machine sent down its cable (iteration 15, package F): for
## each section of the song, the chords and the key it was written over,
## and every note it sent into each of its instrument's tracks, as they
## stood after it wrote. So the machine's face can say not only whether its
## instrument still plays what it sent (`GearPlug.state`) but which notes
## were changed there by hand (`by_hand`: orange on every face), and which
## it sent are gone (`gone`).
##
## A track is kept only once the machine wrote it: the Bop Pot writing the
## held blob's drums keeps those, and leaves what it kept of the others as
## it was. Data only: `GearPlug` keeps one.


## One section's: the chords and the key, and by track the notes as sent
## (copies), the same as keys (`key_of`), and the track's length.
class Kept:
	extends RefCounted
	var chords: PackedInt32Array = PackedInt32Array()
	var key: Array = []
	var notes: Dictionary[int, Array] = {}
	var keys: Dictionary[int, Dictionary] = {}
	var lengths: Dictionary[int, int] = {}
	var hashes: Dictionary[int, int] = {}

	func copy() -> Kept:
		var made: Kept = Kept.new()
		made.chords = chords.duplicate()
		made.key = key.duplicate()
		made.notes = notes.duplicate()
		made.keys = keys.duplicate()
		made.lengths = lengths.duplicate()
		made.hashes = hashes.duplicate()
		return made


## By section index.
var sections: Dictionary[int, Kept] = {}


## A note as one number: everything about it (where, how high, how hard,
## how long, its chance, nudge and repeat).
static func key_of(note: Note) -> int:
	return hash(note.to_array())


## Everything a track plays, as one number: its notes and its length.
static func hash_of(item: Track) -> int:
	var fields: PackedInt32Array = PackedInt32Array([item.length])
	for note: Note in item.notes:
		fields.append_array(PackedInt32Array(note.to_array()))
	return hash(fields)


## Keep what `tracks` play now as what was sent, in the section shown, over
## the chords and key as they are; what was kept of other tracks there
## stays.
func keep(song: Song, tracks: Array[int]) -> void:
	var at: Kept = sections.get(song.section, null)
	if at == null:
		at = Kept.new()
		sections[song.section] = at
	at.chords = song.progression.chords.duplicate()
	at.key = [song.key.root, song.key.scale]
	for track: int in tracks:
		var item: Track = song.tracks[track]
		var copies: Array[Note] = []
		var keys: Dictionary[int, bool] = {}
		for note: Note in item.notes:
			copies.append(note.copy())
			keys[key_of(note)] = true
		at.notes[track] = copies
		at.keys[track] = keys
		at.lengths[track] = item.length
		at.hashes[track] = hash_of(item)


## What was kept for the section shown, or null.
func shown(song: Song) -> Kept:
	return sections.get(song.section, null)


## Whether a note of a track is not one that was sent there (in the section
## shown): added or changed by hand, while what was sent is kept. A track
## never written says no.
func by_hand(song: Song, track: int, note: Note) -> bool:
	var at: Kept = shown(song)
	if at == null or not at.keys.has(track):
		return false
	return not at.keys[track].has(key_of(note))


## The notes that were sent into a track (in the section shown) and are not
## there now: taken away or changed by hand.
func gone(song: Song, track: int) -> Array[Note]:
	var found: Array[Note] = []
	var at: Kept = shown(song)
	if at == null or not at.notes.has(track):
		return found
	var now: Dictionary[int, bool] = {}
	for note: Note in song.tracks[track].notes:
		now[key_of(note)] = true
	for note: Note in at.notes[track]:
		if not now.has(key_of(note)):
			found.append(note)
	return found


## Whether any track kept (in the section shown) plays something else now.
func changed(song: Song) -> bool:
	var at: Kept = shown(song)
	if at == null:
		return false
	for track: int in at.hashes:
		if at.hashes[track] != hash_of(song.tracks[track]):
			return true
	return false


func forget() -> void:
	sections.clear()
