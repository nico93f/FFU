class_name ShelfFocus
extends Focusable
## Looking through the cartridges on a bay of the library in the studio
## (`CartridgeLibrary`), the way an instrument is played: walk up to a bay,
## E, and the camera stands back from it with every board in the picture,
## top to bottom, and the pointer works the cartridges where they stand
## (`CartridgePointer`). The one the
## pointer is on tips out towards you, lit up, and after a moment plays
## (`CartridgePreview.pointed`) and dances to itself; moving off it stops
## it. A click takes it: the player is back on their feet in front of it,
## their arms shoot out and whip it up over their head (`Grabber.reach_for`),
## where it goes on playing, as one grabbed does.
##
## Brought to the shelf, a cartridge stays in the hands, at the bottom of the
## picture, and where it goes is outlined on the shelf (its own place, or the
## first free one in the player's own bay); a click anywhere puts it there, and the
## player can go on looking. Leaving with it, it goes back up over the head.
## With nothing pointed at, the one in the hands plays.
##
## The node stands at the point of the front of the bay nearest the player
## and follows them along the library while they walk: that is how near
## `Main` finds it, and where the player glances. The bay it is at is
## `shelf`, and while looking it stays the one looked through.
##
## Tools and tests: `shelf/cart:B:I` is the cartridge on board B of the bay
## looked through (0 the bottom one up to 5), the I-th from the left as the
## player faces it, from 0; `shelf/home` is where the one in the hands goes.
## `point_of(id)` says where it is on the screen.

## Done with the player: a cartridge was taken. `Main` leaves the shelf.
signal done

## The view: the camera this far out from the front of the bay, this high
## (a head's height, looking down a little), this far along it to the right
## of the middle (so the boards are seen a little from the side, as standing
## in the room), looking at this height on the cartridges' faces, with this
## lens.
const VIEW_OUT: float = 2.0
const VIEW_HEIGHT: float = 1.42
const VIEW_ACROSS: float = 0.15
const VIEW_AT: float = 1.22
const LENS: float = 65.0
## Where the player stands while looking, out from the middle of the front;
## and to take one, out from its front.
const STAND_OUT: float = 0.9
const TAKE_OUT: float = 0.72
## How far out from the front of the shelf the player may be to look through
## it, and past its ends.
const REACH_OUT: float = 1.7
const REACH_PAST: float = 0.4
## How much further than it is the library counts, against other gear.
const GIVE_WAY: float = 0.3
## The one in the hands: where it is held, in the camera's space, and how
## far it leans back.
const HELD_AT: Vector3 = Vector3(0.0, -0.38, -1.0)
const HELD_LEAN: float = 0.08
const HAND_RADIUS: float = 0.045
## Putting one back: out in front of its place, then in.
const TO_FRONT_TIME: float = 0.2
const IN_TIME: float = 0.08
const FRONT_OF_PLACE: float = 0.3
## How long a cartridge being taken keeps playing as the one pointed at,
## until it is in the hands.
const TAKE_TIME: float = 1.0

## What tests and screenshot runs call it.
var gear_name: String = "shelf"
var focused: bool = false
var library: CartridgeLibrary
## The bay nearest the player, or the one looked through.
var shelf: CartridgeShelf
var cartridges: Cartridges
var pointer: CartridgePointer
## The cartridge brought to the shelf, in the hands, or null.
var in_hand: CartridgeThing = null
## Where it would go.
var place: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)

var _player: Player = null
var _rig: CameraRig = null
## The one being taken, while the arms reach for it.
var _taking: CartridgeThing = null
var _taking_for: float = 0.0
## The one going back to its place, how far it is, and from where.
var _going: CartridgeThing = null
var _going_for: float = 0.0
var _going_from: Transform3D
## The button is down, and on what.
var _pressed: bool = false
var _pressed_on: CartridgeThing = null
var _hands: Array[MeshInstance3D] = []
## Where the one in the hands goes, outlined.
var _ghost: MeshInstance3D
var _ghost_paint: ShaderMaterial
var _clock: float = 0.0


func _init(on: CartridgeLibrary, of: Cartridges) -> void:
	name = "Shelf"
	library = on
	shelf = on.bays[0]
	cartridges = of
	_player = of.player
	reach = REACH_OUT
	add_to_group(Instrument.CAPTURE_GROUP)
	pointer = CartridgePointer.new()
	pointer.candidates = on_shelf
	pointer.preview = of.preview
	var skin: StandardMaterial3D = Shapes.paint(PlayerBody.SKIN, GearHands.SKIN_GLOW, 0.6)
	for side: int in 2:
		var hand: MeshInstance3D = Shapes.sphere(HAND_RADIUS, skin)
		hand.top_level = true
		hand.visible = false
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hands.append(hand)
		add_child(hand)
	_ghost_paint = ShaderMaterial.new()
	_ghost_paint.shader = Grabber.OUTLINE
	_ghost_paint.set_shader_parameter("colour", Color(0.55, 1.0, 0.85))
	_ghost_paint.set_shader_parameter("width", 0.006)
	_ghost = MeshInstance3D.new()
	_ghost.material_override = _ghost_paint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)


