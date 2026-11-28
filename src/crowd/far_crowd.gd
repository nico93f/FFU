class_name FarCrowd
extends Node3D
## The aliens too far away to be worth nodes of their own, danced and drawn
## by the graphics card: no nodes, no script, a few draw calls for all of
## them.
##
## Every alien of a crowd has a place here (`layout`), whether it is far or
## not: its body and its dance as numbers, and every part of it as it stands
## at rest (`FarAlien`). Once a frame a compute shader
## (`shaders/far_crowd.glsl`) dances every one of them on the song's clock
## (`DanceClock`), with the same springs `Creature` has, and lays their parts
## into seven MultiMeshes (four blob shapes, noodles, eyes, the rings of
## what is worn), drawn with copies
## of the creature shaders (`shaders/far_*.gdshader`). An alien is drawn here
## only while the crowd says so (`draw`): while it is near the camera, or
## anything is happening to it, its own nodes draw it and it is left out
## here. Its dance goes on here all the same, so that it can come back in
## step at any moment.
##
## Needs a graphics card: with none (the tests run headless) nothing is drawn
## here and `available` is false; the crowd goes on deciding who is far all
## the same.

const SHADER: RDShaderFile = preload("res://src/crowd/shaders/far_crowd.glsl")
const BLOB: Shader = preload("res://src/crowd/shaders/far_blob.gdshader")
const NOODLE: Shader = preload("res://src/crowd/shaders/far_noodle.gdshader")
const EYE: Shader = preload("res://src/crowd/shaders/far_eye.gdshader")
const DYN_VEC4: int = 3
const STATE_VEC4: int = 18
const POSE_VEC4: int = 24
## Floats an instance takes in a MultiMesh: a transform, a colour, custom.
const INSTANCE_FLOATS: int = 20
const GROUP: int = 64
## Where in what the shader is told each frame (`_clock`) how hard
## everybody dances is: `ENERGY` in `far_crowd.glsl`.
const ENERGY_AT: int = 6
## Room enough for the parts wherever they go, in the crowd's space: the
## MultiMeshes are drawn as a whole, never culled part by part.
const BOUNDS: AABB = AABB(Vector3(-60.0, -2.0, -60.0), Vector3(120.0, 16.0, 120.0))

## Whether there is a graphics card to do it.
var available: bool = false
## Tints whatever the card draws (`--arg rave-mark-far` in `dev/rave.tscn`
## makes it red): to see where the line between near and far is.
var mark: Color = Color.WHITE:
	set(colour):
		mark = colour
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"mark", colour)
## How many aliens it has a place for, and how many it draws right now.
var places: int = 0
var drawn: int = 0

var _rd: RenderingDevice = null
var _shader: RID
var _pipeline: RID
var _uniforms: RID
var _aliens_buffer: RID
var _dyn_buffer: RID
var _state_buffer: RID
var _pose_buffer: RID
var _part_buffer: RID
var _multimeshes: Array[RID] = []
var _instances: Array[RID] = []
var _materials: Array[ShaderMaterial] = []
var _part_count: int = 0
## Each alien's place, by its instance id (an alien may be freed while it
## is still remembered here).
var _index: Dictionary[int, int] = {}
var _dyn: PackedFloat32Array = PackedFloat32Array()
var _dyn_dirty: bool = false
var _clock: PackedFloat32Array = PackedFloat32Array()
var _push: float = 0.0
var _showing: bool = true


func _init() -> void:
	_clock.resize(32)
	_rd = RenderingServer.get_rendering_device()
	available = _rd != null
	if not available:
		return
	_shader = _rd.shader_create_from_spirv(SHADER.get_spirv())
	_pipeline = _rd.compute_pipeline_create(_shader)
	for shader: Shader in [BLOB, NOODLE, EYE]:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_materials.append(material)


