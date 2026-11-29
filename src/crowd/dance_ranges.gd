class_name DanceRanges
extends RefCounted
## The limits random dances are made within. THIS IS THE FILE TO EDIT to
## change how the aliens dance: what `DanceStyle.random` can come up with.
## It works like `CreatureRanges`:
##
## - a range, `Vector2(least, most)`: any value between the two;
## - a bag, `[1, 1, 2]`: one of these is drawn, so a value written more often
##   comes up more often. Take a move out of its bag and nobody does it; write
##   it five times and half the room does.
##
## Every move comes in two bags: the common ones (`plain_`), which plain
## dancers draw from, and the cool and wacky ones (`cool_`), which good and
## great dancers mostly draw from (see "how good a dancer is" below).
##
## `DanceRanges.new()` has the values below. A level that wants its own crowd
## (everybody jumps, nobody uses their arms) makes one, changes what it likes
## and hands it to `DanceStyle.random(seed, ranges)`.

# --- what it listens to ---
## Which part of the song an alien follows. It dances harder while that part
## is playing and coasts while it is not, so the room changes with the song.
var ears: Array[DanceClock.Ear] = [
	DanceClock.Ear.KICK,
	DanceClock.Ear.KICK,
	DanceClock.Ear.KICK,
	DanceClock.Ear.SNARE,
	DanceClock.Ear.SNARE,
	DanceClock.Ear.HAT,
	DanceClock.Ear.HAT,
	DanceClock.Ear.BASS,
	DanceClock.Ear.BASS,
	DanceClock.Ear.KEYS,
	DanceClock.Ear.LEAD,
	DanceClock.Ear.LEAD,
]
## How many beats one go of a move takes, by what the alien listens to, in
## the order of `DanceClock.Ear`: 1 is every beat, 2 every other beat, 0.5
## twice a beat. Those who follow the hats are quick, those who follow the
## keys are slow.
var beats: Array[Array] = [
	[1.0, 1.0, 1.0, 2.0],
	[2.0, 2.0, 1.0],
	[0.5, 0.5, 1.0],
	[1.0, 2.0, 2.0],
	[2.0, 2.0, 4.0],
	[1.0, 1.0, 2.0, 0.5],
]
## Whether it moves on the beat (0) or after it, in beats, by what it listens
## to: those who follow the snare land on the second and fourth beats.
var late: Array[float] = [0.0, 1.0, 0.0, 0.0, 0.0, 0.0]
## How often an alien moves half a go late instead: on the "and".
var offbeat_chance: float = 0.15
## How much of its dance is left while its part of the song is silent: 0
## stands still until it comes in, 1 does not care.
var lazy: Vector2 = Vector2(0.3, 0.65)
## How much harder a loud hit of its part makes it move.
var punch: Vector2 = Vector2(0.0, 0.6)

# --- how good a dancer is ---
## How many of the crowd are plain, good and great dancers. As in a real
## club most dance the plain things everybody does; a fair share are good,
## with cool moves they change every few bars, and a few are great. What
## each is like is below, and how big and crisp each dances is
## `DanceStyle.SKILL_SIZE`, `SKILL_CRISP` and `SKILL_REACH`.
var skills: Array[DanceStyle.Skill] = [
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.PLAIN,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GOOD,
	DanceStyle.Skill.GREAT,
	DanceStyle.Skill.GREAT,
	DanceStyle.Skill.GREAT,
]
## How many figures (a groove, arms and a head) a good and a great dancer go
## through, and every how many bars they go on to the next. A plain dancer
## has one.
var good_moves: Array[int] = [2, 2, 3]
var great_moves: Array[int] = [3, 4, 4]
var good_change: Array[int] = [2, 4, 4]
var great_change: Array[int] = [1, 2, 2]
## How often each move of a good and a great dancer's figures is one of the
## common ones (the `plain_` bags) rather than a cool one (the `cool_` bags).
var good_common_chance: float = 0.35
var great_common_chance: float = 0.15

