@tool
class_name SynthPiece
extends StudioGearPiece
## A synthesizer of a studio (iteration 18, package B; the instrument is a
## `SynthKeyboard`): it plays one synth track of the studio's song, the one
## its `track` names, or (`auto`) the next the others leave, in the order
## bass, keys, lead, keys 3, bass 3, lead 3 (`StudioFacts.SYNTH_TRACKS`: the
## six the studio's engine plays). It is SYNTH N on its body, N its place
## among the synthesizers in the file. Its player stands at its +Z, looking
## along -Z at it; its jack is at its left end, by the keys, and its piano
## roll rises behind it, so leave it air there. Its `label` (package C) is
## the words on its body and its screen in place of SYNTH N; recipes and the
## tools still know it as the Nth (`synth_N`, `studio_synth_N`).
##
## A seventh on `auto` has no track left: it stands dark (package C: unlit,
## NO TRACK LEFT on its screen, no press, no cable), and the editor says why.

const KIND: StringName = &"synth"
## Each synth track's colour as the engine draws it, for the editor (which
## runs no engine).
const COLOURS: Dictionary[String, Color] = {
	"bass": Color(0.35, 0.6, 1.0),
	"keys": Color(0.3, 0.9, 0.75),
	"lead": Color(0.85, 0.4, 1.0),
	"keys_3": Color(1.0, 0.8, 0.33),
	"bass_3": Color(0.47, 0.67, 1.0),
	"lead_3": Color(0.88, 0.51, 1.0),
}

## The track it plays.
@export_enum(
	"auto",
	"bass",
	"keys",
	"lead",
	"keys_3",
	"bass_3",
	"lead_3",
)
var track: String = "auto"
## The words on its body and its screen (empty: SYNTH N).
@export var label: String = ""


func _body() -> Rect2:
	return Rect2(-KeyboardBody.HALF_WIDTH, -0.362, KeyboardBody.HALF_WIDTH * 2.0, 0.714)


func _high() -> float:
	return 1.13


func _stands() -> Vector3:
	return Vector3(0.0, 0.0, 0.78)


func _title(placed: StudioFacts.Placed) -> String:
	if placed == null:
		return "SYNTH"
	var words: String = super(placed)
	if placed.built:
		words += ", %s" % placed.track.replace("_", " ")
	return _dark_or(placed, words)


func _tint(placed: StudioFacts.Placed) -> Color:
	var track_now: String = placed.track if placed != null else track
	return Color(COLOURS.get(track_now, Color(0.6, 0.8, 1.0)), 0.6)
