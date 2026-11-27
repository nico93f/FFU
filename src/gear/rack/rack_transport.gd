class_name RackTransport
extends Node
## How the rack plays the party's song (iteration 5, package F). It plays by
## pouring: at the start of each section, exactly on its bar line, what that
## section has written for each row is handed over to the party's
## instruments in one handover (`CartridgeSlot.pour_together`, package A's
## `hand_over` with `restart`), so that every instrument shows what plays and
## can be played on top. What the player changes on an instrument lasts
## until the rack moves on to something else for it.
##
## Three ways of handing over:
## - **Launching a section** (PLAY starts the first, a section's button that
##   one): every row as written there, poured afresh, on the next bar line
##   (at once if the song is stopped, which then starts it).
## - **Moving on** at the end of a section to the next (and after the last
##   one with anything in it, back to the first): only the rows whose part
##   changes. A row that carries on is not handed over, so what the player
##   did to it stays. Every section starts the song's loops from their top.
## - **A change to the section playing** (a cartridge slammed in or pulled
##   out, a stop pressed): that row, on the next bar line, without starting
##   anything again; in the last bar or so of a section, from the next
##   section's bar line instead (if it carries on there).
##
## One handover of the rack's is on its way at a time. One that has not
## started landing is called off and asked again when what it brings has
## changed, if there is time.
##
## Bars are counted as `SongPlayer.bar_count` counts them, the song's own
## time, so the laptop's slowdown and tape stop slow and stop the sections
## too. Letting go of the spin-back starts the song again from the top
## (`dropping`): the rack plays the section it was in again from its top.
## Loading another song (N, the booth's LOAD) or stopping the song anywhere
## else lets the rack go: it stops arranging, and the instruments keep what
## they have.

## A section began, as heard: `column`, on bar `bar` (counted like
## `SongPlayer.bar_count`).
signal moved_on(column: int, bar: int)

enum Way { LAUNCH, MOVE, LIVE }

## This far into a bar or later (as heard), a handover asked for the next bar
## line could be too late, and is asked for the one after.
const LATE: float = 0.75
## A handover on its way is called off and asked again only with at least
## this much of a bar left before it lands.
const REPLAN_BEFORE: float = 0.25


## A handover of the rack's on its way.
class Flight:
	var id: int = -1
	var way: Way = Way.LIVE
	## The section it begins (launching, moving on), or the one playing.
	var column: int = -1
	var bar: int = -1
	## What it brings each row it changes: a cartridge, or null for silence.
	var parts: Dictionary[int, Cartridge] = {}


## The song player it arranges: the party's.
var music: SongPlayer
## The arrangement it plays.
var song: RackSong
## Whether the rack is arranging the song.
var playing: bool = false
## The section heard playing, or -1 before the first has landed.
var column: int = -1
## The bar it began on, counted like `SongPlayer.bar_count`.
var began: int = 0
## The section playing goes round again instead of moving on.
var looping: bool = false
## A section asked for (by its button) until it lands, or -1.
var wanted: int = -1
## The handover on its way, or null.
var flight: Flight = null
## What each row plays as the rack put it there: a cartridge, or null for
## silence. A row it has not put anything in is not in it.
var parts: Dictionary[int, Cartridge] = {}
## When PLAY was last refused (nothing in the rack), as
## `Time.get_ticks_msec`.
var refused_at: int = -1000000

var _slot: CartridgeSlot
## The song was just started again from its top (the spin-back), and the
## bars `music` reports are still the old ones until it is heard.
var _restarting: bool = false
var _bar_before: int = 0


func _init(plays: SongPlayer, arranged: RackSong) -> void:
	music = plays
	song = arranged
	_slot = CartridgeSlot.new(plays)


func _ready() -> void:
	music.handed_over.connect(_on_handed_over)
	music.song_loaded.connect(_on_song_loaded)


func _exit_tree() -> void:
	if music.handed_over.is_connected(_on_handed_over):
		music.handed_over.disconnect(_on_handed_over)
		music.song_loaded.disconnect(_on_song_loaded)


func _process(_delta: float) -> void:
	if not playing:
		return
	if not music.playing:
		# Stopped from somewhere else (the booth, an instrument): the rack lets
		# go, and what is on its way lands with the stop.
		playing = false
		wanted = -1
		return
	if _restarting:
		if music.bar_count >= _bar_before and _bar_before > 0:
			return
		_restarting = false
	if column >= 0 and music.bar_count < began:
		began = 0
	if flight != null:
		_reconsider()
	else:
		_ask()


## Nothing is on its way: ask for whatever comes next, if anything does.
func _ask() -> void:
	if wanted >= 0:
		_send(Way.LAUNCH, wanted, _next_line())
		return
	if column < 0:
		return
	var end: int = began + song.bars[column]
	if music.bar_count >= end - 1:
		_send(Way.MOVE, _after(), end)
		return
	var line: int = _next_line()
	if line <= end - 1:
		_send(Way.LIVE, column, line)


# --- what the rack's buttons do ---


## Play the song from its first section. False, doing nothing, if there is
## no cartridge in the rack.
func play() -> bool:
	return launch(0)


