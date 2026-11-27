class_name CrankArp
extends RefCounted
## What the Crank plays, as data: the notes of each bar's chord one after
## another in a shape, at a rate, over one to three octaves, each held for a
## share of the time to the next (the gate); or pins set by hand on its
## drum. It writes itself as a `ChordPart` (`part`): roles of the chord, not
## pitches, so whatever it plays follows the chords it is given, and a
## recording of it keeps following them.
##
## The notes it climbs through are the chord's root, third, fifth and
## seventh in each octave from the root up: the rows of the pin drum, from
## the lowest (`ROWS` in all, `rows()` of them in its range). The root sits
## from `LOW` up, as a part places roots.
##
## Each bar starts its shape again from the beginning, so every chord begins
## where the shape does (UP on its root, DOWN on its top). DICE is a new
## order of the notes for every bar of the chords, thrown again each time it
## is chosen (`throw`): the chords stay as they are. PINS is the player's own
## bar of sixteen steps, a pin a row and a step, played over every chord.
##
## The rates that are triplets (1/8T, 1/16T) do not fall on the song's grid
## of sixteenths: a note there is written on the nearest step and nudged off
## it by the third of a step it is out (a note's nudge is in hundredths of a
## step, so it lands within a hundredth of a step, a millisecond at 120
## BPM). At 1/16T two notes share a step, one early and one late.

enum Shape { UP, DOWN, UP_DOWN, BOUNCE, DICE, PINS }

## What the SHAPE lever and RATE say, in order.
const SHAPES: Array[String] = ["UP", "DOWN", "UP-DOWN", "BOUNCE", "DICE", "PINS"]
const RATES: Array[String] = ["1/4", "1/8", "1/8T", "1/16", "1/16T"]
## Steps from one note to the next at each rate.
const SPACINGS: Array[float] = [4.0, 2.0, 4.0 / 3.0, 1.0, 2.0 / 3.0]
## The notes of the chord in an octave, as roles: root, third, fifth,
## seventh.
const TONES: Array[int] = [ChordPart.ROOT, ChordPart.THIRD, ChordPart.FIFTH, ChordPart.SEVENTH]
const MOST_OCTAVES: int = 3
## The rows of the pin drum: every note of three octaves.
const ROWS: int = 12
## Where its roots go: from C4 up to the B above.
const LOW: int = 60
## Velocity of a note on the beat, and of the others.
const ACCENT: int = 100
const SOFT: int = 78
## A bar of pins is this many steps.
const PIN_STEPS: int = Song.STEPS_PER_BAR
## How long a note is held at the shortest and the longest gate, against
## the time to the next note.
const SHORTEST: float = 0.25
const LONGEST: float = 2.0

var shape: Shape = Shape.UP
## Which of `RATES`.
var rate: int = 1
## 1 to `MOST_OCTAVES`.
var octaves: int = 2:
	set(count):
		octaves = clampi(count, 1, MOST_OCTAVES)
## 0 short and plucky to 1 long and smooth.
var gate: float = 0.3:
	set(amount):
		gate = clampf(amount, 0.0, 1.0)
## The pins set by hand: for each step of a bar, a bit for each row.
var pins: PackedInt32Array = PackedInt32Array()
## The dice: the same throw gives the same orders.
var dice: int = 1


func _init() -> void:
	pins.resize(PIN_STEPS)


## How many rows of the drum it plays on: its range.
func rows() -> int:
	return TONES.size() * octaves


## The role of the chord a row plays: the root, third, fifth or seventh of
## its octave.
static func role_of(row: int) -> int:
	return (row / TONES.size()) * ChordPart.OCTAVE + TONES[posmod(row, TONES.size())]


## The row a role is on, or -1 for a role that is none of them.
static func row_of(role: int) -> int:
	for row: int in ROWS:
		if role_of(row) == role:
			return row
	return -1


## How many notes a bar has at its rate.
func per_bar() -> int:
	return roundi(Song.STEPS_PER_BAR / SPACINGS[rate])


## Whether a pin is set.
func has_pin(row: int, step: int) -> bool:
	return pins[posmod(step, PIN_STEPS)] & (1 << row) != 0


## Set a pin or take it out.
func set_pin(row: int, step: int, on: bool) -> void:
	var at: int = posmod(step, PIN_STEPS)
	if on:
		pins[at] |= 1 << row
	else:
		pins[at] &= ~(1 << row)


func pin_count() -> int:
	var count: int = 0
	for at: int in PIN_STEPS:
		for row: int in ROWS:
			if pins[at] & (1 << row) != 0:
				count += 1
	return count


