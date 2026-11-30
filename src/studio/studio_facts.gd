@tool
class_name StudioFacts
extends RefCounted
## What the game knows of a studio (iteration 18, package B): a studio is a
## level of its own (`levels/studios/studio.json`), and its pieces tell what
## stands where into this, plain data, as a party's pieces tell
## `LevelFacts` (which holds one of these, `facts.studio`, for a studio's
## file). `Studio` builds from it, and Godot's editor draws from it while a
## studio is drawn (`StudioScene`).
##
## Everything is in the studio's own space: the middle of its doorway on the
## hall's inner face is the origin, +Z into the room, x across.
##
## Worked out once every piece has told its own (`finish`):
## - **the tracks dealt**: a synthesizer whose `track` names one of the six
##   the studio's engine plays gets it, the others (`auto`) take what is left
##   in `SYNTH_TRACKS`' order (SYNTH N is the Nth synthesizer in the file); a
##   drum machine whose `drum_set` names one gets it, the others the first set
##   of drums, then the third. Naming what another plays shares it (two
##   instruments on one part), said as a fact;
## - **what is built** (since package C, any number of each): every
##   synthesizer and drum machine with a track, every easy machine, laptop
##   and master; one fader, one book stand and one crate a studio (a second
##   is said so and not built). A seventh synthesizer, or a third drum
##   machine, has no track left: it is built **dark** (`dark`: it stands
##   there, unlit, NO TRACK LEFT on its screen, and takes no press or cable);
## - **what each is called** (`_name_them`): on its body and in the game's
##   words (`title`: SYNTH 5, DRUM MACHINE 2, LUG 2, numbered when there is
##   more than one of its kind), by the guided recipes and the dev scenes
##   (`gear`: `synth_5`, `drums_2`, `lug_2`, the first of a kind as today,
##   `drums`, `lug`), and by the tools (`tools`: `studio_synth_5`,
##   `studio_drums_2`, `lug_2`);
## - **the cables at the start**: each easy machine's `into` names the piece
##   it is plugged into; an empty one (or one that names nothing it can go
##   into) the nearest free jack that takes it; none left, it starts
##   unplugged;
## - **the master's seat**: the sofa its `seat` names, or the nearest one
##   whose seat is in front of it within `SEAT_REACH`;
## - **what is wrong**: a piece outside the room, two that stand in each
##   other, and the rest, said on the piece (`said_of`) and for the whole
##   studio (`check`).

## The synth tracks the studio's engine plays (the first and third sets: the
## stage's right side), in the order synthesizers on `auto` take them; and
## the drum sets, by the engine's index of the set.
const SYNTH_TRACKS: PackedStringArray = ["bass", "keys", "lead", "keys_3", "bass_3", "lead_3"]
const DRUM_SETS: PackedInt32Array = [0, 2]
## How a drum machine's `drum_set` names those sets.
const DRUM_SET_NAMES: PackedStringArray = ["1", "3"]
## The kinds of instrument, and the easy machines (by `what`).
const SYNTH: StringName = &"synth"
const DRUMS: StringName = &"drum_machine"
const EASY: StringName = &"easy_machine"
const LAPTOP: StringName = &"studio_laptop"
const MASTER: StringName = &"master"
const FADER: StringName = &"party_fader"
const INSTRUMENTS: Array[StringName] = [SYNTH, DRUMS, EASY, LAPTOP, MASTER, FADER]
const EASY_MACHINES: PackedStringArray = ["lug", "chord_bar", "crank", "pot", "mouth_choir"]
## The rest.
const FURNITURE: StringName = &"furniture"
const CRATE: StringName = &"crate"
const BOOK_STAND: StringName = &"book_stand"
const LIBRARY: StringName = &"library"
const WINDOW: StringName = &"window"
## A window goes into the wall whose face is this near (package D); the
## least a window is, either way; how far it keeps from a corner and from
## the ceiling, and from the doorway and another window (their frames).
const WINDOW_REACH: float = 0.6
const WINDOW_LEAST: float = 0.2
const WINDOW_CORNER: float = 0.05
const WINDOW_UNDER: float = 0.05
const WINDOW_APART: float = 0.1
## The kinds a studio has one of: a second is said so and not built.
const ONE_OF_EACH: Array[StringName] = [FADER, BOOK_STAND, CRATE]
## What each kind of instrument is called, on its body and in the game's
## words, by the guided recipes and the dev scenes (`Studio`'s variables),
## and by the tools (`Instrument.gear_name`); an easy machine's by its
## `what`. The second of a kind is the same with `_2` (`lug_2`,
## `studio_drums_2`); a synthesizer is always numbered.
const CALLED: Dictionary[String, Array] = {
	"synth": ["SYNTH", "synth", "studio_synth"],
	"drum_machine": ["DRUM MACHINE", "drums", "studio_drums"],
	"studio_laptop": ["LAPTOP", "laptop", "studio_laptop"],
	"master": ["MASTER", "master", "master"],
	"party_fader": ["FADER", "fader", "party_fader"],
	"lug": ["LUG", "lug", "lug"],
	"chord_bar": ["CHORD BAR", "chord_bar", "chord_bar"],
	"crank": ["CRANK", "crank", "crank"],
	"pot": ["BOP POT", "pot", "pot"],
	"mouth_choir": ["MOUTH CHOIR", "mouth_choir", "mouth_choir"],
}
## What stands on a synthesizer's screen and is said of one with no track
## left (and of a drum machine).
const NO_TRACK: String = "NO TRACK LEFT"
## A master finds the sofa whose seat is this near, in front of it.
const SEAT_REACH: float = 2.5
## Two pieces stand in each other when they overlap by more than this.
const OVERLAP: float = 0.03
## How near a wall a piece that stands against one may be (its origin on the
## wall's face) and still be in the room.
const ON_A_WALL: float = 0.05


