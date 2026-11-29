@tool
class_name KeepClearPiece
extends LevelPiece
## A circle of floor that no guest stands in: in front of a door, at the
## foot of something, wherever a way has to stay open. Its place is its
## middle. (A ramp's foot, a door and the place the player comes in keep
## their own clear already.)

const KIND: StringName = &"keep_clear"

## How far from its middle nobody stands, in metres.
@export var radius: float = 2.0


func _tell(facts: LevelFacts) -> void:
	facts.keep_clear.append(Vector3(position.x, radius, position.z))


func _scaled(by: Vector3) -> void:
	radius = snappedf(radius * maxf(by.x, by.z), 0.1)


func _build() -> void:
	pass


func _sketch() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(1.0, 0.9, 0.2, 0.25)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_part(Shapes.cylinder(radius, 0.04, paint), Vector3(0.0, 0.1, 0.0))
	ghost_words("KEPT CLEAR", Vector3(0.0, 0.6, 0.0), Color(1.0, 0.9, 0.3))
