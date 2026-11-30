class_name ChoirSingers
extends Node
## Who of the Mouth Choir's five heads sings what, once a frame (iteration
## 16, package G): what its synthesizer plays at the step heard (read from
## the track's notes, so a note changed there by hand is sung too), or the
## chord in the hands; the lowest note to the head on the player's left, the
## highest to the right, fewer notes to the heads in the middle and at the
## ends (`heads_for`). A head whose note starts opens its mouth at once and
## jerks back; one with nothing to sing shuts its mouth, and one MOUTHS has
## quiet sleeps.
##
## The mouths take the vowel the synthesizer's VOWEL (its cutoff on the
## vowel filter) is at, and a sound whose filter envelope moves the vowel
## says it on each note (a "ya"); while the player sits at the choir the
## heads look up at them, otherwise out at the glass. The note each sings is
## printed under it (`letters`).
##
## What it costs a frame is `cost_usec` (`chords-measure` writes it as
## `choir_us`); `shown` off, the heads keep still (the god mode panel).

## How much a note's voice opens a mouth, at the least and at the track's
## loudest (`SongPlayer.track_level`).
const LEAST_VOICE: float = 0.45
const MORE_VOICE: float = 0.7
## A vowel along the vowel filter's knob, in octaves: A E I O U are 2.31
## apart, a quarter of its travel each.
const VOWEL_OCTAVES: float = 2.31
## How big the heads are at each SIZE, TINY to GIANT.
const GROWN: Array[float] = [0.8, 0.9, 1.0, 1.12, 1.25]
## How far up the heads look while they sing to the room, and while the
## player sits at the choir, over looking straight at the camera.
const LOOK_UP: float = 0.08
## The filter's type that is the vowel filter.
const VOWEL_TYPE: int = 4

## Whether the heads move at all (the god mode panel's switch; for measuring
## what they cost). Static: a test that turns it off puts it back.
static var shown: bool = true

## The five heads, the player's left first, and the letters under them.
var heads: Array[ChoirHead] = []
var letters: Array[Label3D] = []
## What each head sings now: its pitch, or -1.
var pitches: PackedInt32Array = PackedInt32Array([-1, -1, -1, -1, -1])
## Its script's time a frame, eased, and all told (microseconds).
var cost_usec: float = 0.0
var spent_usec: int = 0

var _choir: MouthChoir
## What the track plays at each step of its loop (sorted), and what starts
## there; worked out again when the song changes.
var _steps: Array[PackedInt32Array] = []
var _starts: Array[PackedInt32Array] = []
var _seen: Array = []
var _last_step: int = -1
var _hand_at: int = -1
## Seconds since each head's note last started (the "ya").
var _since: PackedFloat32Array = PackedFloat32Array([9.0, 9.0, 9.0, 9.0, 9.0])
## What the letters were last given: each head's pitch, and the key.
var _lettered: PackedInt32Array = PackedInt32Array([-1, -1, -1, -1, -1])
var _lettered_key: String = ""
## The sound's filter envelope, and what it was read for (`_envelope`).
var _env: Vector3 = Vector3.ZERO
var _env_for: Array = []


func _init(choir: MouthChoir) -> void:
	_choir = choir
	name = "Singers"


## The heads that sing `count` notes, lowest first: the middle one alone, two
## either side of it, three at the ends and the middle, four all but the
## middle, five all.
static func heads_for(count: int) -> Array[int]:
	match clampi(count, 0, ChoirStyle.VOICES):
		0:
			return []
		1:
			return [2]
		2:
			return [1, 3]
		3:
			return [0, 2, 4]
		4:
			return [0, 1, 3, 4]
	return [0, 1, 2, 3, 4]


func _process(delta: float) -> void:
	if not shown:
		return
	var started: int = Time.get_ticks_usec()
	_sing(minf(delta, 0.1))
	var spent: int = Time.get_ticks_usec() - started
	spent_usec += spent
	cost_usec = lerpf(cost_usec, spent, 0.05)


# --- inside ---


