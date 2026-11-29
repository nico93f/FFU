class_name ArrangeMutes
extends RefCounted
## The mutes on the studio laptop's ARRANGE page: what a tap on the grid of
## the chosen section does (iteration 7's package B), the bars a track plays
## on, and mutes of a beat (iteration 14's package C). The page hands it the
## presses of its parts; the section's mutes live in the song (`Section`),
## changed through the laptop's song player.
##
## - A tap on a cell mutes the track on that bar, or lets it play; dragged
##   along a row, every bar passed. A tap on a track's name does the whole
##   row, on a bar's number every track on that bar.
## - The small button at a track's name (`only:T`), before its knob, says
##   which bars it plays on: every bar, or only the first or the last, of
##   the section or of every 4, 8 or 16 bars (the crash on a block's top, a
##   fill every eight bars). A tap brings its chooser up in place of the
##   tools. Said once, kept as the section is made longer or shorter, and
##   with IN EVERY SECTION said for the whole song. The bars it keeps quiet
##   are drawn on the grid as muted, apart from the track's own mutes; a tap
##   on one of its row's cells makes the rule plain mutes first, so that a
##   tap always changes what is seen.
## - The switch in the grid's corner (`beats`, B) turns the taps from bars
##   to beats: a tap on a cell mutes the beat under the pointer (dragged,
##   every beat passed), and a tap on a bar's number makes the whole song
##   silent on that beat: the beat of silence before a drop, the echo and
##   the room silent with it.

const MUTE: StringName = &"mute"
const ROW: StringName = &"row"
const COLUMN: StringName = &"column"
const ONLY: StringName = &"only"
const WHERE: StringName = &"where"
const EVERY: StringName = &"every"
const BEATS_ID: String = "beats"
const ALL_ID: String = "only_all"
const DONE_ID: String = "only_done"
## How often a rule's bar comes: once in the section, or every 4, 8, 16.
const EVERIES: Array[int] = [0, 4, 8, 16]
## The chooser's words for where, and for how often.
const WHERE_WORDS: Array[String] = ["EVERY BAR", "FIRST BAR", "LAST BAR"]
const EVERY_WORDS: Array[String] = ["THE SECTION", "EVERY 4", "EVERY 8", "EVERY 16"]
const NONE: int = ArrangeLayout.NONE
const BEATS: int = Section.BEATS_PER_BAR

## Whether a tap on the grid mutes a beat rather than a bar.
var by_beat: bool = false
## Whose bars the chooser shows in place of the tools (a track), or `NONE`.
var choosing: int = NONE

var _laptop: StudioLaptop
## The page, through the laptop (held here, the two would keep each other
## alive for ever).
var _page: ArrangePage:
	get:
		return _laptop.arrange
## A drag under way: the track it paints (`Section.WHOLE` along the bar
## numbers, the whole song's silences), whether it mutes, and the beats it
## has gone from and to.
var _painting: int = NONE
var _paint_on: bool = false
var _from: int = 0
var _to: int = 0


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop


## A press on one of the grid's mutes or on the chooser: true if it was one.
## `slid` is a press the pointer slid on to along a row.
func press(spot: ScreenSpot, slid: bool) -> bool:
	match spot.kind:
		MUTE:
			if by_beat:
				_press_beat(spot.index, spot.second)
			else:
				_press_bar(spot.index, spot.second, slid)
		ROW:
			_mute_row(spot.index)
		COLUMN:
			if by_beat:
				_press_beat(Section.WHOLE, spot.index)
			else:
				_mute_column(spot.index)
		ONLY:
			choosing = NONE if choosing == spot.index else spot.index
			_page.knobs.choosing = ArrangeKnobs.NONE
			_page.listing = false
		WHERE:
			_rule(spot.index, -1)
		EVERY:
			_rule(-1, spot.index)
		_:
			match spot.id:
				BEATS_ID:
					by_beat = not by_beat
				ALL_ID:
					_everywhere()
				DONE_ID:
					choosing = NONE
				_:
					return false
	return true


