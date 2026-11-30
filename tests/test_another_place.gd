extends GearCase
## The game in a level that is not the playground (iteration 10, package A):
## the shady club (`levels/shady_club.json`), a low room with a small stage,
## four instruments and a laptop, sixty guests, one star spot, no lobby, and
## the studio on another wall's place. Nothing here may assume the
## playground: every number comes from the level.

const CLUB: String = "res://levels/shady_club.json"
const CROWD_SEED: int = 3
const SAVES: String = "res://.shots/tests/another_place_cartridges"
const RHODES: String = "Sunday morning Rhodes"
## Where the player stands to take a cartridge off the shelf, in the
## studio's own space.
const AT_THE_SHELF: Vector3 = Vector3(-4.6, 0.0, 17.7)

var _player: Player
var _crowd: Crowd
var _facts: LevelFacts


func test_the_game_is_built_from_the_level() -> void:
	await _start()
	var room: PartyRoom = _main.room
	eq(room.level.name, "The shady club", "the game is in the level it was given")
	check(_facts.hall.is_equal_approx(AABB(Vector3(-10, 0, -8), Vector3(20, 4.2, 16))), "its hall")
	check(Liftoff.room.is_equal_approx(_facts.hall), "which is what the low-gravity moment lifts")
	check(PartyRoom.hall().is_equal_approx(_facts.hall), "and what whoever asks the room is told")
	check(_player.global_position.is_equal_approx(Vector3(0.0, 0.0, 5.5)), "the player comes in")
	eq(_crowd.aliens.size(), 60, "sixty guests")
	var top: float = 0.0
	for alien: Alien in _crowd.aliens:
		check(PartyRoom.indoors(alien.home + Vector3.UP * 0.5), "a guest stands in the hall")
		near(
			PartyRoom.ground(alien.home.x, alien.home.z), 0.0, 0.001, "on the floor, not the stage"
		)
		top = maxf(top, alien.tall)
	check(top < 4.2, "under its low ceiling (the tallest is %.2f m)" % top)
	eq(PartyRoom.star_spots().size(), 1, "one star spot")
	eq(_crowd.stars.spots.size(), 1, "which the crowd knows")
	eq(room.lobby_door, null, "it has no lobby")
	eq(room.lobby_at(Vector3(5.0, 0.0, 0.0)), Vector2.ZERO, "so nothing is heard through one")
	check(not PartyRoom.in_lobby(Vector3(27.0, 0.0, -16.0)), "where the playground's lobby is")
	near(PartyRoom.ground(0.0, -6.0), 0.5, 0.0001, "its stage is half a metre up")
	near(PartyRoom.ground(6.8, -6.0), 0.25, 0.0001, "its ramp comes off the stage's side")
	near(
		PartyRoom.ground(0.0, -18.0), 0.0, 0.0001, "and nothing is where the playground's stand is"
	)
	# The gear the level has places for, and no other.
	eq(_main.stage_gear.size(), 4, "four instruments")
	for made: Variant in [_main.drums, _main.keyboard, _main.bass_keyboard, _main.lead_keyboard]:
		check(made != null, "the right side's drums, keys, bass and lead are there")
	for absent: Variant in [
		_main.synth, _main.drums_3, _main.drums_2, _main.keyboard_2, _main.rack, _main.station
	]:
		check(absent == null, "what has no place is not made")
	check(_main.laptop != null, "the laptop is")
	near(_main.keyboard.global_position.y, 0.5, 0.0001, "the gear stands on the stage")
	eq(Music.stage.entries.size(), 4, "the stage knows its four")
	eq(room.club.lights.size(), 4, "the show is the level's own four lights")
	check(room.club.find(&"beams") != null, "by their names")
	check(room.club.find(&"blinders") == null, "and none of the playground's")
	# The things lying about are the level's, on its floors.
	eq(_main.sandbox.start.size(), 6, "six things lie about")
	await _physics(30)
	for thing: Thing in _main.sandbox.pool.things:
		check(PartyRoom.indoors(thing.global_position + Vector3.UP * 0.2), "a thing is in the hall")


