class_name CrankBody
extends Node3D
## The Crank as an object: a wooden box with brass corners on four legs, a
## glass case on it over the pin drum, and on its right, out on a brass
## bracket, a crank like a coffee mill's that turns round a post. On the
## near half of its top: the SHAPE lever on the left, the RATE lever across
## the middle with RANGE and SOUND to its right, the CHORD PROGRESSION part
## under it, and along the near edge the red button, GATE and SWING, PLAY
## and REC, and a card in a brass frame that says what it is doing. It
## builds all of that and moves it; what the parts do is `Crank`.
##
## Its origin is on the floor in the middle of the box; the player stands
## on the +Z side. Everything is in metres, built large, to the scale of the
## character's hands.

const TOP: float = 0.9
const BOX: Vector3 = Vector3(1.0, 0.15, 0.72)
const LEG_INSET: Vector2 = Vector2(0.065, 0.065)
## The drum's axis, and the glass case round it.
const DRUM_AT: Vector3 = Vector3(0.1, TOP + 0.05, -0.19)
const CASE: AABB = AABB(Vector3(-0.245, TOP, -0.35), Vector3(0.69, 0.205, 0.32))
const NAMEPLATE: Rect2 = Rect2(-0.475, -0.27, 0.205, 0.15)
## The crank: the post it turns round, how far its arm reaches, and the
## handle at the end of it.
const POST_AT: Vector3 = Vector3(0.68, 0.0, -0.02)
const TABLE_RADIUS: float = 0.17
const ARM_HEIGHT: float = TOP + 0.13
const ARM: float = 0.15
const KNOB_HEIGHT: float = 0.085
const KNOB_RADIUS: float = 0.02
## SHAPE: a slot along z on the left, a notch for each shape.
const SHAPE_X: float = -0.455
const SHAPE_FROM: float = 0.045
const SHAPE_PITCH: float = 0.045
## RATE: a slot along x, a notch for each rate.
const RATE_Z: float = 0.05
const RATE_FROM: float = -0.2
const RATE_PITCH: float = 0.1
const RANGE_X: Array[float] = [0.3, 0.37, 0.44]
const SOUND_X: Array[float] = [0.315, 0.435]
const SOUND_Z: Array[float] = [0.14, 0.192]
## Where the paper roll's board stands (its bottom edge's middle: iteration
## 15, package F), over the glass case's far rail; and the near row.
const ROLL_AT: Vector3 = Vector3(0.1, TOP + 0.215, -0.37)
const NEAR_ROW: float = 0.312
## The red button, out of the way at the far left, under the nameplate.
const WIPE_AT: Vector2 = Vector2(-0.4, -0.065)
const GATE_X: float = -0.19
const SWING_X: float = -0.08
const PLAY_X: float = 0.04
const RECORD_X: float = 0.14
const CARD_AT: Vector3 = Vector3(0.375, TOP, 0.29)
const CARD: Vector2 = Vector2(0.225, 0.08)

const BUTTON: Vector3 = Vector3(0.085, 0.012, 0.05)
const SMALL_BUTTON: Vector3 = Vector3(0.058, 0.012, 0.05)
const SOUND_BUTTON: Vector3 = Vector3(0.112, 0.012, 0.046)
const KNOB_RADIUS_TOP: float = 0.026
const LETTERS: float = 0.0135
const CAPTION: float = 0.05
## How fast a lever slides to its notch, in metres a second.
const LEVER_SPEED: float = 1.4

## The things that move or light, for `Crank`.
var drum: PinDrum
var arm: Node3D
var handle: GearPart
var shape_notches: Array[GearPart] = []
var rate_notches: Array[GearPart] = []
var range_buttons: Array[GearButton] = []
var sound_buttons: Array[GearButton] = []
var play: GearButton
var record: GearButton
var gate: GearKnob
var swing: GearKnob
var card: Label3D
var card_title: Label3D
## The part the pointer presses to set pins on the drum: its whole top.
var drum_face: GearPart

