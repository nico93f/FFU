class_name Mixer
extends Instrument
## The stage's mixer (iteration 7, package C): where the run from the studio
## ends, at the top of the middle ramp (`PartyRoom.MIXER_AT`). Cartridges go
## in here, not into the instruments: a desk with two racks of eight mouths
## (rack 1 on the player's left, rack 2 on their right) and between them a
## strip for each of its eight tracks (two drum machines, two basses, two
## keys, two leads), each tied to the instrument of its kind that stands at
## its place on the stand, which always plays and shows what that track
## plays (`MixerBody`, `MixerRacks`).
##
## On foot. A cartridge carried up to it goes into the mouth of its track in
## the rack it is held over (the nearer of the two of its kind there), or,
## held right over a mouth, into that one, which spits out what does not
## fit, as does any mouth an empty cartridge is let go of over: the mouth
## lights and shows the cartridge in it, ghostly, before it is let go of,
## and let go of (dropped, put down, thrown) it is slammed in. Into the rack
## that plays it is heard from the next bar line; into the cued one, when
## that rack comes in. F takes one out (the nearest, as anything is
## grabbed): its track goes quiet in that rack.
##
## Focused (E), from behind it, facing the crowd: the pointer reaches every
## mouth (a click on a cartridge takes it into the hands, a click on a rack
## puts the one in the hands into its own track there), the faders, MUTE,
## FILTER, ECHO and SPACE of every strip, and on the ledge the SWITCH (to
## the other rack, on the next phrase line or at once), NOW / PHRASE and
## AUTO. Keys: Space SWITCH, B NOW / PHRASE, Enter AUTO, A to K the eight
## MUTEs; the number row, Q and Z are the laptop's effects as on foot
## (`Deck`), for a glitch or a sweep before the switch. Tab looks at the
## party.
##
## Docs: "As built by package C" in docs/specs/11-song-structure.md.

const NAME: String = "mixer"
## How far round the desk the player can be and work it, in its space.
const REACH_ACROSS: float = 0.7
const REACH_FRONT: float = 1.5
const REACH_BEHIND: float = 1.7
## How near over a mouth a cartridge held up must be to go into that one,
## whatever it is: across and along, in metres.
const RIGHT_OVER: float = 0.15
## What the pointer finds of a mouth: the cartridge standing in it, and the
## space it stands in.
const MOUTH_HIT: AABB = AABB(Vector3(-0.19, -0.02, -0.12), Vector3(0.38, 0.32, 0.26))
## Where a cartridge is held while working it: low in the middle of the
## picture, over the ledge.
const HOLD_AT: Vector3 = Vector3(0.0, 1.32, 0.95)
## How far a click of the wheel moves a fader, of its travel.
const FADER_NOTCH: float = 0.04
## Keys: A to K, the eight tracks' MUTEs in the rack playing (with Shift,
## in the cued one).
const MUTE_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K]
## The laptop's effects on pads on the ledge, held as long as they are held
## (`Deck`): so a switch and a glitch are hit from the same place.
const FX: Array[StringName] = [&"lows", &"highs", &"filter", &"glitch", &"echo", &"gate"]
const FX_PAD: Vector3 = Vector3(0.16, 0.022, 0.08)

var racks: MixerRacks
var body: MixerBody
## Every mouth: `mouths[rack][strip]`.
var mouths: Array[Array] = [[], []]
## The mouth what the player carries would go into if they let go now (or,
## working the mixer, click), or null.
var aimed: MixerMouth = null
## The cartridge in the hands while the player works the mixer.
var in_hands: RackHold

