extends TestCase
## The creature kit: recipes from seeds, the creature that builds itself from
## one, and its animation.

const FIRST_SEED: int = 0
const SEEDS: int = 300
const FRAME: float = 1.0 / 60.0


## Asks for a hand in the air and the hips up.
class Raise:
	extends CreatureMotion

	func apply(pose: CreaturePose, _creature: Creature, _delta: float) -> void:
		pose.hips.y += 0.2 * amount
		for hand: int in pose.hands.size():
			pose.hands[hand].y += 0.5 * amount


func test_every_seed_gives_a_creature_inside_the_ranges() -> void:
	var ranges: CreatureRanges = CreatureRanges.new()
	var built: int = 0
	for seed: int in range(FIRST_SEED, FIRST_SEED + SEEDS):
		var recipe: CreatureRecipe = CreatureMaker.random(seed)
		var problems: Array[String] = ranges.problems(recipe)
		if not problems.is_empty():
			check(false, "seed %d: %s" % [seed, ", ".join(problems)])
			continue
		var creature: Creature = Creature.new(recipe)
		add_child(creature)
		creature.position = Vector3(0.3, 0.0, 0.0)
		for frame: int in 4:
			creature.position.z -= 0.04
			creature.advance(FRAME)
		if creature.leg_count() != recipe.legs or creature.arm_count() != recipe.arms:
			check(false, "seed %d has the wrong number of limbs" % seed)
		if not _all_finite(creature):
			check(false, "seed %d put a part of itself nowhere" % seed)
		built += 1
		creature.free()
	eq(built, SEEDS, "every seed built and moved")


func test_the_same_seed_gives_the_same_creature() -> void:
	for seed: int in [1, 7, 42, 9001, -3]:
		var first: Dictionary = CreatureMaker.random(seed).to_dict()
		var again: Dictionary = CreatureMaker.random(seed).to_dict()
		check(first == again, "seed %d is the same twice" % seed)
	var one: Dictionary = CreatureMaker.random(1).to_dict()
	var two: Dictionary = CreatureMaker.random(2).to_dict()
	check(one != two, "neighbouring seeds are different creatures")
	eq(one["seed"], 1, "a recipe knows its seed")


func test_a_recipe_survives_being_written_down() -> void:
	var recipe: CreatureRecipe = CreatureMaker.random(77)
	var text: String = var_to_str(recipe.to_dict())
	var back: CreatureRecipe = CreatureRecipe.from_dict(str_to_var(text))
	var before: Dictionary = recipe.to_dict()
	var after: Dictionary = back.to_dict()
	eq(after.size(), before.size(), "everything came back")
	for key: String in before:
		# Text does not keep the last digit of every number.
		if before[key] is float:
			near(after[key], before[key], 0.000001, key)
		elif key != "segments" and key != "worn":
			eq(after[key], before[key], key)
	eq(back.segments.size(), recipe.segments.size(), "with its body")
	# Seed 77 wears two things: they come back too, sizes to the text's digits.
	eq(back.worn.size(), recipe.worn.size(), "and what it wears")
	for index: int in mini(back.worn.size(), recipe.worn.size()):
		eq(back.worn[index].kind, recipe.worn[index].kind, "item %d" % index)
		near(back.worn[index].size, recipe.worn[index].size, 0.000001, "its size")
	for index: int in recipe.segments.size():
		check(
			back.segments[index].size.is_equal_approx(recipe.segments[index].size),
			"segment %d has its size" % index
		)
		eq(back.segments[index].shape, recipe.segments[index].shape, "and its shape")


