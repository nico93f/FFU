class_name DanceClock
extends RefCounted
## What every dance reads: the song as it is being heard, taken from `Music`
## once a frame for everybody instead of once a dancer. A thousand aliens ask
## this for the beat; none of them asks `Music`.
##
## There is one, `DanceClock.now()`. Whoever runs dancers calls its
## `tick(delta)` once a frame before them (the `Crowd` does). A `Dance` on a
## creature nobody runs ticks it itself.
##
## `--dance-clock=fixed` on the command line (`tools/shot.sh --arg
## dance-clock=fixed`) makes it a clock of its own instead of the song's:
## 120 beats a minute counted in game time, every part of the song hit on
## every beat. For pictures that must come out the same twice, frame for
## frame, before and after a change: the song itself is heard in real time
## and never lands on the same frames twice.
##
## How hard they dance is how much music there is (`density`), not only
## whether the transport runs: an empty song playing moves nobody, a few
## chords far apart a sway, a full groove with drums and bass the whole
## dance. Every part is listened to for how often it hits (`busy`), and the
## drums and the bass count for more than the keys and the lead. `energy`
## is that, eased, and 0 while stopped; near aliens (`Dance`) and far ones
## (`far_crowd.glsl`, through `FarCrowd`) both scale by it.
##
## Reads `Music` only.

## What an alien listens to. Each is one or more of the engine's tracks.
enum Ear { KICK, SNARE, HAT, BASS, KEYS, LEAD }

const EARS: int = 6
const TRACKS: Array[Array] = [
	[&"kick"],
	[&"snare", &"clap", &"tom"],
	[&"hat", &"open_hat", &"perc", &"cymbal"],
	[&"bass"],
	[&"keys"],
	[&"lead"],
]
const BEATS_A_BAR: float = 4.0
## How fast everybody gets going when the music starts, and winds down when
## it stops, per second.
const WAKE: float = 2.2
const WIND_DOWN: float = 1.6
## How much music there is (`density`): every part, by `Ear`, counts for
## this much at its fullest (the drums and the bass most), and is at its
## fullest hitting this many times a beat. A part that sounds at all counts
## for at least `SOUNDING` of its share, however seldom it hits (a chord
## held for bars).
const SHARE: Array[float] = [0.35, 0.2, 0.2, 0.25, 0.1, 0.1]
const FULL: Array[float] = [1.0, 0.5, 1.0, 0.5, 0.5, 1.0]
const SOUNDING: float = 0.3
## A hit: a part's level rising this much from the lowest it fell to since
## its last hit, and this much at least (`HEARD`); and falling this much off
## its top before the next can come. How often a part hits is counted over
## about this many beats, and how much music there is settles over this
## many seconds, so that the dancing does not twitch from beat to beat.
const RISE: float = 0.25
const FALL: float = 0.1
const BUSY_BEATS: float = 4.0
const SETTLE: float = 0.8
## A track counts as playing while it has been this loud within this many
## beats, and how fast those who listen to it warm to it and cool off.
const HEARD: float = 0.2
const QUIET_AFTER: float = 6.0
const WARM: float = 2.5
const COOL: float = 0.6
## How fast a hit fades, per second.
const PUNCH_FADE: float = 7.0
## The laptop's spin-back at full spin runs the dances backwards this many
## times as fast as they go forwards (the record's own speed, in the
## engine's `deck.rs`).
const SPUN_BACK: float = 3.2
const FIXED_ARG: String = "--dance-clock=fixed"
## The fixed clock's tempo, in beats a second.
const FIXED_TEMPO: float = 2.0
## The shader global that what creatures wear reads to move with the music
## (`shaders/item_finish.gdshaderinc` in the creature kit): the beat, the
## seconds, the kick, and the whirl.
const WEAR_CLOCK: StringName = &"wear_clock"
## How fast the whirl turns (radians a second: a propeller cap's propeller),
## standing about, with the music going, and on a kick.
const WHIRL_IDLE: float = 5.0
const WHIRL_PLAYING: float = 9.0
const WHIRL_KICK: float = 14.0
## A held pose catching up (the god mode's glitch, `hold`): the longest step
## the bodies' springs take, and the most of them at once (a tenth of a
## second of springs: a body is all but in its new pose, and the frame the
## beat moves on in costs no more than three frames' worth of bodies). The
## near bodies snap over this many frames, by turns, for the same reason.
const POSE_STEP: float = 1.0 / 30.0
const POSE_STEPS: int = 3
const POSE_TURNS: int = 3

static var _shared: DanceClock = null

## Following a clock of its own (`--dance-clock=fixed`), not the song.
var fixed: bool = false

