extends TestCase
## The crowd's dances vary (iteration 9, package C). The user: "in real life
## most people dance very normal and common and most do the same stuff, and
## some are great dancers and have some cool moves ... but also we need to
## embrace the wackines of the aliens and make them all move in a lot of
## ways so any crowded place feels different and variant." Most guests
## dance one figure of the common moves; a fair share are good or great,
## with figures of cool moves they go through on bar lines; the arms go out
## to their own sides; and the card's copy of the dance (`far_crowd.glsl`)
## knows every move by the same numbers.

const SEEDS: int = 600
const SHADER: String = "res://src/crowd/shaders/far_crowd.glsl"
## How far the share of each skill may be from its share of the bag, over
## `SEEDS` seeds.
const SHARE_SLACK: float = 0.06
const FRAME: float = 1.0 / 60.0


func test_most_dance_plainly_and_a_fair_share_are_good() -> void:
	var ranges: DanceRanges = DanceRanges.new()
	# (A star is only ever a guest on a star spot: nobody is drawn one.)
	var counts: Array[int] = [0, 0, 0, 0]
	for seed: int in SEEDS:
		var style: DanceStyle = DanceStyle.random(seed)
		counts[style.skill] += 1
		var moves: Vector3i = style.figure(0)
		match style.skill:
			DanceStyle.Skill.PLAIN:
				var plain: bool = (
					style.moves == 1
					and ranges.plain_grooves.has(moves.x)
					and ranges.plain_arm_moves.has(moves.y)
					and ranges.plain_head_moves.has(moves.z)
					and ranges.plain_accents.has(style.accent)
				)
				if not plain:
					check(false, "seed %d is plain and dances %s" % [seed, style.describe()])
			DanceStyle.Skill.GOOD:
				if not (
					ranges.good_moves.has(style.moves) and ranges.good_change.has(style.change_bars)
				):
					check(false, "seed %d is good and dances %s" % [seed, style.describe()])
			DanceStyle.Skill.GREAT:
				if not (
					ranges.great_moves.has(style.moves)
					and ranges.great_change.has(style.change_bars)
				):
					check(false, "seed %d is great and dances %s" % [seed, style.describe()])
		if style.moves > 1:
			# Each figure is something else to watch.
			var figures: Dictionary[Vector3i, bool] = {}
			for index: int in style.moves:
				figures[style.figure(index)] = true
			if figures.size() != style.moves:
				check(false, "seed %d does one figure twice: %s" % [seed, style.describe()])
	for skill: int in DanceStyle.Skill.size():
		var bag: float = float(ranges.skills.count(skill)) / ranges.skills.size()
		var share: float = float(counts[skill]) / SEEDS
		check(
			absf(share - bag) < SHARE_SLACK,
			(
				"%s: %.2f of the crowd, as the bag says (%.2f)"
				% [DanceStyle.Skill.keys()[skill], share, bag]
			)
		)
	check(counts[DanceStyle.Skill.PLAIN] > SEEDS * 0.45, "most dance plainly (%d)" % counts[0])
	check(
		counts[DanceStyle.Skill.GOOD] + counts[DanceStyle.Skill.GREAT] > SEEDS * 0.3,
		"and not a rare few are good (%d)" % (counts[1] + counts[2])
	)


func test_a_patch_of_the_crowd_dances_many_ways() -> void:
	var combinations: Dictionary[Vector3i, bool] = {}
	var thinnest: int = 1000
	# Patches of ten neighbours: a crowd's seeds are as unrelated as these.
	for patch: int in SEEDS / 10:
		var grooves: Dictionary[int, bool] = {}
		var arm_moves: Dictionary[int, bool] = {}
		for seed: int in range(patch * 10, patch * 10 + 10):
			var style: DanceStyle = DanceStyle.random(seed)
			for index: int in style.moves:
				var moves: Vector3i = style.figure(index)
				combinations[moves] = true
				grooves[moves.x] = true
				arm_moves[moves.y] = true
		thinnest = mini(thinnest, mini(grooves.size(), arm_moves.size()))
	check(
		thinnest >= 4,
		"in every ten guests, four or more grooves and arm moves at least (%d)" % thinnest
	)
	check(combinations.size() > 400, "and hundreds of figures (%d)" % combinations.size())


