@tool
class_name StudioRoomPiece
extends LevelPiece
## The room a studio stands in (iteration 18, package B; its size and look
## since package D): its floor, its walls and ceiling, its front in the
## hall's wall with the doorway (and the windows on it: `window` pieces), its
## hung lamps and its own air (no party fog, the world's weight kept through
## the lift-off). One a studio.
##
## Its `size` is the room inside its walls (across, high, deep: 3 to 20 m
## across and deep, 2.6 to 6 high). Its place is the middle of its front on
## the hall's inner face; the entrance's doorway is always at the studio's
## origin, so its x slides the room sideways round the door (the door can be
## anywhere along the front, a corner included) and nothing else of its place
## or turn counts. Its looks: `flooring` (boards, carpet, concrete, tiles) and
## `walls` (plaster, wood, brick, panels), each in its own colours or the one
## given; `beams` across the ceiling; `lamps` (auto: hung lamps spread by its
## size, a soft light over the middle and a warm strip along the back wall,
## today's five for today's room; none: only the `ceiling_lamp` and
## `floor_lamp` pieces light it). Today's room is what it starts as.
##
## It is built in the studio's own space (its parts are under a node that
## undoes its own place), from the studio's facts: the room's measures
## (`StudioBox`, clamped) and the holes in its walls (the doorway and every
## window built). Each part is filed under the side of the room it is of
## (`sides`), for the studio to hide from the camera where a wall stands
## between it and the gear it sits at.
##
## In Godot's editor it is drawn without its ceiling, a ghost of the hall's
## wall either side of its front where the party is, the door's leaf and
## its swing drawn faint, and a click on its floor selects nothing (its walls
## select it).

const KIND: StringName = &"studio_room"
## How far the hall's wall's ghost reaches either side of the room's front.
const HALL_GHOST: float = 6.0
## The door's leaf and its swing in the editor.
const DOOR_GHOST: Color = Color(1.0, 0.85, 0.55, 0.3)
## Cloth panels and the like stand on the walls; the skirting all round.
const SKIRTING: float = 0.12

## The room inside its walls: across, high, deep.
@export var size: Vector3 = StudioBox.TODAY
## The floor: boards, carpet, concrete or tiles, and its colour (none, the
## alpha at nothing: its own).
@export_enum("boards", "carpet", "concrete", "tiles") var flooring: String = "boards"
@export var floor_colour: Color = Color(0.0, 0.0, 0.0, 0.0)
## The walls: plaster, wood, brick or panels (wood to the dado, plaster
## over it), and their colour.
@export_enum("plaster", "wood", "brick", "panels") var walls: String = "plaster"
@export var wall_colour: Color = Color(0.0, 0.0, 0.0, 0.0)
## Beams across the ceiling.
@export var beams: bool = true
## The room's own lamps (auto), or none but the lamp pieces.
@export_enum("auto", "none") var lamps: String = "auto"

## The ceiling, for a dev view from above to take away, and the room's own
## weight (built in the game only).
var roof: StaticBody3D = null
var weight: Area3D = null
## In the editor, a ghost of the hall's wall either side of its front (not
## when a club's studio piece draws the studio in the hall itself).
var hall_ghost: bool = true
## What it is built of, by the side of the room each is of (`StudioBox`'s
## sides: the front, the left, the right, the back, the ceiling).
var sides: Array[Array] = [[], [], [], [], []]

## Where its parts go: the studio's own space.
var _here: Node3D = null


func belongs() -> int:
	return STUDIO


## The holes in its walls are the window pieces'.
func built_by_others() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	if facts.studio == null:
		return
	facts.studio.rooms += 1
	if facts.studio.rooms == 1:
		facts.studio.box = StudioBox.of(size, position.x)
		facts.studio.room = Transform3D(Basis.IDENTITY, Vector3(facts.studio.box.middle, 0.0, 0.0))


