extends TestCase
## Lights as things (iteration 13, package A), through the real game: a
## light taken off the store's shelf with the real grab, carried to a socket
## and let go of, caught, lit on the bar line and following its part; one
## thrown up at a socket out of reach; one taken down by hand and one
## knocked down by a thrown chair; H; the default show and every light hung;
## a level with no sockets and no store; and what the two kinds of piece say
## is wrong with them.

const MAIN: PackedScene = preload("res://src/main.tscn")
const STARTER: String = "res://levels/starter.json"
const TIMEOUT_FRAMES: int = 1800
## The playground's sockets these tests use: a stand by the dance floor, and
## two under the stand's truss, out of reach.
const STAND: StringName = &"left corner stand"
const HIGH: StringName = &"truss blinder"
const HIGH_FAN: StringName = &"truss left fan"
## What the playground starts with hung.
const AT_THE_START: Array[StringName] = [
	&"front beam 2", &"front beam 3", &"left wash", &"right wash"
]

var _main: Node3D
var _player: Player
var _rig: CameraRig
var _lights: Lights
var _club: ClubShow


func test_a_light_is_taken_from_the_store_carried_to_a_socket_and_lit_on_the_bar_line() -> void:
	await _start()
	var socket: LightSocket = _lights.socket_called(STAND)
	check(socket != null and socket.is_empty(), "the stand by the floor starts empty")
	var before: int = _club.lights.size()
	var thing: LightThing = await _take_from_store(&"wash")
	check(thing != null, "the real grab takes a light off the store's shelf")
	if thing == null:
		return
	check(thing.held and not thing.is_home(), "it is in the hands")
	check(thing.glowing() > 0.0, "its lens is lit in the hands (%s)" % thing.glowing())

	# Carried to the stand, and let go of beside it.
	_player.stand(_beside(socket, 1.3))
	await _frames(6)
	eq(_lights.near, socket, "the socket by the player is the one it would go into")
	eq(socket.calling, LightSocket.Call.HOT, "and its ring says so")
	await _until(func() -> bool: return _main.hud.prompt().contains("R  hang it up"))
	check(_main.hud.prompt().contains("R  hang it up"), "and so does the hint for the hands")
	var caught: Array[bool] = _flag(socket.caught)
	var lit: Array[float] = [-1.0]
	socket.lit.connect(func(_thing: LightThing) -> void: lit[0] = Music.bar_phase)
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return caught[0])
	check(caught[0], "let go of beside the stand, it is caught")
	eq(socket.docked, thing, "and sits in the socket")
	check(thing.freeze and not thing.held, "held by it, not by the hands")
	if lit[0] < 0.0:
		check(_club.find(STAND) == null, "it is not in the show before the bar line")
		eq(socket.state, LightSocket.State.WAITING, "it waits for it")
	await _until(func() -> bool: return lit[0] >= 0.0)
	check(lit[0] >= 0.0, "and then it is lit")
	check(lit[0] < 0.35, "on the bar line (%.2f of the bar gone)" % lit[0])
	eq(socket.state, LightSocket.State.LIT)
	eq(_club.lights.size(), before + 1, "one more light in the show's list")
	var entry: ShowLight = _club.find(STAND)
	check(entry != null and entry == socket.entry, "under its socket's name")
	if entry == null:
		return
	check(ClubShow.in_hall(entry.at) > 0.99, "where the socket is, in the hall")

	# It follows its part of the song: how bright it is goes up and down.
	var low: Array[float] = [INF]
	var top: Array[float] = [0.0]
	await _until(
		func() -> bool:
			var now: float = _club.shown.get(STAND, 0.0)
			low[0] = minf(low[0], now)
			top[0] = maxf(top[0], now)
			return top[0] - low[0] > 0.2 * entry.hit and Music.bar_count % 4 == 3
	)
	check(
		top[0] - low[0] > 0.2 * entry.hit,
		"the %s follows its part (%.2f to %.2f)" % [thing.light.title, low[0], top[0]]
	)
	check(thing.glowing() >= LightSocket.LENS_REST - 0.02, "and its lens is lit with it")


