extends GearCase
## The CHORD PROGRESSION part (`GearProgression`) in the real game, on the
## dev bench in the studio (`dev/chord_bench.gd`), its blocks pressed with
## real mouse events found by id: the song's chords, and since iteration
## 15's package B no switch and no part that follows them; and the studio's
## places for iteration 6's gear, walked to from the door.

const BENCH: GDScript = preload("res://dev/chord_bench.gd")
const CROWD_SEED: int = 3
const WALK_FRAMES: int = 900
## Inside the door, and the lanes either side of the sofa to the back row.
const IN: Vector3 = Vector3(0.0, 0.0, 16.6)
const LEFT_LANE: float = -2.5
const RIGHT_LANE: float = 4.0
const BEHIND_SOFA: float = 20.8

var _studio: Studio
var _music: SongPlayer
var _bench: Instrument
var _player: Player


func test_tapping_blocks_changes_the_song_s_chords() -> void:
	await _start()
	var strip: GearProgression = _bench.get("strip")
	var song: GearProgression = _bench.get("song_strip")
	eq(strip.says(0), "1 C", "the song starts on chord 1")
	eq(strip.says(1), "+", "and is one bar long")
	_click("progression:0")
	eq(Array(_music.song.progression.chords), [1], "a tap: the next chord, on the song")
	eq(strip.says(0), "2 Dm", "the block says so")
	eq(song.says(0), "2 Dm7", "and so does the song's own, in its colour")
	_click("progression:3")
	eq(Array(_music.song.progression.chords), [1, 1, 1, 1], "past the end: longer, repeating it")
	_click("progression:2")
	_click("progression:2")
	eq(Array(_music.song.progression.chords), [1, 1, 3, 1], "two taps: two chords on")
	_mouse("progression:2", MOUSE_BUTTON_LEFT, true, true)
	_mouse("progression:2", MOUSE_BUTTON_LEFT, false, true)
	eq(Array(_music.song.progression.chords), [1, 1, 2, 1], "with Shift: one back")
	_wheel("song:3", 3)
	eq(Array(_music.song.progression.chords), [1, 1, 2, 4], "the wheel turns a block too")


func test_the_blocks_are_the_song_s_chords_and_move_no_note() -> void:
	await _start()
	_click("parts")
	var bass: int = _music.song.track_index(&"bass")
	var written: String = _notes(bass)
	check(not written.is_empty(), "the bench wrote notes on the bass")
	_click("progression:0")
	eq(Array(_music.song.progression.chords), [1], "a tap on a block: the song's chord 2")
	eq(_notes(bass), written, "and the bass stays as it was written (iteration 15, package B)")
	var strip: GearProgression = _bench.get("strip")
	eq(strip.caption(), "CHORD PROGRESSION", "its caption")
	_click("song:0")
	eq(strip.says(0), "3 Em", "the song's own blocks change it, and every part shows it")
	check(_bench.part("progression_source") == null, "there is no SONG / OWN switch")
	_music.put_note(bass, 3, 40)
	await _frames(1)
	eq(strip.caption(), "CHORD PROGRESSION", "a note by hand changes nothing on it")
	_click("parts")
	check(not _notes(bass).contains("3:40"), "PARTS writes over the bass, the hand's note gone")
	check(_notes(bass) != written, "on the chord as it is now")


func test_the_bar_heard_is_lit() -> void:
	await _start()
	_music.set_progression(Progression.new([1, 4, 0, 5]))
	_music.set_param("tempo", 200.0)
	_click("parts")
	_click("play")
	check(_music.playing, "PLAY starts the studio's song")
	var strip: GearProgression = _bench.get("strip")
	for bar: int in [1, 2]:
		var heard: Callable = func() -> bool: return strip.playing_bar() == bar
		check(await _until(heard), "bar %d comes round" % (bar + 1))
		await _frames(2)
		for other: int in 4:
			if other != bar:
				check(strip.glow(bar) > strip.glow(other), "bar %d is the brightest" % (bar + 1))
	_click("play")
	await _frames(2)
	eq(strip.playing_bar(), -1, "stopped, none is")


