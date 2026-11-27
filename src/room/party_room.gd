class_name PartyRoom
extends Node3D
## The party's building (iteration 8, package L1): three spaces on one line,
## laid out round the run from the studio's shelf to the DJ stand.
##
## - The **hall** is the party: a big room with the dance floor and, at its
##   -Z end, the DJ stand, a raised platform the width of most of the hall
##   that all the gear stands on, looking out over the crowd towards +Z.
##   Three ramps lead up to it: one in the middle of its front, at the end of
##   the runway, and one up each of its sides to the walkway between its two
##   rows of instruments.
## - The **lobby** is where the player comes in: a lower, calmer room at the
##   hall's +Z end, with no music of its own (the party is heard through its
##   arch and its glass, muffled: `muffled`), and guests standing about in
##   small groups.
## - The **studio** (`Studio`, which builds itself) is behind the lobby's
##   back wall, its window looking out through the lobby at the party.
##
## Down the middle of all three runs the way the player runs with a
## cartridge over their head: out of the studio's door, through the lobby,
## through the arch in the wall between lobby and hall, down the runway the
## dancers leave free (`aisles`) and up the middle ramp, to the place on the
## stand kept for the mixer cartridges will be plugged into (`MIXER_AT`).
## The stand can be seen from the studio's door, and the studio's window
## from the stand, along that line.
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
## behind the stand (`HALL_BACK`) to the wall it shares with the lobby
## (`HALL_END`, that wall's face on the hall's side), `HEIGHT` high.
const HALF_WIDTH: float = 20.0
const HEIGHT: float = 9.0
const HALL_BACK: float = -24.0
const HALL_END: float = 5.0
## The middle of the wall between hall and lobby.
const PARTITION: float = HALL_END + WALL / 2.0
## The lobby: from that wall (`LOBBY_START`, its face on the lobby's side) to
## the studio's front (`LOBBY_END`), `LOBBY_HALF_WIDTH` either side, under a
## ceiling `LOBBY_HEIGHT` high.
const LOBBY_START: float = HALL_END + WALL
const LOBBY_END: float = 13.0
const LOBBY_HALF_WIDTH: float = 16.0
const LOBBY_HEIGHT: float = 4.5
## The way through from the lobby to the hall: an arch `ARCH_HALF` either
## side of the middle, `ARCH_HEIGHT` high, on the runway's line; and either
## side of it a window of glass from `GLASS_INNER` to `GLASS_OUTER` out from
## the middle, between `GLASS_SILL` and `GLASS_TOP` over the floor.
const ARCH_HALF: float = 3.5
const ARCH_HEIGHT: float = 4.0
const GLASS_INNER: float = 4.4
const GLASS_OUTER: float = 12.0
const GLASS_SILL: float = 0.8
const GLASS_TOP: float = 3.7
## The party is muffled in the lobby all the way to this far from the arch
## (metres), and less on the last steps to it (`muffled`).
const MUFFLED_FROM: float = 3.0
## The two rooms as boxes: what counts as indoors (`indoors`); the hall's is
## what the low-gravity moment lifts (`Liftoff.room`).
const HALL: AABB = AABB(Vector3(-HALF_WIDTH, 0.0, HALL_BACK), Vector3(40.0, HEIGHT, 29.0))
const LOBBY: AABB = AABB(
	Vector3(-LOBBY_HALF_WIDTH, 0.0, LOBBY_START), Vector3(32.0, LOBBY_HEIGHT, 7.6)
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
## to the dance floor at the end of the runway; one each side, `RAMP_WIDTH`
## wide, from the stand's side straight out and down to the floor beside it,
## its middle at `SIDE_RAMP_Z`, arriving on the walkway between the stand's
## two rows. A ramp is named by its side: -1, 0 (the middle) or 1
## (`ramp_end`).
const MIDDLE_RAMP_WIDTH: float = 3.2
const RAMP_WIDTH: float = 2.4
const RAMP_LENGTH: float = 4.6
const SIDE_RAMP_Z: float = STAND_FRONT - 4.4
## The rail along the stand's open edges and up both sides of each ramp:
## this high over what it stands on. Low enough to jump over.
## The frame over the stand's front (`_build_truss`): this high.
const TRUSS_HEIGHT: float = 6.0
const RAIL_HEIGHT: float = 0.75
const RAIL_POSTS_APART: float = 1.5

## The dance floor: the lit tiles in front of the stand, where most of the
## guests dance (`DANCE_FLOOR`, on x and z), `DANCE_FLOOR_TILES` of them
## across and along, each the old room's tile `DANCE_FLOOR_SCALE` times as
## big.
const DANCE_FLOOR: Rect2 = Rect2(-17.0, STAND_FRONT + 1.0, 34.0, 14.0)
const DANCE_FLOOR_CENTER: Vector3 = Vector3(0.0, 0.0, STAND_FRONT + 8.0)
const DANCE_FLOOR_TILES: Vector2i = Vector2i(23, 10)
const DANCE_FLOOR_SCALE: float = 1.35
## Where the player comes in: in the lobby, the studio's door at their back,
## facing down the runway at the stand.
const SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 10.5)
## The studio (`Studio`) is behind the lobby's +Z wall, the player's back as
## they come in: this part of that wall (x, and y up from the floor) is the
## studio's front, built by the studio with its windows and its door. The
## door is in the middle, on the runway's line, which the guests leave free
## (`aisles()`).
const STUDIO_FRONT: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)
## The lobby's floor in front of the studio's window that the guests leave
## free (x and z), so that the window looks out over the lobby at the party.
const STUDIO_VIEW: Rect2 = Rect2(-9.0, 10.6, 18.0, 2.4)

