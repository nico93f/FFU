@tool
class_name StudioShell
extends RefCounted
## How a studio's room is put together (iteration 18, package D): a wall
## with holes in it cut into solid boxes, the lamps that hang from its
## ceiling (the room's own, spread by its size, and a `ceiling_lamp` piece's),
## each as plain shapes. `StudioRoomPiece` builds the room with these; a
## piece of furniture hangs its lamp with them.

## The hung lamps, as today's room has them: how far the cord, the shade, the
## bulb and the light hang below the ceiling (a low room shortens the cord,
## never the rest), and how far the light reaches (more in a high room).
const CORD: float = 0.55
const CORD_LEAST: float = 0.05
const HEAD_ROOM: float = 2.85
const SHADE_BELOW: float = 0.08
const BULB_BELOW: float = 0.19
const LIGHT_BELOW: float = 0.17
const LIGHT_REACH: float = 5.0
## The lamps over the middle and along the side walls (washing the shelves
## there): the main one a little in front of the middle, the side ones this
## far in from their wall, every `ROW` metres from `FIRST_ROW` in from the
## front to `LAST_ROW` short of the back, in a room at least `SIDES_FROM`
## across. A deeper room gets more lamps down its middle, `MIDDLE_ROW` apart.
const MAIN_SHIFT: float = 0.1
const SIDE_IN: float = 2.1
const FIRST_ROW: float = 2.0
const ROW: float = 3.8
const LAST_ROW: float = 2.0
const SIDES_FROM: float = 7.0
const MIDDLE_ROW: float = 5.0
const DEEP_FROM: float = 13.0
## The soft light over the middle, this far from the back wall (or the
## room's middle, whichever is further back), and how far it reaches.
const FILL_FROM_BACK: float = 2.2
const FILL_DOWN: float = 0.6
## How close two numbers along a wall are to be one cut.
const SAME: float = 0.0001


## A rectangle (along a wall and up it) less its holes, as solid rectangles:
## in strips between the holes' edges, a strip's solid stretches carried on
## into the next strip where they are the same (today's front: eight boxes).
static func solid_rects(whole: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var inside: Array[Rect2] = []
	var cuts: Array[float] = [whole.position.x, whole.end.x]
	for hole: Rect2 in holes:
		var clipped: Rect2 = hole.intersection(whole)
		if clipped.size.x > SAME and clipped.size.y > SAME:
			inside.append(clipped)
			cuts.append(clipped.position.x)
			cuts.append(clipped.end.x)
	cuts.sort()
	var found: Array[Rect2] = []
	var open: Dictionary[Vector2, int] = {}
	for index: int in cuts.size() - 1:
		var from: float = cuts[index]
		var to: float = cuts[index + 1]
		if to - from < SAME:
			continue
		var now: Dictionary[Vector2, int] = {}
		for solid: Vector2 in _solid_in(whole, inside, (from + to) / 2.0):
			if open.has(solid):
				var grown: Rect2 = found[open[solid]]
				grown.size.x = to - grown.position.x
				found[open[solid]] = grown
				now[solid] = open[solid]
			else:
				found.append(Rect2(from, solid.x, to - from, solid.y - solid.x))
				now[solid] = found.size() - 1
		open = now
	return found


## The solid stretches up a strip of the wall at `along`: from its foot to
## its top less the holes there.
static func _solid_in(whole: Rect2, holes: Array[Rect2], along: float) -> Array[Vector2]:
	var gaps: Array[Vector2] = []
	for hole: Rect2 in holes:
		if hole.position.x < along and hole.end.x > along:
			gaps.append(Vector2(hole.position.y, hole.end.y))
	gaps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var solids: Array[Vector2] = []
	var y: float = whole.position.y
	for gap: Vector2 in gaps:
		if gap.x > y + SAME:
			solids.append(Vector2(y, gap.x))
		y = maxf(y, gap.y)
	if whole.end.y > y + SAME:
		solids.append(Vector2(y, whole.end.y))
	return solids


## The room's own lamps (`lamps` auto), by its size: [where it hangs from
## (the ceiling), how bright, how wide, whether it casts shadows, which way
## it looks]. Today's room: the five it always had.
static func hung_lamps(box: StudioBox) -> Array[Array]:
	var found: Array[Array] = []
	var middle: float = box.middle
	var main_z: float = Studio.FRONT + box.deep * 0.5 - MAIN_SHIFT
	found.append([Vector3(middle, box.high, main_z), 1.8, 58.0, true, Vector3.DOWN])
	if box.deep >= DEEP_FROM:
		var z: float = Studio.FRONT + FIRST_ROW + 0.4
		while z <= box.back() - LAST_ROW:
			if absf(z - main_z) > MIDDLE_ROW * 0.5:
				found.append([Vector3(middle, box.high, z), 1.6, 58.0, false, Vector3.DOWN])
			z += MIDDLE_ROW
	if box.across < SIDES_FROM:
		return found
	for side: float in [-1.0, 1.0]:
		var z: float = Studio.FRONT + FIRST_ROW
		while z <= box.back() - LAST_ROW:
			var x: float = middle + side * (box.across / 2.0 - SIDE_IN)
			found.append(
				[Vector3(x, box.high, z), 3.0, 55.0, false, Vector3(side, -0.6, 0.0).normalized()]
			)
			z += ROW
	return found


## A lamp hanging from a ceiling `high` over the floor at `at` (x and z;
## its y the ceiling's): a cord, a shade, a bulb and a light under it,
## looking `aim`, in `into` (its own space). Returns the light.
static func hang_lamp(
	into: Node3D, at: Vector3, high: float, lamp: Array, extra_parts: Array[Node3D] = []
) -> SpotLight3D:
	var drop: float = clampf(high - HEAD_ROOM, CORD_LEAST, CORD)
	var top: Vector3 = Vector3(at.x, high, at.z)
	var cord: MeshInstance3D = Shapes.cylinder(0.008, drop, StudioLook.metal())
	cord.position = top - Vector3(0.0, drop / 2.0, 0.0)
	var shade: MeshInstance3D = Shapes.cylinder(0.2, 0.22, StudioLook.dark_wood())
	(shade.mesh as CylinderMesh).top_radius = 0.07
	shade.position = top - Vector3(0.0, drop + SHADE_BELOW, 0.0)
	var bulb: MeshInstance3D = Shapes.sphere(0.06, StudioLook.bulb())
	bulb.position = top - Vector3(0.0, drop + BULB_BELOW, 0.0)
	for part: Node3D in [cord, shade, bulb]:
		into.add_child(part)
		extra_parts.append(part)
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = StudioLook.LAMP
	light.light_energy = lamp[1]
	light.spot_angle = lamp[2]
	light.spot_range = maxf(LIGHT_REACH, high + 1.6)
	light.spot_attenuation = 0.8
	light.shadow_enabled = lamp[3]
	light.position = top - Vector3(0.0, drop + LIGHT_BELOW, 0.0)
	into.add_child(light)
	var aim: Vector3 = lamp[4]
	light.basis = Basis.looking_at(aim, Vector3.BACK if aim == Vector3.DOWN else Vector3.UP)
	return light


## Where the soft light over the middle of the room is.
static func fill_at(box: StudioBox) -> Vector3:
	var z: float = maxf(box.back() - FILL_FROM_BACK, Studio.FRONT + box.deep * 0.5)
	return Vector3(box.middle, box.high - FILL_DOWN, z)
