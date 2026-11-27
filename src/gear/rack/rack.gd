class_name Rack
extends Instrument
## The rack (iteration 5, package F): a cabinet on the DJ stand where the
## song is built from cartridges. A shelf for each of the party's
## instruments (the drum machine at the bottom, then the bass, the keys and
## the lead keyboards), a slot in each for every section of the song, eight
## across, left to right. Playing, it pours each section into the
## instruments on its bar line (`RackTransport`), lights what plays, and
## the song goes on from section to section and round again.
##
## On foot. A cartridge carried up to it goes into the slot of its own row
## (the drums' shelf for drums...) in the section the player stands in
## front of: that slot lights and shows the cartridge in it, ghostly, before
## it is let go of, and let go of (dropped, put down, thrown) it is slammed
## in there (`RackSlot`). One that is in a slot is grabbed out by looking at
## it: of the cartridges in front of the player, the one nearest the middle
## of the picture. Jumping on the pedal in front of its left wing starts the
## song and stops it.
##
## Focused (E), the camera stands back and shows the whole rack, and the
## pointer reaches every slot: a click on a cartridge takes it out into the
## hands (`RackHold`), a click on a section puts the one in the hands into
## its own row there (one already there comes into the hands instead), and a
## cartridge carried up to the rack comes along into the hands; leaving, the
## player has it over their head again. PLAY (Space), a section's number to
## go there on the next bar line (or the number keys 1 to 8), LOOP to keep
## the section going round (L), each section's length in bars (1, 2, 4, 8,
## 16), and under every slot a STOP that makes that part silent from that
## section on. Tab looks at the party.
##
## What an empty slot means, and the rest of how it plays: `RackSong` and
## `RackTransport`. The rack remembers what is in it (`save_path`).
##
## Docs: "As built by package F" in docs/specs/05-cartridges.md.

const NAME: String = "rack"
## Where the rack's song is kept between games.
const USER_FILE: String = "user://rack.json"
## How far in front of the rack the player works it on foot, in metres from
## the front of its shelves.
const IN_FRONT: Vector2 = Vector2(0.1, 2.6)
## How far from where the player looks a cartridge in it may be and still be
## the one grabbed.
const LOOK_SLACK: float = 0.36
## How far to either side of the player a cartridge in it may be grabbed.
const ARM: float = 1.3
## What the pointer finds of a slot: the cartridge standing in it, and the
## space it stands in.
const SLOT_HIT: AABB = AABB(Vector3(-0.2, -0.01, -0.16), Vector3(0.4, 0.3, 0.24))

## Where the arrangement is kept: the player's own folder, unless a test
## says otherwise. Empty: it is neither read nor written (screenshot runs,
## headless games).
static var save_path: String = USER_FILE

var song: RackSong
var transport: RackTransport
var body: RackBody
## Every slot, row by row.
var slots: Array[RackSlot] = []
## The slot what the player carries would go into if they let go now (or,
## working the rack, click), or null.
var aimed: RackSlot = null
## The cartridge in the hands while the player works the rack.
var in_hands: RackHold

var _player: Player = null
var _cartridges: Cartridges = null
## Where each cartridge let go of near it is going, and since when.
var _sent: Dictionary[CartridgeThing, RackSlot] = {}
var _sent_at: Dictionary[CartridgeThing, int] = {}
var _ghost: MeshInstance3D
var _ghost_paint: StandardMaterial3D
var _was_grounded: bool = true
var _loading: bool = false
## A cartridge handed back to the player as they leave, until they hold it.
var _giving: CartridgeThing = null


