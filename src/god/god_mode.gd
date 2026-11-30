class_name GodMode
extends Node
## The god mode (iteration 12, docs/specs/16-god-mode.md): one panel for
## playing god in the playground, in place of lines of floating keys. It is
## `main.god`. Tab (`Controls.GOD_MODE`) opens and closes it from anywhere
## on foot; Esc closes it too. The game goes on while it is up: the music,
## the crowd, the player (WASD still walks, a drag with the right button
## still looks about, F and R are still the hands, every key of the sandbox
## and the laptop's effects still work); only the pointer is the panel's,
## and the keys the panel uses (`GodPanel.key`: the arrows, Enter, Backspace,
## comma and full stop, slash). At a piece of gear it is out of the way: Tab
## is the gear's there, and focusing on gear closes it.
##
## What is in it is `book` (`GodBook`): every node of this game in the group
## `GodBook.GROUP` is asked for its entries once, as the game starts (see
## the top of `god_book.gd` for how a feature adds itself). The pages and
## their sections stand in the order of `CONTENTS`; a page or a section that
## is not there comes after. The numbers tuned by taste (`GodTuning`), the
## toys (`GodToys`) and the glitches (`Glitches`) are this node's children.
##
## From code, tests and tools: `press(id)`, `set_value(id, value)`,
## `value(id)`, `says(id)`; `tap=god/ID` in `tools/shot.sh` (`GodPanel`);
## `--god=open` (or `open:GLITCH`) on the command line starts with it up.
##
## A game that never opens it is as before: the book is a list of functions,
## the panel is hidden and does not process, and neither does this.

const OPTION: String = "--god="
## The pages, each with its sections, in the panel's order.
const CONTENTS: Array[Array] = [
	["THINGS", "Things to throw about, and cartridges.", ["Things", "Cartridges"]],
	["GUESTS", "The crowd: who is in the room and what they do.", ["The crowd", "Tricks"]],
	[
		"WORLD",
		"Gravity, light, time and the place itself.",
		["Gravity", "The hall's light", "Time", "The screen", "What it costs", "The place"]
	],
	["MUSIC", "The party's song and the laptop's effects.", ["The song", "The laptop's effects"]],
	["GLITCH", "Break the world on purpose. The music is never touched.", ["The trip", "Glitches"]],
	["TUNE", "The numbers tuned by taste (docs/desk-mode.md).", []],
]
const ALL_BACK: StringName = &"god.all_back"
## The room the tuner's line takes over the frame rate (`Tuner`).
const TUNER_LINE: float = 40.0

## What a game about to take this one's place (`load_level`) is handed: the
## page the panel was on, and that the numbers tuned stay as they are.
static var carried: Dictionary = {}

## The game (`Main`).
var game: Node
var book: GodBook = GodBook.new()
var panel: GodPanel
var tuning: GodTuning
var toys: GodToys
var glitches: Glitches

## The levels there are, by name, and which the choice is on; the studios
## (iteration 18, package F1), and which that choice is on.
var _levels: PackedStringArray = PackedStringArray()
var _level: int = 0
var _studios: PackedStringArray = PackedStringArray()
var _studio: int = 0
var _mouse_was: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _init(of: Node) -> void:
	game = of
	add_to_group(GodBook.GROUP)
	tuning = GodTuning.new(of)
	add_child(tuning)
	toys = GodToys.new(of, tuning)
	add_child(toys)
	glitches = Glitches.new(of)
	add_child(glitches)


func _ready() -> void:
	set_process(false)
	for entry: Array in CONTENTS:
		book.page(entry[0], entry[1])
		for section: String in entry[2]:
			book.section(section)
	# Only this game's nodes: between two games in one process (the tests, a
	# level being loaded) the old one is still there for a frame.
	for node: Node in get_tree().get_nodes_in_group(GodBook.GROUP):
		if (node == game or game.is_ancestor_of(node)) and node.has_method(GodBook.ASKED):
			node.call(GodBook.ASKED, book)
	panel = GodPanel.new(book)
	# With `--tune` the tuner's line stands in the bottom right corner too.
	for child: Node in game.get_children():
		if child is Tuner:
			panel.below = GodPanel.BELOW + TUNER_LINE
	var hud: Hud = game.get("hud")
	if hud != null:
		hud.add_child(panel)
	else:
		add_child(panel)
	var wanted: String = String(carried.get("page", ""))
	var up: bool = carried.has("page")
	carried = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(OPTION + "open"):
			up = true
			wanted = arg.trim_prefix(OPTION + "open").trim_prefix(":")
	if up:
		open(wanted)


