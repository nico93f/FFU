class_name SongStatus
extends PanelContainer
## A small box in the corner of the screen saying where the party's song is
## (polish round 1, after the user's "i prefer some basic UI elements to know
## what's being played ... for full is better to see what section it is and
## how much is left and what's next"). In the game's font, out of the way at
## the bottom left, readable on foot and at the mixer.
##
## - A song from the list (it plays through by itself): the section playing
##   and how many bars are left of it, what comes next, and how long is left
##   of the song.
## - Building in the mixer's racks: which rack plays and where in its bars,
##   which is next, and a switch on its way and when it lands.
## - A song of one loop: its name and the bar of the loop.
##
## It reads the song player (`Music`) and the mixer's racks every frame and
## changes its words only when they change. `Main` shows it in the party and
## hides it in the studio, at the booth and over the list of songs.

const MARGIN: float = 16.0
const HEAD_SIZE: int = 19
const LINE_SIZE: int = 15
const HEAD_COLOR: Color = Color(1.0, 1.0, 1.0, 0.95)
const LINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.66)

var music: SongPlayer
## The mixer's racks, or null (a scene without the stage).
var racks: MixerRacks = null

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
	if racks != null and not racks.auto:
		return _rack_words()
	if song.is_plain():
		return PackedStringArray(["%s   %s" % [song.name, _bar_of()], "a loop: it goes round"])
	return _song_words()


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


## Building in the racks: which plays, which is next, a switch on its way.
func _rack_words() -> PackedStringArray:
	var playing: int = racks.playing()
	var cued: int = racks.cued()
	var head: String = "RACK %d PLAYING   %s" % [playing + 1, _bar_of()]
	var next: String = "rack %d next: SWITCH at the mixer brings it in" % (cued + 1)
	if racks.queued >= 0:
		var when: String = "on the next bar"
		if racks.lands_at < 0:
			when = "now"
		elif racks.bars_to_switch() > 0:
			when = "in %d bars" % (racks.bars_to_switch() + 1)
		next = "RACK %d COMES IN %s" % [racks.queued + 1, when.to_upper()]
	elif racks.entry_of(cued) < 0:
		next = "rack %d is empty" % (cued + 1)
	var foot: String = "your racks: rack %d goes round until you switch" % (playing + 1)
	return PackedStringArray([head, next, foot])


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
