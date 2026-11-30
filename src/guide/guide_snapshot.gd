class_name GuideSnapshot
extends RefCounted
## The song as it stood when a strict recipe's loop was built (its last step
## landed): what the put-back key gives back (`restore`).

var song: Song


func _init(of: Song) -> void:
	song = of.copy()


## Put a song player's song back to this: the tracks either uses (the first
## set's, every synthesizer's, any other with notes in either: notes, sound,
## length) with the tempo and the swing, on the next bar line (at once while
## the loop is stopped); the key and the chords at once. Returns the
## handover's id (`SongPlayer.handed_over` says when it has landed), or -1 if
## nothing could be handed over.
func restore(music: SongPlayer) -> int:
	var now: Song = music.song
	if now.key.root != song.key.root or now.key.scale != song.key.scale:
		music.set_key(song.key.root, song.key.scale)
	if now.progression.chords != song.progression.chords:
		music.set_progression(Progression.new(Array(song.progression.chords)))
	var used: Array[int] = music.tracks_used()
	for index: int in SongTracks.used(song):
		if not index in used:
			used.append(index)
	var tracks: Array[int] = []
	for index: int in used:
		if not music.is_handing_over(index):
			tracks.append(index)
	tracks.sort()
	if tracks.is_empty():
		return -1
	var settings: PackedStringArray = PackedStringArray(["tempo", "swing"])
	return music.hand_over(song.copy(), tracks, SongPlayer.NEXT_BAR, settings)
