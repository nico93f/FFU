class_name SectionLanes
extends RefCounted
## The changes over time the studio laptop's ARRANGE page draws, as stretches
## of bars on six lanes under a section's mutes: the master FILTER, LOWS
## (bass only), HIGHS (highs only), the ECHO throw, the GATE and, since
## iteration 14's package C, the RISER (a sweep of noise up into a drop).
## A stretch (`Span`) has a shape: the filter OPENS, CLOSES or is held SHUT;
## LOWS and HIGHS come IN, go OUT or are held ON; the echo is held ON over
## bars or thrown on the LAST BEAT of one; the gate is ON; the riser RISES
## over its bars, or FALLS (the same sweep down, after a drop).
##
## The section keeps them as plain changes (`Section.Change`, in the engine's
## units), so a song made here plays and saves like any other; this turns
## them into stretches to draw and back (`read`, `write`). What is not one
## of these five (another knob, a track's) is kept as it is.
##
## A stretch holds from its first bar to its end, then lets go: a change at
## its end puts the knob back where the song has it, unless the next stretch
## on the lane starts there, or the section ends there anyway.
##
## Data only: the page hands what it writes to `SongPlayer.set_changes`.

const FILTER: int = 0
const LOWS: int = 1
const HIGHS: int = 2
const ECHO: int = 3
const GATE: int = 4
const RISER: int = 5
const COUNT: int = 6
## What each lane is called on the page, and the parameter it moves.
const NAMES: Array[String] = ["FILTER", "LOWS", "HIGHS", "ECHO", "GATE", "RISER"]
const PARAMS: Array[String] = ["cutoff", "lows", "highs", "throw", "gate", "riser"]
## The laptop's effect each is, for its colour (`tint`); the riser is not
## one of the laptop's, and has a colour of its own.
const EFFECTS: Array[StringName] = [&"filter", &"lows", &"highs", &"echo", &"gate", &"riser"]
const RISER_TINT: Color = Color(0.95, 0.42, 1.0)

## The shapes. A sweep rises or falls over its bars; a hold is one value.
const UP: int = 0
const DOWN: int = 1
const HOLD: int = 2
## The echo thrown on the last beat of a bar.
const BEAT: int = 3

## The filter held shut, and swept from or to: Hz.
const SHUT_HZ: float = 350.0
## How far LOWS and HIGHS (and the riser) go when they come in, and when
## they are held on.
const ISOLATE_TOP: Array[float] = [0.0, 0.8, 0.7, 1.0, 1.0, 1.0]
const ISOLATE_HELD: Array[float] = [0.0, 0.7, 0.6, 1.0, 1.0, 1.0]
## Where the last beat of a bar starts, in bars.
const LAST_BEAT: float = 0.75
## Two places closer than this are the same place, in bars.
const NEAR: float = 0.001


## A stretch of a lane: from bar `start` to bar `end` (bars count from 0 at
## the section's top; the last beat of bar 4 is 3.75 to 4), with a shape.
class Span:
	var lane: int = 0
	var start: float = 0.0
	var end: float = 1.0
	var shape: int = UP

	func _init(
		on_lane: int = 0, from_bar: float = 0.0, to_bar: float = 1.0, with: int = UP
	) -> void:
		lane = on_lane
		start = from_bar
		end = to_bar
		shape = with

	## Whether it covers a bar (from 0): touches any of it.
	func covers(bar: int) -> bool:
		return start < bar + 1.0 - NEAR and end > bar + NEAR

	func copy() -> Span:
		return Span.new(lane, start, end, shape)

	func _to_string() -> String:
		return "Span(%s %s %s-%s)" % [NAMES[lane], SectionLanes.word(lane, shape), start, end]


## What a stretch says on the page: OPENS, IN, LAST BEAT...
static func word(lane: int, shape: int) -> String:
	if shape == BEAT:
		return "LAST BEAT"
	if lane == FILTER:
		return ["OPENS", "CLOSES", "SHUT"][shape]
	if lane == RISER:
		return ["RISES", "FALLS", "ON"][shape]
	if lane == ECHO or lane == GATE:
		return "ON"
	return ["IN", "OUT", "ON"][shape]


