class_name SoundPhrase
extends RefCounted
## A short phrase that shows a sound off on a synthesizer's SOUNDS page
## (iteration 15, package D), when the loop cannot: it is stopped, or the
## synthesizer's track has no notes in it (or is muted). A bar at the song's
## tempo, in its key, in the register and the manner of the sound's sort: a
## bass line low, chords for keys and organs, stabs for chord sounds and
## brass, a held chord for a pad, an arpeggio for plucks and mallets, a
## little tune for a lead. Played with `preview_note` (never recorded),
## once; while the loop plays it starts on the next beat.

## Each phrase: notes as [step, degrees of the key from its root, length in
## steps, velocity]; by the sort of sound (`SoundFamilies.sort_of`).
const PHRASES: Dictionary[String, Array] = {
	"bass":
	[
		[0, [0], 3, 112],
		[3, [0], 1, 90],
		[6, [0], 2, 100],
		[8, [4], 3, 108],
		[11, [7], 2, 96],
		[14, [4], 2, 100],
	],
	"keys": [[0, [0, 2, 4], 7, 100], [8, [3, 5, 7], 7, 96]],
	"organ": [[0, [0, 2, 4], 6, 100], [6, [0, 2, 4], 2, 90], [8, [3, 5, 7], 7, 96]],
	"chords":
	[
		[0, [0, 2, 4], 2, 110],
		[3, [0, 2, 4], 2, 96],
		[6, [0, 2, 4], 2, 104],
		[10, [3, 5, 7], 2, 100],
		[12, [3, 5, 7], 3, 110],
	],
	"brass": [[0, [0, 2, 4], 3, 112], [6, [0, 2, 4], 2, 100], [8, [4, 6, 8], 7, 116]],
	"pad": [[0, [0, 2, 4, 6], 15, 96]],
	"pluck":
	[
		[0, [0], 2, 108],
		[2, [2], 2, 96],
		[4, [4], 2, 100],
		[6, [7], 2, 104],
		[8, [4], 2, 96],
		[10, [2], 2, 100],
		[12, [4], 2, 96],
		[14, [7], 2, 108],
	],
	"lead":
	[
		[0, [4], 3, 110],
		[3, [5], 1, 96],
		[4, [4], 2, 104],
		[6, [2], 2, 100],
		[8, [0], 4, 112],
		[12, [1], 2, 96],
		[14, [2], 2, 100],
	],
}
## The sorts that play another's phrase: a choir sings a pad's held chord.
const LIKE: Dictionary[String, String] = {
	"mallet": "pluck", "choir": "pad", SoundFamilies.OTHER: "keys"
}
## The lowest pitch a phrase's root may be, by sort: the bass two octaves
## under middle C, a lead an octave over the chords.
const LOWEST: Dictionary[String, int] = {
	"bass": 36,
	"keys": 55,
	"organ": 55,
	"chords": 55,
	"brass": 55,
	"pad": 55,
	"pluck": 60,
	"mallet": 67,
	"lead": 67,
}
const STEPS: int = Song.STEPS_PER_BAR

## Whether it is playing (waiting for its first note counts).
var playing: bool = false
## The sort whose phrase it is playing.
var sort: String = ""

var _music: SongPlayer
var _track: int = -1
## The notes, as [step, pitches, length, velocity], and the next to play.
var _notes: Array[Array] = []
var _next: int = 0
## How far into the phrase it is, in steps (below 0 while it waits for the
## beat).
var _at: float = 0.0


## The phrase of a sort, in a key: [step, pitches, length, velocity] each.
static func notes_of(of_sort: String, key: SongKey) -> Array[Array]:
	var played: String = LIKE.get(of_sort, of_sort)
	if not PHRASES.has(played):
		played = "keys"
	var lowest: int = LOWEST.get(of_sort, LOWEST.get(played, 60))
	var root: int = lowest + posmod(key.root - lowest, SongKey.NOTES_PER_OCTAVE)
	var scale: PackedInt32Array = key.pitches(root, root + 3 * SongKey.NOTES_PER_OCTAVE)
	var made: Array[Array] = []
	for note: Array in PHRASES[played]:
		var pitches: PackedInt32Array = PackedInt32Array()
		for degree: int in note[1]:
			pitches.append(scale[mini(degree, scale.size() - 1)])
		made.append([note[0], pitches, note[2], note[3]])
	return made


## Play the phrase of a sort on a track, from the start: at once, or with
## the loop playing on its next beat.
func start(plays: SongPlayer, track: int, of_sort: String) -> void:
	_music = plays
	_track = track
	sort = of_sort
	_notes = notes_of(of_sort, plays.song.key)
	_next = 0
	_at = 0.0
	if plays.playing:
		_at = -(1.0 - plays.beat_phase) * Song.STEPS_PER_BEAT
	playing = true


func stop() -> void:
	playing = false
	_notes.clear()


## Moved on by the game's time: the notes that are due are played.
func update(delta: float) -> void:
	if not playing or _music == null:
		return
	_at += delta * _music.song.tempo / 60.0 * Song.STEPS_PER_BEAT
	while _next < _notes.size() and _at >= float(_notes[_next][0]):
		var note: Array = _notes[_next]
		for pitch: int in note[1]:
			_music.preview_note(_track, pitch, note[3], note[2])
		_next += 1
	if _next >= _notes.size() and _at >= STEPS:
		playing = false
