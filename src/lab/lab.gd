class_name AlienLab
extends Control
## The alien lab: a workshop for making aliens by hand and recipes for
## making many. One alien stands on a small stage in the middle; on the left
## is a control for every parameter it has (the "Alien" page) and a rule for
## every parameter of the recipe (the "Recipe" page); over the stage are how
## it is seen (standing, walking, dancing to a song; studio or party light)
## and undo. Not part of the game: `tools/lab.sh` opens it.
##
## Words: an alien is one creature (`AlienDesign`), a recipe is a generator
## of them (`AlienBreed`). See `AlienDesign` for how those sit with the
## kit's own `CreatureRecipe`.
##
## Shortcuts (when no text box has the keyboard): R roll, S sheet, Ctrl+Z
## undo, Ctrl+Shift+Z or Ctrl+Y redo, D dance, W walk, Space start or stop
## the song, L party or studio light, K the kit's next seed, F frame the
## alien, Tab the other page, Ctrl+S save what the page is about, Escape
## close a list or the sheet.
##
## For a script (`tools/shot.sh --input`), every control has an id
## (`capture_point`): `page=recipe`, `group=legs`, `alien:legs=4`,
## `alien:leg_length@0.8` (a slider, 80% along), `alien:skin:hue@0.3`,
## `segment=2`, `rule:arm_length=lots`, `rule:legs:pick=6`,
## `rule:leg_length:range@0.2`, `rule-segment=every`, `rule:at:shape=lock`,
## `button=roll` (and `save-alien`, `like`, `sheet`...), `view=dance`,
## `light=party`, `button=song`, `list=lofi`, `sheet:4` (one of the sheet),
## `view` (the stage). And `--arg` hands it: `lab-seed=N` (the kit's alien
## to start with, and the dice), `lab-recipe=NAME`, `lab-alien=NAME`,
## `lab-page=recipe`, `lab-group=Eyes`, `lab-view=walk|dance`,
## `lab-light=party`, `lab-sheet`, `lab-like`, `lab-song=NAME`, `lab-turn=DEGREES`.

const SHEET_SIZE: int = LabStage.SHEET_COLUMNS * LabStage.SHEET_ROWS
const VIEWS: PackedStringArray = ["stand", "walk", "dance"]
const LIGHTS: PackedStringArray = ["studio", "party"]
## How long a message stays, in seconds.
const MESSAGE_FOR: float = 4.0
## A press on the stage that moves less than this is a click, not a turn.
const CLICK_SLOP: float = 5.0

var design: AlienDesign
var breed: AlienBreed = AlienBreed.new()
## Where aliens and recipes are saved and opened from (a test points these
## elsewhere).
var singles_dir: String = AlienFiles.SINGLES
var recipes_dir: String = AlienFiles.RECIPES
var history: LabHistory = LabHistory.new()
var sheet: Array[AlienDesign] = []
var panel: LabPanel
var stage: LabStage
## Every part that can be pressed, by id: the panel's and the stage's.
var spots: Dictionary = {}

var _viewport: SubViewport
var _view: Control
var _list: LabList
var _list_for: String = ""
var _info: Label
var _message: Label
var _message_left: float = 0.0
var _views: LabChips
var _lights: LabChips
var _song_button: Button
var _play: Button
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _dirty: bool = true
var _sheet_dirty: bool = false
var _sheet_stale: bool = true
var _sheet_base: int = 1
var _pressed_at: Vector2 = Vector2.INF
var _turned: float = 0.0
var _songs: Array[PackedStringArray] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = LabTheme.make()
	add_to_group(&"capture_targets")
	var back: ColorRect = ColorRect.new()
	back.color = LabTheme.BACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	panel = LabPanel.new()
	row.add_child(panel)
	spots = panel.spots
	row.add_child(_build_stage())

	panel.alien_began.connect(_keep)
	panel.alien_changing.connect(_on_alien_changing)
	panel.rule_began.connect(_keep)
	panel.rule_changing.connect(_on_rule_changing)
	panel.pressed.connect(do)

	Music.set_playing(false)
	_songs = _list_songs()
	var start_seed: int = randi_range(1, 9999)
	var options: Dictionary = _options()
	if options.has("lab-seed"):
		start_seed = int(options["lab-seed"])
	_dice.seed = start_seed
	design = AlienDesign.from_seed(start_seed)
	panel.kit_seed.set_value_no_signal(start_seed)
	_apply_options(options)
	_show_everything()