var _player: Player = null
var _deck: Deck = null
var _sent: Dictionary[CartridgeThing, MixerMouth] = {}
var _sent_at: Dictionary[CartridgeThing, int] = {}
var _ghost: MeshInstance3D
var _ghost_paint: StandardMaterial3D
## The mixer is putting cartridges out itself: not the player pulling them.
var _ejecting: bool = false
## A cartridge handed back to the player as they leave, until they hold it.
var _giving: CartridgeThing = null


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	name = "Mixer"
	reach = 3.0
	stand_at = Vector3(0.0, 0.0, MixerBody.LEDGE.end.y + 0.42)
	exit_at = Vector3(0.0, 0.0, MixerBody.LEDGE.end.y + 0.95)
	# From behind the player: the whole desk, and the party beyond it.
	close_view = View.new(Vector3(0.0, 2.05, 1.95), Vector3(0.0, 0.84, -0.25), 58.0, 0.7)
	room_view = View.new(Vector3(0.0, 2.2, 1.5), Vector3(0.0, 0.4, -12.0), 72.0, 0.0)
	racks = MixerRacks.new(music)
	add_child(racks)
	body = MixerBody.new(self)
	add_child(body)
	for rack: int in MixerRacks.RACKS:
		for strip: int in MixerRacks.KINDS.size():
			var mouth: MixerMouth = MixerMouth.new(MixerRacks.KINDS[strip], rack, strip)
			mouth.mixer = self
			# Putting everything back (H) leaves the song being built alone.
			mouth.keeps = true
			mouth.position = MixerBody.mouth_at(rack, strip)
			add_child(mouth)
			mouth.went_in.connect(_on_went_in)
			mouth.came_out.connect(_on_came_out.bind(mouth))
			mouths[rack].append(mouth)
			var mute: GearButton = GearButton.new(
				"mute:%d:%d" % [rack, strip], Vector3(0.1, 0.014, 0.05), "MUTE", 0.015
			)
			add_part(mute, mouth, mouth.write_place())
			var pointed: GearPart = GearPart.new()
			pointed.id = "mouth:%d:%d" % [rack, strip]
			# Up to its MUTE, which is pressed on its own.
			var front: float = mouth.write_place().z - 0.03
			pointed.hit = MOUTH_HIT
			pointed.hit.size.z = front - MOUTH_HIT.position.z
			pointed.touch = Vector3(0.0, 0.12, 0.05)
			add_part(pointed, self, mouth.position)
	_build_strips()
	_build_ledge()
	var rest: float = MixerBody.LEDGE_Y + 0.02
	var near: float = MixerBody.LEDGE.end.y - 0.02
	hands = GearHands.new(Vector3(-0.5, rest, near), Vector3(0.5, rest, near))
	hands.visible = false
	add_child(hands)
	in_hands = RackHold.new(self, HOLD_AT)
	add_child(in_hands)
	_build_ghost()


func _ready() -> void:
	racks.refilled.connect(_on_refilled)
	racks.emptied.connect(_on_emptied)
	racks.switched.connect(func(_rack: int) -> void: body.flash_switch())
	_lay_cables()


func _exit_tree() -> void:
	# The strips outlive a song in the engine, and the song player outlives
	# the stage: back to rest for whatever plays next.
	for strip: int in MixerRacks.KINDS.size():
		for word: String in ["fader", "mute", "filter", "echo", "space"]:
			var info: Dictionary = music.param_info(strip_param(strip, word))
			music.set_param(strip_param(strip, word), info["default"])


## Join the game: the player whose hands put cartridges in and take them
## out, and the laptop's effects (to hear of the spin-back).
func join(game_player: Player, effects: Deck) -> void:
	_player = game_player
	_player.grabber.released.connect(_on_released)
	_player.grabber.grabbed.connect(_on_grabbed)
	_deck = effects
	if effects != null:
		effects.starting_again.connect(_on_starting_again)


func _process(delta: float) -> void:
	body.light_up(racks, delta)
	_light_ghost()
	_light_buttons()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	if focused:
		_aim_by_pointer()
	else:
		_aim()
	var now: int = Time.get_ticks_msec()
	for thing: CartridgeThing in _sent.keys():
		if now - _sent_at[thing] > int(Cartridges.FLIGHT * 1000.0):
			_sent.erase(thing)
			_sent_at.erase(thing)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  work the mixer"


