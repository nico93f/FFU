class_name ChoirHead
extends GearPart
## One of the Mouth Choir's five singers (iteration 16, package G): an alien
## head built from the creature kit's blobs and eyes (`CreatureParts`), as
## the guests are, with a big mouth that opens with its voice and takes the
## vowel's shape, a tongue in it, and eyes half shut while it sings. A part
## of the instrument too: clicked, it sings its note alone.
##
## Its origin is the middle of its foot, on the riser; it is built facing -Z
## (as a creature faces) and turned by `aim` towards the glass, or up at the
## player while they sit at the choir. It moves in snaps, as Big Walk's
## people do: the mouth opens at once on a note and closes a little slower,
## the head jerks back as a note starts and settles without overshoot.
##
## What it sings is the choir's to say, once a frame (`sing`); this only
## shows it.

## How each looks: the blob, its size (across, up, deep), its colour, how
## many eyes (1 or 2), whether an eye stands on a stalk, a taper (a gourd).
const LOOKS: Array[Array] = [
	[CreatureRecipe.Shape.BALL, Vector3(0.2, 0.22, 0.18), Color(0.5, 0.82, 0.24), 2, false, 0.0],
	[CreatureRecipe.Shape.PILL, Vector3(0.14, 0.29, 0.14), Color(1.0, 0.42, 0.68), 1, false, 0.0],
	[CreatureRecipe.Shape.BOX, Vector3(0.19, 0.19, 0.16), Color(0.3, 0.8, 0.95), 2, true, 0.0],
	[CreatureRecipe.Shape.BALL, Vector3(0.23, 0.19, 0.19), Color(1.0, 0.6, 0.22), 2, false, 0.0],
	[CreatureRecipe.Shape.PILL, Vector3(0.16, 0.26, 0.15), Color(0.66, 0.46, 0.96), 1, false, 0.35],
]
const DARK: Color = Color(0.09, 0.02, 0.06)
const TONGUE: Color = Color(1.0, 0.42, 0.5)
const EYE_WHITE: Color = Color(0.97, 0.96, 0.92)
const EYE_DARK: Color = Color(0.04, 0.03, 0.08)
const GLOW: float = 0.18
## The mouth's shape for each vowel, A E I O U, across and up, as shares of
## its size: ah wide open, eh wide and lower, ee a grin, oh round, oo a small
## round pout. Between two vowels the share of the way.
const SHAPES: Array[Vector2] = [
	Vector2(1.0, 1.0),
	Vector2(1.18, 0.58),
	Vector2(1.34, 0.28),
	Vector2(0.74, 0.88),
	Vector2(0.46, 0.56)
]
## How far forward the lips push out for each vowel (oh and oo pout).
const POUT: Array[float] = [0.0, 0.0, 0.0, 0.25, 0.55]
## Shut, the mouth is a line this share of its height.
const SHUT: float = 0.1
## How fast the mouth opens and shuts (a share a second, as an ease).
const OPENS: float = 38.0
const SHUTS: float = 14.0
## A note starting: how far the head jerks back (radians) and up (metres),
## and how long that takes to settle (seconds).
const JERK: float = 0.22
const HOP: float = 0.018
const SETTLE: float = 0.22
## The wobble in a held note's mouth: how fast (Hz) and how much.
const VIBRATO: float = 5.6
const WOBBLE: float = 0.07
## How far the heads sway with the beat while singing (radians).
const SWAY: float = 0.07
## How fast the head turns to where it looks (an ease, a share a second):
## a snap, as Big Walk's arms.
const TURNS: float = 16.0
## Asleep (MOUTHS has it quiet): sunk this far and drooped this much.
const SUNK: float = 0.012
const DROOP: float = 0.18

## Which of the five, 0 at the player's left.
var number: int = 0
## How far it sings now, 0 to 1: the mouth's opening.
var open: float = 0.0
## Whether it sleeps: eyes shut, quiet (fewer MOUTHS than heads).
var asleep: bool = false