## The place kept for the mixer (iteration 8, the user's word: cartridges
## carried from the studio will be plugged into one device on the stand, a
## mixer with a channel each and two racks, one playing and one being built
## for the next section, and the instruments will be for playing live on
## top, one for each of its channels). In the middle of the stand's front,
## at the top of the middle ramp, where the run with a cartridge overhead
## ends: its middle on the stand's floor, and the floor kept clear for it,
## its racks and whoever works it (`MIXER_ROOM`, across and deep), its player
## behind it facing the crowd. Nothing stands there yet but a lit outline on
## the floor.
const MIXER_AT: Vector3 = Vector3(0.0, STAND_HEIGHT, STAND_FRONT - 2.6)
const MIXER_ROOM: Vector2 = Vector2(4.2, 2.8)
## The eight places for instruments round the mixer, one for each of its
## channels, every instrument turned round (`INSTRUMENT_TURN`) so that its
## player faces the crowd: in the front row either side of the mixer the two
## keys keyboards (towards -X) and the two drum machines (towards +X); in
## the row behind, the two lead keyboards behind the keys and the two bass
## keyboards behind the drums; the first of each pair nearer the middle. A
## place is where the instrument's origin goes, on the stand's floor; it has
## `PLACE_ROOM` round it (across, and from its front edge to behind where
## its player's camera is), and its player stands about 0.9 m behind it.
## The instruments that exist (one of each) stand at the first places; the
## second ones are kept for the package that builds them (dim outlines).
const INSTRUMENT_TURN: float = PI
const FRONT_ROW: float = STAND_FRONT - 2.5
const BACK_ROW: float = STAND_FRONT - 6.0
const KEYS_AT: Array[Vector3] = [
	Vector3(-4.0, STAND_HEIGHT, FRONT_ROW), Vector3(-8.0, STAND_HEIGHT, FRONT_ROW)
]
const DRUMS_AT: Array[Vector3] = [
	Vector3(4.0, STAND_HEIGHT, FRONT_ROW), Vector3(8.0, STAND_HEIGHT, FRONT_ROW)
]
const LEAD_AT: Array[Vector3] = [
	Vector3(-4.0, STAND_HEIGHT, BACK_ROW), Vector3(-8.0, STAND_HEIGHT, BACK_ROW)
]
const BASS_AT: Array[Vector3] = [
	Vector3(4.0, STAND_HEIGHT, BACK_ROW), Vector3(8.0, STAND_HEIGHT, BACK_ROW)
]
const PLACE_ROOM: Vector2 = Vector2(2.2, 3.2)
## The instruments there today, at the first place of their kind.
const KEYBOARD_POSITION: Vector3 = Vector3(-4.0, STAND_HEIGHT, FRONT_ROW)
const DRUM_MACHINE_POSITION: Vector3 = Vector3(4.0, STAND_HEIGHT, FRONT_ROW)
const LEAD_KEYBOARD_POSITION: Vector3 = Vector3(-4.0, STAND_HEIGHT, BACK_ROW)
const BASS_KEYBOARD_POSITION: Vector3 = Vector3(4.0, STAND_HEIGHT, BACK_ROW)
const KEYBOARD_TURN: float = INSTRUMENT_TURN
const DRUM_MACHINE_TURN: float = INSTRUMENT_TURN
## The booth (the flat groovebox, the mother groovebox) behind the mixer in
## the back row, between the lead and the bass keyboards.
const BOOTH_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, BACK_ROW)
## The laptop, the effects desk: at the front corner of the stand beyond the
## drum machines, behind the rail, turned to look across the hall at the
## middle of the dance floor (atan2 of the way there).
const LAPTOP_POSITION: Vector3 = Vector3(9.9, STAND_HEIGHT, STAND_FRONT - 1.3)
const LAPTOP_TURN: float = 2.325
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
const MIXER_GLOW: Color = Color(1.0, 0.8, 0.3)
const PLACE_GLOW: Color = Color(0.7, 0.75, 0.9)
## How thick the strips round the stand are (the walls' are 5 cm).
const STAND_STRIP: float = 0.09
## The strips either side of the runway, this far out from its middle.
const RUNWAY_STRIP: float = 1.15