var _crank: Instrument
var _shape_lever: Node3D
var _rate_lever: Node3D
var _shape_wanted: float = SHAPE_FROM
var _rate_wanted: float = RATE_FROM
var _labels_shape: Array[Label3D] = []
var _labels_rate: Array[Label3D] = []
## The pieces that never move, kept to be drawn as one mesh a material.
var _kept: Array[MeshInstance3D] = []


func _init(crank: Instrument) -> void:
	_crank = crank
	_build_box()
	_build_case()
	_build_crank()
	_build_shape()
	_build_rate()
	_build_buttons()
	_build_near_row()
	_build_lamp()
	_merge_kept()


## Slide the levers to where they are wanted: SHAPE `shape`, RATE `rate`.
func set_levers(shape: int, rate: int) -> void:
	_shape_wanted = SHAPE_FROM + shape * SHAPE_PITCH
	_rate_wanted = RATE_FROM + rate * RATE_PITCH
	for index: int in _labels_shape.size():
		_labels_shape[index].modulate = CrankLook.INK if index == shape else _dim(CrankLook.INK)
	for index: int in _labels_rate.size():
		_labels_rate[index].modulate = CrankLook.INK if index == rate else _dim(CrankLook.INK)


func _process(delta: float) -> void:
	var travel: float = LEVER_SPEED * delta
	_shape_lever.position.z = move_toward(_shape_lever.position.z, _shape_wanted, travel)
	_rate_lever.position.x = move_toward(_rate_lever.position.x, _rate_wanted, travel)


# --- the object ---


func _build_box() -> void:
	var wood: Material = CrankLook.wood()
	var box: MeshInstance3D = Shapes.box(BOX, wood)
	box.position = Vector3(0.0, TOP - BOX.y / 2.0, 0.0)
	_keep(box)
	# A lip of dark wood round the top, and a band round the bottom.
	var lip: MeshInstance3D = Shapes.box(
		Vector3(BOX.x + 0.016, 0.018, BOX.z + 0.016), CrankLook.dark_wood()
	)
	lip.position = Vector3(0.0, TOP - 0.009, 0.0)
	_keep(lip)
	var top: MeshInstance3D = Shapes.box(Vector3(BOX.x - 0.02, 0.004, BOX.z - 0.02), wood)
	top.position = Vector3(0.0, TOP + 0.002, 0.0)
	_keep(top)
	var band: MeshInstance3D = Shapes.box(
		Vector3(BOX.x + 0.016, 0.024, BOX.z + 0.016), CrankLook.dark_wood()
	)
	band.position = Vector3(0.0, TOP - BOX.y + 0.012, 0.0)
	_keep(band)
	# Brass on every corner, top and bottom.
	var brass: Material = CrankLook.brass()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		for y: float in [TOP - 0.022, TOP - BOX.y + 0.022]:
			var cap: MeshInstance3D = Shapes.box(Vector3(0.05, 0.05, 0.05), brass)
			cap.position = Vector3(
				corner.x * (BOX.x / 2.0 - 0.017), y, corner.y * (BOX.z / 2.0 - 0.017)
			)
			_keep(cap)
	# Turned legs with brass feet.
	var leg_top: float = TOP - BOX.y
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var x: float = corner.x * (BOX.x / 2.0 - LEG_INSET.x)
		var z: float = corner.y * (BOX.z / 2.0 - LEG_INSET.y)
		var leg: MeshInstance3D = Shapes.cylinder(0.034, leg_top, CrankLook.wood())
		(leg.mesh as CylinderMesh).bottom_radius = 0.022
		leg.position = Vector3(x, leg_top / 2.0, z)
		_keep(leg)
		var bulge: MeshInstance3D = Shapes.sphere(0.042, CrankLook.wood())
		bulge.scale = Vector3(1.0, 0.6, 1.0)
		bulge.position = Vector3(x, leg_top * 0.72, z)
		_keep(bulge)
		var foot: MeshInstance3D = Shapes.cylinder(0.026, 0.03, brass)
		foot.position = Vector3(x, 0.015, z)
		_keep(foot)
	# A shelf between the legs, low down.
	var shelf: MeshInstance3D = Shapes.box(
		Vector3(BOX.x - 0.16, 0.02, BOX.z - 0.16), CrankLook.dark_wood()
	)
	shelf.position.y = 0.16
	_keep(shelf)
	# The nameplate: brass, with the name stamped in it.
	var plate: MeshInstance3D = Shapes.box(
		Vector3(NAMEPLATE.size.x, 0.006, NAMEPLATE.size.y), CrankLook.brass()
	)
	plate.position = Vector3(NAMEPLATE.get_center().x, TOP + 0.003, NAMEPLATE.get_center().y)
	_keep(plate)
	var stamp: Color = Color(0.25, 0.14, 0.05)
	var middle: Vector2 = NAMEPLATE.get_center()
	_print("CRANK", middle + Vector2(0.0, -0.01), stamp, 0, 0.04, 0.0075)
	_print("ARP MILL", middle + Vector2(0.0, 0.045), stamp, 0, 0.014, 0.0075)
	# Something to walk into: the box, its legs and the crank's post.
	var solid: StaticBody3D = StaticBody3D.new()
	for part: Array in [
		[Vector3(BOX.x, TOP + 0.2, BOX.z), Vector3(0.0, (TOP + 0.2) / 2.0, 0.0)],
		[
			Vector3(TABLE_RADIUS * 2.0, ARM_HEIGHT + 0.1, TABLE_RADIUS * 2.0),
			Vector3(POST_AT.x, (ARM_HEIGHT + 0.1) / 2.0, POST_AT.z)
		],
	]:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = part[0]
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.position = part[1]
		solid.add_child(collider)
	add_child(solid)


