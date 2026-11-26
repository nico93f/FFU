class_name CreatureRanges
extends RefCounted
## The limits random creatures are made within. THIS IS THE FILE TO EDIT to
## change what `CreatureMaker.random` can come up with: widen a range and
## stranger things appear, narrow it and they look more alike.
##
## Two kinds of entry:
## - a range, `Vector2(least, most)`: any value between the two;
## - a bag, `[1, 2, 2, 3]`: one of these is drawn, so a value written more
##   often comes up more often. Add a 7 to `leg_counts` and now and then
##   something has seven legs.
##
## Lengths are metres and angles radians, but most sizes are given against
## another part (a leg's thickness against the body's width), so that making
## bodies bigger does not leave them on hair-thin legs.
##
## `CreatureRanges.new()` has the values below. Something that wants its own
## population (a level of tiny long-legged things) makes one, changes what
## it likes and hands it to `CreatureMaker.random(seed, ranges)`.

# --- the body: a stack of blobs, hips first, head last ---
var segment_counts: Array[int] = [1, 1, 2, 2, 2, 2, 3, 3, 4]
var shapes: Array[CreatureRecipe.Shape] = [
	CreatureRecipe.Shape.BALL,
	CreatureRecipe.Shape.BALL,
	CreatureRecipe.Shape.BALL,
	CreatureRecipe.Shape.PILL,
	CreatureRecipe.Shape.PILL,
	CreatureRecipe.Shape.DRUM,
	CreatureRecipe.Shape.BOX,
]
## How wide the hips are.
var body_width: Vector2 = Vector2(0.3, 0.85)
## Each further segment's width against the one under it.
var segment_step: Vector2 = Vector2(0.55, 1.35)
## A segment's height against its width, when it is one of several, and when
## it is the whole body.
var segment_tall: Vector2 = Vector2(0.55, 1.4)
var single_tall: Vector2 = Vector2(0.9, 2.2)
## A segment's depth against its width.
var segment_deep: Vector2 = Vector2(0.7, 1.0)
## Above zero narrower at the top, below zero narrower at the bottom.
var taper: Vector2 = Vector2(-0.35, 0.45)
## How far a segment sinks into the one under it, as a part of its height.
var sink: Vector2 = Vector2(0.08, 0.4)
## How much of the hips wears the second colour, from the bottom (trousers),
## and how often there is any: the chance is 0 to 1.
var split: Vector2 = Vector2(0.25, 0.6)
var split_chance: float = 0.4

# --- legs ---
var leg_counts: Array[int] = [1, 2, 2, 2, 2, 2, 3, 4, 4, 6]
var leg_length: Vector2 = Vector2(0.12, 1.1)
## A leg's thickness against the hips' width.
var leg_thick: Vector2 = Vector2(0.05, 0.14)
## How bent the legs are standing: 1 is straight.
var stand: Vector2 = Vector2(0.7, 0.95)
## How far apart the feet stand, against the hips' width.
var stance: Vector2 = Vector2(0.35, 0.9)
## Knees forwards (0) or out to the sides (1).
var knees: Vector2 = Vector2(0.0, 1.0)
## A foot's width against the hips' width, its length against its own width
## and its height against its width.
var foot_wide: Vector2 = Vector2(0.18, 0.42)
var foot_long: Vector2 = Vector2(1.0, 2.2)
var foot_high: Vector2 = Vector2(0.45, 0.9)

# --- arms ---
var arm_counts: Array[int] = [0, 2, 2, 2, 2, 2, 4]
var arm_length: Vector2 = Vector2(0.25, 1.3)
## An arm's thickness against the hips' width.
var arm_thick: Vector2 = Vector2(0.04, 0.11)
## A hand against the arm's thickness.
var hand_big: Vector2 = Vector2(1.5, 3.2)
## How high on its segment the arms grow: -1 the bottom, 1 the top.
var arm_height: Vector2 = Vector2(-0.1, 0.6)