func _exit_tree() -> void:
	if pointer != null and is_instance_valid(pointer):
		pointer.put_away()


func _process(delta: float) -> void:
	_clock += delta
	if not focused:
		_follow_the_player()
		_finish_taking(delta)
		return
	if _going != null:
		_put_on(delta)
	if in_hand != null:
		_hold(in_hand)
	var hear: Cartridge = pointer.heard()
	if hear == null and in_hand != null and pointer.pointed == null:
		hear = in_hand.cartridge
	cartridges.preview.pointed = hear
	if _ghost.visible:
		_ghost_paint.set_shader_parameter("brightness", 1.6 + 0.8 * sin(_clock * 7.0))


func _unhandled_input(event: InputEvent) -> void:
	if not focused:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		# The right button looks around: that is the camera's.
		if not motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			pointer.point(motion.position)
		return
	# A click is decided when the button comes up, on what it went down on.
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	pointer.point(button.position)
	var under: CartridgeThing = pointer.under(button.position)
	if button.pressed:
		_pressed = true
		_pressed_on = under
	elif _pressed:
		_pressed = false
		if under == _pressed_on:
			_click(under)
	get_viewport().set_input_as_handled()


# --- as gear ---


func in_range(spot: Vector3) -> bool:
	var bay: CartridgeShelf = shelf if focused else library.nearest_bay(spot)
	var at: Vector3 = bay.to_local_space(spot)
	return (
		at.x > bay.back_x
		and at.x < CartridgeShelf.DEEP + REACH_OUT
		and at.z > bay.from_z - REACH_PAST
		and at.z < bay.to_z + REACH_PAST
		and at.y < 1.0
	)


## The library runs along both walls, past instruments: a piece of gear
## about as near as the library wins (the back row's ends stand by it).
func how_far(spot: Vector3) -> float:
	return library.nearest_bay(spot).distance_to(spot) + GIVE_WAY


func prompt() -> String:
	if _player != null and is_instance_valid(_player.grabber.held):
		if _player.grabber.held is CartridgeThing:
			return "E  put it back on the shelf"
	return "E  look through the cartridges: %s" % shelf.title


func hint() -> String:
	var words: PackedStringArray = PackedStringArray()
	var over: CartridgeThing = pointer.pointed
	if over != null and over.cartridge != null:
		var playing: String = "   playing" if cartridges.preview.plays(over.cartridge) else ""
		words.append(
			"%s   %s%s" % [over.cartridge.name, CartridgeLabels.info_of(over.cartridge), playing]
		)
	elif over != null:
		words.append("an empty cartridge")
	if in_hand != null:
		words.append("click  put %s back" % in_hand.called().trim_prefix("the "))
		words.append("E  leave with it")
	elif over != null:
		words.append("click  take it")
		words.append("E  leave")
	else:
		words.append("point at a cartridge to hear it      click  take it")
		words.append("E  leave")
	return "      ".join(words)


func takes_from_hands(held: Thing) -> bool:
	return held is CartridgeThing


func enter(player: Player, rig: CameraRig) -> void:
	focused = true
	_player = player
	_rig = rig
	_pressed = false
	pointer.camera = rig.camera
	var held: Variant = player.grabber.held
	if is_instance_valid(held) and held is CartridgeThing:
		# Out of the grabber's hands into these: still frozen, still held,
		# but nothing bumps into it while it is at the bottom of the picture.
		in_hand = held
		player.grabber.forget()
		in_hand.collision_layer = 0
		place = _place_for(in_hand)
		_ghost.mesh = in_hand.kind.mesh
		_ghost.visible = place.origin.is_finite()
		if _ghost.visible:
			_ghost.global_transform = place
	var stand: Vector3 = shelf.middle() + shelf.out() * STAND_OUT
	player.sit(Transform3D(Basis(Vector3.UP, shelf.facing_yaw()), stand), false)
	# The view is the player's own: they are not in it.
	player.body.visible = false
	rig.enter_seated(_view(), LENS, 1.0)
	cartridges.preview.keep = true
	cartridges.labels.refresh()


