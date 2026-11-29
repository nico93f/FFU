extends GearCase
## The god mode's glitches (iteration 12, package A): each is switched on
## from the panel's book and is fully off again (the dances' clock back to
## the song's, the picture's pass hidden); the trip runs a few of them for
## some bars and lets the world recover; and none of them touches the music.

const CROWD_SEED: int = 3
const GUESTS: int = 24
const IN_THE_STUDIO: Vector3 = Vector3(0.0, 0.0, 16.6)

var _god: GodMode
var _glitches: Glitches
var _crowd: Crowd
var _clock: DanceClock = DanceClock.now()


func test_bodies_on_a_few_frames_hold_their_poses_and_snap() -> void:
	await _start()
	var dancer: Alien = _near_dancer()
	check(dancer != null, "a guest dances near")
	if dancer == null:
		_end()
		return
	# Without the glitch a dancing hand is somewhere else every time it is run.
	var smooth: Array[int] = await _watch(dancer, 1.0)
	# (A dozen places a second at least, or every other frame on a slow machine.)
	check(
		smooth[0] >= mini(12, smooth[4] / 2),
		"to begin with a hand moves all the time (%d places in %d frames)" % [smooth[0], smooth[4]]
	)
	check(_god.set_value(&"glitch.frames.strength", 0.8), "how few")
	check(_god.press(&"glitch.frames"), "bodies on a few frames")
	check(
		await _until(func() -> bool: return _clock.hold > 0.0), "the dances' clock holds its beat"
	)
	near(_clock.hold, 1.0 / lerpf(Glitches.POSES.x, Glitches.POSES.y, 0.8), 0.0001, "so long")
	# The beat the bodies get stands still between steps while the song's goes
	# on, and the body holds its pose between, and snaps.
	var held: Array[int] = await _watch(dancer, 1.0)
	check(held[3] >= 2, "the held beat moved on a few times (%d)" % held[3])
	check(held[1] <= held[3] + 1, "and stood still between (%d beats)" % held[1])
	check(held[2] > held[1], "while the song's own went on (%d)" % held[2])
	check(held[0] <= held[3] + 2, "a hand is in a few places only (%d in a second)" % held[0])
	check(held[0] >= 2, "but it moves")
	check(Music.playing, "the song plays on")
	check(_god.press(&"glitch.frames"), "switched off")
	check(await _until(func() -> bool: return _clock.hold == 0.0), "the clock is the song's again")
	await _frames(2)
	near(_clock.beat, _clock.song_beat, 0.0001, "to the beat")
	eq(_clock.pose_steps, 1, "a step a frame")
	var after: Array[int] = await _watch(dancer, 1.0)
	check(
		after[0] >= mini(12, after[4] / 2),
		"and the hand moves all the time again (%d places in %d frames)" % [after[0], after[4]]
	)
	check(not _glitches.is_processing(), "the glitches rest")
	_end()


func test_lag_and_snap_puts_the_bodies_behind_the_song_and_back() -> void:
	await _start()
	check(_god.set_value(&"glitch.lag.strength", 0.0), "the shortest lag")
	check(_god.press(&"glitch.lag"), "lag and snap")
	check(await _until(func() -> bool: return _clock.behind > 0.2), "the bodies fall behind")
	# (Within a frame's worth: the clock is read before the lag moves on.)
	near(_clock.song_beat - _clock.beat, _clock.behind, 0.05, "by that much of the beat")
	var most: float = Glitches.LAG_BEATS.x
	var snapped: Callable = func() -> bool: return _clock.behind < 0.1
	check(await _until(snapped), "and snap to where they should be")
	check(_clock.behind < most, "never further behind than its slider says")
	check(_god.press(&"glitch.lag"), "switched off")
	check(not _glitches.is_processing(), "it rests at once")
	await _frames(2)
	near(_clock.behind, 0.0, 0.0001, "the bodies are on the song's beat")
	near(_clock.beat, _clock.song_beat, 0.0001, "exactly")
	_end()