func _init() -> void:
	super()
	gear_name = NAME
	name = "Rack"
	if (DevCapture.active or DisplayServer.get_name() == "headless") and save_path == USER_FILE:
		save_path = ""
	stand_at = Vector3(0.0, 0.0, RackBody.FRONT_Z + 0.95)
	exit_at = Vector3(0.0, 0.0, RackBody.FRONT_Z + 1.4)
	# Back from it, the whole rack in the picture, held fairly steady.
	close_view = View.new(Vector3(0.0, 1.5, 3.35), Vector3(0.0, 1.27, 0.0), 45.0, 0.7)
	# Tab: turned round, over the stand at the party.
	room_view = View.new(Vector3(0.6, 2.1, 1.6), Vector3(7.0, -0.6, 13.0), 62.0, 0.0)
	song = RackSong.new()
	body = RackBody.new(self)
	add_child(body)
	for row: int in RackSong.ROWS.size():
		for column: int in RackSong.COLUMNS:
			var slot: RackSlot = RackSlot.new([RackSong.ROWS[row]], row, column)
			slot.rack = self
			slot.keeps = true
			slot.position = RackBody.slot_at(row, column)
			add_child(slot)
			slot.went_in.connect(_on_went_in)
			slot.came_out.connect(_on_came_out)
			song.slots[row][column] = slot
			slots.append(slot)
			var pointed: GearPart = GearPart.new()
			pointed.id = "slot:%d:%d" % [row, column]
			pointed.hit = SLOT_HIT
			pointed.touch = Vector3(0.0, 0.1, 0.04)
			add_part(pointed, self, slot.position)
	transport = RackTransport.new(music, song)
	add_child(transport)
	hands = GearHands.new(Vector3(-0.34, 0.5, 0.78), Vector3(0.34, 0.5, 0.78))
	hands.visible = false
	add_child(hands)
	in_hands = RackHold.new(self)
	add_child(in_hands)
	_build_ghost()


## Join the game: the player whose hands put cartridges in and take them
## out, the cartridges (to find the ones the rack kept last time), and the
## laptop's effects (to hear of the spin-back).
func join(game_player: Player, things: Cartridges, effects: Deck) -> void:
	_player = game_player
	_cartridges = things
	_player.grabber.released.connect(_on_released)
	_player.grabber.grabbed.connect(_on_grabbed)
	_player.grabber.prefer = _preferred
	if effects != null:
		effects.restarting.connect(transport.dropping)
	_load()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	if focused:
		_aim_by_pointer()
	else:
		_aim()
	_stomp()
	var now: int = Time.get_ticks_msec()
	for thing: CartridgeThing in _sent.keys():
		if now - _sent_at[thing] > int(Cartridges.FLIGHT * 1000.0):
			_sent.erase(thing)
			_sent_at.erase(thing)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	if _on_pedal():
		var does: String = "stop the song" if transport.playing else "play the song"
		return "Space on the pedal  %s      E  work the rack" % does
	return "E  work the rack"


