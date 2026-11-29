class_name Progression
extends RefCounted
## A chord progression: one chord a bar, one to four bars, each chord a
## degree of the song's key (0 is the key's own chord, the one the player
## sees as chord 1; 6 is chord 7). It holds no pitches: change the key and
## every chord moves with it. `Chord` turns a degree into names, notes and
## voicings.
##
## The song has one (`Song.progression`, changed through
## `SongPlayer.set_progression` and `set_chord`), and an easy instrument on
## OWN has one of its own (`ChordPart.own`). Like a track, it loops from the
## top of the song: the chord of a bar of the song is `at(bar)`.
##
## Data only: nothing here tells the engine or the world.

## The most bars a progression has: four, as a pattern had until loops of
## eight bars (iteration 15, package A). A progression shorter than a loop
## goes round under it, as a track shorter than the song does; the laptop's
## chords page, the easy instruments' CHORD PROGRESSION parts and their parts
## are laid out for four.
const MOST: int = 4
## How many chords a key offers: the seven built on its notes.
const DEGREES: int = 7

## The degree of each bar, 0 to 6.
var chords: PackedInt32Array = PackedInt32Array([0])


## A progression of these degrees, a bar each (one to `MOST`; each is
## wrapped into 0 to 6). None at all is one bar of chord 1.
func _init(degrees: Array = [0]) -> void:
	chords = PackedInt32Array()
	for degree: Variant in degrees.slice(0, MOST):
		chords.append(posmod(int(degree), DEGREES))
	if chords.is_empty():
		chords.append(0)


## How many bars it is.
func size() -> int:
	return chords.size()


## The degree of the chord on a bar of the song, counted from 0 at its top:
## the progression loops like a track.
func at(bar: int) -> int:
	return chords[posmod(bar, chords.size())]


## The same with one bar's chord changed. A bar past the end makes it
## longer (to at most `MOST` bars), the new bars repeating it from its top
## the way a pattern made longer does, so nothing changes but that bar.
func with_chord(bar: int, degree: int) -> Progression:
	var made: Progression = copy()
	var place: int = clampi(bar, 0, MOST - 1)
	while made.chords.size() <= place:
		made.chords.append(made.chords[made.chords.size() - chords.size()])
	made.chords[place] = posmod(degree, DEGREES)
	return made


## The same made `bars` long (1 to `MOST`): cut short, or made longer by
## repeating it from its top.
func resized(bars: int) -> Progression:
	var made: Progression = Progression.new()
	made.chords.clear()
	for bar: int in clampi(bars, 1, MOST):
		made.chords.append(at(bar))
	return made


func copy() -> Progression:
	return Progression.new(Array(chords))


func same_as(other: Progression) -> bool:
	return other != null and chords == other.chords


## Whether it is what a song without one has: one bar of chord 1.
func is_plain() -> bool:
	return chords.size() == 1 and chords[0] == 0


## As written in a song file: the degrees, a bar each.
func to_array() -> Array[int]:
	var out: Array[int] = []
	out.assign(Array(chords))
	return out


## Read from a song file: a list of one to four degrees. Null if it is not
## one.
static func read(value: Variant) -> Progression:
	if not value is Array or (value as Array).is_empty() or (value as Array).size() > MOST:
		return null
	for degree: Variant in value:
		if not (degree is float or degree is int) or roundi(degree) < 0:
			return null
		if roundi(degree) >= DEGREES:
			return null
	var degrees: Array = []
	for degree: Variant in value:
		degrees.append(roundi(degree))
	return Progression.new(degrees)


func _to_string() -> String:
	return "Progression%s" % [Array(chords)]
