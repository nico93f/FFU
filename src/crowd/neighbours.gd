class_name Neighbours
extends RefCounted
## Who stands beside whom in a crowd, by their own spots: for a guest's eyes
## (`Gaze`), which go to its friends, the nearest few. One for each crowd,
## kept on the crowd itself (`of`) and made again whenever the crowd's guests
## change; finding a guest's nearest is then a look at a few squares of the
## floor, not at everybody.
##
## A guest's friends are the guests nearest its spot that stand where it
## does. One in a ring of friends in the hall (package B's, the crowd's
## `plan.friends`: a pair in the dance floor's back rows, a ring of two to
## four elsewhere) has the others of its ring; one in a group in the lobby
## the others of its group (the same `Alien.stage`, the middle of the
## group); anybody else the hall's guests round it. Those it can see without
## turning round count as nearer.

const CELL: float = 2.0
## Someone behind it (further round than this, radians, from where it faces)
## counts as this many times as far.
const BEHIND: float = 1.4
const BEHIND_COUNTS: float = 2.5
const META: StringName = &"neighbours"

## Who was filed under each square, by their spots; and what the crowd's
## guests were when it was made.
var _cells: Dictionary[Vector2i, Array] = {}
var _made_for: Array[int] = []
## The middle of each guest's ring of friends in the hall, by its instance
## id: only those who stand in one.
var _rings: Dictionary[int, Vector3] = {}


## The one for this crowd, made again if the crowd's guests have changed.
static func of(crowd: Crowd) -> Neighbours:
	var book: Neighbours = crowd.get_meta(META) as Neighbours if crowd.has_meta(META) else null
	if book == null:
		book = Neighbours.new()
		crowd.set_meta(META, book)
	book._keep_up(crowd)
	return book


## The middle of the ring of friends `alien` dances in, in the hall, or
## `Vector3.INF` if it dances in none.
func ring_of(alien: Alien) -> Vector3:
	return _rings.get(alien.get_instance_id(), Vector3.INF)


## The `most` guests nearest `alien`'s spot, within `within` metres, that
## stand where it does (in its ring, if it is in one): nearest first.
func nearest(alien: Alien, most: int, within: float) -> Array:
	var ring: Vector3 = ring_of(alien)
	var found: Array = []
	var gaps: Array[float] = []
	var reach: int = ceili(within / CELL)
	var middle: Vector2i = _square(alien.home)
	for column: int in range(middle.x - reach, middle.x + reach + 1):
		for row: int in range(middle.y - reach, middle.y + reach + 1):
			for other: Variant in _cells.get(Vector2i(column, row), []):
				if not is_instance_valid(other) or other == alien:
					continue
				var guest: Alien = other
				if guest.stage != alien.stage:
					continue
				if ring.is_finite() and ring_of(guest) != ring:
					continue
				var to: Vector3 = guest.home - alien.home
				var gap: float = Vector2(to.x, to.z).length()
				if gap > within or gap < 0.01:
					continue
				var turned: float = absf(angle_difference(alien.home_yaw, atan2(-to.x, -to.z)))
				if turned > BEHIND:
					gap *= BEHIND_COUNTS
				var at: int = gaps.bsearch(gap)
				if at >= most:
					continue
				gaps.insert(at, gap)
				found.insert(at, guest)
				if found.size() > most:
					gaps.resize(most)
					found.resize(most)
	return found


func _keep_up(crowd: Crowd) -> void:
	var aliens: Array[Alien] = crowd.aliens
	var now: Array[int] = [aliens.size()]
	if not aliens.is_empty():
		now.append_array([aliens[0].get_instance_id(), aliens[-1].get_instance_id()])
	if now == _made_for:
		return
	_made_for = now
	_cells.clear()
	_rings.clear()
	# The crowd's first guests stand on the plan's spots, in its order; any
	# asked in later have no ring.
	var rings: Array[Vector3] = crowd.plan.friends
	for index: int in aliens.size():
		var alien: Alien = aliens[index]
		var square: Vector2i = _square(alien.home)
		if not _cells.has(square):
			_cells[square] = []
		_cells[square].append(alien)
		if index < rings.size() and rings[index].is_finite():
			_rings[alien.get_instance_id()] = rings[index]


static func _square(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))