func test_the_picture_loses_its_hold_in_fits_and_not_over_an_instrument() -> void:
	await _start()
	var fx: GlitchFx = _glitches.fx
	check(not fx.visible, "the pass is hidden to begin with")
	check(not fx.is_processing(), "and does not process")
	check(_god.set_value(&"glitch.lost.strength", 1.0), "as often as it goes")
	check(_god.press(&"glitch.lost"), "the picture loses its hold")
	check(await _until(func() -> bool: return fx.power > 0.0), "the pass is on")
	check(await _until(func() -> bool: return fx.visible), "a fit comes by itself")
	check(fx.fit != GlitchFx.Fit.NONE, "of some kind")
	check(await _until(func() -> bool: return not fx.visible), "and goes: the picture recovers")
	# The block: the picture squeezed narrow on a blank screen.
	fx.start(GlitchFx.Fit.BLOCK)
	await _frames(2)
	check(fx.visible, "a fit begun by hand shows")
	check(fx.shown(&"wide") <= GlitchFx.BLOCK_WIDE.y, "the picture is a narrow block")
	check(fx.shown(&"wide") >= GlitchFx.BLOCK_WIDE.x, "about a hundred pixels wide")
	fx.start(GlitchFx.Fit.ROLL)
	check(await _until(func() -> bool: return absf(fx.shown(&"roll")) > 0.2), "or rolls")
	check(fx.shown(&"bar") > 0.0, "a bar between one picture and the next")
	# Over an instrument the picture is held steady: no fits.
	_main.focus(_main.keyboard)
	check(await _until(func() -> bool: return PostFx.steady > 0.9), "at an instrument")
	await _frames(2)
	check(not fx.visible, "not while the picture is held steady over it")
	fx.start(GlitchFx.Fit.BOTH)
	check(not fx.visible, "not even begun by hand")
	_main.leave()
	check(await _until(func() -> bool: return PostFx.steady < 0.1), "on foot again")
	# Nor in the studio, unless it is switched on from in there.
	_main.player.stand(IN_THE_STUDIO)
	check(await _until(func() -> bool: return PostFx.away > 0.9), "in the studio")
	await _frames(2)
	fx.start(GlitchFx.Fit.BOTH)
	check(not fx.visible, "not in the studio")
	check(_god.press(&"glitch.lost"), "switched off")
	check(_god.press(&"glitch.lost"), "and on again, from in there")
	await _frames(2)
	fx.start(GlitchFx.Fit.BOTH)
	check(fx.visible, "switched on in the studio it shows there")
	check(_god.press(&"glitch.lost"), "switched off")
	check(not fx.visible, "the pass is hidden at once")
	check(await _until(func() -> bool: return not fx.is_processing()), "and rests")
	near(fx.power, 0.0, 0.0001, "with no power")
	_end()


func test_dropped_frames_come_in_fits() -> void:
	await _start()
	check(not _glitches.delays, "headless no frame is really held back")
	check(_god.set_value(&"glitch.drops.strength", 1.0), "as hard as it goes")
	check(_god.press(&"glitch.drops"), "dropped frames")
	check(await _until(_glitches.dropping), "a fit comes")
	check(await _until(func() -> bool: return not _glitches.dropping()), "and goes")
	check(await _until(_glitches.dropping), "and another")
	check(Music.playing, "the song plays on")
	check(_god.press(&"glitch.drops"), "switched off")
	await _frames(2)
	check(not _glitches.dropping(), "no fit is going")
	check(not _glitches.is_processing(), "and it rests")
	_end()


