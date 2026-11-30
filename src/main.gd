extends Node3D
## The playground (iteration 8): the party's hall you can walk around, with
## gear in it that you walk up to and focus on, all on the DJ stand at the
## far end: the stage in two sides (iteration 7's package J), each with a
## drum machine, a bass, a keys and a lead keyboard, a second drum machine
## and a second keyboard, every one its own track, a slot on each for the
## cartridges carried from the studio, played live on top; one side heard
## and the other playing along unheard, switched on a bar line from the
## laptop at the centre; the booth with the flat groovebox, and the rack
## (set aside).
## The loop keeps playing when you leave. The player comes in at the door of
## the studio (`studio`), behind them: a quiet room with a song of its own and
## instruments that play it. Off the hall's side is the lobby, a calm room
## behind a swing door. See `PartyRoom` for the layout.
##
## The songs are one list (`songs`): N goes round it, the key left of 1
## opens it over the game (`picker`) from anywhere, and a song loaded from
## it plays in the party (`play_song`); the studio keeps its own.

## The level the game is in: set it before the game enters the tree (a test
## of another place does); not set, it is the one the command line asks for
## (`--level=NAME`), or the game's own, the playground (`Level.chosen`).
var level: Level = null
## The room, built from the level, and the guests in it (`room.crowd`).
var room: PartyRoom
## The seed the guests are made from. Set it before the game enters the tree
## (a test that depends on who is in the room does); below zero the crowd
## chooses, which is a different one every time (see `Crowd`).
var alien_seed: int = -1
## How many guests that seed makes (below zero: the level's number). A game
## built again with another studio keeps the crowd it had (`StudioSwap`).
var alien_count: int = -1
var station: GrooveboxStation
## The instruments of the stage. The right side's play the first set of
## tracks, which every song plays: `keyboard` the keys, `bass_keyboard` the
## bass, `lead_keyboard` the lead, `drums` the drums; and the third set's:
## `drums_3` its second drum machine, `synth` its second keyboard (the
## third set's keys track, taking any synth part). The left side's play the
## second set (`keyboard_2`, `bass_keyboard_2`, `lead_keyboard_2`,
## `drums_2`) and the fourth's (`drums_4`, `synth_2`).
var keyboard: SynthKeyboard
var bass_keyboard: SynthKeyboard
var lead_keyboard: SynthKeyboard
var drums: DrumMachine
var drums_3: DrumMachine
var synth: SynthKeyboard
var keyboard_2: SynthKeyboard
var bass_keyboard_2: SynthKeyboard
var lead_keyboard_2: SynthKeyboard
var drums_2: DrumMachine
var drums_4: DrumMachine
var synth_2: SynthKeyboard
## Every instrument of the stage, as `Music.stage` knows them.
var stage_gear: Array[Instrument] = []
var laptop: Laptop
## The laptop's whole-song effects, held from the laptop or on foot.
var deck: Deck
## The rack where the song is built from cartridges, section by section.
var rack: Rack
## The hall's instruments rest while nobody can see them (iteration 9,
## package F).
var stage_rest: StageRest
## The quiet room behind the glass, with its own song (`studio.music`).
var studio: Studio
## The studio's own file it is built from (iteration 18, package B): set it
## before the game enters the tree (a test of a studio of its own does, a
## studio's scene run by itself, and the god mode panel's Studio, package
## F1); not set, the one the command line asks for (`--studio=NAME`,
## `StudioSwap.chosen`), else the one the level's studio piece names
## (`room`), or the game's own if that cannot be read.
var studio_level: Level = null
## The player comes in just inside the studio's door, looking in, instead of
## where the level says (a studio's scene run by itself, F6).
var start_in_studio: bool = false
var player: Player
var rig: CameraRig
var hud: Hud
## The pointer at the gear: what it is on outlined, a stand-in for the
## system's pointer in a screenshot run (iteration 17, package A).
var pointer: GearPointer
## The things lying about, and the keys for playing with them.
var sandbox: Sandbox
## Every cartridge as a thing: the shelf in the studio, the crate of
## empties, the one pointed at on the shelf playing, the random finds.
var cartridges: Cartridges
## The lights that are things: the store, the level's sockets, hanging one
## (iteration 13).
var lights: Lights
## Everything in the room that can be walked up to and focused on.
var gear: Array[Focusable] = []
## The one list of songs, and the list over the game that loads one.
var songs: SongList = SongList.new()
var picker: SongPicker
## The guided recipes: the sidekick, its books in the studio (iteration 11).
var guides: Guides
## The god mode panel (iteration 12): Tab on foot. Everything the sandbox
## can do, the toys, the glitches and the numbers tuned by taste.
var god: GodMode
## What the player is focused on, or null while they walk.
var focused: Focusable = null


