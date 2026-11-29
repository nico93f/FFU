class_name BigFace
extends Control
## The picture of a synthesizer's big screen (iteration 15, package D), as
## its `RollStand` shows it (a `GearScreen` at `BigLayout.PIXELS`): one page
## at a time, the piano roll (`RollScreen`), the sounds (`SoundsScreen`) or
## the sound's knobs (`ShapeScreen`), and over every page the row along the
## top (`ScreenTabs`). A page not shown is neither drawn nor run.

var roll: RollScreen
var sounds: SoundsScreen
var shape: ShapeScreen
var tabs: ScreenTabs

var _pages: Dictionary[int, Control] = {}


func _init(keyboard: SynthKeyboard, roll_face: RollScreen) -> void:
	roll = roll_face
	sounds = SoundsScreen.new(keyboard)
	shape = ShapeScreen.new(keyboard)
	tabs = ScreenTabs.new(keyboard)
	_pages = {
		BigLayout.Page.NOTES: roll,
		BigLayout.Page.SOUNDS: sounds,
		BigLayout.Page.SHAPE: shape,
	}
	for page: int in _pages:
		var face: Control = _pages[page]
		face.size = Vector2(BigLayout.PIXELS)
		add_child(face)
	tabs.size = Vector2(BigLayout.PIXELS)
	add_child(tabs)
	show_page(BigLayout.Page.NOTES)


## Show one page's picture; the others are put away.
func show_page(page: int) -> void:
	for each: int in _pages:
		var face: Control = _pages[each]
		var shown: bool = each == page
		face.visible = shown
		face.process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
