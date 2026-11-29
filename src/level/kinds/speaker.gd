@tool
class_name SpeakerPiece
extends LevelPiece
## A speaker stack: a cabinet whose cones punch out with the kick
## (`Speaker`). Its place is on the floor under its middle; its cones face
## its own +Z. Guests keep off it.

const KIND: StringName = &"speaker"

## How big it is, as a scale of the kit's cabinet (1.3 m across, 2.6 high).
@export var size: float = 1.8
## Which of the room's two neon colours rings its cones: 0 pink, 1 cyan.
@export_range(0, 1) var colour: int = 0


func _tell(facts: LevelFacts) -> void:
	var cabinet: Vector2 = Vector2(Speaker.CABINET.x, Speaker.CABINET.z) * size + Vector2(0.4, 0.4)
	facts.keep_out.append(Rect2(Vector2(position.x, position.z) - cabinet * 0.5, cabinet))


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0 and Speaker.CABINET.y * size > facts.hall.size.y:
		found.append("it is higher than the hall's ceiling")
	return found


func _build() -> void:
	var speaker: Speaker = Speaker.new(PartyRoom.NEON[clampi(colour, 0, PartyRoom.NEON.size() - 1)])
	speaker.scale = Vector3.ONE * size
	add_part(speaker)


func _sketch() -> void:
	var cabinet: Vector3 = Speaker.CABINET * size
	var dark: StandardMaterial3D = Shapes.paint(Color(0.06, 0.06, 0.08), 0.0, 0.9)
	add_part(Shapes.box(cabinet, dark), Vector3(0.0, cabinet.y / 2.0, 0.0))
	for high: float in Speaker.CONE_HEIGHTS:
		var ring: MeshInstance3D = Shapes.cylinder(
			(Speaker.CONE_RADIUS + 0.06) * size,
			0.04,
			Shapes.paint(PartyRoom.NEON[clampi(colour, 0, PartyRoom.NEON.size() - 1)], 1.5, 0.3)
		)
		ring.rotation.x = PI / 2.0
		add_part(ring, Vector3(0.0, high * size, cabinet.z / 2.0 + 0.02))
