class_name StageCost
extends Node
## Three simplifications of the stage's instruments that change the look a
## little, for the frame (iteration 17, package F; the user: "The instrument
## making lights with music is important for immersion but we don't to make
## it to actually be a fricking perfect instrument doing everything the
## music is doing. We can implement a few tricks plus some
## downgrades/simplifications"). Each is a switch in the god mode panel
## (WORLD, "What it costs"), the agent's choice the default, the user's to
## overturn:
##
## - "Only the near instruments mirror every note" (`StageRest.near_only`,
##   on): the instrument the player is at and those within
##   `StageRest.MIRROR_WITHIN` of them mirror every note; the others are calm
##   (`Instrument.calm`): their keys and pads show what is written, their
##   glow and their buttons follow their track's level and the beat, their
##   screen changes on the bar.
## - "Glow in place of the instruments' own lights" (`lights_out`): each
##   instrument's lamp (a spot five metres up, with a shadow) and its lights
##   of its track's colour are put out; a pool of that colour glows on the
##   stand under it instead, as bright as its lights were, and a light over
##   each side of the stage takes the colours of that side's instruments
##   together. The level's warm spot over each instrument (`StageSides`)
##   lights its face as before.
## - "Simpler instruments from far away" (`far_simple`, on): beyond
##   `FAR_LETTERING` metres from the camera an instrument's lettering and its
##   knobs' pointers are not drawn, and beyond `FAR_LIGHTS` its small lights
##   (the running lights over its steps): the renderer's own visibility
##   ranges, no script.
##
## Made by `StageRest` (`rest.cost`), whose instruments of the stage it
## works on (the laptop and the booth keep theirs).

const GLOW_SHADER: Shader = preload("res://src/room/shaders/stage_glow.gdshader")
## How far a pool reaches from the middle of its instrument (metres), and
## how bright it is for a light of its energy.
const POOL: float = 1.6
const POOL_STRENGTH: float = 0.9
## How high over a side's middle its light hangs, how far it reaches, and
## how bright it is for its instruments' lights together.
const SIDE_HIGH: float = 2.4
const SIDE_RANGE: float = 7.5
const SIDE_STRENGTH: float = 0.5
## What its switches start as: the agent's choices.
const LIGHTS_OUT: bool = true
const FAR_SIMPLE: bool = true

# gdlint: disable=class-variable-name
## Beyond this (metres from the camera), with `far_simple`, an instrument's
## lettering and its knobs' pointers are not drawn; beyond `FAR_LIGHTS` its
## small lights.
static var FAR_LETTERING: float = 6.5
static var FAR_LIGHTS: float = 10.0
# gdlint: enable=class-variable-name

var rest: StageRest
## The instruments' own lights out, a pool under each and a light a side in
## their place.
var lights_out: bool = LIGHTS_OUT:
	set(on):
		lights_out = on
		_put_out(on)
## Lettering, pointers and small lights not drawn from far away.
var far_simple: bool = FAR_SIMPLE:
	set(on):
		far_simple = on
		_simplify(on)

## Each instrument's own lights, and of those its glows (an omni light
## each), each with the pool that stands in for it and the side it is on.
var _own: Array[Light3D] = []
var _glows: Array[OmniLight3D] = []
var _pools: Array[MeshInstance3D] = []
var _pooled: PackedColorArray = PackedColorArray()
var _sides_of: PackedInt32Array = PackedInt32Array()
## A light over each side (the left's, the right's), or null for a side
## with no instrument.
var _side_lights: Array[OmniLight3D] = [null, null]
## What is not drawn from far away, and from how far.
var _far: Array[GeometryInstance3D] = []
var _far_from: PackedFloat32Array = PackedFloat32Array()
var _found: bool = false
var _pool_mesh: PlaneMesh = null


func _init(of: StageRest) -> void:
	rest = of
	add_to_group(GodBook.GROUP)


func _ready() -> void:
	_find()
	_put_out(lights_out)
	_simplify(far_simple)


## While the lights are out, each pool and each side's light take the colour
## and the brightness their instruments still give their own lights (which
## are kept, hidden, and lit as before).
func _process(_delta: float) -> void:
	if not lights_out:
		set_process(false)
		return
	var mixed: Array[Color] = [Color.BLACK, Color.BLACK]
	var loud: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
	for index: int in _glows.size():
		var light: OmniLight3D = _glows[index]
		if not is_instance_valid(light):
			continue
		var color: Color = light.light_color
		var energy: float = light.light_energy
		var glow: Color = Color(color.r, color.g, color.b, energy * POOL_STRENGTH)
		if glow != _pooled[index]:
			_pooled[index] = glow
			_pools[index].set_instance_shader_parameter(&"glow", glow)
		var side: int = _sides_of[index]
		if side >= 0:
			mixed[side] += color * energy
			loud[side] += energy
	for side: int in _side_lights.size():
		var light: OmniLight3D = _side_lights[side]
		if light == null:
			continue
		light.light_color = mixed[side] / loud[side] if loud[side] > 0.0 else Color.BLACK
		light.light_energy = loud[side] * SIDE_STRENGTH


