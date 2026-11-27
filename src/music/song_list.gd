class_name SongList
extends RefCounted
## The one list of songs the game offers: N goes round it, the picker (`)
## shows it, the booth's LOAD lists it. Read again from the folders every
## time it is asked, so a song is in it the moment its file is written.
##
## In this order:
## 1. The songs that ship with the game: every song file in `songs/`, in
##    the order of their file names.
## 2. The song factory's songs (docs/song-factory.md): every folder
##    `factory/categories/<category>/songs/<song>/` that holds a game song
##    file, `song.json`, beside `about.json` (`{"title", "category",
##    "verdict", "made"}`), read as they are. By category, then by when they
##    were made. A song the user threw out (`"verdict": "thrown"`) is left
##    out; one still waiting for a verdict is marked new. A folder without
##    `about.json` is listed under its own name, as new.
## 3. The player's own songs (`Song.USER_DIR`), by file name.
##
## Adding a song is writing its folder: nothing in the game is changed.

## Where a song on the list comes from.
enum Source { SHIPPED, FACTORY, OWN }

const SHIPPED_DIR: String = "res://songs"
const FACTORY_DIR: String = "res://factory/categories"
## What a factory song folder holds.
const SONG_FILE: String = "song.json"
const ABOUT_FILE: String = "about.json"
const THROWN: String = "thrown"
const WAITING: String = "waiting"


## One song on the list.
class Entry:
	var title: String = ""
	var path: String = ""
	var source: Source = Source.SHIPPED
	## The factory's category, as its folder is called ("house",
	## "studio-loops"); empty for the others.
	var category: String = ""
	## A factory song still waiting for the user's verdict.
	var new: bool = false
	## When the factory made it ("2026-11-27"), for the order.
	var made: String = ""
	## The song's tempo and key, read from its file: "124 BPM  A MINOR".
	var about: String = ""
	## For a factory song made from a shipped one (its `about.json`'s
	## `extends`, "songs/house.json"), that file's name: the full song takes
	## the shipped loop's place on the list.
	var replaces: String = ""

	## What heads the group it is in: WITH THE GAME, the category, YOURS.
	func group() -> String:
		match source:
			Source.FACTORY:
				return category.replace("-", " ").replace("_", " ").to_upper()
			Source.OWN:
				return "YOURS"
		return "WITH THE GAME"


## The folders it reads. Tests point them elsewhere.
var shipped_dir: String = SHIPPED_DIR
var factory_dir: String = FACTORY_DIR
var own_dir: String = Song.USER_DIR
## The file of the song loaded from the list last, or empty: where N goes on
## from.
var current: String = ""


## Every song on the list, read from the folders now.
func entries() -> Array[Entry]:
	var found: Array[Entry] = []
	var factory: Array[Entry] = _factory()
	# A shipped loop that the factory has made a full song of is left out:
	# every song on the list is a whole song (the user: "all songs should be
	# 2 min up to 6 or 8 minutes"), and the loop is still there to start from
	# in `songs/`.
	var replaced: Dictionary[String, bool] = {}
	for entry: Entry in factory:
		if not entry.replaces.is_empty():
			replaced[entry.replaces] = true
	for file: String in Song.list_files(shipped_dir):
		if not replaced.has(file.get_file()):
			found.append(_entry(file, Source.SHIPPED))
	found.append_array(factory)
	for file: String in Song.list_files(own_dir):
		found.append(_entry(file, Source.OWN))
	return found


## The song on the list after the one loaded last (`current`), or, if that
## is not on it, after the one called what `playing` is called; after the
## last, the first again. Null for an empty list.
func next_after(playing: Song = null) -> Entry:
	var all: Array[Entry] = entries()
	if all.is_empty():
		return null
	return all[(index_playing(playing, all) + 1) % all.size()]


## Where the song playing is on the list: the one loaded from it last
## (`current`), or else the one called what `playing` is called; -1 if
## neither is on it.
func index_playing(playing: Song, all: Array[Entry]) -> int:
	var at: int = index_of(current, all) if not current.is_empty() else -1
	if at < 0 and playing != null:
		for index: int in all.size():
			var file: String = all[index].path.get_file().get_basename()
			if all[index].title == playing.name or file == Song.file_name(playing.name):
				return index
	return at


