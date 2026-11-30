extends GearCase
## The cables (iteration 15, package E; `docs/specs/19-real-instruments-easy-inputs.md`),
## in the real game with real presses: each easy machine cabled into its
## usual instrument at the start, the cables lying on the floor clear of the
## furniture; the Lug's plug grabbed out of SYNTH 1 (F), carried along the
## synthesizers with the walking keys, the cable stretching, and plugged
## into SYNTH 4 (R): the Lug then writes there, its sign says INTO SYNTH 4,
## SYNTH 4's says FROM LUG, and a light runs down the cable as it writes; a
## plug of the wrong kind refused by a jack; a plug dropped on the floor, the
## machine writing nowhere and saying so; a plug thrown into a jack; one plug
## a jack, the other knocked out; one carried too far pulled out of the
## hands; and H and the god mode panel putting every cable back.

const CROWD_SEED: int = 3
## Where the player stands to take a plug out of a jack: in front of it and
## a little to the side, on the walkway behind the synthesizers.
const BESIDE: Vector3 = Vector3(0.25, 0.0, 1.0)
## What the god mode panel's put-back says before how many are home.
const BACK: String = "The cables: "

var _studio: Studio
var _cables: StudioCables
var _music: SongPlayer
var _player: Player


func test_each_easy_machine_starts_cabled_into_its_usual_instrument() -> void:
	await _start()
	var wanted: Array[Array] = [
		[_studio.lug, _studio.synth_1, "SYNTH 1", "LUG"],
		[_studio.chord_bar, _studio.synth_2, "SYNTH 2", "CHORD BAR"],
		[_studio.crank, _studio.synth_3, "SYNTH 3", "CRANK"],
		[_studio.pot, _studio.drums, "DRUM MACHINE", "BOP POT"],
		# Iteration 16, package G: the Mouth Choir into SYNTH 4.
		[_studio.mouth_choir, _studio.synth_4, "SYNTH 4", "MOUTH CHOIR"],
	]
	eq(_cables.cables.size(), 5, "five cables")
	eq(_cables.jacks.size(), _studio.synths.size() + 1, "a jack on every synthesizer and the drums")
	for each: Array in wanted:
		var cable: GearCable = _cables.cable_of(each[0])
		check(cable != null, "%s has a cable" % each[3])
		if cable == null:
			continue
		var plug: GearPlug = (each[0] as Instrument).get("plug")
		eq(cable.jack, _cables.jack_on(each[1]), "%s's is in %s's jack" % [each[3], each[2]])
		check(cable.is_home(), "where it starts")
		check(plug.instrument == each[1] and not plug.loose, "its machine writes into %s" % each[2])
		eq(cable.thing.jack, cable.jack, "its plug sits in the jack")
		check(cable.thing.freeze and not cable.thing.held, "held there, frozen")
		eq(cable.out.sign.says(), each[2], "its sign says INTO %s" % each[2])
		eq(cable.jack.sign.says(), each[3], "the jack's sign says FROM %s" % each[3])
	eq(
		_main.god.says(&"studio.cables.back"),
		BACK + "5 of 5 where they start",
		"the god mode panel"
	)
	# They lie still, on the floor and clear of every piece of furniture.
	var still: Callable = func() -> bool:
		return _cables.cables.all(func(cable: GearCable) -> bool: return cable.rope.asleep)
	check(await _until_long(still, 900), "every cable comes to rest")
	for cable: GearCable in _cables.cables:
		_check_lies_clear(cable)
	# What they lie round is the studio's furniture: the sofa, the tables, the
	# instruments (filed on the floor's grid, the floor itself not).
	var room: CableRoom = _cables.room
	check(room.pieces > 30, "the cables know the furniture (%d pieces)" % room.pieces)
	var sofa: Vector3 = Playground.in_studio(
		Playground.STUDIO_SOFA_AT + Vector3(0.0, 0.25, 0.0), _studio
	)
	check(room.inside(sofa), "the sofa among it")
	check(room.inside(_studio.drums.global_position + Vector3(0.0, 0.5, 0.0)), "the drum machine")
	check(
		not room.inside(Playground.in_studio(Vector3(0.0, 0.3, 16.6), _studio)), "not the walkway"
	)


