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

# --- the groove: what the body does, every go ---
var grooves: Array[DanceStyle.Groove] = [
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.BOUNCE,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.SWAY,
	DanceStyle.Groove.ROCK,
	DanceStyle.Groove.TWIST,
	DanceStyle.Groove.STOMP,
	DanceStyle.Groove.STOMP,
	DanceStyle.Groove.PUMP,
	DanceStyle.Groove.HULA,
	DanceStyle.Groove.HOP,
]
## How big: 1 is the usual.
var groove_size: Vector2 = Vector2(0.6, 1.3)
## How low it carries itself while it dances: 0 upright, 1 as low as its
## legs let it.
var crouch: Vector2 = Vector2(0.0, 0.5)

# --- the arms (those that have any) ---
var arm_moves: Array[DanceStyle.Arms] = [
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.HANG,
	DanceStyle.Arms.PUMP,
	DanceStyle.Arms.SWITCH,
	DanceStyle.Arms.ROOF,
	DanceStyle.Arms.WAVE,
	DanceStyle.Arms.POINT,
	DanceStyle.Arms.ROBOT,
	DanceStyle.Arms.CLAP,
	DanceStyle.Arms.ROLL,
	DanceStyle.Arms.FLAP,
	DanceStyle.Arms.FOLLOW,
	DanceStyle.Arms.LASSO,
	DanceStyle.Arms.SHAKE,
]
## How far the hands go, against the length of the arm.
var arm_size: Vector2 = Vector2(0.75, 1.15)
## How often the arms go at half or double the speed of the body.
var arm_half_chance: float = 0.3
var arm_double_chance: float = 0.1

# --- the head ---
var head_moves: Array[DanceStyle.Head] = [
	DanceStyle.Head.STILL,
	DanceStyle.Head.NOD,
	DanceStyle.Head.NOD,
	DanceStyle.Head.BANG,
	DanceStyle.Head.TILT,
	DanceStyle.Head.LOOK,
]
var head_size: Vector2 = Vector2(0.6, 1.3)
## How wide it opens its mouth to its part of the song, and how often it
## does at all.
var sing: Vector2 = Vector2(0.4, 1.0)
var sing_chance: float = 0.5

# --- the accent: one big thing, once every so many bars ---
var accents: Array[DanceStyle.Accent] = [
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.NONE,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.JUMP,
	DanceStyle.Accent.SPIN,
	DanceStyle.Accent.DROP,
	DanceStyle.Accent.FREEZE,
	DanceStyle.Accent.TURN,
	DanceStyle.Accent.SHIMMY,
	DanceStyle.Accent.STRETCH,
]
## Every how many bars, and on which beat of the bar (0 is the first).
var accent_bars: Array[int] = [1, 1, 2, 2, 2, 4]
var accent_beats: Array[int] = [0, 0, 0, 0, 2, 3]
## How big: for a jump, how high.
var accent_size: Vector2 = Vector2(0.5, 1.2)


## Limits for guests who do not dance (the lobby's, iteration 8): no groove,
## no crouch, arms hanging, head still, no accent, mouth shut. They stand
## about on their own springs, look round and look at the player; the far
## crowd's copy of the dance (`far_crowd.glsl`) reads the same zeros.
static func still() -> DanceRanges:
	var made: DanceRanges = DanceRanges.new()
	made.groove_size = Vector2.ZERO
	made.crouch = Vector2.ZERO
	made.punch = Vector2.ZERO
	made.arm_moves.assign([DanceStyle.Arms.HANG])
	made.head_moves.assign([DanceStyle.Head.STILL])
	made.accents.assign([DanceStyle.Accent.NONE])
	made.sing_chance = 0.0
	return made
