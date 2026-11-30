class_name PotBody
extends Node3D
## The Bop Pot as an object: a round glossy pot, waist high on a stubby foot,
## like a boiled sweet. Inside it, on a dark floor, four jelly blobs (BOOM,
## TAK, TSS and SHAKE) round the BUSY knob, and up the sloping wall rings of
## lights: where each blob plays, and the bar going round like a clock. Two
## wings stand out from its sides: FEEL and PLAY on the left, STYLE, KIT and
## the red button on the right. On the near rim, the FILL mushroom. It builds
## the object and says where every part is; what they do is `BopPot`, and
## how they are lit `PotLights`.
##
## Its origin is on the floor under the middle of the pot. The player stands
## on its +Z side. Twelve o'clock is away from the player (-Z); the blobs sit
## at six (BOOM, nearest), nine (TAK), twelve (TSS) and three (SHAKE).
## Metres throughout.

## The floor inside, where the blobs sit.
const FLOOR_Y: float = 0.8
## The sloping wall the rings are on: from the floor's edge up to the rim.
const WALL_INNER: float = 0.37
const WALL_OUTER: float = 0.525
const WALL_TOP: float = 0.875
## The rim: a fat round lip.
const RIM_RADIUS: float = 0.562
const RIM_TUBE: float = 0.04
const RIM_Y: float = 0.852
## The outside of the bowl, from its belly down to the foot.
const BOWL_BOTTOM: float = 0.42
const FOOT_TOP: float = 0.44
## The blobs: how far from the middle, how big and how tall.
const BLOB_AT: float = 0.215
const BLOB_RADIUS: float = 0.104
const BLOB_HEIGHT: float = 0.078
## Where the blobs are, by blob, as a turn clockwise from twelve o'clock.
const BLOB_TURNS: Array[float] = [PI, 1.5 * PI, 0.0, 0.5 * PI]
## The lights that show a blob's BUSY, a crown round its foot on the side
## away from the knob: how far out from its middle, and how far apart
## (radians round it).
const PIP_OUT: float = 0.146
const PIP_APART: float = 0.27
const KNOB_RADIUS: float = 0.056
const KNOB_HEIGHT: float = 0.03
const NUMBERS_AT: float = 0.094
## The wings: their middles across, how high their tops are, how deep they
## are and how wide.
const WING_X: float = 0.735
const WING_Y: float = 0.86
const WING_Z: float = 0.05
const WING: Vector3 = Vector3(0.21, 0.05, 0.78)
const BUTTON: Vector3 = Vector3(0.17, 0.014, 0.072)
const BIG_BUTTON: Vector3 = Vector3(0.17, 0.016, 0.1)
## Each half of the NOW and BAR switch.
const SWITCH: Vector3 = Vector3(0.082, 0.014, 0.062)
const BUTTON_PITCH: float = 0.088
const LETTERS: float = 0.017
## The FILL mushroom on a tongue of candy out of the near rim, at the right
## of the lip screen (iteration 15, package F; in the middle before).
const FILL_AT: Vector3 = Vector3(0.4, RIM_Y + RIM_TUBE * 0.7, RIM_RADIUS - 0.03)
const LEDGE: Vector3 = Vector3(0.2, 0.035, 0.2)
const FILL_RADIUS: float = 0.06
const FILL_STEM: float = 0.04
## The lip screen on a tongue out of the near rim, saying what the next turn
## of BUSY writes: its size, pixels, middle and lean.
const LIP: Vector2 = Vector2(0.46, 0.1)
const LIP_PIXELS: Vector2i = Vector2i(640, 140)
const LIP_AT: Vector3 = Vector3(0.0, RIM_Y + RIM_TUBE * 0.6, RIM_RADIUS + 0.035)
const LIP_LEAN: float = 0.62
## The ledge at the far rim with the lamps and TAKE BACK on it.
const PANEL_AT: Vector3 = Vector3(0.0, RIM_Y + 0.125, -RIM_RADIUS - 0.05)
const PANEL_LEAN: float = 1.0
const PANEL_WIDE: float = 0.4
## What each blob's drums are, on it and on the lip screen.
const BLOB_DRUMS: Array[String] = ["KICK", "SNARE AND CLAP", "HATS AND CYMBAL", "PERC AND TOM"]
const BLOB_LABELS: Array[String] = ["KICK", "SNARE, CLAP", "HATS, CYMBAL", "PERC, TOM"]
## The white ring round a blob that is held: the next turn writes it alone.
const AIM_RING: float = 0.012
## The candy the pot is made of, and its dark inside.
const CANDY: Color = Color(1.0, 0.36, 0.6)
const PLUM: Color = Color(0.42, 0.12, 0.3)
const INSIDE: Color = Color(0.07, 0.05, 0.08)
const WING_FACE: Color = Color(0.1, 0.07, 0.11)

