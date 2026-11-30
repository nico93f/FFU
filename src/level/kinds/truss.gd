@tool
class_name TrussPiece
extends LevelPiece
## A truss: a metal frame on two posts with a beam across, a strip of light
## under the beam and a row of warm lamps, the stage's sign over the crowd's
## heads. The row of lamps is what the show's blinders flash (`ClubShow`).
## Its place is on the floor under the middle of the beam; the lamps look
## out along its own +Z.

const KIND: StringName = &"truss"

## How far apart its posts stand, and how high the beam is.
@export var width: float = 12.0
@export var height: float = 5.0
## How many warm lamps hang in the row.
@export_range(0, 40) var lamps: int = 11


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if facts.halls > 0 and height + 0.4 > facts.hall.size.y:
		found.append("it is higher than the hall's ceiling")
	return found


## Its posts stop bodies, not the camera.
func blocks_view() -> bool:
	return false


func _build() -> void:
	var metal: StandardMaterial3D = Shapes.paint(Color(0.16, 0.16, 0.2), 0.0, 0.4)
	metal.metallic = 0.6
	var reach: float = width / 2.0
	for side: float in [-1.0, 1.0]:
		add_part(
			Shapes.solid_box(Vector3(0.3, height, 0.3), metal),
			Vector3(side * reach, height / 2.0, 0.0)
		)
	add_part(
		Shapes.box(Vector3(reach * 2.0 + 0.3, 0.36, 0.36), metal), Vector3(0.0, height + 0.18, 0.0)
	)
	add_part(
		Shapes.box(Vector3(reach * 2.0, 0.06, 0.08), PartyRoom.neon_paint(party, 1)),
		Vector3(0.0, height - 0.03, 0.1)
	)
	var warm: StandardMaterial3D = Shapes.paint(Color(1.0, 0.85, 0.6), PartyRoom.BLINDER_GLOW, 0.3)
	# The row of warm lamps is the show's blinders.
	if party != null:
		party.club.blinder_lamps = warm
		party.club.blinder_house = PartyRoom.BLINDER_GLOW
	for index: int in lamps:
		var x: float = lerpf(-reach + 1.0, reach - 1.0, index / float(maxi(lamps - 1, 1)))
		add_part(Shapes.cylinder(0.14, 0.22, warm), Vector3(x, height - 0.15, 0.22))