## Do one of the lab's actions, by the name its button has.
func do(action: String) -> void:
	match action:
		"save-alien", "save-recipe":
			_save(action == "save-alien")
		"open-alien":
			_open_list("alien", "Saved aliens", AlienFiles.listing(singles_dir))
		"open-recipe":
			_open_list("recipe", "Recipes", AlienFiles.listing(recipes_dir))
		"make-seed", "next-seed":
			_make_from_seed(action == "next-seed")
		"random-dance":
			_keep("new dance")
			design.values.merge(DanceParams.read(DanceStyle.random(_dice.randi())), true)
			_alien_changed()
		"new-recipe":
			_keep("new recipe")
			breed = AlienBreed.new()
			_recipe_changed()
			panel.show_page("recipe")
		"variation":
			breed.variation = panel.variation.value
			_recipe_changed()
		"like":
			_like_this_one()
		"centre":
			_keep("centre on this alien")
			breed.centre_on(design)
			_recipe_changed()
		"roll":
			_roll()
		"sheet":
			_toggle_sheet()
		"song":
			_open_list("song", "Songs", _songs)
		"play":
			Music.set_playing(not Music.playing)
			_show_transport()
		"undo", "redo":
			_undo(action == "redo")
		"frame":
			stage.frame()


## Where on the screen the thing with this id is, for a script to press it
## (`tools/shot.sh --input tap=ID`). See the top of this file for the ids.
func capture_point(id: String) -> Vector2:
	if id.begins_with("sheet:"):
		var at: Vector2 = stage.sheet_point(id.trim_prefix("sheet:").to_int())
		return _view.get_global_rect().position + at if at != Vector2.INF else at
	if id == "view":
		return _view.get_global_rect().get_center()
	var fraction: float = NAN
	if id.contains("@"):
		fraction = id.get_slice("@", 1).to_float()
		id = id.get_slice("@", 0)
	var control: Control = spots.get(id, null)
	if control == null or not control.is_visible_in_tree():
		return Vector2.INF
	_bring_into_view(control)
	if control is LabSlider and not is_nan(fraction):
		return control.get_global_transform() * (control as LabSlider).point_at(fraction)
	return control.get_global_rect().get_center()


