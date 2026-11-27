extends MusicCase
## Each track's own length, handing tracks over on a bar line, and another
## stream led by `Music`'s clock, through the real `Music`. Songs are built in
## code. (The engine's own tests check all of it to the sample; these check
## that `Music` drives it, keeps its song true and says when.)

const FOLLOWER_BUS: String = "Follower"

var _handed: Array[Array] = []


## A bar of hats on these steps, short enough to tell hits apart, and nothing
## else.
func _hats(steps: Array[int]) -> Song:
	var song: Song = Song.new()
	song.name = "Hats"
	song.tempo = TEMPO
	song.tracks[HAT].params["decay"] = 0.02
	for at_step: int in steps:
		song.tracks[HAT].put(Note.new(at_step))
	return song


func _on_handed_over(id: int, bar_line: int) -> void:
	_handed.append([id, bar_line])


func _listen_for_handovers() -> void:
	_handed.clear()
	Music.handed_over.connect(_on_handed_over)


func _stop_listening_for_handovers() -> void:
	Music.handed_over.disconnect(_on_handed_over)


func _gaps(hits: Array[int]) -> Array[int]:
	var gaps: Array[int] = []
	for index: int in range(1, hits.size()):
		gaps.append(hits[index] - hits[index - 1])
	return gaps


## A hit of the hat below as the master bus hears it: up to `peak` at once,
## fading to `QUIET_LEVEL` over `fade` frames, and on below it, with the sign
## going back and forth like noise.
func _struck(frames: PackedVector2Array, at: int, peak: float, fade: int) -> void:
	for index: int in range(at, mini(at + fade * 2, frames.size())):
		var gone: float = float(index - at) / fade
		var value: float = peak * pow(QUIET_LEVEL / peak, gone) * (1.0 if index % 2 == 0 else -1.0)
		frames[index] = Vector2(value, value)


func test_a_hits_fading_tail_is_not_heard_as_another_hit() -> void:
	# What made the handover test below fail now and then (on about one hit
	# of its hat in three hundred): the noisy tail, fading through the quiet
	# level, stayed under it for more than `QUIET_RUN` frames and then came
	# back just over it (to 0.00101), 564 frames after the hit, and counted
	# as a hit of its own. Here it is, shaped as it was measured.
	var frames: PackedVector2Array = PackedVector2Array()
	frames.resize(4000)
	_struck(frames, 0, 0.05, 490)
	for index: int in range(490, 564):
		frames[index] = Vector2(0.0007, 0.0007) * (1.0 if index % 2 == 0 else -1.0)
	for index: int in range(564, 568):
		frames[index] = Vector2(0.00101, 0.00101) * (1.0 if index % 2 == 0 else -1.0)
	eq(_onsets(frames), [0] as Array[int], "a tail coming back over the quiet level is no hit")
	# A real second hit there, the same drum struck twice, is one.
	_struck(frames, 564, 0.05, 490)
	eq(_onsets(frames), [0, 564] as Array[int], "a hit struck twice is two")


func test_each_track_loops_a_length_of_its_own() -> void:
	var song: Song = _beat()
	song.length = 2 * STEPS
	song.set_track_length(HAT, STEPS)
	eq(song.length, 2 * STEPS, "the song is as long as its longest track")
	await _start(song)
	eq(Music.song.tracks[HAT].length, STEPS, "the hat keeps its own length")
	check(Music.put_note(HAT, STEPS + 2) == null, "no hat past its own length")
	check(Music.put_note(KICK, STEPS + 2) != null, "a kick there is fine")

	# The hat's step goes round twice in the song's two bars.
	check(await _until(func() -> bool: return Music.step >= STEPS + 3), "into the second bar")
	eq(Music.track_step(HAT), Music.step - STEPS, "the hat is in its own first bar again")
	eq(Music.track_bar(HAT), 0, "which is its only bar")
	eq(Music.track_step(KICK), Music.step, "and the kick in the song's second bar")
	check(Music.bar_count >= 1, "a bar line has gone by: %d" % Music.bar_count)

	# Longer than the song makes the song longer; the song-wide length sets
	# every track, as the instruments' LENGTH does.
	Music.set_track_length(KEYS, 4 * STEPS)
	eq(Music.song.length, 4 * STEPS, "four bars now")
	Music.set_length(STEPS)
	for track: Track in Music.song.tracks:
		eq(track.length, STEPS, "%s is one bar" % track.id)
	eq(Music.get_param("length"), float(STEPS), "and so is the song")
	Music.set_track_length(BASS, 2 * STEPS, true)
	var bass: Track = Music.song.tracks[BASS]
	eq(bass.notes_at(STEPS).size(), bass.notes_at(0).size(), "a longer track can repeat its bar")
	check(await _until(func() -> bool: return Music.step >= STEPS), "and the song is two bars")

	# Saved and read back, each length is kept.
	var copy: Song = Song.from_json(Music.song.to_json())
	eq(copy.tracks[BASS].length, 2 * STEPS, "a track's own length is saved")
	eq(copy.tracks[HAT].length, STEPS, "and the others'")
	eq(copy.length, 2 * STEPS, "and the song's")


