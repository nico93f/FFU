extends TestCase
## The hall's light (iteration 9, package E): dark by default, a dimmer from
## the darkest club to the house lights (which are the look before, to the
## number), the show as a list of lights that follow the song, and the
## studio and the lobby left as they were. Headless nothing is drawn, so
## the light is read as numbers: what the shaders are told, the materials,
## the lamps.
##
## Since iteration 13 most of the show's lights are things hung in sockets
## (`tests/test_lights_as_things.gd`); these tests start with every one of
## them hung (`Lights.install_all`), which is the show this package made,
## each light under its socket's name.

const MAIN: PackedScene = preload("res://src/main.tscn")
const TIMEOUT_FRAMES: int = 1500
## Two of the playground's sockets: a moving head's and the blinder's.
const MOVER: StringName = &"front beam 1"
const BLINDER: StringName = &"truss blinder"

var _main: Node3D
var _room: PartyRoom
var _club: ClubShow


func test_the_hall_is_dark_by_default_and_the_house_lights_are_the_old_numbers() -> void:
	await _start(_silence())
	near(ClubLook.level, ClubLook.DEFAULT, 0.0001, "the dimmer starts at its default")
	check(_club.body.x < 0.4, "bodies keep little of their own glow (%s)" % _club.body.x)
	check(_club.body.y < 0.6, "and of the light from everywhere (%s)" % _club.body.y)
	check(_club.body.w > _club.body.x, "the things lying about keep more: to be found")
	check(_club.more.x < 0.4, "the keys' glow is held back (%s)" % _club.more.x)
	check(_tile() < DanceFloor.IDLE_GLOW * 0.4, "the floor's tiles are low (%s)" % _tile())
	check(not _house_rig().visible, "the house lights' own moving lights are out")
	check(_club.haze > 0.0, "there is haze for the beams")
	check(_club.shown[&"follow"] > 1.0, "and a light on the player")

	# The dimmer at its top: the house lights, as the hall was before.
	ClubLook.turn_to(1.0)
	await _frames(3)
	eq(_club.body, Vector4.ONE, "bodies have all their light")
	eq(_club.more, Vector4.ONE, "and all the keys' glow, and what they wear its shine")
	eq(_club.rim, Vector4.ZERO, "no edge of light")
	near(_tile(), DanceFloor.IDLE_GLOW, 0.0001, "the floor's tiles as they were")
	near(_club.haze, 0.0, 0.0001, "no more haze")
	for called: StringName in _club.shown:
		near(_club.shown[called], 0.0, 0.0001, "the show's %s is out" % called)
	for lamp: Light3D in _lamps(_club):
		check(not lamp.visible, "and none of its lamps is lit")
	eq(_cones() > 0, true, "it has beams")
	eq(_beams().drawn, 0, "none of them drawn")
	check(_house_rig().visible, "the house lights' moving lights are on")
	var house: Array[Light3D] = _lamps(_house_rig())
	eq(house.size(), StageLights.MOVER_COUNT + StageLights.WASH_COUNT, "all of them")
	# The song is silent and playing: the old sums with no lead and no kick.
	near(house[0].light_energy, 2.5, 0.0001, "a moving light at its old rest")
	near(house[-1].light_energy, 0.5, 0.0001, "a wash at its old rest")
	near(
		_club.blinder_lamps.emission_energy_multiplier,
		PartyRoom.BLINDER_GLOW,
		0.0001,
		"the truss's lamps as bright as they were"
	)
	near(ClubLook.blend(PartyRoom.NEON_GLOW, ClubLook.NEON_REST), PartyRoom.NEON_GLOW, 0.0001)
	near(ClubLook.blend(LightBars.LEAD_GLOW, ClubLook.BARS_LEAD), LightBars.LEAD_GLOW, 0.0001)

	# At its bottom: the darkest club.
	ClubLook.turn_to(0.0)
	await _frames(3)
	near(_club.body.x, ClubLook.BODY_GLOW, 0.0001, "the darkest: a body's glow")
	near(_club.body.y, ClubLook.BODY_AMBIENT, 0.0001, "the light from everywhere")
	near(_club.body.z, ClubLook.EYE_GLOW, 0.0001, "its eyes")
	near(_club.body.w, ClubLook.THING_GLOW, 0.0001, "a thing's glow")
	near(_club.more.x, ClubLook.KEYS_GLOW, 0.0001, "the keys' glow")
	near(_tile(), ClubLook.FLOOR_IDLE, 0.0001, "the floor")
	check(not _house_rig().visible, "the house lights' moving lights are out again")
	check(_beams().drawn > 0, "and the show's beams are drawn")
	_end()


