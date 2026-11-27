class_name SongShelf
extends RefCounted
## The groovebox's songs: the list it offers to load (the game's one list,
## `SongList`: the templates that ship with the game, the song factory's
## songs, then what the player saved), starting a new song, and saving.
##
## There is no typing of names on this gear. A song that was loaded from the
## player's own folder is saved back over its file. Any other song (a
## template, a new one) gets a file of its own the first time it is saved,
## named after the song, with a number added if that name is taken.

## What a new song starts from.
const NEW_SONG: String = "res://songs/empty.json"
const NEW_NAME: String = "New song"
## Songs offered at a time: the display has eight places, and the last one
## turns the page.
const PER_PAGE: int = 7


## One song on the shelf.
class Entry:
	var title: String = ""
	## "TEMPLATE", "SAVED", or a factory song's category ("HOUSE NEW" while
	## the user has yet to judge it).
	var tag: String = ""
	var path: String = ""


## The folder the player's songs are saved in and listed from.
var dir: String = Song.USER_DIR
## Whether the list is showing.
var open: bool = false
var entries: Array[Entry] = []
var page: int = 0
## The file of the song that is playing, if it is one of the player's own.
var path: String = ""
## The last thing that happened ("saved Lo-fi starter 2"), and when, for the
## display.
var message: String = ""
var message_msec: int = 0

var _loading: bool = false


## Show the list, reading the folders; or put it away if it is showing.
func browse() -> void:
	open = not open
	if not open:
		return
	page = 0
	entries.clear()
	var list: SongList = SongList.new()
	list.own_dir = dir
	for found: SongList.Entry in list.entries():
		var entry: Entry = Entry.new()
		entry.path = found.path
		entry.title = found.title
		match found.source:
			SongList.Source.SHIPPED:
				entry.tag = "TEMPLATE"
			SongList.Source.OWN:
				entry.tag = "SAVED"
			_:
				entry.tag = found.group() + (" NEW" if found.new else "")
		entries.append(entry)


## The songs on the page of the list that is showing.
func shown() -> Array[Entry]:
	return entries.slice(page * PER_PAGE, (page + 1) * PER_PAGE)


func has_more_pages() -> bool:
	return entries.size() > PER_PAGE


## How many pages the list has: at least one, also when it is empty.
func page_count() -> int:
	return maxi(ceili(entries.size() / float(PER_PAGE)), 1)


## The page after the one showing; after the last comes the first again.
func next_page() -> void:
	page = (page + 1) % page_count()


## Load the song in a place of the list that is showing, and put the list
## away. Returns false if that place is empty or the file is not a song.
func choose(slot: int) -> bool:
	var offered: Array[Entry] = shown()
	if not open or slot < 0 or slot >= offered.size():
		return false
	open = false
	return load_song(offered[slot].path, offered[slot].title)


## Load a song file into the party (and so, as every song the party loads,
## into the studio). A factory song is called by its title on the list.
func load_song(file: String, title: String = "") -> bool:
	_loading = true
	var song: Song = Song.load_file(file)
	var loaded: bool = song != null
	if loaded:
		if not title.is_empty():
			song.name = title
		Music.load_song(song)
	else:
		Music.open_song(file)
	_loading = false
	if loaded:
		path = file if file.begins_with(dir) else ""
		_say("loaded %s" % Music.song.name)
	else:
		_say("could not load that")
	return loaded


## Start an empty song.
func start_new() -> bool:
	var started: bool = load_song(NEW_SONG)
	if started:
		Music.song.name = NEW_NAME
		_say("new song")
	return started


## Save the song. Returns the file written, or "" if it could not be.
func save() -> String:
	var target: String = path
	if target.is_empty():
		var base: String = NEW_NAME if Music.song.name.is_empty() else Music.song.name
		var title: String = base
		var number: int = 1
		while FileAccess.file_exists(_file_for(title)):
			number += 1
			title = "%s %d" % [base, number]
		Music.song.name = title
		target = _file_for(title)
	var written: String = Music.save_song(target)
	path = written
	_say("could not save" if written.is_empty() else "saved %s" % Music.song.name)
	return written


## Call when `Music` reports a different song: one that did not come from
## here has no file to save back to.
func song_replaced() -> void:
	if not _loading:
		path = ""


func _file_for(title: String) -> String:
	return dir.path_join("%s.%s" % [Song.file_name(title), Song.EXTENSION])


func _say(text: String) -> void:
	message = text
	message_msec = Time.get_ticks_msec()
