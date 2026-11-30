class_name SoundsScreen
extends Control
## What a synthesizer's SOUNDS page shows on its big screen (iteration 15,
## package D), where `SoundsLayout` says: the families as tiles in their
## colours (how many sounds each has, how many rare), the sounds of the one
## shown as cards (a likeness of each: its wave and its envelope; the rare
## ones gold, the uncommon blue; a sound new to the game marked NEW, and its
## family's tile with how many, since iteration 16's package F; the one the
## synthesizer plays, the one
## heard and the one the keys are on each marked), and at the right the
## sound it plays now beside the one being heard, each with its wave, its
## filter's curve and its envelope, and what can be done with them.
##
## In pieces (`ScreenPiece`), each drawn again only when what it shows
## changes: the line over the page, the families, each card, the pager, the
## panel at the right. Pointing at a card draws that card and the panel
## again, not the page. The background and the foot are drawn once.

const BACK: Color = Color(0.02, 0.024, 0.04)
const CARD: Color = Color(0.075, 0.08, 0.11)
const BIG: int = 26
const MEDIUM: int = 19
const SMALL: int = 15
const TINY: int = 12
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
## The NEW mark (iteration 16, package F): on a card, left of its picture at
## the height of the line under its name; on a family's tile, at its top
## right, with how many.
const NEW_CARD: Vector2 = Vector2(42.0, 17.0)
const NEW_TILE: Vector2 = Vector2(62.0, 19.0)

## Wavetable frames drawn on cards, by table and position.
static var _frames: Dictionary[String, PackedFloat32Array] = {}

var _keyboard: SynthKeyboard
var _pieces: Array[ScreenPiece] = []


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard
	_add(_says_state, _draw_says)
	_add(_families_state, _draw_families)
	for slot: int in SoundsLayout.CARDS_SHOWN:
		_add(_card_state.bind(slot), _draw_card.bind(slot))
	_add(_pager_state, _draw_pager)
	_add(_now_state, _draw_now)


## What drawing it has taken, all told, in millionths of a second, and how
## many pieces were drawn (for measuring: `dev/chords.gd`).
func spent() -> Vector2i:
	var found: Vector2i = Vector2i.ZERO
	for piece: ScreenPiece in _pieces:
		found += Vector2i(piece.spent_usec, piece.draws)
	return found


func _add(state: Callable, paint: Callable) -> void:
	var piece: ScreenPiece = ScreenPiece.new(state, paint)
	piece.size = Vector2(BigLayout.PIXELS)
	_pieces.append(piece)
	add_child(piece)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	_draw_footer()


func _browser() -> SoundBrowser:
	return _keyboard.big.sounds


func _ready_to_draw() -> bool:
	return _browser().catalog != null


# --- the line over the page ---


func _says_state() -> int:
	var browser: SoundBrowser = _browser()
	return hash(
		[
			_keyboard.big.said(),
			browser.says(_keyboard.hovered),
			browser.hearing_says(),
			SoundBrowser.hears,
			_keyboard.track
		]
	)