func test_the_studio_is_where_the_level_puts_it() -> void:
	await _start()
	var studio: Studio = _main.studio
	# Its door is five metres nearer than the playground's.
	check(studio.contains(Vector3(0.0, 1.0, 10.0)), "the studio is behind the club's far wall")
	check(not studio.contains(Vector3(0.0, 1.0, 7.0)), "the hall is not the studio")
	check(not studio.contains(Vector3(0.0, 1.0, 22.0)), "nor what is behind it")
	near(studio.inside(Vector3(0.0, 0.0, 8.2)), 0.5, 0.01, "its doorway is in the club's wall")
	var first_at: Vector3 = Playground.STUDIO_SYNTHS[0]
	check(studio.synth_1.global_position.is_equal_approx(_in_studio(first_at)), "its gear")
	check(studio.contains(studio.pot.global_position), "all of it")
	check(studio.door.global_position.z < 8.5, "and its door went with it")
	# The library and the crate went with it.
	var cartridges: Cartridges = _main.cartridges
	for bay: CartridgeShelf in cartridges.library.bays:
		check(studio.contains(bay.middle() + Vector3.UP), "a bay of the library is in the studio")
	check(studio.contains(cartridges.box.global_position), "the crate of empties too")
	var rhodes: CartridgeThing = cartridges.named(RHODES)[0]
	check(studio.contains(rhodes.global_position), "and the cartridges on its boards")
	# What is heard: the studio's own room inside it, the party outside.
	_player.stand(_in_studio(Vector3(0.0, 0.0, 17.0)))
	var inside: Callable = func() -> bool: return studio.heard_inside > 0.99
	check(await _until(inside), "in there the player is in the studio")
	check(await _until(func() -> bool: return PostFx.away > 0.9), "and the picture is its calm one")
	_player.stand(Vector3(0.0, 0.0, 3.0))
	var outside: Callable = func() -> bool: return studio.heard_inside < 0.01
	check(await _until(outside), "out in the club they are not")
	check(
		await _until(func() -> bool: return studio.sound.party_share > 0.99), "and hear the party"
	)


func test_a_cartridge_from_the_shelf_plays_on_the_small_stage() -> void:
	await _start()
	var keyboard: SynthKeyboard = _main.keyboard
	var keys: int = Music.song.track_index(&"keys")
	var before: int = Music.song.tracks[keys].notes.size()
	_player.stand(_in_studio(AT_THE_SHELF))
	_aim(PI / 2.0)
	await _physics(5)
	var rhodes: CartridgeThing = _main.cartridges.named(RHODES)[0]
	_player.grabber.reach_for(rhodes)
	var up: Callable = func() -> bool:
		return rhodes.held and _player.grabber.stance == Grabber.Stance.OVERHEAD
	check(await _until(up), "taken off the shelf, it goes up over the head")
	# Behind the keys on the club's stage, turned to the crowd.
	_player.stand(keyboard.global_transform * Vector3(0.0, 0.0, 1.0))
	_player.body.rotation.y = PI
	_aim(PI)
	await _physics(20)
	near(_player.global_position.y, 0.5, 0.06, "the player stands on the stage")
	check(keyboard.slot.beckoning, "the keys keyboard's slot beckons")
	await _tap(Controls.LET_GO)
	var in_slot: Callable = func() -> bool: return rhodes.slot == keyboard.slot
	check(await _until(in_slot), "dropped by its slot, it is slammed in")
	var poured: Callable = func() -> bool:
		return not keyboard.slot.is_pouring() and Music.song.tracks[keys].notes.size() != before
	check(await _until(poured), "and the keys play it")
	# The laptop works a stage of four.
	_main.leave()
	_player.stand(_main.laptop.global_transform * Vector3(0.0, 0.0, 1.0))
	await _physics(5)
	eq(_main.nearest_in_reach(), _main.laptop, "the laptop is in reach from behind it")
	_main.focus(_main.laptop)
	await _frames(3)
	eq(_main.focused, _main.laptop, "and is worked")
	_main.leave()