func hint() -> String:
	var view: String = "Tab  back to the mixer" if looking_at_room else "Tab  look at the party"
	var hands_do: String = "click a cartridge  take it"
	if in_hands.thing != null:
		hands_do = "click a rack  put it in"
	var lands: String = "B  on the %s" % MixerRacks.LANDS[racks.lands].to_lower()
	var going: String = "Space  switch" if racks.queued < 0 else "Space  call it off"
	var auto: String = "      Enter  auto" if not racks.auto else ""
	return (
		"%s      %s      %s%s      A-K  mute (Shift: the next rack)      1-0  effects      %s"
		% [hands_do, going, lands, auto, view]
	)


## A cartridge carried up comes along into the hands.
func takes_from_hands(thing: Thing) -> bool:
	var cartridge: CartridgeThing = thing as CartridgeThing
	return cartridge != null and not cartridge.is_blank()


func enter(player: Player, rig: CameraRig) -> void:
	var carried: CartridgeThing = player.grabber.held as CartridgeThing
	if carried != null:
		player.grabber.forget()
	super(player, rig)
	if carried != null:
		in_hands.take(carried)


func leave(player: Player, rig: CameraRig) -> void:
	super(player, rig)
	var held: CartridgeThing = in_hands.release()
	if held == null:
		return
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * 0.5 + Vector3(0.0, 0.9, 0.0)
	held.global_transform = Transform3D(facing, at)
	_giving = held
	player.grabber.reach_for(held)


## Round the desk, on any side, near enough to reach its mouths.
func in_range(spot: Vector3) -> bool:
	var at: Vector3 = to_local(spot)
	return (
		absf(at.x) < MixerBody.WIDTH / 2.0 + REACH_ACROSS
		and at.z > -MixerBody.DEPTH / 2.0 - REACH_FRONT
		and at.z < MixerBody.LEDGE.end.y + REACH_BEHIND
		and absf(at.y) < 1.0
	)


## How far the player is from it: from the nearest edge of the desk.
func how_far(spot: Vector3) -> float:
	var at: Vector3 = to_local(spot)
	var across: float = maxf(absf(at.x) - MixerBody.WIDTH / 2.0, 0.0)
	var along: float = maxf(absf(at.z) - MixerBody.DEPTH / 2.0, 0.0)
	return Vector2(across, along).length()


## The mouth a cartridge let go of is on its way into, or null.
func sending(thing: CartridgeThing) -> MixerMouth:
	return _sent.get(thing, null)


## The mouth of a track in a rack.
func mouth(rack: int, strip: int) -> MixerMouth:
	return mouths[rack][strip]


## Fill both racks with found cartridges off the shelf (for looking at it
## and hearing it; the game starts with the song's racks): rack 1 a house
## groove of drums, bass and keys, rack 2 other drums and bass, more keys on
## the second keyboard and a lead.
func fill_demo(things: Cartridges) -> void:
	var demo: Array[Array] = [
		[0, 0, "Four to the floor"],
		[0, 2, "Organ donor"],
		[0, 4, "Night drive Rhodes"],
		[1, 0, "Garage skip"],
		[1, 2, "Offbeat sub"],
		[1, 5, "Chord memory stabs"],
		[1, 6, "Marimba steps"],
	]
	for entry: Array in demo:
		for thing: CartridgeThing in things.named(entry[2]):
			if thing.slot == null and not thing.held:
				mouths[entry[0]][entry[1]].insert(thing)
				break


## The strip parameter of a track by its last word: `fader`, `mute`,
## `filter`, `echo`, `space`.
static func strip_param(strip: int, word: String) -> String:
	return "%s_%s" % [Song.strips()[strip], word]


# --- the parts ---


