class_name Cartridges
extends Node3D
## Every cartridge in the game as a thing (`main.cartridges`): the library
## in the studio (`CartridgeLibrary`, a bay for each genre and one for the
## player's own) and what stands on it, the crate of empties, the
## labels lent to the ones near the player, the one pointed at on the shelf
## playing (`CartridgePreview`), the random finds the sandbox drops in, and
## the slamming into slots.
##
## Slamming in. A cartridge that leaves the player's hands is followed for a
## moment (`FLIGHT`): dropped, put down, thrown or kicked, if it comes within
## a slot's reach it is offered to the nearest slot that would catch it
## (`GearSlot.best_for`, `GearSlot.catch`), which pulls it in or spits it out.
## Grabbing one out of a slot tells the slot (`GearSlot.let_out`).
##
## At the start the library holds every found cartridge (`Cartridge.found()`)
## and the player's own (`Cartridge.save_dir`), all asleep. `put_back` puts
## them all back there, empties the slots, fills the crate and takes away
## what the sandbox dropped in.
##
## Everything here is in the party room's space: it is a child of the game
## at the origin.

## How long after leaving the hands a cartridge can still be caught by a
## slot, in seconds.
const FLIGHT: float = 2.5
## How many random finds the sandbox's key drops at once, and the most of
## them lying about (the oldest go).
const FINDS: int = 4
const FINDS_MOST: int = 16
## Where they drop in: this far in front of the player, this high.
const DROP_AHEAD: float = 1.7
const DROP_HEIGHT: float = 2.3
## A slot this near the player beckons when what they hold would go in it.
const BECKON_FROM: float = 4.0
## Where a screenshot run or a test writes the player's cartridges, unless it
## said where: never into the player's own folder.
const LOOKING_DIR: String = "res://.shots/cartridges"
## The library's cartridges that stand at home are taken out of the physics
## world while the player is further from the studio than this (z, the
## party's side of the wall between the rooms): two hundred bodies at rest
## that nothing out there can touch, which would only weigh on the physics
## and change how everything else in the party tumbles.
const LIBRARY_AWAKE_FROM: float = Studio.WALL_MIDDLE - 2.0
## And no further than this either side of the room's front.
const LIBRARY_AWAKE_ALONG: float = 2.0
## Where the crate of empties stands, in the studio's own space, when the
## studio has none (out of sight under its floor: nothing can WRITE).
const NO_CRATE: Vector3 = Vector3(0.0, -50.0, 0.0)
## The cartridges made from the songs (`tools/make_song_cartridges.py`) are
## put on their shelves the first time the player comes that near: nothing
## in the party is any different until then, nor the start any slower.
const LATER_DIR: String = Cartridge.FOUND_DIR + "/songs"

var pool: CartridgePool
var labels: CartridgeLabels
var preview: CartridgePreview
var library: CartridgeLibrary
## Looking through a bay of the library, as gear (`Main` has it in its list).
var browser: ShelfFocus
var box: BlankBox
var player: Player
## Every found cartridge, as the game started.
var found: Array[Cartridge] = []
## The song heard at a point of the world (see `CartridgePreview`).
var music_at: Callable = Callable():
	set(to):
		music_at = to
		if preview != null:
			preview.music_at = to

## Whether the studio has a crate of empties (iteration 18, package B: a
## studio's file may have none).
var has_crate: bool = true

