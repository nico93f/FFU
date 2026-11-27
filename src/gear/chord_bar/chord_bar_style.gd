class_name ChordBarStyle
extends RefCounted
## How the Chord Bar plays the chords it follows: its RHYTHM, its COLOUR,
## how high it sits (HIGH / LOW) and its STRUM. The part it writes is made
## from these alone (`to_part`): roles of the chord (`ChordPart`), never
## pitches, so whatever the chords become, the same rhythm plays them.
##
## A bar of the rhythm is a few hits. On each, the chord's root sounds low
## under the hands (but for STABS, which leave the root to the bass), and
## over it the chord's voices as a keyboard player leads them from chord to
## chord (`ChordPart.voice`, `Chord.voiced`) between the two pitches of its
## height. The strum is nudges: each note of a hit a little later than the
## one under it (or over it, strummed downwards), up to half a step from the
## first to the last.
##
## Data only, like `ChordPart`: the Chord Bar keeps one and gives
## `to_part()` to its song player.

const HOLD: int = 0
const PULSE: int = 1
const STABS: int = 2
const LAZY_TWO: int = 3
const ROLL: int = 4
## What the RHYTHM buttons say, in order.
const RHYTHMS: Array[String] = ["HOLD", "PULSE", "STABS", "LAZY TWO", "ROLL"]
## The hits of a bar of each rhythm: the step, how many steps it is held and
## how hard. HOLD is a chord a bar; PULSE every beat, the one and the three
## leaning; STABS short, off the beat; LAZY TWO the one and the and of two;
## ROLL a chord a bar, rolled slowly a sixteenth a note.
const HITS: Array[Array] = [
	[[0, 16, 84]],
	[[0, 3, 92], [4, 3, 72], [8, 3, 84], [12, 3, 72]],
	[[2, 1, 100], [6, 1, 86], [10, 1, 96], [14, 1, 86]],
	[[0, 4, 90], [6, 6, 78]],
	[[0, 16, 82]],
]
## How much softer than the hit the root is, and the voices under the top
## one: the top voice is the tune of the chords and is played out.
const ROOT_SOFTER: int = 8
const INNER_SOFTER: int = 10
const TOP_SOFTER: int = 2

## Where the hands are, from LOW to HIGH: the lowest and highest pitch the
## voices may take (MIDI). The root goes in the octave under the lowest.
const HEIGHTS: Array[Vector2i] = [
	Vector2i(45, 67), Vector2i(50, 71), Vector2i(55, 76), Vector2i(60, 81), Vector2i(65, 86)
]
const HEIGHT_NAMES: Array[String] = ["LOW", "LOWER", "MIDDLE", "HIGHER", "HIGH"]
const MIDDLE: int = 2
## The widest strum, from the first note of a hit to the last, in hundredths
## of a step (the most a note can be nudged).
const MOST_STRUM: int = Note.MAX_NUDGE
## The words for how a minor key's chords feel, by degree (see `moods`), and
## for a kind of chord where neither a major nor a minor key has one.
const MINOR_MOODS: Array[String] = [
	"HOME", "STRANGE", "BRIGHT", "SAD", "DREAMY", "HOPEFUL", "RISING"
]
const KIND_MOODS: Dictionary[String, String] = {"": "BRIGHT", "m": "SOFT"}

## `moods` for each key it has been asked of, by root and scale.
static var _moods_of: Dictionary[String, Array] = {}

var rhythm: int = HOLD
var colour: StringName = Chord.WARM
## An index into `HEIGHTS`.
var height: int = MIDDLE
## How wide the strum is: 0 (none) to `MOST_STRUM`.
var strum: int = 0
## Low to high (up), or high to low.
var strum_up: bool = true


## The word on each chord button for how its chord feels, chord 1 first. A
## major key's are the Chord Bar design's (`Chord.MOODS`); a minor key's
## chords feel otherwise (its chord 2 is diminished, its chord 3 the bright
## one, its chord 7 leads home). In any other mode a chord takes the word of
## its degree in whichever of the two has the same kind of chord there, or
## else a word for its kind.
static func moods(key: SongKey) -> Array[String]:
	var named: String = "%d %s" % [key.root, key.scale]
	if _moods_of.has(named):
		return _moods_of[named]
	var out: Array[String] = []
	var major: SongKey = SongKey.new(key.root, "major")
	var minor: SongKey = SongKey.new(key.root, "minor")
	for degree: int in Progression.DEGREES:
		var kind: String = Chord.new(key, degree).suffix()
		if degree == 0:
			out.append(Chord.MOODS[0])
		elif kind == Chord.new(major, degree).suffix():
			out.append(Chord.MOODS[degree])
		elif kind == Chord.new(minor, degree).suffix():
			out.append(MINOR_MOODS[degree])
		else:
			out.append(KIND_MOODS.get(kind, "STRANGE"))
	_moods_of[named] = out
	return out


