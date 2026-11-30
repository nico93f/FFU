extends TestCase
## Iteration 16, package E, as data: what a hand did on a knob written into a
## section's changes over time (`KnobTakes`): over the steps it moved
## through and nowhere else, what was there before kept on either side and
## taken up again after, a line thinned within a tolerance, a section's 64
## changes kept to, and where the changes have the knob at any place as the
## engine works it out.

const CUTOFF: Dictionary = {"name": "cutoff", "min": 30.0, "max": 18000.0, "curve": "exp"}
const LEVEL: Dictionary = {"name": "level", "min": 0.0, "max": 1.0, "curve": "lin"}
const BASS: int = 8
## Where the song has the bass's cutoff.
const OWN: float = 300.0
## A section of four bars.
const STEPS: int = 64


func test_a_take_over_a_whole_pass_is_its_line_and_nothing_else() -> void:
	# The hand from 300 Hz up to 8 kHz, evenly along the knob, over the four
	# bars: a point every quarter step.
	var points: Array[Vector2] = _ramp(0.0, STEPS - 0.25, OWN, 8000.0)
	var made: Array[Section.Change] = KnobTakes.written(
		[], points, BASS, "cutoff", CUTOFF, OWN, STEPS, Section.MOST_CHANGES
	)
	eq(made.size(), 1, "a straight turn is one sweep: %s" % [made])
	if made.size() != 1:
		return
	eq(
		[made[0].track, made[0].param, made[0].bar],
		[BASS, "cutoff", 0.0],
		"the bass's, from the top"
	)
	near(made[0].from, OWN, 1.0, "from where the hand began")
	near(made[0].to, 8000.0, 8.0, "to where it ended")
	near(_at(made, 2.0 * 16.0), _ramp_at(32.0, 0.0, STEPS - 0.25, OWN, 8000.0), 30.0, "half way")


func test_a_wobbly_turn_is_thinned_but_kept_within_the_tolerance() -> void:
	var points: Array[Vector2] = []
	for slot: int in STEPS * KnobTakes.SLOTS_PER_STEP:
		var place: float = slot / float(KnobTakes.SLOTS_PER_STEP)
		var along: float = 0.5 + 0.35 * sin(place / 5.0) + 0.03 * sin(place * 0.7)
		points.append(Vector2(place, Param.value(CUTOFF, along)))
	var made: Array[Section.Change] = KnobTakes.written(
		[], points, BASS, "cutoff", CUTOFF, OWN, STEPS, Section.MOST_CHANGES
	)
	check(made.size() > 4 and made.size() <= Section.MOST_CHANGES, "%d changes" % made.size())
	check(made.size() < points.size() / 4, "far fewer than the places noted (%d)" % points.size())
	var worst: float = 0.0
	for point: Vector2 in points:
		var off: float = absf(
			Param.position(CUTOFF, _at(made, point.x)) - Param.position(CUTOFF, point.y)
		)
		worst = maxf(worst, off)
	check(worst <= KnobTakes.TOLERANCE + 0.001, "within the tolerance everywhere: %.4f" % worst)


func test_a_take_in_the_middle_keeps_what_was_either_side() -> void:
	# A line drawn on ARRANGE: the cutoff from 200 Hz to 8 kHz over the four
	# bars. The hand takes it in bar 2 and lets go at the end of bar 3,
	# holding it low.
	var line: Array[Section.Change] = [Section.sweep("cutoff", 200.0, 8000.0, 0.0, 4.0, BASS)]
	var level: Section.Change = Section.set_at("level", 0.4, 1.0, BASS)
	line.append(level)
	var points: Array[Vector2] = _ramp(16.0, 47.75, 120.0, 120.0)
	var made: Array[Section.Change] = KnobTakes.written(
		line, points, BASS, "cutoff", CUTOFF, OWN, STEPS, Section.MOST_CHANGES
	)
	check(made.any(func(c: Section.Change) -> bool: return c.param == "level"), "the level kept")
	var mine: Array[Section.Change] = _of(made, "cutoff")
	var old: Callable = func(place: float) -> float: return 200.0 * pow(40.0, place / 64.0)
	near(_at(mine, 8.0), old.call(8.0), 2.0, "bar 1 as the line had it")
	near(_at(mine, 15.5), old.call(15.5), 3.0, "up to where the hand took it")
	near(_at(mine, 20.0), 120.0, 0.5, "the hand's in bar 2")
	near(_at(mine, 47.5), 120.0, 0.5, "and in bar 3")
	near(_at(mine, 50.0), old.call(50.0), 30.0, "the line again after it")
	near(_at(mine, 63.0), old.call(63.0), 60.0, "to its end")


