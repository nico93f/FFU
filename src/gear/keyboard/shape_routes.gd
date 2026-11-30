class_name ShapeRoutes
extends Object
## The modulation matrix on a synthesizer's SHAPE page (iteration 16,
## package B): its box, MODULATION, laid out and drawn; and the way its
## routes are shown over the rest of the page.
##
## The box: along its top a jack for each source (LFO 1, LFO 2, ENV 2, the
## filter's envelope, the velocity, the key, a random number for each note),
## in the source's colour; under them the four routes, each a row: its
## number, where it is from, where it goes, how much (a bar from the middle,
## and what that is in the target's units), and OFF. A jack dragged onto a
## knob (or the picture standing for a target with none: OSC 1's for the
## pitch, LFO 1's for its depth) makes a route there, in the first free row
## (`SynthShape`); a click on a route's FROM or TO steps it, its AMOUNT is
## dragged like a knob (up or right), OFF takes it away.
##
## Over the page, as Serum and Vital show modulation and as the Tank's
## design patches it: each route a noodle from its jack to its target,
## hanging and swaying with what it carries, and a ring round the target's
## knob in the source's colour as far as the route reaches, with a dot
## where the newest voice has it now (drawn by `ShapeOverlay` every frame;
## the rings' arcs with the knob, `ShapeScreen`). LFO 1's own TO FILTER and
## the filter's ENVELOPE are rings on the cutoff too.

const SECTION: String = "mod"
const JACK_ID: String = "jack"
const UNROUTE_ID: String = "unroute"
const SLOTS: int = 4
## Inside the box's list: the jacks' row, and each route's row and cells.
const JACK_HEIGHT: float = 26.0
const ROW_FROM: float = 34.0
const ROW_HEIGHT: float = 34.0
const ROW_GAP: float = 4.0
## A route's row, left to right: its number, FROM, TO, AMOUNT, OFF.
const NUMBER_WIDTH: float = 18.0
const FROM_WIDTH: float = 84.0
const TO_WIDTH: float = 112.0
const AMOUNT_WIDTH: float = 118.0
const OFF_WIDTH: float = 36.0
const CELL_GAP: float = 4.0
## A ring round a knob: how far out of it, and each more route's further.
const RING_FROM: float = 5.0
const RING_STEP: float = 4.0
## The knob's travel a ring goes round: as an encoder's (`Gear.encoder`),
## from the bottom left round the top to the bottom right.
const ARC_FROM: float = 0.75 * PI
const ARC_SPAN: float = 1.5 * PI


## The list: where the jacks and the routes are, inside the box.
static func area() -> Rect2:
	return ShapeLayout.picture(SECTION)


## A source's jack (1 to 7: `SynthSections.SOURCE_WORDS` without OFF).
static func jack(source: int) -> Rect2:
	var list: Rect2 = area()
	var count: int = SynthSections.SOURCE_WORDS.size() - 1
	var width: float = (list.size.x - (count - 1) * CELL_GAP) / count
	return Rect2(
		Vector2(list.position.x + (source - 1) * (width + CELL_GAP), list.position.y),
		Vector2(width, JACK_HEIGHT)
	)


## A route's row (0 to 3).
static func row(slot: int) -> Rect2:
	var list: Rect2 = area()
	return Rect2(
		Vector2(list.position.x, list.position.y + ROW_FROM + slot * (ROW_HEIGHT + ROW_GAP)),
		Vector2(list.size.x, ROW_HEIGHT)
	)


## A route's knob's cell in its row (`mod1_source`, `mod2_amount`...), or a
## rectangle of no size.
static func cell(param: String) -> Rect2:
	var slot: int = slot_of(param)
	if slot < 0:
		return Rect2()
	var line: Rect2 = row(slot)
	var x: float = line.position.x + NUMBER_WIDTH
	var widths: Array[float] = [FROM_WIDTH, TO_WIDTH, AMOUNT_WIDTH]
	var what: int = ["source", "target", "amount"].find(param.get_slice("_", 1))
	for index: int in what:
		x += widths[index] + CELL_GAP
	return Rect2(Vector2(x, line.position.y), Vector2(widths[what], line.size.y))