func hint() -> String:
	var view: String = "Tab  look at the party"
	if looking_at_room:
		view = "Tab  back to the rack"
	var play: String = "Space  stop" if transport.playing else "Space  play"
	var hands_do: String = "click a cartridge  take it"
	if in_hands.thing != null:
		hands_do = "click a section  put it in"
	return (
		"%s      %s      1-8  go to a section      L  loop      %s      Esc  leave"
		% [hands_do, play, view]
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
	# Back over the player's head: in front of their chest, for the hands to
	# take at once.
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * 0.5 + Vector3(0.0, 0.9, 0.0)
	held.global_transform = Transform3D(facing, at)
	_giving = held
	player.grabber.grab()


## In front of it, anywhere along it.
func in_range(spot: Vector3) -> bool:
	var at: Vector3 = to_local(spot)
	return (
		at.z > IN_FRONT.x
		and at.z < IN_FRONT.y
		and absf(at.x) < RackBody.WIDTH / 2.0 + 0.3
		and absf(at.y) < 1.0
	)


## How far the player is from it: from the front of its shelves, wherever
## along it they stand.
func how_far(spot: Vector3) -> float:
	var at: Vector3 = to_local(spot)
	var along: float = clampf(at.x, -RackBody.WIDTH / 2.0, RackBody.WIDTH / 2.0)
	return Vector2(at.x - along, at.z - RackBody.FRONT_Z).length()


## The slot a cartridge let go of is on its way into, or null.
func sending(thing: CartridgeThing) -> RackSlot:
	return _sent.get(thing, null)


## Keep what is in it, if it is kept anywhere.
func save() -> void:
	if _loading or save_path.is_empty():
		return
	if Song.write_text(save_path, song.to_text()) != OK:
		push_warning("could not write the rack to %s" % save_path)


## The rack's song as a song of sections, for `tools/render.sh`: see
## `RackSong.sections_text`.
func sections_text() -> String:
	return song.sections_text(music.song, CartridgeSlot.new(music))


## Fill it with a small song made of found cartridges (for looking at it
## and hearing it; the game starts with it empty): an intro of drums, the
## bass coming in, everything, a breakdown, and a drop with other drums.
## The cartridges come off the shelf.
func fill_demo() -> void:
	var demo: Array[Array] = [
		[0, "Minimal tick"],
		[1, "Organ donor"],
		[2, "Four to the floor"],
		[2, "Midnight pads"],
		[2, "Marimba steps"],
		[4, "Garage skip"],
		[4, "Offbeat sub"],
		[4, "Chord memory stabs"],
	]
	_loading = true
	for entry: Array in demo:
		for thing: CartridgeThing in _cartridges.named(entry[1]):
			var row: int = RackSong.row_of(thing.cartridge)
			if thing.slot == null and not thing.held and row >= 0:
				song.slots[row][entry[0]].insert(thing)
				break
	for row: int in [0, 1]:
		song.set_stop(row, 3, true)
	for column: int in RackSong.COLUMNS:
		song.bars[column] = [4, 4, 8, 4, 8, 8, 8, 8][column]
	_loading = false
	save()


# --- the parts ---


func _press(pressed: GearPart) -> void:
	match pressed.kind:
		&"play":
			transport.toggle()
		&"loop":
			transport.looping = not transport.looping
		&"section":
			transport.launch(pressed.index)
		&"bars":
			song.bars[pressed.index] = pressed.second
			save()
		&"stop":
			_toggle_stop(pressed.index, pressed.second)
		&"slot":
			_slot_clicked(pressed.index, pressed.second)


## A click on a slot: the cartridge in the hands goes into its own row in
## that section (and whatever was there comes into the hands), or with empty
## hands the cartridge clicked on comes out into them.
func _slot_clicked(row: int, column: int) -> void:
	var carried: CartridgeThing = in_hands.thing
	if carried == null:
		var docked: CartridgeThing = song.thing(row, column)
		if docked != null:
			song.slots[row][column].let_out(docked)
			in_hands.take(docked)
		return
	var into: RackSlot = song.slots[RackSong.row_of(carried.cartridge)][column]
	var out: CartridgeThing = into.docked
	if out != null:
		into.let_out(out)
	in_hands.release()
	_sent[carried] = into
	_sent_at[carried] = Time.get_ticks_msec()
	into.catch(carried)
	if out != null:
		in_hands.take(out)


func _key(event: InputEvent) -> bool:
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		transport.toggle()
		poke(part("play"))
		return true
	for column: int in RackSong.COLUMNS:
		if event.is_action_pressed(Controls.TRACKS[column]):
			transport.launch(column)
			poke(part("section:%d" % column))
			return true
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_L:
		transport.looping = not transport.looping
		poke(part("loop"))
		return true
	return false


## A part stops in a section, or goes on again. Not where a cartridge is:
## the slot flashes red.
func _toggle_stop(row: int, column: int) -> void:
	var slot: RackSlot = song.slots[row][column]
	if slot.docked != null:
		slot.refused_at = Time.get_ticks_msec()
		return
	song.set_stop(row, column, not song.is_stopped(row, column))
	save()


# --- the hands on foot ---


## Which slot what the player carries would go into: its own row, in the
## section it is held over.
func _aim() -> void:
	aimed = null
	var held: CartridgeThing = _player.grabber.held as CartridgeThing
	if held == null or not is_instance_valid(held) or held.is_blank() or _player.seated:
		return
	var row: int = RackSong.row_of(held.cartridge)
	var standing: Vector3 = to_local(_player.global_position)
	if row < 0 or standing.z < IN_FRONT.x or standing.z > IN_FRONT.y:
		return
	var column: int = RackBody.column_at(to_local(held.center()).x)
	if column >= 0:
		aimed = song.slots[row][column]


func _on_released(thing: Thing, way: Grabber.Way) -> void:
	var cartridge: CartridgeThing = thing as CartridgeThing
	if cartridge == null or way == Grabber.Way.TOSS_BACK:
		return
	if aimed != null and aimed.accepts(cartridge):
		_sent[cartridge] = aimed
		_sent_at[cartridge] = Time.get_ticks_msec()


## Working the rack, the slot the pointer is over: for the cartridge in the
## hands, its own row's slot in that section.
func _aim_by_pointer() -> void:
	aimed = null
	var over: GearPart = hovered
	if over == null or over.kind != &"slot":
		return
	var carried: CartridgeThing = in_hands.thing
	if carried == null:
		aimed = song.slots[over.index][over.second]
		return
	aimed = song.slots[RackSong.row_of(carried.cartridge)][over.second]


## What the hands would take from the rack: of the cartridges in it beside
## the player, the one nearest where the middle of the picture meets it. (Or
## the one handed back on leaving it.)
func _preferred() -> Thing:
	if _giving != null:
		if (
			is_instance_valid(_giving)
			and not _giving.held
			and _giving.global_position.distance_to(_player.global_position) < Grabber.REACH
		):
			return _giving
		_giving = null
	if _player.seated or _player.grabber.held != null:
		return null
	var standing: Vector3 = to_local(_player.global_position)
	if standing.z < IN_FRONT.x or standing.z > IN_FRONT.y:
		return null
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var from: Vector3 = to_local(camera.global_position)
	var ahead: Vector3 = global_transform.basis.inverse() * -camera.global_transform.basis.z
	if ahead.z > -0.01:
		return null
	var hit: Vector3 = from + ahead * ((RackBody.MOUTH_Z - from.z) / ahead.z)
	var best: CartridgeThing = null
	var nearest: float = LOOK_SLACK
	for slot: RackSlot in slots:
		if slot.docked == null or absf(slot.position.x - standing.x) > ARM:
			continue
		var middle: Vector3 = slot.position + Vector3(0.0, 0.09, 0.0)
		var gap: float = Vector2(middle.x - hit.x, middle.y - hit.y).length()
		if gap < nearest:
			nearest = gap
			best = slot.docked
	return best


## Landing on the pedal from a jump starts the song, or stops it.
func _stomp() -> void:
	var grounded: bool = _player.is_on_floor()
	if grounded and not _was_grounded and not _player.seated and _on_pedal():
		transport.toggle()
	_was_grounded = grounded


func _on_pedal() -> bool:
	return _player != null and RackBody.on_pedal(to_local(_player.global_position))


func _on_went_in(thing: CartridgeThing) -> void:
	_sent.erase(thing)
	_sent_at.erase(thing)
	var slot: RackSlot = thing.slot as RackSlot
	if slot != null:
		song.set_stop(slot.row, slot.column, false)
	save()


func _on_came_out(_thing: CartridgeThing) -> void:
	save()


func _on_grabbed(thing: Thing) -> void:
	if thing == _giving:
		_giving = null


# --- the ghost of where it goes ---


func _build_ghost() -> void:
	_ghost_paint = StandardMaterial3D.new()
	_ghost_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_paint.no_depth_test = false
	_ghost = MeshInstance3D.new()
	_ghost.material_override = _ghost_paint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)