func leave(player: Player, rig: CameraRig) -> void:
	pointer.put_away()
	if _going != null:
		_land(_going)
	var facing: float = shelf.facing_yaw()
	var stand: Vector3 = shelf.middle() + shelf.out() * STAND_OUT
	if _taking != null:
		var along: float = _along(shelf.to_local_space(_taking.global_position).z)
		stand = shelf.to_room(Vector3(CartridgeShelf.DEEP + TAKE_OUT, 0.0, along))
	player.stand(stand)
	player.body.visible = true
	rig.enter_follow(facing)
	cartridges.preview.keep = false
	if _taking != null:
		# It goes on playing while the arms reach for it, and then over the
		# head.
		cartridges.preview.pointed = _taking.cartridge
		_taking_for = 0.0
		player.grabber.reach_for(_taking)
	elif in_hand != null:
		var thing: CartridgeThing = in_hand
		in_hand = null
		thing.held = false
		player.grabber.reach_for(thing, true)
		cartridges.preview.pointed = null
	else:
		cartridges.preview.pointed = null
	for hand: MeshInstance3D in _hands:
		hand.visible = false
	_ghost.visible = false
	focused = false
	_rig = null


# --- what is on the shelf ---


## Every cartridge on the bay looked through that the pointer may choose:
## standing or lying on a board, in nobody's hands.
func on_shelf() -> Array[CartridgeThing]:
	var found: Array[CartridgeThing] = []
	for thing: CartridgeThing in cartridges.pool.cartridges():
		if not thing.is_inside_tree() or thing.held or thing.slot != null:
			continue
		if thing == in_hand or thing == _going:
			continue
		if shelf.board_of(thing.center()) >= 0:
			found.append(thing)
	return found


## The cartridges on one board, from the left as the player faces it.
func on_board(board: int) -> Array[CartridgeThing]:
	var found: Array[CartridgeThing] = []
	for thing: CartridgeThing in on_shelf():
		if shelf.board_of(thing.center()) == board:
			found.append(thing)
	var bay: CartridgeShelf = shelf
	found.sort_custom(
		func(a: CartridgeThing, b: CartridgeThing) -> bool:
			return bay.to_local_space(a.global_position).z > bay.to_local_space(b.global_position).z
	)
	return found


## The cartridge an id names (`cart:2:0`), or null.
func thing_of(id: String) -> CartridgeThing:
	var pieces: PackedStringArray = id.split(":")
	if pieces.size() != 3 or pieces[0] != "cart":
		return null
	var row: Array[CartridgeThing] = on_board(pieces[1].to_int())
	var index: int = pieces[2].to_int()
	return row[index] if index >= 0 and index < row.size() else null


## Where on the screen the thing with that id is, or `Vector2.INF`.
func point_of(id: String) -> Vector2:
	var eye: Camera3D = _rig.camera if _rig != null else null
	var spot: Vector3 = Vector3.INF
	if id == "home" and in_hand != null and place.origin.is_finite():
		spot = place * in_hand.kind.bounds.get_center()
	else:
		var thing: CartridgeThing = thing_of(id)
		if thing != null:
			spot = thing.center()
	if eye == null or not spot.is_finite() or eye.is_position_behind(spot):
		return Vector2.INF
	return eye.unproject_position(spot)


## The same for the screenshot tool, which calls one `shelf/cart:2:0`. Only
## while looking through the shelf.
func capture_point(id: String) -> Vector2:
	var prefix: String = gear_name + "/"
	if not focused or not id.begins_with(prefix):
		return Vector2.INF
	return point_of(id.trim_prefix(prefix))


# --- the hands ---


func _click(under: CartridgeThing) -> void:
	if _going != null:
		return
	if in_hand != null:
		_put_back()
	elif under != null:
		_taking = under
		pointer.let_go_of(under)
		done.emit()


## The one in the hands goes to its place: out in front of it, then in.
func _put_back() -> void:
	if not place.origin.is_finite():
		return
	_going = in_hand
	in_hand = null
	_going_for = 0.0
	_going_from = _going.global_transform
	_going.home = place
	_ghost.visible = false
	for hand: MeshInstance3D in _hands:
		hand.visible = false


func _put_on(delta: float) -> void:
	_going_for += delta
	var front: Transform3D = Transform3D(place.basis, place.origin + place.basis.z * FRONT_OF_PLACE)
	var at: Transform3D
	if _going_for < TO_FRONT_TIME:
		var part: float = 1.0 - pow(1.0 - _going_for / TO_FRONT_TIME, 3.0)
		at = _going_from.interpolate_with(front, part)
		at.origin += Vector3.UP * sin(part * PI) * 0.12
	else:
		var part: float = clampf((_going_for - TO_FRONT_TIME) / IN_TIME, 0.0, 1.0)
		at = front.interpolate_with(place, part * part)
	_going.global_transform = at
	if _going_for >= TO_FRONT_TIME + IN_TIME:
		_land(_going)