func test_good_dancers_change_moves_on_bar_lines_and_plain_ones_never() -> void:
	var good: int = 0
	var plain: int = 0
	for seed: int in SEEDS:
		var style: DanceStyle = DanceStyle.random(seed)
		var span: float = style.change_bars * DanceClock.BEATS_A_BAR
		var last: int = style.figure_at(0.0)
		var danced: Dictionary[int, bool] = {last: true}
		var changes: int = 0
		var beat: float = 0.0
		while beat < 64.0 * DanceClock.BEATS_A_BAR:
			beat += 0.25
			var now: int = style.figure_at(beat)
			if now != last:
				changes += 1
				if fposmod(beat, span) > 0.001:
					check(false, "seed %d changed off its bar line, at beat %s" % [seed, beat])
			danced[now] = true
			last = now
		if style.moves == 1:
			plain += 1
			if changes > 0:
				check(false, "seed %d has one figure and changed it" % seed)
			continue
		good += 1
		if danced.size() != style.moves:
			check(false, "seed %d danced %d of its %d figures" % [seed, danced.size(), style.moves])
		var bars: int = 64 / style.change_bars
		if changes < bars - 1:
			check(false, "seed %d changed only %d times in %d goes" % [seed, changes, bars])
	check(
		good > 100 and plain > 200,
		"good dancers (%d) and plain ones (%d) looked at" % [good, plain]
	)
	# Good dancers next to each other do not all start on the same figure.
	var starts: Dictionary[int, bool] = {}
	for seed: int in 40:
		var style: DanceStyle = DanceStyle.random(seed)
		if style.moves > 2:
			starts[style.figure_at(0.0)] = true
	check(starts.size() >= 3, "they start on figures of their own (%d)" % starts.size())


func test_a_good_dancer_dances_its_next_figure_from_the_bar_line() -> void:
	var alien: Alien = Alien.new(12)
	add_child(alien)
	alien.place(Vector3.ZERO, 0.0)
	var style: DanceStyle = alien.style
	style.skill = DanceStyle.Skill.GOOD
	style.accent = DanceStyle.Accent.NONE
	style.groove_beats = 1.0
	style.groove_late = 0.0
	style.groove_size = 1.0
	style.crouch = 0.0
	style.lazy = 1.0
	style.moves = 2
	style.change_bars = 1
	style.seed = 12
	style.set_figure(
		0, Vector3i(DanceStyle.Groove.BOUNCE, DanceStyle.Arms.HANG, DanceStyle.Head.STILL)
	)
	style.set_figure(
		1, Vector3i(DanceStyle.Groove.TICK, DanceStyle.Arms.HANG, DanceStyle.Head.STILL)
	)
	eq(style.start(), 0, "it starts on its first figure")
	var clock: DanceClock = DanceClock.now()
	var bar: float = DanceClock.BEATS_A_BAR
	# A bar of the first figure: it bounces and keeps upright.
	var first: Vector2 = _sway(alien, 0.1, bar - 0.4)
	eq(alien.dance.figure, 0, "the first bar is its first figure")
	check(first.x > 0.02, "and it bounces (%.3f)" % first.x)
	check(first.y < 0.01, "upright (%.3f)" % first.y)
	# The next bar, the second: it tips from side to side like a metronome.
	var second: Vector2 = _sway(alien, bar + 0.1, 2.0 * bar - 0.4)
	eq(alien.dance.figure, 1, "the second bar is its second figure")
	check(second.y > 0.15, "and it tips over from side to side (%.3f)" % second.y)
	# And round again.
	_sway(alien, 2.0 * bar + 0.1, 2.0 * bar + 0.5)
	eq(alien.dance.figure, 0, "the third bar is its first again")
	clock.frame = -1
	alien.free()