## One piece of the studio, as the facts have it.
class Placed:
	extends RefCounted
	## Its kind, and what it is of that kind (an easy machine's, a piece of
	## furniture's `what`), and its name in the file.
	var kind: StringName = &""
	var what: String = ""
	var name: String = ""
	## Where it stands and how it is turned, in the studio's own space.
	var frame: Transform3D = Transform3D.IDENTITY
	## What it takes up seen from above (its own x and z; nothing: nothing on
	## the floor), whether that is round (a disc as wide as it), and how high
	## it stands; what of it a cable on the floor has to go round.
	var body: Rect2 = Rect2()
	var round: bool = false
	var high: float = 1.0
	var foot: Rect2 = Rect2()
	## Where its player stands, in its own space (INF: nobody plays it).
	var stands: Vector3 = Vector3.INF
	## Its kind's fields, as the file has them.
	var fields: Dictionary = {}
	## Whether the game builds it as it is meant to be, and why not; whether it
	## stands there dark instead (an instrument with no track left: `dark`
	## pieces are not `built`).
	var built: bool = true
	var why: String = ""
	var dark: bool = false
	## What it is called (see the top): on its body, by the recipes, by the
	## tools ("": a piece that is no instrument, or not made); and which of
	## its kind it is, from 1, and how many of its kind there are.
	var title: String = ""
	var gear: String = ""
	var tools: String = ""
	var nth: int = 0
	var of: int = 0
	## A synthesizer's number (SYNTH N) and track; a drum machine's set.
	var number: int = 0
	var track: String = ""
	var drum_set: int = 0
	## An easy machine: the piece it is plugged into at the start ("": none).
	var into: String = ""
	## A master: the seat it is worked from (studio space), if it has one.
	var seated: bool = false
	var seat: Vector3 = Vector3.ZERO

	## A point of its own space in the studio's.
	func out(point: Vector3) -> Vector3:
		return frame * point

	## Whether it stands in the room in the game: built, or dark.
	func stands_there() -> bool:
		return built or dark


## How many rooms the file has, and the first one's place (the middle of
## its front: its x slides it along the hall's wall round the door).
var rooms: int = 0
var room: Transform3D = Transform3D.IDENTITY
## The room's measures (package D; today's room until a room says), and the
## holes in its walls: the doorway, and every window built, in the file's
## order.
var box: StudioBox = StudioBox.new()
var holes: Array[StudioBox.Hole] = []
## Every piece told, in the file's order.
var placed: Array[Placed] = []
## What is wrong with each piece, by its name.
var said: Dictionary[String, PackedStringArray] = {}
## Every genre of the found cartridges (`LibraryPiece.genres_found`), as of
## the last `finish`: what the library's runs are held against.
var genres: PackedStringArray = PackedStringArray()


