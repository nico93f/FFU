class_name Sandbox
extends Node3D
## The playground: the things lying about the room when the game starts, and
## a few keys for playing with the room while on foot.
##
## - `Controls.NEW_THING` (T): another random thing drops in front of the
##   player. They come from a `ThingPool`, which never has more than `CAP` in
##   the room: the oldest goes when one too many arrives.
## - `Controls.GRAVITY_NEXT` (G): the world's gravity goes from normal to low
##   to nearly none and back (`Gravity`).
## - `Controls.LIFT_OFF` (L): the low-gravity moment (`Liftoff`): everybody
##   and everything floats for `MOMENT_BARS` bars of the song; again, and
##   they come down now.
## - `Controls.NEXT_SONG` (N): the next song of the one list of songs
##   (`songs`, a `SongList`: the shipped songs, the song factory's, the
##   player's own), round and round, into the party (`play_song`). The key
##   left of 1 opens the same list to pick one (`SongPicker`, `Main`).
## - `Controls.NEW_ALIEN` (Y): another random guest drops in in front of
##   the player, finds itself a free spot on the dance floor, walks there and
##   dances (`Crowd.invite`). No more than `GUESTS_MOST` of them at once.
## - `Controls.NEW_CARTRIDGES` (C): a few random found cartridges drop in
##   front of the player (`Cartridges.drop_finds`): one genre, a drum loop, a
##   bass line, chords and something on top, that play well together.
## - Q and Z, held, are the glitch and the filter: since the laptop they are
##   held by the `Deck` (`main.deck`), with the number keys for the rest of
##   its effects. Their hints are still written here.
## - `Controls.PUT_BACK` (H): everything is back where it started, the
##   guests on their spots and the ones dropped in gone, and gravity is
##   normal.
##
## N loads the next song into the party, and so into the studio, which
## takes the party's song whenever one is loaded (`Studio`), wherever the
## player is. Y drops nobody in where guests are kept out
## (`guests_kept_out`).
##
## None of this is the game. It is here for trying things out.

## The most things in the room at once.
const CAP: int = 60
## Where a new thing appears: this far in front of the player, this high.
const DROP_AHEAD: float = 1.9
const DROP_HEIGHT: float = 2.7
const GRAVITIES: Array[float] = [Gravity.NORMAL, Gravity.LOW, Gravity.NEARLY_NONE]
const GRAVITY_NAMES: Array[String] = ["normal", "low", "nearly none"]
## How many bars of the song the low-gravity moment lasts.
const MOMENT_BARS: float = 8.0
## The most guests that can be dropped in on top of the crowd the room
## started with.
const GUESTS_MOST: int = 40
## Where a new guest drops in from: this far in front of the player, this
## high over them; and how far beside the last one, if that was dropped
## within `GUEST_LANDS` physics frames (about the fall and the landing).
const GUEST_AHEAD: float = 1.9
const GUEST_HEIGHT: float = 1.6
const GUEST_APART: float = 1.1
const GUEST_LANDS: int = 60
## A thing is not laid out nearer a guest than this (between their edges),
## and is moved no further than this to find a free place.
const GUEST_ROOM: float = 0.12
const MOVED_FURTHEST: float = 3.0
## What lies about when the game starts: a kind, where it stands (on the
## floor, on the stand, or on another thing), and how it is turned (radians
## about y). Clear of the studio's door and of the ways to the gear on the
## stand.
const START: Array[Array] = [
	# Round where the player comes in, at the studio's door.
	[&"chair", Vector3(-2.2, 0.0, 8.6), 0.5],
	[&"disco_ball", Vector3(2.1, 0.0, 8.6), 0.0],
	[&"cone", Vector3(-2.7, 0.0, 9.6), 0.3],
	[&"pool_ring", Vector3(2.6, 0.0, 11.0), 0.0],
	# A heap in the hall's corner by the studio, left of its window.
	[&"keg", Vector3(-15.8, 0.0, 10.6), 0.0],
	[&"bass_bin", Vector3(-17.4, 0.0, 9.4), 2.6],
	[&"pizza_box", Vector3(-17.4, 0.81, 9.4), 2.9],
	[&"chair", Vector3(-18.2, 0.0, 11.4), -2.2],
	[&"cone", Vector3(-16.4, 0.0, 8.2), 1.0],
	# On the stand: a ball at the front to throw into the crowd, and a chair
	# and a cone in the back corner beyond the bass keyboards, clear of the
	# places and the ways to them.
	[&"beach_ball", Vector3(-4.0, PartyRoom.STAND_HEIGHT, PartyRoom.STAND_FRONT - 0.8), 0.0],
	[&"chair", Vector3(10.0, PartyRoom.STAND_HEIGHT, PartyRoom.HALL_BACK + 1.2), 2.2],
	[&"cone", Vector3(10.1, PartyRoom.STAND_HEIGHT, PartyRoom.HALL_BACK + 2.6), 0.4],
]