func test_the_arms_go_out_to_their_own_sides() -> void:
	var looked: int = 0
	for seed: int in range(1, 60):
		var alien: Alien = Alien.new(seed)
		if alien.arm_count() < 2:
			alien.free()
			continue
		add_child(alien)
		alien.place(Vector3.ZERO, 0.0)
		var style: DanceStyle = alien.style
		style.moves = 1
		style.accent = DanceStyle.Accent.NONE
		style.arms = DanceStyle.Arms.FLAP
		style.arms_beats = 1.0
		style.arms_late = 0.0
		# On the beat, when a flap is out.
		_sway(alien, 2.0 - Dance.AHEAD * DanceClock.now().beats_a_second, 2.0)
		for hand: int in alien.arm_count():
			var out: float = alien.pose.hand_goals[hand].x - alien.shoulder(hand).x
			if out * alien.arm_side(hand) <= 0.05:
				check(false, "seed %d: hand %d goes to the wrong side (%.3f)" % [seed, hand, out])
		looked += 1
		alien.free()
	DanceClock.now().frame = -1
	check(looked > 20, "on many bodies (%d)" % looked)


func test_the_card_knows_every_move_by_the_same_numbers() -> void:
	var source: String = FileAccess.get_file_as_string(SHADER)
	check(not source.is_empty(), "the card's copy is there")
	var enums: Array = [
		[DanceStyle.Groove, "", "groove == "],
		[DanceStyle.Arms, "A_", "arms_move == "],
		[DanceStyle.Head, "H_", "head_move == "],
		[DanceStyle.Accent, "X_", "accent == "],
	]
	for each: Array in enums:
		var values: Dictionary = each[0]
		for key: String in values:
			var named: String = each[1] + key
			check(
				source.contains("%s = %d" % [named, values[key]]),
				"%s is %d on the card" % [named, values[key]]
			)
			if values[key] > 0:
				check(source.contains(each[2] + named), "and the card dances %s" % named)
	var constants: Dictionary = (Dance as Script).get_script_constant_map()
	for name: String in [
		"AHEAD",
		"QUICKEST",
		"CALM_QUICKEST",
		"HIT_FADE",
		"HOLD",
		"LONG_HOLD",
		"WIND_UP",
		"JELLY_RATE",
		"JELLY_SETTLE",
		"BOBBLE_RATE",
		"NOTCH",
	]:
		check(
			source.contains("const float %s = %s;" % [name, constants[name]]),
			"%s is the same on the card" % name
		)
	# Every place a hand goes is one of the card's `vec3(x, y, z)`s.
	var written: Array[Vector3] = []
	var found: RegEx = RegEx.create_from_string("vec3\\((-?[0-9.]+), (-?[0-9.]+), (-?[0-9.]+)\\)")
	for hit: RegExMatch in found.search_all(source):
		written.append(
			Vector3(
				hit.get_string(1).to_float(),
				hit.get_string(2).to_float(),
				hit.get_string(3).to_float()
			)
		)
	var places: int = 0
	for name: String in constants:
		var value: Variant = constants[name]
		var each: Array[Vector3] = []
		if value is Vector3:
			each.append(value)
		elif value is Array and not (value as Array).is_empty() and value[0] is Vector3:
			each.assign(value)
		for place: Vector3 in each:
			places += 1
			var there: bool = written.any(
				func(one: Vector3) -> bool: return one.distance_to(place) < 0.0001
			)
			check(there, "%s %s is on the card too" % [name, place])
	check(places > 40, "every place a hand goes (%d)" % places)


