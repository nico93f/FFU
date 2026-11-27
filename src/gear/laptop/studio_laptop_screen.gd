class_name StudioLaptopScreen
extends Control
## What the studio laptop's screen shows, big: the song's progression as a
## block a bar in the chords' colours, the bar being heard lit and the bar
## the next chord goes into marked; under each block its chord's notes on a
## small keyboard, voiced as a keyboard player leads them from the bar
## before, and their names. Over them the song's key, tempo, how many bars,
## the named progression it is (or the one waiting for the bar line), and
## the beat; under them a line about whatever the pointer is on, and whose
## song it is: the party's, as it was loaded from the list of songs, or the
## studio's own once something was changed in here (package I).
##
## In a song of sections the header starts with the section whose chords
## these are, in its colour (the one heard while the song plays, the one
## chosen on the ARRANGE page while it is stopped). On the ARRANGE page the
## screen is `arrange` instead, drawn over all of it.
##
## Drawn at `StudioLaptopBody.SCREEN_PIXELS` and shown on the lid by a
## `GearScreen`.

const WIDTH: float = 1080.0
const HEADER: Rect2 = Rect2(0.0, 0.0, WIDTH, 60.0)
const BLOCKS: Rect2 = Rect2(22.0, 76.0, WIDTH - 44.0, 176.0)
const KEYS_TOP: float = 276.0
const KEYS_HEIGHT: float = 70.0
const NAMES_TOP: float = 350.0
const FOOTER: Rect2 = Rect2(22.0, 396.0, WIDTH - 44.0, 64.0)
const GAP: float = 20.0
## The small keyboards: from C3 to B5.
const LOW: int = 48
const HIGH: int = 83
const BACK: Color = Color(0.02, 0.02, 0.04)
const LINE: Color = Color(1.0, 1.0, 1.0, 0.12)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)
## Whose song it is, at the right of the line along the bottom.
const WHOSE: Rect2 = Rect2(WIDTH - 22.0 - 300.0, 400.0, 300.0, 56.0)
const PARTY_TINT: Color = Color(1.0, 0.45, 0.78)
const OWN_TINT: Color = Color(0.45, 0.95, 0.75)

## The ARRANGE page's screen, shown over this one on that page.
var arrange: ArrangeScreen

var _laptop: StudioLaptop
## The voiced chord of every bar, worked out again only when the chords,
## the key or the keys' part change.
var _voiced: Array[PackedInt32Array] = []
var _voiced_for: String = ""
## What was drawn last, to draw again only when that changes.
var _shown: Array = []


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop
	arrange = ArrangeScreen.new(laptop)
	arrange.visible = false
	add_child(arrange)


func _ready() -> void:
	arrange.size = size
	arrange.live.size = size


## Drawn again only when something it shows has changed: the song, the beat
## (the bar heard pulses in a few steps), the pointer, the red button.
func _process(_delta: float) -> void:
	var arranging: bool = _laptop.page == StudioLaptop.ARRANGE_PAGE
	if arrange.visible != arranging:
		arrange.visible = arranging
		_shown = []
	if arranging:
		return
	var music: SongPlayer = _laptop.music
	var song: Song = music.song
	var now: int = Time.get_ticks_msec()
	_voice(music)
	var wanted: Array = [
		_voiced_for,
		song.progression.chords,
		song.key.label(),
		song.tempo,
		song.length,
		_laptop.strip.colour,
		_laptop.cursor,
		_laptop.waiting,
		(now / 250) % 2 if _laptop.waiting >= 0 else 0,
		music.playing,
		music.chord_bar(),
		int(music.bar_phase * 4.0),
		snappedf(1.0 - music.beat_phase, 0.25) if music.playing else 0.0,
		_laptop.hovered.id if _laptop.hovered != null else "",
		snappedf(_laptop.wipe.time_left(), 0.02) if _laptop.is_wiping() else -1.0,
		music.shares != null,
		song.name,
		song.section,
		song.current().name,
		song.is_plain(),
	]
	if wanted != _shown:
		_shown = wanted
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	if _laptop.page == StudioLaptop.ARRANGE_PAGE:
		return
	var music: SongPlayer = _laptop.music
	_voice(music)
	_draw_header(music)
	_draw_blocks(music)
	_draw_footer(music)
	if _laptop.is_wiping():
		var ask: Rect2 = Rect2(BLOCKS.position.x + 120.0, 110.0, BLOCKS.size.x - 240.0, 180.0)
		_laptop.wipe.draw_warning(self, ask, _laptop.wipe_question(), 52, 30)


## What the screen says in its middle line, for tests: the bars' chords and
## where the cursor is, as "Dm7 G7 [Cmaj7] Am7".
func says() -> String:
	var music: SongPlayer = _laptop.music
	var words: PackedStringArray = PackedStringArray()
	for bar: int in Progression.MOST:
		var word: String = "+"
		if bar < music.song.progression.size():
			word = music.chord(bar, _laptop.strip.colour).name()
		words.append("[%s]" % word if bar == _laptop.cursor else word)
	return " ".join(words)


