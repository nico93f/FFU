class_name CreatureRecipe
extends RefCounted
## What a creature is made of, as plain data: a stack of body segments, legs,
## arms, eyes, extras, colours, and how it carries itself. A `Creature` builds
## itself from one of these and never changes it.
##
## A recipe is written by hand (the player: `PlayerBody.design()`) or made
## from a seed (`CreatureMaker.random`). Lengths are metres, angles radians.
## The creature stands on the origin and faces -Z.

## The shape of a blob. Every one is a unit mesh stretched to a size, and can
## be tapered: a tapered ball is an egg or a pear, a tapered drum is a cone.
enum Shape { BALL, PILL, BOX, DRUM }
## Which of the creature's colours something is painted in.
enum Paint { SKIN, SECOND, ACCENT }
## How the eyes sit on the face: side by side, one above the other, in a ring
## around the first one, or on stalks out of the top of the head.
enum EyeLayout { ROW, STACK, RING, STALKS }
enum Nose { NONE, BUTTON, CONE, TRUNK }
enum Ears { NONE, HORNS, BALLS }


## One blob of the body. The body is a stack of them, the hips first and the
## head last.
class Segment:
	extends RefCounted
	var shape: Shape = Shape.BALL
	## Width, height, depth.
	var size: Vector3 = Vector3(0.5, 0.5, 0.5)
	## Above zero it narrows towards the top, below zero towards the bottom.
	var taper: float = 0.0
	## How far it sinks into the segment under it, as a part of its height.
	var sink: float = 0.2
	var paint: Paint = Paint.SKIN
	## How much of it, from the bottom, wears the second colour: 0 to 1.
	var split: float = 0.0

	## The point on its surface that lies in `direction` from its middle,
	## relative to its middle.
	func surface(direction: Vector3) -> Vector3:
		var half: Vector3 = size / 2.0
		var ray: Vector3 = direction.normalized() / half
		var reach: float = 1.0
		var flat: float = Vector2(ray.x, ray.z).length()
		match shape:
			Shape.BALL:
				reach = 1.0 / maxf(ray.length(), 0.0001)
			Shape.BOX:
				reach = 1.0 / maxf(maxf(absf(ray.x), absf(ray.y)), maxf(absf(ray.z), 0.0001))
			Shape.DRUM:
				reach = 1.0 / maxf(maxf(flat, absf(ray.y)), 0.0001)
			Shape.PILL:
				# A tube with a rounded end on each side. In `ray`'s space
				# its radius is 1, and each end is half a ball squeezed to
				# half its height, centred half way up.
				reach = 1.0 / maxf(flat, 0.0001)
				if absf(ray.y) * reach > 0.5:
					reach = 4.0 * absf(ray.y) / (flat * flat + 4.0 * ray.y * ray.y)
		var point: Vector3 = ray * reach * half
		var narrow: float = 1.0 - taper * 2.0 * point.y / maxf(size.y, 0.0001)
		return Vector3(point.x * narrow, point.y, point.z * narrow)

	func to_dict() -> Dictionary:
		return {
			"shape": shape,
			"size": size,
			"taper": taper,
			"sink": sink,
			"paint": paint,
			"split": split
		}

	static func from_dict(data: Dictionary) -> Segment:
		var made: Segment = Segment.new()
		for key: String in data:
			made.set(key, data[key])
		return made


## The seed it was made from, or 0 if it was written by hand.
var seed: int = 0

var segments: Array[Segment] = []

# --- colours ---
var skin: Color = Color(1.0, 0.5, 0.2)
var second: Color = Color(0.2, 0.5, 0.6)
var accent: Color = Color(0.9, 0.9, 0.85)
var eye_white: Color = Color.WHITE
var eye_dark: Color = Color(0.05, 0.04, 0.08)
## How much the body shines by itself, so that it reads in a dark room.
var glow: float = 0.3

# --- legs ---
var legs: int = 2
## How long a leg is when pulled straight.
var leg_length: float = 0.5
var leg_radius: float = 0.04
var leg_paint: Paint = Paint.SKIN
## How bent the legs are when standing: the hips are this part of a leg's
## length above the floor.
var stand: float = 0.85
## How far apart the feet stand, as a part of the hips' width.
var stance: float = 0.6
## Which way the knees go: 0 forwards, 1 out to the sides.
var knees: float = 0.5
## Width, height, length of a foot.
var foot: Vector3 = Vector3(0.14, 0.09, 0.22)
var foot_paint: Paint = Paint.ACCENT

