class_name DanceStyle
extends RefCounted
## How one alien dances, as plain data: what it listens to, how good a
## dancer it is, its moves (a groove for its body, a move for its arms, one
## for its head: a "figure"), and an accent now and then. A `Dance` turns one
## of these into motion. Made from a seed (`DanceStyle.random`), inside the
## limits in `DanceRanges`.
##
## A few clear moves at a time, each landing on its beat, read better than
## everything wiggling at once: that is why a figure is one of each and not
## a mix. Plain dancers (most of the crowd, as in a real club) have one
## figure, made of the common moves, and dance it smaller and softer. Good
## and great dancers have two to four figures, many of them the cool or the
## wacky moves, dance them bigger and crisper, and go on to the next one on
## a bar line every so many bars (`moves`, `change_bars`): the figure danced
## is worked out from the song's place, never from frames.

## What the body does, every go.
## - BOUNCE: the hips drop on the beat and come back up.
## - SWAY: weight from one side to the other, the free foot tapping.
## - ROCK: the body tips forwards on the beat.
## - TWIST: the body turns left and right on planted feet.
## - STOMP: one foot after another is lifted and slammed down on the beat
##   (six legs make a ripple).
## - PUMP: it squashes flat on the beat and stretches tall between.
## - HULA: the hips go round in a circle.
## - HOP: off the floor between the beats, landing on them.
## - STEP: the two-step: a step to one side and then the other, dipping as
##   it lands, the foot left behind lifting in after it.
## - SHRUG: the shoulders bounce up on the beat, one side and then the other.
## - JACK: house jacking: the chest pumps forward on every beat and the hips
##   back, a wave through the body.
## - RUN: the running man, or a skank: knees up one after the other, the
##   body dipping as each comes down.
## - SHUFFLE: the shuffle: the body snaps from one side to the other on its
##   feet, the feet flicking twice a go.
## - JELLY: every beat sets the whole body wobbling, like a jelly.
## - TICK: it tips far over to one side, then the other, like a metronome:
##   further than anything with a spine could.
## - MELT: it melts down lower and wider all through the bar and springs
##   back up on the bar line.
## - WIND: the body winds round on its feet a notch every beat, the legs
##   twisting under it, and lets go on the bar line.
## - BODYROLL: a wave up the body every go: the hips push forward, then the
##   chest, then the head (a star's move, iteration 9, package D).
enum Groove {
	BOUNCE,
	SWAY,
	ROCK,
	TWIST,
	STOMP,
	PUMP,
	HULA,
	HOP,
	STEP,
	SHRUG,
	JACK,
	RUN,
	SHUFFLE,
	JELLY,
	TICK,
	MELT,
	WIND,
	BODYROLL,
}
## What the arms do.
## - HANG: nothing; they swing with the body.
## - PUMP: one fist punches up on the beat.
## - SWITCH: left fist, right fist.
## - ROOF: both hands push up.
## - WAVE: both hands overhead, from side to side.
## - POINT: one hand up and out, then down across the body.
## - ROBOT: each arm snaps from one stiff pose to the next.
## - CLAP: the hands meet in front, on the second and fourth beats.
## - ROLL: the hands go round each other in front.
## - FLAP: tucked in, and out to the sides on the beat.
## - FOLLOW: one hand goes up and down with the notes of what it listens
##   to, the other the opposite way.
## - LASSO: one hand goes round overhead.
## - SHAKE: both hands out, shaking with every hit of what it listens to.
## - SWING: fists low in front, swinging from side to side with the body:
##   what most people's arms do.
## - PUNCH: fists punch forward in turn, boxing the air.
## - FISH: big fish (hands wide apart), little fish (close), cardboard box
##   (the top of the box, the bottom): the rave classic.
## - VOGUE: the hands snap from one frame of the face to the next.
## - SPRINKLER: one hand behind the head, the other arm out in front,
##   ticking across in steps and sweeping back.
## - MOWER: the lawnmower: the leading hand yanks a cord up from low across
##   the body on the beat, the other holding the handle.
## - RIPPLE: arms out to the sides, a wave going along them from one hand
##   to the other.
## - WINDMILL: the arms go round and round at the sides, all the way.
## - FLAIL: each hand thrown somewhere new every half a go.
## - CONDUCT: the leading hand beats time in the shape of the bar (down,
##   in, out, up), the other held at the chest.
## - HYPE: both fists pump the air over the head on the beat, and every
##   other go the leading hand points out at the crowd: the hype man (a
##   star's move, iteration 9, package D).
## - GUITAR: air guitar: the leading hand strums down at the hip on the
##   beat, the other holds the neck out to its side, sliding along it (a
##   star's move).
enum Arms {
	HANG,
	PUMP,
	SWITCH,
	ROOF,
	WAVE,
	POINT,
	ROBOT,
	CLAP,
	ROLL,
	FLAP,
	FOLLOW,
	LASSO,
	SHAKE,
	SWING,
	PUNCH,
	FISH,
	VOGUE,
	SPRINKLER,
	MOWER,
	RIPPLE,
	WINDMILL,
	FLAIL,
	CONDUCT,
	HYPE,
	GUITAR,
}
## What the head does: nothing, a nod, a hard nod with the body behind it, a
## tilt from side to side, a look left and right; the chin up on the beat
## (UP), a wag from side to side (WAG), round in a circle (CIRCLE), snapped
## round far further than a neck goes and back (OWL), and wobbling on its
## neck after every beat like a bobblehead (BOBBLE).
enum Head { STILL, NOD, BANG, TILT, LOOK, UP, WAG, CIRCLE, OWL, BOBBLE }
## The big thing, once every so many bars.
## - JUMP: off the floor, landing on the beat.
## - SPIN: a jump with a whole turn in the air.
## - DROP: down into a deep squat for a beat.
## - FREEZE: arms flung out, and still for a beat.
## - TURN: it turns to face another way, and back the next time.
## - SHIMMY: a beat of shaking from side to side.
## - STRETCH: up tall, hands in the air.
## - BOW: a deep bow.
## - PIROUETTE: a whole turn on its feet, its legs winding under it.
## - POSE: strikes a pose: a hand on the hip, the other up, chin up.
## - CLAPS: three quick claps over its head.
## - HELLO: waves at the stage, a hand up high.
## - CALLOUT: points straight out at whoever it faces, chin up, leaning
##   back, the other hand on its hip: "you!" (a star's move, iteration 9,
##   package D).
enum Accent {
	NONE,
	JUMP,
	SPIN,
	DROP,
	FREEZE,
	TURN,
	SHIMMY,
	STRETCH,
	BOW,
	PIROUETTE,
	POSE,
	CLAPS,
	HELLO,
	CALLOUT,
}
## How good a dancer it is. PLAIN dances one figure of the common moves,
## smaller and softer; GOOD has two or three figures, many of them cool,
## and changes every few bars; GREAT has three or four, more of them cool or
## wacky, bigger and crisper, and changes more often. STAR is a guest on a
## star spot showing off (`showing_off`, iteration 9, package D): bigger and
## crisper still. Nobody in the crowd is drawn a star (`DanceRanges.skills`).
enum Skill { PLAIN, GOOD, GREAT, STAR }