func test_a_new_key_renames_the_blocks() -> void:
	await _start()
	_music.set_progression(Progression.new([1, 4, 0, 5]))
	var strip: GearProgression = _bench.get("strip")
	eq(strip.says(1), "5 G", "in C major")
	_click("key")
	eq(_music.song.key.label(), "A minor", "KEY: the next key")
	eq(strip.says(0), "2 Bdim", "the same chords in A minor")
	eq(strip.says(1), "5 Em", "chord 5 of A minor")


func test_the_studio_has_places_for_the_easy_instruments() -> void:
	await _start(false)
	var places: Dictionary[String, Vector3] = {
		"the laptop": Playground.STUDIO_LAPTOP_AT,
		"the Chord Bar": Playground.STUDIO_CHORD_BAR_AT,
		"the Lug": Playground.STUDIO_LUG_AT,
		"the Crank": Playground.STUDIO_CRANK_AT,
		"the Bop Pot": Playground.STUDIO_POT_AT,
	}
	var space: PhysicsDirectSpaceState3D = _main.get_world_3d().direct_space_state
	for name: String in places:
		var at: Vector3 = places[name]
		check(_studio.contains(at), "%s's place is in the studio" % name)
		check(
			_clear(space, at + Vector3(0.0, 0.85, 0.0), Playground.STUDIO_PLACE, _standing_at(at)),
			"%s's floor is clear but for what stands there" % name
		)
		var stand: Vector3 = (
			at + Vector3(0.0, 0.0, Playground.STUDIO_PLACE.y / 2.0 + Playground.STUDIO_STAND / 2.0)
		)
		var stand_room: Vector2 = Vector2(0.9, Playground.STUDIO_STAND)
		check(
			_clear(space, stand + Vector3(0.0, 0.85, 0.0), stand_room),
			"%s's player has room" % name
		)
		var eye: Vector3 = at + Vector3(0.0, 2.0, Playground.STUDIO_PLACE.y / 2.0 + 0.8)
		check(
			_studio.contains(eye) and eye.z < Playground.STUDIO_BACK - 0.25,
			"%s's camera has room" % name
		)
		for other: String in places:
			if other != name:
				var apart: float = absf(places[other].x - at.x)
				check(
					apart >= Playground.STUDIO_PLACE.x + 0.4, "%s and %s are apart" % [name, other]
				)


func test_the_way_to_the_back_row_on_the_left() -> void:
	await _start(false)
	await _walk_round(
		LEFT_LANE,
		[Playground.STUDIO_CHORD_BAR_AT, Playground.STUDIO_LUG_AT, Playground.STUDIO_LAPTOP_AT]
	)


func test_the_way_to_the_back_row_on_the_right() -> void:
	await _start(false)
	await _walk_round(RIGHT_LANE, [Playground.STUDIO_POT_AT, Playground.STUDIO_CRANK_AT])


## From the door round one side of the sofa, then along behind it, and
## through the gap beside each place (the one nearer the lane: the
## instruments standing at the places are in the way of the straight line)
## to where its player stands.
func _walk_round(lane: float, places: Array[Vector3]) -> void:
	_player.global_position = Playground.SPAWN_POSITION
	await _physics(5)
	var arrived: bool = await _walk_to(IN)
	arrived = arrived and await _walk_to(Vector3(lane, 0.0, IN.z))
	arrived = arrived and await _walk_to(Vector3(lane, 0.0, BEHIND_SOFA))
	check(arrived, "from the door round the sofa")
	for at: Vector3 in places:
		var stand: Vector3 = at + Vector3(0.0, 0.0, Playground.STUDIO_PLACE.y / 2.0 + 0.5)
		var built: Focusable = _built_at(at)
		if built != null:
			# A back-row instrument is played from the walkway in front of it:
			# E puts the player at it, and leaving puts them back there.
			var near: bool = await _walk_to(Vector3(at.x, 0.0, BEHIND_SOFA))
			check(near, "to the walkway in front of %s" % built.name)
			check(_main.nearest_in_reach() == built, "%s is in reach from there" % built.name)
			continue
		var gap: float = _gap_beside(at.x, lane)
		var there: bool = await _walk_to(Vector3(gap, 0.0, BEHIND_SOFA))
		there = there and await _walk_to(Vector3(gap, 0.0, stand.z))
		there = there and await _walk_to(stand)
		check(there, "to where the player at %s stands" % at)
		check(_studio.contains(_player.global_position), "inside the studio")


