class_name LaptopBody
extends Node3D
## The laptop as an object: a little table, and on it a laptop with its lid
## folded far back, so that whoever plays it sees the party over it. The
## number row of its keyboard is the effects, one key each, lit in the
## effect's colour with its name on it; the other keys are only keys. The
## screen on the lid, 16 by 9, is the DAW (`LaptopScreen`), and the spots of
## its touchscreen (`ScreenSpot`s, laid out by `DawPage`) lie on `surface`,
## over the glass. It builds all of that and lights it; what the keys do is
## `Laptop`.
##
## Its origin is on the floor in the middle of the table, and the player
## stands on the +Z side. The keys lie on `deck`, the top of the laptop: its
## origin is the middle of that top surface, -Z away from the player, +Y up.
## All measurements are metres, and as large as the other instruments', to
## the scale of the character's hands.

const TABLE_TOP: float = 0.9
const TABLE: Vector3 = Vector3(1.36, 0.05, 0.8)
const TABLE_LEG: float = 0.05
## The laptop: how big its bottom half is, and where its middle sits on the
## table (a little towards the player).
const BASE: Vector3 = Vector3(1.08, 0.032, 0.57)
const BASE_Z: float = 0.03
## The top of the keys' surface.
const TOP: float = TABLE_TOP + BASE.y
## The near edge of the laptop, from its middle.
const NEAR_Z: float = BASE.z / 2.0
const FAR_Z: float = -BASE.z / 2.0

## The row of effect keys (the number row): its middle, how big a key is and
## how far apart.
const EFFECT_Z: float = -0.205
const EFFECT_KEY: Vector3 = Vector3(0.074, 0.013, 0.07)
const EFFECT_PITCH: float = 0.08
## Where the number of each key is printed, nearer the player.
const NUMBER_Z: float = -0.155
## The plain keys: rows from the far one to the space bar, and a key's size.
const ROWS_Z: Array[float] = [-0.105, -0.04, 0.025, 0.09]
const ROW_KEYS: Array[int] = [13, 12, 11, 0]
const PLAIN_KEY: Vector3 = Vector3(0.062, 0.01, 0.056)
const PLAIN_PITCH: float = 0.07
const SPACE_BAR: Vector3 = Vector3(0.42, 0.01, 0.056)
const TRACKPAD: Vector3 = Vector3(0.3, 0.003, 0.13)
const TRACKPAD_Z: float = 0.205

## The lid: hinged along the far edge, opened this far back (radians from
## lying flat behind the laptop), with the screen set into it.
const LID: Vector3 = Vector3(1.04, 0.02, 0.6)
const LID_OPEN: float = 0.7
const SCREEN_SIZE: Vector2 = Vector2(0.96, 0.54)
const SCREEN_PIXELS: Vector2i = Vector2i(1280, 720)

const SHELL: Color = Color(0.11, 0.11, 0.14)
const PLAIN: Color = Color(0.06, 0.06, 0.075)
const WOOD: Color = Color(0.16, 0.1, 0.08)

## The effect keys, in the order of `Deck.IDS`.
var keys: Array[GearButton] = []
var deck: Node3D
var lid: Node3D
## Where the screen's spots lie: the picture's bottom edge, in its middle.
var surface: Node3D

var _laptop: Laptop
var _glow: OmniLight3D
var _screen_light: OmniLight3D
var _strip: StandardMaterial3D


func _init(laptop: Laptop, screen_face: Control) -> void:
	_laptop = laptop
	deck = Node3D.new()
	deck.position = Vector3(0.0, TOP, BASE_Z)
	add_child(deck)
	_build_table()
	_build_base()
	_build_effect_keys()
	_build_plain_keys()
	_build_lid(screen_face)


func _process(_delta: float) -> void:
	var beat: float = 1.0 - Music.beat_phase
	var strongest: float = 0.0
	var color: Color = Color(0.5, 0.55, 0.8)
	for index: int in keys.size():
		var effect: StringName = Deck.IDS[index]
		var key: GearButton = keys[index]
		var amount: float = Deck.amount(effect)
		var held: bool = _laptop.deck != null and _laptop.deck.is_held(effect)
		var tint: Color = Deck.COLORS[index]
		if held:
			key.light(tint.lerp(Color.WHITE, 0.25), 1.6 + amount * 1.6)
		elif amount > 0.02:
			# Still going out (an echo ringing, a filter opening).
			key.light(tint, 0.4 + amount)
		else:
			key.light(tint, 0.32 + beat * 0.12)
		if amount > strongest:
			strongest = amount
			color = tint
	_glow.light_color = color
	_glow.light_energy = 0.25 + strongest * 2.4
	_screen_light.light_color = color.lerp(Color(0.6, 0.7, 1.0), 0.5)
	_screen_light.light_energy = 0.35 + strongest * 1.2
	GearLook.light(_strip, color, 1.0 + strongest * 5.0 + beat * 0.5)


## Where an effect key is, across the laptop.
static func key_x(index: int) -> float:
	return (index - (Deck.IDS.size() - 1) / 2.0) * EFFECT_PITCH


## The middle of the screen's picture, in the laptop's space.
static func screen_middle() -> Vector3:
	var on_lid: Vector3 = Vector3(0.0, GearScreen.THICKNESS * 0.5, -LID.z / 2.0)
	return Vector3(0.0, TOP, BASE_Z + FAR_Z) + Basis(Vector3.RIGHT, LID_OPEN) * on_lid


