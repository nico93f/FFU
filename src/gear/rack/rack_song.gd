class_name RackSong
extends RefCounted
## The song a rack holds (iteration 5, package F): which cartridge stands in
## which slot, where a part stops, and how long each section is. A row is
## one of the party's instruments (the drum machine, then the bass, keys and
## lead keyboards: `ROWS`), a column one section of the song, in the order
## they play.
##
## What a row plays in a section is what is written there (`written`): the
## cartridge in its slot; or, if the slot is empty, whatever the row played
## in the section before, carried on; or silence, if the slot's stop is set,
## or if nothing came before it. Carrying on never wraps round from the last
## section to the first: at the top of the song a row with nothing in its
## first slot is silent.
##
## The song is as long as its last section with anything in it (a cartridge
## or a stop: `last_filled`); after it the rack goes back to the first.
##
## It is kept in a file of its own (`to_text`, `read`), so that the rack
## comes back as it was left, and it can be written out as a song of
## sections for `tools/render.sh` (`sections_text`).

## The rows, bottom to top: the instrument each is, as a kind of cartridge.
const ROWS: Array[StringName] = [Cartridge.DRUMS, Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]
const COLUMNS: int = 8
## The lengths a section can be, in bars, and what it is to begin with.
const LENGTHS: Array[int] = [1, 2, 4, 8, 16]
const FIRST_LENGTH: int = 8
const FORMAT: int = 1

## The slot of each row in each column: `slots[row][column]`.
var slots: Array[Array] = []
## Whether a row's part stops in a column: `stops[row][column]`.
var stops: Array[PackedByteArray] = []
## How many bars each section is.
var bars: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	for row: int in ROWS.size():
		var line: Array[RackSlot] = []
		line.resize(COLUMNS)
		slots.append(line)
		var stopped: PackedByteArray = PackedByteArray()
		stopped.resize(COLUMNS)
		stops.append(stopped)
	bars.resize(COLUMNS)
	bars.fill(FIRST_LENGTH)


## The cartridge standing in a slot, or null.
func thing(row: int, column: int) -> CartridgeThing:
	var slot: RackSlot = slots[row][column]
	return slot.docked if slot != null else null


func is_stopped(row: int, column: int) -> bool:
	return stops[row][column] == 1


func set_stop(row: int, column: int, on: bool) -> void:
	stops[row][column] = 1 if on else 0


## What a row plays in a section, as the rack has it written: the cartridge
## that is in its slot or that carries on into it, or null for silence.
func written(row: int, column: int) -> CartridgeThing:
	var from: int = source_column(row, column)
	return thing(row, from) if from >= 0 else null


## Where what a row plays in a section comes from: the column of the
## cartridge that plays there (its own, or the one that carries on into it),
## or -1 for silence (a stop, or nothing before it).
func source_column(row: int, column: int) -> int:
	for at: int in range(clampi(column, 0, COLUMNS - 1), -1, -1):
		if thing(row, at) != null:
			return at
		if is_stopped(row, at):
			return -1
	return -1


## The last section with anything in it, or -1 for an empty rack.
func last_filled() -> int:
	for column: int in range(COLUMNS - 1, -1, -1):
		for row: int in ROWS.size():
			if thing(row, column) != null or is_stopped(row, column):
				return column
	return -1


## The section that plays after this one: the next, or after the last that
## has anything in it, the first.
func next_after(column: int) -> int:
	return column + 1 if column + 1 <= last_filled() else 0


## Whether there is a cartridge in it anywhere.
func has_cartridges() -> bool:
	for row: int in ROWS.size():
		for column: int in COLUMNS:
			if thing(row, column) != null:
				return true
	return false


## The row a cartridge goes in, or -1 (an empty one goes in none).
static func row_of(cartridge: Cartridge) -> int:
	return ROWS.find(cartridge.kind) if cartridge != null else -1


## The tracks of the party's song a row plays: the eight drums, or one synth
## track.
static func tracks_of(row: int, song: Song) -> Array[int]:
	if ROWS[row] == Cartridge.DRUMS:
		return song.drum_tracks()
	return [song.track_index(ROWS[row])]


# --- the file ---