## Throw the dice again: DICE plays new orders.
func throw() -> void:
	dice = (dice * 1103515245 + 12345) % 2147483647 + 1


## The rows a bar plays in order, one per note, from the start of the bar.
## `bar` matters only to DICE.
func order(bar: int = 0) -> Array[int]:
	var count: int = rows()
	var out: Array[int] = []
	match shape:
		Shape.DICE:
			out = _thrown(bar, count)
		_:
			for index: int in per_bar():
				out.append(_row_at(index, count))
	return out


## Where the `index`-th note of a bar falls: the step it is written on, and
## its nudge off that step in hundredths.
func place(index: int) -> Vector2i:
	var at: float = index * SPACINGS[rate]
	var step: int = roundi(at)
	return Vector2i(step, roundi((at - step) * 100.0))


## How many steps a note is held, for the gate and the rate.
func length() -> int:
	return maxi(1, roundi(SPACINGS[rate] * lerpf(SHORTEST, LONGEST, gate)))


## How many bars its own pattern is over chords `chords` bars long: one,
## or for DICE one for every bar of the chords.
func bars_over(chords: int) -> int:
	return clampi(chords, 1, Progression.MOST) if shape == Shape.DICE else 1


## The part it plays: a `ChordPart` of roles that follows what `follows`
## follows (the song's chords, or its own: the source and own chords of the
## track's part, which the CHORD PROGRESSION part shows), over `chords` bars
## of them.
func part(follows: ChordPart, chords: int) -> ChordPart:
	var made: ChordPart = ChordPart.new()
	if follows != null:
		made.source = follows.source
		made.own = follows.own.copy() if follows.own != null else null
	made.low = LOW
	made.bars = bars_over(chords)
	if shape == Shape.PINS:
		for step: int in PIN_STEPS:
			for row: int in rows():
				if has_pin(row, step):
					made.add(step, role_of(row), _velocity(step, 0), length())
		return made
	for bar: int in made.bars:
		var rows_played: Array[int] = order(bar)
		for index: int in rows_played.size():
			var at: Vector2i = place(index)
			made.add(
				bar * Song.STEPS_PER_BAR + at.x,
				role_of(rows_played[index]),
				_velocity(at.x, at.y),
				length(),
				Note.MAX_CHANCE,
				at.y
			)
	return made


## Pins from what a shape plays in its first bar, on the nearest step: what
## PINS starts from when it has none, so that the pins heard last are there
## to change.
func pins_from_shape() -> void:
	pins.fill(0)
	var rows_played: Array[int] = order(0)
	for index: int in rows_played.size():
		var at: Vector2i = place(index)
		if at.x < PIN_STEPS:
			set_pin(rows_played[index], at.x, true)


func copy() -> CrankArp:
	var made: CrankArp = CrankArp.new()
	made.shape = shape
	made.rate = rate
	made.octaves = octaves
	made.gate = gate
	made.pins = pins.duplicate()
	made.dice = dice
	return made


## The row of the `index`-th note of a bar, for every shape but DICE and
## PINS, over `count` rows.
func _row_at(index: int, count: int) -> int:
	match shape:
		Shape.DOWN:
			return count - 1 - index % count
		Shape.UP_DOWN:
			var lap: int = maxi(2 * count - 2, 1)
			var at: int = index % lap
			return at if at < count else lap - at
		Shape.BOUNCE:
			# Low, high, low, higher: the bottom between every note of the
			# climb.
			var lap: int = maxi(2 * (count - 1), 1)
			var at: int = index % lap
			return 0 if at % 2 == 0 else at / 2 + 1
	return index % count


## DICE: every note of the range in an order of its own, again and again to
## the end of the bar, never the same note twice in a row.
func _thrown(bar: int, count: int) -> Array[int]:
	var dice_for: RandomNumberGenerator = RandomNumberGenerator.new()
	dice_for.seed = hash([dice, bar, count])
	var out: Array[int] = []
	while out.size() < per_bar():
		var lap: Array[int] = []
		for row: int in count:
			lap.append(row)
		for at: int in range(count - 1, 0, -1):
			var other: int = dice_for.randi_range(0, at)
			var kept: int = lap[at]
			lap[at] = lap[other]
			lap[other] = kept
		if not out.is_empty() and lap[0] == out[-1] and count > 1:
			lap.reverse()
		out.append_array(lap)
	out.resize(per_bar())
	return out


## On the beat louder, the rest softer.
func _velocity(step: int, nudge: int) -> int:
	return ACCENT if nudge == 0 and step % Song.STEPS_PER_BEAT == 0 else SOFT
