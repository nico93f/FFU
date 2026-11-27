class_name ChordBarStrip
extends Node3D
## The Chord Bar's STRUM strip: a lit ribbon along the front of the chord
## buttons, low notes at its left end and high ones at its right. The notes
## of the chord in the hands sit on it as points of light where their pitch
## is, and flash as they sound, so a chord struck runs along it.
##
## Swiped, it strums: the pointer slides over its pieces (`segments`, the
## parts `strum:0` to `strum:15`, left to right), and every note it passes
## sounds. What a swipe does to the rhythm is the Chord Bar's
## (`ChordBar`); this only shows.
##
## Its origin is the middle of its foot, on the surface it stands on; the
## player is on its +Z side.

const SEGMENTS: int = 16
const LENGTH: float = 1.12
const DEPTH: float = 0.046
const HEIGHT: float = 0.012
## The most notes shown at once, and how big each point is.
const POINTS: int = 6
const POINT_RADIUS: float = 0.016
## The point under a finger.
const FINGER_GLOW: float = 2.4

## Its pieces, left to right: the parts the pointer slides over.
var segments: Array[GearPart] = []

var _band: StandardMaterial3D
var _points: Array[MeshInstance3D] = []
var _paints: Array[StandardMaterial3D] = []
var _finger: MeshInstance3D
var _finger_paint: StandardMaterial3D
var _shown: Array = []


func _init() -> void:
	var base: MeshInstance3D = Shapes.box(
		Vector3(LENGTH + 0.03, HEIGHT, DEPTH + 0.02),
		Shapes.paint(Color(0.04, 0.04, 0.05), 0.0, 0.4)
	)
	base.position.y = HEIGHT / 2.0
	add_child(base)
	_band = GearLook.plastic(Color(0.06, 0.07, 0.08), 0.3)
	var band: MeshInstance3D = Shapes.box(Vector3(LENGTH, 0.004, DEPTH * 0.55), _band)
	band.position.y = HEIGHT + 0.001
	add_child(band)
	var disc: SphereMesh = SphereMesh.new()
	disc.radius = POINT_RADIUS
	disc.height = POINT_RADIUS * 0.9
	disc.radial_segments = 16
	disc.rings = 6
	for index: int in POINTS:
		var paint: StandardMaterial3D = GearLook.plastic(Color.BLACK, 0.3)
		var point: MeshInstance3D = MeshInstance3D.new()
		point.mesh = disc
		point.material_override = paint
		point.position.y = HEIGHT + 0.003
		point.visible = false
		add_child(point)
		_points.append(point)
		_paints.append(paint)
	_finger_paint = GearLook.plastic(Color.WHITE, 0.3)
	GearLook.light(_finger_paint, Color.WHITE, FINGER_GLOW)
	_finger = MeshInstance3D.new()
	_finger.mesh = disc
	_finger.material_override = _finger_paint
	_finger.scale = Vector3(1.6, 0.7, 1.6)
	_finger.position.y = HEIGHT + 0.002
	_finger.visible = false
	add_child(_finger)
	var wide: float = LENGTH / SEGMENTS
	for index: int in SEGMENTS:
		var segment: GearPart = GearPart.new()
		segment.id = "strum:%d" % index
		segment.position = Vector3(-LENGTH / 2.0 + wide * (index + 0.5), 0.0, 0.0)
		segment.hit = AABB(
			Vector3(-wide / 2.0, 0.0, -DEPTH), Vector3(wide, HEIGHT + 0.02, DEPTH * 2.0)
		)
		segment.touch = Vector3(0.0, HEIGHT, 0.0)
		segments.append(segment)


## Where a fraction of the way along (0 the left end, 1 the right) is, in
## its own space.
static func place(along: float) -> float:
	return -LENGTH / 2.0 + clampf(along, 0.0, 1.0) * LENGTH


## The piece a fraction of the way along falls on.
static func segment_at(along: float) -> int:
	return clampi(floori(clampf(along, 0.0, 0.9999) * SEGMENTS), 0, SEGMENTS - 1)


## Show the notes: for each, how far along it sits (0 to 1), its colour and
## how brightly it glows. `band` is the colour the ribbon glows in, and how
## much. Only what changed is sent on.
func show_notes(along: Array[float], tints: Array[Color], glows: Array[float], band: Color) -> void:
	var wanted: Array = [along, tints, glows, band]
	if wanted == _shown:
		return
	_shown = wanted
	for index: int in POINTS:
		var point: MeshInstance3D = _points[index]
		point.visible = index < along.size()
		if not point.visible:
			continue
		point.position.x = place(along[index])
		var glow: float = glows[index]
		point.scale = Vector3.ONE * (1.0 + minf(glow, 3.0) * 0.18)
		_paints[index].albedo_color = tints[index].darkened(0.4)
		GearLook.light(_paints[index], tints[index], glow)
	_band.albedo_color = Color(0.03, 0.035, 0.04).lerp(band, 0.12)
	GearLook.light(_band, band, band.a)


## The finger's spot on it, a fraction of the way along, or hidden (-1).
func show_finger(along: float) -> void:
	_finger.visible = along >= 0.0
	if _finger.visible:
		_finger.position.x = place(along)
