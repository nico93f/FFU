class_name Item
extends RefCounted
## One thing a creature wears, as plain data: which item, how it is finished,
## its two colours, its pattern and how big it is against the usual. A recipe
## has a list of them (`CreatureRecipe.worn`); `ItemFit` puts each on the
## body as it is built, fitted to whatever shape that body is.
##
## Rarity has two layers, the item and its finish, and shows only through the
## finish: a plain colour is common, a pattern less so, then metal, then
## shiny, and a glow, neon or lights that move with the music are rare. How
## often each comes up is `ItemRanges`; a seed's items come from `ItemMaker`.
##
## To add an item: a name in `Kind` (at the end: files keep it by name, but
## the order of the slots below follows it), its slot in `SLOTS`, a function
## that builds and fits it in `ItemFit`, and its odds and colours in
## `ItemRanges`.

## Which item. `NONE` is an empty place in the list (the lab's three places
## are always there; an empty one is not built).
enum Kind {
	NONE,
	## A cone with a pompom, tilted. Balances on the tip of an antenna or an
	## eye stalk if there is one.
	PARTY_HAT,
	## Too tall, too narrow, on whatever passes for a crown.
	TOP_HAT,
	## A beanie with a propeller that spins faster when the music plays.
	PROPELLER_CAP,
	## A crown of points and jewels, sized to the head.
	CROWN,
	## A ring floating above whatever is highest on the head.
	HALO,
	## A lens over every eye, one bar across all of them: five-eyed shades,
	## a monocle for one, tiny shades on each eye stalk.
	SHADES,
	## On the end of whatever nose there is: a button, a cone, a trunk; in
	## the middle of the face if none.
	CLOWN_NOSE,
	## Chunky beads round whatever passes for a neck, with a medallion. On a
	## body of one blob it is a belt.
	BLING_CHAIN,
	## Hoops hanging from the ears, from the tips of horns, or from the sides
	## of the head.
	HOOP_EARRINGS,
	## A big ball on the tip of every antenna; a headband with two springy
	## ones for whoever has no antennae.
	BOPPERS,
}

## How it is finished, from the most common to the rarest. Only the finish
## tells how rare a thing is.
enum Finish {
	## One plain colour.
	SOLID,
	## Two colours in a pattern (`Pattern`).
	PATTERN,
	## Metal: gold, silver, chrome, copper; it catches a light that is not
	## there.
	METALLIC,
	## Pearly and holographic, its colour sliding through the rainbow as it
	## turns, with glitter that twinkles.
	SHINY,
	## Shines by itself, bright enough to bloom, breathing with the music.
	GLOWING,
	## Dark, outlined in neon tubes that pulse with the kick and switch
	## between its two colours every bar.
	NEON,
	## Rows of bulbs chasing round it in time with the song, flashing on the
	## kick.
	LIGHTS,
}

## The pattern of a `PATTERN` finish.
enum Pattern { STRIPES, DOTS, CHECKS, ZIGZAG, LEOPARD }

## Where on a body an item goes. Two of the same slot stack: a second hat
## sits on the first, a second pair of shades on the forehead.
enum Slot { HEAD, ABOVE, EYES, NOSE, NECK, EARS, ANTENNAE }

## Each kind's slot, by `Kind` from `PARTY_HAT` on.
const SLOTS: Array[Slot] = [
	Slot.HEAD,
	Slot.HEAD,
	Slot.HEAD,
	Slot.HEAD,
	Slot.ABOVE,
	Slot.EYES,
	Slot.NOSE,
	Slot.NECK,
	Slot.EARS,
	Slot.ANTENNAE,
]
## How many places for items the lab and files have.
const PLACES: int = 3
## How big an item may be against its usual size.
const SIZE_LIMITS: Vector2 = Vector2(0.3, 2.5)

var kind: Kind = Kind.NONE
var finish: Finish = Finish.SOLID
## Its colour, and a second one: a pattern's other colour, a pompom, a band,
## jewels, the lenses of shades, neon's other colour.
var colour: Color = Color(0.95, 0.25, 0.4)
var second: Color = Color(1.0, 0.95, 0.85)
var pattern: Pattern = Pattern.STRIPES
## How big against the usual size for the body it is on.
var size: float = 1.0


static func of(
	what: Kind,
	how: Finish = Finish.SOLID,
	first: Color = Color(0.95, 0.25, 0.4),
	other: Color = Color(1.0, 0.95, 0.85),
	pattern_kind: Pattern = Pattern.STRIPES,
	big: float = 1.0
) -> Item:
	var made: Item = Item.new()
	made.kind = what
	made.finish = how
	made.colour = first
	made.second = other
	made.pattern = pattern_kind
	made.size = big
	return made


func slot() -> Slot:
	return SLOTS[kind - 1] if kind != Kind.NONE else Slot.HEAD


func copy() -> Item:
	return Item.of(kind, finish, colour, second, pattern, size)


## In words, for labels: "glowing party hat".
func describe() -> String:
	var what: String = String(Kind.keys()[kind]).to_lower().replace("_", " ")
	var how: String = String(Finish.keys()[finish]).to_lower()
	if finish == Finish.PATTERN:
		how = String(Pattern.keys()[pattern]).to_lower()
	return "%s %s" % [how, what]


func to_dict() -> Dictionary:
	return {
		"kind": kind,
		"finish": finish,
		"colour": colour,
		"second": second,
		"pattern": pattern,
		"size": size,
	}


static func from_dict(data: Dictionary) -> Item:
	var made: Item = Item.new()
	for key: String in data:
		made.set(key, data[key])
	return made


## The items of a list that are worn (not empty places).
static func worn_of(list: Array[Item]) -> Array[Item]:
	var found: Array[Item] = []
	for item: Item in list:
		if item.kind != Kind.NONE:
			found.append(item)
	return found