func test_a_light_thrown_at_a_socket_out_of_reach_flies_there() -> void:
	await _start()
	var socket: LightSocket = _lights.socket_called(HIGH)
	var thing: LightThing = await _take_from_store(&"blinder")
	check(thing != null, "a light in the hands")
	if thing == null:
		return
	_player.stand(Vector3(0.0, 0.0, -5.0))
	await _look_at(socket.mouth())
	check(
		socket.mouth().y - _player.global_position.y > Lights.HAND_HIGH,
		"the socket under the truss is out of the hands' reach"
	)
	eq(_lights.near, null, "no socket is beside the player")
	eq(_lights.target, socket, "the one in the middle of the picture is where a throw goes")
	eq(socket.calling, LightSocket.Call.HOT, "and its ring says so")
	await _until(func() -> bool: return _main.hud.prompt().contains("into the socket"))
	check(
		_main.hud.prompt().contains("hold R  throw it into the socket"),
		"and so does the hint for the hands"
	)
	var caught: Array[bool] = _flag(socket.caught)
	var lit: Array[bool] = _flag(socket.lit)
	# Wound up and thrown, with the real key.
	_send(Controls.LET_GO, true)
	await _until(func() -> bool: return _player.grabber.doing == Grabber.Doing.WINDING_UP)
	await _physics(20)
	_send(Controls.LET_GO, false)
	await _until(func() -> bool: return not thing.held)
	check(not thing.held, "it leaves the hands")
	var highest: Array[float] = [0.0]
	await _until(
		func() -> bool:
			highest[0] = maxf(highest[0], thing.global_position.y)
			return caught[0]
	)
	check(caught[0], "and is caught by the socket it was thrown at")
	eq(socket.docked, thing)
	check(thing.global_position.distance_to(socket.mouth()) < 1.0, "up under the truss")
	await _until(func() -> bool: return lit[0])
	check(lit[0], "and lit on the bar line")
	check(_club.find(HIGH) != null, "in the show")
	check(_club.find(HIGH).every_bars > 0, "a blinder, which fires on a bar")

	# Another light sent to the same socket takes its place.
	var other: LightThing = await _take_from_store(&"dancer")
	if other == null:
		return
	_player.stand(Vector3(0.0, 0.0, -5.0))
	await _look_at(socket.mouth())
	eq(_lights.target, socket, "a taken socket can still be thrown at")
	var emptied: Array[bool] = _flag(socket.emptied)
	_send(Controls.LET_GO, true)
	await _until(func() -> bool: return _player.grabber.doing == Grabber.Doing.WINDING_UP)
	await _physics(20)
	_send(Controls.LET_GO, false)
	await _until(func() -> bool: return socket.docked == other)
	eq(socket.docked, other, "the newcomer has the socket")
	check(emptied[0], "the one that was there is knocked out")
	check(thing.socket == null and not thing.freeze, "a thing again, falling")
	await _until(func() -> bool: return socket.state == LightSocket.State.LIT)
	eq(_club.find(HIGH), socket.entry, "one light a socket, under its name")
	eq(socket.entry.kind, ShowLight.Kind.DANCER, "the new one's")