func test_the_trip_builds_up_ends_by_itself_and_never_touches_the_music() -> void:
	await _start()
	var song: String = Music.song.to_json()
	var params: Dictionary = _music_params()
	check(_god.set_value(&"glitch.trip.bars", 2.0), "a short trip")
	near(_glitches.trip_bars, 2.0, 0.001, "of two bars")
	check(_god.press(&"glitch.trip"), "the trip")
	check(_glitches.tripping(), "is on")
	check(
		_god.says(&"glitch.trip").contains("2 bars left"),
		"and says how long: %s" % _god.says(&"glitch.trip")
	)
	check(await _until(func() -> bool: return _clock.hold > 0.0), "the bodies go first")
	var early: float = _glitches.power(Glitches.Kind.FRAMES)
	check(not _god.value(&"glitch.frames"), "without its own switch being on")
	var lost: Callable = func() -> bool: return _glitches.is_going(Glitches.Kind.LOST)
	check(await _until(lost), "then the picture")
	check(_glitches.power(Glitches.Kind.FRAMES) > early, "and it builds up")
	check(
		await _until(func() -> bool: return _glitches.fx.visible),
		"into its last bar the picture goes"
	)
	check(await _until(func() -> bool: return not _glitches.tripping()), "and it ends by itself")
	await _frames(3)
	check(not _glitches.anything(), "nothing is going")
	near(_clock.hold, 0.0, 0.0001, "the bodies are given every frame again")
	near(_clock.behind, 0.0, 0.0001, "on the beat")
	near(_clock.beat, _clock.song_beat, 0.0001, "of the song")
	check(not _glitches.fx.visible, "the picture is whole")
	check(not _glitches.is_processing(), "and the glitches rest")
	eq(_god.value(&"glitch.trip"), false, "the switch is off")
	# The music was never touched.
	check(Music.playing, "the song plays")
	eq(Music.song.to_json(), song, "it is the same song")
	eq(_music_params(), params, "and no parameter of the engine was moved")
	# Ended by hand, the world recovers at once.
	check(_god.press(&"glitch.trip"), "another trip")
	check(await _until(func() -> bool: return _clock.hold > 0.0), "is going")
	check(_god.press(&"glitch.trip"), "and is ended")
	check(not _glitches.tripping(), "at once")
	await _frames(3)
	near(_clock.hold, 0.0, 0.0001, "the clock is the song's")
	_end()


# --- helpers ---


func _start() -> void:
	ClubLook.reset()
	PostFx.steady = 0.0
	PostFx.away = 0.0
	var song: Song = Song.new()
	song.name = "Party"
	for step: int in 16:
		if step % 4 == 0:
			song.tracks[song.track_index(&"kick")].put(Note.new(step))
		if step % 2 == 0:
			song.tracks[song.track_index(&"hat")].put(Note.new(step))
		song.tracks[song.track_index(&"bass")].put(Note.new(step, 36))
	Music.load_song(song)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_god = _main.god
	_glitches = _god.glitches
	_crowd = _main.room.crowd
	_crowd.populate(GUESTS, CROWD_SEED)
	_main.player.stand(Vector3(0.0, 0.0, 8.0))
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	# The crowd has heard the song and dances.
	await _until(func() -> bool: return _clock.energy > 0.5)


func _end() -> void:
	PostFx.steady = 0.0
	PostFx.away = 0.0
	if is_instance_valid(_main):
		_main.queue_free()
	ClubLook.reset()


## A guest that dances as itself with its hands, stood in front of the
## player, where it is run every frame.
func _near_dancer() -> Alien:
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		if alien.built and alien.arm_count() > 0 and _crowd.plan.gathered[index] == Vector3.INF:
			if alien.style.arms != DanceStyle.Arms.HANG:
				_crowd.move(alien, _main.player.global_position + Vector3(0.0, 0.0, -2.0), PI)
				return alien
	return null


## For so many seconds: in how many places a guest's first hand was, how
## many beats the bodies were given, how many the song had, how many times
## the held beat moved on, and how many frames that was.
func _watch(alien: Alien, seconds: float) -> Array[int]:
	var hands: Dictionary = {}
	var beats: Dictionary = {}
	var songs: Dictionary = {}
	var steps: int = _clock.steps
	var frames: int = 0
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		frames += 1
		hands[alien.hand_position(0).snappedf(0.0005)] = true
		beats[_clock.beat] = true
		songs[_clock.song_beat] = true
	return [hands.size(), beats.size(), songs.size(), _clock.steps - steps, frames]


## Every parameter of the engine the laptop or a glitch could have moved.
func _music_params() -> Dictionary:
	var values: Dictionary = {}
	for param: String in Deck.PARAMS:
		values[param] = Music.get_param(param)
	values["tempo"] = Music.song.tempo
	values["playing"] = Music.playing
	return values