func test_the_studio_and_the_lobby_keep_their_light() -> void:
	await _start(_silence())
	var air: Environment = _air()
	near(air.ambient_light_energy, 0.75, 0.0001, "the light from everywhere is the room's")
	eq(air.ambient_light_color, Color(0.4, 0.34, 0.62), "in its colour")
	near(StudioLook.AMBIENT_ENERGY, 0.7, 0.0001, "the studio's own is its own")
	eq(_club.hall, Vector4(-20.0, -24.0, 20.0, 13.0), "the dark is the hall's box")
	near(ClubShow.in_hall(Playground.DANCE_FLOOR_CENTER), 1.0, 0.0001, "the floor is in it")
	near(ClubShow.in_hall(Playground.LOBBY.get_center()), 0.0, 0.0001, "the lobby is not")
	near(ClubShow.in_hall(Vector3(Playground.LOBBY.position.x + 0.1, 0.0, -11.5)), 0.0, 0.0001)
	near(ClubShow.in_hall(Vector3(0.0, 0.0, 17.0)), 0.0, 0.0001, "nor the studio")
	near(
		ClubShow.in_hall(Vector3(0.0, 0.0, Playground.STUDIO_INSIDE + 0.1)),
		0.0,
		0.0001,
		"from its glass"
	)
	var lobby: Array[Light3D] = []
	# (The lobby's lamps are its piece's: somewhere under the room.)
	for child: Node in _room.find_children("*", "OmniLight3D", true, false):
		if PartyRoom.in_lobby((child as Node3D).global_position):
			lobby.append(child)
	eq(lobby.size(), 4, "the lobby's four lamps")
	var before: Array[float] = _energies(lobby + _lamps(_main.studio))
	check(before.size() > 5, "and the studio's (%d lamps)" % before.size())
	near(lobby[0].light_energy, 3.0, 0.0001, "a lobby lamp as it was")
	for level: float in [0.0, 1.0, ClubLook.DEFAULT]:
		ClubLook.turn_to(level)
		await _frames(3)
		eq(_energies(lobby + _lamps(_main.studio)), before, "no lamp of theirs moves at %s" % level)
		near(_air().ambient_light_energy, 0.75, 0.0001, "nor the light from everywhere")
	# No lamp of the show stands outside the hall or reaches the lobby's
	# middle from there.
	for lamp: Light3D in _lamps(_club):
		check(ClubShow.in_hall(lamp.global_position) > 0.99, "a lamp of the show is in the hall")
	# The light on the player goes out as they leave the hall.
	_main.player.stand(Playground.LOBBY.get_center())
	await _frames(3)
	near(_follow_lamp().light_energy, 0.0, 0.0001, "the light on the player is the hall's")
	_end()


