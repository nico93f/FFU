class_name CrankLook
extends Object
## What the Crank is made of: a warm reddish wood, brass, steel, glass and a
## cream card. It stands in the studio, so like the room's own surfaces it
## takes the room's warm ambient light instead of the party's (see
## `StudioLook`).

const WOOD: Shader = preload("res://src/gear/crank/shaders/wood.gdshader")
const DRUM: Shader = preload("res://src/gear/crank/shaders/drum.gdshader")
const PIN: Shader = preload("res://src/gear/crank/shaders/pin.gdshader")
const SPARK: Shader = preload("res://src/gear/crank/shaders/spark.gdshader")
const TOOTH: Shader = preload("res://src/gear/crank/shaders/tooth.gdshader")

const BRASS: Color = Color(0.72, 0.5, 0.2)
const DARK_BRASS: Color = Color(0.38, 0.25, 0.1)
const STEEL: Color = Color(0.72, 0.74, 0.78)
const FELT: Color = Color(0.09, 0.05, 0.04)
const CARD: Color = Color(0.95, 0.89, 0.74)
const HANDLE: Color = Color(0.55, 0.34, 0.17)
## Lettering burnt into the wood and printed on the card.
const INK: Color = Color(0.98, 0.86, 0.62)
const CARD_INK: Color = Color(0.17, 0.1, 0.06)

static var _cache: Dictionary[String, Material] = {}


static func wood() -> Material:
	if not _cache.has("wood"):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = WOOD
		_cache["wood"] = made
	return _cache["wood"]


## The same wood, darker, for the legs and the faceplate's inlay.
static func dark_wood() -> Material:
	if not _cache.has("dark_wood"):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = WOOD
		made.set_shader_parameter(&"light_wood", Color(0.16, 0.075, 0.04))
		made.set_shader_parameter(&"dark_wood", Color(0.08, 0.035, 0.02))
		_cache["dark_wood"] = made
	return _cache["dark_wood"]


static func brass() -> Material:
	return _metal("brass", BRASS, 0.32, 0.55)


static func dark_brass() -> Material:
	return _metal("dark_brass", DARK_BRASS, 0.45, 0.5)


static func steel() -> Material:
	return _metal("steel", STEEL, 0.25, 0.9)


static func felt() -> Material:
	return _paint("felt", FELT, 1.0)


static func card() -> Material:
	return _paint("card", CARD, 0.9)


static func handle() -> Material:
	return _paint("handle", HANDLE, 0.35)


static func glass() -> Material:
	return StudioLook.glass()


## The comb's teeth: steel, each lit by its own pluck (a MultiMesh's custom
## data).
static func tooth() -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = TOOTH
	return made


static func drum() -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = DRUM
	return made


## The spark at a tooth: one material for every tooth, each with its own
## colour (`tint`, a per-instance parameter).
static func spark() -> Material:
	if not _cache.has("spark"):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = SPARK
		_cache["spark"] = made
	return _cache["spark"]


static func pin() -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = PIN
	return made


static func _metal(key: String, color: Color, roughness: float, metallic: float) -> Material:
	if not _cache.has(key):
		var made: StandardMaterial3D = _plain(color, roughness)
		made.metallic = metallic
		_cache[key] = made
	return _cache[key]


static func _paint(key: String, color: Color, roughness: float) -> Material:
	if not _cache.has(key):
		_cache[key] = _plain(color, roughness)
	return _cache[key]


## Lit by the studio's lamps and by the room's warm light, as its own
## surfaces are.
static func _plain(color: Color, roughness: float) -> StandardMaterial3D:
	var made: StandardMaterial3D = Shapes.paint(color, 0.0, roughness)
	made.disable_ambient_light = true
	made.emission_enabled = true
	made.emission = color * StudioLook.AMBIENT * StudioLook.AMBIENT_ENERGY
	made.emission_energy_multiplier = 1.0
	return made
