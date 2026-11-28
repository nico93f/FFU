class_name PartyRoom
extends Node3D
## The party's building (iteration 8, package L1, as the user asked after
## playing its first layout): the hall, where the party is, with the studio
## off one end of it and the lobby off one side, each a room of its own with
## real walls and a swing door, neither between the other two.
##
## - The **hall** is the party: a big room with the dance floor and, at its
##   -Z end, the DJ stand, a raised platform the width of most of the hall
##   that all the gear stands on, looking out over the crowd towards +Z.
##   Three ramps lead up to it: one in the middle of its front, and one up
##   each of its sides to the walkway between its two rows of instruments.
## - The **studio** (`Studio`, which builds itself) is behind the hall's +Z
##   wall, its window and its door on the hall, as in the old room. The
##   player comes in at its door, facing the stand across the dance floor.
## - The **lobby** is off the hall's +X wall, towards the stand's end: a
##   lower, calmer room behind a wall and a swing door (`lobby_door`), with no
##   music of its own (the party is heard through the wall, muffled, and
##   through the door as far as it is open: `lobby_at`), and guests standing
##   about in small groups.
##
## The run the game is about goes from the studio's shelf out of its door and
## through the crowd that fills the dance floor, pushing guests aside, to the
## middle ramp and the stage's instruments, either side of the laptop at
## its top (`LAPTOP_POSITION`). Nobody keeps a way free: the crowd only keeps
## off the ramps' feet and the doors.
##
## Everything here is measured in metres from the middle of the hall's
## width, z along the building. The floor is at y 0 everywhere but on the
## stand and its ramps: `ground(x, z)` says how high it is anywhere, for
## whatever has to know (the guests walking home, the air in the low-gravity
## moment, where things may be laid out).

const WALL: float = 0.4
## How far down the floor is solid, its top at 0. Much deeper than a wall is
## thick: a light thing that lands fast and spinning (a cone dropped from four
## metres) can sink a third of a metre into it in one physics step, and the
## physics engine pushes it out of the nearer side. Of a floor as thin as a
## wall that was the bottom, and it fell out of the world.
const GROUND_DEPTH: float = 3.0

## The hall: `HALF_WIDTH` either side of the middle, from its back wall
## behind the stand (`HALL_BACK`) to the wall the studio's front is in
## (`HALL_END`, that wall's face on the hall's side), `HEIGHT` high.
const HALF_WIDTH: float = 20.0
const HEIGHT: float = 9.0
const HALL_BACK: float = -24.0
const HALL_END: float = 13.0
## The lobby: through the hall's +X wall (whose middle is `LOBBY_WALL_X`), by
## a doorway at `LOBBY_DOOR_Z`; its floor from that wall out to
## `LOBBY.end.x` and along z as `LOBBY` says, under a ceiling
## `LOBBY_HEIGHT` high. The doorway is the studio's size (`Studio.DOOR_HALF`,
## `Studio.DOOR_TOP`), with the same swing door in it.
const LOBBY_WALL_X: float = HALF_WIDTH + WALL / 2.0
const LOBBY_HEIGHT: float = 4.5
const LOBBY_DOOR_Z: float = -11.5
## The two rooms as boxes: what counts as indoors (`indoors`); the hall's is
## what the low-gravity moment lifts (`Liftoff.room`).
const HALL: AABB = AABB(Vector3(-HALF_WIDTH, 0.0, HALL_BACK), Vector3(40.0, HEIGHT, 37.0))
const LOBBY: AABB = AABB(
	Vector3(HALF_WIDTH + WALL, 0.0, HALL_BACK), Vector3(14.0, LOBBY_HEIGHT, 16.0)
)

## The DJ stand: against the hall's back wall, `STAND_HALF_WIDTH` either side
## of the middle and `STAND_DEPTH` deep, its top `STAND_HEIGHT` over the floor.
const STAND_HEIGHT: float = 1.3
const STAND_HALF_WIDTH: float = 11.0
const STAND_DEPTH: float = 9.0
## The z of its front edge, which the crowd faces.
const STAND_FRONT: float = HALL_BACK + STAND_DEPTH
## The ramps, each `RAMP_LENGTH` long (a slope of 16 degrees). The middle
## one, `MIDDLE_RAMP_WIDTH` wide, from the stand's front edge straight down
## to the dance floor; one each side, `RAMP_WIDTH` wide, from the stand's side
## straight out and down to the floor beside it, its middle at `SIDE_RAMP_Z`,
## arriving on the walkway between the stand's two rows. A ramp is named by
## its side: -1, 0 (the middle) or 1 (`ramp_end`).
const MIDDLE_RAMP_WIDTH: float = 3.2
const RAMP_WIDTH: float = 2.4
const RAMP_LENGTH: float = 4.6
const SIDE_RAMP_Z: float = STAND_FRONT - 4.4
## The frame over the stand's front (`_build_truss`): this high.
const TRUSS_HEIGHT: float = 6.0
## The rail along the stand's open edges and up both sides of each ramp:
## this high over what it stands on. Low enough to jump over.
const RAIL_HEIGHT: float = 0.75
const RAIL_POSTS_APART: float = 1.5

## The dance floor: the lit tiles between the stand and the studio's door,
## where most of the guests dance (`DANCE_FLOOR`, on x and z),
## `DANCE_FLOOR_TILES` of them across and along, each the old room's tile
## `DANCE_FLOOR_SCALE` times as big.
const DANCE_FLOOR: Rect2 = Rect2(-17.0, STAND_FRONT + 1.0, 34.0, 21.0)
const DANCE_FLOOR_CENTER: Vector3 = Vector3(0.0, 0.0, STAND_FRONT + 11.5)
const DANCE_FLOOR_TILES: Vector2i = Vector2i(23, 14)
const DANCE_FLOOR_SCALE: float = 1.35
## Where the crowd is packed: the front of the dance floor, up to the stand,
## as at any party; the rest of the floor and the hall have the others,
## looser (`_invite_guests`).
const PACKED: Rect2 = Rect2(-17.0, STAND_FRONT + 1.0, 34.0, 13.0)
## Where the player comes in: at the studio's door, its window at their back,
## facing the stand across the dance floor.
const SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 10.5)
## The studio (`Studio`) is behind the hall's +Z wall, the player's back as
## they come in: this part of that wall (x, and y up from the floor) is the
## studio's front, built by the studio with its windows and its door.
const STUDIO_FRONT: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)

