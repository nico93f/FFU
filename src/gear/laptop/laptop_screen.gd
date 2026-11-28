class_name LaptopScreen
extends Control
## What the party laptop's screen shows: a DAW for the stage, dark and
## simple, Ableton's way. Along the top the tabs (MIX, FX), the tempo as it is
## heard and the beat, and the effects held, big, in their colours. Under it
## the tab: a strip for every track of both sides (MIX) or a pad for every
## effect (FX). On the right, always, the side heard and SWITCH. Where
## everything is, and what pressing it does, is `DawPage`; this only draws.
##
## Drawn at `LaptopBody.SCREEN_PIXELS` (as wide as `DawPage.WIDTH`) and shown
## on the lid by a `GearScreen`.

const BACK: Color = Color(0.035, 0.035, 0.045)
const BAR: Color = Color(0.085, 0.085, 0.1)
const PANEL: Color = Color(0.12, 0.12, 0.14)
const STRIP: Color = Color(0.16, 0.16, 0.185)
const SLOT: Color = Color(0.05, 0.05, 0.06)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.1)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.5)
## The side heard, the side next, a strip chosen, M and S lit, a meter.
const HEARD: Color = Color(1.0, 0.76, 0.22)
const NEXT: Color = Color(0.35, 0.65, 1.0)
const CHOSEN: Color = Color(1.0, 0.55, 0.12)
const MUTED: Color = Color(1.0, 0.5, 0.15)
const SOLOED: Color = Color(0.35, 0.65, 1.0)
const METER: Color = Color(0.3, 1.0, 0.45)
const METER_HOT: Color = Color(1.0, 0.85, 0.2)
## A side that is not heard is drawn this much fainter.
const QUIET: float = 0.5

var _laptop: Laptop
var _page: DawPage
## A kind's colour, from the song's layout, worked out once.
var _kind_colors: Dictionary[String, Color] = {}


func _init(laptop: Laptop) -> void:
	_laptop = laptop
	_page = laptop.page


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	_draw_header()
	if _page.tab == DawPage.MIX:
		for side: int in 2:
			_draw_side(side)
		for index: int in _page.tracks.size():
			_draw_strip(index)
	else:
		for index: int in Deck.IDS.size():
			_draw_pad(index)
		var spare: Rect2 = DawPage.pad_rect(Deck.IDS.size())
		Gear.text(self, spare.grow(-20.0), "HOLD AS MANY AS YOU LIKE", 20, DIM)
	_draw_column()
	_draw_hovered()


# --- the top ---


func _draw_header() -> void:
	draw_rect(DawPage.HEADER, BAR)
	draw_line(Vector2(0.0, DawPage.HEADER.end.y), Vector2(size.x, DawPage.HEADER.end.y), LINE, 2.0)
	for index: int in DawPage.TABS.size():
		var rect: Rect2 = DawPage.tab_rect(index)
		var shown: bool = index == _page.tab
		Gear.fill(self, rect, STRIP if shown else PANEL, 4)
		if shown:
			draw_rect(Rect2(rect.position.x, rect.end.y - 4.0, rect.size.x, 4.0), CHOSEN)
		var word: String = DawPage.TABS[index].to_upper()
		Gear.text(self, rect, word, 24, Gear.TEXT if shown else DIM)
	# The tempo as it is heard, and the beat as four lights.
	var speed: float = (1.0 - Music.deck(&"stop")) * pow(0.5, Music.deck(&"slow"))
	var tempo: String = "STOPPED" if speed < 0.05 else "%d BPM" % roundi(Music.song.tempo * speed)
	var ink: Color = Gear.TEXT if speed > 0.98 else Deck.color_of(&"slow")
	Gear.text(self, Rect2(320.0, 0.0, 150.0, 60.0), tempo, 22, ink, HORIZONTAL_ALIGNMENT_LEFT)
	var beat: int = int(Music.bar_phase * 4.0) % 4 if Music.playing else -1
	for index: int in 4:
		var light: Rect2 = Rect2(470.0 + index * 26.0, 21.0, 18.0, 18.0)
		Gear.fill(self, light, Gear.GO if index == beat else Color(1.0, 1.0, 1.0, 0.1), 3)
	_draw_held(Rect2(590.0, 4.0, 500.0, 52.0))
	var back: Rect2 = DawPage.back_rect()
	if _laptop.daw:
		Gear.fill(self, back, PANEL, 4)
		Gear.text(self, back, "THE PARTY  TAB", 17, DIM)
	else:
		Gear.text(self, back, "TAB  THE SCREEN", 17, DIM)