func test_a_plug_carried_from_synth_1_to_synth_4_is_plugged_in_there() -> void:
	await _start()
	var lug: Lug = _studio.lug
	var cable: GearCable = _cables.cable_of(lug)
	var one: CableJack = _cables.jack_on(_studio.synth_1)
	var four: CableJack = _cables.jack_on(_studio.synth_4)
	var keys_3: int = _music.song.track_index(&"keys_3")
	var bass: int = _music.song.track_index(&"bass")
	# At SYNTH 1's jack, F: the plug comes out.
	await _beside(one)
	check(_player.grabber.target == cable.thing, "the Lug's plug is what F would take")
	check(await _says("F  unplug the Lug's cable"), "and the hint says so")
	await _tap(Controls.GRAB)
	await _until(func() -> bool: return _player.grabber.held == cable.thing)
	eq(_player.grabber.held, cable.thing, "the plug in the hands")
	check(lug.plug.loose, "out of SYNTH 1: the Lug writes nowhere")
	eq(cable.out.sign.says(), "NOTHING", "its sign says INTO NOTHING")
	eq(one.sign.says(), "NOTHING", "and SYNTH 1's FROM NOTHING")
	eq(lug.screen.status(), "NOT PLUGGED IN", "its screen says so")
	# Carried along behind the synthesizers with the walking keys.
	var natural: float = cable.rope.natural
	var walking: Vector3 = four.mouth() + Vector3(-0.05, 0.0, 0.0)
	_face(0.0)
	_send(Controls.MOVE_RIGHT, true)
	var longest: Array[float] = [0.0]
	var got_there: bool = await _until(
		func() -> bool:
			longest[0] = maxf(longest[0], cable.rope.length)
			return _player.global_position.x > walking.x - 0.15
	)
	_send(Controls.MOVE_RIGHT, false)
	check(got_there, "walked to SYNTH 4 (at x %.2f)" % _player.global_position.x)
	check(
		longest[0] > natural + 1.0, "the cable stretched (%.1f m of %.1f)" % [longest[0], natural]
	)
	eq(_player.grabber.held, cable.thing, "the plug in the hands all the way")
	await _frames(4)
	eq(_cables.near, four, "SYNTH 4's jack is the one it would go into")
	eq(four.calling, CableJack.Call.HOT, "and its ring says so")
	check(await _says("R  plug it into SYNTH 4"), "and so does the hint")
	# R: into SYNTH 4.
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return cable.jack == four), "let go of: into SYNTH 4's jack")
	check(
		lug.plug.instrument == _studio.synth_4 and not lug.plug.loose, "the Lug writes into SYNTH 4"
	)
	eq(lug.track, keys_3, "SYNTH 4's track")
	eq(cable.out.sign.says(), "SYNTH 4", "its sign: INTO SYNTH 4")
	eq(four.sign.says(), "LUG", "SYNTH 4's: FROM LUG")
	eq(one.sign.says(), "NOTHING", "SYNTH 1's: nothing in it")
	eq(_main.god.says(&"studio.into.lug"), "The Lug: into SYNTH 4, nothing written", "god mode")
	# At the Lug, OFFBEAT: written into SYNTH 4, a light down the cable.
	var empty_bass: String = _notes(bass)
	await _go(lug)
	_click("groove:3")
	check(not _music.song.tracks[keys_3].notes.is_empty(), "OFFBEAT written on SYNTH 4's track")
	eq(_notes(bass), empty_bass, "SYNTH 1's bass left alone")
	check(cable.running() > 0, "a light runs down the cable")
	check(cable.out.sign.is_flashing(), "the Lug's SEND lamp flashes")
	check(await _until(func() -> bool: return four.sign.is_flashing()), "and it gets to SYNTH 4")
	eq(lug.screen.status(), "", "the Lug: as written")