## How many poses a robot's arms (or a flail's hands) go through before
## they start again.
const ROBOT_POSES: int = 4
const ROBOT_STEPS: int = 8
## The most figures a dancer has.
const FIGURES: int = 4
## By `Skill`: how big its moves are (its groove, head and accent, against
## the style's own sizes), how crisp its hits are (how fast a hit fades,
## against `Dance.HIT_FADE`), and how far its hands get to the pose its arms
## are after (1 is all the way). The shares of each are in `DanceRanges`.
# gdlint: disable=class-variable-name
static var SKILL_SIZE: Array[float] = [0.75, 1.0, 1.25, 1.45]
static var SKILL_CRISP: Array[float] = [0.7, 1.0, 1.3, 1.5]
static var SKILL_REACH: Array[float] = [0.75, 0.95, 1.0, 1.0]
# gdlint: enable=class-variable-name

## The seed it was made from.
var seed: int = 0
var ear: DanceClock.Ear = DanceClock.Ear.KICK
## 0 to 1: how much of the dance is left while what it listens to is silent,
## and how much harder a loud hit makes it move.
var lazy: float = 0.5
var punch: float = 0.3
var skill: Skill = Skill.PLAIN

## The first figure: what the body does, every go.
var groove: Groove = Groove.BOUNCE
## How many beats a go takes, how long after the beat it lands (in beats),
## and how big it is (1 is the usual). The timing of every figure's moves.
var groove_beats: float = 1.0
var groove_late: float = 0.0
var groove_size: float = 1.0
## How low it carries itself, 0 to 1.
var crouch: float = 0.0

