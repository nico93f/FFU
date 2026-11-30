class_name Cartridge
extends RefCounted
## A cartridge: a loop for one instrument, written once, kept as a small JSON
## file. It holds everything that instrument holds: the notes of its tracks,
## how many bars they loop over, every knob of those tracks, the names of its
## sounds, and for the drum machine the song's tempo, swing and the other
## knobs on it. Plugged in, it pours all of that into the instrument
## (`CartridgeSlot.pour`); an instrument can be captured into a new one
## (`CartridgeSlot.capture`). See docs/specs/05-cartridges.md, "As built by
## package B".
##
## Melodic notes are kept as steps of the scale the cartridge was written in
## (`key`): a degree, the octave of the scale's root it counts from, and a
## chromatic offset for a note outside the scale. Here, in memory, they are
## plain pitches in that key, and `shift_to` says how far to move them to
## fit another key. Fitting moves a cartridge whole and never changes a
## voicing (see `shift_to`).
##
## A cartridge is data. Nothing here touches `Music`.

const FORMAT: int = 1
## Found cartridges ship here, one folder per genre. The player's go to the
## second, at the top.
const FOUND_DIR: String = "res://cartridges"
const USER_DIR: String = "user://cartridges"
const EXTENSION: String = "json"
## Up to eight bars, as a track's loop (iteration 15, package A; four
## before, and every cartridge made before is four or fewer).
const MAX_BARS: int = Song.MAX_BARS
## What a cartridge can be for: the drum machine, or one synth part.
const DRUMS: StringName = &"drums"
const BASS: StringName = &"bass"
const KEYS: StringName = &"keys"
const LEAD: StringName = &"lead"
const KINDS: Array[StringName] = [DRUMS, BASS, KEYS, LEAD]
## The author of a cartridge that was found in the world rather than made,
## and of one the player made, until they are asked for a name.
const FOUND: String = "found"
const PLAYER: String = "player"
## The song's own knobs that sit on the drum machine, so they travel with a
## drum cartridge.
const DRUM_SONG_PARAMS: Array[String] = ["tempo", "swing", "fill_length", "roll_rate"]
## The furthest a note may be written from its degree, in semitones. What the
## game writes is 0 to 2 (the scale note at or below it, then up).
const MAX_OFFSET: int = 11
## For fitting: every scale is a mode of the major scale, or is treated as
## one (harmonic minor as minor, each pentatonic as the scale it comes from).
## This is how far its root sits above the root of that major scale.
const MODE_DEGREE: Dictionary[String, int] = {
	"major": 0,
	"dorian": 2,
	"phrygian": 4,
	"lydian": 5,
	"mixolydian": 7,
	"minor": 9,
	"harmonic_minor": 9,
	"major_pentatonic": 0,
	"minor_pentatonic": 9,
}
## Fitting moves a cartridge by at most this much down, or one more up.
const MOST_DOWN: int = 5

## Where the game writes the player's own cartridges and reads them back
## from: `USER_DIR`, unless a test points it at a folder of its own (and
## puts it back afterwards).
static var save_dir: String = USER_DIR


## What a cartridge holds for one track.
class Part:
	## The name of the sound it started from: a label, like `Track.patch`.
	var patch: String = ""
	## Every parameter of the track by name: its sound and its place in the
	## mix (level, pan, sends, ducking, feel, mute).
	var params: Dictionary[String, float] = {}
	## Sorted by step and then by pitch. On a drum track the pitch is the
	## hit's tune (`Note.tune`, iteration 16's package D: `Note.DRUM_PITCH`
	## as the drum is); on a synth track it is a real pitch in the
	## cartridge's own key.
	var notes: Array[Note] = []
	## A loop of its own, in steps, shorter than the cartridge's (a drum
	## looping three sixteenths: iteration 16, package D), or 0: the
	## cartridge's.
	var steps: int = 0

	func copy() -> Part:
		var part: Part = Part.new()
		part.patch = patch
		part.steps = steps
		part.params = params.duplicate()
		for note: Note in notes:
			part.notes.append(note.copy())
		return part


