class_name Song
extends RefCounted
## The song as data: tempo, swing, length, key, the engine parameters it sets,
## and a track of notes for every track the engine has. It reads and writes
## the JSON song format that the offline renderer also reads (see
## docs/specs/02-notes-and-lofi.md, docs/specs/03-gear-in-the-world.md for
## what iteration 3 added, and docs/specs/05-cartridges.md for a track's own
## length).
##
## Which tracks there are, what they are called and their colours come from
## the engine's own description (`layout()`), not from a list here: a track
## added to the engine is a track in every song.
##
## This is the model. The audio engine only plays it. Reading is free; the
## running song (`Music.song`) is changed through `Music`, which also tells
## the engine. A song that is not loaded yet can be built or changed directly
## and then handed to `Music.load_song`.

const FORMAT: int = 1
const STEPS_PER_BEAT: int = 4
const STEPS_PER_BAR: int = 16
const MAX_STEPS: int = 64
## How many notes a synth track can start on one step.
const NOTES_PER_STEP: int = 6
## The pattern lengths the game offers: one, two and four bars. The engine and
## the file format take any length from 1 to `MAX_STEPS`.
const LENGTHS: Array[int] = [16, 32, 64]
## Templates that ship with the game, and songs the player saved.
const TEMPLATE_DIR: String = "res://songs"
const USER_DIR: String = "user://songs"
const EXTENSION: String = "json"

## What the engine says its tracks are, read once. See `layout()`.
static var _layout: Array[Dictionary] = []

var name: String = ""
## The name of the kit the drums' sounds came from. Only a label, like a
## track's `patch`: the values are in the tracks' `params`.
var kit: String = ""
## Beats per minute.
var tempo: float = 120.0
## 0 (straight) to 1 (triplet feel).
var swing: float = 0.0
## How many steps long the song is: its longest track (each track loops its
## own `Track.length` from the top of the song). Setting it sets every track
## to that length, as the instruments' `LENGTH` does through
## `Music.set_length`. For one track, `set_track_length`.
var length: int:
	get:
		return _length
	set(steps):
		_length = clampi(steps, 1, MAX_STEPS)
		for track: Track in tracks:
			track.length = _length
var key: SongKey = SongKey.new()
## The song's chords: one a bar, as degrees of `key`, so that a new key
## moves them with it. What the easy instruments follow on SONG. Change it
## with `Music.set_progression`; a song file without one has one bar of
## chord 1.
var progression: Progression = Progression.new()
## Engine parameters of the whole song by name, where they differ from the
## engine's defaults. Tempo, swing and length are not in here: they are the
## properties above. Change them with `Music.set_param`.
var params: Dictionary[String, float] = {}
## The engine's tracks, in the engine's order.
var tracks: Array[Track] = []
## What was put right or left out while reading the song from a file.
var warnings: PackedStringArray = PackedStringArray()

var _length: int = STEPS_PER_BAR


func _init() -> void:
	for entry: Dictionary in layout():
		tracks.append(Track.described(entry))


## The engine's tracks, in the engine's order: one dictionary each with `id`,
## `label`, `kind`, `color`, `home_pitch` and `chokes`, as
## `GrooveboxStream.describe()` lists them. A song has exactly these tracks.
static func layout() -> Array[Dictionary]:
	if _layout.is_empty():
		# Describing needs no sound: this stream is never played.
		var described: Array = GrooveboxStream.new().describe()["tracks"]
		for entry: Dictionary in described:
			_layout.append(entry)
	return _layout


# --- reading ---


## The indices of the drum tracks, in order.
func drum_tracks() -> Array[int]:
	var found: Array[int] = []
	for index: int in tracks.size():
		if tracks[index].is_drum():
			found.append(index)
	return found


## The index of a track by its id, or -1.
func track_index(id: StringName) -> int:
	for index: int in tracks.size():
		if tracks[index].id == id:
			return index
	return -1


## A track by its id, or null.
func track(id: StringName) -> Track:
	var index: int = track_index(id)
	return tracks[index] if index >= 0 else null