var arms: Arms = Arms.HANG
var arms_beats: float = 1.0
var arms_late: float = 0.0
var arms_size: float = 1.0
## Which hand leads, for the moves that use one: 0 the left, 1 the right.
var hand: int = 1
## The poses a robot's arms go through (and where a flail throws its hands).
var poses: PackedInt32Array = PackedInt32Array()

var head: Head = Head.NOD
var head_beats: float = 1.0
var head_late: float = 0.0
var head_size: float = 1.0
## How wide the mouth opens with what it listens to. 0 keeps it shut.
var sing: float = 0.0

## How many figures it goes through (1 dances only the first), and every how
## many bars it goes on to the next.
var moves: int = 1
var change_bars: int = 4
## The second, third and fourth figures. A dancer with fewer has figures of
## its kind here all the same, which it does not dance.
var groove_2: Groove = Groove.BOUNCE
var arms_2: Arms = Arms.HANG
var head_2: Head = Head.NOD
var groove_3: Groove = Groove.BOUNCE
var arms_3: Arms = Arms.HANG
var head_3: Head = Head.NOD
var groove_4: Groove = Groove.BOUNCE
var arms_4: Arms = Arms.HANG
var head_4: Head = Head.NOD

var accent: Accent = Accent.NONE
## Every how many bars, on which beat of the bar, and how big.
var accent_bars: int = 2
var accent_beat: int = 0
var accent_size: float = 1.0
## Which way it goes round, for whatever goes round: 1 or -1.
var way: float = 1.0


## A style from a seed: the same seed and the same ranges give the same
## dance. A creature and its dance are made from the same seed, so an alien
## seen once can be made again whole.
static func random(from_seed: int, ranges: DanceRanges = null) -> DanceStyle:
	if ranges == null:
		ranges = DanceRanges.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	# Not the creature's own dice: its body must not decide its dance.
	rng.seed = from_seed * 40503 + 977
	var style: DanceStyle = DanceStyle.new()
	style.seed = from_seed
	style.ear = _pick(rng, ranges.ears)
	style.lazy = _in(rng, ranges.lazy)
	style.punch = _in(rng, ranges.punch)
	style.skill = _pick(rng, ranges.skills)
	var late: float = ranges.late[style.ear]

	style.groove_beats = _pick(rng, ranges.beats[style.ear])
	style.groove_late = late
	if rng.randf() < ranges.offbeat_chance:
		style.groove_late += style.groove_beats * 0.5
	style.groove_size = _in(rng, ranges.groove_size)
	style.crouch = _in(rng, ranges.crouch)

	style.arms_beats = style.groove_beats
	var speed: float = rng.randf()
	if speed < ranges.arm_half_chance:
		style.arms_beats *= 2.0
	elif speed < ranges.arm_half_chance + ranges.arm_double_chance:
		style.arms_beats *= 0.5
	style.arms_late = style.groove_late
	style.arms_size = _in(rng, ranges.arm_size)
	style.hand = rng.randi_range(0, 1)
	for step: int in ROBOT_STEPS:
		style.poses.append(rng.randi_range(0, ROBOT_POSES - 1))

	style.head_beats = style.groove_beats
	style.head_late = style.groove_late
	style.head_size = _in(rng, ranges.head_size)
	if rng.randf() < ranges.sing_chance:
		style.sing = _in(rng, ranges.sing)

	_figures(style, rng, ranges)

	var plain: bool = style.skill == Skill.PLAIN
	style.accent = _pick(rng, ranges.plain_accents if plain else ranges.cool_accents)
	style.accent_bars = _pick(rng, ranges.accent_bars)
	style.accent_beat = _pick(rng, ranges.accent_beats)
	style.accent_size = _in(rng, ranges.accent_size)
	style.way = 1.0 if rng.randf() < 0.5 else -1.0
	return style