## A piece tells what it is.
func add(piece: Placed) -> void:
	placed.append(piece)


## The piece of that name, or null.
func named(called: String) -> Placed:
	for piece: Placed in placed:
		if piece.name == called:
			return piece
	return null


## Every piece of a kind (and of that `what`), in the file's order; only the
## ones built (not the dark ones), unless `all`.
func of_kind(kind: StringName, what: String = "", all: bool = false) -> Array[Placed]:
	var found: Array[Placed] = []
	for piece: Placed in placed:
		if piece.kind == kind and (what.is_empty() or piece.what == what):
			if all or piece.built:
				found.append(piece)
	return found


## What is wrong with the piece of that name.
func said_of(called: String) -> PackedStringArray:
	return said.get(called, PackedStringArray())


## The floor inside the room's walls (x and z).
func floor_area() -> Rect2:
	return box.floor_area()


## The hole a window of that name makes, or null (not built).
func hole_named(called: String) -> StudioBox.Hole:
	for hole: StudioBox.Hole in holes:
		if hole.name == called and not called.is_empty():
			return hole
	return null


## Work out what follows from every piece together (see the top).
func finish() -> void:
	said.clear()
	for piece: Placed in placed:
		piece.built = true
		piece.why = ""
		piece.dark = false
	_deal_tracks()
	_one_of_each()
	_name_them()
	_plug()
	_seat()
	_windows()
	_where()
	_name_genres()


## The genres that have no bay here (package F2): those no library run names,
## when none says `rest`. (One named but on a run too short is said by the
## game as it lays the run: `CartridgeLibrary`.)
func unshelved() -> PackedStringArray:
	var named: Dictionary[String, bool] = {}
	for run: Placed in of_kind(LIBRARY):
		for genre: String in LibraryPiece.list_of(str(run.fields.get("genres", ""))):
			named[genre] = true
	var found: PackedStringArray = PackedStringArray()
	if named.has(LibraryPiece.REST):
		return found
	for genre: String in genres:
		if not named.has(genre):
			found.append(genre)
	return found


## What the library's shelves hold, in words for the editor's top node and
## the tools: "every genre on a shelf, and yours", or "no bay for boom bap,
## dub: on no shelf here" (and for the player's own, with no YOURS).
func shelves() -> String:
	var runs: Array[Placed] = of_kind(LIBRARY)
	if runs.is_empty():
		return "no shelves: no cartridges here"
	var yours: bool = false
	for run: Placed in runs:
		yours = (
			yours or LibraryPiece.YOURS in LibraryPiece.list_of(str(run.fields.get("genres", "")))
		)
	var missing: PackedStringArray = PackedStringArray()
	for genre: String in unshelved():
		missing.append(str(CartridgeShelf.GENRE_NAMES.get(genre, genre.to_upper())).to_lower())
	if not yours:
		missing.append("your own (yours)")
	if missing.is_empty():
		return "every genre on a shelf, and yours"
	return "no bay for %s: on no shelf here" % ", ".join(missing)


## How many of each kind of instrument the studio has against its limits,
## in words, for the editor's top node and the tools: "synthesizers 5 of 6,
## drum machines 1 of 2, easy machines 5, laptops 1, masters 1, instruments
## 14" (and how many stand dark).
func counts() -> String:
	var dark: int = 0
	var instruments: int = 0
	for piece: Placed in placed:
		if piece.kind in INSTRUMENTS:
			instruments += 1 if piece.built else 0
			dark += 1 if piece.dark else 0
	var words: PackedStringArray = [
		_count("synthesizers", "tracks", SYNTH, SYNTH_TRACKS.size()),
		_count("drum machines", "sets", DRUMS, DRUM_SETS.size()),
		"easy machines %d" % of_kind(EASY).size(),
		"laptops %d" % of_kind(LAPTOP).size(),
		"masters %d" % of_kind(MASTER).size(),
		"instruments %d" % instruments,
	]
	if dark > 0:
		words.append("%d dark (no track left)" % dark)
	return ", ".join(words)