func _process(delta: float) -> void:
	if _dirty:
		_dirty = false
		stage.show_alien(design)
		_show_info()
	if _sheet_dirty and stage.sheet_showing:
		_sheet_dirty = false
		_roll_sheet(false)
	if _message_left > 0.0:
		_message_left -= delta
		_message.modulate.a = clampf(_message_left, 0.0, 1.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var command: bool = key.ctrl_pressed or key.meta_pressed
	var handled: bool = true
	if command and key.keycode == KEY_Z:
		_undo(key.shift_pressed)
	elif command and key.keycode == KEY_Y:
		_undo(true)
	elif command and key.keycode == KEY_S:
		_save(panel.page == "alien")
	elif command:
		handled = false
	else:
		handled = _shortcut(key.keycode)
	if handled:
		get_viewport().set_input_as_handled()


## A key on its own: whether it was one of the lab's.
func _shortcut(code: Key) -> bool:
	match code:
		KEY_R:
			_roll()
		KEY_S:
			_toggle_sheet()
		KEY_D:
			_set_view("stand" if stage.mode == LabAlien.Mode.DANCE else "dance")
		KEY_W:
			_set_view("stand" if stage.mode == LabAlien.Mode.WALK else "walk")
		KEY_SPACE:
			do("play")
		KEY_L:
			_set_light("studio" if stage.party else "party")
		KEY_K:
			_make_from_seed(true)
		KEY_F:
			stage.frame()
		KEY_TAB:
			panel.show_page("recipe" if panel.page == "alien" else "alien")
		KEY_ESCAPE:
			if _list.visible:
				_list.visible = false
			else:
				stage.set_sheet_showing(false)
				_show_info()
		_:
			return false
	return true


func _build_stage() -> Control:
	var area: Control = Control.new()
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.clip_contents = true
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(container)
	_viewport = SubViewport.new()
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.own_world_3d = true
	container.add_child(_viewport)
	stage = LabStage.new()
	_viewport.add_child(stage)

	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.gui_input.connect(_on_view_input)
	area.add_child(_view)

	var bar: HBoxContainer = HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 12
	bar.offset_right = -12
	bar.offset_top = 10
	bar.add_theme_constant_override("separation", 10)
	area.add_child(bar)
	_views = LabChips.new(VIEWS, Array(VIEWS), false, LabTheme.SIZE)
	_views.one_line = true
	_views.clicked.connect(func(value: Variant, _down: bool) -> void: _set_view(value))
	bar.add_child(_views)
	_lights = LabChips.new(LIGHTS, Array(LIGHTS), false, LabTheme.SIZE)
	_lights.one_line = true
	_lights.clicked.connect(func(value: Variant, _down: bool) -> void: _set_light(value))
	bar.add_child(_lights)
	for index: int in VIEWS.size():
		spots["view=" + VIEWS[index]] = _views.buttons[index]
	for index: int in LIGHTS.size():
		spots["light=" + LIGHTS[index]] = _lights.buttons[index]
	_song_button = _bar_button(bar, "song", "song", "Which song plays (it starts with dancing).")
	_play = _bar_button(bar, "play", "play", "Start or stop the song (Space).")
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	_bar_button(bar, "undo", "undo", "Ctrl+Z")
	_bar_button(bar, "redo", "redo", "Ctrl+Shift+Z")
	_bar_button(bar, "frame", "frame", "The usual view of it (F). Drag to turn, wheel to zoom.")

	var foot: VBoxContainer = VBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 16
	foot.offset_right = -16
	foot.offset_bottom = -12
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(foot)
	_message = LabTheme.label("", LabTheme.SIZE, LabTheme.ACCENT)
	foot.add_child(_message)
	_info = LabTheme.label("", LabTheme.BIG)
	_info.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
	_info.add_theme_constant_override("outline_size", 6)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_info)

	_list = LabList.new(spots)
	_list.set_anchors_preset(Control.PRESET_CENTER)
	_list.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_list.grow_vertical = Control.GROW_DIRECTION_BOTH
	_list.chosen.connect(_on_list_chosen)
	area.add_child(_list)
	return area


func _bar_button(bar: Container, text: String, action: String, tip: String) -> Button:
	var made: Button = LabTheme.button(text)
	made.tooltip_text = tip
	made.pressed.connect(do.bind(action))
	bar.add_child(made)
	spots["button=" + action] = made
	return made