## It stands in its place, and goes to sleep there like the rest.
func _land(thing: CartridgeThing) -> void:
	thing.let_go()
	thing.put(place)
	_going = null
	cartridges.settle()
	cartridges.labels.refresh()


## The one in the hands at the bottom of the picture, held by two hands,
## bobbing with the beat while it plays.
func _hold(thing: CartridgeThing) -> void:
	var eye: Transform3D = _rig.camera.global_transform if _rig != null else Transform3D()
	var turn: Basis = eye.basis.orthonormalized() * Basis(Vector3.RIGHT, -HELD_LEAN)
	var middle: Vector3 = eye * HELD_AT
	var preview: CartridgePreview = cartridges.preview
	if preview.plays(thing.cartridge) and preview.player != null:
		var phase: float = preview.player.beat_phase
		middle += eye.basis.y * 0.02 * 4.0 * phase * (1.0 - phase)
	var center: Vector3 = thing.kind.bounds.get_center()
	thing.global_transform = Transform3D(turn, middle - turn * center)
	var box: AABB = thing.kind.bounds
	for side: int in 2:
		var x: float = (box.size.x / 2.0 + HAND_RADIUS * 0.6) * (side * 2.0 - 1.0)
		var grip: Vector3 = Vector3(x, box.position.y + box.size.y * 0.3, 0.0)
		_hands[side].global_position = thing.global_transform * grip
		_hands[side].visible = true


## Where a cartridge goes back to: its own place if nothing stands there,
## or the first free place in the player's own bay, from the bottom board
## up and from the left, or (that full) not valid.
func _place_for(thing: CartridgeThing) -> Transform3D:
	if thing.has_home() and _free(thing.home.origin, thing.kind, thing):
		return thing.home
	var bay: CartridgeShelf = library.own_bay
	if bay == null:
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	var wide: float = thing.kind.bounds.size.x
	for board: int in CartridgeShelf.BOARD_TOPS.size():
		var z: float = bay.to_z - CartridgeShelf.SIDE - wide / 2.0 - 0.02
		while z > bay.from_z + CartridgeShelf.SIDE + wide / 2.0:
			var spot: Transform3D = bay.place_on(board, thing.kind, z)
			if _free(spot.origin, thing.kind, thing):
				return spot
			z -= 0.03
	return Transform3D(Basis.IDENTITY, Vector3.INF)


## Whether a cartridge of that kind would stand at `at` without touching
## another.
func _free(at: Vector3, kind: ThingKind, except: CartridgeThing) -> bool:
	for other: CartridgeThing in cartridges.pool.cartridges():
		if other == except or not other.is_inside_tree() or other.held:
			continue
		var there: Vector3 = other.global_position
		var room: float = (kind.bounds.size.x + other.kind.bounds.size.x) / 2.0 + 0.01
		if (
			absf(there.z - at.z) < room
			and absf(there.y - at.y) < 0.2
			and absf(there.x - at.x) < 0.3
		):
			return false
	return true


# --- the rest ---


func _view() -> Transform3D:
	# In the bay's own space: facing it, right is -Z.
	var deep: float = CartridgeShelf.DEEP
	var from: Vector3 = shelf.to_room(Vector3(deep + VIEW_OUT, VIEW_HEIGHT, -VIEW_ACROSS))
	var at: Vector3 = shelf.to_room(Vector3(deep - CartridgeShelf.SET_BACK, VIEW_AT, 0.0))
	return Transform3D(Basis.IDENTITY, from).looking_at(at)


## Stand at the point of the front of the bay nearest the player.
func _follow_the_player() -> void:
	if _player == null:
		return
	shelf = library.nearest_bay(_player.global_position)
	var along: float = _along(shelf.to_local_space(_player.global_position).z)
	var spot: Vector3 = shelf.to_room(Vector3(CartridgeShelf.DEEP, 0.0, along))
	if not spot.is_equal_approx(global_position):
		global_position = spot


## A cartridge being taken plays until it is in the hands, or until the
## hands have given up on it.
func _finish_taking(delta: float) -> void:
	if _taking == null:
		return
	_taking_for += delta
	var grabber: Grabber = _player.grabber
	var holding: bool = is_instance_valid(grabber.held) and grabber.held == _taking
	if holding or _taking_for > TAKE_TIME or grabber.doing == Grabber.Doing.NOTHING:
		if cartridges.preview.pointed == _taking.cartridge:
			cartridges.preview.pointed = null
		_taking = null


## A point along the bay (in its own space), kept off its ends.
func _along(z: float) -> float:
	var room: float = minf(0.3, shelf.length / 2.0 - 0.05)
	return clampf(z, shelf.from_z + room, shelf.to_z - room)