# --- helpers ---


func _start(with_bench: bool = true) -> void:
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_player = _main.player
	await get_tree().process_frame
	await get_tree().physics_frame
	if not with_bench:
		return
	_bench = BENCH.new(_music)
	_bench.position = Playground.STUDIO_LAPTOP_AT - Playground.STUDIO_DOOR
	_studio.add_child(_bench)
	_main.gear.append(_bench)
	_gear = _bench
	_main.focus(_bench)
	_main.rig.snap()
	await _frames(3)


func _notes(track: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	for note: Note in _music.song.tracks[track].notes:
		out.append("%d:%d" % [note.step, note.pitch])
	return " ".join(out)


## The middle of the gap between the place at `x` and its neighbour on the
## side nearer `lane`.
func _gap_beside(x: float, lane: float) -> float:
	var row: Array[float] = []
	for at: Vector3 in [
		Playground.STUDIO_LUG_AT,
		Playground.STUDIO_CHORD_BAR_AT,
		Playground.STUDIO_LAPTOP_AT,
		Playground.STUDIO_CRANK_AT,
		Playground.STUDIO_POT_AT
	]:
		row.append(at.x)
	row.sort()
	var best: float = x
	for index: int in range(1, row.size()):
		var middle: float = (row[index - 1] + row[index]) / 2.0
		var beside: bool = row[index - 1] == x or row[index] == x
		if beside and (best == x or absf(middle - lane) < absf(best - lane)):
			best = middle
	return best


## The bodies of whatever gear stands at a place.
func _standing_at(at: Vector3) -> Array[RID]:
	var found: Array[RID] = []
	for gear: Focusable in _main.gear:
		if Vector2(gear.global_position.x - at.x, gear.global_position.z - at.z).length() < 0.1:
			for body: Node in gear.find_children("*", "CollisionObject3D", true, false):
				found.append((body as CollisionObject3D).get_rid())
	return found


## Whether nothing solid stands in a box this wide and deep, 1.5 m tall,
## round `middle`, but for the bodies in `allowed`.
func _clear(
	space: PhysicsDirectSpaceState3D, middle: Vector3, floor_size: Vector2, allowed: Array[RID] = []
) -> bool:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(floor_size.x, 1.5, floor_size.y)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY, middle)
	query.collision_mask = Layers.WORLD | Layers.THINGS
	query.exclude = allowed
	var hits: Array[Dictionary] = space.intersect_shape(query, 8)
	for hit: Dictionary in hits:
		print("in the way at %s: %s" % [middle, hit["collider"]])
	return hits.is_empty()


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame


func _aim(yaw: float) -> void:
	_main.rig.yaw = yaw
	_player.view_yaw = yaw


## Walk to a point as a person does: the camera turned to it, forward held.
func _walk_to(point: Vector3) -> bool:
	var flat: Callable = func() -> float:
		var off: Vector3 = point - _player.global_position
		return Vector2(off.x, off.z).length()
	var frames: int = 0
	Input.action_press(Controls.MOVE_FORWARD)
	while flat.call() > 0.25 and frames < WALK_FRAMES:
		var off: Vector3 = point - _player.global_position
		_aim(atan2(-off.x, -off.z))
		await get_tree().physics_frame
		frames += 1
	Input.action_release(Controls.MOVE_FORWARD)
	await _physics(20)
	return flat.call() < 0.5


## The gear standing at a place, if its instrument has been built.
func _built_at(at: Vector3) -> Focusable:
	for gear: Focusable in _main.gear:
		if is_instance_valid(gear) and gear.global_position.distance_to(at) < 0.05:
			return gear
	return null
