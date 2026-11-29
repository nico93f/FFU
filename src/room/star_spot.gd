@tool
class_name StarSpot
extends RefCounted
## One place for a star dancer (iteration 9, package D): the top of a
## platform of its own, where a guest the player has put there dances its
## heart out under a spotlight (`StarSpots` in the crowd catches it and
## makes it a star; `StarStages` in the room builds the platform and lights
## it). A spot is plain data: the level lists them (its `star_spot` pieces,
## `PartyRoom.star_spots`), and everything else follows from the list. (A
## `@tool`, so that Godot's editor can work out where guests will stand.)
##
## Its audience stands either in front of it (a spot at the stand's front:
## the dance floor is its audience, and its star faces the floor) or all
## round it (a platform out in the crowd, with a crowd packed round it in
## rings: its star turns to one side of them and then another, a quarter
## turn every few bars).

## The middle of the top it dances on: x and z on the floor, y how high the
## top is.
var at: Vector3
## How far its top reaches from that middle (it is round), in metres.
var radius: float
## Which way its star faces at first (a yaw: 0 faces the stand, PI the
## studio's end of the hall).
var facing: float
## Its audience stands all round it (and its star works the room); otherwise
## in front of it, the way its star faces.
var round: bool
## How high the floor its platform stands on is (where its foot is).
var foot: float = 0.0


func _init(
	middle: Vector3, wide: float, yaw: float, all_round: bool, standing_on: float = 0.0
) -> void:
	at = middle
	radius = wide
	facing = yaw
	round = all_round
	foot = standing_on


## Whether a point of the floor (x, z) is on its top.
func holds(x: float, z: float) -> bool:
	return Vector2(x - at.x, z - at.z).length_squared() <= radius * radius


## How far a point of the floor is from the middle of its top, across.
func across(point: Vector3) -> float:
	return Vector2(point.x - at.x, point.z - at.z).length()
