class_name LabAlien
extends Creature
## An alien on the lab's stage: a `Creature` from a design's body, with its
## dance (`Dance`) from the design's dance, that stands, walks on the spot or
## dances to whatever `Music` plays. It jumps and turns when its dance says
## so, as a guest at the party does (`Alien`), but has no spot to go back to
## and nobody to notice.

enum Mode { STAND, WALK, DANCE }

## How fast it walks on the spot.
const WALK_SPEED: float = 1.6
const TURN_SPEED: float = 9.0

var design: AlienDesign
var dance: Dance
var mode: Mode = Mode.STAND
## Which way it faces when it is not turning for its dance.
var facing: float = PI

var _turned: float = 0.0
var _floor: Vector3


func _init(from: AlienDesign) -> void:
	super(from.recipe())
	design = from
	self_driven = false
	dance = Dance.new(from.style(), recipe)


## Put it here, facing `yaw`, at rest.
func place(at: Vector3, yaw: float) -> void:
	_floor = at
	facing = yaw
	_turned = 0.0
	position = at
	rotation = Vector3(0.0, yaw, 0.0)
	settle()


func set_mode(to: Mode) -> void:
	mode = to
	treadmill = Vector3(0.0, 0.0, -WALK_SPEED) if to == Mode.WALK else Vector3.ZERO
	if to == Mode.DANCE:
		add_motion(dance)
	else:
		remove_motion(dance)
		airborne = false
		position = _floor
		_turned = 0.0
		rotation.y = facing


## How wide and how tall it is as it stands: its hands and feet as they are
## now, its body, and what sticks up out of its head. Settle it somewhere
## first.
func footprint() -> Vector2:
	var middle: Vector3 = global_position
	var half: float = 0.0
	for segment: CreatureRecipe.Segment in recipe.segments:
		half = maxf(half, segment.size.x * 0.5 * (1.0 + absf(segment.taper)))
	for hand: int in arm_count():
		var out: Vector3 = hand_position(hand) - middle
		half = maxf(half, Vector2(out.x, out.z).length() + recipe.hand_radius)
	for leg: int in leg_count():
		var out: Vector3 = foot_position(leg) - middle
		half = maxf(half, Vector2(out.x, out.z).length() + recipe.foot.z * 0.5)
	var top: float = maxf(recipe.height(), crown().y)
	var head: float = recipe.segments[-1].size.x
	if recipe.eye_layout == CreatureRecipe.EyeLayout.STALKS:
		top += recipe.stalk + recipe.eye_radius
	if recipe.antennae > 0:
		top += recipe.antenna_length * 0.8 + recipe.bobble
	if recipe.ears == CreatureRecipe.Ears.HORNS:
		top += recipe.ear_size * 0.6
	# And whatever it wears: a top hat, a halo over its antennae.
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var part: GeometryInstance3D = node as GeometryInstance3D
		var look: Variant = part.get_instance_shader_parameter(CreatureParts.FINISH)
		if look != null and float(look) > 0.5:
			var up: float = part.global_transform.basis.get_scale().y * 0.5
			top = maxf(top, part.global_position.y - middle.y + up)
	return Vector2(half * 2.0, top + head * 0.05)


## How brightly the party's glow (`crowd_glow`) lights it: 1 as a guest, 0
## as the player.
func set_shine(amount: float) -> void:
	for part: GeometryInstance3D in _glowing:
		part.set_instance_shader_parameter(CreatureParts.SHINE, amount)


func update(delta: float) -> void:
	if mode == Mode.DANCE:
		var up: float = 0.0
		if dance.leap >= 0.0:
			up = 4.0 * dance.leap * (1.0 - dance.leap) * dance.leap_height
			_turned = dance.turn
		else:
			_turned = lerpf(wrapf(_turned, -PI, PI), dance.turn, 1.0 - exp(-TURN_SPEED * delta))
		airborne = up > 0.0
		position = _floor + Vector3(0.0, up, 0.0)
		rotation.y = facing + _turned
	advance(delta)
