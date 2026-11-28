class_name ClubLook
extends RefCounted
## The hall's light, in one place (iteration 9, package E): the dimmer, and
## every number of the dark club's look. The user: "everything darker, shinny
## lights dancing and people on the dark of a nice party", and "control the
## global light like a dimmer for the lights of the entire place".
##
## **The dimmer** is one number, `dimmer`: 0 the darkest club (the floor of
## the range, still playable), 1 the house lights (the look before this
## package, exactly), `DEFAULT` the peak of the party. `--lights=0..1` on the
## command line sets it and `--house-lights` is 1; on foot two keys step it
## (`Sandbox`). What is shown follows it eased (`level`, moved by
## `ClubShow`). It is the hall's only: the studio and the lobby keep their
## light.
##
## Whatever is dimmed has two numbers, the house lights' (a constant where
## it always was: `DanceFloor.IDLE_GLOW`, `PartyRoom.NEON_GLOW`...) and the
## darkest club's (here), and shows `ClubLook.blend(house, club)`. The show
## (beams, the edge of light on bodies, haze, blinders, the light on the
## player) is the other way round: full in the dark, fading out towards the
## house lights (`show()`), and it comes up with the music (`heat`, and
## `alive()`): the silent start is dark and waiting.
##
## Static, because the shaders' globals and the room read it from many
## places; `reset()` puts it back (a test does).

## The command line: `--lights=0.4`, and `--house-lights` for 1.
const LIGHTS_OPTION: String = "--lights="
const HOUSE_OPTION: String = "--house-lights"
## Where the dimmer starts, how far a key press moves it, and how quickly
## what is shown follows (a second's share).
const DEFAULT: float = 0.3
const STEP: float = 0.1
const EASE: float = 3.0
## How the dimmer's travel maps to light: light is its level to this power,
## so the steps near the dark end are small ones.
const CURVE: float = 1.6
## The show is full up to this level of the dimmer and gone at the top.
const SHOW_FADES_FROM: float = 0.45

## --- The darkest club: what is left of what floods the hall. ---
## How much of its own glow a body in the hall keeps (guests, the player),
## how much of the room's light from everywhere (the ambient) reaches it,
## how much its open eyes shine, and how much of their own glow the things
## lying about and the cartridges keep (more than a body: to be found).
const BODY_GLOW: float = 0.05
## How much of the glow the crowd takes from the keys is left (at the house
## lights a chord lights everybody up more than three times over, so a
## little of it is the house lights again: it comes up later on the
## dimmer's travel than the rest, its share `lit()` to `KEYS_STEEP`).
const KEYS_GLOW: float = 0.05
const KEYS_STEEP: float = 2.0
const BODY_AMBIENT: float = 0.1
const EYE_GLOW: float = 0.45
const THING_GLOW: float = 0.3
## The metal and shiny finishes of what guests wear shine by lights that are
## not in the room: how much of that is left. (Glowing, neon and lights
## finishes keep all of theirs: they are what glows in the dark.)
const WEAR_SHINE: float = 0.55
## The dance floor's tiles: at rest, on a kick, and under the sweep.
const FLOOR_IDLE: float = 0.012
const FLOOR_KICK: float = 0.09
const FLOOR_SWEEP: float = 0.05
## The tiles are so bright at the house lights that a little of that is a
## lot: they come up later on the dimmer's travel than the rest (their
## share of the house lights is `lit()` to this power).
const FLOOR_STEEP: float = 2.0
## The neon strips on the walls and round the stand: at rest and on a snare.
const NEON_REST: float = 0.9
const NEON_SNARE: float = 4.0
## The strips on the ceiling: at rest and on a note of the lead.
const BARS_REST: float = 0.04
const BARS_LEAD: float = 3.2