func _ready() -> void:
	# `--tune` (desk mode, docs/desk-mode.md): the tuning file's numbers,
	# before anything is made of them.
	var tuner: Tuner = Tuner.wanted(OS.get_cmdline_user_args())
	if studio_level == null:
		studio_level = StudioSwap.chosen()
	room = PartyRoom.new(level, studio_level)
	level = room.level
	var facts: LevelFacts = room.facts
	if alien_count >= 0:
		room.crowd.guests = alien_count
	# A crowd small enough for everybody to have a body is lent them as it is
	# made, which needs the tree.
	var fixed: bool = alien_seed >= 0
	if fixed and room.crowd.guests > Crowd.BODIES:
		room.crowd.populate(room.crowd.guests, alien_seed)
	add_child(room)
	if fixed and room.crowd.guests <= Crowd.BODIES:
		room.crowd.populate(room.crowd.guests, alien_seed)

	hud = Hud.new()
	picker = SongPicker.new()
	picker.list = songs
	picker.load_song = play_song
	hud.add_child(picker)
	# Every piece of gear stands where the level has a place for it; a level
	# with no place for one has none of it.
	if facts.has_place(&"booth"):
		station = GrooveboxStation.new()
		station.transform = facts.place(&"booth")
		station.panel = hud.panel
		add_child(station)
		gear.append(station)

	# The stage: the right side, then the left.
	var right: int = PartyRoom.RIGHT_SIDE
	var left: int = PartyRoom.LEFT_SIDE
	drums = _drums(0, "drums", right, &"drums")
	keyboard = _keyboard(&"keys", "keyboard", right, &"keys")
	synth = _keyboard(&"keys_3", "synth", right, &"synth")
	bass_keyboard = _keyboard(&"bass", "bass_keyboard", right, &"bass")
	lead_keyboard = _keyboard(&"lead", "lead_keyboard", right, &"lead")
	drums_3 = _drums(2, "drums_3", right, &"drums_2")
	drums_2 = _drums(1, "drums_2", left, &"drums")
	keyboard_2 = _keyboard(&"keys_2", "keyboard_2", left, &"keys")
	synth_2 = _keyboard(&"keys_4", "synth_2", left, &"synth")
	bass_keyboard_2 = _keyboard(&"bass_2", "bass_keyboard_2", left, &"bass")
	lead_keyboard_2 = _keyboard(&"lead_2", "lead_keyboard_2", left, &"lead")
	drums_4 = _drums(3, "drums_4", left, &"drums_2")
	gear.append_array(stage_gear)

	deck = Deck.new()
	if facts.has_place(&"laptop"):
		laptop = Laptop.new()
		laptop.deck = deck
		laptop.transform = facts.place(&"laptop")
		add_child(laptop)
		gear.append(laptop)

	if facts.has_place(&"rack"):
		rack = Rack.new()
		rack.transform = facts.place(&"rack")
		add_child(rack)
		gear.append(rack)

	studio = Studio.new(_studio_level(facts))
	studio.stand_at(facts.studio_door)
	add_child(studio)
	for instrument: Variant in studio.instruments():
		gear.append(instrument as Focusable)

	player = Player.new()
	player.position = facts.spawn
	add_child(player)
	studio.listener = player
	if room.lobby_door != null:
		room.lobby_door.player = player
	room.club.follow = player
	studio.lobby = room.lobby_at
	deck.player = player
	deck.out_of_reach = studio.contains
	add_child(deck)

	sandbox = Sandbox.new(player)
	sandbox.crowd = room.crowd
	var lying: Array[Array] = facts.things.duplicate()
	lying.append_array(_things_in_the_studio())
	sandbox.start = lying
	sandbox.ground = PartyRoom.ground
	sandbox.songs = songs
	sandbox.play_song = play_song
	sandbox.say = picker.say
	# Nobody is dropped into the studio or the lobby: neither is the party.
	sandbox.guests_kept_out = func(point: Vector3) -> bool:
		return studio.contains(point) or PartyRoom.in_lobby(point)
	sandbox.effects_kept_out = studio.contains
	add_child(sandbox)

	cartridges = Cartridges.new(player, studio.layout)
	cartridges.music_at = music_at
	cartridges.stand_at(studio.transform)
	add_child(cartridges)
	# The studio's cables lie round the library's shelves too.
	studio.cables.also_solid.append(cartridges)
	sandbox.cartridges = cartridges
	lights = Lights.new(player, room)
	add_child(lights)
	if rack != null:
		rack.join(player, cartridges, deck)
	_set_up_stage()
	stage_rest = StageRest.new()
	var resting: Array[Node3D] = []
	for instrument: Node3D in [station, laptop] + stage_gear:
		if instrument != null:
			resting.append(instrument)
	stage_rest.instruments = resting
	add_child(stage_rest)
	# The shelf is looked through as gear is played; it lets go of the player
	# itself once they have taken a cartridge.
	gear.append(cartridges.browser)
	cartridges.browser.done.connect(leave)

	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	# The player comes in facing the way the level says (or, a studio's scene
	# run by itself, just inside the studio's door, looking in).
	if start_in_studio:
		player.position = studio.transform * Vector3(0.0, 0.0, Studio.FRONT + 1.0)
		var looking_in: float = PI + studio.rotation.y
		rig.yaw = looking_in
		player.body.rotation.y = looking_in
	elif facts.spawn_yaw != 0.0:
		rig.yaw = facts.spawn_yaw
		player.body.rotation.y = facts.spawn_yaw
	studio.camera = rig.camera

	add_child(hud)
	pointer = GearPointer.new(hud)
	add_child(pointer)
	if tuner != null:
		tuner.join(self)

	# Guided recipes: the sidekick's box is drawn on the HUD, its books stand
	# in the studio, and it reads the studio's song.
	guides = Guides.new(hud, player, studio)
	guides.rig = rig
	guides.focused = func() -> Focusable: return focused
	guides.screen_taken = func() -> bool: return picker.showing or hud.panel.visible
	add_child(guides)

	# The god mode panel, last: everything that has entries for it is there.
	add_to_group(GodBook.GROUP)
	god = GodMode.new(self)
	add_child(god)


