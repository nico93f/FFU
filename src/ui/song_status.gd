class_name SongStatus
extends PanelContainer
## A small box in the corner of the screen saying where the party's song is
## (polish round 1, after the user's "i prefer some basic UI elements to know
## what's being played ... for full is better to see what section it is and
## how much is left and what's next"). In the game's font, out of the way at
## the bottom left, readable on foot and at the stage's instruments.
##
## - A song from the list (it plays through by itself): the section playing
##   and how many bars are left of it, what comes next, and how long is left
##   of the song.
## - The stage built from cartridges (iteration 7, package J): which side
##   plays and where in its bars, a switch on its way ("LEFT SIDE COMES IN
##   ON THE NEXT BAR"), and how many instruments each side has going; before
##   anything plays, that the party waits for the first cartridge.
##
## It reads the song player (`Music`) and its stage every frame and changes
## its words only when they change. `Main` shows it in the party and hides
## it in the studio, at the booth and over the list of songs.

const MARGIN: float = 16.0
const HEAD_SIZE: int = 19
const LINE_SIZE: int = 15
const HEAD_COLOR: Color = Color(1.0, 1.0, 1.0, 0.95)
const LINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.66)
## The sides of the stage by `Track.LEFT` and `Track.RIGHT`.
const SIDES: Array[String] = ["LEFT", "RIGHT"]

var music: SongPlayer

var _head: Label
var _lines: Label


func _init(player: SongPlayer = null) -> void:
	music = player if player != null else Music
	name = "SongStatus"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE_COLOR
	plate.set_corner_radius_all(8)
	plate.content_margin_left = 14.0
	plate.content_margin_right = 14.0
	plate.content_margin_top = 8.0
	plate.content_margin_bottom = 9.0
	add_theme_stylebox_override("panel", plate)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_head = _label(HEAD_SIZE, HEAD_COLOR)
	column.add_child(_head)
	_lines = _label(LINE_SIZE, LINE_COLOR)
	column.add_child(_lines)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = MARGIN
	offset_right = MARGIN
	offset_top = -MARGIN
	offset_bottom = -MARGIN


func _process(_delta: float) -> void:
	if not visible:
		return
	var said: PackedStringArray = words()
	var head: String = said[0]
	var lines: String = "\n".join(said.slice(1))
	if _head.text != head:
		_head.text = head
	if _lines.text != lines:
		_lines.text = lines
		_lines.visible = not lines.is_empty()


## What it says now, a line each: the first is the big one.
func words() -> PackedStringArray:
	var song: Song = music.song
	if not music.playing:
		return PackedStringArray([song.name, "stopped"])
	if not song.is_plain():
		return _song_words()
	if not music.stage.entries.is_empty():
		return _side_words()
	return PackedStringArray(["%s   %s" % [song.name, _bar_of()], "a loop: it goes round"])


## What it says, as one string (for tests).
func says() -> String:
	return "\n".join(words())


## A song of sections playing through: the section, what is left of it,
## what comes next, what is left of the song.
func _song_words() -> PackedStringArray:
	var song: Song = music.song
	var left: int = music.section_bars() - music.section_bar
	var head: String = "%s   %s" % [music.section_name(), _bars_left(left)]
	var next_entry: int = music.entry + 1
	var next: String = "then the end"
	if next_entry < song.arrangement.size():
		next = "next  %s" % song.sections[song.arrangement[next_entry]].name
	elif music.goes_round:
		next = "next  %s, from the top" % song.sections[song.arrangement[0]].name
	var step_seconds: float = 60.0 / song.tempo / Song.STEPS_PER_BEAT
	var song_left: float = maxf(song.seconds() - music.song_place * step_seconds, 0.0)
	var foot: String = "%s   %s left of %s" % [song.name, _clock(song_left), _clock(song.seconds())]
	return PackedStringArray([head, next, foot])


## The stage: which side plays, a switch on its way, what each side has.
func _side_words() -> PackedStringArray:
	var heard: int = music.side_heard()
	var other: int = 1 - heard
	var going: Array[int] = [_going(Track.LEFT), _going(Track.RIGHT)]
	if going[Track.LEFT] + going[Track.RIGHT] == 0:
		return PackedStringArray(
			[
				"%s SIDE PLAYING   silent" % SIDES[heard],
				"the party waits for the first cartridge",
				"bring one from the studio to the %s side" % SIDES[heard].to_lower()
			]
		)
	var head: String = "%s SIDE PLAYING   %s" % [SIDES[heard], _bar_of()]
	var next: String = (
		"%s side: %s      X  switch sides" % [SIDES[other].to_lower(), _count(going[other])]
	)
	if music.switch_waiting():
		next = "%s SIDE COMES IN ON THE NEXT BAR" % SIDES[other]
	var foot: String = "%s side: %s" % [SIDES[heard].to_lower(), _count(going[heard])]
	return PackedStringArray([head, next, foot])


## How many of a side's instruments have something to play.
func _going(side: int) -> int:
	var found: int = 0
	for entry: Stage.Entry in music.stage.entries:
		if entry.side != side:
			continue
		for track: int in entry.tracks:
			if not music.song.tracks[track].is_empty():
				found += 1
				break
	return found


static func _count(instruments: int) -> String:
	if instruments == 0:
		return "nothing yet"
	return "1 instrument" if instruments == 1 else "%d instruments" % instruments


## "bar 3 of 4": where the section (or the loop) playing is.
func _bar_of() -> String:
	return "bar %d of %d" % [music.section_bar + 1, music.section_bars()]


static func _bars_left(left: int) -> String:
	return "last bar" if left <= 1 else "%d bars left" % left


static func _clock(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


static func _label(size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