func _build_strips() -> void:
	for strip: int in 8:
		var x: float = MixerBody.strip_x(strip)
		var tint: Color = music.song.tracks[music.song.strip_tracks(strip)[0]].color
		for knob: Array in [
			["filter", MixerBody.FILTER_Z], ["echo", MixerBody.ECHO_Z], ["space", MixerBody.SPACE_Z]
		]:
			var made: GearKnob = GearKnob.new("%s:%d" % [knob[0], strip], MixerBody.KNOB_RADIUS)
			var param: String = strip_param(strip, knob[0])
			made.dial = ParamDial.new(music.param_info(param), SongPlayer.GLOBAL, music)
			made.tint = tint
			add_part(made, self, Vector3(x, MixerBody.STRIPS_TOP, knob[1]))
		var fader: MixerFader = MixerFader.new(
			"fader:%d" % strip, MixerBody.FADER_Z.y - MixerBody.FADER_Z.x
		)
		fader.dial = ParamDial.new(
			music.param_info(strip_param(strip, "fader")), SongPlayer.GLOBAL, music
		)
		fader.tint = tint
		add_part(fader, self, Vector3(x, MixerBody.STRIPS_TOP, MixerBody.FADER_Z.y))


func _build_ledge() -> void:
	var switch: MixerSwitch = MixerSwitch.new("switch", MixerBody.SWITCH_TRAVEL)
	add_part(switch, self, Vector3(0.0, MixerBody.LEDGE_Y, MixerBody.SWITCH_Z))
	body.switch_cap = switch
	var size: Vector3 = Vector3(0.11, 0.02, 0.07)
	add_part(
		GearButton.new("lands", size, "BAR", 0.016), self, Vector3(-0.56, MixerBody.LEDGE_Y, 0.66)
	)
	add_part(
		GearButton.new("auto", size, "AUTO", 0.016), self, Vector3(0.56, MixerBody.LEDGE_Y, 0.66)
	)
	for index: int in FX.size():
		var pad: GearButton = GearButton.new(
			"fx:%d" % index, FX_PAD, Deck.label_of(FX[index]).to_upper(), 0.02
		)
		var x: float = (index - (FX.size() - 1) / 2.0) * (FX_PAD.x + 0.025)
		add_part(pad, self, Vector3(x, MixerBody.LEDGE_Y, MixerBody.FX_Z))


func _press(pressed: GearPart) -> void:
	match pressed.kind:
		&"switch":
			racks.switch()
		&"lands":
			_next_lands()
		&"fx":
			if _deck != null:
				_deck.hold(FX[pressed.index], self)
		&"auto":
			racks.resume()
		&"mute":
			racks.toggle_mute(pressed.index, pressed.second)
		&"mouth":
			_mouth_clicked(pressed.index, pressed.second)


## A MUTE on the deck behind a mouth of the row in front is what was
## pointed at when it is under the pointer at all: a mouth's room for the
## cartridge standing in it reaches up over the MUTE behind.
func part_at(screen: Vector2) -> GearPart:
	var found: GearPart = super(screen)
	if found == null or found.kind != &"mouth":
		return found
	var camera: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = camera.project_ray_origin(screen)
	var direction: Vector3 = camera.project_ray_normal(screen)
	for rack: int in MixerRacks.RACKS:
		for strip: int in MixerRacks.KINDS.size():
			var mute: GearPart = part("mute:%d:%d" % [rack, strip])
			if mute.ray_distance(from, direction) < INF:
				return mute
	return found


func _release(released: GearPart) -> void:
	if released.kind == &"fx" and _deck != null:
		_deck.let_go(FX[released.index], self)


## BAR, PHRASE, NOW, and round.
func _next_lands() -> void:
	racks.lands = (racks.lands + 1) % MixerRacks.LANDS.size()
	(part("lands") as GearButton).relabel(MixerRacks.LANDS[racks.lands])


func _drag(held: GearPart, by: Vector2, fine: bool) -> bool:
	var fader: MixerFader = held as MixerFader
	if fader == null or fader.dial == null:
		return false
	fader.dial.turn(-by.y * DRAG_TRAVEL * (Dial.FINE if fine else 1.0))
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	var fader: MixerFader = over as MixerFader
	if fader != null and fader.dial != null:
		fader.dial.turn(notches * FADER_NOTCH * (Dial.FINE if fine else 1.0))
		return
	super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	match key.physical_keycode:
		KEY_SPACE:
			racks.switch()
			poke(part("switch"))
			return true
		KEY_B:
			_next_lands()
			poke(part("lands"))
			return true
		KEY_ENTER, KEY_KP_ENTER:
			racks.resume()
			poke(part("auto"))
			return true
	var strip: int = MUTE_KEYS.find(key.physical_keycode)
	if strip >= 0:
		var rack: int = racks.cued() if shift or key.shift_pressed else racks.playing()
		racks.toggle_mute(rack, strip)
		poke(part("mute:%d:%d" % [rack, strip]))
		return true
	return false