## The name it was given: "Sick funky bass line".
var name: String = ""
## What it plugs into: `DRUMS`, or a synth part (`BASS`, `KEYS`, `LEAD`).
var kind: StringName = DRUMS
## `FOUND`, or whoever made it.
var author: String = FOUND
## A tag such as "lofi" or "house". Random finds keep to one.
var genre: String = ""
## How many bars it loops over, 1 to `MAX_BARS`.
var bars: int = 1
## The key a melodic cartridge was written in. Its notes are steps of this
## scale. A drum cartridge has no key.
var key: SongKey = SongKey.new()
## The chords a melodic cartridge was written over, in degrees of its own
## key, a bar at a time: "ii9 | V13 | Imaj9 | vi9". Only a label, but random
## finds give the bass, the chords and the arpeggios the same changes, which
## is how a bass line knows which chord it is over. Empty for a part that
## fits over anything in its genre.
var changes: String = ""
## The kit a drum cartridge's sounds came from: a label, like `Song.kit`.
var kit: String = ""
## The song's own knobs a drum cartridge holds (`DRUM_SONG_PARAMS`).
var song_params: Dictionary[String, float] = {}
## What it holds for each track, by the track's id: the eight drums, or one
## synth track.
var parts: Dictionary[StringName, Part] = {}
## Where it was read from, or empty.
var path: String = ""
## What was put right or left out while reading it from a file.
var warnings: PackedStringArray = PackedStringArray()


## Whether it plugs into the drum machine.
func is_drums() -> bool:
	return kind == DRUMS


## The number of steps it loops over.
func steps() -> int:
	return bars * Song.STEPS_PER_BAR


## An independent copy.
func copy() -> Cartridge:
	var other: Cartridge = Cartridge.new()
	other.name = name
	other.kind = kind
	other.author = author
	other.genre = genre
	other.bars = bars
	other.key = SongKey.new(key.root, key.scale)
	other.changes = changes
	other.kit = kit
	other.song_params = song_params.duplicate()
	for id: StringName in parts:
		other.parts[id] = parts[id].copy()
	other.path = path
	return other


## Whether two cartridges hold the same: names, notes and every value, in
## whatever order their parameters were written.
func same_as(other: Cartridge) -> bool:
	return other != null and JSON.parse_string(to_json()) == JSON.parse_string(other.to_json())


# --- fitting into a key ---


## How many semitones a cartridge written in `from` moves to fit a song in
## `to`. It is moved whole, never re-voiced: every interval of every chord
## stays as it was written. It moves so that its notes are the song's notes:
## between two keys of the same scale, root to root (A minor into C minor is
## up 3); between two modes of the same notes, not at all (A minor into C
## major, D dorian into A minor); otherwise to the mode of the song's notes
## that it was written in (A minor into E dorian is up 2, to B minor, which
## has E dorian's notes). A harmonic minor song counts as minor and a
## pentatonic one as the scale it comes from, so a few of a cartridge's notes
## can fall outside those. It goes the shorter way, between `MOST_DOWN` down
## and one more up, so it stays in the register it was written for.
static func shift_to(from: SongKey, to: SongKey) -> int:
	var parent_from: int = from.root - MODE_DEGREE[from.scale]
	var parent_to: int = to.root - MODE_DEGREE[to.scale]
	var shift: int = posmod(parent_to - parent_from, SongKey.NOTES_PER_OCTAVE)
	if shift >= SongKey.NOTES_PER_OCTAVE - MOST_DOWN:
		shift -= SongKey.NOTES_PER_OCTAVE
	return shift


## The notes of one track as they sound in a song in `song_key`: the
## cartridge's own notes, moved by `shift_to`. Drum hits are as they are.
func fitted(id: StringName, song_key: SongKey) -> Array[Note]:
	var found: Array[Note] = []
	if not parts.has(id):
		return found
	var shift: int = 0 if is_drums() else shift_to(key, song_key)
	for note: Note in parts[id].notes:
		var moved: Note = note.copy()
		moved.pitch = clampi(note.pitch + shift, 0, Note.MAX_PITCH)
		found.append(moved)
	return found