func test_a_take_over_a_lane_that_ends_lets_go_where_the_lane_did() -> void:
	# A hold of bar 3 only (a tap on ARRANGE), then back to the song's own;
	# the hand over bar 1 alone.
	var hold: Array[Section.Change] = [
		Section.set_at("level", 0.9, 2.0, BASS), Section.set_at("level", 0.5, 3.0, BASS)
	]
	var points: Array[Vector2] = _ramp(0.0, 15.75, 0.1, 0.3)
	var made: Array[Section.Change] = KnobTakes.written(
		hold, points, BASS, "level", LEVEL, 0.5, STEPS, Section.MOST_CHANGES
	)
	near(_at(made, 8.0, 0.5, LEVEL), 0.2, 0.01, "the hand's in bar 1")
	near(_at(made, 20.0, 0.5, LEVEL), 0.5, 0.001, "the song's own in bar 2, as before")
	near(_at(made, 40.0, 0.5, LEVEL), 0.9, 0.001, "the hold in bar 3 kept")
	near(_at(made, 56.0, 0.5, LEVEL), 0.5, 0.001, "and let go after it")


func test_a_take_round_the_loop_s_end_is_two_stretches() -> void:
	# Turned from the middle of bar 4 on round into bar 1 of the next pass.
	var points: Array[Vector2] = _ramp(56.0, 63.75, 0.2, 0.6)
	points.append_array(_ramp(0.0, 7.75, 0.6, 0.9))
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var runs: Array[Array] = KnobTakes.stretches(points, STEPS)
	eq(runs.size(), 2, "two stretches")
	var made: Array[Section.Change] = KnobTakes.written(
		[], points, BASS, "level", LEVEL, 0.5, STEPS, Section.MOST_CHANGES
	)
	near(_at(made, 4.0, 0.5, LEVEL), 0.75, 0.02, "bar 1's from the second pass")
	near(_at(made, 30.0, 0.5, LEVEL), 0.5, 0.001, "the song's own between")
	near(_at(made, 60.0, 0.5, LEVEL), 0.4, 0.02, "bar 4's from the first")


func test_a_full_section_widens_the_line_or_refuses_it() -> void:
	var full: Array[Section.Change] = []
	for index: int in Section.MOST_CHANGES - 12:
		full.append(Section.set_at("level", 0.5, index / 16.0, 9))
	var points: Array[Vector2] = []
	for slot: int in STEPS * KnobTakes.SLOTS_PER_STEP:
		var place: float = slot / float(KnobTakes.SLOTS_PER_STEP)
		points.append(Vector2(place, Param.value(CUTOFF, 0.5 + 0.4 * sin(place / 3.0))))
	var made: Array[Section.Change] = KnobTakes.written(
		full, points, BASS, "cutoff", CUTOFF, OWN, STEPS, Section.MOST_CHANGES
	)
	check(made.size() <= Section.MOST_CHANGES, "kept to the section's 64: %d" % made.size())
	check(_of(made, "cutoff").size() >= 2, "with a coarser line")
	full.append_array(full.slice(0, 12))
	var none: Array[Section.Change] = KnobTakes.written(
		full, points, BASS, "cutoff", CUTOFF, OWN, STEPS, Section.MOST_CHANGES
	)
	check(none.is_empty(), "no room at all: nothing written")


func test_a_hand_lingers_unless_a_drag_holds_it() -> void:
	var takes: KnobTakes = KnobTakes.new()
	var hand: KnobTakes.Hand = takes.take(BASS, "cutoff", CUTOFF, true, 10.0)
	check(takes.has(BASS, "cutoff"), "in the hand")
	eq(takes.lingered(10.0 + KnobTakes.LINGERS / 2.0).size(), 0, "resting on it a moment")
	eq(takes.lingered(10.01 + KnobTakes.LINGERS).size(), 1, "then let go of")
	takes.hold(BASS, "cutoff", true)
	eq(takes.lingered(20.0).size(), 0, "a drag holds it however long")
	takes.hold(BASS, "cutoff", false)
	takes.drop(hand)
	check(takes.is_empty(), "dropped")
	takes.hold(BASS, "level", true)
	check(
		takes.take(BASS, "level", LEVEL, false, 0.0).held, "a drag before the first turn holds it"
	)


# --- helpers ---


## Places every quarter step from `from` to `to` (steps), the knob from `a`
## to `b` evenly along its travel.
func _ramp(from: float, to: float, a: float, b: float) -> Array[Vector2]:
	var info: Dictionary = CUTOFF if a > 1.0 or b > 1.0 else LEVEL
	var found: Array[Vector2] = []
	var place: float = from
	while place <= to + 0.001:
		var along: float = (place - from) / maxf(to - from, 0.001)
		var travel: float = lerpf(Param.position(info, a), Param.position(info, b), along)
		found.append(Vector2(place, Param.value(info, travel)))
		place += 1.0 / KnobTakes.SLOTS_PER_STEP
	return found


func _ramp_at(place: float, from: float, to: float, a: float, b: float) -> float:
	var along: float = (place - from) / (to - from)
	return Param.value(CUTOFF, lerpf(Param.position(CUTOFF, a), Param.position(CUTOFF, b), along))


## Where changes have the knob at a place (steps), as the engine works it out.
func _at(
	changes: Array[Section.Change], place: float, rest: float = OWN, info: Dictionary = CUTOFF
) -> float:
	return KnobTakes.value_at(KnobTakes.in_order(changes), place, rest, info)


func _of(changes: Array[Section.Change], param: String) -> Array[Section.Change]:
	var found: Array[Section.Change] = []
	for change: Section.Change in changes:
		if change.param == param:
			found.append(change)
	return found