## A click on a mouth: the cartridge in the hands goes into its own track
## in that rack (whatever was there comes into the hands), or with empty
## hands the cartridge clicked on comes out into them.
func _mouth_clicked(rack: int, strip: int) -> void:
	var carried: CartridgeThing = in_hands.thing
	if carried == null:
		var docked: CartridgeThing = mouths[rack][strip].docked
		if docked != null:
			mouths[rack][strip].let_out(docked)
			in_hands.take(docked)
		return
	var into: MixerMouth = _own_mouth(carried, rack, strip)
	var out: CartridgeThing = into.docked
	if out != null:
		into.let_out(out)
	in_hands.release()
	_send(carried, into)
	into.catch(carried)
	if out != null:
		in_hands.take(out)


## For a cartridge, the mouth of its own track in a rack: the one at
## `near_strip` if that is one, else the nearer of the two of its kind.
func _own_mouth(thing: CartridgeThing, rack: int, near_strip: int) -> MixerMouth:
	if thing.is_blank() or MixerRacks.KINDS[near_strip] == thing.cartridge.kind:
		return mouths[rack][near_strip]
	var x: float = mouths[rack][near_strip].position.x
	var best: MixerMouth = mouths[rack][near_strip]
	var nearest: float = INF
	for strip: int in MixerRacks.KINDS.size():
		if MixerRacks.KINDS[strip] != thing.cartridge.kind:
			continue
		var away: float = absf(mouths[rack][strip].position.x - x)
		if away < nearest:
			nearest = away
			best = mouths[rack][strip]
	return best


func _send(thing: CartridgeThing, into: MixerMouth) -> void:
	_sent[thing] = into
	_sent_at[thing] = Time.get_ticks_msec()


# --- the hands on foot ---


## Which mouth what the player carries would go into: held right over one,
## that one; else its own track's in the rack it is held over, the nearer
## of the two.
func _aim() -> void:
	aimed = null
	var held: CartridgeThing = _player.grabber.held as CartridgeThing
	if held == null or not is_instance_valid(held) or _player.seated:
		return
	if not in_range(_player.global_position):
		return
	var at: Vector3 = to_local(held.center())
	var rack: int = MixerBody.rack_at(at.x)
	var nearest: float = INF
	var under: MixerMouth = null
	for strip: int in MixerRacks.KINDS.size():
		var spot: Vector3 = mouths[rack][strip].position
		var away: float = Vector2(at.x - spot.x, at.z - spot.z).length()
		if away < nearest:
			nearest = away
			under = mouths[rack][strip]
	if nearest < RIGHT_OVER or held.is_blank():
		aimed = under
		return
	var strip_near: int = under.strip
	aimed = _own_mouth(held, rack, strip_near)


func _on_released(thing: Thing, way: Grabber.Way) -> void:
	var cartridge: CartridgeThing = thing as CartridgeThing
	if cartridge == null or way == Grabber.Way.TOSS_BACK or aimed == null:
		return
	_send(cartridge, aimed)


## Working the mixer, the mouth the pointer is over: for the cartridge in
## the hands, its own track's in that rack.
func _aim_by_pointer() -> void:
	aimed = null
	var over: GearPart = hovered
	if over == null or over.kind != &"mouth":
		return
	var carried: CartridgeThing = in_hands.thing
	if carried == null:
		aimed = mouths[over.index][over.second]
		return
	aimed = _own_mouth(carried, over.index, over.second)


func _on_grabbed(thing: Thing) -> void:
	if thing == _giving:
		_giving = null


# --- what goes in and out ---