var blobs: Array[PotBlob] = []
var knob: PotKnob
var fill: PotBlob
var feels: Array[GearButton] = []
var styles: Array[GearButton] = []
var kit: GearButton
var play: GearButton
## When a change is heard: NOW (`lands:0`) or on the next BAR (`lands:1`).
var lands: Array[GearButton] = []
## The kit's name, printed under its button, and the BUSY of each blob, and
## OWN by the knob.
var kit_name: Label3D
var own: Label3D
## The rings' and the floor's lights, for `PotLights` to set.
var rings: ShaderMaterial
var floor_lights: ShaderMaterial
## Where each light on the floor is (`spots`), five a blob.
var pips: PackedVector2Array = PackedVector2Array()
## The candy, which glows with the kick, and the light the pot throws.
var candy: StandardMaterial3D
var glow: OmniLight3D
## A white ring round each blob, shown while it is held.
var aim_rings: Array[MeshInstance3D] = []
## The lip screen, and the lamps with TAKE BACK.
var lip: GearScreen
var lamps: PlugPanel

var _pot: BopPot
var _face: StandardMaterial3D = Shapes.paint(WING_FACE, 0.0, 0.6)


func _init(pot: BopPot) -> void:
	_pot = pot
	_build_body()
	_build_inside()
	_build_blobs()
	_build_knob()
	_build_wings()
	_build_fill()
	_build_lip()
	_build_panel()
	# Drawn cheaply: the candy all one mesh, the wings' faces another, and
	# only what is big enough to see casting a shadow.
	_merge(candy)
	_merge(_face)
	_no_small_shadows(self)


## A point on the floor of the pot at a turn clockwise from twelve o'clock
## and a distance from the middle, in the pot's space.
static func on_floor(turn: float, out: float, lift: float = 0.0) -> Vector3:
	return Vector3(sin(turn) * out, FLOOR_Y + lift, -cos(turn) * out)


# --- building ---