func _on_view_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if button.pressed:
			get_viewport().gui_release_focus()
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				stage.zoom_by(1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				stage.zoom_by(-1.0)
			MOUSE_BUTTON_LEFT:
				if button.pressed:
					_pressed_at = button.position
					_turned = 0.0
				elif _pressed_at != Vector2.INF:
					if _turned < CLICK_SLOP and stage.sheet_showing:
						_pick(stage.sheet_at(button.position))
					_pressed_at = Vector2.INF
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	if motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_turned += motion.relative.length()
		stage.orbit(motion.relative)
	elif stage.sheet_showing:
		_show_hovered(stage.hover(motion.position))


func _on_alien_changing(param_name: StringName, value: Variant) -> void:
	design.set_value(param_name, value)
	_alien_changed()


func _on_rule_changing(param_name: StringName, position: int, rule: AlienRule) -> void:
	if position == -2:
		breed.set_rule(param_name, rule)
	else:
		breed.set_segment_rule(position, param_name, rule)
	_recipe_changed()


## Keep how things are, for undo, before a change called `what`.
func _keep(what: String) -> void:
	history.keep(design, breed, what)


func _alien_changed() -> void:
	_dirty = true
	panel.show_alien(design)


func _recipe_changed() -> void:
	_sheet_stale = true
	_sheet_dirty = true
	panel.show_recipe(breed)


func _show_everything() -> void:
	panel.show_alien(design)
	panel.show_recipe(breed)
	_views.show_value(VIEWS[stage.mode])
	_lights.show_value("party" if stage.party else "studio")
	_show_transport()
	_dirty = true


func _show_info() -> void:
	if stage.sheet_showing:
		_info.text = ("%s: click one to see it alone. R another sheet, S back" % _recipe_words())
		return
	if stage.alien == null:
		return
	var title: String = design.name if not design.name.is_empty() else "an alien"
	var recipe: CreatureRecipe = stage.alien.recipe
	_info.text = (
		"%s   seed %d   %.2f m tall\n%s"
		% [title, design.seed, recipe.height(), stage.alien.dance.style.describe()]
	)


## What the one of the sheet under the pointer is.
func _show_hovered(index: int) -> void:
	if index < 0 or index >= stage.sheet.size():
		_show_info()
		return
	var made: LabAlien = stage.sheet[index]
	_info.text = (
		"seed %d   %.2f m tall: click to see it alone\n%s"
		% [made.design.seed, made.recipe.height(), made.dance.style.describe()]
	)


func _show_transport() -> void:
	_play.text = "stop" if Music.playing else "play"
	_song_button.text = "song: %s" % Music.song.name


func _say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_FOR
	_message.modulate.a = 1.0


func _set_view(which: String) -> void:
	var mode: LabAlien.Mode = VIEWS.find(which) as LabAlien.Mode
	stage.set_mode(mode)
	_views.show_value(which)
	if mode == LabAlien.Mode.DANCE and not Music.playing:
		Music.set_playing(true)
		_show_transport()


func _set_light(which: String) -> void:
	stage.set_party(which == "party")
	_lights.show_value(which)


func _roll() -> void:
	if stage.sheet_showing:
		_roll_sheet(true)
		_say("a new sheet from %s" % _recipe_words())
		return
	_keep("roll")
	var rolled_seed: int = _dice.randi_range(1, 99999)
	design = breed.roll(rolled_seed)
	panel.kit_seed.set_value_no_signal(rolled_seed)
	_alien_changed()
	_say("rolled seed %d from %s" % [rolled_seed, _recipe_words()])


func _toggle_sheet() -> void:
	if stage.sheet_showing:
		stage.set_sheet_showing(false)
	else:
		if _sheet_stale or sheet.is_empty():
			_roll_sheet(sheet.is_empty())
		stage.set_sheet_showing(true)
	_show_info()


## A sheet of the recipe's aliens. `fresh`: new seeds; else the same seeds
## again, to see what a change to the recipe did to them.
func _roll_sheet(fresh: bool) -> void:
	if fresh:
		_sheet_base = _dice.randi_range(1, 99999)
	sheet.clear()
	for index: int in SHEET_SIZE:
		sheet.append(breed.roll(_sheet_base + index))
	_sheet_stale = false
	stage.show_sheet(sheet)
	_show_info()


func _pick(index: int) -> void:
	if index < 0 or index >= sheet.size():
		return
	_keep("pick from the sheet")
	design = sheet[index].copy()
	stage.set_sheet_showing(false)
	_show_info()
	panel.kit_seed.set_value_no_signal(design.seed)
	_alien_changed()
	_say("picked seed %d" % design.seed)


func _like_this_one() -> void:
	_keep("like this one")
	var amount: float = breed.variation
	breed = AlienBreed.around(design, amount)
	breed.name = (
		"Like %s" % (design.name if not design.name.is_empty() else "seed %d" % design.seed)
	)
	panel.show_page("recipe")
	_recipe_changed()
	_say("a recipe around this alien: every rule near it. Roll, or S for a sheet.")


func _make_from_seed(next: bool) -> void:
	var seed_value: int = int(panel.kit_seed.value) + (1 if next else 0)
	panel.kit_seed.set_value_no_signal(seed_value)
	_keep("the kit's seed %d" % seed_value)
	design = AlienDesign.from_seed(seed_value)
	_alien_changed()
	_say("the kit's alien of seed %d, as the party has it" % seed_value)


func _undo(redo: bool) -> void:
	var moment: LabHistory.Moment = (
		history.redo(design, breed) if redo else history.undo(design, breed)
	)
	if moment == null:
		_say("nothing to " + ("redo" if redo else "undo"))
		return
	design = moment.alien.copy()
	breed = moment.recipe.copy()
	panel.show_alien(design)
	_recipe_changed()
	_dirty = true
	_say(("redid " if redo else "undid ") + moment.what)


func _save(alien: bool) -> void:
	var path: String
	if alien:
		design.name = panel.alien_name.text.strip_edges()
		if design.name.is_empty():
			design.name = "Alien %d" % design.seed
		path = AlienFiles.save_alien(design, singles_dir)
	else:
		breed.name = panel.recipe_name.text.strip_edges()
		if breed.name.is_empty():
			breed.name = "Recipe %d" % _dice.randi_range(1, 999)
		path = AlienFiles.save_recipe(breed, recipes_dir)
	panel.show_alien(design)
	_say("saved %s" % path.trim_prefix("res://") if not path.is_empty() else "could not save")


func _open_list(what: String, title: String, entries: Array[PackedStringArray]) -> void:
	_list_for = what
	_list.open(title, entries)


func _on_list_chosen(value: String) -> void:
	match _list_for:
		"alien":
			var opened: AlienDesign = AlienFiles.open_alien(value)
			if opened != null:
				_keep("open " + opened.name)
				design = opened
				_alien_changed()
				_say_loaded(opened.name, opened.warnings)
		"recipe":
			var recipe: AlienBreed = AlienFiles.open_recipe(value)
			if recipe != null:
				_keep("open " + recipe.name)
				breed = recipe
				panel.show_page("recipe")
				_recipe_changed()
				_say_loaded(recipe.name, recipe.warnings)
		"song":
			Music.open_song(value)
			_show_transport()


func _say_loaded(title: String, warnings: PackedStringArray) -> void:
	if warnings.is_empty():
		_say("opened %s" % title)
	else:
		_say("opened %s: %s" % [title, "; ".join(warnings.slice(0, 3))])


func _recipe_words() -> String:
	if breed.is_empty():
		return "the kit"
	return breed.name if not breed.name.is_empty() else "the recipe"


func _bring_into_view(control: Control) -> void:
	if not panel.scroll.is_ancestor_of(control):
		return
	panel.scroll.ensure_control_visible(control)
	panel.scroll.notification(Container.NOTIFICATION_SORT_CHILDREN)


## The songs that ship with the game, by the names they give themselves.
static func _list_songs() -> Array[PackedStringArray]:
	var found: Array[PackedStringArray] = []
	for path: String in Song.list_files(Song.TEMPLATE_DIR):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var title: String = path.get_file().get_basename()
		if data is Dictionary and str(data.get("name", "")) != "":
			title = str(data["name"])
		found.append(PackedStringArray([title, path]))
	return found


func _options() -> Dictionary:
	var found: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lab-"):
			var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			found[pieces[0]] = pieces[1] if pieces.size() > 1 else ""
	return found


func _apply_options(options: Dictionary) -> void:
	if options.has("lab-alien"):
		var opened: AlienDesign = AlienFiles.open_alien(options["lab-alien"])
		if opened != null:
			design = opened
	if options.has("lab-recipe"):
		var recipe: AlienBreed = AlienFiles.open_recipe(options["lab-recipe"])
		if recipe != null:
			breed = recipe
			panel.show_page("recipe")
	if options.has("lab-like"):
		breed = AlienBreed.around(design, breed.variation)
		breed.name = "Like seed %d" % design.seed
		panel.show_page("recipe")
	if options.has("lab-page"):
		panel.show_page(options["lab-page"])
	if options.has("lab-group"):
		for title: String in AlienParams.groups():
			if title.to_lower() == String(options["lab-group"]).to_lower().replace("-", " "):
				panel.show_group(title)
	if options.has("lab-song"):
		for entry: PackedStringArray in _songs:
			if entry[0].to_lower().begins_with(String(options["lab-song"]).to_lower()):
				Music.open_song(entry[1])
	if options.has("lab-light"):
		_set_light(options["lab-light"])
	if options.has("lab-view"):
		_set_view(options["lab-view"])
	if options.has("lab-turn"):
		stage.yaw = deg_to_rad(float(options["lab-turn"]))
	if options.has("lab-sheet"):
		_roll_sheet(true)