func test_narrowed_ranges_narrow_what_comes_out() -> void:
	var ranges: CreatureRanges = CreatureRanges.new()
	ranges.leg_counts = [3]
	ranges.eye_counts = [5]
	ranges.arm_counts = [0]
	ranges.leg_length = Vector2(0.9, 1.0)
	for seed: int in 40:
		var recipe: CreatureRecipe = CreatureMaker.random(seed, ranges)
		eq(recipe.legs, 3, "three legs")
		eq(recipe.eyes, 5, "five eyes")
		eq(recipe.arms, 0, "no arms")
		check(recipe.leg_length >= 0.9 and recipe.leg_length <= 1.0, "long legs")
		check(ranges.problems(recipe).is_empty(), "inside the narrowed ranges")
	ranges.leg_counts = [9]
	var usual: Array[String] = CreatureRanges.new().problems(CreatureMaker.random(1, ranges))
	check(not usual.is_empty(), "and the usual ranges notice an odd one out")


func test_the_player_is_a_humanoid_with_long_arms() -> void:
	var recipe: CreatureRecipe = PlayerBody.design()
	eq(recipe.legs, 2, "two legs")
	eq(recipe.arms, 2, "two arms")
	eq(recipe.eyes, 2, "two eyes")
	check(recipe.arm_length > recipe.leg_length * 1.4, "arms much longer than legs")
	near(recipe.skin.r, PlayerBody.SKIN.r, 0.001, "in the skin the hands at the gear use")


func test_feet_plant_and_step_when_it_walks() -> void:
	var creature: Creature = _stand(PlayerBody.design())
	var planted: Vector3 = creature.foot_position(0)
	near(planted.y, 0.0, 0.01, "a standing foot is on the floor")
	var lifted: Array[bool] = [false, false]
	var slid: float = 0.0
	var furthest: float = 0.0
	for frame: int in 90:
		var before: Array[Vector3] = [creature.foot_position(0), creature.foot_position(1)]
		var down: Array[bool] = [not creature.foot_lifted(0), not creature.foot_lifted(1)]
		creature.position.z -= 3.0 * FRAME
		creature.advance(FRAME)
		for leg: int in 2:
			lifted[leg] = lifted[leg] or creature.foot_lifted(leg)
			if down[leg] and not creature.foot_lifted(leg):
				slid = maxf(slid, before[leg].distance_to(creature.foot_position(leg)))
			var from_body: float = creature.foot_position(leg).distance_to(creature.global_position)
			furthest = maxf(furthest, from_body)
	check(lifted[0] and lifted[1], "both feet stepped")
	near(slid, 0.0, 0.001, "a foot on the floor stays where it was put")
	check(furthest < 1.6, "the feet keep up with the body (furthest %s)" % furthest)
	check(creature.walk > 0.8, "it knows it is walking")

	# Standing again, the feet come back under the body and stop.
	for frame: int in 60:
		creature.advance(FRAME)
	for leg: int in 2:
		var home: float = creature.foot_position(leg).distance_to(creature.global_position)
		check(home < 0.35, "foot %d is back under the body (%s away)" % [leg, home])
		check(not creature.foot_lifted(leg), "and on the floor")


func test_a_treadmill_walks_on_the_spot() -> void:
	var creature: Creature = _stand(CreatureMaker.random(3))
	creature.treadmill = Vector3(0.0, 0.0, -2.0)
	var lifted: bool = false
	for frame: int in 90:
		creature.advance(FRAME)
		lifted = lifted or creature.foot_lifted(0)
	check(lifted, "its feet step")
	near(creature.global_position.length(), 0.0, 0.0001, "and it has not moved")
	check(creature.walk > 0.4, "it counts as walking")


func test_a_motion_layers_on_top() -> void:
	var creature: Creature = _stand(PlayerBody.design())
	for frame: int in 30:
		creature.advance(FRAME)
	var crown: float = creature.crown().y
	var hand: float = creature.hand_position(0).y
	var motion: Raise = Raise.new()
	creature.add_motion(motion)
	for frame: int in 60:
		creature.advance(FRAME)
	check(creature.crown().y > crown + 0.15, "the motion lifted the body")
	check(creature.hand_position(0).y > hand + 0.5, "and the hands with it, and more")
	near(creature.pose.hips.y, 0.2, 0.0001, "the pose says what was asked")

	creature.remove_motion(motion)
	for frame: int in 90:
		creature.advance(FRAME)
	near(creature.crown().y, crown, 0.03, "without it the body is back")


