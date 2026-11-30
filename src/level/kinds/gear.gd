@tool
class_name GearPiece
extends LevelPiece
## A place for a piece of the stage's gear: where it stands and how it is
## turned. The game makes the gear itself and puts it here (`Main`); a
## level with no place for a piece has none of it.
##
## - The stage's instruments, by their part and their side (`right` or
##   `left`): `drums`, `keys`, `synth` (a second keyboard, any synth part),
##   `bass`, `lead`, `drums_2` (a second drum machine). The right side is
##   heard first.
## - `laptop`: the effects desk and the stage's mixer, where the sides are
##   switched: the end of the run.
## - `booth`: the flat groovebox. `rack`: the rack of sections.
##
## An instrument and the laptop are played from their own +Z side, their
## player looking along -Z: turn them so that -Z looks at the crowd (in the
## playground they are turned 180). The booth is sat at from its -Z side.
## A warm spot hangs over each, on the crowd's side.

const KIND: StringName = &"gear"
const INSTRUMENTS: PackedStringArray = ["drums", "keys", "synth", "bass", "lead", "drums_2"]
const OTHERS: PackedStringArray = ["laptop", "booth", "rack"]
const SIDES: PackedStringArray = ["left", "right"]
## The spot over a piece of gear: how high over it, how far to the crowd's
## side, tipped how far down, and how far under a ceiling at the least.
const SPOT_HIGH: float = 5.3
const SPOT_OUT: float = 2.2
const SPOT_TIP: float = 68.0
const UNDER_CEILING: float = 0.3
const WARM: Color = Color(1.0, 0.82, 0.62)
## Where its player stands, from its place: along its own Z.
const PLAYER_AT: Dictionary[String, float] = {"laptop": 1.0, "booth": -1.4, "rack": 1.07}
const PLAYER_AT_INSTRUMENT: float = 0.9
## What the tools call the place of each of the right side's instruments
## (the left side's have `left_` in front).
const TOOL_NAMES: Dictionary[String, String] = {"drums_2": "drums_3"}

## What stands here.
@export_enum("drums", "keys", "synth", "bass", "lead", "drums_2", "laptop", "booth", "rack")
var what: String = "keys"
## Which side of the stage an instrument is on.
@export_enum("left", "right") var side: String = "right"


## Its side as the engine numbers it (0 left, 1 right), or -1 for what has
## no side.
func side_number() -> int:
	return SIDES.find(side) if INSTRUMENTS.has(what) else -1


func sits_on_floor() -> bool:
	return true


func _tell(facts: LevelFacts) -> void:
	var key: StringName = LevelFacts.place_key(StringName(what), side_number())
	if not facts.places.has(key):
		facts.places[key] = transform
	var along: float = PLAYER_AT.get(what, PLAYER_AT_INSTRUMENT)
	var stands: Vector3 = out(Vector3(0.0, 0.0, along))
	var faces: float = Level.turn_of(basis) + (180.0 if what == "booth" else 0.0)
	var called: String = TOOL_NAMES.get(what, what)
	if side_number() == PartyRoom.LEFT_SIDE:
		called = "left_" + called
	facts.markers[called] = Vector4(stands.x, stands.y, stands.z, faces)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not INSTRUMENTS.has(what) and not OTHERS.has(what):
		found.append("the game has no gear called %s" % what)
	var key: StringName = LevelFacts.place_key(StringName(what), side_number())
	if facts.places.has(key) and not facts.places[key].is_equal_approx(transform):
		found.append("there is another place for the %s already: this one gets nothing" % what)
	if absf(facts.ground(position.x, position.z) - position.y) > 0.05:
		found.append("it is not on the floor: move it up or down onto what it stands on")
	if facts.halls > 0 and not facts.hall.has_point(position + Vector3(0.0, 0.3, 0.0)):
		found.append("it stands outside the hall")
	return found


func _build() -> void:
	if what == "rack":
		return
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = WARM
	spot.light_energy = 5.0
	spot.spot_range = 12.0
	spot.spot_angle = 30.0
	# On the crowd's side of it, shining back and down at it.
	var crowd: float = 1.0 if what == "booth" else -1.0
	var hung: float = SPOT_HIGH
	if facts != null and facts.halls > 0:
		hung = minf(hung, facts.hall.end.y - UNDER_CEILING - position.y)
	var tip: float = deg_to_rad(SPOT_TIP)
	spot.basis = Basis.looking_at(Vector3(0.0, -sin(tip), -crowd * cos(tip)), Vector3.UP)
	add_part(spot, Vector3(0.0, hung, crowd * SPOT_OUT))
	if party != null and side_number() >= 0:
		party.side_spots[side_number()].append(spot)


## In the editor: a table where it stands, and where its player does.
func _sketch() -> void:
	var tint: Color = Color(1.0, 0.8, 0.5, 0.75)
	if side_number() >= 0:
		tint = Color(StageSides.COLORS[side_number()], 0.75)
	var table: Vector3 = Vector3(1.6, 0.9, 0.7) if what != "rack" else Vector3(3.2, 2.2, 0.5)
	ghost_box(table, Vector3(0.0, table.y * 0.5, 0.0), tint)
	var along: float = PLAYER_AT.get(what, PLAYER_AT_INSTRUMENT)
	ghost_box(Vector3(0.45, 1.5, 0.45), Vector3(0.0, 0.75, along), Color(0.4, 1.0, 0.5, 0.5))
	var words: String = what.to_upper()
	if side_number() >= 0:
		words += ", %s" % side
	ghost_words(words, Vector3(0.0, table.y + 0.5, 0.0), Color(tint, 1.0))