func _ready() -> void:
	set_notify_transform(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PREDELETE:
			_free_all()
			if available:
				_rd.free_rid(_pipeline)
				_rd.free_rid(_shader)
		NOTIFICATION_ENTER_WORLD, NOTIFICATION_TRANSFORM_CHANGED:
			for instance: RID in _instances:
				RenderingServer.instance_set_scenario(instance, get_world_3d().scenario)
				RenderingServer.instance_set_transform(instance, global_transform)
		NOTIFICATION_EXIT_WORLD:
			for instance: RID in _instances:
				RenderingServer.instance_set_scenario(instance, RID())


## Make room for these aliens, each with what the card needs to dance and
## draw it (read off it now if it has never been). Nobody is drawn until
## `draw` says so. Aliens the card cannot dance (`FarAlien.fits`) get no
## place.
func layout(aliens: Array[Alien], read: Callable) -> void:
	# Whoever keeps their place keeps their springs: one more alien does not
	# make the whole far crowd start its dance again.
	var old_state: RID = _state_buffer
	var old_pose: RID = _pose_buffer
	var old_index: Dictionary[int, int] = _index.duplicate()
	var old_places: int = places
	_state_buffer = RID()
	_pose_buffer = RID()
	_free_all()
	places = 0
	drawn = 0
	_index.clear()
	var numbers: PackedFloat32Array = PackedFloat32Array()
	var all_parts: PackedFloat32Array = PackedFloat32Array()
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(FarAlien.KINDS)
	counts.fill(0)
	for alien: Alien in aliens:
		var far: FarAlien = read.call(alien)
		if far == null or not far.fits:
			continue
		var index: int = places
		places += 1
		_index[alien.get_instance_id()] = index
		numbers.append_array(far.numbers)
		var parts: PackedFloat32Array = far.parts.duplicate()
		for part: int in far.kinds.size():
			var kind: int = far.kinds[part]
			var at: int = part * FarAlien.PART_VEC4 * 4 + (FarAlien.PART_VEC4 - 1) * 4
			parts[at] = index
			parts[at + 3] = counts[kind]
			counts[kind] += 1
		all_parts.append_array(parts)
	_part_count = all_parts.size() / (FarAlien.PART_VEC4 * 4)
	_dyn.resize(places * DYN_VEC4 * 4)
	_dyn.fill(0.0)
	for alien: Alien in aliens:
		home(alien)
	# With no card (headless) the places are kept all the same, so that who
	# is far is decided as it would be; nothing draws them.
	if not available or places == 0:
		for buffer: RID in [old_state, old_pose]:
			if buffer.is_valid():
				_rd.free_rid(buffer)
		return
	_make_multimeshes(counts)
	_aliens_buffer = _rd.storage_buffer_create(numbers.size() * 4, numbers.to_byte_array())
	_dyn_buffer = _rd.storage_buffer_create(_dyn.size() * 4, _dyn.to_byte_array())
	var zeros: PackedByteArray = PackedByteArray()
	zeros.resize(places * STATE_VEC4 * 16)
	_state_buffer = _rd.storage_buffer_create(zeros.size(), zeros)
	zeros.resize(places * POSE_VEC4 * 16)
	_pose_buffer = _rd.storage_buffer_create(zeros.size(), zeros)
	_part_buffer = _rd.storage_buffer_create(all_parts.size() * 4, all_parts.to_byte_array())
	var buffers: Array[RID] = [
		_aliens_buffer, _dyn_buffer, _state_buffer, _pose_buffer, _part_buffer
	]
	for multimesh: RID in _multimeshes:
		buffers.append(RenderingServer.multimesh_get_buffer_rd_rid(multimesh))
	var uniforms: Array[RDUniform] = []
	for binding: int in buffers.size():
		var uniform: RDUniform = RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(buffers[binding])
		uniforms.append(uniform)
	_uniforms = _rd.uniform_set_create(uniforms, _shader, 0)
	_dyn_dirty = false
	if old_state.is_valid():
		var same: bool = old_places <= places
		for id: int in old_index:
			same = same and _index.get(id, -1) == old_index[id]
		if same:
			_rd.buffer_copy(old_state, _state_buffer, 0, 0, old_places * STATE_VEC4 * 16)
			_rd.buffer_copy(old_pose, _pose_buffer, 0, 0, old_places * POSE_VEC4 * 16)
		_rd.free_rid(old_state)
		_rd.free_rid(old_pose)


## Whether the card draws this alien now (or its own nodes do).
func draw(alien: Alien, on: bool) -> void:
	var index: int = _index.get(alien.get_instance_id(), -1)
	if index < 0:
		return
	var at: int = (index * DYN_VEC4 + 1) * 4
	var was: bool = _dyn[at] > 0.5
	if was == on:
		return
	_dyn[at] = 1.0 if on else 0.0
	drawn += 1 if on else -1
	_dyn_dirty = true


## An alien leaves for good: it is no longer known here (its place goes
## with the next `layout`).
func forget(alien: Alien) -> void:
	var index: int = _index.get(alien.get_instance_id(), -1)
	if index >= 0:
		draw(alien, false)
	_index.erase(alien.get_instance_id())


## Whether this alien has a place here, and is drawn here now.
func has(alien: Alien) -> bool:
	return _index.has(alien.get_instance_id())


func draws(alien: Alien) -> bool:
	var index: int = _index.get(alien.get_instance_id(), -1)
	return index >= 0 and _dyn[(index * DYN_VEC4 + 1) * 4] > 0.5


## Its spot has changed.
func home(alien: Alien) -> void:
	var index: int = _index.get(alien.get_instance_id(), -1)
	if index < 0:
		return
	var at: int = index * DYN_VEC4 * 4
	_dyn[at] = alien.home.x
	_dyn[at + 1] = alien.home.y
	_dyn[at + 2] = alien.home.z
	_dyn[at + 3] = alien.home_yaw
	_dyn_dirty = true


## It floats (with no body), its middle `height` up, and left the floor at
## `speed`; or it is coming down.
func float_up(alien: Alien, floating: bool, height: float = 0.0, speed: float = 0.0) -> void:
	var index: int = _index.get(alien.get_instance_id(), -1)
	if index < 0:
		return
	var at: int = index * DYN_VEC4 * 4
	_dyn[at + 5] = 1.0 if floating else 0.0
	if floating:
		_dyn[at + 6] = maxf(height - alien.tall * 0.5, 0.3)
		_dyn[at + 8] = speed
		_dyn[at + 11] += 1.0
	_dyn_dirty = true


## A kick while they float: everybody that floats here goes up faster.
func push(strength: float) -> void:
	_push += Liftoff.PUSH * strength


func _process(delta: float) -> void:
	# With nobody far (a crowd no bigger than `NearAndFar.NEAR_MOST`) the
	# card does nothing and draws nothing.
	var showing: bool = available and drawn > 0
	if showing != _showing:
		_showing = showing
		for instance: RID in _instances:
			RenderingServer.instance_set_visible(instance, showing)
	if not showing:
		return
	_tick(delta)
	RenderingServer.call_on_render_thread(_run)


## What the shader is told this frame: the song's place, as `DanceClock`
## has it.
func _tick(delta: float) -> void:
	var clock: DanceClock = DanceClock.now()
	_clock[2] = delta
	_clock[3] = clock.beat
	_clock[4] = clock.beats_a_second
	_clock[5] = clock.seconds
	_clock[ENERGY_AT] = clock.energy
	_clock[7] = clock.open
	_clock[8] = clock.fx
	_clock[9] = _push
	_clock[10] = Gravity.level
	for ear: int in DanceClock.EARS:
		_clock[12 + ear] = clock.punch[ear]
		_clock[18 + ear] = clock.alive[ear]
	_clock[24] = clock.pitch[DanceClock.Ear.BASS]
	_clock[25] = clock.pitch[DanceClock.Ear.KEYS]
	_clock[26] = clock.pitch[DanceClock.Ear.LEAD]
	_push = 0.0


func _run() -> void:
	if not _uniforms.is_valid():
		return
	if _dyn_dirty:
		var bytes: PackedByteArray = _dyn.to_byte_array()
		_rd.buffer_update(_dyn_buffer, 0, bytes.size(), bytes)
		_dyn_dirty = false
	var list: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, _uniforms, 0)
	_clock[0] = 0.0
	_clock[1] = places
	var bytes_alien: PackedByteArray = _clock.to_byte_array()
	_rd.compute_list_set_push_constant(list, bytes_alien, bytes_alien.size())
	_rd.compute_list_dispatch(list, ceili(places / float(GROUP)), 1, 1)
	_rd.compute_list_add_barrier(list)
	_clock[0] = 1.0
	_clock[1] = _part_count
	var bytes_part: PackedByteArray = _clock.to_byte_array()
	_rd.compute_list_set_push_constant(list, bytes_part, bytes_part.size())
	_rd.compute_list_dispatch(list, ceili(_part_count / float(GROUP)), 1, 1)
	_rd.compute_list_end()