func _check(_facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var box: StudioBox = StudioBox.of(size, position.x)
	if (
		not is_zero_approx(position.y)
		or not is_zero_approx(position.z)
		or not is_zero_approx(Level.turn_of(basis.orthonormalized()))
	):
		found.append(
			(
				"the room's front stays on the hall's wall, the door in it: only its x slides it"
				+ " along the front (it is built at %.2f, 0, 0, not turned)" % box.middle
			)
		)
	if not is_equal_approx(box.middle, position.x):
		found.append(
			(
				(
					"the door is always in the room's front: the room goes no further than %.2f m"
					% box.slide_most()
				)
				+ " either way from it (it is built at x %.2f)" % box.middle
			)
		)
	if not Vector3(box.across, box.high, box.deep).is_equal_approx(size):
		found.append(
			(
				"a room is 3 to 20 m across, 2.6 to 6 high and 3 to 20 deep:"
				+ " it is built %.1f by %.1f by %.1f" % [box.across, box.high, box.deep]
			)
		)
	return found


## The editor's side: it slides along the front only, never turned (the
## scale tool's stretch is kept, and folded into its size on saving).
func _keep_put(_scene: LevelScene) -> void:
	var along: Vector3 = Vector3(position.x, 0.0, 0.0)
	if not along.is_equal_approx(position):
		position = along
	var upright: Basis = Basis.from_scale(scale)
	if not basis.is_equal_approx(upright):
		basis = upright


func _scaled(by: Vector3) -> void:
	size = size * by


func _build() -> void:
	sides = [[], [], [], [], []]
	_here = Node3D.new()
	_here.name = "InTheStudio"
	add_part(_here)
	_here.transform = transform.affine_inverse()
	var box: StudioBox = _box()
	var holes: Array[StudioBox.Hole] = _holes(box)
	_floor(box)
	_walls(box, holes)
	_door_frame()
	if beams:
		_beams(box)
	if not _in_editor():
		roof = Shapes.solid_box(
			Vector3(box.across + Studio.SHELL * 2.0, Studio.SHELL, box.deep + Studio.SHELL),
			StudioLook.ceiling()
		)
		_put(
			roof,
			Vector3(
				box.middle,
				box.high + Studio.SHELL / 2.0,
				Studio.FRONT + (box.deep + Studio.SHELL) / 2.0
			),
			StudioBox.CEILING
		)
	if lamps == "auto":
		_lights(box)
	if not _in_editor():
		_air(box)


func _sketch() -> void:
	_build()
	var box: StudioBox = _box()
	_door_ghost()
	if not hall_ghost:
		return
	# Where the party is: the hall's wall either side of the room's front.
	var wall: float = PartyRoom.WALL
	var front: Rect2 = box.front_wall()
	for end: float in [front.position.x - HALL_GHOST / 2.0, front.end.x + HALL_GHOST / 2.0]:
		var ghost: MeshInstance3D = ghost_box(
			Vector3(HALL_GHOST, front.size.y, wall),
			Vector3(end, front.size.y / 2.0, wall / 2.0),
			Color(0.6, 0.4, 1.0, 0.18)
		)
		_into_studio(ghost)
	_into_studio(ghost_words("THE PARTY", Vector3(box.middle, 1.2, -2.5), Color(0.8, 0.6, 1.0)))


## The room as the studio's facts have it (measures kept to what a room may
## be), or as its own fields say (a piece on its own).
func _box() -> StudioBox:
	if facts != null and facts.studio != null and facts.studio.rooms > 0:
		return facts.studio.box
	return StudioBox.of(size, position.x)


## The holes in its walls: the doorway, and every window the facts build.
func _holes(box: StudioBox) -> Array[StudioBox.Hole]:
	if facts != null and facts.studio != null and facts.studio.rooms > 0:
		return facts.studio.holes
	return [box.doorway()] as Array[StudioBox.Hole]


## Add a part in the studio's own space, filed under a side of the room (-1:
## none); what is solid is what the follow camera stays in front of.
func _put(part: Node3D, at: Vector3, side: int = -1) -> Node3D:
	part.position = at
	var solid: StaticBody3D = part as StaticBody3D
	if solid != null:
		solid.collision_layer |= CameraRig.BLOCKS_VIEW
	_here.add_child(part)
	if side >= 0:
		_file(part, side)
	return part


func _file(part: Node, side: int) -> void:
	if part is GeometryInstance3D:
		sides[side].append(part)
	for found: Node in part.find_children("*", "GeometryInstance3D", true, false):
		sides[side].append(found)


## A part drawn for the editor (by `ghost_box`, `ghost_words`) moved into the
## studio's own space.
func _into_studio(part: Node3D) -> void:
	part.reparent(_here, false)


func _floor(box: StudioBox) -> void:
	var shell: float = Studio.SHELL
	var wide: float = box.across + shell * 2.0
	# The floor runs on under the doorway a little way into the party, so
	# that nothing feels a seam there; it is drawn only from the wall on.
	var under: StaticBody3D = StaticBody3D.new()
	under.set_meta(UNCLICKABLE, true)
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(wide, shell, box.deep + shell * 2.0 + 0.2)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	floor_collider.position = Vector3(
		box.middle, -shell / 2.0, Studio.HALL_FACE - 0.2 + floor_shape.size.z / 2.0
	)
	under.add_child(floor_collider)
	var boards: MeshInstance3D = Shapes.box(
		Vector3(wide, shell, box.deep + shell * 2.0), StudioLook.floor_of(flooring, floor_colour)
	)
	boards.position = Vector3(
		box.middle, -shell / 2.0, Studio.HALL_FACE + (box.deep + shell * 2.0) / 2.0
	)
	under.add_child(boards)
	_put(under, Vector3.ZERO)


## The four walls with their holes, the front's lining, the skirting.
func _walls(box: StudioBox, holes: Array[StudioBox.Hole]) -> void:
	var shell: float = Studio.SHELL
	var look: Material = StudioLook.walls_of(walls, wall_colour)
	var left: float = box.left() - shell
	var right: float = box.right() + shell
	var wall_rects: Dictionary[int, Rect2] = {
		StudioBox.FRONT: box.front_wall(),
		StudioBox.BACK: Rect2(left, 0.0, right - left, box.high),
		StudioBox.LEFT: Rect2(Studio.FRONT, 0.0, box.deep, box.high),
		StudioBox.RIGHT: Rect2(Studio.FRONT, 0.0, box.deep, box.high),
	}
	var party_wall: Material = Shapes.paint(PartyRoom.WALL_COLOR, 0.0, 0.85)
	# The front's lining: today's wood with plaster walls, else the walls'.
	var lining: Material = StudioLook.wood() if walls == "plaster" else look
	for side: int in StudioBox.WALLS:
		var cut: Array[Rect2] = []
		var low: Array[Rect2] = []
		for hole: StudioBox.Hole in holes:
			if hole.side == side:
				cut.append(hole.rect())
				if hole.sill < SKIRTING:
					low.append(hole.rect())
		var thick: float = box.thick(side)
		for rect: Rect2 in StudioShell.solid_rects(wall_rects[side], cut):
			var at: Vector2 = rect.get_center()
			var block: StaticBody3D = Shapes.solid_box(
				_across(side, rect.size.x, rect.size.y, thick),
				party_wall if side == StudioBox.FRONT else look
			)
			_put(block, _on(side, at.x, at.y, box.plane(side)), side)
			if side != StudioBox.FRONT:
				continue
			# The lining on the studio's side, a few centimetres proud of the wall.
			var high: float = minf(rect.end.y, box.high) - rect.position.y
			if high > 0.0:
				_put(
					Shapes.box(Vector3(rect.size.x, high, StudioBox.LINING), lining),
					Vector3(
						at.x, rect.position.y + high / 2.0, Studio.FRONT + StudioBox.LINING / 2.0
					),
					side
				)
		if side == StudioBox.FRONT:
			continue
		# A skirting board of dark wood, cut where a window comes down to it.
		var reach: Vector2 = box.span(side)
		var foot: Rect2 = Rect2(reach.x, 0.0, reach.y - reach.x, SKIRTING)
		for rect: Rect2 in StudioShell.solid_rects(foot, low):
			_put(
				Shapes.box(_across(side, rect.size.x, SKIRTING, 0.03), StudioLook.dark_wood()),
				_on(
					side,
					rect.get_center().x,
					SKIRTING / 2.0,
					box.face(side) - _inward(side) * 0.015
				),
				side
			)


## A box's size on a wall: `along` the wall, `high` up it, `thick` through.
static func _across(side: int, along: float, high: float, thick: float) -> Vector3:
	if side == StudioBox.FRONT or side == StudioBox.BACK:
		return Vector3(along, high, thick)
	return Vector3(thick, high, along)


## A point on a wall: `along` it, `high` up it, at `through` across it (x
## for the left and right, z for the front and back).
static func _on(side: int, along: float, high: float, through: float) -> Vector3:
	if side == StudioBox.FRONT or side == StudioBox.BACK:
		return Vector3(along, high, through)
	return Vector3(through, high, along)


## Which way into the room from a wall (along x or z), as a sign.
static func _inward(side: int) -> float:
	return -1.0 if side == StudioBox.RIGHT or side == StudioBox.BACK else 1.0


## The doorway's frame, both sides, and a brass strip on the floor where one
## room becomes the other.
func _door_frame() -> void:
	var frame: Material = StudioLook.dark_wood()
	var door_half: float = Studio.DOOR_HALF
	for face: float in [Studio.FRONT + 0.03, Studio.HALL_FACE - 0.03]:
		for x: float in [-door_half, door_half]:
			_put(
				Shapes.box(Vector3(0.08, Studio.DOOR_TOP, 0.08), frame),
				Vector3(x, Studio.DOOR_TOP / 2.0, face),
				StudioBox.FRONT
			)
		_put(
			Shapes.box(Vector3(door_half * 2.0 + 0.08, 0.08, 0.08), frame),
			Vector3(0.0, Studio.DOOR_TOP, face),
			StudioBox.FRONT
		)
	var brass: StandardMaterial3D = Shapes.paint(Color(0.7, 0.52, 0.26), 0.0, 0.35)
	brass.metallic = 0.8
	_put(
		Shapes.box(Vector3(door_half * 2.0, 0.008, 0.36), brass),
		Vector3(0.0, 0.004, Studio.WALL_MIDDLE)
	)


## Beams across under the ceiling. (Up with the ceiling: in the editor,
## which looks in from above, not.)
func _beams(box: StudioBox) -> void:
	if _in_editor():
		return
	for beam: int in ceili((box.deep - 1.6) / 2.2):
		var z: float = Studio.FRONT + 1.6 + beam * 2.2
		_put(
			Shapes.box(Vector3(box.across, 0.16, 0.22), StudioLook.dark_wood()),
			Vector3(box.middle, box.high - 0.08, z),
			StudioBox.CEILING
		)


## The room's own lamps: hung by its size, a soft warm light over the
## middle, and a strip of warm light along the top of the back wall.
func _lights(box: StudioBox) -> void:
	for lamp: Array in StudioShell.hung_lamps(box):
		var parts: Array[Node3D] = []
		StudioShell.hang_lamp(_here, lamp[0], box.high, lamp, parts)
		for part: Node3D in parts:
			_file(part, StudioBox.CEILING)
	var fill: OmniLight3D = OmniLight3D.new()
	fill.light_color = StudioLook.LAMP
	fill.light_energy = 0.7
	fill.omni_range = 5.2
	fill.omni_attenuation = 1.6
	_put(fill, StudioShell.fill_at(box))
	_put(
		Shapes.box(Vector3(box.across - 0.4, 0.05, 0.05), StudioLook.cove()),
		Vector3(box.middle, box.high - 0.3, box.back() - 0.06),
		StudioBox.BACK
	)


## The room's own air: no party fog in here, and the world's weight kept
## through the party's low-gravity moment, from the party's side of the
## doorway on, so that nobody stands in it without weight.
func _air(box: StudioBox) -> void:
	var clear: FogVolume = FogVolume.new()
	clear.size = Vector3(box.across, box.high, box.deep)
	var none: FogMaterial = FogMaterial.new()
	none.density = -1.0
	clear.material = none
	_put(clear, Vector3(box.middle, box.high / 2.0, Studio.FRONT + box.deep / 2.0))
	weight = Area3D.new()
	weight.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	weight.gravity_direction = Vector3.DOWN
	weight.collision_layer = 0
	weight.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	weight.monitorable = false
	var shape: BoxShape3D = BoxShape3D.new()
	var from: float = Studio.HALL_FACE
	shape.size = Vector3(box.across, box.high, box.back() - from)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(box.middle, box.high / 2.0, (from + box.back()) / 2.0)
	weight.add_child(collider)
	_put(weight, Vector3.ZERO)


## In the editor: the door's leaf shut in its doorway, and the quarter of a
## circle it sweeps into the room, faint, with its name.
func _door_ghost() -> void:
	var hinge: Vector3 = Vector3(-Studio.DOOR_HALF + 0.02, 0.0, Studio.WALL_MIDDLE)
	var leaf: MeshInstance3D = ghost_box(
		Vector3(StudioDoor.WIDTH, StudioDoor.HEIGHT, StudioDoor.THICK),
		hinge + Vector3(StudioDoor.WIDTH / 2.0, StudioDoor.HEIGHT / 2.0, 0.0),
		DOOR_GHOST
	)
	_into_studio(leaf)
	for step: int in 9:
		var turn: float = (step + 0.5) / 9.0 * PI / 2.0
		var tick: MeshInstance3D = ghost_box(
			Vector3(0.05, 0.02, 0.2),
			hinge + Vector3(cos(turn), 0.0, sin(turn)) * StudioDoor.WIDTH + Vector3(0.0, 0.01, 0.0),
			DOOR_GHOST
		)
		tick.rotation.y = -turn
		_into_studio(tick)
	_into_studio(ghost_words("DOOR", hinge + Vector3(0.8, 3.1, 0.6), Color(1.0, 0.85, 0.55)))