## What is wrong with the studio as a whole.
func check() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if rooms == 0:
		found.append(
			"no room: add a studio room (the studio is built in today's room all the same)"
		)
	elif rooms > 1:
		found.append("more than one room: only the first is used")
	if of_kind(LAPTOP).is_empty():
		found.append("no laptop: the song's chords cannot be typed, and there is no ARRANGE")
	if of_kind(BOOK_STAND).is_empty():
		found.append("no book stand: the guided recipes have no books here")
	if of_kind(CRATE).is_empty():
		found.append("no crate: there are no empty cartridges to WRITE into")
	if of_kind(LIBRARY).is_empty():
		found.append("no library: there are no cartridges on shelves here")
	return found


## A floor to find the cables' ways over, drawn from the pieces' feet (for
## the editor; the game asks the furniture itself, `CableRoom`), grown by
## `grow`.
func cable_floor(grow: float) -> CableWay:
	var way: CableWay = CableWay.new(floor_area())
	for piece: Placed in placed:
		if not piece.stands_there() or not piece.foot.has_area():
			continue
		var middle: Vector2 = piece.foot.get_center()
		var at: Transform3D = (
			piece.frame * Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
		)
		if piece.round:
			way.add_disc(at.origin, piece.foot.size.x / 2.0, grow)
		else:
			way.add_box(at, piece.foot.size / 2.0, grow)
	return way


# --- inside ---


func _say(called: String, what: String) -> void:
	var list: PackedStringArray = said.get(called, PackedStringArray())
	list.append(what)
	said[called] = list


## A library run that names a genre no cartridge is of (a word mistyped) says
## so (package F2).
func _name_genres() -> void:
	genres = LibraryPiece.genres_found()
	for run: Placed in of_kind(LIBRARY):
		for genre: String in LibraryPiece.list_of(str(run.fields.get("genres", ""))):
			if genre in [LibraryPiece.YOURS, LibraryPiece.REST] or genre in genres:
				continue
			_say(
				run.name,
				(
					"no cartridge is of the genre %s: the genres are %s, and yours and rest"
					% [genre, ", ".join(genres)]
				)
			)


func _not_built(piece: Placed, why: String) -> void:
	piece.built = false
	piece.why = why
	_say(piece.name, why)


func _deal_tracks() -> void:
	var taken: Dictionary[String, String] = {}
	var synths: Array[Placed] = of_kind(SYNTH, "", true)
	for index: int in synths.size():
		var synth: Placed = synths[index]
		synth.number = index + 1
		synth.track = ""
		var asked: String = str(synth.fields.get("track", "auto"))
		if asked == "auto" or asked.is_empty():
			continue
		if not asked in SYNTH_TRACKS:
			_say(
				synth.name,
				"the studio's engine has no synthesizer track %s: it takes one of its own" % asked
			)
			continue
		synth.track = asked
		if taken.has(asked):
			_say(
				synth.name,
				(
					"it plays %s, as %s does: both show and write the same notes"
					% [asked, taken[asked]]
				)
			)
		else:
			taken[asked] = synth.name
	for synth: Placed in synths:
		if synth.track.is_empty():
			for track: String in SYNTH_TRACKS:
				if not taken.has(track):
					synth.track = track
					taken[track] = synth.name
					break
		if synth.track.is_empty():
			_go_dark(
				synth,
				(
					"the studio's engine plays six synthesizers: this one stands dark (%s);"
					+ " name a track another plays to share it"
				)
			)
	_deal_drums()