## A pitch as a step of a key's scale: `[degree, octave, offset]`. The degree
## is the scale note at or below the pitch (0 is the root), the octave is
## that of the scale's root it counts from (octave 4 starts on the root
## between C4 and B4), and the offset is how far the pitch is above that
## scale note: 0 in the key, 1 or 2 outside it.
static func as_degree(pitch: int, in_key: SongKey) -> Array[int]:
	var above: int = pitch - SongKey.NOTES_PER_OCTAVE - in_key.root
	var octave: int = floori(above / float(SongKey.NOTES_PER_OCTAVE))
	var within: int = above - octave * SongKey.NOTES_PER_OCTAVE
	var intervals: Array = in_key.intervals()
	var degree: int = 0
	for index: int in intervals.size():
		if intervals[index] <= within:
			degree = index
	return [degree, octave, within - int(intervals[degree])]


## The pitch of a step of a key's scale: the inverse of `as_degree`. A degree
## past the end of the scale counts on into the next octave.
static func from_degree(degree: int, octave: int, offset: int, in_key: SongKey) -> int:
	var intervals: Array = in_key.intervals()
	var octaves: int = floori(degree / float(intervals.size()))
	var within: int = int(intervals[degree - octaves * intervals.size()])
	return (octave + octaves + 1) * SongKey.NOTES_PER_OCTAVE + in_key.root + within + offset


# --- the library ---


## Every cartridge in the folders, in each folder and the folders inside it,
## in alphabetical order of their paths: by default the found ones and then
## the player's. It reads the files every time it is called, like
## `Patch.library`: whatever shows the library keeps the list and asks again
## when it has to.
static func library(dirs: PackedStringArray = [FOUND_DIR, USER_DIR]) -> Array[Cartridge]:
	var found: Array[Cartridge] = []
	for dir: String in dirs:
		for file_path: String in _files_under(dir):
			var cartridge: Cartridge = load_file(file_path)
			if cartridge != null:
				found.append(cartridge)
	return found


## The cartridges that were found in the world, as they ship.
static func found() -> Array[Cartridge]:
	return library(PackedStringArray([FOUND_DIR]))


## A path for a new cartridge of the player's under this name, in `dir`,
## that no file has yet: "Sick bass" is `sick-bass.json`, or
## `sick-bass-2.json` if that is taken.
static func free_path(title: String, dir: String = USER_DIR) -> String:
	var base: String = Song.file_name(title)
	var target: String = dir.path_join("%s.%s" % [base, EXTENSION])
	var number: int = 2
	while FileAccess.file_exists(target):
		target = dir.path_join("%s-%d.%s" % [base, number, EXTENSION])
		number += 1
	return target


static func _files_under(dir: String) -> PackedStringArray:
	var found: PackedStringArray = Song.list_files(dir)
	if DirAccess.dir_exists_absolute(dir):
		var subs: PackedStringArray = DirAccess.get_directories_at(dir)
		subs.sort()
		for sub: String in subs:
			found.append_array(_files_under(dir.path_join(sub)))
	return found


# --- files ---


## Reads a cartridge file. Returns null if it cannot be opened or is not a
## cartridge. Anything smaller that is wrong with it is put right and listed
## in `warnings`.
static func load_file(file_path: String) -> Cartridge:
	if not FileAccess.file_exists(file_path):
		return null
	var cartridge: Cartridge = from_json(FileAccess.get_file_as_string(file_path))
	if cartridge != null:
		cartridge.path = file_path
	return cartridge


## Writes the cartridge, creating the folder if needed.
func save_file(file_path: String) -> Error:
	var saved: Error = Song.write_text(file_path, to_json())
	if saved == OK:
		path = file_path
	return saved


## Reads the text of a cartridge file. Returns null if it is not one.
static func from_json(text: String) -> Cartridge:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	if not Song.is_number(data.get("format")) or int(data["format"]) != FORMAT:
		return null
	if not data.get("for") is String or not StringName(data["for"]) in KINDS:
		return null
	var cartridge: Cartridge = Cartridge.new()
	cartridge._read(data)
	return cartridge