func test_a_hung_light_is_taken_down_by_hand_or_knocked_down() -> void:
	await _start()
	# By hand, from a stand.
	var stand: LightSocket = _lights.socket_called(STAND)
	var low: LightThing = _lights.spare(&"wash")
	stand.insert(low, true)
	eq(stand.state, LightSocket.State.LIT, "a light put in at once is lit")
	check(_club.find(STAND) != null, "and in the show")
	_player.stand(_beside(stand, 0.6))
	await _look_at(stand.mouth())
	await _until(func() -> bool: return _player.grabber.target == low)
	eq(_player.grabber.target, low, "a light on a stand is in the hands' reach")
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.held == low)
	eq(_player.grabber.held, low, "the real grab takes it down")
	check(stand.is_empty() and low.socket == null, "the socket is free")
	check(_club.find(STAND) == null, "and its light is out of the show at once")
	await _tap(Controls.LET_GO)

	# Knocked down, from under the truss, by a chair thrown at it.
	var socket: LightSocket = _lights.socket_called(HIGH_FAN)
	var high: LightThing = _lights.spare(&"dancer")
	socket.insert(high, true)
	check(_club.find(HIGH_FAN) != null, "a light hangs under the truss")
	_player.stand(Vector3(-8.0, 0.0, -5.5))
	await _look_at(Vector3(-8.0, 0.0, -9.0))
	await _physics(6)
	var chair: Thing = _main.sandbox.pool.take(
		ThingKinds.named(&"chair"), Transform3D(Basis.IDENTITY, Vector3(-8.0, 0.5, -6.6))
	)
	await _until(func() -> bool: return _player.grabber.target == chair)
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.held == chair)
	eq(_player.grabber.held, chair, "a chair in the hands")
	await _look_at(socket.mouth())
	var emptied: Array[bool] = _flag(socket.emptied)
	_send(Controls.LET_GO, true)
	await _until(func() -> bool: return _player.grabber.doing == Grabber.Doing.WINDING_UP)
	await _physics(20)
	eq(_lights.target, socket, "wound up, the chair goes for the light in the picture's middle")
	_send(Controls.LET_GO, false)
	await _until(func() -> bool: return emptied[0])
	check(emptied[0], "the chair knocks the light out of its socket")
	check(socket.is_empty() and _club.find(HIGH_FAN) == null, "which is out of the show")
	check(not high.freeze and high.socket == null, "and a thing again")
	await _until(func() -> bool: return high.global_position.y < 1.5)
	check(high.global_position.y < 1.5, "it falls to the floor (%s)" % high.global_position)


func test_putting_everything_back_leaves_hung_lights_hung() -> void:
	await _start()
	var hung: int = _lights.lit()
	check(hung > 0, "some lights hang at the start")
	# One dropped on the floor (no socket near the store), one in the hands.
	var dropped: LightThing = await _take_from_store(&"mover")
	if dropped == null:
		check(false, "no light taken from the store")
		return
	await _tap(Controls.LET_GO)
	await _until(func() -> bool: return not dropped.held)
	await _physics(20)
	check(dropped.socket == null and not dropped.is_home(), "a light lies on the floor")
	var held: LightThing = await _take_from_store(&"laser")
	check(held != null and held.held, "and another is in the hands")
	await _tap(Controls.PUT_BACK)
	await _physics(3)
	check(dropped.is_home(), "H puts the one on the floor back in the store")
	check(held != null and held.is_home(), "and the one in the hands")
	check(not _player.grabber.is_holding(), "the hands are empty")
	eq(_lights.lit(), hung, "the lights that hang stay hung")
	for called: StringName in AT_THE_START:
		eq(_lights.socket_called(called).state, LightSocket.State.LIT, "%s is still lit" % called)


