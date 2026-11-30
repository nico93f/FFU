class_name SongRest
extends RefCounted
## What a song player publishes while its engine rests (`SongPlayer.resting`:
## nobody can hear its room, so its engine is not rendered at all): the
## song's place by the clock on the wall, at the song's tempo, and each
## track's level, last note and voices worked out from the notes the song
## would be playing. So a room nobody hears keeps time, and what follows its
## song (the party's lights and its crowd, seen through the studio's glass)
## goes on moving with it, without a sample being made.
##
## The levels are a likeness, not a measurement: a hit jumps to a level by
## its velocity and dies away at a rate for its kind of drum, a synth note
## holds while it lasts and lets go after it. Lights and dancing read them as
## they read the engine's.

## How fast a hit dies away on each drum, in seconds (by track id); a synth
## note fades over `SYNTH_RELEASE` once it ends.
const DECAYS: Dictionary[StringName, float] = {
	&"kick": 0.16,
	&"snare": 0.14,
	&"clap": 0.12,
	&"hat": 0.05,
	&"open_hat": 0.25,
	&"tom": 0.2,
	&"perc": 0.07,
	&"cymbal": 0.6,
}
const DRUM_DECAY: float = 0.12
const SYNTH_RELEASE: float = 0.25
## How far a held synth note sinks from its attack while it holds.
const SYNTH_HOLD: float = 0.75

## Where the song is: the step counted from the transport's start (as the
## engine's `count`) plus how far into it, at `since` on the wall clock
## (seconds, as `SongPlayer` reads it), and the song's step there.
var count_place: float = 0.0
var song_step: int = 0
var since: float = 0.0
## Frames the engine had rendered when it began to rest, to work out how far
## to move it on when it wakes.
var frames_then: int = 0
## For a song of sections: the step count the song's top is on (its place is
## the count less this), kept by `SongPlayer`.
var song_top: int = 0
## Whether the place stands at where the transport started (`count_place`)
## though it plays: started as its engine woke, the song is not heard until
## the engine mixes its first block, up to a mix later. Run from the press,
## the clock was ahead of the engine when it was first heard, and the place
## went back. Until the next rest (`begin`).
var held: bool = false
var levels: PackedFloat32Array = PackedFloat32Array()
var notes: PackedInt32Array = PackedInt32Array()
var voices: PackedInt32Array = PackedInt32Array()

## For each track: when its last note began, how loud, and until when a
## synth note holds.
var _hit_at: PackedFloat32Array = PackedFloat32Array()
var _hit: PackedFloat32Array = PackedFloat32Array()
var _held_until: PackedFloat32Array = PackedFloat32Array()
var _last_count: int = -1


## Start keeping time from where the song is: `count` steps since the
## transport started and `into` of the way through the next, the song at
## `step`, at `now`.
func begin(count: int, into: float, step: int, now: float, frames: int, tracks: int) -> void:
	count_place = maxf(count, 0) + clampf(into, 0.0, 0.999)
	song_step = step
	since = now
	frames_then = frames
	_last_count = maxi(count, 0)
	held = false
	# (Packed arrays are values: each is sized where it is kept.)
	levels.resize(tracks)
	_hit_at.resize(tracks)
	_hit.resize(tracks)
	_held_until.resize(tracks)
	levels.fill(0.0)
	_hit.fill(0.0)
	_hit_at.fill(-INF)
	_held_until.fill(-INF)
	notes.resize(tracks)
	notes.fill(-1)
	voices.resize(tracks)
	voices.fill(0)


## The transport started again at `now`, the engine having rendered
## `frames`: from the top of its loop, and of a song of sections from
## `place`, the step in the song it starts on (an entry's start: FROM HERE).
## `hold`: it stands there until its engine is heard (`held`).
func restart(now: float, frames: int, place: int = 0, hold: bool = false) -> void:
	count_place = 0.0
	song_step = 0
	since = now
	frames_then = frames
	song_top = -place
	held = hold
	_last_count = -1


