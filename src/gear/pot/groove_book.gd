class_name GrooveBook
extends RefCounted
## One style's book of grooves for the Bop Pot: five grooves, BUSY 1 (a bare
## beat) to BUSY 5 (a busy one), each two bars a drum, written by hand in
## `tools/make_grooves.py` and kept as `grooves/<style>.json`. With them the
## style's kit, its tempo, and how each of the pot's three feels plays it.
##
## The pot plays a groove by blob: BOOM, TAK, TSS and SHAKE each play some of
## the eight drums (`BLOBS`), and each blob may be at a BUSY of its own. A
## book is data; nothing here touches the music.

## Where the books ship. Each file is one style.
const DIR: String = "res://grooves"
## The order the pot shows the styles in; any other book comes after these.
const ORDER: Array[String] = ["lofi", "house", "boombap", "breaks"]
## How many steps a groove is written over: two bars.
const STEPS: int = 2 * Song.STEPS_PER_BAR
const LEVELS: int = 5
## The blobs, and the drums each plays, by the drum tracks' ids.
const BLOB_NAMES: Array[String] = ["BOOM", "TAK", "TSS", "SHAKE"]
const BLOBS: Array[Array] = [
	[&"kick"], [&"snare", &"clap"], [&"hat", &"open_hat", &"cymbal"], [&"perc", &"tom"]
]
## The pot's three feels, in the order of its FEEL buttons.
const FEEL_NAMES: Array[String] = ["STRAIGHT", "BOUNCY", "LAZY"]

static var _library: Array[GrooveBook] = []

## `lofi`, `house`.
var style: String = ""
## What the STYLE button says: `LO-FI`.
var title: String = ""
## The kit it is played on, by name, and the tempo it is at home at.
var kit: String = ""
var tempo: float = 120.0
## Which of `FEEL_NAMES` it starts on.
var default_feel: int = 0
## For each feel: the song's swing, and how many steps late some drums are
## (their `offset`), by drum id.
var swings: PackedFloat32Array = PackedFloat32Array()
var lates: Array[Dictionary] = []
## Each groove, BUSY 1 first: its name, what it adds, and its notes by drum
## id, over `STEPS` steps.
var names: PackedStringArray = PackedStringArray()
var says: PackedStringArray = PackedStringArray()
var grooves: Array[Dictionary] = []


## Every book there is, in the pot's order. They ship with the game and are
## read once.
static func library() -> Array[GrooveBook]:
	if _library.is_empty():
		var found: Array[GrooveBook] = []
		for path: String in Song.list_files(DIR):
			var book: GrooveBook = load_file(path)
			if book != null:
				found.append(book)
		found.sort_custom(_before)
		_library = found
	return _library


## A book from its file, or null if it is not one.
static func load_file(path: String) -> GrooveBook:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("grooves") is Array:
		return null
	var book: GrooveBook = GrooveBook.new()
	book.style = str(data.get("style", path.get_file().get_basename()))
	book.title = str(data.get("title", book.style.to_upper()))
	book.kit = str(data.get("kit", ""))
	book.tempo = float(data.get("tempo", 120.0))
	book.default_feel = clampi(int(data.get("feel", 0)), 0, FEEL_NAMES.size() - 1)
	var feels: Array = data.get("feels", [])
	for index: int in FEEL_NAMES.size():
		var feel: Dictionary = feels[index] if index < feels.size() else {}
		book.swings.append(float(feel.get("swing", 0.0)))
		var late: Dictionary = {}
		var listed: Dictionary = feel.get("late", {})
		for drum: Variant in listed:
			late[StringName(str(drum))] = float(listed[drum])
		book.lates.append(late)
	for entry: Variant in data["grooves"]:
		if not entry is Dictionary:
			return null
		book.names.append(str(entry.get("name", "")))
		book.says.append(str(entry.get("says", "")))
		book.grooves.append(_read_notes(entry.get("notes", {})))
	if book.grooves.size() != LEVELS:
		return null
	return book


## The notes of one drum at a BUSY (1 to 5), over a pattern `steps` long: the
## two written bars, again and again.
func notes(level: int, drum: StringName, steps: int = STEPS) -> Array[Note]:
	var written: Array = grooves[clampi(level, 1, LEVELS) - 1].get(drum, [])
	var found: Array[Note] = []
	for start: int in range(0, steps, STEPS):
		for note: Note in written:
			if start + note.step < steps:
				found.append(note.moved_to(start + note.step))
	return found


## Whether a blob's drums (`tracks`, indices into the song's: the drum
## machine's the pot is plugged into), as the song has them, are this book's
## groove at a BUSY: every note the same, in every bar of each drum's own
## loop. Each is known by what it is in its set (`Track.part_id`: `kick`).
func plays(level: int, tracks: Array[int], song: Song) -> bool:
	for index: int in tracks:
		var track: Track = song.tracks[index]
		if not same(track, notes(level, track.part_id, track.length)):
			return false
	return true


## The BUSY a blob's drums are playing in this book, or 0 if they play none
## of its grooves. `rather` is tried first: two levels may write a drum the
## same (a house kick), and the one the pot last chose is the one it is.
func level_of(tracks: Array[int], song: Song, rather: int = 0) -> int:
	if rather >= 1 and rather <= LEVELS and plays(rather, tracks, song):
		return rather
	for level: int in range(1, LEVELS + 1):
		if plays(level, tracks, song):
			return level
	return 0


## Whether a track plays exactly these notes within its loop.
static func same(track: Track, expected: Array[Note]) -> bool:
	var count: int = 0
	for note: Note in track.notes:
		if note.step < track.length:
			count += 1
	if count != expected.size():
		return false
	for note: Note in expected:
		if not note.same_as(track.note_at(note.step)):
			return false
	return true


static func _read_notes(listed: Variant) -> Dictionary:
	var by_drum: Dictionary = {}
	if not listed is Dictionary:
		return by_drum
	for drum: Variant in listed:
		var notes_of: Array[Note] = []
		for fields: Variant in listed[drum]:
			if not fields is Array or (fields as Array).size() < 2:
				continue
			var field: Array = fields
			notes_of.append(
				Note.new(
					int(field[0]),
					Note.DRUM_PITCH,
					int(field[1]),
					1,
					int(field[2]) if field.size() > 2 else Note.MAX_CHANCE,
					int(field[3]) if field.size() > 3 else 0,
					int(field[4]) if field.size() > 4 else 1
				)
			)
		by_drum[StringName(str(drum))] = notes_of
	return by_drum


static func _before(a: GrooveBook, b: GrooveBook) -> bool:
	var first: int = ORDER.find(a.style)
	var second: int = ORDER.find(b.style)
	if first < 0 and second < 0:
		return a.style < b.style
	if first < 0 or second < 0:
		return first >= 0
	return first < second