## The stage in two sides (iteration 7, package J, the user's word after
## playing the mixer: "on the left side we have one of each, in the right
## side we have one of each. In the center you have the laptop"). Each side
## has six instruments, mirrored about the middle, the drum machines nearest
## it: in the front row a drum machine, the keys and a second keyboard (any
## synth part), in the back row the bass, the lead and a second drum
## machine. The right side is +X (on the right of whoever comes up from the
## studio and faces the stand), heard by default; the left is -X. Every
## instrument is turned round (`INSTRUMENT_TURN`) so that its player faces
## the crowd; a place is where its origin goes, on the stand's floor, with
## `PLACE_ROOM` round it (across, and from its front edge to behind its
## player's camera), its player standing about 0.9 m behind it. Between the
## rows is the walkway (z about -19.4) that the side ramps arrive on, and
## between the columns gaps of a metre to go through.
const INSTRUMENT_TURN: float = PI
const FRONT_ROW: float = STAND_FRONT - 2.5
const BACK_ROW: float = STAND_FRONT - 6.0
## The sides, as the engine numbers them (`Track.LEFT`, `Track.RIGHT`).
const LEFT_SIDE: int = 0
const RIGHT_SIDE: int = 1
## Where each instrument of the right side stands, by its part on the stage
## (`Stage`'s kinds, with `drums_2` for the second drum machine); the left
## side's are the same with x the other way (`place`).
const RIGHT_PLACES: Dictionary[StringName, Vector3] = {
	&"drums": Vector3(3.0, STAND_HEIGHT, FRONT_ROW),
	&"keys": Vector3(5.8, STAND_HEIGHT, FRONT_ROW),
	&"synth": Vector3(8.6, STAND_HEIGHT, FRONT_ROW),
	&"bass": Vector3(3.0, STAND_HEIGHT, BACK_ROW),
	&"lead": Vector3(5.8, STAND_HEIGHT, BACK_ROW),
	&"drums_2": Vector3(8.6, STAND_HEIGHT, BACK_ROW),
}
const PLACE_ROOM: Vector2 = Vector2(2.2, 3.2)
## The first place of each kind is the right side's, the second the left's.
const KEYS_AT: Array[Vector3] = [
	Vector3(5.8, STAND_HEIGHT, FRONT_ROW), Vector3(-5.8, STAND_HEIGHT, FRONT_ROW)
]
const DRUMS_AT: Array[Vector3] = [
	Vector3(3.0, STAND_HEIGHT, FRONT_ROW), Vector3(-3.0, STAND_HEIGHT, FRONT_ROW)
]
const LEAD_AT: Array[Vector3] = [
	Vector3(5.8, STAND_HEIGHT, BACK_ROW), Vector3(-5.8, STAND_HEIGHT, BACK_ROW)
]
const BASS_AT: Array[Vector3] = [
	Vector3(3.0, STAND_HEIGHT, BACK_ROW), Vector3(-3.0, STAND_HEIGHT, BACK_ROW)
]
## The right side's, by the names the tools knew them by.
const KEYBOARD_POSITION: Vector3 = Vector3(5.8, STAND_HEIGHT, FRONT_ROW)
const DRUM_MACHINE_POSITION: Vector3 = Vector3(3.0, STAND_HEIGHT, FRONT_ROW)
const LEAD_KEYBOARD_POSITION: Vector3 = Vector3(5.8, STAND_HEIGHT, BACK_ROW)
const BASS_KEYBOARD_POSITION: Vector3 = Vector3(3.0, STAND_HEIGHT, BACK_ROW)
const KEYBOARD_TURN: float = INSTRUMENT_TURN
const DRUM_MACHINE_TURN: float = INSTRUMENT_TURN
## The booth (the flat groovebox, the mother groovebox) in the middle of
## the back row, between the two sides' basses.
const BOOTH_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, BACK_ROW)
## The laptop at the centre of the stand's front, at the top of the middle
## ramp where the mixer stood (the run's end), turned to the crowd like the
## instruments: where the sides are switched from (package K makes it the
## DAW). `LAPTOP_ROOM` is kept clear round it.
const LAPTOP_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, STAND_FRONT - 2.4)
const LAPTOP_TURN: float = INSTRUMENT_TURN
const LAPTOP_ROOM: Vector2 = Vector2(3.0, 3.0)
## The rack, where the song is built from cartridges (iteration 5, package
## F), set aside: against the back wall in the corner beyond the lead
## keyboards, facing the hall. Its player stands in front of it.
const RACK_POSITION: Vector3 = Vector3(-9.9, STAND_HEIGHT, HALL_BACK + 0.53)
const RACK_TURN: float = 0.0
## Where the speaker stacks stand: on the floor beside the stand, either side,
## and how much bigger than they were made they are.
const SPEAKER_POSITION: Vector3 = Vector3(13.3, 0.0, STAND_FRONT - 1.4)
const SPEAKER_SIZE: float = 1.8

const WALL_COLOR: Color = Color(0.1, 0.08, 0.16)
const STAND_COLOR: Color = Color(0.13, 0.11, 0.2)
const RAIL_COLOR: Color = Color(0.32, 0.32, 0.38)
const LOBBY_WALL: Color = Color(0.2, 0.15, 0.13)
const LOBBY_FLOOR: Color = Color(0.17, 0.11, 0.08)
const LOBBY_LAMP: Color = Color(1.0, 0.78, 0.55)
const NEON: Array[Color] = [Color(1.0, 0.2, 0.7), Color(0.15, 0.85, 1.0)]
const NEON_GLOW: float = 2.2
## How much brighter the neon is on a snare, and how bright the truss's row
## of warm lamps is, at the house lights (`ClubLook` has the dark club's).
const NEON_SNARE: float = 7.0
const BLINDER_GLOW: float = 3.0
## How thick the strips round the stand are (the walls' are 5 cm).
const STAND_STRIP: float = 0.09