func _draw_says(on: CanvasItem) -> void:
	var browser: SoundBrowser = _browser()
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	var line: Rect2 = SoundsLayout.SAYS
	Gear.fill(on, line, Color(1.0, 1.0, 1.0, 0.05), 6)
	var said: String = _keyboard.big.said()
	if said.is_empty():
		said = browser.says(_keyboard.hovered)
	var words: Rect2 = Rect2(
		line.position + Vector2(12.0, 0.0), Vector2(line.size.x - 380.0, line.size.y)
	)
	Gear.text(on, words, said, MEDIUM, Gear.ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	var how: String = "HEAR AS THE POINTER PASSES: %s" % ("ON" if SoundBrowser.hears else "OFF")
	if browser.heard != null:
		how = "HEARING %s" % browser.hearing_says()
	var right: Rect2 = Rect2(
		Vector2(line.end.x - 372.0, line.position.y), Vector2(360.0, line.size.y)
	)
	Gear.text(on, right, how, SMALL, mine.color.lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)


# --- the families ---


func _families_state() -> int:
	var browser: SoundBrowser = _browser()
	var counts: Array[int] = []
	if browser.catalog != null:
		for family: SoundFamilies.Family in browser.catalog.families:
			counts.append(family.sounds.size())
			counts.append(family.fresh())
	return hash([counts, browser.family, _part_state(SoundsLayout.FAMILY_ID)])


func _draw_families(on: CanvasItem) -> void:
	if not _ready_to_draw():
		return
	var browser: SoundBrowser = _browser()
	var families: Array[SoundFamilies.Family] = browser.catalog.families
	for index: int in mini(families.size(), SoundsLayout.MOST_FAMILIES):
		var family: SoundFamilies.Family = families[index]
		var rect: Rect2 = SoundsLayout.family(index)
		var shown: bool = index == browser.family
		var part: GearPart = _keyboard.part("%s:%d" % [SoundsLayout.FAMILY_ID, index])
		var glow: float = 0.25 if part != null and (part.hovered or part.held) else 0.0
		var fill: Color = family.color if shown else CARD.lerp(family.color, 0.12 + glow)
		Gear.fill(on, rect, fill, 8)
		var ink: Color = Gear.DARK_TEXT if shown else family.color
		var fresh: int = family.fresh()
		var title: Rect2 = Rect2(
			rect.position + Vector2(14.0, 4.0),
			Vector2(rect.size.x - 20.0 - (NEW_TILE.x + 6.0 if fresh > 0 else 0.0), 28.0)
		)
		Gear.text(on, title, family.title, MEDIUM + 3, ink, HORIZONTAL_ALIGNMENT_LEFT)
		if fresh > 0:
			var corner: Vector2 = Vector2(rect.end.x - NEW_TILE.x - 8.0, rect.position.y + 9.0)
			_new_mark(on, Rect2(corner, NEW_TILE), "%d %s" % [fresh, SoundFamilies.NEW_WORD])
		var many: int = family.sounds.size()
		var count: String = "%d SOUND%s" % [many, "" if many == 1 else "S"]
		if family.id == SoundFamilies.MINE and many == 0:
			count = "NONE YET"
		var under: Rect2 = Rect2(rect.position + Vector2(14.0, 32.0), Vector2(120.0, 18.0))
		Gear.text(on, under, count, TINY, Color(ink, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
		var rare: int = family.rare()
		if rare > 0:
			var gold: Color = Gear.DARK_TEXT if shown else SoundFamilies.RARE_COLOR
			var gem: Vector2 = Vector2(rect.end.x - 70.0, rect.position.y + 41.0)
			_gem(on, gem, 5.0, gold)
			var said: Rect2 = Rect2(gem + Vector2(10.0, -9.0), Vector2(56.0, 18.0))
			Gear.text(on, said, "%d RARE" % rare, TINY, gold, HORIZONTAL_ALIGNMENT_LEFT)


# --- the cards ---


func _card_state(slot: int) -> int:
	var browser: SoundBrowser = _browser()
	if browser.catalog == null:
		return 0
	var sound: Patch = browser.sound_on(slot)
	if sound == null:
		# The first card of an empty family says so.
		return hash([slot, browser.sounds().is_empty(), browser.family])
	var all: Array[Patch] = browser.sounds()
	var part: GearPart = _keyboard.part("%s:%d" % [SoundsLayout.CARD_ID, slot])
	return hash(
		[
			sound.name,
			card_marks(slot),
			browser.family,
			browser.heard == sound,
			sound.name == _keyboard.music.song.tracks[_keyboard.track].patch,
			browser.cursor >= 0 and all.find(sound) == browser.cursor,
			part != null and (part.hovered or part.held),
			_keyboard.track,
		]
	)


func _draw_card(on: CanvasItem, slot: int) -> void:
	if not _ready_to_draw():
		return
	var browser: SoundBrowser = _browser()
	var sound: Patch = browser.sound_on(slot)
	if sound == null:
		if slot == 0 and browser.sounds().is_empty():
			var empty: Rect2 = Rect2(
				SoundsLayout.CARDS.position, Vector2(SoundsLayout.CARDS.size.x, 120.0)
			)
			Gear.fill(on, empty, CARD, 8)
			var words: String = "NO SOUNDS OF YOUR OWN YET: SHAPE ONE ON THE SHAPE PAGE AND SAVE IT AS MINE"
			Gear.text(on, empty.grow(-16.0), words, MEDIUM, DIM)
		return
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	var family: SoundFamilies.Family = browser.catalog.families[browser.family]
	var rect: Rect2 = SoundsLayout.card(slot)
	var part: GearPart = _keyboard.part("%s:%d" % [SoundsLayout.CARD_ID, slot])
	var heard: bool = browser.heard == sound
	var plays: bool = sound.name == mine.patch
	var keyed: bool = browser.cursor >= 0 and browser.sounds().find(sound) == browser.cursor
	var hover: bool = part != null and (part.hovered or part.held)
	var rarity: Color = SoundFamilies.rarity_color(sound.rarity)
	var back: Color = CARD.lerp(family.color, 0.32 if heard else (0.14 if hover else 0.0))
	Gear.fill(on, rect, back, 7)
	var strip: Rect2 = Rect2(rect.position + Vector2(0.0, 6.0), Vector2(5.0, rect.size.y - 12.0))
	on.draw_rect(strip, family.color)
	if rarity.a > 0.0:
		var width: int = 2 if sound.rarity == SoundFamilies.RARE else 1
		Gear.outline(on, rect, Color(rarity, 0.75), 7, width)
	if plays:
		Gear.outline(on, rect.grow(2.0), mine.color, 8, 3)
	elif keyed:
		Gear.outline(on, rect.grow(1.0), Color.WHITE, 8, 2)
	var name: Rect2 = Rect2(rect.position + Vector2(14.0, 4.0), Vector2(rect.size.x - 112.0, 30.0))
	Gear.text(on, name, sound.name, MEDIUM, Gear.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var under: Rect2 = Rect2(
		rect.position + Vector2(14.0, 34.0), Vector2(rect.size.x - 112.0, 18.0)
	)
	if SoundFamilies.NEW_WORD in card_marks(slot):
		under.size.x -= NEW_CARD.x + 12.0
		var mark: Vector2 = Vector2(under.end.x + 4.0, under.get_center().y - NEW_CARD.y / 2.0)
		_new_mark(on, Rect2(mark, NEW_CARD), SoundFamilies.NEW_WORD)
	if plays:
		var called: String = "ON %s" % _keyboard.called()
		Gear.text(on, under, called, TINY, mine.color, HORIZONTAL_ALIGNMENT_LEFT)
	elif heard:
		Gear.text(on, under, "HEARING", TINY, Gear.ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	elif rarity.a > 0.0:
		if sound.rarity == SoundFamilies.RARE:
			_gem(on, under.position + Vector2(5.0, 9.0), 5.0, rarity)
			under.position.x += 14.0
		Gear.text(on, under, sound.rarity.to_upper(), TINY, rarity, HORIZONTAL_ALIGNMENT_LEFT)
	var picture: Rect2 = Rect2(
		Vector2(rect.end.x - 96.0, rect.position.y + 8.0), Vector2(88.0, rect.size.y - 16.0)
	)
	SynthPictures.likeness(on, picture, sound, family.color, _frame_of(sound.params))


## What the card in that slot marks its sound with (`SoundFamilies.marks`:
## NEW, UNCOMMON, RARE), as it draws them; none for an empty slot.
func card_marks(slot: int) -> PackedStringArray:
	return (
		SoundFamilies.marks(_browser().sound_on(slot)) if _ready_to_draw() else PackedStringArray()
	)


## The NEW mark: a lit chip, its words dark.
func _new_mark(on: CanvasItem, rect: Rect2, words: String) -> void:
	Gear.fill(on, rect, SoundFamilies.NEW_COLOR, 5)
	Gear.text(on, rect, words, TINY, Gear.DARK_TEXT)


# --- the pager ---


func _pager_state() -> int:
	var browser: SoundBrowser = _browser()
	return hash(
		[
			browser.sounds().size() if browser.catalog != null else 0,
			browser.first,
			_part_state("more")
		]
	)


func _draw_pager(on: CanvasItem) -> void:
	if not _ready_to_draw():
		return
	var browser: SoundBrowser = _browser()
	var total: int = browser.sounds().size()
	if total <= SoundsLayout.CARDS_SHOWN:
		return
	for id: String in [SoundsLayout.EARLIER_ID, SoundsLayout.LATER_ID]:
		var rect: Rect2 = SoundsLayout.pager(id)
		var usable: bool = (
			browser.first > 0
			if id == SoundsLayout.EARLIER_ID
			else browser.first + SoundsLayout.CARDS_SHOWN < total
		)
		var part: GearPart = _keyboard.part(id)
		var glow: float = 0.3 if part != null and part.hovered and usable else 0.0
		Gear.fill(on, rect, Gear.BUTTON.lerp(Gear.ACCENT, glow), 6)
		var words: String = "EARLIER" if id == SoundsLayout.EARLIER_ID else "LATER"
		Gear.text(on, rect, words, MEDIUM, Gear.TEXT if usable else Color(Gear.TEXT, 0.3))
	var last: int = mini(browser.first + SoundsLayout.CARDS_SHOWN, total)
	var shown: String = "%d TO %d OF %d" % [browser.first + 1, last, total]
	Gear.text(on, SoundsLayout.PAGER, shown, SMALL, DIM)


# --- the panel at the right ---


func _now_state() -> int:
	var browser: SoundBrowser = _browser()
	var buttons: Array[String] = []
	for entry: Array in SoundsLayout.BUTTONS:
		buttons.append(entry[0])
	return hash(
		[
			_keyboard.music.revision,
			_keyboard.music.song.tracks[_keyboard.track].patch,
			browser.heard.name if browser.heard != null else "",
			browser.cursor,
			browser.catalog != null,
			_part_states(buttons),
			_keyboard.track,
		]
	)


## At the right: the sound it plays now, and the one heard.
func _draw_now(on: CanvasItem) -> void:
	if not _ready_to_draw():
		return
	var browser: SoundBrowser = _browser()
	var mine: Track = _keyboard.music.song.tracks[_keyboard.track]
	var panel: Rect2 = SoundsLayout.NOW
	Gear.fill(on, panel, Color(0.05, 0.055, 0.08), 10)
	Gear.outline(on, panel, Color(mine.color, 0.45), 10, 1)
	var music: SongPlayer = _keyboard.music
	var values: Dictionary = {}
	for info: Dictionary in music.describe()["tracks"][_keyboard.track]["params"]:
		values[info["name"]] = music.get_param(info["name"], _keyboard.track)
	var top: float = panel.position.y + 10.0
	var now: Patch = browser.current()
	var label: String = mine.patch if not mine.patch.is_empty() else "NO NAME"
	var tags: String = _tags(now)
	if browser.shaped():
		tags += ", SHAPED" if not tags.is_empty() else "SHAPED"
	var block: Rect2 = Rect2(panel.position.x + 12.0, top, panel.size.x - 24.0, 220.0)
	var title: String = "ON %s NOW" % _keyboard.called()
	_sound_block(on, block, [title, label, tags], values, mine.color)
	if browser.heard != null:
		var heard: Patch = browser.heard
		var under: Rect2 = Rect2(block.position + Vector2(0.0, 236.0), block.size)
		var said: Array[String] = ["HEARING, NOT TAKEN", heard.name, _tags(heard)]
		_sound_block(on, under, said, heard.params, Gear.ACCENT)
	else:
		var lines: Array[String] = [
			"POINT AT A SOUND: IT IS HEARD",
			"IN THE LOOP, OR AS A SHORT PHRASE",
			"CLICK IT AND IT IS YOURS",
		]
		for index: int in lines.size():
			var line: Rect2 = Rect2(
				panel.position.x + 12.0, top + 260.0 + index * 34.0, panel.size.x - 24.0, 30.0
			)
			Gear.text(on, line, lines[index], MEDIUM, DIM)
	for entry: Array in SoundsLayout.BUTTONS:
		_button(on, entry, mine.color, browser)


## A sound's family, whether it is new and how rare it is, in words.
static func _tags(sound: Patch) -> String:
	if sound == null:
		return ""
	var family: String = SoundFamilies.TITLES.get(SoundFamilies.family_id(sound), "")
	var said: PackedStringArray = PackedStringArray([family])
	said.append_array(SoundFamilies.marks(sound))
	return ", ".join(said)


## A sound's name, what it is (`words`: a title, its name, its family and
## rarity), and its wave, its filter and its envelope.
func _sound_block(
	on: CanvasItem, rect: Rect2, words: Array[String], values: Dictionary, tint: Color
) -> void:
	var title: Rect2 = Rect2(rect.position, Vector2(rect.size.x, 20.0))
	Gear.text(on, title, words[0], SMALL, Gear.INK, HORIZONTAL_ALIGNMENT_LEFT)
	var name: Rect2 = Rect2(rect.position + Vector2(0.0, 22.0), Vector2(rect.size.x, 38.0))
	Gear.text(on, name, words[1], BIG + 4, tint, HORIZONTAL_ALIGNMENT_LEFT)
	var tags: Rect2 = Rect2(rect.position + Vector2(0.0, 62.0), Vector2(rect.size.x, 20.0))
	Gear.text(on, tags, words[2], SMALL, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	var width: float = (rect.size.x - 16.0) / 3.0
	var y: float = rect.position.y + 108.0
	var boxes: Array[Rect2] = []
	var captions: Array[String] = ["WAVE", "FILTER", "ENVELOPE"]
	for index: int in 3:
		boxes.append(Rect2(rect.position.x + index * (width + 8.0), y, width, 96.0))
		var caption: Rect2 = Rect2(boxes[index].position - Vector2(0.0, 20.0), Vector2(width, 18.0))
		Gear.text(on, caption, captions[index], TINY, Gear.INK, HORIZONTAL_ALIGNMENT_LEFT)
	var shape: int = int(values.get("osc1_shape", SynthPictures.SAW))
	SynthPictures.wave(on, boxes[0], shape, 1.0, tint, 2.0, _frame_of(values))
	SynthPictures.curve(on, boxes[1], _keyboard.music, values, tint)
	var travels: Array[float] = SynthPictures.amp_travels(values)
	SynthPictures.envelope(on, boxes[2], travels, values.get("sustain", 0.8), tint)


## A button of the panel (`entry`: its id, its name, its keys).
func _button(on: CanvasItem, entry: Array, tint: Color, browser: SoundBrowser) -> void:
	var id: String = entry[0]
	var rect: Rect2 = SoundsLayout.button(id)
	var part: GearPart = _keyboard.part(id)
	var usable: bool = id != SoundsLayout.TAKE_ID or browser.heard != null or browser.cursor >= 0
	var glow: float = 0.0
	if part != null and part.held:
		glow = 1.0
	elif part != null and part.hovered:
		glow = 0.3
	Gear.fill(on, rect, Gear.BUTTON.lerp(tint, glow * 0.85), 6)
	Gear.outline(on, rect, Color(tint, 0.35 + 0.4 * glow), 6, 1)
	var ink: Color = Gear.DARK_TEXT if glow > Gear.LIT_ENOUGH else Gear.TEXT
	if not usable:
		ink = Color(ink, 0.35)
	var name: Rect2 = Rect2(rect.position + Vector2(6.0, 4.0), Vector2(rect.size.x - 12.0, 26.0))
	Gear.text(on, name, entry[1], MEDIUM - 1, ink)
	var keys: Rect2 = Rect2(rect.position + Vector2(6.0, 30.0), Vector2(rect.size.x - 12.0, 16.0))
	var hint: Color = Color(ink, 0.6) if glow > 0.5 else Color(RollScreen.HINT, 0.7)
	Gear.text(on, keys, entry[2], TINY - 1, hint)


# --- the foot, and helpers ---


func _draw_footer() -> void:
	var pairs: Array[Array] = [
		["POINT", "hear it"],
		["CLICK", "take it"],
		["UP DOWN", "the sounds, heard"],
		["LEFT RIGHT", "the families"],
		["ENTER", "take it"],
		["CTRL Z", "take it back"],
		["SPACE", "play the loop"],
		["ESC", "back"],
	]
	var font: Font = ThemeDB.fallback_font
	var x: float = SoundsLayout.FOOTER.position.x + 6.0
	var y: float = SoundsLayout.FOOTER.get_center().y + SMALL * 0.36
	for pair: Array in pairs:
		var key: String = pair[0]
		var words: String = pair[1]
		draw_string(font, Vector2(x, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, RollScreen.HINT)
		x += font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 8.0
		draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, DIM)
		x += font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x + 30.0


## Whether the parts whose ids begin so are pointed at or held: a hash.
func _part_state(prefix: String) -> int:
	var lit: Array[String] = []
	var hovered: GearPart = _keyboard.hovered
	if hovered != null and hovered.id.begins_with(prefix):
		lit.append(hovered.id)
	for part: GearPart in _keyboard.held_parts():
		if part.id.begins_with(prefix):
			lit.append("held " + part.id)
	return hash(lit)


func _part_states(ids: Array[String]) -> int:
	var found: Array[int] = []
	for id: String in ids:
		var part: GearPart = _keyboard.part(id)
		found.append(0 if part == null else int(part.hovered) + 2 * int(part.held))
	return hash(found)


## A small diamond: how a rare sound is marked.
static func _gem(on: CanvasItem, at: Vector2, reach: float, color: Color) -> void:
	var corners: PackedVector2Array = PackedVector2Array(
		[
			at + Vector2(0.0, -reach),
			at + Vector2(reach, 0.0),
			at + Vector2(0.0, reach),
			at + Vector2(-reach, 0.0)
		]
	)
	on.draw_colored_polygon(corners, color)


## The frame a sound's first oscillator reads, if it is the wavetable.
func _frame_of(values: Dictionary) -> PackedFloat32Array:
	if int(values.get("osc1_shape", 0)) != SynthPictures.TABLE:
		return PackedFloat32Array()
	var table: int = int(values.get("wave_table", 0))
	var position: float = snappedf(float(values.get("wave_position", 0.0)), 0.02)
	var key: String = "%d:%.2f" % [table, position]
	if not _frames.has(key):
		_frames[key] = _keyboard.music.wave_frame(table, position, 48)
	return _frames[key]
