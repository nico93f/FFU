class_name PartyRoom
extends Node3D
## The party room: a box with a dance floor, a crowd, speakers and lights.
## At its -Z end is the DJ stand, a raised platform the width of most of the
## room that all the gear stands on, looking out over the crowd towards +Z.
## Two ramps lead up to it from the dance floor, one each side of the middle.
## The player comes in at the +Z end.
##
## Everything here is measured in metres from the middle of the floor. The
## floor is at y 0 everywhere but on the stand and the ramps: `ground(x, z)`
## says how high it is anywhere, for whatever has to know (the guests walking
## home, the air in the low-gravity moment, where things may be laid out).

const HALF_WIDTH: float = 14.0
const HALF_DEPTH: float = 13.0
const HEIGHT: float = 7.0
const WALL: float = 0.4
## How far down the floor is solid, its top at 0. Much deeper than a wall is
## thick: a light thing that lands fast and spinning (a cone dropped from four
## metres) can sink a third of a metre into it in one physics step, and the
## physics engine pushes it out of the nearer side. Of a floor as thin as a
## wall that was the bottom, and it fell out of the world.
const GROUND_DEPTH: float = 3.0

## The DJ stand: against the -Z wall, `STAND_HALF_WIDTH` either side of the
## middle and `STAND_DEPTH` deep, its top `STAND_HEIGHT` over the floor.
const STAND_HEIGHT: float = 1.3
const STAND_HALF_WIDTH: float = 11.0
const STAND_DEPTH: float = 7.5
## The z of its front edge, which the crowd faces.
const STAND_FRONT: float = STAND_DEPTH - HALF_DEPTH
## The two ramps: from the stand's front edge straight down to the dance
## floor, their middles `RAMP_X` either side of the room's middle, each
## `RAMP_WIDTH` wide and `RAMP_LENGTH` long (a slope of 16 degrees).
const RAMP_X: float = 7.4
const RAMP_WIDTH: float = 2.4
const RAMP_LENGTH: float = 4.6
## The rail along the stand's open edges and up both sides of each ramp:
## this high over what it stands on. Low enough to jump over.
const RAIL_HEIGHT: float = 0.75
const RAIL_POSTS_APART: float = 1.5

const DANCE_FLOOR_CENTER: Vector3 = Vector3(0.0, 0.0, 1.6)
## The dance floor is the one it always was, its tiles this much bigger.
const DANCE_FLOOR_SCALE: float = 1.35
## Where the player comes in, facing the stand.
const SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 10.5)
## The studio (`Studio`) is behind the +Z wall, the player's back as they
## come in: this part of that wall (x, and y up from the floor) is the
## studio's front, built by the studio with its windows and its door. The
## door is in the middle, in the guests' way in from the door
## (`aisles()`), which they leave free.
const STUDIO_FRONT: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)
## The gear, all on the stand: the booth in the middle of the front row, the
## keys keyboard and the drum machine either side of it, every player facing
## the crowd. Behind them, at the outer places of the second row (package F
## of iteration 4 kept four), the bass keyboard behind the drum machine and
## the lead keyboard behind the keys, each reached from the top of the ramp
## on its side: a keyboard for each synth part (iteration 5, package E).
const BOOTH_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, -7.8)
const KEYBOARD_POSITION: Vector3 = Vector3(-3.8, STAND_HEIGHT, -8.0)
const KEYBOARD_TURN: float = PI
const BASS_KEYBOARD_POSITION: Vector3 = Vector3(5.8, STAND_HEIGHT, -10.6)
const LEAD_KEYBOARD_POSITION: Vector3 = Vector3(-5.8, STAND_HEIGHT, -10.6)
const DRUM_MACHINE_POSITION: Vector3 = Vector3(3.8, STAND_HEIGHT, -8.0)
const DRUM_MACHINE_TURN: float = PI
## The laptop, the effects desk: at the front of the section beyond the top
## of the right-hand ramp, behind the rail, turned to look across the whole
## room at the middle of the dance floor (atan2 of the way there). The
## other section is kept for the cartridge rack.
const LAPTOP_POSITION: Vector3 = Vector3(9.3, STAND_HEIGHT, -6.8)
const LAPTOP_TURN: float = 2.305
## The rack, where the song is built from cartridges (iteration 5, package
## F): against the back wall behind the left-hand ramp's section, facing the
## room, its left end at that section's outer rail and its back just in
## front of the equalizer wall. Its player stands in front of it, the way
## up the left-hand ramp to the lead keyboard clear beside it.
const RACK_POSITION: Vector3 = Vector3(-8.9, STAND_HEIGHT, -12.47)
const RACK_TURN: float = 0.0
## Where the speaker stacks stand: on the floor beside the stand, either side,
## and how much bigger than they were made they are.
const SPEAKER_POSITION: Vector3 = Vector3(12.5, 0.0, -4.6)
const SPEAKER_SIZE: float = 1.35

