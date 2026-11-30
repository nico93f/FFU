class_name GearCell
extends GearPart
## One pad of a `GearPadField`: a part the pointer can press like any other,
## which draws nothing itself. The field draws all of its pads as one mesh;
## the cell is where the pad is, and how to light it.

var field: GearPadField
## Which of the field's pads it is.
var slot: int = 0


func _init(part_id: String, of_field: GearPadField, at_slot: int) -> void:
	id = part_id
	field = of_field
	slot = at_slot


## Light the pad in `color`. A `glow` of 0 is off, 1 clearly lit, 3 and more
## blooms. `look` says which part of its face is lit: see `GearPadField.look`.
func light(color: Color, glow: float, look: Color = GearPadField.WHOLE) -> void:
	field.light(slot, color, glow, look)


## A blink of white that fades by itself: something just fired.
func flash(amount: float = 1.0) -> void:
	field.flash(slot, amount)


## How brightly it was last asked to glow, in what colour, and with which
## part of its face.
func glow() -> float:
	return field.glow(slot)


func color() -> Color:
	return field.color(slot)


func look() -> Color:
	return field.look_of(slot)


func _hover_changed() -> void:
	field.redraw(slot)


## The field sleeps until something of a pad changes: going down and coming
## up is one of those.
func _held_changed() -> void:
	field.redraw(slot)
