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
## - `Controls.NEXT_SONG` (N): the next song in the folder of songs
##   (`songs`), in alphabetical order, round and round.
## - `Controls.NEW_ALIEN` (Y): another random guest drops in in front of
##   the player, finds itself a free spot on the dance floor, walks there and
##   dances (`Crowd.invite`). No more than `GUESTS_MOST` of them at once.
## - `Controls.FX_ON_FOOT` (Q), held: the held effect, as at the booth's
##   flat groovebox (`fx` through `Music`), for as long as the key is down.
## - `Controls.FILTER_ON_FOOT` (Z), held: the master filter closes, in
##   `FILTER_CLOSE` seconds, and opens again as it was when the key comes up,
##   in `FILTER_OPEN`.
## - `Controls.PUT_BACK` (H): everything is back where it started, the
##   guests on their spots and the ones dropped in gone, and gravity is
##   normal.
##
## N, Q and Z play the song of where the player is (`music_at`): the party's,
## or in the studio the studio's. A held key keeps to the song it went down
## in. Y drops nobody in where guests are kept out (`guests_kept_out`).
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
## high over them.
const GUEST_AHEAD: float = 1.9
const GUEST_HEIGHT: float = 1.6
## The master filter held closed: where it goes (Hz), and how long it takes
## to close and to open again (seconds).
const FILTER_CLOSED: float = 220.0
const FILTER_CLOSE: float = 0.25
const FILTER_OPEN: float = 0.4
const FX: String = "fx"
const CUTOFF: String = "cutoff"
## A thing is not laid out nearer a guest than this (between their edges),
## and is moved no further than this to find a free place.
const GUEST_ROOM: float = 0.12
const MOVED_FURTHEST: float = 3.0
## What lies about when the game starts: a kind, where it stands (on the
## floor, on the stand, or on another thing), and how it is turned (radians
## about y). Clear of the ways from the door up the ramps to the gear.
const START: Array[Array] = [
	# By the door, in a loose row either side of the way in.
	[&"chair", Vector3(-2.2, 0.0, 8.6), 0.5],
	[&"disco_ball", Vector3(2.1, 0.0, 8.6), 0.0],
	[&"cone", Vector3(-3.6, 0.0, 8.3), 0.3],
	[&"pool_ring", Vector3(4.2, 0.0, 8.1), 0.0],
	# A heap by the left wall.
	[&"keg", Vector3(-8.6, 0.0, 6.8), 0.0],
	[&"bass_bin", Vector3(-9.9, 0.0, 5.2), 2.6],
	[&"pizza_box", Vector3(-9.9, 0.81, 5.2), 2.9],
	[&"chair", Vector3(-10.9, 0.0, 7.4), -2.2],
	[&"cone", Vector3(-11.6, 0.0, 5.8), 1.0],
	# On the stand: a ball at the front to throw into the crowd, and a few
	# things behind the gear.
	[&"beach_ball", Vector3(0.0, PartyRoom.STAND_HEIGHT, -6.1), 0.0],
	[&"chair", Vector3(6.2, PartyRoom.STAND_HEIGHT, -11.4), 2.2],
	[&"cone", Vector3(-6.4, PartyRoom.STAND_HEIGHT, -11.7), 0.4],
]

var pool: ThingPool
var player: Player
## The guests, if there are any: nothing is laid out where one stands, and
## putting everything back puts them back too. Whoever makes the sandbox
## says.
var crowd: Crowd = null
## The folder the next song comes from.
var songs: String = Song.TEMPLATE_DIR
## Which of `GRAVITIES` the world is at.
var gravity: int = 0
## What is laid out at the start and after putting everything back. Change
## it before the sandbox enters the tree.
var start: Array[Array] = START
## How high the floor is at a point (x and z), if it is not flat: a function
## of the two. Whoever makes the sandbox says, before it enters the tree.
var ground: Callable = Callable()
## The song that is heard at a point of the world: a function of the point
## that returns a `SongPlayer`. Not valid: `Music` everywhere.
var music_at: Callable = Callable()
## Whether guests are kept out of where a point of the world is (the
## studio): a function of the point. Not valid: nowhere.
var guests_kept_out: Callable = Callable()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The song file `next_song` loaded last, for each song player.
var _songs: Dictionary[SongPlayer, String] = {}
## Whether the effect is held on foot; how far closed the master filter is
## (0 as the song had it, 1 shut) and whether it is held; and where it was
## when the key went down.
var _fx_held: bool = false
var _shut: float = 0.0
var _filter_held: bool = false
var _open_at: float = 0.0
## The songs the held effect and the held filter are on.
var _fx_music: SongPlayer = null
var _filter_music: SongPlayer = null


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
	# Gravity is the world's, and outlives the room; so are the song's
	# effect and filter.
	Liftoff.reset()
	Gravity.set_level(Gravity.NORMAL, true)
	if _fx_held and is_instance_valid(_fx_music):
		_fx_music.set_param(FX, 0.0)
	if _shut > 0.0 and is_instance_valid(_filter_music):
		_filter_music.set_param(CUTOFF, _open_at)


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
	elif event.is_action_pressed(Controls.NEW_ALIEN):
		new_alien()