func _build_body() -> void:
	candy = Shapes.paint(CANDY, 0.0, 0.16)
	candy.clearcoat_enabled = true
	candy.clearcoat = 1.0
	candy.clearcoat_roughness = 0.08
	candy.emission_enabled = true
	candy.emission = CANDY
	candy.emission_energy_multiplier = 0.0
	var plum: StandardMaterial3D = Shapes.paint(PLUM, 0.0, 0.3)
	plum.clearcoat_enabled = true
	plum.clearcoat = 0.7
	# The stubby foot, wider at the floor.
	var foot: MeshInstance3D = Shapes.cylinder(0.21, FOOT_TOP, plum)
	(foot.mesh as CylinderMesh).bottom_radius = 0.3
	foot.position.y = FOOT_TOP / 2.0
	add_child(foot)
	# The bowl: a belly that swells out to the rim, round underneath.
	var belly: MeshInstance3D = Shapes.cylinder(RIM_RADIUS, RIM_Y - BOWL_BOTTOM, candy)
	(belly.mesh as CylinderMesh).bottom_radius = 0.35
	(belly.mesh as CylinderMesh).radial_segments = 48
	(belly.mesh as CylinderMesh).rings = 6
	# Open at the top: the inside is the floor and the sloping wall.
	(belly.mesh as CylinderMesh).cap_top = false
	belly.position.y = (RIM_Y + BOWL_BOTTOM) / 2.0
	add_child(belly)
	var under: MeshInstance3D = Shapes.sphere(0.35, candy)
	under.scale = Vector3(1.0, 0.22, 1.0)
	under.position.y = BOWL_BOTTOM
	add_child(under)
	var swell: TorusMesh = TorusMesh.new()
	swell.inner_radius = 0.42
	swell.outer_radius = RIM_RADIUS + 0.02
	swell.rings = 48
	var waist: MeshInstance3D = MeshInstance3D.new()
	waist.mesh = swell
	waist.material_override = candy
	waist.position.y = 0.66
	waist.scale = Vector3(1.0, 0.9, 1.0)
	add_child(waist)
	var lip: TorusMesh = TorusMesh.new()
	lip.inner_radius = RIM_RADIUS - RIM_TUBE
	lip.outer_radius = RIM_RADIUS + RIM_TUBE
	lip.rings = 64
	lip.ring_segments = 16
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.mesh = lip
	rim.material_override = candy
	rim.position.y = RIM_Y
	add_child(rim)
	# Something to walk into, the size of the pot and its wings.
	var solid: StaticBody3D = StaticBody3D.new()
	var round: CylinderShape3D = CylinderShape3D.new()
	round.radius = RIM_RADIUS + RIM_TUBE
	round.height = RIM_Y + 0.1
	var bowl: CollisionShape3D = CollisionShape3D.new()
	bowl.shape = round
	bowl.position.y = round.height / 2.0
	solid.add_child(bowl)
	var wings: BoxShape3D = BoxShape3D.new()
	wings.size = Vector3((WING_X + WING.x / 2.0) * 2.0, 0.3, WING.z)
	var sides: CollisionShape3D = CollisionShape3D.new()
	sides.shape = wings
	sides.position = Vector3(0.0, WING_Y - 0.15, WING_Z)
	solid.add_child(sides)
	add_child(solid)
	var lamp: SpotLight3D = GearLook.lamp(30.0, 1.6)
	lamp.position = Vector3(0.0, 3.0, 0.1)
	add_child(lamp)
	glow = OmniLight3D.new()
	glow.omni_range = 2.2
	glow.light_energy = 0.0
	glow.position = Vector3(0.0, FLOOR_Y + 0.35, 0.0)
	add_child(glow)


## The floor inside and the wall the rings of lights are on.
func _build_inside() -> void:
	floor_lights = ShaderMaterial.new()
	floor_lights.shader = preload("res://src/gear/pot/shaders/pot_floor.gdshader")
	floor_lights.set_shader_parameter(&"base", INSIDE)
	var ground: MeshInstance3D = Shapes.cylinder(WALL_INNER + 0.004, 0.02, floor_lights)
	(ground.mesh as CylinderMesh).radial_segments = 64
	ground.position.y = FLOOR_Y - 0.01
	add_child(ground)
	for blob: int in BLOB_TURNS.size():
		var crown: Array[Vector2] = []
		for index: int in GrooveBook.LEVELS:
			var turn: float = BLOB_TURNS[blob] + (index - 2) * PIP_APART
			var middle: Vector3 = on_floor(BLOB_TURNS[blob], BLOB_AT)
			var at: Vector3 = middle + Vector3(sin(turn), 0.0, -cos(turn)) * PIP_OUT
			crown.append(Vector2(at.x, at.z))
		# BUSY 1 first: from the left in front of and behind the knob, from
		# the near end beside it, so that they fill up the way a meter does.
		var beside: bool = absf(sin(BLOB_TURNS[blob])) > 0.5
		crown.sort_custom(
			func(a: Vector2, b: Vector2) -> bool: return a.y > b.y if beside else a.x < b.x
		)
		pips.append_array(crown)
	floor_lights.set_shader_parameter(&"spots", pips)
	rings = ShaderMaterial.new()
	rings.shader = preload("res://src/gear/pot/shaders/rings.gdshader")
	rings.set_shader_parameter(&"inner", WALL_INNER)
	rings.set_shader_parameter(&"outer", WALL_OUTER)
	rings.set_shader_parameter(&"base", INSIDE)
	var wall: MeshInstance3D = MeshInstance3D.new()
	wall.mesh = _funnel(WALL_INNER, FLOOR_Y, WALL_OUTER, WALL_TOP, 96)
	wall.material_override = rings
	add_child(wall)


