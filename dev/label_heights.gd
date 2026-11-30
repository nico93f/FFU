class_name LabelHeights
extends Object
## Dev-only: how tall the lettering printed on an instrument is in the
## picture, in pixels (iteration 17, package C). A screenshot run given
## `--shot-labels` writes a line a frame it saves to `labels.txt` beside the
## pictures: the instrument focused on, the smallest lettering in the
## picture and the next few, by their words (`DevCapture`).
##
## What is measured is the height of a label's capital letters on the
## screen, from its middle up and down its own up (so a label leaning away
## is shorter), for every `Label3D` of the instrument that is shown, faces
## the camera and has its middle inside the picture. The lettering drawn on
## an instrument's screens is a picture, not a `Label3D`: it is not counted.

## How many of the smallest are named on the line.
const NAMED: int = 6


## Every label of `instrument` in the picture of `camera`, at a picture of
## `size` pixels, as `[height in pixels, its words]`, smallest first.
static func measure(instrument: Node3D, camera: Camera3D, size: Vector2) -> Array[Array]:
	var found: Array[Array] = []
	var lens: float = tan(deg_to_rad(camera.fov) / 2.0)
	var to_camera: Transform3D = camera.global_transform.affine_inverse()
	for node: Node in instrument.find_children("*", "Label3D", true, false):
		var label: Label3D = node
		if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():
			continue
		if label.modulate.a < 0.2 or _on_a_cable(label, instrument):
			continue
		var place: Transform3D = label.global_transform
		var middle: Vector3 = place.origin
		var facing: Vector3 = place.basis.z.normalized()
		if facing.dot(camera.global_position - middle) <= 0.0:
			# Seen from behind, mirrored: nothing anyone reads.
			continue
		var tall: float = label.pixel_size * label.font_size * GearLook.CAP_HEIGHT
		var up: Vector3 = place.basis.y.normalized() * tall * place.basis.get_scale().y / 2.0
		var low: Vector2 = _pixel(to_camera * (middle - up), lens, size)
		var high: Vector2 = _pixel(to_camera * (middle + up), lens, size)
		var centre: Vector2 = _pixel(to_camera * middle, lens, size)
		if centre == Vector2.INF or low == Vector2.INF or high == Vector2.INF:
			continue
		if not Rect2(Vector2.ZERO, size).has_point(centre):
			continue
		found.append([low.distance_to(high), label.text.replace("\n", " ")])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found


## The line `labels.txt` gets for one picture: the smallest, how many, and
## the smallest few by their words.
static func line(instrument: Node3D, camera: Camera3D, size: Vector2) -> String:
	var found: Array[Array] = measure(instrument, camera, size)
	if found.is_empty():
		return "no lettering in the picture"
	var named: PackedStringArray = PackedStringArray()
	for index: int in mini(NAMED, found.size()):
		named.append("%.1f %s" % [found[index][0], found[index][1]])
	var median: float = found[found.size() / 2][0]
	return (
		"smallest %.1f px, median %.1f px, %d labels: %s"
		% [found[0][0], median, found.size(), ", ".join(named)]
	)


## Whether a label is a cable's (its jack's FROM sign, its plug's INTO sign,
## iteration 15's package E): the cables' lettering, not the instrument's.
static func _on_a_cable(label: Node, instrument: Node) -> bool:
	var up: Node = label.get_parent()
	while up != null and up != instrument:
		if up is CableJack or up is CablePlate or up is PlugThing:
			return true
		up = up.get_parent()
	return false


## A point in the camera's space on a picture of `size` pixels, or
## `Vector2.INF` behind the camera.
static func _pixel(seen: Vector3, lens: float, size: Vector2) -> Vector2:
	if seen.z >= -0.001:
		return Vector2.INF
	var aspect: float = size.x / size.y
	var x: float = seen.x / (-seen.z * lens * aspect)
	var y: float = seen.y / (-seen.z * lens)
	return Vector2((x + 1.0) * 0.5 * size.x, (1.0 - y) * 0.5 * size.y)
