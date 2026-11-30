@tool
class_name StudioRoomPiece
extends LevelPiece
## The room a studio stands in (iteration 18, package B): its floor of
## boards, its walls and ceiling and beams, its front in the hall's wall with
## two windows onto the party and the doorway in the middle, its hung lamps
## and its own air (no party fog, the world's weight kept through the
## lift-off). One a studio; its place is the studio's door, which is the
## studio's origin (the middle of the doorway on the hall's inner face, the
## room along +Z). For now it is today's room, as `Studio`'s measures say;
## package D gives it a size and a look of its own.
##
## In Godot's editor it is drawn without its ceiling, a ghost of the hall's
## wall along its front where the party is, and a click on its floor selects
## nothing (its walls select it).

const KIND: StringName = &"studio_room"
## The hung lamps, in the room's space: where, how bright, how wide, and
## whether it casts shadows (over the sofa, and two washing each side wall,
## where the library is).
const HUNG: Array[Array] = [
	[Vector3(0.0, Studio.HEIGHT, 5.5), 1.8, 58.0, true],
	[Vector3(-3.9, Studio.HEIGHT, 2.4), 3.0, 55.0, false],
	[Vector3(-3.9, Studio.HEIGHT, 6.2), 3.0, 55.0, false],
	[Vector3(3.9, Studio.HEIGHT, 2.4), 3.0, 55.0, false],
	[Vector3(3.9, Studio.HEIGHT, 6.2), 3.0, 55.0, false],
]
## How far the hall's wall's ghost reaches either side of the room's front.
const HALL_GHOST: float = 6.0

## The ceiling, for a dev view from above to take away, and the room's own
## weight (built in the game only).
var roof: StaticBody3D = null
var weight: Area3D = null
## In the editor, a ghost of the hall's wall either side of its front (not
## when a club's studio piece draws the studio in the hall itself).
var hall_ghost: bool = true


func belongs() -> int:
	return STUDIO


func _tell(facts: LevelFacts) -> void:
	if facts.studio == null:
		return
	facts.studio.rooms += 1
	if facts.studio.rooms == 1:
		facts.studio.room = transform