func test_a_jack_refuses_a_plug_of_the_other_kind() -> void:
	await _start()
	var pot: BopPot = _studio.pot
	var cable: GearCable = _cables.cable_of(pot)
	var drums: CableJack = _cables.jack_on(_studio.drums)
	var four: CableJack = _cables.jack_on(_studio.synth_4)
	await _beside(drums)
	await _tap(Controls.GRAB)
	check(
		await _until(func() -> bool: return _player.grabber.held == cable.thing), "the pot's plug"
	)
	check(pot.plug.loose, "out: the Bop Pot writes nowhere")
	# Carried to SYNTH 4.
	_player.stand(_spot_by(four))
	await _frames(6)
	eq(_cables.near, four, "beside SYNTH 4's jack")
	eq(four.calling, CableJack.Call.NONE, "which does not call for it")
	check(await _says("R  drop it (SYNTH 4 takes no drums)"), "the hint says it will not go in")
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return four.sign.says() == "NO DRUMS HERE"), "refused")
	check(await _until(func() -> bool: return _lies(cable)), "it bounces off and lies")
	eq(four.docked, _cables.cable_of(_studio.mouth_choir), "SYNTH 4's jack still the choir's")
	check(pot.plug.loose, "the Bop Pot still writes nowhere")
	# And a synthesizer's cable at the drum machine's jack.
	var crank: GearCable = _cables.cable_of(_studio.crank)
	await _beside(_cables.jack_on(_studio.synth_3))
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _player.grabber.held == crank.thing), "the Crank's")
	_player.stand(_spot_by(drums))
	await _frames(6)
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return drums.sign.says() == "DRUMS ONLY"), "DRUMS ONLY")
	check(await _until(func() -> bool: return _lies(crank)), "it lies")
	eq(drums.docked, null, "the drum machine's jack empty")


func test_a_plug_dropped_on_the_floor_writes_nowhere() -> void:
	await _start()
	var lug: Lug = _studio.lug
	var cable: GearCable = _cables.cable_of(lug)
	await _beside(_cables.jack_on(_studio.synth_1))
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _player.grabber.held == cable.thing), "in the hands")
	# Out in the middle of the room, no jack in reach: dropped.
	_player.stand(Playground.in_studio(Vector3(-0.3, 0.0, 17.1), _studio))
	await _frames(6)
	eq(_cables.near, null, "no jack in reach")
	await _tap(Controls.LET_GO)
	check(await _until(func() -> bool: return _lies(cable)), "it falls and lies on the floor")
	eq(cable.jack, null, "in no jack")
	check(lug.plug.loose, "the Lug writes nowhere")
	eq(cable.out.sign.says(), "NOTHING", "INTO NOTHING")
	eq(_main.god.says(&"studio.into.lug"), "The Lug: into nothing: its cable is out", "god mode")
	# At the Lug, OFFBEAT and the knob: nothing anywhere changes.
	var before: Array[String] = _every_track()
	await _go(lug)
	eq(lug.screen.status(), "NOT PLUGGED IN", "its screen says so")
	_click("groove:3")
	_wheel("knob", 3)
	_key(KEY_4)
	await _frames(3)
	eq(_every_track(), before, "nothing written, anywhere")
	eq(cable.out.sign.says(), "NOT PLUGGED IN", "its sign says why, in red")
	eq(cable.running(), 0, "no light down the cable")


func test_a_plug_thrown_at_a_jack_flies_into_it() -> void:
	await _start()
	var cable: GearCable = _cables.cable_of(_studio.lug)
	var four: CableJack = _cables.jack_on(_studio.synth_4)
	await _beside(_cables.jack_on(_studio.synth_1))
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _player.grabber.held == cable.thing), "in the hands")
	# A couple of metres back from SYNTH 4, out of a hand's reach of a jack.
	_player.stand(Playground.in_studio(Vector3(1.55, 0.0, 17.75), _studio))
	await _frames(4)
	await _look_at(four.mouth())
	eq(_cables.held(), cable.thing, "still in the hands")
	eq(_cables.near, null, "no jack within a hand's reach")
	eq(_cables.target, four, "SYNTH 4's in the middle of the picture: where a throw goes")
	check(await _says("hold R  throw it into SYNTH 4"), "the hint says so")
	_send(Controls.LET_GO, true)
	await _until(func() -> bool: return _player.grabber.doing == Grabber.Doing.WINDING_UP)
	await _frames(12)
	_send(Controls.LET_GO, false)
	check(await _until(func() -> bool: return cable.jack == four), "thrown: into SYNTH 4's jack")
	check(_studio.lug.plug.instrument == _studio.synth_4, "the Lug writes there")