## Play the song from a section, as written there: on the next bar line if
## the party's song is playing (the section's light blinks until then), at
## once if it is not, which starts it. False if the rack holds no cartridge.
func launch(at: int) -> bool:
	if not song.has_cartridges():
		refused_at = Time.get_ticks_msec()
		return false
	playing = true
	wanted = at
	if flight != null and music.cancel_hand_over(flight.id):
		flight = null
	if not music.playing and flight == null:
		_send(Way.LAUNCH, at, SongPlayer.NEXT_BAR)
		music.set_playing(true)
	return true


## Stop the song. The instruments keep what they were last poured.
func stop() -> void:
	if flight != null and music.cancel_hand_over(flight.id):
		flight = null
	playing = false
	wanted = -1
	music.set_playing(false)


## PLAY: start if stopped, stop if playing.
func toggle() -> void:
	if playing:
		stop()
	else:
		play()


## The spin-back has been let go of and the song starts again from its top:
## the section that was playing plays again from its top, so what was on its
## way to the next one is called off (if it is landing already, the next one
## drops in instead).
func dropping() -> void:
	if not playing:
		return
	if flight != null and flight.way != Way.LAUNCH and music.cancel_hand_over(flight.id):
		flight = null
	_restarting = true
	_bar_before = music.bar_count
	began = 0


# --- what the lights ask ---


## The section that comes next on a bar line soon: one asked for, or the
## one the handover on its way begins. -1 if none.
func coming() -> int:
	if wanted >= 0:
		return wanted
	if flight != null and flight.way != Way.LIVE and flight.column != column:
		return flight.column
	return -1


## Which bar of the section playing is heard, from 0. -1 if none plays.
func bar_in_section() -> int:
	if not playing or column < 0:
		return -1
	return clampi(music.bar_count - began, 0, song.bars[column] - 1)


## How far through the section playing the song is, 0 to 1.
func progress() -> float:
	if bar_in_section() < 0:
		return 0.0
	return clampf((bar_in_section() + music.bar_phase) / song.bars[column], 0.0, 1.0)


## The rows whose part changes on the next bar line in the section playing.
func changing() -> Array[int]:
	var rows: Array[int] = []
	if flight != null and flight.way == Way.LIVE:
		rows.assign(flight.parts.keys())
	return rows


# --- handing over ---


## The section after the one playing: itself while it loops.
func _after() -> int:
	return column if looping else song.next_after(column)


## The first bar line a handover asked for now is sure to make.
func _next_line() -> int:
	return music.bar_count + (1 if music.bar_phase < LATE else 2)


## What a handover would bring: for a launch every row as written in that
## section; otherwise the rows whose part there is not what they play.
func _plan(way: Way, at: int) -> Dictionary[int, Cartridge]:
	var planned: Dictionary[int, Cartridge] = {}
	for row: int in RackSong.ROWS.size():
		var thing: CartridgeThing = song.written(row, at)
		var part: Cartridge = thing.cartridge if thing != null else null
		if way == Way.LAUNCH or not parts.has(row) or parts[row] != part:
			planned[row] = part
	return planned


## Ask for a handover. False if there was nothing to hand over, or its
## tracks are on their way in another (an instrument's slot): it is asked
## again next frame.
func _send(way: Way, at: int, bar: int) -> bool:
	var planned: Dictionary[int, Cartridge] = _plan(way, at)
	if way == Way.LIVE and planned.is_empty():
		return false
	var cartridges: Array[Cartridge] = []
	var silenced: Array[int] = []
	for row: int in planned:
		var tracks: Array[int] = RackSong.tracks_of(row, music.song)
		for track: int in tracks:
			if music.is_handing_over(track):
				return false
		if planned[row] != null:
			cartridges.append(planned[row])
		else:
			silenced.append_array(tracks)
	var id: int = _slot.pour_together(cartridges, silenced, bar, way != Way.LIVE)
	if id < 0:
		return false
	flight = Flight.new()
	flight.id = id
	flight.way = way
	flight.column = at
	flight.bar = bar
	flight.parts = planned
	return true


## A handover on its way that no longer brings what it should, or a section
## asked for meanwhile: called off, if it can be in time, to be asked again.
func _reconsider() -> void:
	if wanted >= 0:
		if not (flight.way == Way.LAUNCH and flight.column == wanted):
			if music.cancel_hand_over(flight.id):
				flight = null
		return
	if flight.way == Way.LAUNCH or column < 0:
		return
	if flight.bar - music.bar_count - music.bar_phase < REPLAN_BEFORE:
		return
	var at: int = column
	var bar: int = flight.bar
	if flight.way == Way.MOVE:
		at = _after()
		bar = began + song.bars[column]
	var planned: Dictionary[int, Cartridge] = _plan(flight.way, at)
	if at == flight.column and bar == flight.bar and planned == flight.parts:
		return
	if music.cancel_hand_over(flight.id):
		flight = null


func _on_handed_over(id: int, bar: int) -> void:
	if flight == null or id != flight.id:
		return
	var landed: Flight = flight
	flight = null
	for row: int in landed.parts:
		parts[row] = landed.parts[row]
	if landed.way == Way.LIVE:
		return
	column = landed.column
	began = maxi(bar, 0)
	if landed.way == Way.LAUNCH and wanted == landed.column:
		wanted = -1
	moved_on.emit(column, began)


## Another song: everything that was on its way is forgotten, and the rack
## lets go.
func _on_song_loaded() -> void:
	playing = false
	flight = null
	wanted = -1
	column = -1
	began = 0
	parts.clear()
	_restarting = false
