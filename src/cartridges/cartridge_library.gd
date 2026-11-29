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
## the player's own bay takes what is left of its wall.
##
## Everything here is in the studio's own space (`stand_at` puts it where
## the level has the studio).

## The order of the bays, and which wall each goes on: the wall at -X faces
## +X, the one at +X faces -X. `YOURS` is the player's own.
const YOURS: String = "yours"
const WALLS: Array[Array] = [
	["lofi", "boom-bap", "dub", "synthwave"],
	[YOURS, "house", "techno", "drum-and-bass"],
]
## Along each wall (z): from far enough from the wall between the rooms
## that nothing on a board is in reach of a player on the party's side of
## it, to where the back row's instruments would be nearer than the last
## bay's middle.
const FROM_Z: float = 14.5
const TO_Z: float = 21.25
## Between two bays.
const BETWEEN: float = 0.06
## The least the player's own bay is long.
const OWN_LEAST: float = 0.7

## Every bay, and the player's own.
var bays: Array[CartridgeShelf] = []
var own_bay: CartridgeShelf = null


## A library for the found cartridges (`found`, read once as the game
## starts); a genre with none has no bay, and one the walls do not name
## goes on the wall that has room.
func _init(found: Array[Cartridge]) -> void:
	name = "Library"
	var by_genre: Dictionary[String, Array] = {}
	for cartridge: Cartridge in found:
		if not by_genre.has(cartridge.genre):
			by_genre[cartridge.genre] = []
		by_genre[cartridge.genre].append(cartridge)
	var walls: Array[Array] = []
	for wall: Array in WALLS:
		walls.append(wall.duplicate())
	for genre: String in by_genre:
		if not walls[0].has(genre) and not walls[1].has(genre):
			walls[0 if _used(walls[0], by_genre) <= _used(walls[1], by_genre) else 1].append(genre)
	for side: int in walls.size():
		_line_wall(side, walls[side], by_genre)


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


func _line_wall(side: int, genres: Array, by_genre: Dictionary[String, Array]) -> void:
	var needs: Dictionary[String, float] = {}
	var used: float = 0.0
	for genre: String in genres:
		if genre == YOURS:
			continue
		if not by_genre.has(genre):
			continue
		var cartridges: Array[Cartridge] = []
		cartridges.assign(by_genre[genre])
		needs[genre] = CartridgeShelf.length_for(cartridges)
		used += needs[genre] + BETWEEN
	var room: float = TO_Z - FROM_Z
	if genres.has(YOURS):
		needs[YOURS] = maxf(OWN_LEAST, room - used - BETWEEN)
	var z: float = FROM_Z
	for genre: String in genres:
		if not needs.has(genre):
			continue
		var long: float = needs[genre]
		var mine: bool = genre == YOURS
		var called: String = (
			"YOURS" if mine else CartridgeShelf.GENRE_NAMES.get(genre, genre.to_upper())
		)
		var bay: CartridgeShelf = CartridgeShelf.new(called, "" if mine else genre, long, mine)
		# The wall at -X: the bay's front faces +X, and left as the player
		# faces it is towards +Z (the back); at +X it is turned round.
		var middle: float = z + long / 2.0
		if side == 0:
			bay.position = Vector3(-Studio.HALF_WIDTH, 0.0, middle)
		else:
			bay.position = Vector3(Studio.HALF_WIDTH, 0.0, middle)
			bay.rotation.y = PI
		if not mine:
			var cartridges: Array[Cartridge] = []
			cartridges.assign(by_genre[genre])
			bay.label_kinds(cartridges)
		else:
			own_bay = bay
		bays.append(bay)
		add_child(bay)
		z += long + BETWEEN


func _used(wall: Array, by_genre: Dictionary[String, Array]) -> float:
	var used: float = 0.0
	for genre: String in wall:
		if by_genre.has(genre):
			var cartridges: Array[Cartridge] = []
			cartridges.assign(by_genre[genre])
			used += CartridgeShelf.length_for(cartridges)
	return used
