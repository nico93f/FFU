class_name StudioSwap
extends RefCounted
## Another studio behind the hall's wall while the game runs (iteration 18,
## package F1; section 10 of docs/specs/22-levels-you-build.md): the game is
## built again with that studio's file (`GodMode.load_level` with a studio
## given: the god mode panel's WORLD page, "Studio" and SWAP), and the
## studio's song is handed to the new studio's player, so a loop made in the
## bedroom plays on in the back room.
##
## The song's parts stay on the tracks they are on. The new studio's file
## deals its instruments their tracks (`StudioFacts`), and its song player
## knows them again (`SongPlayer.placed`, `StudioGear`): a part on a track an
## instrument there plays is on that instrument. A part on a track no
## instrument there plays goes on playing all the same, with nothing to show
## it (`homeless`): said in a `level:` line as it lands, and in the panel's
## line "The studio's song" (`said`).
##
## What else goes across: the party's song plays on, as through any level
## load (it is `Music`'s, not the game's); the guests are the same crowd
## (its seed and its number), when the level is the same; the player comes in
## just inside the new studio's door, looking in. Whether the studio's song
## played, it plays on (on the party's clock, where the party is). Not taken
## along: what only the old song player knew (REC armed, solos, a lane held),
## nor where the studio's things lay.
##
## `--studio=NAME` on the command line starts the game with that studio, in
## whichever level (`chosen`); `tools/launch.py` has it as its "Studio" line.

const OPTION: String = "--studio="

## The studio's file the game is built with.
var studio: Level
## What is handed across from the game before (`take`): the studio's song,
## whether it played, the crowd's seed and number (-1: not carried).
var song: Song = null
var playing: bool = false
var crowd_seed: int = -1
var guests: int = -1


func _init(to: Level) -> void:
	studio = to


## The studio the command line asks for (`--studio=NAME`, or a file's
## path), or null: the level's own then. One that cannot be read is said so.
## (`args`: the command line's own unless given, for the tests.)
static func chosen(args: PackedStringArray = OS.get_cmdline_user_args()) -> Level:
	for arg: String in args:
		if not arg.begins_with(OPTION):
			continue
		var asked: String = arg.trim_prefix(OPTION)
		var found: Level = Level.studio_named(asked)
		if found != null:
			return found
		print("level: there is no studio called %s; the level's own instead" % asked)
	return null


## What goes across, read off the game before (`from`) as it is taken down;
## the crowd only if the level stays the same (`same_level`).
func take(from: Node, same_level: bool) -> void:
	var old: Studio = from.get(&"studio")
	if old != null:
		song = old.music.song
		playing = old.music.playing
	var room: PartyRoom = from.get(&"room")
	if same_level and room != null and room.crowd != null:
		crowd_seed = room.crowd.crowd_seed
		guests = room.crowd.aliens.size()


## Tell the game about to be built (before it enters the tree) which studio,
## which crowd, and where the player comes in.
func prepare(fresh: Node) -> void:
	fresh.set(&"studio_level", studio)
	fresh.set(&"start_in_studio", true)
	if crowd_seed >= 0:
		fresh.set(&"alien_seed", crowd_seed)
		fresh.set(&"alien_count", guests)


## Hand the song to the new game's studio, once it is built: its player
## takes it (from the top of the section it was on, on the party's clock if
## it played), and a part with no instrument there is said.
func hand_over(to: Node) -> void:
	var here: Studio = to.get(&"studio")
	if here == null or song == null:
		return
	here.music.load_song(song)
	if playing:
		here.music.set_playing(true)
	var left: Array[int] = homeless(here)
	if not left.is_empty():
		print(
			(
				"level: %s: no instrument here plays the song's %s: it plays on"
				% [here.level.name, words(here.music.song, left)]
			)
		)


## The tracks of a studio's song that have a note in some section and that
## no instrument of that studio plays (`SongPlayer.placed`): they play on,
## with nothing here to show them. In the engine's order.
static func homeless(of: Studio) -> Array[int]:
	var found: Array[int] = []
	var tracks: Array[Track] = of.music.song.tracks
	for index: int in tracks.size():
		if not index in of.music.placed and SongTracks.has_notes(of.music.song, index):
			found.append(index)
	return found


## The god mode panel's line "The studio's song": the parts written on the
## instruments here, and those with none here, playing on.
static func said(of: Studio) -> String:
	var song: Song = of.music.song
	var mine: Array[int] = []
	for index: int in of.music.placed:
		if index < song.tracks.size() and SongTracks.has_notes(song, index):
			mine.append(index)
	var left: Array[int] = homeless(of)
	if mine.is_empty() and left.is_empty():
		return "nothing written yet"
	var parts: PackedStringArray = PackedStringArray()
	if not mine.is_empty():
		parts.append("%s here" % words(song, mine))
	if not left.is_empty():
		parts.append("no instrument here for %s, playing on" % words(song, left))
	return "; ".join(parts)


## Tracks as the panel says them: a synthesizer's part by its track (BASS,
## KEYS 3), the drums by their set (DRUMS, DRUMS 3), each once.
static func words(song: Song, tracks: Array[int]) -> String:
	var called: PackedStringArray = PackedStringArray()
	for index: int in tracks:
		var track: Track = song.tracks[index]
		var one: String = String(track.id).replace("_", " ").to_upper()
		if track.is_drum():
			one = "DRUMS" if track.set_index == 0 else "DRUMS %d" % (track.set_index + 1)
		if not called.has(one):
			called.append(one)
	return ", ".join(called)
