class_name GodToys
extends Node
## Toys of the god mode panel that were cheap once there was a panel
## (iteration 12, package A). Each is an entry of its own and is switched
## back cleanly:
##
## - "Make the one in front a star": the guest in front of the player is the
##   star of the star spot nearest them (`StarSpots.put`), as if thrown there.
## - "Everybody dances": as they come, or all plain, all good or all great
##   dancers: the bag of skills a random dance is drawn from
##   (`DanceRanges.skills`, through `Tunables`), and the crowd made again
##   from its seed.
## - "The old stare": every guest near the player looks at them and goes on
##   looking, as the guests did before iteration 9 taught them glances. A few
##   of `Gaze`'s numbers, set through `Tunables` and put back as they were.
## - "The world's speed": `Engine.time_scale`, a tenth to three times. The
##   song stays as it is (the audio is not the engine's time), so the bodies
##   keep its beat on springs that are slow or quick.
## - "What a frame costs": a line over the frame rate (`BenchLine`).
##
## Taken out of the tree it puts the world's speed back; the numbers it set
## are `GodTuning`'s to put back.

## The tricks that keep the frame short (iteration 9, package F), each to be
## switched off and on again.
enum Trick { CULL, ROUGH, FEWER_NEAR, SCREENS }

const TRICK_IDS: Array[StringName] = [&"cost.cull", &"cost.rough", &"cost.near", &"cost.screens"]
const TRICKS: PackedStringArray = [
	"Far guests drawn only in the picture",
	"Far guests drawn rough far off",
	"Fewer guests near in the dark",
	"Unplayed screens drawn by turns",
]
const TRICK_ABOUTS: PackedStringArray = [
	"The card leaves out every far guest that is out of the picture. Off: all of them, always.",
	"Beyond a distance the card draws far guests with rougher parts. Off: all in full.",
	"In the dark fewer guests dance as themselves (32, not 48). Off: 48 whatever the light.",
	"A stage screen nobody plays is drawn a frame in three. Off: every frame.",
]
const DANCERS: PackedStringArray = ["AS THEY COME", "ALL PLAIN", "ALL GOOD", "ALL GREAT"]
## The skill everybody has for each of those after the first.
const SKILLS: Array[int] = [DanceStyle.Skill.PLAIN, DanceStyle.Skill.GOOD, DanceStyle.Skill.GREAT]
## `Gaze`'s numbers while everybody stares: a glance comes at once, whoever
## and wherever the player is, lasts minutes, and the next comes at once.
const STARE: Dictionary = {
	"GLANCE_RATE": 400.0,
	"GLANCE_BEHIND": 1.0,
	"GLANCE_FAR": 1.0,
	"GLANCE_STILL": 1.0,
	"GLANCE_FOR": Vector2(90.0, 180.0),
	"GLANCE_AGAIN": Vector2(0.0, 0.0),
	"GLANCE_SETTLE": 0.0,
}
const GAZE: String = "Gaze"
const RANGES: String = "DanceRanges"
## The guest "in front" is the nearest within this many metres, ahead of
## the player by this much of the way at least; failing that, the nearest
## within reach whichever way.
const AHEAD: float = 4.5
const AHEAD_PART: float = 0.3
const SPEEDS: Vector2 = Vector2(0.1, 3.0)

var game: Node
var tuning: GodTuning
var bench: BenchLine = null

var _dancers: int = 0
var _staring: bool = false
## What the numbers of `STARE` were before.
var _stare_was: Dictionary = {}


func _init(of: Node, numbers: GodTuning) -> void:
	game = of
	tuning = numbers
	add_to_group(GodBook.GROUP)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func god_entries(book: GodBook) -> void:
	book.page("GUESTS")
	book.section("Tricks")
	(
		book
		. button(&"guests.star", "Make the one in front a star", make_star)
		. called("STAR")
		. when(_star_why)
		. said("The guest in front of you is the star of the star spot nearest you.")
	)
	(
		book
		. choice(&"guests.dancers", "Everybody dances", DANCERS, dancers, set_dancers)
		. back_to(0)
		. after(tuning.settle)
		. said("How good a dancer everybody is. The crowd is made again: the same guests.")
	)
	book.switch(&"guests.stare", "The old stare", staring, stare).back_to(false).said(
		"Everybody near you stares at you, and goes on staring. (A joke.)"
	)
	book.page("WORLD")
	book.section("Time")
	(
		book
		. slider(&"world.speed", "The world's speed", SPEEDS.x, SPEEDS.y, speed, set_speed)
		. stepped(0.05)
		. back_to(1.0)
		. shown(_speed_says)
		. said("Slow motion and fast forward for everything but the song, which stays as it is.")
	)
	book.section("What it costs")
	book.switch(&"bench", "What a frame costs", benching, set_benching).back_to(false).said(
		"A line over the frame rate: the frame, the crowd, who is near and far, draws."
	)
	for trick: int in TRICKS.size():
		(
			book
			. switch(TRICK_IDS[trick], TRICKS[trick], is_saving.bind(trick), save.bind(trick))
			. back_to(true)
			. said(TRICK_ABOUTS[trick])
		)