## The frame this was last brought up to date in.
var frame: int = -1
var playing: bool = false
## How hard everybody dances: `density`, eased, and 0 with the music
## stopped. Every dance scales by it.
var energy: float = 0.0
## How much music there is, 0 (nothing sounds) to 1 (a full groove), from
## how many parts sound and how busy each is, settled; and how many hits a
## beat each `Ear` has had lately.
var density: float = 0.0
var busy: PackedFloat32Array = _filled(0.0)
## Beats since the music started, and how many go by in a second.
var beat: float = 0.0
var beats_a_second: float = 2.0
## Seconds this has been running: for a shiver that is not in time.
var seconds: float = 0.0
## By `Ear`: how loud it is right now (0 to 1, as `Music.level`), the same
## with a tail (a hit that fades), whether it has been playing lately (0 to
## 1, slow), and where its last note sits in its register (`Music.pitch`).
var level: PackedFloat32Array = _filled(0.0)
var punch: PackedFloat32Array = _filled(0.0)
var alive: PackedFloat32Array = _filled(0.0)
var pitch: PackedFloat32Array = _filled(0.5)
## How open the master filter is, and how much the held effect has taken
## over.
var open: float = 1.0
var fx: float = 0.0
## An angle that turns faster while the music plays and jumps on the kick.
var whirl: float = 0.0

## --- The god mode's glitches (`Glitches`, docs/specs/16-god-mode.md) set
## these two, and nothing else does. At rest (both 0) the bodies are given
## the song's own place, as ever. ---
## Bodies on a few frames: the beat (and the hits) the bodies are given move
## on only every so many seconds, and stand still between. 0: every frame.
var hold: float = 0.0
## Lag: how many beats behind the song the bodies are given their beat.
var behind: float = 0.0
## The song's own place, in beats, whatever the bodies are given (`beat`).
var song_beat: float = 0.0
## How many times the held beat has moved on: a near alien snaps to its new
## pose when this changes (`Alien.update`).
var steps: int = 0
## For whatever moves the bodies' springs on a time step of its own (the far
## crowd, on the card): the step to take this frame, and how many of them.
## The frame's own, once, unless the beat is held: then none while it is
## held, and what was missed, in a few steps, as it moves on.
var pose_step: float = 0.0
var pose_steps: int = 1
## How many frames ago the held beat last moved on (0 in that frame).
var frames_held: int = 0

var _bars: int = 0
var _last_phase: float = 0.0
## Beats since each was last heard. They start as not heard for a long time.
var _quiet: PackedFloat32Array = _filled(1000.0)
## Each part's top since its last hit while it is still rising (-1 once it
## has fallen off it), and the lowest it has fallen to since.
var _top: PackedFloat32Array = _filled(-1.0)
var _low: PackedFloat32Array = _filled(0.0)
## Each part's hit as it is heard (`punch` is what the bodies are given of
## it), the loudest of it since the held beat last moved on, and how long
## the beat has been held.
var _heard: PackedFloat32Array = _filled(0.0)
var _peak: PackedFloat32Array = _filled(0.0)
var _held: float = 0.0


## The one clock everybody reads.
static func now() -> DanceClock:
	if _shared == null:
		_shared = DanceClock.new()
		_shared.fixed = OS.get_cmdline_user_args().has(FIXED_ARG)
	return _shared


func tick(delta: float) -> void:
	frame = Engine.get_process_frames()
	seconds += delta
	if fixed:
		_tick_fixed(delta)
	else:
		_tick_song(delta)
	_give(delta)
	# What is worn moves with the song itself, whatever the bodies are given.
	whirl = fposmod(
		whirl + delta * (WHIRL_IDLE + WHIRL_PLAYING * energy + WHIRL_KICK * _heard[Ear.KICK]),
		TAU * 1000.0
	)
	RenderingServer.global_shader_parameter_set(
		WEAR_CLOCK, Vector4(song_beat, seconds, _heard[Ear.KICK], whirl)
	)


## What the bodies are given of the song: its own place and hits, or (the god
## mode's glitches) a beat that lags `behind` and moves on every `hold`
## seconds only, with the loudest of each part's hit since it last did.
func _give(delta: float) -> void:
	var wanted: float = song_beat - behind
	pose_step = delta
	pose_steps = 1
	if hold <= 0.0:
		beat = wanted
		for ear: int in EARS:
			punch[ear] = _heard[ear]
		_held = 0.0
		return
	_held += delta
	frames_held += 1
	for ear: int in EARS:
		_peak[ear] = maxf(_peak[ear], _heard[ear])
	if _held < hold:
		pose_step = 0.0
		return
	frames_held = 0
	# The springs catch up what they stood still for, in steps they can take.
	pose_steps = clampi(ceili(_held / POSE_STEP), 1, POSE_STEPS)
	pose_step = minf(_held / pose_steps, POSE_STEP)
	_held = 0.0
	steps += 1
	beat = wanted
	for ear: int in EARS:
		punch[ear] = _peak[ear]
		_peak[ear] = 0.0