func test_the_default_show_and_every_light_hung() -> void:
	await _start()
	eq(_lights.sockets.size(), 25, "the playground's places for lights")
	check(_lights.store != null, "and its store")
	# The default: the rig that is no thing, and four lights hung.
	check(_club.find(&"edge") != null and _club.find(&"follow") != null, "the show's own rig")
	var started: Array[StringName] = []
	for socket: LightSocket in _lights.sockets:
		if socket.state == LightSocket.State.LIT:
			started.append(socket.called)
	eq(started, AT_THE_START, "what hangs at the start")
	var waiting: int = 0
	for thing: LightThing in _lights.pool.lights():
		waiting += 1 if thing.is_home() else 0
	eq(waiting, 21, "the rest wait in the store, each in its place")
	eq(_lights.pool.lights().size(), 25, "a light for every socket")
	var lamps: int = _lamps().size()
	var cones: int = _cones()

	# Every light hung: more than the show the hall had before lights were
	# things (eight moving spots over the floor, a fan of beams from the
	# truss on the hat, two washes on the kick, the blinders every fourth
	# bar), each of them under its socket's name.
	_lights.install_all()
	await _frames(3)
	eq(_lights.lit(), 25, "every socket has its light")
	check(
		_lamps().size() > lamps and _cones() > cones, "more lamps and more beams than at the start"
	)
	var following: Dictionary[StringName, int] = {}
	for socket: LightSocket in _lights.sockets:
		eq(socket.docked.light.id, socket.suits, "%s has the kind it is meant for" % socket.called)
		var key: StringName = socket.entry.follows
		if socket.entry.every_bars > 0:
			key = &"bars"
		following[key] = following.get(key, 0) + 1
	check(following.get(&"lead", 0) >= 8, "eight moving heads and more on the lead")
	check(following.get(&"kick", 0) >= 2, "two washes and more on the kick")
	check(following.get(&"hat", 0) >= 2, "fans of beams on the hat")
	check(following.get(&"keys", 0) >= 1, "a mirror ball on the keys")
	check(following.get(&"bars", 0) >= 3, "blinders and lines on the bars")
	var blinder: ShowLight = _club.find(HIGH)
	eq(blinder.every_bars, LightRig.BLINDER_BARS, "the blinder every fourth bar")
	check(blinder.on_sections, "and when a section starts")

	# Each plays its own part: the line of light is on for the last bar of
	# four and no other, the blinder flashes on the first.
	var line: StringName = &"left laser"
	await _until(func() -> bool: return _club.shown.get(line, 0.0) > 0.5)
	check(_club.shown.get(line, 0.0) > 0.5, "the red line comes on")
	eq(posmod(Music.bar_count, LightRig.LINE_BARS), LightRig.LINE_BAR, "on the last bar of four")
	check(_club.rim.x > _club.rim.z * 2.0, "and every body has a red edge (%s)" % _club.rim)
	await _until(func() -> bool: return _club.shown.get(HIGH, 0.0) > 0.5 * blinder.hit * 0.5)
	eq(posmod(Music.bar_count, LightRig.BLINDER_BARS), 0, "the blinder fires on the first")
	await _until(func() -> bool: return Music.bar_phase > 0.5 and posmod(Music.bar_count, 4) == 1)
	near(_club.shown.get(line, 0.0), 0.0, 0.05, "and the line is out in the bars between")
	var ball: LightSocket = _lights.socket_called(&"mirror ball")
	check(_dots(ball) != null and _dots(ball).visible, "the mirror ball's dots are on the floor")

	# All of them down again.
	_lights.take_all_down()
	await _frames(2)
	eq(_lights.lit(), 0, "every light taken down")
	eq(_cones(), 0, "no beam is left")
	for thing: LightThing in _lights.pool.lights():
		check(thing.is_home(), "the %s is back in the store" % thing.light.title)


func test_the_god_mode_panel_hangs_takes_down_and_gives_lights() -> void:
	await _start()
	var god: GodMode = _main.god
	check(god.book.find(&"lights.hang") != null, "the panel has the lights' entries")
	check(god.says(&"lights.hang").contains("4 of 25 hung"), "and says how many hang")
	check(god.press(&"lights.hang"), "its button hangs every light")
	eq(_lights.lit(), 25, "every one, at once")
	check(god.says(&"lights.hang").contains("25 of 25 hung"))
	check(god.says(&"lights.give").contains("every moving head hangs"), "none is left to give")
	check(god.press(&"lights.down"), "and its other button takes them all down")
	eq(_lights.lit(), 0, "every one")

	# A light of a kind, dropped in front of the player.
	_player.stand(Vector3(0.0, 0.0, 6.0))
	await _physics(6)
	check(god.set_value(&"lights.kind", LightKinds.IDS.find(&"laser")), "a kind is chosen")
	check(god.press(&"lights.give"), "and given")
	var given: LightThing = null
	for thing: LightThing in _lights.pool.lights():
		if thing.light.id == &"laser" and not thing.is_home():
			given = thing
	check(given != null, "a laser has left the store")
	if given == null:
		return
	check(not given.freeze and given.socket == null, "a thing, falling")
	var off: Vector3 = given.global_position - _player.global_position
	check(Vector2(off.x, off.z).length() < 3.0, "in front of the player (%s)" % off)
	await _until(func() -> bool: return given.global_position.y < 0.6)
	check(given.global_position.y < 0.6, "down to the floor")

	# How strong a kind is: the same number the TUNE page has.
	var before: float = LightRig.MOVER_LEAD
	check(god.set_value(&"lights.strength.mover", 12.0), "a kind's strength is a slider")
	near(LightRig.MOVER_LEAD, 12.0, 0.0001, "which sets the kind's number")
	near(float(god.value(&"tune.LightRig.MOVER_LEAD")), 12.0, 0.0001, "the TUNE page's too")
	_lights.install_all()
	await _until(func() -> bool: return is_equal_approx(_club.find(&"front beam 1").hit, 12.0))
	near(_club.find(&"front beam 1").hit, 12.0, 0.0001, "and the lights that hang take it")
	Tunables.reset_number("LightRig", "MOVER_LEAD")
	near(LightRig.MOVER_LEAD, before, 0.0001, "put back")

	# A level with no place for a light has no such entries.
	var bare: Level = Level.open(STARTER)
	var kept: Array[Dictionary] = []
	for piece: Dictionary in bare.pieces:
		if not str(piece["kind"]).begins_with("light_"):
			kept.append(piece)
	bare.pieces = kept
	_main.queue_free()
	await _frames(2)
	await _start(bare)
	check(_main.god.book.find(&"lights.hang") == null, "a level with no sockets has no entries")


