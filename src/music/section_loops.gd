class_name SectionLoops
extends RefCounted
## Which sections of a song share a track's loop (iteration 15, package G).
##
## A track's loop in a section is its `TrackPattern` there. Two sections
## share a loop when their pattern of that track is the same object: an
## edit made through the song player in either is an edit of both, and the
## song player tells the engine for each of them (the engine keeps every
## section's patterns apart and knows nothing of sharing). A loop of a
## section's own is a pattern no other section has: a copy. Sharing is per
## track: the chorus can share the verse's drums and have a copy of its bass.
##
## In a song file a section's track whose loop is an earlier section's says
## so, and its notes are written in full as well, so that whatever reads the
## file knowing nothing of sharing (the renderer, the tools) plays it right:
##
##     {"id": "kick", "shares": "VERSE", "notes": [[0, 60, 120, 1]]}
##
## Read back, the two are one loop again if their notes and length are the
## same; if not (a file edited by hand), it is a loop of its own, with a
## warning. A file without the word (every one made before) has no loop
## shared: its sections are copies, as they always were.

## The word a section's track says it in, in a song file.
const KEY: String = "shares"


## Every section whose loop of `track` is section `index`'s (it included),
## in the order of `song.sections`.
static func sharers(song: Song, index: int, track: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	if not _valid(song, index, track):
		return found
	var loop: TrackPattern = song.sections[index].patterns[track]
	for other: int in song.sections.size():
		if other == index or song.sections[other].patterns[track] == loop:
			found.append(other)
	return found


## The other sections that share section `index`'s loop of `track`.
static func others(song: Song, index: int, track: int) -> PackedInt32Array:
	var found: PackedInt32Array = sharers(song, index, track)
	var at: int = found.find(index)
	if at >= 0:
		found.remove_at(at)
	return found


## Whether section `index`'s loop of `track` is another section's too.
static func is_shared(song: Song, index: int, track: int) -> bool:
	if not _valid(song, index, track):
		return false
	var loop: TrackPattern = song.sections[index].patterns[track]
	for other: int in song.sections.size():
		if other != index and song.sections[other].patterns[track] == loop:
			return true
	return false


## The other sections that share any of section `index`'s loops of `tracks`,
## in the order they first play in the song (then any it does not play).
static func others_of(song: Song, index: int, tracks: Array[int]) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for other: int in in_song_order(song):
		if other == index:
			continue
		for track: int in tracks:
			if _valid(song, other, track) and _valid(song, index, track):
				if song.sections[other].patterns[track] == song.sections[index].patterns[track]:
					found.append(other)
					break
	return found


## The sections in the order they first play in the song's arrangement, then
## those it does not play, in order.
static func in_song_order(song: Song) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index: int in song.arrangement:
		if not index in found:
			found.append(index)
	for index: int in song.sections.size():
		if not index in found:
			found.append(index)
	return found


## Whether every one of `tracks` of section `index` shares its loop with
## section `other` (and there is at least one).
static func all_shared_with(song: Song, index: int, other: int, tracks: Array[int]) -> bool:
	if tracks.is_empty() or index == other:
		return false
	for track: int in tracks:
		if not _valid(song, index, track) or not _valid(song, other, track):
			return false
		if song.sections[index].patterns[track] != song.sections[other].patterns[track]:
			return false
	return true


## Whether any of `tracks` of section `index` is shared with another.
static func any_shared(song: Song, index: int, tracks: Array[int]) -> bool:
	for track: int in tracks:
		if is_shared(song, index, track):
			return true
	return false


## Whether two loops play the same: their length and every note alike.
static func same(a: TrackPattern, b: TrackPattern) -> bool:
	if a == b:
		return true
	if a.length != b.length or a.notes.size() != b.notes.size():
		return false
	for at: int in a.notes.size():
		if a.notes[at].to_array() != b.notes[at].to_array():
			return false
	return true


## Every loop of the tracks the song uses (`tracks`, or as `SongTracks.used`
## says: the first set, every song's, and any other with notes) shared in
## the song, in words, the tracks shared by the same sections together:
## "DRUMS, BASS: VERSE, CHORUS.  KEYS: VERSE, DROP" (the eight drums said as
## DRUMS when they go together, EVERY SECTION for a loop in all of more than
## two); "none".
static func summary(song: Song, tracks: Array[int] = []) -> String:
	# The sections' names, by the tracks whose loops they share, in order.
	var by_sections: Dictionary[String, PackedStringArray] = {}
	var said: Dictionary[int, bool] = {}
	for track: int in tracks if not tracks.is_empty() else SongTracks.used(song):
		for index: int in song.sections.size():
			var loop: int = song.sections[index].patterns[track].get_instance_id()
			if said.has(loop):
				continue
			said[loop] = true
			var sharing: PackedInt32Array = sharers(song, index, track)
			if sharing.size() < 2:
				continue
			var names: PackedStringArray = PackedStringArray()
			for other: int in sharing:
				names.append(song.sections[other].name)
			var key: String = ", ".join(names)
			if sharing.size() == song.sections.size() and sharing.size() > 2:
				key = "EVERY SECTION"
			if not by_sections.has(key):
				by_sections[key] = PackedStringArray()
			by_sections[key].append(song.tracks[track].title.to_upper())
	var drums: PackedStringArray = PackedStringArray()
	for track: int in song.drum_tracks():
		drums.append(song.tracks[track].title.to_upper())
	var lines: PackedStringArray = PackedStringArray()
	for key: String in by_sections:
		var titles: PackedStringArray = by_sections[key]
		if Array(drums).all(func(title: String) -> bool: return title in titles):
			var rest: PackedStringArray = PackedStringArray(["DRUMS"])
			for title: String in titles:
				if not title in drums:
					rest.append(title)
			titles = rest
		lines.append("%s: %s" % [", ".join(titles), key])
	return ".  ".join(lines) if not lines.is_empty() else "none"


# --- the song file ---


## What a section's track says in a song file: the name of the first
## section before it whose loop it is, or "" (its own, or the first).
static func shared_name(song: Song, index: int, track: int) -> String:
	if not _valid(song, index, track):
		return ""
	var loop: TrackPattern = song.sections[index].patterns[track]
	for other: int in index:
		if song.sections[other].patterns[track] == loop:
			return song.sections[other].name
	return ""


## Reading a song file: section `index` (the one the song is on) has just
## read its loop of `track` from `entry`; if the entry says it shares an
## earlier section's, the two are made one loop, if they play the same.
## Returns what had to be put right.
static func link(
	song: Song, index: int, track: int, entry: Dictionary, where: String
) -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	if not entry.has(KEY) or not _valid(song, index, track):
		return warnings
	var called: String = str(entry[KEY]).strip_edges().to_upper()
	var other: int = song.index_of_section(called, index)
	var what: String = "%s%s" % [where, song.tracks[track].id]
	if other < 0 or other >= index:
		warnings.append(
			'%s: shares the loop of no section before it called "%s": its own' % [what, called]
		)
		return warnings
	var loop: TrackPattern = song.sections[other].patterns[track]
	if not same(loop, song.sections[index].patterns[track]):
		warnings.append(
			"%s: does not play what %s's loop plays, so it is not shared: its own" % [what, called]
		)
		return warnings
	song.sections[index].patterns[track] = loop
	if song.section == index:
		song.tracks[track].pattern = loop
	return warnings


static func _valid(song: Song, index: int, track: int) -> bool:
	return (
		index >= 0
		and index < song.sections.size()
		and track >= 0
		and track < song.sections[index].patterns.size()
	)