func _on_went_in(thing: CartridgeThing) -> void:
	_sent.erase(thing)
	_sent_at.erase(thing)
	var into: MixerMouth = thing.slot as MixerMouth
	if into == null or thing.cartridge == null:
		return
	body.flash(into.rack, into.strip)
	racks.put_in(into.rack, into.strip, thing.cartridge)


func _on_came_out(_thing: CartridgeThing, from: MixerMouth) -> void:
	# A new one knocking it out takes its place: not the track going quiet.
	if _ejecting or from.is_taking():
		return
	racks.pull_out(from.rack, from.strip)


## A rack holds another section now: what was in its mouths is put out.
func _on_refilled(rack: int) -> void:
	_ejecting = true
	for mouth_of: MixerMouth in mouths[rack]:
		mouth_of.eject()
	_ejecting = false


func _on_emptied() -> void:
	for rack: int in MixerRacks.RACKS:
		_on_refilled(rack)


## The spin-back drops the song again: from the top of the section playing,
## not from the song's top.
func _on_starting_again() -> void:
	music.jump_to(music.entry)


# --- how it looks ---


func _light_buttons() -> void:
	var lands: GearButton = part("lands") as GearButton
	var tints: Array[Color] = [MixerBody.GOLD, MixerBody.CUED, Gear.WARN]
	lands.light(tints[racks.lands], 1.3)
	var auto: GearButton = part("auto") as GearButton
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
	auto.light(Gear.GO, (1.2 + breath) if racks.auto else 0.15)
	for rack: int in MixerRacks.RACKS:
		for strip: int in MixerRacks.KINDS.size():
			var muted: bool = racks.is_muted(rack, strip)
			var button: GearButton = part("mute:%d:%d" % [rack, strip]) as GearButton
			button.light(MixerBody.RED, 2.2 if muted else 0.1)
	for index: int in FX.size():
		var held: bool = _deck != null and _deck.is_held(FX[index])
		var pad: GearButton = part("fx:%d" % index) as GearButton
		pad.light(Deck.color_of(FX[index]), 2.6 if held else 0.45)


## Light strips on the stand's floor from each strip to its instrument.
func _lay_cables() -> void:
	var places: Array[Vector3] = [
		PartyRoom.DRUMS_AT[0],
		PartyRoom.DRUMS_AT[1],
		PartyRoom.BASS_AT[0],
		PartyRoom.BASS_AT[1],
		PartyRoom.KEYS_AT[0],
		PartyRoom.KEYS_AT[1],
		PartyRoom.LEAD_AT[0],
		PartyRoom.LEAD_AT[1],
	]
	for strip: int in places.size():
		var to: Vector3 = to_local(places[strip])
		var side: float = signf(to.x)
		var from: Vector3 = Vector3(
			side * (MixerBody.WIDTH / 2.0 + 0.05), 0.0, (strip % 2 - 0.5) * 0.3
		)
		var back: Vector3 = (to - from).normalized() * 0.7
		body.add_cable(from, to - back)


func _build_ghost() -> void:
	_ghost_paint = StandardMaterial3D.new()
	_ghost_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost = MeshInstance3D.new()
	_ghost.material_override = _ghost_paint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)


## Show the cartridge being carried, ghostly, standing in the mouth it would
## go into.
func _light_ghost() -> void:
	var held: CartridgeThing = null
	if aimed != null and _player != null:
		held = in_hands.thing if focused else _player.grabber.held as CartridgeThing
	var shows: bool = held != null and is_instance_valid(held) and aimed.accepts(held)
	_ghost.visible = shows
	if not shows:
		return
	var tint: Color = CartridgeKinds.color_of(held.cartridge.kind).lerp(Color.WHITE, 0.5)
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	_ghost_paint.albedo_color = Color(tint.r, tint.g, tint.b, 0.25 + 0.3 * breath)
	_ghost.mesh = held.kind.mesh
	var sunk: float = -GearSlot.SINK - held.kind.bounds.position.y
	_ghost.global_transform = (
		aimed.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, sunk, 0.0))
	)
