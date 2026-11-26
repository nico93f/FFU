class_name CartridgeSlot
extends RefCounted
## Where cartridges meet the music: pours a cartridge into an instrument's
## tracks, and captures an instrument's tracks into a new cartridge.
##
## Every call made to `Music` for cartridges is in this file, through
## `music`. A slot made with no player is the party's (`Music`); one for
## another song's player (the studio's) is made with that player, and nothing
## else changes.
##
## An instrument here is a set of tracks: the drum machine is the eight drum
## tracks, a keyboard is one synth track.

const MusicPlayer := preload("res://src/music/music.gd")

## The music this slot pours into and captures from.
var music: MusicPlayer
## What the last pour or capture had to leave out or put right.
var warnings: PackedStringArray = PackedStringArray()


func _init(player: MusicPlayer = null) -> void:
	music = player if player != null else Music


## Pour a cartridge into the tracks it is for: a drum cartridge into the
## eight drum tracks, a synth part into the track of its name, or into
## another synth track if `into` is given. Every setting it holds replaces
## the instrument's: the notes (the old ones go), every knob of those tracks,
## the names of their sounds, and for the drums the tempo, swing, fill length
## and roll rate. Its notes are fitted to the song's key
## (`Cartridge.shift_to`). Nothing else in the song changes. Returns false,
## and changes nothing, if there is nowhere for it to go.
func pour(cartridge: Cartridge, into: int = -1) -> bool:
	warnings.clear()
	var targets: Dictionary[int, StringName] = _targets(cartridge, into)
	if targets.is_empty():
		warnings.append("a %s cartridge does not go into track %d" % [cartridge.kind, into])
		return false
	_make_room(cartridge.bars)
	var tracks: Array[int] = []
	tracks.assign(targets.keys())
	music.clear_tracks(tracks)
	for track: int in targets:
		var id: StringName = targets[track]
		if cartridge.parts.has(id):
			_pour_sound(track, cartridge.parts[id])
			_pour_notes(track, cartridge.fitted(id, music.song.key), cartridge.steps())
	if cartridge.is_drums():
		for param: String in cartridge.song_params:
			music.set_param(param, cartridge.song_params[param])
		# Only a label, like a track's patch: the values went in above.
		music.song.kit = cartridge.kit
	return true


## A new cartridge that holds what an instrument is doing: for `kind`
## `Cartridge.DRUMS` the eight drum tracks and the song's knobs on the drum
## machine, for a synth part (`BASS`, `KEYS`, `LEAD`) the track of that name,
## or the synth track `from` if it is given. Out-of-key notes are kept as
## offsets from the song's scale, which the cartridge records as its key.
## Null if there is no such track.
func capture(
	kind: StringName,
	title: String,
	author: String = Cartridge.PLAYER,
	genre: String = "",
	from: int = -1
) -> Cartridge:
	warnings.clear()
	var song: Song = music.song
	var cartridge: Cartridge = Cartridge.new()
	cartridge.kind = kind
	cartridge.name = title
	cartridge.author = author
	cartridge.genre = genre
	var tracks: Array[int] = []
	if kind == Cartridge.DRUMS:
		tracks = song.drum_tracks()
		cartridge.kit = song.kit
		for param: String in Cartridge.DRUM_SONG_PARAMS:
			cartridge.song_params[param] = music.get_param(param)
	else:
		var track: int = from if from >= 0 else song.track_index(kind)
		if not kind in Cartridge.KINDS or track < 0 or track >= song.tracks.size():
			return null
		if song.tracks[track].is_drum():
			return null
		tracks = [track]
		cartridge.key = SongKey.new(song.key.root, song.key.scale)
	cartridge.bars = _loop_bars(tracks)
	for track: int in tracks:
		var id: StringName = song.tracks[track].id if kind == Cartridge.DRUMS else kind
		cartridge.parts[id] = _capture_part(track, cartridge.steps())
	return cartridge


# --- what goes where ---


## The tracks a cartridge pours into, each with the id of its part in the
## cartridge.
func _targets(cartridge: Cartridge, into: int) -> Dictionary[int, StringName]:
	var song: Song = music.song
	var found: Dictionary[int, StringName] = {}
	if cartridge.is_drums():
		for track: int in song.drum_tracks():
			found[track] = song.tracks[track].id
		return found
	var track: int = into if into >= 0 else song.track_index(cartridge.kind)
	if track >= 0 and track < song.tracks.size() and not song.tracks[track].is_drum():
		found[track] = cartridge.kind
	return found


