class_name ShowLight
extends RefCounted
## One light of the hall's show, as data (iteration 9, package E): what it
## is, where it is, its colour and what it follows in the song. The hall is
## lit by a list of these (`ClubShow.lights`, the default one is
## `ClubLook.rig()`): taking an entry out of the list, or turning it `on`
## off, takes that light away, and a new entry is a new light. (The user,
## thinking ahead: "putting new lights should feel like putting more things
## in the current loop".)
##
## Since iteration 13 most of the hall's lights are things the player hangs
## in sockets (`src/lights/`): each of those is one entry here too, made by
## its kind for the socket it hangs in (`LightRig`), with where the socket
## looks (`aim`) and a number of its own among its like (`phase`).

enum Kind {
	## Moving spots hung over the floor: each a real light on what it hits
	## and a cone of light in the air, swinging with the bars.
	BEAMS,
	## Beams from one row of lamps fanning out over the crowd: cones in the
	## air only, they light nothing.
	FAN,
	## Soft light over an area, from `count` lamps.
	WASH,
	## A row of lamps that flashes, and the light that throws down the
	## hall.
	BLINDER,
	## The edge of light on every body in the hall.
	EDGE,
	## The light that stays on the player.
	FOLLOW,
	## One fat line of light right across the hall, on for one bar in every
	## so many (`every_bars`, the bar `bar_of` of them) and sweeping from
	## side to side over that bar: cones only, and the edge of light on
	## every body takes its colour while it is on.
	LASER,
	## A few thin beams, each a colour of its own, that jump to a new figure
	## on every hit of what they follow: cones only.
	DANCER,
	## A mirror ball: dots of light over everything under it, going round
	## with the bars, and thin rays in the haze.
	BALL,
}

## What to call it: a test, and one day the player, finds it by this.
var name: StringName
var kind: Kind
## Whether it is lit at all.
var on: bool = true
## Where it hangs (the middle of its lamps), how far its lamps spread from
## there along x and z, how many, and how many of them in a row across.
var at: Vector3
var spread: Vector3
var count: int = 1
var across: int = 1
## A light in a socket: the way it looks at rest (a unit vector; zero for a
## light of the level's own rig, which looks the way its kind always did),
## and a number that sets it apart from others of its kind (where in their
## swing its beams are).
var aim: Vector3 = Vector3.ZERO
var phase: float = 0.0
## Its colour: one of the show's two of the moment (0 or 1; a group's lamps
## take the two in turn when `two_tone`), or `fixed`, if that is not black.
var colour: int = 0
var two_tone: bool = false
var fixed: Color = Color.BLACK
## What it follows in the song: a part's level (`&"kick"`, `&"lead"`...; an
## id of the first set, as the room follows them), or nothing (steady).
var follows: StringName = &""
## Or: it fires on the first kick of every this many bars (the bar `bar_of`
## of them: 0 the first; and when a section of the song starts, if
## `on_sections`), and fades by `fades` (a second's share).
var every_bars: int = 0
var bar_of: int = 0
var on_sections: bool = false
var fades: float = 2.5
## How bright: at rest, and that much more at the top of what it follows.
var rest: float = 0.0
var hit: float = 1.0
## Whether it comes up with the music (low and slow in the silence), or is
## there whatever plays.
var with_music: bool = true
## Beams: how far out they swing, how long and how wide (at the far end)
## their cones are, how bright the cones, and how much the fog shows of the
## light itself.
var swing: float = 0.6
var long: float = 12.0
var wide: float = 0.8
var cone: float = 0.5
var fog: float = 1.0
## Beams: how wide the light itself is, in degrees from its middle.
var angle: float = 12.0
## How far its light reaches (a wash, a blinder), and how wide its pool is
## on the floor (the light on the player, a mirror ball's dots).
var reach: float = 12.0
## Where it looks right now, and how much of its swing it has done (0 to 1):
## the show says, every frame, for whoever hangs the lamp itself and turns
## it that way (`LightSocket`).
var looks: Vector3 = Vector3.DOWN
var turned: float = 0.0


func _init(called: StringName, of_kind: Kind) -> void:
	name = called
	kind = of_kind


## How many cones it draws.
func cones() -> int:
	match kind:
		Kind.BEAMS, Kind.FAN, Kind.DANCER, Kind.BALL:
			return count
		Kind.LASER:
			return 2
	return 0


## Whether it hangs in a socket (it has a way to look of its own).
func hung() -> bool:
	return aim != Vector3.ZERO
