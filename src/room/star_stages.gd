class_name StarStages
extends Node3D
## The stars' platforms (iteration 9, package D): one for each of the level's
## star spots (`LevelFacts.star_spots`), built here, and the spotlight over
## each. A platform is a round drum from the floor up to its spot's top,
## solid for the player, the things and the guests' bodies, and on
## `CameraRig.BLOCKS_VIEW` like the stand, so that the follow camera stays
## out of it. Thin upright lines of light run round the drum, a band of
## light climbs them on every beat, a ring of light runs round its top edge,
## and a star is drawn in light on its top (`shaders/star_stage.gdshader`).
##
## Empty, a spot is dim and in its colour, breathing with the kick: it says
## "somebody could dance here". With a star on it (`crowd.stars`) the
## spotlight comes up white and warm with a beam through the fog, and the
## lines and the star flash on every kick; it all flashes up as a star lands.
## Over an instrument (`PostFx.steady`) the spots are held down, as the
## room's moving lights are.

const SHADER: Shader = preload("res://src/room/shaders/star_stage.gdshader")
## The spotlights hang this far under the ceiling, and are this bright: empty
## and with a star, and how much of a beam each throws through the fog.
const HUNG_UNDER: float = 0.4
const LIGHT_EMPTY: float = 1.5
const LIGHT_STAR: float = 8.0
const BEAM_EMPTY: float = 1.0
const BEAM_STAR: float = 10.0
## How much wider than its top the light falls, in metres at the top.
const LIGHT_SPILL: float = 0.5
## How bright its lines and its star are, at rest and on a kick: empty and
## with a star.
const GLOW_EMPTY: Vector2 = Vector2(0.9, 2.2)
const GLOW_STAR: Vector2 = Vector2(2.0, 6.0)
## The flash as a star lands: how much, and how fast it fades (a second's
## share).
const FLASH: float = 2.5
const FLASH_FADES: float = 1.6
## How much of the light is left while the picture is held steady over an
## instrument.
const STEADY_SHARE: float = 0.35
## The platforms' colours, round the spots in turn: the room's neon, gold
## and violet.
const COLORS: Array[Color] = [
	Color(1.0, 0.3, 0.75), Color(0.2, 0.85, 1.0), Color(1.0, 0.75, 0.25), Color(0.6, 0.4, 1.0)
]
const STAR_LIGHT: Color = Color(1.0, 0.93, 0.8)

## The crowd whose stars these platforms hold.
var crowd: Crowd

var _spots: Array[StarSpot] = []
## How high the hall's ceiling is: the spotlights hang under it.
var _ceiling: float = 9.0
var _lights: Array[SpotLight3D] = []
var _drums: Array[ShaderMaterial] = []
var _tops: Array[ShaderMaterial] = []
var _rims: Array[StandardMaterial3D] = []
var _flash: PackedFloat32Array = PackedFloat32Array()
var _lit: PackedFloat32Array = PackedFloat32Array()


## The platforms of a level's star spots (`facts`; the level of the room
## made last, if none is given), for the stars of `of`.
func _init(of: Crowd, facts: LevelFacts = null) -> void:
	crowd = of
	if facts == null:
		facts = PartyRoom.level_facts()
	_spots = facts.star_spots
	_ceiling = facts.hall.end.y
	for index: int in _spots.size():
		_build(index)
	_flash.resize(_spots.size())
	_flash.fill(0.0)
	_lit.resize(_spots.size())
	_lit.fill(0.0)
	crowd.stars.crowned.connect(_on_crowned)