## The guests stand this far from the stand, the ramps and the walls at the
## least, leave this much either side of the runway, and stand this far
## from the foot of each side ramp and from where the player comes in (where
## a few things lie about in the lobby, `Sandbox.START`).
const GUESTS_KEEP_OFF: float = 1.0
const AISLE_WIDTH: float = 1.1
const RAMP_FOOT_CLEAR: float = 2.2
const SPAWN_CLEAR: float = 3.6
## The share of a crowd that stands about in the lobby (the rest dance in the
## hall), and the most that fit there.
const LOBBY_SHARE: float = 0.1
const LOBBY_MOST: int = 60

## The guests.
var crowd: Crowd
## The ceilings, for a dev view from above to take away.
var ceiling: Node3D
var lobby_ceiling: Node3D

var _neon: Array[StandardMaterial3D] = []
## The lobby's own weight, kept through the party's low-gravity moment.
var _lobby_weight: Area3D
var _weight: float = Gravity.NORMAL


func _init() -> void:
	add_child(Atmosphere.new())
	add_child(PostFx.new())
	add_child(DeckFx.new())
	_build_shell()
	_build_partition()
	_build_lobby()
	_build_stand()
	_build_truss()
	_build_neon()

	var floor_tiles: DanceFloor = DanceFloor.new(DANCE_FLOOR_TILES)
	floor_tiles.position = DANCE_FLOOR_CENTER
	floor_tiles.scale = Vector3(DANCE_FLOOR_SCALE, 1.0, DANCE_FLOOR_SCALE)
	add_child(floor_tiles)

	var lights: StageLights = StageLights.new(10.0, 4.5, 6.0)
	lights.position = DANCE_FLOOR_CENTER + Vector3(0.0, HEIGHT, 0.0)
	add_child(lights)

	# The strips run from over the front of the stand to near the lobby, so a
	# note of the lead travels from the DJ down the whole hall.
	var strips: int = 13
	var bars: LightBars = LightBars.new(strips, HALF_WIDTH * 2.0 - 4.0)
	var first: float = STAND_FRONT + 0.2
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


