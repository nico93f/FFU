extends MusicCase
## How hard the crowd dances goes with how much music there is (the polish
## round after iteration 7), in the game itself: the user, after playing,
## "when you play and everything is empty, aliens dance, they should dance
## if something is being played". `DanceClock.energy` is the one number
## every dance scales by, near aliens (`Dance`) and far ones (the card's
## copy, `far_crowd.glsl`, told it by `FarCrowd`). Songs are built here in
## code; everything waits for a condition, never for a number of frames.
##
## (Named to sort after `test_music.gd`: it loads songs.)

const MAIN: PackedScene = preload("res://src/main.tscn")
const ALIEN_SEED: int = 31
const SHADER: String = "res://src/crowd/shaders/far_crowd.glsl"
## How long the crowd is given to settle into a song, and watched after.
const SETTLE_SECONDS: float = 12.0
const WATCH_SECONDS: float = 2.0

var _main: Node3D


func test_an_empty_song_playing_moves_nobody() -> void:
	var empty: Song = Song.new()
	empty.tempo = 128.0
	await _game(empty)
	check(Music.playing, "the transport runs")
	var clock: DanceClock = DanceClock.now()
	var still: Callable = func() -> bool: return clock.energy < 0.01
	check(await _until(still), "nothing sounds: nobody dances (%.3f)" % clock.energy)
	var seen: Vector2 = await _watch()
	check(seen.y < 0.02, "and it stays so while it plays (at most %.3f)" % seen.y)
	check(Music.playing, "still playing")
	_far_agrees()
	_finish()


func test_a_few_chords_far_apart_are_a_light_sway() -> void:
	var chords: Song = Song.new()
	chords.tempo = 150.0
	chords.length = 32
	var keys: Track = chords.track(&"keys")
	for pitch: int in [57, 60, 64]:
		keys.put(Note.new(0, pitch, Note.DEFAULT_VELOCITY, 8))
	await _game(chords)
	var clock: DanceClock = DanceClock.now()
	var swaying: Callable = func() -> bool: return clock.alive[DanceClock.Ear.KEYS] > 0.9
	check(await _until(swaying), "the keys are heard")
	await wall_seconds(4.0)
	var seen: Vector2 = await _watch()
	check(seen.x > 0.08, "a chord now and then moves them a little (at least %.3f)" % seen.x)
	check(seen.y < 0.45, "but only a little, at %d a minute (at most %.3f)" % [150, seen.y])
	_far_agrees()
	_finish()


func test_a_full_groove_is_the_whole_dance_and_silence_stills_it_again() -> void:
	var groove: Song = _beat()
	groove.tempo = 120.0
	await _game(groove)
	var clock: DanceClock = DanceClock.now()
	var going: Callable = func() -> bool: return clock.energy > 0.9
	check(await _until(going), "drums and bass: the whole dance (%.3f)" % clock.energy)
	var seen: Vector2 = await _watch()
	check(seen.x > 0.85, "and it holds (at least %.3f)" % seen.x)
	_far_agrees()
	var lively: float = await _hips()
	check(lively > 0.01, "the near aliens' hips go down and up (%.3f)" % lively)
	# Every track muted, the transport running: they stop dancing.
	for track: int in Music.song.tracks.size():
		Music.set_mute(track, true)
	check(Music.playing, "the loop still goes round")
	var calm: Callable = func() -> bool: return clock.energy < 0.01
	check(await _until(calm), "with nothing heard they stand again (%.3f)" % clock.energy)
	_far_agrees()
	var resting: float = await _hips()
	check(resting < lively * 0.2, "near aliens too (%.3f, dancing %.3f)" % [resting, lively])
	_finish()


## The card's copy of the dance reads the same number, in the place it is
## told it, and shortens its moves by it the same way.
func test_the_far_crowd_reads_the_same_number() -> void:
	var source: String = FileAccess.get_file_as_string(SHADER)
	check(
		source.contains("#define ENERGY pc.v[%d]" % FarCrowd.ENERGY_AT),
		"the shader reads the energy where it is told it"
	)
	check(source.contains("float go = ENERGY;"), "and dances by it")
	check(
		source.contains("const float CALM_QUICKEST = %s;" % Dance.CALM_QUICKEST),
		"with the same calm"
	)
	check(
		source.contains("mix(CALM_QUICKEST, QUICKEST, ENERGY) * BPS"),
		"its moves as long as the near ones'"
	)
	await _game(Song.new())
	_far_agrees()
	_finish()


# --- the game ---


func _game(song: Song) -> void:
	await _start(song)
	_main = MAIN.instantiate()
	_main.alien_seed = ALIEN_SEED
	add_child(_main)
	await get_tree().process_frame


func _finish() -> void:
	Music.set_playing(false)
	if _main != null:
		_main.queue_free()
		_main = null
	await get_tree().process_frame


func _until(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(SETTLE_SECONDS * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## The lowest and the highest the energy is over a while.
func _watch() -> Vector2:
	var clock: DanceClock = DanceClock.now()
	var seen: Vector2 = Vector2(INF, -INF)
	var until: int = Time.get_ticks_msec() + int(WATCH_SECONDS * 1000.0)
	while Time.get_ticks_msec() < until:
		seen = Vector2(minf(seen.x, clock.energy), maxf(seen.y, clock.energy))
		await get_tree().process_frame
	return seen


## What the far crowd tells the card this frame is the clock's energy.
func _far_agrees() -> void:
	var far: FarCrowd = _main.room.crowd.far
	far._tick(1.0 / 60.0)
	near(
		far._clock[FarCrowd.ENERGY_AT],
		DanceClock.now().energy,
		0.0001,
		"the far crowd is told the same energy"
	)


## How far the hips of the near aliens on their spots drop below rest, the
## most of any, over about a second.
func _hips() -> float:
	var deepest: float = 0.0
	var until: int = Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < until:
		for alien: Alien in _main.room.crowd.aliens:
			if alien.built and alien.at_home() and alien.mode == Alien.Mode.OWN:
				deepest = maxf(deepest, -alien.pose.hips.y)
		await get_tree().process_frame
	return deepest
