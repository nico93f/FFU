class_name Tuner
extends CanvasLayer
## Live tuning, at the desk (docs/desk-mode.md): with `--tune` on the command
## line (`tools/play.sh --tune`), the numbers in the tuning file (`FILE`,
## plain text, kept out of git) are the game's while it runs. The file is
## looked at a few times a second (`LOOK_EVERY`: when it was saved, then
## what it says), and a change is applied at once (`Tunables.apply`) and
## said in the bottom right corner (`note`), with every line it could not use
## and why. F5 reads it again by hand, F6 makes the crowd again (the same
## guests, from the same seed: what the numbers of where guests stand and of
## how a dance is drawn need, and what saving one of those does by itself).
## A missing file is written, every number at its default.
##
## Only `wanted` makes one, and only for `--tune`: tests, screenshot runs,
## clips, benches and an exported game never read the file. The numbers are
## applied once as it is made (before the room and its guests are), and
## again as it joins the game (`join`, for the room's own lights). Taken out
## of the game, it puts every number back.

const OPTION: String = "--tune"
const FILE: String = "res://tuning.ini"
## How often the file is looked at (seconds), how long a note stays up, and
## the most changes it lists.
const LOOK_EVERY: float = 0.25
const NOTE_FOR: float = 8.0
const NOTE_LINES: int = 10
const RELOAD_KEY: Key = KEY_F5
const REMAKE_KEY: Key = KEY_F6
## Over the HUD (`Hud.LAYER`).
const LAYER: int = 11
const FONT_SIZE: int = 16
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.92)
const PROBLEM_COLOR: Color = Color(1.0, 0.66, 0.3)
const PLATE_COLOR: Color = Color(0.04, 0.03, 0.08, 0.78)
const MADE_AGAIN: String = "THE CROWD WAS MADE AGAIN (the same guests)"

## The tuning file.
var path: String
## The game it tunes (`Main`): its room's crowd is made again when asked,
## and the note hides with the HUD (F1).
var game: Node = null
## What the note says now (empty once it has faded), and the lines of the
## file it could not use, for a test to read.
var note: PackedStringArray = PackedStringArray()
var problems: PackedStringArray = PackedStringArray()

var _text: String = ""
var _modified: int = -1
var _wait: float = 0.0
var _shown: float = 0.0
var _tuned: int = 0
var _column: VBoxContainer = null
var _note: Label
var _problems: Label
var _corner: Label


## A tuner for the tuning file the command line asks for (`--tune`, or
## `--tune=PATH`), the numbers applied; null without it, and always in an
## exported game.
static func wanted(args: PackedStringArray) -> Tuner:
	if OS.has_feature("template"):
		return null
	for arg: String in args:
		if arg == OPTION:
			return Tuner.new(FILE)
		if arg.begins_with(OPTION + "="):
			return Tuner.new(arg.trim_prefix(OPTION + "="))
	return null


## Makes the game's crowd again from its own seed, as many guests as it was
## made with: the same guests, standing and dancing by the numbers of now.
## Whether there was a crowd to make. (For anything that changes a number
## that needs it: the report of `Tunables` says so.)
static func remake_crowd(of_game: Node) -> bool:
	if of_game == null:
		return false
	var room: PartyRoom = of_game.get("room")
	if room == null or room.crowd == null:
		return false
	# A guest in the hands would be freed under them.
	var player: Player = of_game.get("player")
	if player != null and is_instance_valid(player.grabber.held):
		if player.grabber.held is AlienBody:
			player.grabber.clear_hands()
	var crowd: Crowd = room.crowd
	crowd.populate(crowd.aliens.size() - crowd.invited(), crowd.crowd_seed)
	return true


func _init(at: String) -> void:
	path = at
	layer = LAYER
	_note = _label(TEXT_COLOR)
	_problems = _label(PROBLEM_COLOR)
	_corner = _label(TEXT_COLOR)
	_note.visible = false
	_problems.visible = false
	if not FileAccess.file_exists(path):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(Tunables.fresh_text())
			file.close()
			_say(["WROTE %s: every number at its default" % path])
	look(true)


