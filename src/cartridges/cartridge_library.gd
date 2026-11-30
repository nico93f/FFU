class_name CartridgeLibrary
extends Node3D
## The library of cartridges in the studio: a bay (`CartridgeShelf`) for
## each genre and one for the player's own, side by side along the studio's
## two side walls, each with its name in big letters on top.
##
## Organised by genre first and kind second: a genre is a bay (the slow ones
## on the wall at -X, lo-fi nearest the window, then boom bap, dub and
## synthwave; the fast ones on the wall at +X, house, techno and drum and
## bass, after the player's own nearest the window), and in a bay the kinds
## stand in order from the bottom board up, the drums first and the leads
## last, each kind its colour. So a lo-fi bass is "the lo-fi bay, the blue
## run"; a lead from anywhere is "the violet at the top of every bay". A bay
## is small enough to look through in one view (`ShelfFocus`), every name
## readable.
##
## Each bay is as long as its cartridges need (`CartridgeShelf.length_for`);
## the player's own bay takes what is left of its run.
##
## Since iteration 18's package B the bays stand in the runs the studio's
## file has (`library` pieces, `LibraryPiece`): each run its genres in the
## order written, left to right as the player faces them, packed against
## its right end (today's studio: synthwave, dub, boom bap and lo-fi along
## the -X wall, lo-fi by the window; the player's own, house, techno and drum
## and bass along the +X wall). A studio with no run has no bays.
##
## Since package F2 the runs decide which cartridges a studio has: a genre
## no run names is on no shelf there (a bedroom with a lo-fi bay holds the
## lo-fi ones and the player's own), unless a run says `rest`, which takes
## every genre no run names. The player's own are always all in YOURS,
## whatever their genre; a studio with no YOURS has them on no shelf (they
## stay saved, and are on the next studio's). Which genres have no bay is
## said by the editor and `tools/level.sh check` (`StudioFacts.shelves`).
##
## Everything here is in the studio's own space (`stand_at` puts it where
## the level has the studio).

## The player's own bay, and every genre no run names.
const YOURS: String = LibraryPiece.YOURS
const REST: String = LibraryPiece.REST
## Between two bays.
const BETWEEN: float = 0.06
## The least the player's own bay is long.
const OWN_LEAST: float = 0.7

## Every bay, and the player's own.
var bays: Array[CartridgeShelf] = []
var own_bay: CartridgeShelf = null
## What did not fit, in words (the game says it as it starts).
var problems: PackedStringArray = PackedStringArray()
## The genres no run names, with no `rest` to take them: on no shelf here.
var unshelved: PackedStringArray = PackedStringArray()


## A library for the found cartridges (`found`, read once as the game
## starts), in the studio's runs of bays (`runs`: the `library` pieces of
## its file, `StudioFacts`); a genre with none has no bay, and one no run
## names goes on the run that says `rest`, or on none.
func _init(found: Array[Cartridge], runs: Array[StudioFacts.Placed] = []) -> void:
	name = "Library"
	var by_genre: Dictionary[String, Array] = {}
	for cartridge: Cartridge in found:
		if not by_genre.has(cartridge.genre):
			by_genre[cartridge.genre] = []
		by_genre[cartridge.genre].append(cartridge)
	if runs.is_empty():
		return
	var lists: Array[PackedStringArray] = []
	var named: Dictionary[String, bool] = {}
	for run: StudioFacts.Placed in runs:
		var genres: PackedStringArray = LibraryPiece.list_of(str(run.fields.get("genres", "")))
		lists.append(genres)
		for genre: String in genres:
			named[genre] = true
	var into: int = -1
	for index: int in lists.size():
		if lists[index].has(REST):
			into = index
	for genre: String in by_genre:
		if named.has(genre):
			continue
		if into < 0:
			unshelved.append(genre)
			continue
		# Left of the rest: laid after them.
		lists[into].insert(lists[into].find(REST), genre)
	for index: int in runs.size():
		_line_run(runs[index], lists[index], by_genre, named)


## Put the whole library where a level has the studio (`frame`: the studio's
## own space in the world, `Studio.transform`). Before it is stocked.
func stand_at(frame: Transform3D) -> void:
	transform = frame
	for bay: CartridgeShelf in bays:
		bay.placed = frame