## Show the cartridge being carried, ghostly, standing in the slot it would
## go into. Called by the body as it lights up.
func light_ghost() -> void:
	var held: CartridgeThing = null
	if aimed != null and _player != null:
		held = in_hands.thing if focused else _player.grabber.held as CartridgeThing
	_ghost.visible = held != null
	if held == null:
		return
	var tint: Color = CartridgeKinds.color_of(held.cartridge.kind).lerp(Color.WHITE, 0.5)
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	_ghost_paint.albedo_color = Color(tint.r, tint.g, tint.b, 0.25 + 0.25 * breath)
	_ghost.mesh = held.kind.mesh
	var sunk: float = -GearSlot.SINK - held.kind.bounds.position.y
	_ghost.global_transform = (
		aimed.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, sunk, 0.0))
	)


# --- keeping it ---


func _load() -> void:
	if save_path.is_empty() or not FileAccess.file_exists(save_path) or _cartridges == null:
		return
	_loading = true
	if not song.read(FileAccess.get_file_as_string(save_path), _place_saved):
		push_warning("%s is not a rack's song" % save_path)
	_loading = false


## A cartridge the rack held last time, off the shelf and into its slot.
func _place_saved(row: int, column: int, path: String) -> void:
	for thing: CartridgeThing in _cartridges.pool.cartridges():
		if thing.cartridge != null and thing.cartridge.path == path and thing.slot == null:
			song.slots[row][column].insert(thing)
			return
