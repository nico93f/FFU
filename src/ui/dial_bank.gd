class_name DialBank
extends RefCounted
## What the groovebox's row of eight encoders is turning: every parameter the
## engine describes, laid out in pages. One set of pages for each track and
## one for the whole song (the master).
##
## The pages are built from `Music.describe()` and nothing else, so a
## parameter added to the engine gets an encoder without any work here.
## Parameters of the same group stay together; two small groups share a page
## and a group too big for one page is split evenly.

const SLOTS: int = 8
## For `page_on_button`: a button with no page, and the button that brings
## the next lot of pages when there are more pages than buttons.
const NO_PAGE: int = -1
const MORE: int = -2


## One page: up to eight dials, and what to call it on its button.
class Page:
	var title: String = ""
	var dials: Array[Dial] = []


## Whether the encoders are on the whole song instead of the selected track.
var master: bool = false

## Pages by what they are for: a track index, or `Music.GLOBAL`.
var _pages: Dictionary[int, Array] = {}
## The page each of those was left on.
var _shown: Dictionary[int, int] = {}


func _init() -> void:
	var described: Dictionary = Music.describe()
	_pages[Music.GLOBAL] = build(described["globals"], Music.GLOBAL)
	for track: Dictionary in described["tracks"]:
		_pages[track["index"]] = build(track["params"], track["index"])


## Lays parameter descriptions out in pages of dials for `track`, turning
## the parameters of `plays` (`Music` if none is given).
static func build(params: Array, track: int, plays: SongPlayer = null) -> Array[Page]:
	# Parameters by group, groups in the order they first appear.
	var groups: Dictionary[String, Array] = {}
	for info: Dictionary in params:
		if not groups.has(info["group"]):
			groups[info["group"]] = []
		groups[info["group"]].append(ParamDial.new(info, track, plays))
	var pages: Array[Page] = []
	var page: Page = null
	var groups_on_page: int = 0
	for group: String in groups:
		var dials: Array = groups[group]
		var parts: int = ceili(dials.size() / float(SLOTS))
		var per_part: int = ceili(dials.size() / float(parts))
		for part: int in parts:
			var chunk: Array = dials.slice(part * per_part, (part + 1) * per_part)
			if page == null or page.dials.size() + chunk.size() > SLOTS or groups_on_page == 2:
				page = Page.new()
				pages.append(page)
				groups_on_page = 0
			groups_on_page += 1
			# A group over two pages is "OSC A" and "OSC B".
			var name: String = group.to_upper()
			if parts > 1:
				name += " " + String.chr(65 + part)
			page.title = name if page.title.is_empty() else "%s/%s" % [page.title, name]
			page.dials.append_array(chunk)
	return pages


## What the encoders are on: a track index, or `Music.GLOBAL`.
func target() -> int:
	return Music.GLOBAL if master else Music.selected


func pages() -> Array[Page]:
	var found: Array[Page] = []
	found.assign(_pages[target()])
	return found


## Which page is showing.
func page_index() -> int:
	return clampi(_shown.get(target(), 0), 0, _pages[target()].size() - 1)


func page() -> Page:
	return _pages[target()][page_index()]


func show_page(index: int) -> void:
	_shown[target()] = clampi(index, 0, _pages[target()].size() - 1)


## The dial under an encoder, or null if the page leaves that one free.
func dial(slot: int) -> Dial:
	var dials: Array[Dial] = page().dials
	return dials[slot] if slot >= 0 and slot < dials.size() else null


## The page a button under the display stands for: a page index, `NO_PAGE`,
## or `MORE`. With eight pages or fewer each has its own button. With more,
## the last button brings the next seven.
func page_on_button(button: int) -> int:
	var count: int = _pages[target()].size()
	if count <= SLOTS:
		return button if button < count else NO_PAGE
	if button == SLOTS - 1:
		return MORE
	var first: int = page_index() - page_index() % (SLOTS - 1)
	return first + button if first + button < count else NO_PAGE


func press_button(button: int) -> void:
	var wanted: int = page_on_button(button)
	if wanted == MORE:
		var next: int = page_index() - page_index() % (SLOTS - 1) + SLOTS - 1
		show_page(next if next < _pages[target()].size() else 0)
	elif wanted != NO_PAGE:
		show_page(wanted)