## The held keys are read as they are, not as events: let go at a piece of
## gear (where the sandbox hears no keys), they still let go.
func _process(delta: float) -> void:
	var fx: bool = not player.seated and Input.is_action_pressed(Controls.FX_ON_FOOT)
	if fx != _fx_held:
		_fx_held = fx
		if fx:
			_fx_music = music_here()
		if is_instance_valid(_fx_music):
			_fx_music.set_param(FX, 1.0 if fx else 0.0)
	var shut: bool = not player.seated and Input.is_action_pressed(Controls.FILTER_ON_FOOT)
	if shut and not _filter_held and _shut == 0.0:
		_filter_music = music_here()
		_open_at = _filter_music.get_param(CUTOFF)
	_filter_held = shut
	if not is_instance_valid(_filter_music):
		_shut = 0.0
		return
	var goal: float = 1.0 if shut else 0.0
	if _shut == goal:
		return
	_shut = move_toward(_shut, goal, delta / (FILTER_CLOSE if shut else FILTER_OPEN))
	var info: Dictionary = _filter_music.param_info(CUTOFF)
	var open: float = Param.position(info, _open_at)
	var closed: float = Param.position(info, FILTER_CLOSED)
	var value: float = Param.value(info, lerpf(open, closed, _shut))
	_filter_music.set_param(CUTOFF, _open_at if _shut == 0.0 else value)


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
## crowd or it has as many dropped-in guests as it may have.
func new_alien() -> Alien:
	if crowd == null or crowd.invited() >= GUESTS_MOST or _guests_kept_out():
		return null
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * GUEST_AHEAD
	at.y += GUEST_HEIGHT
	return crowd.invite(crowd.to_local(at))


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


## Load the song after the one that is playing where the player is, in the
## folder's alphabetical order, and after the last the first again. The loop
## goes on playing if it was, from the top of the new song. Returns the file
## it loaded, or "".
func next_song() -> String:
	var files: PackedStringArray = Song.list_files(songs)
	if files.is_empty():
		return ""
	var music: SongPlayer = music_here()
	# The one that is playing is the one this loaded last, or else the one
	# called what the song is called.
	var now: int = files.find(_songs.get(music, ""))
	if now < 0:
		var wanted: String = Song.file_name(music.song.name)
		for index: int in files.size():
			if files[index].get_file().get_basename() == wanted:
				now = index
	if now < 0:
		now = files.find(music.first_song)
	for step: int in files.size():
		var next: String = files[(now + 1 + step) % files.size()]
		if music.open_song(next):
			_songs[music] = next
			return next
	return ""


## The song that is heard where the player is.
func music_here() -> SongPlayer:
	if music_at.is_valid():
		return music_at.call(player.global_position)
	return Music


## Everything back where it started: the things that were here at the start
## in their places, the others gone, the player's hands empty, the guests on
## their spots, gravity normal.
func put_back() -> void:
	Liftoff.reset()
	player.grabber.forget()
	pool.clear()
	if crowd != null:
		crowd.put_back()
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
	if crowd != null and crowd.invited() >= GUESTS_MOST:
		guests = "Y  no more aliens"
	elif _guests_kept_out():
		guests = "Y  no aliens in here"
	return (
		(
			"T  new thing      %s      G  gravity: %s      %s\n"
			+ "hold Q  effect      hold Z  filter      N  next song      H  put everything back"
		)
		% [guests, pull, weight]
	)


func _guests_kept_out() -> bool:
	return guests_kept_out.is_valid() and guests_kept_out.call(player.global_position)


func _lay_out() -> void:
	for entry: Array in start:
		var kind: ThingKind = ThingKinds.named(entry[0])
		var floor_at: Vector3 = entry[1]
		var turn: float = entry[2]
		var wide: float = maxf(kind.bounds.size.x, kind.bounds.size.z) * 0.5
		# Something that starts on top of another thing stays on it.
		if floor_at.y <= _floor(floor_at) + 0.01:
			floor_at = _clear_of_guests(floor_at, wide)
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