## Into the game (`Main`, once its room is made): the numbers applied again,
## for what the room made of its own.
func join(main: Node) -> void:
	game = main
	main.add_child(self)
	look(true)


## Reads the file and applies it, if it says something new (or always:
## `again`); a change that needs the crowd made again makes it. How many
## numbers changed, or -1 if it was not applied.
func look(again: bool = false) -> int:
	var there: bool = FileAccess.file_exists(path)
	var text: String = FileAccess.get_file_as_string(path) if there else ""
	if text == _text and not again:
		return -1
	_text = text
	var report: Tunables.Report = Tunables.apply(text)
	var lines: PackedStringArray = report.changed.duplicate()
	if not there:
		lines.insert(0, "%s IS NOT THERE: every number at its default" % path)
	if report.remake and game != null and remake_crowd(game):
		lines.append(MADE_AGAIN)
	_tuned = report.tuned
	for line: String in lines:
		print("tune: ", line)
	if report.problems != problems:
		for line: String in report.problems:
			print("tune: not used: ", line)
	problems = report.problems
	_say(lines)
	return report.changed.size()


func _process(delta: float) -> void:
	var hud: Node = game.get("hud") if game != null else null
	if hud != null:
		visible = (hud as CanvasLayer).visible
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		if _saved():
			look()
	if _shown > 0.0:
		_shown -= delta
		if _shown <= 0.0:
			note = PackedStringArray()
			_note.visible = false
			_problems.visible = false


## F5 and F6, wherever the player is (nothing else has them): in `_input`,
## before whatever is focused on sees them.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == RELOAD_KEY or key.keycode == RELOAD_KEY:
		if look(true) <= 0:
			_say(["READ %s AGAIN: nothing new in it" % path.get_file()])
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == REMAKE_KEY or key.keycode == REMAKE_KEY:
		if remake_crowd(game):
			_say([MADE_AGAIN])
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	Tunables.reset()


## Whether the file may have been saved since it was last read: its time
## changed, or it was saved within the last two seconds (the time is in
## whole seconds, so a second save in the same second has the same one).
func _saved() -> bool:
	var modified: int = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0
	var recent: bool = Time.get_unix_time_from_system() - modified < 2.0
	if modified == _modified and not recent:
		return false
	_modified = modified
	return true


## Puts the note up: what changed (or `lines`), then the lines of the file
## not used. With nothing to say and nothing wrong, the last note stays.
func _say(lines: PackedStringArray) -> void:
	var unused: String = "   %d lines not used" % problems.size() if not problems.is_empty() else ""
	_corner.text = (
		"TUNING   F5 read %s again   F6 crowd again   %d tuned%s"
		% [path.get_file(), _tuned, unused]
	)
	if lines.is_empty() and problems.is_empty():
		return
	if not lines.is_empty():
		var shown: PackedStringArray = lines.slice(0, NOTE_LINES)
		if lines.size() > NOTE_LINES:
			shown.append("and %d more" % (lines.size() - NOTE_LINES))
		note = shown
		_note.text = "\n".join(shown)
		_note.visible = true
	var wrong: PackedStringArray = problems.slice(0, NOTE_LINES)
	if problems.size() > NOTE_LINES:
		wrong.append("and %d more" % (problems.size() - NOTE_LINES))
	_problems.text = "NOT USED\n" + "\n".join(wrong)
	_problems.visible = not problems.is_empty()
	_shown = NOTE_FOR


## A label in the column in the bottom right corner (clear of the hints at
## the top), over the frame rate, under the last one.
func _label(colour: Color) -> Label:
	if _column == null:
		_column = VBoxContainer.new()
		_column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_column.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_column.position += Vector2(-16.0, -70.0)
		_column.alignment = BoxContainer.ALIGNMENT_END
		_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_column)
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_SHRINK_END
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", colour)
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE_COLOR
	plate.set_corner_radius_all(8)
	plate.content_margin_left = 12.0
	plate.content_margin_right = 12.0
	plate.content_margin_top = 4.0
	plate.content_margin_bottom = 4.0
	label.add_theme_stylebox_override("normal", plate)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(label)
	return label