func _exit_tree() -> void:
	Music.stage.take_down(self)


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
	# (The laptop's DAW fills the picture and says where the song is itself;
	# so does an instrument's face, square on, whose screen says its bar:
	# iteration 17, package C.)
	var faced: Instrument = focused as Instrument
	var at_face: bool = faced != null and faced.face != null and not faced.looking_at_room
	hud.status.visible = (
		not picker.showing
		and not hud.panel.visible
		and not studio.contains(rig.camera.global_position)
		and not (laptop != null and focused == laptop and laptop.daw)
		and not (at_face and faced.close_view == faced.face.view)
	)
	# The list of songs over the game says its own keys.
	pointer.at = focused if not picker.showing else null
	if picker.showing:
		hud.set_prompt("")
		hud.set_pointed("")
		return
	if focused != null:
		# Moved in on a section of an instrument's face, Esc backs out first.
		hud.set_prompt(GearFace.hinted(focused, focused.hint()))
		# What the pointer is on, and its value (iteration 17, package A), kept
		# clear of the pointer; and what it does (package D).
		hud.set_pointed(focused.pointed(), pointer.mouse, GearWords.about(focused.about()))
		return
	hud.set_pointed("")
	# On foot: what the hands can do, and the key of the god mode panel, where
	# every other key of the playground is listed (iteration 12).
	# While the panel is up it says its own keys, and the line stays short
	# enough to stand beside it.
	var parts: PackedStringArray = PackedStringArray()
	if near != null:
		parts.append(near.prompt())
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not god.is_open():
		parts.append("click to look around      WASD  move")
	var hands: String = cartridges.hint_for(player.grabber.hint())
	hands = guides.hint_for(lights.hint_for(studio.cables.hint_for(hands)))
	if not hands.is_empty():
		parts.append(hands)
	if not god.is_open():
		parts.append(god.hint())
	# A recipe's book that stays shut here says what it needs, over the line.
	var shut: String = guides.books.shut_line()
	hud.set_prompt("      ".join(parts) if shut.is_empty() else shut + "\n" + "      ".join(parts))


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
		# While the god mode panel is up the pointer is the panel's.
		if not god.is_open():
			_grab_mouse()


