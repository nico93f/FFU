class_name SynthPictures
extends Object
## The pictures of a synthesizer's sound (iteration 15, package D), drawn on
## any `CanvasItem` from the knobs' values, as the engine works them out
## (`audio/core/src/synth.rs`): an oscillator's wave, the wave the two make
## together (FM pushing the first by the second, the tine, the noise), a
## wavetable's frames with the one read lit, the filter's curve (as the
## engine works it out for its voices, `SongPlayer.filter_curve`: any type
## and slope, the resonance's peak, the vowel's formants, where the envelope
## takes the cutoff), the drive's shape (`SongPlayer.drive_curve`), an
## envelope (a straight attack, decay and release falling 60 dB in their
## times), an LFO's wave, the track's level. And a small likeness of a sound
## for its card on the SOUNDS page.

## The waves of an oscillator by the knob's value: sine, triangle, saw,
## square, and the wavetable (drawn from its frame).
const SINE: int = 0
const TRIANGLE: int = 1
const SAW: int = 2
const SQUARE: int = 3
const TABLE: int = 4
const RANDOM: int = 4
const SMOOTH: int = 5
## The filter's picture: 20 Hz to 20 kHz across, +24 dB to -48 dB up.
const LOWEST_HZ: float = 20.0
const HIGHEST_HZ: float = 20000.0
const TOP_DB: float = 24.0
const FOOT_DB: float = -48.0
## How many points a wave is drawn with, and the filter's curve (whose
## resonances and formants are narrow).
const POINTS: int = 96
const CURVE_POINTS: int = 240
const GRID: Color = Color(1.0, 1.0, 1.0, 0.07)
const FIELD: Color = Color(0.0, 0.0, 0.0, 0.35)
## The lowest and highest cutoff the engine takes.
const LOWEST_CUTOFF: float = 30.0
const HIGHEST_CUTOFF: float = 18000.0

static var _hertz: PackedFloat32Array = PackedFloat32Array()

# --- the numbers ---


## One cycle of an oscillator's wave at `phase` (0 to 1), from -1 to 1; a
## wavetable's from its frame's points.
static func sample(
	shape: int, phase: float, frame: PackedFloat32Array = PackedFloat32Array()
) -> float:
	var p: float = phase - floorf(phase)
	match shape:
		SINE:
			return sin(TAU * p)
		TRIANGLE:
			return 1.0 - 4.0 * absf(p - 0.5)
		SAW:
			return 2.0 * p - 1.0
		SQUARE:
			return 1.0 if p < 0.5 else -1.0
	if frame.is_empty():
		return 0.0
	return frame[mini(int(p * frame.size()), frame.size() - 1)]


## A frequency from a share across the filter's picture, and back.
static func hertz_at(share: float) -> float:
	return LOWEST_HZ * pow(HIGHEST_HZ / LOWEST_HZ, clampf(share, 0.0, 1.0))


static func share_of(hertz: float) -> float:
	return log(clampf(hertz, LOWEST_HZ, HIGHEST_HZ) / LOWEST_HZ) / log(HIGHEST_HZ / LOWEST_HZ)


## The frequencies the filter's curve is drawn at, evenly across the
## picture.
static func hertz_points() -> PackedFloat32Array:
	if _hertz.is_empty():
		for index: int in CURVE_POINTS + 1:
			_hertz.append(hertz_at(index / float(CURVE_POINTS)))
	return _hertz


## The length of an LFO's cycle in beats, for a sync setting (`lfo_sync`:
## off, 4 bars ... 1/32, and since iteration 16's package B 8, 16 and 32
## bars after them), or 0 for none.
static func synced_beats(sync: int) -> float:
	var beats: Array[float] = [
		0.0,
		16.0,
		8.0,
		4.0,
		2.0,
		1.0,
		2.0 / 3.0,
		0.5,
		1.0 / 3.0,
		0.25,
		1.0 / 6.0,
		0.125,
		32.0,
		64.0,
		128.0
	]
	return beats[clampi(sync, 0, beats.size() - 1)]


## How long an LFO's cycle is, in seconds: at its rate, or locked to the
## song at its tempo.
static func cycle_seconds(rate: float, sync: int, tempo: float) -> float:
	var beats: float = synced_beats(sync)
	if beats > 0.0:
		return beats * 60.0 / maxf(tempo, 1.0)
	return 1.0 / maxf(rate, 0.001)