func test_a_hand_reaches_as_far_as_it_must_and_comes_back() -> void:
	var creature: Creature = _stand(PlayerBody.design())
	for frame: int in 20:
		creature.advance(FRAME)
	var rest: Vector3 = creature.hand_position(1)
	var far: Vector3 = Vector3(1.0, 2.2, -2.5)
	check(far.distance_to(creature.global_position) > creature.recipe.arm_length * 2.0, "far")
	creature.reach(1, far)
	check(creature.is_reaching(1), "it is reaching")
	for frame: int in 12:
		creature.advance(FRAME)
	check(creature.hand_position(1).distance_to(far) < 0.08, "there in a fifth of a second")
	check(creature.hand_position(0).distance_to(far) > 1.0, "the other hand stays")
	creature.release(1)
	for frame: int in 120:
		creature.advance(FRAME)
	check(creature.hand_position(1).distance_to(rest) < 0.15, "let go, it hangs again")


func test_in_the_air_the_legs_let_go_and_landing_squashes() -> void:
	var creature: Creature = _stand(PlayerBody.design())
	for frame: int in 10:
		creature.advance(FRAME)
	var standing: float = creature.crown().y
	creature.airborne = true
	for frame: int in 20:
		creature.position.y += 0.05
		creature.advance(FRAME)
	check(creature.foot_lifted(0) and creature.foot_lifted(1), "both feet are off the floor")
	check(creature.foot_position(0).y > 0.4, "and have come up with the body")
	for frame: int in 10:
		creature.position.y -= 0.1
		creature.advance(FRAME)
	creature.airborne = false
	var lowest: float = standing
	for frame: int in 30:
		creature.advance(FRAME)
		lowest = minf(lowest, creature.crown().y)
	check(lowest < standing - 0.08, "landing squashes it (%s to %s)" % [standing, lowest])
	for frame: int in 90:
		creature.advance(FRAME)
	near(creature.crown().y, standing, 0.03, "and it stands up again")
	check(not creature.foot_lifted(0), "on its feet")


func test_sitting_lowers_it_onto_the_seat() -> void:
	var creature: Creature = _stand(PlayerBody.design())
	for frame: int in 10:
		creature.advance(FRAME)
	creature.seat_height = 0.2
	creature.seated = true
	for frame: int in 90:
		creature.advance(FRAME)
	var hips: float = (creature.crown() - Vector3(0.0, creature.recipe.body_height(), 0.0)).y
	near(hips, 0.2, 0.04, "the hips rest on the seat")
	check(creature.foot_lifted(0), "the feet are not standing")


func test_it_is_never_still() -> void:
	var creature: Creature = _stand(CreatureMaker.random(5))
	var crowns: Array[float] = []
	for frame: int in 240:
		creature.advance(FRAME)
		crowns.append(creature.crown().y)
	check(crowns.max() - crowns.min() > 0.002, "standing, it breathes")


func _stand(recipe: CreatureRecipe) -> Creature:
	var creature: Creature = Creature.new(recipe)
	creature.self_driven = false
	add_child(creature)
	creature.settle()
	return creature


## Whether every part of a creature is somewhere: no NaN, nothing flung off.
func _all_finite(creature: Creature) -> bool:
	var todo: Array[Node] = [creature]
	while not todo.is_empty():
		var node: Node = todo.pop_back()
		todo.append_array(node.get_children())
		var spatial: Node3D = node as Node3D
		if spatial == null:
			continue
		var at: Vector3 = spatial.global_position
		if not at.is_finite() or at.length() > 50.0:
			return false
		if not spatial.global_basis.x.is_finite():
			return false
	return true
