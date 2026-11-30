class_name ChoirStyle
extends RefCounted
## How the Mouth Choir sings the song's chords (iteration 16, package G): its
## SING rhythm, how many MOUTHS sing and its SIZE. What it writes is made from
## these alone (`to_part`): roles of the chord (`ChordPart`), rendered over
## the song's chords as they are when it writes, as the Chord Bar's style is.
##
## Five heads, five voices: the chord's root low, under the chord as a
## seventh (WARM: root, third, fifth and seventh) voiced as a keyboard player
## leads it from bar to bar (`Chord.voiced`) within the SIZE's span. With
## fewer MOUTHS the lowest go quiet first: four leave the root to the bass,
## one sings only the top voice, the tune of the chords.
##
## Data only: the Mouth Choir keeps one and writes what `to_part()` renders
## into its synthesizer.

const HOLD: int = 0
const PULSE: int = 1
const STABS: int = 2
const CHOP: int = 3
## What the SING pads say, in order.
const RHYTHMS: Array[String] = ["HOLD", "PULSE", "STABS", "CHOP"]
## The hits of a bar of each: the step, how many steps it is held and how
## hard. HOLD is the chord sung out a bar; PULSE every beat, the one and the
## three leaning; STABS short, off the beat; CHOP a house vocal's chop, the
## one, the and of one, the and of two, three and the and of three.
const HITS: Array[Array] = [
	[[0, 16, 84]],
	[[0, 3, 92], [4, 3, 74], [8, 3, 86], [12, 3, 74]],
	[[2, 1, 100], [6, 1, 86], [10, 1, 96], [14, 1, 86]],
	[[0, 2, 100], [3, 2, 84], [6, 2, 94], [10, 1, 86], [12, 2, 96]],
]
## How much softer than the hit the root is, and the inner voices: the top
## one is the tune and is sung out.
const ROOT_SOFTER: int = 8
const INNER_SOFTER: int = 10
const TOP_SOFTER: int = 2
## The heads, and so the most voices.
const VOICES: int = 5
## The chords' colour: a seventh, so that five heads sing five notes.
const COLOUR: StringName = Chord.WARM
## SIZE, from TINY (high, squeaky) to GIANT (low, a cathedral): the lowest
## and highest pitch the four upper voices take (MIDI); the root goes in the
## octave under the lowest.
const SIZES: Array[Vector2i] = [
	Vector2i(64, 84), Vector2i(60, 79), Vector2i(55, 74), Vector2i(50, 69), Vector2i(45, 64)
]
const SIZE_NAMES: Array[String] = ["TINY", "SMALL", "MIDDLE", "BIG", "GIANT"]
const MIDDLE: int = 2

var rhythm: int = HOLD
## How many heads sing, 1 to `VOICES`.
var mouths: int = VOICES
## An index into `SIZES`.
var size: int = MIDDLE


## The lowest and highest pitch the upper voices take.
func span() -> Vector2i:
	return SIZES[size]


## Where the root goes: from here up to the octave over it.
func root_low() -> int:
	return span().x - SongKey.NOTES_PER_OCTAVE


## The roles sung, lowest first: the root, then the four voices; the top
## `mouths` of them.
func roles() -> Array[int]:
	var all: Array[int] = [ChordPart.ROOT]
	for voice: int in VOICES - 1:
		all.append(ChordPart.voice(voice))
	return all.slice(VOICES - clampi(mouths, 1, VOICES))


## How the Mouth Choir writes: a bar of the rhythm, as roles of the chord, to
## be rendered over every chord of the song (`ChordPart.render`).
func to_part() -> ChordPart:
	var part: ChordPart = ChordPart.new()
	part.colour = COLOUR
	part.voicing = span()
	part.low = root_low()
	part.bars = 1
	var sung: Array[int] = roles()
	for hit: Array in HITS[rhythm]:
		for index: int in sung.size():
			var role: int = sung[index]
			var softer: int = INNER_SOFTER
			if index == sung.size() - 1:
				softer = TOP_SOFTER
			elif role == ChordPart.ROOT:
				softer = ROOT_SOFTER
			part.add(hit[0], role, int(hit[2]) - softer, hit[1])
	return part


## The pitches a chord of the key is sung with now, lowest first: as a SING
## press would write it, led from `previous` (the voices sung before).
func pitches_of(chord: Chord, previous: PackedInt32Array) -> PackedInt32Array:
	var voiced: PackedInt32Array = chord.voiced(previous, span().x, span().y)
	var all: PackedInt32Array = PackedInt32Array([chord.root_pitch(root_low())])
	all.append_array(voiced)
	return all.slice(maxi(all.size() - clampi(mouths, 1, VOICES), 0))


func copy() -> ChoirStyle:
	var made: ChoirStyle = ChoirStyle.new()
	made.rhythm = rhythm
	made.mouths = mouths
	made.size = size
	return made


## What a track's notes say of how they were sung, as far as the notes tell
## it: the rhythm, how many sing at once, and the size whose span the top
## voice sits in. The rest as in `into`. For a song loaded: the Mouth Choir's
## pads show what its synthesizer plays.
static func heard(song: Song, track: int, into: ChoirStyle) -> ChoirStyle:
	var found: ChoirStyle = into.copy()
	if track < 0 or track >= song.tracks.size() or song.tracks[track].is_empty():
		return found
	var item: Track = song.tracks[track]
	var rhythm_found: int = rhythm_heard(item)
	if rhythm_found < 0:
		return found
	found.rhythm = rhythm_found
	var first: Array[Note] = item.notes_at(item.notes[0].step)
	found.mouths = clampi(first.size(), 1, VOICES)
	var top: int = 0
	for note: Note in first:
		top = maxi(top, note.pitch)
	var best: int = found.size
	var nearest: int = 128
	for index: int in SIZES.size():
		var room: int = SIZES[index].y - top
		if room >= 0 and room < nearest:
			nearest = room
			best = index
	found.size = best
	return found


## Which SING rhythm a track's notes are in, or -1: every bar of its loop
## starts its notes on exactly the steps that rhythm's hits are on.
static func rhythm_heard(item: Track) -> int:
	if item == null or item.is_empty():
		return -1
	var bars: int = ceili(item.length / float(Song.STEPS_PER_BAR))
	var each: Array = []
	for bar: int in bars:
		var starts: Array = []
		for note: Note in item.notes:
			var at: int = note.step - bar * Song.STEPS_PER_BAR
			if note.step < item.length and at >= 0 and at < Song.STEPS_PER_BAR:
				if not at in starts:
					starts.append(at)
		starts.sort()
		each.append(starts)
	for index: int in HITS.size():
		var steps: Array = []
		for hit: Array in HITS[index]:
			steps.append(hit[0])
		if each.all(func(starts: Array) -> bool: return starts == steps):
			return index
	return -1
