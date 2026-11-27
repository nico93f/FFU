class_name ScreenSpot
extends GearPart
## A patch of an instrument's screen that is pressed like a key: the screen is
## a touchscreen there. It draws nothing (the screen's picture shows what is
## there); it is where the pointer hits and where a finger lands.
##
## Put spots on a node lying on the screen the way a `GearScreen` does (its
## origin the middle of the picture's bottom edge, the top of the picture
## towards -Z), and place each by the rectangle it covers in the picture's
## pixels (`place`).

## How far over the glass a spot is, so that the pointer meets it first.
const LIFT: float = 0.002


func _init(spot_id: String) -> void:
	id = spot_id


## Cover `rect`, in the pixels of a picture `pixels` big shown `size` big.
func place(rect: Rect2, pixels: Vector2, size: Vector2) -> void:
	var per: Vector2 = size / pixels
	var middle: Vector2 = rect.get_center()
	position = Vector3((middle.x - pixels.x / 2.0) * per.x, LIFT, (middle.y - pixels.y) * per.y)
	var area: Vector3 = Vector3(rect.size.x * per.x, 0.004, rect.size.y * per.y)
	hit = AABB(Vector3(-area.x / 2.0, -area.y / 2.0, -area.z / 2.0), area)
	touch = Vector3.ZERO
