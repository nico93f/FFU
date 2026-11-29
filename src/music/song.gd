# gdlint: disable=max-public-methods
# (The song is the model the whole game reads, and now its sections too:
# what can live on its own does, in `Section`, `Track` and `TrackPattern`.)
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
## A song is sections (`Section`) played in the order of its arrangement:
## each with a pattern for every track, its own chords, a length in bars,
## mutes on bars and changes over time. The tracks (`tracks`) have the
## song's sound and show the patterns of the section the song is on
## (`section`): `song.tracks[i].notes` are that section's. A song of one
## loop is one section that goes round, and is written as it always was
## (format 1); a song of sections is written as format 2 (see
## docs/specs/11-song-structure.md, "As built by package A").
##
## This is the model. The audio engine only plays it. Reading is free; the
## running song (`Music.song`) is changed through `Music`, which also tells
## the engine. A song that is not loaded yet can be built or changed directly
## and then handed to `Music.load_song`.

## The format of a song of one loop, and of a song of sections.
const FORMAT: int = 1
const FORMAT_SECTIONS: int = 2
## The most sections a song has, and entries an arrangement has: the
## engine's.
const MOST_SECTIONS: int = 16
const MOST_ENTRIES: int = 128
const STEPS_PER_BEAT: int = 4
const STEPS_PER_BAR: int = 16
## The longest loop a track has: eight bars (four until iteration 15's
## package A), each track its own length (`Track.length`).
const MAX_STEPS: int = 128
## How many bars that is: what an instrument's LENGTH offers.
const MAX_BARS: int = MAX_STEPS / STEPS_PER_BAR
## How many notes a synth track can start on one step.
const NOTES_PER_STEP: int = 6
## The pattern lengths the flat groovebox at the booth offers: one, two and
## four bars. The engine and the file format take any length from 1 to
## `MAX_STEPS`.
const LENGTHS: Array[int] = [16, 32, 64]
## Templates that ship with the game, and songs the player saved.
const TEMPLATE_DIR: String = "res://songs"
const USER_DIR: String = "user://songs"
const EXTENSION: String = "json"

## What the engine says its tracks are, read once. See `layout()`.
static var _layout: Array[Dictionary] = []
static var _strips: PackedStringArray = PackedStringArray()

var name: String = ""
## The name of the kit the drums' sounds came from. Only a label, like a
## track's `patch`: the values are in the tracks' `params`.
var kit: String = ""
## Beats per minute.
var tempo: float = 120.0
## 0 (straight) to 1 (triplet feel).
var swing: float = 0.0
## How many steps long the loop of the section it is on is: its longest
## track (each track loops its own `Track.length` from the top of the loop).
## Setting it sets every track (of that section) to that length, as the
## instruments' `LENGTH` does through `Music.set_length`. For one track,
## `set_track_length`.
var length: int:
	get:
		return _length
	set(steps):
		_length = clampi(steps, 1, MAX_STEPS)
		for track: Track in tracks:
			track.length = _length
var key: SongKey = SongKey.new()
## The chords of the section it is on: one a bar, as degrees of `key`, so
## that a new key moves them with it. What the easy instruments follow on
## SONG. Change it with `Music.set_progression`; a song file without one has
## one bar of chord 1.
var progression: Progression:
	get:
		return sections[section].progression
	set(chords):
		sections[section].progression = chords
## Engine parameters of the whole song by name, where they differ from the
## engine's defaults. Tempo, swing and length are not in here: they are the
## properties above. Change them with `Music.set_param`.
var params: Dictionary[String, float] = {}
## The engine's tracks, in the engine's order: the song's sound, and the
## patterns of the section it is on.
var tracks: Array[Track] = []
## Its sections, at least one, at most `MOST_SECTIONS`, each with a name of
## its own.
var sections: Array[Section] = []
## The sections in the order they play, by index into `sections`: a section
## as often as it likes, at least one entry.
var arrangement: PackedInt32Array = PackedInt32Array([0])
## The section whose patterns `tracks` show: what is being edited. `Music`
## keeps it on the section being heard while the song plays. Setting it
## shows another, and tells nobody: on the running song, `Music` does it.
var section: int = 0:
	set(index):
		section = clampi(index, 0, sections.size() - 1)
		for track_index: int in tracks.size():
			tracks[track_index].pattern = sections[section].patterns[track_index]
		update_length()