## The drum machines' sets: one whose `drum_set` names one gets it (another
## naming it too shares it), the rest the first free one; a third has none.
func _deal_drums() -> void:
	var taken: Dictionary[int, String] = {}
	var drums: Array[Placed] = of_kind(DRUMS, "", true)
	for drum: Placed in drums:
		drum.drum_set = -1
		var asked: int = DRUM_SET_NAMES.find(str(drum.fields.get("drum_set", "auto")))
		if asked < 0:
			continue
		drum.drum_set = DRUM_SETS[asked]
		if taken.has(drum.drum_set):
			_say(
				drum.name,
				(
					"it plays set %s, as %s does: both show and write the same drums"
					% [DRUM_SET_NAMES[asked], taken[drum.drum_set]]
				)
			)
		else:
			taken[drum.drum_set] = drum.name
	for drum: Placed in drums:
		if drum.drum_set >= 0:
			continue
		for free: int in DRUM_SETS:
			if not taken.has(free):
				drum.drum_set = free
				taken[free] = drum.name
				break
		if drum.drum_set < 0:
			# Built on the first set's place in the description, never played.
			drum.drum_set = DRUM_SETS[0]
			_go_dark(
				drum,
				(
					"the studio's engine plays two drum machines: this one stands dark (%s);"
					+ " set its Drum Set to one another plays to share it"
				)
			)


## A fader, a book stand and a crate: one a studio; an easy machine the game
## has not: none.
func _one_of_each() -> void:
	var seen: Dictionary[String, bool] = {}
	for piece: Placed in placed:
		if piece.kind == EASY and not piece.what in EASY_MACHINES:
			_not_built(piece, "the game has no easy machine called %s" % piece.what)
			continue
		if not piece.kind in ONE_OF_EACH:
			continue
		if seen.has(piece.kind):
			_not_built(piece, _second(piece))
			continue
		seen[piece.kind] = true


## Why the second of a kind is not built.
static func _second(piece: Placed) -> String:
	match piece.kind:
		BOOK_STAND:
			return "the books stand on the first book stand: this one is not built"
		CRATE:
			return "the empties are in the first crate: this one is not built"
	return "one fader a studio: this one is not built"


## No track left for it: it stands there dark (`why` says so, with where
## NO TRACK LEFT goes).
func _go_dark(piece: Placed, why: String) -> void:
	piece.built = false
	piece.dark = true
	piece.why = why % NO_TRACK
	_say(piece.name, piece.why)


## What every instrument that stands in the room is called (see the top):
## the Nth of its kind (an easy machine's by its `what`) in the file's order.
func _name_them() -> void:
	var counted: Dictionary[String, int] = {}
	for piece: Placed in placed:
		piece.title = ""
		piece.gear = ""
		piece.tools = ""
		if piece.kind in INSTRUMENTS and piece.stands_there():
			var sort: String = _sort_of(piece)
			counted[sort] = counted.get(sort, 0) + 1
			piece.nth = counted[sort]
	for piece: Placed in placed:
		if not piece.kind in INSTRUMENTS or not piece.stands_there():
			continue
		var sort: String = _sort_of(piece)
		var names: Array = CALLED.get(sort, [sort.to_upper(), sort, sort])
		piece.of = counted[sort]
		if piece.kind == SYNTH:
			piece.title = "%s %d" % [names[0], piece.number]
			var asked: String = str(piece.fields.get("label", "")).strip_edges()
			if not asked.is_empty():
				piece.title = asked.to_upper()
			piece.gear = "%s_%d" % [names[1], piece.number]
			piece.tools = "%s_%d" % [names[2], piece.number]
			continue
		piece.title = names[0] if piece.of == 1 else "%s %d" % [names[0], piece.nth]
		piece.gear = names[1] if piece.nth == 1 else "%s_%d" % [names[1], piece.nth]
		piece.tools = names[2] if piece.nth == 1 else "%s_%d" % [names[2], piece.nth]


## The sort of instrument it is, for counting and naming: its kind, or an
## easy machine's `what`.
static func _sort_of(piece: Placed) -> String:
	return piece.what if piece.kind == EASY else String(piece.kind)


## "synthesizers 5 of 6", or "synthesizers 7 on 6 of 6 tracks" when some
## share one.
func _count(called: String, shared: String, kind: StringName, most: int) -> String:
	var built: Array[Placed] = of_kind(kind)
	var on: Dictionary[String, bool] = {}
	for piece: Placed in built:
		on["%s:%d" % [piece.track, piece.drum_set]] = true
	if on.size() == built.size():
		return "%s %d of %d" % [called, built.size(), most]
	return "%s %d on %d of %d %s" % [called, built.size(), on.size(), most, shared]


