class_name Sandbox
extends Node3D
## The playground: the things lying about the room when the game starts, and
## a few keys for playing with the room while on foot.
##
## Since iteration 12 everything here is also an entry of the god mode panel
## (`god_entries`, `GodBook`; Tab opens it), which shows each key beside its
## entry and has what no key has: which thing drops and how many
## (`thing_kind`, `thing_count`), a rain of things (`set_raining`), how many
## guests are in the room and others in their place (`populate`,
## `new_faces`), everybody knocked over (`knock_everybody`), the lift-off's
## length (`moment_bars`), the hall's dimmer as a slider. The keys work as
## before, and the hint line no longer lists them.
##
## - `Controls.NEW_THING` (T): another thing drops in front of the player (a
##   random one, unless the panel chose a kind; as many as it chose). They
##   come from a `ThingPool`, which never has more than `CAP` in the room:
##   the oldest goes when one too many arrives.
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
## The most things T drops at once, and how far apart they start (across,
## and each higher than the last).
const THINGS_MOST: int = 12
const THINGS_APART: Vector2 = Vector2(0.55, 0.45)
## The rain of things: one every so many seconds, somewhere within so many
## metres of the player (not nearer than the first), from this far under the
## hall's ceiling; where there is no hall over the player, from this high
## over them and no further than the first.
const RAIN_EVERY: float = 0.14
const RAIN_REACH: Vector2 = Vector2(1.6, 8.0)
const RAIN_UNDER: float = 0.8
const RAIN_INDOORS: float = 2.2
## The choices of the god mode panel: the guests in the room, and the bars
## of the low-gravity moment.
const GUESTS_CHOICE: Vector2 = Vector2(0.0, 1000.0)
const BARS_CHOICE: Vector2 = Vector2(2.0, 32.0)
## How everybody is knocked over at once: how fast across the floor, how
## fast up, how fast they spin.
const KNOCK: Vector3 = Vector3(2.5, 2.5, 6.0)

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
## What lies about when the game starts, and after putting everything back:
## for each thing its kind, where it stands (on the floor, on a platform, or
## on another thing), and how it is turned (radians about y). The level
## says (its `thing` pieces, `LevelFacts.things`); whoever makes the sandbox
## hands it over before it enters the tree.
var start: Array[Array] = []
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
## What T drops: the kind (`&""`: a random one each time) and how many.
var thing_kind: StringName = &""
var thing_count: int = 1
## Whether it rains things (`set_raining`).
var raining: bool = false
## How many bars of the song the low-gravity moment lasts.
var moment_bars: float = MOMENT_BARS

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rain_in: float = 0.0
## How many guests the panel's slider asks for (made when it is let go of),
## and where the dimmer was before the house lights came on.
var _guests_wanted: int = -1
var _dimmer_was: float = ClubLook.DEFAULT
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
	add_to_group(GodBook.GROUP)
	# A run that is being looked at gets the same things every time.
	if DevCapture.active or DisplayServer.get_name() == "headless":
		_rng.seed = 1
	else:
		_rng.randomize()


func _ready() -> void:
	# Only the rain needs a frame of its own.
	set_process(false)
	_lay_out()


func _exit_tree() -> void:
	# Gravity is the world's, and outlives the room.
	Liftoff.reset()
	Gravity.set_level(Gravity.NORMAL, true)


## The rain of things: one more, somewhere round the player, every
## `RAIN_EVERY` seconds.
func _process(delta: float) -> void:
	_rain_in -= delta
	if _rain_in > 0.0:
		return
	_rain_in = RAIN_EVERY
	var angle: float = _rng.randf_range(0.0, TAU)
	var out: float = _rng.randf_range(RAIN_REACH.x, RAIN_REACH.y)
	var at: Vector3 = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * out
	var hall: AABB = Liftoff.room
	if Liftoff.lifts(player.global_position + Vector3.UP):
		at.x = clampf(at.x, hall.position.x + 1.0, hall.end.x - 1.0)
		at.z = clampf(at.z, hall.position.z + 1.0, hall.end.z - 1.0)
		at.y = hall.end.y - RAIN_UNDER
	else:
		at = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * RAIN_REACH.x
		at.y += RAIN_INDOORS
	_drop(thing_kind, at)


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	if event.is_action_pressed(Controls.NEW_THING):
		drop_things()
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
## the player (`aside`: that far from where one alone would fall).
func new_thing(id: StringName = &"", aside: Vector3 = Vector3.ZERO) -> Thing:
	if id == &"":
		id = ThingKinds.IDS[_rng.randi_range(0, ThingKinds.IDS.size() - 1)]
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * DROP_AHEAD + aside
	at.y += DROP_HEIGHT + _rng.randf_range(0.0, 0.5)
	return _drop(id, at)


