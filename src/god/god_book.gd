class_name GodBook
extends RefCounted
## THE LIST of everything the god mode panel can do (iteration 12,
## docs/specs/16-god-mode.md): pages, sections on a page, entries in a
## section (`GodEntry`). The panel (`GodPanel`) is drawn from it and nothing
## else, so a feature shows up in the panel by adding itself here.
##
## HOW A FEATURE ADDS ITSELF: its node joins the group `GodBook.GROUP` (in
## its `_init` or `_ready`) and has a function `god_entries(book)`. `GodMode`
## asks every such node once, as the game starts. In it:
##
##     func god_entries(book: GodBook) -> void:
##         book.page("WORLD")
##         book.section("Gravity")
##         book.choice(&"gravity", "Gravity", GRAVITY_NAMES, get_gravity, set_gravity)
##             .on_action(Controls.GRAVITY_NEXT).back_to(0)
##         book.switch(&"liftoff", "Lift off", is_up, lift)
##         book.slider(&"liftoff.bars", "For how many bars", 2.0, 32.0, bars, set_bars)
##         book.button(&"things.drop", "Drop a thing", drop).called("DROP")
##
## `page` and `section` say where the entries made after them go (a page or a
## section named again is gone back to, so several features share one). An
## entry's id is how tests and tools press it (`god.press(&"liftoff")`,
## `tap=god/liftoff`), so it stays the same when the label changes. What the
## functions are given is in `GodEntry`: a switch reads a bool and is set
## one, a slider a float, a choice the index of an option, a button calls.
##
## A page with hundreds of entries (the tunable numbers) is filled the first
## time it is looked at: `book.later(fill)` after `page`, a function of the
## book that adds its sections and entries.
##
## What every switch, slider and choice was when the book was made is its
## default (`GodEntry.first`, or what `back_to` says): `restore` puts every
## one of them back, which is the panel's "all as it was".

const GROUP: StringName = &"god_entries"
const ASKED: StringName = &"god_entries"

var pages: Array[Page] = []

var _by_id: Dictionary[StringName, GodEntry] = {}
var _page: Page = null
var _section: String = ""


## A page of the panel: its sections in order, each with its entries.
class Page:
	extends RefCounted
	var name: String
	var about: String = ""
	var entries: Array[GodEntry] = []
	## Its sections in the order they were first named, and the ones that
	## start folded away.
	var sections: PackedStringArray = PackedStringArray()
	var folded: Dictionary[String, bool] = {}
	## What each section is, in a line, if it was said.
	var notes: Dictionary[String, String] = {}
	## What fills it the first time it is looked at, if it is not filled as
	## the book is made.
	var fill: Callable = Callable()

	func _init(called: String, says: String) -> void:
		name = called
		about = says


## Asks every node of the group for its entries (`god_entries(book)`).
func gather(tree: SceneTree) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if node.has_method(ASKED):
			node.call(ASKED, self)


# --- adding ---


## The page the entries made from now on go on: a new one, or one named
## before.
func page(called: String, about: String = "") -> Page:
	_page = _page_named(called)
	if _page == null:
		_page = Page.new(called, about)
		pages.append(_page)
	elif not about.is_empty():
		_page.about = about
	_section = ""
	return _page


## The section of that page they go in. `folded`: it starts folded away, its
## heading alone showing. `about`: what it is, in a line, shown while the keys
## are on its heading.
func section(called: String, folded: bool = false, about: String = "") -> void:
	_section = called
	if _page == null:
		return
	if not _page.sections.has(called):
		_page.sections.append(called)
		_page.folded[called] = folded
	if not about.is_empty():
		_page.notes[called] = about


## The page named last is filled the first time it is looked at, by `fill`
## (a function of this book).
func later(fill: Callable) -> void:
	if _page != null:
		_page.fill = fill


## Something that is done when pressed.
func button(id: StringName, label: String, act: Callable) -> GodEntry:
	return _add(GodEntry.new(id, GodEntry.Kind.BUTTON, label, Callable(), act))


## Something that is on or off: `read` returns which, `write` is given it.
func switch(id: StringName, label: String, read: Callable, write: Callable) -> GodEntry:
	return _add(GodEntry.new(id, GodEntry.Kind.SWITCH, label, read, write))