## How many voices the hands play in a colour: three for a plain or floaty
## chord, four for a seventh or a ninth (which leaves the root to the bass).
static func voices_in(chord_colour: StringName) -> int:
	return 4 if chord_colour == Chord.WARM or chord_colour == Chord.LUSH else 3


## The lowest and highest pitch the voices take.
func span() -> Vector2i:
	return HEIGHTS[height]


## Where the root goes: from here up to the octave over it, just under the
## voices.
func root_low() -> int:
	return span().x - SongKey.NOTES_PER_OCTAVE


## Whether the rhythm plays the root low under the chord.
func has_root() -> bool:
	return rhythm != STABS


## How many notes a hit has, the root included.
func notes_per_hit() -> int:
	return voices_in(colour) + (1 if has_root() else 0)


## How late the note `index` of a hit is (0 the lowest), in hundredths of a
## step, of `count` notes: the strum.
func nudge_of(index: int, count: int) -> int:
	if count < 2 or strum <= 0:
		return 0
	var along: float = float(index if strum_up else count - 1 - index) / (count - 1)
	return roundi(strum * along)


## The part the Chord Bar writes: a bar of the rhythm over every chord it
## follows. What it follows (SONG or OWN, and its own chords) is taken from
## `following`, the part that was there, if one is given.
func to_part(following: ChordPart = null) -> ChordPart:
	var part: ChordPart = ChordPart.new()
	if following != null:
		part.source = following.source
		part.own = following.own.copy() if following.own != null else null
	part.colour = colour
	part.voicing = span()
	part.low = root_low()
	part.bars = 1
	var voices: int = voices_in(colour)
	var count: int = notes_per_hit()
	for hit: Array in HITS[rhythm]:
		var at: int = hit[0]
		var held: int = hit[1]
		var hard: int = hit[2]
		for index: int in count:
			# The root first, under the voices, if the rhythm has it.
			var voice: int = index - (1 if has_root() else 0)
			var role: int = ChordPart.ROOT
			var velocity: int = hard - ROOT_SOFTER
			if voice >= 0:
				role = ChordPart.voice(voice)
				velocity = hard - (TOP_SOFTER if voice == voices - 1 else INNER_SOFTER)
			if rhythm == ROLL:
				# A sixteenth a note, the last ones held as long as the first.
				var late: int = index if strum_up else count - 1 - index
				part.add(at + late, role, velocity, held - late)
			else:
				part.add(at, role, velocity, held, Note.MAX_CHANCE, nudge_of(index, count))
	return part


func copy() -> ChordBarStyle:
	var made: ChordBarStyle = ChordBarStyle.new()
	made.rhythm = rhythm
	made.colour = colour
	made.height = height
	made.strum = strum
	made.strum_up = strum_up
	return made


## What a part says of how it was played: its colour and its height, and if
## it is one the Chord Bar wrote (its rhythm can be told from where its hits
## are) its rhythm and strum too, so that the style writes it again. What
## cannot be told is as in `into` (or as a new style has it).
static func read(part: ChordPart, into: ChordBarStyle = null) -> ChordBarStyle:
	var found: ChordBarStyle = into.copy() if into != null else ChordBarStyle.new()
	if part == null:
		return found
	found.colour = part.colour
	var nearest: int = MIDDLE
	for index: int in HEIGHTS.size():
		if absi(HEIGHTS[index].x - part.voicing.x) < absi(HEIGHTS[nearest].x - part.voicing.x):
			nearest = index
	found.height = nearest
	var steps: Array[int] = _steps(part)
	for rhythm_index: int in HITS.size():
		for up: bool in [true, false]:
			var guess: ChordBarStyle = found.copy()
			guess.rhythm = rhythm_index
			guess.strum = 0
			guess.strum_up = up
			if _steps(guess.to_part()) == steps:
				# A roll has no nudges: the strum it had before is kept.
				guess.strum_up = up if rhythm_index == ROLL else _strummed_up(part)
				guess.strum = found.strum if rhythm_index == ROLL else _widest_nudge(part)
				return guess
	return found


## Every step a hit starts on, once each, in order.
static func _steps(part: ChordPart) -> Array[int]:
	var out: Array[int] = []
	for hit: ChordPart.Hit in part.hits:
		if not out.has(hit.step):
			out.append(hit.step)
	out.sort()
	return out


static func _widest_nudge(part: ChordPart) -> int:
	var widest: int = 0
	for hit: ChordPart.Hit in part.hits:
		widest = maxi(widest, hit.nudge)
	return widest


## Whether the low notes of the part's first hit come first.
static func _strummed_up(part: ChordPart) -> bool:
	var lowest: ChordPart.Hit = null
	for hit: ChordPart.Hit in part.hits:
		if hit.step == part.hits[0].step and (lowest == null or hit.role < lowest.role):
			lowest = hit
	return lowest == null or lowest.nudge == 0