func test_the_keys_move_the_dimmer_and_the_light_follows_eased() -> void:
	await _start(_silence())
	# (In the god mode panel since iteration 12, beside its keys.)
	eq(_main.god.says(&"lights"), "The dimmer: 30%  [[ ]]", "the panel says where it is")
	await _tap(Controls.LIGHTS_DOWN)
	near(ClubLook.dimmer, ClubLook.DEFAULT - ClubLook.STEP, 0.0001, "a step down")
	check(ClubLook.level > ClubLook.dimmer, "the light follows, not at once")
	await _until(func() -> bool: return is_equal_approx(ClubLook.level, ClubLook.dimmer))
	near(ClubLook.level, ClubLook.dimmer, 0.0001, "and gets there")
	eq(_main.god.says(&"lights"), "The dimmer: 20%  [[ ]]", "the panel follows")
	for press: int in 5:
		await _tap(Controls.LIGHTS_DOWN)
	near(ClubLook.dimmer, 0.0, 0.0001, "it stops at the darkest")
	for press: int in 12:
		await _tap(Controls.LIGHTS_UP)
	near(ClubLook.dimmer, 1.0, 0.0001, "and at the house lights")
	await _until(func() -> bool: return is_equal_approx(ClubLook.level, 1.0))
	eq(_club.body, Vector4.ONE, "where the hall is as it was")
	_end()


func test_the_lights_follow_the_song_and_wait_in_the_silence() -> void:
	await _start(_silence())
	await _frames(20)
	near(ClubLook.heat, 0.0, 0.01, "no music, no heat")
	check(ClubLook.alive() <= ClubLook.WAITING_SHARE, "the show waits, low")
	var waiting: float = _club.shown[&"edge"]
	check(waiting > 0.0, "it is not off")
	near(_club.shown[&"follow"], ClubLook.FOLLOW_LIGHT, 0.0001, "the player's light is there")

	Music.load_song(_beat())
	Music.set_playing(true)
	# A kick sounds: the edge of light on everybody swells with it.
	var top: Array[float] = [0.0]
	await _until(
		func() -> bool:
			top[0] = maxf(top[0], _club.shown[&"edge"])
			return Music.level(&"kick") > 0.6 and _club.shown[&"edge"] > waiting * 1.5
	)
	check(top[0] > waiting * 1.5, "the edge swells on a kick (%s over %s)" % [top[0], waiting])
	check(_club.rim.length() > 0.0, "and the shaders are told")
	await _until(func() -> bool: return ClubLook.heat > 0.15)
	check(ClubLook.heat > 0.15, "the lights come up with the music (%s)" % ClubLook.heat)
	# The first kick of a fourth bar fires the blinders.
	await _until(func() -> bool: return _club.shown[BLINDER] > 0.5)
	check(_club.shown[BLINDER] > 0.5, "the blinders fire")
	eq(Music.bar_count % LightRig.BLINDER_BARS, 0, "on a fourth bar")
	await _until(func() -> bool: return _club.shown[BLINDER] < 0.01)
	check(_club.shown[BLINDER] < 0.01, "and fade")

	# Over an instrument being worked the show is held down.
	var follow: float = _club.shown[&"follow"]
	var rig: CameraRig = _main.rig
	rig.enter_seated(rig.camera.global_transform, rig.camera.fov, 1.0)
	await _until(func() -> bool: return PostFx.steady > 0.98)
	check(PostFx.steady > 0.98, "the camera holds the picture steady")
	await _frames(2)
	near(_club.shown[&"follow"], follow * ClubLook.STEADY_SHARE, 0.06, "a fifth, held steady")
	_end()


func test_the_show_is_a_list_of_lights() -> void:
	await _start(_silence())
	var rig: Array[ShowLight] = _club.lights
	check(rig.size() >= 5, "the hall starts with a few (%d)" % rig.size())
	var names: Array[StringName] = []
	for light: ShowLight in rig:
		check(not names.has(light.name), "each has a name of its own (%s)" % light.name)
		names.append(light.name)
	var lamps: int = _lamps(_club).size()
	var movers: ShowLight = _club.find(MOVER)
	check(movers != null and movers.follows == &"lead", "the moving spots follow the lead")
	await _frames(2)
	var drawn: int = _beams().drawn
	check(drawn >= movers.count, "their beams are drawn (%d)" % drawn)

	# Switched off, a light is out.
	movers.on = false
	await _frames(2)
	near(_club.shown[MOVER], 0.0, 0.0001, "switched off, it is out")
	eq(_beams().drawn, drawn - movers.count, "and its beams are gone")

	# Taken out of the list, its lamps are gone; a new entry is a new light.
	var fewer: Array[ShowLight] = rig.duplicate()
	fewer.erase(movers)
	_club.lights = fewer
	await _frames(2)
	eq(_lamps(_club).size(), lamps - movers.count, "taken out, its lamps are gone")
	check(not _club.shown.has(MOVER), "and nothing is shown for it")
	var more: ShowLight = ShowLight.new(&"red line", ShowLight.Kind.FAN)
	more.at = Vector3(0.0, 5.0, -10.0)
	more.count = 3
	more.across = 3
	more.fixed = Color.RED
	more.every_bars = 4
	more.rest = 0.0
	more.hit = 1.0
	fewer.append(more)
	_club.lights = fewer
	_club.fire(&"red line")
	await _frames(2)
	check(_club.shown[&"red line"] > 0.3, "a new entry is a new light, and fires")
	eq(_beams().drawn, drawn - movers.count + 3, "with its beams")
	_end()