## A lane's colour: its effect's on the laptop, or the riser's own.
static func tint(lane: int) -> Color:
	return RISER_TINT if lane == RISER else Deck.color_of(EFFECTS[lane])


## The shape a stretch drawn over bars takes first.
static func first_shape(lane: int) -> int:
	return HOLD if lane == ECHO or lane == GATE else UP


## The shape after `shape` when a stretch is tapped, or -1: taken away. A
## riser rises, falls, and goes (held, it would be a hiss that stands still).
static func next_shape(lane: int, shape: int) -> int:
	if lane == ECHO or lane == GATE or shape == BEAT:
		return -1
	if lane == RISER:
		return DOWN if shape == UP else -1
	return shape + 1 if shape < HOLD else -1


## Every stretch of the five lanes in a section's changes, in order of lane
## and start. `rest` is what each lane's knob is when nothing holds it (the
## song's own filter, 0 for the effects): see `rests`. `bars` is how long the
## section plays for: a hold with nothing after it lasts to there.
static func read(
	changes: Array[Section.Change], rest: PackedFloat32Array, bars: float
) -> Array[Span]:
	var found: Array[Span] = []
	for lane: int in COUNT:
		var mine: Array[Section.Change] = []
		for change: Section.Change in changes:
			if change.track < 0 and change.param == PARAMS[lane]:
				mine.append(change)
		mine.sort_custom(func(a: Section.Change, b: Section.Change) -> bool: return a.bar < b.bar)
		for index: int in mine.size():
			var change: Section.Change = mine[index]
			var next_at: float = mine[index + 1].bar if index + 1 < mine.size() else bars
			var span: Span = _span_of(lane, change, minf(next_at, bars), rest[lane])
			if span != null:
				found.append(span)
	return found


## A section's changes with the five lanes made `spans`: the changes that are
## not the lanes' kept as they were, then the stretches written as changes.
## `bars` is how long the section plays for.
static func write(
	changes: Array[Section.Change], spans: Array[Span], rest: PackedFloat32Array, bars: float
) -> Array[Section.Change]:
	var made: Array[Section.Change] = []
	for change: Section.Change in changes:
		if change.track >= 0 or not change.param in PARAMS:
			made.append(change.copy())
	var ordered: Array[Span] = spans.duplicate()
	ordered.sort_custom(_before)
	for index: int in ordered.size():
		var span: Span = ordered[index]
		var param: String = PARAMS[span.lane]
		var values: Vector2 = _values(span, rest[span.lane])
		if span.shape == UP or span.shape == DOWN:
			made.append(Section.sweep(param, values.x, values.y, span.start, span.end - span.start))
		else:
			made.append(Section.set_at(param, values.y, span.start))
		var follows: bool = (
			index + 1 < ordered.size()
			and ordered[index + 1].lane == span.lane
			and absf(ordered[index + 1].start - span.end) < NEAR
		)
		var lets_go: bool = absf(values.y - rest[span.lane]) > _tolerance(span.lane)
		if lets_go and not follows and span.end < bars - NEAR:
			made.append(Section.set_at(param, rest[span.lane], span.end))
	return made


## What each lane's knob is when nothing holds it, in `music`'s song: its own
## filter, and 0 for the laptop's effects.
static func rests(music: SongPlayer) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	found.resize(COUNT)
	var cutoff: float = music.get_param(PARAMS[FILTER])
	found[FILTER] = cutoff if not is_nan(cutoff) else 18000.0
	return found


## `spans` with a new stretch drawn over bars `from_bar` to `to_bar` (both
## counted, either way round) on `lane`, in its first shape: what was there
## is cut back to make room.
static func paint(spans: Array[Span], lane: int, from_bar: int, to_bar: int) -> Array[Span]:
	var start: float = mini(from_bar, to_bar)
	var end: float = maxi(from_bar, to_bar) + 1.0
	var made: Array[Span] = _cleared(spans, lane, start, end)
	made.append(Span.new(lane, start, end, first_shape(lane)))
	return made