## What T does: as many things as the panel chose (`thing_count`, one unless
## it did) of the kind it chose (`thing_kind`, a random one each unless it
## did), side by side and one over the other so that none starts in another.
func drop_things() -> Array[Thing]:
	var dropped: Array[Thing] = []
	var facing: Basis = player.body.global_transform.basis
	for index: int in clampi(thing_count, 1, THINGS_MOST):
		var side: float = ceilf(index / 2.0) * (1.0 if index % 2 == 1 else -1.0)
		var aside: Vector3 = facing.x * side * THINGS_APART.x + Vector3.UP * index * THINGS_APART.y
		dropped.append(new_thing(thing_kind, aside))
	return dropped


## It rains things, or stops: one every `RAIN_EVERY` seconds from the hall's
## ceiling, somewhere round the player, of the kind the panel chose (the
## pool never has more than `CAP`: the oldest goes).
func set_raining(on: bool) -> void:
	raining = on
	_rain_in = 0.0
	set_process(on)


## A thing of a kind (`&""`: a random one) falling from a point, turned and
## turning as the dice say.
func _drop(id: StringName, at: Vector3) -> Thing:
	if id == &"":
		id = ThingKinds.IDS[_rng.randi_range(0, ThingKinds.IDS.size() - 1)]
	var kind: ThingKind = ThingKinds.named(id)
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
	Liftoff.toggle(moment_bars)


## Make the crowd again with that many guests, from the same seed (the god
## mode panel's slider): the ones dropped in since are gone, like the stars.
func populate(count: int) -> void:
	if crowd == null:
		return
	# A guest in the hands would be freed under them.
	if is_instance_valid(player.grabber.held) and player.grabber.held is AlienBody:
		player.grabber.clear_hands()
	crowd.populate(maxi(count, 0), crowd.crowd_seed)


## Other guests in their place: as many, from another seed. The seed.
func new_faces() -> int:
	if crowd == null:
		return -1
	if is_instance_valid(player.grabber.held) and player.grabber.held is AlienBody:
		player.grabber.clear_hands()
	crowd.populate(crowd.aliens.size() - crowd.invited(), _rng.randi_range(1, 999999))
	return crowd.crowd_seed


## Everybody is knocked off their feet at once (as many as there are bodies
## to lend: the nearest hundred or so). How many went over.
func knock_everybody() -> int:
	if crowd == null:
		return 0
	var over: int = 0
	for alien: Alien in crowd.aliens:
		var away: Vector3 = Vector3(sin(alien.home.x * 7.0), 0.0, cos(alien.home.z * 5.0))
		var speed: Vector3 = away * KNOCK.x + Vector3.UP * KNOCK.y
		if crowd.knock(alien, speed, Vector3.UP.cross(away) * KNOCK.z):
			over += 1
	return over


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
	set_raining(false)
	player.grabber.forget()
	pool.clear()
	if crowd != null:
		crowd.put_back()
	if cartridges != null:
		cartridges.put_back()
	_lay_out()
	set_gravity(0)


## The sandbox in the god mode panel (`GodBook`): an entry for each key, with
## the key beside it, and for what has no key. What each says of itself (the
## gravity, how long the lift-off still lasts, why no guest drops in here) is
## what the hint lines said before the panel.
func god_entries(book: GodBook) -> void:
	book.page("THINGS")
	book.section("Things")
	(
		book
		. button(&"things.drop", "Drop things", drop_things)
		. on_action(Controls.NEW_THING)
		. called("DROP")
		. said("In front of you: the kind and the number chosen below. No more than 60 lie about.")
	)
	book.choice(&"things.kind", "Which", _kind_names(), _kind, _set_kind).back_to(0).under().said(
		"What T and the rain drop: any thing, or one kind only."
	)
	(
		book
		. slider(&"things.count", "How many at once", 1.0, THINGS_MOST, _count, _set_count)
		. stepped(1.0)
		. back_to(1.0)
		. under()
		. said("How many things T drops at a press.")
	)
	book.switch(&"things.rain", "It rains things", _is_raining, set_raining).back_to(false).said(
		"A thing every moment from the ceiling, somewhere round you, until switched off."
	)
	if cartridges != null:
		book.section("Cartridges")
		(
			book
			. button(&"cartridges.drop", "Found cartridges", new_cartridges)
			. on_action(Controls.NEW_CARTRIDGES)
			. called("DROP")
			. said("Four found cartridges of one genre that play well together, in front of you.")
		)
	(
		book
		. button(&"put_back", "Put everything back", put_back)
		. on_action(Controls.PUT_BACK)
		. pin()
		. said("Things, guests and cartridges where they started; the ones dropped in gone.")
	)
	if crowd != null:
		_guest_entries(book)
	_world_entries(book)
	book.page("MUSIC")
	book.section("The song")
	(
		book
		. button(&"song.next", "Next song", next_song)
		. on_action(Controls.NEXT_SONG)
		. called("NEXT")
		. said("The next song of the list, into the party, from its top.")
	)