func _exit_tree() -> void:
	if is_open():
		close()


func _process(_delta: float) -> void:
	# Out of the way at gear, and gone with everything else on F1.
	if is_open() and (game.get("focused") != null or not panel.is_visible_in_tree()):
		close()


## Tab, and the panel's keys while it is up: in `_input`, before whatever
## else would take them.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.GOD_MODE):
		if is_open():
			close()
		elif may_open():
			open()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not is_open() or _list_is_up():
		return
	if panel.key(key):
		_swallow(key)
	elif key.pressed and not key.echo and key.is_action(Controls.CANCEL, true):
		close()
		get_viewport().set_input_as_handled()


## Its own entries: the pinned ones, and the place.
func god_entries(to: GodBook) -> void:
	to.page("WORLD")
	to.section("The place")
	_levels = level_names()
	_level = maxi(_levels.find(_level_now()), 0)
	to.choice(&"level", "Level", _levels, _level_chosen, _choose_level).stays().said(
		"Which place: the game's own levels, and yours. LOAD takes you there."
	)
	to.button(&"level.load", "Go there", _load_chosen).called("LOAD").shown(_level_says).said(
		(
			"Builds the game again in that place. The party's song plays on; the studio's"
			+ " song, the guests and what lay about are new."
		)
	)
	# Another studio behind the hall's wall, the studio's song taken along
	# (iteration 18, package F1: `StudioSwap`).
	_studios = Level.studio_names()
	_studio = maxi(_studios.find(_studio_now()), 0)
	to.choice(&"level.studio", "Studio", _studios, _studio_chosen, _choose_studio).stays().said(
		"Which studio this place opens onto: the game's own studios, and yours."
	)
	(
		to
		. button(&"level.studio.load", "Swap the studio", _swap_chosen)
		. called("SWAP")
		. shown(_studio_says)
		. said(
			(
				"Builds the game again with that studio, you inside its door. The studio's song"
				+ " comes along; the party's song and the guests stay."
			)
		)
	)
	to.info(&"level.studio.parts", "The studio's song", _parts_says).said(
		"Each part on the instrument here that plays its track; one with none here plays on."
	)
	to.button(ALL_BACK, "All as it was", all_as_it_was).pin().said(
		"Every switch, slider and choice of this panel back to how the game started."
	)


# --- what others ask ---


func is_open() -> bool:
	return panel != null and panel.showing


## Whether Tab would open it now: on foot, with nothing else over the game.
func may_open() -> bool:
	var hud: Hud = game.get("hud")
	return game.get("focused") == null and not _list_is_up() and (hud == null or hud.visible)


func open(on_page: String = "") -> void:
	if panel == null or is_open():
		return
	_mouse_was = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.open(on_page)
	set_process(true)


func close() -> void:
	if not is_open():
		return
	panel.close()
	set_process(false)
	var on_foot: bool = game.get("focused") == null
	if _mouse_was == Input.MOUSE_MODE_CAPTURED and on_foot and not DevCapture.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What the hint line says of it, on foot.
func hint() -> String:
	return "%s  god mode" % GodEntry.key_of(Controls.GOD_MODE)


## Press an entry by its id, as a click on it does: a button does its thing,
## a switch flips, a choice moves on. Whether it could.
func press(id: StringName) -> bool:
	var entry: GodEntry = book.find(id)
	if entry == null or not entry.press():
		return false
	entry.settle()
	return true


## Set an entry by its id: a switch on or off, a slider's number, which of a
## choice's options. Whether it could.
func set_value(id: StringName, value: Variant) -> bool:
	var entry: GodEntry = book.find(id)
	if entry == null or not entry.set_to(value):
		return false
	entry.settle()
	return true


## What an entry is now (null for a button, or if there is none).
func value(id: StringName) -> Variant:
	var entry: GodEntry = book.find(id)
	return entry.now() if entry != null else null


## An entry as its row says it, in a line: its name, its value as words,
## its key, and why it cannot be used if it cannot. "" if there is none.
func says(id: StringName) -> String:
	var entry: GodEntry = book.find(id)
	if entry == null:
		return ""
	var said: String = "%s: %s" % [entry.label, entry.text()]
	if not entry.key.is_empty():
		said += "  [%s]" % entry.key
	var why: String = entry.blocked()
	return said if why.is_empty() else "%s  (%s)" % [said, why]


