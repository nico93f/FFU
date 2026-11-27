class_name ItemRanges
extends RefCounted
## How often aliens wear things, which things, and how they are finished.
## THIS IS THE FILE TO EDIT to dress the crowd up or down, as
## `CreatureRanges` is for their bodies.
##
## Three kinds of entry:
## - a chance, 0 to 1;
## - odds, `{what: weight}`: each comes up as often as its weight against the
##   others' (weights 76 and 4 of 100 are 76 and 4 in a hundred);
## - a bag, `[a, a, b]`, or a range, `Vector2(least, most)`, as in
##   `CreatureRanges`.
##
## Where an alien is decides how dressed it is. `ItemRanges.new()` has the
## plain odds below, for anywhere that does not say otherwise: about one
## alien in five wears something, and an item with a shiny, glowing, neon or
## lit finish turns up about once in a hundred aliens. `ItemRanges.party()`
## is the dance floor's: nearly everybody dressed, most in two or three
## things (the party's crowd, `Crowd.dress`). The odds of each finish are the
## same everywhere, so a rare finish is as rare per item; more items make one
## turn up more often. `ItemMaker.random(seed, ranges)` takes odds of your
## own for another place (a party where everyone wears a crown).

## The odds on the dance floor (the user, on seeing P1: "in the party they
## should be mostly with one or more cosmetics"): nine in ten dressed, and of
## those, one thing a quarter of the time, two or three mostly, now and then
## four (never two in one place).
const PARTY_WEAR: float = 0.9
const PARTY_HOW_MANY: Array[int] = [1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4]

## How often an alien wears anything at all.
var wear_chance: float = 0.2
## How many things, for one that wears something.
var how_many: Array[int] = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3]

## Which item: common ones more often than rare ones.
var kinds: Dictionary[Item.Kind, float] = {
	Item.Kind.PARTY_HAT: 16.0,
	Item.Kind.SHADES: 16.0,
	Item.Kind.CLOWN_NOSE: 11.0,
	Item.Kind.BOPPERS: 9.0,
	Item.Kind.HOOP_EARRINGS: 9.0,
	Item.Kind.BLING_CHAIN: 9.0,
	Item.Kind.TOP_HAT: 9.0,
	Item.Kind.PROPELLER_CAP: 8.0,
	Item.Kind.CROWN: 3.0,
	Item.Kind.HALO: 3.0,
}

## Which finish, out of a thousand: shiny and rarer is 40 in a thousand, so
## about one of the twenty-odd items in a crowd of a hundred.
var finishes: Dictionary[Item.Finish, float] = {
	Item.Finish.SOLID: 760.0,
	Item.Finish.PATTERN: 140.0,
	Item.Finish.METALLIC: 60.0,
	Item.Finish.SHINY: 20.0,
	Item.Finish.GLOWING: 12.0,
	Item.Finish.NEON: 5.0,
	Item.Finish.LIGHTS: 3.0,
}

var patterns: Array[Item.Pattern] = [
	Item.Pattern.STRIPES,
	Item.Pattern.STRIPES,
	Item.Pattern.DOTS,
	Item.Pattern.DOTS,
	Item.Pattern.CHECKS,
	Item.Pattern.ZIGZAG,
	Item.Pattern.LEOPARD,
]

## How big against the usual: mostly about right, now and then (the chance)
## silly, too small or too big.
var size: Vector2 = Vector2(0.85, 1.2)
var silly_chance: float = 0.12
var too_small: Vector2 = Vector2(0.5, 0.7)
var too_big: Vector2 = Vector2(1.5, 2.1)

