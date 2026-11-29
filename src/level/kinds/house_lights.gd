@tool
class_name HouseLightsPiece
extends LevelPiece
## The house lights' rig over the floor (`StageLights`): four moving spots
## that follow the lead and two washes of colour that follow the kick, as
## the hall was lit before the dark club. They are what lights the hall at
## the top of the dimmer; in the dark the show's lights do (`show_light`).
## Its place is where it hangs, under the ceiling over the middle of the
## floor.

const KIND: StringName = &"house_lights"

## How far the spots hang from the middle, across (x) and along (z), and
## how far the two washes.
@export var spread: float = 5.5
@export var depth: float = 3.5
@export var washes: float = 2.6


func _build() -> void:
	add_part(StageLights.new(spread, depth, washes))


func _sketch() -> void:
	for x: float in [-spread, spread]:
		for z: float in [-depth, depth]:
			ghost_box(Vector3(0.3, 0.3, 0.3), Vector3(x, -0.3, z), Color(1.0, 1.0, 0.7, 0.6))
	ghost_words("HOUSE LIGHTS", Vector3.ZERO, Color(1.0, 1.0, 0.7))
