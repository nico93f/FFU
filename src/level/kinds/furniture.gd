@tool
class_name FurniturePiece
extends StudioGearPiece
## A piece of a studio's furniture (iteration 18, package B): a sofa (the
## master is worked from one), a table (the crate of empties stands on one),
## a plant, a floor lamp, a monitor on the wall that pulses with the studio's
## song, or a rug; since package D a bed, a desk (the crate stands on one
## too), a lamp hanging from the ceiling, and cloth panels on a wall. The
## solid ones are what the cables lie round and the player walks round.
## `size` is a table's, a rug's, a bed's and a desk's (across, high, deep),
## and a wall of cloth panels' (across, high, how thick: as many panels of
## about a metre as fill it); `colour`, with any solidity, paints its main
## part (none: its own colours). Its origin is on the floor in its middle; a
## monitor's and a cloth panel's on the wall's face, facing into the room
## along its +Z (the panels' foot `PANELS_FROM` up, raised by its y); a
## bed's head at its -Z; a ceiling lamp hangs from the room's ceiling over
## it.

const KIND: StringName = &"furniture"
## A plant's and a floor lamp's footprint (their radius), how high each is.
const PLANT_RADIUS: float = 0.24
const LAMP_RADIUS: float = 0.17
const HIGHS: Dictionary[String, float] = {"plant": 0.9, "floor_lamp": 1.7, "rug": 0.02}
## How high a wall of cloth panels starts over the floor (its y raises it).
const PANELS_FROM: float = 0.8

## What it is.
@export_enum(
	"sofa",
	"table",
	"plant",
	"floor_lamp",
	"monitor",
	"rug",
	"bed",
	"desk",
	"ceiling_lamp",
	"cloth_panel",
)
var what: String = "sofa"
## A table's, a rug's, a bed's or a desk's size: across, high, deep; cloth
## panels': across, high, thick.
@export var size: Vector3 = Vector3(1.5, 0.76, 0.45)
## Its main part's colour (none, the alpha at nothing: its own).
@export var colour: Color = Color(0.0, 0.0, 0.0, 0.0)

## What the game made of it (the sofa, for the master's seat; a monitor).
var made: Node3D = null


## A table and the rest are not what the camera stays in front of.
func blocks_view() -> bool:
	return false


func _what() -> String:
	return what


func _tell(facts: LevelFacts) -> void:
	super(facts)
	# The crate stands on a table's top, or a desk's.
	if what == "table" or what == "desk":
		facts.add_box(transform, size)


func _on_a_wall() -> bool:
	return what == "monitor" or what == "cloth_panel"


func _swivels() -> bool:
	return what == "monitor"


## A lamp hanging from the ceiling is the ceiling's.
func side_of_room() -> int:
	if what == "ceiling_lamp":
		return StudioBox.CEILING
	return super()


func _scaled(by: Vector3) -> void:
	size = (size * by).max(Vector3(0.05, 0.01, 0.05))


func _body() -> Rect2:
	match what:
		"sofa":
			return Rect2(
				-StudioSofa.SIZE.x / 2.0,
				-StudioSofa.SIZE.z / 2.0,
				StudioSofa.SIZE.x,
				StudioSofa.SIZE.z
			)
		"table":
			return Rect2(-size.x / 2.0, -size.z / 2.0, size.x, size.z)
		"plant":
			return Rect2(-PLANT_RADIUS, -PLANT_RADIUS, PLANT_RADIUS * 2.0, PLANT_RADIUS * 2.0)
		"floor_lamp":
			return Rect2(-LAMP_RADIUS, -LAMP_RADIUS, LAMP_RADIUS * 2.0, LAMP_RADIUS * 2.0)
		"bed", "desk":
			var kept: Vector3 = StudioFurniture.kept(what, size)
			return Rect2(-kept.x / 2.0, -kept.z / 2.0, kept.x, kept.z)
	return Rect2()


func _round() -> bool:
	return what in ["plant", "floor_lamp"]


func _high() -> float:
	if what == "sofa":
		return StudioSofa.BACK_HEIGHT
	if what == "table":
		return size.y
	if what in ["bed", "desk"]:
		return StudioFurniture.kept(what, size).y
	return HIGHS.get(what, 1.0)


## How high the room's ceiling is over this piece's foot (today's room's on
## its own).
func _ceiling() -> float:
	var high: float = StudioBox.TODAY.y
	if facts != null and facts.studio != null:
		high = facts.studio.box.high
	return high - position.y


func _title(_as: StudioFacts.Placed) -> String:
	return ""


## Built as it is, in the game and in the editor (a monitor, which pulses
## with the studio's song, only in the game: a stand-in in the editor; and
## in the editor without what is solid, which it has no use for and which a
## piece scaled out of shape would only spoil).
func _build() -> void:
	made = null
	var thing: Node3D = null
	match what:
		"sofa":
			thing = Node3D.new()
			StudioSofa.make_into(thing, _paint(StudioLook.sofa()))
		"table":
			thing = _table(size, _paint(StudioLook.wood()))
		"plant":
			thing = _plant(position, _paint(StudioLook.pot()))
		"floor_lamp":
			thing = _floor_lamp()
		"monitor":
			if studio != null:
				thing = StudioMonitor.new(studio.music, true)
		"rug":
			thing = _rug(size, _paint(StudioLook.rug()))
		"bed":
			thing = StudioFurniture.bed(StudioFurniture.kept(what, size), colour)
		"desk":
			thing = StudioFurniture.desk(
				StudioFurniture.kept(what, size), _paint(StudioLook.wood())
			)
		"ceiling_lamp":
			thing = StudioFurniture.ceiling_lamp(_ceiling())
		"cloth_panel":
			thing = StudioFurniture.cloth_panels(size, colour, PANELS_FROM)
	if thing == null:
		return
	if _in_editor():
		for shape: Node in thing.find_children("*", "CollisionShape3D", true, false):
			shape.get_parent().remove_child(shape)
			shape.free()
	made = add_part(thing)