# --- the toys ---


## The guest in front of the player becomes the star of the nearest star
## spot. The guest, or null if there is nobody or no spot.
func make_star() -> Alien:
	var crowd: Crowd = _crowd()
	var chosen: Alien = in_front()
	if crowd == null or chosen == null or crowd.stars.spots.is_empty():
		return null
	var player: Player = game.get("player")
	var who: Vector3 = crowd.to_local(player.global_position)
	var nearest: int = 0
	for index: int in crowd.stars.spots.size():
		if crowd.stars.spots[index].across(who) < crowd.stars.spots[nearest].across(who):
			nearest = index
	crowd.stars.put(chosen, nearest)
	return chosen


## The guest in front of the player (see `AHEAD`), or null.
func in_front() -> Alien:
	var crowd: Crowd = _crowd()
	var player: Player = game.get("player")
	if crowd == null or player == null:
		return null
	var who: Vector3 = crowd.to_local(player.global_position)
	var facing: Vector3 = crowd.global_basis.inverse() * -player.body.global_transform.basis.z
	var ahead: Alien = null
	var any: Alien = null
	var ahead_gap: float = AHEAD
	var any_gap: float = AHEAD
	for alien: Alien in crowd.aliens:
		var to: Vector3 = alien.position - who
		to.y = 0.0
		var gap: float = to.length()
		if gap >= AHEAD or alien.mode == Alien.Mode.HELD:
			continue
		if gap < any_gap:
			any_gap = gap
			any = alien
		if gap < ahead_gap and to.dot(facing) > gap * AHEAD_PART:
			ahead_gap = gap
			ahead = alien
	return ahead if ahead != null else any


func dancers() -> int:
	return _dancers


## Everybody as they come (0), or all of one skill: the crowd is made again
## by `tuning.settle` (the panel calls it once the choice has stopped moving).
func set_dancers(which: int) -> void:
	_dancers = clampi(which, 0, SKILLS.size())
	if _dancers == 0:
		var group: Tunables.Group = Tunables.group_called(RANGES)
		tuning.set_number(RANGES, "skills", group.defaults[&"skills"])
	else:
		tuning.set_number(RANGES, "skills", [SKILLS[_dancers - 1]])


func staring() -> bool:
	return _staring


func stare(on: bool) -> void:
	if on == _staring:
		return
	_staring = on
	if on:
		for called: String in STARE:
			_stare_was[called] = Tunables.value(GAZE, called)
			tuning.set_number(GAZE, called, STARE[called])
		return
	for called: String in _stare_was:
		tuning.set_number(GAZE, called, _stare_was[called])
	_stare_was.clear()
	# Whoever is staring looks away now, not in two minutes.
	var crowd: Crowd = _crowd()
	if crowd != null:
		for alien: Alien in crowd.split.running:
			alien.gaze.lost()


func speed() -> float:
	return Engine.time_scale


func set_speed(to: float) -> void:
	Engine.time_scale = clampf(to, SPEEDS.x, SPEEDS.y)


## Whether one of the tricks that keep the frame short (`Trick`) is on.
func is_saving(trick: int) -> bool:
	var crowd: Crowd = _crowd()
	var rest: StageRest = game.get("stage_rest")
	match trick:
		Trick.CULL:
			return crowd != null and crowd.far.culls
		Trick.ROUGH:
			return crowd != null and crowd.far.roughens
		Trick.FEWER_NEAR:
			return crowd != null and crowd.split.near_dark < 0
		Trick.SCREENS:
			return rest != null and rest.screens_by_turns
	return false


## Switch one of them off, to see what it saves and what it shows, and on
## again (`on` first, so that it can be bound to a trick).
func save(on: bool, trick: int) -> void:
	var crowd: Crowd = _crowd()
	var rest: StageRest = game.get("stage_rest")
	match trick:
		Trick.CULL:
			if crowd != null:
				crowd.far.culls = on
		Trick.ROUGH:
			if crowd != null:
				crowd.far.roughens = on
		Trick.FEWER_NEAR:
			if crowd != null:
				crowd.split.near_dark = -1 if on else crowd.split.near_most
		Trick.SCREENS:
			if rest != null:
				rest.screens_by_turns = on


func benching() -> bool:
	return bench != null and bench.visible


func set_benching(on: bool) -> void:
	if bench == null and on:
		bench = BenchLine.new(game)
		var hud: Hud = game.get("hud")
		if hud != null:
			hud.add_child(bench)
		else:
			add_child(bench)
	if bench != null:
		bench.visible = on
		bench.set_process(on)


func _crowd() -> Crowd:
	var room: PartyRoom = game.get("room")
	return room.crowd if room != null else null


func _star_why() -> String:
	var crowd: Crowd = _crowd()
	if crowd == null or crowd.stars.spots.is_empty():
		return "this place has no star spots"
	return "" if in_front() != null else "nobody is near enough: walk up to a guest"


func _speed_says(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)