## The effects held, in their colours, side by side; or what to do.
func _draw_held(rect: Rect2) -> void:
	var held: Array[StringName] = _laptop.held()
	if held.is_empty():
		# Where the song is, instead.
		var left: int = maxi(Music.section_bars() - Music.section_bar, 1)
		var place: String = "%s   %d BARS LEFT" % [Music.section_name(), left]
		if left == 1:
			place = "%s   LAST BAR" % Music.section_name()
		Gear.text(self, rect, place, 22, DIM)
		return
	var wide: float = rect.size.x / held.size()
	var pulse: float = 0.8 + 0.2 * (1.0 - Music.beat_phase)
	for index: int in held.size():
		var effect: StringName = held[index]
		var color: Color = Deck.color_of(effect).lerp(Color.WHITE, 0.15) * pulse
		color.a = 1.0
		var at: Rect2 = Rect2(rect.position.x + index * wide, rect.position.y, wide, rect.size.y)
		Gear.text(self, at, Deck.label_of(effect), 34, color)


# --- MIX ---


func _draw_side(side: int) -> void:
	var rect: Rect2 = DawPage.side_rect(side)
	var heard: bool = _laptop.desk.side_heard() == side
	var coming: bool = not heard and _laptop.desk.switch_waiting()
	Gear.fill(self, rect, PANEL.lerp(HEARD, 0.06) if heard else PANEL, 6)
	var frame: Color = Color(HEARD, 0.9) if heard else Color(1.0, 1.0, 1.0, 0.08)
	if coming and _blink():
		frame = Color(NEXT, 0.9)
	Gear.outline(self, rect, frame, 6, 3 if heard or coming else 1)
	var title: Rect2 = Rect2(rect.position.x + 12.0, rect.position.y, 200.0, DawPage.SIDE_ROW)
	var name: String = StageDesk.SIDES[side]
	Gear.text(self, title, name, 20, Gear.TEXT if heard else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	var state: String = "HEARD" if heard else ("COMING IN" if coming else "NEXT")
	var tint: Color = HEARD if heard else NEXT
	var tag: Rect2 = Rect2(rect.end.x - 140.0, rect.position.y + 5.0, 128.0, DawPage.SIDE_ROW - 8.0)
	Gear.fill(self, tag, tint if heard else Color(tint, 0.25), 4)
	Gear.text(self, tag, state, 15, Gear.DARK_TEXT if heard else tint)


func _draw_strip(index: int) -> void:
	var track: Dictionary = _page.tracks[index]
	var desk: StageDesk = _laptop.desk
	var id: Variant = track["id"]
	var heard: bool = int(track["side"]) == desk.side_heard()
	var fade: float = 1.0 if heard else QUIET
	var strip: Rect2 = _page.strip_rect(index)
	var tint: Color = _kind_color(String(track.get("kind", "")))
	Gear.fill(self, strip, Color(STRIP, fade), 4)
	draw_rect(Rect2(strip.position, Vector2(strip.size.x, 6.0)), Color(tint, fade))
	if index == _page.chosen:
		Gear.outline(self, strip.grow(2.0), CHOSEN, 5, 2)

	# Its name, and what it holds.
	var name_rect: Rect2 = _page.control_rect(index, "name")
	var ink: Color = Color(Gear.TEXT, fade)
	var shown: String = str(track.get("name", "")).to_upper()
	Gear.text(
		self,
		Rect2(name_rect.position.x + 2.0, name_rect.position.y + 8.0, name_rect.size.x - 4.0, 22.0),
		shown,
		17,
		ink
	)
	var holds: String = _cartridge_name(track)
	var lines: PackedStringArray = _two_lines(holds if not holds.is_empty() else "EMPTY")
	for line: int in lines.size():
		var at: Rect2 = Rect2(
			name_rect.position.x + 2.0,
			name_rect.position.y + 32.0 + line * 16.0,
			name_rect.size.x - 4.0,
			16.0
		)
		Gear.text(
			self,
			at,
			lines[line],
			13,
			(
				Color(tint.lerp(Color.WHITE, 0.4), 0.9 * fade)
				if not holds.is_empty()
				else Color(DIM, 0.35 * fade)
			)
		)

	_draw_fader(index, id, fade)
	var muted: bool = desk.muted(id)
	var soloed: bool = desk.soloed(id)
	Gear.button(self, _page.control_rect(index, "mute"), "M", MUTED, 1.0 if muted else 0.0, 18)
	Gear.button(self, _page.control_rect(index, "solo"), "S", SOLOED, 1.0 if soloed else 0.0, 18)
	var amount: float = desk.filter(id)
	var word: String = "FILTER"
	if amount < -0.01:
		word = "LOW %d" % roundi(-amount * 100.0)
	elif amount > 0.01:
		word = "HIGH %d" % roundi(amount * 100.0)
	_draw_knob(_page.control_rect(index, "filter"), word, amount, true, tint, fade)
	for send: StringName in [StageDesk.ECHO, StageDesk.SPACE]:
		var level: float = desk.send(id, send)
		var label: String = String(send).to_upper()
		if level > 0.01:
			label = "%s %d" % [label, roundi(level * 100.0)]
		_draw_knob(_page.control_rect(index, String(send)), label, level, false, tint, fade)


## The fader's slot, its cap at the level, and the meter beside it.
func _draw_fader(index: int, id: Variant, fade: float) -> void:
	var rect: Rect2 = _page.control_rect(index, "fader")
	var desk: StageDesk = _laptop.desk
	var level: float = desk.level(id)
	var inner: Rect2 = rect.grow_individual(0.0, -12.0, 0.0, -12.0)
	var slot_x: float = rect.position.x + rect.size.x * 0.36
	draw_rect(Rect2(slot_x - 3.0, inner.position.y, 6.0, inner.size.y), Color(SLOT, fade))
	for mark: int in 5:
		var y: float = inner.end.y - inner.size.y * mark / 4.0
		draw_line(Vector2(slot_x - 14.0, y), Vector2(slot_x - 8.0, y), Color(DIM, 0.5 * fade), 1.0)
	var cap_y: float = inner.end.y - inner.size.y * level
	var cap: Rect2 = Rect2(slot_x - 16.0, cap_y - 9.0, 32.0, 18.0)
	Gear.fill(self, cap, Color(0.75, 0.75, 0.8, fade), 3)
	draw_line(
		Vector2(cap.position.x + 3.0, cap_y),
		Vector2(cap.end.x - 3.0, cap_y),
		Color(0.1, 0.1, 0.1, fade),
		2.0
	)
	# The meter.
	var meter: Rect2 = Rect2(
		rect.position.x + rect.size.x * 0.66, inner.position.y, 10.0, inner.size.y
	)
	draw_rect(meter, Color(SLOT, fade))
	var loud: float = clampf(desk.meter(id), 0.0, 1.0)
	var tall: float = meter.size.y * loud
	var color: Color = METER.lerp(METER_HOT, clampf((loud - 0.7) / 0.3, 0.0, 1.0))
	draw_rect(Rect2(meter.position.x, meter.end.y - tall, meter.size.x, tall), Color(color, fade))
	var number: Rect2 = Rect2(rect.position.x, rect.end.y - 12.0, rect.size.x, 12.0)
	Gear.text(self, number, "%d" % roundi(level * 100.0), 11, Color(DIM, fade))


## A knob as a bar: from the middle (a filter) or from the left (a send).
func _draw_knob(
	rect: Rect2, label: String, amount: float, centred: bool, tint: Color, fade: float
) -> void:
	Gear.text(
		self,
		Rect2(rect.position.x, rect.position.y, rect.size.x, 22.0),
		label,
		12,
		Color(DIM, fade)
	)
	var bar: Rect2 = Rect2(rect.position.x + 4.0, rect.position.y + 24.0, rect.size.x - 8.0, 18.0)
	draw_rect(bar, Color(SLOT, fade))
	var lit: Color = Color(tint.lerp(Color.WHITE, 0.3), fade)
	if centred:
		var middle: float = bar.get_center().x
		var reach: float = bar.size.x / 2.0 * amount
		draw_rect(Rect2(minf(middle, middle + reach), bar.position.y, absf(reach), bar.size.y), lit)
		draw_line(
			Vector2(middle, bar.position.y - 2.0),
			Vector2(middle, bar.end.y + 2.0),
			Color(DIM, fade),
			1.0
		)
	else:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * amount, bar.size.y)), lit)


