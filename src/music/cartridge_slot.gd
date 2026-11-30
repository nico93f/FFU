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


## A song as it would be with several cartridges poured in and some tracks
## silenced, and what that changes: what `pour_together` hands over.
class Staging:
	var song: Song
	## The tracks it changes, in the song's order.
	var tracks: Array[int] = []
	## The song's own values it changes: the drums' knobs and the kit label.
	var settings: PackedStringArray = PackedStringArray()


## The music this slot pours into and captures from.
var music: MusicPlayer
## The set of tracks it pours into and captures from (`Track.set_index`):
## the first, which every song plays, or another set of the stage's
## instruments (`kick_2`..., `bass_3`...).
var into_set: int = 0
## Whether a drum cartridge brings its tempo, swing, fill length and roll
## rate with it (and the kit's label). On the stage's mixer it does not: the
## song keeps its own, and what goes in plays on top of it.
var brings_song_params: bool = true
## What the last pour or capture had to leave out or put right.
var warnings: PackedStringArray = PackedStringArray()


func _init(player: MusicPlayer = null, of_set: int = 0) -> void:
	music = player if player != null else Music
	into_set = of_set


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
	var tracks: Array[int] = []
	tracks.assign(targets.keys())
	music.clear_tracks(tracks)
	_set_length(tracks, cartridge.bars)
	for track: int in targets:
		var id: StringName = targets[track]
		if cartridge.parts.has(id):
			if cartridge.parts[id].steps > 0:
				music.set_track_length(track, cartridge.parts[id].steps)
			_pour_sound(track, cartridge.parts[id])
			_pour_notes(track, cartridge.fitted(id, music.song.key))
	if cartridge.is_drums() and brings_song_params:
		for param: String in cartridge.song_params:
			music.set_param(param, cartridge.song_params[param])
		# Only a label, like a track's patch: the values went in above.
		music.set_kit_label(cartridge.kit)
	return true


## Pour a cartridge in on a bar line, while the song plays: everything
## `pour` changes is handed over to take over together exactly on bar
## `at_bar` (`SongPlayer.hand_over`; by default the next bar line), so that
## it drops in on the one. While the loop is stopped it goes in at once.
## Until it is heard taking over the song is as it was. Returns the
## handover's id (`handed_over` is emitted with it), or -1, changing
## nothing, if the cartridge does not go there or those tracks are already
## on their way in another handover.
func pour_on_bar(cartridge: Cartridge, into: int = -1, at_bar: int = MusicPlayer.NEXT_BAR) -> int:
	warnings.clear()
	var tracks: Array[int] = tracks_for(cartridge, into)
	if tracks.is_empty():
		warnings.append("a %s cartridge does not go into track %d" % [cartridge.kind, into])
		return -1
	var settings: PackedStringArray = PackedStringArray()
	if cartridge.is_drums() and brings_song_params:
		settings.append_array(PackedStringArray(cartridge.song_params.keys()))
		settings.append(MusicPlayer.KIT_LABEL)
	return music.hand_over(staged(cartridge, into), tracks, at_bar, settings)


## The tracks a cartridge pours into, in the song's order: the eight drums,
## or one synth track. Empty if it goes nowhere.
func tracks_for(cartridge: Cartridge, into: int = -1) -> Array[int]:
	var tracks: Array[int] = []
	tracks.assign(_targets(cartridge, into).keys())
	tracks.sort()
	return tracks


## A copy of the song as it would be with the cartridge poured in (as
## `pour` would leave it), for a handover: the tracks it goes into have its
## notes fitted to the song's key, its length, its sound's name and every
## knob (one it does not list at the track's default); for the drums the
## song's knobs it holds and the kit's label too. A track the cartridge
## holds nothing for keeps its sound and loses its notes, as with `pour`.
func staged(cartridge: Cartridge, into: int = -1) -> Song:
	var source: Song = music.song.copy()
	_stage(source, cartridge, into)
	return source


## Several parts handed over together, exactly on bar `at_bar`, as a rack's
## section is (package F): each of `cartridges` poured into its tracks as
## `pour_on_bar` would (at most one for each instrument), and the tracks in
## `silenced` emptied of their notes, keeping their sound. With `restart`
## the song starts again from its top on that bar line. Returns the
## handover's id, or -1, changing nothing, if a track is on its way in
## another handover. With nothing to pour or silence and no restart there is
## nothing to do: -1.
func pour_together(
	cartridges: Array[Cartridge], silenced: Array[int], at_bar: int, restart: bool
) -> int:
	var staging: Staging = staged_together(cartridges, silenced)
	if staging.tracks.is_empty() and staging.settings.is_empty() and not restart:
		return -1
	return music.hand_over(staging.song, staging.tracks, at_bar, staging.settings, restart)