## Where each easy machine's cable is plugged in at the start: what its
## `into` names first, then the nearest free jack for the rest.
func _plug() -> void:
	var taken: Dictionary[String, String] = {}
	var machines: Array[Placed] = of_kind(EASY)
	for machine: Placed in machines:
		machine.into = ""
		var asked: String = str(machine.fields.get("into", "")).strip_edges()
		# `auto` (the editor's list, iteration 18's package E2): as empty.
		if asked.is_empty() or asked == "auto":
			continue
		var target: Placed = named(asked)
		if target != null and target.dark:
			_say(
				machine.name,
				(
					"Into names %s, which stands dark (%s): it goes into the nearest free one"
					% [asked, NO_TRACK]
				)
			)
			continue
		if target == null or not target.built or not target.kind in [SYNTH, DRUMS]:
			_say(
				machine.name,
				(
					(
						"Into names %s, which is no synthesizer or drum machine here:"
						+ " it goes into the nearest free one"
					)
					% asked
				)
			)
			continue
		if not _takes(target, machine):
			_say(
				machine.name,
				(
					"%s takes no %s cable: it goes into the nearest free one"
					% [asked, machine.what.replace("_", " ")]
				)
			)
			continue
		if taken.has(target.name):
			_say(
				machine.name,
				(
					"%s's jack is taken by %s's cable: it goes into the nearest free one"
					% [asked, taken[target.name]]
				)
			)
			continue
		machine.into = target.name
		taken[target.name] = machine.name
	for machine: Placed in machines:
		if not machine.into.is_empty():
			continue
		var best: Placed = null
		var nearest: float = INF
		for target: Placed in placed:
			if not target.built or not _takes(target, machine) or taken.has(target.name):
				continue
			var away: float = target.frame.origin.distance_to(machine.frame.origin)
			if away < nearest:
				nearest = away
				best = target
		if best == null:
			_say(machine.name, "no free jack takes its cable: it starts unplugged (NOT PLUGGED IN)")
			continue
		machine.into = best.name
		taken[best.name] = machine.name


## Whether an instrument's jack takes a machine's cable: the Bop Pot's goes
## into a drum machine, the others' into a synthesizer.
static func _takes(target: Placed, machine: Placed) -> bool:
	if machine.what == "pot":
		return target.kind == DRUMS
	return target.kind == SYNTH


## The seat each master is worked from.
func _seat() -> void:
	for master: Placed in of_kind(MASTER, "", true):
		master.seated = false
		var asked: String = str(master.fields.get("seat", "")).strip_edges()
		if asked == "none":
			continue
		var sofa: Placed = null
		if not asked.is_empty():
			sofa = named(asked)
			if sofa == null or sofa.kind != FURNITURE or sofa.what != "sofa":
				_say(
					master.name, "Seat names %s, which is no sofa: the nearest sofa is used" % asked
				)
				sofa = null
		if sofa == null:
			sofa = _nearest_sofa(master)
		if sofa != null:
			master.seated = true
			master.seat = sofa.frame * StudioSofa.SIT_AT


func _nearest_sofa(master: Placed) -> Placed:
	var best: Placed = null
	var nearest: float = SEAT_REACH
	for sofa: Placed in of_kind(FURNITURE, "sofa"):
		var seat: Vector3 = sofa.frame * StudioSofa.SIT_AT
		var away: float = master.frame.origin.distance_to(seat)
		if (master.frame.affine_inverse() * seat).z > 0.0 and away < nearest:
			nearest = away
			best = sofa
	return best


