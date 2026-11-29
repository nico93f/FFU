class_name NearAndFar
extends RefCounted
## Which of a crowd's aliens dance as themselves and which are danced by the
## graphics card, so that a crowd of a thousand costs not much more than its
## `NEAR_MOST` nearest.
##
## Near: the `NEAR_MOST` aliens nearest the camera (one out of the picture
## counts as `UNSEEN_COUNTS` times as far as it is) and whoever anything is
## happening to (not `Alien.calm`: hit, knocked over, carried, stepping
## aside, walking back, noticing the player). They are built
## (`Creature.built`) and the crowd runs them as it always has (`running`),
## near the camera every frame and further off less often. Everybody else is
## far: no nodes and no script, danced and drawn by the card (`FarCrowd`),
## with the same dance and the same springs.
##
## With no more than `NEAR_MOST` aliens nobody is far, and the crowd is what
## it was.
##
## Coming near costs a build (a third of a millisecond), so no more than
## `BUILDS_A_FRAME` come near in one frame unless something happens to them
## (`near`), and an alien goes far only once it is `HYSTERESIS` times further
## than the line between the two, so that nobody flickers between them.
##
## How many are near follows the hall's dimmer (iteration 9, package F): in
## the dark club detail is not seen, and a near alien costs the processor
## about as much as fifty far ones (its script, its moving parts, a dozen
## draw calls), so fewer are near in the dark (`NEAR_DARK` at the darkest,
## `NEAR_MOST` at the house lights, by `ClubLook.lit()`). Never fewer than
## stand round the player and the camera: the ones the player bumps, who
## glance at them and step aside.

## How many aliens dance as themselves while nothing happens to them, at the
## house lights (in the darkest club: `NEAR_DARK`, below).
const NEAR_MOST: int = 48
## How many far aliens may come near in one frame of their own accord.
const BUILDS_A_FRAME: int = 4
## An alien out of the picture counts as this many times as far as it is.
const UNSEEN_COUNTS: float = 2.5
## A near alien goes far only beyond this many times the line.
const HYSTERESIS: float = 1.2
## How often the line between near and far is drawn again, in seconds.
const LINE_EVERY: float = 0.1
## How many steps of its dance an alien that comes near takes at once.
const WARM_STEPS: int = 6

# gdlint: disable=class-variable-name
## How many dance as themselves while nothing happens to them in the darkest
## club (tunable: `Tunables`).
static var NEAR_DARK: int = 32
# gdlint: enable=class-variable-name

## How many dance as themselves while nothing happens to them, at the house
## lights and in the darkest club: `NEAR_MOST` and `NEAR_DARK` (as it is
## now: below 0 here) unless somebody says otherwise (`--arg rave-near=N` in
## `dev/rave.tscn` sets both: 0 puts everybody on the card, a thousand
## nobody). How many now is `wanted()`.
var near_most: int = NEAR_MOST
var near_dark: int = -1
## The aliens that are built: the crowd runs these, and no others.
var running: Array[Alien] = []
## The aliens near enough to the player to be told about them (built ones
## only: a far alien does not notice anybody).
var aware: Array[Alien] = []
## Every alien by how far it counts as being, as `rank` last heard.
var far: FarCrowd = null
## No tricks: everybody near (`Crowd.plain`).
var plain: bool = false

var _aliens: Array[Alien] = []
## How far each counts as being, and what the card needs of each, by its
## instance id (an alien may be freed while it is still remembered here).
var _score: Dictionary[int, float] = {}
var _line: float = INF
var _line_in: float = 0.0
var _built_this_frame: int = 0
var _cursor: int = 0
var _read: Dictionary[int, FarAlien] = {}
## How far from the player the `Crowd.BODIES` nearest guests stand, as the
## last look round the whole crowd found, and what this one has found so
## far: those are the ones the player bumps into, and they are near
## whatever the camera sees.
var _arm: float = 0.0
var _reaches: PackedFloat32Array = PackedFloat32Array()


func _init(cards: FarCrowd) -> void:
	far = cards


