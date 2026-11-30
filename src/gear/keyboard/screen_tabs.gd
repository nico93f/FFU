class_name ScreenTabs
extends Control
## The row along the top of a synthesizer's big screen, over every page
## (iteration 15, package D): its name in its track's colour, the tabs of
## the three pages (the one up lit, each with its key), the sound it plays
## now (its family, how rare it is, and SHAPED once a knob of it has been
## turned), and BACK TO KEYS. Over the page under it, when there is one:
## the name of a sound being saved as it is typed, and on the SOUNDS and
## SHAPE pages the red button's question (the piano roll asks its own).
##
## Drawn again only when something it shows changes.

const BACK: Color = Color(0.03, 0.035, 0.055)
const BIG: int = 24
const MEDIUM: int = 19
const SMALL: int = 14

var _keyboard: SynthKeyboard
var _drawn_for: int = 0


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var now: int = _state()
	if now != _drawn_for:
		_drawn_for = now
		queue_redraw()


func _state() -> int:
	var big: BigScreen = _keyboard.big
	var hovered: GearPart = _keyboard.hovered
	return hash(
		[
			big.page,
			_keyboard.music.revision,
			_keyboard.music.song.tracks[_keyboard.track].patch,
			hovered.id if hovered != null else "",
			_keyboard.held_parts(),
			big.saver.naming,
			big.saver.shown(),
			_keyboard.is_wiping(),
		]
	)


func _draw() -> void:
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	draw_rect(BigLayout.TABS, BACK)
	draw_line(
		Vector2(0.0, BigLayout.TOP - 1.0),
		Vector2(BigLayout.WIDTH, BigLayout.TOP - 1.0),
		Color(mine.color, 0.5),
		2.0
	)
	Gear.fill(self, BigLayout.CHIP, mine.color, 6)
	Gear.text(self, BigLayout.CHIP.grow(-5.0), _keyboard.called(), BIG, Gear.DARK_TEXT)
	for page: int in BigLayout.TAB_IDS:
		_tab(page, mine.color)
	_draw_sound(mine)
	_button(BigLayout.BACK, BigLayout.BACK_ID, "BACK TO KEYS", "ESC", mine.color)
	var big: BigScreen = _keyboard.big
	if big.saver.naming:
		_draw_naming(mine)
	elif _keyboard.is_wiping() and big.page != BigLayout.Page.NOTES:
		var warning: Rect2 = Rect2(400.0, BigLayout.TOP + 300.0, 800.0, 200.0)
		_keyboard.wipe.draw_warning(self, warning, _keyboard.wipe_question(), BIG + 2, MEDIUM)


func _tab(page: int, tint: Color) -> void:
	var rect: Rect2 = BigLayout.tab(page)
	var up: bool = _keyboard.big.page == page
	var part: GearPart = _keyboard.part(BigLayout.TAB_IDS[page])
	var glow: float = 1.0 if up else 0.0
	if part != null and part.held:
		glow = 1.0
	elif part != null and part.hovered and not up:
		glow = 0.3
	Gear.fill(self, rect, Gear.BUTTON.lerp(tint, glow * 0.85), 6)
	Gear.outline(self, rect, Color(tint, 0.35 + 0.5 * glow), 6, 2 if up else 1)
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	var name: Rect2 = Rect2(
		rect.position + Vector2(6.0, 2.0), Vector2(rect.size.x - 40.0, rect.size.y - 4.0)
	)
	Gear.text(self, name, BigLayout.TAB_NAMES[page], MEDIUM, ink, HORIZONTAL_ALIGNMENT_LEFT)
	var key: Rect2 = Rect2(Vector2(rect.end.x - 32.0, rect.position.y + 10.0), Vector2(24.0, 24.0))
	Gear.outline(self, key, Color(ink, 0.6), 4, 1)
	Gear.text(self, key, BigLayout.TAB_KEYS[page], SMALL, Color(ink, 0.8))