func god_entries(book: GodBook) -> void:
	book.page("WORLD")
	book.section("What it costs")
	(
		book
		. switch(&"cost.stage.near", "Only near instruments mirror every note", _near, _set_near)
		. back_to(true)
		. said(
			(
				"Away from you an instrument glows with its track and the beat, its screen"
				+ " changing on the bar. Off: every one mirrors every note."
			)
		)
	)
	(
		book
		. switch(&"cost.stage.lights", "Glow in place of their own lights", _lights, _set_lights)
		. back_to(LIGHTS_OUT)
		. said(
			(
				"The stage's instruments' lamps and coloured lights out, a pool of colour under"
				+ " each and a light a side instead. Off: their own."
			)
		)
	)
	(
		book
		. switch(&"cost.stage.far", "Simpler instruments from far away", _far_on, _set_far)
		. back_to(FAR_SIMPLE)
		. said(
			(
				"A few metres off, an instrument's lettering and knobs' pointers are not drawn,"
				+ " nor its small lights further off. Off: always all."
			)
		)
	)


# --- the switches, for the panel ---


func _near() -> bool:
	return rest.near_only


func _set_near(on: bool) -> void:
	rest.near_only = on


func _lights() -> bool:
	return lights_out


func _set_lights(on: bool) -> void:
	lights_out = on


func _far_on() -> bool:
	return far_simple


func _set_far(on: bool) -> void:
	far_simple = on


# --- inside ---


## The stage's instruments' own lights, their glows' pools, a light over each
## side, and what is not drawn from far away.
func _find() -> void:
	if _found:
		return
	_found = true
	var sides: Dictionary[Node3D, int] = {}
	if Music.stage != null:
		for entry: Stage.Entry in Music.stage.entries:
			if entry.gear != null:
				sides[entry.gear] = entry.side
	var middles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var counts: PackedInt32Array = PackedInt32Array([0, 0])
	for instrument: Node3D in rest.instruments:
		if not is_instance_valid(instrument) or not (instrument is Instrument):
			continue
		var side: int = sides.get(instrument, -1)
		if side < 0:
			# The laptop and the booth keep their own lights.
			continue
		middles[side] += instrument.global_position
		counts[side] += 1
		for node: Node in instrument.find_children("*", "", true, false):
			_take(node, side)
	for side: int in 2:
		if counts[side] == 0:
			continue
		var light: OmniLight3D = OmniLight3D.new()
		light.omni_range = SIDE_RANGE
		light.shadow_enabled = false
		light.light_energy = 0.0
		light.visible = false
		add_child(light)
		light.global_position = middles[side] / counts[side] + Vector3.UP * SIDE_HIGH
		_side_lights[side] = light


## One node of an instrument on `side`: its own light, or something not
## drawn from far away.
func _take(node: Node, side: int) -> void:
	if node is Light3D:
		_own.append(node as Light3D)
		var glow: OmniLight3D = node as OmniLight3D
		if glow != null:
			_glows.append(glow)
			_sides_of.append(side)
			_pools.append(_pool_under(glow))
			_pooled.append(Color(0.0, 0.0, 0.0, -1.0))
	elif node is Label3D:
		_far.append(node as GeometryInstance3D)
		_far_from.append(-1.0)
	elif node is GearLight:
		_far.append(node as GeometryInstance3D)
		_far_from.append(1.0)
	elif node is GearKnob:
		# Its pointer: the thin white tick on its cap.
		var pointer: GeometryInstance3D = node.get("_pointer") as GeometryInstance3D
		if pointer != null:
			_far.append(pointer)
			_far_from.append(-1.0)


## A pool of a glow's colour on the floor under it (at its instrument's
## feet), hidden until the lights go out.
func _pool_under(glow: OmniLight3D) -> MeshInstance3D:
	if _pool_mesh == null:
		# One mesh and one material for every pool: each its own colour by an
		# instance uniform.
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2.ONE * POOL * 2.0
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = GLOW_SHADER
		plane.material = material
		_pool_mesh = plane
	var pool: MeshInstance3D = MeshInstance3D.new()
	pool.mesh = _pool_mesh
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visible = false
	add_child(pool)
	var feet: Vector3 = glow.global_position
	var instrument: Node3D = glow.get_parent_node_3d()
	while instrument != null and not (instrument is Instrument):
		instrument = instrument.get_parent_node_3d()
	feet.y = (instrument.global_position.y if instrument != null else feet.y) + 0.012
	pool.global_position = feet
	return pool


## The instruments' own lights out (`on`) or back; the pools and the sides'
## lights the other way.
func _put_out(on: bool) -> void:
	if not is_inside_tree():
		return
	for light: Light3D in _own:
		if is_instance_valid(light):
			light.visible = not on
	for pool: MeshInstance3D in _pools:
		pool.visible = on
	for light: OmniLight3D in _side_lights:
		if light != null:
			light.visible = on
	set_process(on)


## Lettering, pointers and small lights given a distance past which they are
## not drawn (`on`), or none.
func _simplify(on: bool) -> void:
	if not is_inside_tree():
		return
	for index: int in _far.size():
		var part: GeometryInstance3D = _far[index]
		if not is_instance_valid(part):
			continue
		var far: float = FAR_LIGHTS if _far_from[index] > 0.0 else FAR_LETTERING
		part.visibility_range_end = far if on else 0.0
		part.visibility_range_end_margin = 0.5 if on else 0.0