## The glass case, the drum in it, and the felt it sits in.
func _build_case() -> void:
	var felt: MeshInstance3D = Shapes.box(
		Vector3(CASE.size.x - 0.03, 0.003, CASE.size.z - 0.03), CrankLook.felt()
	)
	felt.position = Vector3(CASE.get_center().x, TOP + 0.003, CASE.get_center().z)
	_keep(felt)
	drum = PinDrum.new()
	drum.position = DRUM_AT
	add_child(drum)
	# The drum sits in two brass cheeks, one at either end.
	for side: float in [-1.0, 1.0]:
		var cheek: MeshInstance3D = Shapes.box(Vector3(0.016, 0.07, 0.07), CrankLook.dark_brass())
		cheek.position = DRUM_AT + Vector3(side * (PinDrum.LENGTH / 2.0 + 0.04), -0.02, 0.0)
		_keep(cheek)
	# Brass posts at the corners and rails round the top and bottom.
	var brass: Material = CrankLook.brass()
	var low: Vector3 = CASE.position
	var high: Vector3 = CASE.end
	var post: float = 0.012
	for x: float in [low.x, high.x]:
		for z: float in [low.z, high.z]:
			var standing: MeshInstance3D = Shapes.box(Vector3(post, CASE.size.y, post), brass)
			standing.position = Vector3(x, TOP + CASE.size.y / 2.0, z)
			_keep(standing)
	for y: float in [TOP + post / 2.0, high.y]:
		for z: float in [low.z, high.z]:
			var rail: MeshInstance3D = Shapes.box(Vector3(CASE.size.x, post, post), brass)
			rail.position = Vector3(CASE.get_center().x, y, z)
			_keep(rail)
		for x: float in [low.x, high.x]:
			var rail: MeshInstance3D = Shapes.box(Vector3(post, post, CASE.size.z), brass)
			rail.position = Vector3(x, y, CASE.get_center().z)
			_keep(rail)
	# The glass: a pane on top and one on each side.
	var glass: Material = CrankLook.glass()
	var middle: Vector3 = CASE.get_center()
	var size: Vector3 = CASE.size
	var half_up: float = TOP + size.y / 2.0
	var panes: Array[Array] = [
		[Vector3(size.x, 0.004, size.z), Vector3(middle.x, high.y, middle.z)],
		[Vector3(size.x, size.y, 0.004), Vector3(middle.x, half_up, low.z)],
		[Vector3(size.x, size.y, 0.004), Vector3(middle.x, half_up, high.z)],
		[Vector3(0.004, size.y, size.z), Vector3(low.x, half_up, middle.z)],
		[Vector3(0.004, size.y, size.z), Vector3(high.x, half_up, middle.z)],
	]
	for pane: Array in panes:
		var made: MeshInstance3D = Shapes.box(pane[0], glass)
		made.position = pane[1]
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_keep(made)
	# The part pressed to set pins: the drum's top, under the glass.
	drum_face = GearPart.new()
	drum_face.id = "drum"
	var reach: float = PinDrum.RADIUS + 0.01
	drum_face.hit = AABB(
		Vector3(-PinDrum.LENGTH / 2.0, -0.02, -reach),
		Vector3(PinDrum.LENGTH, reach + 0.03, reach * 2.0)
	)
	drum_face.touch = Vector3(0.0, PinDrum.RADIUS, 0.0)
	_crank.add_part(drum_face, self, DRUM_AT)
	# The rows' notes, printed in front of the case: R 3 5 7 in each octave.
	var names: Array[String] = ["R", "3", "5", "7"]
	for row: int in PinDrum.ROWS:
		var x: float = DRUM_AT.x + PinDrum.row_x(row)
		_print(names[row % 4], Vector2(x, high.z + 0.018), _dim(CrankLook.INK), 0, 0.013)
	# What the drum is (iteration 15, package F): the paper roll over it is
	# the synthesizer's notes, the drum what turning plays.
	var says: Label3D = _print(
		"PIN DRUM: WHAT TURNING PLAYS",
		Vector2(CASE.get_center().x, high.z - 0.02),
		CrankLook.INK,
		0,
		0.014
	)
	says.position.y = TOP + 0.006 + GearLook.PRINT_LIFT