## The guests stand this far from the stand, the ramps and the walls at the
## least; nobody stands within `RAMP_FOOT_CLEAR` of a ramp's foot (so that
## the stand can be got onto, if not easily), within `SPAWN_CLEAR` of where
## the player comes in (the studio's door swings there, and a few things lie
## about, `Sandbox.START`), or within `DOOR_CLEAR` of either side of the
## lobby's door. Everywhere else is theirs: there is no free way across.
const GUESTS_KEEP_OFF: float = 1.0
const RAMP_FOOT_CLEAR: float = 2.2
const SPAWN_CLEAR: float = 3.6
const DOOR_CLEAR: float = 2.0
## The share of a crowd that stands about in the lobby, and the most that fit
## there; and of the rest, the share that dances on the dance floor (the
## others about the hall).
const LOBBY_SHARE: float = 0.1
const LOBBY_MOST: int = 60
const FLOOR_SHARE: float = 0.85

## The star spots (iteration 9, package D: the user's "dance floor section"
## for favourite aliens, "some in the stage and some in some high platforms
## around the party"): the platforms at the stand's front stand
## `FRONT_STAR_GAP` in front of its edge, `FRONT_STAR_RISE` higher than it,
## `FRONT_STAR_X` either side of the middle, `FRONT_STAR_RADIUS` across;
## those out in the hall are `HALL_STAR_HEIGHT` high, over the heads of
## most of the crowd packed round them, `HALL_STAR_RADIUS` across, at
## `HALL_STAR_AT` and its mirror. A guest carried over the head (its feet
## about 1.65 m up) hangs over the edge of one at the stand's front and drops
## onto it; onto one in the hall it is thrown, or dropped beside it and
## tossed up (`StarSpots`). The list itself is `star_spots`: a new spot is a
## line there.
const FRONT_STAR_X: float = 3.3
const FRONT_STAR_RADIUS: float = 0.75
const FRONT_STAR_RISE: float = 0.3
const FRONT_STAR_GAP: float = 0.1
const HALL_STAR_AT: Vector2 = Vector2(7.0, 0.5)
const HALL_STAR_HEIGHT: float = 2.0
const HALL_STAR_RADIUS: float = 1.0

static var _star_spots: Array[StarSpot] = []

## The guests.
var crowd: Crowd
## The lights of the stage's two sides, following the side heard.
var sides: StageSides
## The hall's show: its lights as a list, the dimmer, the dark (iteration 9,
## package E; `ClubLook` has every number).
var club: ClubShow
## The stars' platforms and their spotlights (`star_spots`).
var stars: StarStages
## The lobby's swing door. Whoever makes the room tells it who pushes it
## (`lobby_door.player`).
var lobby_door: StudioDoor
## The ceilings, for a dev view from above to take away.
var ceiling: Node3D
var lobby_ceiling: Node3D

var _neon: Array[StandardMaterial3D] = []
## The lobby's own weight, kept through the party's low-gravity moment.
var _lobby_weight: Area3D
var _weight: float = Gravity.NORMAL


func _init() -> void:
	# The show first: what the rest reads of the hall's light this frame
	# (`ClubLook.level`, `heat`) is this frame's.
	club = ClubShow.new(ClubLook.rig())
	add_child(club)
	add_child(Atmosphere.new())
	add_child(PostFx.new())
	add_child(DeckFx.new())
	_build_shell()
	_build_lobby()
	_build_stand()
	_build_truss()
	_build_neon()

	var floor_tiles: DanceFloor = DanceFloor.new(DANCE_FLOOR_TILES)
	floor_tiles.position = DANCE_FLOOR_CENTER
	floor_tiles.scale = Vector3(DANCE_FLOOR_SCALE, 1.0, DANCE_FLOOR_SCALE)
	add_child(floor_tiles)

	var lights: StageLights = StageLights.new(10.0, 7.0, 6.0)
	lights.position = DANCE_FLOOR_CENTER + Vector3(0.0, HEIGHT, 0.0)
	add_child(lights)

	# The strips run from over the front of the stand to near the studio, so
	# a note of the lead travels from the DJ down the whole hall.
	var first: float = STAND_FRONT + 0.2
	var strips: int = floori((HALL_END - 1.0 - first) / LightBars.SPACING) + 1
	var bars: LightBars = LightBars.new(strips, HALF_WIDTH * 2.0 - 4.0)
	bars.position = Vector3(0.0, HEIGHT - 0.25, first + (strips - 1) * 0.5 * LightBars.SPACING)
	add_child(bars)

	for side: int in 2:
		var speaker: Speaker = Speaker.new(NEON[side])
		speaker.position = Vector3((side * 2 - 1) * SPEAKER_POSITION.x, 0.0, SPEAKER_POSITION.z)
		speaker.rotation.y = (1 - side * 2) * 0.3
		speaker.scale = Vector3.ONE * SPEAKER_SIZE
		add_child(speaker)

	var equalizer: EqualizerWall = EqualizerWall.new()
	equalizer.position = Vector3(0.0, STAND_HEIGHT, HALL_BACK + 0.15)
	add_child(equalizer)

	_build_gear_lights()
	_invite_guests()


func _enter_tree() -> void:
	# Where everything turns and what nothing leaves while the world is
	# weightless, and how high the floor is under what floats: the hall. The
	# lobby keeps its weight (`_lobby_weight`), as the studio does.
	Liftoff.center = DANCE_FLOOR_CENTER
	Liftoff.room = HALL
	Liftoff.ground = PartyRoom.ground


func _physics_process(_delta: float) -> void:
	# The low-gravity moment is the party's: in the lobby things keep the
	# weight the world had before it, and follow the world's otherwise.
	if Liftoff.phase == Liftoff.Phase.OFF or Liftoff.phase == Liftoff.Phase.READY:
		_weight = Gravity.level
	elif Liftoff.phase == Liftoff.Phase.DOWN:
		_weight = maxf(Gravity.level, Gravity.wanted)
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	_lobby_weight.gravity = usual * _weight


func _exit_tree() -> void:
	Liftoff.ground = Callable()


## How high the floor is at (x, z): the top of a star's platform, the top of
## the stand, somewhere up a ramp, or the floor's 0.
static func ground(x: float, z: float) -> float:
	for spot: StarSpot in star_spots():
		if spot.holds(x, z):
			return spot.at.y
	return _floor_at(x, z)