## --- The show: full in the dark, gone at the house lights. ---
## The edge of light on every body in the hall: how strong at rest and on a
## kick. (How much of the light's own colour it has, the rest being the
## body's, is `CLUB_RIM_OWN` in `shaders/club.gdshaderinc`.)
const RIM_REST: float = 0.55
const RIM_KICK: float = 1.5
## The colours of the show, two at a time, changing every `PALETTE_BARS`
## bars; and the colour of the lights waiting in the silence.
const PALETTES: Array[Array] = [
	[Color(1.0, 0.15, 0.6), Color(0.1, 0.75, 1.0)],
	[Color(0.25, 0.3, 1.0), Color(1.0, 0.55, 0.12)],
	[Color(0.6, 0.2, 1.0), Color(0.2, 1.0, 0.55)],
	[Color(1.0, 0.12, 0.2), Color(0.85, 0.9, 1.0)],
]
const PALETTE_BARS: int = 8
const WAITING: Color = Color(0.2, 0.25, 1.0)
## How much of the show is there in the silence, how slowly it breathes
## there (seconds a breath), and how much of the music brings all of it
## (parts sounding, of six: the drums and a bass are enough).
const WAITING_SHARE: float = 0.22
const BREATH_SECONDS: float = 7.0
const HEAT_FULL: float = 2.4
## How long a part counts as sounding after its last hit, and how quickly
## the heat follows (a second's share).
const HEAT_HOLD: float = 2.5
const HEAT_EASE: float = 0.9
## The moving spots over the floor: how many (in rows of `MOVERS_ACROSS`),
## how far from the middle of the floor they hang (x and z), how bright a
## beam's light on what it hits is at rest and on a note of the lead, how
## far out they swing, and how much the fog shows of them (the cones drawn
## round them are what is seen, `ClubBeams`).
const MOVERS: int = 8
const MOVERS_ACROSS: int = 4
const MOVERS_SPREAD: Vector3 = Vector3(13.0, 0.0, 6.5)
const MOVER_REST: float = 5.0
const MOVER_LEAD: float = 9.0
## How wide a moving spot's light is (degrees from its middle).
const MOVER_ANGLE: float = 9.0
const MOVER_SWING: float = 0.8
const MOVER_FOG: float = 2.0
## The washes over the floor: how many, how far from the middle, how bright
## at rest and on a kick, and how far their light reaches.
const WASHES: int = 2
const WASH_SPREAD: Vector3 = Vector3(8.0, 0.0, 0.0)
const WASH_REST: float = 0.3
const WASH_KICK: float = 2.2
const WASH_RANGE: float = 15.0
## The cones of light drawn round the beams: how bright, how wide at the far
## end (metres), and how long.
const CONE_GLOW: float = 0.8
const CONE_WIDE: float = 1.2
const CONE_LONG: float = 13.0
## The beams from the stand's truss out over the crowd (cones only: they
## light nothing): how many, how far they fan out and tip up and down, how
## bright at rest and on a hat.
const TRUSS_BEAMS: int = 8
const TRUSS_FAN: float = 0.95
const TRUSS_TILT: float = 0.3
const TRUSS_REST: float = 0.3
const TRUSS_HAT: float = 0.75
const TRUSS_LONG: float = 26.0
const TRUSS_WIDE: float = 0.55
## The blinders (the row of warm lamps on the truss): how bright the lamps
## are at rest and in a flash, the light a flash throws down the hall, how
## quickly it fades (a second's share), and every how many bars the first
## kick of a bar fires them.
const BLINDER_REST: float = 0.8
const BLINDER_FLASH: float = 16.0
const BLINDER_LIGHT: float = 14.0
const BLINDER_FADES: float = 2.6
const BLINDER_BARS: int = 4
## The light that stays on the player in the hall (a follow spot from
## above): how bright, and how wide its pool is on the floor.
const FOLLOW_LIGHT: float = 1.4
const FOLLOW_RADIUS: float = 1.7
const FOLLOW_HEIGHT: float = 6.0
const FOLLOW_COLOUR: Color = Color(1.0, 0.92, 0.82)
## More haze in the hall's air than the house lights have, for the beams to
## show in.
const HAZE: float = 0.012
## How much of the show is left while the picture is held steady over an
## instrument, as `StageLights.STEADY_SHARE`.
const STEADY_SHARE: float = 0.2

## Where the dimmer is wanted: 0 the darkest club, 1 the house lights.
static var dimmer: float = DEFAULT:
	set(value):
		dimmer = clampf(value, 0.0, 1.0)
## What is shown now: `dimmer`, eased (`ClubShow` moves it).
static var level: float = DEFAULT
## How much music there is, 0 to 1: the lights come up with it (`ClubShow`
## works it out from `Music`).
static var heat: float = 0.0
## A slow breath, 0 to 1, for the lights waiting in the silence.
static var breath: float = 0.0

static var _read: bool = false


## Reads the command line, once: the dimmer starts where it says.
static func start() -> void:
	if _read:
		return
	_read = true
	for arg: String in OS.get_cmdline_user_args():
		if arg == HOUSE_OPTION:
			dimmer = 1.0
		elif arg.begins_with(LIGHTS_OPTION):
			dimmer = arg.trim_prefix(LIGHTS_OPTION).to_float()
	level = dimmer


## The dimmer, at once (no easing): for whoever makes the room, and tests.
static func turn_to(value: float) -> void:
	dimmer = value
	level = dimmer


## Back to the default, and no music heard.
static func reset() -> void:
	turn_to(DEFAULT)
	heat = 0.0
	breath = 0.0


## A step of the dimmer down (-1) or up (1), as its keys do.
static func step(direction: int) -> void:
	dimmer = snappedf(dimmer + direction * STEP, STEP)


## How much of the house lights is on, 0 to 1.
static func lit() -> float:
	return pow(level, CURVE)