func test_a_level_with_no_sockets_and_no_store_works() -> void:
	var bare: Level = Level.open(STARTER)
	var kept: Array[Dictionary] = []
	for piece: Dictionary in bare.pieces:
		if not str(piece["kind"]).begins_with("light_"):
			kept.append(piece)
	check(kept.size() < bare.pieces.size(), "the starter has places for lights")
	bare.pieces = kept
	eq(LevelFacts.of(bare).problems.size(), 0, "without them nothing is wrong with it")
	await _start(bare)
	eq(_lights.sockets.size(), 0, "no sockets")
	check(_lights.store == null, "no store")
	eq(_lights.pool.things.size(), 0, "and no lights")
	eq(_club.lights.size(), 4, "the show is the level's own rig")
	# The hands and H go on as ever.
	_player.stand(Vector3(0.0, 0.0, 3.0))
	await _physics(6)
	var facing: Vector3 = -_player.body.global_transform.basis.z
	var chair: Thing = _main.sandbox.pool.take(
		ThingKinds.named(&"chair"),
		Transform3D(Basis.IDENTITY, _player.global_position + facing * 1.1 + Vector3(0.0, 0.5, 0.0))
	)
	await _until(func() -> bool: return _player.grabber.target == chair)
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.held == chair)
	eq(_player.grabber.held, chair, "a chair is grabbed")
	_send(Controls.LET_GO, true)
	await _until(func() -> bool: return _player.grabber.doing == Grabber.Doing.WINDING_UP)
	await _physics(15)
	_send(Controls.LET_GO, false)
	await _until(func() -> bool: return not chair.held)
	check(not chair.held, "and thrown")
	await _tap(Controls.PUT_BACK)
	check(not _player.grabber.is_holding(), "and H puts everything back")

	# Sockets with no store: their lights wait nowhere, and the level says so.
	var no_store: Level = Level.open(STARTER)
	var without: Array[Dictionary] = []
	for piece: Dictionary in no_store.pieces:
		if str(piece["kind"]) != "light_store":
			without.append(piece)
	no_store.pieces = without
	check(_says(LevelFacts.of(no_store).problems, "add a light_store"), "a level says so")


