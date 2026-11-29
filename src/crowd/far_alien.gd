class_name FarAlien
extends RefCounted
## One alien as the graphics card dances it when it is far away (`FarCrowd`,
## `shaders/far_crowd.glsl`): the numbers of its body and its dance, and
## every part of it as it stands at rest, read off the real thing once.
##
## Made from an `Alien` that is built and has stood still for a moment:
## every blob, noodle and eye is found among its nodes, with where it is
## against the segment it hangs from and how it is painted. Arms and legs are
## kept as what they are made of (shoulder, hip, foot), because the card
## lays them anew every frame as `Creature` does.
##
## The layout of what is written here is the one `far_crowd.glsl` reads:
## change both together.

## Which MultiMesh a part is drawn by: the blob shapes (as
## `CreatureRecipe.Shape`), then noodles, eyes, and the rings of what is
## worn (hoops, halos).
enum Kind { BALL, PILL, BOX, DRUM, NOODLE, EYE, RING }

## Numbers an alien takes in the card's buffer of aliens (vec4 each), and a
## part in its buffer of parts. Of an alien's: 0 its spot (not read), 1 to
## 16 its body, 17 to 22 its dance, 23 to 25 what its dance is worked out
## with, 26 and 27 its figures (see `_read_numbers`).
const ALIEN_VEC4: int = 28
const PART_VEC4: int = 6
const KINDS: int = 7
## A part's role (see `far_crowd.glsl`): 0 to 3 a segment of the body (and
## whatever hangs off it), then these.
const ROLE_MOUTH: int = 4
const ROLE_EYE: int = 5
const ROLE_HAND: int = 8
const ROLE_ARM: int = 9
const ROLE_FOOT: int = 10
const ROLE_LEG: int = 11
## The most the card can dance: bigger bodies stay nodes of their own.
const SEGMENTS_MOST: int = 4
const ARMS_MOST: int = 4
const LEGS_MOST: int = 6
## The ball an alien dances inside (row 14, for leaving out who is not in
## the picture, iteration 9's package F): half its height, its arms at full
## stretch (`ARM_STRETCH` in the card's dance) and a margin, round its
## middle.
const ARM_REACH: float = 1.7
const BALL_MARGIN: float = 0.3

## Whether the card can dance this one at all.
var fits: bool = false
## Its numbers, `ALIEN_VEC4` × 4 floats.
var numbers: PackedFloat32Array = PackedFloat32Array()
## Its parts, `PART_VEC4` × 4 floats each; the alien's index and the part's
## place in its MultiMesh are filled in by `FarCrowd`.
var parts: PackedFloat32Array = PackedFloat32Array()
## Which MultiMesh each part is drawn by.
var kinds: PackedInt32Array = PackedInt32Array()
## How many parts of each kind.
var counts: PackedInt32Array = PackedInt32Array()


## Read an alien that is built and standing at rest.
static func read(alien: Alien) -> FarAlien:
	var made: FarAlien = FarAlien.new()
	made.counts.resize(KINDS)
	made.counts.fill(0)
	var recipe: CreatureRecipe = alien.recipe
	if (
		recipe.segments.size() > SEGMENTS_MOST
		or alien.arm_count() > ARMS_MOST
		or alien.leg_count() > LEGS_MOST
		or alien._body == null
	):
		return made
	made.fits = true
	made._read_numbers(alien)
	made._read_parts(alien)
	return made


## A figure's moves (a groove, arms and a head) as the one number
## `far_crowd.glsl` unpacks.
static func packed_figure(moves: Vector3i) -> float:
	return float(moves.x + 32 * moves.y + 1024 * moves.z)


## A colour as one number: eight bits a channel, as it is written down
## (sRGB). The far shaders unpack it.
static func pack(color: Color) -> float:
	return float(color.r8 * 65536 + color.g8 * 256 + color.b8)


func _read_numbers(alien: Alien) -> void:
	var recipe: CreatureRecipe = alien.recipe
	var style: DanceStyle = alien.style
	var dance: Dance = alien.dance
	var values: Array[Vector4] = []
	values.resize(ALIEN_VEC4)
	values.fill(Vector4.ZERO)
	values[0] = Vector4(alien.home.x, alien.home.y, alien.home.z, alien.home_yaw)
	values[1] = Vector4(recipe.hip_height(), recipe.segments.size(), recipe.bounce, recipe.floppy)
	var joints: Vector4 = Vector4.ZERO
	for index: int in alien._joints.size():
		joints[index] = alien._joints[index]
	values[2] = joints
	var support: Vector3 = Vector3.ZERO
	for leg: CreatureBuild.Leg in alien._legs:
		support += leg.home
	if not alien._legs.is_empty():
		support /= alien._legs.size()
	var half: float = maxf(recipe.segments[0].size.x * 0.5, 0.05)
	values[3] = Vector4(recipe.swagger, recipe.twitchy, half, support.x)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = recipe.seed * 6151 + 29
	values[4] = Vector4(support.z, recipe.lid, recipe.derp, rng.randf_range(0.5, 4.0))
	var arm_segment: int = clampi(recipe.arm_segment, 0, recipe.segments.size() - 1)
	values[5] = Vector4(alien.arm_count(), recipe.arm_length, recipe.hand_radius, arm_segment)
	for index: int in alien._arms.size():
		var arm: CreatureBuild.Arm = alien._arms[index]
		values[6 + index] = Vector4(arm.shoulder.x, arm.shoulder.y, arm.shoulder.z, arm.side)
		values[10 + index] = Vector4(arm.hang.x, arm.hang.y, arm.hang.z, arm.offset)
	# And the ball it dances inside, for whether it is in the picture: how
	# high its middle is and how far round it reaches, its arms flung out.
	values[14] = Vector4(
		alien.leg_count(),
		recipe.leg_length,
		alien.tall * 0.5,
		alien.tall * 0.5 + recipe.arm_length * ARM_REACH + BALL_MARGIN
	)
	for index: int in alien._legs.size():
		var at: int = 15 + index / 4
		values[at][index % 4] = alien._legs[index].side
	# The sizes as its skill makes them (`Dance._big`).
	var big: float = dance._big
	values[17] = Vector4(style.ear, style.lazy, style.punch, style.crouch)
	values[18] = Vector4(
		style.groove, style.groove_beats, style.groove_late, style.groove_size * big
	)
	values[19] = Vector4(style.arms, style.arms_beats, style.arms_late, style.arms_size)
	values[20] = Vector4(style.head, style.head_beats, style.head_late, style.head_size * big)
	values[21] = Vector4(
		style.accent, style.accent_bars, style.accent_beat, style.accent_size * big
	)
	var poses: int = 0
	for step: int in mini(style.poses.size(), 8):
		poses |= (style.poses[step] & 3) << (step * 2)
	values[22] = Vector4(style.sing, style.way, style.hand, poses)
	values[23] = Vector4(dance._room, dance._hop, dance._lift, dance._wide)
	values[24] = Vector4(dance._deep, dance._reach, dance._leap_time, dance.leap_height)
	values[25] = Vector4(
		dance._shiver, recipe.seed % 100000, rng.randf_range(0.0, 20.0), rng.randf_range(0.3, 2.5)
	)
	# A good dancer's figures (`DanceStyle.figure_at`): how many, every how
	# many bars, which it starts on; the second to the fourth, each packed
	# as groove + 32 x arms + 1024 x head; and how crisp it is and how far
	# its hands get.
	values[26] = Vector4(style.moves, style.change_bars, style.start(), dance._crisp)
	var figures: Vector4 = Vector4(0.0, 0.0, 0.0, dance._reaches)
	for index: int in range(1, DanceStyle.FIGURES):
		figures[index - 1] = packed_figure(style.figure(index))
	values[27] = figures
	numbers.resize(ALIEN_VEC4 * 4)
	for index: int in ALIEN_VEC4:
		for channel: int in 4:
			numbers[index * 4 + channel] = values[index][channel]


func _read_parts(alien: Alien) -> void:
	var face: int = alien._pivots.size() - 1
	for segment: int in alien._pivots.size():
		for child: Node in alien._pivots[segment].get_children():
			var part: GeometryInstance3D = child as GeometryInstance3D
			if part == null:
				continue
			var role: int = segment
			if part == alien._mouth:
				role = ROLE_MOUTH
			elif alien._eyes.has(part):
				var side: float = alien._eye_sides[alien._eyes.find(part)]
				role = ROLE_EYE + 1 + int(signf(side))
			var rest: Transform3D = part.transform
			if part == alien._mouth:
				rest = Transform3D(Basis.from_scale(alien._mouth_size), part.position)
			_add_rigid(part, role, rest)
	var recipe: CreatureRecipe = alien.recipe
	for index: int in alien._arms.size():
		var arm: CreatureBuild.Arm = alien._arms[index]
		_add(
			_kind_of(arm.hand),
			ROLE_HAND,
			[Vector4(index, recipe.hand_radius * 2.0, 0.0, 0.0), Vector4.ZERO, Vector4.ZERO],
			_color_of(arm.hand),
			_custom_of(arm.hand)
		)
		_add(
			Kind.NOODLE,
			ROLE_ARM,
			[Vector4(index, recipe.arm_radius, 0.0, 0.0), Vector4.ZERO, Vector4.ZERO],
			_color_of(arm.noodle),
			Vector4.ZERO
		)
	var knee: Vector3 = Vector3(0.0, 0.0, -1.0).lerp(Vector3(1.0, 0.0, -0.15), recipe.knees)
	for index: int in alien._legs.size():
		var leg: CreatureBuild.Leg = alien._legs[index]
		var home: Vector4 = Vector4(leg.home.x, leg.home.y, leg.home.z, 0.0)
		_add(
			_kind_of(leg.foot),
			ROLE_FOOT,
			[
				Vector4(index, 0.0, 0.0, 0.0),
				home,
				Vector4(recipe.foot.x, recipe.foot.y, recipe.foot.z, 0.0)
			],
			_color_of(leg.foot),
			_custom_of(leg.foot)
		)
		var out: float = leg.side if leg.side != 0.0 else 1.0
		_add(
			Kind.NOODLE,
			ROLE_LEG,
			[
				Vector4(index, knee.x * out, knee.z, 0.0),
				Vector4(leg.hip.x, leg.hip.y, leg.hip.z, 0.0),
				home
			],
			_color_of(leg.noodle),
			Vector4(recipe.leg_length, recipe.leg_radius, 0.0, recipe.foot.y)
		)