# --- FX ---


func _draw_pad(index: int) -> void:
	var effect: StringName = Deck.IDS[index]
	var rect: Rect2 = DawPage.pad_rect(index)
	var held: bool = _laptop.deck != null and _laptop.deck.is_held(effect)
	var tint: Color = Deck.COLORS[index]
	var amount: float = clampf(Deck.amount(effect), 0.0, 1.0)
	Gear.fill(self, rect, tint.darkened(0.15) if held else Color(tint, 0.13), 8)
	Gear.outline(self, rect, Color(tint, 0.8 if held else 0.35), 8, 3)
	var ink: Color = Gear.DARK_TEXT if held else Gear.TEXT
	Gear.text(
		self,
		Rect2(rect.position + Vector2(16.0, 10.0), Vector2(60.0, 40.0)),
		Deck.key_of(effect),
		30,
		ink,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	Gear.text(self, rect.grow(-16.0), Deck.LABELS[index], 44, ink)
	var bar: Rect2 = Rect2(rect.position.x + 16.0, rect.end.y - 30.0, rect.size.x - 32.0, 14.0)
	draw_rect(bar, Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * amount, bar.size.y)), tint.lightened(0.3))


# --- the SWITCH column ---


func _draw_column() -> void:
	var desk: StageDesk = _laptop.desk
	var heard: int = desk.side_heard()
	var waiting: bool = desk.switch_waiting()
	var other: String = StageDesk.SIDES[1 - heard]
	var pulse: float = 1.0 - Music.beat_phase if Music.playing else 0.0
	Gear.fill(self, DawPage.COLUMN, PANEL, 6)

	var box: Rect2 = DawPage.column_rect("heard")
	Gear.fill(self, box, HEARD.darkened(0.55 - 0.15 * pulse), 6)
	Gear.outline(self, box, HEARD, 6, 3)
	Gear.text(
		self,
		Rect2(box.position.x, box.position.y + 6.0, box.size.x, 22.0),
		"HEARD",
		16,
		Color(HEARD, 0.9)
	)
	Gear.text(
		self,
		Rect2(box.position.x, box.position.y + 28.0, box.size.x, 84.0),
		StageDesk.SIDES[heard],
		60,
		Gear.TEXT
	)

	var next: Rect2 = DawPage.column_rect("next")
	if waiting:
		var blink: Color = Gear.TEXT if _blink() else NEXT
		Gear.text(self, next, "%s ON THE NEXT BAR" % other, 18, blink)
	else:
		Gear.text(self, next, "NEXT  %s" % other, 20, NEXT)

	var button: Rect2 = DawPage.column_rect("switch")
	var lit: bool = waiting and _blink()
	Gear.fill(self, button, NEXT if lit else NEXT.darkened(0.6), 10)
	Gear.outline(self, button, NEXT.lightened(0.3), 10, 3)
	var ink: Color = Gear.DARK_TEXT if lit else Gear.TEXT
	Gear.text(
		self,
		Rect2(button.position.x, button.position.y + 22.0, button.size.x, 64.0),
		"SWITCH",
		50,
		ink
	)
	var says: String = "TO %s  SPACE" % other
	if waiting:
		says = "AGAIN: CALL IT OFF"
	Gear.text(
		self, Rect2(button.position.x, button.position.y + 96.0, button.size.x, 30.0), says, 17, ink
	)
	var into: String = (
		"ON THE NEXT BAR" if _page.into == &"" else "WITH %s" % Deck.label_of(_page.into)
	)
	Gear.text(
		self,
		Rect2(button.position.x, button.position.y + 124.0, button.size.x, 24.0),
		into,
		14,
		Color(ink, 0.7)
	)

	var now: Rect2 = DawPage.column_rect("now")
	Gear.fill(self, now, STRIP, 6)
	Gear.text(self, now, "AT ONCE  SHIFT SPACE", 16, DIM)

	Gear.text(self, DawPage.column_rect("into"), "INTO THE SWITCH", 15, DIM)
	for index: int in DawPage.INTO_EFFECTS.size():
		var effect: StringName = DawPage.INTO_EFFECTS[index]
		var chip: Rect2 = DawPage.chip_rect(index)
		var chosen: bool = effect == _page.into
		var tint: Color = Color(0.6, 0.6, 0.65) if effect == &"" else Deck.color_of(effect)
		var word: String = "NONE" if effect == &"" else Deck.label_of(effect)
		Gear.button(self, chip, word, tint, 1.0 if chosen else 0.12, 17)