## The places for star dancers (iteration 9, package D), each the top of a
## platform of its own with a spotlight on it: two at the stand's front
## either side of the middle ramp, their audience the dance floor; two out
## in the hall, their crowds packed round them. A new spot is a line here:
## its platform and light (`StarStages`), the crowd round it (`GuestFloor`)
## and the catching (`StarSpots`) follow from the list.
static func star_spots() -> Array[StarSpot]:
	if not _star_spots.is_empty():
		return _star_spots
	var front: Vector2 = Vector2(FRONT_STAR_X, STAND_FRONT + FRONT_STAR_GAP + FRONT_STAR_RADIUS)
	var high: float = STAND_HEIGHT + FRONT_STAR_RISE
	var hall: Vector3 = Vector3(HALL_STAR_AT.x, HALL_STAR_HEIGHT, HALL_STAR_AT.y)
	var mirror: Vector3 = Vector3(-1.0, 1.0, 1.0)
	# Where, how far across its top, which way its star faces at first (PI:
	# out over the dance floor; a platform in the hall at the studio's door),
	# and whether its audience stands all round it.
	_star_spots = [
		StarSpot.new(Vector3(-front.x, high, front.y), FRONT_STAR_RADIUS, PI, false),
		StarSpot.new(Vector3(front.x, high, front.y), FRONT_STAR_RADIUS, PI, false),
		StarSpot.new(hall * mirror, HALL_STAR_RADIUS, _to_the_door(hall * mirror), true),
		StarSpot.new(hall, HALL_STAR_RADIUS, _to_the_door(hall), true),
	]
	return _star_spots


## Which way something at `at` faces to face where the player comes in.
static func _to_the_door(at: Vector3) -> float:
	return GuestFloor.facing(at, SPAWN_POSITION)


## How high the floor is at (x, z) without the stars' platforms.
static func _floor_at(x: float, z: float) -> float:
	var out: float = absf(x) - STAND_HALF_WIDTH
	if z <= STAND_FRONT and z >= HALL_BACK - WALL:
		if out <= 0.0:
			return STAND_HEIGHT
		# Up a side ramp, from the floor beside the stand.
		if out < RAMP_LENGTH and absf(z - SIDE_RAMP_Z) <= RAMP_WIDTH * 0.5:
			return STAND_HEIGHT * (1.0 - out / RAMP_LENGTH)
		return 0.0
	var down: float = z - STAND_FRONT
	if down > 0.0 and down < RAMP_LENGTH and absf(x) <= MIDDLE_RAMP_WIDTH * 0.5:
		return STAND_HEIGHT * (1.0 - down / RAMP_LENGTH)
	return 0.0


## The floor of the stand and of each ramp, on x and z: what is not floor
## to dance on.
static func raised() -> Array[Rect2]:
	var half: float = MIDDLE_RAMP_WIDTH * 0.5
	var areas: Array[Rect2] = [
		Rect2(-STAND_HALF_WIDTH, HALL_BACK, STAND_HALF_WIDTH * 2.0, STAND_DEPTH),
		Rect2(-half, STAND_FRONT, half * 2.0, RAMP_LENGTH),
	]
	for side: float in [-1.0, 1.0]:
		var near: float = STAND_HALF_WIDTH if side > 0.0 else -STAND_HALF_WIDTH - RAMP_LENGTH
		areas.append(Rect2(near, SIDE_RAMP_Z - RAMP_WIDTH * 0.5, RAMP_LENGTH, RAMP_WIDTH))
	return areas


## Where a ramp meets the floor (`top` false) or the stand (`top` true), in
## the middle of it: `side` 0 is the middle one, at the front; -1 and 1 the
## ones up the stand's sides at -X and +X.
static func ramp_end(side: float, top: bool) -> Vector3:
	if side == 0.0:
		if top:
			return Vector3(0.0, STAND_HEIGHT, STAND_FRONT)
		return Vector3(0.0, 0.0, STAND_FRONT + RAMP_LENGTH)
	var x: float = STAND_HALF_WIDTH if top else STAND_HALF_WIDTH + RAMP_LENGTH
	return Vector3(side * x, STAND_HEIGHT if top else 0.0, SIDE_RAMP_Z)


## The ways the guests leave free, as lines of points on the floor: none.
## The run goes through the crowd (the user, after playing the first layout,
## which had one: "a direct straight line with almost no aliens is boring,
## it should not be that easy to travel from one to the other").
static func aisles() -> Array[PackedVector2Array]:
	return []


## Whether a point is inside the building's two rooms (the hall or the
## lobby, or the lobby's doorway between them), above the floor: not the
## studio.
static func indoors(point: Vector3) -> bool:
	if HALL.has_point(point) or LOBBY.has_point(point):
		return true
	return (
		absf(point.z - LOBBY_DOOR_Z) < Studio.DOOR_HALF
		and absf(point.x - LOBBY_WALL_X) <= WALL * 0.5 + 0.01
		and point.y >= 0.0
		and point.y < Studio.DOOR_TOP
	)


## Whether a point of the floor is in the lobby: past the middle of the wall
## between it and the hall.
static func in_lobby(point: Vector3) -> bool:
	return (
		point.x > LOBBY_WALL_X
		and point.x < LOBBY.end.x + WALL
		and point.z > LOBBY.position.z - WALL
		and point.z < LOBBY.end.z + WALL
	)


## How the party is heard at a point of the floor, as far as the lobby goes:
## how far into the lobby it is (x: 0 in the hall, 1 in the lobby, between in
## its doorway), and how much of the party comes through the lobby's door
## from there (y: as far as the door is open, less the further from it, the
## way the studio's door lets its room in). `StudioSound` turns the two into
## what is heard.
func lobby_at(point: Vector3) -> Vector2:
	var into: float = 1.0 if in_lobby(point) else 0.0
	if absf(point.z - LOBBY_DOOR_Z) < Studio.DOOR_HALF + 0.3 and point.x < LOBBY.end.x:
		into = smoothstep(-0.45, 0.45, point.x - LOBBY_WALL_X)
	var from_door: float = Vector2(point.x - LOBBY_WALL_X, point.z - LOBBY_DOOR_Z).length()
	var open: float = lobby_door.open() if lobby_door != null else 0.0
	return Vector2(into, open / (1.0 + pow(from_door / StudioSound.FALL_OFF, 2.0)))