## A ring of surface sloping up and out, from `inner` at height `low` to
## `outer` at `high`, facing up and in. Its UV: x once round, clockwise from
## twelve o'clock seen from above; y from the inner edge to the outer.
static func _funnel(inner: float, low: float, outer: float, high: float, pieces: int) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope: Vector2 = Vector2(outer - inner, high - low).normalized()
	for piece: int in pieces:
		var turns: Array[float] = [float(piece) / pieces, float(piece + 1) / pieces]
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		var normals: Array[Vector3] = []
		for turn: float in turns:
			var way: Vector3 = Vector3(sin(turn * TAU), 0.0, -cos(turn * TAU))
			var normal: Vector3 = (Vector3.UP * slope.x - way * slope.y).normalized()
			for edge: int in 2:
				corners.append(
					(
						way * (inner if edge == 0 else outer)
						+ Vector3.UP * (low if edge == 0 else high)
					)
				)
				uvs.append(Vector2(turn, edge))
				normals.append(normal)
		# Two triangles, wound to face up and in.
		for index: int in [0, 1, 3, 0, 3, 2]:
			tool.set_normal(normals[index])
			tool.set_uv(uvs[index])
			tool.add_vertex(corners[index])
	return tool.commit()


func _build_blobs() -> void:
	var titles: Array[String] = GrooveBook.BLOB_NAMES
	var white: StandardMaterial3D = Shapes.paint(Color.WHITE, 2.2, 0.4)
	for blob: int in titles.size():
		# Its name, the drums it plays, and the key that slaps it.
		var key: String = OS.get_keycode_string(BopPot.BLOB_KEYS[blob])
		var text: String = "%s\n%s\n%s" % [titles[blob], BLOB_LABELS[blob], key]
		var made: PotBlob = PotBlob.new("blob:%d" % blob, BLOB_RADIUS, BLOB_HEIGHT, 0.0, text)
		_pot.add_part(made, self, on_floor(BLOB_TURNS[blob], BLOB_AT))
		blobs.append(made)
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = BLOB_RADIUS + 0.008
		torus.outer_radius = BLOB_RADIUS + 0.008 + AIM_RING
		torus.rings = 40
		torus.ring_segments = 8
		var ring: MeshInstance3D = MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = white
		ring.position = on_floor(BLOB_TURNS[blob], BLOB_AT, 0.006)
		ring.scale = Vector3(1.0, 0.5, 1.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		aim_rings.append(ring)


func _build_knob() -> void:
	knob = PotKnob.new("busy", KNOB_RADIUS, KNOB_HEIGHT)
	_pot.add_part(knob, self, Vector3(0.0, FLOOR_Y, 0.0))
	# Its five places, round it as its pointer turns, and OWN at six o'clock.
	for index: int in GrooveBook.LEVELS:
		var turn: float = (index / 4.0 - 0.5) * GearKnob.SWEEP
		var at: Vector3 = on_floor(turn, NUMBERS_AT, 0.001)
		_print("%d" % (index + 1), at, GearLook.INK, 0.017)
	# What it is, under it: BUSY, or OWN while a blob plays its own beat.
	own = _print("BUSY", on_floor(PI, NUMBERS_AT - 0.01, 0.001), GearLook.INK, 0.017)


## FEEL, when changes are heard (NOW or BAR) and PLAY on the left wing;
## STYLE, KIT and the red button on the right.
func _build_wings() -> void:
	var left: Node3D = _wing(-1.0)
	var right: Node3D = _wing(1.0)
	var top: float = -WING.z / 2.0 + 0.07
	_print("FEEL", Vector3(-0.03, 0.0, top), GearLook.INK, 0.018, left)
	_print("Z", Vector3(0.055, 0.0, top), GearLook.HINT, 0.016, left)
	for index: int in GrooveBook.FEEL_NAMES.size():
		var button: GearButton = GearButton.new(
			"feel:%d" % index, BUTTON, GrooveBook.FEEL_NAMES[index], LETTERS
		)
		_pot.add_part(button, left, Vector3(0.0, 0.0, top + 0.07 + index * BUTTON_PITCH))
		feels.append(button)
	# When a change is heard: at once, or on the next bar line.
	var switch_at: float = top + 0.07 + 3 * BUTTON_PITCH + 0.045
	_print("CHANGES", Vector3(-0.03, 0.0, switch_at - 0.058), GearLook.INK, 0.014, left)
	_print(
		BopPot.LANDS_KEY_NAME, Vector3(0.055, 0.0, switch_at - 0.058), GearLook.HINT, 0.016, left
	)
	for index: int in BopPot.LANDS_NAMES.size():
		var button: GearButton = GearButton.new(
			"lands:%d" % index, SWITCH, BopPot.LANDS_NAMES[index], LETTERS
		)
		_pot.add_part(button, left, Vector3((index - 0.5) * (SWITCH.x + 0.008), 0.0, switch_at))
		lands.append(button)
	play = GearButton.new("play", BIG_BUTTON, "PLAY", 0.022)
	_pot.add_part(play, left, Vector3(0.0, 0.0, WING.z / 2.0 - 0.17))
	_print("SPACE", Vector3(0.0, 0.0, WING.z / 2.0 - 0.09), GearLook.HINT, 0.014, left)

	_print("STYLE", Vector3(-0.03, 0.0, top), GearLook.INK, 0.018, right)
	_print("X", Vector3(0.06, 0.0, top), GearLook.HINT, 0.016, right)
	var books: Array[GrooveBook] = _pot.writer.books
	for index: int in mini(books.size(), 4):
		var button: GearButton = GearButton.new(
			"style:%d" % index, BUTTON, books[index].title, LETTERS
		)
		_pot.add_part(button, right, Vector3(0.0, 0.0, top + 0.07 + index * BUTTON_PITCH))
		styles.append(button)
	var below: float = top + 0.07 + 4 * BUTTON_PITCH + 0.02
	kit = GearButton.new("kit", Vector3(0.13, BUTTON.y, BUTTON.z), "KIT", LETTERS)
	_pot.add_part(kit, right, Vector3(-0.02, 0.0, below))
	_print("C", Vector3(0.072, 0.0, below), GearLook.HINT, 0.016, right)
	kit_name = _print("", Vector3(0.0, 0.0, below + 0.062), GearLook.INK, 0.017, right)
	var wipe: WipeButton = WipeButton.new("DRUMS")
	_pot.add_part(wipe, right, Vector3(0.04, 0.0, WING.z / 2.0 - 0.06))
	_print(
		WipeButton.KEY_HINT, Vector3(-0.05, 0.0, WING.z / 2.0 - 0.07), GearLook.HINT, 0.014, right
	)
	_print(WipeButton.UNDER, Vector3(-0.05, 0.0, WING.z / 2.0 - 0.045), GearLook.INK, 0.011, right)


## A wing on one side (-1 left, 1 right): a dark face in a candy frame on an
## arm from the bowl. Things on it are placed from its middle, on its face.
func _wing(side: float) -> Node3D:
	var frame: MeshInstance3D = Shapes.box(WING + Vector3(0.03, 0.0, 0.03), candy)
	frame.position = Vector3(side * WING_X, WING_Y - WING.y / 2.0 - 0.004, WING_Z)
	add_child(frame)
	var face: MeshInstance3D = Shapes.box(Vector3(WING.x - 0.015, 0.01, WING.z - 0.015), _face)
	face.position = Vector3(side * WING_X, WING_Y - 0.0045, WING_Z)
	add_child(face)
	var arm: MeshInstance3D = Shapes.box(Vector3(0.2, 0.07, 0.2), candy)
	arm.position = Vector3(side * (RIM_RADIUS + 0.06), WING_Y - 0.07, WING_Z)
	add_child(arm)
	var on: Node3D = Node3D.new()
	on.position = Vector3(side * WING_X, WING_Y, WING_Z)
	add_child(on)
	return on


## The mushroom stands on a tongue of candy that sticks out of the near rim,
## at the right of the lip screen.
func _build_fill() -> void:
	var tongue: MeshInstance3D = Shapes.box(LEDGE, candy)
	tongue.position = Vector3(FILL_AT.x, FILL_AT.y - LEDGE.y / 2.0, FILL_AT.z + 0.05)
	add_child(tongue)
	fill = PotBlob.new("fill", FILL_RADIUS, FILL_RADIUS * 0.8, FILL_STEM)
	_pot.add_part(fill, self, FILL_AT + Vector3(0.0, 0.0, 0.03))
	var hint_at: Vector3 = Vector3(FILL_AT.x, FILL_AT.y, FILL_AT.z + 0.05 + LEDGE.z / 2.0 - 0.016)
	_print("FILL  ENTER", hint_at, GearLook.DARK_INK, 0.015)


## The lip screen: on a tongue of candy out of the near rim, leaning up to
## whoever plays it, saying what the next turn of BUSY writes.
func _build_lip() -> void:
	var run: float = LIP.y * cos(LIP_LEAN)
	var tongue: MeshInstance3D = Shapes.box(Vector3(LIP.x + 0.06, 0.035, run + 0.1), candy)
	tongue.position = Vector3(0.0, LIP_AT.y - 0.02, LIP_AT.z - run / 2.0 + 0.02)
	add_child(tongue)
	var wedge: MeshInstance3D = Shapes.wedge(
		Vector3(LIP.x + GearScreen.BEZEL * 2.0, LIP.y * sin(LIP_LEAN), run), _face
	)
	wedge.position = Vector3(0.0, LIP_AT.y + LIP.y * sin(LIP_LEAN) / 2.0, LIP_AT.z - run / 2.0)
	add_child(wedge)
	lip = GearScreen.new(LIP, LIP_PIXELS, PotScreen.new(_pot))
	lip.position = LIP_AT
	lip.rotation.x = LIP_LEAN
	lip.translate_object_local(Vector3(0.0, GearScreen.THICKNESS + 0.001, 0.0))
	add_child(lip)
	lip.on_demand = true


## A ledge out of the far rim, leaning up to whoever plays it: the lamps (AS
## SENT, CHANGED ON DRUM MACHINE) and TAKE BACK.
func _build_panel() -> void:
	var ledge: Node3D = Node3D.new()
	ledge.position = PANEL_AT
	ledge.rotation.x = PANEL_LEAN
	add_child(ledge)
	var board: MeshInstance3D = Shapes.box(Vector3(PANEL_WIDE + 0.05, 0.02, 0.2), _face)
	board.position = Vector3(0.0, -0.01, 0.0)
	ledge.add_child(board)
	var rim: MeshInstance3D = Shapes.box(Vector3(PANEL_WIDE + 0.07, 0.024, 0.22), candy)
	rim.position = Vector3(0.0, -0.016, 0.0)
	add_child(rim)
	rim.transform = ledge.transform * rim.transform
	# Two candy legs behind it hold it up off the rim.
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = Shapes.box(Vector3(0.05, PANEL_AT.y - RIM_Y + 0.02, 0.05), candy)
		leg.position = Vector3(
			side * PANEL_WIDE * 0.35, (PANEL_AT.y + RIM_Y) / 2.0 - 0.01, PANEL_AT.z - 0.07
		)
		add_child(leg)
	lamps = PlugPanel.new(_pot, _pot.plug, PANEL_WIDE)
	lamps.position = Vector3(0.0, 0.001, -0.09)
	ledge.add_child(lamps)


## Lettering lying on the floor of the pot, or on a wing.
func _print(text: String, at: Vector3, color: Color, height: float, onto: Node3D = self) -> Label3D:
	var label: Label3D = GearLook.print_on(text, height, color)
	label.position = at + Vector3.UP * GearLook.PRINT_LIFT
	onto.add_child(label)
	return label


## Every piece of the pot made of one material, as one mesh: one thing to
## draw instead of a dozen.
func _merge(material: Material) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	var found: int = 0
	for child: Node in get_children():
		var piece: MeshInstance3D = child as MeshInstance3D
		if piece == null or piece.material_override != material:
			continue
		for surface: int in piece.mesh.get_surface_count():
			tool.append_from(piece.mesh, surface, piece.transform)
		remove_child(piece)
		piece.free()
		found += 1
	if found == 0:
		return
	var whole: MeshInstance3D = MeshInstance3D.new()
	whole.mesh = tool.commit()
	whole.material_override = material
	add_child(whole)


## Lettering, the buttons on the wings, the floor and the wall cast no
## shadow: they lie flat, and every shadow is the whole thing drawn again.
static func _no_small_shadows(node: Node) -> void:
	for child: Node in node.get_children():
		var drawn: GeometryInstance3D = child as GeometryInstance3D
		var flat: bool = (
			child is Label3D
			or node is GearButton
			or (
				child.get_parent() is PotBody
				and drawn != null
				and drawn.material_override is ShaderMaterial
			)
		)
		if drawn != null and flat:
			drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_no_small_shadows(child)
