class_name KnobTakes
extends RefCounted
## Hands on knobs, and what they record (iteration 16, package E: a knob
## recorded into the loop, motion recording as on the hardware the user
## knows). A song player keeps one (`SongPlayer.turn_knob`, `hold_knob`).
##
## A knob turned by hand while the song plays is in the hand (`Hand`) from
## its first turn until it is let go of: a drag until the pointer comes up,
## the wheel or a key `LINGERS` seconds after its last turn. While the hand
## has it, the hand wins: the song player keeps the knob's changes over
## time (its lane on ARRANGE, a recording) out of the engine, so the knob is
## heard where the hand puts it, whatever the section would do.
##
## With its track's REC on (`SongPlayer.records`) as the hand takes it, the
## hand records: where the knob is is noted as the loop plays, at most
## `SLOTS_PER_STEP` places a step (`note`), the song's own value of the knob
## stays as it was (only the engine hears the hand), and when it is let go
## of what it did is written into each section it played in as that
## section's changes over time (`written`): over the stretch of steps the
## hand moved through and nowhere else, what was there before kept on
## either side, a line fitted through the places within `TOLERANCE` of the
## knob's travel so that a section's 64 changes go far (`fitted`). From the
## next pass it plays back like any other lane.
##
## Data and arithmetic only: the song player does the hearing and writing.

## How long a knob turned by the wheel or a key stays in the hand after its
## last turn, in seconds (the hand resting on it); a drag holds it until the
## pointer comes up.
const LINGERS: float = 0.6
## How far, along the knob's travel (0 to 1), the line written may stray
## from where the hand had the knob.
const TOLERANCE: float = 0.01
## The line is let stray further, doubling, if the section's changes would
## not fit otherwise, up to this; past it the take is not kept.
const WIDEST: float = 0.32
## Places noted a step, at most: the last place in each quarter of a step.
const SLOTS_PER_STEP: int = 4
## Places further apart than this, in steps, are two stretches of a take
## (a beat: what is heard is published a mix at a time, which headless is
## about 93 ms, a step and a half at 240 beats a minute).
const JOINS: float = 4.0
## How long the last place the hand had the knob at holds before what was
## there before takes over again, in steps.
const HOLDS_LAST: float = 0.25
## Two places closer than this, in steps, are the same place.
const NEAR: float = 0.001
## Two values closer than this along the knob's travel are the same.
const SAME: float = 0.002


## A knob in the hand.
class Hand:
	var track: int = -1
	var param: String = ""
	## The knob's description (`SongPlayer.param_info`).
	var info: Dictionary = {}
	## Where the hand has it, in the engine's units.
	var value: float = 0.0
	## Whether it records: REC was on for its track as it was taken.
	var records: bool = false
	## Whether a drag holds it: it is not let go of while held, however long
	## since it was last turned.
	var held: bool = false
	## When it was last turned, on the song player's clock (seconds).
	var since: float = 0.0
	## What it did, by section: `{slot: Vector2(place in steps, value)}`, a
	## slot `SLOTS_PER_STEP` a step (the latest place in each).
	var places: Dictionary[int, Dictionary] = {}

	## Where the hand had the knob in a section, in order of place.
	func points(section: int) -> Array[Vector2]:
		var found: Array[Vector2] = []
		var slots: Dictionary = places.get(section, {})
		var keys: Array = slots.keys()
		keys.sort()
		for slot: int in keys:
			found.append(slots[slot])
		return found


## The knobs in a hand now, by track and then by parameter.
var _hands: Dictionary[int, Dictionary] = {}
## The knobs a drag holds, by track and then parameter (held before the
## first turn too).
var _holds: Dictionary[int, Dictionary] = {}


## The hand on a knob, or null.
func hand(track: int, param: String) -> Hand:
	return _hands.get(track, {}).get(param)


## Every hand on a knob now.
func hands() -> Array[Hand]:
	var found: Array[Hand] = []
	for of_track: Dictionary in _hands.values():
		for each: Hand in of_track.values():
			found.append(each)
	return found


func is_empty() -> bool:
	return _hands.is_empty()


## Whether a hand has a knob: what it does over time is not heard while it
## does.
func has(track: int, param: String) -> bool:
	return _hands.has(track) and _hands[track].has(param)


## A hand takes a knob (`records`: its track's REC on), at `now`.
func take(track: int, param: String, info: Dictionary, records: bool, now: float) -> Hand:
	var taken: Hand = Hand.new()
	taken.track = track
	taken.param = param
	taken.info = info
	taken.records = records
	taken.since = now
	taken.held = _holds.get(track, {}).has(param)
	if not _hands.has(track):
		_hands[track] = {}
	_hands[track][param] = taken
	return taken


## The hand lets go of a knob: it is no longer in it.
func drop(gone: Hand) -> void:
	if not _hands.has(gone.track):
		return
	_hands[gone.track].erase(gone.param)
	if _hands[gone.track].is_empty():
		_hands.erase(gone.track)