## Where each window goes (package D): into the wall whose face is nearest
## (within `WINDOW_REACH`), flush to it and turned to face the room, cut to
## fit the wall and the height of the room; not built where there is no
## wall near, or where it would be in the doorway or in another window.
func _windows() -> void:
	holes.clear()
	holes.append(box.doorway())
	for window: Placed in of_kind(WINDOW, "", true):
		var side: int = box.wall_near(window.frame.origin, WINDOW_REACH)
		if side < 0:
			_not_built(
				window,
				(
					"a window goes in a wall: put it against one (within %.1f m of its face)"
					% WINDOW_REACH
				)
			)
			continue
		var hole: StudioBox.Hole = StudioBox.Hole.new()
		hole.name = window.name
		hole.side = side
		var middle: float = StudioBox.along(side, window.frame.origin)
		var wide: float = maxf(float(window.fields.get("width", 1.5)), 0.0)
		var reach: Vector2 = box.span(side) + Vector2(WINDOW_CORNER, -WINDOW_CORNER)
		hole.from = maxf(middle - wide / 2.0, reach.x)
		hole.to = minf(middle + wide / 2.0, reach.y)
		var sill: float = float(window.fields.get("sill", 0.7))
		var top: float = float(window.fields.get("top", 2.2))
		hole.sill = clampf(sill, 0.0, box.high - WINDOW_UNDER - WINDOW_LEAST)
		hole.top = clampf(top, hole.sill + WINDOW_LEAST, box.high - WINDOW_UNDER)
		if hole.to - hole.from < WINDOW_LEAST:
			_not_built(window, "it does not fit on the %s wall" % StudioBox.SIDES[side])
			continue
		if not is_equal_approx(hole.to - hole.from, wide):
			_say(
				window.name, "it reaches past the %s wall's end: cut to fit" % StudioBox.SIDES[side]
			)
		if not is_equal_approx(hole.sill, sill) or not is_equal_approx(hole.top, top):
			_say(
				window.name,
				"it is kept inside the wall: from %.2f m up to %.2f" % [hole.sill, hole.top]
			)
		var clash: String = _clash(hole)
		if not clash.is_empty():
			_not_built(window, "it would be in %s: it is not built" % clash)
			continue
		window.frame = box.on_wall(side, hole.along())
		holes.append(hole)


## What a window's hole would be in (the doorway, another window), or "".
func _clash(hole: StudioBox.Hole) -> String:
	for other: StudioBox.Hole in holes:
		if other.side != hole.side:
			continue
		if other.rect().grow(WINDOW_APART).intersects(hole.rect()):
			return "the doorway" if other.name.is_empty() else other.name
	return ""


## Whether each piece stands in the room, and clear of the others.
func _where() -> void:
	var inside: Rect2 = floor_area().grow(ON_A_WALL)
	for piece: Placed in placed:
		var at: Vector3 = piece.frame.origin
		if piece.kind != WINDOW and not inside.has_point(Vector2(at.x, at.z)):
			_say(piece.name, "it stands outside the room")
	# Every pair once: a few dozen pieces.
	for first: int in placed.size():
		var a: Placed = placed[first]
		if not a.stands_there() or not a.body.has_area():
			continue
		for second: int in range(first + 1, placed.size()):
			var b: Placed = placed[second]
			if not b.stands_there() or not b.body.has_area():
				continue
			if _overlap(a, b) > OVERLAP:
				_say(a.name, "it stands in %s" % b.name)
				_say(b.name, "it stands in %s" % a.name)


## How far two pieces stand in each other, seen from above (0: not at all),
## by the sides of each (a round one taken as the square round it).
static func _overlap(a: Placed, b: Placed) -> float:
	var corners_a: PackedVector2Array = _corners(a)
	var corners_b: PackedVector2Array = _corners(b)
	var least: float = INF
	for axis: Vector2 in _axes(a) + _axes(b):
		var span_a: Vector2 = _span(corners_a, axis)
		var span_b: Vector2 = _span(corners_b, axis)
		var deep: float = minf(span_a.y, span_b.y) - maxf(span_a.x, span_b.x)
		if deep <= 0.0:
			return 0.0
		least = minf(least, deep)
	return least


static func _corners(piece: Placed) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var area: Rect2 = piece.body
	for corner: Vector2 in [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]:
		var at: Vector3 = piece.frame * Vector3(corner.x, 0.0, corner.y)
		found.append(Vector2(at.x, at.z))
	return found


static func _axes(piece: Placed) -> Array[Vector2]:
	var across: Vector3 = piece.frame.basis.x
	var along: Vector3 = piece.frame.basis.z
	return [Vector2(across.x, across.z).normalized(), Vector2(along.x, along.z).normalized()]


static func _span(corners: PackedVector2Array, axis: Vector2) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for corner: Vector2 in corners:
		var along: float = corner.dot(axis)
		low = minf(low, along)
		high = maxf(high, along)
	return Vector2(low, high)