## How high the floor is at (x, z): the top of the stand, somewhere up a
## ramp, or the floor's 0.
static func ground(x: float, z: float) -> float:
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


## The ways the guests leave free, as lines of points on the floor (x and
## z): one, the runway, from the studio's door straight through the lobby,
## the arch and the dance floor to the foot of the middle ramp and a step up
## it. Holding forward from where the player comes in walks it to the stand.
static func aisles() -> Array[PackedVector2Array]:
	var foot: Vector3 = ramp_end(0.0, false)
	return [
		PackedVector2Array(
			[Vector2(0.0, LOBBY_END), Vector2(foot.x, foot.z), Vector2(foot.x, foot.z - 1.0)]
		)
	]


## Whether a point is inside the building's two rooms (the hall or the
## lobby, or the wall between them, which is solid but for the arch and the
## glass: what is in it is in the arch or touching a face), above the floor:
## not the studio.
static func indoors(point: Vector3) -> bool:
	if HALL.has_point(point) or LOBBY.has_point(point):
		return true
	return (
		absf(point.x) < LOBBY_HALF_WIDTH
		and point.z >= HALL_END - 0.01
		and point.z <= LOBBY_START + 0.01
		and point.y >= 0.0
		and point.y < LOBBY_HEIGHT
	)


## Whether a point of the floor is in the lobby.
static func in_lobby(point: Vector3) -> bool:
	return (
		point.z > PARTITION
		and point.z < LOBBY_END + WALL * 0.5
		and absf(point.x) < LOBBY_HALF_WIDTH + WALL
	)


## How muffled the party is at a point, as far as sound goes: 1 in the
## lobby, 0 in the hall (and in the studio, which hears for itself), and
## between on the last steps through the arch.
static func muffled(point: Vector3) -> float:
	if not in_lobby(point):
		return 0.0
	var off: Vector2 = Vector2(maxf(absf(point.x) - ARCH_HALF, 0.0), point.z - PARTITION)
	return smoothstep(0.2, MUFFLED_FROM, off.length())


func _build_shell() -> void:
	var wall: StandardMaterial3D = Shapes.paint(WALL_COLOR, 0.0, 0.85)
	var ground_paint: StandardMaterial3D = Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
	var width: float = HALF_WIDTH * 2.0 + WALL * 2.0
	# One floor under the hall and the lobby.
	var back: float = HALL_BACK - WALL
	var depth: float = LOBBY_END + WALL - back
	_place(
		Shapes.solid_box(Vector3(width, GROUND_DEPTH, depth), ground_paint),
		Vector3(0.0, -GROUND_DEPTH / 2.0, back + depth / 2.0)
	)
	var hall_depth: float = HALL_END - HALL_BACK
	var middle: float = (HALL_END + HALL_BACK) / 2.0
	ceiling = Shapes.solid_box(Vector3(width, WALL, hall_depth + WALL * 2.0), wall)
	_place(ceiling, Vector3(0.0, HEIGHT + WALL / 2.0, middle))
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.solid_box(Vector3(WALL, HEIGHT, hall_depth + WALL * 2.0), wall),
			Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, middle)
		)
	_place(
		Shapes.solid_box(Vector3(width, HEIGHT, WALL), wall),
		Vector3(0.0, HEIGHT / 2.0, back + WALL / 2.0)
	)