# --- the groove: what the body does, every go ---
## The common moves, what plain dancers do (and good ones now and then).
var plain_grooves: Array[DanceStyle.Groove] = [
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.STEP,
	DanceStyle.Groove.STEP,
	DanceStyle.Groove.STEP,
	DanceStyle.Groove.STEP,
	DanceStyle.Groove.SHRUG,
	DanceStyle.Groove.SHRUG,
	DanceStyle.Groove.ROCK,
	DanceStyle.Groove.ROCK,
	DanceStyle.Groove.TWIST,
	DanceStyle.Groove.JACK,
	DanceStyle.Groove.STOMP,
	DanceStyle.Groove.PUMP,
	DanceStyle.Groove.TICK,
	DanceStyle.Groove.JELLY,
]
## The cool and the wacky ones, what good and great dancers mostly do.
var cool_grooves: Array[DanceStyle.Groove] = [
	DanceStyle.Groove.JACK,
	DanceStyle.Groove.JACK,
	DanceStyle.Groove.RUN,
	DanceStyle.Groove.RUN,
	DanceStyle.Groove.SHUFFLE,
	DanceStyle.Groove.SHUFFLE,
	DanceStyle.Groove.STOMP,
	DanceStyle.Groove.HOP,
	DanceStyle.Groove.HULA,
	DanceStyle.Groove.PUMP,
	DanceStyle.Groove.TWIST,
	DanceStyle.Groove.JELLY,
	DanceStyle.Groove.JELLY,
	DanceStyle.Groove.TICK,
	DanceStyle.Groove.MELT,
	DanceStyle.Groove.MELT,
	DanceStyle.Groove.WIND,
	DanceStyle.Groove.WIND,
]
## How big: 1 is the usual.
var groove_size: Vector2 = Vector2(0.6, 1.3)
## How low it carries itself while it dances: 0 upright, 1 as low as its
## legs let it.
var crouch: Vector2 = Vector2(0.0, 0.5)

# --- the arms (those that have any) ---
var plain_arm_moves: Array[DanceStyle.Arms] = [
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.PUMP,
	DanceStyle.Arms.PUMP,
	DanceStyle.Arms.PUMP,
	DanceStyle.Arms.CLAP,
	DanceStyle.Arms.CLAP,
	DanceStyle.Arms.SWITCH,
	DanceStyle.Arms.ROOF,
	DanceStyle.Arms.POINT,
	DanceStyle.Arms.WAVE,
	DanceStyle.Arms.FLAP,
]
var cool_arm_moves: Array[DanceStyle.Arms] = [
	DanceStyle.Arms.PUMP,
	DanceStyle.Arms.SWITCH,
	DanceStyle.Arms.ROOF,
	DanceStyle.Arms.WAVE,
	DanceStyle.Arms.POINT,
	DanceStyle.Arms.ROBOT,
	DanceStyle.Arms.ROBOT,
	DanceStyle.Arms.CLAP,
	DanceStyle.Arms.ROLL,
	DanceStyle.Arms.FLAP,
	DanceStyle.Arms.FOLLOW,
	DanceStyle.Arms.LASSO,
	DanceStyle.Arms.SHAKE,
	DanceStyle.Arms.PUNCH,
	DanceStyle.Arms.PUNCH,
	DanceStyle.Arms.FISH,
	DanceStyle.Arms.FISH,
	DanceStyle.Arms.VOGUE,
	DanceStyle.Arms.VOGUE,
	DanceStyle.Arms.SPRINKLER,
	DanceStyle.Arms.SPRINKLER,
	DanceStyle.Arms.MOWER,
	DanceStyle.Arms.MOWER,
	DanceStyle.Arms.RIPPLE,
	DanceStyle.Arms.RIPPLE,
	DanceStyle.Arms.WINDMILL,
	DanceStyle.Arms.WINDMILL,
	DanceStyle.Arms.FLAIL,
	DanceStyle.Arms.FLAIL,
	DanceStyle.Arms.CONDUCT,
]
## How far the hands go, against the length of the arm.
var arm_size: Vector2 = Vector2(0.75, 1.15)
## How often the arms go at half or double the speed of the body.
var arm_half_chance: float = 0.3
var arm_double_chance: float = 0.1