func _make_multimeshes(counts: PackedInt32Array) -> void:
	var meshes: Array[Mesh] = [
		CreatureParts._blob_mesh(CreatureRecipe.Shape.BALL),
		CreatureParts._blob_mesh(CreatureRecipe.Shape.PILL),
		CreatureParts._blob_mesh(CreatureRecipe.Shape.BOX),
		CreatureParts._blob_mesh(CreatureRecipe.Shape.DRUM),
		null,
		CreatureParts._blob_mesh(CreatureRecipe.Shape.BALL),
		CreatureParts.ring_mesh(),
	]
	# The noodle's mesh is made with the first noodle.
	if CreatureParts._noodle_mesh == null:
		CreatureParts.noodle(Color.WHITE, 0.0).free()
	meshes[FarAlien.Kind.NOODLE] = CreatureParts._noodle_mesh
	var scenario: RID = get_world_3d().scenario if is_inside_tree() else RID()
	for kind: int in FarAlien.KINDS:
		var multimesh: RID = RenderingServer.multimesh_create()
		RenderingServer.multimesh_set_mesh(multimesh, meshes[kind].get_rid())
		RenderingServer.multimesh_allocate_data(
			multimesh, maxi(counts[kind], 1), RenderingServer.MULTIMESH_TRANSFORM_3D, true, true
		)
		RenderingServer.multimesh_set_custom_aabb(multimesh, BOUNDS)
		var instance: RID = RenderingServer.instance_create2(multimesh, scenario)
		RenderingServer.instance_set_transform(
			instance, global_transform if is_inside_tree() else transform
		)
		var material: ShaderMaterial = _materials[0]
		if kind == FarAlien.Kind.NOODLE:
			material = _materials[1]
		elif kind == FarAlien.Kind.EYE:
			material = _materials[2]
		RenderingServer.instance_geometry_set_material_override(instance, material.get_rid())
		# No shadows: the only lamps that cast them hang over the gear on the
		# stand, where no far alien ever stands, and a MultiMesh as big as
		# the room would be drawn again into every one of them.
		RenderingServer.instance_geometry_set_cast_shadows_setting(
			instance, RenderingServer.SHADOW_CASTING_SETTING_OFF
		)
		RenderingServer.instance_set_visible(instance, _showing)
		_multimeshes.append(multimesh)
		_instances.append(instance)


func _free_all() -> void:
	for instance: RID in _instances:
		RenderingServer.free_rid(instance)
	_instances.clear()
	if available:
		for buffer: RID in [
			_uniforms, _aliens_buffer, _dyn_buffer, _state_buffer, _pose_buffer, _part_buffer
		]:
			if buffer.is_valid():
				_rd.free_rid(buffer)
	_uniforms = RID()
	_aliens_buffer = RID()
	_dyn_buffer = RID()
	_state_buffer = RID()
	_pose_buffer = RID()
	_part_buffer = RID()
	for multimesh: RID in _multimeshes:
		RenderingServer.free_rid(multimesh)
	_multimeshes.clear()