## How many bars the song is, rounded up.
func bars() -> int:
	return ceili(length / float(STEPS_PER_BAR))


## Make one track `steps` long (1 to `MAX_STEPS`); the song is then as long
## as its longest track. For a song that is not playing: the running song's
## tracks change length through `Music.set_track_length`.
func set_track_length(index: int, steps: int) -> void:
	tracks[index].length = clampi(steps, 1, MAX_STEPS)
	update_length()


## The song is as long as its longest track: call this after giving a track
## a length of its own some other way (`Track.take`).
func update_length() -> void:
	var longest: int = 1
	for track: Track in tracks:
		longest = maxi(longest, track.length)
	_length = longest


## An independent copy.
func copy() -> Song:
	return Song.from_json(to_json())


# --- files ---


## Reads a song file. Returns null if it cannot be opened or is not a song.
## Anything smaller that is wrong with it is put right and listed in
## `warnings`.
static func load_file(path: String) -> Song:
	if not FileAccess.file_exists(path):
		return null
	return from_json(FileAccess.get_file_as_string(path))


## Writes the song as a song file, creating the folder if needed.
func save_file(path: String) -> Error:
	return write_text(path, to_json())


## The song files in a folder, as full paths in alphabetical order.
static func list_files(dir: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return found
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == EXTENSION:
			found.append(dir.path_join(file))
	found.sort()
	return found


## A file name for a song or patch name: "Lo-fi starter" gives "lo-fi-starter".
static func file_name(title: String) -> String:
	var slug: String = ""
	for character: String in title.to_lower():
		var code: int = character.unicode_at(0)
		var plain: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if plain:
			slug += character
		elif not slug.is_empty() and not slug.ends_with("-"):
			slug += "-"
	slug = slug.trim_suffix("-")
	return "untitled" if slug.is_empty() else slug


## Reads the text of a song file. Returns null if it is not a song.
static func from_json(text: String) -> Song:
	var song: Song = Song.new()
	return song if song.read_json(text) else null


## Fills this song from the text of a song file, on top of what it holds.
## Returns false, and changes nothing, if the text is not a song. Use
## `from_json` to get a new one.
func read_json(text: String) -> bool:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	if not is_number(data.get("format")) or int(data["format"]) != FORMAT:
		return false

	if data.get("name") is String:
		name = data["name"]
	if data.get("kit") is String:
		kit = data["kit"]
	tempo = _read_number(data, "tempo", tempo, "song")
	swing = _read_number(data, "swing", swing, "song")
	var length_read: int = roundi(_read_number(data, "length", length, "song"))
	length = clampi(length_read, 1, MAX_STEPS)
	if length != length_read:
		warnings.append("song: a length of %d is out of range" % length_read)
	_read_key(data.get("key"))
	if data.has("progression"):
		var read: Progression = Progression.read(data["progression"])
		if read == null:
			warnings.append('"progression" is not one to four degrees from 0 to 6')
		else:
			progression = read
	_read_params(data.get("params"), params, "params")
	var listed: Variant = data.get("tracks", [])
	if not listed is Array:
		warnings.append('"tracks" is not a list')
		return true
	var seen: Array[int] = []
	for entry: Variant in listed:
		var id: Variant = entry.get("id") if entry is Dictionary else null
		var index: int = track_index(id) if id is String else -1
		if index < 0:
			warnings.append('there is no track "%s"' % [id])
		elif index in seen:
			warnings.append('track "%s" is listed twice' % [id])
		else:
			seen.append(index)
			_read_track(tracks[index], entry)
	return true


## The song as the text of a song file. Notes that start past the end of
## their track's pattern are left out: the file format has no place for them.
## A track shorter than the song says how long it is.
func to_json() -> String:
	var track_texts: PackedStringArray = PackedStringArray()
	for item: Track in tracks:
		var own_length: bool = item.length != length
		var plain: bool = item.chord_part == null
		var bare: bool = item.patch.is_empty() and item.params.is_empty() and item.is_empty()
		if bare and not own_length and plain:
			continue
		var note_texts: PackedStringArray = PackedStringArray()
		for note: Note in item.notes:
			if note.step < item.length:
				note_texts.append(JSON.stringify(note.to_array()).replace(",", ", "))
		var fields: PackedStringArray = PackedStringArray(["    {"])
		fields.append('      "id": %s,' % JSON.stringify(String(item.id)))
		if own_length:
			fields.append('      "length": %d,' % item.length)
		if not item.patch.is_empty():
			fields.append('      "patch": %s,' % JSON.stringify(item.patch))
		fields.append('      "params": %s,' % params_text(item.params, "      "))
		if not plain:
			fields.append('      "part": %s,' % JSON.stringify(item.chord_part.to_data()))
		fields.append('      "notes": [%s]' % ", ".join(note_texts))
		fields.append("    }")
		track_texts.append("\n".join(fields))
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "format": %d,' % FORMAT)
	lines.append('  "name": %s,' % JSON.stringify(name))
	if not kit.is_empty():
		lines.append('  "kit": %s,' % JSON.stringify(kit))
	lines.append('  "tempo": %s,' % number_text(tempo))
	lines.append('  "swing": %s,' % number_text(swing))
	lines.append('  "length": %d,' % length)
	lines.append('  "key": {"root": %d, "scale": %s},' % [key.root, JSON.stringify(key.scale)])
	if not progression.is_plain():
		lines.append('  "progression": %s,' % JSON.stringify(progression.to_array()))
	lines.append('  "params": %s,' % params_text(params, ""))
	lines.append('  "tracks": [')
	lines.append(",\n".join(track_texts))
	lines.append("  ]")
	lines.append("}")
	return "\n".join(lines) + "\n"


# --- shared with Patch ---


static func is_number(value: Variant) -> bool:
	return value is float or value is int


## A number as JSON, without a pointless ".0".
static func number_text(value: float) -> String:
	if is_finite(value) and value == roundf(value) and absf(value) < 1e15:
		return "%d" % value
	return JSON.stringify(value)


## A set of parameters as a JSON object. With an `indent` it is written one
## parameter to a line, each indented two spaces further than that.
static func params_text(values: Dictionary[String, float], indent: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for param: String in values:
		parts.append("%s: %s" % [JSON.stringify(param), number_text(values[param])])
	if parts.is_empty():
		return "{}"
	if indent.is_empty():
		return "{%s}" % ", ".join(parts)
	var inner: String = "\n" + indent + "  "
	return "{%s%s\n%s}" % [inner, ("," + inner).join(parts), indent]


## A value read back from the engine, without the noise of its 32-bit
## floats: 0.30000001192 becomes 0.3.
static func tidy(value: float) -> float:
	if value == 0.0 or not is_finite(value):
		return value
	var decimals: int = clampi(6 - ceili(log(absf(value)) / log(10.0)), 0, 12)
	return float(String.num(value, decimals))


static func write_text(path: String, text: String) -> Error:
	var made: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if made != OK:
		return made
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	return OK


## Copies the numbers of a JSON object of parameters into `into`. Returns the
## names of entries that were not numbers.
static func read_params(source: Variant, into: Dictionary[String, float]) -> PackedStringArray:
	var bad: PackedStringArray = PackedStringArray()
	if source == null:
		return bad
	if not source is Dictionary:
		bad.append("(not an object)")
		return bad
	var values: Dictionary = source
	for param: Variant in values:
		if is_number(values[param]):
			into[str(param)] = float(values[param])
		else:
			bad.append(str(param))
	return bad


# --- reading a file, piece by piece ---


func _read_number(data: Dictionary, field: String, fallback: float, where: String) -> float:
	if not data.has(field):
		return fallback
	if not is_number(data[field]):
		warnings.append('%s: "%s" is not a number' % [where, field])
		return fallback
	return data[field]


func _read_key(source: Variant) -> void:
	if source == null:
		return
	if not source is Dictionary:
		warnings.append('"key" is not an object')
		return
	var data: Dictionary = source
	var scale: Variant = data.get("scale", SongKey.DEFAULT_SCALE)
	if not scale is String or not SongKey.SCALES.has(scale):
		warnings.append('there is no scale "%s"' % [scale])
		scale = SongKey.DEFAULT_SCALE
	key = SongKey.new(roundi(_read_number(data, "root", 0.0, "key")), scale)


func _read_params(source: Variant, into: Dictionary[String, float], where: String) -> void:
	for param: String in read_params(source, into):
		warnings.append("%s: %s is not a number" % [where, param])


func _read_track(into: Track, entry: Dictionary) -> void:
	if entry.get("patch") is String:
		into.patch = entry["patch"]
	if entry.has("part"):
		_read_part(into, entry["part"])
	_read_params(entry.get("params"), into.params, String(into.id))
	if entry.has("length"):
		var own: int = roundi(_read_number(entry, "length", into.length, String(into.id)))
		into.length = clampi(own, 1, MAX_STEPS)
		if into.length != own:
			warnings.append("%s: a length of %d is out of range" % [into.id, own])
		update_length()
	var listed: Variant = entry.get("notes", [])
	if not listed is Array:
		warnings.append('%s: "notes" is not a list' % into.id)
		return
	var dropped: int = 0
	var clamped: int = 0
	for fields: Variant in listed:
		var note: Note = _read_note(fields, into.length)
		var fits: bool = note != null and not into.has_note(note.step, note.pitch)
		if not fits or into.put(note) == null:
			dropped += 1
		elif not _as_written(note, fields, into.is_drum()):
			clamped += 1
	if dropped > 0:
		warnings.append("%s: %d notes did not fit and were left out" % [into.id, dropped])
	if clamped > 0:
		warnings.append("%s: %d notes were out of range and were put right" % [into.id, clamped])


## A track's chord part, from its entry's `"part"`.
func _read_part(into: Track, data: Variant) -> void:
	if into.is_drum():
		warnings.append("%s: a drum track has no chord part" % into.id)
		return
	var said: PackedStringArray = PackedStringArray()
	into.chord_part = ChordPart.from_data(data, said)
	if into.chord_part == null:
		warnings.append('%s: "part" is not a chord part' % into.id)
	for message: String in said:
		warnings.append("%s: %s" % [into.id, message])


## Whether a note read from `fields` kept the values the file gave it. A drum
## ignores pitch and length, so those are not looked at.
func _as_written(note: Note, fields: Array, drum: bool) -> bool:
	var kept: bool = note.velocity == roundi(fields[2])
	if fields.size() > 4:
		kept = kept and note.chance == roundi(fields[4])
	if fields.size() > 5:
		kept = kept and note.nudge == roundi(fields[5])
	if fields.size() > 6:
		kept = kept and note.repeat == roundi(fields[6])
	if not drum:
		kept = kept and note.pitch == roundi(fields[1]) and note.length == roundi(fields[3])
	return kept


## A note from its `[step, pitch, velocity, length]` form, which may go on
## with a chance, a nudge and a repeat count, clamped into range. Null if it
## is not that, or starts outside its track's pattern, `steps` long.
func _read_note(fields: Variant, steps: int) -> Note:
	if not fields is Array or fields.size() < 4 or fields.size() > 7:
		return null
	for field: Variant in fields:
		if not is_number(field):
			return null
	var step: int = roundi(fields[0])
	if step < 0 or step >= steps:
		return null
	var chance: int = roundi(fields[4]) if fields.size() > 4 else Note.MAX_CHANCE
	var nudge: int = roundi(fields[5]) if fields.size() > 5 else 0
	var repeat: int = roundi(fields[6]) if fields.size() > 6 else 1
	return Note.new(
		step, roundi(fields[1]), roundi(fields[2]), roundi(fields[3]), chance, nudge, repeat
	)
