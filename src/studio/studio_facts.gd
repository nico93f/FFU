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
##   drum machine the first set of drums, or the third (`drum_set`);
## - **what is built**: up to six synthesizers, and for now (until package C)
##   the first drum machine, the first of each easy machine, the first laptop
##   and master; one fader and one book stand a studio; a piece past those is
##   said so and not built;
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
## The kinds the game builds the first of only (for now: package C builds
## more of the instruments).
const ONE_OF_EACH: Array[StringName] = [DRUMS, EASY, LAPTOP, MASTER, FADER, BOOK_STAND, CRATE]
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
	## Whether the game builds it, and why not.
	var built: bool = true
	var why: String = ""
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


## How many rooms the file has, and the first one's place.
var rooms: int = 0
var room: Transform3D = Transform3D.IDENTITY
## Every piece told, in the file's order.
var placed: Array[Placed] = []
## What is wrong with each piece, by its name.
var said: Dictionary[String, PackedStringArray] = {}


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
## ones built, unless `all`.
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
static func floor_area() -> Rect2:
	return Rect2(-Studio.HALF_WIDTH, Studio.FRONT, Studio.HALF_WIDTH * 2.0, Studio.DEPTH)


## Work out what follows from every piece together (see the top).
func finish() -> void:
	said.clear()
	for piece: Placed in placed:
		piece.built = true
		piece.why = ""
	_deal_tracks()
	_first_of_each()
	_plug()
	_seat()
	_where()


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
		if not piece.built or not piece.foot.has_area():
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
	var built: int = 0
	for synth: Placed in synths:
		if synth.track.is_empty():
			for track: String in SYNTH_TRACKS:
				if not taken.has(track):
					synth.track = track
					taken[track] = synth.name
					break
		if synth.track.is_empty() or built >= SYNTH_TRACKS.size():
			_not_built(
				synth,
				(
					"the studio's engine plays six synthesizers: this one is not built"
					+ " (name a track another plays to share it)"
				)
			)
			continue
		built += 1
	var drums: Array[Placed] = of_kind(DRUMS, "", true)
	for drum: Placed in drums:
		var asked: String = str(drum.fields.get("drum_set", "auto"))
		drum.drum_set = DRUM_SETS[1] if asked == "3" else DRUM_SETS[0]


## The first of each kind is built; the rest are said so (until package C
## builds them).
func _first_of_each() -> void:
	var seen: Dictionary[String, bool] = {}
	for piece: Placed in placed:
		if piece.kind == EASY and not piece.what in EASY_MACHINES:
			_not_built(piece, "the game has no easy machine called %s" % piece.what)
			continue
		if not piece.kind in ONE_OF_EACH:
			continue
		var whose: String = "%s:%s" % [piece.kind, piece.what if piece.kind == EASY else ""]
		if seen.has(whose):
			_not_built(piece, _second(piece))
			continue
		seen[whose] = true


## Why the second of a kind is not built.
static func _second(piece: Placed) -> String:
	match piece.kind:
		FADER:
			return "one fader a studio: this one is not built"
		BOOK_STAND:
			return "the books stand on the first book stand: this one is not built"
		CRATE:
			return "the empties are in the first crate: this one is not built"
		EASY:
			return (
				"a second %s is not built yet: only the first of each plays for now"
				% piece.what.replace("_", " ")
			)
	return (
		"a second %s is not built yet: only the first of each plays for now"
		% String(piece.kind).replace("_", " ")
	)


## Where each easy machine's cable is plugged in at the start: what its
## `into` names first, then the nearest free jack for the rest.
func _plug() -> void:
	var taken: Dictionary[String, String] = {}
	var machines: Array[Placed] = of_kind(EASY)
	for machine: Placed in machines:
		machine.into = ""
		var asked: String = str(machine.fields.get("into", "")).strip_edges()
		if asked.is_empty():
			continue
		var target: Placed = named(asked)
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


## Whether each piece stands in the room, and clear of the others.
func _where() -> void:
	var inside: Rect2 = floor_area().grow(ON_A_WALL)
	for piece: Placed in placed:
		var at: Vector3 = piece.frame.origin
		if not inside.has_point(Vector2(at.x, at.z)):
			_say(piece.name, "it stands outside the room")
	# Every pair once: a few dozen pieces.
	for first: int in placed.size():
		var a: Placed = placed[first]
		if not a.built or not a.body.has_area():
			continue
		for second: int in range(first + 1, placed.size()):
			var b: Placed = placed[second]
			if not b.built or not b.body.has_area():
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
