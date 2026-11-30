class_name LugPath
extends RefCounted
## The Lug's one knob: a path through every parameter of a synth track, from
## SUB through ROUND, PLUCK and RUBBER to GROWL, that sounds good everywhere
## on it. A helping wheel: it belongs to the game, and the engine knows
## nothing of it (it is given the knobs' values like any patch).
##
## The five sounds are anchors at 0, 0.25, 0.5, 0.75 and 1 (`ANCHORS`).
## Between two of them every moving knob goes straight from one value to the
## other, those the engine turns on an exponential curve (a frequency, a
## time) on that curve (`EXP`). What is not a number cannot go part of the
## way: the second oscillator turns from a sine into a saw at RUBBER
## (`STEPS`), where it is silent, so the change is never heard. Each anchor
## is as loud to the ear as the others (`LEVEL_DB`, measured on a bass line
## over four chords: within about a decibel and a half, -33.5 to -35.2 dBA,
## on the lo-fi phrase the design was rendered with). Until iteration 15's
## package B the path set the track's `level` to get there; since then the
## level is the synthesizer's (the mix's, which the player sets), and the
## two oscillators' levels carry it instead (`OSC_LEVELS`, scaled down from
## SUB, the loudest: the synth is linear from its oscillators to its level,
## so a point sounds the same, to the bit nearly, at `level()`). The knobs
## that do not move are `FIXED`: every other synth knob, set so that a sound
## chosen before (a wavetable bass on the keyboard) does not linger.
##
## SUB: a sine, a little saw under a low filter. ROUND: the saw comes in,
## warm and full. PLUCK: the filter opens wide on the strike and closes as
## the note dies away. RUBBER: the resonance rises and the filter snaps
## shut fast, a squelch with a little glide; the sine has gone. GROWL: a
## second saw comes in detuned, bending the first (FM), and the filter
## wobbles on the eighths.
##
## Rendered and measured over 21 points of the path with
## `tools/render.sh`: see "As built by package F" in
## docs/specs/08-easy-instruments.md.

## The five words round the knob, at 0, 0.25, 0.5, 0.75 and 1.
const WORDS: Array[String] = ["SUB", "ROUND", "PLUCK", "RUBBER", "GROWL"]
## What a sound on the path is called on a track (`Track.patch`): "Lug,
## pluck". The knob reads a track's sound back when its name starts so.
const NAME: String = "Lug"
## Where the knob starts on a track that has never had a sound from it.
const HOME: float = 0.25

## Every synth knob the path sets and does not move.
const FIXED: Dictionary[String, float] = {
	"echo": 0.0,
	"reverb": 0.0,
	"vel_amp": 0.7,
	"osc1_shape": 2.0,
	"osc2_semi": 0.0,
	"fm_env": 0.0,
	"fm_decay": 1.0,
	"noise": 0.0,
	"tine": 0.0,
	"tine_semi": 36.0,
	"tine_decay": 0.6,
	"wave_table": 0.0,
	"wave_position": 0.0,
	"wave_vel": 0.0,
	"wave_env": 0.0,
	"wave_lfo": 0.0,
	"wave_unison": 1.0,
	"wave_detune": 20.0,
	"wave_width": 0.6,
	"wave_attack": 0.001,
	"wave_decay": 0.8,
	"wave_sustain": 0.0,
	"wave_release": 0.5,
	"wave_lfo_shape": 0.0,
	"wave_lfo_rate": 0.5,
	"wave_lfo_sync": 0.0,
	"filter_attack": 0.001,
	"filter_key": 0.0,
	"filter_type": 0.0,
	"filter_slope": 0.0,
	"drive": 0.0,
	"drive_shape": 0.0,
	"drive_place": 1.0,
	"lfo_shape": 0.0,
	"lfo_rate": 5.0,
	"lfo_sync": 7.0,
	"lfo_pitch": 0.0,
	"lfo_amp": 0.0,
	"lfo_pan": 0.0,
	"spread": 0.0,
	"chorus": 0.0,
	"chorus_rate": 0.6,
	# Iteration 16, package B: no delay or hold on an envelope, LFO 1 free
	# at no phase, no accent, and no route of the matrix (a sound chosen
	# before keeps none under the Lug's).
	"wave_delay": 0.0,
	"wave_hold": 0.0,
	"filter_delay": 0.0,
	"filter_hold": 0.0,
	"filter_vel": 0.0,
	"accent": 0.0,
	"accent_from": 100.0,
	"amp_delay": 0.0,
	"amp_hold": 0.0,
	"lfo_trigger": 0.0,
	"lfo_phase": 0.0,
	"lfo_delay": 0.0,
	"lfo_fade": 0.0,
	"lfo2_shape": 0.0,
	"lfo2_rate": 1.0,
	"lfo2_sync": 0.0,
	"lfo2_trigger": 0.0,
	"lfo2_phase": 0.0,
	"lfo2_delay": 0.0,
	"lfo2_fade": 0.0,
	"env2_delay": 0.0,
	"env2_attack": 0.001,
	"env2_hold": 0.0,
	"env2_decay": 0.8,
	"env2_sustain": 0.0,
	"env2_release": 0.5,
	"mod1_source": 0.0,
	"mod1_target": 2.0,
	"mod1_amount": 0.0,
	"mod2_source": 0.0,
	"mod2_target": 2.0,
	"mod2_amount": 0.0,
	"mod3_source": 0.0,
	"mod3_target": 2.0,
	"mod3_amount": 0.0,
	"mod4_source": 0.0,
	"mod4_target": 2.0,
	"mod4_amount": 0.0,
	# Iteration 16, package C: OSC 1 at the note, no stack on OSC 2, no sub
	# (the path's SUB is the second oscillator's sine), the track's table, no
	# key tracking or snap of the position.
	"osc1_semi": 0.0,
	"osc1_detune": 0.0,
	"osc2_unison": 1.0,
	"osc2_unison_detune": 20.0,
	"osc2_unison_width": 0.6,
	"osc2_table": 0.0,
	"sub_level": 0.0,
	"sub_octave": 0.0,
	"sub_shape": 0.0,
	"wave_key": 0.0,
	"wave_snap": 0.0,
}

## The knobs that move, at SUB, ROUND, PLUCK, RUBBER and GROWL.
const ANCHORS: Dictionary[String, Array] = {
	"osc1_level": [0.25, 0.8, 1.0, 1.0, 0.62],
	"osc2_level": [1.0, 0.55, 0.6, 0.0, 0.62],
	"osc2_detune": [0.0, 0.0, 0.0, 0.0, 24.0],
	"fm": [0.0, 0.0, 0.0, 0.0, 0.7],
	"cutoff": [240.0, 480.0, 170.0, 380.0, 520.0],
	"resonance": [0.05, 0.08, 0.25, 0.6, 0.4],
	"filter_env": [0.4, 1.2, 3.6, 3.2, 1.4],
	"filter_decay": [0.25, 0.4, 0.4, 0.22, 0.35],
	"filter_sustain": [0.0, 0.0, 0.0, 0.0, 0.4],
	"filter_release": [0.1, 0.2, 0.3, 0.15, 0.2],
	"attack": [0.004, 0.005, 0.002, 0.003, 0.005],
	"decay": [0.4, 0.8, 0.55, 0.35, 0.5],
	"sustain": [0.9, 0.75, 0.15, 0.35, 0.9],
	"release": [0.1, 0.15, 0.15, 0.1, 0.12],
	"vel_tone": [0.2, 0.3, 0.5, 0.5, 0.3],
	"lfo_filter": [0.0, 0.0, 0.0, 0.0, 0.45],
	"glide": [0.0, 0.0, 0.0, 0.05, 0.03],
}
## How loud each of the five is, in decibels: set by ear, that is by the
## A-weighted level of each alone. Until iteration 15's package B the
## track's `level` was that, as a gain; now the oscillators' levels are
## scaled by it from the loudest (`OSC_LEVELS`), and the level the Lug puts
## on a synthesizer with another sound is the loudest's (`level()`).
const LEVEL_DB: Array[float] = [-4.3, -7.4, -4.6, -6.1, -10.9]
## The knobs that carry the loudness along the path.
const OSC_LEVELS: Array[String] = ["osc1_level", "osc2_level"]
## The knobs the engine turns on an exponential curve, which move along it.
const EXP: Array[String] = [
	"cutoff", "filter_decay", "filter_release", "attack", "decay", "release"
]
## Choices along the path: where each changes, and its value before and
## after. Each changes where what it shapes is silent.
const STEPS: Dictionary[String, Vector3] = {"osc2_shape": Vector3(0.75, 0.0, 2.0)}
## A track's sound is taken to be a point of the path when it is this near
## one (see `distance`).
const NEAR_ENOUGH: float = 0.02


## Every knob of the sound at a point of the path, 0 (SUB) to 1 (GROWL):
## not its level, which is the synthesizer's.
static func at(where: float) -> Dictionary[String, float]:
	var t: float = clampf(where, 0.0, 1.0)
	var out: Dictionary[String, float] = FIXED.duplicate()
	for param: String in ANCHORS:
		out[param] = _value(param, t)
	for param: String in STEPS:
		var change: Vector3 = STEPS[param]
		out[param] = change.y if t <= change.x else change.z
	return out


## The level the Lug puts on a synthesizer that had another sound: at it
## every point of the path is as loud as it was when the path set the level
## itself (the loudest point's, SUB's).
static func level() -> float:
	return db_to_linear(float(LEVEL_DB.max()))