## The sound it plays now: its name, its family and rarity, SHAPED.
func _draw_sound(mine: Track) -> void:
	var line: Rect2 = BigLayout.SOUND
	var sounds: SoundBrowser = _keyboard.big.sounds
	var sound: Patch = sounds.current()
	Gear.text(
		self,
		Rect2(line.position, Vector2(70.0, line.size.y)),
		"SOUND",
		SMALL,
		Gear.INK,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var name: String = mine.patch if not mine.patch.is_empty() else "no name"
	var font: Font = ThemeDB.fallback_font
	var width: float = minf(font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG).x, 380.0)
	var named: Rect2 = Rect2(line.position + Vector2(70.0, 0.0), Vector2(width + 4.0, line.size.y))
	Gear.text(self, named, name, BIG, mine.color.lerp(Color.WHITE, 0.2), HORIZONTAL_ALIGNMENT_LEFT)
	var x: float = named.end.x + 14.0
	var tags: Array[Array] = []
	if sound != null:
		var family: String = SoundFamilies.family_id(sound)
		tags.append([SoundFamilies.TITLES.get(family, "OTHERS"), SoundFamilies.color_of(family)])
		if sound.is_new():
			tags.append([SoundFamilies.NEW_WORD, SoundFamilies.NEW_COLOR])
		if sound.rarity in [SoundFamilies.RARE, SoundFamilies.UNCOMMON]:
			tags.append([sound.rarity.to_upper(), SoundFamilies.rarity_color(sound.rarity)])
	if sounds.shaped():
		tags.append(["SHAPED", Gear.WARN])
	for tag: Array in tags:
		var words: String = tag[0]
		var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 16.0
		if x + wide > line.end.x:
			break
		var chip: Rect2 = Rect2(x, line.position.y + 9.0, wide, 26.0)
		Gear.outline(self, chip, tag[1], 5, 1)
		Gear.text(self, chip, words, SMALL, tag[1])
		x += wide + 8.0


func _button(rect: Rect2, id: String, label: String, keys: String, tint: Color) -> void:
	var part: GearPart = _keyboard.part(id)
	var glow: float = 0.0
	if part != null and part.held:
		glow = 1.0
	elif part != null and part.hovered:
		glow = 0.3
	Gear.fill(self, rect, Gear.BUTTON.lerp(tint, glow * 0.85), 6)
	Gear.outline(self, rect, Color(tint, 0.4 + 0.4 * glow), 6, 1)
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	Gear.text(
		self,
		Rect2(rect.position + Vector2(8.0, 0.0), Vector2(rect.size.x - 60.0, rect.size.y)),
		label,
		MEDIUM - 2,
		ink,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	Gear.text(
		self,
		Rect2(Vector2(rect.end.x - 52.0, rect.position.y), Vector2(46.0, rect.size.y)),
		keys,
		SMALL - 2,
		Color(ink, 0.7),
		HORIZONTAL_ALIGNMENT_RIGHT
	)


## The name of the sound being saved, as it is typed, in a box over the
## page.
func _draw_naming(mine: Track) -> void:
	var box: Rect2 = Rect2(360.0, BigLayout.TOP + 250.0, 880.0, 250.0)
	Gear.fill(self, box.grow(8.0), Color(0.0, 0.0, 0.0, 0.75), 14)
	Gear.fill(self, box, Color(0.06, 0.065, 0.09), 12)
	Gear.outline(self, box, mine.color, 12, 2)
	var saver: SoundSaver = _keyboard.big.saver
	Gear.text(
		self,
		Rect2(box.position + Vector2(0.0, 18.0), Vector2(box.size.x, 30.0)),
		"SAVE AS MINE: ITS NAME",
		MEDIUM,
		Gear.INK
	)
	var field: Rect2 = Rect2(box.position + Vector2(40.0, 70.0), Vector2(box.size.x - 80.0, 70.0))
	Gear.fill(self, field, Color(0.0, 0.0, 0.0, 0.5), 8)
	var typed: bool = not saver.typed.is_empty()
	var shown: String = saver.shown() + ("_" if typed else "")
	Gear.text(self, field.grow(-10.0), shown, 40, Gear.TEXT if typed else Color(Gear.TEXT, 0.45))
	var under: String = "TYPE A NAME, OR ENTER FOR THIS ONE" if not typed else "ENTER KEEPS IT"
	Gear.text(
		self,
		Rect2(box.position + Vector2(0.0, 156.0), Vector2(box.size.x, 26.0)),
		under,
		SMALL + 2,
		Gear.ACCENT
	)
	Gear.text(
		self,
		Rect2(box.position + Vector2(0.0, 196.0), Vector2(box.size.x, 26.0)),
		"BACKSPACE  RUB OUT      ENTER  KEEP IT      ESC  LET IT BE",
		SMALL,
		Gear.INK
	)