func test_the_pieces_say_what_is_wrong_with_them() -> void:
	var text: String = (
		'{"format": 1, "name": "Sockets", "guests": 4, "pieces": ['
		+ '{"kind": "hall", "name": "hall", "at": [0, 0, 0], "size": [20, 6, 20]},'
		+ '{"kind": "light_store", "name": "store", "at": [-9.4, 0, 0], "turn": -90},'
		+ '{"kind": "light_socket", "name": "fine", "at": [0, 0, 0], "form": "ceiling",'
		+ ' "height": 5, "tilt": 90, "suits": "ball", "starts": false},'
		+ '{"kind": "light_socket", "name": "outside", "at": [14, 0, 0], "form": "stand",'
		+ ' "height": 2.4, "tilt": 0, "suits": "wash", "starts": false},'
		+ '{"kind": "light_socket", "name": "low", "at": [3, 0, 3], "form": "stand",'
		+ ' "height": 1, "tilt": 0, "suits": "wash", "starts": false},'
		+ '{"kind": "light_socket", "name": "high", "at": [3, 0, -3], "form": "truss",'
		+ ' "height": 5.9, "tilt": 0, "suits": "wash", "starts": false},'
		+ '{"kind": "light_socket", "name": "odd", "at": [-3, 0, -3], "form": "stand",'
		+ ' "height": 2.4, "tilt": 0, "suits": "torch", "starts": false}'
		+ "]}"
	)
	var level: Level = Level.from_text(text)
	check(level != null, "a level of sockets")
	var problems: PackedStringArray = LevelFacts.of(level).problems
	check(not _says(problems, "fine:"), "nothing is wrong with a socket under the ceiling")
	check(_says(problems, "outside: it is outside the hall"), "a socket outside the hall says so")
	check(_says(problems, "low: it is too low"), "one a light would lie on the floor under")
	check(_says(problems, "high: it is in the ceiling"), "one with no room under the ceiling")
	check(_says(problems, "odd: no kind of light called torch"), "one meant for no light there is")
	check(not _says(problems, "store:"), "nothing is wrong with the store")

	# More sockets than a level has room for: the ones past the budget say so.
	var many: Level = Level.from_text(text)
	for index: int in LightSocketPiece.MOST:
		(
			many
			. pieces
			. append(
				{
					"kind": "light_socket",
					"name": "more %d" % index,
					"at": [-8.0 + index * 0.5, 0.0, 6.0],
					"form": "ceiling",
					"height": 5.0,
					"tilt": 90.0,
					"suits": "dancer",
					"starts": false,
				}
			)
		)
	problems = LevelFacts.of(many).problems
	check(not _says(problems, "more 0:"), "a socket inside the budget is fine")
	check(
		_says(problems, "more %d: one place for a light too many" % (LightSocketPiece.MOST - 1)),
		"the last of too many sockets says so"
	)
	var movers: Level = Level.from_text(text)
	for index: int in LightSocketPiece.MOST_MOVING + 1:
		(
			movers
			. pieces
			. append(
				{
					"kind": "light_socket",
					"name": "head %d" % index,
					"at": [-8.0 + index, 0.0, 6.0],
					"form": "ceiling",
					"height": 5.0,
					"tilt": 90.0,
					"suits": "mover",
					"starts": true,
				}
			)
		)
	problems = LevelFacts.of(movers).problems
	check(
		_says(problems, "head %d: one moving head too many" % LightSocketPiece.MOST_MOVING),
		"and one moving head too many"
	)

	# A store with nothing to store, and both drawn in the editor.
	var alone: Level = Level.from_text(
		(
			'{"format": 1, "name": "Store", "guests": 4, "pieces": ['
			+ '{"kind": "hall", "name": "hall", "at": [0, 0, 0], "size": [20, 6, 20]},'
			+ '{"kind": "light_store", "name": "store", "at": [-9.4, 0, 0], "turn": -90}]}'
		)
	)
	check(_says(LevelFacts.of(alone).problems, "no place for a light"), "an empty store says so")
	var root: LevelScene = LevelScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(level)
	root.refresh()
	await _frames(3)
	for called: String in ["fine", "low", "store"]:
		var piece: LevelPiece = root.get_node(called)
		var drawn: int = piece.find_children("*", "MeshInstance3D", true, false).size()
		check(drawn > 2, "%s is drawn in the editor (%d parts)" % [called, drawn])
	check((root.get_node("low") as LevelPiece).problems.size() > 0, "with its warning on it")
	# And a socket comes back from its data as it was.
	var socket: LevelPiece = root.get_node("high")
	var unread: PackedStringArray = PackedStringArray()
	var again: LevelPiece = LevelKinds.piece_of(LevelKinds.data_of(socket), unread)
	eq(unread.size(), 0, "a socket's data is read back")
	check(LevelKinds.same(socket, again), "the same")
	eq(again.get(&"form"), "truss", "its form")
	near(again.get(&"height"), 5.9, 0.0001, "and its height among it")
	again.free()
	root.queue_free()


# --- helpers ---


## The game with a loop of every part playing, a small crowd that is the
## same every time, and the hall's light at its default.
func _start(level: Level = null) -> void:
	ClubLook.reset()
	PostFx.steady = 0.0
	Music.load_song(_song())
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	if level != null:
		_main.level = level
	add_child(_main)
	_main.room.crowd.populate(12, 3)
	_player = _main.player
	_rig = _main.rig
	_lights = _main.lights
	_club = _main.room.club
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame


## Every part the lights follow, at a brisk tempo so that four bars are soon
## over: a kick on every beat, hats between, a lead, chords.
func _song() -> Song:
	var song: Song = Song.new()
	song.tempo = 170.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[song.track_index(&"kick")].put(Note.new(step))
	for step: int in [2, 6, 10, 14]:
		song.tracks[song.track_index(&"hat")].put(Note.new(step))
	for step: int in [0, 6, 11]:
		song.tracks[song.track_index(&"lead")].put(Note.new(step, 72, 110, 2))
	for step: int in [0, 8]:
		song.tracks[song.track_index(&"keys")].put(Note.new(step, 60, 110, 3))
	return song


## The player in front of a light of that kind where it lies in the store,
## and the real grab: whatever light the hands take is returned (null if
## they took none).
func _take_from_store(kind: StringName) -> LightThing:
	var wanted: LightThing = null
	for thing: LightThing in _lights.pool.lights():
		if thing.is_home() and thing.light.id == kind:
			wanted = thing
			break
	if wanted == null:
		return null
	var front: Vector3 = -_lights.store.transform.basis.z
	var stands: Vector3 = wanted.home.origin + front * 1.2
	_player.stand(Vector3(stands.x, 0.0, stands.z))
	await _look_at(wanted.global_position)
	await _physics(6)
	await _until(func() -> bool: return _player.grabber.target is LightThing)
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.held is LightThing)
	return _player.grabber.held as LightThing


## A place on the floor `away` metres from under a socket, on the side it
## looks away from.
func _beside(socket: LightSocket, away: float) -> Vector3:
	var back: Vector3 = -socket.aim()
	back.y = 0.0
	var at: Vector3 = socket.mouth() + back.normalized() * away
	return Vector3(at.x, PartyRoom.ground(at.x, at.z), at.z)


## Turn the player and the camera behind them to look at a point.
func _look_at(point: Vector3) -> void:
	var from: Vector3 = _player.global_position + Vector3(0.0, CameraRig.FOLLOW_HEIGHT, 0.0)
	var to: Vector3 = point - from
	_rig.yaw = atan2(-to.x, -to.z)
	_rig.pitch = clampf(
		atan2(to.y, Vector2(to.x, to.z).length()),
		CameraRig.FOLLOW_PITCH_MIN,
		CameraRig.FOLLOW_PITCH_MAX
	)
	_player.view_yaw = _rig.yaw
	_player.body.rotation.y = _rig.yaw
	# The camera catches up with a player who was put somewhere else, and
	# then looks where it was turned.
	await _until(
		func() -> bool:
			var off: Vector3 = _rig.camera.global_position - _player.global_position
			return off.length() < CameraRig.FOLLOW_DISTANCE + CameraRig.FOLLOW_HEIGHT + 0.6
	)
	await _frames(20)


## Something that turns true when a signal with one argument is heard.
func _flag(heard: Signal) -> Array[bool]:
	var seen: Array[bool] = [false]
	heard.connect(func(_what: Variant) -> void: seen[0] = true)
	return seen


## Every lamp of the show.
func _lamps() -> Array[Light3D]:
	var found: Array[Light3D] = []
	for node: Node in _club.find_children("*", "Light3D", true, false):
		if not node.is_queued_for_deletion():
			found.append(node)
	return found


## How many cones the show's lights have between them.
func _cones() -> int:
	var cones: int = 0
	for light: ShowLight in _club.lights:
		cones += light.cones()
	return cones


## The dots a mirror ball in that socket lays over the floor.
func _dots(socket: LightSocket) -> Decal:
	for node: Node in _club.find_children("*", "Decal", true, false):
		var dots: Decal = node as Decal
		var off: Vector3 = dots.global_position - socket.mouth()
		if not node.is_queued_for_deletion() and Vector2(off.x, off.z).length() < 0.1:
			return dots
	return null


func _says(problems: PackedStringArray, what: String) -> bool:
	for problem: String in problems:
		if problem.contains(what):
			return true
	return false


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for something, in physics frames. Returns how many went by.
func _until(condition: Callable) -> int:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES and not condition.call():
		await get_tree().physics_frame
		frames += 1
	return frames


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		_send(action, pressed)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().physics_frame


func _send(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