const WALL_COLOR: Color = Color(0.1, 0.08, 0.16)
const STAND_COLOR: Color = Color(0.13, 0.11, 0.2)
const RAIL_COLOR: Color = Color(0.32, 0.32, 0.38)
const NEON: Array[Color] = [Color(1.0, 0.2, 0.7), Color(0.15, 0.85, 1.0)]
const NEON_GLOW: float = 2.2
## How thick the strips round the stand are (the walls' are 5 cm).
const STAND_STRIP: float = 0.09

## The guests stand this far from the stand, the ramps and the walls at the
## least, and leave this much either side of the ways from the door to the
## ramps.
const GUESTS_KEEP_OFF: float = 1.0
const AISLE_WIDTH: float = 1.1

## The guests.
var crowd: Crowd
## The ceiling, for a dev view from above to take away.
var ceiling: Node3D

var _neon: Array[StandardMaterial3D] = []


func _init() -> void:
	add_child(Atmosphere.new())
	add_child(PostFx.new())
	add_child(DeckFx.new())
	_build_shell()
	_build_stand()
	_build_neon()

	var floor_tiles: DanceFloor = DanceFloor.new()
	floor_tiles.position = DANCE_FLOOR_CENTER
	floor_tiles.scale = Vector3(DANCE_FLOOR_SCALE, 1.0, DANCE_FLOOR_SCALE)
	add_child(floor_tiles)

	var lights: StageLights = StageLights.new(7.0, 4.5, 3.6)
	lights.position = DANCE_FLOOR_CENTER + Vector3(0.0, HEIGHT, 0.0)
	add_child(lights)

	# The strips run from over the front of the stand to near the door, so a
	# note of the lead travels from the DJ down the whole room.
	var strips: int = 12
	var bars: LightBars = LightBars.new(strips, 16.0)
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
	equalizer.position = Vector3(0.0, STAND_HEIGHT, -HALF_DEPTH + 0.15)
	add_child(equalizer)

	_build_booth_light()
	_invite_guests()


func _enter_tree() -> void:
	# Where everything turns and what nothing leaves while the world is
	# weightless, and how high the floor is under what floats.
	Liftoff.center = DANCE_FLOOR_CENTER
	Liftoff.room = AABB(
		Vector3(-HALF_WIDTH, 0.0, -HALF_DEPTH), Vector3(HALF_WIDTH * 2.0, HEIGHT, HALF_DEPTH * 2.0)
	)
	Liftoff.ground = PartyRoom.ground


func _exit_tree() -> void:
	Liftoff.ground = Callable()


## How high the floor is at (x, z): the top of the stand, somewhere up a
## ramp, or the dance floor's 0.
static func ground(x: float, z: float) -> float:
	if z <= STAND_FRONT:
		return STAND_HEIGHT if absf(x) <= STAND_HALF_WIDTH else 0.0
	var down: float = z - STAND_FRONT
	if down < RAMP_LENGTH and absf(absf(x) - RAMP_X) <= RAMP_WIDTH * 0.5:
		return STAND_HEIGHT * (1.0 - down / RAMP_LENGTH)
	return 0.0


## The floor of the stand and of each ramp, on x and z: what is not dance
## floor.
static func raised() -> Array[Rect2]:
	var areas: Array[Rect2] = [
		Rect2(-STAND_HALF_WIDTH, -HALF_DEPTH, STAND_HALF_WIDTH * 2.0, STAND_DEPTH)
	]
	for side: float in [-1.0, 1.0]:
		areas.append(Rect2(side * RAMP_X - RAMP_WIDTH * 0.5, STAND_FRONT, RAMP_WIDTH, RAMP_LENGTH))
	return areas


## Where a ramp meets the floor (`top` false) or the stand (`top` true), in
## the middle of it: `side` -1 is the one at -X.
static func ramp_end(side: float, top: bool) -> Vector3:
	if top:
		return Vector3(side * RAMP_X, STAND_HEIGHT, STAND_FRONT)
	return Vector3(side * RAMP_X, 0.0, STAND_FRONT + RAMP_LENGTH)


## The ways from the door to the foot of each ramp that the guests leave
## free, as lines of points on the floor (x and z): straight on from the
## door for a few steps, then at 45 degrees to the ramp, so that holding
## forward and then forward and sideways walks one.
static func aisles() -> Array[PackedVector2Array]:
	var ways: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = ramp_end(side, false)
		var fork: Vector2 = Vector2(SPAWN_POSITION.x, foot.z + RAMP_X)
		(
			ways
			. append(
				PackedVector2Array(
					[
						Vector2(SPAWN_POSITION.x, HALF_DEPTH),
						fork,
						Vector2(foot.x, foot.z),
						Vector2(foot.x, foot.z - 1.0),
					]
				)
			)
		)
	return ways


