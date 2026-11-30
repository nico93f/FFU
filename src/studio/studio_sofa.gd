class_name StudioSofa
extends Node3D
## The sofa in the studio, facing the glass, in the sweet spot between the two
## monitors. Since iteration 14 (package A) it is where the master is worked
## from: the master's box stands on a low table in front of it
## (`MasterPiece`), and E there sits the player here, at the master
## (`MasterBox`), with the party through the glass beyond it (Tab). Furniture
## only: the master does the sitting. Since iteration 18's package B a
## `furniture` piece of a studio's file (`FurniturePiece`, which draws it in
## Godot's editor with `make_into`).
## Origin at floor level in the middle of it; whoever sits faces -Z.

const SIZE: Vector3 = Vector3(2.5, 0.0, 1.0)
## The top of the seat, and the cushions' back.
const SEAT: float = PlayerBody.STOOL
const BACK_HEIGHT: float = 0.92
## Where the player sits, in the sofa's space.
const SIT_AT: Vector3 = Vector3(0.0, 0.0, 0.05)


func _init() -> void:
	make_into(self, StudioLook.sofa())


## The sofa's body, its cushions, arms and pillows, built under `into`, in
## `cloth`.
static func make_into(into: Node3D, cloth: Material) -> void:
	var depth: float = SIZE.z
	var base: StaticBody3D = Shapes.solid_box(Vector3(SIZE.x, SEAT - 0.12, depth), cloth)
	base.position = Vector3(0.0, (SEAT - 0.12) / 2.0, 0.0)
	into.add_child(base)
	for side: float in [-1.0, 1.0]:
		var cushion: MeshInstance3D = Shapes.box(
			Vector3(SIZE.x / 2.0 - 0.2, 0.14, depth - 0.3), cloth
		)
		cushion.position = Vector3(side * (SIZE.x / 4.0 - 0.05), SEAT - 0.07, -0.1)
		into.add_child(cushion)
		var arm: StaticBody3D = Shapes.solid_box(Vector3(0.2, 0.62, depth), cloth)
		arm.position = Vector3(side * (SIZE.x / 2.0 - 0.1), 0.31, 0.0)
		into.add_child(arm)
		var pillow: MeshInstance3D = Shapes.box(Vector3(SIZE.x / 2.0 - 0.22, 0.42, 0.18), cloth)
		pillow.position = Vector3(side * (SIZE.x / 4.0 - 0.05), SEAT + 0.24, depth / 2.0 - 0.24)
		pillow.rotation.x = -0.18
		into.add_child(pillow)
	var back: StaticBody3D = Shapes.solid_box(Vector3(SIZE.x, BACK_HEIGHT, 0.2), cloth)
	back.position = Vector3(0.0, BACK_HEIGHT / 2.0, depth / 2.0 - 0.1)
	into.add_child(back)
	var loose: MeshInstance3D = Shapes.box(Vector3(0.38, 0.36, 0.14), StudioLook.cloth(1))
	loose.position = Vector3(-0.85, SEAT + 0.2, depth / 2.0 - 0.36)
	loose.rotation = Vector3(-0.3, 0.35, 0.12)
	into.add_child(loose)