func _build_shell() -> void:
	var wall: StandardMaterial3D = Shapes.paint(WALL_COLOR, 0.0, 0.85)
	var ground_paint: StandardMaterial3D = Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
	var width: float = HALF_WIDTH * 2.0 + WALL * 2.0
	var back: float = HALL_BACK - WALL
	var front: float = HALL_END + WALL
	var depth: float = front - back
	var middle: float = (front + back) / 2.0
	_place(
		Shapes.solid_box(Vector3(width, GROUND_DEPTH, depth), ground_paint),
		Vector3(0.0, -GROUND_DEPTH / 2.0, middle)
	)
	ceiling = Shapes.solid_box(Vector3(width, WALL, depth), wall)
	_place(ceiling, Vector3(0.0, HEIGHT + WALL / 2.0, middle))
	_place(
		Shapes.solid_box(Vector3(WALL, HEIGHT, depth), wall),
		Vector3(-LOBBY_WALL_X, HEIGHT / 2.0, middle)
	)
	_place(
		Shapes.solid_box(Vector3(width, HEIGHT, WALL), wall),
		Vector3(0.0, HEIGHT / 2.0, back + WALL / 2.0)
	)
	# The wall at +X, round the lobby's doorway; as rectangles on z and y.
	var door_half: float = Studio.DOOR_HALF
	var top: float = Studio.DOOR_TOP
	for piece: Rect2 in [
		Rect2(back, 0.0, LOBBY_DOOR_Z - door_half - back, HEIGHT),
		Rect2(LOBBY_DOOR_Z + door_half, 0.0, front - LOBBY_DOOR_Z - door_half, HEIGHT),
		Rect2(LOBBY_DOOR_Z - door_half, top, door_half * 2.0, HEIGHT - top),
	]:
		var size: Vector3 = Vector3(WALL, piece.size.y, piece.size.x)
		_place(
			Shapes.solid_box(size, wall),
			Vector3(LOBBY_WALL_X, piece.get_center().y, piece.get_center().x)
		)
	# The wall at +Z, round the studio's front, up to the hall's ceiling.
	var studio: Rect2 = STUDIO_FRONT
	var z: float = HALL_END + WALL / 2.0
	var outer: float = HALF_WIDTH + WALL
	for piece: Rect2 in [
		Rect2(-outer, 0.0, studio.position.x + outer, HEIGHT),
		Rect2(studio.end.x, 0.0, outer - studio.end.x, HEIGHT),
		Rect2(studio.position.x, studio.end.y, studio.size.x, HEIGHT - studio.end.y),
	]:
		var size: Vector3 = Vector3(piece.size.x, piece.size.y, WALL)
		_place(Shapes.solid_box(size, wall), Vector3(piece.get_center().x, piece.get_center().y, z))
	# A warm frame round the studio's front and round the lobby's doorway, on
	# the hall's side, so that both are found across the crowd.
	var warm: StandardMaterial3D = Shapes.paint(LOBBY_LAMP, 2.6, 0.4)
	var face: float = HALL_END - 0.03
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.box(Vector3(0.07, studio.size.y, 0.05), warm),
			Vector3(side * (studio.end.x - 0.04), studio.size.y / 2.0, face)
		)
		_place(
			Shapes.box(Vector3(0.05, top + 0.1, 0.07), warm),
			Vector3(HALF_WIDTH - 0.03, (top + 0.1) / 2.0, LOBBY_DOOR_Z + side * (door_half + 0.08))
		)
	_place(
		Shapes.box(Vector3(studio.size.x, 0.07, 0.05), warm),
		Vector3(0.0, studio.size.y - 0.04, face)
	)
	_place(
		Shapes.box(Vector3(0.05, 0.07, door_half * 2.0 + 0.2), warm),
		Vector3(HALF_WIDTH - 0.03, top + 0.1, LOBBY_DOOR_Z)
	)