## What was put right or left out while reading the song from a file.
var warnings: PackedStringArray = PackedStringArray()

var _length: int = STEPS_PER_BAR


func _init() -> void:
	for entry: Dictionary in layout():
		tracks.append(Track.described(entry))
	var first: Section = Section.new()
	first.patterns.clear()
	for track: Track in tracks:
		first.patterns.append(track.pattern)
	first.fit(tracks.size())
	sections.append(first)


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


## The indices of the drum tracks of a set of tracks (the first, unless
## told), in order: the eight drums every song plays, or the stage's second
## drum machine's.
func drum_tracks(of_set: int = 0) -> Array[int]:
	var found: Array[int] = []
	for index: int in tracks.size():
		if tracks[index].is_drum() and tracks[index].set_index == of_set:
			found.append(index)
	return found


## The indices of the tracks of a set, in order: the first set is every
## song's eight drums, bass, keys and lead.
func set_tracks(of_set: int = 0) -> Array[int]:
	var found: Array[int] = []
	for index: int in tracks.size():
		if tracks[index].set_index == of_set:
			found.append(index)
	return found


## The indices of the tracks that play through one strip of the stage's
## mixer (see `strips()`): a set's eight drums, or one synth track.
func strip_tracks(strip: int) -> Array[int]:
	var found: Array[int] = []
	for index: int in tracks.size():
		if tracks[index].strip == strip:
			found.append(index)
	return found


## The names of the stage mixer's strips, in order (`drums1`, `drums2`,
## `bass1`...), as the engine has them: each is two instruments' worth of
## one kind, and its parameters are `drums1_fader` and the like.
static func strips() -> PackedStringArray:
	if _strips.is_empty():
		_strips = GrooveboxStream.new().describe().get("strips", PackedStringArray())
	return _strips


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


## How many bars the loop of the section it is on is, rounded up.
func bars() -> int:
	return ceili(length / float(STEPS_PER_BAR))


# --- sections ---


## The section it is on.
func current() -> Section:
	return sections[section]


## Whether it is a song of one loop: one section, plain (`Section.is_plain`),
## played once and round. It is written as format 1, and played as a loop.
func is_plain() -> bool:
	return sections.size() == 1 and arrangement == PackedInt32Array([0]) and sections[0].is_plain()


## A new section, empty or a copy of section `copy_of`, at the end of
## `sections` and not yet in the arrangement: for building a song in code.
## (On the running song, `Music.add_section`.) Its name is made its own
## (`unique_name`). Returns its index, or -1 if there are `MOST_SECTIONS`.
func add_section(wanted: String, bar_count: int = 0, copy_of: int = -1) -> int:
	if sections.size() >= MOST_SECTIONS:
		return -1
	var made: Section
	if copy_of >= 0 and copy_of < sections.size():
		made = sections[copy_of].copy()
	else:
		made = Section.new(tracks, STEPS_PER_BAR)
	made.name = unique_name(wanted)
	made.bars = clampi(bar_count, 0, Section.MOST_BARS)
	made.trim()
	sections.append(made)
	return sections.size() - 1


## Takes a section away, and its entries in the arrangement; the others'
## indices close up. The last one cannot go. Returns whether it went.
func remove_section(index: int) -> bool:
	if sections.size() <= 1 or index < 0 or index >= sections.size():
		return false
	var showing: int = section
	sections.remove_at(index)
	var kept: PackedInt32Array = PackedInt32Array()
	for entry: int in arrangement:
		if entry != index:
			kept.append(entry - 1 if entry > index else entry)
	arrangement = kept if not kept.is_empty() else PackedInt32Array([0])
	section = showing - 1 if showing > index else mini(showing, sections.size() - 1)
	return true