## Where the song is at `now`, in steps since the transport started, for a
## song at `tempo` that is `playing`.
func place(now: float, tempo: float, playing: bool) -> float:
	if not playing or held:
		return count_place
	return count_place + (now - since) * tempo / 60.0 * Song.STEPS_PER_BEAT


## Where the song is at `now` in the song itself: its step, `length` steps
## round, and how far into it.
func song_place(now: float, tempo: float, playing: bool, length: int) -> float:
	var at: float = place(now, tempo, playing)
	var counted: int = floori(at)
	var heard: int = posmod(song_step + counted - floori(count_place), maxi(length, 1))
	return heard + (at - counted)


## Moves on to `now` and works out what the song is doing there: returns the
## song's step heard, having played the steps gone by as data onto the
## levels. `step_of`, if given, says which step of the loop a count plays
## (a song of sections: -1 past its end).
func advance(player: SongPlayer, now: float, step_of: Callable = Callable()) -> int:
	var song: Song = player.song
	if levels.size() != song.tracks.size() or _hit_at.size() != song.tracks.size():
		# Asked before it began to keep time (its player was not yet, or no
		# longer, in the mixer): from silence, here.
		begin(0, 0.0, 0, now, frames_then, song.tracks.size())
	var at: float = place(now, song.tempo, player.playing)
	var counted: int = floori(at)
	var length: int = maxi(song.length, 1)
	if player.playing:
		# Every step begun since the last frame is played, as data.
		var from: int = maxi(_last_count + 1, counted - length + 1)
		for count: int in range(from, counted + 1):
			var step: int = _step(count, length, step_of)
			if step >= 0:
				_play_step(player, step, now)
		_last_count = counted
	_fade(song, now)
	if not player.playing and step_of.is_valid():
		return 0
	return _step(counted, length, step_of)


func _step(count: int, length: int, step_of: Callable) -> int:
	if step_of.is_valid():
		return step_of.call(count)
	return posmod(song_step + count - floori(count_place), length)


## How many frames of output went by unheard since it began to rest, at
## `rate` frames a second, given that the engine had rendered `frames` by
## the time it stopped being mixed.
func frames_missed(now: float, rate: float, frames: int) -> int:
	return maxi(roundi((now - since) * rate) - (frames - frames_then), 0)


func _play_step(player: SongPlayer, step: int, now: float) -> void:
	var song: Song = player.song
	var step_seconds: float = 60.0 / song.tempo / Song.STEPS_PER_BEAT
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		if not player.is_audible(index):
			continue
		var here: Array[Note] = track.notes_at(step % track.length)
		if here.is_empty():
			continue
		var loudest: int = 0
		var longest: int = 0
		for note: Note in here:
			loudest = maxi(loudest, note.velocity)
			longest = maxi(longest, note.length)
		_hit[index] = clampf(0.35 + 0.65 * loudest / 127.0, 0.0, 1.0)
		_hit_at[index] = now
		notes[index] = here[here.size() - 1].pitch if not track.is_drum() else Note.DRUM_PITCH
		voices[index] = here.size() if not track.is_drum() else 1
		_held_until[index] = now + (longest * step_seconds if not track.is_drum() else 0.0)


func _fade(song: Song, now: float) -> void:
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		var since_hit: float = now - _hit_at[index]
		if track.is_drum():
			var decay: float = DECAYS.get(track.id, DRUM_DECAY)
			levels[index] = _hit[index] * exp(-since_hit / decay)
			if levels[index] < 0.05:
				voices[index] = 0
		elif now < _held_until[index]:
			levels[index] = _hit[index] * (SYNTH_HOLD + (1.0 - SYNTH_HOLD) * exp(-since_hit / 0.3))
		else:
			var gone: float = now - _held_until[index]
			levels[index] = _hit[index] * SYNTH_HOLD * exp(-gone / SYNTH_RELEASE)
			voices[index] = 0