## The wall between the hall and the lobby: the arch in the middle, a window
## of glass either side of it, and solid wall round them, up to the hall's
## ceiling. Glass and wall alike stop bodies and the camera.
func _build_partition() -> void:
	var wall: StandardMaterial3D = Shapes.paint(WALL_COLOR, 0.0, 0.85)
	var outer: float = HALF_WIDTH + WALL
	# As rectangles on x and y, for the side at +X; mirrored for -X.
	var pieces: Array[Rect2] = [
		Rect2(GLASS_OUTER, 0.0, outer - GLASS_OUTER, HEIGHT),
		Rect2(ARCH_HALF, 0.0, GLASS_INNER - ARCH_HALF, HEIGHT),
		Rect2(GLASS_INNER, 0.0, GLASS_OUTER - GLASS_INNER, GLASS_SILL),
		Rect2(GLASS_INNER, GLASS_TOP, GLASS_OUTER - GLASS_INNER, HEIGHT - GLASS_TOP),
	]
	for side: float in [-1.0, 1.0]:
		for piece: Rect2 in pieces:
			var box: StaticBody3D = Shapes.solid_box(
				Vector3(piece.size.x, piece.size.y, WALL), wall
			)
			_place(box, Vector3(side * piece.get_center().x, piece.get_center().y, PARTITION))
		var high: float = GLASS_TOP - GLASS_SILL
		var wide: float = GLASS_OUTER - GLASS_INNER
		var pane: StaticBody3D = Shapes.solid_box(Vector3(wide, high, 0.04), _glass())
		(pane.get_child(1) as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		_place(pane, Vector3(side * (GLASS_INNER + wide / 2.0), GLASS_SILL + high / 2.0, PARTITION))
	# Over the arch.
	var lintel: StaticBody3D = Shapes.solid_box(
		Vector3(ARCH_HALF * 2.0, HEIGHT - ARCH_HEIGHT, WALL), wall
	)
	_place(lintel, Vector3(0.0, (HEIGHT + ARCH_HEIGHT) / 2.0, PARTITION))


## The lobby: its walls (the one at +Z round the studio's front), its lower
## ceiling, a warm floor, a few warm lamps, and air with less of the party's
## fog in it. The studio builds its own front.
func _build_lobby() -> void:
	var wall: StandardMaterial3D = Shapes.paint(LOBBY_WALL, 0.0, 0.9)
	var depth: float = LOBBY_END - LOBBY_START
	var middle: float = (LOBBY_START + LOBBY_END) / 2.0
	var outer: float = LOBBY_HALF_WIDTH + WALL
	lobby_ceiling = Shapes.solid_box(Vector3(outer * 2.0, WALL, depth), wall)
	_place(lobby_ceiling, Vector3(0.0, LOBBY_HEIGHT + WALL / 2.0, middle))
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.solid_box(Vector3(WALL, LOBBY_HEIGHT, depth), wall),
			Vector3(side * (LOBBY_HALF_WIDTH + WALL / 2.0), LOBBY_HEIGHT / 2.0, middle)
		)
	# The +Z wall, round the studio's front.
	var front: Rect2 = STUDIO_FRONT
	var z: float = LOBBY_END + WALL / 2.0
	for piece: Rect2 in [
		Rect2(-outer, 0.0, front.position.x + outer, LOBBY_HEIGHT),
		Rect2(front.end.x, 0.0, outer - front.end.x, LOBBY_HEIGHT),
		Rect2(front.position.x, front.end.y, front.size.x, LOBBY_HEIGHT - front.end.y),
	]:
		var size: Vector3 = Vector3(piece.size.x, piece.size.y, WALL)
		_place(Shapes.solid_box(size, wall), Vector3(piece.get_center().x, piece.get_center().y, z))
	# A warm floor over the hall's dark one: drawn only, the ground is under it.
	var boards: MeshInstance3D = Shapes.box(
		Vector3(LOBBY_HALF_WIDTH * 2.0, 0.004, depth), Shapes.paint(LOBBY_FLOOR, 0.0, 0.6)
	)
	boards.position = Vector3(0.0, 0.002, middle)
	add_child(boards)
	# A warm frame round the studio's front, so that its window is found from
	# the stand, down the runway and through the arch.
	var warm: StandardMaterial3D = Shapes.paint(LOBBY_LAMP, 2.6, 0.4)
	var face: float = LOBBY_END - 0.03
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.box(Vector3(0.07, front.size.y, 0.05), warm),
			Vector3(side * (front.end.x - 0.04), front.size.y / 2.0, face)
		)
	_place(
		Shapes.box(Vector3(front.size.x, 0.07, 0.05), warm), Vector3(0.0, front.size.y - 0.04, face)
	)
	for x: float in [-11.5, -4.5, 4.5, 11.5]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = LOBBY_LAMP
		lamp.light_energy = 3.0
		lamp.omni_range = 8.0
		lamp.omni_attenuation = 1.2
		lamp.position = Vector3(x, LOBBY_HEIGHT - 0.5, middle)
		add_child(lamp)
		var shade: MeshInstance3D = Shapes.cylinder(0.32, 0.12, Shapes.paint(LOBBY_LAMP, 1.6, 0.6))
		shade.position = Vector3(x, LOBBY_HEIGHT - 0.06, middle)
		add_child(shade)
	_lobby_weight = Area3D.new()
	_lobby_weight.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	_lobby_weight.gravity_direction = Vector3.DOWN
	_lobby_weight.collision_layer = 0
	_lobby_weight.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	_lobby_weight.monitorable = false
	var air: BoxShape3D = BoxShape3D.new()
	air.size = Vector3(LOBBY_HALF_WIDTH * 2.0, LOBBY_HEIGHT, depth)
	var air_shape: CollisionShape3D = CollisionShape3D.new()
	air_shape.shape = air
	air_shape.position = Vector3(0.0, LOBBY_HEIGHT / 2.0, middle)
	_lobby_weight.add_child(air_shape)
	add_child(_lobby_weight)
	var clearer: FogVolume = FogVolume.new()
	clearer.size = Vector3(LOBBY_HALF_WIDTH * 2.0, LOBBY_HEIGHT, depth)
	clearer.position = Vector3(0.0, LOBBY_HEIGHT / 2.0, middle)
	var thinner: FogMaterial = FogMaterial.new()
	thinner.density = -0.018
	clearer.material = thinner
	add_child(clearer)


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
	_mark_the_places()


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
## from the far end of the runway and through the arch.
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
	var warm: StandardMaterial3D = Shapes.paint(Color(1.0, 0.85, 0.6), 3.0, 0.3)
	var lamps: int = 11
	for index: int in lamps:
		var x: float = lerpf(-reach + 1.0, reach - 1.0, index / float(lamps - 1))
		var lamp: MeshInstance3D = Shapes.cylinder(0.14, 0.22, warm)
		lamp.position = Vector3(x, TRUSS_HEIGHT - 0.15, z + 0.22)
		add_child(lamp)


