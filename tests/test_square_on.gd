extends GearCase
## The camera square on to a focused instrument's face (iteration 17,
## package C, on the user's word: "You can even see the label at certain
## angles. It's just a problem"): every instrument's face (`GearFace`) fills
## the picture at 16 by 9 and at the user's 21 by 9 (3440 by 1440), less the
## room kept round it, square on (the parts on its surface all at one depth,
## so a label at the far row is as tall as at the near one); the pointer
## still presses the part it is on at every instrument; a click where there
## is no part moves in on the section under the pointer, and Esc or a right
## click back out, before Esc leaves.

const CROWD_SEED: int = 3
## The picture's shapes: the game's, and the user's screen.
const SHAPES: Array[float] = [16.0 / 9.0, 3440.0 / 1440.0]
## How near to the room round the face it has to come on one side or the
## other to fill the picture, as a share of the picture.
const FILLS_WITHIN: float = 0.004

var _studio: Studio


func test_a_synthesizers_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.synth_2)
	_fills_square_on(_main.keyboard)


func test_the_drum_machines_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.drums)
	_fills_square_on(_main.drums)


func test_the_lugs_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.lug)


func test_the_chord_bars_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.chord_bar)


func test_the_cranks_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.crank)


## Iteration 16, package G: its heads, turned up to the camera, framed whole.
func test_the_mouth_choirs_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.mouth_choir)


func test_the_bop_pots_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.pot)


func test_the_masters_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.master)


func test_the_faders_face_fills_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.fader)


func test_the_studio_laptops_chords_fill_the_picture_square_on() -> void:
	await _start()
	_fills_square_on(_studio.laptop)


func test_every_instrument_with_a_face_shows_it_and_the_pointer_presses_its_parts() -> void:
	await _start()
	var seen: int = 0
	for thing: Focusable in _main.gear:
		var gear: Instrument = thing as Instrument
		if gear == null or gear.face == null:
			continue
		seen += 1
		await _sit(gear)
		var called: String = gear.gear_name
		check(gear.close_view == gear.face.view, "%s: its close view is its face" % called)
		var wanted: Transform3D = gear.face.frame(_main.rig.aspect())
		near(_main.rig.camera.global_position.distance_to(wanted.origin), 0.0, 0.01, called)
		var parts: int = 0
		var missed: PackedStringArray = PackedStringArray()
		for part: GearPart in _parts_of(gear):
			parts += 1
			var where: String = "%s, %s" % [called, part.id]
			check(_in_picture(part.touch_point()), "%s is in the picture" % where)
			if gear.part_at(gear.point_of(part.id)) != part:
				missed.append(part.id)
		check(parts > 0, "%s has parts" % called)
		check(
			missed.is_empty(), "%s: a click on each part presses it (missed %s)" % [called, missed]
		)
		_main.leave()
	check(seen >= 18, "every synthesizer, drum machine and easy machine has a face (%d)" % seen)


func test_a_click_on_no_part_moves_in_on_a_section_and_esc_backs_out() -> void:
	await _start()
	var synth: SynthKeyboard = _studio.synth_2
	await _sit(synth)
	var face: GearFace = synth.face
	var knobs: int = _section_called(face, "THE KNOBS")
	check(knobs >= 0, "SYNTH 2 has a section of its knobs")
	var empty: Vector2 = _no_part_in(synth, knobs)
	check(empty != Vector2.INF, "there is a place in it with no part")
	_move_to(empty)
	check(await _until(func() -> bool: return face.under == knobs), "the pointer is over it")
	check(await _until(_pointed_says.bind("THE KNOBS  click to move in")), _pointed_line())
	var framed: Callable = func() -> bool: return _main.pointer.section_name == "THE KNOBS"
	check(await _until(framed), "and it is framed, its name on it")
	_click_at(empty)
	eq(face.zoomed, knobs, "a click there moves in on it")
	var whole: float = _span(synth, "knob:0", "knob:7")
	var wanted: Transform3D = face.frame(_main.rig.aspect())
	var there: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(wanted.origin) < 0.01
	check(await _until(there), "the camera eases in on it")
	var closer: float = _span(synth, "knob:0", "knob:7")
	check(
		closer > whole * 1.6,
		"the knobs are bigger: %.0f pixels across, from %.0f" % [closer, whole]
	)
	for index: int in 8:
		var id: String = "knob:%d" % index
		check(synth.part_at(synth.point_of(id)) == synth.part(id), "%s is still pressed" % id)
	check(_main.hud.prompt().contains("Esc  back out"), "the hint says Esc backs out")
	_key(KEY_ESCAPE)
	eq(face.zoomed, -1, "Esc backs out to the whole face")
	eq(_main.focused, synth, "and does not leave")
	var out: Transform3D = face.frame(_main.rig.aspect())
	var back: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(out.origin) < 0.01
	check(await _until(back), "the camera eases back out")
	# In again, and a right click backs out too.
	_click_at(_no_part_in(synth, knobs))
	eq(face.zoomed, knobs, "in again")
	_right_click_at(Vector2(4.0, 4.0))
	eq(face.zoomed, -1, "a right click backs out")
	# Tab looks at the room, and back at the section moved in on.
	_click_at(_no_part_in(synth, knobs))
	_key(KEY_TAB)
	check(synth.looking_at_room, "Tab looks out at the room")
	_key(KEY_TAB)
	eq(face.zoomed, knobs, "and back, in on the knobs still")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	eq(_main.focused, null, "a second Esc leaves")


