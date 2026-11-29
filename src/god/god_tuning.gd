class_name GodTuning
extends Node
## The numbers tuned by taste (`Tunables`, docs/desk-mode.md) as sliders in
## the god mode panel: the TUNE page, a section for each of `Tunables`'
## groups (folded away until asked for), a slider for every number (one for
## each part of a range or a list), with the code's default marked on its
## track. A bag of moves is no slider: it is shown as the file writes it.
## The page is filled the first time it is looked at (hundreds of entries).
##
## A slider sets its number at once (`Tunables.set_value`). A number the
## crowd copies when it is made (where the guests stand, how a dance is
## drawn) makes the crowd again once the slider is let go of
## (`Tuner.remake_crowd`): the same guests, from the same seed.
##
## THE SLIDERS AND THE TUNING FILE. The sliders need no `--tune`: they work
## in any game. With `--tune` (the `Tuner` watching `tuning.ini`) both set
## the same numbers and the last one to speak wins: a slider holds until the
## file is saved again (or F5), and then every number is as the file says.
## "Back to default" is the code's default either way. KEEP writes what is
## not its default now to the tuning file (`keep_path`: an old one kept as
## `.bak`), so that `tools/tune.sh diff` says what to bake into the code,
## the same as for numbers found by editing the file.
##
## Without a `Tuner` in the game, leaving the tree puts every number back
## (they are static, and would outlive the game), unless a level is being
## loaded (`GodMode.carried`): then the next game keeps them.

const PAGE: String = "TUNE"
## What KEEP writes at the top of the file.
const HEADER: PackedStringArray = [
	"# f-project's tuning file (docs/desk-mode.md), written by the god mode panel's",
	"# KEEP: every number that was not its default. tools/tune.sh diff says what",
	"# to bake into the code.",
]

## Where KEEP writes: the tuning file, or in a run nobody plays (a screenshot
## run, the tests) a file under `.shots/`.
var keep_path: String = Tuner.FILE
## The game (`Main`), whose crowd is made again.
var game: Node

## A slider changed a number that needs the crowd made again.
var _remake: bool = false
## Something here set a number: they are put back when the game goes.
var _touched: bool = false
var _kept_msec: int = -100000
## `Tunables`' groups by the name of their section, once the page is filled.
var _groups: Dictionary[String, Tunables.Group] = {}


func _init(of: Node) -> void:
	game = of
	add_to_group(GodBook.GROUP)
	if DevCapture.active or DisplayServer.get_name() == "headless":
		keep_path = "res://.shots/god_tuning.ini"


func _exit_tree() -> void:
	if _touched and GodMode.carried.is_empty() and _tuner() == null:
		Tunables.reset()


func god_entries(book: GodBook) -> void:
	book.page(PAGE)
	book.later(_fill)


# --- what others ask ---


## Give one number a value, as a slider does (the toys set a few). The crowd
## is made again by `settle` if that number needs it.
func set_number(section: String, called: String, value: Variant) -> void:
	var report: Tunables.Report = Tunables.set_value(section, called, value)
	for problem: String in report.problems:
		push_error("god mode: %s" % problem)
	_touched = true
	_remake = _remake or report.remake


## A change is over: the crowd is made again if a number changed that needs
## it. Whether it was.
func settle() -> bool:
	if not _remake:
		return false
	_remake = false
	return Tuner.remake_crowd(game)


## Every number back to the code's default.
func reset_all() -> void:
	var report: Tunables.Report = Tunables.apply("")
	_remake = _remake or report.remake
	settle()


## The numbers as they were when the game started ("all as it was"): what
## the tuning file says, with `--tune`; the code's defaults without. Only if
## something here changed one.
func as_started() -> void:
	if not _touched:
		return
	_touched = false
	var tuner: Tuner = _tuner()
	if tuner != null:
		tuner.look(true)
	else:
		reset_all()