func _build_shell() -> void:
	var wall: StandardMaterial3D = Shapes.paint(WALL_COLOR, 0.0, 0.85)
	var ground_paint: StandardMaterial3D = Shapes.paint(Color(0.05, 0.05, 0.08), 0.0, 0.35)
	var width: float = HALF_WIDTH * 2.0
	var depth: float = HALF_DEPTH * 2.0
	_place(
		Shapes.solid_box(Vector3(width, GROUND_DEPTH, depth), ground_paint),
		Vector3(0.0, -GROUND_DEPTH / 2.0, 0.0)
	)
	ceiling = Shapes.solid_box(Vector3(width, WALL, depth), wall)
	_place(ceiling, Vector3(0.0, HEIGHT + WALL / 2.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_place(
			Shapes.solid_box(Vector3(WALL, HEIGHT, depth), wall),
			Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, 0.0)
		)
	_place(
		Shapes.solid_box(Vector3(width, HEIGHT, WALL), wall),
		Vector3(0.0, HEIGHT / 2.0, -(HALF_DEPTH + WALL / 2.0))
	)
	# The +Z wall, round the studio's front.
	var front: Rect2 = STUDIO_FRONT
	var z: float = HALF_DEPTH + WALL / 2.0
	for piece: Rect2 in [
		Rect2(-HALF_WIDTH, 0.0, front.position.x + HALF_WIDTH, HEIGHT),
		Rect2(front.end.x, 0.0, HALF_WIDTH - front.end.x, HEIGHT),
		Rect2(front.position.x, front.end.y, front.size.x, HEIGHT - front.end.y),
	]:
		var size: Vector3 = Vector3(piece.size.x, piece.size.y, WALL)
		_place(Shapes.solid_box(size, wall), Vector3(piece.get_center().x, piece.get_center().y, z))


## The stand, its ramps and its rail. The stand and each ramp are solid all
## the way down to the floor, so nothing can get under or into them, and the
## camera stays out of them as it does out of the walls.
func _build_stand() -> void:
	var paint: StandardMaterial3D = Shapes.paint(STAND_COLOR, 0.0, 0.55)
	var size: Vector3 = Vector3(STAND_HALF_WIDTH * 2.0, STAND_HEIGHT, STAND_DEPTH)
	_place(
		Shapes.solid_box(size, paint),
		Vector3(0.0, STAND_HEIGHT / 2.0, -HALF_DEPTH + STAND_DEPTH / 2.0)
	)
	for side: float in [-1.0, 1.0]:
		_place(_ramp(paint), Vector3(side * RAMP_X, 0.0, STAND_FRONT))

	var rail: Rail = Rail.new(RAIL_HEIGHT, RAIL_POSTS_APART, Shapes.paint(RAIL_COLOR, 0.0, 0.35))
	var top: float = STAND_HEIGHT
	var inner: float = RAMP_X - RAMP_WIDTH * 0.5
	var outer: float = RAMP_X + RAMP_WIDTH * 0.5
	var foot: float = STAND_FRONT + RAMP_LENGTH
	# Along the front, between the ramps and outside them.
	rail.run(Vector3(-inner, top, STAND_FRONT), Vector3(inner, top, STAND_FRONT))
	for side: float in [-1.0, 1.0]:
		rail.run(
			Vector3(side * outer, top, STAND_FRONT),
			Vector3(side * STAND_HALF_WIDTH, top, STAND_FRONT)
		)
		# Down the stand's side to the back wall.
		rail.run(
			Vector3(side * STAND_HALF_WIDTH, top, STAND_FRONT),
			Vector3(side * STAND_HALF_WIDTH, top, -HALF_DEPTH)
		)
		# Down both sides of the ramp.
		for x: float in [inner, outer]:
			rail.run(Vector3(side * x, top, STAND_FRONT), Vector3(side * x, 0.0, foot))
	rail.finish()
	add_child(rail)


## One ramp: a wedge from the stand's front edge (its origin, at floor level)
## down to the floor towards +Z. Its top runs on a little way over the
## stand, so that walking off it onto the stand crosses no seam.
func _ramp(paint: StandardMaterial3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var half: float = RAMP_WIDTH * 0.5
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

	var slope: MeshInstance3D = Shapes.wedge(Vector3(RAMP_WIDTH, STAND_HEIGHT, RAMP_LENGTH), paint)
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


## Thin glowing strips along the walls and round the stand, so the room has
## edges in the dark.
func _build_neon() -> void:
	for level: int in 2:
		var material: StandardMaterial3D = Shapes.paint(NEON[level], NEON_GLOW, 0.3)
		_neon.append(material)
		var y: float = 0.12 if level == 0 else HEIGHT - 0.12
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(0.05, 0.05, HALF_DEPTH * 2.0), material),
				Vector3(side * (HALF_WIDTH - 0.04), y, 0.0)
			)
			# The low one along the back wall runs over the stand; the one along
			# the front is not across the studio's doorway.
			var height: float = y + STAND_HEIGHT if level == 0 and side < 0.0 else y
			var gap: float = Studio.DOOR_HALF + 0.08 if level == 0 and side > 0.0 else 0.0
			for half: float in [-1.0, 1.0]:
				var length: float = HALF_WIDTH - gap
				_place(
					Shapes.box(Vector3(length, 0.05, 0.05), material),
					Vector3(half * (gap + length / 2.0), height, side * (HALF_DEPTH - 0.04))
				)
		# Round the stand's front and sides, a little thicker than the
		# walls' so its edge reads from the back of the room: along its top
		# edge, and along its foot.
		var thick: float = STAND_STRIP
		var at: float = STAND_HEIGHT - thick * 0.5 if level == 1 else 0.12
		_place(
			Shapes.box(Vector3(STAND_HALF_WIDTH * 2.0, thick, thick), material),
			Vector3(0.0, at, STAND_FRONT + thick * 0.5)
		)
		for side: float in [-1.0, 1.0]:
			_place(
				Shapes.box(Vector3(thick, thick, STAND_DEPTH), material),
				Vector3(
					side * (STAND_HALF_WIDTH + thick * 0.5), at, -HALF_DEPTH + STAND_DEPTH / 2.0
				)
			)