## The lobby: a room of its own off the hall's +X wall, through a swing door.
## Its walls, its lower ceiling, a warm floor, a few warm lamps, half the
## party's fog, and its own weight in the low-gravity moment.
func _build_lobby() -> void:
	var wall: StandardMaterial3D = Shapes.paint(LOBBY_WALL, 0.0, 0.9)
	var near: float = LOBBY.position.x
	var far: float = LOBBY.end.x
	var back: float = LOBBY.position.z
	var front: float = LOBBY.end.z
	var wide: float = far - near
	var deep: float = front - back
	var middle: Vector3 = Vector3((near + far) / 2.0, 0.0, (back + front) / 2.0)
	_place(
		Shapes.solid_box(
			Vector3(wide + WALL, GROUND_DEPTH, deep + WALL * 2.0),
			Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
		),
		Vector3(middle.x + WALL / 2.0, -GROUND_DEPTH / 2.0, middle.z)
	)
	lobby_ceiling = Shapes.solid_box(Vector3(wide + WALL, WALL, deep + WALL * 2.0), wall)
	_place(lobby_ceiling, Vector3(middle.x + WALL / 2.0, LOBBY_HEIGHT + WALL / 2.0, middle.z))
	_place(
		Shapes.solid_box(Vector3(WALL, LOBBY_HEIGHT, deep + WALL * 2.0), wall),
		Vector3(far + WALL / 2.0, LOBBY_HEIGHT / 2.0, middle.z)
	)
	for z: float in [back - WALL / 2.0, front + WALL / 2.0]:
		_place(
			Shapes.solid_box(Vector3(wide, LOBBY_HEIGHT, WALL), wall),
			Vector3(middle.x, LOBBY_HEIGHT / 2.0, z)
		)
	# The lining of the hall's wall on the lobby's side, round the doorway.
	var door_half: float = Studio.DOOR_HALF
	var top: float = Studio.DOOR_TOP
	for piece: Rect2 in [
		Rect2(back, 0.0, LOBBY_DOOR_Z - door_half - back, LOBBY_HEIGHT),
		Rect2(LOBBY_DOOR_Z + door_half, 0.0, front - LOBBY_DOOR_Z - door_half, LOBBY_HEIGHT),
		Rect2(LOBBY_DOOR_Z - door_half, top, door_half * 2.0, LOBBY_HEIGHT - top),
	]:
		var lining: MeshInstance3D = Shapes.box(Vector3(0.03, piece.size.y, piece.size.x), wall)
		lining.position = Vector3(near + 0.015, piece.get_center().y, piece.get_center().x)
		add_child(lining)
	var boards: MeshInstance3D = Shapes.box(
		Vector3(wide, 0.004, deep), Shapes.paint(LOBBY_FLOOR, 0.0, 0.6)
	)
	boards.position = middle + Vector3(0.0, 0.002, 0.0)
	add_child(boards)
	# The door, hung on the hall's wall, and its frame on both faces.
	lobby_door = StudioDoor.new()
	lobby_door.position = Vector3(LOBBY_WALL_X, 0.0, LOBBY_DOOR_Z + door_half - 0.02)
	# Shut, its leaf runs along -Z from the hinge; it swings both ways.
	lobby_door.rotation.y = PI / 2.0
	add_child(lobby_door)
	var frame: StandardMaterial3D = Shapes.paint(StudioDoor.FRAME_COLOR, 0.0, 0.55)
	for x: float in [HALF_WIDTH - 0.03, near + 0.03]:
		for side: float in [-1.0, 1.0]:
			var post: MeshInstance3D = Shapes.box(Vector3(0.08, top, 0.08), frame)
			post.position = Vector3(x, top / 2.0, LOBBY_DOOR_Z + side * door_half)
			add_child(post)
		var lintel: MeshInstance3D = Shapes.box(Vector3(0.08, 0.08, door_half * 2.0 + 0.08), frame)
		lintel.position = Vector3(x, top, LOBBY_DOOR_Z)
		add_child(lintel)
	for spot: Vector2 in [
		Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)
	]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = LOBBY_LAMP
		lamp.light_energy = 3.0
		lamp.omni_range = 8.0
		lamp.omni_attenuation = 1.2
		lamp.position = middle + Vector3(spot.x * wide, LOBBY_HEIGHT - 0.5, spot.y * deep)
		add_child(lamp)
		var shade: MeshInstance3D = Shapes.cylinder(0.32, 0.12, Shapes.paint(LOBBY_LAMP, 1.6, 0.6))
		shade.position = middle + Vector3(spot.x * wide, LOBBY_HEIGHT - 0.06, spot.y * deep)
		add_child(shade)
	var clearer: FogVolume = FogVolume.new()
	clearer.size = Vector3(wide, LOBBY_HEIGHT, deep)
	clearer.position = middle + Vector3(0.0, LOBBY_HEIGHT / 2.0, 0.0)
	var thinner: FogMaterial = FogMaterial.new()
	thinner.density = -0.018
	clearer.material = thinner
	add_child(clearer)
	_lobby_weight = Area3D.new()
	_lobby_weight.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	_lobby_weight.gravity_direction = Vector3.DOWN
	_lobby_weight.collision_layer = 0
	_lobby_weight.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	_lobby_weight.monitorable = false
	var air: BoxShape3D = BoxShape3D.new()
	# From the hall's side of the doorway on, so that nobody stands in it
	# without weight.
	air.size = Vector3(wide + WALL, LOBBY_HEIGHT, deep)
	var air_shape: CollisionShape3D = CollisionShape3D.new()
	air_shape.shape = air
	air_shape.position = middle + Vector3(-WALL / 2.0, LOBBY_HEIGHT / 2.0, 0.0)
	_lobby_weight.add_child(air_shape)
	add_child(_lobby_weight)


## The stand, its ramps and its rail. The stand and each ramp are solid all
## the way down to the floor, so nothing can get under or into them, and the
## camera stays out of them as it does out of the walls.
func _build_stand() -> void:
	var paint: StandardMaterial3D = Shapes.paint(STAND_COLOR, 0.0, 0.55)
	var size: Vector3 = Vector3(STAND_HALF_WIDTH * 2.0, STAND_HEIGHT, STAND_DEPTH)
	_place(
		Shapes.solid_box(size, paint),
		Vector3(0.0, STAND_HEIGHT / 2.0, HALL_BACK + STAND_DEPTH / 2.0)
	)
	_place(_ramp(paint, MIDDLE_RAMP_WIDTH), Vector3(0.0, 0.0, STAND_FRONT))
	for side: float in [-1.0, 1.0]:
		var ramp: StaticBody3D = _ramp(paint, RAMP_WIDTH)
		ramp.rotation.y = side * PI / 2.0
		_place(ramp, Vector3(side * STAND_HALF_WIDTH, 0.0, SIDE_RAMP_Z))

	var rail: Rail = Rail.new(RAIL_HEIGHT, RAIL_POSTS_APART, Shapes.paint(RAIL_COLOR, 0.0, 0.35))
	var top: float = STAND_HEIGHT
	var middle: float = MIDDLE_RAMP_WIDTH * 0.5
	var edge: float = STAND_HALF_WIDTH
	var foot: float = STAND_FRONT + RAMP_LENGTH
	var mouth: Vector2 = Vector2(SIDE_RAMP_Z + RAMP_WIDTH * 0.5, SIDE_RAMP_Z - RAMP_WIDTH * 0.5)
	for side: float in [-1.0, 1.0]:
		# Along the front, from the middle ramp out to the corner, and down
		# both sides of the middle ramp.
		rail.run(Vector3(side * middle, top, STAND_FRONT), Vector3(side * edge, top, STAND_FRONT))
		rail.run(Vector3(side * middle, top, STAND_FRONT), Vector3(side * middle, 0.0, foot))
		# Along the stand's side, either side of its ramp, to the back wall.
		rail.run(Vector3(side * edge, top, STAND_FRONT), Vector3(side * edge, top, mouth.x))
		rail.run(Vector3(side * edge, top, mouth.y), Vector3(side * edge, top, HALL_BACK))
		# Down both sides of the side ramp.
		for z: float in [mouth.x, mouth.y]:
			rail.run(Vector3(side * edge, top, z), Vector3(side * (edge + RAMP_LENGTH), 0.0, z))
	rail.finish()
	add_child(rail)