# --- the pictures ---


## An oscillator's wave, `cycles` of it across, as loud as `level`.
static func wave(
	on: CanvasItem,
	rect: Rect2,
	shape: int,
	level: float,
	color: Color,
	cycles: float = 1.0,
	frame: PackedFloat32Array = PackedFloat32Array()
) -> void:
	_field(on, rect)
	trace(on, rect, shape, level, color, cycles, frame)


## The same wave's line alone, over whatever is drawn there already (the
## sub over its oscillator: iteration 16, package C).
static func trace(
	on: CanvasItem,
	rect: Rect2,
	shape: int,
	level: float,
	color: Color,
	cycles: float = 1.0,
	frame: PackedFloat32Array = PackedFloat32Array()
) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	var height: float = rect.size.y * 0.42
	for index: int in POINTS + 1:
		var along: float = index / float(POINTS)
		var value: float = sample(shape, along * cycles, frame) * clampf(level, 0.0, 1.0)
		line.append(
			Vector2(rect.position.x + along * rect.size.x, rect.get_center().y - value * height)
		)
	_line(on, line, color, level > 0.001)


## What comes out of the oscillators together, two cycles of the note: the
## first pushed by the second (FM), both at their levels and their own
## pitches, the sub under them (iteration 16, package C), the tine ringing
## over them, a little noise.
static func mix(
	on: CanvasItem, rect: Rect2, values: Dictionary, frames: Array, color: Color
) -> void:
	_field(on, rect)
	var shapes: Array[int] = [
		int(values.get("osc1_shape", SAW)), int(values.get("osc2_shape", SINE))
	]
	var levels: Array[float] = [values.get("osc1_level", 1.0), values.get("osc2_level", 0.0)]
	var ratio: float = pow(
		2.0, (values.get("osc2_semi", 0.0) + values.get("osc2_detune", 0.0) / 100.0) / 12.0
	)
	var first_ratio: float = pow(
		2.0, (values.get("osc1_semi", 0.0) + values.get("osc1_detune", 0.0) / 100.0) / 12.0
	)
	var sub: float = values.get("sub_level", 0.0)
	var sub_ratio: float = 0.25 if values.get("sub_octave", 0.0) >= 0.5 else 0.5
	var sub_wave: int = SQUARE if values.get("sub_shape", 0.0) >= 0.5 else SINE
	var fm: float = values.get("fm", 0.0)
	var tine: float = values.get("tine", 0.0)
	var tine_ratio: float = pow(2.0, values.get("tine_semi", 36.0) / 12.0)
	var noise: float = values.get("noise", 0.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var made: PackedFloat32Array = PackedFloat32Array()
	var loudest: float = 0.001
	for index: int in POINTS * 2 + 1:
		var phase: float = index / float(POINTS)
		var second: float = sample(shapes[1], phase * ratio, frames[1])
		var first: float = sample(shapes[0], phase * first_ratio + second * fm / TAU, frames[0])
		var value: float = first * levels[0] + second * levels[1]
		value += sample(sub_wave, phase * sub_ratio) * sub
		value += sin(TAU * phase * tine_ratio) * tine + rng.randf_range(-1.0, 1.0) * noise
		made.append(value)
		loudest = maxf(loudest, absf(value))
	var line: PackedVector2Array = PackedVector2Array()
	for index: int in made.size():
		var x: float = rect.position.x + index / float(made.size() - 1) * rect.size.x
		line.append(
			Vector2(x, rect.get_center().y - made[index] / maxf(loudest, 1.0) * rect.size.y * 0.42)
		)
	_line(on, line, color, true)


## A wavetable's frames one behind the other, going up and to the right
## (`frames`: each a frame's points, the first frame first), the one at the
## knob's position in front, bright, and where the voices read it now
## (`live`, or below 0) marked along the foot.
static func table(
	on: CanvasItem,
	rect: Rect2,
	frames: Array,
	front: PackedFloat32Array,
	position: float,
	live: float,
	color: Color
) -> void:
	on.draw_rect(rect, FIELD)
	var depth: Vector2 = Vector2(rect.size.x * 0.26, -rect.size.y * 0.42)
	var face: Rect2 = Rect2(
		rect.position + Vector2(6.0, rect.size.y * 0.5),
		Vector2(rect.size.x * 0.68, rect.size.y * 0.36)
	)
	# The rails the frames stand along, front to back.
	for corner: Vector2 in [
		face.position + Vector2(0.0, face.size.y / 2.0), face.end - Vector2(0.0, face.size.y / 2.0)
	]:
		on.draw_line(corner, corner + depth, GRID, 1.0)
	var count: int = frames.size()
	for index: int in range(count - 1, -1, -1):
		var share: float = index / float(maxi(count - 1, 1))
		var offset: Vector2 = depth * share
		var near: float = 1.0 - clampf(absf(share - position) * 2.0, 0.0, 1.0)
		var shown: Color = Color(color, 0.1 + 0.25 * near)
		_frame(on, Rect2(face.position + offset, face.size), frames[index], shown, 1.0)
	_frame(on, Rect2(face.position + depth * position, face.size), front, color, 2.5)
	# The knob's position, and where the voices read now, along the foot.
	var foot: float = rect.end.y - 6.0
	on.draw_line(Vector2(rect.position.x + 6.0, foot), Vector2(rect.end.x - 6.0, foot), GRID, 2.0)
	var at: float = lerpf(rect.position.x + 6.0, rect.end.x - 6.0, position)
	on.draw_circle(Vector2(at, foot), 4.0, color)
	if live >= 0.0:
		var heard: float = lerpf(rect.position.x + 6.0, rect.end.x - 6.0, live)
		on.draw_line(Vector2(heard, foot - 8.0), Vector2(heard, foot + 4.0), Color.WHITE, 2.0)


## The filter's curve, from a sound's knobs (`values`, by engine name), as
## the engine works it out for its voices (`music.filter_curve`): how loud
## each frequency comes through at the cutoff (or, on the vowel filter, the
## vowel's formants), a fainter curve where the envelope takes it (by
## `filter_env` octaves) and a line between; on the vowel filter the
## formants' peaks marked.
static func curve(
	on: CanvasItem, rect: Rect2, music: SongPlayer, values: Dictionary, color: Color
) -> void:
	_field(on, rect)
	for hertz: float in [100.0, 1000.0, 10000.0]:
		var x: float = rect.position.x + share_of(hertz) * rect.size.x
		on.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), GRID, 1.0)
	var zero: float = _db_y(rect, 0.0)
	on.draw_line(Vector2(rect.position.x, zero), Vector2(rect.end.x, zero), GRID, 1.0)
	var type: float = values.get("filter_type", 0.0)
	var slope: float = values.get("filter_slope", 0.0)
	var cutoff: float = values.get("cutoff", HIGHEST_CUTOFF)
	var resonance: float = values.get("resonance", 0.0)
	var reach: float = values.get("filter_env", 0.0)
	var vowel: bool = int(type) == SynthSections.VOWEL_FILTER
	var shown: Callable = func(at: float) -> PackedFloat32Array:
		return music.filter_curve(type, slope, at, resonance, hertz_points())
	var swept: float = clampf(cutoff * pow(2.0, reach), LOWEST_CUTOFF, HIGHEST_CUTOFF)
	if absf(reach) > 0.05:
		_curve_line(on, rect, shown.call(swept), Color(color, 0.3), false)
		if not vowel:
			var from: Vector2 = Vector2(
				rect.position.x + share_of(cutoff) * rect.size.x, rect.position.y + 30.0
			)
			var to: Vector2 = Vector2(
				rect.position.x + share_of(swept) * rect.size.x, rect.position.y + 30.0
			)
			on.draw_line(from, to, Color(color, 0.55), 2.0)
			on.draw_circle(to, 3.5, Color(color, 0.55))
	var now: PackedFloat32Array = shown.call(cutoff)
	_curve_line(on, rect, now, color, true)
	if vowel:
		_peaks(on, rect, now, color)
		return
	var mark: float = rect.position.x + share_of(cutoff) * rect.size.x
	on.draw_line(Vector2(mark, rect.position.y), Vector2(mark, rect.end.y), Color(color, 0.35), 1.0)