## The crank: a round brass table out on the box's right side, a post in
## its middle, and an arm that turns round the post with a wooden handle
## standing up at its end, like a coffee mill's. A groove in the table
## shows where the handle goes round.
func _build_crank() -> void:
	var brass: Material = CrankLook.brass()
	var table: MeshInstance3D = Shapes.cylinder(TABLE_RADIUS, 0.016, brass)
	(table.mesh as CylinderMesh).radial_segments = 48
	table.position = Vector3(POST_AT.x, TOP - 0.008, POST_AT.z)
	_keep(table)
	var groove: MeshInstance3D = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = ARM - 0.006
	ring.outer_radius = ARM + 0.006
	ring.rings = 48
	groove.mesh = ring
	groove.material_override = CrankLook.dark_brass()
	groove.scale = Vector3(1.0, 0.25, 1.0)
	groove.position = Vector3(POST_AT.x, TOP + 0.0, POST_AT.z)
	_keep(groove)
	var bracket: MeshInstance3D = Shapes.box(
		Vector3(POST_AT.x - BOX.x / 2.0, 0.04, 0.05), CrankLook.dark_brass()
	)
	bracket.position = Vector3((POST_AT.x + BOX.x / 2.0) / 2.0, TOP - 0.035, POST_AT.z)
	_keep(bracket)
	var post_height: float = ARM_HEIGHT - TOP
	var post: MeshInstance3D = Shapes.cylinder(0.02, post_height, brass)
	post.position = Vector3(POST_AT.x, TOP + post_height / 2.0, POST_AT.z)
	_keep(post)
	var collar: MeshInstance3D = Shapes.cylinder(0.034, 0.02, CrankLook.dark_brass())
	collar.position = Vector3(POST_AT.x, TOP + 0.01, POST_AT.z)
	_keep(collar)
	arm = Node3D.new()
	arm.position = Vector3(POST_AT.x, ARM_HEIGHT, POST_AT.z)
	add_child(arm)
	# The arm turns as one: its brass is one mesh, and its handle another.
	var hub: MeshInstance3D = Shapes.cylinder(0.032, 0.03, brass)
	var finial: MeshInstance3D = Shapes.sphere(0.024, brass)
	finial.position.y = 0.024
	var bar: MeshInstance3D = Shapes.box(Vector3(ARM, 0.016, 0.03), brass)
	bar.position = Vector3(ARM / 2.0, 0.0, 0.0)
	var tip: MeshInstance3D = Shapes.cylinder(0.022, 0.016, brass)
	tip.position = Vector3(ARM, 0.0, 0.0)
	arm.add_child(_merged([hub, finial, bar, tip]))
	var knob: MeshInstance3D = Shapes.cylinder(KNOB_RADIUS, KNOB_HEIGHT, CrankLook.handle())
	(knob.mesh as CylinderMesh).bottom_radius = KNOB_RADIUS * 0.75
	knob.position = Vector3(ARM, KNOB_HEIGHT / 2.0 + 0.008, 0.0)
	var ball: MeshInstance3D = Shapes.sphere(KNOB_RADIUS * 1.3, CrankLook.handle())
	ball.scale = Vector3(1.0, 0.75, 1.0)
	ball.position = Vector3(ARM, KNOB_HEIGHT + 0.008, 0.0)
	arm.add_child(_merged([knob, ball]))
	handle = GearPart.new()
	handle.id = "crank"
	var grip: float = 0.05
	handle.hit = AABB(
		Vector3(-grip, -0.02, -grip), Vector3(grip * 2.0, KNOB_HEIGHT + 0.06, grip * 2.0)
	)
	handle.touch = Vector3(0.0, KNOB_HEIGHT + 0.01, 0.0)
	_crank.add_part(handle, arm, Vector3(ARM, 0.0, 0.0))
	# TURN IT, and its key, stamped on the table in front of the post.
	var stamp: Color = Color(0.22, 0.12, 0.04)
	var turn: Label3D = _print("TURN IT", Vector2(POST_AT.x, POST_AT.z + 0.05), stamp, 0, 0.014)
	turn.position.y = TOP + 0.0005 + GearLook.PRINT_LIFT
	var key: Label3D = _print("hold C", Vector2(POST_AT.x, POST_AT.z + 0.075), stamp, 0, 0.011)
	key.position.y = TOP + 0.0005 + GearLook.PRINT_LIFT


