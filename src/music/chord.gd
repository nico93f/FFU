class_name Chord
extends RefCounted
## One of the seven chords of a key, the one built on a degree of it, in a
## colour: what it is called (with the key's own letters: Dm7, Bbmaj9,
## F#m7b5), which notes it has, its colour on the gear, and how a keyboard
## player would voice it after the chord before.
##
## Every piece of gear reads chords from here, so chord 2 is the same colour
## and the same name everywhere: on the laptop, on every CHORD PROGRESSION
## part (`GearProgression`), on the Chord Bar's buttons, on any screen.
## `COLORS` is that one place.
##
## A colour is how full the chord is, which the instrument chooses (the
## Chord Bar's COLOUR): `PLAIN` three notes, `WARM` a seventh, `LUSH` a ninth
## (and no root in the hands: the bass has it), `FLOATY` no third. A ninth
## that would grind (a half step over the root, as on chord 3 or 7 of a major
## key) is left out, so `LUSH` on chord 3 of C major is Em7.
##
## Data only, and cheap to make: `Chord.new(Music.song.key, 1, Chord.WARM)`.

const PLAIN: StringName = &"plain"
const WARM: StringName = &"warm"
const LUSH: StringName = &"lush"
const FLOATY: StringName = &"floaty"
const COLOURS: Array[StringName] = [PLAIN, WARM, LUSH, FLOATY]

## The colour of each chord, by degree (chord 1 first), the same on every
## piece of gear and screen: warm for the bright chords, cool for the soft
## ones, all far enough apart in hue to be told apart when lit on dark gear,
## under the studio's warm lamps and from across the room.
const COLORS: Array[Color] = [
	Color(1.0, 0.86, 0.2),  # 1 gold
	Color(0.24, 0.88, 0.8),  # 2 aqua
	Color(0.7, 0.58, 1.0),  # 3 lavender
	Color(0.47, 0.88, 0.4),  # 4 green
	Color(1.0, 0.34, 0.2),  # 5 orange-red
	Color(0.33, 0.58, 1.0),  # 6 blue
	Color(0.94, 0.38, 0.84),  # 7 magenta
]
## A word for how each chord of a major key feels, by degree, as the Chord
## Bar's design has them. (In a minor key the same degree feels otherwise:
## whoever shows a word chooses.)
const MOODS: Array[String] = ["HOME", "SOFT", "DREAMY", "HOPEFUL", "TENSE", "SAD", "STRANGE"]

## Scale steps above the root, for `step`: the chord's notes stacked in
## thirds are steps 0, 2, 4, 6 and 8.
const ROOT: int = 0
const THIRD: int = 2
const FIFTH: int = 4
const SEVENTH: int = 6
const NINTH: int = 8

## Every order of so many voices, for `movement`, made once.
static var _order_cache: Dictionary[int, Array] = {}

var key: SongKey
## 0 to 6: chord 1 to chord 7.
var degree: int
var colour: StringName


func _init(
	in_key: SongKey = SongKey.new(), on_degree: int = 0, with_colour: StringName = PLAIN
) -> void:
	key = in_key
	degree = posmod(on_degree, Progression.DEGREES)
	colour = with_colour if with_colour in COLOURS else PLAIN


## The colour of a chord by its degree, for whatever draws one.
static func color_of(chord_degree: int) -> Color:
	return COLORS[posmod(chord_degree, COLORS.size())]


## What the player calls it: 1 to 7.
func number() -> int:
	return degree + 1


func color() -> Color:
	return COLORS[degree]


func mood() -> String:
	return MOODS[degree]


## The pitch class of its root, 0 (C) to 11.
func root() -> int:
	return posmod(key.root + int(key.harmony_intervals()[degree]), SongKey.NOTES_PER_OCTAVE)


## Its root as the key writes it: "Bb", "F#".
func root_name() -> String:
	return key.spelled()[degree]


## Semitones from its root up to the note of the key `steps` steps above it
## (below for a negative number): `step(THIRD)` is 3 on a minor chord, 4 on
## a major one; `step(7)` is 12.
func step(steps: int) -> int:
	var intervals: Array = key.harmony_intervals()
	var target: int = degree + steps
	var octaves: int = floori(target / float(intervals.size()))
	var within: int = target - octaves * intervals.size()
	return int(intervals[within]) + 12 * octaves - int(intervals[degree])


