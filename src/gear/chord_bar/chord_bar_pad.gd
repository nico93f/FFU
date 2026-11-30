class_name ChordBarPad
extends GearPart
## One of the Chord Bar's seven chord buttons: a fat soft cap the size of a
## palm, in its chord's colour (`Chord.COLORS`), with the chord's number big
## on it and under the number its word for how the chord feels. It sits in a
## dark well on the bar.
##
## It is slapped, not pressed: a hand comes down on it flat, fingers spread
## (`palm`, and four more places for the fingers, `spots`, which the Chord
## Bar holds down with it), the cap squashes and bulges, and when it is let
## go it springs back up past where it rests and wobbles there a moment.
##
## Since iteration 15's package F its far half is a little screen (`ChordCaps`
## draws them all): the chord's name, its notes lit on keys and spelled.
##
## Its origin is the middle of its foot, on the surface it stands on; the
## player is on its +Z side.

## The cap: across, high, deep.
const SIZE: Vector3 = Vector3(0.17, 0.036, 0.205)
## The well it sits in, a little bigger, and how much of it shows above the
## bar.
const WELL: Vector3 = Vector3(0.182, 0.012, 0.217)
## The screen on its far half: its size, and its middle from the cap's.
const SCREEN: Vector2 = Vector2(0.152, 0.088)
const SCREEN_Z: float = -0.051
## How far a slap squashes it, and how much wider it gets meanwhile.
const SQUASH: float = 0.4
const BULGE: float = 0.12
## The spring it comes back up on: how fast, and how little it is damped
## (below 1 it overshoots and wobbles).
const SPRING: float = 34.0
const DAMPING: float = 0.22
## Going down is a snap.
const SLAP_RATE: float = 60.0
## Where the fingers of a hand slapping it land, from its middle on top:
## five tips fanned out over the far part of the cap, the outer two nearer,
## so that either hand's thumb finds one.
const FINGERS: Array[Vector3] = [
	Vector3(-0.07, 0.0, 0.06),
	Vector3(-0.038, 0.0, -0.01),
	Vector3(0.0, 0.0, -0.03),
	Vector3(0.038, 0.0, -0.01),
	Vector3(0.07, 0.0, 0.06),
]
## Lettering: the number, and the word under it.
const NUMBER_HEIGHT: float = 0.04
const WORD_HEIGHT: float = 0.0135
const INK: Color = Color(1.0, 1.0, 1.0, 0.96)
const OUTLINE: Color = Color(0.03, 0.02, 0.05, 0.55)

## Where the fingers go, besides the middle (which is the pad itself): four
## places on the cap that are held down with it, so that a whole hand comes.
var spots: Array[GearPart] = []
var number: Label3D
var word: Label3D
var paint: StandardMaterial3D

var _cap: Node3D
var _body: MeshInstance3D
var _rim: StandardMaterial3D
## How far down it is, 0 to 1, and how fast it is going.
var _down: float = 0.0
var _speed: float = 0.0
var _shown: Array = []


func _init(part_id: String) -> void:
	id = part_id
	palm = true
	_rim = GearLook.plastic(GearLook.CHASSIS, 0.5)
	var well: MeshInstance3D = Shapes.box(WELL, _rim)
	well.position.y = WELL.y / 2.0 - 0.004
	add_child(well)
	_cap = Node3D.new()
	add_child(_cap)
	# Matt and soft: a lamp over it does not wash its colour out.
	paint = GearLook.plastic(GearLook.CAP, 0.75)
	_body = Shapes.box(SIZE, paint)
	_body.position.y = SIZE.y / 2.0
	_cap.add_child(_body)
	var face: float = SIZE.y + GearLook.PRINT_LIFT
	number = GearLook.print_on(str(index + 1), NUMBER_HEIGHT, INK)
	number.outline_size = 14
	number.outline_modulate = OUTLINE
	number.position = Vector3(0.0, face, 0.04)
	_cap.add_child(number)
	word = GearLook.print_on("", WORD_HEIGHT, INK)
	word.outline_size = 12
	word.outline_modulate = OUTLINE
	word.position = Vector3(0.0, face, SIZE.z * 0.41)
	_cap.add_child(word)
	for finger: int in FINGERS.size():
		if finger == FINGERS.size() / 2:
			continue
		var spot: GearPart = GearPart.new()
		spot.id = "%s.finger:%d" % [kind, finger]
		spot.palm = true
		spot.position = FINGERS[finger] + Vector3(0.0, SIZE.y, 0.0)
		_cap.add_child(spot)
		spots.append(spot)
	hit = AABB(Vector3(-SIZE.x / 2.0, 0.0, -SIZE.z / 2.0), SIZE).grow(0.006)
	touch = FINGERS[FINGERS.size() / 2] + Vector3(0.0, SIZE.y, 0.0)


func _process(delta: float) -> void:
	var step: float = minf(delta, 0.05)
	if held:
		_down = lerpf(_down, 1.0, 1.0 - exp(-SLAP_RATE * step))
		_speed = 0.0
	else:
		# In steps of a 60th of a second at most: moved on in one long step
		# (from about 47 ms a frame), it would swing wider every frame.
		var left: float = step
		while left > 0.0:
			var piece: float = minf(left, ChordBarBody.SPRING_STEP)
			left -= piece
			_speed += (-_down * SPRING * SPRING - _speed * 2.0 * DAMPING * SPRING) * piece
			_down += _speed * piece
		if absf(_down) < 0.002 and absf(_speed) < 0.02:
			_down = 0.0
			_speed = 0.0
	var squash: float = _down * SQUASH
	_cap.scale = Vector3(1.0 + _down * BULGE, 1.0 - squash, 1.0 + _down * BULGE)
	# The touch moves down with the cap, so a finger on it goes down too.
	touch.y = SIZE.y * (1.0 - squash)


## Its screen: a quad from `ChordCaps`, set into its far half, squashing
## with it.
func carry(screen: MeshInstance3D) -> void:
	screen.position = Vector3(0.0, SIZE.y + 0.0008, SCREEN_Z)
	_cap.add_child(screen)


## Light it: its cap a shade of `tint` (deeper the less it glows), glowing
## by `glow`, and the rim of its well white by `rim` (the chord being
## heard). Only what changed is sent on.
func light(tint: Color, glow: float, rim: float = 0.0) -> void:
	var wanted: Array = [tint, glow, rim]
	if wanted == _shown:
		return
	_shown = wanted
	var lit: float = clampf(glow / 0.6, 0.0, 1.0)
	# Never the colour at full: under a lamp a light colour turns white.
	paint.albedo_color = tint.darkened(0.55).lerp(tint.darkened(0.18), lit)
	GearLook.light(paint, tint, glow)
	GearLook.light(_rim, Color.WHITE, rim)


## How brightly it was last asked to glow, and its rim.
func glow() -> float:
	return _shown[1] if _shown.size() == 3 else 0.0


func rim() -> float:
	return _shown[2] if _shown.size() == 3 else 0.0


## How far down it is right now, 0 to 1: for tests, and for whoever watches
## it squash.
func depth() -> float:
	return _down