## The drive's shape: what comes out (up) for what goes in (across, -1 to
## 1), from the engine's own curve (`points`, evenly across), over the
## straight line it bends.
static func drive(on: CanvasItem, rect: Rect2, points: PackedFloat32Array, color: Color) -> void:
	_field(on, rect)
	var inner: Rect2 = rect.grow(-6.0)
	var middle: float = inner.position.x + inner.size.x / 2.0
	on.draw_line(Vector2(middle, inner.position.y), Vector2(middle, inner.end.y), GRID, 1.0)
	on.draw_line(
		inner.position + Vector2(0.0, inner.size.y),
		inner.position + Vector2(inner.size.x, 0.0),
		GRID,
		1.0
	)
	if points.size() < 2:
		return
	var loudest: float = 1.0
	for value: float in points:
		loudest = maxf(loudest, absf(value))
	var line: PackedVector2Array = PackedVector2Array()
	for index: int in points.size():
		var along: float = index / float(points.size() - 1)
		var up: float = 0.5 + 0.5 * points[index] / loudest
		line.append(
			Vector2(inner.position.x + along * inner.size.x, inner.end.y - up * inner.size.y)
		)
	_line(on, line, color, true)


## An envelope: the attack straight up, the decay falling to the sustain,
## a stretch held there, the release. Each stage is as wide as its knob is
## turned (its time on the knob's own scale), so a long one is wide; the
## stretch held takes what is left of the picture. The falls are drawn as a
## synthesizer draws them, curving down to where they end. Since iteration
## 16's package B a delay (flat along the foot before the attack) and a
## hold (flat along the top after it), by their knobs' travel (`delay`,
## `hold`: 0 draws none).
static func envelope(
	on: CanvasItem,
	rect: Rect2,
	travels: Array[float],
	sustain: float,
	color: Color,
	delay: float = 0.0,
	hold: float = 0.0
) -> void:
	_field(on, rect)
	var inner: Rect2 = rect.grow(-6.0)
	var span: float = inner.size.x
	var waits: float = span * 0.22 * clampf(delay, 0.0, 1.0)
	var tops: float = span * 0.22 * clampf(hold, 0.0, 1.0)
	var attack: float = span * (0.02 + 0.28 * clampf(travels[0], 0.0, 1.0))
	var decay: float = span * (0.04 + 0.3 * clampf(travels[1], 0.0, 1.0))
	var release: float = span * (0.04 + 0.3 * clampf(travels[2], 0.0, 1.0))
	if waits + tops > 0.0:
		# Room for the waits: the other stages give way to them.
		var rest: float = maxf(span - waits - tops, span * 0.4) / span
		attack *= rest
		decay *= rest
		release *= rest
	var held: float = maxf(span - waits - attack - tops - decay - release, span * 0.06)
	var x: float = inner.position.x
	var foot: float = inner.end.y
	var top: float = inner.position.y
	var points: PackedVector2Array = PackedVector2Array([Vector2(x, foot)])
	if waits > 0.0:
		x += waits
		points.append(Vector2(x, foot))
	points.append(Vector2(x + attack, top))
	x += attack
	if tops > 0.0:
		x += tops
		points.append(Vector2(x, top))
	var steps: int = 24
	for index: int in range(1, steps + 1):
		var level: float = sustain + (1.0 - sustain) * (1.0 - _fall(index / float(steps)))
		points.append(Vector2(x + index / float(steps) * decay, lerpf(foot, top, level)))
	x += decay
	points.append(Vector2(x + held, lerpf(foot, top, sustain)))
	x += held
	for index: int in range(1, steps + 1):
		var u: float = index / float(steps)
		points.append(Vector2(x + u * release, lerpf(foot, top, sustain * (1.0 - _fall(u)))))
	_fill_under(on, points, foot, Color(color, 0.16))
	_line(on, points, color, true)
	on.draw_circle(Vector2(x - held, lerpf(foot, top, sustain)), 3.5, color)