## The scale steps above the root that it is made of, in its colour, lowest
## first: `[0, 2, 4]` for a plain chord, `[0, 2, 4, 6]` warm, `[0, 2, 4, 6,
## 8]` lush, `[0, 1, 4]` (or `[0, 3, 4]`) floaty.
func steps() -> PackedInt32Array:
	match colour:
		WARM:
			return PackedInt32Array([ROOT, THIRD, FIFTH, SEVENTH])
		LUSH:
			if _sweet_ninth():
				return PackedInt32Array([ROOT, THIRD, FIFTH, SEVENTH, NINTH])
			return PackedInt32Array([ROOT, THIRD, FIFTH, SEVENTH])
		FLOATY:
			if step(FIFTH) != 7:
				# No pure fifth to float on (chord 7): stacked fourths.
				return PackedInt32Array([ROOT, 3, SEVENTH])
			return PackedInt32Array([ROOT, 1 if step(1) == 2 else 3, FIFTH])
	return PackedInt32Array([ROOT, THIRD, FIFTH])


## Its notes as semitones above its root, lowest first: a warm D minor is
## `[0, 3, 7, 10]`.
func intervals() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for steps_up: int in steps():
		out.append(step(steps_up))
	return out


## Its notes as pitch classes, root first.
func tones() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for semitones: int in intervals():
		out.append(posmod(root() + semitones, SongKey.NOTES_PER_OCTAVE))
	return out


## Its notes as the key writes them, root first: `["D", "F", "A", "C"]`.
func note_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for steps_up: int in steps():
		out.append(key.spelled()[posmod(degree + steps_up, Progression.DEGREES)])
	return out


## What the hands play over the bass, as pitch classes: its notes, but for a
## lush chord with a ninth the root is left to the bass (a keyboard player's
## rootless voicing: third, fifth, seventh, ninth).
func upper() -> PackedInt32Array:
	var all: PackedInt32Array = tones()
	if colour == LUSH and all.size() == 5:
		return all.slice(1)
	return all


## Its name: the root as the key writes it and what kind of chord it is.
## "C", "Dm", "Bdim", "Cmaj7", "G7", "Bm7b5", "Dm9", "Gsus2", "Caug".
func name() -> String:
	return root_name() + suffix()


## Its name without the root: "m7", "maj9", "".
func suffix() -> String:
	var semis: PackedInt32Array = intervals()
	var has: Callable = func(value: int) -> bool: return value in semis
	var third: int = 4 if has.call(4) else (3 if has.call(3) else 0)
	var fifth: int = 7 if has.call(7) else (6 if has.call(6) else (8 if has.call(8) else 0))
	var seventh: int = 11 if has.call(11) else (10 if has.call(10) else (9 if has.call(9) else 0))
	var ninth: int = 14 if has.call(14) else (13 if has.call(13) else 0)
	var sus: String = ""
	if third == 0:
		sus = "sus2" if has.call(2) else ("sus4" if has.call(5) else "")
	return _named(third, fifth, seventh, ninth, sus)


## The upper notes voiced as close to `previous` as they go, within `low`
## to `high` (MIDI pitches, both included), lowest first: the voice leading
## a keyboard player does without thinking. Each candidate is a close stack
## in any inversion, or with its second voice from the top dropped an
## octave; the one chosen moves its notes the least from the chord before
## (the top voice counted twice, for it is the one heard), keeps away from
## muddy seconds low down, and does not wander off from the middle of the
## range. With nothing before it, the one nearest the middle. Empty if
## nothing fits.
func voiced(previous: PackedInt32Array, low: int, high: int) -> PackedInt32Array:
	var best: PackedInt32Array = PackedInt32Array()
	var best_cost: float = INF
	for candidate: PackedInt32Array in _candidates(upper(), low, high):
		var cost: float = _cost(candidate, previous, (low + high) / 2.0)
		if cost < best_cost - 0.0001:
			best = candidate
			best_cost = cost
	return best


## Its root at `low` or the first above it: the root placed in a register
## an octave wide.
func root_pitch(low: int) -> int:
	return low + posmod(root() - low, SongKey.NOTES_PER_OCTAVE)


## The pitches of every note it has, its root at or above `low`, stacked
## upwards: for a small keyboard on a screen.
func pitches(low: int) -> PackedInt32Array:
	var bottom: int = root_pitch(low)
	var out: PackedInt32Array = PackedInt32Array()
	for semitones: int in intervals():
		out.append(bottom + semitones)
	return out


func same_as(other: Chord) -> bool:
	return (
		other != null
		and other.degree == degree
		and other.colour == colour
		and other.key.same_as(key)
	)


func _to_string() -> String:
	return "Chord(%d %s)" % [number(), name()]


# --- inside ---


## Whether its ninth is a whole step over the root (it is not on chord 3 or
## 7 of a major key, where it would be a half step and grind).
func _sweet_ninth() -> bool:
	return posmod(step(NINTH), SongKey.NOTES_PER_OCTAVE) == 2