## Write every number that is not its default to the tuning file
## (`keep_path`), an old file kept beside it as `.bak`. Whether it was
## written.
func keep() -> bool:
	if FileAccess.file_exists(keep_path):
		DirAccess.copy_absolute(keep_path, keep_path + ".bak")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(keep_path.get_base_dir()))
	var file: FileAccess = FileAccess.open(keep_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(changed_text())
	file.close()
	_kept_msec = Time.get_ticks_msec()
	return true


## The tuning file's text for what is not its default now.
static func changed_text() -> String:
	var lines: PackedStringArray = HEADER.duplicate()
	for group: Tunables.Group in Tunables.groups():
		var changed: PackedStringArray = PackedStringArray()
		for called: StringName in group.names:
			var value: Variant = Tunables.value(group.section, called)
			var bag: bool = group.moves.has(called)
			if Tuning.same(value, group.defaults[called], bag):
				continue
			changed.append("%s = %s" % [called, Tuning.written(value, group.moves.get(called, {}))])
		if changed.is_empty():
			continue
		lines.append("")
		lines.append("[%s]" % group.section)
		lines.append_array(changed)
	return "\n".join(lines) + "\n"


# --- the page ---


func _fill(book: GodBook) -> void:
	book.section("All of them")
	book.info(&"tune.count", "Not their defaults", _count_says)
	book.button(&"tune.crowd", "Make the crowd again", _crowd_again).called("AGAIN").said(
		"The same guests from the same seed, standing and dancing by the numbers of now."
	)
	book.button(&"tune.keep", "Keep them", keep).called("KEEP").shown(_keep_says).said(
		(
			(
				"Writes what is not its default to %s (an old one kept as .bak):"
				+ " tools/tune.sh diff then says what to bake into the code."
			)
			% keep_path.get_file()
		)
	)
	book.button(&"tune.reset", "All numbers back to default", reset_all).called("RESET").said(
		"Every tuned number as the code has it."
	)
	var notes: Dictionary = _notes()
	for group: Tunables.Group in Tunables.groups():
		_groups[group.section] = group
		book.section(group.section, true, group.about)
		for called: StringName in group.names:
			_add(book, group, called, notes.get("%s.%s" % [group.section, called], group.about))


## The entries of one number: a slider for each of its parts, or its words if
## it is a bag of moves.
func _add(book: GodBook, group: Tunables.Group, called: StringName, about: String) -> void:
	var id: String = "tune.%s.%s" % [group.section, called]
	var label: String = String(called).replace("_", " ").replace(".", " ").to_lower().capitalize()
	if group.moves.has(called):
		book.info(StringName(id), label, _written.bind(group.section, String(called))).said(
			about + " (A bag of moves: set it in the tuning file.)"
		)
		return
	var default: Variant = group.defaults[called]
	var parts: Array = _parts(default)
	var ends: Vector2 = Tunables.range_of(group.section, String(called))
	var whole: bool = _is_whole(default)
	for part: int in parts.size():
		var part_id: StringName = StringName(id if parts.size() == 1 else "%s.%d" % [id, part])
		var entry: GodEntry = book.slider(
			part_id,
			label if parts.size() == 1 else "%s  %d" % [label, part + 1],
			minf(ends.x, float(parts[part])),
			maxf(ends.y, float(parts[part])),
			_part.bind(group.section, String(called), part),
			_set_part.bind(group.section, String(called), part)
		)
		entry.back_to(float(parts[part])).after(settle).said(about).apart()
		if whole:
			entry.stepped(1.0)


## A part of a number as it is now. A class's own numbers are read where
## the code has them: the panel asks for every one in sight every frame, and
## `Tunables` looks one up by its name.
func _part(section: String, called: String, part: int) -> float:
	var group: Tunables.Group = _groups.get(section)
	if group != null and group.kind == Tunables.Kind.NUMBERS:
		return float(_parts(group.code.get(called))[part])
	return float(_parts(Tunables.value(section, called))[part])


func _set_part(to: float, section: String, called: String, part: int) -> void:
	var value: Variant = Tunables.value(section, called)
	if value is float:
		value = to
	elif value is int:
		value = roundi(to)
	elif _is_whole(value):
		value[part] = roundi(to)
	else:
		value[part] = to
	set_number(section, called, value)


func _written(section: String, called: String) -> String:
	var group: Tunables.Group = Tunables.group_called(section)
	return Tuning.written(Tunables.value(section, called), group.moves.get(StringName(called), {}))


func _crowd_again() -> void:
	Tuner.remake_crowd(game)


func _count_says() -> String:
	var count: int = Tunables.tuned()
	return "%d number%s" % [count, "" if count == 1 else "s"]


func _keep_says() -> String:
	return "written" if Time.get_ticks_msec() - _kept_msec < 3000 else ""


## The game's `Tuner` (it has one with `--tune`), or null.
func _tuner() -> Tuner:
	for child: Node in game.get_children():
		if child is Tuner:
			return child
	return null


## The numbers a value is made of, in order.
static func _parts(value: Variant) -> Array:
	if value is float or value is int:
		return [value]
	if Tuning.is_list(value):
		return Array(value)
	match typeof(value):
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [value[0], value[1]]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [value[0], value[1], value[2]]
		TYPE_VECTOR4, TYPE_VECTOR4I:
			return [value[0], value[1], value[2], value[3]]
	return []


static func _is_whole(value: Variant) -> bool:
	match typeof(value):
		TYPE_INT, TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			return true
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return true
		TYPE_ARRAY:
			return (value as Array).get_typed_builtin() == TYPE_INT
	return false


## What the code says of each number, by `Section.NAME`: the comment above
## it, read from the tuning file as `Tunables` writes it fresh (a number with
## no comment of its own is told by the one before it).
static func _notes() -> Dictionary:
	var notes: Dictionary = {}
	var section: String = ""
	var said: PackedStringArray = PackedStringArray()
	var last: String = ""
	for raw: String in Tunables.fresh_text().split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			section = line.substr(1, line.length() - 2)
			said = PackedStringArray()
			last = ""
		elif line.is_empty():
			said = PackedStringArray()
		elif line.begins_with("# default:") or line.begins_with("# ---"):
			continue
		elif line.begins_with("#"):
			said.append(line.trim_prefix("#").strip_edges())
		elif line.contains("=") and not section.is_empty():
			if not said.is_empty():
				last = " ".join(said)
				said = PackedStringArray()
			if not last.is_empty():
				notes["%s.%s" % [section, line.get_slice("=", 0).strip_edges()]] = last
	return notes