func _guest_entries(book: GodBook) -> void:
	book.page("GUESTS")
	book.section("The crowd")
	(
		book
		. button(&"guests.drop", "Drop a guest in", new_alien)
		. on_action(Controls.NEW_ALIEN)
		. called("DROP")
		. shown(_dropped_says)
		. when(_drop_why)
		. said("A random guest drops in in front of you and walks to a free spot.")
	)
	(
		book
		. slider(
			&"guests.count",
			"Guests in the room",
			GUESTS_CHOICE.x,
			GUESTS_CHOICE.y,
			_guests,
			_want_guests
		)
		. stepped(10.0)
		. after(_make_guests)
		. said("The crowd is made again from its seed when the slider is let go of.")
	)
	book.button(&"guests.seed", "Other guests", new_faces).called("NEW").shown(_seed_says).said(
		"As many guests, from another seed: other bodies, other dances, other spots."
	)
	book.button(&"guests.knock", "Knock everybody over", knock_everybody).called("KNOCK").said(
		"Off their feet at once, the hundred or so nearest you. They get up and walk home."
	)
	book.button(&"guests.home", "Send the extras away", crowd.put_back).called("AWAY").said(
		"The guests dropped in leave, and everybody is back on their own spot."
	)


func _world_entries(book: GodBook) -> void:
	book.page("WORLD")
	book.section("Gravity")
	(
		book
		. choice(&"gravity", "Gravity", PackedStringArray(GRAVITY_NAMES), _gravity, set_gravity)
		. on_action(Controls.GRAVITY_NEXT)
		. back_to(0)
		. shown(_gravity_says)
		. when(_gravity_why)
		. said("The world's gravity, for everything that falls: normal, low, nearly none.")
	)
	(
		book
		. switch(&"liftoff", "Lift off", _is_lifted, _lift)
		. on_action(Controls.LIFT_OFF)
		. back_to(false)
		. shown(_lift_says)
		. said("Everybody and everything floats for some bars of the song, and comes down.")
	)
	(
		book
		. slider(
			&"liftoff.bars", "For how many bars", BARS_CHOICE.x, BARS_CHOICE.y, _bars, _set_bars
		)
		. stepped(2.0)
		. back_to(MOMENT_BARS)
		. under()
		. said("How many bars of the song the lift-off lasts.")
	)
	book.section("The hall's light")
	(
		book
		. slider(&"lights", "The dimmer", 0.0, 1.0, _dimmer, _set_dimmer)
		. stepped(0.05)
		. keyed("[ ]")
		. shown(_dimmer_says)
		. said("From the darkest club, where the light is the show's, to the house lights.")
	)
	book.switch(&"lights.house", "House lights", _house_lights, _set_house_lights).said(
		"The dimmer all the way up, and back to where it was."
	)


func _kind_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray(["ANY"])
	for id: StringName in ThingKinds.IDS:
		names.append(ThingKinds.named(id).title)
	return names


func _kind() -> int:
	return ThingKinds.IDS.find(thing_kind) + 1


func _set_kind(which: int) -> void:
	thing_kind = ThingKinds.IDS[which - 1] if which > 0 else &""


func _count() -> float:
	return thing_count


func _set_count(to: float) -> void:
	thing_count = clampi(roundi(to), 1, THINGS_MOST)


func _is_raining() -> bool:
	return raining


func _dropped_says() -> String:
	return "%d of %d" % [crowd.invited(), GUESTS_MOST]


func _drop_why() -> String:
	if crowd.invited() >= GUESTS_MOST:
		return "no more aliens: %d were dropped in" % GUESTS_MOST
	return "no aliens in here" if _guests_kept_out() else ""


func _guests() -> float:
	return _guests_wanted if _guests_wanted >= 0 else crowd.aliens.size() - crowd.invited()


func _want_guests(count: float) -> void:
	_guests_wanted = roundi(count)


func _make_guests() -> void:
	if _guests_wanted >= 0:
		populate(_guests_wanted)
	_guests_wanted = -1


func _seed_says() -> String:
	return "seed %d" % crowd.crowd_seed


func _gravity() -> int:
	return gravity


func _gravity_says(which: int) -> String:
	return "none" if Liftoff.active else GRAVITY_NAMES[which]


func _gravity_why() -> String:
	return "the lift-off has taken it, and brings it back" if Liftoff.active else ""


func _is_lifted() -> bool:
	return Liftoff.active


func _lift(up: bool) -> void:
	if up != Liftoff.active:
		lift_off()


func _lift_says(up: bool) -> String:
	return "come down (%d bars left)" % ceili(Liftoff.bars_left()) if up else "OFF"


func _bars() -> float:
	return moment_bars


func _set_bars(to: float) -> void:
	moment_bars = clampf(to, BARS_CHOICE.x, BARS_CHOICE.y)


func _dimmer() -> float:
	return ClubLook.dimmer


func _set_dimmer(to: float) -> void:
	ClubLook.dimmer = to


func _dimmer_says(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func _house_lights() -> bool:
	return ClubLook.dimmer >= 0.999


func _set_house_lights(on: bool) -> void:
	if on and not _house_lights():
		_dimmer_was = ClubLook.dimmer
		ClubLook.dimmer = 1.0
	elif not on and _house_lights():
		ClubLook.dimmer = _dimmer_was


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