## What `pour_together` would hand over: `onto` (by default a copy of the
## song playing) with the cartridges poured in and the silenced tracks
## emptied, and which tracks and song values that changes.
func staged_together(
	cartridges: Array[Cartridge], silenced: Array[int], onto: Song = null
) -> Staging:
	warnings.clear()
	var staging: Staging = Staging.new()
	staging.song = onto if onto != null else music.song.copy()
	for cartridge: Cartridge in cartridges:
		var tracks: Array[int] = tracks_for(cartridge)
		if tracks.is_empty():
			warnings.append("a %s cartridge goes nowhere" % cartridge.kind)
			continue
		_stage(staging.song, cartridge, -1)
		for track: int in tracks:
			if not track in staging.tracks:
				staging.tracks.append(track)
		if cartridge.is_drums() and brings_song_params:
			staging.settings.append_array(PackedStringArray(cartridge.song_params.keys()))
			staging.settings.append(MusicPlayer.KIT_LABEL)
	for track: int in silenced:
		if track in staging.tracks or track < 0 or track >= staging.song.tracks.size():
			continue
		staging.song.tracks[track].clear()
		staging.tracks.append(track)
	staging.song.update_length()
	staging.tracks.sort()
	return staging


## Pour a cartridge into a song that is not playing, as `pour` leaves the
## song playing.
func _stage(source: Song, cartridge: Cartridge, into: int) -> void:
	var targets: Dictionary[int, StringName] = _targets(cartridge, into)
	for track: int in targets:
		var id: StringName = targets[track]
		var target: Track = source.tracks[track]
		target.clear()
		target.length = cartridge.steps()
		if not cartridge.parts.has(id):
			continue
		var part: Cartridge.Part = cartridge.parts[id]
		if part.steps > 0:
			target.length = part.steps
		target.patch = part.patch
		target.params.clear()
		for info: Dictionary in music.describe()["tracks"][track]["params"]:
			var param: String = info["name"]
			target.params[param] = part.params.get(param, info["default"])
		for note: Note in cartridge.fitted(id, source.key):
			if note.step < target.length:
				target.put(note)
	source.update_length()
	if cartridge.is_drums() and brings_song_params:
		for param: String in cartridge.song_params:
			var value: float = cartridge.song_params[param]
			match param:
				"tempo":
					source.tempo = value
				"swing":
					source.swing = value
				_:
					source.params[param] = value
		source.kit = cartridge.kit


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
		tracks = song.drum_tracks(into_set)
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
		var id: StringName = song.tracks[track].part_id if kind == Cartridge.DRUMS else kind
		cartridge.parts[id] = _capture_part(track, cartridge.steps())
	return cartridge


# --- what goes where ---


## The tracks a cartridge pours into, each with the id of its part in the
## cartridge.
func _targets(cartridge: Cartridge, into: int) -> Dictionary[int, StringName]:
	var song: Song = music.song
	var found: Dictionary[int, StringName] = {}
	if cartridge.is_drums():
		# A drum cartridge's parts are by the first set's ids (`kick`).
		for track: int in song.drum_tracks(into_set):
			found[track] = song.tracks[track].part_id
		return found
	var own: StringName = cartridge.kind
	if into_set > 0:
		own = StringName("%s_%d" % [cartridge.kind, into_set + 1])
	var track: int = into if into >= 0 else song.track_index(own)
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


func _pour_notes(track: int, notes: Array[Note]) -> void:
	for note: Note in notes:
		if note.step < music.song.tracks[track].length:
			music.put_note(
				track,
				note.step,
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
	# A drum looping a length of its own, shorter than the others (iteration
	# 16, package D), keeps it.
	if source.is_drum() and source.length < loop:
		part.steps = source.length
	for info: Dictionary in music.describe()["tracks"][track]["params"]:
		var param: String = info["name"]
		part.params[param] = music.get_param(param, track)
	for note: Note in source.notes:
		if note.step < mini(loop, source.length):
			part.notes.append(note.copy())
	return part


# --- the length ---
#
# Each track loops its own bars from the top of the song, and the song is as
# long as its longest track (package A). A cartridge sets the length of the
# tracks it pours into, the eight drums together; capturing takes the
# tracks' length.


## Makes the tracks `bars` long.
func _set_length(tracks: Array[int], bars: int) -> void:
	for track: int in tracks:
		music.set_track_length(track, bars * Song.STEPS_PER_BAR)


## How many bars the tracks loop over: the longest of them, in whole bars.
func _loop_bars(tracks: Array[int]) -> int:
	var longest: int = 1
	for track: int in tracks:
		longest = maxi(longest, music.song.tracks[track].length)
	return clampi(ceili(longest / float(Song.STEPS_PER_BAR)), 1, Cartridge.MAX_BARS)