# --- the head ---
var plain_head_moves: Array[DanceStyle.Head] = [
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.STILL,
	DanceStyle.Head.STILL,
	DanceStyle.Head.STILL,
	DanceStyle.Head.UP,
	DanceStyle.Head.UP,
	DanceStyle.Head.TILT,
	DanceStyle.Head.LOOK,
]
var cool_head_moves: Array[DanceStyle.Head] = [
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.BANG,
	DanceStyle.Head.BANG,
	DanceStyle.Head.TILT,
	DanceStyle.Head.LOOK,
	DanceStyle.Head.UP,
	DanceStyle.Head.WAG,
	DanceStyle.Head.CIRCLE,
	DanceStyle.Head.OWL,
	DanceStyle.Head.OWL,
	DanceStyle.Head.BOBBLE,
	DanceStyle.Head.BOBBLE,
	DanceStyle.Head.STILL,
]
var head_size: Vector2 = Vector2(0.6, 1.3)
## How wide it opens its mouth to its part of the song, and how often it
## does at all.
var sing: Vector2 = Vector2(0.4, 1.0)
var sing_chance: float = 0.5

# --- the accent: one big thing, once every so many bars ---
## Plain dancers mostly have none; good and great ones nearly always do.
var plain_accents: Array[DanceStyle.Accent] = [
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.TURN,
	DanceStyle.Accent.STRETCH,
	DanceStyle.Accent.HELLO,
	DanceStyle.Accent.CLAPS,
]
var cool_accents: Array[DanceStyle.Accent] = [
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.SPIN,
	DanceStyle.Accent.SPIN,
	DanceStyle.Accent.DROP,
	DanceStyle.Accent.FREEZE,
	DanceStyle.Accent.TURN,
	DanceStyle.Accent.SHIMMY,
	DanceStyle.Accent.STRETCH,
	DanceStyle.Accent.BOW,
	DanceStyle.Accent.PIROUETTE,
	DanceStyle.Accent.PIROUETTE,
	DanceStyle.Accent.POSE,
	DanceStyle.Accent.POSE,
	DanceStyle.Accent.CLAPS,
	DanceStyle.Accent.HELLO,
]
## Every how many bars, and on which beat of the bar (0 is the first).
var accent_bars: Array[int] = [1, 1, 2, 2, 2, 4]
var accent_beats: Array[int] = [0, 0, 0, 0, 2, 3]
## How big: for a jump, how high.
var accent_size: Vector2 = Vector2(0.5, 1.2)