## A drag holds a knob, or lets it go (a hand on it stays until the song
## player lets go of it).
func hold(track: int, param: String, on: bool) -> void:
	if on:
		if not _holds.has(track):
			_holds[track] = {}
		_holds[track][param] = true
	elif _holds.has(track):
		_holds[track].erase(param)
		if _holds[track].is_empty():
			_holds.erase(track)
	var found: Hand = hand(track, param)
	if found != null:
		found.held = on


## The hands no drag holds and nothing has turned for `LINGERS` seconds.
func lingered(now: float) -> Array[Hand]:
	var found: Array[Hand] = []
	for each: Hand in hands():
		if not each.held and now - each.since >= LINGERS:
			found.append(each)
	return found


## Where a recording hand has its knob, noted at `place` (steps into
## `section`): the latest in each quarter of a step is kept.
static func note(taken: Hand, section: int, place: float) -> void:
	if not taken.records or section < 0:
		return
	if not taken.places.has(section):
		taken.places[section] = {}
	var slot: int = floori(maxf(place, 0.0) * SLOTS_PER_STEP)
	taken.places[section][slot] = Vector2(maxf(place, 0.0), taken.value)


## A section's changes with what a hand did in it written in: `changes` the
## section's now, `points` where the hand had the knob (`Hand.points`), the
## knob `param` of `track` (or the song's, -1) described by `info`, where
## the song has it (`rest`), and how long the section plays for (`steps`).
## Every other change kept as it was; the knob's own cleared over the
## stretches the hand moved through and what was there before taken up again
## after each; the hand's line written over them, fitted within `TOLERANCE`,
## or further if the section would have more than `most` changes. Empty if
## it cannot fit even so, or there is nothing to write.
static func written(
	changes: Array[Section.Change],
	points: Array[Vector2],
	track: int,
	param: String,
	info: Dictionary,
	rest: float,
	steps: int,
	most: int
) -> Array[Section.Change]:
	var runs: Array[Array] = stretches(points, steps)
	if runs.is_empty():
		return []
	var others: Array[Section.Change] = []
	var mine: Array[Section.Change] = []
	for change: Section.Change in changes:
		if change.track == track and change.param == param:
			mine.append(change.copy())
		else:
			others.append(change.copy())
	mine = in_order(mine)
	# Let go of within a beat of the section's end (or turned on round it
	# into its top): the line is held to the end, nothing put back for the
	# moment between.
	var last_place: Vector2 = runs[-1][-1]
	var to_the_end: bool = last_place.x > steps - JOINS
	for run: Array in runs:
		var first: Vector2 = run[0]
		var last: Vector2 = run[-1]
		var end: float = minf(last.x + HOLDS_LAST, steps)
		if to_the_end and run == runs[-1]:
			end = steps
		mine = _cleared(mine, Vector2(first.x, end), [track, param], rest, steps, info)
	var tolerance: float = TOLERANCE
	while tolerance <= WIDEST + NEAR:
		var made: Array[Section.Change] = mine.duplicate()
		for run: Array in runs:
			made.append_array(_line(run, track, param, tolerance, info))
		if others.size() + made.size() <= most:
			var all: Array[Section.Change] = others.duplicate()
			all.append_array(in_order(made))
			return all
		tolerance *= 2.0
	return []


## A take's places cut into stretches of places near enough to be one, each
## in order and inside the section.
static func stretches(points: Array[Vector2], steps: int) -> Array[Array]:
	var runs: Array[Array] = []
	var run: Array[Vector2] = []
	for point: Vector2 in points:
		if point.x >= steps:
			continue
		if not run.is_empty() and point.x - run[-1].x > JOINS:
			runs.append(run)
			run = []
		run.append(point)
	if not run.is_empty():
		runs.append(run)
	return runs


## The places of a stretch the line written goes through: its ends, and
## those it would otherwise stray more than `tolerance` from (along the
## knob's travel), the way a hand's line is thinned (Douglas and Peucker).
## `points` are (place, position along the knob's travel).
static func fitted(points: Array[Vector2], tolerance: float) -> Array[Vector2]:
	var count: int = points.size()
	if count <= 2:
		return points.duplicate()
	var kept: PackedByteArray = PackedByteArray()
	kept.resize(count)
	kept[0] = 1
	kept[count - 1] = 1
	var spans: Array[Vector2i] = [Vector2i(0, count - 1)]
	while not spans.is_empty():
		var span: Vector2i = spans.pop_back()
		var a: Vector2 = points[span.x]
		var b: Vector2 = points[span.y]
		var worst: int = -1
		var far: float = tolerance
		for index: int in range(span.x + 1, span.y):
			var along: float = (points[index].x - a.x) / maxf(b.x - a.x, NEAR)
			var off: float = absf(points[index].y - lerpf(a.y, b.y, along))
			if off > far:
				far = off
				worst = index
		if worst >= 0:
			kept[worst] = 1
			spans.append(Vector2i(span.x, worst))
			spans.append(Vector2i(worst, span.y))
	var found: Array[Vector2] = []
	for index: int in count:
		if kept[index] == 1:
			found.append(points[index])
	return found


