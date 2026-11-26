class_name GearPad
extends GearButton
## A pad: a square of soft rubber that is lit from below over its whole
## face, to be hit rather than pressed. It lights and flashes like a button
## (`light`, `flash`). Lettering on it is optional.

const RUBBER: float = 0.85


func _init(part_id: String, size: Vector3, text: String = "", text_height: float = 0.0) -> void:
	super(part_id, size, text, text_height)
	_material.roughness = RUBBER