## `wanted` (in capitals), or with a number after it if another section
## than `except` is called that already: "DROP 2".
func unique_name(wanted: String, except: int = -1) -> String:
	var base: String = wanted.strip_edges().to_upper()
	if base.is_empty():
		base = "SECTION"
	var made: String = base
	var number: int = 1
	while index_of_section(made, except) >= 0:
		number += 1
		made = "%s %d" % [base, number]
	return made


## The index of the section called `called`, or -1 (other than `except`).
func index_of_section(called: String, except: int = -1) -> int:
	for index: int in sections.size():
		if index != except and sections[index].name == called:
			return index
	return -1


## Where an entry of the arrangement starts, in steps from the song's top
## (the song's length, for one past the last).
func entry_start(entry: int) -> int:
	var at: int = 0
	for index: int in mini(entry, arrangement.size()):
		at += sections[arrangement[index]].steps()
	return at


## How long the song is, in steps, played once from its top to its end.
func total_steps() -> int:
	return entry_start(arrangement.size())


## How long the song is, in bars (a fraction if it ends inside one), and in
## seconds at its tempo.
func total_bars() -> float:
	return total_steps() / float(STEPS_PER_BAR)


func seconds() -> float:
	return total_steps() * 60.0 / tempo / STEPS_PER_BEAT


## Where `place` steps from the song's top falls: (entry, section, steps
## into the entry), or (-1, -1, -1) at or past the end.
func locate(place: int) -> Vector3i:
	var at: int = 0
	for entry: int in arrangement.size():
		var steps: int = sections[arrangement[entry]].steps()
		if place >= at and place < at + steps:
			return Vector3i(entry, arrangement[entry], place - at)
		at += steps
	return Vector3i(-1, -1, -1)


## The first entry that plays section `index`, or -1.
func entry_of(index: int) -> int:
	for entry: int in arrangement.size():
		if arrangement[entry] == index:
			return entry
	return -1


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


## An independent copy, on the same section.
func copy() -> Song:
	var twin: Song = Song.from_json(to_json())
	twin.section = section
	return twin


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
	if not is_number(data.get("format")):
		return false
	var format: int = int(data["format"])
	if format != FORMAT and format != FORMAT_SECTIONS:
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
	if format == FORMAT and data.has("progression"):
		_read_progression(data["progression"], "")
	_read_params(data.get("params"), params, "params")
	var structured: bool = format == FORMAT_SECTIONS
	for pair: Array in _listed_tracks(data.get("tracks", []), ""):
		var track: Track = pair[0]
		var entry: Dictionary = pair[1]
		_read_sound(track, entry)
		if not structured:
			_read_pattern(track, entry)
		elif entry.has("notes") or entry.has("part") or entry.has("length"):
			warnings.append("%s: the notes of a song of sections are in its sections" % track.id)
	if structured:
		_read_sections(data)
	return true


## The song as the text of a song file: of format 1 for a song of one loop
## (`is_plain`), of format 2 for a song of sections. Notes that start past
## the end of their track's pattern are left out: the file format has no
## place for them. A track shorter than the song (or the section) says how
## long it is.
func to_json() -> String:
	if not is_plain():
		return _sections_json()
	var shown: int = section
	section = 0
	var text: String = _loop_json()
	section = shown
	return text


func _loop_json() -> String:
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


