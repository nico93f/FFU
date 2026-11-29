extends TestCase
## Songs and cartridges made before iteration 15's package B play as they
## did (`docs/specs/19-real-instruments-easy-inputs.md`). Every song file the
## game ships or tests with (`songs/`, the factory's, `tests/data/`) is read
## by the game and written out again, and every shipped cartridge is poured
## into a song as a slot pours it, into `res://.shots/tests/old_songs/`:
## `.shots/same/render_all.sh` renders each of them, here and in a checkout
## from before, and compares the sound. And here: every note a song file
## holds is the game's, in every section, and a file's `"part"` (a chord part
## an easy instrument once kept alive on a track) is read as the notes it
## wrote, and written no more.

const OUT: String = "res://.shots/tests/old_songs/"
const SONG_DIRS: PackedStringArray = ["res://songs", "res://factory", "res://tests/data"]
const CARTRIDGE_DIRS: PackedStringArray = ["res://cartridges"]


func test_every_song_file_is_read_as_its_notes() -> void:
	var files: PackedStringArray = _files(SONG_DIRS)
	check(files.size() >= 30, "the song files (%d)" % files.size())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "songs"))
	var with_part: int = 0
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		var data: Variant = JSON.parse_string(text)
		if not data is Dictionary or not (data as Dictionary).has("format"):
			continue
		if text.contains('"part"'):
			with_part += 1
		var song: Song = Song.from_json(text)
		check(song != null, "%s is read" % path)
		if song == null:
			continue
		eq(_notes_in(song), _notes_in_file(data), "%s: every note as the file has it" % path)
		var written: String = song.to_json()
		check(not written.contains('"part"'), "%s is written without a part" % path)
		Song.write_text(OUT + "songs/" + _flat(path), written)
	check(with_part >= 25, "the song files with a part (%d)" % with_part)


func test_every_cartridge_poured_as_a_slot_pours_it() -> void:
	var files: PackedStringArray = _files(CARTRIDGE_DIRS)
	check(files.size() >= 200, "the shipped cartridges (%d)" % files.size())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "cartridges"))
	var empty: Song = Song.load_file("res://songs/empty.json")
	Music.load_song(empty)
	Music.set_playing(false)
	var slot: CartridgeSlot = CartridgeSlot.new(Music)
	var poured: int = 0
	for path: String in files:
		var cartridge: Cartridge = Cartridge.load_file(path)
		if cartridge == null:
			continue
		var song: Song = slot.staged(cartridge)
		check(song != null, "%s pours" % path)
		if song == null:
			continue
		song.name = cartridge.name
		Song.write_text(OUT + "cartridges/" + _flat(path), song.to_json())
		poured += 1
	eq(poured, files.size(), "every one")


# --- inside ---


## Every song-looking file under the folders, in order.
static func _files(dirs: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for dir: String in dirs:
		_walk(dir, found)
	found.sort()
	return found


static func _walk(dir: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_files_at(dir):
		if name.ends_with(".json") and name != "about.json" and not name.contains("presses"):
			into.append(dir.path_join(name))
	for sub: String in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub), into)


## A path as one file name: `factory/categories/dub/songs/one-drop/song.json`
## is `factory-categories-dub-songs-one-drop-song.json`.
static func _flat(path: String) -> String:
	return path.trim_prefix("res://").replace("/", "-")


## Every note of every section of a song, as `[track id, step, pitch,
## velocity, length]`, sorted.
static func _notes_in(song: Song) -> Array:
	var out: Array = []
	var shown: int = song.section
	for index: int in song.sections.size():
		song.section = index
		for track: Track in song.tracks:
			for note: Note in track.notes:
				if note.step < track.length:
					var fields: Array = [index, String(track.id), note.step, note.velocity]
					if not track.is_drum():
						fields.append_array([note.pitch, note.length])
					out.append(fields)
	song.section = shown
	out.sort()
	return out


## The same, read straight from the file.
static func _notes_in_file(data: Dictionary) -> Array:
	var out: Array = []
	var sections: Array = data.get("sections", [data]) if int(data["format"]) == 2 else [data]
	for index: int in sections.size():
		var section: Dictionary = sections[index]
		for entry: Variant in section.get("tracks", []):
			var track: Dictionary = entry
			var drum: bool = not str(track["id"]).begins_with("bass") and not _synth(track)
			for note: Variant in track.get("notes", []):
				var fields: Array = note
				var row: Array = [index, str(track["id"]), roundi(fields[0]), roundi(fields[2])]
				if not drum:
					row.append_array([roundi(fields[1]), roundi(fields[3])])
				out.append(row)
	out.sort()
	return out


static func _synth(track: Dictionary) -> bool:
	var id: String = str(track["id"])
	return id.begins_with("bass") or id.begins_with("keys") or id.begins_with("lead")
