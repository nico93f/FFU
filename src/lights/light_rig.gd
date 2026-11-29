class_name LightRig
extends RefCounted
## What each kind of light does once it hangs (iteration 13): the entry it
## is in the hall's show (`ShowLight`, `ClubShow.lights`), made for the
## socket it hangs in, and every number of it, here to tune. A light taken
## down is its entry taken out again.
##
## - moving head: a spot going round the way its socket looks, with its
##   cone. As bright as the lead; where it points goes with the bars. One
##   real lamp, which moves.
## - par can: a soft light all round it, on the kick. One real lamp.
## - blinder: a wide warm flash the way its socket looks, on the first kick
##   of every `BLINDER_BARS` bars and when a section starts. One real lamp,
##   lit for a moment.
## - red laser: one line across the hall, sweeping, and every body's edge
##   red, for all of bar `LINE_BAR` of every `LINE_BARS`. No lamp: cones.
## - disco fan: four thin beams in a new figure on every hit of the hat. No
##   lamp: cones.
## - mirror ball: dots over what is under it, going round with the bars and
##   as bright as the keys, and rays. No lamp: a decal, and cones.

## How many beams a disco fan has, and how many rays a mirror ball.
const FAN_BEAMS: int = 4
const BALL_RAYS: int = 9

# gdlint: disable=class-variable-name
## The moving head: how bright its light on what it hits is at rest and on a
## note of the lead, how far it swings from where its socket looks, how wide
## its light is (degrees from its middle), how long and how wide (at its far
## end, metres) its cone is and how bright, and how much the fog shows of
## the light itself.
static var MOVER_REST: float = 5.0
static var MOVER_LEAD: float = 9.0
static var MOVER_SWING: float = 0.8
static var MOVER_ANGLE: float = 9.0
static var MOVER_LONG: float = 13.0
static var MOVER_WIDE: float = 1.2
static var MOVER_CONE: float = 0.8
static var MOVER_FOG: float = 2.0
## The par can: how bright at rest and on a kick, and how far it reaches,
## hung 7 m up and hung on a stand (2.4 m: between, in between). A light
## that reaches far costs the frame more.
static var WASH_REST: float = 0.3
static var WASH_KICK: float = 2.2
static var WASH_REACH: float = 15.0
static var WASH_REACH_LOW: float = 8.5
## The blinder: how bright its flash is, how quickly it fades (a second's
## share), how far it reaches, and every how many bars the first kick fires
## it.
static var BLINDER_FLASH: float = 14.0
static var BLINDER_FADES: float = 2.6
static var BLINDER_REACH: float = 26.0
static var BLINDER_BARS: int = 4
## The red laser: every how many bars it is on and for which of them (0 the
## first, 3 the last of four), how far to either side of where its socket
## looks it sweeps (radians), how wide its glow is at its far end (metres),
## how bright the glow, and how quickly it goes out after its bar.
static var LINE_BARS: int = 4
static var LINE_BAR: int = 3
static var LINE_SWING: float = 0.55
static var LINE_WIDE: float = 0.5
static var LINE_GLOW: float = 0.7
static var LINE_FADES: float = 3.5
## The disco fan: how bright its beams are at rest and on a hat, how far its
## figures open (radians), and how long and wide its beams are.
static var FAN_REST: float = 0.12
static var FAN_HAT: float = 0.9
static var FAN_OPEN: float = 0.7
static var FAN_LONG: float = 18.0
static var FAN_WIDE: float = 0.36
## The mirror ball: how bright its dots are at rest and on a chord of the
## keys, how far out from under it they reach (metres), and how long, how
## wide and how bright its rays are.
static var BALL_REST: float = 0.9
static var BALL_KEYS: float = 1.6
static var BALL_REACH: float = 12.0
static var BALL_RAY_LONG: float = 9.0
static var BALL_RAY_WIDE: float = 0.16
static var BALL_RAY_GLOW: float = 0.55
# gdlint: enable=class-variable-name


## The show's light for a light of `kind` hanging at `mount` (in the room's
## space) and looking along `aim`, called `called`, in the level's socket
## number `number`: where its light comes out, the way it looks, what it
## follows.
static func entry(
	kind: LightKind, called: StringName, mount: Vector3, aim: Vector3, number: int = 0
) -> ShowLight:
	var looks: Vector3 = Vector3.DOWN if kind.hangs else aim.normalized()
	var light: ShowLight = ShowLight.new(called, sort(kind.id))
	light.at = mount + looks * kind.nose
	light.aim = looks
	light.looks = looks
	# Lights that hang as mirrors of each other across the hall swing as
	# mirrors too.
	light.phase = fposmod(absf(mount.x) * 0.37 + mount.z * 0.23 + mount.y * 0.11, 4.0)
	# The show's two colours in turn from one socket to the next.
	light.colour = (number + (1 if kind.id == &"wash" else 0)) % 2
	dress(light, kind.id)
	return light


## Which of the show's kinds a kind of light plays.
static func sort(id: StringName) -> ShowLight.Kind:
	match id:
		&"wash":
			return ShowLight.Kind.WASH
		&"blinder":
			return ShowLight.Kind.BLINDER
		&"laser":
			return ShowLight.Kind.LASER
		&"dancer":
			return ShowLight.Kind.DANCER
		&"ball":
			return ShowLight.Kind.BALL
	return ShowLight.Kind.BEAMS


## The numbers above, on a light of the show (again, when they were tuned).
static func dress(light: ShowLight, id: StringName) -> void:
	match id:
		&"mover":
			light.follows = &"lead"
			light.rest = MOVER_REST
			light.hit = MOVER_LEAD
			light.swing = MOVER_SWING
			light.angle = MOVER_ANGLE
			light.long = MOVER_LONG
			light.wide = MOVER_WIDE
			light.cone = MOVER_CONE
			light.fog = MOVER_FOG
		&"wash":
			light.follows = &"kick"
			light.rest = WASH_REST
			light.hit = WASH_KICK
			var over: float = light.at.y - PartyRoom.ground(light.at.x, light.at.z)
			light.reach = lerpf(WASH_REACH_LOW, WASH_REACH, smoothstep(2.4, 7.0, over))
			light.fog = 0.6
		&"blinder":
			light.every_bars = BLINDER_BARS
			light.on_sections = true
			light.fades = BLINDER_FADES
			light.rest = 0.0
			light.hit = BLINDER_FLASH
			light.reach = BLINDER_REACH
			light.fog = 1.5
			light.fixed = Color(1.0, 0.85, 0.6)
		&"laser":
			light.every_bars = LINE_BARS
			light.bar_of = LINE_BAR
			light.fades = LINE_FADES
			light.rest = 0.0
			light.hit = 1.0
			light.swing = LINE_SWING
			light.long = 80.0
			light.wide = LINE_WIDE
			light.cone = LINE_GLOW
			light.fixed = Color(1.0, 0.05, 0.08)
		&"dancer":
			light.follows = &"hat"
			light.count = FAN_BEAMS
			light.spread = Vector3(0.315, 0.0, 0.0)
			light.rest = FAN_REST
			light.hit = FAN_HAT
			light.swing = FAN_OPEN
			light.long = FAN_LONG
			light.wide = FAN_WIDE
			light.cone = 1.0
		&"ball":
			light.follows = &"keys"
			light.count = BALL_RAYS
			light.rest = BALL_REST
			light.hit = BALL_KEYS
			light.reach = BALL_REACH
			light.long = BALL_RAY_LONG
			light.wide = BALL_RAY_WIDE
			light.cone = BALL_RAY_GLOW
