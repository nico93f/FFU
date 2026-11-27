class_name LaptopScreen
extends Control
## What the laptop's screen shows: what is held, big, in its colour; the
## song's tempo as it is heard (half of it while slowed down, nothing while
## the tape is stopped) and the beat; and a tile for every effect, in the
## order of the keys, lit while held, with a bar for how far it has taken
## over the sound.
##
## Drawn at `LaptopBody.SCREEN_PIXELS` and shown on the lid by a
## `GearScreen`. Seen from over the laptop at the party, so everything on it
## is big.

const WIDTH: float = 760.0
const HEADER: Rect2 = Rect2(0.0, 0.0, WIDTH, 46.0)
const MIDDLE: Rect2 = Rect2(10.0, 50.0, WIDTH - 20.0, 132.0)
const TILES: Rect2 = Rect2(6.0, 190.0, WIDTH - 12.0, 92.0)
const BACK: Color = Color(0.02, 0.02, 0.04)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.12)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
const NAMES: int = 62
const TITLE: int = 26
const LABEL: int = 17
const NUMBER: int = 22

var _laptop: Laptop


func _init(laptop: Laptop) -> void:
	_laptop = laptop


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var held: Array[StringName] = _laptop.held()
	_draw_levels(held)
	_draw_header()
	_draw_names(held)
	for index: int in Deck.IDS.size():
		_draw_tile(index)


## The song's tracks as bars behind the names, in the colour of what is
## held: the party, as the laptop hears it.
func _draw_levels(held: Array[StringName]) -> void:
	var tint: Color = Color(0.5, 0.6, 1.0)
	if not held.is_empty():
		tint = Deck.color_of(held[held.size() - 1])
	# A bar a part, each the louder of its two instruments on the stage.
	var tracks: Array[int] = Music.song.set_tracks(0)
	var width: float = MIDDLE.size.x / tracks.size()
	for index: int in tracks.size():
		var level: float = Music.level(Music.song.tracks[tracks[index]].id)
		var tall: float = MIDDLE.size.y * level
		var rect: Rect2 = Rect2(
			MIDDLE.position.x + index * width + 3.0, MIDDLE.end.y - tall, width - 6.0, tall
		)
		draw_rect(rect, Color(tint, 0.16 + 0.1 * level))


func _draw_header() -> void:
	draw_rect(HEADER, Color(1.0, 1.0, 1.0, 0.04))
	Gear.text(
		self,
		Rect2(14.0, 0.0, 240.0, HEADER.size.y),
		"FX DECK",
		TITLE,
		Gear.TEXT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var speed: float = 1.0 - Music.deck(&"stop")
	speed *= pow(0.5, Music.deck(&"slow"))
	var tempo: String = "STOPPED" if speed < 0.05 else "%d BPM" % roundi(Music.song.tempo * speed)
	var color: Color = Gear.TEXT if speed > 0.98 else Deck.color_of(&"slow")
	Gear.text(self, Rect2(250.0, 0.0, 260.0, HEADER.size.y), tempo, TITLE, color)
	# The beat, as four lights.
	var beat: int = int(Music.bar_phase * 4.0) % 4 if Music.playing else -1
	for index: int in 4:
		var spot: Rect2 = Rect2(WIDTH - 150.0 + index * 34.0, 13.0, 22.0, 20.0)
		var lit: bool = index == beat
		Gear.fill(self, spot, Gear.GO if lit else Color(1.0, 1.0, 1.0, 0.1), 4)
	draw_line(Vector2(0.0, HEADER.end.y), Vector2(WIDTH, HEADER.end.y), LINE, 2.0)


## What is held, as big as it fits: or what to do.
func _draw_names(held: Array[StringName]) -> void:
	if held.is_empty():
		Gear.text(self, MIDDLE.grow(-6.0), "HOLD A KEY", 44, DIM)
		return
	var gap: float = 16.0
	var widths: Array[float] = []
	var font: Font = ThemeDB.fallback_font
	var total: float = -gap
	var fitted: int = NAMES
	while fitted > 18:
		widths.clear()
		total = -gap
		for effect: StringName in held:
			var width: float = font.get_string_size(Deck.label_of(effect), 0, -1, fitted).x
			widths.append(width)
			total += width + gap
		if total <= MIDDLE.size.x - 12.0:
			break
		fitted -= 2
	var x: float = MIDDLE.get_center().x - total / 2.0
	var pulse: float = 0.8 + 0.2 * (1.0 - Music.beat_phase)
	for index: int in held.size():
		var effect: StringName = held[index]
		var rect: Rect2 = Rect2(x, MIDDLE.position.y, widths[index], MIDDLE.size.y)
		var color: Color = Deck.color_of(effect).lerp(Color.WHITE, 0.15) * pulse
		color.a = 1.0
		Gear.text(self, rect, Deck.label_of(effect), fitted, color, HORIZONTAL_ALIGNMENT_LEFT)
		x += widths[index] + gap


## One effect: its key, its name, and a bar for how far it has taken over.
func _draw_tile(index: int) -> void:
	var effect: StringName = Deck.IDS[index]
	var width: float = TILES.size.x / Deck.IDS.size()
	var rect: Rect2 = Rect2(
		TILES.position.x + index * width + 2.0, TILES.position.y, width - 4.0, TILES.size.y
	)
	var held: bool = _laptop.deck != null and _laptop.deck.is_held(effect)
	var tint: Color = Deck.COLORS[index]
	var amount: float = clampf(Deck.amount(effect), 0.0, 1.0)
	Gear.fill(self, rect, tint.darkened(0.2) if held else Color(tint, 0.12), 5)
	Gear.outline(self, rect, Color(tint, 0.7 if held else 0.3), 5, 2)
	var ink: Color = Gear.DARK_TEXT if held else Gear.TEXT
	Gear.text(
		self,
		Rect2(rect.position.x, rect.position.y + 4.0, rect.size.x, 28.0),
		Deck.key_of(effect),
		NUMBER,
		ink
	)
	Gear.text(
		self,
		Rect2(rect.position.x + 2.0, rect.position.y + 36.0, rect.size.x - 4.0, 26.0),
		Deck.LABELS[index],
		LABEL,
		ink
	)
	var bar: Rect2 = Rect2(rect.position.x + 6.0, rect.end.y - 18.0, rect.size.x - 12.0, 10.0)
	draw_rect(bar, Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * amount, bar.size.y)), tint.lightened(0.3))