## An LFO's wave, two cycles across from where it starts (`start`, 0 to 1
## of a cycle); with a delay and a fade (`comes_in`, in cycles: iteration
## 16, package B) as many more as they take, the wave growing as it comes
## in, and the reach drawn over it.
static func lfo(
	on: CanvasItem,
	rect: Rect2,
	shape: int,
	color: Color,
	start: float = 0.0,
	comes_in: Vector2 = Vector2.ZERO
) -> void:
	_field(on, rect)
	var cycles: float = lfo_span(comes_in)
	var line: PackedVector2Array = PackedVector2Array()
	var reach: PackedVector2Array = PackedVector2Array()
	var height: float = rect.size.y * 0.38
	var points: int = CURVE_POINTS if cycles > 2.0 else POINTS
	for index: int in points + 1:
		var along: float = index / float(points)
		var gone: float = along * cycles
		var held: float = reach_at(gone, comes_in)
		var x: float = rect.position.x + along * rect.size.x
		line.append(
			Vector2(x, rect.get_center().y - lfo_value(shape, start + gone) * height * held)
		)
		reach.append(Vector2(x, rect.get_center().y - held * height))
	if comes_in != Vector2.ZERO:
		on.draw_polyline(reach, Color(color, 0.45), 1.5, true)
	_line(on, line, color, true)