## The section whose chords the screen shows, as its header names it: "" for
## a song of one loop.
func section_shown() -> String:
	var song: Song = _laptop.music.song
	return "" if song.is_plain() else song.current().name


## Whose song it is, as the screen says it: "THE PARTY'S SONG" or
## "THE STUDIO'S OWN SONG".
func whose() -> String:
	return "THE PARTY'S SONG" if _laptop.music.shares != null else "THE STUDIO'S OWN SONG"


## The notes lit on a bar's small keyboard.
func notes_of(bar: int) -> PackedInt32Array:
	_voice(_laptop.music)
	return _voiced[bar] if bar < _voiced.size() else PackedInt32Array()


# --- drawing ---


func _draw_header(music: SongPlayer) -> void:
	draw_rect(HEADER, Color(1.0, 1.0, 1.0, 0.04))
	var song: Song = music.song
	# With a section's name first, the rest moves along to make room.
	var section: String = section_shown()
	var at: Array[float] = [22.0, 330.0, 490.0, 690.0]
	var key_size: int = 34
	if not section.is_empty():
		var tint: Color = ArrangeScreen.color_of(section)
		var pill: Rect2 = Rect2(14.0, 8.0, 150.0, 44.0)
		Gear.fill(self, pill, tint.darkened(0.3), 8)
		Gear.outline(self, pill, tint, 8, 2)
		Gear.text(self, pill.grow_individual(-6.0, -2.0, -6.0, -15.0), section, 22, Color.WHITE)
		var under: Rect2 = Rect2(pill.position.x, pill.end.y - 15.0, pill.size.x, 13.0)
		var which: String = "HEARD" if music.playing else "CHOSEN"
		Gear.text(self, under, which, 11, Color(1.0, 1.0, 1.0, 0.75))
		at = [180.0, 390.0, 545.0, 700.0]
		key_size = 30
	var key: String = song.key.upper_label()
	Gear.text(
		self,
		Rect2(at[0], 0.0, at[1] - at[0] - 10.0, HEADER.size.y),
		key,
		key_size,
		Gear.ACCENT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var tempo: String = "%d BPM" % roundi(song.tempo)
	Gear.text(
		self,
		Rect2(at[1], 0.0, at[2] - at[1] - 10.0, HEADER.size.y),
		tempo,
		30,
		Gear.TEXT,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var bars: int = song.progression.size()
	var length: String = "%d BAR%s" % [bars, "" if bars == 1 else "S"]
	var loop: int = ceili(song.length / float(Song.STEPS_PER_BAR))
	var short: bool = loop < bars
	if short:
		length += "   LOOP %d" % loop
	var length_color: Color = Gear.WARN if short else Gear.TEXT
	Gear.text(
		self,
		Rect2(at[2], 0.0, at[3] - at[2], HEADER.size.y),
		length,
		30,
		length_color,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var named: String = ""
	var named_color: Color = DIM
	if _laptop.waiting >= 0:
		named = "NEXT BAR:  %s" % ChordBook.entry(_laptop.waiting).name.to_upper()
		named_color = Gear.WARN if (Time.get_ticks_msec() / 250) % 2 == 0 else DIM
	else:
		var current: int = ChordBook.find(song.progression, song.key)
		if current >= 0:
			var entry: ChordBook.Entry = ChordBook.entry(current)
			named = "%s  %s" % [entry.name.to_upper(), ChordBook.STYLE_NAMES[entry.style]]
			named_color = StudioLaptopBody.STYLE_COLORS[entry.style]
	Gear.text(self, Rect2(at[3], 0.0, 230.0, HEADER.size.y), named, 24, named_color)
	var beat: int = int(music.bar_phase * 4.0) % 4 if music.playing else -1
	for index: int in 4:
		var spot: Rect2 = Rect2(WIDTH - 148.0 + index * 32.0, 18.0, 22.0, 22.0)
		Gear.fill(self, spot, Gear.GO if index == beat else Color(1.0, 1.0, 1.0, 0.1), 4)
	draw_line(Vector2(0.0, HEADER.end.y), Vector2(WIDTH, HEADER.end.y), LINE, 2.0)


func _draw_blocks(music: SongPlayer) -> void:
	var chords: Progression = music.song.progression
	var heard: int = music.chord_bar() if music.playing else -1
	var wide: float = (BLOCKS.size.x - GAP * (Progression.MOST - 1)) / Progression.MOST
	var pulse: float = snappedf(1.0 - music.beat_phase, 0.25)
	for bar: int in Progression.MOST:
		var box: Rect2 = Rect2(
			BLOCKS.position + Vector2(bar * (wide + GAP), 0.0), Vector2(wide, BLOCKS.size.y)
		)
		var keys: Rect2 = Rect2(box.position.x, KEYS_TOP, wide, KEYS_HEIGHT)
		var names: Rect2 = Rect2(box.position.x, NAMES_TOP, wide, 34.0)
		var chosen: bool = bar == _laptop.cursor
		if bar >= chords.size():
			Gear.outline(self, box.grow(-4.0), Color(1.0, 1.0, 1.0, 0.22), 10, 3)
			Gear.text(self, box, "+", 80, Color(1.0, 1.0, 1.0, 0.3))
			if chosen:
				_mark(box, pulse, "A NEW BAR")
			continue
		var chord: Chord = music.chord(bar, _laptop.strip.colour)
		var tint: Color = chord.color()
		var lit: bool = bar == heard
		var fill: Color = tint.lightened(0.15 * pulse) if lit else tint.darkened(0.42)
		Gear.fill(self, box, fill, 10)
		if lit:
			Gear.outline(self, box.grow(4.0), Color.WHITE, 12, 4)
		var ink: Color = Gear.DARK_TEXT if lit else Color(1.0, 1.0, 1.0, 0.92)
		var upper: Rect2 = Rect2(box.position + Vector2(0.0, 6.0), Vector2(wide, 104.0))
		Gear.text(self, upper, str(chord.number()), 92, ink)
		var lower: Rect2 = Rect2(box.position + Vector2(0.0, 112.0), Vector2(wide, 52.0))
		Gear.text(self, lower, chord.name(), 44, ink)
		if chosen:
			_mark(box, pulse, "NEXT CHORD")
		var pitches: PackedInt32Array = notes_of(bar)
		GearProgression.draw_keys(self, keys, pitches, tint, LOW, HIGH)
		var spelled: PackedStringArray = PackedStringArray()
		for pitch: int in pitches:
			spelled.append(music.song.key.spell(pitch))
		Gear.text(self, names, "  ".join(spelled), 26, tint.lightened(0.35))


## The bar the next chord goes into: a white bar under its block, with a
## tab saying so. (The bar being heard is framed instead.)
func _mark(box: Rect2, pulse: float, words: String) -> void:
	var white: Color = Color(1.0, 1.0, 1.0, 0.75 + 0.25 * pulse)
	var under: Rect2 = Rect2(box.position.x, box.end.y + 5.0, box.size.x, 6.0)
	Gear.fill(self, under, white, 3)
	var tab: Rect2 = Rect2(
		box.position.x + box.size.x * 0.22, box.end.y + 2.0, box.size.x * 0.56, 22.0
	)
	Gear.fill(self, tab, white, 6)
	Gear.text(self, tab, words, 16, Gear.DARK_TEXT)


func _draw_footer(music: SongPlayer) -> void:
	draw_line(Vector2(0.0, FOOTER.position.y - 8.0), Vector2(WIDTH, FOOTER.position.y - 8.0), LINE)
	var on: GearPart = _laptop.hovered
	var words: String = _laptop.says(on.id) if on != null else ""
	var color: Color = Gear.TEXT
	if words.is_empty():
		var current: int = ChordBook.find(music.song.progression, music.song.key)
		if current >= 0:
			var entry: ChordBook.Entry = ChordBook.entry(current)
			words = "%s:  %s" % [entry.numerals, entry.about.to_upper()]
		else:
			words = "CHOOSE A BAR ABOVE, THEN A CHORD:  1 TO 7"
		color = DIM
	var line: Rect2 = FOOTER
	line.size.x = WHOSE.position.x - FOOTER.position.x - 16.0
	Gear.text(self, line, words, 28, color, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_whose(music)


## Whose song it is: the party's, as loaded, or the studio's own.
func _draw_whose(music: SongPlayer) -> void:
	var party: bool = music.shares != null
	var tint: Color = PARTY_TINT if party else OWN_TINT
	Gear.fill(self, WHOSE, Color(tint, 0.16), 10)
	Gear.outline(self, WHOSE, tint, 10, 2)
	var top: Rect2 = Rect2(WHOSE.position + Vector2(12.0, 2.0), Vector2(WHOSE.size.x - 24.0, 28.0))
	Gear.text(self, top, whose(), 22, tint)
	var name: String = music.song.name.to_upper() if not music.song.name.is_empty() else "NO NAME"
	var under: Rect2 = Rect2(top.position + Vector2(0.0, 26.0), Vector2(top.size.x, 24.0))
	Gear.text(self, under, name, 16, Gear.TEXT)


## Every bar's chord voiced from the bar before, round the loop (twice
## round, so the first knows how the last ended), within the keys' range.
func _voice(music: SongPlayer) -> void:
	var keys: int = music.song.track_index(&"keys")
	var part: ChordPart = music.chord_part(keys) if keys >= 0 else null
	var span: Vector2i = part.voicing if part != null else ChordPart.VOICING
	var colour: StringName = _laptop.strip.colour
	var chords: Progression = music.song.progression
	var wanted: String = "%s %s %s %s" % [chords, music.song.key.label(), span, colour]
	if wanted == _voiced_for:
		return
	_voiced_for = wanted
	_voiced.clear()
	_voiced.resize(chords.size())
	var previous: PackedInt32Array = PackedInt32Array()
	for lap: int in 2:
		for bar: int in chords.size():
			var chord: Chord = Chord.new(music.song.key, chords.chords[bar], colour)
			_voiced[bar] = chord.voiced(previous, span.x, span.y)
			previous = _voiced[bar]