## Which of a crowd's spots start near: the `near_most` nearest to `from`
## (all of them, with no more spots than that). The crowd asks before it
## makes its aliens, and puts each that starts far away as soon as it is
## made (`put_away`): a crowd of a thousand never has a thousand built at
## once (their parts would not fit the shader buffer, `project.godot`).
func start_near(spots: Array[Vector3], from: Vector3) -> Array[bool]:
	var near: Array[bool] = []
	near.resize(spots.size())
	near.fill(true)
	_score.clear()
	if plain or spots.size() <= near_most:
		return near
	if not from.is_finite():
		from = Vector3.ZERO
	var scores: PackedFloat32Array = PackedFloat32Array()
	for spot: Vector3 in spots:
		scores.append(spot.distance_to(from))
	var sorted: PackedFloat32Array = scores.duplicate()
	sorted.sort()
	var most: int = mini(wanted(), sorted.size())
	var line: float = sorted[most - 1] if most > 0 else -INF
	for index: int in spots.size():
		near[index] = scores[index] <= line
	return near


## An alien just made that starts far: what the card needs is read off it,
## and it is taken apart.
func put_away(alien: Alien) -> void:
	var far_alien: FarAlien = FarAlien.read(alien)
	_read[alien.get_instance_id()] = far_alien
	if far_alien.fits:
		alien.built = false
		alien.fine = false


## Start again with these aliens, some built and some put away: the card is
## given a place for each and draws the ones put away.
func reset(aliens: Array[Alien]) -> void:
	_aliens = aliens
	aware.clear()
	_cursor = 0
	var kept: Dictionary[int, FarAlien] = {}
	for alien: Alien in aliens:
		var id: int = alien.get_instance_id()
		if _read.has(id):
			kept[id] = _read[id]
	_read = kept
	_line = INF
	_line_in = 0.0
	reset_keeping()


## An alien leaves the crowd for good (before it is freed).
func forget(alien: Alien) -> void:
	running.erase(alien)
	aware.erase(alien)
	_cursor = 0
	_score.erase(alien.get_instance_id())
	_read.erase(alien.get_instance_id())
	far.forget(alien)


## A new alien has come or one has gone (the crowd's list of aliens has
## changed): the card's places are laid out again, and who is far stays far.
func reset_keeping() -> void:
	var was_far: Array[Alien] = []
	for alien: Alien in _aliens:
		if is_instance_valid(alien) and not alien.built:
			was_far.append(alien)
	far.layout(_aliens, _far_alien)
	for alien: Alien in was_far:
		far.draw(alien, true)
	running.clear()
	for alien: Alien in _aliens:
		if alien.built:
			running.append(alien)


## Look again at a few of a crowd's aliens (more, the more there are): how
## far from the camera, in the picture or not, near the player (`who`, in the
## crowd's space) or not. That decides how often each is run (the crowd's
## `NEAR`, `MIDDLE` and the intervals), whether it is told about the player
## (`aware`), and whether it is near or far (`rank`).
func look_at_some(crowd: Crowd, camera: Camera3D, who: Vector3) -> void:
	var count: int = _aliens.size()
	if count == 0:
		return
	var eye: Vector3 = Vector3.ZERO
	var ahead: Vector3 = Vector3.FORWARD
	var cone: float = -1.0
	if camera != null:
		var view: Transform3D = crowd.global_transform.affine_inverse() * camera.global_transform
		eye = view.origin
		ahead = -view.basis.z
		var size: Vector2 = crowd.get_viewport().get_visible_rect().size
		var corner: float = sqrt(1.0 + pow(size.x / maxf(size.y, 1.0), 2.0))
		var half: float = atan(tan(deg_to_rad(camera.fov) * 0.5) * corner)
		cone = cos(minf(half + Crowd.VIEW_MARGIN, PI))
	var player: bool = crowd.player != null
	for step: int in mini(count, maxi(Crowd.RANKED_A_FRAME, count / 8)):
		_cursor = (_cursor + 1) % count
		var alien: Alien = _aliens[_cursor]
		var to: Vector3 = alien.position - eye
		to.y += alien.tall * 0.5
		var away: float = to.length()
		var seen: bool = camera == null or away <= Crowd.ALWAYS or to.dot(ahead) >= away * cone
		var every: float = 0.0
		if not plain and camera != null and away > Crowd.ALWAYS:
			if not seen:
				every = Crowd.UNSEEN_EVERY
			elif away > Crowd.MIDDLE:
				every = Crowd.FAR_EVERY
			elif away > Crowd.NEAR:
				every = Crowd.MIDDLE_EVERY
		# Near or far: by how far it is from the camera or the player, and
		# further out of the picture; but the few nearest the player (the ones
		# they bump into) count as far as they stand, in the picture or not.
		var reach: float = alien.position.distance_to(who) if player else away
		var close: float = minf(away, reach)
		var score: float = close if seen else close * UNSEEN_COUNTS
		if player:
			_reaches.append(reach)
			if reach <= _arm:
				score = minf(score, reach)
			if _cursor == count - 1:
				# Once round the whole crowd: how far the nearest few stand.
				_reaches.sort()
				_arm = _reaches[mini(Crowd.BODIES, _reaches.size()) - 1]
				_reaches.clear()
		rank(alien, score)
		var noticed: bool = (
			player
			and alien.built
			and Vector2(who.x - alien.position.x, who.z - alien.position.z).length() < Crowd.AWARE
		)
		# Whoever the player is next to is never neglected.
		if noticed:
			every = 0.0
		if every != alien.interval:
			alien.interval = every
			alien.fine = every == 0.0
		if noticed != alien.aware:
			alien.aware = noticed
			if noticed:
				aware.append(alien)
			else:
				aware.erase(alien)
				alien.forget()
				alien.fade_to(1.0)


