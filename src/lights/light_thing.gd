class_name LightThing
extends Thing
## A light as a thing in the room (iteration 13): grabbed, whipped over the
## head, carried, dropped, thrown and kicked like any other (`Grabber`), and
## hung in a socket (`LightSocket`), where it joins the hall's show. What it
## is is its `light` (a `LightKind`).
##
## Its lens glows by itself (`shine`), so that it is found in the dark: low
## while it waits in the store, with its part of the song while it is in the
## hands, and with its own light once it hangs (`Lights` and its socket
## say).
##
## Made by a `LightPool`, never with `new`.

const LENS: Shader = preload("res://src/lights/shaders/lens.gdshader")

static var _paint: ShaderMaterial = null

## What kind of light it is.
var light: LightKind = null
## The socket it hangs in, or null.
var socket: LightSocket = null
## Where it belongs in the store, or not valid (`has_home`).
var home: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)

var _lens: MeshInstance3D
var _tint: Color = Color.BLACK
var _bright: float = -1.0


func _init(of: ThingKind) -> void:
	super(of)
	_lens = MeshInstance3D.new()
	_lens.material_override = paint()
	_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lens)


## The one paint of every lens and every socket's ring.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = LENS
	return _paint


## Be a light of that kind from now on.
func become(kind: LightKind) -> void:
	light = kind
	_lens.mesh = kind.lens
	shine(Color.WHITE, 0.4)


## Its lens in that colour, that bright (1 is a lit lamp; above, it blooms).
func shine(tint: Color, bright: float) -> void:
	if absf(bright - _bright) < 0.015 and tint.is_equal_approx(_tint):
		return
	_tint = tint
	_bright = bright
	_lens.set_instance_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_lens.set_instance_shader_parameter(&"bright", bright)


## How bright its lens is now.
func glowing() -> float:
	return _bright


## Where its light comes out, and the way it looks, in the world.
func nose_at() -> Vector3:
	return global_transform * (light.tail + looks_in_itself() * light.nose)


func looks() -> Vector3:
	return (global_basis * looks_in_itself()).normalized()


## The way it looks in its own space: along its length, or down for one that
## hangs.
func looks_in_itself() -> Vector3:
	return Vector3.DOWN if light.hangs else Vector3.FORWARD


func has_home() -> bool:
	return home.origin.is_finite()


## Lie in the store, where it belongs, and stay there until it is taken.
func go_home() -> void:
	if not has_home():
		return
	# Out of the world and back in: a body that is simply moved sweeps what
	# is on its way there along with it.
	var parent: Node3D = get_parent() as Node3D
	var place: Transform3D = home
	if parent != null:
		place = parent.global_transform.affine_inverse() * home
		parent.remove_child(self)
	socket = null
	held = false
	process_mode = Node.PROCESS_MODE_INHERIT
	freeze = true
	collision_layer = layer
	collision_mask = sees
	transform = place
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if parent != null:
		parent.add_child(self)


## Whether it lies where it belongs.
func is_home() -> bool:
	return (
		has_home()
		and freeze
		and not held
		and socket == null
		and global_position.distance_to(home.origin) < 0.02
	)
