class_name ShapeOverlay
extends Control
## What moves by itself on a synthesizer's SHAPE page (iteration 15, package
## D), drawn over `ShapeScreen` every frame: where each LFO is on its wave
## (on the song's beat when it is synced to it, by the clock when it runs
## free: a likeness, not the voices' own), where the voices read the
## wavetable as the engine reports it, and the track's level in EFFECTS,
## OUT. A few shapes: cheap, so that the page under it is drawn again only
## when a knob moves.

## The section whose picture is the track's level.
const METER_SECTION: String = "fx"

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
	# The wavetable's LFO moves nothing while no oscillator reads the table.
	var reads: bool = (
		ShapeScreen.TABLE
		in [int(music.get_param("osc1_shape", track)), int(music.get_param("osc2_shape", track))]
	)
	for id: String in ["lfo", "wave_lfo"]:
		var rect: Rect2 = ShapeLayout.picture(id)
		if not rect.has_area() or (id == "wave_lfo" and not reads):
			continue
		var prefix: String = "lfo_" if id == "lfo" else "wave_lfo_"
		var shape: int = int(music.get_param(prefix + "shape", track))
		var phase: float = _phase(
			music,
			music.get_param(prefix + "rate", track),
			int(music.get_param(prefix + "sync", track))
		)
		SynthPictures.lfo_dot(self, rect, shape, phase, SynthSections.tint_of(id))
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
	spent_usec += Time.get_ticks_usec() - started
	draws += 1


## Where an LFO is in its cycles: by the song's beats when synced (and the
## loop plays), by the clock on the wall otherwise.
static func _phase(music: SongPlayer, rate: float, sync: int) -> float:
	var beats: float = SynthPictures.synced_beats(sync)
	if beats > 0.0:
		var heard: float = floorf(music.step / float(Song.STEPS_PER_BEAT)) + music.beat_phase
		if not music.playing:
			heard = Time.get_ticks_msec() / 1000.0 * music.song.tempo / 60.0
		return heard / beats
	return Time.get_ticks_msec() / 1000.0 * rate