func test_the_studio_on_another_wall_a_quarter_turn_round() -> void:
	# The club with its studio off the +X wall: the middle of its doorway on
	# that wall, turned 90.
	var level: Level = Level.open(CLUB)
	for piece: Dictionary in level.pieces:
		if piece["kind"] == "studio":
			piece["at"] = [10.0, 0.0, 0.0]
			piece["turn"] = 90.0
	var facts: LevelFacts = LevelFacts.of(level)
	eq(facts.problems.size(), 0, "a studio on the +X wall is well (%s)" % ", ".join(facts.problems))
	await _start(level)
	var studio: Studio = _main.studio
	check(studio.contains(Vector3(15.0, 1.0, 0.0)), "the studio lies beyond the +X wall")
	check(studio.contains(Vector3(20.0, 1.0, 5.0)), "all of it")
	check(not studio.contains(Vector3(8.0, 1.0, 0.0)), "the hall is not the studio")
	check(not studio.contains(Vector3(0.0, 1.0, 10.0)), "nor where it was")
	near(studio.inside(Vector3(10.2, 0.0, 0.0)), 0.5, 0.01, "its doorway is in the +X wall")
	near(studio.door.global_position.x, 10.2, 0.01, "its door hangs in that wall")
	for gear: Node3D in [
		studio.synth_1, studio.synth_3, studio.drums, studio.pot, studio.lug, studio.sofa
	]:
		check(studio.contains(gear.global_position + Vector3.UP * 0.5), "%s is in it" % gear.name)
	for bay: CartridgeShelf in _main.cartridges.library.bays:
		check(studio.contains(bay.middle() + Vector3.UP), "a bay of the library is in it")
		check(studio.contains(bay.middle() + bay.out() * 0.9 + Vector3.UP), "facing into the room")
	# A cartridge off its shelf, out of its door and into the keys on the stage.
	var keyboard: SynthKeyboard = _main.keyboard
	var keys: int = Music.song.track_index(&"keys")
	var before: int = Music.song.tracks[keys].notes.size()
	_player.stand(_in_studio(AT_THE_SHELF))
	await _physics(5)
	var inside: Callable = func() -> bool: return studio.heard_inside > 0.99
	check(await _until(inside), "the player at its shelf is heard to be in the studio")
	var rhodes: CartridgeThing = _main.cartridges.named(RHODES)[0]
	check(
		rhodes.global_position.distance_to(_player.global_position) < 2.5,
		"the cartridge is on the shelf beside them"
	)
	_player.grabber.reach_for(rhodes)
	var up: Callable = func() -> bool:
		return rhodes.held and _player.grabber.stance == Grabber.Stance.OVERHEAD
	check(await _until(up), "taken off the shelf, it goes up over the head")
	# Through its door on foot: from inside the studio out into the hall.
	_player.stand(_in_studio(Vector3(0.0, 0.0, Playground.STUDIO_INSIDE + 1.0)))
	_aim(PI / 2.0)
	await _physics(5)
	Input.action_press(Controls.MOVE_FORWARD)
	var out_in_the_hall: Callable = func() -> bool: return _player.global_position.x < 9.0
	check(await _until(out_in_the_hall), "walking out of its door, the player is in the hall")
	Input.action_release(Controls.MOVE_FORWARD)
	check(rhodes.held, "with the cartridge still in the hands")
	_player.stand(keyboard.global_transform * Vector3(0.0, 0.0, 1.0))
	_player.body.rotation.y = PI
	_aim(PI)
	await _physics(20)
	check(
		rhodes.held and _player.grabber.stance == Grabber.Stance.OVERHEAD,
		"over the head behind the keys (stance %d)" % _player.grabber.stance
	)
	check(keyboard.slot.beckoning, "the keys keyboard's slot beckons")
	await _tap(Controls.LET_GO)
	var in_slot: Callable = func() -> bool: return rhodes.slot == keyboard.slot
	check(await _until(in_slot), "dropped by its slot, it is slammed in")
	var poured: Callable = func() -> bool:
		return not keyboard.slot.is_pouring() and Music.song.tracks[keys].notes.size() != before
	check(await _until(poured), "and it plays on the stage")


func test_a_star_dances_on_its_one_spot() -> void:
	await _start()
	var spot: StarSpot = PartyRoom.star_spots()[0]
	near(spot.at.y, 0.9, 0.0001, "the club's star spot is a low one")
	var alien: Alien = _crowd.aliens[5]
	_crowd.stars.put(alien, 0)
	var crowned: Callable = func() -> bool: return _crowd.stars.star_on(0) == alien
	check(await _until(crowned), "a guest put on it is its star")
	await _physics(20)
	near(alien.global_position.y, 0.9, 0.15, "and stands on top of it")
	check(spot.holds(alien.global_position.x, alien.global_position.z), "on its platform")


func test_a_level_s_scene_run_by_itself_is_the_game_in_it() -> void:
	Cartridge.save_dir = SAVES
	var root: LevelScene = LevelScene.new()
	add_child(root)
	root.from_level(Level.open(CLUB))
	root.level_name = "A club being drawn"
	root.guests = 20
	(root.get_node("star") as StarSpotPiece).height = 1.2
	# What the scene does when it is run as a scene of its own (F6).
	root.walk()
	await _frames(3)
	var game: Node = null
	for child: Node in root.get_children():
		if child.get(&"room") is PartyRoom:
			game = child
	check(game != null, "the scene starts the game")
	if game == null:
		return
	var room: PartyRoom = game.get(&"room")
	eq(room.level.name, "A club being drawn", "in the level as it is drawn")
	eq(room.crowd.aliens.size(), 20, "with its guests")
	near(PartyRoom.ground(-6.5, 3.5), 1.2, 0.0001, "and its pieces as they are, saved or not")
	eq(root.pieces().size(), 0, "the drawing itself is put away")
	root.queue_free()
	await _frames(2)


func _start(level: Level = null) -> void:
	Cartridge.save_dir = SAVES
	# The party's song outlives a game: each test starts from its own, four
	# kicks to a bar.
	var song: Song = Song.new()
	song.tempo = 120.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.set(&"level", level if level != null else Level.open(CLUB))
	_main.set(&"alien_seed", CROWD_SEED)
	add_child(_main)
	_player = _main.get(&"player")
	_crowd = (_main.get(&"room") as PartyRoom).crowd
	_facts = (_main.get(&"room") as PartyRoom).facts
	await get_tree().process_frame
	await get_tree().physics_frame


## A point of the studio as the playground has it (its door at z 13) where
## this level has the studio.
func _in_studio(point: Vector3) -> Vector3:
	return Playground.in_studio(point, _main.get(&"studio") as Studio)


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw
