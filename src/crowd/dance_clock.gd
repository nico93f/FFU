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

static var _shared: DanceClock = null

## Following a clock of its own (`--dance-clock=fixed`), not the song.
var fixed: bool = false

## The frame this was last brought up to date in.
var frame: int = -1
var playing: bool = false
## 0 with the music stopped to 1 with it going, eased.
var energy: float = 0.0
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

var _bars: int = 0
var _last_phase: float = 0.0
## Beats since each was last heard. They start as not heard for a long time.
var _quiet: PackedFloat32Array = _filled(1000.0)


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
	whirl = fposmod(
		whirl + delta * (WHIRL_IDLE + WHIRL_PLAYING * energy + WHIRL_KICK * punch[Ear.KICK]),
		TAU * 1000.0
	)
	RenderingServer.global_shader_parameter_set(
		WEAR_CLOCK, Vector4(beat, seconds, punch[Ear.KICK], whirl)
	)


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
		beat -= Music.deck(&"spin") * SPUN_BACK * beats_a_second * delta
	else:
		beat = (_bars + phase) * BEATS_A_BAR
	energy = move_toward(energy, 1.0 if playing else 0.0, delta * (WAKE if playing else WIND_DOWN))
	open = Music.filter_open
	fx = Music.fx
	var fade: float = exp(-PUNCH_FADE * delta)
	for ear: int in EARS:
		var loud: float = 0.0
		for track: StringName in TRACKS[ear]:
			loud = maxf(loud, Music.level(track))
		level[ear] = loud
		punch[ear] = maxf(loud, punch[ear] * fade)
		_quiet[ear] = 0.0 if loud > HEARD else _quiet[ear] + delta * beats_a_second
		if _quiet[ear] < QUIET_AFTER and playing:
			alive[ear] = minf(alive[ear] + delta * WARM, 1.0)
		else:
			alive[ear] = maxf(alive[ear] - delta * COOL, 0.0)
	pitch[Ear.BASS] = Music.pitch(&"bass")
	pitch[Ear.KEYS] = Music.pitch(&"keys")
	pitch[Ear.LEAD] = Music.pitch(&"lead")


## The clock of its own: the beat counted in game time, every ear hit on
## every beat (the snares on two and four), the notes going up and down.
func _tick_fixed(delta: float) -> void:
	playing = true
	beats_a_second = FIXED_TEMPO
	beat += delta * FIXED_TEMPO
	energy = move_toward(energy, 1.0, delta * WAKE)
	open = 1.0
	fx = 0.0
	var fade: float = exp(-PUNCH_FADE * delta)
	var since: float = fposmod(beat, 1.0)
	for ear: int in EARS:
		var loud: float = exp(-since * 5.0)
		if ear == Ear.SNARE and posmod(floori(beat), 2) == 0:
			loud = 0.0
		level[ear] = loud
		punch[ear] = maxf(loud, punch[ear] * fade)
		alive[ear] = minf(alive[ear] + delta * WARM, 1.0)
	for ear: int in [Ear.BASS, Ear.KEYS, Ear.LEAD]:
		pitch[ear] = 0.5 + 0.35 * sin(beat * 0.9 + ear)


static func _filled(value: float) -> PackedFloat32Array:
	var made: PackedFloat32Array = PackedFloat32Array()
	made.resize(EARS)
	made.fill(value)
	return made
