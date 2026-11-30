@tool
class_name RampPiece
extends LevelPiece
## A ramp: a solid wedge from the edge of a platform down to the floor. Its
## place is under the middle of its top edge, at the height of its foot;
## it goes down along its own +Z (turned 0, towards +Z; turn it a quarter
## to come off a platform's side). `size` is how wide it is, how high it
## rises and how long it is.
##
## Its top runs on a little way into the platform, so that walking off it
## crosses no seam. Guests keep off it and clear of its foot.

const KIND: StringName = &"ramp"
## How far its top runs on into what it leads up to.
const INTO: float = 0.3

## How wide (x), how high it rises, how long (z).
@export var size: Vector3 = Vector3(2.4, 1.0, 3.6)
## Glowing edges up both sides of the slope, so the way up reads in the dark.
@export var glow: bool = true
## A rail down both of its sides.
@export var rail: bool = true
## A strip of light across its top, where the platform's edge would be.
@export var lip: bool = false
## Nobody stands within this far of its foot (0: guests may).
@export var foot_clear: float = PartyRoom.RAMP_FOOT_CLEAR


func _tell(facts: LevelFacts) -> void:
	facts.add_ramp(transform, size)
	if foot_clear > 0.0:
		# A little way out from its foot.
		var foot: Vector3 = out(Vector3(0.0, 0.0, size.z + 0.6))
		facts.keep_clear.append(Vector3(foot.x, foot_clear, foot.z))


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if rad_to_deg(atan2(size.y, size.z)) > 30.0:
		found.append("too steep to walk up: make it longer or lower")
	var top: Vector3 = out(Vector3(0.0, size.y, -0.15))
	if absf(facts.ground(top.x, top.z) - top.y) > 0.06:
		found.append("its top is not at the edge of a platform as high as it is")
	return found


func _scaled(by: Vector3) -> void:
	size = (size * by).snappedf(0.1)


func _build() -> void:
	var paint: StandardMaterial3D = Shapes.paint(PartyRoom.STAND_COLOR, 0.0, 0.55)
	var body: StaticBody3D = StaticBody3D.new()
	var half: float = size.x * 0.5
	var points: PackedVector3Array = PackedVector3Array()
	for x: float in [-half, half]:
		points.append(Vector3(x, 0.0, size.z))
		points.append(Vector3(x, size.y, 0.0))
		points.append(Vector3(x, size.y, -INTO))
		points.append(Vector3(x, 0.0, -INTO))
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	shape.points = points
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var slope: MeshInstance3D = Shapes.wedge(size, paint)
	slope.position = Vector3(0.0, size.y / 2.0, size.z / 2.0)
	body.add_child(slope)
	var strip_paint: StandardMaterial3D = PartyRoom.neon_paint(party, 1)
	if glow:
		var long: float = Vector2(size.z, size.y).length()
		var tilt: float = atan2(size.y, size.z)
		for x: float in [-half + 0.05, half - 0.05]:
			var strip: MeshInstance3D = Shapes.box(Vector3(0.05, 0.02, long), strip_paint)
			strip.position = Vector3(x, size.y / 2.0 + 0.012, size.z / 2.0)
			strip.rotation.x = tilt
			body.add_child(strip)
	add_part(body)
	if lip:
		var thick: float = PartyRoom.STAND_STRIP
		add_part(
			Shapes.box(Vector3(size.x, thick, thick), strip_paint),
			Vector3(0.0, size.y - thick * 0.5, thick * 0.5)
		)
	if rail and party != null:
		for x: float in [-half, half]:
			party.rail.run(out(Vector3(x, size.y, 0.0)), out(Vector3(x, 0.0, size.z)))