## How much of the show is on, by the dimmer alone: 1 in the dark, 0 at the
## house lights.
static func show() -> float:
	return 1.0 - smoothstep(SHOW_FADES_FROM, 1.0, level)


## How alive the show is, by the music: `WAITING_SHARE`, breathing slowly, in
## the silence, 1 with a full song.
static func alive() -> float:
	return lerpf(WAITING_SHARE * (0.7 + 0.3 * breath), 1.0, heat)


## A number between the darkest club's and the house lights', by the dimmer
## (`steep` over 1: it comes up later on the dimmer's travel).
static func blend(house: float, club: float, steep: float = 1.0) -> float:
	return lerpf(club, house, pow(lit(), steep))


## The show's two colours now (`which` 0 or 1): the palette of these bars,
## the waiting colour in the silence.
static func colour(which: int) -> Color:
	var palette: Array = PALETTES[(Music.bar_count / PALETTE_BARS) % PALETTES.size()]
	var of_the_song: Color = palette[which % 2]
	return WAITING.lerp(of_the_song, heat)


## The show's lights, as the game starts with them: a list of `ShowLight`s
## made from the numbers above. The hall is lit by whatever is in the list
## `ClubShow` is given.
static func rig() -> Array[ShowLight]:
	var middle: Vector3 = PartyRoom.DANCE_FLOOR_CENTER
	var hung: float = PartyRoom.HEIGHT - 0.3
	var truss: Vector3 = Vector3(0.0, PartyRoom.TRUSS_HEIGHT - 0.25, PartyRoom.STAND_FRONT + 0.7)

	# Moving spots over the floor, with the lead.
	var movers: ShowLight = ShowLight.new(&"movers", ShowLight.Kind.BEAMS)
	movers.at = Vector3(middle.x, hung, middle.z + 1.5)
	movers.spread = MOVERS_SPREAD
	movers.count = MOVERS
	movers.across = MOVERS_ACROSS
	movers.two_tone = true
	movers.follows = &"lead"
	movers.rest = MOVER_REST
	movers.hit = MOVER_LEAD
	movers.swing = MOVER_SWING
	movers.long = CONE_LONG
	movers.wide = CONE_WIDE
	movers.cone = CONE_GLOW
	movers.fog = MOVER_FOG
	movers.angle = MOVER_ANGLE

	# A fan of beams from the stand's truss out over the crowd, with the hat.
	var fan: ShowLight = ShowLight.new(&"fan", ShowLight.Kind.FAN)
	fan.at = truss
	fan.spread = Vector3(PartyRoom.STAND_HALF_WIDTH - 0.6, 0.0, 0.0)
	fan.count = TRUSS_BEAMS
	fan.across = TRUSS_BEAMS
	fan.colour = 1
	fan.two_tone = true
	fan.follows = &"hat"
	fan.rest = TRUSS_REST
	fan.hit = TRUSS_HAT
	fan.swing = TRUSS_FAN
	fan.long = TRUSS_LONG
	fan.wide = TRUSS_WIDE
	fan.cone = 1.0

	# Washes of colour over the floor, with the kick.
	var washes: ShowLight = ShowLight.new(&"washes", ShowLight.Kind.WASH)
	washes.at = Vector3(middle.x, hung - 1.9, middle.z)
	washes.spread = WASH_SPREAD
	washes.count = WASHES
	washes.across = WASHES
	washes.colour = 1
	washes.two_tone = true
	washes.follows = &"kick"
	washes.rest = WASH_REST
	washes.hit = WASH_KICK
	washes.reach = WASH_RANGE
	washes.fog = 0.6

	# The edge of light on every body, with the kick.
	var edge: ShowLight = ShowLight.new(&"edge", ShowLight.Kind.EDGE)
	edge.follows = &"kick"
	edge.rest = RIM_REST
	edge.hit = RIM_KICK

	# The blinders on the truss: the first kick of every fourth bar, and a
	# section of the song starting.
	var blinders: ShowLight = ShowLight.new(&"blinders", ShowLight.Kind.BLINDER)
	blinders.at = truss
	blinders.fixed = Color(1.0, 0.85, 0.6)
	blinders.every_bars = BLINDER_BARS
	blinders.on_sections = true
	blinders.fades = BLINDER_FADES
	blinders.hit = BLINDER_LIGHT
	blinders.reach = 26.0
	blinders.fog = 1.5

	# The light on the player.
	var spot: ShowLight = ShowLight.new(&"follow", ShowLight.Kind.FOLLOW)
	spot.at = Vector3(0.0, FOLLOW_HEIGHT, 0.0)
	spot.fixed = FOLLOW_COLOUR
	spot.rest = FOLLOW_LIGHT
	spot.hit = 0.0
	spot.reach = FOLLOW_RADIUS
	spot.with_music = false
	spot.fog = 0.0

	return [movers, fan, washes, edge, blinders, spot]