func _sketch() -> void:
	_build()
	if what == "monitor":
		var cabinet: Vector3 = StudioMonitor.CABINET
		ghost_box(
			cabinet,
			Vector3(
				0.0,
				StudioMonitor.WALL_HEIGHT + cabinet.y / 2.0,
				StudioMonitor.WALL_GAP + cabinet.z / 2.0
			),
			Color(0.3, 0.25, 0.2, 0.8)
		)


func _paint(own: Material) -> Material:
	if colour.a <= 0.0:
		return own
	return Shapes.paint(Color(colour, 1.0), 0.0, 0.7)


## An empty table: a top on four legs, solid down to the floor (no smaller
## than a stool).
static func _table(asked: Vector3, top: Material) -> StaticBody3D:
	var table_size: Vector3 = asked.max(Vector3(0.2, 0.15, 0.2))
	var table: StaticBody3D = Shapes.solid_box(Vector3(table_size.x, 0.05, table_size.z), top)
	table.position = Vector3(0.0, table_size.y - 0.025, 0.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var leg: MeshInstance3D = Shapes.box(
			Vector3(0.05, table_size.y - 0.05, 0.05), StudioLook.dark_wood()
		)
		leg.position = Vector3(
			corner.x * (table_size.x / 2.0 - 0.06),
			-(table_size.y - 0.05) / 2.0 - 0.025,
			corner.y * (table_size.z / 2.0 - 0.06)
		)
		table.add_child(leg)
	var legs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(table_size.x - 0.1, table_size.y - 0.05, table_size.z - 0.1)
	legs.shape = shape
	legs.position = Vector3(0.0, -table_size.y / 2.0, 0.0)
	table.add_child(legs)
	return table


## A plant in a pot: a few leaves made of squashed balls, as the dice say
## from where it stands (in the studio's space as the playground had it
## before the studio had a file of its own, 13 m on: today's two grow as
## they did).
static func _plant(at: Vector3, pot_paint: Material) -> Node3D:
	var plant: Node3D = Node3D.new()
	var pot: MeshInstance3D = Shapes.cylinder(0.22, 0.42, pot_paint)
	pot.position.y = 0.21
	plant.add_child(pot)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = int(at.x * 100.0 + (at.z + 13.0) * 7.0)
	for leaf: int in 9:
		var ball: MeshInstance3D = Shapes.sphere(0.2, StudioLook.leaf())
		var turn: float = leaf * TAU / 9.0 + dice.randf() * 0.4
		var out: float = 0.12 + dice.randf() * 0.16
		ball.position = Vector3(cos(turn) * out, 0.62 + dice.randf() * 0.75, sin(turn) * out)
		ball.scale = Vector3(0.55, 1.5 + dice.randf() * 0.6, 0.3)
		ball.rotation = Vector3(dice.randf_range(-0.5, 0.5), turn, dice.randf_range(-0.5, 0.5))
		plant.add_child(ball)
	var stem: StaticBody3D = StaticBody3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = PLANT_RADIUS
	shape.height = 0.9
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.45
	stem.add_child(collider)
	plant.add_child(stem)
	return plant


## A floor lamp: a pole, a cloth shade, a warm light under it.
static func _floor_lamp() -> Node3D:
	var lamp: Node3D = Node3D.new()
	var pole: MeshInstance3D = Shapes.cylinder(0.02, 1.55, StudioLook.metal())
	pole.position.y = 0.78
	lamp.add_child(pole)
	var foot: MeshInstance3D = Shapes.cylinder(LAMP_RADIUS, 0.03, StudioLook.metal())
	foot.position.y = 0.015
	lamp.add_child(foot)
	var shade_paint: StandardMaterial3D = Shapes.paint(Color(0.95, 0.78, 0.55), 1.1, 0.9)
	var shade: MeshInstance3D = Shapes.cylinder(0.24, 0.34, shade_paint)
	(shade.mesh as CylinderMesh).top_radius = 0.16
	shade.position.y = 1.62
	lamp.add_child(shade)
	var stand: StaticBody3D = StaticBody3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = LAMP_RADIUS
	shape.height = 1.7
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.85
	stand.add_child(collider)
	lamp.add_child(stand)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = StudioLook.LAMP
	light.light_energy = 1.3
	light.omni_range = 3.6
	light.omni_attenuation = 1.3
	light.position.y = 1.5
	lamp.add_child(light)
	return lamp


## A rug: rust, with a band of mustard (three layers, a hair apart).
static func _rug(asked: Vector3, main: Material) -> Node3D:
	var rug_size: Vector3 = asked.max(Vector3(0.6, 0.01, 0.6))
	var rug: Node3D = Node3D.new()
	var layers: Array[Array] = [
		[Vector3(rug_size.x, 0.012, rug_size.z), main, 0.006],
		[Vector3(rug_size.x - 0.3, 0.014, rug_size.z - 0.3), StudioLook.cloth(1), 0.007],
		[Vector3(rug_size.x - 0.5, 0.016, rug_size.z - 0.5), main, 0.008],
	]
	for layer: Array in layers:
		var cloth: MeshInstance3D = Shapes.box(layer[0], layer[1])
		cloth.position.y = layer[2]
		rug.add_child(cloth)
	return rug