## The arrangement as the text of its file: each section's length, and for
## each slot the file of the cartridge in it, or a stop.
func to_text() -> String:
	var columns: Array = []
	for column: int in COLUMNS:
		var parts: Dictionary = {}
		for row: int in ROWS.size():
			var docked: CartridgeThing = thing(row, column)
			if docked != null and docked.cartridge != null:
				parts[String(ROWS[row])] = docked.cartridge.path
			elif is_stopped(row, column):
				parts[String(ROWS[row])] = "stop"
		columns.append({"bars": bars[column], "slots": parts})
	return JSON.stringify({"format": FORMAT, "sections": columns}, "  ") + "\n"


## Read an arrangement written by `to_text`: the lengths and stops are set
## here; for each cartridge, `place(row, column, path)` is called to find it
## and put it in. False if the text is not one.
func read(text: String, place: Callable) -> bool:
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary or not (data as Dictionary).get("sections") is Array:
		return false
	var columns: Array = data["sections"]
	for column: int in mini(columns.size(), COLUMNS):
		var entry: Variant = columns[column]
		if not entry is Dictionary:
			continue
		var length: int = int((entry as Dictionary).get("bars", FIRST_LENGTH))
		bars[column] = length if length in LENGTHS else FIRST_LENGTH
		var parts: Variant = (entry as Dictionary).get("slots", {})
		if not parts is Dictionary:
			continue
		for row: int in ROWS.size():
			var what: Variant = (parts as Dictionary).get(String(ROWS[row]), "")
			if not what is String or (what as String).is_empty():
				continue
			if what == "stop":
				set_stop(row, column, true)
			else:
				place.call(row, column, what)
	return true


# --- hearing it offline ---


## The arrangement as a song of sections (see `tools/render.sh --help`),
## played once from the top and then its first section again, so that the
## way round is heard too. Each section hands over what the rack would hand
## over on its bar line when it plays through: every row in the first, and
## then the rows whose part changes. `base` is the song whose other settings
## it plays with (the party's); its tracks start silent. Staged by `slot`,
## exactly as playing it stages them.
func sections_text(base: Song, slot: CartridgeSlot) -> String:
	var playing: Song = base.copy()
	for track: Track in playing.tracks:
		track.clear()
	var top: Dictionary = JSON.parse_string(playing.to_json())
	var order: Array[int] = []
	for column: int in last_filled() + 1:
		order.append(column)
	if not order.is_empty():
		order.append(0)
	var held: Dictionary[int, CartridgeThing] = {}
	var sections: Array = []
	for index: int in order.size():
		var column: int = order[index]
		var cartridges: Array[Cartridge] = []
		var silenced: Array[int] = []
		for row: int in ROWS.size():
			var part: CartridgeThing = written(row, column)
			if index > 0 and held.has(row) and held[row] == part:
				continue
			held[row] = part
			if part != null:
				cartridges.append(part.cartridge)
			else:
				silenced.append_array(tracks_of(row, playing))
		var staging: CartridgeSlot.Staging = slot.staged_together(
			cartridges, silenced, playing.copy()
		)
		sections.append(_section(staging, bars[column]))
		playing = staging.song
	top["sections"] = sections
	return JSON.stringify(top, "  ") + "\n"


## One section of the song file: its bars, and the tracks and settings a
## handover would take.
static func _section(staging: CartridgeSlot.Staging, length: int) -> Dictionary:
	var song: Song = staging.song
	var written_out: Dictionary = JSON.parse_string(song.to_json())
	var entries: Dictionary = {}
	for entry: Dictionary in written_out.get("tracks", []):
		entries[entry["id"]] = entry
	var tracks: Array = []
	for track: int in staging.tracks:
		var id: String = String(song.tracks[track].id)
		var entry: Dictionary = entries.get(id, {"id": id, "notes": []})
		entry["length"] = song.tracks[track].length
		tracks.append(entry)
	var section: Dictionary = {"bars": length, "tracks": tracks}
	var params: Dictionary = {}
	for setting: String in staging.settings:
		match setting:
			"tempo":
				section["tempo"] = song.tempo
			"swing":
				section["swing"] = song.swing
			SongPlayer.KIT_LABEL:
				pass
			_:
				params[setting] = song.params.get(setting, 0.0)
	if not params.is_empty():
		section["params"] = params
	return section