## How many cycles an LFO's picture spans: two, or as many as its delay and
## fade take and one more.
static func lfo_span(comes_in: Vector2) -> float:
	return clampf(comes_in.x + comes_in.y + 1.0, 2.0, 24.0)


## How far an LFO reaches `gone` cycles after its note started, with a delay
## and a fade of `comes_in` cycles: as the engine's (`motion.rs`).
static func reach_at(gone: float, comes_in: Vector2) -> float:
	if gone < comes_in.x:
		return 0.0
	if comes_in.y <= 0.0:
		return 1.0
	return minf((gone - comes_in.x) / comes_in.y, 1.0)


## An LFO's value at a phase (cycles), -1 to 1, as the engine's LFOs are
## (`motion.rs`: the sine and the triangle start at 0 rising, the saw
## falls): the random one a held step a cycle, the smooth one gliding
## between them, the same every time it is drawn.
static func lfo_value(shape: int, phase: float) -> float:
	var p: float = phase - floorf(phase)
	match shape:
		SINE:
			return sin(TAU * p)
		TRIANGLE:
			var q: float = p + 0.25 - floorf(p + 0.25)
			return 1.0 - 4.0 * absf(q - 0.5)
		SAW:
			return 1.0 - 2.0 * p
		SQUARE:
			return 1.0 if p < 0.5 else -1.0
	var cycle: int = floori(phase)
	var held: float = _random_of(cycle)
	if shape != SMOOTH:
		return held
	var from: float = _random_of(cycle - 1)
	return from + (held - from) * p * p * (3.0 - 2.0 * p)


## A dot on an LFO's wave where it is (`phase`, cycles, its start in it),
## for what moves: on the first cycle drawn, as far as it reaches now
## (`reach`, 0 to 1).
static func lfo_dot(
	on: CanvasItem,
	rect: Rect2,
	shape: int,
	phase: float,
	color: Color,
	start: float = 0.0,
	comes_in: Vector2 = Vector2.ZERO,
	reach: float = 1.0
) -> void:
	var gone: float = fposmod(phase - start, 1.0)
	var along: float = gone / lfo_span(comes_in)
	var height: float = rect.size.y * 0.38
	var at: Vector2 = Vector2(
		rect.position.x + along * rect.size.x,
		rect.get_center().y - lfo_value(shape, start + gone) * height * clampf(reach, 0.0, 1.0)
	)
	on.draw_circle(at, 5.0, Color.WHITE)
	on.draw_circle(at, 3.0, color)


static func _random_of(cycle: int) -> float:
	return absf(fmod(sin(float(cycle) * 12.9898 + 4.1) * 43758.5453, 1.0)) * 2.0 - 1.0


## A level, 0 to 1, as a bar from the foot.
static func meter(on: CanvasItem, rect: Rect2, level: float, color: Color) -> void:
	_field(on, rect)
	var lit: float = rect.size.y * clampf(level, 0.0, 1.0)
	on.draw_rect(Rect2(rect.position.x + 4.0, rect.end.y - lit, rect.size.x - 8.0, lit), color)


## A sound's likeness on its card: its first oscillator's wave (or its
## wavetable's frame, `frame`) beside its amp envelope's shape.
static func likeness(
	on: CanvasItem, rect: Rect2, sound: Patch, color: Color, frame: PackedFloat32Array
) -> void:
	var half: float = rect.size.x / 2.0 - 2.0
	var params: Dictionary = sound.params
	var left: Rect2 = Rect2(rect.position, Vector2(half, rect.size.y))
	wave(on, left, int(params.get("osc1_shape", SAW)), 1.0, color, 1.0, frame)
	var right: Rect2 = Rect2(rect.position + Vector2(half + 4.0, 0.0), Vector2(half, rect.size.y))
	envelope(on, right, amp_travels(params), params.get("sustain", 0.8), color)