func test_a_handover_takes_over_on_a_bar_line_and_the_song_follows() -> void:
	await _start(_hats([0]), true)
	_listen_for_handovers()
	var source: Song = _hats([0, 8])
	source.tempo = 200.0
	source.swing = 0.2
	source.kit = "Handed"
	source.tracks[HAT].params["level"] = 0.33
	source.tracks[HAT].patch = "Handed hat"
	source.set_track_length(HAT, STEPS)
	# Something written in the meantime is heard until the bar line, and then
	# replaced.
	await wall_seconds(0.3)
	var tracks: Array[int] = [HAT]
	var id: int = Music.hand_over(source, tracks, Music.NEXT_BAR, ["tempo", "swing", "kit"])
	check(id >= 0, "it is on its way")
	check(Music.is_handing_over(HAT), "the hat is on its way")
	Music.put_note(HAT, 4)
	eq(Music.song.tracks[HAT].notes.size(), 2, "the song is what plays until it is heard")
	near(Music.song.tempo, TEMPO, 0.0, "the tempo too")
	var hits: Array[int] = await _hits_heard(2.6)
	check(await _until(func() -> bool: return not _handed.is_empty()), "it was heard")
	_stop_listening_for_handovers()
	if _handed.is_empty():
		return
	eq(_handed[0][0], id, "the signal names it")
	check(_handed[0][1] >= 1, "on a bar line after the first: %d" % _handed[0][1])
	check(not Music.is_handing_over(HAT), "and it is no longer on its way")
	var hat: Track = Music.song.tracks[HAT]
	var steps: Array[int] = []
	for note: Note in hat.notes:
		steps.append(note.step)
	eq(steps, [0, 8] as Array[int], "the song's hat is what took over")
	near(hat.params["level"], 0.33, 0.0001, "with its sound")
	eq(hat.patch, "Handed hat", "and its name")
	near(Music.song.tempo, 200.0, 0.0, "the tempo is the new one")
	near(Music.song.swing, 0.2, 0.0001, "and the swing")
	eq(Music.song.kit, "Handed", "and the kit's label")
	near(Music.get_param("tempo"), 200.0, 0.0, "as get_param says")

	# Heard: a hat every bar at 240 BPM (and one on step 4 for a while),
	# then from a bar line on, one every eight steps at 200.
	var per_step: float = AudioServer.get_mix_rate() * 60.0 / Song.STEPS_PER_BEAT
	var old_bar: float = per_step / TEMPO * STEPS
	var new_half: float = per_step / 200.0 * 8
	var switched: bool = false
	for gap: int in _gaps(hits):
		var whole: bool = absf(gap - old_bar) <= HIT_SLACK * 2
		var quarter: bool = absf(gap - old_bar / 4.0) <= HIT_SLACK * 2
		var three: bool = absf(gap - old_bar * 0.75) <= HIT_SLACK * 2
		var half: bool = absf(gap - new_half) <= HIT_SLACK * 2
		check(
			whole or quarter or three or half, "every gap is the old bar or the new half: %d" % gap
		)
		if half:
			switched = true
		else:
			check(not switched, "and once it has changed, it stays changed: %s" % [_gaps(hits)])
	check(switched, "the new pattern is heard: %s" % [_gaps(hits)])


func test_handing_over_while_stopped_lands_at_once_and_a_busy_track_waits() -> void:
	await _start(_hats([0]))
	Music.set_playing(false)
	_listen_for_handovers()
	_collect_warnings()
	var tracks: Array[int] = [HAT, BASS]
	var source: Song = _beat()
	var id: int = Music.hand_over(source, tracks, 9)
	check(id >= 0, "it is on its way")
	var again: int = Music.hand_over(source, [BASS] as Array[int])
	eq(again, -1, "the bass is taken until the first is heard")
	check(not _warnings.is_empty(), "and that is said")
	check(await _until(func() -> bool: return not _handed.is_empty()), "it lands at once")
	_stop_listening_for_handovers()
	_stop_collecting_warnings()
	if not _handed.is_empty():
		eq(_handed[0], [id, -1], "on no bar: the loop is stopped")
	eq(Music.song.tracks[BASS].notes.size(), source.tracks[BASS].notes.size(), "the bass is in")
	check(Music.hand_over(source, [BASS] as Array[int]) >= 0, "and can be handed over again")
	await _until(func() -> bool: return not Music.is_handing_over(BASS))

	# Called off before its bar line, it never lands.
	Music.set_playing(true)
	var later: int = Music.hand_over(_hats([3]), [HAT] as Array[int], Music.bar_count + 4)
	check(Music.cancel_hand_over(later), "a handover can be called off")
	check(not Music.is_handing_over(HAT), "and the hat is free")
	await wall_seconds(0.3)
	eq(Music.song.tracks[HAT].notes_at(3).size(), 0, "and nothing came of it")

	# A song loaded meanwhile forgets whatever was on its way.
	var forgotten: int = Music.hand_over(_hats([5]), [HAT] as Array[int], Music.bar_count + 4)
	check(forgotten >= 0, "on its way")
	Music.load_song(_hats([0]))
	check(not Music.is_handing_over(HAT), "gone with the old song")
	check(not Music.cancel_hand_over(forgotten), "nothing left to call off")