## A song of sections as the text of a song file of format 2.
func _sections_json() -> String:
	var sound_texts: PackedStringArray = PackedStringArray()
	for item: Track in tracks:
		if item.patch.is_empty() and item.params.is_empty():
			continue
		var fields: PackedStringArray = PackedStringArray(["    {"])
		fields.append('      "id": %s,' % JSON.stringify(String(item.id)))
		if not item.patch.is_empty():
			fields.append('      "patch": %s,' % JSON.stringify(item.patch))
		fields.append('      "params": %s' % params_text(item.params, "      "))
		fields.append("    }")
		sound_texts.append("\n".join(fields))
	var shown: int = section
	var section_texts: PackedStringArray = PackedStringArray()
	for index: int in sections.size():
		section = index
		section_texts.append(_section_json(sections[index]))
	section = shown
	var names: PackedStringArray = PackedStringArray()
	for entry: int in arrangement:
		names.append(JSON.stringify(sections[entry].name))
	var lines: PackedStringArray = PackedStringArray(["{"])
	lines.append('  "format": %d,' % FORMAT_SECTIONS)
	lines.append('  "name": %s,' % JSON.stringify(name))
	if not kit.is_empty():
		lines.append('  "kit": %s,' % JSON.stringify(kit))
	lines.append('  "tempo": %s,' % number_text(tempo))
	lines.append('  "swing": %s,' % number_text(swing))
	lines.append('  "key": {"root": %d, "scale": %s},' % [key.root, JSON.stringify(key.scale)])
	lines.append('  "params": %s,' % params_text(params, ""))
	lines.append('  "tracks": [')
	lines.append(",\n".join(sound_texts))
	lines.append("  ],")
	lines.append('  "sections": [')
	lines.append(",\n".join(section_texts))
	lines.append("  ],")
	lines.append('  "arrangement": [%s]' % ", ".join(names))
	lines.append("}")
	return "\n".join(lines) + "\n"


## One section, which the song is on, as written in a song of sections.
func _section_json(here: Section) -> String:
	var fields: PackedStringArray = PackedStringArray(["    {"])
	fields.append('      "name": %s,' % JSON.stringify(here.name))
	if here.bars > 0:
		fields.append('      "bars": %d,' % here.bars)
	fields.append('      "length": %d,' % length)
	if not progression.is_plain():
		fields.append('      "progression": %s,' % JSON.stringify(progression.to_array()))
	var track_texts: PackedStringArray = PackedStringArray()
	for item: Track in tracks:
		var own_length: bool = item.length != length
		if item.is_empty() and item.chord_part == null and not own_length:
			continue
		var note_texts: PackedStringArray = PackedStringArray()
		for note: Note in item.notes:
			if note.step < item.length:
				note_texts.append(JSON.stringify(note.to_array()).replace(",", ", "))
		var parts: PackedStringArray = PackedStringArray(
			['"id": %s' % JSON.stringify(String(item.id))]
		)
		if own_length:
			parts.append('"length": %d' % item.length)
		if item.chord_part != null:
			parts.append('"part": %s' % JSON.stringify(item.chord_part.to_data()))
		parts.append('"notes": [%s]' % ", ".join(note_texts))
		track_texts.append("        {%s}" % ", ".join(parts))
	var mute_texts: PackedStringArray = PackedStringArray()
	for index: int in tracks.size():
		var bars_muted: PackedInt32Array = here.muted_bars(index)
		if not bars_muted.is_empty():
			var listed: Array = Array(bars_muted)
			mute_texts.append(
				(
					"%s: %s"
					% [
						JSON.stringify(String(tracks[index].id)),
						JSON.stringify(listed).replace(",", ", ")
					]
				)
			)
	var change_texts: PackedStringArray = PackedStringArray()
	for change: Section.Change in here.changes:
		change_texts.append("        " + _change_json(change))
	var tail: PackedStringArray = PackedStringArray()
	tail.append(
		(
			'      "tracks": [\n%s\n      ]' % ",\n".join(track_texts)
			if not track_texts.is_empty()
			else '      "tracks": []'
		)
	)
	if not mute_texts.is_empty():
		tail.append('      "mutes": {%s}' % ", ".join(mute_texts))
	var ids: Array[StringName] = []
	ids.assign(tracks.map(func(item: Track) -> StringName: return item.id))
	tail.append_array(SectionRules.text(here, ids))
	if not change_texts.is_empty():
		tail.append('      "changes": [\n%s\n      ]' % ",\n".join(change_texts))
	fields.append(",\n".join(tail))
	fields.append("    }")
	return "\n".join(fields)