## Where a knob's changes have it at `place` (steps into the section), as the
## engine works it out: the latest to have started (of two that start
## together, the later in the list), along a sweep or where it ended; the
## song's own (`rest`) before any. `changes` in order of where they start.
static func value_at(
	changes: Array[Section.Change], place: float, rest: float, info: Dictionary
) -> float:
	var found: float = rest
	for change: Section.Change in changes:
		if change.bar * Song.STEPS_PER_BAR > place + NEAR:
			break
		found = along(change, place, info)
	return found


## Where one change has its knob at `place` (steps into the section), once it
## has started: along a sweep (evenly in ratio for a frequency, as the engine
## sweeps), or where it ends.
static func along(change: Section.Change, place: float, info: Dictionary) -> float:
	var start: float = change.bar * Song.STEPS_PER_BAR
	var span: float = change.bars * Song.STEPS_PER_BAR
	if span <= 0.0 or place >= start + span:
		return Param.fit(info, change.to)
	var share: float = clampf((place - start) / span, 0.0, 1.0)
	if info.get("curve", "lin") == "exp" and change.from > 0.0 and change.to > 0.0:
		return clampf(change.from * pow(change.to / change.from, share), info["min"], info["max"])
	return clampf(lerpf(change.from, change.to, share), info["min"], info["max"])


# --- inside ---


## `changes` in order of where they start, keeping the order of those that
## start together.
static func in_order(changes: Array[Section.Change]) -> Array[Section.Change]:
	var ordered: Array[Section.Change] = []
	for change: Section.Change in changes:
		var at: int = ordered.size()
		while at > 0 and ordered[at - 1].bar > change.bar:
			at -= 1
		ordered.insert(at, change)
	return ordered


## A knob's changes (in order) with nothing of theirs over `span` (from
## `span.x` to `span.y`, in steps): one that sweeps on into its start stops
## there where it got to, the ones that start inside go, and at its end the
## knob is put back where they had it, going on as they would have gone (a
## sweep under way goes on from there), unless one of them starts there
## anyway or the section ends. `knob` is `[track, parameter]`.
static func _cleared(
	changes: Array[Section.Change],
	span: Vector2,
	knob: Array,
	rest: float,
	steps: int,
	info: Dictionary
) -> Array[Section.Change]:
	var start: float = span.x
	var end: float = span.y
	var after: float = value_at(changes, end, rest, info)
	var under: Section.Change = null
	var starts_there: bool = false
	for change: Section.Change in changes:
		var at: float = change.bar * Song.STEPS_PER_BAR
		if at <= end + NEAR:
			under = change
		if absf(at - end) < NEAR:
			starts_there = true
	var made: Array[Section.Change] = []
	for change: Section.Change in changes:
		var at: float = change.bar * Song.STEPS_PER_BAR
		if at >= start - NEAR and at < end - NEAR:
			continue
		var copy: Section.Change = change.copy()
		var finish: float = (change.bar + change.bars) * Song.STEPS_PER_BAR
		if at < start - NEAR and change.is_sweep() and finish > start + NEAR:
			# Cut short where the hand took over, at what it had reached.
			copy.to = along(change, start, info)
			copy.bars = (start - at) / Song.STEPS_PER_BAR
		made.append(copy)
	if starts_there or end >= steps - NEAR:
		return made
	var finish_under: float = -1.0
	if under != null:
		finish_under = (under.bar + under.bars) * Song.STEPS_PER_BAR
	var bar: float = end / Song.STEPS_PER_BAR
	var track: int = knob[0]
	var param: String = knob[1]
	if under != null and under.is_sweep() and finish_under > end + NEAR:
		var left: float = (finish_under - end) / Song.STEPS_PER_BAR
		made.append(Section.sweep(param, after, under.to, bar, left, track))
	else:
		made.append(Section.set_at(param, after, bar, track))
	return made


## The changes a stretch of a take is written as: its places (in steps, the
## engine's units) thinned to a line within `tolerance` of the knob's
## travel, each piece of the line a sweep (a set where it holds still, or for
## a stretch of one place).
static func _line(
	run: Array, track: int, param: String, tolerance: float, info: Dictionary
) -> Array[Section.Change]:
	var travel: Array[Vector2] = []
	for point: Vector2 in run:
		travel.append(Vector2(point.x, Param.position(info, point.y)))
	var kept: Array[Vector2] = fitted(travel, tolerance)
	var made: Array[Section.Change] = []
	if kept.size() == 1:
		made.append(
			Section.set_at(
				param, Param.value(info, kept[0].y), kept[0].x / Song.STEPS_PER_BAR, track
			)
		)
		return made
	var held: float = NAN
	for index: int in kept.size() - 1:
		var a: Vector2 = kept[index]
		var b: Vector2 = kept[index + 1]
		var from: float = Param.value(info, a.y)
		var to: float = Param.value(info, b.y)
		var bar: float = a.x / Song.STEPS_PER_BAR
		if is_equal_approx(a.y, b.y):
			# The hand still: one set, unless the knob is held there already.
			if not is_equal_approx(held, a.y):
				made.append(Section.set_at(param, from, bar, track))
				held = a.y
			continue
		made.append(Section.sweep(param, from, to, bar, (b.x - a.x) / Song.STEPS_PER_BAR, track))
		held = b.y
	return made
