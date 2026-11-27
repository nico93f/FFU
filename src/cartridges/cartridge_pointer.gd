class_name CartridgePointer
extends Node3D
## The pointer over cartridges standing somewhere to be chosen from (the
## shelf; a rack could use it too): which one is under a point of the
## screen, and that one showing itself. It tips out towards whoever looks,
## a little bigger and lit up, with a yellow edge, its name on it readable;
## once the pointer has rested on it a moment (`LISTEN`) it is the one to
## hear (`heard()`, for `CartridgePreview.pointed`), and while it plays it
## dances to itself: a hop on every beat, landing on the beat, leaning one
## way and then the other. Moving off it puts it back.
##
## The cartridges themselves are not moved: they are asleep, and a body
## moved among its neighbours would knock them about. What tips out is a
## double drawn with the cartridge's own mesh and lettering, while the
## cartridge itself is hidden; a few of them, so that sweeping along a row
## leaves a wave of them going back.
##
##     pointer.candidates = func() -> Array[CartridgeThing]: return ...
##     pointer.camera = rig.camera
##     pointer.preview = cartridges.preview      # for the dance
##     pointer.point(motion.position)            # on every move of the mouse
##     pointer.under(click.position)             # which one a click is on
##     preview.pointed = pointer.heard()
##     pointer.clear()                           # done: all of them back

## How long the pointer rests on a cartridge before it is heard, in seconds:
## enough for a sweep along a row not to start them all.
const LISTEN: float = 0.16
## How long tipping out takes, and going back.
const OUT_TIME: float = 0.09
const BACK_TIME: float = 0.14
## How far out of where it stands it comes (past the shelf's front edge, so
## that grown it is clear of the board above), how far up, how much bigger,
## and how far (0 to 1) it turns from facing out to facing whoever looks.
const OUT: float = 0.3
const LIFT: float = 0.05
const GROW: float = 0.32
const FACE: float = 0.6
## How much it shines by itself tipped out, against every other thing's.
const SHINE: float = 0.8
const REST_SHINE: float = 0.42
## Dancing: how high it hops, how far it leans, in radians, and how much
## brighter it is on a hit of its own.
const HOP: float = 0.035
const LEAN: float = 0.12
const FLASH: float = 0.6
## Its edge.
const EDGE_COLOUR: Color = Color(1.0, 0.93, 0.35)
const EDGE_WIDTH: float = 0.012
## How much the box the pointer hits is grown each way, so that the gap
## between two cartridges is no gap.
const SLACK: float = 0.025
## How many doubles there are.
const DOUBLES: int = 4


## A double of a cartridge, tipped out.
class Pop:
	extends Node3D
	var thing: CartridgeThing = null
	## How far out it is, 0 to 1, and where it is going.
	var amount: float = 0.0
	var wanted: float = 0.0
	## How much it dances, 0 to 1.
	var dancing: float = 0.0
	var look: MeshInstance3D
	var edge: MeshInstance3D
	var tag: CartridgeLabels.Tag
	var paint: ShaderMaterial

	func _init(edge_paint: Material) -> void:
		paint = ThingMesh.material().duplicate() as ShaderMaterial
		look = MeshInstance3D.new()
		look.material_override = paint
		add_child(look)
		edge = MeshInstance3D.new()
		edge.material_override = edge_paint
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edge)
		tag = CartridgeLabels.Tag.new()
		add_child(tag)
		visible = false

	## Be a double of that one.
	func copy(of: CartridgeThing) -> void:
		thing = of
		look.mesh = of.kind.mesh
		edge.mesh = of.kind.mesh
		tag.visible = of.cartridge != null
		if of.cartridge != null:
			tag.fit(of)


## The cartridges the pointer may choose from: a function returning an
## `Array[CartridgeThing]`.
var candidates: Callable = Callable()
## The camera the pointer looks through (the viewport's, if not set).
var camera: Camera3D = null
## What plays (for the dance), if anything.
var preview: CartridgePreview = null
## The cartridge the pointer is on, or null; and for how long it has been.
var pointed: CartridgeThing = null
var rested: float = 0.0

## Where the pointer is on the screen, or `Vector2.INF`.
var _at: Vector2 = Vector2.INF
var _pops: Array[Pop] = []


func _init() -> void:
	var edge_paint: ShaderMaterial = ShaderMaterial.new()
	edge_paint.shader = Grabber.OUTLINE
	edge_paint.set_shader_parameter("colour", EDGE_COLOUR)
	edge_paint.set_shader_parameter("width", EDGE_WIDTH)
	for index: int in DOUBLES:
		var pop: Pop = Pop.new(edge_paint)
		pop.top_level = true
		_pops.append(pop)
		add_child(pop)
	set_process(false)


func _process(delta: float) -> void:
	# The camera may be gliding, or a cartridge taken away: the pointer is
	# looked at again every frame, not only when it moves.
	_aim(under(_at))
	if pointed != null:
		rested += delta
	var busy: bool = pointed != null
	for pop: Pop in _pops:
		if pop.thing != null:
			_move(pop, delta)
			busy = true
	if not busy and _at == Vector2.INF:
		set_process(false)


## The pointer is at that point of the screen (`Vector2.INF`: nowhere).
func point(at: Vector2) -> void:
	_at = at
	_aim(under(at))
	set_process(true)


## Nothing is pointed at any more: everything goes back.
func clear() -> void:
	point(Vector2.INF)


## Everything back where it was at once, the cartridges themselves seen
## again: for leaving.
func put_away() -> void:
	_at = Vector2.INF
	_aim(null)
	for pop: Pop in _pops:
		_drop(pop)


## That cartridge is itself again at once (it is about to be taken).
func let_go_of(thing: CartridgeThing) -> void:
	for pop: Pop in _pops:
		if pop.thing == thing:
			_drop(pop)


