class_name DarkGear
extends RefCounted
## An instrument of the studio that has no track left (iteration 18, package
## C): a seventh synthesizer, or a third drum machine, of a studio whose
## engine plays six synth tracks and two sets of drums. It is the real
## instrument, made as any other at its piece's place (`StudioGear`), and
## then put out: it never runs (no lights follow anything, no screen is
## drawn, no key or click reaches it), its lamps are off, its lettering grey,
## and its screen says NO TRACK LEFT in red. It is no gear the player can go
## to, has no slot and no jack, plays and writes nothing, and the tools have
## no ids on it. It stands in the room all the same: solid, cables lie round
## it, and the editor said why (`StudioFacts`).

## The red of NO TRACK LEFT, and the grey its lettering goes.
const INK: Color = Color(0.95, 0.3, 0.25)
const GREY: Color = Color(0.42, 0.43, 0.46)
## How tall the words are on its screen, at most, as a share of the screen's
## height and of its width.
const WORDS_HIGH: float = 0.22
const WORDS_WIDE: float = 0.075


## Put an instrument out, as above, its `title` (SYNTH 7) over the words on
## its screen. Before it enters the tree.
static func darken(instrument: Instrument, title: String) -> void:
	instrument.process_mode = Node.PROCESS_MODE_DISABLED
	instrument.remove_from_group(Instrument.CAPTURE_GROUP)
	# Still solid while it does not run (a body put out leaves the physics
	# world unless told).
	for found: Node in instrument.find_children("*", "CollisionObject3D", true, false):
		(found as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	for found: Node in instrument.find_children("*", "Light3D", true, false):
		(found as Light3D).visible = false
	for found: Node in instrument.find_children("*", "Label3D", true, false):
		(found as Label3D).modulate = GREY
	var screens: Array[Node] = instrument.find_children("*", "GearScreen", true, false)
	for found: Node in screens:
		(found as GearScreen).shut = true
	if not screens.is_empty():
		_say_on(screens[0] as GearScreen, title)


## NO TRACK LEFT printed on the glass of a screen, its name over it.
static func _say_on(screen: GearScreen, title: String) -> void:
	var size: Vector2 = Vector2(0.3, 0.1)
	for found: Node in screen.get_children():
		var sheet: MeshInstance3D = found as MeshInstance3D
		if sheet != null and sheet.mesh is PlaneMesh:
			size = (sheet.mesh as PlaneMesh).size
			break
	var high: float = minf(size.y * WORDS_HIGH, size.x * WORDS_WIDE)
	var words: Label3D = GearLook.print_on(StudioFacts.NO_TRACK, high, INK)
	words.position.z = -size.y * 0.42
	screen.add_child(words)
	var name_on: Label3D = GearLook.print_on(title, high * 0.7, GREY)
	name_on.position.z = -size.y * 0.72
	screen.add_child(name_on)