## The cartridge as the text of a cartridge file, in the layout
## `tools/make_cartridges.py` writes.
func to_json() -> String:
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "format": %d,' % FORMAT)
	lines.append('  "for": %s,' % JSON.stringify(String(kind)))
	lines.append('  "name": %s,' % JSON.stringify(name))
	lines.append('  "author": %s,' % JSON.stringify(author))
	lines.append('  "genre": %s,' % JSON.stringify(genre))
	lines.append('  "bars": %d,' % bars)
	if is_drums():
		lines.append('  "kit": %s,' % JSON.stringify(kit))
		lines.append('  "params": %s,' % Song.params_text(song_params, ""))
	else:
		lines.append('  "key": {"root": %d, "scale": %s},' % [key.root, JSON.stringify(key.scale)])
		lines.append('  "changes": %s,' % JSON.stringify(changes))
	var part_texts: PackedStringArray = PackedStringArray()
	for id: StringName in parts:
		var part: Part = parts[id]
		var note_texts: PackedStringArray = PackedStringArray()
		for note: Note in part.notes:
			note_texts.append(JSON.stringify(_note_fields(note)).replace(",", ", "))
		var fields: PackedStringArray = PackedStringArray()
		fields.append("    %s: {" % JSON.stringify(String(id)))
		fields.append('      "patch": %s,' % JSON.stringify(part.patch))
		if part.steps > 0:
			fields.append('      "steps": %d,' % part.steps)
		fields.append('      "params": %s,' % Song.params_text(part.params, "      "))
		fields.append('      "notes": [%s]' % ", ".join(note_texts))
		fields.append("    }")
		part_texts.append("\n".join(fields))
	lines.append('  "tracks": {')
	lines.append(",\n".join(part_texts))
	lines.append("  }")
	lines.append("}")
	return "\n".join(lines) + "\n"


## A note as the file has it. A drum hit is `[step, velocity]`; a melodic
## note `[step, degree, octave, offset, velocity, length]`. Both may go on
## with the chance, the nudge and the repeats, and a drum hit then with its
## tune in semitones (iteration 16, package D), as far as the last one that
## is not its default.
func _note_fields(note: Note) -> Array[int]:
	var fields: Array[int] = [note.step]
	if not is_drums():
		fields.append_array(as_degree(note.pitch, key))
	fields.append(note.velocity)
	if not is_drums():
		fields.append(note.length)
	var extra: Array[int] = [note.chance, note.nudge, note.repeat]
	var plain: Array[int] = [Note.MAX_CHANCE, 0, 1]
	if is_drums():
		extra.append(note.tune())
		plain.append(0)
	while not extra.is_empty() and extra[-1] == plain[extra.size() - 1]:
		extra.pop_back()
	fields.append_array(extra)
	return fields


# --- reading a file, piece by piece ---


func _read(data: Dictionary) -> void:
	kind = StringName(data["for"])
	for field: String in ["name", "author", "genre", "kit", "changes"]:
		if data.has(field) and not data[field] is String:
			warnings.append('"%s" is not text' % field)
	name = data.get("name", "") if data.get("name") is String else ""
	author = data.get("author", FOUND) if data.get("author") is String else FOUND
	genre = data.get("genre", "") if data.get("genre") is String else ""
	kit = data.get("kit", "") if data.get("kit") is String else ""
	changes = data.get("changes", "") if data.get("changes") is String else ""
	var bars_read: int = roundi(data["bars"]) if Song.is_number(data.get("bars")) else 1
	bars = clampi(bars_read, 1, MAX_BARS)
	if bars != bars_read or not Song.is_number(data.get("bars")):
		warnings.append("bars should be 1 to %d" % MAX_BARS)
	_read_key(data.get("key"))
	for bad: String in Song.read_params(data.get("params"), song_params):
		warnings.append("params: %s is not a number" % bad)
	for param: String in song_params.keys():
		if not param in DRUM_SONG_PARAMS or not is_drums():
			warnings.append('"%s" is not a knob a cartridge holds' % param)
			song_params.erase(param)
	var listed: Variant = data.get("tracks", {})
	if not listed is Dictionary:
		warnings.append('"tracks" is not an object')
		return
	var tracks: Dictionary = listed
	for id: Variant in tracks:
		if not tracks[id] is Dictionary:
			warnings.append('track "%s" is not an object' % [id])
			continue
		# A synth part holds its own track and nothing else.
		if not is_drums() and StringName(str(id)) != kind:
			warnings.append('a %s cartridge holds its own track; "%s" was left out' % [kind, id])
			continue
		parts[StringName(str(id))] = _read_part(str(id), tracks[id])