## The world in the studio's own space, where the library and the crate
## stand (`stand_at`).
var _into_studio: Transform3D = Transform3D.IDENTITY
## Where the crate stands in the studio's own space (`crate` piece).
var _crate: Vector3 = NO_CRATE
## The room's front, from its left end to its right (x, the studio's space).
var _along_front: Vector2 = Vector2(-INF, INF)
var _flying: Array[CartridgeThing] = []
## Whether the library's cartridges at home are out of the physics world.
var _library_resting: bool = false
## Those made from the songs, and where they go, until the player first comes
## near the studio.
var _later: Dictionary[Cartridge, Transform3D] = {}
## Physics frames until what was just laid out is put to sleep: a body asked
## to sleep before the physics engine has stepped it once is woken again.
var _lull: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Every cartridge, in the studio laid out as `layout` says (its library's
## runs and its crate: `StudioFacts`; none given, the game's own studio).
func _init(of: Player, layout: StudioFacts = null) -> void:
	player = of
	if layout == null:
		layout = LevelFacts.of(Level.studio_named(Level.STUDIO), false).studio
	var front: Rect2 = layout.box.front_wall()
	_along_front = Vector2(front.position.x, front.end.x)
	pool = CartridgePool.new()
	add_child(pool)
	labels = CartridgeLabels.new(pool)
	labels.eye = player
	labels.holding = _in_the_hands
	add_child(labels)
	preview = CartridgePreview.new(player.grabber)
	add_child(preview)
	found = Cartridge.found()
	library = CartridgeLibrary.new(found, layout.of_kind(StudioFacts.LIBRARY))
	for problem: String in library.problems:
		print("level: %s" % problem)
	add_child(library)
	browser = ShelfFocus.new(library, self)
	add_child(browser)
	labels.favour = _looked_at
	add_child(browser.pointer)
	var crates: Array[StudioFacts.Placed] = layout.of_kind(StudioFacts.CRATE)
	has_crate = not crates.is_empty()
	if has_crate:
		_crate = crates[0].frame.origin
	box = BlankBox.new(pool)
	box.position = _crate
	box.visible = has_crate
	if not has_crate:
		box.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(box)
	if DevCapture.active or DisplayServer.get_name() == "headless":
		_rng.seed = 3
		if Cartridge.save_dir == Cartridge.USER_DIR:
			Cartridge.save_dir = LOOKING_DIR
	else:
		_rng.randomize()


## Put the library and the crate where a level has the studio (`frame`: the
## studio's own space in the world, `Studio.transform`). Before it enters
## the tree.
func stand_at(frame: Transform3D) -> void:
	_into_studio = frame.affine_inverse()
	library.stand_at(frame)
	box.transform = frame * Transform3D(Basis.IDENTITY, _crate)


## Whether the player is in the studio or near its wall on the hall's side
## (since iteration 18's package D, along the room's front as drawn).
func _near_the_studio() -> bool:
	var at: Vector3 = _into_studio * player.global_position
	return (
		at.z > LIBRARY_AWAKE_FROM
		and at.x > _along_front.x - LIBRARY_AWAKE_ALONG
		and at.x < _along_front.y + LIBRARY_AWAKE_ALONG
	)


func _ready() -> void:
	player.grabber.grabbed.connect(_on_grabbed)
	player.grabber.released.connect(_on_released)
	stock()


func _process(_delta: float) -> void:
	var held: CartridgeThing = player.grabber.held as CartridgeThing
	if held != null and not is_instance_valid(held):
		held = null
	for slot: GearSlot in slots():
		var near: bool = slot.mouth().distance_to(player.global_position) < BECKON_FROM
		slot.beckoning = held != null and near and slot.would_take(held)
	_rest_the_library()


## Out in the party, every cartridge asleep at home is out of the physics
## world (`process_mode` disabled removes a body from it); one that anything
## moves from home comes back at once, and all of them as the player comes
## near the studio, put to sleep again (`settle`).
func _rest_the_library() -> void:
	var near: bool = _near_the_studio()
	if near and not _later.is_empty():
		for cartridge: Cartridge in _later:
			var thing: CartridgeThing = pool.take_cartridge(cartridge, _later[cartridge])
			thing.home = _later[cartridge]
		_later.clear()
		labels.refresh()
		settle()
	if near:
		if _library_resting:
			_library_resting = false
			for thing: CartridgeThing in pool.cartridges():
				if thing.process_mode == Node.PROCESS_MODE_DISABLED:
					thing.process_mode = Node.PROCESS_MODE_INHERIT
			settle()
		return
	_library_resting = true
	for thing: CartridgeThing in pool.cartridges():
		var home: bool = (
			thing.has_home() and thing.global_position.distance_to(thing.home.origin) < 0.01
		)
		if thing.process_mode == Node.PROCESS_MODE_DISABLED:
			if not home or thing.freeze:
				thing.process_mode = Node.PROCESS_MODE_INHERIT
		elif home and thing.sleeping and not thing.freeze:
			thing.process_mode = Node.PROCESS_MODE_DISABLED


## Follow what left the hands: the nearest slot that would catch it does.
func _physics_process(delta: float) -> void:
	if _lull > 0:
		_lull -= 1
		if _lull == 0:
			_lull_to_sleep()
	if _flying.is_empty() and _lull <= 0:
		set_physics_process(false)
		return
	var all_slots: Array[Node] = []
	all_slots.assign(slots())
	for thing: CartridgeThing in _flying.duplicate():
		if not _valid(thing) or thing.held or thing.slot != null or thing.flying < 0.0:
			_flying.erase(thing)
			continue
		thing.flying += delta
		if thing.flying > FLIGHT or (thing.flying > 0.3 and thing.sleeping):
			thing.flying = -1.0
			_flying.erase(thing)
			continue
		var slot: GearSlot = GearSlot.best_for(thing, all_slots)
		if slot != null:
			_flying.erase(thing)
			slot.catch(thing)


# --- what others ask ---


## The slots of this game.
func slots() -> Array[GearSlot]:
	var found_slots: Array[GearSlot] = []
	var game: Node = get_parent()
	for node: Node in get_tree().get_nodes_in_group(GearSlot.GROUP):
		if game != null and game.is_ancestor_of(node):
			found_slots.append(node as GearSlot)
	return found_slots


## Put the shelf's cartridges where they belong (every found one and every
## one of the player's), asleep, and fill the crate. Those `kept` where they
## are (in the rack) are not put on the shelf again.
func stock(kept: Array[CartridgeThing] = []) -> void:
	var own: Array[Cartridge] = []
	for cartridge: Cartridge in Cartridge.library(PackedStringArray([Cartridge.save_dir])):
		if cartridge.author != Cartridge.FOUND:
			own.append(cartridge)
	own.sort_custom(_in_order)
	var elsewhere: Dictionary[String, bool] = {}
	for thing: CartridgeThing in kept:
		if thing.cartridge != null:
			elsewhere[thing.cartridge.path] = true
	var homes: Dictionary[Cartridge, Transform3D] = library.homes(found, own)
	var near: bool = _near_the_studio() and is_inside_tree()
	_later.clear()
	for cartridge: Cartridge in homes:
		if elsewhere.has(cartridge.path):
			continue
		if cartridge.path.begins_with(LATER_DIR) and not near:
			_later[cartridge] = homes[cartridge]
			continue
		var thing: CartridgeThing = pool.take_cartridge(cartridge, homes[cartridge])
		thing.home = homes[cartridge]
	if has_crate:
		box.fill()
	labels.refresh()
	settle()


## In a moment, put every cartridge that stands where it belongs (on the
## shelf, in the crate) to sleep.
func settle() -> void:
	_lull = 2
	set_physics_process(true)


## Everything back: every cartridge out of the slots and on the shelf where
## it belongs, those of the player's written since the start among them,
## the crate full, and what the sandbox dropped in gone. The instruments
## keep what was poured into them. What is in a slot that keeps it (the
## rack's) stays there.
func put_back() -> void:
	preview.stop()
	var kept: Array[CartridgeThing] = []
	for slot: GearSlot in slots():
		if slot.docked == null:
			continue
		if slot.keeps:
			kept.append(slot.docked)
		else:
			slot.let_out(slot.docked)
	_flying.clear()
	for thing: CartridgeThing in pool.cartridges():
		if not thing in kept:
			pool.park(thing)
	box.forget()
	stock(kept)


## A few random found cartridges, all of one genre, that play well together
## (B's `CartridgeFinds`: a drum loop, a bass line, chords, something on
## top), dropped from above in front of the player. Returns them.
func drop_finds() -> Array[CartridgeThing]:
	var dropped: Array[CartridgeThing] = []
	var facing: Basis = player.body.global_transform.basis
	var ahead: Vector3 = player.global_position - facing.z * DROP_AHEAD
	var picked: Array[Cartridge] = CartridgeFinds.pick(found, FINDS, _rng)
	for index: int in picked.size():
		var across: float = (index - (picked.size() - 1) / 2.0) * 0.4
		var at: Vector3 = ahead + facing.x * across + Vector3(0.0, DROP_HEIGHT + index * 0.18, 0.0)
		var turn: Basis = (
			facing
			* Basis.from_euler(
				Vector3(
					_rng.randf_range(-0.6, 0.6),
					_rng.randf_range(-0.8, 0.8),
					_rng.randf_range(-0.4, 0.4)
				)
			)
		)
		var thing: CartridgeThing = pool.take_cartridge(picked[index], Transform3D(turn, at))
		thing.dropped = true
		thing.angular_velocity = Vector3(
			_rng.randf_range(-3.0, 3.0), 0.0, _rng.randf_range(-3.0, 3.0)
		)
		dropped.append(thing)
	_tidy_finds()
	labels.refresh()
	return dropped


## What the hands can do, as the grabber says it (`hands`), said for a
## cartridge carried near a slot that would take it: dropping it there puts
## it in.
func hint_for(hands: String) -> String:
	var held: Variant = player.grabber.held
	if not is_instance_valid(held) or not held is CartridgeThing:
		return hands
	for slot: GearSlot in slots():
		if slot.beckoning and slot.mouth().distance_to(player.global_position) < slot.reach + 1.2:
			return hands.replace("R  drop it", "R  drop it in").replace(
				"R  put it down", "R  put it in"
			)
	return hands


## The cartridge thing holding a cartridge, or null: the first found.
func thing_of(cartridge: Cartridge) -> CartridgeThing:
	for thing: CartridgeThing in pool.cartridges():
		if thing.cartridge == cartridge:
			return thing
	return null


## The cartridge things whose cartridge is called that.
func named(title: String) -> Array[CartridgeThing]:
	var found_things: Array[CartridgeThing] = []
	for thing: CartridgeThing in pool.cartridges():
		if thing.cartridge != null and thing.cartridge.name == title:
			found_things.append(thing)
	return found_things


# --- the hands ---


## Whether a cartridge stands in the bay being looked through.
func _looked_at(thing: CartridgeThing) -> bool:
	return browser.focused and browser.shelf.holds(thing.center())


## What is in the player's hands: on foot, or at the shelf.
func _in_the_hands() -> Thing:
	if browser != null and browser.in_hand != null:
		return browser.in_hand
	return player.grabber.held


func _on_grabbed(thing: Thing) -> void:
	var cart: CartridgeThing = thing as CartridgeThing
	if cart == null:
		return
	cart.flying = -1.0
	cart.refused_by = null
	_flying.erase(cart)
	if cart.slot != null:
		cart.slot.let_out(cart)


func _on_released(thing: Thing, way: Grabber.Way) -> void:
	var cart: CartridgeThing = thing as CartridgeThing
	if cart == null or way == Grabber.Way.TOSS_BACK:
		return
	cart.flying = 0.0
	if not _flying.has(cart):
		_flying.append(cart)
	set_physics_process(true)


## Everything that stands where it belongs, on the shelf or in the crate,
## goes to sleep: it is at rest, and would only be woken by what touches it.
func _lull_to_sleep() -> void:
	var resting: Array[CartridgeThing] = box.empties()
	for thing: CartridgeThing in pool.cartridges():
		var home_here: bool = (
			thing.has_home() and thing.global_position.distance_to(thing.home.origin) < 0.01
		)
		if (home_here or thing in resting) and not thing.freeze:
			thing.linear_velocity = Vector3.ZERO
			thing.angular_velocity = Vector3.ZERO
			thing.sleeping = true


## Too many finds lying about: the oldest nobody holds and no slot has go.
func _tidy_finds() -> void:
	var lying: Array[CartridgeThing] = []
	for thing: CartridgeThing in pool.cartridges():
		if thing.dropped and not thing.held and thing.slot == null:
			lying.append(thing)
	while lying.size() > FINDS_MOST:
		pool.park(lying.pop_front())


static func _in_order(a: Cartridge, b: Cartridge) -> bool:
	if a.kind != b.kind:
		return CartridgeShelf.BOARDS.find(a.kind) < CartridgeShelf.BOARDS.find(b.kind)
	return a.name.naturalnocasecmp_to(b.name) < 0


## Whether a cartridge this remembers is still in the room. (A `Variant`: a
## freed one may not be passed as a `CartridgeThing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as CartridgeThing).is_inside_tree()