var pool: ThingPool
var player: Player
## The guests, if there are any: nothing is laid out where one stands, and
## putting everything back puts them back too. Whoever makes the sandbox
## says.
var crowd: Crowd = null
## The list N goes round.
var songs: SongList = SongList.new()
## What loads a song of the list into the party: a function of its
## `SongList.Entry` that returns whether it could (`Main.play_song`). Not
## valid: N loads it into `Music`.
var play_song: Callable = Callable()
## What says over the game which song was loaded: a function of its title
## (`SongPicker.say`), or not valid.
var say: Callable = Callable()
## Which of `GRAVITIES` the world is at.
var gravity: int = 0
## What is laid out at the start and after putting everything back. Change
## it before the sandbox enters the tree.
var start: Array[Array] = START
## How high the floor is at a point (x and z), if it is not flat: a function
## of the two. Whoever makes the sandbox says, before it enters the tree.
var ground: Callable = Callable()
## Whether guests are kept out of where a point of the world is (the
## studio, the lobby): a function of the point. Not valid: nowhere.
var guests_kept_out: Callable = Callable()
## Whether Q and Z hold nothing where a point of the world is (the studio,
## where the laptop's effects are out of reach, `Deck.out_of_reach`): a
## function of the point, for the hints. Not valid: nowhere.
var effects_kept_out: Callable = Callable()
## The cartridges, if there are any: C drops random finds in, and putting
## everything back puts them back on their shelf. Whoever makes the sandbox
## says.
var cartridges: Cartridges = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Where and on which physics frame the last guest was dropped in, and which
## side of it the next goes.
var _dropped_at: Vector3 = Vector3.INF
var _dropped_on: int = -1000000
var _beside: float = 0.0


func _init(of: Player) -> void:
	player = of
	pool = ThingPool.new()
	pool.cap = CAP
	add_child(pool)
	# A run that is being looked at gets the same things every time.
	if DevCapture.active or DisplayServer.get_name() == "headless":
		_rng.seed = 1
	else:
		_rng.randomize()


func _ready() -> void:
	_lay_out()


func _exit_tree() -> void:
	# Gravity is the world's, and outlives the room.
	Liftoff.reset()
	Gravity.set_level(Gravity.NORMAL, true)


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	if event.is_action_pressed(Controls.NEW_THING):
		new_thing()
	elif event.is_action_pressed(Controls.GRAVITY_NEXT):
		next_gravity()
	elif event.is_action_pressed(Controls.PUT_BACK):
		put_back()
	elif event.is_action_pressed(Controls.LIFT_OFF):
		lift_off()
	elif event.is_action_pressed(Controls.NEXT_SONG):
		next_song()
	elif event.is_action_pressed(Controls.SWITCH_SIDES):
		# The stage's side heard, on the next bar line (again: called off).
		# The party's: not from the studio.
		if not _effects_kept_out():
			Music.switch_side()
	elif event.is_action_pressed(Controls.NEW_ALIEN):
		new_alien()
	elif event.is_action_pressed(Controls.NEW_CARTRIDGES):
		new_cartridges()
	elif event.is_action_pressed(Controls.LIGHTS_DOWN, true):
		ClubLook.step(-1)
	elif event.is_action_pressed(Controls.LIGHTS_UP, true):
		ClubLook.step(1)


