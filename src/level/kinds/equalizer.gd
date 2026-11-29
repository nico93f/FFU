@tool
class_name EqualizerPiece
extends LevelPiece
## The equalizer wall: bars of light that stand up a wall, a few for every
## track of the song, each as high as its track is loud (`EqualizerWall`).
## Its place is the middle of its foot, a little off the wall it stands
## against; it shows towards its own +Z. It is about eight metres wide and
## nearly five high.

const KIND: StringName = &"equalizer"


func _build() -> void:
	add_part(EqualizerWall.new())


func _sketch() -> void:
	ghost_box(Vector3(8.0, 4.6, 0.1), Vector3(0.0, 2.3, 0.0), Color(0.3, 1.0, 0.6, 0.3))
	ghost_words("EQUALIZER", Vector3(0.0, 2.3, 0.2), Color(0.5, 1.0, 0.7))
