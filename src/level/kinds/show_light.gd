@tool
class_name ShowLightPiece
extends LevelPiece
## One light of the hall's show (a `ShowLight`, as `ClubShow` plays it):
## moving spots over the floor, a fan of beams, washes of colour, blinders,
## the edge of light on every body, the light that stays on the player. Its
## name is what the show calls it (`blinders`, `movers`...). Its place is
## where it hangs (the middle of its lamps).
##
## What each number does is said in `ShowLight`. A fan and blinders shine
## along +Z, whatever way this piece is turned (for now).

const KIND: StringName = &"show_light"
const SORTS: PackedStringArray = ["beams", "fan", "wash", "blinder", "edge", "follow"]

## What it is: beams, fan, wash, blinder, edge or follow.
@export_enum("beams", "fan", "wash", "blinder", "edge", "follow") var sort: String = "wash"
## Whether it is lit at all.
@export var on: bool = true
## How far its lamps spread from its middle (x and z), how many there are,
## and how many of them in a row across.
@export var spread: Vector3 = Vector3.ZERO
@export_range(1, 64) var count: int = 1
@export_range(1, 64) var across: int = 1
## One of the show's two colours of the moment (0 or 1), its lamps taking the
## two in turn if `two_tone`; or always `fixed`, if that is not black.
@export_range(0, 1) var colour: int = 0
@export var two_tone: bool = false
@export var fixed: Color = Color.BLACK
## The part of the song it follows (kick, snare, hat, bass, keys, lead), or
## nothing: steady.
@export var follows: String = ""
## Or it fires on the first kick of every so many bars (0: it does not), and
## when a section of the song starts; and how fast it fades.
@export_range(0, 64) var every_bars: int = 0
@export var on_sections: bool = false
@export var fades: float = 2.5
## How bright: at rest, and that much more at the top of what it follows.
@export var rest: float = 0.0
@export var hit: float = 1.0
## Whether it comes up with the music, or is there whatever plays.
@export var with_music: bool = true
## Beams: how far out they swing, how long and wide their cones are, how
## bright the cones, how much the fog shows of the light, how wide the light
## itself is (degrees).
@export var swing: float = 0.6
@export var long: float = 12.0
@export var wide: float = 0.8
@export var cone: float = 0.5
@export var fog: float = 1.0
@export var angle: float = 12.0
## How far its light reaches (a wash, a blinder), or how wide its pool is on
## the floor (the light on the player).
@export var reach: float = 12.0


func _tell(facts: LevelFacts) -> void:
	if not facts.for_game:
		return
	var which: ShowLight.Kind = maxi(SORTS.find(sort), 0) as ShowLight.Kind
	var light: ShowLight = ShowLight.new(StringName(name), which)
	light.on = on
	light.at = position
	light.spread = spread
	light.count = count
	light.across = across
	light.colour = colour
	light.two_tone = two_tone
	light.fixed = fixed
	light.follows = StringName(follows)
	light.every_bars = every_bars
	light.on_sections = on_sections
	light.fades = fades
	light.rest = rest
	light.hit = hit
	light.with_music = with_music
	light.swing = swing
	light.long = long
	light.wide = wide
	light.cone = cone
	light.fog = fog
	light.angle = angle
	light.reach = reach
	facts.show.append(light)


func _check(_facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not SORTS.has(sort):
		found.append("no sort of light called %s" % sort)
	return found


## The game's lights are the show's (`ClubShow`): this piece builds none.
func _build() -> void:
	pass


## In the editor: a lamp where each of its lamps hangs.
func _sketch() -> void:
	var tint: Color = (
		fixed
		if fixed != Color.BLACK
		else PartyRoom.NEON[clampi(colour, 0, PartyRoom.NEON.size() - 1)]
	)
	if sort == "edge" or sort == "follow":
		ghost_words("%s (%s)" % [name, sort], Vector3.ZERO, tint)
		return
	var columns: int = maxi(across, 1)
	var rows: int = maxi(ceili(count / float(columns)), 1)
	for lamp: int in count:
		var column: float = (lamp % columns) / float(maxi(columns - 1, 1)) if columns > 1 else 0.5
		var row: float = float(lamp / columns) / float(maxi(rows - 1, 1)) if rows > 1 else 0.5
		ghost_box(
			Vector3(0.3, 0.3, 0.3),
			Vector3(lerpf(-spread.x, spread.x, column), 0.0, lerpf(-spread.z, spread.z, row)),
			Color(tint, 0.7)
		)
	ghost_words("%s (%s)" % [name, sort], Vector3(0.0, 0.4, 0.0), tint)