## Another thing, of a random kind or of the one named, falling in front of
## the player.
func new_thing(id: StringName = &"") -> Thing:
	if id == &"":
		id = ThingKinds.IDS[_rng.randi_range(0, ThingKinds.IDS.size() - 1)]
	var kind: ThingKind = ThingKinds.named(id)
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * DROP_AHEAD
	at.y += DROP_HEIGHT + _rng.randf_range(0.0, 0.5)
	var turn: Basis = Basis.from_euler(
		Vector3(
			_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.5, 0.5)
		)
	)
	var spin: Vector3 = Vector3(_rng.randf_range(-2.0, 2.0), 0.0, _rng.randf_range(-2.0, 2.0))
	return pool.take(kind, Transform3D(turn, at), Vector3.ZERO, spin)


## Another random guest, dropping in in front of the player: it lands, finds
## itself a free spot on the dance floor and walks there. Null if there is no
## crowd or it has as many dropped-in guests as it may have. Pressed again
## before the last one has landed, the next drops in beside it, not into it:
## two bodies made one inside the other fly apart.
func new_alien() -> Alien:
	if crowd == null or crowd.invited() >= GUESTS_MOST or _guests_kept_out():
		return null
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * GUEST_AHEAD
	at.y += GUEST_HEIGHT
	var since: int = Engine.get_physics_frames() - _dropped_on
	if since < GUEST_LANDS and at.distance_to(_dropped_at) < GUEST_APART:
		_beside = -_beside if _beside != 0.0 else 1.0
		at += facing.x * GUEST_APART * _beside
	_dropped_at = at
	_dropped_on = Engine.get_physics_frames()
	return crowd.invite(crowd.to_local(at))


## A few random found cartridges, falling in front of the player. Empty if
## there are no cartridges.
func new_cartridges() -> Array[CartridgeThing]:
	if cartridges == null:
		var none: Array[CartridgeThing] = []
		return none
	return cartridges.drop_finds()


## Gravity one step on: normal, low, nearly none, normal. Not during the
## low-gravity moment, which has taken it away and will bring it back.
func next_gravity() -> void:
	if Liftoff.active:
		return
	set_gravity((gravity + 1) % GRAVITIES.size())


func set_gravity(which: int) -> void:
	gravity = clampi(which, 0, GRAVITIES.size() - 1)
	Gravity.set_level(GRAVITIES[gravity])


## The low-gravity moment: start it, or end the one that is going. From
## code that is `Liftoff.start(bars)` and `Liftoff.stop()`.
func lift_off() -> void:
	Liftoff.toggle(MOMENT_BARS)


## Load the song after the one loaded from the list last (or after the one
## the party is playing), and after the last the first again, into both
## rooms. The loop plays, from the top of the new song. Returns the file it
## loaded, or "".
func next_song() -> String:
	var entry: SongList.Entry = songs.next_after(Music.song)
	if entry == null:
		return ""
	var loaded: bool = false
	if play_song.is_valid():
		loaded = play_song.call(entry)
	else:
		var song: Song = SongList.song_of(entry)
		if song != null:
			Music.set_playing(true)
			Music.load_song(song)
			songs.current = entry.path
			loaded = true
	if loaded and say.is_valid():
		say.call(entry.title)
	return entry.path if loaded else ""


## Everything back where it started: the things that were here at the start
## in their places, the others gone, the player's hands empty, the guests on
## their spots, gravity normal.
func put_back() -> void:
	Liftoff.reset()
	player.grabber.forget()
	pool.clear()
	if crowd != null:
		crowd.put_back()
	if cartridges != null:
		cartridges.put_back()
	_lay_out()
	set_gravity(0)