## Everything the panel changed back as it was when the game started: every
## switch, slider and choice at its default (the glitches and the toys off,
## the effects let go of), the numbers tuned by its sliders as they started
## (the tuning file's with `--tune`, the code's without; the crowd made
## again if that takes it), and then what H does (`Sandbox.put_back`). How
## many entries were changed.
func all_as_it_was() -> int:
	var count: int = book.restore()
	tuning.as_started()
	var sandbox: Sandbox = game.get("sandbox")
	if sandbox != null:
		sandbox.put_back()
	return count


## The levels there are: the game's own, the user's, a player's.
static func level_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for folder: String in [Level.GAME_DIR, Level.OWN_DIR, Level.PLAYER_DIR]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			var called: String = file.get_basename()
			if file.get_extension() == "json" and not names.has(called):
				names.append(called)
	return names


## Build the game again in another level, in place of this one: a new game
## (this one's scene) with that level takes its place under the same parent
## at the end of the frame, and this one is freed. `Music` is not part of a
## game, so the party's song plays on; everything else is new. Whether there
## is such a level (and a scene to make the game from).
##
## With a studio given (iteration 18, package F1: a studio's name, as a
## club's studio piece names one), the level opens onto that studio, and the
## studio's song goes across into it (`StudioSwap`); `called` empty is the
## level the game is in, its guests kept.
func load_level(called: String, studio: String = "") -> bool:
	var level: Level = game.get("level") if called.is_empty() else Level.named(called)
	if level == null or game.scene_file_path.is_empty() or game.get_parent() == null:
		return false
	var swap: StudioSwap = null
	if not studio.is_empty():
		var room: Level = Level.studio_named(studio)
		if room == null:
			return false
		swap = StudioSwap.new(room)
	carried = {"page": panel.page_name() if is_open() else ""}
	if not is_open():
		carried = {"quiet": true}
	_swap.call_deferred(level, swap)
	return true


func _swap(level: Level, studio: StudioSwap) -> void:
	var scene: PackedScene = load(game.scene_file_path)
	var parent: Node = game.get_parent()
	var tree: SceneTree = get_tree()
	if scene == null or parent == null or tree == null:
		carried = {}
		return
	if is_open():
		close()
	var fresh: Node = scene.instantiate()
	fresh.set("level", level)
	if studio != null:
		studio.take(game, level == game.get("level"))
		studio.prepare(fresh)
	var at: int = game.get_index()
	var was_current: bool = tree.current_scene == game
	var old: Node = game
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(fresh)
	parent.move_child(fresh, at)
	if was_current:
		tree.current_scene = fresh
	if studio != null:
		studio.hand_over(fresh)


func _level_chosen() -> int:
	return _level


func _choose_level(index: int) -> void:
	_level = index


func _load_chosen() -> void:
	if _level < _levels.size():
		load_level(_levels[_level])


func _level_says() -> String:
	return "now: %s" % _level_now()


func _level_now() -> String:
	var level: Level = game.get("level")
	return level.path.get_file().get_basename() if level != null else ""


func _studio_chosen() -> int:
	return _studio


func _choose_studio(index: int) -> void:
	_studio = index


func _swap_chosen() -> void:
	if _studio < _studios.size():
		load_level("", _studios[_studio])


func _studio_says() -> String:
	return "now: %s" % _studio_now()


## The studio the game has, by its file's name ("" if none).
func _studio_now() -> String:
	var studio: Studio = game.get("studio")
	if studio == null or studio.level == null:
		return ""
	return studio.level.path.get_file().get_basename()


func _parts_says() -> String:
	var studio: Studio = game.get("studio")
	return StudioSwap.said(studio) if studio != null else ""


func _list_is_up() -> bool:
	var picker: SongPicker = game.get("picker")
	return picker != null and picker.showing


## A key the panel took is nobody else's: not as an event, nor as an action
## something polls. The arrows are also "walk" (`Controls`), so that action
## is let go of, unless its other key (W, A, S or D) is down as well.
func _swallow(event: InputEventKey) -> void:
	get_viewport().set_input_as_handled()
	if not event.pressed:
		return
	for action: StringName in InputMap.get_actions():
		if not event.is_action(action, true) or not Input.is_action_pressed(action):
			continue
		var other_down: bool = false
		for bound: InputEvent in InputMap.action_get_events(action):
			var other: InputEventKey = bound as InputEventKey
			if other == null or other.physical_keycode == event.physical_keycode:
				continue
			other_down = other_down or Input.is_physical_key_pressed(other.physical_keycode)
		if not other_down:
			Input.action_release(action)
