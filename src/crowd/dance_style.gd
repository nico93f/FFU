class_name DanceStyle
extends RefCounted
## How one alien dances, as plain data: what it listens to, a groove for its
## body, a move for its arms, one for its head, and an accent now and then.
## A `Dance` turns one of these into motion. Made from a seed
## (`DanceStyle.random`), inside the limits in `DanceRanges`.
##
## A few clear moves, each landing on its beat, read better than everything
## wiggling at once: that is why a style is one of each and not a mix.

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
enum Groove { BOUNCE, SWAY, ROCK, TWIST, STOMP, PUMP, HULA, HOP }
## What the arms do.
## - HANG: nothing; they swing with the body.
## - PUMP: one fist punches up on the beat.
## - SWITCH: left fist, right fist.
## - ROOF: both hands push up.
## - WAVE: both hands overhead, from side to side.
## - POINT: one hand up and out, then down across the body.
## - ROBOT: each arm snaps from one stiff pose to the next.
## - CLAP: the hands meet in front.
## - ROLL: the hands go round each other in front.
## - FLAP: tucked in, and out to the sides on the beat.
## - FOLLOW: one hand goes up and down with the notes of what it listens
##   to, the other the opposite way.
## - LASSO: one hand goes round overhead.
## - SHAKE: both hands out, shaking with every hit of what it listens to.
enum Arms { HANG, PUMP, SWITCH, ROOF, WAVE, POINT, ROBOT, CLAP, ROLL, FLAP, FOLLOW, LASSO, SHAKE }
## What the head does: nothing, a nod, a hard nod with the body behind it, a
## tilt from side to side, a look left and right.
enum Head { STILL, NOD, BANG, TILT, LOOK }
## The big thing, once every so many bars.
## - JUMP: off the floor, landing on the beat.
## - SPIN: a jump with a whole turn in the air.
## - DROP: down into a deep squat for a beat.
## - FREEZE: arms flung out, and still for a beat.
## - TURN: it turns to face another way, and back the next time.
## - SHIMMY: a beat of shaking from side to side.
## - STRETCH: up tall, hands in the air.
enum Accent { NONE, JUMP, SPIN, DROP, FREEZE, TURN, SHIMMY, STRETCH }

## How many poses a robot's arms go through before they start again.
const ROBOT_POSES: int = 4
const ROBOT_STEPS: int = 8

## The seed it was made from.
var seed: int = 0
var ear: DanceClock.Ear = DanceClock.Ear.KICK
## 0 to 1: how much of the dance is left while what it listens to is silent,
## and how much harder a loud hit makes it move.
var lazy: float = 0.5
var punch: float = 0.3

var groove: Groove = Groove.BOUNCE
## How many beats a go takes, how long after the beat it lands (in beats),
## and how big it is (1 is the usual).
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
## The poses a robot's arms go through.
var poses: PackedInt32Array = PackedInt32Array()

var head: Head = Head.NOD
var head_beats: float = 1.0
var head_late: float = 0.0
var head_size: float = 1.0
## How wide the mouth opens with what it listens to. 0 keeps it shut.
var sing: float = 0.0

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
	var late: float = ranges.late[style.ear]

	style.groove = _pick(rng, ranges.grooves)
	style.groove_beats = _pick(rng, ranges.beats[style.ear])
	style.groove_late = late
	if rng.randf() < ranges.offbeat_chance:
		style.groove_late += style.groove_beats * 0.5
	style.groove_size = _in(rng, ranges.groove_size)
	style.crouch = _in(rng, ranges.crouch)

	style.arms = _pick(rng, ranges.arm_moves)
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
	if style.arms == Arms.CLAP:
		# A clap is on the second and fourth beats, whatever the body does.
		style.arms_beats = 2.0
		style.arms_late = 1.0

	style.head = _pick(rng, ranges.head_moves)
	style.head_beats = style.groove_beats
	style.head_late = style.groove_late
	style.head_size = _in(rng, ranges.head_size)
	if rng.randf() < ranges.sing_chance:
		style.sing = _in(rng, ranges.sing)

	style.accent = _pick(rng, ranges.accents)
	style.accent_bars = _pick(rng, ranges.accent_bars)
	style.accent_beat = _pick(rng, ranges.accent_beats)
	style.accent_size = _in(rng, ranges.accent_size)
	style.way = 1.0 if rng.randf() < 0.5 else -1.0
	return style


## The style in a few words: "kick: bounce, roof, nod, jump every 2 bars".
func describe() -> String:
	var words: PackedStringArray = [
		"%s: %s" % [_word(DanceClock.Ear.keys()[ear]), _word(Groove.keys()[groove])]
	]
	if arms != Arms.HANG:
		words.append(_word(Arms.keys()[arms]))
	if head != Head.STILL:
		words.append(_word(Head.keys()[head]))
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


static func _word(key: String) -> String:
	return key.to_lower()


static func _in(rng: RandomNumberGenerator, limits: Vector2) -> float:
	return rng.randf_range(limits.x, limits.y)


static func _pick(rng: RandomNumberGenerator, bag: Array) -> Variant:
	return bag[rng.randi_range(0, bag.size() - 1)]