## A route's OFF button.
static func unroute(slot: int) -> Rect2:
	var line: Rect2 = row(slot)
	return Rect2(Vector2(line.end.x - OFF_WIDTH, line.position.y), Vector2(OFF_WIDTH, line.size.y))


## The slot a route's knob is of (`mod3_target` is 2), or -1.
static func slot_of(param: String) -> int:
	if not param.begins_with("mod") or param.length() < 5:
		return -1
	var slot: int = param.substr(3, 1).to_int() - 1
	return slot if slot >= 0 and slot < SLOTS else -1


## The jacks and the OFF buttons, by id (the routes' cells are knobs:
## `ShapeLayout.cell`).
static func spots() -> Dictionary[String, Rect2]:
	var found: Dictionary[String, Rect2] = {}
	for source: int in range(1, SynthSections.SOURCE_WORDS.size()):
		found["%s:%d" % [JACK_ID, source]] = jack(source)
	for slot: int in SLOTS:
		found["%s:%d" % [UNROUTE_ID, slot]] = unroute(slot)
	return found


## Each route that does something: [slot, source, target, amount], from a
## sound's knobs (`values`, by engine name).
static func active(values: Dictionary) -> Array[Array]:
	var found: Array[Array] = []
	for slot: int in SLOTS:
		var source: int = int(values.get(SynthSections.route_param(slot, "source"), 0.0))
		var amount: float = values.get(SynthSections.route_param(slot, "amount"), 0.0)
		if source > 0 and amount != 0.0:
			var target: int = int(values.get(SynthSections.route_param(slot, "target"), 0.0))
			found.append([slot, source, target, amount])
	return found


## Where a route to a target is drawn to: its knob's middle, or the middle
## of its picture.
static func anchor(target: int) -> Vector2:
	if target < 0 or target >= SynthSections.TARGET_SPOTS.size():
		return Vector2.INF
	var spot: String = SynthSections.TARGET_SPOTS[target]
	var name: String = spot.get_slice(":", 1)
	if spot.begins_with(ShapeLayout.PARAM_ID + ":"):
		return ShapeLayout.knob_at(name)
	var shown: Rect2 = ShapeLayout.picture(name)
	return shown.get_center() if shown.has_area() else Vector2.INF


## How far a target moves its knob's travel at a reach of 1 of its units:
## the cutoff by an octave of its 30 Hz to 18 kHz, a pitch by a semitone of
## an oscillator's -24 to +48, the unisons' detune by a cent of its 0 to 100
## (iteration 16, package C), the rest by their own.
static func travel_per_unit(target: int) -> float:
	match target:
		2:
			return 1.0 / (log(18000.0 / 30.0) / log(2.0))
		1, 0, 8:
			return 1.0 / 72.0
		10:
			return 1.0 / 100.0
	return 1.0


# --- drawing ---


## The box's list: the jacks, the four routes (`values`: the sound's knobs;
## `lit`: which spots are pointed at or held, by id).
static func draw(
	on: CanvasItem, values: Dictionary, music: SongPlayer, lit: Dictionary, tint: Color
) -> void:
	var list: Rect2 = area()
	if not list.has_area():
		return
	for source: int in range(1, SynthSections.SOURCE_WORDS.size()):
		var rect: Rect2 = jack(source)
		var color: Color = SynthSections.SOURCE_TINTS[source]
		var glow: float = 0.0
		var id: String = "%s:%d" % [JACK_ID, source]
		if lit.get(id, 0) >= 2:
			glow = 1.0
		elif lit.get(id, 0) == 1:
			glow = 0.35
		Gear.fill(on, rect, Color(color, 0.16 + 0.5 * glow), 5)
		Gear.outline(on, rect, Color(color, 0.7), 5, 1)
		on.draw_circle(Vector2(rect.position.x + 8.0, rect.get_center().y), 3.5, color)
		var words: Rect2 = rect.grow_individual(-12.0, 0.0, -2.0, 0.0)
		Gear.text(on, words, SynthSections.SOURCE_WORDS[source], 11, Gear.TEXT)
	for slot: int in SLOTS:
		_draw_route(on, slot, values, music, lit, tint)