## How much the oscillators are turned down at a point, from the loudest
## point: what the track's level was turned down by before.
static func loudness(where: float) -> float:
	var loudest: float = LEVEL_DB.max()
	return db_to_linear(_between(LEVEL_DB, clampf(where, 0.0, 1.0), false) - loudest)


## A moving knob's value at a point: along its anchors, and the oscillators'
## levels turned down by `loudness`.
static func _value(param: String, t: float) -> float:
	var value: float = _between(ANCHORS[param], t, param in EXP)
	return value * loudness(t) if param in OSC_LEVELS else value


## The sound at a point, as a patch called "Lug, pluck" (the nearest word).
static func patch(where: float) -> Patch:
	var made: Patch = Patch.new()
	made.name = "%s, %s" % [NAME, word(where).to_lower()]
	made.kind = Track.SYNTH
	made.params = at(where)
	return made


## The word nearest a point of the path.
static func word(where: float) -> String:
	return WORDS[clampi(roundi(clampf(where, 0.0, 1.0) * (WORDS.size() - 1)), 0, WORDS.size() - 1)]


## Where on the path a track's sound is nearest, 0 to 1 (by hundredths),
## going by the knobs that move (not the level, which the player may have
## set on the keyboard).
static func nearest(params: Dictionary[String, float]) -> float:
	var best: float = HOME
	var least: float = INF
	for hundredth: int in 101:
		var t: float = hundredth / 100.0
		var off: float = distance(params, t)
		if off < least:
			least = off
			best = t
	return best


## How far a sound is from a point of the path: the moving knobs' differences
## as parts of how far each moves along the whole path, the root of their
## mean square. 0 is the point itself. The oscillators' levels are compared
## as a pair, whatever they are scaled by together (`osc_scale`), as the
## level is not compared at all: so a point of the path saved before
## iteration 15's package B (its oscillators at the anchors' own levels, its
## loudness in the track's level) is the same point.
static func distance(params: Dictionary[String, float], where: float) -> float:
	var t: float = clampf(where, 0.0, 1.0)
	var sum: float = 0.0
	var scale: float = osc_scale(params, t)
	for param: String in ANCHORS:
		var values: Array = ANCHORS[param]
		var curved: bool = param in EXP
		var theirs: float = _between(values, t, curved)
		var mine: float = params.get(param, theirs)
		if param in OSC_LEVELS:
			mine /= scale
		var low: float = values.min()
		var high: float = values.max()
		if curved:
			low = log(low)
			high = log(high)
			mine = log(maxf(mine, 0.0001))
			theirs = log(theirs)
		var spread: float = maxf(high - low, 0.0001)
		sum += pow((mine - theirs) / spread, 2.0)
	for param: String in STEPS:
		var change: Vector3 = STEPS[param]
		var theirs_step: float = change.y if t <= change.x else change.z
		if not is_equal_approx(params.get(param, theirs_step), theirs_step):
			sum += 1.0
	return sqrt(sum / (ANCHORS.size() + STEPS.size()))


## Whether a track's sound is a point of the path: called "Lug, ..." and
## within `NEAR_ENOUGH` of the point nearest it.
static func is_mine(sound_name: String, params: Dictionary[String, float]) -> bool:
	if not sound_name.begins_with(NAME + ","):
		return false
	return distance(params, nearest(params)) < NEAR_ENOUGH


## How much a sound's two oscillators are turned down together from the
## path's anchors at a point: `loudness(where)` for a sound the path writes
## now, 1 for one it wrote before iteration 15's package B.
static func osc_scale(params: Dictionary[String, float], where: float) -> float:
	var t: float = clampf(where, 0.0, 1.0)
	var path_sum: float = 0.0
	var mine_sum: float = 0.0
	for param: String in OSC_LEVELS:
		var theirs: float = _between(ANCHORS[param], t, false)
		path_sum += theirs
		mine_sum += params.get(param, theirs)
	return maxf(mine_sum / maxf(path_sum, 0.0001), 0.0001)


## Whether a sound of the path was written before iteration 15's package B:
## its oscillators at the anchors' own levels where the path now turns them
## down, its loudness in the track's level instead. Turned, it takes the
## path's level (`level()`) with its oscillators, so as to sound as it did.
static func is_old(params: Dictionary[String, float]) -> bool:
	var t: float = nearest(params)
	return loudness(t) < 0.98 and absf(osc_scale(params, t) - 1.0) < 0.01


static func _between(values: Array, t: float, curved: bool) -> float:
	var place: float = t * (values.size() - 1)
	var from: int = mini(values.size() - 2, int(place))
	var along: float = place - from
	var a: float = values[from]
	var b: float = values[from + 1]
	if curved and a > 0.0 and b > 0.0:
		return exp(lerpf(log(a), log(b), along))
	return lerpf(a, b, along)