## How a guest dances as a star on a star spot (iteration 9, package D: "it
## will dance harder"): its own first figure, so that it is still itself up
## there, and `FIGURES - 1` show-off figures from the star's bags
## (`DanceRanges.star_grooves`...), going round them every bar or two;
## `Skill.STAR`, so bigger and crisper than anybody in the crowd; never
## smaller than `DanceRanges.star_least`; an accent from the star's bag
## every bar or two; and it keeps going when its part of the song goes
## quiet. A plain dancer or an odd body gets it all the same: the funny
## looking guy shows off too. The same guest shows off the same way every
## time (its own dice, from its seed).
static func showing_off(style: DanceStyle, ranges: DanceRanges = null) -> DanceStyle:
	if ranges == null:
		ranges = DanceRanges.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = style.seed * 7919 + 4211
	var star: DanceStyle = style.copied()
	star.skill = Skill.STAR
	star.moves = FIGURES
	star.change_bars = _pick(rng, ranges.star_change)
	var least: float = ranges.star_least
	star.groove_size = maxf(style.groove_size, least)
	star.arms_size = maxf(style.arms_size, least)
	star.head_size = maxf(style.head_size, least)
	star.accent_size = maxf(style.accent_size, least)
	star.lazy = maxf(style.lazy, ranges.star_lazy)
	star.punch = maxf(style.punch, 0.4)
	var grooves: Array[int] = [star.groove]
	var arm_moves: Array[int] = [star.arms]
	for index: int in range(1, FIGURES):
		var made: Vector3i = Vector3i.ZERO
		for attempt: int in 6:
			made.x = _pick(rng, ranges.star_grooves)
			if not grooves.has(made.x):
				break
		for attempt: int in 6:
			made.y = _pick(rng, ranges.star_arm_moves)
			if not arm_moves.has(made.y):
				break
		made.z = _pick(rng, ranges.star_head_moves)
		grooves.append(made.x)
		arm_moves.append(made.y)
		star.set_figure(index, made)
	star.accent = _pick(rng, ranges.star_accents)
	star.accent_bars = _pick(rng, ranges.star_accent_bars)
	return star


## A star's parade: every show-off move there is, one figure after another
## (the user, 2026-11-29: "they should do all the dance moves, they should
## move the best dancers in the world, not how they behave in the floor").
## Its own first figure, then a figure for every arm move of the star's bag
## in an order of its own, each with another groove and a head: `Dance`
## goes through them on bar lines (`place_in`) in place of the star's four.
## How hard it dances is still the music's: quiet when the music is, still
## in the silence. The same guest parades the same way every time.
static func parade_of(star: DanceStyle, ranges: DanceRanges = null) -> Array[Vector3i]:
	if ranges == null:
		ranges = DanceRanges.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = star.seed * 104729 + 1237
	var grooves: Array[int] = _shuffled(rng, ranges.star_grooves, star.groove)
	var arm_moves: Array[int] = _shuffled(rng, ranges.star_arm_moves, star.arms)
	var parade: Array[Vector3i] = [star.figure(0)]
	for index: int in arm_moves.size():
		var groove_of: int = grooves[index % grooves.size()] if not grooves.is_empty() else 0
		parade.append(Vector3i(groove_of, arm_moves[index], _pick(rng, ranges.star_head_moves)))
	return parade