## One ramp, `width` wide: a wedge from the stand's front edge (its origin,
## at floor level) down to the floor towards +Z. Its top runs on a little
## way over the stand, so that walking off it onto the stand crosses no seam.
func _ramp(paint: StandardMaterial3D, width: float) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var half: float = width * 0.5
	var into: float = -0.3
	var points: PackedVector3Array = PackedVector3Array()
	for x: float in [-half, half]:
		points.append(Vector3(x, 0.0, RAMP_LENGTH))
		points.append(Vector3(x, STAND_HEIGHT, 0.0))
		points.append(Vector3(x, STAND_HEIGHT, into))
		points.append(Vector3(x, 0.0, into))
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = points
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

	var slope: MeshInstance3D = Shapes.wedge(Vector3(width, STAND_HEIGHT, RAMP_LENGTH), paint)
	slope.position = Vector3(0.0, STAND_HEIGHT / 2.0, RAMP_LENGTH / 2.0)
	body.add_child(slope)

	# Glowing edges up both sides of the slope, in the wall strips' colour,
	# so the way up reads in the dark.
	var length: float = Vector2(RAMP_LENGTH, STAND_HEIGHT).length()
	var tilt: float = atan2(STAND_HEIGHT, RAMP_LENGTH)
	var strip_paint: StandardMaterial3D = Shapes.paint(NEON[1], NEON_GLOW, 0.3)
	_neon.append(strip_paint)
	for x: float in [-half + 0.05, half - 0.05]:
		var strip: MeshInstance3D = Shapes.box(Vector3(0.05, 0.02, length), strip_paint)
		strip.position = Vector3(x, STAND_HEIGHT / 2.0 + 0.012, RAMP_LENGTH / 2.0)
		strip.rotation.x = tilt
		body.add_child(strip)
	return body


## A frame over the front of the stand, on two posts at its corners, with a
## strip under its beam that flashes with the snare like the walls' and a
## row of warm lamps: the stand's sign, to be found over the crowd's heads
## from the studio's door at the far end of the hall.
func _build_truss() -> void:
	var metal: StandardMaterial3D = Shapes.paint(Color(0.16, 0.16, 0.2), 0.0, 0.4)
	metal.metallic = 0.6
	var z: float = STAND_FRONT + 0.3
	var reach: float = STAND_HALF_WIDTH + 0.45
	for side: float in [-1.0, 1.0]:
		var post: StaticBody3D = Shapes.solid_box(Vector3(0.3, TRUSS_HEIGHT, 0.3), metal)
		post.position = Vector3(side * reach, TRUSS_HEIGHT / 2.0, z)
		add_child(post)
	var beam: MeshInstance3D = Shapes.box(Vector3(reach * 2.0 + 0.3, 0.36, 0.36), metal)
	beam.position = Vector3(0.0, TRUSS_HEIGHT + 0.18, z)
	add_child(beam)
	var strip: StandardMaterial3D = Shapes.paint(NEON[1], NEON_GLOW, 0.3)
	_neon.append(strip)
	var under: MeshInstance3D = Shapes.box(Vector3(reach * 2.0, 0.06, 0.08), strip)
	under.position = Vector3(0.0, TRUSS_HEIGHT - 0.03, z + 0.1)
	add_child(under)
	var warm: StandardMaterial3D = Shapes.paint(Color(1.0, 0.85, 0.6), BLINDER_GLOW, 0.3)
	# The row of warm lamps is the show's blinders.
	club.blinder_lamps = warm
	club.blinder_house = BLINDER_GLOW
	var lamps: int = 11
	for index: int in lamps:
		var x: float = lerpf(-reach + 1.0, reach - 1.0, index / float(lamps - 1))
		var lamp: MeshInstance3D = Shapes.cylinder(0.14, 0.22, warm)
		lamp.position = Vector3(x, TRUSS_HEIGHT - 0.15, z + 0.22)
		add_child(lamp)


## Thin glowing strips along the hall's walls and round the stand, so the
## hall has edges in the dark; not across the studio's doorway or the
## lobby's. The lobby has none: it is the calm room.
func _build_neon() -> void:
	var back: float = HALL_BACK
	var front: float = HALL_END
	var door_half: float = Studio.DOOR_HALF + 0.08
	for level: int in 2:
		var material: StandardMaterial3D = Shapes.paint(NEON[level], NEON_GLOW, 0.3)
		_neon.append(material)
		var y: float = 0.12 if level == 0 else HEIGHT - 0.12
		# Along the side walls: the low one not across the lobby's doorway.
		var gap: Vector2 = Vector2(LOBBY_DOOR_Z - door_half, LOBBY_DOOR_Z + door_half)
		_strip_along_z(material, -(HALF_WIDTH - 0.04), y, back, front)
		if level == 0:
			_strip_along_z(material, HALF_WIDTH - 0.04, y, back, gap.x)
			_strip_along_z(material, HALF_WIDTH - 0.04, y, gap.y, front)
		else:
			_strip_along_z(material, HALF_WIDTH - 0.04, y, back, front)
		# Along the back wall, the low one over the stand; along the front,
		# the low one not across the studio's doorway.
		var back_y: float = y + STAND_HEIGHT if level == 0 else y
		_place(
			Shapes.box(Vector3(HALF_WIDTH * 2.0, 0.05, 0.05), material),
			Vector3(0.0, back_y, back + 0.04)
		)
		var open: float = door_half if level == 0 else 0.0
		var piece: float = HALF_WIDTH - open
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(piece, 0.05, 0.05), material),
				Vector3(side * (open + piece / 2.0), y, front - 0.04)
			)
		# Round the stand's front and sides, a little thicker than the
		# walls' so its edge reads from the back of the hall: along its top
		# edge, and along its foot.
		var thick: float = STAND_STRIP
		var at: float = STAND_HEIGHT - thick * 0.5 if level == 1 else 0.12
		_place(
			Shapes.box(Vector3(STAND_HALF_WIDTH * 2.0, thick, thick), material),
			Vector3(0.0, at, STAND_FRONT + thick * 0.5)
		)
		var mouth: Vector2 = Vector2(SIDE_RAMP_Z + RAMP_WIDTH * 0.5, SIDE_RAMP_Z - RAMP_WIDTH * 0.5)
		for side: float in [-1.0, 1.0]:
			for stretch: Vector2 in [Vector2(mouth.x, STAND_FRONT), Vector2(HALL_BACK, mouth.y)]:
				_place(
					Shapes.box(Vector3(thick, thick, stretch.y - stretch.x), material),
					Vector3(
						side * (STAND_HALF_WIDTH + thick * 0.5), at, (stretch.x + stretch.y) / 2.0
					)
				)


