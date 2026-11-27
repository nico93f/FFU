class_name PlayerBody
extends Creature
## The player's body: a `Creature` from one fixed recipe, written here by
## hand. A pear in shorts on short bandy legs, a wide head with headphones on
## it, and two long noodle arms that end in big hands, because the hands are
## what this character is for.
##
## `Player` moves it and tells it what is going on (`airborne`, `seated`);
## everything else is the creature's own animation. Origin at the feet, facing
## -Z.

const SKIN: Color = Color(1.0, 0.48, 0.2)
const SHORTS: Color = Color(0.09, 0.3, 0.45)
const TRIM: Color = Color(1.0, 0.9, 0.62)
## What its shoes are painted with: the hands and feet at the instruments
## (`GearHands`) take their colours from here.
const SHOE: Color = TRIM
## How high the top of the booth's stool is.
const STOOL: float = 0.5

## What the player wears (`Item`): nothing, unless something says otherwise
## before the body is made. `--player-wear=TOP_HAT:METALLIC` on the command
## line (`tools/shot.sh --arg player-wear=top_hat:metallic`) puts that on.
static var wearing: Array[Item] = _from_command_line()


## Seated at the booth, the hands hover over the groovebox and tap on
## alternate steps of the song.
class BoothHands:
	extends CreatureMotion

	func apply(pose: CreaturePose, creature: Creature, delta: float) -> void:
		amount = move_toward(amount, 1.0 if creature.seated else 0.0, delta * 4.0)
		if amount <= 0.0:
			return
		for hand: int in mini(pose.hand_goals.size(), 2):
			var side: float = -1.0 if hand == 0 else 1.0
			var tap: float = 0.0
			if Music.playing and Music.step % 2 == hand:
				tap = sin(fposmod(Music.beat_phase * 4.0, 1.0) * PI) * 0.09
			pose.reach(hand, Vector3(side * 0.27, 1.2 - tap, -0.74), amount)
		pose.pitch += 0.12 * amount


func _init() -> void:
	super(design())
	self_driven = false
	add_motion(BeatBob.new())
	var hands: BoothHands = BoothHands.new()
	hands.amount = 0.0
	add_motion(hands)
	seat_height = STOOL


static func design() -> CreatureRecipe:
	var made: CreatureRecipe = CreatureRecipe.new()
	var belly: CreatureRecipe.Segment = CreatureRecipe.Segment.new()
	belly.size = Vector3(0.62, 0.8, 0.54)
	belly.taper = 0.3
	belly.split = 0.4
	var head: CreatureRecipe.Segment = CreatureRecipe.Segment.new()
	head.size = Vector3(0.6, 0.46, 0.48)
	head.sink = 0.32
	made.segments = [belly, head]
	made.skin = SKIN
	made.second = SHORTS
	made.accent = TRIM
	made.glow = 0.5

	made.legs = 2
	made.leg_length = 0.5
	made.leg_radius = 0.042
	made.stand = 0.84
	made.stance = 0.62
	made.knees = 0.8
	made.foot = Vector3(0.2, 0.12, 0.34)
	made.foot_paint = CreatureRecipe.Paint.ACCENT

	made.arms = 2
	made.arm_length = 0.86
	made.arm_radius = 0.034
	made.hand_radius = 0.11
	made.arm_segment = 0
	made.arm_height = 0.5

	made.eyes = 2
	made.eye_radius = 0.1
	made.eye_spread = 0.52
	made.eye_height = 0.42
	made.eye_pop = 0.9
	made.pupil = 0.4
	made.derp = 0.08
	made.headphones = true

	made.bounce = 1.2
	made.floppy = 1.3
	made.swagger = 1.0
	for item: Item in wearing:
		made.worn.append(item.copy())
	return made


## Items from words: "TOP_HAT:METALLIC", several joined by commas. A finish
## left out is plain.
static func wearing_from(words: String) -> Array[Item]:
	var found: Array[Item] = []
	for one: String in words.to_upper().split(",", false):
		var parts: PackedStringArray = one.split(":")
		if Item.Kind.has(parts[0]):
			var how: String = parts[1] if parts.size() > 1 else "SOLID"
			var made: Item = ItemMaker.make(Item.Kind[parts[0]], Item.Finish.get(how, 0), 3)
			# A pattern's name is that pattern.
			if Item.Pattern.has(how):
				made.finish = Item.Finish.PATTERN
				made.pattern = Item.Pattern[how]
			found.append(made)
	return found


static func _from_command_line() -> Array[Item]:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--player-wear="):
			return wearing_from(arg.trim_prefix("--player-wear="))
	return []