## How far this alien counts as being: near the camera and in the picture
## is near. It goes near or far by it, if it is calm.
func rank(alien: Alien, score: float) -> void:
	_score[alien.get_instance_id()] = score
	if plain or _aliens.size() <= near_most:
		if not alien.built:
			_come_near(alien, false)
		return
	if _line == INF:
		# Not everybody has been looked at yet: nobody moves.
		return
	if alien.built:
		if score > _line * HYSTERESIS and alien.calm and alien.body == null:
			_go_far(alien)
	elif score <= _line and not alien.floating:
		# (One that floats far off stays far until it is down: the card has
		# it somewhere in the air that its own nodes do not know.)
		_come_near(alien, false)


## Something is happening to this alien: it dances as itself, now.
func near(alien: Alien) -> void:
	if not alien.built:
		_come_near(alien, true)


## Once a frame, before anybody is ranked.
func tick(delta: float) -> void:
	_built_this_frame = 0
	_line_in -= delta
	if _line_in > 0.0:
		return
	_line_in = LINE_EVERY
	if plain or _aliens.size() <= near_most:
		_line = INF
		return
	var scores: PackedFloat32Array = PackedFloat32Array(_score.values())
	if scores.size() < _aliens.size():
		return
	scores.sort()
	var most: int = mini(wanted(), scores.size())
	_line = scores[most - 1] if most > 0 else -INF


## How many may dance as themselves now, while nothing happens to them: as
## many as the light lets anybody see (`ClubLook.lit()`, 0 in the darkest
## club, 1 at the house lights). A crowd no bigger than `near_most` is all
## near whatever the light.
func wanted() -> int:
	var dark: int = near_dark if near_dark >= 0 else NEAR_DARK
	return clampi(roundi(lerpf(dark, near_most, ClubLook.lit())), 0, near_most)


## How many are near and far right now, for measuring.
func counts() -> Dictionary:
	return {"full": running.size(), "far": _aliens.size() - running.size(), "drawn": far.drawn}


func _go_far(alien: Alien) -> void:
	if not far.has(alien):
		return
	alien.built = false
	alien.fine = false
	running.erase(alien)
	# The card draws it on its own spot, so it is put there: it may go far a
	# step short of it (calm counts a shuffle's reach as on it), and then
	# nothing would ever move it the rest of the way, and it would never be
	# at home (`Alien.at_home`) to whoever asks.
	alien.place(alien.home, alien.home_yaw)
	far.draw(alien, true)


func _come_near(alien: Alien, now: bool) -> void:
	if not now and _built_this_frame >= BUILDS_A_FRAME:
		return
	_built_this_frame += 1
	far.draw(alien, false)
	alien.built = true
	# Built standing at rest, while the card had it dancing: a moment of
	# its dance first, so that it does not come in from a standstill.
	for step: int in WARM_STEPS:
		alien.advance(Creature.MAX_DELTA)
	running.append(alien)


func _far_alien(alien: Alien) -> FarAlien:
	var id: int = alien.get_instance_id()
	if not _read.has(id):
		if not alien.built:
			return null
		_read[id] = FarAlien.read(alien)
	return _read[id]