func test_another_stream_plays_to_musics_clock() -> void:
	var song: Song = _hats([0, 4, 8, 12])
	await _start(song, true)
	# The follower: offbeats on the open hat, on a bus of its own, kept out of
	# the master bus's way.
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, FOLLOWER_BUS)
	AudioServer.set_bus_volume_db(bus, -80.0)
	var follower: GrooveboxStream = GrooveboxStream.new()
	follower.set_track_param(OPEN_HAT, "decay", 0.01)
	for at_step: int in [2, 6, 10, 14]:
		follower.set_step_notes(
			OPEN_HAT,
			at_step,
			PackedInt32Array([60]),
			PackedInt32Array([127]),
			PackedInt32Array(),
			PackedInt32Array(),
			PackedInt32Array(),
			PackedInt32Array()
		)
	follower.set_global("tempo", 90.0)
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = follower
	player.bus = FOLLOWER_BUS
	add_child(player)
	player.play()
	await get_tree().process_frame
	await get_tree().process_frame

	# Both buses heard from the same mix cycle on.
	var theirs: AudioEffectCapture = AudioEffectCapture.new()
	theirs.buffer_length = TIMEOUT_SECONDS
	AudioServer.lock()
	AudioServer.add_bus_effect(bus, theirs)
	_listen()
	check(Music.lead(follower), "it follows")
	follower.set_playing(true)
	AudioServer.unlock()
	await wall_seconds(2.0)
	var ours: Array[int] = _onsets(_capture.get_buffer(_capture.get_frames_available()))
	var followed: Array[int] = []
	var quiet: int = QUIET_RUN
	var frames: PackedVector2Array = theirs.get_buffer(theirs.get_frames_available())
	for index: int in frames.size():
		if frames[index].x == 0.0:
			quiet += 1
		else:
			if quiet >= QUIET_RUN:
				followed.append(index)
			quiet = 0
	_stop_listening()
	check(follower.get_state()["following"], "and says so")
	follower.follow(null)
	check(not follower.is_following(), "until it is let go")

	var playback: WeakRef = weakref(player.get_stream_playback())
	player.stop()
	await _until(func() -> bool: return playback.get_ref() == null)
	AudioServer.remove_bus(AudioServer.get_bus_index(FOLLOWER_BUS))
	player.queue_free()

	# Every one of its hits is two steps after one of Music's, at Music's
	# tempo, not its own.
	# (A hit in the first two steps of listening answers one of Music's from
	# before it began, or just as it began: when setting the follower up took
	# longer than two steps, on a busy machine, its first hit has no partner
	# to be found.)
	var two_steps: float = AudioServer.get_mix_rate() * 60.0 / TEMPO / Song.STEPS_PER_BEAT * 2
	var answers: Array[int] = []
	for hit: int in followed:
		if hit > two_steps + QUIET_RUN:
			answers.append(hit)
	check(answers.size() >= 6, "it plays: %d hits" % answers.size())
	var matched: int = 0
	for hit: int in answers:
		for heard: int in ours:
			if absf(hit - heard - two_steps) <= HIT_SLACK:
				matched += 1
				break
	eq(matched, answers.size(), "each on Music's grid: %s and %s" % [followed, ours])


func test_a_song_player_follows_another() -> void:
	# A cartridge previewed over the loop: a song player of its own that
	# follows the song where the player is (here the party's).
	await _start(_hats([0, 4, 8, 12]))
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, FOLLOWER_BUS)
	AudioServer.set_bus_volume_db(bus, -80.0)
	var preview: SongPlayer = SongPlayer.new()
	preview.first_song = "res://songs/empty.json"
	preview.playing = false
	preview.bus = FOLLOWER_BUS
	add_child(preview)
	var song: Song = _hats([2, 6, 10, 14])
	song.tempo = 100.0
	preview.load_song(song)
	check(preview.follow(Music), "it follows the party")
	check(preview.is_following(), "and says so")
	check(not preview.follow(preview), "not itself")
	preview.set_playing(true)
	var together: Callable = func() -> bool: return preview.step > 4 and Music.step > 4
	check(await _until(together), "both play")
	for frame: int in 30:
		await get_tree().process_frame
		check(
			absi(preview.step - Music.step) <= 1,
			"on Music's steps: %d, %d" % [preview.step, Music.step]
		)
		eq(preview.bar_count, Music.bar_count, "and bars")
	check(preview.follow(null), "let go")
	check(not preview.is_following(), "it plays on its own")
	preview.set_playing(false)
	preview.queue_free()
	await wall_seconds(0.3)
	AudioServer.remove_bus(AudioServer.get_bus_index(FOLLOWER_BUS))