## The cartridge to be heard: the one the pointer has rested on long
## enough, if it is written. Null otherwise.
func heard() -> Cartridge:
	if pointed == null or rested < LISTEN:
		return null
	return pointed.cartridge


## The cartridge under a point of the screen, or null: the nearest whose box
## the ray through it hits.
func under(at: Vector2) -> CartridgeThing:
	var eye: Camera3D = _eye()
	if eye == null or at == Vector2.INF or not candidates.is_valid():
		return null
	var from: Vector3 = eye.project_ray_origin(at)
	var direction: Vector3 = eye.project_ray_normal(at)
	var best: CartridgeThing = null
	var nearest: float = INF
	for thing: CartridgeThing in candidates.call():
		var inverse: Transform3D = thing.global_transform.affine_inverse()
		var box: AABB = thing.kind.bounds.grow(SLACK)
		var hit: Variant = box.intersects_ray(inverse * from, inverse.basis * direction)
		if hit == null:
			continue
		var distance: float = from.distance_to(thing.global_transform * (hit as Vector3))
		if distance < nearest:
			nearest = distance
			best = thing
	return best


## Point at that one (or none): the last one goes back, this one comes out.
func _aim(thing: CartridgeThing) -> void:
	if thing == pointed:
		return
	for pop: Pop in _pops:
		if pop.thing == pointed:
			pop.wanted = 0.0
	pointed = thing
	rested = 0.0
	if thing == null:
		return
	var pop: Pop = _pop_of(thing)
	if pop == null:
		pop = _free_pop()
		pop.copy(thing)
	pop.wanted = 1.0
	set_process(true)


func _pop_of(thing: CartridgeThing) -> Pop:
	for pop: Pop in _pops:
		if pop.thing == thing:
			return pop
	return null


## One not in use; or, all of them out, the one furthest back.
func _free_pop() -> Pop:
	var least: Pop = _pops[0]
	for pop: Pop in _pops:
		if pop.thing == null:
			return pop
		if pop.amount < least.amount:
			least = pop
	_drop(least)
	return least


func _drop(pop: Pop) -> void:
	if pop.thing != null and is_instance_valid(pop.thing):
		pop.thing.visible = true
	pop.thing = null
	pop.amount = 0.0
	pop.wanted = 0.0
	pop.dancing = 0.0
	pop.visible = false


## Tip it out or back, dance it, and draw it where it is.
func _move(pop: Pop, delta: float) -> void:
	var thing: CartridgeThing = pop.thing
	if not is_instance_valid(thing) or not thing.is_inside_tree() or thing.held:
		_drop(pop)
		return
	var rate: float = 1.0 / (OUT_TIME if pop.wanted > pop.amount else BACK_TIME)
	pop.amount = move_toward(pop.amount, pop.wanted, delta * rate)
	if pop.amount <= 0.0 and pop.wanted <= 0.0:
		_drop(pop)
		return
	var playing: bool = preview != null and preview.plays(thing.cartridge) and pop.wanted > 0.0
	pop.dancing = move_toward(pop.dancing, 1.0 if playing else 0.0, delta * 6.0)
	thing.visible = false
	pop.visible = true
	pop.global_transform = _tipped(pop)
	var hit: float = 0.0
	if pop.dancing > 0.0 and preview.player != null:
		hit = _hit(preview.player, thing.cartridge)
	var out: float = smoothstep(0.0, 1.0, pop.amount)
	pop.paint.set_shader_parameter(
		"glow", lerpf(REST_SHINE, SHINE, out) + FLASH * hit * pop.dancing
	)
	pop.edge.visible = out > 0.3


## Where the double is: out of the cartridge's place, up, turned towards the
## eye, bigger, and dancing if it plays.
func _tipped(pop: Pop) -> Transform3D:
	var rest: Transform3D = pop.thing.global_transform.orthonormalized()
	var out: float = smoothstep(0.0, 1.0, pop.amount)
	# A little past where it goes, and back: it pops.
	var past: float = out + sin(clampf(pop.amount, 0.0, 1.0) * PI) * 0.18 * pop.wanted
	var center: Vector3 = pop.thing.kind.bounds.get_center()
	var middle: Vector3 = rest * center
	var eye: Camera3D = _eye()
	var toward: Vector3 = rest.basis.z
	if eye != null:
		toward = (eye.global_position - middle).normalized()
	var at: Vector3 = middle + rest.basis.z * OUT * past + Vector3.UP * LIFT * past
	var turn: Basis = rest.basis.slerp(Basis.looking_at(-toward, Vector3.UP), FACE * out)
	if pop.dancing > 0.0 and preview != null and preview.player != null:
		var song: SongPlayer = preview.player
		var phase: float = song.beat_phase
		var beat: int = song.step / 4
		# A hop that lands on the beat, leaning one way and then the other.
		at += Vector3.UP * HOP * 4.0 * phase * (1.0 - phase) * pop.dancing
		var lean: float = LEAN * sin(PI * (beat + phase)) * pop.dancing
		turn = turn * Basis(Vector3.BACK, lean)
	var size: float = 1.0 + GROW * past
	var scaled: Basis = turn.scaled(Vector3.ONE * size)
	return Transform3D(scaled, at - scaled * center)


## How loud its own part is right now, 0 to 1.
static func _hit(song: SongPlayer, cartridge: Cartridge) -> float:
	if cartridge == null:
		return 0.0
	if cartridge.is_drums():
		return maxf(song.level(&"kick"), song.level(&"snare"))
	return song.level(cartridge.kind)


func _eye() -> Camera3D:
	if camera != null and is_instance_valid(camera):
		return camera
	return get_viewport().get_camera_3d() if is_inside_tree() else null