## The places kept on the stand: a lit outline on its floor round the
## mixer's, so that the end of the run reads before there is anything to
## plug into, and a dim one round each place kept for an instrument that
## does not exist yet.
func _mark_the_places() -> void:
	_outline(MIXER_AT, MIXER_ROOM - Vector2(0.8, 0.8), Shapes.paint(MIXER_GLOW, 1.8, 0.4))
	var dim: StandardMaterial3D = Shapes.paint(PLACE_GLOW, 0.5, 0.5)
	for at: Vector3 in [KEYS_AT[1], DRUMS_AT[1], LEAD_AT[1], BASS_AT[1]] as Array[Vector3]:
		_outline(at, Vector2(1.7, 1.0), dim)


## A thin rectangle on the stand's floor, `size` across and deep, round `at`.
func _outline(at: Vector3, size: Vector2, paint: StandardMaterial3D) -> void:
	var y: float = STAND_HEIGHT + 0.006
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.box(Vector3(size.x, 0.012, 0.06), paint),
			Vector3(at.x, y, at.z + side * size.y * 0.5)
		)
		_place(
			Shapes.box(Vector3(0.06, 0.012, size.y), paint),
			Vector3(at.x + side * size.x * 0.5, y, at.z)
		)


## Thin glowing strips along the hall's walls and round the stand, so the
## hall has edges in the dark; round the arch on the hall's side and either
## side of the runway, so the way to the stand and back to the lobby reads
## from anywhere on the floor. The lobby has none: it is the calm room.
func _build_neon() -> void:
	var length: float = HALL_END - HALL_BACK
	var middle: float = (HALL_END + HALL_BACK) / 2.0
	for level: int in 2:
		var material: StandardMaterial3D = Shapes.paint(NEON[level], NEON_GLOW, 0.3)
		_neon.append(material)
		var y: float = 0.12 if level == 0 else HEIGHT - 0.12
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(0.05, 0.05, length), material),
				Vector3(side * (HALF_WIDTH - 0.04), y, middle)
			)
		# Along the back wall, the low one over the stand.
		var back_y: float = y + STAND_HEIGHT if level == 0 else y
		_place(
			Shapes.box(Vector3(HALF_WIDTH * 2.0, 0.05, 0.05), material),
			Vector3(0.0, back_y, HALL_BACK + 0.04)
		)
		# Along the wall to the lobby, not across the arch.
		var span: float = HALF_WIDTH - ARCH_HALF
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(span, 0.05, 0.05), material),
				Vector3(side * (ARCH_HALF + span / 2.0), y, HALL_END - 0.04)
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
			for piece: Vector2 in [Vector2(mouth.x, STAND_FRONT), Vector2(HALL_BACK, mouth.y)]:
				_place(
					Shapes.box(Vector3(thick, thick, piece.y - piece.x), material),
					Vector3(side * (STAND_HALF_WIDTH + thick * 0.5), at, (piece.x + piece.y) / 2.0)
				)
	var cyan: StandardMaterial3D = _neon[_neon.size() - 1]
	# Round the arch, on the hall's side.
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.box(Vector3(STAND_STRIP, ARCH_HEIGHT, STAND_STRIP), cyan),
			Vector3(side * (ARCH_HALF + 0.05), ARCH_HEIGHT / 2.0, HALL_END - 0.05)
		)
	_place(
		Shapes.box(Vector3(ARCH_HALF * 2.0 + 0.2, STAND_STRIP, STAND_STRIP), cyan),
		Vector3(0.0, ARCH_HEIGHT + 0.05, HALL_END - 0.05)
	)
	# Either side of the runway, on the floor, from the arch to the middle ramp.
	var pink: StandardMaterial3D = _neon[_neon.size() - 2]
	var foot: float = STAND_FRONT + RAMP_LENGTH
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.box(Vector3(0.06, 0.01, HALL_END - foot), pink),
			Vector3(side * RUNWAY_STRIP, 0.07, (HALL_END + foot) / 2.0)
		)