func _change_json(change: Section.Change) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if change.track >= 0:
		parts.append('"track": %s' % JSON.stringify(String(tracks[change.track].id)))
	parts.append('"param": %s' % JSON.stringify(change.param))
	if change.is_sweep():
		parts.append('"from": %s' % number_text(change.from))
		parts.append('"to": %s' % number_text(change.to))
		parts.append('"bar": %s' % number_text(change.bar))
		parts.append('"bars": %s' % number_text(change.bars))
	else:
		parts.append('"value": %s' % number_text(change.to))
		parts.append('"bar": %s' % number_text(change.bar))
	return "{%s}" % ", ".join(parts)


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


## The entries of a list of tracks, each with the track it is about:
## [track, entry] pairs. What is wrong with the list is warned about.
func _listed_tracks(listed: Variant, where: String) -> Array[Array]:
	var found: Array[Array] = []
	if not listed is Array:
		warnings.append('%s"tracks" is not a list' % where)
		return found
	var seen: Array[int] = []
	for entry: Variant in listed:
		var id: Variant = entry.get("id") if entry is Dictionary else null
		var index: int = track_index(id) if id is String else -1
		if index < 0:
			warnings.append('%sthere is no track "%s"' % [where, id])
		elif index in seen:
			warnings.append('%strack "%s" is listed twice' % [where, id])
		else:
			seen.append(index)
			found.append([tracks[index], entry])
	return found


func _read_progression(value: Variant, where: String) -> void:
	var read: Progression = Progression.read(value)
	if read == null:
		warnings.append('%s"progression" is not one to four degrees from 0 to 6' % where)
	else:
		progression = read


## A track's sound: its patch label and parameters.
func _read_sound(into: Track, entry: Dictionary) -> void:
	if entry.get("patch") is String:
		into.patch = entry["patch"]
	_read_params(entry.get("params"), into.params, String(into.id))


## A track's pattern in the section it is on: its chord part, length and
## notes.
func _read_pattern(into: Track, entry: Dictionary) -> void:
	if entry.has("part"):
		_read_part(into, entry["part"])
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


## The sections of a song of format 2, and its arrangement.
func _read_sections(data: Dictionary) -> void:
	var listed: Variant = data.get("sections")
	if not listed is Array or (listed as Array).is_empty():
		warnings.append('a song of sections has no "sections": it is one empty loop')
		return
	var items: Array = listed
	if items.size() > MOST_SECTIONS:
		warnings.append("a song has at most %d sections: the rest were left out" % MOST_SECTIONS)
		items = items.slice(0, MOST_SECTIONS)
	for index: int in items.size():
		if index > 0:
			sections.append(Section.new(tracks))
		section = index
		_read_section(items[index], index)
	_read_arrangement(data.get("arrangement"))
	section = arrangement[0]


func _read_section(item: Variant, index: int) -> void:
	var here: Section = sections[index]
	if not item is Dictionary:
		warnings.append("section %d is not an object" % (index + 1))
		here.name = unique_name("SECTION %d" % (index + 1), index)
		return
	var data: Dictionary = item
	var called: String = str(data["name"]) if data.get("name") is String else ""
	if called.is_empty():
		called = "SECTION %d" % (index + 1)
	here.name = unique_name(called, index)
	if here.name != called.strip_edges().to_upper():
		warnings.append(
			'section "%s" is called "%s": a name is a section\'s own' % [called, here.name]
		)
	var where: String = "%s: " % here.name
	var bars_read: int = roundi(_read_number(data, "bars", 0, here.name))
	here.bars = clampi(bars_read, 0, Section.MOST_BARS)
	if here.bars != bars_read:
		warnings.append("%sa length of %d bars is out of range" % [where, bars_read])
	var steps: int = roundi(_read_number(data, "length", STEPS_PER_BAR, here.name))
	length = clampi(steps, 1, MAX_STEPS)
	if length != steps:
		warnings.append("%sa length of %d is out of range" % [where, steps])
	if data.has("progression"):
		_read_progression(data["progression"], where)
	for pair: Array in _listed_tracks(data.get("tracks", []), where):
		var entry: Dictionary = pair[1]
		if entry.has("patch") or entry.has("params"):
			warnings.append("%s%s: a section's tracks have the song's sound" % [where, pair[0].id])
		_read_pattern(pair[0], entry)
	_read_mutes(here, data.get("mutes"), where)
	var index_of: Callable = func(id: String) -> int: return track_index(StringName(id))
	warnings.append_array(SectionRules.read(here, data, index_of, where))
	_read_changes(here, data.get("changes"), where)