## The song that is heard at a point of the world: the studio's in the
## studio, the party's (`Music`) anywhere else. Whatever plays something
## where the player is (the shelf's cartridge pointed at) asks this.
func music_at(point: Vector3) -> SongPlayer:
	return studio.music_at(point)


## The studio's file the game opens (iteration 18, package B): the one set
## before the game entered the tree, or the one the level's studio piece
## names, or (missing or broken, said so) the game's own.
func _studio_level(facts: LevelFacts) -> Level:
	if studio_level != null:
		return studio_level
	var named: Level = Level.studio_named(facts.studio_room)
	if named == null:
		print(
			(
				"level: %s: there is no studio called %s; the game's own instead"
				% [level.name, facts.studio_room]
			)
		)
		named = Level.studio_named(Level.STUDIO)
	return named


## What lies about in the studio at the start (its `thing` pieces), where the
## level has the studio, as the sandbox has its things.
func _things_in_the_studio() -> Array[Array]:
	var found: Array[Array] = []
	for thing: Array in studio.facts.things:
		var at: Vector3 = studio.transform * (thing[1] as Vector3)
		found.append([thing[0], at, float(thing[2]) + studio.rotation.y])
	return found


## In the god mode panel (`GodBook`): the list of songs, and the stage's
## side.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("The song")
	(
		book
		. button(&"song.list", "Pick a song", _open_the_list)
		. on_action(Controls.SONG_LIST)
		. called("LIST")
		. said("The list of songs over the game; the one chosen plays in the party.")
	)
	(
		book
		. choice(&"stage.side", "The stage's side heard", ["LEFT", "RIGHT"], _side, _hear_side)
		. on_action(Controls.SWITCH_SIDES)
		. stays()
		. shown(_side_says)
		. when(deck.why_not)
		. said("Both sides of the stage play in time; one is heard. It switches on a bar line.")
	)


func _open_the_list() -> void:
	god.close()
	picker.open()


## The side asked for: the one heard, or the one a switch is on its way to.
func _side() -> int:
	return int(Music.get_param("side"))


## The other side on the next bar line, as X does (again: called off).
func _hear_side(which: int) -> void:
	if which != _side():
		Music.switch_side()


func _side_says(which: int) -> String:
	var side: String = "left" if which == Track.LEFT else "right"
	return "%s, on the bar line" % side if Music.switch_waiting() else side