## The wall strips flash white with the snare.
func _process(_delta: float) -> void:
	var snare: float = Music.level(&"snare")
	for i: int in _neon.size():
		var color: Color = _neon[i].albedo_color
		_neon[i].emission = color.lerp(Color.WHITE, snare * 0.8)
		_neon[i].emission_energy_multiplier = NEON_GLOW + snare * 7.0


## The warm light that has always been on the booth, and one like it on
## each instrument and on the mixer's place, so the stand reads from across
## the hall: hung from over the stand, as high above it as they always were.
func _build_gear_lights() -> void:
	var hung: float = STAND_HEIGHT + 5.3
	for at: Vector3 in (
		[
			MIXER_AT,
			BOOTH_POSITION,
			KEYBOARD_POSITION,
			DRUM_MACHINE_POSITION,
			LEAD_KEYBOARD_POSITION,
			BASS_KEYBOARD_POSITION
		]
		as Array[Vector3]
	):
		var light: SpotLight3D = SpotLight3D.new()
		light.light_color = Color(1.0, 0.82, 0.62)
		light.light_energy = 6.5 if at == MIXER_AT else 5.0
		light.spot_range = 12.0
		light.spot_angle = 38.0 if at == MIXER_AT else 30.0
		light.position = Vector3(at.x, hung, at.z + 2.2)
		light.rotation.x = deg_to_rad(-68.0)
		add_child(light)


