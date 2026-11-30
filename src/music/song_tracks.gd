class_name SongTracks
extends RefCounted
## Which of the engine's tracks a song uses (iteration 15, package D2): the
## one list the studio's laptop (its chords page, ARRANGE's words), FROM A
## LOOP, the guided recipes and the god mode panel take a song's tracks
## from, so that a synthesizer more is known everywhere by its track alone.
##
## Every song plays the first set (its eight drums, the bass, the keys and
## the lead). The other sets are the stage's second instruments' and the
## studio's synthesizers past three (SYNTH 4 plays `keys_3`): a song uses a
## track of another set when it has a note there in any section, or when a
## synthesizer of its song player plays it, empty or not
## (`SongPlayer.synthesizers`, which the studio sets from its line-up,
## `StudioSynths.lineup`). Ask the song player (`SongPlayer.tracks_used`,
## `synths_used`), which passes its synthesizers on.


## The synth tracks a song uses, in the engine's order: the first set's
## three, those in `synthesizers` (by index), and any other with a note in
## any section.
static func synths(song: Song, synthesizers: Array[int] = []) -> Array[int]:
	var found: Array[int] = []
	for index: int in used(song, synthesizers):
		if not song.tracks[index].is_drum():
			found.append(index)
	return found


## Every track a song uses, in the engine's order: the first set's (its
## eight drums and three synths), those in `synthesizers`, and any other
## with a note in any section.
static func used(song: Song, synthesizers: Array[int] = []) -> Array[int]:
	var found: Array[int] = []
	for index: int in song.tracks.size():
		if song.tracks[index].set_index == 0 or index in synthesizers or has_notes(song, index):
			found.append(index)
	return found


## Whether a track has a note in any section of the song.
static func has_notes(song: Song, track: int) -> bool:
	for here: Section in song.sections:
		if track < here.patterns.size() and not here.patterns[track].is_empty():
			return true
	return false