func _sing(delta: float) -> void:
	var music: SongPlayer = _choir.music
	var track: int = _choir.track
	if track < 0:
		return
	var sounding: PackedInt32Array = PackedInt32Array()
	var starting: PackedInt32Array = PackedInt32Array()
	var hand: PackedInt32Array = _choir.singing_hand()
	if not hand.is_empty():
		sounding = hand
		if _choir.struck_at != _hand_at:
			_hand_at = _choir.struck_at
			starting = hand
	elif music.playing:
		_know_the_notes(music, track)
		var step: int = music.track_step(track)
		if step >= 0 and step < _steps.size():
			sounding = _steps[step]
			if step != _last_step:
				starting = _starts[step]
		_last_step = step
	var poke: Vector2i = _choir.poked()
	var singers: Array[int] = heads_for(sounding.size())
	var top: int = maxi(sounding.size() - ChoirStyle.VOICES, 0)
	var awake: Array[int] = heads_for(_choir.style.mouths)
	var heard: bool = music.is_audible(track)
	var voice: float = LEAST_VOICE + MORE_VOICE * music.track_level(track) if heard else 0.0
	voice = clampf(voice, 0.0, 1.0)
	var vowel: float = _vowel(music, track)
	var env: Vector3 = _envelope(music, track)
	var beat: float = music.beat_phase if music.playing else 0.0
	var grown: float = GROWN[_choir.style.size]
	var camera: Camera3D = get_viewport().get_camera_3d() if _choir.focused else null
	var facing: bool = camera != null and not _choir.looking_at_room
	for index: int in heads.size():
		var head: ChoirHead = heads[index]
		var at: int = singers.find(index)
		var pitch: int = sounding[top + at] if at >= 0 else -1
		var hit: bool = pitch >= 0 and pitch in starting
		if poke.x == index:
			pitch = poke.y
			hit = hit or _since[index] > 0.5
		pitches[index] = pitch
		if hit:
			_since[index] = 0.0
		_since[index] += delta
		head.asleep = pitch < 0 and not index in awake
		var said: float = vowel + _ya(env, _since[index])
		var aim: Vector2 = Vector2(0.0, LOOK_UP)
		if facing:
			aim = _towards(head, camera.global_position)
		head.sing(voice if pitch >= 0 else 0.0, hit, said, aim, beat, grown, delta)
	_letter(music)


## The track's notes by step: what sounds at each step of its loop and what
## starts there, worked out again only when the song (or the section shown,
## or the track) has changed.
func _know_the_notes(music: SongPlayer, track: int) -> void:
	var item: Track = music.song.tracks[track]
	var now: Array = [music.revision, music.song.section, track, item.length]
	if now == _seen:
		return
	_seen = now
	_steps.clear()
	_starts.clear()
	_steps.resize(item.length)
	_starts.resize(item.length)
	for step: int in item.length:
		_steps[step] = PackedInt32Array()
		_starts[step] = PackedInt32Array()
	for note: Note in item.notes:
		if note.step >= item.length:
			continue
		_starts[note.step].append(note.pitch)
		for step: int in range(note.step, mini(note.step + note.length, item.length)):
			if not note.pitch in _steps[step]:
				_steps[step].append(note.pitch)
	for step: int in item.length:
		_steps[step].sort()


## Where along A E I O U the synthesizer's vowel is (0 to 4): its cutoff's
## place along the knob as it is heard (a hand on it, a lane).
func _vowel(music: SongPlayer, track: int) -> float:
	var info: Dictionary = music.param_info("cutoff", track)
	return Param.position(info, music.knob_value("cutoff", track)) * 4.0


## The filter's envelope, if the sound is on the vowel filter: how far it
## throws the vowel (octaves), how fast it falls (seconds) and where it
## stays (0 to 1). Read again only when the song or the sound changes.
func _envelope(music: SongPlayer, track: int) -> Vector3:
	var now: Array = [music.revision, track, music.song.tracks[track].patch]
	if now == _env_for:
		return _env
	_env_for = now
	_env = Vector3.ZERO
	if roundi(music.get_param("filter_type", track)) == VOWEL_TYPE:
		_env = Vector3(
			music.get_param("filter_env", track),
			maxf(music.get_param("filter_decay", track), 0.02),
			music.get_param("filter_sustain", track)
		)
	return _env


## How many vowels a note's start throws the mouth past the knob's: a "ya".
static func _ya(env: Vector3, since: float) -> float:
	if env.x == 0.0:
		return 0.0
	var left: float = env.z + (1.0 - env.z) * exp(-since / env.y)
	return env.x * left / VOWEL_OCTAVES


## How a head turns to look at a point: about its up, and back.
static func _towards(head: ChoirHead, point: Vector3) -> Vector2:
	var local: Vector3 = head.to_local(point) - Vector3(0.0, 0.12, 0.0)
	var flat: float = Vector2(local.x, local.z).length()
	var yaw: float = atan2(-local.x, -local.z)
	return Vector2(yaw, atan2(local.y, flat) + LOOK_UP)


## The note each head sings, under it, as the song's key spells it (spelled
## again only when its pitch or the key changes).
func _letter(music: SongPlayer) -> void:
	var key: String = music.song.key.label()
	for index: int in letters.size():
		var pitch: int = pitches[index]
		if pitch == _lettered[index] and key == _lettered_key:
			continue
		_lettered[index] = pitch
		letters[index].text = music.song.key.spell(pitch) if pitch >= 0 else ""
	_lettered_key = key