## SHAPE: a slot along the left with a brass lever in it, a notch for each
## shape, its name beside it.
func _build_shape() -> void:
	_print("SHAPE", Vector2(SHAPE_X - 0.012, SHAPE_FROM - 0.04), CrankLook.INK, 1, LETTERS)
	_print("Q W", Vector2(SHAPE_X + 0.07, SHAPE_FROM - 0.04), GearLook.HINT, 1, 0.011)
	var length: float = SHAPE_PITCH * (CrankArp.SHAPES.size() - 1)
	var slot: MeshInstance3D = Shapes.box(Vector3(0.012, 0.003, length + 0.02), CrankLook.felt())
	slot.position = Vector3(SHAPE_X, TOP + 0.002, SHAPE_FROM + length / 2.0)
	_keep(slot)
	for index: int in CrankArp.SHAPES.size():
		var z: float = SHAPE_FROM + index * SHAPE_PITCH
		var notch: GearPart = GearPart.new()
		notch.id = "shape:%d" % index
		notch.hit = AABB(Vector3(-0.025, 0.0, -SHAPE_PITCH / 2.0), Vector3(0.2, 0.04, SHAPE_PITCH))
		notch.touch = Vector3(0.0, 0.02, 0.0)
		_crank.add_part(notch, self, Vector3(SHAPE_X, TOP, z))
		shape_notches.append(notch)
		var tick: MeshInstance3D = Shapes.box(Vector3(0.02, 0.003, 0.003), CrankLook.dark_brass())
		tick.position = Vector3(SHAPE_X, TOP + 0.003, z)
		_keep(tick)
		_labels_shape.append(
			_print(CrankArp.SHAPES[index], Vector2(SHAPE_X + 0.03, z), CrankLook.INK, 1, LETTERS)
		)
	_shape_lever = _lever()
	_shape_lever.position = Vector3(SHAPE_X, TOP, SHAPE_FROM)