# --- helpers ---


func _start(song: Song) -> void:
	ClubLook.reset()
	PostFx.steady = 0.0
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = 3
	add_child(_main)
	_room = _main.room
	_club = _room.club
	# A small crowd: the light is not the crowd's.
	_room.crowd.populate(12, 3)
	# Every light hung: the whole show.
	_main.lights.install_all()
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame


func _end() -> void:
	ClubLook.reset()
	PostFx.steady = 0.0


func _silence() -> Song:
	return Song.new()


## Four on the floor, at a brisk tempo so that four bars are soon over.
func _beat() -> Song:
	var song: Song = Song.new()
	song.tempo = 170.0
	for step: int in [0, 4, 8, 12]:
		song.tracks[0].put(Note.new(step))
	return song


## How bright a tile of the dance floor that nothing sweeps is.
func _tile() -> float:
	# (The tiles are the level's `dance_floor` piece's: under it.)
	for child: Node in _room.find_children("*", "MultiMeshInstance3D", true, false):
		if child is DanceFloor:
			return (child as DanceFloor).resting
	return -1.0


## The house lights' rig: the level's `house_lights` piece's.
func _house_rig() -> StageLights:
	for piece: LevelPiece in _room.pieces:
		if piece is HouseLightsPiece:
			for child: Node in piece.find_children("*", "Node3D", true, false):
				if child is StageLights:
					return child
	return null


## How many cones the show's lights have between them.
func _cones() -> int:
	var cones: int = 0
	for light: ShowLight in _club.lights:
		cones += light.cones()
	return cones


func _beams() -> ClubBeams:
	for child: Node in _club.get_children():
		if child is ClubBeams and not child.is_queued_for_deletion():
			return child
	return null


func _air() -> Environment:
	for child: Node in _room.get_children():
		if child is Atmosphere:
			return (child as Atmosphere).environment
	return null


func _follow_lamp() -> Light3D:
	var found: Light3D = null
	for lamp: Light3D in _lamps(_club):
		if lamp.light_color.is_equal_approx(ClubLook.FOLLOW_COLOUR):
			found = lamp
	return found


## Every lamp under a node, but those of a piece of gear (an instrument's
## own lights move with what it plays).
func _lamps(under: Node) -> Array[Light3D]:
	var found: Array[Light3D] = []
	for node: Node in under.find_children("*", "Light3D", true, false):
		var of_gear: bool = false
		var above: Node = node.get_parent()
		while above != null and above != under:
			of_gear = of_gear or above is Focusable
			above = above.get_parent()
		if not node.is_queued_for_deletion() and not of_gear:
			found.append(node)
	return found


func _energies(lamps: Array[Light3D]) -> Array[float]:
	var found: Array[float] = []
	for lamp: Light3D in lamps:
		found.append(lamp.light_energy)
	return found


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _until(condition: Callable) -> int:
	var frames: int = 0
	while frames < TIMEOUT_FRAMES and not condition.call():
		await get_tree().process_frame
		frames += 1
	return frames


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame
