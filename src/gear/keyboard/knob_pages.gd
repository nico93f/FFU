class_name KnobPages
extends RefCounted
## What a row of eight knobs is turning: every parameter the engine describes
## for a track, laid out in pages, with the page each track was left on.
##
## The pages come from the engine's description (`describe()` of the song
## player the knobs turn) through `DialBank.build`, so a parameter added to
## the engine gets a knob without any work here. A synth track's pages are
## its sections, as the SHAPE page of the big screen lays them out (since
## iteration 15's package D: `SynthSections.panel_pages`), and the mix.

const SLOTS: int = DialBank.SLOTS

## The song player whose parameters the knobs turn.
var music: SongPlayer

## Pages by track index, built when first asked for.
var _pages: Dictionary[int, Array] = {}
## The page each track was left on.
var _shown: Dictionary[int, int] = {}


func _init(plays: SongPlayer) -> void:
	music = plays


func pages(track: int) -> Array[DialBank.Page]:
	if not _pages.has(track):
		var described: Array = music.describe()["tracks"][track]["params"]
		if music.song.tracks[track].kind == Track.SYNTH and SynthSections.fits(described):
			_pages[track] = SynthSections.panel_pages(described, track, music)
		else:
			_pages[track] = DialBank.build(described, track, music)
	var found: Array[DialBank.Page] = []
	found.assign(_pages[track])
	return found


## Which page of a track is showing.
func index(track: int) -> int:
	return clampi(_shown.get(track, 0), 0, pages(track).size() - 1)


func page(track: int) -> DialBank.Page:
	return pages(track)[index(track)]


func show_page(track: int, wanted: int) -> void:
	_shown[track] = clampi(wanted, 0, pages(track).size() - 1)


## To the next page, or the previous one: round the ends.
func turn(track: int, by: int) -> void:
	_shown[track] = posmod(index(track) + by, pages(track).size())


## What the knob in a slot turns, or null if the page leaves that one free.
func dial(track: int, slot: int) -> Dial:
	var dials: Array[Dial] = page(track).dials
	return dials[slot] if slot >= 0 and slot < dials.size() else null


## The page and the slot of a parameter by its name, as (page, slot), or
## (-1, -1).
func find(track: int, param: String) -> Vector2i:
	var all: Array[DialBank.Page] = pages(track)
	for at_page: int in all.size():
		for slot: int in all[at_page].dials.size():
			if (all[at_page].dials[slot] as ParamDial).name == param:
				return Vector2i(at_page, slot)
	return Vector2i(-1, -1)