## A number between two ends.
func slider(
	id: StringName, label: String, lowest: float, highest: float, read: Callable, write: Callable
) -> GodEntry:
	var entry: GodEntry = GodEntry.new(id, GodEntry.Kind.SLIDER, label, read, write)
	entry.lowest = lowest
	entry.highest = highest
	return _add(entry)


## One of a few options: `read` returns which (from 0), `write` is given it.
func choice(
	id: StringName, label: String, options: PackedStringArray, read: Callable, write: Callable
) -> GodEntry:
	var entry: GodEntry = GodEntry.new(id, GodEntry.Kind.CHOICE, label, read, write)
	entry.options = options
	return _add(entry)


## Something to read only: `read` returns the words.
func info(id: StringName, label: String, read: Callable) -> GodEntry:
	return _add(GodEntry.new(id, GodEntry.Kind.INFO, label, read, Callable()))


# --- asking ---


## The entry with that id, or null: a page not filled yet is filled to look.
func find(id: StringName) -> GodEntry:
	if not _by_id.has(id):
		fill_all()
	return _by_id.get(id)


## A page by its name (any case), filled; null if there is none.
func page_called(called: String) -> Page:
	var found: Page = _page_named(called)
	if found != null:
		_fill(found)
	return found


## The entries of a page's section, in order (the pinned ones left out).
func entries_in(of_page: Page, of_section: String) -> Array[GodEntry]:
	_fill(of_page)
	var found: Array[GodEntry] = []
	for entry: GodEntry in of_page.entries:
		if entry.section == of_section and not entry.pinned:
			found.append(entry)
	return found


## The entries shown at the foot of every page.
func pinned() -> Array[GodEntry]:
	var found: Array[GodEntry] = []
	for one: Page in pages:
		for entry: GodEntry in one.entries:
			if entry.pinned:
				found.append(entry)
	return found


## Every entry whose name, section, page or id has every word of `words`.
func search(words: String) -> Array[GodEntry]:
	fill_all()
	var found: Array[GodEntry] = []
	var wanted: PackedStringArray = words.to_lower().split(" ", false)
	if wanted.is_empty():
		return found
	for one: Page in pages:
		for entry: GodEntry in one.entries:
			var hay: String = (
				("%s %s %s %s" % [entry.label, entry.section, entry.page, entry.id]).to_lower()
			)
			var all: bool = true
			for word: String in wanted:
				all = all and hay.contains(word)
			if all:
				found.append(entry)
	return found


## How many entries are not their defaults (on a page, or on all of them
## that are filled).
func changed(on: Page = null) -> int:
	var count: int = 0
	for one: Page in pages:
		if on != null and one != on:
			continue
		for entry: GodEntry in one.entries:
			if entry.is_changed():
				count += 1
	return count


## Every switch, slider and choice back to its default: "all as it was"
## (but those set apart, `GodEntry.apart`). How many were changed.
func restore() -> int:
	var count: int = 0
	for one: Page in pages:
		for entry: GodEntry in one.entries:
			if not entry.set_apart and entry.reset():
				count += 1
	for one: Page in pages:
		for entry: GodEntry in one.entries:
			entry.settle()
	return count


## Fills every page that waits to be filled.
func fill_all() -> void:
	for one: Page in pages:
		_fill(one)


func _fill(one: Page) -> void:
	if not one.fill.is_valid():
		return
	var fill: Callable = one.fill
	one.fill = Callable()
	var was_page: Page = _page
	var was_section: String = _section
	_page = one
	_section = ""
	fill.call(self)
	_page = was_page
	_section = was_section


func _page_named(called: String) -> Page:
	for one: Page in pages:
		if one.name.to_lower() == called.to_lower():
			return one
	return null


func _add(entry: GodEntry) -> GodEntry:
	if _page == null:
		page("GOD")
	if _by_id.has(entry.id):
		push_error("god mode: two entries are called %s" % entry.id)
	entry.page = _page.name
	entry.section = _section
	if entry.first == null:
		entry.first = entry.now()
	_page.entries.append(entry)
	_by_id[entry.id] = entry
	return entry
