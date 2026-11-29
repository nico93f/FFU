class_name GuideSnapshot
extends RefCounted
## The song as it stood when a step of a strict recipe had been done and
## heard: what "it is yours" is measured against (`far`: how far the player
## has gone from it) and what the put-back key gives back (`restore`).
##
## How far is one number, with the weights at the top to tune: about 0 for
## nothing, under `GuideFollower.BIG_CHANGE` for a tweak (a hit added, a
## knob turned, a little faster), over it for something else (another
## groove, half the hits moved, other chords).

## A track's notes count against at least this many: one hit more on a track
## of four is a tweak, not a quarter of it rewritten.
const NOTES_FLOOR: int = 8
## What one knob of a track's sound turned is worth, and the most a track's
## sound counts for however many knobs a turn of one dial moves.
const KNOB: float = 0.08
const SOUND_MOST: float = 0.3
## Beats a minute that are as much as a whole track rewritten.
const TEMPO_SPAN: float = 24.0
const SWING_WEIGHT: float = 1.0
const KEY_WEIGHT: float = 0.6

var song: Song


func _init(of: Song) -> void:
	song = of.copy()


## How far a song is from this one.
func far(now: Song) -> float:
	var total: float = absf(now.tempo - song.tempo) / TEMPO_SPAN
	total += absf(now.swing - song.swing) * SWING_WEIGHT
	if now.key.root != song.key.root or now.key.scale != song.key.scale:
		total += KEY_WEIGHT
	var ours: PackedInt32Array = song.progression.chords
	var theirs: PackedInt32Array = now.progression.chords
	var bars: int = maxi(ours.size(), theirs.size())
	var other: int = absi(ours.size() - theirs.size())
	for bar: int in mini(ours.size(), theirs.size()):
		if ours[bar] != theirs[bar]:
			other += 1
	total += float(other) / float(maxi(bars, 1))
	for index: int in song.set_tracks():
		if index < now.tracks.size():
			total += _track_far(song.tracks[index], now.tracks[index])
	return total


## Put a song player's song back to this: the first set's tracks (notes,
## sound, length) on the next bar line, with the tempo and the swing; the
## key and the chords at once.
func restore(music: SongPlayer) -> void:
	var now: Song = music.song
	if now.key.root != song.key.root or now.key.scale != song.key.scale:
		music.set_key(song.key.root, song.key.scale)
	if now.progression.chords != song.progression.chords:
		music.set_progression(Progression.new(Array(song.progression.chords)))
	var tracks: Array[int] = []
	for index: int in song.set_tracks():
		if not music.is_handing_over(index):
			tracks.append(index)
	music.hand_over(song.copy(), tracks, SongPlayer.NEXT_BAR, PackedStringArray(["tempo", "swing"]))


func _track_far(was: Track, is_now: Track) -> float:
	var before: Dictionary[int, bool] = _cells(was)
	var after: Dictionary[int, bool] = _cells(is_now)
	var other: int = 0
	for cell: int in before:
		if not after.has(cell):
			other += 1
	for cell: int in after:
		if not before.has(cell):
			other += 1
	var notes: float = float(other) / float(maxi(maxi(before.size(), after.size()), NOTES_FLOOR))
	var knobs: int = 0
	for knob: String in is_now.params:
		if knob in SongFacts.MIX_KNOBS:
			continue
		if absf(is_now.params[knob] - float(was.params.get(knob, is_now.params[knob]))) > 0.0005:
			knobs += 1
	return minf(notes, 1.0) + minf(knobs * KNOB, SOUND_MOST)


## A track's notes as numbers: where and what pitch.
func _cells(track: Track) -> Dictionary[int, bool]:
	var cells: Dictionary[int, bool] = {}
	for note: Note in track.notes:
		if note.step < track.length:
			cells[note.step * 256 + note.pitch] = true
	return cells