## The colours each item comes in, plain: its own colour first, then a
## second (a pompom, a band, jewels, lenses, a pattern's other colour). A
## kind that is not here takes `plain` for both.
var plain: Array[Color] = [
	Color(0.96, 0.22, 0.36),
	Color(1.0, 0.55, 0.1),
	Color(1.0, 0.88, 0.15),
	Color(0.45, 0.9, 0.25),
	Color(0.15, 0.75, 0.95),
	Color(0.35, 0.4, 1.0),
	Color(0.7, 0.35, 1.0),
	Color(1.0, 0.45, 0.8),
	Color(0.97, 0.96, 0.92),
	Color(0.1, 0.1, 0.12),
]
var colours: Dictionary[Item.Kind, Array] = {
	Item.Kind.TOP_HAT:
	[
		Color(0.08, 0.08, 0.1),
		Color(0.08, 0.08, 0.1),
		Color(0.08, 0.08, 0.1),
		Color(0.35, 0.12, 0.45),
		Color(0.95, 0.95, 0.92),
		Color(0.8, 0.12, 0.15),
		Color(0.15, 0.55, 0.3),
	],
	Item.Kind.CROWN:
	[Color(1.0, 0.8, 0.15), Color(1.0, 0.8, 0.15), Color(1.0, 0.85, 0.3), Color(0.9, 0.9, 0.95)],
	Item.Kind.HALO: [Color(1.0, 0.92, 0.5), Color(1.0, 0.97, 0.85), Color(1.0, 0.85, 0.3)],
	Item.Kind.CLOWN_NOSE:
	[
		Color(0.95, 0.1, 0.12),
		Color(0.95, 0.1, 0.12),
		Color(0.95, 0.1, 0.12),
		Color(0.95, 0.1, 0.12),
		Color(1.0, 0.4, 0.75),
		Color(0.2, 0.85, 0.3),
		Color(0.2, 0.5, 1.0),
	],
	Item.Kind.BLING_CHAIN:
	[Color(1.0, 0.78, 0.2), Color(1.0, 0.78, 0.2), Color(0.85, 0.86, 0.9), Color(1.0, 0.6, 0.5)],
	Item.Kind.HOOP_EARRINGS:
	[Color(1.0, 0.8, 0.2), Color(0.88, 0.88, 0.92), Color(1.0, 0.4, 0.75), Color(0.15, 0.75, 0.95)],
}
var seconds: Dictionary[Item.Kind, Array] = {
	Item.Kind.TOP_HAT:
	[Color(0.85, 0.1, 0.15), Color(0.55, 0.2, 0.9), Color(1.0, 0.78, 0.2), Color(0.95, 0.95, 0.9)],
	Item.Kind.CROWN:
	[Color(0.9, 0.05, 0.15), Color(0.1, 0.35, 1.0), Color(0.1, 0.8, 0.35), Color(0.75, 0.2, 1.0)],
	## The lenses of shades: dark, with a tint.
	Item.Kind.SHADES:
	[
		Color(0.06, 0.06, 0.09),
		Color(0.06, 0.06, 0.09),
		Color(0.25, 0.05, 0.2),
		Color(0.05, 0.12, 0.3),
		Color(0.35, 0.18, 0.02),
	],
	Item.Kind.BLING_CHAIN:
	[Color(0.9, 0.05, 0.15), Color(0.1, 0.35, 1.0), Color(0.1, 0.8, 0.35), Color(0.97, 0.97, 1.0)],
}

## The metals of a metallic finish: gold, silver, rose gold, copper, a blue
## chrome, gunmetal.
var metals: Array[Color] = [
	Color(1.0, 0.76, 0.3),
	Color(1.0, 0.76, 0.3),
	Color(0.92, 0.93, 0.96),
	Color(0.92, 0.93, 0.96),
	Color(0.95, 0.6, 0.55),
	Color(0.85, 0.48, 0.28),
	Color(0.55, 0.75, 1.0),
	Color(0.4, 0.42, 0.48),
]
## The base of a shiny finish: pearly pale colours that the rainbow slides
## over.
var pearls: Array[Color] = [
	Color(0.95, 0.85, 1.0),
	Color(0.8, 0.95, 1.0),
	Color(1.0, 0.85, 0.92),
	Color(0.88, 1.0, 0.9),
	Color(1.0, 0.97, 0.85),
]
## The colours that glow, and the pairs neon switches between.
var glows: Array[Color] = [
	Color(1.0, 0.2, 0.7),
	Color(0.1, 0.9, 1.0),
	Color(0.5, 1.0, 0.2),
	Color(1.0, 0.55, 0.1),
	Color(0.65, 0.3, 1.0),
	Color(1.0, 0.92, 0.45),
]
var neon_pairs: Array[PackedColorArray] = [
	PackedColorArray([Color(1.0, 0.15, 0.6), Color(0.1, 0.85, 1.0)]),
	PackedColorArray([Color(0.45, 1.0, 0.15), Color(0.7, 0.25, 1.0)]),
	PackedColorArray([Color(1.0, 0.5, 0.05), Color(0.15, 0.4, 1.0)]),
	PackedColorArray([Color(1.0, 0.95, 0.3), Color(1.0, 0.2, 0.35)]),
]
## What the bulbs of a lit finish are set in.
var bulb_backs: Array[Color] = [
	Color(0.12, 0.1, 0.16),
	Color(0.9, 0.12, 0.2),
	Color(0.95, 0.95, 0.92),
	Color(0.15, 0.2, 0.6),
	Color(1.0, 0.75, 0.2),
]


## The party's odds: everything as above but how often and how much.
static func party() -> ItemRanges:
	var made: ItemRanges = ItemRanges.new()
	made.wear_chance = PARTY_WEAR
	made.how_many = PARTY_HOW_MANY.duplicate()
	return made


## The same odds, to change without changing these.
func copy() -> ItemRanges:
	var made: ItemRanges = ItemRanges.new()
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = get(property["name"])
			made.set(
				property["name"],
				value.duplicate() if value is Array or value is Dictionary else value
			)
	return made
