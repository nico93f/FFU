@tool
class_name EasyMachinePiece
extends StudioGearPiece
## An easy machine of a studio (iteration 18, package B): the Lug, the Chord
## Bar, the Crank, the Bop Pot or the Mouth Choir (`what`), an input that
## writes into the real instrument its cable is plugged into. `into` names
## that instrument's piece (a synthesizer's, or for the Bop Pot a drum
## machine's): the cable starts in its jack, and is laid along the floor
## round whatever stands in the way. Left empty, it goes into the nearest
## jack that takes it and no machine earlier in the file has; with none
## left, it starts unplugged. Its player stands in front of it, at its +Z;
## the Mouth Choir is played from behind it within its width, and a cable
## passes under it.

const KIND: StringName = &"easy_machine"
## Each machine's footprint (x and z of its own space), what of it stands on
## the floor, how high it is, where its player stands (along its z), and its
## name, measured from the instruments themselves.
const MACHINES: Dictionary[String, Array] = {
	"lug": [Rect2(-0.605, -0.485, 1.21, 0.97), Rect2(-0.605, -0.485, 1.21, 0.97), 1.1, 0.85, "LUG"],
	"chord_bar":
	[Rect2(-0.85, -0.49, 1.7, 0.91), Rect2(-0.85, -0.49, 1.7, 0.91), 0.96, 0.82, "CHORD BAR"],
	"crank": [Rect2(-0.5, -0.36, 1.35, 0.72), Rect2(-0.5, -0.36, 1.35, 0.72), 1.13, 0.78, "CRANK"],
	"pot":
	[Rect2(-0.84, -0.602, 1.68, 1.204), Rect2(-0.602, -0.602, 1.204, 1.204), 0.95, 1.0, "BOP POT"],
	"mouth_choir": [Rect2(-0.78, -0.46, 1.56, 0.92), Rect2(), 0.94, 0.84, "MOUTH CHOIR"],
}

## What Into says for the nearest free jack (as empty does).
const AUTO: String = "auto"

## Which machine.
@export_enum("lug", "chord_bar", "crank", "pot", "mouth_choir") var what: String = "lug":
	set(value):
		what = value
		# The Bop Pot's Into lists drum machines, the others' synthesizers.
		notify_property_list_changed()
## The piece its cable is plugged into at the start (a synthesizer's name in
## this file, or a drum machine's for the Bop Pot; empty or `auto`: the
## nearest). In the Inspector, a list of them (package E2: `choices`).
@export var into: String = ""


## In the Inspector, Into is a list of what it can be plugged into.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "into":
		property["hint"] = PROPERTY_HINT_ENUM_SUGGESTION
		property["hint_string"] = ",".join(choices())


## What Into can name, as the Inspector's list offers it (iteration 18's
## package E2): `auto` (the nearest free jack), then by its piece's name each
## synthesizer of the studio drawn with it (for the Bop Pot each drum
## machine), in the scene's order, folders and all. A name typed before
## that is not among them stays as it is, and is warned.
func choices() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray([AUTO])
	var scene: LevelScene = LevelGroup.scene_of(self)
	if scene == null:
		return found
	var wants: StringName = &"drum_machine" if what == "pot" else &"synth"
	for piece: LevelPiece in scene.pieces():
		var called: String = String(piece.name)
		if piece.kind() == wants and not called.contains(",") and not found.has(called):
			found.append(called)
	return found


func _what() -> String:
	return what


func _body() -> Rect2:
	return MACHINES.get(what, MACHINES["lug"])[0]


func _foot() -> Rect2:
	return MACHINES.get(what, MACHINES["lug"])[1]


func _high() -> float:
	return MACHINES.get(what, MACHINES["lug"])[2]


func _stands() -> Vector3:
	return Vector3(0.0, 0.0, MACHINES.get(what, MACHINES["lug"])[3])


func _title(placed: StudioFacts.Placed) -> String:
	var called: String = MACHINES.get(what, MACHINES["lug"])[4]
	if placed == null or not placed.built:
		return called
	called = super(placed)
	if placed.into.is_empty():
		return "%s, NOT PLUGGED IN" % called
	var target: StudioFacts.Placed = facts.studio.named(placed.into)
	return "%s, INTO %s" % [called, _target_title(target)]


## What the instrument it goes into is called on its body.
static func _target_title(target: StudioFacts.Placed) -> String:
	if target == null:
		return "?"
	if not target.title.is_empty():
		return target.title
	if target.kind == StudioFacts.SYNTH:
		return "SYNTH %d" % target.number
	return "DRUM MACHINE"


## In the colour of what it writes into.
func _tint(placed: StudioFacts.Placed) -> Color:
	if placed == null or placed.into.is_empty():
		return Color(0.85, 0.85, 0.85, 0.6)
	var target: StudioFacts.Placed = facts.studio.named(placed.into)
	if target == null:
		return Color(0.85, 0.85, 0.85, 0.6)
	if target.kind == StudioFacts.SYNTH:
		return Color(SynthPiece.COLOURS.get(target.track, Color.WHITE), 0.6)
	return Color(DrumMachinePiece.COLOURS[0], 0.6)