# --- the face ---
var eye_counts: Array[int] = [1, 1, 2, 2, 2, 2, 2, 3, 3, 4, 5, 6]
var eye_layouts: Array[CreatureRecipe.EyeLayout] = [
	CreatureRecipe.EyeLayout.ROW,
	CreatureRecipe.EyeLayout.ROW,
	CreatureRecipe.EyeLayout.ROW,
	CreatureRecipe.EyeLayout.STACK,
	CreatureRecipe.EyeLayout.RING,
	CreatureRecipe.EyeLayout.STALKS,
	CreatureRecipe.EyeLayout.STALKS,
]
## An eye against the head's width. Many eyes are made smaller to fit.
var eye_size: Vector2 = Vector2(0.1, 0.3)
## The gap between neighbouring eyes: 1 they touch, 2 an eye's width apart.
var eye_gap: Vector2 = Vector2(0.95, 1.9)
## Many eyes on a small face: they are moved together, and a stack of them
## laid out as a row instead, before any is made smaller than this against
## the head's width. Below about 0.07 an eye is a dot and a row of them a
## seam. 0 lets them shrink as far as they must.
var eye_least: float = 0.075
## Eyes smaller than this, against the head's width, never have sleepy
## lids: on a small eye a lid is all there is to see.
var lid_least: float = 0.1
## How high on the head, as an angle up from straight ahead.
var eye_height: Vector2 = Vector2(-0.05, 0.6)
## 0 sunk half into the head, 1 standing half out of it.
var eye_pop: Vector2 = Vector2(0.45, 1.0)
## The first eye's size against the others, and how often it differs.
var eye_big: Vector2 = Vector2(1.3, 2.0)
var eye_big_chance: float = 0.25
## The pupil against the eye.
var pupil: Vector2 = Vector2(0.25, 0.65)
## Sleepy lids: how far they hang, and how often they do.
var lid: Vector2 = Vector2(0.15, 0.5)
var lid_chance: float = 0.3
## How far the eyes look apart, and how often they do.
var derp: Vector2 = Vector2(0.08, 0.35)
var derp_chance: float = 0.35
## A stalk's length against the head's width.
var stalk: Vector2 = Vector2(0.25, 0.9)
## The mouth's width against the head's, and how often there is one.
var mouth: Vector2 = Vector2(0.15, 0.6)
var mouth_chance: float = 0.6
var noses: Array[CreatureRecipe.Nose] = [
	CreatureRecipe.Nose.NONE,
	CreatureRecipe.Nose.NONE,
	CreatureRecipe.Nose.NONE,
	CreatureRecipe.Nose.BUTTON,
	CreatureRecipe.Nose.BUTTON,
	CreatureRecipe.Nose.CONE,
	CreatureRecipe.Nose.TRUNK,
]
## A nose against the head's width.
var nose_size: Vector2 = Vector2(0.1, 0.4)
var ear_kinds: Array[CreatureRecipe.Ears] = [
	CreatureRecipe.Ears.NONE,
	CreatureRecipe.Ears.NONE,
	CreatureRecipe.Ears.NONE,
	CreatureRecipe.Ears.HORNS,
	CreatureRecipe.Ears.BALLS,
]
## An ear or a horn against the head's width.
var ear_size: Vector2 = Vector2(0.15, 0.45)

# --- extras ---
var antenna_counts: Array[int] = [0, 0, 0, 0, 1, 1, 2, 2, 3]
## An antenna's length against the head's width, and its bobble's size
## against the same.
var antenna_length: Vector2 = Vector2(0.4, 1.4)
var bobble: Vector2 = Vector2(0.06, 0.2)
## The tail's length against the hips' width, and how often there is one.
var tail: Vector2 = Vector2(0.5, 1.8)
var tail_chance: float = 0.3

# --- colours ---
## Any hue. The skin's saturation and brightness:
var skin_saturation: Vector2 = Vector2(0.4, 0.9)
var skin_value: Vector2 = Vector2(0.75, 1.0)
## How far round the colour wheel the second colour and the accent are from
## the skin: 0.5 is the opposite colour.
var second_hue_steps: Array[float] = [0.08, -0.08, 0.33, -0.33, 0.5, 0.5]
var accent_hue_steps: Array[float] = [0.5, 0.17, -0.17, 0.42]
## How often the eyes are tinted instead of white.
var tinted_eyes_chance: float = 0.2
var glow: Vector2 = Vector2(0.25, 0.4)

# --- how they carry themselves: 1 is the usual ---
var bounce: Vector2 = Vector2(0.6, 1.6)
var floppy: Vector2 = Vector2(0.6, 1.8)
var pace: Vector2 = Vector2(0.75, 1.35)
var swagger: Vector2 = Vector2(0.4, 2.0)
var twitchy: Vector2 = Vector2(0.4, 2.2)