func test_the_card_is_told_the_figures_and_the_skill() -> void:
	for seed: int in [3, 12, 40, 77, 101]:
		var alien: Alien = Alien.new(seed)
		var style: DanceStyle = alien.style
		var far: FarAlien = FarAlien.read(alien)
		if not far.fits:
			alien.free()
			continue
		var row: Callable = func(index: int) -> Vector4:
			var at: int = index * 4
			return Vector4(
				far.numbers[at], far.numbers[at + 1], far.numbers[at + 2], far.numbers[at + 3]
			)
		var big: float = DanceStyle.SKILL_SIZE[style.skill]
		near(row.call(18).w, style.groove_size * big, 0.0001, "the groove as big as its skill")
		near(row.call(20).w, style.head_size * big, 0.0001, "and the head")
		var more: Vector4 = row.call(26)
		eq(int(more.x), style.moves, "how many figures")
		eq(int(more.y), style.change_bars, "every how many bars")
		eq(int(more.z), style.start(), "which it starts on")
		near(more.w, DanceStyle.SKILL_CRISP[style.skill], 0.0001, "how crisp")
		var figures: Vector4 = row.call(27)
		for index: int in range(1, DanceStyle.FIGURES):
			var packed: int = int(figures[index - 1])
			var moves: Vector3i = Vector3i(packed % 32, (packed / 32) % 32, packed / 1024)
			eq(moves, style.figure(index), "figure %d, unpacked as the card does" % (index + 1))
		near(figures.w, DanceStyle.SKILL_REACH[style.skill], 0.0001, "and how far its hands get")
		alien.free()


## Friends in a ring bob together (package B's `GuestFloor.keep_time`): a good
## dancer among them keeps its figures and when it changes them, and every
## figure dances to the ring's time.
func test_a_good_dancer_among_friends_keeps_the_ring_s_time_in_every_figure() -> void:
	var looked: int = 0
	for seed: int in 200:
		var style: DanceStyle = DanceStyle.random(seed)
		if style.moves < 2:
			continue
		var friend: DanceStyle = DanceStyle.random(seed + 1000)
		var figures: Array[Vector3i] = []
		var order: Array[int] = []
		for index: int in DanceStyle.FIGURES:
			figures.append(style.figure(index))
		for bar: int in 16:
			order.append(style.figure_at(bar * DanceClock.BEATS_A_BAR + 0.5))
		var pace: float = style.arms_beats / style.groove_beats
		GuestFloor.keep_time(style, friend)
		var same: bool = (
			style.groove_beats == friend.groove_beats
			and style.groove_late == friend.groove_late
			and style.head_beats == friend.groove_beats
			and style.head_late == friend.groove_late
			and is_equal_approx(style.arms_beats, friend.groove_beats * pace)
			and style.arms_late == friend.groove_late
		)
		for index: int in DanceStyle.FIGURES:
			same = same and style.figure(index) == figures[index]
		for bar: int in 16:
			same = same and style.figure_at(bar * DanceClock.BEATS_A_BAR + 0.5) == order[bar]
		if not same:
			check(false, "seed %d does not keep its friend's time and its own figures" % seed)
		looked += 1
	check(looked > 50, "with many good dancers (%d)" % looked)


func test_the_lobby_stands_still() -> void:
	for seed: int in 200:
		var style: DanceStyle = DanceStyle.random(seed, DanceRanges.still())
		var still: bool = (
			style.skill == DanceStyle.Skill.PLAIN
			and style.moves == 1
			and style.groove_size == 0.0
			and style.arms == DanceStyle.Arms.HANG
			and style.head == DanceStyle.Head.STILL
			and style.accent == DanceStyle.Accent.NONE
		)
		if not still:
			check(false, "seed %d dances in the lobby: %s" % [seed, style.describe()])
	check(true, "looked")


## Dance `alien` by hand from one beat to another, a frame at a time at 120
## beats a minute with the whole room going, and say how far its hips went
## down and how far it tipped over, at the most.
func _sway(alien: Alien, from: float, to: float) -> Vector2:
	var clock: DanceClock = DanceClock.now()
	clock.playing = true
	clock.energy = 1.0
	clock.beats_a_second = 2.0
	clock.open = 1.0
	clock.fx = 0.0
	clock.beat = from
	var most: Vector2 = Vector2.ZERO
	while clock.beat <= to:
		# By hand, so that the clock does not read the song in between.
		clock.frame = Engine.get_process_frames()
		alien.dance.amount = 1.0
		alien.update(FRAME)
		most.x = maxf(most.x, -alien.pose.hips.y)
		most.y = maxf(most.y, absf(alien.pose.roll))
		clock.beat += FRAME * clock.beats_a_second
	return most