# --- arms ---
var arms: int = 2
var arm_length: float = 0.6
var arm_radius: float = 0.035
var arm_paint: Paint = Paint.SKIN
var hand_radius: float = 0.08
var hand_paint: Paint = Paint.SKIN
## Which segment the arms grow from, and how high on it: -1 its bottom, 1 its
## top.
var arm_segment: int = 0
var arm_height: float = 0.3

# --- the face, on the last segment ---
var eyes: int = 2
var eye_radius: float = 0.08
var eye_layout: EyeLayout = EyeLayout.ROW
## The angle between neighbouring eyes, seen from the middle of the head.
var eye_spread: float = 0.5
## How high on the head they sit, as an angle up from straight ahead.
var eye_height: float = 0.2
## 0 sunk half into the head, 1 standing half out of it.
var eye_pop: float = 0.6
## The first eye's size against the others.
var eye_big: float = 1.0
## The pupil against the eye: 0.2 a dot, 0.7 nearly all pupil.
var pupil: float = 0.45
## How far the lids hang when the eyes are open: 0 wide awake, 0.5 sleepy.
var lid: float = 0.0
## How far each eye looks away from where the others look: wall-eyed.
var derp: float = 0.0
## How long the stalks are, for eyes on stalks.
var stalk: float = 0.2
## How wide the mouth is. 0 is no mouth.
var mouth: float = 0.0
var nose: Nose = Nose.NONE
var nose_size: float = 0.08
var ears: Ears = Ears.NONE
var ear_size: float = 0.1

# --- extras ---
var antennae: int = 0
var antenna_length: float = 0.3
## The ball on the end of each antenna.
var bobble: float = 0.05
## How long the tail is. 0 is no tail.
var tail: float = 0.0
var headphones: bool = false

# --- what it wears ---
## Hats, shades, chains and the like (`Item`), each fitted to the body by
## `ItemFit`. Most aliens wear nothing. Empty places (`Item.Kind.NONE`, as
## the lab keeps them) are not built.
var worn: Array[Item] = []

# --- how it carries itself ---
## How springy the body is: bigger bounces and squashes.
var bounce: float = 1.0
## How loose the arms and the extras are.
var floppy: float = 1.0
## How fast the legs go for a given speed.
var pace: float = 1.0
## How much it waddles from foot to foot.
var swagger: float = 1.0
## How often it looks somewhere else.
var twitchy: float = 1.0


## How high the bottom of the body is off the floor when it stands.
func hip_height() -> float:
	return leg_length * stand if legs > 0 else 0.0


## How tall the body is, hips to the top of the head.
func body_height() -> float:
	var top: float = 0.0
	for index: int in segments.size():
		top += segments[index].size.y * (1.0 - (segments[index].sink if index > 0 else 0.0))
	return top


## The whole height, standing.
func height() -> float:
	return hip_height() + body_height()


func color_of(paint: Paint) -> Color:
	match paint:
		Paint.SECOND:
			return second
		Paint.ACCENT:
			return accent
	return skin


## Everything in it as a dictionary: for comparing two recipes, and for
## keeping one (`var_to_str` writes it as text). What it wears is under
## `worn`, only if it wears anything, so a bare creature's is as it was
## before there were items.
func to_dict() -> Dictionary:
	var data: Dictionary = {}
	for property: Dictionary in get_property_list():
		var key: String = property["name"]
		if (
			not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE
			or key == "segments"
			or key == "worn"
		):
			continue
		data[key] = get(key)
	var stack: Array[Dictionary] = []
	for segment: Segment in segments:
		stack.append(segment.to_dict())
	data["segments"] = stack
	var wearing: Array[Dictionary] = []
	for item: Item in Item.worn_of(worn):
		wearing.append(item.to_dict())
	if not wearing.is_empty():
		data["worn"] = wearing
	return data


static func from_dict(data: Dictionary) -> CreatureRecipe:
	var made: CreatureRecipe = CreatureRecipe.new()
	for key: String in data:
		if key == "segments":
			for segment: Dictionary in data[key]:
				made.segments.append(Segment.from_dict(segment))
		elif key == "worn":
			for item: Dictionary in data[key]:
				made.worn.append(Item.from_dict(item))
		else:
			made.set(key, data[key])
	return made
