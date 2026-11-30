class_name ShapeOverlay
extends Control
## What moves by itself on a synthesizer's SHAPE page (iteration 15, package
## D), drawn over `ShapeScreen` every frame: where each LFO is on its wave
## (as the engine reports its newest voice's since iteration 16's package B:
## its phase, and how far its delay and fade let it reach), where the voices
## read the wavetable as the engine reports it, the second envelope, and the
## track's level in EFFECTS, OUT. And the matrix's routes (package B): a
## noodle from each route's jack to what it moves, swaying with what it
## carries, a dot on each ring where the newest voice has its knob now, and
## the noodle of a jack being dragged, following the pointer. A few shapes:
## cheap, so that the page under it is drawn again only when a knob moves.

## The section whose picture is the track's level.
const METER_SECTION: String = "fx"
## The LFO sections, and the knobs' names each begins with.
const LFO_PREFIXES: Dictionary[String, String] = {
	"lfo": "lfo_", "lfo2": "lfo2_", "wave_lfo": "wave_lfo_"
}

var spent_usec: int = 0
var draws: int = 0

var _keyboard: SynthKeyboard


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	var music: SongPlayer = _keyboard.music
	var track: int = _keyboard.track
	var moving: Dictionary[String, float] = music.motion(track)
	var shape: SynthShape = _keyboard.big.shape
	# The wavetable's LFO moves nothing while no oscillator reads the table.
	var reads: bool = (
		ShapeScreen.TABLE
		in [int(music.get_param("osc1_shape", track)), int(music.get_param("osc2_shape", track))]
	)
	var lfo_shown: String = shape.shown("lfos")
	var rect: Rect2 = ShapeLayout.picture(lfo_shown)
	if rect.has_area() and (lfo_shown != "wave_lfo" or reads):
		_lfo_dot(music, track, lfo_shown, rect, moving)
	if shape.shown("envelopes") == "env2" and moving.has("env2"):
		_level_line(ShapeLayout.picture("env2"), moving["env2"], SynthSections.tint_of("env2"))
	var table: Rect2 = ShapeLayout.picture("wave")
	var live: float = music.wave_position(track)
	if table.has_area() and live >= 0.0:
		var foot: float = table.end.y - 6.0
		var x: float = lerpf(table.position.x + 6.0, table.end.x - 6.0, live)
		draw_line(Vector2(x, foot - 14.0), Vector2(x, foot + 4.0), Color.WHITE, 3.0)
		Gear.text(
			self,
			Rect2(Vector2(x - 40.0, foot - 32.0), Vector2(80.0, 16.0)),
			"HEARD",
			11,
			Color.WHITE
		)
	var meter: Rect2 = ShapeLayout.picture(METER_SECTION)
	if meter.has_area():
		var level: float = music.track_level(track)
		var lit: float = (meter.size.y - 8.0) * clampf(level, 0.0, 1.0)
		var bar: Rect2 = Rect2(
			meter.position.x + 6.0, meter.end.y - 4.0 - lit, meter.size.x - 12.0, lit
		)
		draw_rect(bar, SynthSections.tint_of(METER_SECTION).lerp(Gear.GO, 0.5))
	_draw_routes(moving)
	spent_usec += Time.get_ticks_usec() - started
	draws += 1


## Each route's noodle from its jack to its target, swaying with what moves
## it; a dot on its ring where the newest voice has the knob now; the
## noodle of a jack being dragged.
func _draw_routes(moving: Dictionary[String, float]) -> void:
	var face: ShapeScreen = _keyboard.big_face.shape
	if face == null:
		return
	var values: Dictionary = face.values()
	var names: PackedStringArray = _keyboard.music.describe().get("motion", PackedStringArray())
	var routes: Array[Array] = ShapeRoutes.active(values)
	var hovered: GearPart = _keyboard.hovered
	for route: Array in routes:
		var source: int = route[1]
		var target: int = route[2]
		var color: Color = SynthSections.SOURCE_TINTS[source]
		var from: Vector2 = ShapeRoutes.jack(source).get_center()
		var to: Vector2 = ShapeRoutes.anchor(target)
		var moved: float = moving.get(names[5 + target] if 5 + target < names.size() else "", 0.0)
		var lit: bool = (
			hovered != null
			and (
				(
					hovered.id.begins_with("%s:" % ShapeRoutes.JACK_ID)
					and hovered.id.get_slice(":", 1).to_int() == source
				)
				or ShapeRoutes.slot_of(hovered.id.get_slice(":", 1)) == route[0]
			)
		)
		ShapeRoutes.noodle(
			self,
			from,
			to,
			Color(color, 0.85 if lit else 0.5),
			clampf(moved, -1.0, 1.0),
			3.0 if lit else 2.0
		)
	_ring_dots(values, moving, names)
	var dragged: Array = _keyboard.big.shape.jack_drag()
	if not dragged.is_empty():
		var color: Color = SynthSections.SOURCE_TINTS[dragged[0]]
		ShapeRoutes.noodle(
			self, ShapeRoutes.jack(dragged[0]).get_center(), dragged[1], color, 0.0, 3.0
		)


