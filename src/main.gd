extends Node3D
## The playground (iteration 8): the party's hall you can walk around, with
## gear in it that you walk up to and focus on, all on the DJ stand at the
## far end: the mixer (`mixer`, iteration 7's package C) where cartridges
## carried from the studio go in, two racks of them, one playing and one
## cued; round it eight instruments, two of each kind, each playing and
## showing the mixer's track of its kind and played live on top; the booth
## with the flat groovebox, the laptop of whole-song effects, and the rack
## (set aside).
## The loop keeps playing when you leave. The player comes in at the door of
## the studio (`studio`), behind them: a quiet room with a song of its own and
## instruments that play it. Off the hall's side is the lobby, a calm room
## behind a swing door. See `PartyRoom` for the layout.
##
## The songs are one list (`songs`): N goes round it, the key left of 1
## opens it over the game (`picker`) from anywhere, and a song loaded from
## it plays in the party (`play_song`); the studio keeps its own.

## The room, and the guests in it (`room.crowd`).
var room: PartyRoom
## The seed the guests are made from. Set it before the game enters the tree
## (a test that depends on who is in the room does); below zero the crowd
## chooses, which is a different one every time (see `Crowd`).
var alien_seed: int = -1
var station: GrooveboxStation
## The stage's mixer: cartridges go in here, two racks of them.
var mixer: Mixer
## The instruments of the stage, two of each, each playing its track of the
## mixer: `keyboard` plays the keys, `bass_keyboard` the bass and
## `lead_keyboard` the lead, `drums` the drums, and the second of each
## (`keyboard_2`...) the second track of its kind.
var keyboard: SynthKeyboard
var bass_keyboard: SynthKeyboard
var lead_keyboard: SynthKeyboard
var drums: DrumMachine
var keyboard_2: SynthKeyboard
var bass_keyboard_2: SynthKeyboard
var lead_keyboard_2: SynthKeyboard
var drums_2: DrumMachine
var laptop: Laptop
## The laptop's whole-song effects, held from the laptop or on foot.
var deck: Deck
## The rack where the song is built from cartridges, section by section.
var rack: Rack
## The quiet room behind the glass, with its own song (`studio.music`).
var studio: Studio
var player: Player
var rig: CameraRig
var hud: Hud
## The things lying about, and the keys for playing with them.
var sandbox: Sandbox
## Every cartridge as a thing: the shelf in the studio, the crate of
## empties, the one pointed at on the shelf playing, the random finds.
var cartridges: Cartridges
## Everything in the room that can be walked up to and focused on.
var gear: Array[Focusable] = []
## The one list of songs, and the list over the game that loads one.
var songs: SongList = SongList.new()
var picker: SongPicker
## What the player is focused on, or null while they walk.
var focused: Focusable = null


func _ready() -> void:
	room = PartyRoom.new()
	if alien_seed >= 0:
		room.crowd.populate(Crowd.COUNT, alien_seed)
	add_child(room)

	hud = Hud.new()
	picker = SongPicker.new()
	picker.list = songs
	picker.load_song = play_song
	hud.add_child(picker)
	station = GrooveboxStation.new()
	station.position = PartyRoom.BOOTH_POSITION
	station.panel = hud.panel
	add_child(station)

	# The stage's mixer: its racks also say where the song is on the screen.
	mixer = Mixer.new()
	mixer.position = PartyRoom.MIXER_AT
	mixer.rotation.y = PartyRoom.INSTRUMENT_TURN
	add_child(mixer)
	hud.status.racks = mixer.racks

	keyboard = _keyboard(&"keys", "keyboard", PartyRoom.KEYS_AT[0])
	bass_keyboard = _keyboard(&"bass", "bass_keyboard", PartyRoom.BASS_AT[0])
	lead_keyboard = _keyboard(&"lead", "lead_keyboard", PartyRoom.LEAD_AT[0])
	keyboard_2 = _keyboard(&"keys_2", "keyboard_2", PartyRoom.KEYS_AT[1])
	bass_keyboard_2 = _keyboard(&"bass_2", "bass_keyboard_2", PartyRoom.BASS_AT[1])
	lead_keyboard_2 = _keyboard(&"lead_2", "lead_keyboard_2", PartyRoom.LEAD_AT[1])
	drums = _drums(0, "drums", PartyRoom.DRUMS_AT[0])
	drums_2 = _drums(1, "drums_2", PartyRoom.DRUMS_AT[1])

	deck = Deck.new()
	laptop = Laptop.new()
	laptop.deck = deck
	laptop.position = PartyRoom.LAPTOP_POSITION
	laptop.rotation.y = PartyRoom.LAPTOP_TURN
	add_child(laptop)

	rack = Rack.new()
	rack.position = PartyRoom.RACK_POSITION
	rack.rotation.y = PartyRoom.RACK_TURN
	add_child(rack)

	studio = Studio.new()
	add_child(studio)
	gear = [
		station,
		mixer,
		keyboard,
		bass_keyboard,
		lead_keyboard,
		drums,
		keyboard_2,
		bass_keyboard_2,
		lead_keyboard_2,
		drums_2,
		laptop,
		rack,
		studio.keyboard,
		studio.drums,
		studio.pot,
		studio.laptop,
		studio.lug,
		studio.chord_bar,
		studio.crank,
		studio.sofa
	]

	player = Player.new()
	player.position = PartyRoom.SPAWN_POSITION
	add_child(player)
	studio.listener = player
	room.lobby_door.player = player
	studio.lobby = room.lobby_at
	deck.player = player
	deck.out_of_reach = studio.contains
	add_child(deck)

	sandbox = Sandbox.new(player)
	sandbox.crowd = room.crowd
	sandbox.ground = PartyRoom.ground
	sandbox.songs = songs
	sandbox.play_song = play_song
	sandbox.say = picker.say
	# Nobody is dropped into the studio or the lobby: neither is the party.
	sandbox.guests_kept_out = func(point: Vector3) -> bool:
		return studio.contains(point) or PartyRoom.in_lobby(point)
	sandbox.effects_kept_out = studio.contains
	add_child(sandbox)

	cartridges = Cartridges.new(player)
	cartridges.music_at = music_at
	add_child(cartridges)
	sandbox.cartridges = cartridges
	rack.join(player, cartridges, deck)
	mixer.join(player, deck)
	# Working the mixer the number row is still the laptop's effects.
	deck.reads_keys = func() -> bool: return focused == mixer
	# The shelf is looked through as gear is played; it lets go of the player
	# itself once they have taken a cartridge.
	gear.append(cartridges.browser)
	cartridges.browser.done.connect(leave)

	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	studio.camera = rig.camera

	add_child(hud)