## What is wrong with a recipe made from these ranges: nothing, if it is
## inside them. For the tests, and for whoever widens a range and wants to
## know the maker still keeps to it.
func problems(recipe: CreatureRecipe) -> Array[String]:
	var found: Array[String] = []
	var hips: CreatureRecipe.Segment = (
		recipe.segments[0] if not recipe.segments.is_empty() else null
	)
	if hips == null:
		return ["no body"]
	var head: CreatureRecipe.Segment = recipe.segments[-1]
	_among(found, "segments", recipe.segments.size(), segment_counts)
	_within(found, "body width", hips.size.x, body_width)
	for index: int in recipe.segments.size():
		var segment: CreatureRecipe.Segment = recipe.segments[index]
		var tall: Vector2 = single_tall if recipe.segments.size() == 1 else segment_tall
		_among(found, "shape", segment.shape, shapes)
		_within(found, "segment height", segment.size.y / segment.size.x, tall)
		_within(found, "segment depth", segment.size.z / segment.size.x, segment_deep)
		_within(found, "taper", segment.taper, taper)
		if index > 0:
			var step: float = segment.size.x / recipe.segments[index - 1].size.x
			_within(found, "segment step", step, segment_step)
			_within(found, "sink", segment.sink, sink)
	if hips.split > 0.0:
		_within(found, "split", hips.split, split)

	_among(found, "legs", recipe.legs, leg_counts)
	_within(found, "leg length", recipe.leg_length, leg_length)
	_within(found, "leg thickness", recipe.leg_radius / hips.size.x, leg_thick)
	_within(found, "stand", recipe.stand, stand)
	_within(found, "stance", recipe.stance, stance)
	_within(found, "knees", recipe.knees, knees)
	_within(found, "foot width", recipe.foot.x / hips.size.x, foot_wide)
	_within(found, "foot length", recipe.foot.z / recipe.foot.x, foot_long)
	_within(found, "foot height", recipe.foot.y / recipe.foot.x, foot_high)

	_among(found, "arms", recipe.arms, arm_counts)
	_within(found, "arm length", recipe.arm_length, arm_length)
	_within(found, "arm thickness", recipe.arm_radius / hips.size.x, arm_thick)
	_within(found, "hand", recipe.hand_radius / recipe.arm_radius, hand_big)
	_within(found, "arm height", recipe.arm_height, arm_height)
	if recipe.arm_segment < 0 or recipe.arm_segment >= recipe.segments.size():
		found.append("arms grow from segment %d, which is not there" % recipe.arm_segment)

	_among(found, "eyes", recipe.eyes, eye_counts)
	_among(found, "eye layout", recipe.eye_layout, eye_layouts)
	# Many eyes are shrunk to fit, so only the top of the range holds.
	_within(found, "eye size", recipe.eye_radius / head.size.x, Vector2(0.0, eye_size.y))
	_within(found, "eye height", recipe.eye_height, eye_height)
	_within(found, "eye pop", recipe.eye_pop, eye_pop)
	_within(found, "pupil", recipe.pupil, pupil)
	if recipe.eye_big != 1.0:
		_within(found, "big eye", recipe.eye_big, eye_big)
	if recipe.lid > 0.0:
		_within(found, "lid", recipe.lid, lid)
	if recipe.derp > 0.0:
		_within(found, "derp", recipe.derp, derp)
	if recipe.eye_layout == CreatureRecipe.EyeLayout.STALKS:
		_within(found, "stalk", recipe.stalk / head.size.x, stalk)
	if recipe.mouth > 0.0:
		_within(found, "mouth", recipe.mouth / head.size.x, mouth)
	_among(found, "nose", recipe.nose, noses)
	if recipe.nose != CreatureRecipe.Nose.NONE:
		_within(found, "nose size", recipe.nose_size / head.size.x, nose_size)
	_among(found, "ears", recipe.ears, ear_kinds)
	if recipe.ears != CreatureRecipe.Ears.NONE:
		_within(found, "ear size", recipe.ear_size / head.size.x, ear_size)

	_among(found, "antennae", recipe.antennae, antenna_counts)
	if recipe.antennae > 0:
		_within(found, "antenna length", recipe.antenna_length / head.size.x, antenna_length)
		_within(found, "bobble", recipe.bobble / head.size.x, bobble)
	if recipe.tail > 0.0:
		_within(found, "tail", recipe.tail / hips.size.x, tail)

	_within(found, "skin saturation", recipe.skin.s, skin_saturation)
	_within(found, "skin brightness", recipe.skin.v, skin_value)
	_within(found, "glow", recipe.glow, glow)
	_within(found, "bounce", recipe.bounce, bounce)
	_within(found, "floppy", recipe.floppy, floppy)
	_within(found, "pace", recipe.pace, pace)
	_within(found, "swagger", recipe.swagger, swagger)
	_within(found, "twitchy", recipe.twitchy, twitchy)
	return found


func _within(found: Array[String], what: String, value: float, limits: Vector2) -> void:
	const SLACK: float = 0.0005
	if is_nan(value) or value < limits.x - SLACK or value > limits.y + SLACK:
		found.append("%s is %s, outside %s to %s" % [what, value, limits.x, limits.y])


func _among(found: Array[String], what: String, value: int, bag: Array) -> void:
	if not bag.has(value):
		found.append("%s is %s, which is not one of %s" % [what, value, bag])