## How far the amp envelope's attack, decay and release knobs are turned,
## from a sound's values (their times, 1 ms to 10 s on the engine's scale).
static func amp_travels(params: Dictionary) -> Array[float]:
	return [
		_time_travel(params.get("attack", 0.003)),
		_time_travel(params.get("decay", 0.5)),
		_time_travel(params.get("release", 0.2)),
	]


# --- inside ---


## How far a fall has gone at `u` of its stage, 0 to 1: quickly at first,
## arriving at the end.
static func _fall(u: float) -> float:
	return (1.0 - exp(-3.5 * u)) / (1.0 - exp(-3.5))


static func _time_travel(seconds: float) -> float:
	return log(clampf(seconds, 0.001, 10.0) / 0.001) / log(10000.0)


static func _field(on: CanvasItem, rect: Rect2) -> void:
	on.draw_rect(rect, FIELD)
	on.draw_line(
		Vector2(rect.position.x, rect.get_center().y),
		Vector2(rect.end.x, rect.get_center().y),
		GRID,
		1.0
	)


static func _line(on: CanvasItem, points: PackedVector2Array, color: Color, lit: bool) -> void:
	if points.size() < 2:
		return
	on.draw_polyline(points, Color(color, 0.25), 6.0, true)
	on.draw_polyline(points, color if lit else Color(color, 0.35), 2.0, true)


static func _frame(
	on: CanvasItem, rect: Rect2, points: PackedFloat32Array, color: Color, width: float
) -> void:
	if points.size() < 2:
		return
	var line: PackedVector2Array = PackedVector2Array()
	for index: int in points.size():
		var x: float = rect.position.x + index / float(points.size() - 1) * rect.size.x
		line.append(Vector2(x, rect.get_center().y - points[index] * rect.size.y * 0.45))
	on.draw_polyline(line, color, width, true)


static func _db_y(rect: Rect2, db: float) -> float:
	var share: float = (clampf(db, FOOT_DB, TOP_DB) - FOOT_DB) / (TOP_DB - FOOT_DB)
	return rect.end.y - share * rect.size.y


static func _curve_line(
	on: CanvasItem, rect: Rect2, db: PackedFloat32Array, color: Color, lit: bool
) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for index: int in db.size():
		var share: float = index / float(maxi(db.size() - 1, 1))
		line.append(Vector2(rect.position.x + share * rect.size.x, _db_y(rect, db[index])))
	if lit:
		_fill_under(on, line, rect.end.y, Color(color, 0.14))
	_line(on, line, color, lit)


## A tick and a dot over each peak of a curve (the vowel's formants): a
## point louder than both its neighbours, and not far under the loudest.
static func _peaks(on: CanvasItem, rect: Rect2, db: PackedFloat32Array, color: Color) -> void:
	var loudest: float = -INF
	for value: float in db:
		loudest = maxf(loudest, value)
	for index: int in range(1, db.size() - 1):
		if db[index] > db[index - 1] and db[index] >= db[index + 1] and db[index] > loudest - 30.0:
			var x: float = rect.position.x + index / float(db.size() - 1) * rect.size.x
			var y: float = _db_y(rect, db[index])
			on.draw_line(Vector2(x, y - 4.0), Vector2(x, y - 14.0), Color(color, 0.8), 2.0)
			on.draw_circle(Vector2(x, y), 3.5, Color.WHITE)


## The area under a line down to `foot`, in one go: two triangles a stretch
## of it, given as they are (never cut into triangles by the engine, which
## refuses a polygon with a flat stretch along its foot).
static func _fill_under(
	on: CanvasItem, points: PackedVector2Array, foot: float, color: Color
) -> void:
	if points.size() < 2:
		return
	var corners: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for index: int in points.size():
		corners.append(points[index])
		corners.append(Vector2(points[index].x, foot))
		if index > 0:
			var at: int = index * 2
			indices.append_array([at - 2, at, at - 1, at, at + 1, at - 1])
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(corners.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), indices, corners, colors)