## The spot under the pointer, outlined, so that it is clear what a click hits.
func _draw_hovered() -> void:
	var over: GearPart = _laptop.hovered
	if not over is ScreenSpot or not _page.spots.has(over.id) or over.id == "screen":
		return
	Gear.outline(self, _page.spots[over.id].grow(1.0), Color(1.0, 1.0, 1.0, 0.7), 5, 2)


# --- inside ---


func _blink() -> bool:
	return (Time.get_ticks_msec() / 250) % 2 == 0


## The cartridge a track holds, by its name, or "".
func _cartridge_name(track: Dictionary) -> String:
	if not track.get("has_cartridge", false):
		return ""
	var held: Variant = track.get("cartridge", "")
	if held is Object and is_instance_valid(held) and "name" in held:
		return str(held.get("name"))
	return str(held) if held != null else ""


## A name in at most two lines, broken between words near its middle.
static func _two_lines(words: String) -> PackedStringArray:
	if words.length() <= 11 or not words.contains(" "):
		return PackedStringArray([words])
	var best: int = -1
	for at: int in words.length():
		if (
			words[at] == " "
			and (best < 0 or absi(at - words.length() / 2) < absi(best - words.length() / 2))
		):
			best = at
	return PackedStringArray([words.substr(0, best), words.substr(best + 1)])


func _kind_color(kind: String) -> Color:
	if not _kind_colors.has(kind):
		var known: bool = StringName(kind) in Cartridge.KINDS
		_kind_colors[kind] = (
			CartridgeKinds.color_of(StringName(kind)) if known else Color(0.6, 0.6, 0.7)
		)
	return _kind_colors[kind]