## Where every cartridge belongs: the found ones in their genre's bay, the
## player's own in theirs.
func homes(found: Array[Cartridge], own: Array[Cartridge]) -> Dictionary[Cartridge, Transform3D]:
	var placed: Dictionary[Cartridge, Transform3D] = {}
	for bay: CartridgeShelf in bays:
		if bay.own:
			placed.merge(bay.homes(own))
			continue
		var mine: Array[Cartridge] = []
		for cartridge: Cartridge in found:
			if cartridge.genre == bay.genre:
				mine.append(cartridge)
		placed.merge(bay.homes(mine))
	return placed


## The bay a point of the room is in or on, or null.
func bay_holding(point: Vector3) -> CartridgeShelf:
	for bay: CartridgeShelf in bays:
		if bay.holds(point):
			return bay
	return null


## The bay whose front is nearest a point of the room.
func nearest_bay(point: Vector3) -> CartridgeShelf:
	var best: CartridgeShelf = null
	var nearest: float = INF
	for bay: CartridgeShelf in bays:
		var away: float = bay.distance_to(point)
		if away < nearest:
			nearest = away
			best = bay
	return best


## Which board of which bay a point is on: the board (0 the bottom one), or
## -1 if it is on none.
func board_of(point: Vector3) -> int:
	var bay: CartridgeShelf = bay_holding(point)
	return bay.board_of(point) if bay != null else -1


## The bay for a genre, or null.
func bay_for(genre: String) -> CartridgeShelf:
	for bay: CartridgeShelf in bays:
		if bay.genre == genre and not bay.own:
			return bay
	return null


## A run's bays, laid from its right end leftwards (the genres written last
## first), a gap between neighbours, the player's own taking what the others
## leave of its length. Only the bays that fit its length stand (iteration
## 18, package D: a run in a small room ended past its wall, in the party):
## the player's own first (at its least), then the genres it names in their
## order, then those it took in for no run naming them (`named`); one with
## no room is on no shelf here, and said so.
func _line_run(
	run: StudioFacts.Placed,
	genres: PackedStringArray,
	by_genre: Dictionary[String, Array],
	named: Dictionary[String, bool]
) -> void:
	var long_run: float = float(run.fields.get("length", 0.0))
	var with_own: bool = genres.has(YOURS)
	var room: float = long_run + BETWEEN - (OWN_LEAST + BETWEEN if with_own else 0.0) + 0.01
	var needs: Dictionary[String, float] = {}
	var used: float = -BETWEEN
	var left_out: PackedStringArray = PackedStringArray()
	for asked_for: bool in [true, false]:
		for genre: String in genres:
			if genre == YOURS or not by_genre.has(genre) or named.has(genre) != asked_for:
				continue
			var need: float = CartridgeShelf.length_for(_of(genre, by_genre))
			if need + BETWEEN > room:
				left_out.append(genre)
				continue
			needs[genre] = need
			room -= need + BETWEEN
			used += need + BETWEEN
	if with_own:
		needs[YOURS] = maxf(OWN_LEAST, long_run - used - BETWEEN)
	if not left_out.is_empty():
		problems.append(
			(
				(
					"%s: no room on its %.2f m for %s: those cartridges are on no shelf here"
					% [run.name, long_run, ", ".join(left_out)]
				)
				+ " (a longer run, or another, would hold them)"
			)
		)
	# A bay faces its own +X, the run its +Z: a quarter turn the other way.
	var turned: Basis = Level.turned(Level.turn_of(run.frame.basis) - 90.0)
	var x: float = long_run / 2.0
	for index: int in range(genres.size() - 1, -1, -1):
		var genre: String = genres[index]
		if not needs.has(genre):
			continue
		var long: float = needs[genre]
		var mine: bool = genre == YOURS
		var called: String = (
			"YOURS" if mine else CartridgeShelf.GENRE_NAMES.get(genre, genre.to_upper())
		)
		var bay: CartridgeShelf = CartridgeShelf.new(called, "" if mine else genre, long, mine)
		bay.transform = Transform3D(turned, run.frame * Vector3(x - long / 2.0, 0.0, 0.0))
		if not mine:
			bay.label_kinds(_of(genre, by_genre))
		else:
			own_bay = bay
		bays.append(bay)
		add_child(bay)
		x -= long + BETWEEN


static func _of(genre: String, by_genre: Dictionary[String, Array]) -> Array[Cartridge]:
	var cartridges: Array[Cartridge] = []
	cartridges.assign(by_genre.get(genre, []))
	return cartridges
