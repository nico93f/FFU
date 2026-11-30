class_name StudioLook
extends RefCounted
## The studio's look, in one place: warm wood, plaster, cloth on the walls,
## warm lamps. Nothing in it is the party's.

const PLANKS: Shader = preload("res://src/studio/shaders/planks.gdshader")
## A room's other floors and walls, and the night through a window that is
## not onto the party (iteration 18, package D).
const SURFACE: Shader = preload("res://src/studio/shaders/surface.gdshader")
const NIGHT: Shader = preload("res://src/studio/shaders/night.gdshader")
## The looks a room's floor and walls can have (`studio_room`'s `flooring`
## and `walls`), the surface shader's pattern for each, and each one's own
## colour (a room's colour given takes its place).
const FLOORS: Dictionary[String, int] = {"boards": -1, "carpet": 0, "concrete": 1, "tiles": 2}
const WALL_LOOKS: Dictionary[String, int] = {"plaster": -1, "wood": 3, "brick": 4, "panels": 5}
const OWN_COLOURS: Dictionary[String, Color] = {
	"carpet": Color(0.42, 0.2, 0.17),
	"concrete": Color(0.46, 0.43, 0.4),
	"tiles": Color(0.62, 0.34, 0.22),
	"wood": Color(0.5, 0.32, 0.19),
	"brick": Color(0.56, 0.28, 0.19),
	"panels": Color(0.4, 0.24, 0.14),
}

const PLASTER: Color = Color(0.6, 0.47, 0.37)
const CEILING: Color = Color(0.22, 0.16, 0.13)
const WOOD: Color = Color(0.45, 0.27, 0.15)
const DARK_WOOD: Color = Color(0.24, 0.14, 0.09)
## The cloth of the panels on the walls, the sofa and the rug.
const CLOTH: Array[Color] = [
	Color(0.56, 0.24, 0.14),
	Color(0.66, 0.48, 0.2),
	Color(0.34, 0.37, 0.22),
	Color(0.24, 0.33, 0.34),
]
const SOFA: Color = Color(0.5, 0.29, 0.17)
const RUG: Color = Color(0.42, 0.22, 0.16)
const LEAF: Color = Color(0.2, 0.36, 0.17)
const POT: Color = Color(0.62, 0.36, 0.24)
## The lamps: their light and the glow of a bulb.
const LAMP: Color = Color(1.0, 0.72, 0.46)
const BULB: Color = Color(1.0, 0.8, 0.55)
## The light that is everywhere in the room, from nowhere in particular: warm,
## in place of the party's violet. The room's own surfaces take this and not
## the party's (`_paint`): a probe that would do it for everything in the room
## leaves textures behind at exit.
const AMBIENT: Color = Color(0.55, 0.4, 0.29)
const AMBIENT_ENERGY: float = 0.7

static var _cache: Dictionary[String, Material] = {}


static func plaster() -> Material:
	return _paint("plaster", PLASTER, 0.95)


static func ceiling() -> Material:
	return _paint("ceiling", CEILING, 0.8)


static func wood() -> Material:
	return _paint("wood", WOOD, 0.5)


static func dark_wood() -> Material:
	return _paint("dark_wood", DARK_WOOD, 0.55)


static func cloth(which: int) -> Material:
	return _paint("cloth%d" % which, CLOTH[posmod(which, CLOTH.size())], 1.0)


static func sofa() -> Material:
	return _paint("sofa", SOFA, 0.95)


static func rug() -> Material:
	return _paint("rug", RUG, 1.0)


static func leaf() -> Material:
	return _paint("leaf", LEAF, 0.8)


static func pot() -> Material:
	return _paint("pot", POT, 0.7)


static func metal() -> Material:
	if not _cache.has("metal"):
		var made: StandardMaterial3D = (
			_paint("metal", Color(0.16, 0.15, 0.15), 0.35) as StandardMaterial3D
		)
		made.metallic = 0.8
	return _cache["metal"]