func _process(delta: float) -> void:
	var kick: float = Music.level(&"kick")
	var live: float = lerpf(1.0, STEADY_SHARE, PostFx.steady * (1.0 - PostFx.away))
	var chase: float = 1.0 - pow(1.0 - Music.beat_phase, 2.0)
	for index: int in _spots.size():
		var shining: bool = crowd.stars.star_on(index) != null
		_lit[index] = move_toward(_lit[index], 1.0 if shining else 0.0, delta * 3.0)
		_flash[index] = maxf(_flash[index] - delta * FLASH_FADES, 0.0)
		var lit: float = _lit[index]
		var flash: float = _flash[index]
		var light: SpotLight3D = _lights[index]
		light.light_energy = (lerpf(LIGHT_EMPTY, LIGHT_STAR, lit) + flash * 10.0) * live
		light.light_volumetric_fog_energy = lerpf(BEAM_EMPTY, BEAM_STAR, lit) + flash * 6.0
		light.light_color = COLORS[index % COLORS.size()].lerp(STAR_LIGHT, lit * 0.8)
		var bright: Vector2 = GLOW_EMPTY.lerp(GLOW_STAR, lit)
		var glow: float = lerpf(bright.x, bright.y, kick) + flash * 5.0
		_drums[index].set_shader_parameter(&"glow", glow)
		_drums[index].set_shader_parameter(&"chase", chase)
		_tops[index].set_shader_parameter(&"glow", glow * 0.8)
		_rims[index].emission_energy_multiplier = glow * 1.2


func _on_crowned(_alien: Alien, index: int) -> void:
	if index >= 0 and index < _flash.size():
		_flash[index] = FLASH


## A platform for spot `index`: the drum, its top and the ring round it, its
## body, and the spotlight over it.
func _build(index: int) -> void:
	var spot: StarSpot = _spots[index]
	var color: Color = COLORS[index % COLORS.size()]
	var high: float = spot.at.y - spot.foot
	var middle: Vector3 = Vector3(spot.at.x, spot.foot + high * 0.5, spot.at.z)

	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer |= CameraRig.BLOCKS_VIEW
	body.position = middle
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = spot.radius
	shape.height = high
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

	var drum: CylinderMesh = CylinderMesh.new()
	drum.top_radius = spot.radius
	drum.bottom_radius = spot.radius
	drum.height = high
	drum.radial_segments = 40
	_drums.append(_paint(color, 0, high, spot.radius))
	_mesh(drum, _drums[-1], middle)

	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = spot.radius - 0.02
	disc.bottom_radius = spot.radius - 0.02
	disc.height = 0.012
	disc.radial_segments = 40
	_tops.append(_paint(color, 1, 0.012, spot.radius))
	_mesh(disc, _tops[-1], spot.at + Vector3(0.0, 0.006, 0.0))

	var rim: StandardMaterial3D = Shapes.paint(color, GLOW_EMPTY.x, 0.3)
	_rims.append(rim)
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = spot.radius - 0.03
	torus.outer_radius = spot.radius + 0.05
	torus.rings = 48
	torus.ring_segments = 8
	_mesh(torus, rim, spot.at)

	var light: SpotLight3D = SpotLight3D.new()
	var hung: float = _ceiling - HUNG_UNDER
	var drop: float = hung - spot.at.y
	light.position = Vector3(spot.at.x, hung, spot.at.z)
	light.rotation.x = -PI / 2.0
	light.spot_range = hung - spot.foot + 1.0
	light.spot_angle = rad_to_deg(atan((spot.radius + LIGHT_SPILL) / drop))
	light.spot_attenuation = 0.4
	light.spot_angle_attenuation = 1.5
	light.shadow_enabled = false
	light.light_color = color
	light.light_energy = LIGHT_EMPTY
	light.light_volumetric_fog_energy = BEAM_EMPTY
	add_child(light)
	_lights.append(light)


static func _paint(color: Color, part: int, high: float, radius: float) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"color", color)
	paint.set_shader_parameter(&"part", part)
	paint.set_shader_parameter(&"height", high)
	paint.set_shader_parameter(&"radius", radius)
	return paint


func _mesh(mesh: Mesh, material: Material, at: Vector3) -> void:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = material
	made.position = at
	add_child(made)