## A part that keeps its place against the segment it hangs from.
func _add_rigid(part: GeometryInstance3D, role: int, rest: Transform3D) -> void:
	var rows: Array[Vector4] = []
	for row: int in 3:
		rows.append(
			Vector4(rest.basis[0][row], rest.basis[1][row], rest.basis[2][row], rest.origin[row])
		)
	_add(_kind_of(part), role, rows, _color_of(part), _custom_of(part))


func _add(kind: int, role: int, rows: Array, color: Vector4, custom: Vector4) -> void:
	var values: Array[Vector4] = [
		rows[0], rows[1], rows[2], color, custom, Vector4(0.0, role, kind, 0.0)
	]
	for value: Vector4 in values:
		for channel: int in 4:
			parts.append(value[channel])
	kinds.append(kind)
	counts[kind] += 1


func _kind_of(part: GeometryInstance3D) -> int:
	var shader: Shader = (part.material_override as ShaderMaterial).shader
	if shader == CreatureParts.EYE_SHADER:
		return Kind.EYE
	if shader == CreatureParts.NOODLE_SHADER:
		return Kind.NOODLE
	var mesh: Mesh = (part as MeshInstance3D).mesh
	if mesh == CreatureParts.ring_mesh():
		return Kind.RING
	for shape: int in 4:
		if CreatureParts._blob_mesh(shape) == mesh:
			return shape
	return Kind.BALL


## A part's paint, as its far shader wants it in COLOR. A noodle that is
## part of something worn has its finish in the glow, sixteens of it
## (`far_noodle`).
func _color_of(part: GeometryInstance3D) -> Vector4:
	var glow: float = _param(part, CreatureParts.GLOW, 0.3)
	if _kind_of(part) == Kind.NOODLE:
		glow += 16.0 * roundf(float(_param(part, CreatureParts.FINISH, 0.0)))
	if _kind_of(part) == Kind.EYE:
		return Vector4(
			pack(_param(part, CreatureParts.WHITE, Color.WHITE)),
			pack(_param(part, CreatureParts.DARK, Color(0.05, 0.04, 0.08))),
			pack(_param(part, CreatureParts.SKIN, Color(1.0, 0.5, 0.2))),
			glow
		)
	var tint: Color = _param(part, CreatureParts.TINT, Color(1.0, 0.5, 0.2))
	tint = tint.srgb_to_linear()
	return Vector4(tint.r, tint.g, tint.b, glow)


## What else its far shader wants, in INSTANCE_CUSTOM. A blob or ring that
## is part of something worn has no split: in its place, below -2, its
## finish and spin (`worn_code`), and its second colour where the colour
## below a split would be.
func _custom_of(part: GeometryInstance3D) -> Vector4:
	match _kind_of(part):
		Kind.EYE:
			return Vector4(0.0, 0.0, 0.0, _param(part, CreatureParts.PUPIL, 0.86))
		Kind.NOODLE:
			return _param(part, CreatureParts.SHAPE, Vector4(0.0, 1.0, 0.05, 1.0))
	var split: float = _param(part, CreatureParts.SPLIT, -1.0)
	var look: float = _param(part, CreatureParts.FINISH, 0.0)
	if look > 0.5:
		split = worn_code(look, _param(part, CreatureParts.SPIN, 0.0))
	return Vector4(
		_param(part, CreatureParts.TAPER, 0.0),
		split,
		pack(_param(part, CreatureParts.TINT_LOW, Color(0.2, 0.5, 0.6))),
		_param(part, CreatureParts.FACETS, 0.0)
	)


## A worn part's finish (`CreatureParts.look`) and how many whirls it turns
## (`CreatureParts.SPIN`, -8 to 7), in the one number `far_blob` reads where
## a split would be: -(2 + look + 64 x (spin + 8)).
static func worn_code(look: float, spin: float) -> float:
	return -(2.0 + roundf(look) + 64.0 * (clampf(roundf(spin), -8.0, 7.0) + 8.0))


## A shader parameter set on a part, or what its shader has if none was.
static func _param(part: GeometryInstance3D, name: StringName, otherwise: Variant) -> Variant:
	var value: Variant = part.get_instance_shader_parameter(name)
	return otherwise if value == null else value