var _turn: Node3D
var _head: MeshInstance3D
var _mouth: MeshInstance3D
var _tongue: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _stalk: MeshInstance3D = null
var _stalk_eye: MeshInstance3D = null
var _size: Vector3
## The mouth's size at ah fully open, and where it sits on the face.
var _mouth_size: Vector3
var _mouth_at: Vector3
var _pop: float = 0.0
var _clock: float = 0.0
var _lid: float = -1.0
var _blink_in: float = 2.0
var _blink: float = -1.0
var _wide: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _scale: float = 1.0
## What was last set of the head's turn (its three angles and its lift) and
## of the mouth's shape (across, up, pout): set again only when it moves.
var _turned: Vector4 = Vector4(INF, 0.0, 0.0, 0.0)
var _shaped: Vector4 = Vector4(INF, 0.0, 0.0, 0.0)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(which: int) -> void:
	number = which
	id = "head:%d" % which
	var look: Array = LOOKS[which]
	_size = look[1]
	_rng.seed = 911 + which * 77
	_blink_in = _rng.randf_range(0.5, 3.0)
	_turn = Node3D.new()
	add_child(_turn)
	_head = CreatureParts.blob(look[0], _size, look[2], GLOW, look[5])
	_head.position.y = _size.y * 0.5
	_turn.add_child(_head)
	_build_face(look)
	hit = AABB(Vector3(-_size.x / 2.0, 0.0, -_size.z / 2.0), _size).grow(0.01)
	touch = Vector3(0.0, _size.y * 0.55, -_size.z * 0.5)
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One frame of it: how far it sings (`voice`, 0 to 1), a note starting on it
## (`starts`), the vowel (0 A to 4 U), where it looks (yaw about the up, pitch
## back, radians: 0, 0 is towards the glass), the beat's phase (it sways),
## and how big the choir is (`grown`, 1 the middle size).
func sing(
	voice: float, starts: bool, vowel: float, aim: Vector2, beat: float, grown: float, delta: float
) -> void:
	_clock += delta
	if starts:
		_pop = 1.0
	_pop = maxf(_pop - delta / SETTLE, 0.0)
	var wanted: float = voice
	if voice > 0.0:
		wanted = clampf(voice + _pop * 0.3, 0.0, 1.0)
	var rate: float = OPENS if wanted > open else SHUTS
	open = lerpf(open, wanted, 1.0 - exp(-rate * delta))
	if open < 0.002:
		open = 0.0
	var ease: float = 1.0 - exp(-TURNS * delta)
	_yaw = lerpf(_yaw, aim.x, ease)
	_pitch = lerpf(_pitch, aim.y, ease)
	_scale = lerpf(_scale, grown, ease)
	var jerk: float = _pop * _pop
	var droop: float = DROOP if asleep else 0.0
	var sway: float = SWAY * open * sin(TAU * (beat + number * 0.2))
	# Built facing -Z: a turn about X by a positive angle lifts the face. Set
	# once, and only when it moved: setting a transform tells every node under
	# it (`src/CLAUDE.md`).
	var turned: Vector4 = Vector4(
		_pitch + jerk * JERK - droop, _yaw, sway, jerk * HOP - (SUNK if asleep else 0.0)
	)
	if not turned.is_equal_approx(_turned):
		_turned = turned
		_turn.transform = Transform3D(
			Basis.from_euler(Vector3(turned.x, turned.y, turned.z)), Vector3(0.0, turned.w, 0.0)
		)
	if not is_equal_approx(scale.x, _scale):
		scale = Vector3.ONE * _scale
	_shape_mouth(vowel)
	_light_eyes(delta)


## The note it sings, for the line under the hint: shown by the choir.
func says() -> String:
	return "SINGER %d" % (number + 1)


func _hover_changed() -> void:
	if hovered:
		_wide = 1.0