## `spans` with bar `bar` of `lane` tapped: a stretch there takes its next
## shape (or goes, after its last); on nothing, a stretch of that bar in its
## first shape (the echo: thrown on the bar's last beat).
static func tap(spans: Array[Span], lane: int, bar: int) -> Array[Span]:
	var made: Array[Span] = []
	var found: bool = false
	for span: Span in spans:
		if not found and span.lane == lane and span.covers(bar):
			found = true
			var shape: int = next_shape(lane, span.shape)
			if shape >= 0:
				var changed: Span = span.copy()
				changed.shape = shape
				made.append(changed)
			continue
		made.append(span.copy())
	if not found:
		if lane == ECHO:
			made.append(Span.new(lane, bar + LAST_BEAT, bar + 1.0, BEAT))
		else:
			made.append(Span.new(lane, bar, bar + 1.0, first_shape(lane)))
	return made


## `spans` without a lane's.
static func cleared(spans: Array[Span], lane: int) -> Array[Span]:
	return _cleared(spans, lane, -INF, INF)


## The stretch of `lane` that covers `bar`, or null.
static func at(spans: Array[Span], lane: int, bar: int) -> Span:
	for span: Span in spans:
		if span.lane == lane and span.covers(bar):
			return span
	return null


## Where a stretch has its knob at a place in it, 0 to 1 along the knob's
## travel (the filter open is 1, LOWS all the way in is 1), for drawing it as
## a ramp: rising as the filter opens or LOWS come in. A hold is all the way.
static func amount(span: Span, at_bar: float) -> float:
	if span.shape == HOLD or span.shape == BEAT:
		return 1.0
	var along: float = clampf((at_bar - span.start) / maxf(span.end - span.start, NEAR), 0.0, 1.0)
	return along if span.shape == UP else 1.0 - along


# --- inside ---


static func _before(a: Span, b: Span) -> bool:
	if a.lane != b.lane:
		return a.lane < b.lane
	return a.start < b.start


## The values a stretch moves its knob between (a hold: y), in the engine's
## units.
static func _values(span: Span, rest: float) -> Vector2:
	if span.lane == FILTER:
		match span.shape:
			UP:
				return Vector2(SHUT_HZ, rest)
			DOWN:
				return Vector2(rest, SHUT_HZ)
		return Vector2(SHUT_HZ, SHUT_HZ)
	match span.shape:
		UP:
			return Vector2(0.0, ISOLATE_TOP[span.lane])
		DOWN:
			return Vector2(ISOLATE_TOP[span.lane], 0.0)
	return Vector2(ISOLATE_HELD[span.lane], ISOLATE_HELD[span.lane])


static func _tolerance(lane: int) -> float:
	return 1.0 if lane == FILTER else 0.01


## The stretch a change of a lane makes, or null for one that only lets go.
## `end` is where the lane's next change starts, or the section ends.
static func _span_of(lane: int, change: Section.Change, end: float, rest: float) -> Span:
	if change.is_sweep():
		var rises: bool = change.to > change.from
		# The filter opening is the effect going away (see `amount`); LOWS and
		# HIGHS coming in are it arriving.
		var shape: int = UP if rises else DOWN
		return Span.new(lane, change.bar, change.end(), shape)
	if absf(change.to - rest) <= _tolerance(lane):
		return null
	var bar_end: float = floorf(change.bar) + 1.0
	var thrown: bool = (
		lane == ECHO
		and absf(fposmod(change.bar, 1.0) - LAST_BEAT) < NEAR
		and absf(end - bar_end) < NEAR
	)
	if thrown:
		return Span.new(lane, change.bar, bar_end, BEAT)
	return Span.new(lane, change.bar, maxf(end, change.bar + NEAR), HOLD)


## `spans` with `lane` cut back out of `start` to `end`.
static func _cleared(spans: Array[Span], lane: int, start: float, end: float) -> Array[Span]:
	var made: Array[Span] = []
	for span: Span in spans:
		if span.lane != lane or span.end <= start + NEAR or span.start >= end - NEAR:
			made.append(span.copy())
			continue
		if span.shape == BEAT:
			continue
		if span.start < start - NEAR:
			made.append(Span.new(lane, span.start, start, span.shape))
		if span.end > end + NEAR:
			made.append(Span.new(lane, end, span.end, span.shape))
	return made