## A wall strip along z at `x`, `y` high, from `from` to `to`.
func _strip_along_z(
	material: StandardMaterial3D, x: float, y: float, from: float, to: float
) -> void:
	_place(Shapes.box(Vector3(0.05, 0.05, to - from), material), Vector3(x, y, (from + to) / 2.0))


## The wall strips flash white with the snare.
func _process(_delta: float) -> void:
	var snare: float = Music.level(&"snare")
	for i: int in _neon.size():
		var color: Color = _neon[i].albedo_color
		_neon[i].emission = color.lerp(Color.WHITE, snare * 0.8)
		_neon[i].emission_energy_multiplier = (
			ClubLook.blend(NEON_GLOW, ClubLook.NEON_REST)
			+ snare * ClubLook.blend(NEON_SNARE, ClubLook.NEON_SNARE)
		)


## The two sides of the stage, lit by which is heard (`StageSides`): the
## warm spots over their instruments, their floors, a wall of light behind
## each; and the warm light that has always been on the booth, and one on
## the laptop.
func _build_gear_lights() -> void:
	var hung: float = STAND_HEIGHT + 5.3
	for at: Vector3 in [BOOTH_POSITION, LAPTOP_POSITION]:
		var light: SpotLight3D = SpotLight3D.new()
		light.light_color = Color(1.0, 0.82, 0.62)
		light.light_energy = 5.0
		light.spot_range = 12.0
		light.spot_angle = 30.0
		light.position = Vector3(at.x, hung, at.z + 2.2)
		light.rotation.x = deg_to_rad(-68.0)
		add_child(light)
	sides = StageSides.new()
	add_child(sides)


## Where an instrument of a side stands: its place on the right side
## (`RIGHT_PLACES`), mirrored for the left.
static func place(part: StringName, side: int) -> Vector3:
	var at: Vector3 = RIGHT_PLACES[part]
	return Vector3(at.x if side == RIGHT_SIDE else -at.x, at.y, at.z)


## The guests: most of them dancing on the dance floor between the studio's
## door and the stand, packed, some more wherever there is room in the hall,
## never on the stand or the ramps nor in their feet's way; and a few
## standing about in the lobby in small groups (`GuestFloor`).
func _invite_guests() -> void:
	crowd = Crowd.new()
	crowd.plan.floor_area = PACKED
	crowd.plan.floor_share = FLOOR_SHARE
	crowd.plan.hall = Rect2(-HALF_WIDTH, HALL_BACK, HALF_WIDTH * 2.0, HALL_END - HALL_BACK)
	crowd.plan.lobby = Rect2(LOBBY.position.x, LOBBY.position.z, LOBBY.size.x, LOBBY.size.z)
	crowd.plan.lobby_share = LOBBY_SHARE
	crowd.plan.lobby_most = LOBBY_MOST
	crowd.plan.keep_out = raised()
	# The walls, as they stand; and the speakers.
	var long: float = HALL_END - HALL_BACK
	crowd.plan.keep_out.append(Rect2(-HALF_WIDTH - WALL, HALL_BACK, WALL, long))
	crowd.plan.keep_out.append(Rect2(HALF_WIDTH, HALL_BACK, WALL, long))
	crowd.plan.keep_out.append(Rect2(-HALF_WIDTH, HALL_BACK - WALL, HALF_WIDTH * 2.0, WALL))
	crowd.plan.keep_out.append(Rect2(-HALF_WIDTH, HALL_END, HALF_WIDTH * 2.0, WALL))
	var lobby: Rect2 = crowd.plan.lobby
	crowd.plan.keep_out.append(Rect2(lobby.end.x, lobby.position.y, WALL, lobby.size.y))
	crowd.plan.keep_out.append(Rect2(lobby.position.x, lobby.position.y - WALL, lobby.size.x, WALL))
	crowd.plan.keep_out.append(Rect2(lobby.position.x, lobby.end.y, lobby.size.x, WALL))
	for side: float in [-1.0, 1.0]:
		var cabinet: Vector2 = (
			Vector2(Speaker.CABINET.x, Speaker.CABINET.z) * SPEAKER_SIZE + Vector2(0.4, 0.4)
		)
		crowd.plan.keep_out.append(
			Rect2(Vector2(side * SPEAKER_POSITION.x, SPEAKER_POSITION.z) - cabinet * 0.5, cabinet)
		)
	crowd.plan.keep_off = GUESTS_KEEP_OFF
	crowd.plan.aisles = aisles()
	crowd.plan.keep_clear = [Vector3(SPAWN_POSITION.x, SPAWN_CLEAR, SPAWN_POSITION.z)]
	# The foot of each ramp, a little way out from it.
	for side: float in [-1.0, 0.0, 1.0]:
		var foot: Vector3 = ramp_end(side, false)
		var out: Vector3 = Vector3(side, 0.0, 1.0 if side == 0.0 else 0.0) * 0.6
		crowd.plan.keep_clear.append(Vector3(foot.x + out.x, RAMP_FOOT_CLEAR, foot.z + out.z))
	# Either side of the lobby's door.
	for side: float in [-1.0, 1.0]:
		crowd.plan.keep_clear.append(Vector3(LOBBY_WALL_X + side * 1.6, DOOR_CLEAR, LOBBY_DOOR_Z))
	crowd.stage = LAPTOP_POSITION + Vector3(0.0, 1.4, 0.0)
	crowd.plan.ground = PartyRoom.ground
	# The stars' platforms: nobody stands on them, crowds pack round those
	# out in the hall, and the stars dance on them.
	crowd.plan.podiums = star_spots()
	crowd.stars.spots = star_spots()
	add_child(crowd)
	stars = StarStages.new(crowd)
	add_child(stars)


func _place(node: Node3D, at: Vector3) -> void:
	node.position = at
	# The shell of the room is what the camera stays in front of.
	var solid: StaticBody3D = node as StaticBody3D
	if solid != null:
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	add_child(node)
