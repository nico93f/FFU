class_name StudioSofa
extends Focusable
## The sofa in the studio, facing the glass: sit on it and look out at the
## party, with the studio's own song in your ears or nothing at all.
## Origin at floor level in the middle of it; whoever sits faces -Z.

const SIZE: Vector3 = Vector3(2.5, 0.0, 1.0)
## The top of the seat, and the cushions' back.
const SEAT: float = PlayerBody.STOOL
const BACK_HEIGHT: float = 0.92
## Where the player sits and where they are put on getting up, in the
## sofa's space.
const SIT_AT: Vector3 = Vector3(0.0, 0.0, 0.05)
const GET_UP_AT: Vector3 = Vector3(0.0, 0.0, -1.1)
## The view: from behind and over the sofa, out through the glass.
const VIEW_FROM: Vector3 = Vector3(0.95, 2.3, 0.8)
const VIEW_AT: Vector3 = Vector3(-0.2, 1.2, -7.0)
const VIEW_LENS: float = 64.0


func _init() -> void:
	reach = 1.9
	var cloth: Material = StudioLook.sofa()
	var depth: float = SIZE.z
	var base: StaticBody3D = Shapes.solid_box(Vector3(SIZE.x, SEAT - 0.12, depth), cloth)
	base.position = Vector3(0.0, (SEAT - 0.12) / 2.0, 0.0)
	add_child(base)
	for side: float in [-1.0, 1.0]:
		var cushion: MeshInstance3D = Shapes.box(
			Vector3(SIZE.x / 2.0 - 0.2, 0.14, depth - 0.3), cloth
		)
		cushion.position = Vector3(side * (SIZE.x / 4.0 - 0.05), SEAT - 0.07, -0.1)
		add_child(cushion)
		var arm: StaticBody3D = Shapes.solid_box(Vector3(0.2, 0.62, depth), cloth)
		arm.position = Vector3(side * (SIZE.x / 2.0 - 0.1), 0.31, 0.0)
		add_child(arm)
		var pillow: MeshInstance3D = Shapes.box(Vector3(SIZE.x / 2.0 - 0.22, 0.42, 0.18), cloth)
		pillow.position = Vector3(side * (SIZE.x / 4.0 - 0.05), SEAT + 0.24, depth / 2.0 - 0.24)
		pillow.rotation.x = -0.18
		add_child(pillow)
	var back: StaticBody3D = Shapes.solid_box(Vector3(SIZE.x, BACK_HEIGHT, 0.2), cloth)
	back.position = Vector3(0.0, BACK_HEIGHT / 2.0, depth / 2.0 - 0.1)
	add_child(back)
	var loose: MeshInstance3D = Shapes.box(Vector3(0.38, 0.36, 0.14), StudioLook.cloth(1))
	loose.position = Vector3(-0.85, SEAT + 0.2, depth / 2.0 - 0.36)
	loose.rotation = Vector3(-0.3, 0.35, 0.12)
	add_child(loose)


func prompt() -> String:
	return "E  sit on the sofa"


func hint() -> String:
	return "right mouse  look around      E  get up"


func enter(player: Player, rig: CameraRig) -> void:
	player.sit(Transform3D(global_transform.basis.orthonormalized(), global_transform * SIT_AT))
	var from: Vector3 = global_transform * VIEW_FROM
	rig.enter_seated(
		Transform3D(Basis.IDENTITY, from).looking_at(global_transform * VIEW_AT), VIEW_LENS, 0.0
	)


func leave(player: Player, rig: CameraRig) -> void:
	var facing: float = player.global_rotation.y
	player.stand(global_transform * GET_UP_AT)
	rig.enter_follow(facing)