func _tick_song(delta: float) -> void:
	var now_playing: bool = Music.playing
	var phase: float = Music.bar_phase
	if now_playing and not playing:
		_bars = 0
	elif phase < _last_phase - 0.5:
		_bars += 1
	_last_phase = phase
	playing = now_playing
	beats_a_second = Music.song.tempo / 60.0
	# The laptop's freeze holds everybody still where they are, and its
	# spin-back runs them backwards, and holds them there once it has
	# stopped spinning; let go, they are back in time with the song at once.
	# (The slowdown and the tape stop need nothing here: the song's own beat
	# slows and stops.)
	if Music.deck(&"freeze") > 0.5:
		pass
	elif Music.deck(&"rewind") > 0.5:
		song_beat -= Music.deck(&"spin") * SPUN_BACK * beats_a_second * delta
	else:
		song_beat = (_bars + phase) * BEATS_A_BAR
	open = Music.filter_open
	fx = Music.fx
	var fade: float = exp(-PUNCH_FADE * delta)
	var forget: float = exp(-delta * beats_a_second / BUSY_BEATS)
	var music: float = 0.0
	for ear: int in EARS:
		var loud: float = 0.0
		for track: StringName in TRACKS[ear]:
			loud = maxf(loud, Music.level(track))
		level[ear] = loud
		_heard[ear] = maxf(loud, _heard[ear] * fade)
		_quiet[ear] = 0.0 if loud > HEARD else _quiet[ear] + delta * beats_a_second
		if _quiet[ear] < QUIET_AFTER and playing:
			alive[ear] = minf(alive[ear] + delta * WARM, 1.0)
		else:
			alive[ear] = maxf(alive[ear] - delta * COOL, 0.0)
		busy[ear] *= forget
		if _hit(ear, loud) and playing:
			busy[ear] += 1.0 / BUSY_BEATS
		var full: float = clampf(busy[ear] / FULL[ear], 0.0, 1.0)
		music += SHARE[ear] * alive[ear] * lerpf(SOUNDING, 1.0, full)
	# Its square root: a little music already moves them a little.
	var target: float = sqrt(clampf(music, 0.0, 1.0))
	density = lerpf(target, density, exp(-delta / SETTLE))
	if absf(density - target) < 0.001:
		density = target
	_ease(density if playing else 0.0, delta)
	pitch[Ear.BASS] = Music.pitch(&"bass")
	pitch[Ear.KEYS] = Music.pitch(&"keys")
	pitch[Ear.LEAD] = Music.pitch(&"lead")


## The clock of its own: the beat counted in game time, every ear hit on
## every beat (the snares on two and four), the notes going up and down.
func _tick_fixed(delta: float) -> void:
	playing = true
	beats_a_second = FIXED_TEMPO
	song_beat += delta * FIXED_TEMPO
	density = 1.0
	_ease(1.0, delta)
	open = 1.0
	fx = 0.0
	var fade: float = exp(-PUNCH_FADE * delta)
	var since: float = fposmod(song_beat, 1.0)
	for ear: int in EARS:
		var loud: float = exp(-since * 5.0)
		if ear == Ear.SNARE and posmod(floori(song_beat), 2) == 0:
			loud = 0.0
		level[ear] = loud
		_heard[ear] = maxf(loud, _heard[ear] * fade)
		alive[ear] = minf(alive[ear] + delta * WARM, 1.0)
	for ear: int in [Ear.BASS, Ear.KEYS, Ear.LEAD]:
		pitch[ear] = 0.5 + 0.35 * sin(song_beat * 0.9 + ear)


## Whether a part has just hit: risen far enough from the lowest it fell to
## since its last hit. A chord held, or a pad that wobbles a little, is one
## hit, however long it lasts.
func _hit(ear: int, loud: float) -> bool:
	if _top[ear] >= 0.0:
		_top[ear] = maxf(_top[ear], loud)
		if loud < _top[ear] - FALL:
			_top[ear] = -1.0
			_low[ear] = loud
		return false
	_low[ear] = minf(_low[ear], loud)
	if loud > HEARD and loud > _low[ear] + RISE:
		_top[ear] = loud
		return true
	return false


## Everybody's energy towards where it is going: quick to get going, slower
## to wind down.
func _ease(goal: float, delta: float) -> void:
	energy = move_toward(energy, goal, delta * (WAKE if goal > energy else WIND_DOWN))


static func _filled(value: float) -> PackedFloat32Array:
	var made: PackedFloat32Array = PackedFloat32Array()
	made.resize(EARS)
	made.fill(value)
	return made