func test_one_plug_a_jack_and_the_other_is_knocked_out() -> void:
	await _start()
	var lug: GearCable = _cables.cable_of(_studio.lug)
	var bar: GearCable = _cables.cable_of(_studio.chord_bar)
	var two: CableJack = _cables.jack_on(_studio.synth_2)
	await _beside(_cables.jack_on(_studio.synth_1))
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _player.grabber.held == lug.thing), "the Lug's plug")
	_player.stand(_spot_by(two))
	await _frames(6)
	check(await _says("R  plug it into SYNTH 2"), "beside SYNTH 2, where the Chord Bar's is")
	# E there plugs it in, as R would, and does not sit at SYNTH 2.
	await _tap(Controls.INTERACT)
	check(await _until(func() -> bool: return lug.jack == two), "E: into SYNTH 2")
	eq(_main.focused, null, "and the player stays on foot")
	eq(bar.jack, null, "the Chord Bar's knocked out")
	check(await _until(func() -> bool: return _lies(bar)), "it falls and lies")
	check(_studio.chord_bar.plug.loose, "the Chord Bar writes nowhere")
	eq(two.sign.says(), "LUG", "SYNTH 2: FROM LUG")
	eq(_studio.chord_bar.screen.status(), "NOT PLUGGED IN: ITS CABLE GOES INTO A SYNTH")


func test_h_and_the_god_mode_panel_put_the_cables_back() -> void:
	await _start()
	var lug: GearCable = _cables.cable_of(_studio.lug)
	var bar: GearCable = _cables.cable_of(_studio.chord_bar)
	# The Lug's into SYNTH 2 (the Chord Bar's knocked out, lying).
	lug.pull_out()
	lug.plug_in(_cables.jack_on(_studio.synth_2))
	check(await _until(func() -> bool: return _lies(bar)), "the Chord Bar's lies on the floor")
	eq(_main.god.says(&"studio.cables.back"), BACK + "3 of 5 where they start")
	# H: what lies about goes home, and what was in its jack goes home too.
	await _tap(Controls.PUT_BACK)
	check(bar.is_home() and lug.is_home(), "H: both back where they start")
	check(not _studio.lug.plug.loose and not _studio.chord_bar.plug.loose, "both write again")
	# Plugs in jacks of others' stay there on H (the Lug's into SYNTH 4 and
	# the Mouth Choir's, which starts there, into SYNTH 1: none lies about);
	# the god mode panel puts them back.
	var choir: GearCable = _cables.cable_of(_studio.mouth_choir)
	choir.pull_out()
	lug.pull_out()
	lug.plug_in(_cables.jack_on(_studio.synth_4))
	choir.plug_in(_cables.jack_on(_studio.synth_1))
	await _tap(Controls.PUT_BACK)
	eq(lug.jack, _cables.jack_on(_studio.synth_4), "H leaves a plug that is in a jack")
	eq(choir.jack, _cables.jack_on(_studio.synth_1), "and the other")
	_main.god.press(&"studio.cables.back")
	await _frames(2)
	eq(_cables.at_home(), 5, "the god mode panel: every cable where it starts")
	check(_studio.lug.plug.instrument == _studio.synth_1, "the Lug into SYNTH 1 again")
	eq(_cables.jack_on(_studio.synth_4).sign.says(), "MOUTH CHOIR", "SYNTH 4's the choir's again")
	# And one in the hands goes back too.
	await _beside(_cables.jack_on(_studio.synth_3))
	await _tap(Controls.GRAB)
	var crank: GearCable = _cables.cable_of(_studio.crank)
	check(await _until(func() -> bool: return _player.grabber.held == crank.thing), "in the hands")
	await _tap(Controls.PUT_BACK)
	check(crank.is_home(), "H: the plug in the hands back in SYNTH 3")
	eq(_player.grabber.held, null, "out of the hands")


func test_a_plug_carried_too_far_is_pulled_out_of_the_hands() -> void:
	await _start()
	var cable: GearCable = _cables.cable_of(_studio.pot)
	await _beside(_cables.jack_on(_studio.drums))
	await _tap(Controls.GRAB)
	check(await _until(func() -> bool: return _player.grabber.held == cable.thing), "in the hands")
	# Out of the door and down the hall, far further than the cable stretches.
	var away: Vector3 = Playground.in_studio(
		Vector3(0.0, 0.0, 13.2 - cable.rope.most - 4.0), _studio
	)
	_player.stand(Vector3(away.x, PartyRoom.ground(away.x, away.z), away.z))
	check(
		await _until(func() -> bool: return cable.yanked > 0), "the cable pulls it out of the hands"
	)
	eq(_player.grabber.held, null, "the hands are empty")
	check(cable.rope.length <= cable.rope.most + 0.01, "the cable no longer than it stretches")


# --- helpers ---