## RATE: a slot across the middle with a lever in it, a notch for each rate,
## its name under it.
func _build_rate() -> void:
	_print("RATE", Vector2(RATE_FROM - 0.045, RATE_Z - 0.038), CrankLook.INK, 1, LETTERS)
	_print("Z X", Vector2(RATE_FROM + 0.015, RATE_Z - 0.038), GearLook.HINT, 1, 0.011)
	var length: float = RATE_PITCH * (CrankArp.RATES.size() - 1)
	var slot: MeshInstance3D = Shapes.box(Vector3(length + 0.02, 0.003, 0.012), CrankLook.felt())
	slot.position = Vector3(RATE_FROM + length / 2.0, TOP + 0.002, RATE_Z)
	_keep(slot)
	for index: int in CrankArp.RATES.size():
		var x: float = RATE_FROM + index * RATE_PITCH
		var notch: GearPart = GearPart.new()
		notch.id = "rate:%d" % index
		notch.hit = AABB(Vector3(-RATE_PITCH / 2.0, 0.0, -0.025), Vector3(RATE_PITCH, 0.04, 0.07))
		notch.touch = Vector3(0.0, 0.02, 0.0)
		_crank.add_part(notch, self, Vector3(x, TOP, RATE_Z))
		rate_notches.append(notch)
		var tick: MeshInstance3D = Shapes.box(Vector3(0.003, 0.003, 0.02), CrankLook.dark_brass())
		tick.position = Vector3(x, TOP + 0.003, RATE_Z)
		_keep(tick)
		_labels_rate.append(
			_print(CrankArp.RATES[index], Vector2(x, RATE_Z + 0.034), CrankLook.INK)
		)
	_rate_lever = _lever()
	_rate_lever.position = Vector3(RATE_FROM, TOP, RATE_Z)


## RANGE and SOUND, on the right.
func _build_buttons() -> void:
	_print("RANGE", Vector2(RANGE_X[0] - 0.03, RATE_Z - 0.038), CrankLook.INK, 1, LETTERS)
	_print("1 2 3", Vector2(RANGE_X[0] + 0.045, RATE_Z - 0.038), GearLook.HINT, 1, 0.011)
	for index: int in RANGE_X.size():
		var button: GearButton = GearButton.new(
			"range:%d" % (index + 1), SMALL_BUTTON, str(index + 1), 0.018
		)
		_crank.add_part(button, self, Vector3(RANGE_X[index], TOP, RATE_Z))
		range_buttons.append(button)
	_print("SOUND", Vector2(SOUND_X[0] - 0.056, SOUND_Z[0] - 0.042), CrankLook.INK, 1, LETTERS)
	_print("[ ]", Vector2(SOUND_X[0] + 0.02, SOUND_Z[0] - 0.042), GearLook.HINT, 1, 0.011)
	for index: int in Crank.FAMILIES.size():
		var button: GearButton = GearButton.new(
			"sound:%d" % index, SOUND_BUTTON, Crank.FAMILIES[index], 0.011
		)
		var at: Vector3 = Vector3(SOUND_X[index % 2], TOP, SOUND_Z[index / 2])
		_crank.add_part(button, self, at)
		sound_buttons.append(button)


## Along the near edge: the red button, GATE and SWING, PLAY and REC, and
## the card.
func _build_near_row() -> void:
	_crank.add_part(WipeButton.new("SYNTH"), self, Vector3(WIPE_AT.x, TOP, WIPE_AT.y))
	_print(WipeButton.KEY_HINT, Vector2(WIPE_AT.x + 0.055, WIPE_AT.y - 0.006), GearLook.HINT, 1)
	_print(WipeButton.UNDER, Vector2(WIPE_AT.x + 0.055, WIPE_AT.y + 0.018), CrankLook.INK, 1, 0.01)
	gate = GearKnob.new("gate", KNOB_RADIUS_TOP)
	_crank.add_part(gate, self, Vector3(GATE_X, TOP, NEAR_ROW))
	_print("GATE", Vector2(GATE_X, NEAR_ROW - CAPTION), CrankLook.INK)
	swing = GearKnob.new("swing", KNOB_RADIUS_TOP)
	_crank.add_part(swing, self, Vector3(SWING_X, TOP, NEAR_ROW))
	_print("SWING", Vector2(SWING_X, NEAR_ROW - CAPTION), CrankLook.INK)
	play = GearButton.new("play", BUTTON, "PLAY", 0.014)
	_crank.add_part(play, self, Vector3(PLAY_X, TOP, NEAR_ROW))
	_print("SPACE", Vector2(PLAY_X, NEAR_ROW - CAPTION), GearLook.HINT, 0, 0.011)
	record = GearButton.new("record", BUTTON, "REC", 0.014)
	_crank.add_part(record, self, Vector3(RECORD_X, TOP, NEAR_ROW))
	_print("R", Vector2(RECORD_X, NEAR_ROW - CAPTION), GearLook.HINT, 0, 0.011)
	# The card: cream, in a brass frame.
	var frame: MeshInstance3D = Shapes.box(
		Vector3(CARD.x + 0.016, 0.006, CARD.y + 0.016), CrankLook.brass()
	)
	frame.position = CARD_AT + Vector3(0.0, 0.003, 0.0)
	_keep(frame)
	var paper: MeshInstance3D = Shapes.box(Vector3(CARD.x, 0.004, CARD.y), CrankLook.card())
	paper.position = CARD_AT + Vector3(0.0, 0.006, 0.0)
	_keep(paper)
	card_title = GearLook.print_on("", 0.0125, CrankLook.CARD_INK)
	card_title.position = CARD_AT + Vector3(0.0, 0.009, -0.018)
	add_child(card_title)
	card = GearLook.print_on("", 0.0105, CrankLook.CARD_INK)
	card.position = CARD_AT + Vector3(0.0, 0.009, 0.017)
	add_child(card)


## A warm lamp hanging over it, so that it can be found from across the
## studio and read close up.
func _build_lamp() -> void:
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = StudioLook.LAMP
	light.light_energy = 1.4
	light.spot_range = 3.2
	light.spot_angle = 38.0
	light.spot_attenuation = 0.7
	light.position = Vector3(0.12, 2.6, 0.0)
	light.rotation.x = -PI / 2.0
	add_child(light)


## A piece that never moves: drawn with the others of its material as one
## mesh (`_merge_kept`), so that the box, its brass and its glass are a few
## draw calls and not a hundred.
func _keep(piece: MeshInstance3D) -> void:
	_kept.append(piece)


## Pieces of one material made into one mesh, in the space they were
## placed in.
static func _merged(pieces: Array[MeshInstance3D]) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: MeshInstance3D in pieces:
		tool.append_from(piece.mesh, 0, piece.transform)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = pieces[0].material_override
	for piece: MeshInstance3D in pieces:
		piece.free()
	return made


func _merge_kept() -> void:
	var by_material: Dictionary[Material, SurfaceTool] = {}
	for piece: MeshInstance3D in _kept:
		var material: Material = piece.material_override
		if not by_material.has(material):
			var tool: SurfaceTool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_material[material] = tool
		by_material[material].append_from(piece.mesh, 0, piece.transform)
		piece.free()
	_kept.clear()
	for material: Material in by_material:
		var merged: MeshInstance3D = MeshInstance3D.new()
		merged.mesh = by_material[material].commit()
		merged.material_override = material
		if material == CrankLook.glass():
			merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(merged)


## A lever: a brass ball on a short stalk.
func _lever() -> Node3D:
	var stalk: MeshInstance3D = Shapes.cylinder(0.005, 0.03, CrankLook.brass())
	stalk.position.y = 0.015
	var ball: MeshInstance3D = Shapes.sphere(0.014, CrankLook.brass())
	ball.position.y = 0.032
	var lever: MeshInstance3D = _merged([stalk, ball])
	add_child(lever)
	return lever


## Lettering on the top, `lift` over it.
func _print(
	text: String,
	at: Vector2,
	color: Color = CrankLook.INK,
	side: int = 0,
	height: float = LETTERS,
	lift: float = 0.0045
) -> Label3D:
	var label: Label3D = GearLook.print_at(self, text, at, color, side, height)
	label.position.y = TOP + lift + GearLook.PRINT_LIFT
	return label


static func _dim(color: Color) -> Color:
	return Color(color.r, color.g, color.b, 0.38)