## The wall strips flash white with the snare.
func _process(_delta: float) -> void:
	var snare: float = Music.level(&"snare")
	for i: int in _neon.size():
		var color: Color = _neon[i].albedo_color
		_neon[i].emission = color.lerp(Color.WHITE, snare * 0.8)
		_neon[i].emission_energy_multiplier = NEON_GLOW + snare * 7.0


## The warm light that has always been on the booth, and one like it on
## each instrument, so the stand reads from across the room.
func _build_booth_light() -> void:
	for at: Vector3 in [BOOTH_POSITION, KEYBOARD_POSITION, DRUM_MACHINE_POSITION]:
		var light: SpotLight3D = SpotLight3D.new()
		light.light_color = Color(1.0, 0.82, 0.62)
		light.light_energy = 6.0 if at == BOOTH_POSITION else 5.0
		light.spot_range = 12.0
		light.spot_angle = 38.0 if at == BOOTH_POSITION else 30.0
		light.position = Vector3(at.x, HEIGHT - 0.4, at.z + 2.2)
		light.rotation.x = deg_to_rad(-68.0)
		add_child(light)


## The aliens: most of them on the dance floor in front of the stand, the
## rest wherever there is room, but never on the stand or the ramps or in
## the ways from the door to the ramps.
func _invite_guests() -> void:
	crowd = Crowd.new()
	var reach: float = DanceFloor.extent() * DANCE_FLOOR_SCALE / 2.0 - 0.4
	var center: Vector2 = Vector2(DANCE_FLOOR_CENTER.x, DANCE_FLOOR_CENTER.z)
	crowd.plan.floor_area = Rect2(center - Vector2(reach, reach), Vector2(reach, reach) * 2.0)
	crowd.plan.hall = Rect2(-HALF_WIDTH, -HALF_DEPTH, HALF_WIDTH * 2.0, HALF_DEPTH * 2.0)
	crowd.plan.keep_out = raised()
	for side: float in [-1.0, 1.0]:
		# The walls, as the floor just outside them.
		crowd.plan.keep_out.append(
			Rect2(side * HALF_WIDTH - 0.5, -HALF_DEPTH, 1.0, HALF_DEPTH * 2.0)
		)
		crowd.plan.keep_out.append(
			Rect2(-HALF_WIDTH, side * HALF_DEPTH - 0.5, HALF_WIDTH * 2.0, 1.0)
		)
	crowd.plan.keep_off = GUESTS_KEEP_OFF
	crowd.plan.aisles = aisles()
	crowd.plan.aisle_width = AISLE_WIDTH
	crowd.plan.keep_clear = [Vector3(SPAWN_POSITION.x, 2.0, SPAWN_POSITION.z)]
	crowd.stage = BOOTH_POSITION + Vector3(0.0, 1.4, 0.0)
	crowd.plan.ground = PartyRoom.ground
	add_child(crowd)


func _place(node: Node3D, at: Vector3) -> void:
	node.position = at
	# The shell of the room is what the camera stays in front of.
	var solid: StaticBody3D = node as StaticBody3D
	if solid != null:
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	add_child(node)