## Where a star is in a parade of `count` figures at a place in the song:
## the next one every `change_bars` bars, on the bar line.
func place_in(beat: float, count: int) -> int:
	var span: float = maxi(change_bars, 1) * DanceClock.BEATS_A_BAR
	return posmod(floori(beat / span) + start(), maxi(count, 1))


## Each different move of a bag once, but `without`, in an order of the
## dice's.
static func _shuffled(rng: RandomNumberGenerator, bag: Array, without: int) -> Array[int]:
	var found: Array[int] = []
	for move: int in bag:
		if move != without and not found.has(move):
			found.append(move)
	for index: int in range(found.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var kept: int = found[index]
		found[index] = found[other]
		found[other] = kept
	return found


## How a guest dances as a star that takes it easy up there (the user: "they
## always have the chance to dance pretty calm in the star spot too"): one
## figure of the calm moves (`DanceRanges.calm_grooves`...), plain, at half
## the pace, `DanceRanges.calm_size` of its size, no accent. Under the
## spotlight all the same.
static func taking_it_easy(style: DanceStyle, ranges: DanceRanges = null) -> DanceStyle:
	if ranges == null:
		ranges = DanceRanges.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = style.seed * 6271 + 83
	var calm: DanceStyle = style.copied()
	calm.skill = Skill.PLAIN
	calm.moves = 1
	calm.set_figure(
		0,
		Vector3i(
			_pick(rng, ranges.calm_grooves),
			_pick(rng, ranges.calm_arm_moves),
			_pick(rng, ranges.calm_head_moves)
		)
	)
	calm.groove_beats = maxf(style.groove_beats, 1.0) * 2.0
	calm.head_beats = calm.groove_beats
	calm.arms_beats = calm.groove_beats
	calm.groove_size = style.groove_size * ranges.calm_size
	calm.head_size = style.head_size * ranges.calm_size
	calm.accent = Accent.NONE
	return calm


## A style of its own with everything this one has.
func copied() -> DanceStyle:
	var made: DanceStyle = DanceStyle.new()
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = get(property["name"])
			made.set(property["name"], value.duplicate() if value is PackedInt32Array else value)
	return made


## The moves of one figure, from 0 (the first) to `FIGURES - 1`: a groove,
## arms and a head, as numbers.
func figure(index: int) -> Vector3i:
	match index:
		1:
			return Vector3i(groove_2, arms_2, head_2)
		2:
			return Vector3i(groove_3, arms_3, head_3)
		3:
			return Vector3i(groove_4, arms_4, head_4)
	return Vector3i(groove, arms, head)


func set_figure(index: int, moves_of: Vector3i) -> void:
	match index:
		0:
			groove = moves_of.x as Groove
			arms = moves_of.y as Arms
			head = moves_of.z as Head
		1:
			groove_2 = moves_of.x as Groove
			arms_2 = moves_of.y as Arms
			head_2 = moves_of.z as Head
		2:
			groove_3 = moves_of.x as Groove
			arms_3 = moves_of.y as Arms
			head_3 = moves_of.z as Head
		3:
			groove_4 = moves_of.x as Groove
			arms_4 = moves_of.y as Arms
			head_4 = moves_of.z as Head


## Which figure it dances at a place in the song (in beats since the music
## started): the next one every `change_bars` bars, on the bar line, each
## dancer starting at a figure of its own.
func figure_at(beat: float) -> int:
	if moves <= 1:
		return 0
	var span: float = maxi(change_bars, 1) * DanceClock.BEATS_A_BAR
	return posmod(floori(beat / span) + start(), moves)


## Which figure it starts on: from its seed, so that good dancers next to
## each other are not all on the same one.
func start() -> int:
	return posmod(seed, 12)


## The style in a few words: "kick: bounce swing nod, jump every 2 bars",
## and for a good dancer every figure, and how often it changes: "great
## hat: run fish owl, jelly windmill bobble, new move every bar, spin every
## 2 bars".
func describe() -> String:
	var who: String = "" if skill == Skill.PLAIN else _word(Skill.keys()[skill]) + " "
	var words: PackedStringArray = ["%s%s: %s" % [who, _word(DanceClock.Ear.keys()[ear]), _says(0)]]
	for index: int in range(1, mini(moves, FIGURES)):
		words.append(_says(index))
	if moves > 1:
		words.append(
			"new move every bar" if change_bars == 1 else "new move every %d bars" % change_bars
		)
	if accent != Accent.NONE:
		var every: String = "every bar" if accent_bars == 1 else "every %d bars" % accent_bars
		words.append("%s %s" % [_word(Accent.keys()[accent]), every])
	return ", ".join(words)


## Everything in it as a dictionary: for comparing two styles.
func to_dict() -> Dictionary:
	var data: Dictionary = {}
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			data[property["name"]] = get(property["name"])
	return data


## A figure's moves in words: "bounce swing nod" (hanging arms and a still
## head are left out).
func _says(index: int) -> String:
	var moves_of: Vector3i = figure(index)
	var words: PackedStringArray = [_word(Groove.keys()[moves_of.x])]
	if moves_of.y != Arms.HANG:
		words.append(_word(Arms.keys()[moves_of.y]))
	if moves_of.z != Head.STILL:
		words.append(_word(Head.keys()[moves_of.z]))
	return " ".join(words)


## Its figures, as good as it is: a plain dancer one of the common moves; a
## good or great one as many as it draws, each part from the common moves
## now and then and from the cool ones the rest of the time, and no two
## figures with the same groove or the same arms if the dice can help it.
static func _figures(style: DanceStyle, rng: RandomNumberGenerator, ranges: DanceRanges) -> void:
	var common: float = 1.0
	match style.skill:
		Skill.GOOD:
			style.moves = _pick(rng, ranges.good_moves)
			style.change_bars = _pick(rng, ranges.good_change)
			common = ranges.good_common_chance
		Skill.GREAT:
			style.moves = _pick(rng, ranges.great_moves)
			style.change_bars = _pick(rng, ranges.great_change)
			common = ranges.great_common_chance
		_:
			style.moves = 1
	style.moves = clampi(style.moves, 1, FIGURES)
	var grooves: Array[int] = []
	var arm_moves: Array[int] = []
	# All four are drawn, whether it dances them or not: more `moves` (in the
	# lab, or a recipe for aliens) brings in figures of its kind.
	for index: int in FIGURES:
		var made: Vector3i = Vector3i.ZERO
		for attempt: int in 4:
			made.x = _pick(
				rng, ranges.plain_grooves if rng.randf() < common else ranges.cool_grooves
			)
			if not grooves.has(made.x):
				break
		for attempt: int in 4:
			var bag: Array = (
				ranges.plain_arm_moves if rng.randf() < common else ranges.cool_arm_moves
			)
			made.y = _pick(rng, bag)
			if not arm_moves.has(made.y):
				break
		made.z = _pick(
			rng, ranges.plain_head_moves if rng.randf() < common else ranges.cool_head_moves
		)
		grooves.append(made.x)
		arm_moves.append(made.y)
		style.set_figure(index, made)


static func _word(key: String) -> String:
	return key.to_lower()


static func _in(rng: RandomNumberGenerator, limits: Vector2) -> float:
	return rng.randf_range(limits.x, limits.y)


static func _pick(rng: RandomNumberGenerator, bag: Array) -> Variant:
	return bag[rng.randi_range(0, bag.size() - 1)]