func test_the_drum_machines_screen_is_moved_in_on_square_to_it() -> void:
	await _start()
	var drums: DrumMachine = _studio.drums
	await _sit(drums)
	var face: GearFace = drums.face
	var screen: int = _section_called(face, "THE SCREEN")
	check(screen >= 0, "the drum machine has a section of its screen")
	_click_at(_no_part_in(drums, screen))
	eq(face.zoomed, screen, "a click on it moves in")
	var glass: Node3D = face.sections[screen].on
	check(glass is GearScreen, "square to the screen itself")
	var view: Transform3D = face.frame(_main.rig.aspect())
	near(view.basis.z.dot(glass.global_basis.y.normalized()), 1.0, 0.001, "looking straight at it")
	var deck: Vector3 = drums.body.deck.global_basis.y.normalized()
	check(view.basis.z.dot(deck) < 0.9, "not square to the deck, which it stands up from")
	var there: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(view.origin) < 0.01
	check(await _until(there), "the camera eases there")
	check(drums.screen.says().length() > 0, "and the screen says what it shows")


# --- helpers ---


func _start() -> void:
	await get_tree().process_frame
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	await get_tree().process_frame
	await get_tree().physics_frame


## Sit down at a piece of gear, the camera there at once.
func _sit(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## The face of an instrument framed at both shapes of picture: every point of
## it inside the picture less the room round it, touching that room on one
## side or the other (filling it), and square on: every part lying on its
## surface at one depth from the camera, so drawn at one size.
func _fills_square_on(gear: Instrument) -> void:
	var face: GearFace = gear.face
	check(face != null, "%s has a face" % gear.gear_name)
	if face == null:
		return
	var points: PackedVector3Array = face.points_of()
	for aspect: float in SHAPES:
		var called: String = "%s at %.2f to 1" % [gear.gear_name, aspect]
		var place: Transform3D = face.frame(aspect)
		var seen: Rect2 = GearFace.seen(points, place, face.lens(), aspect)
		var room: Rect2 = Rect2(
			Vector2(-1.0 + 2.0 * GearFace.ROOM_SIDE, -1.0 + 2.0 * GearFace.ROOM_FOOT),
			Vector2(
				2.0 - 4.0 * GearFace.ROOM_SIDE,
				2.0 - 2.0 * GearFace.ROOM_TOP - 2.0 * GearFace.ROOM_FOOT
			)
		)
		check(room.grow(0.001).encloses(seen), "%s: all of it in the picture (%s)" % [called, seen])
		var across: bool = seen.size.x > room.size.x - 2.0 * FILLS_WITHIN
		var up: bool = seen.size.y > room.size.y - 2.0 * FILLS_WITHIN
		check(across or up, "%s: it fills the picture (%s in %s)" % [called, seen, room])
		var looking: Vector3 = place.basis.z
		var out: Vector3 = face.on.global_basis.y.normalized()
		near(looking.dot(out), cos(face.lean), 0.001, "%s: square on, tipped by its lean" % called)
		if is_zero_approx(face.lean):
			var depths: PackedFloat32Array = _depths(face, place)
			var spread: float = depths[depths.size() - 1] - depths[0]
			near(spread, 0.0, 0.002, "%s: every part on its face at one depth" % called)


## How far from the camera along its view each part lying on the face's
## surface is, smallest first: the parts on it at the height most of them
## are at (a face from over an instrument, the Crank's or the Bop Pot's, has
## parts standing higher on it too: the drum, the rim).
func _depths(face: GearFace, place: Transform3D) -> PackedFloat32Array:
	var heights: Dictionary[int, Array] = {}
	for child: Node in face.on.get_children():
		var part: GearPart = child as GearPart
		if part != null and part.is_visible_in_tree():
			var height: int = roundi(part.position.y * 1000.0)
			if not heights.has(height):
				heights[height] = []
			heights[height].append(part)
	var most: Array = []
	for height: int in heights:
		if heights[height].size() > most.size():
			most = heights[height]
	var found: PackedFloat32Array = PackedFloat32Array()
	for part: GearPart in most:
		found.append((part.global_position - place.origin).dot(-place.basis.z))
	found.sort()
	if found.is_empty():
		found.append(0.0)
	return found


## Every part of an instrument's face that is shown and pressed by its id
## (not the spots under a button that only a hand puts a finger on).
func _parts_of(gear: Instrument) -> Array[GearPart]:
	var found: Array[GearPart] = []
	var roots: Array[Node3D] = gear.face.holds.duplicate()
	if gear.slot != null:
		roots.append(gear.slot)
	for root: Node3D in roots:
		for node: Node in root.find_children("*", "GearPart", true, false):
			var part: GearPart = node
			if part.is_visible_in_tree() and gear.part(part.id) == part and not found.has(part):
				found.append(part)
	return found


func _section_called(face: GearFace, called: String) -> int:
	for index: int in face.sections.size():
		if face.sections[index].name == called:
			return index
	return -1


## A point of the picture in a section where there is no part, or
## `Vector2.INF`: as the tools find it (`section:N`).
func _no_part_in(gear: Instrument, section: int) -> Vector2:
	var at: Vector2 = gear.point_of("section:%d" % section)
	if at != Vector2.INF:
		check(gear.part_at(at) == null, "no part at the point found in section %d" % section)
	return at


## How far apart two parts are across the picture, in its pixels.
func _span(gear: Instrument, from: String, to: String) -> float:
	return gear.point_of(from).distance_to(gear.point_of(to))


func _move_to(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)


func _click_at(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _right_click_at(at: Vector2) -> void:
	_click_at(at, MOUSE_BUTTON_RIGHT)