func _read_mutes(here: Section, value: Variant, where: String) -> void:
	if value == null:
		return
	if not value is Dictionary:
		warnings.append('%s"mutes" is not an object' % where)
		return
	var span: int = ceili(here.length_in_bars())
	for id: Variant in value:
		var index: int = track_index(str(id))
		var listed: Variant = value[id]
		if index < 0 or not listed is Array:
			warnings.append('%smutes: "%s" is not a track with a list of bars' % [where, id])
			continue
		for bar: Variant in listed:
			if (
				not is_number(bar)
				or roundi(bar) < 0
				or roundi(bar) >= mini(span, Section.MOST_BARS)
			):
				warnings.append("%smutes: %s has no bar %s" % [where, id, bar])
				continue
			here.set_muted(index, roundi(bar), true)


func _read_changes(here: Section, value: Variant, where: String) -> void:
	if value == null:
		return
	if not value is Array:
		warnings.append('%s"changes" is not a list' % where)
		return
	for item: Variant in value:
		if here.changes.size() >= Section.MOST_CHANGES:
			warnings.append(
				"%sat most %d changes: the rest were left out" % [where, Section.MOST_CHANGES]
			)
			return
		var change: Section.Change = _read_change(item, where, here.length_in_bars())
		if change != null:
			here.changes.append(change)


## One change over time, or null (with a warning) if it is not one. Its
## values are as written: `Music` clamps them to the parameter's range.
func _read_change(item: Variant, where: String, span: float) -> Section.Change:
	if not item is Dictionary or not (item as Dictionary).get("param") is String:
		warnings.append('%sa change needs a "param"' % where)
		return null
	var data: Dictionary = item
	var change: Section.Change = Section.Change.new()
	change.param = data["param"]
	if data.has("track"):
		change.track = track_index(str(data["track"])) if data["track"] is String else -1
		if change.track < 0:
			warnings.append('%s%s: there is no track "%s"' % [where, change.param, data["track"]])
			return null
	elif change.param in Section.FIXED:
		warnings.append("%s%s cannot change over time" % [where, change.param])
		return null
	change.bar = _read_number(data, "bar", 0.0, where + change.param)
	if change.bar < 0.0 or change.bar >= span:
		warnings.append("%s%s: bar %s is outside the section" % [where, change.param, change.bar])
		return null
	var has: Callable = func(field: String) -> bool: return is_number(data.get(field))
	if has.call("value") and not has.call("from"):
		change.to = data["value"]
		change.from = change.to
	elif has.call("from") and has.call("to") and has.call("bars") and float(data["bars"]) > 0.0:
		change.from = data["from"]
		change.to = data["to"]
		change.bars = data["bars"]
	else:
		warnings.append(
			(
				'%s%s: a change has a "value", or sweeps "from" "to" over "bars"'
				% [where, change.param]
			)
		)
		return null
	return change


func _read_arrangement(value: Variant) -> void:
	arrangement = PackedInt32Array()
	if value == null:
		for index: int in sections.size():
			arrangement.append(index)
		return
	if not value is Array:
		warnings.append('"arrangement" is not a list: each section plays once')
		_read_arrangement(null)
		return
	for entry: Variant in value:
		var index: int = -1
		if entry is String:
			index = index_of_section(str(entry).strip_edges().to_upper())
		elif is_number(entry):
			index = roundi(entry)
		if index < 0 or index >= sections.size():
			warnings.append('arrangement: there is no section "%s"' % [entry])
		elif arrangement.size() >= MOST_ENTRIES:
			warnings.append("an arrangement has at most %d entries" % MOST_ENTRIES)
			break
		else:
			arrangement.append(index)
	if arrangement.is_empty():
		arrangement.append(0)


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