static func _named(third: int, fifth: int, seventh: int, ninth: int, sus: String) -> String:
	var minor: bool = third == 3
	var top: String = "9" if ninth == 14 else "7"
	var flat_nine: String = "b9" if ninth == 13 else ""
	if seventh == 0:
		if not sus.is_empty():
			return sus + ("b5" if fifth == 6 else "")
		if minor:
			return "dim" if fifth == 6 else "m"
		return "aug" if fifth == 8 else ""
	if not sus.is_empty() or third == 0:
		var lifted: String = sus if not sus.is_empty() else "sus4"
		return ("maj" if seventh == 11 else "") + top + lifted
	if seventh == 9:
		return "dim7"
	if minor:
		if fifth == 6:
			return "m" + top + "b5" + flat_nine
		if seventh == 11:
			return "m(maj%s)" % top
		return "m" + top + flat_nine
	if seventh == 11:
		return "maj" + top + ("#5" if fifth == 8 else "")
	return top + ("#5" if fifth == 8 else "") + flat_nine


## Every voicing of these pitch classes within the range: each inversion as
## a close stack, and for four notes or more the same with its second voice
## from the top an octave down.
static func _candidates(classes: PackedInt32Array, low: int, high: int) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	var count: int = classes.size()
	if count == 0:
		return found
	for inversion: int in count:
		for bottom: int in range(low, high + 1):
			if posmod(bottom, SongKey.NOTES_PER_OCTAVE) != classes[inversion]:
				continue
			var stack: PackedInt32Array = PackedInt32Array([bottom])
			for next: int in range(1, count):
				var pitch: int = stack[stack.size() - 1] + 1
				while (
					posmod(pitch, SongKey.NOTES_PER_OCTAVE) != classes[(inversion + next) % count]
				):
					pitch += 1
				stack.append(pitch)
			if stack[stack.size() - 1] <= high:
				found.append(stack)
			if count >= 4:
				var dropped: PackedInt32Array = stack.duplicate()
				dropped[count - 2] -= 12
				dropped.sort()
				if dropped[0] >= low and dropped[count - 1] <= high:
					found.append(dropped)
	return found


## How far the voices of one voicing move to make another, in semitones in
## all: each voice going where it has least to go, over every way of pairing
## them (for as many voices on both sides; otherwise each note to the
## nearest on the other side and back, halved).
static func movement(from: PackedInt32Array, to: PackedInt32Array) -> int:
	if from.is_empty() or to.is_empty():
		return 0
	if from.size() != to.size() or from.size() > 5:
		var both: int = 0
		for pitch: int in to:
			both += _nearest(pitch, from)
		for pitch: int in from:
			both += _nearest(pitch, to)
		return both / 2
	var least: int = 1000000
	for order: PackedInt32Array in _orders(from.size()):
		var moved: int = 0
		for index: int in from.size():
			moved += absi(from[index] - to[order[index]])
		least = mini(least, moved)
	return least


## Every order of 0 to `count` - 1.
static func _orders(count: int) -> Array:
	if _order_cache.has(count):
		return _order_cache[count]
	var out: Array = [PackedInt32Array()]
	for place: int in count:
		var longer: Array = []
		for order: PackedInt32Array in out:
			for item: int in count:
				if not item in order:
					var grown: PackedInt32Array = order.duplicate()
					grown.append(item)
					longer.append(grown)
		out = longer
	_order_cache[count] = out
	return out


static func _nearest(pitch: int, among: PackedInt32Array) -> int:
	var nearest: int = 127
	for other: int in among:
		nearest = mini(nearest, absi(pitch - other))
	return nearest


## What a voicing costs after `previous`: how far its notes move, the top
## one twice; seconds low down; and how far it is from the middle.
static func _cost(voicing: PackedInt32Array, previous: PackedInt32Array, middle: float) -> float:
	var cost: float = 0.0
	var mean: float = 0.0
	for pitch: int in voicing:
		mean += pitch
	mean /= voicing.size()
	if previous.is_empty():
		cost += absf(mean - middle) * 2.0
	else:
		cost += movement(previous, voicing)
		cost += absi(voicing[voicing.size() - 1] - previous[previous.size() - 1])
		cost += absf(mean - middle) * 0.35
	# Seconds below the lowest a keyboard player lets them go (a half step
	# under G3, a whole step under E3) are mud; higher up a half step is
	# only a little rub.
	for index: int in range(1, voicing.size()):
		var gap: int = voicing[index] - voicing[index - 1]
		var under: int = voicing[index - 1]
		if (gap == 1 and under < 55) or (gap == 2 and under < 52):
			cost += 6.0
		elif gap == 1:
			cost += 1.0
	# Ties go to the lower top note, so the choice never depends on order.
	return cost + voicing[voicing.size() - 1] * 0.001