static func _draw_route(
	on: CanvasItem, slot: int, values: Dictionary, music: SongPlayer, lit: Dictionary, tint: Color
) -> void:
	var line: Rect2 = row(slot)
	var source: int = int(values.get(SynthSections.route_param(slot, "source"), 0.0))
	var target: int = int(values.get(SynthSections.route_param(slot, "target"), 0.0))
	var amount: float = values.get(SynthSections.route_param(slot, "amount"), 0.0)
	var color: Color = SynthSections.SOURCE_TINTS[clampi(
		source, 0, SynthSections.SOURCE_TINTS.size() - 1
	)]
	var used: bool = source > 0
	Gear.fill(on, line, Color(color, 0.08 if used else 0.03), 5)
	var number: Rect2 = Rect2(line.position, Vector2(NUMBER_WIDTH, line.size.y))
	Gear.text(on, number, "%d" % (slot + 1), 13, Color(tint, 0.7))
	# FROM and TO: what each is, in a cell like a button.
	for what: String in ["source", "target"]:
		var param: String = SynthSections.route_param(slot, what)
		var rect: Rect2 = cell(param)
		var hot: int = lit.get("%s:%s" % [ShapeLayout.PARAM_ID, param], 0)
		Gear.fill(
			on, rect, Color(color if what == "source" else tint, 0.12 + 0.12 * mini(hot, 2)), 4
		)
		Gear.outline(
			on, rect, Color(color if what == "source" else tint, 0.35 + 0.2 * mini(hot, 2)), 4, 1
		)
		var words: String = (
			SynthSections.SOURCE_WORDS[clampi(source, 0, SynthSections.SOURCE_WORDS.size() - 1)]
			if what == "source"
			else SynthSections.TARGET_WORDS[clampi(
				target, 0, SynthSections.TARGET_WORDS.size() - 1
			)]
		)
		var ink: Color = color if what == "source" and used else Gear.TEXT
		Gear.text(on, rect.grow(-3.0), words, 12, ink if used else Color(Gear.TEXT, 0.45))
	# AMOUNT: a bar from the middle, and what it does in the target's units.
	var param_amount: String = SynthSections.route_param(slot, "amount")
	var bar: Rect2 = cell(param_amount)
	var hot_amount: int = lit.get("%s:%s" % [ShapeLayout.PARAM_ID, param_amount], 0)
	on.draw_rect(bar, Color(0.0, 0.0, 0.0, 0.35))
	var middle: float = bar.get_center().x
	var reach: float = clampf(amount, -1.0, 1.0) * bar.size.x * 0.5
	var filled: Rect2 = Rect2(
		Vector2(minf(middle, middle + reach), bar.end.y - 8.0), Vector2(absf(reach), 6.0)
	)
	on.draw_rect(filled, Color(color, 0.9 if used else 0.3))
	on.draw_line(
		Vector2(middle, bar.end.y - 10.0), Vector2(middle, bar.end.y), Color(Gear.TEXT, 0.4), 1.0
	)
	if hot_amount > 0:
		Gear.outline(on, bar, Color(color, 0.6), 3, 1)
	var said: String = SynthSections.amount_words(music, target, amount) if used else "-"
	var text: Rect2 = Rect2(bar.position + Vector2(2.0, 1.0), Vector2(bar.size.x - 4.0, 18.0))
	Gear.text(on, text, said, 12, Gear.TEXT if used and amount != 0.0 else Color(Gear.TEXT, 0.5))
	# OFF.
	var off: Rect2 = unroute(slot)
	var hot_off: int = lit.get("%s:%d" % [UNROUTE_ID, slot], 0)
	Gear.button(on, off, "OFF", Gear.WARN, 0.3 * mini(hot_off, 2) if used else 0.0, 11)


## The rings of the routes to a knob (`param`), round it at `center`: an arc
## each, in its source's colour, from where the knob is as far as the route
## reaches (both ways for a source that goes both ways), the route last
## drawn outermost. `position` is the knob's travel, 0 to 1; `spans` the
## engine's (`describe()["mod_spans"]`).
static func draw_rings(
	on: CanvasItem,
	param: String,
	center: Vector2,
	position: float,
	values: Dictionary,
	spans: PackedFloat32Array
) -> void:
	var rings: Array[Array] = rings_of(param, values, spans)
	for index: int in rings.size():
		var ring: Array = rings[index]
		var color: Color = ring[0]
		var span: Vector2 = reach_of(position, ring[1], ring[2])
		var out: float = ShapeLayout.KNOB_RADIUS + RING_FROM + index * RING_STEP
		on.draw_arc(center, out, ARC_FROM, ARC_FROM + ARC_SPAN, 48, Color(color, 0.12), 2.0, true)
		if span.y - span.x > 0.001:
			var from_angle: float = ARC_FROM + span.x * ARC_SPAN
			on.draw_arc(center, out, from_angle, ARC_FROM + span.y * ARC_SPAN, 32, color, 3.0, true)


## Where a ring goes along a knob's travel, from (x) and to (y), 0 to 1:
## both ways round the knob's place for a source that goes both ways,
## otherwise from it the way the route goes.
static func reach_of(position: float, travel: float, both: bool) -> Vector2:
	var low: float = position - absf(travel) if both else position + minf(travel, 0.0)
	var high: float = position + absf(travel) if both else position + maxf(travel, 0.0)
	return Vector2(clampf(low, 0.0, 1.0), clampf(high, 0.0, 1.0))


## Every ring of a knob: [colour, travel (of the knob, signed), both ways],
## the matrix's routes to its target and, on the cutoff, the filter's
## envelope and LFO 1's TO FILTER.
static func rings_of(param: String, values: Dictionary, spans: PackedFloat32Array) -> Array[Array]:
	var found: Array[Array] = []
	var target: int = SynthSections.TARGET_SPOTS.find("%s:%s" % [ShapeLayout.PARAM_ID, param])
	if target < 0:
		return found
	if param == "cutoff":
		var per_octave: float = travel_per_unit(2)
		var envelope: float = values.get("filter_env", 0.0)
		if envelope != 0.0:
			found.append([SynthSections.SOURCE_TINTS[4], envelope * per_octave, false])
		var lfo: float = values.get("lfo_filter", 0.0)
		if lfo != 0.0:
			found.append([SynthSections.SOURCE_TINTS[1], lfo * per_octave, true])
	for route: Array in active(values):
		if route[2] != target or target >= spans.size():
			continue
		var travel: float = route[3] * spans[target] * travel_per_unit(target)
		var source: int = route[1]
		found.append(
			[SynthSections.SOURCE_TINTS[source], travel, SynthSections.SOURCE_BOTH_WAYS[source]]
		)
	return found


## A noodle from a jack to a target's anchor: a cable hanging between them,
## sagging as far as they are apart and swaying by `sway` (what it carries
## now, -1 to 1).
static func noodle(
	on: CanvasItem, from: Vector2, to: Vector2, color: Color, sway: float, width: float
) -> void:
	if from == Vector2.INF or to == Vector2.INF:
		return
	var sag: float = 30.0 + 0.18 * from.distance_to(to) + 10.0 * sway
	var points: PackedVector2Array = PackedVector2Array()
	var one: Vector2 = from + Vector2(0.0, sag)
	var two: Vector2 = to + Vector2(0.0, sag)
	for index: int in 33:
		var t: float = index / 32.0
		var u: float = 1.0 - t
		points.append(
			from * u * u * u + one * 3.0 * u * u * t + two * 3.0 * u * t * t + to * t * t * t
		)
	on.draw_polyline(points, Color(Color.BLACK, 0.35), width + 3.0, true)
	on.draw_polyline(points, color, width, true)
	on.draw_circle(to, width + 1.5, color)
	on.draw_circle(from, width + 1.0, color)