func _read_key(source: Variant) -> void:
	if source == null:
		if not is_drums():
			warnings.append("a melodic cartridge should say its key")
		return
	if not source is Dictionary:
		warnings.append('"key" is not an object')
		return
	var data: Dictionary = source
	var scale: Variant = data.get("scale", SongKey.DEFAULT_SCALE)
	if not scale is String or not SongKey.SCALES.has(scale):
		warnings.append('there is no scale "%s"' % [scale])
		scale = SongKey.DEFAULT_SCALE
	var root: int = roundi(data["root"]) if Song.is_number(data.get("root")) else 0
	key = SongKey.new(root, scale)


func _read_part(id: String, entry: Dictionary) -> Part:
	var part: Part = Part.new()
	if entry.get("patch") is String:
		part.patch = entry["patch"]
	if Song.is_number(entry.get("steps")):
		part.steps = clampi(roundi(entry["steps"]), 1, steps())
		if part.steps != roundi(entry["steps"]):
			warnings.append("%s: steps should be 1 to %d" % [id, steps()])
	for bad: String in Song.read_params(entry.get("params"), part.params):
		warnings.append("%s: %s is not a number" % [id, bad])
	var listed: Variant = entry.get("notes", [])
	if not listed is Array:
		warnings.append('%s: "notes" is not a list' % id)
		return part
	var dropped: int = 0
	var taken: Dictionary[int, bool] = {}
	for fields: Variant in listed:
		var note: Note = _read_note(fields)
		if note == null:
			dropped += 1
			continue
		# A drum step holds one hit; a synth step one note at each pitch, and
		# no more than a step can start.
		var cell: int = note.step * (Note.MAX_PITCH + 1) + note.pitch
		var on_step: int = 0
		for other: Note in part.notes:
			on_step += 1 if other.step == note.step else 0
		var room: int = 1 if is_drums() else Song.NOTES_PER_STEP
		if taken.has(cell) or on_step >= room:
			dropped += 1
			continue
		taken[cell] = true
		part.notes.insert(part.notes.bsearch_custom(note, _before), note)
	if dropped > 0:
		warnings.append("%s: %d notes did not fit and were left out" % [id, dropped])
	return part


## A note from the fields of the file, clamped into range. Null if it is not
## a note or starts outside the cartridge's bars.
func _read_note(fields: Variant) -> Note:
	var least: int = 2 if is_drums() else 6
	var most: int = least + (4 if is_drums() else 3)
	if not fields is Array or fields.size() < least or fields.size() > most:
		return null
	for field: Variant in fields:
		if not Song.is_number(field):
			return null
	var values: Array[int] = []
	for field: Variant in fields:
		values.append(roundi(field))
	var at_step: int = values[0]
	if at_step < 0 or at_step >= steps():
		return null
	var midi_pitch: int = Note.DRUM_PITCH
	var velocity: int = values[1]
	var length: int = 1
	# Where the chance is, if there is one.
	var rest: int = 2
	if not is_drums():
		var offset: int = clampi(values[3], -MAX_OFFSET, MAX_OFFSET)
		midi_pitch = from_degree(values[1], values[2], offset, key)
		if midi_pitch < 0 or midi_pitch > Note.MAX_PITCH:
			return null
		velocity = values[4]
		length = values[5]
		rest = 6
	var chance: int = values[rest] if values.size() > rest else Note.MAX_CHANCE
	var nudge: int = values[rest + 1] if values.size() > rest + 1 else 0
	var repeat: int = values[rest + 2] if values.size() > rest + 2 else 1
	if is_drums() and values.size() > rest + 3:
		midi_pitch = Note.tuned(values[rest + 3])
	return Note.new(at_step, midi_pitch, velocity, length, chance, nudge, repeat)


static func _before(a: Note, b: Note) -> bool:
	return a.step < b.step or (a.step == b.step and a.pitch < b.pitch)