## Every knob of a track from a part: the sound as a patch (so the track
## takes its name), then where the track sits in the mix and in time. A
## parameter the part does not list goes back to the track's default.
func _pour_sound(track: int, part: Cartridge.Part) -> void:
	var sound: Patch = Patch.new()
	sound.name = part.patch
	sound.kind = music.song.tracks[track].kind
	var placing: Dictionary[String, float] = {}
	var described: Array = music.describe()["tracks"][track]["params"]
	var known: Array[String] = []
	for info: Dictionary in described:
		var param: String = info["name"]
		known.append(param)
		var value: float = part.params.get(param, info["default"])
		if param in Patch.NOT_IN_A_PATCH:
			placing[param] = value
		else:
			sound.params[param] = value
	for param: String in part.params:
		if not param in known:
			warnings.append('%s has no parameter "%s"' % [music.song.tracks[track].id, param])
	music.apply_patch(track, sound)
	for param: String in placing:
		music.set_param(param, placing[param], track)


func _pour_notes(track: int, notes: Array[Note], loop: int) -> void:
	for start: int in _starts(loop):
		for note: Note in notes:
			if start + note.step < music.song.length:
				music.put_note(
					track,
					start + note.step,
					note.pitch,
					note.velocity,
					note.length,
					note.chance,
					note.nudge,
					note.repeat
				)


func _capture_part(track: int, loop: int) -> Cartridge.Part:
	var source: Track = music.song.tracks[track]
	var part: Cartridge.Part = Cartridge.Part.new()
	part.patch = source.patch
	for info: Dictionary in music.describe()["tracks"][track]["params"]:
		var param: String = info["name"]
		part.params[param] = music.get_param(param, track)
	for note: Note in source.notes:
		if note.step < mini(loop, music.song.length):
			part.notes.append(note.copy())
	return part


# --- the length: a stand-in until each track has its own ---
#
# The song has one length today, for every track. Until each track can loop
# its own bars (iteration 5, package A), a cartridge shorter than the song is
# written over and over to fill it, and one longer makes the song longer,
# repeating what the other tracks had. That plays as a track of its own
# length would: looping from the top of the song, the song as long as the
# longest. Capturing finds the fewest bars that repeat through the song.
# With lengths per track, `_make_room` sets the tracks' own length,
# `_starts` is [0], and `_loop_bars` reads the tracks' length.


## Makes the song at least `bars` long, repeating what it had.
func _make_room(bars: int) -> void:
	var wanted: int = mini(bars * Song.STEPS_PER_BAR, Song.MAX_STEPS)
	if music.song.length < wanted:
		music.set_length(wanted, true)


## Where each copy of a loop of `loop` steps starts, to fill the song.
func _starts(loop: int) -> Array[int]:
	var found: Array[int] = []
	for start: int in range(0, music.song.length, maxi(loop, 1)):
		found.append(start)
	return found


## How many bars the tracks loop over: the fewest whole bars that repeat
## through the song's length.
func _loop_bars(tracks: Array[int]) -> int:
	var length: int = music.song.length
	var most: int = clampi(ceili(length / float(Song.STEPS_PER_BAR)), 1, Cartridge.MAX_BARS)
	for bars: int in range(1, most):
		var repeats: bool = true
		for track: int in tracks:
			repeats = repeats and _repeats(music.song.tracks[track], bars * Song.STEPS_PER_BAR)
		if repeats:
			return bars
	return most


## Whether a track plays the same every `loop` steps through the song.
func _repeats(track: Track, loop: int) -> bool:
	var length: int = music.song.length
	for note: Note in track.notes:
		if note.step >= length:
			continue
		var before: Note = (
			track.note_at(note.step - loop, note.pitch) if note.step >= loop else null
		)
		if note.step >= loop and not _alike(note, before):
			return false
		var after: Note = track.note_at(note.step + loop, note.pitch)
		if note.step + loop < length and not _alike(note, after):
			return false
	return true


## The same note, wherever it starts.
static func _alike(note: Note, other: Note) -> bool:
	return other != null and note.moved_to(other.step).same_as(other)