## The pointer moves with a drag along beats: every beat passed is painted.
## True while there is one (it keeps the drag: nothing slides).
func drag(held: GearPart) -> bool:
	if _painting == NONE or not by_beat or not held is ScreenSpot:
		return false
	if held.kind != MUTE and held.kind != COLUMN:
		return false
	var at: Vector2 = _page.knobs.screen_pixel()
	if at == Vector2.INF:
		return true
	var beat: int = floori(_page.layout.bar_at(at.x) * BEATS)
	if beat != _to:
		var music: SongPlayer = _laptop.music
		var here: Section = music.song.sections[_page.section()]
		for each: int in range(mini(beat, _to), maxi(beat, _to) + 1):
			if here.is_beat_muted(_painting, each) != _paint_on:
				music.set_beat_mute(_page.section(), _painting, each, _paint_on)
		_to = beat
	# The finger goes along with it, on the cell it is over.
	var cell: GearPart = _cell_at(held, floori(_page.layout.bar_at(at.x)))
	if cell != null and cell.is_visible_in_tree():
		var point: Vector3 = _page.knobs.screen_point(at)
		if point != Vector3.INF:
			cell.touch = cell.to_local(point)
		_laptop.hold(Instrument.POINTER, [cell])
	return true


## The pointer came up: a drag ends.
func release() -> void:
	_painting = NONE


## Let go of everything under way (the laptop was left).
func stop() -> void:
	_painting = NONE
	choosing = NONE


## While taps count beats, the quarter of a cell (or of a bar's number) the
## pointer is on, in the screen's pixels, to outline; else nothing.
func beat_under_pointer(spot: GearPart) -> Rect2:
	if not by_beat or not spot is ScreenSpot or (spot.kind != MUTE and spot.kind != COLUMN):
		return Rect2()
	var cell: Rect2 = _page.layout.spots.get(spot.id, Rect2())
	var bar: int = spot.second if spot.kind == MUTE else spot.index
	var beat: int = _beat_under(bar) % BEATS
	var quarter: float = cell.size.x / BEATS
	return Rect2(cell.position.x + beat * quarter, cell.position.y, quarter, cell.size.y)


## For the tools and tests: a beat of a cell or a bar's number,
## `mute:8:3@1` (the bass, bar 4, its second beat) or `column:7@3`, in the
## world; `Vector3.INF` if there is none.
func point_at(id: String) -> Vector3:
	var pieces: PackedStringArray = id.split("@")
	var cell: Rect2 = _page.layout.spots.get(pieces[0], Rect2())
	if cell.size == Vector2.ZERO or pieces.size() != 2:
		return Vector3.INF
	var beat: float = clampf(pieces[1].to_float(), 0.0, BEATS - 1.0)
	var x: float = cell.position.x + cell.size.x * (beat + 0.5) / BEATS
	return _page.knobs.screen_point(Vector2(x, cell.get_center().y))


## A rule in words: THE FIRST BAR, THE LAST BAR OF EVERY 8.
static func rule_words(rule: Vector2i) -> String:
	if rule.x != Section.FIRST and rule.x != Section.LAST:
		return "EVERY BAR"
	var words: String = "THE FIRST BAR" if rule.x == Section.FIRST else "THE LAST BAR"
	return words + (" OF EVERY %d" % rule.y if rule.y > 0 else "")


## A rule as short as the button at a name says it: 1ST, LAST, 1ST/8.
static func rule_short(rule: Vector2i) -> String:
	if rule.x != Section.FIRST and rule.x != Section.LAST:
		return ""
	var words: String = "1ST" if rule.x == Section.FIRST else "LAST"
	return words + ("/%d" % rule.y if rule.y > 0 else "")


## What a part does, in a few words, for the line along the bottom; "" if it
## is not one of these.
func says(spot: ScreenSpot) -> String:
	var song: Song = _laptop.music.song
	var here: Section = song.sections[_page.section()]
	var words: String = ""
	match spot.kind:
		MUTE:
			words = _says_cell(here, spot.index, spot.second)
		COLUMN:
			words = "BAR %d:  MUTE OR PLAY EVERY TRACK" % (spot.index + 1)
			if by_beat:
				var beat: int = _beat_under(spot.index)
				var silent: bool = here.is_beat_muted(Section.WHOLE, beat)
				var then: String = "SILENT: CLICK TO LET IT PLAY" if silent else "CLICK: ALL SILENT"
				words = "BAR %d BEAT %d:  %s" % [spot.index + 1, beat % BEATS + 1, then]
		ROW:
			words = "%s:  MUTE OR PLAY IT ALL THROUGH  %s" % [_title(spot.index), here.name]
		ONLY:
			var rule: Vector2i = here.only.get(spot.index, Vector2i.ZERO)
			words = (
				"%s PLAYS ONLY ON  %s:  CLICK TO CHANGE IT" % [_title(spot.index), rule_words(rule)]
			)
			if rule.x == Section.EVERY_BAR:
				words = "%s PLAYS EVERY BAR:  CLICK FOR ONLY ITS FIRST OR LAST" % _title(spot.index)
		WHERE, EVERY:
			words = "%s IN  %s:  %s" % [_title(choosing), here.name, _would_say(spot)]
	match spot.id:
		BEATS_ID:
			words = "A TAP MUTES A BAR.  CLICK FOR BEATS (THE BEAT OF SILENCE BEFORE A DROP)"
			if by_beat:
				words = "A TAP MUTES A BEAT.  ON A BAR'S NUMBER: ALL SILENT.  CLICK: BARS"
		ALL_ID:
			var rule: Vector2i = here.only.get(choosing, Vector2i.ZERO)
			words = "%s ON  %s  IN EVERY SECTION OF THE SONG" % [_title(choosing), rule_words(rule)]
		DONE_ID:
			words = "BACK TO THE TOOLS"
	return words


# --- inside ---


## A tap on a cell, counting bars: the track muted on that bar, or let play
## there (its beats too). A rule on the track becomes plain mutes first.
func _press_bar(track: int, bar: int, slid: bool) -> void:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	if not slid or _painting != track:
		_plain(track)
		_painting = track
		_paint_on = not music.song.sections[index].is_muted(track, bar)
	var here: Section = music.song.sections[index]
	if here.is_muted(track, bar) != _paint_on:
		music.set_bar_mute(index, track, bar, _paint_on)
	if not _paint_on:
		for beat: int in range(bar * BEATS, bar * BEATS + BEATS):
			if here.is_beat_muted(track, beat):
				music.set_beat_mute(index, track, beat, false)


## A tap counting beats: on a cell, the track muted on the beat under the
## pointer, or let play there; on a bar's number, the whole song silent on
## it, or not. A bar kept quiet (by a mute or a rule) becomes four muted
## beats first, so that the beat tapped plays.
func _press_beat(track: int, bar: int) -> void:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	var beat: int = _beat_under(bar)
	if track != Section.WHOLE and music.song.sections[index].silent_on(track, bar):
		_plain(track)
		music.set_bar_mute(index, track, bar, false)
		for each: int in range(bar * BEATS, bar * BEATS + BEATS):
			music.set_beat_mute(index, track, each, true)
	_painting = track
	_paint_on = not music.song.sections[index].is_beat_muted(track, beat)
	_from = beat
	_to = beat
	music.set_beat_mute(index, track, beat, _paint_on)


## The beat of bar `bar` under the pointer, from the section's top (the
## bar's first if the pointer is not on the screen).
func _beat_under(bar: int) -> int:
	var at: Vector2 = _page.knobs.screen_pixel()
	var layout: ArrangeLayout = _page.layout
	if at == Vector2.INF or at.x < layout.cells_x:
		return bar * BEATS
	var along: float = (at.x - layout.cells_x) / maxf(layout.bar_wide, 1.0) - bar
	return bar * BEATS + clampi(floori(along * BEATS), 0, BEATS - 1)


## A track's rule in the chosen section made plain mutes: the bars it kept
## quiet are muted by hand, and the rule goes.
func _plain(track: int) -> void:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	var here: Section = music.song.sections[index]
	if not here.only.has(track):
		return
	var mutes: PackedInt64Array = here.mutes.duplicate()
	mutes[track] = here.heard_mutes(track)
	music.set_only(index, track, Section.EVERY_BAR)
	music.set_mutes(index, mutes)


func _mute_row(track: int) -> void:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	_plain(track)
	var here: Section = music.song.sections[index]
	var bars: int = ArrangePage.bars_of(here)
	var all: int = (1 << bars) - 1 if bars < 64 else -1
	var mutes: PackedInt64Array = here.mutes.duplicate()
	var playing: bool = mutes[track] & all == all
	mutes[track] = 0 if playing else all
	music.set_mutes(index, mutes)
	if playing:
		# Played all through: its beats as well.
		for beat: int in here.muted_beats(track):
			music.set_beat_mute(index, track, beat, false)


func _mute_column(bar: int) -> void:
	var music: SongPlayer = _laptop.music
	var index: int = _page.section()
	var tracks: Array[int] = ArrangeLayout.tracks_of(music.song, index)
	var here: Section = music.song.sections[index]
	var all_muted: bool = tracks.all(func(track: int) -> bool: return here.silent_on(track, bar))
	for track: int in tracks:
		if all_muted and here.only_mutes(track) >> bar & 1 == 1:
			_plain(track)
	here = music.song.sections[index]
	var mutes: PackedInt64Array = here.mutes.duplicate()
	for track: int in tracks:
		if all_muted:
			mutes[track] = mutes[track] & ~(1 << bar)
		else:
			mutes[track] = mutes[track] | (1 << bar)
	music.set_mutes(index, mutes)


## The chooser's WHERE (`where`, or -1 to keep it) and EVERY (`every`, or -1
## to keep it) for its track; how often with nothing chosen yet is the
## first bar of it.
func _rule(where: int, every: int) -> void:
	var music: SongPlayer = _laptop.music
	var here: Section = music.song.sections[_page.section()]
	var now: Vector2i = here.only.get(choosing, Vector2i.ZERO)
	var made: int = where
	if where < 0:
		made = now.x if now.x != Section.EVERY_BAR else Section.FIRST
	music.set_only(_page.section(), choosing, made, every if every >= 0 else now.y)


## The chosen track's rule, from the chosen section, in every section of
## the song.
func _everywhere() -> void:
	var music: SongPlayer = _laptop.music
	var rule: Vector2i = music.song.sections[_page.section()].only.get(choosing, Vector2i.ZERO)
	for index: int in music.song.sections.size():
		if music.song.sections[index].only.get(choosing, Vector2i.ZERO) != rule:
			music.set_only(index, choosing, rule.x, rule.y)


func _says_cell(here: Section, track: int, bar: int) -> String:
	if by_beat:
		var beat: int = _beat_under(bar)
		var muted: bool = here.is_beat_muted(track, beat) or here.silent_on(track, bar)
		var state: String = "MUTED" if muted else "PLAYS"
		if here.is_beat_muted(Section.WHOLE, beat):
			state = "SILENT (ALL OF IT)"
		return (
			"%s  BAR %d BEAT %d  %s:  CLICK, OR DRAG ALONG THE BEATS"
			% [_title(track), bar + 1, beat % BEATS + 1, state]
		)
	var muted: bool = here.silent_on(track, bar)
	var words: String = (
		"%s  BAR %d  %s:  CLICK, OR DRAG ALONG THE ROW"
		% [_title(track), bar + 1, "MUTED" if muted else "PLAYS"]
	)
	if here.only.has(track):
		words = (
			"%s  BAR %d  %s  (ONLY ON %s):  CLICK MAKES IT MUTES"
			% [_title(track), bar + 1, "MUTED" if muted else "PLAYS", rule_words(here.only[track])]
		)
	return words


## What pressing a button of the chooser would make the rule.
func _would_say(spot: ScreenSpot) -> String:
	var here: Section = _laptop.music.song.sections[_page.section()]
	var now: Vector2i = here.only.get(choosing, Vector2i.ZERO)
	if spot.kind == WHERE:
		if spot.index == Section.EVERY_BAR:
			return "EVERY BAR"
		return "ONLY ON " + rule_words(Vector2i(spot.index, now.y))
	var where: int = now.x if now.x != Section.EVERY_BAR else Section.FIRST
	return "ONLY ON " + rule_words(Vector2i(where, spot.index))


func _title(track: int) -> String:
	var song: Song = _laptop.music.song
	if track < 0 or track >= song.tracks.size():
		return ""
	return song.tracks[track].title.to_upper()


## The cell of the row (or the bar's number) a held spot is on, at bar
## `bar`.
func _cell_at(held: ScreenSpot, bar: int) -> GearPart:
	if held.kind == COLUMN:
		return _laptop.part("%s:%d" % [COLUMN, bar])
	return _laptop.part("%s:%d:%d" % [MUTE, held.index, bar])