## On each knob the matrix moves, a dot where the newest voice has it now:
## its place and what the routes add, along the knob's travel.
func _ring_dots(
	values: Dictionary, moving: Dictionary[String, float], names: PackedStringArray
) -> void:
	if moving.is_empty():
		return
	var seen: Dictionary[int, bool] = {}
	for route: Array in ShapeRoutes.active(values):
		var target: int = route[2]
		if seen.has(target) or 5 + target >= names.size():
			continue
		seen[target] = true
		var spot: String = SynthSections.TARGET_SPOTS[target]
		if not spot.begins_with(ShapeLayout.PARAM_ID + ":"):
			continue
		var param: String = spot.get_slice(":", 1)
		var dial: ParamDial = _keyboard.big.shape.dial(param)
		if dial == null:
			continue
		var travel: float = (
			dial.position() + moving[names[5 + target]] * ShapeRoutes.travel_per_unit(target)
		)
		var angle: float = ShapeRoutes.ARC_FROM + clampf(travel, 0.0, 1.0) * ShapeRoutes.ARC_SPAN
		var center: Vector2 = ShapeLayout.knob_at(param)
		var out: float = ShapeLayout.KNOB_RADIUS + ShapeRoutes.RING_FROM
		var at: Vector2 = center + Vector2.from_angle(angle) * out
		draw_circle(at, 4.5, Color.WHITE)
		draw_circle(at, 3.0, SynthSections.SOURCE_TINTS[route[1]])


## The dot on the LFO shown, where the engine has it.
func _lfo_dot(
	music: SongPlayer, track: int, id: String, rect: Rect2, moving: Dictionary[String, float]
) -> void:
	var prefix: String = LFO_PREFIXES[id]
	var shape: int = int(music.get_param(prefix + "shape", track))
	var tint: Color = SynthSections.tint_of(id)
	if id == "wave_lfo":
		var phase: float = _phase(
			music,
			music.get_param(prefix + "rate", track),
			int(music.get_param(prefix + "sync", track))
		)
		SynthPictures.lfo_dot(self, rect, shape, phase, tint)
		return
	var number: String = "1" if id == "lfo" else "2"
	var start: float = music.get_param(prefix + "phase", track) / 360.0
	var seconds: float = SynthPictures.cycle_seconds(
		music.get_param(prefix + "rate", track),
		int(music.get_param(prefix + "sync", track)),
		music.song.tempo
	)
	var comes_in: Vector2 = (
		Vector2(music.get_param(prefix + "delay", track), music.get_param(prefix + "fade", track))
		/ maxf(seconds, 0.001)
	)
	var phase_now: float = moving.get("lfo%s_phase" % number, start)
	var reach: float = moving.get("lfo%s_reach" % number, 1.0)
	SynthPictures.lfo_dot(self, rect, shape, phase_now, tint, start, comes_in, reach)


## A level, 0 to 1, as a line across a picture and a dot at its end.
func _level_line(rect: Rect2, level: float, color: Color) -> void:
	if not rect.has_area():
		return
	var inner: Rect2 = rect.grow(-6.0)
	var y: float = lerpf(inner.end.y, inner.position.y, clampf(level, 0.0, 1.0))
	draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), Color(color, 0.5), 1.0)
	draw_circle(Vector2(inner.end.x - 4.0, y), 4.0, Color.WHITE)
	draw_circle(Vector2(inner.end.x - 4.0, y), 2.5, color)


## Where an LFO is in its cycles: by the song's beats when synced (and the
## loop plays), by the clock on the wall otherwise (the wavetable's LFO,
## which the engine does not report).
static func _phase(music: SongPlayer, rate: float, sync: int) -> float:
	var beats: float = SynthPictures.synced_beats(sync)
	if beats > 0.0:
		var heard: float = floorf(music.step / float(Song.STEPS_PER_BEAT)) + music.beat_phase
		if not music.playing:
			heard = Time.get_ticks_msec() / 1000.0 * music.song.tempo / 60.0
		return heard / beats
	return Time.get_ticks_msec() / 1000.0 * rate