## Load a song of the list into the party: it plays from its top
## (starting the loop if it was stopped) as a demo, on the right side's
## tracks, which is heard at once; whatever was built on the stage is gone
## and its cartridges fly out of the instruments. The studio keeps the song
## being built there (iteration 7, package H). Returns whether the file was
## a song.
func play_song(entry: SongList.Entry) -> bool:
	var song: Song = SongList.song_of(entry)
	if song == null:
		return false
	for instrument: Instrument in stage_gear:
		if instrument.slot != null:
			instrument.slot.eject()
	Music.set_playing(true)
	Music.load_song(song)
	Music.hear_side(PartyRoom.RIGHT_SIDE)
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
	# Awake before the first key or click reaches it, whatever the camera saw.
	stage_rest.wake(thing)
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
	if station != null:
		focus(station)


func stand_up() -> void:
	leave()


## A keyboard of the stage that plays one part (`part`, its track), called
## `called` by the tools, at its place on its side (`place`: the level's
## `gear` piece for that part and side; null if it has none): its slot takes
## any synth part's cartridge (iteration 15, package A; before, only its own
## part's but on a second keyboard). Played live: REC does nothing on it.
func _keyboard(part: StringName, called: String, side: int, place: StringName) -> SynthKeyboard:
	if not room.facts.has_place(place, side):
		return null
	return _on_stage(SynthKeyboard.new(null, part, true), called, side, place)


## A drum machine of the stage, playing a set of drum tracks (`of_set`), at
## its place on its side (null if the level has none for it); its slot pours
## into that set.
func _drums(of_set: int, called: String, side: int, place: StringName) -> DrumMachine:
	if not room.facts.has_place(place, side):
		return null
	return _on_stage(DrumMachine.new(null, of_set, true), called, side, place)


func _on_stage(made: Instrument, called: String, side: int, place: StringName) -> Instrument:
	made.gear_name = called
	made.transform = room.facts.place(place, side)
	made.set(&"live_only", true)
	add_child(made)
	made.set_meta(&"stage_side", side)
	made.set_meta(&"stage_place", place)
	stage_gear.append(made)
	return made


## Tell the party's song player which instruments the stage has, each with
## its strip, and make their slots the stage's: H leaves what is in them,
## taken out by hand a track goes quiet, and a drum cartridge sets the time
## only while no drums play.
func _set_up_stage() -> void:
	var names: Dictionary[StringName, String] = {
		&"drums": "DRUMS",
		&"keys": "KEYS",
		&"synth": "SYNTH",
		&"bass": "BASS",
		&"lead": "LEAD",
		&"drums_2": "DRUMS 2",
	}
	var made: Array[Stage.Entry] = []
	for instrument: Instrument in stage_gear:
		var entry: Stage.Entry = Stage.Entry.new()
		var place: StringName = instrument.get_meta(&"stage_place")
		entry.side = instrument.get_meta(&"stage_side")
		entry.name = names[place]
		entry.gear = instrument
		entry.gear_name = instrument.gear_name
		entry.slot = instrument.slot
		var drum_machine: DrumMachine = instrument as DrumMachine
		if drum_machine != null:
			entry.kind = Cartridge.DRUMS
			entry.tracks = Music.song.drum_tracks(drum_machine.drum_set)
		else:
			var keys: SynthKeyboard = instrument as SynthKeyboard
			entry.kind = &"synth" if place == &"synth" else Music.song.tracks[keys.track].part_id
			entry.tracks = [keys.track]
		entry.strip = Music.song.tracks[entry.tracks[0]].strip
		entry.id = StringName(Song.strips()[entry.strip])
		if entry.slot != null:
			entry.slot.keeps = true
			entry.slot.quiets = true
			entry.slot.brings_time = func(cartridge: Cartridge) -> bool:
				return cartridge.is_drums() and Music.stage.drums_silent()
		made.append(entry)
	Music.stage.set_up(made, self)


func _distance(thing: Focusable) -> float:
	return thing.how_far(player.global_position)


## Take the mouse for looking around. Never during a capture run: there is no
## person at the keyboard, and the user's pointer is theirs.
func _grab_mouse() -> void:
	if not DevCapture.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