## The strip of warm light along the top of a wall.
static func cove() -> Material:
	if not _cache.has("cove"):
		_cache["cove"] = Shapes.paint(Color(1.0, 0.7, 0.4), 2.5, 0.5)
	return _cache["cove"]


static func bulb() -> Material:
	if not _cache.has("bulb"):
		_cache["bulb"] = Shapes.paint(BULB, 4.0, 0.4)
	return _cache["bulb"]


## The floor: boards of warm wood, each a little different.
static func floor_boards() -> Material:
	if not _cache.has("planks"):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = PLANKS
		_cache["planks"] = made
	return _cache["planks"]


## A room's floor in a look (`FLOORS`), in its own colour or `colour` (its
## alpha at nothing: its own). Boards are today's floor.
static func floor_of(look: String, colour: Color) -> Material:
	var own: bool = colour.a <= 0.0
	if look == "boards" or not FLOORS.has(look):
		if own:
			return floor_boards()
		var key: String = "planks%s" % colour.to_html(false)
		if not _cache.has(key):
			var made: ShaderMaterial = ShaderMaterial.new()
			made.shader = PLANKS
			made.set_shader_parameter(&"light_wood", Color(colour, 1.0))
			made.set_shader_parameter(&"dark_wood", Color(colour, 1.0).darkened(0.34))
			_cache[key] = made
		return _cache[key]
	return _surface(look, FLOORS[look], colour, false)


## A room's walls in a look (`WALL_LOOKS`), in its own colour or `colour`.
## Plaster is today's walls (a colour given paints it).
static func walls_of(look: String, colour: Color) -> Material:
	var own: bool = colour.a <= 0.0
	if look == "plaster" or not WALL_LOOKS.has(look):
		return plaster() if own else tinted(Color(colour, 1.0), 0.95)
	return _surface(look, WALL_LOOKS[look], colour, true)


## A surface of the room in any colour, lit as the room's are.
static func tinted(color: Color, roughness: float) -> Material:
	return _paint("tint%s%.2f" % [color.to_html(false), roughness], color, roughness)


## The night through a window not onto the party, `size` metres.
static func night(size: Vector2) -> Material:
	var key: String = "night%.2fx%.2f" % [size.x, size.y]
	if not _cache.has(key):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = NIGHT
		made.set_shader_parameter(&"size", size)
		_cache[key] = made
	return _cache[key]


## Glass: hardly there, with a little shine.
static func glass() -> Material:
	if not _cache.has("glass"):
		var made: StandardMaterial3D = StandardMaterial3D.new()
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.albedo_color = Color(0.7, 0.82, 0.86, 0.07)
		made.roughness = 0.04
		made.metallic_specular = 0.9
		made.rim_enabled = true
		made.rim = 0.25
		made.rim_tint = 0.2
		_cache["glass"] = made
	return _cache["glass"]


static func _surface(look: String, pattern: int, colour: Color, wall: bool) -> Material:
	var own: bool = colour.a <= 0.0
	var key: String = "%s%s" % [look, "" if own else colour.to_html(false)]
	if not _cache.has(key):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = SURFACE
		made.set_shader_parameter(&"pattern", pattern)
		made.set_shader_parameter(&"on_wall", wall)
		made.set_shader_parameter(&"base", OWN_COLOURS[look] if own else Color(colour, 1.0))
		made.set_shader_parameter(&"upper", PLASTER)
		made.set_shader_parameter(&"ambient", AMBIENT)
		made.set_shader_parameter(&"ambient_energy", AMBIENT_ENERGY)
		_cache[key] = made
	return _cache[key]


## A surface of the room: lit by its lamps, and by the room's own warm
## ambient light instead of the party's.
static func _paint(key: String, color: Color, roughness: float) -> Material:
	if not _cache.has(key):
		var made: StandardMaterial3D = Shapes.paint(color, 0.0, roughness)
		made.disable_ambient_light = true
		made.emission_enabled = true
		made.emission = color * AMBIENT * AMBIENT_ENERGY
		_cache[key] = made
	return _cache[key]