## The guests: most of them dancing on the dance floor in front of the
## stand, some more wherever there is room in the hall, never on the stand
## or the ramps or on the runway; and a few standing about in the lobby in
## small groups (`GuestFloor`).
func _invite_guests() -> void:
	crowd = Crowd.new()
	crowd.plan.floor_area = DANCE_FLOOR
	crowd.plan.hall = Rect2(-HALF_WIDTH, HALL_BACK, HALF_WIDTH * 2.0, HALL_END - HALL_BACK)
	crowd.plan.lobby = Rect2(
		-LOBBY_HALF_WIDTH, LOBBY_START, LOBBY_HALF_WIDTH * 2.0, LOBBY_END - LOBBY_START
	)
	crowd.plan.lobby_share = LOBBY_SHARE
	crowd.plan.lobby_most = LOBBY_MOST
	crowd.plan.keep_out = raised()
	# The walls, as the floor just outside them; and the speakers.
	var out: float = 1.0
	var hall_long: float = HALL_END - HALL_BACK
	for side: float in [-1.0, 1.0]:
		var at: float = HALF_WIDTH if side > 0.0 else -HALF_WIDTH - out
		crowd.plan.keep_out.append(Rect2(at, HALL_BACK, out, hall_long))
		var lobby_at: float = LOBBY_HALF_WIDTH if side > 0.0 else -LOBBY_HALF_WIDTH - out
		crowd.plan.keep_out.append(Rect2(lobby_at, LOBBY_START, out, LOBBY_END - LOBBY_START))
		var cabinet: Vector2 = (
			Vector2(Speaker.CABINET.x, Speaker.CABINET.z) * SPEAKER_SIZE + Vector2(0.4, 0.4)
		)
		crowd.plan.keep_out.append(
			Rect2(Vector2(side * SPEAKER_POSITION.x, SPEAKER_POSITION.z) - cabinet * 0.5, cabinet)
		)
	crowd.plan.keep_out.append(Rect2(-HALF_WIDTH, HALL_BACK - out, HALF_WIDTH * 2.0, out))
	crowd.plan.keep_out.append(
		Rect2(-HALF_WIDTH, HALL_END, HALF_WIDTH * 2.0, LOBBY_START - HALL_END)
	)
	crowd.plan.keep_out.append(Rect2(-LOBBY_HALF_WIDTH, LOBBY_END, LOBBY_HALF_WIDTH * 2.0, out))
	# The floor in front of the studio's window, so that it looks out over the
	# lobby at the party, not into a group's backs.
	crowd.plan.keep_out.append(STUDIO_VIEW)
	crowd.plan.keep_off = GUESTS_KEEP_OFF
	crowd.plan.aisles = aisles()
	crowd.plan.aisle_width = AISLE_WIDTH
	crowd.plan.keep_clear = [Vector3(SPAWN_POSITION.x, SPAWN_CLEAR, SPAWN_POSITION.z)]
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = ramp_end(side, false)
		crowd.plan.keep_clear.append(Vector3(foot.x + side * 0.6, RAMP_FOOT_CLEAR, foot.z))
	crowd.stage = MIXER_AT + Vector3(0.0, 1.4, 0.0)
	crowd.plan.ground = PartyRoom.ground
	add_child(crowd)


## The glass between the lobby and the hall: barely there, a little cool.
func _glass() -> StandardMaterial3D:
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 1.0, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.2
	glass.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return glass


func _place(node: Node3D, at: Vector3) -> void:
	node.position = at
	# The shell of the room is what the camera stays in front of.
	var solid: StaticBody3D = node as StaticBody3D
	if solid != null:
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	add_child(node)