func _process(_delta: float) -> void:
	var near: Focusable = nearest_in_reach()
	# The player glances at whatever they could use from here: a piece of
	# gear, or the thing they would grab.
	var sight: Vector3 = player.grabber.sight()
	if near != null and focused == null:
		player.body.watch(near.global_position + Vector3(0.0, 1.0, 0.0))
	elif sight != Vector3.INF and focused == null:
		player.body.watch(sight)
	else:
		player.body.look_around()
	# Where the party's song is, in the party (the studio has its own song).
	# (The laptop's DAW fills the picture and says where the song is itself.)
	hud.status.visible = (
		not picker.showing
		and not hud.panel.visible
		and not studio.contains(rig.camera.global_position)
		and not (focused == laptop and laptop.daw)
	)
	# The list of songs over the game says its own keys.
	if picker.showing:
		hud.set_prompt("")
		return
	if focused != null:
		hud.set_prompt(focused.hint())
		return
	# On foot: what the hands can do, and under it the sandbox's keys.
	var hands: String = cartridges.hint_for(player.grabber.hint())
	if near != null:
		hands = "%s      %s" % [near.prompt(), hands]
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hands = "click to look around      WASD  move      %s" % hands
	hud.set_prompt("%s\n%s\n%s" % [hands, sandbox.hint(), deck.hint()])


## What is focused on sees keys first and takes the ones it uses: at the
## keyboard E is a note, so only Esc leaves there.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.INTERACT):
		if focused != null:
			leave()
		elif nearest_in_reach() != null:
			focus(nearest_in_reach())
	elif event.is_action_pressed(Controls.CANCEL):
		if focused != null:
			leave()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and focused == null:
		_grab_mouse()


## The song that is heard at a point of the world: the studio's in the
## studio, the party's (`Music`) anywhere else. Whatever plays something
## where the player is (the shelf's cartridge pointed at) asks this.
func music_at(point: Vector3) -> SongPlayer:
	return studio.music_at(point)


## Load a song of the list into the party: it plays from its top
## (starting the loop if it was stopped). The studio keeps the song being
## built there (iteration 7, package H). Returns whether the file was a
## song.
func play_song(entry: SongList.Entry) -> bool:
	var song: Song = SongList.song_of(entry)
	if song == null:
		return false
	Music.set_playing(true)
	Music.load_song(song)
	songs.current = entry.path
	return true


## The nearest piece of gear the player is close enough to focus on, or null.
func nearest_in_reach() -> Focusable:
	var nearest: Focusable = null
	for thing: Focusable in gear:
		if not thing.in_range(player.global_position):
			continue
		if nearest == null or _distance(thing) < _distance(nearest):
			nearest = thing
	return nearest


## Give a piece of gear the player's attention: they stop walking, the camera
## goes where the gear wants it, and the mouse is free to work it.
func focus(thing: Focusable) -> void:
	if focused != null:
		leave()
	# Nothing is carried to a piece of gear: it goes over the shoulder, unless
	# the gear takes it into the hands (the rack and the shelf take a cartridge).
	var held: Variant = player.grabber.held
	if not is_instance_valid(held) or not thing.takes_from_hands(held as Thing):
		player.grabber.clear_hands()
	focused = thing
	thing.enter(player, rig)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Back to walking. The song keeps playing.
func leave() -> void:
	if focused == null:
		return
	focused.leave(player, rig)
	focused = null
	_grab_mouse()


func sit_down() -> void:
	focus(station)


func stand_up() -> void:
	leave()


## A keyboard of the stage that plays one part (its track of the mixer),
## called `called` by the tools: no slot, live only.
func _keyboard(part: StringName, called: String, at: Vector3) -> SynthKeyboard:
	var made: SynthKeyboard = SynthKeyboard.new(null, part, false)
	made.gear_name = called
	made.position = at
	made.rotation.y = PartyRoom.INSTRUMENT_TURN
	add_child(made)
	return made


## A drum machine of the stage, playing a set of drum tracks (its track of
## the mixer): no slot, live only.
func _drums(of_set: int, called: String, at: Vector3) -> DrumMachine:
	var made: DrumMachine = DrumMachine.new(null, of_set, false)
	made.gear_name = called
	made.position = at
	made.rotation.y = PartyRoom.INSTRUMENT_TURN
	add_child(made)
	return made


func _distance(thing: Focusable) -> float:
	return thing.how_far(player.global_position)


## Take the mouse for looking around. Never during a capture run: there is no
## person at the keyboard, and the user's pointer is theirs.
func _grab_mouse() -> void:
	if not DevCapture.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