## The lines of hints for the sandbox's keys, shown while walking.
func hint() -> String:
	var weight: String = "L  lift off"
	var pull: String = GRAVITY_NAMES[gravity]
	if Liftoff.active:
		weight = "L  come down (%d bars left)" % ceili(Liftoff.bars_left())
		pull = "none"
	var guests: String = "Y  new alien"
	# Q and Z are the laptop's, the party's: not held in the studio.
	var held: String = "hold Q  effect      hold Z  filter      "
	if crowd != null and crowd.invited() >= GUESTS_MOST:
		guests = "Y  no more aliens"
	elif _guests_kept_out():
		guests = "Y  no aliens in here"
	var sides: String = "X  switch sides      "
	if _effects_kept_out():
		held = ""
		sides = ""
	var finds: String = "      C  cartridges" if cartridges != null else ""
	var lights: String = "[ ]  lights: %d%%" % roundi(ClubLook.dimmer * 100.0)
	return (
		(
			"T  new thing      %s%s      G  gravity: %s      %s      %s\n"
			+ "%s%sN  next song      `  pick a song      H  put everything back"
		)
		% [guests, finds, pull, weight, lights, held, sides]
	)


func _effects_kept_out() -> bool:
	return effects_kept_out.is_valid() and effects_kept_out.call(player.global_position)


func _guests_kept_out() -> bool:
	return guests_kept_out.is_valid() and guests_kept_out.call(player.global_position)


func _lay_out() -> void:
	# Where each thing on the floor was to stand, and how far it was moved.
	var moved: Dictionary[Vector3, Vector3] = {}
	for entry: Array in start:
		var kind: ThingKind = ThingKinds.named(entry[0])
		var floor_at: Vector3 = entry[1]
		var turn: float = entry[2]
		var wide: float = maxf(kind.bounds.size.x, kind.bounds.size.z) * 0.5
		if floor_at.y <= _floor(floor_at) + 0.01:
			var cleared: Vector3 = _clear_of_guests(floor_at, wide)
			moved[floor_at] = cleared - floor_at
			floor_at = cleared
		else:
			# Something that starts on top of another thing stays on it, and
			# goes where it went.
			for under: Vector3 in moved:
				if Vector2(under.x - floor_at.x, under.z - floor_at.z).length() < 0.3:
					floor_at += moved[under]
					break
		var at: Vector3 = floor_at + Vector3(0.0, -kind.bounds.position.y + 0.01, 0.0)
		pool.take(kind, Transform3D(Basis(Vector3.UP, turn), at))


## The place nearest to `spot` where something `wide` across (half of it)
## stands clear of every guest's own spot: `spot` itself if nobody is there,
## or else the nearest place round it. The guests are different every time
## the game starts, and a thing laid out inside one is thrown out of it by
## the physics engine a few frames later.
func _clear_of_guests(spot: Vector3, wide: float) -> Vector3:
	if crowd == null or _is_clear(spot, wide):
		return spot
	var room: AABB = Liftoff.room.grow(-wide - 0.3)
	var ring: float = 0.2
	while ring <= MOVED_FURTHEST:
		for step: int in 12:
			# Towards the door first: that is where the guests are not.
			var angle: float = PI * 0.5 + step * TAU / 12.0
			var at: Vector3 = spot + Vector3(cos(angle), 0.0, sin(angle)) * ring
			if room.has_point(Vector3(at.x, room.position.y, at.z)) and _is_clear(at, wide):
				return at
		ring += 0.2
	return spot


func _is_clear(spot: Vector3, wide: float) -> bool:
	# Not half on a ramp, nor down beside the stand inside it.
	for corner: Vector3 in [Vector3.ZERO, Vector3(wide, 0.0, wide), Vector3(-wide, 0.0, wide)]:
		for turned: Vector3 in [corner, -corner]:
			if absf(_floor(spot + turned) - spot.y) > 0.01:
				return false
	# Nor where the player stands.
	var to_player: Vector3 = to_local(player.global_position) - spot
	if Vector2(to_player.x, to_player.z).length() < wide + Player.RADIUS + 0.6:
		return false
	var back: Transform3D = crowd.global_transform.affine_inverse() * global_transform
	var at: Vector3 = back * spot
	for alien: Alien in crowd.aliens:
		var gap: float = Vector2(alien.home.x - at.x, alien.home.z - at.z).length()
		if gap < alien.radius + wide + GUEST_ROOM:
			return false
	return true


## How high the floor is at a point of the sandbox's space.
func _floor(at: Vector3) -> float:
	return ground.call(at.x, at.z) if ground.is_valid() else 0.0