## Where the song of a file is on the list, or -1.
func index_of(path: String, all: Array[Entry] = []) -> int:
	var among: Array[Entry] = all if not all.is_empty() else entries()
	for index: int in among.size():
		if among[index].path == path:
			return index
	return -1


## The entry of a file, if it is on the list.
func find(path: String) -> Entry:
	var all: Array[Entry] = entries()
	var at: int = index_of(path, all)
	return all[at] if at >= 0 else null


## The song in a file, ready to load: a song of the factory's called by its
## title, as on the list. Null if the file is not a song.
static func song_at(path: String) -> Song:
	var song: Song = Song.load_file(path)
	if song == null or path.get_file() != SONG_FILE:
		return song
	var json: JSON = JSON.new()
	var about: String = path.get_base_dir().path_join(ABOUT_FILE)
	if FileAccess.file_exists(about) and json.parse(FileAccess.get_file_as_string(about)) == OK:
		var data: Dictionary = json.data if json.data is Dictionary else {}
		var title: Variant = data.get("title")
		if title is String and not (title as String).is_empty():
			song.name = title
	return song


## The song of an entry, ready to load: read from its file, called by the
## title it has on the list. Null if the file is not a song.
static func song_of(entry: Entry) -> Song:
	var song: Song = Song.load_file(entry.path)
	if song != null and not entry.title.is_empty():
		song.name = entry.title
	return song


func _factory() -> Array[Entry]:
	var found: Array[Entry] = []
	if not DirAccess.dir_exists_absolute(factory_dir):
		return found
	var categories: PackedStringArray = DirAccess.get_directories_at(factory_dir)
	categories.sort()
	for category: String in categories:
		var songs: String = factory_dir.path_join(category).path_join("songs")
		if not DirAccess.dir_exists_absolute(songs):
			continue
		var made: Array[Entry] = []
		for folder: String in DirAccess.get_directories_at(songs):
			var entry: Entry = _factory_song(songs.path_join(folder), category)
			if entry != null:
				made.append(entry)
		made.sort_custom(
			func(a: Entry, b: Entry) -> bool:
				return a.made < b.made if a.made != b.made else a.title < b.title
		)
		found.append_array(made)
	return found


## A factory song's folder as an entry, or null if it holds no song file
## yet or was thrown out.
func _factory_song(folder: String, category: String) -> Entry:
	var file: String = folder.path_join(SONG_FILE)
	if not FileAccess.file_exists(file):
		return null
	var about: Dictionary = {}
	var json: JSON = JSON.new()
	var about_file: String = folder.path_join(ABOUT_FILE)
	if FileAccess.file_exists(about_file):
		if json.parse(FileAccess.get_file_as_string(about_file)) == OK and json.data is Dictionary:
			about = json.data
	if str(about.get("verdict", WAITING)) == THROWN:
		return null
	var entry: Entry = _entry(file, Source.FACTORY)
	var title: Variant = about.get("title")
	if title is String and not (title as String).is_empty():
		entry.title = title
	else:
		# The song file is often called what the studio's empty song is:
		# its folder's name is better ("late-night" is "Late night").
		var words: String = folder.get_file().replace("-", " ").replace("_", " ")
		entry.title = words.left(1).to_upper() + words.substr(1)
	var named: Variant = about.get("category")
	entry.category = named if named is String and not (named as String).is_empty() else category
	entry.new = str(about.get("verdict", WAITING)) == WAITING
	entry.made = str(about.get("made", ""))
	var extends_file: Variant = about.get("extends")
	if extends_file is String:
		entry.replaces = (extends_file as String).get_file()
	return entry


## An entry for a song file: its title and what it is, read from the file.
func _entry(file: String, source: Source) -> Entry:
	var entry: Entry = Entry.new()
	entry.path = file
	entry.source = source
	entry.title = file.get_file().get_basename()
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) == OK and json.data is Dictionary:
		var data: Dictionary = json.data
		var name: Variant = data.get("name")
		if name is String and not (name as String).is_empty():
			entry.title = name
		var parts: PackedStringArray = PackedStringArray()
		if Song.is_number(data.get("tempo")):
			parts.append("%d BPM" % roundi(float(data["tempo"])))
		var key: Variant = data.get("key")
		if key is Dictionary and Song.is_number((key as Dictionary).get("root")):
			var scale: String = str((key as Dictionary).get("scale", "major"))
			parts.append(SongKey.new(int(key["root"]), scale).label().to_upper())
		entry.about = "  ".join(parts)
	return entry