# --- a star on a star spot (iteration 9, package D) ---
## A guest put on a star spot keeps its own first figure and shows off with
## three more (`DanceStyle.showing_off`), from these bags: the cool and the
## wacky moves, and three only stars do (BODYROLL, HYPE, GUITAR; CALLOUT
## among the accents). Every how many bars it goes on to the next figure,
## and how often its accent comes (every bar or every other).
var star_grooves: Array[DanceStyle.Groove] = [
	DanceStyle.Groove.BODYROLL,
	DanceStyle.Groove.BODYROLL,
	DanceStyle.Groove.JACK,
	DanceStyle.Groove.RUN,
	DanceStyle.Groove.SHUFFLE,
	DanceStyle.Groove.HOP,
	DanceStyle.Groove.HULA,
	DanceStyle.Groove.STOMP,
	DanceStyle.Groove.JELLY,
	DanceStyle.Groove.TICK,
	DanceStyle.Groove.MELT,
	DanceStyle.Groove.WIND,
]
var star_arm_moves: Array[DanceStyle.Arms] = [
	DanceStyle.Arms.HYPE,
	DanceStyle.Arms.HYPE,
	DanceStyle.Arms.GUITAR,
	DanceStyle.Arms.GUITAR,
	DanceStyle.Arms.ROOF,
	DanceStyle.Arms.WAVE,
	DanceStyle.Arms.POINT,
	DanceStyle.Arms.ROBOT,
	DanceStyle.Arms.LASSO,
	DanceStyle.Arms.PUNCH,
	DanceStyle.Arms.FISH,
	DanceStyle.Arms.VOGUE,
	DanceStyle.Arms.SPRINKLER,
	DanceStyle.Arms.MOWER,
	DanceStyle.Arms.RIPPLE,
	DanceStyle.Arms.WINDMILL,
	DanceStyle.Arms.FLAIL,
]
var star_head_moves: Array[DanceStyle.Head] = [
	DanceStyle.Head.BANG,
	DanceStyle.Head.BANG,
	DanceStyle.Head.UP,
	DanceStyle.Head.NOD,
	DanceStyle.Head.CIRCLE,
	DanceStyle.Head.OWL,
	DanceStyle.Head.BOBBLE,
]
var star_accents: Array[DanceStyle.Accent] = [
	DanceStyle.Accent.CALLOUT,
	DanceStyle.Accent.CALLOUT,
	DanceStyle.Accent.SPIN,
	DanceStyle.Accent.SPIN,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.POSE,
	DanceStyle.Accent.POSE,
	DanceStyle.Accent.PIROUETTE,
	DanceStyle.Accent.FREEZE,
	DanceStyle.Accent.SHIMMY,
	DanceStyle.Accent.DROP,
	DanceStyle.Accent.STRETCH,
	DanceStyle.Accent.CLAPS,
]
var star_change: Array[int] = [1, 1, 2]
var star_accent_bars: Array[int] = [1, 2, 2]
## A star dances its groove, arms, head and accent no smaller than this,
## and keeps at least this much of its dance while its part is quiet.
var star_least: float = 1.0
var star_lazy: float = 0.75
## A star that takes it easy (`DanceStyle.taking_it_easy`): one figure of
## these, at half the pace and this much of its size.
var calm_grooves: Array[DanceStyle.Groove] = [
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.STEP,
]
var calm_arm_moves: Array[DanceStyle.Arms] = [
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.SWING,
	DanceStyle.Arms.SWING,
]
var calm_head_moves: Array[DanceStyle.Head] = [
	DanceStyle.Head.NOD,
	DanceStyle.Head.STILL,
	DanceStyle.Head.TILT,
]
var calm_size: float = 0.55


## With `--tune` (desk mode), what the tuning file says of these (`Tunables`).
func _init() -> void:
	Tuning.fill(self)


## Limits for guests who do not dance (the lobby's, iteration 8): plain,
## one figure, no groove, no crouch, arms hanging, head still, no accent,
## mouth shut. They stand about on their own springs, look round and look at
## the player; the far crowd's copy of the dance (`far_crowd.glsl`) reads
## the same zeros.
static func still() -> DanceRanges:
	var made: DanceRanges = DanceRanges.new()
	made.skills.assign([DanceStyle.Skill.PLAIN])
	made.groove_size = Vector2.ZERO
	made.head_size = Vector2.ZERO
	made.crouch = Vector2.ZERO
	made.punch = Vector2.ZERO
	made.plain_arm_moves.assign([DanceStyle.Arms.HANG])
	made.cool_arm_moves.assign([DanceStyle.Arms.HANG])
	made.plain_head_moves.assign([DanceStyle.Head.STILL])
	made.cool_head_moves.assign([DanceStyle.Head.STILL])
	made.plain_accents.assign([DanceStyle.Accent.NONE])
	made.cool_accents.assign([DanceStyle.Accent.NONE])
	made.sing_chance = 0.0
	return made