func _start() -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	Music.recording = false
	PostFx.steady = 0.0
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_main.room.crowd.populate(12, CROWD_SEED)
	_studio = _main.studio
	_cables = _studio.cables
	_music = _studio.music
	_music.armed.clear()
	_player = _main.player
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame


## Stand in front of a jack, looking at it.
func _beside(jack: CableJack) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_player.stand(_spot_by(jack))
	await _physics(4)
	await _look_at(jack.mouth())
	await _until(func() -> bool: return _player.grabber.target is PlugThing)


## A spot on the floor in front of a jack, a little to its side.
func _spot_by(jack: CableJack) -> Vector3:
	var at: Vector3 = jack.global_transform * BESIDE
	return Vector3(at.x, _studio.global_position.y, at.z)


## Sit down at a piece of gear, the camera there at once.
func _go(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## Turn the player and the camera to face a way (radians: 0 the glass).
func _face(yaw: float) -> void:
	_main.rig.yaw = yaw + _studio.rotation.y
	_player.view_yaw = _main.rig.yaw
	_player.body.rotation.y = _main.rig.yaw


## Turn the player and the camera behind them to look at a point.
func _look_at(point: Vector3) -> void:
	var rig: CameraRig = _main.rig
	var from: Vector3 = _player.global_position + Vector3(0.0, CameraRig.FOLLOW_HEIGHT, 0.0)
	var to: Vector3 = point - from
	rig.yaw = atan2(-to.x, -to.z)
	rig.pitch = clampf(
		atan2(to.y, Vector2(to.x, to.z).length()),
		CameraRig.FOLLOW_PITCH_MIN,
		CameraRig.FOLLOW_PITCH_MAX
	)
	_player.view_yaw = rig.yaw
	_player.body.rotation.y = rig.yaw
	await _until(
		func() -> bool:
			var off: Vector3 = rig.camera.global_position - _player.global_position
			return off.length() < CameraRig.FOLLOW_DISTANCE + CameraRig.FOLLOW_HEIGHT + 0.6
	)
	await _frames(20)


## Whether a cable's plug lies still somewhere, in nobody's hands and no jack.
func _lies(cable: GearCable) -> bool:
	var thing: PlugThing = cable.thing
	return (
		not thing.held
		and thing.jack == null
		and not thing.freeze
		and thing.linear_velocity.length() < 0.05
		and thing.global_position.y < _studio.global_position.y + 0.3
	)


## Every point of a cable on or over the floor, and in no solid body of the
## room (asked of the physics engine, not of the cable's own idea of the
## room); its two ends are in their jacks.
func _check_lies_clear(cable: GearCable) -> void:
	var space: PhysicsDirectSpaceState3D = _main.get_world_3d().direct_space_state
	var ask: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	ask.collision_mask = Layers.WORLD
	var floor_y: float = _studio.global_position.y
	var points: PackedVector3Array = cable.lies()
	var inside: Array[String] = []
	for index: int in range(2, points.size() - 2):
		var at: Vector3 = points[index]
		check(at.y >= floor_y, "%s's point %d not under the floor" % [cable.called, index])
		ask.position = at
		for hit: Dictionary in space.intersect_point(ask):
			inside.append("%d in %s" % [index, (hit["collider"] as Node).get_parent().name])
	eq(inside, [] as Array[String], "%s's cable runs through nothing" % cable.called)
	var lying: int = 0
	for at: Vector3 in points:
		lying += 1 if at.y < floor_y + 0.05 else 0
	check(
		lying > points.size() / 3,
		"%s's cable lies on the floor (%d points)" % [cable.called, lying]
	)


## Every track of the studio's song, as words.
func _every_track() -> Array[String]:
	var out: Array[String] = []
	for index: int in _music.song.tracks.size():
		out.append(_notes(index))
	return out


func _notes(track: int) -> String:
	var item: Track = _music.song.tracks[track]
	var words: PackedStringArray = PackedStringArray([str(item.length), item.patch])
	for note: Note in item.notes:
		words.append("%d:%d:%d" % [note.step, note.pitch, note.velocity])
	return " ".join(words)


## Whether the hint line comes to say that, soon.
func _says(words: String) -> bool:
	return await _until(func() -> bool: return _main.hud.prompt().contains(words))


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


## Wait for something for up to `frames` drawn frames.
func _until_long(condition: Callable, frames: int) -> bool:
	for frame: int in frames:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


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
