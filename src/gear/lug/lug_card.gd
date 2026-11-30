class_name LugCard
extends GearButton
## A GROOVE button of the Lug as a card (iteration 15, package F, page 02 of
## `auditions/2026-11-29-easy-inputs/`): its name, and under it the rhythm
## it sends, a bar of it drawn on the card as dashes, each as long as the
## note and as high as it goes (the root low, the octave high), so that the
## card shows the line before it is pressed. One mesh of dashes a card.

## The card.
const SIZE: Vector3 = Vector3(0.205, 0.012, 0.074)
const LETTERS: float = 0.021
const INK: Color = Color(0.12, 0.08, 0.05)
## The strip of the card the dashes are on, from its middle, across and
## up the card, and how thick a dash is.
const STRIP: Rect2 = Rect2(-0.088, 0.004, 0.176, 0.024)
const DASH: float = 0.0055
## How high each role sits on the strip, from its foot (the root) to its top.
const HEIGHT_OF: Dictionary[int, float] = {
	ChordPart.ROOT: 0.0,
	ChordPart.FIFTH: 0.55,
	ChordPart.OCTAVE: 1.0,
	ChordPart.BELOW_NEXT: 0.3,
}


func _init(part_id: String, groove: int) -> void:
	super(part_id, SIZE, LugGrooves.NAMES[groove], LETTERS)
	_label.position.z = -SIZE.z * 0.22
	var paint: StandardMaterial3D = Shapes.paint(INK, 0.0, 0.6)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hit: Array in LugGrooves.HITS[groove]:
		var from: float = STRIP.position.x + STRIP.size.x * hit[0] / Song.STEPS_PER_BAR
		var wide: float = maxf(STRIP.size.x * hit[3] / Song.STEPS_PER_BAR - 0.004, DASH)
		var high: float = HEIGHT_OF.get(hit[1], 0.4)
		var z: float = STRIP.position.y + STRIP.size.y * (1.0 - high)
		var dash: BoxMesh = BoxMesh.new()
		dash.size = Vector3(wide, 0.002, DASH)
		tool.append_from(dash, 0, Transform3D(Basis.IDENTITY, Vector3(from + wide / 2.0, 0.0, z)))
	var marks: MeshInstance3D = MeshInstance3D.new()
	marks.mesh = tool.commit()
	marks.material_override = paint
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.position.y = SIZE.y / 2.0 + 0.001
	_cap.add_child(marks)
	_show()


## Its name is printed dark, lit or not: a card is tan even unlit.
func _show() -> void:
	super()
	if _label != null:
		_label.modulate = INK
