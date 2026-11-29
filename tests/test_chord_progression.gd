extends GearCase
## The CHORD PROGRESSION part (`GearProgression`) in the real game, on the
## dev bench in the studio (`dev/chord_bench.gd`), its blocks and its switch
## pressed with real mouse events found by id; and the studio's places for
## iteration 6's gear, walked to from the door.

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


func test_a_part_follows_what_the_blocks_say() -> void:
	await _start()
	_click("parts")
	var bass: int = _music.song.track_index(&"bass")
	check(_music.follows(bass), "the bench wrote a part on the bass, following")
	var before: int = _music.song.tracks[bass].notes[0].pitch
	_click("progression:0")
	var after: int = _music.song.tracks[bass].notes[0].pitch
	eq(after - before, 2, "chord 2 instead of 1: the bass's first note is a step higher")
	var strip: GearProgression = _bench.get("strip")
	eq(strip.caption(), "CHORD PROGRESSION", "it follows")

	_click("progression_source")
	var part: ChordPart = _music.chord_part(bass)
	eq(part.source, ChordPart.OWN, "the switch: OWN")
	eq(Array(part.own.chords), Array(_music.song.progression.chords), "from the song's chords")
	eq(_music.song.tracks[bass].notes[0].pitch, after, "so nothing changed yet")
	_click("song:0")
	_click("song:0")
	eq(_music.song.tracks[bass].notes[0].pitch, after, "the song's chords change: the bass stays")
	_click("progression:0")
	eq(Array(_music.chord_part(bass).own.chords), [2], "its own block changes its own chords")
	eq(Array(_music.song.progression.chords), [3], "and not the song's")
	eq(_music.song.tracks[bass].notes[0].pitch, after + 2, "the bass moved to chord 3")
	_click("progression_source")
	eq(_music.chord_part(bass).source, ChordPart.SONG, "and back to the song's")


func test_a_hand_edit_shows_and_the_switch_follows_again() -> void:
	await _start()
	_click("parts")
	var bass: int = _music.song.track_index(&"bass")
	var strip: GearProgression = _bench.get("strip")
	var written: String = _notes(bass)
	_music.put_note(bass, 3, 40)
	await _frames(1)
	check(not strip.following(), "a note by hand: it does not follow")
	eq(strip.caption(), "NOTES BY HAND", "and says so")
	_click("progression:0")
	check(_notes(bass).contains("3:40"), "the chords change, the hand's note stays")
	_click("progression_source")
	check(strip.following(), "the switch, now FOLLOW, writes the part again")
	eq(strip.caption(), "CHORD PROGRESSION", "following")
	check(not _notes(bass).contains("3:40"), "over the chords, the hand's note gone")
	check(_notes(bass) != written, "for the new chord")
	_click("keys")
	eq(strip.track, _music.song.track_index(&"keys"), "the bench shows another track's part")
	var keys: int = _music.song.track_index(&"keys")
	_music.clear_tracks([keys])
	_music.put_note(keys, 0, 60)
	await _frames(1)
	check(not strip.following(), "notes by hand and no part: not following either")
	_click("progression_source")
	eq(_notes(keys), "0:60", "the switch makes a part to hold OWN, and leaves the notes be")
	check(
		_music.chord_part(keys) != null and not _music.follows(keys), "a part that does not follow"
	)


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
		"the laptop": Studio.LAPTOP_AT,
		"the Chord Bar": Studio.CHORD_BAR_AT,
		"the Lug": Studio.LUG_AT,
		"the Crank": Studio.CRANK_AT,
		"the Bop Pot": Studio.POT_AT,
	}
	var space: PhysicsDirectSpaceState3D = _main.get_world_3d().direct_space_state
	for name: String in places:
		var at: Vector3 = places[name]
		check(_studio.contains(at), "%s's place is in the studio" % name)
		check(
			_clear(space, at + Vector3(0.0, 0.85, 0.0), Studio.PLACE, _standing_at(at)),
			"%s's floor is clear but for what stands there" % name
		)
		var stand: Vector3 = at + Vector3(0.0, 0.0, Studio.PLACE.y / 2.0 + Studio.STAND / 2.0)
		var stand_room: Vector2 = Vector2(0.9, Studio.STAND)
		check(
			_clear(space, stand + Vector3(0.0, 0.85, 0.0), stand_room),
			"%s's player has room" % name
		)
		var eye: Vector3 = at + Vector3(0.0, 2.0, Studio.PLACE.y / 2.0 + 0.8)
		check(_studio.contains(eye) and eye.z < Studio.BACK - 0.25, "%s's camera has room" % name)
		for other: String in places:
			if other != name:
				var apart: float = absf(places[other].x - at.x)
				check(apart >= Studio.PLACE.x + 0.4, "%s and %s are apart" % [name, other])


func test_the_way_to_the_back_row_on_the_left() -> void:
	await _start(false)
	await _walk_round(LEFT_LANE, [Studio.CHORD_BAR_AT, Studio.LUG_AT, Studio.LAPTOP_AT])


func test_the_way_to_the_back_row_on_the_right() -> void:
	await _start(false)
	await _walk_round(RIGHT_LANE, [Studio.POT_AT, Studio.CRANK_AT])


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
		var stand: Vector3 = at + Vector3(0.0, 0.0, Studio.PLACE.y / 2.0 + 0.5)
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
	_bench.position = Studio.LAPTOP_AT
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
		Studio.LUG_AT, Studio.CHORD_BAR_AT, Studio.LAPTOP_AT, Studio.CRANK_AT, Studio.POT_AT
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