func _build_face(look: Array) -> void:
	var front: float = -_size.z * 0.5
	var eyes: int = look[3]
	var radius: float = 0.034 if eyes == 2 else 0.046
	for index: int in eyes:
		var across: float = 0.0 if eyes == 1 else (index - 0.5) * _size.x * 0.42
		var eye: MeshInstance3D = CreatureParts.eye(
			radius, EYE_WHITE, EYE_DARK, look[2], 0.45, GLOW
		)
		var up: float = _size.y * (0.74 if eyes == 1 else 0.68)
		eye.position = Vector3(across, up, front * 0.82)
		_turn.add_child(eye)
		_eyes.append(eye)
	if look[4]:
		# An eye on a stalk out of the top, as some guests have.
		_stalk = CreatureParts.noodle(look[2], GLOW)
		_turn.add_child(_stalk)
		var root: Vector3 = Vector3(0.0, _size.y * 0.95, 0.0)
		var tip: Vector3 = Vector3(0.0, _size.y * 0.95 + 0.11, -0.005)
		CreatureParts.bend(_stalk, root, tip, Vector3.BACK, 0.12, 0.009, 1.0, 0.004)
		_stalk_eye = CreatureParts.eye(0.03, EYE_WHITE, EYE_DARK, look[2], 0.5, GLOW)
		_stalk_eye.position = tip + Vector3(0.0, 0.02, 0.0)
		_turn.add_child(_stalk_eye)
		_eyes.append(_stalk_eye)
	# The mouth: a dark ball sunk most of the way into the face (as the kit's
	# mouths are), and a tongue in the bottom of it.
	var wide: float = minf(_size.x * 0.62, 0.13)
	_mouth_size = Vector3(wide, wide * 0.78, wide * 0.5)
	_mouth_at = Vector3(0.0, _size.y * (0.34 if eyes == 1 else 0.36), front * 0.86)
	_mouth = CreatureParts.blob(CreatureRecipe.Shape.BALL, _mouth_size, DARK, 0.0)
	_turn.add_child(_mouth)
	_tongue = CreatureParts.blob(CreatureRecipe.Shape.BALL, _mouth_size * 0.5, TONGUE, 0.1)
	_turn.add_child(_tongue)
	_shape_mouth(0.0)


## The mouth as open as it sings, in the vowel's shape; a little wobble on a
## held note, as a singer's.
func _shape_mouth(vowel: float) -> void:
	var at: float = clampf(vowel, 0.0, SHAPES.size() - 1.0)
	var low: int = mini(floori(at), SHAPES.size() - 2)
	var share: float = at - low
	var shape: Vector2 = SHAPES[low].lerp(SHAPES[low + 1], share)
	var pout: float = lerpf(POUT[low], POUT[low + 1], share)
	var wobble: float = 1.0 + WOBBLE * open * (1.0 - _pop) * sin(TAU * VIBRATO * _clock)
	var tall: float = lerpf(SHUT, shape.y * wobble, open)
	var across: float = lerpf(shape.x * 0.8, shape.x, open)
	var shaped: Vector4 = Vector4(across, tall, pout * open, 0.0)
	if shaped.is_equal_approx(_shaped):
		return
	_shaped = shaped
	var size: Vector3 = Vector3(_mouth_size.x * across, _mouth_size.y * tall, _mouth_size.z)
	var lips: Vector3 = _mouth_at + Vector3(0.0, 0.0, -pout * open * 0.02)
	_mouth.transform = Transform3D(Basis.from_scale(size), lips)
	var tongue: bool = open > 0.15
	if _tongue.visible != tongue:
		_tongue.visible = tongue
	if tongue:
		var under: Vector3 = lips + Vector3(0.0, -size.y * 0.3, -size.z * 0.12)
		_tongue.transform = Transform3D(
			Basis.from_scale(Vector3(size.x * 0.62, size.y * 0.4, size.z * 0.9)), under
		)


## The eyes: shut asleep, half shut while singing (as the design has the
## choir), wide for a moment when poked, a blink now and then.
func _light_eyes(delta: float) -> void:
	_wide = maxf(_wide - delta * 1.5, 0.0)
	_blink_in -= delta
	if _blink_in <= 0.0 and _blink < 0.0:
		_blink = 0.0
		_blink_in = _rng.randf_range(1.5, 4.5)
	var shut: float = 0.0
	if _blink >= 0.0:
		_blink += delta / 0.14
		shut = sin(minf(_blink, 1.0) * PI)
		if _blink >= 1.0:
			_blink = -1.0
	var lid: float = 0.55 * smoothstep(0.1, 0.6, open)
	lid = maxf(lid, shut)
	if asleep:
		lid = 1.0
	lid = maxf(lid - _wide, 0.0)
	if absf(lid - _lid) > 0.01:
		_lid = lid
		for eye: MeshInstance3D in _eyes:
			eye.set_instance_shader_parameter(CreatureParts.LID, lid)