func _check(_facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not position.is_zero_approx() or not is_zero_approx(Level.turn_of(basis)):
		found.append(
			"the room stays where the studio's door is (0, 0, 0, not turned): it is built there"
		)
	return found


func _build() -> void:
	_shell(not _in_editor())
	_front()
	_lights()
	if not _in_editor():
		_air()


func _sketch() -> void:
	_build()
	if not hall_ghost:
		return
	# Where the party is: the hall's wall either side of the room's front.
	var wall: float = PartyRoom.WALL
	var reach: float = Studio.FRONT_WALL.end.x + HALL_GHOST / 2.0
	for side: float in [-1.0, 1.0]:
		ghost_box(
			Vector3(HALL_GHOST, Studio.FRONT_WALL.size.y, wall),
			Vector3(side * reach, Studio.FRONT_WALL.size.y / 2.0, wall / 2.0),
			Color(0.6, 0.4, 1.0, 0.18)
		)
	ghost_words("THE PARTY", Vector3(0.0, 1.2, -2.5), Color(0.8, 0.6, 1.0))


func _shell(with_roof: bool) -> void:
	var outer: float = Studio.HALF_WIDTH + Studio.SHELL
	var wide: float = outer * 2.0
	var shell: float = Studio.SHELL
	var deep: float = Studio.DEPTH
	var height: float = Studio.HEIGHT
	# The floor runs on under the doorway a little way into the party, so
	# that nothing feels a seam there; it is drawn only from the wall on.
	var under: StaticBody3D = StaticBody3D.new()
	under.set_meta(UNCLICKABLE, true)
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(wide, shell, deep + shell * 2.0 + 0.2)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	floor_collider.position = Vector3(
		0.0, -shell / 2.0, Studio.HALL_FACE - 0.2 + floor_shape.size.z / 2.0
	)
	under.add_child(floor_collider)
	var boards: MeshInstance3D = Shapes.box(
		Vector3(wide, shell, deep + shell * 2.0), StudioLook.floor_boards()
	)
	boards.position = Vector3(0.0, -shell / 2.0, Studio.HALL_FACE + (deep + shell * 2.0) / 2.0)
	under.add_child(boards)
	add_part(under)
	if with_roof:
		roof = Shapes.solid_box(Vector3(wide, shell, deep + shell), StudioLook.ceiling())
		add_part(roof, Vector3(0.0, height + shell / 2.0, Studio.FRONT + (deep + shell) / 2.0))
	var back: StaticBody3D = Shapes.solid_box(Vector3(wide, height, shell), StudioLook.plaster())
	add_part(back, Vector3(0.0, height / 2.0, Studio.BACK + shell / 2.0))
	for side: float in [-1.0, 1.0]:
		var wall: StaticBody3D = Shapes.solid_box(
			Vector3(shell, height, deep), StudioLook.plaster()
		)
		add_part(
			wall,
			Vector3(
				side * (Studio.HALF_WIDTH + shell / 2.0), height / 2.0, Studio.FRONT + deep / 2.0
			)
		)
	# A skirting board of dark wood all round, and a beam over the window.
	var skirting: Material = StudioLook.dark_wood()
	for side: float in [-1.0, 1.0]:
		add_part(
			Shapes.box(Vector3(0.03, 0.12, deep), skirting),
			Vector3(side * (Studio.HALF_WIDTH - 0.015), 0.06, Studio.FRONT + deep / 2.0)
		)
	add_part(
		Shapes.box(Vector3(Studio.HALF_WIDTH * 2.0, 0.12, 0.03), skirting),
		Vector3(0.0, 0.06, Studio.BACK - 0.015)
	)
	# (Up with the ceiling: in the editor, which looks in from above, not.)
	for beam: int in ceili((deep - 1.6) / 2.2) if with_roof else 0:
		var z: float = Studio.FRONT + 1.6 + beam * 2.2
		add_part(
			Shapes.box(Vector3(Studio.HALF_WIDTH * 2.0, 0.16, 0.22), StudioLook.dark_wood()),
			Vector3(0.0, height - 0.08, z)
		)
	# Cloth panels on the back wall behind the sofa, to keep the room quiet.
	# The side walls are the library's.
	for row: int in 2:
		for column: int in 5:
			var at: Vector3 = Vector3(-2.4 + column * 1.2, 1.25 + row * 1.05, Studio.BACK - 0.04)
			add_part(Shapes.box(Vector3(1.0, 0.9, 0.08), StudioLook.cloth(column + row * 2)), at)


## The wall between the two rooms, where the studio is: the party's wall as
## the party sees it, with two windows and a doorway in it, and on this side
## a lining of wood round them. Glass and wall alike stop bodies and the
## camera.
func _front() -> void:
	var outer: float = Studio.HALF_WIDTH + Studio.SHELL
	var party_wall: Material = Shapes.paint(PartyRoom.WALL_COLOR, 0.0, 0.85)
	var top: float = Studio.FRONT_WALL.size.y
	var window_top: float = Studio.WINDOW_TOP
	var window_outer: float = Studio.WINDOW_OUTER
	var window_inner: float = Studio.WINDOW_INNER
	var door_half: float = Studio.DOOR_HALF
	var sill: float = Studio.SILL
	# The solid pieces, as rectangles on x and y: over the windows and the
	# door, at either end, under each window, and between window and door.
	var pieces: Array[Rect2] = [
		Rect2(-outer, window_top, outer * 2.0, top - window_top),
		Rect2(-outer, 0.0, outer - window_outer, window_top),
		Rect2(window_outer, 0.0, outer - window_outer, window_top),
		Rect2(-window_outer, 0.0, window_outer - window_inner, sill),
		Rect2(window_inner, 0.0, window_outer - window_inner, sill),
		Rect2(-window_inner, 0.0, window_inner - door_half, window_top),
		Rect2(door_half, 0.0, window_inner - door_half, window_top),
	]
	var thick: float = PartyRoom.WALL
	for piece: Rect2 in pieces:
		var wall: StaticBody3D = Shapes.solid_box(
			Vector3(piece.size.x, piece.size.y, thick), party_wall
		)
		add_part(wall, Vector3(piece.get_center().x, piece.get_center().y, Studio.WALL_MIDDLE))
	# The lining on the studio's side, a few centimetres proud of the wall.
	var lining: Material = StudioLook.wood()
	for piece: Rect2 in pieces:
		var height: float = minf(piece.end.y, Studio.HEIGHT) - piece.position.y
		if height <= 0.0:
			continue
		add_part(
			Shapes.box(Vector3(piece.size.x, height, 0.03), lining),
			Vector3(piece.get_center().x, piece.position.y + height / 2.0, Studio.FRONT + 0.015)
		)
	# The glass, in the middle of the wall, and its frames and sills.
	var frame: Material = StudioLook.dark_wood()
	for side: float in [-1.0, 1.0]:
		var middle: float = side * (window_inner + window_outer) / 2.0
		var wide: float = window_outer - window_inner
		var high: float = window_top - sill
		var pane: StaticBody3D = Shapes.solid_box(Vector3(wide, high, 0.03), StudioLook.glass())
		(pane.get_child(1) as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		add_part(pane, Vector3(middle, sill + high / 2.0, Studio.WALL_MIDDLE))
		add_part(
			Shapes.box(Vector3(wide + 0.1, 0.05, 0.26), frame),
			Vector3(middle, sill - 0.01, Studio.FRONT + 0.06)
		)
		for y: float in [sill, window_top]:
			add_part(
				Shapes.box(Vector3(wide, 0.07, 0.1), frame), Vector3(middle, y, Studio.FRONT + 0.03)
			)
		for x: float in [window_inner, window_outer]:
			add_part(
				Shapes.box(Vector3(0.07, high, 0.1), frame),
				Vector3(side * x, sill + high / 2.0, Studio.FRONT + 0.03)
			)
	# The doorway's frame, both sides.
	for face: float in [Studio.FRONT + 0.03, Studio.HALL_FACE - 0.03]:
		for x: float in [-door_half, door_half]:
			add_part(
				Shapes.box(Vector3(0.08, Studio.DOOR_TOP, 0.08), frame),
				Vector3(x, Studio.DOOR_TOP / 2.0, face)
			)
		add_part(
			Shapes.box(Vector3(door_half * 2.0 + 0.08, 0.08, 0.08), frame),
			Vector3(0.0, Studio.DOOR_TOP, face)
		)
	# A brass strip on the floor where one room becomes the other.
	var brass: StandardMaterial3D = Shapes.paint(Color(0.7, 0.52, 0.26), 0.0, 0.35)
	brass.metallic = 0.8
	add_part(
		Shapes.box(Vector3(door_half * 2.0, 0.008, 0.36), brass),
		Vector3(0.0, 0.004, Studio.WALL_MIDDLE)
	)


func _lights() -> void:
	# Warm lamps hanging from the beams.
	for lamp: Array in HUNG:
		var at: Vector3 = lamp[0]
		var cord: MeshInstance3D = Shapes.cylinder(0.008, 0.55, StudioLook.metal())
		add_part(cord, at - Vector3(0.0, 0.275, 0.0))
		var shade: MeshInstance3D = Shapes.cylinder(0.2, 0.22, StudioLook.dark_wood())
		(shade.mesh as CylinderMesh).top_radius = 0.07
		add_part(shade, at - Vector3(0.0, 0.63, 0.0))
		var bulb: MeshInstance3D = Shapes.sphere(0.06, StudioLook.bulb())
		add_part(bulb, at - Vector3(0.0, 0.74, 0.0))
		var light: SpotLight3D = SpotLight3D.new()
		light.light_color = StudioLook.LAMP
		light.light_energy = lamp[1]
		light.spot_angle = lamp[2]
		light.spot_range = 5.0
		light.spot_attenuation = 0.8
		light.shadow_enabled = lamp[3]
		# Straight down, or (those by the library) down and across at a wall.
		var aim: Vector3 = Vector3.DOWN
		if absf(at.x) > 1.0:
			aim = Vector3(signf(at.x), -0.6, 0.0)
		add_part(light, at - Vector3(0.0, 0.72, 0.0))
		light.basis = Basis.looking_at(
			aim.normalized(), Vector3.BACK if aim == Vector3.DOWN else Vector3.UP
		)
	# A soft warm light over the middle of the room, far enough from the
	# glass not to reach the party.
	var fill: OmniLight3D = OmniLight3D.new()
	fill.light_color = StudioLook.LAMP
	fill.light_energy = 0.7
	fill.omni_range = 5.2
	fill.omni_attenuation = 1.6
	add_part(fill, Vector3(0.0, Studio.HEIGHT - 0.6, Studio.BACK - 2.2))
	# A strip of warm light along the top of the back wall.
	add_part(
		Shapes.box(Vector3(Studio.HALF_WIDTH * 2.0 - 0.4, 0.05, 0.05), StudioLook.cove()),
		Vector3(0.0, Studio.HEIGHT - 0.3, Studio.BACK - 0.06)
	)


## The room's own air: no party fog in here, and the world's weight kept
## through the party's low-gravity moment.
func _air() -> void:
	var clear: FogVolume = FogVolume.new()
	clear.size = Vector3(Studio.HALF_WIDTH * 2.0, Studio.HEIGHT, Studio.DEPTH)
	var none: FogMaterial = FogMaterial.new()
	none.density = -1.0
	clear.material = none
	add_part(clear, Vector3(0.0, Studio.HEIGHT / 2.0, Studio.FRONT + Studio.DEPTH / 2.0))
	weight = Area3D.new()
	weight.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	weight.gravity_direction = Vector3.DOWN
	weight.collision_layer = 0
	weight.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	weight.monitorable = false
	var shape: BoxShape3D = BoxShape3D.new()
	# From the party's side of the doorway on, so that nobody stands in it
	# without weight.
	var from: float = Studio.HALL_FACE
	shape.size = Vector3(Studio.HALF_WIDTH * 2.0, Studio.HEIGHT, Studio.BACK - from)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, Studio.HEIGHT / 2.0, (from + Studio.BACK) / 2.0)
	weight.add_child(collider)
	add_part(weight)