## The way the screen faces, in the laptop's space.
static func screen_facing() -> Vector3:
	return Basis(Vector3.RIGHT, LID_OPEN) * Vector3.UP


# --- building ---


func _build_table() -> void:
	var wood: StandardMaterial3D = Shapes.paint(WOOD, 0.0, 0.6)
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.4)
	var top: MeshInstance3D = Shapes.box(TABLE, wood)
	top.position.y = TABLE_TOP - TABLE.y / 2.0
	add_child(top)
	var leg_height: float = TABLE_TOP - TABLE.y
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg: MeshInstance3D = Shapes.box(Vector3(TABLE_LEG, leg_height, TABLE_LEG), metal)
			leg.position = Vector3(
				x * (TABLE.x / 2.0 - 0.07), leg_height / 2.0, z * (TABLE.z / 2.0 - 0.07)
			)
			add_child(leg)

	# Something to walk into, the size of the table.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(TABLE.x, TABLE_TOP + 0.3, TABLE.z)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y / 2.0
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)

	# A lamp over it, as over every instrument, and the glow of what is held.
	var lamp: SpotLight3D = GearLook.lamp(20.0, 2.0)
	lamp.position = Vector3(0.0, 4.6, 0.1)
	add_child(lamp)
	_glow = OmniLight3D.new()
	_glow.omni_range = 3.0
	_glow.position = Vector3(0.0, 0.5, 0.0)
	add_child(_glow)


func _build_base() -> void:
	var shell: StandardMaterial3D = Shapes.paint(SHELL, 0.0, 0.35)
	var base: MeshInstance3D = Shapes.box(BASE, shell)
	base.position = Vector3(0.0, -BASE.y / 2.0, 0.0)
	deck.add_child(base)
	var pad: MeshInstance3D = Shapes.box(TRACKPAD, Shapes.paint(PLAIN, 0.0, 0.25))
	pad.position = Vector3(0.0, TRACKPAD.y / 2.0, TRACKPAD_Z)
	deck.add_child(pad)
	# A strip of light along the front edge, in the colour of what is held.
	_strip = GearLook.plastic(Color(0.02, 0.02, 0.03), 0.3)
	var strip: MeshInstance3D = Shapes.box(Vector3(BASE.x - 0.1, 0.008, 0.004), _strip)
	strip.position = Vector3(0.0, -BASE.y * 0.5, NEAR_Z + 0.002)
	deck.add_child(strip)


## The number row: one key for each effect, its name on it and its number
## of the computer keyboard printed in front of it.
func _build_effect_keys() -> void:
	for index: int in Deck.IDS.size():
		var effect: StringName = Deck.IDS[index]
		var key: GearButton = GearButton.new(String(effect), EFFECT_KEY, Deck.LABELS[index], 0.0125)
		_laptop.add_part(key, deck, Vector3(key_x(index), 0.0, EFFECT_Z))
		keys.append(key)
		GearLook.print_at(
			deck, Deck.key_of(effect), Vector2(key_x(index), NUMBER_Z), GearLook.HINT, 0, 0.013
		)
	var edge: float = key_x(Deck.IDS.size() - 1) + EFFECT_PITCH / 2.0
	GearLook.print_at(deck, "HOLD", Vector2(-edge - 0.04, EFFECT_Z), GearLook.INK, 0, 0.012)


## The rest of the keyboard, which does nothing: one mesh for all of it.
func _build_plain_keys() -> void:
	var places: Array[Transform3D] = []
	for row: int in ROWS_Z.size():
		var count: int = ROW_KEYS[row]
		for index: int in count:
			var x: float = (index - (count - 1) / 2.0) * PLAIN_PITCH + row * 0.012
			places.append(
				Transform3D(Basis.from_scale(PLAIN_KEY), Vector3(x, PLAIN_KEY.y / 2.0, ROWS_Z[row]))
			)
	places.append(
		Transform3D(
			Basis.from_scale(SPACE_BAR), Vector3(0.0, SPACE_BAR.y / 2.0, ROWS_Z[ROWS_Z.size() - 1])
		)
	)
	var cube: BoxMesh = BoxMesh.new()
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = cube
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, places[index])
	var keys_mesh: MultiMeshInstance3D = MultiMeshInstance3D.new()
	keys_mesh.multimesh = many
	keys_mesh.material_override = Shapes.paint(PLAIN, 0.0, 0.45)
	deck.add_child(keys_mesh)


## The lid, folded far back, with the screen in it facing the player.
func _build_lid(face: Control) -> void:
	lid = Node3D.new()
	lid.position = Vector3(0.0, 0.0, FAR_Z)
	lid.rotation.x = LID_OPEN
	deck.add_child(lid)
	var back: MeshInstance3D = Shapes.box(LID, Shapes.paint(SHELL, 0.0, 0.35))
	back.position = Vector3(0.0, -LID.y / 2.0, -LID.z / 2.0)
	lid.add_child(back)
	var screen: GearScreen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, face)
	screen.position = Vector3(0.0, GearScreen.THICKNESS * 0.5, -(LID.z - SCREEN_SIZE.y) / 2.0)
	lid.add_child(screen)
	surface = Node3D.new()
	surface.position = screen.position
	lid.add_child(surface)
	_laptop.page.surface = surface
	_screen_light = OmniLight3D.new()
	_screen_light.omni_range = 1.6
	_screen_light.position = Vector3(0.0, 0.25, -LID.z * 0.5)
	lid.add_child(_screen_light)
