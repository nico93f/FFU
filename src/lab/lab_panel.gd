class_name LabPanel
extends PanelContainer
## The lab's panel of controls: two pages, the alien (a control for every
## parameter) and the recipe (a rule for every parameter), each in the
## kit's groups (`AlienParams.groups()`), with what is done to the whole of
## each (save, open, roll...) at the top. Built from the kit's description:
## a parameter added to the kit has a control and a rule here with no work.
##
## It changes nothing itself. It says what was asked (`alien_changing`,
## `rule_changing`, `pressed`) and the lab does it, then shows the result
## (`show_alien`, `show_recipe`).
##
## The body's segments are one control for how many there are, buttons for
## which one is shown, and that one's controls. On the recipe's page the
## buttons are "every" (the rules for every segment) and each position from
## the hips, where a rule of its own can be given.

## A change to the alien or the recipe is about to be made, called `what`
## (keep what is there for undo), and the change.
signal alien_began(what: String)
signal alien_changing(param_name: StringName, value: Variant)
signal rule_began(what: String)
## `position`: -2 a parameter of the alien, -1 a segment's for every
## segment, from 0 a segment's at that position.
signal rule_changing(param_name: StringName, position: int, rule: AlienRule)
## A button of the panel: "save-alien", "roll", "like"...
signal pressed(action: String)

const WIDTH: float = 486.0
const LABEL_WIDTH: float = 112.0
const PAGES: PackedStringArray = ["alien", "recipe"]
const EVERY: int = -1

var page: String = "alien"
var group: String = "Body"
## Which segment the alien's page shows, from the hips (0), and which the
## recipe's (-1 every segment).
var segment: int = 0
var rule_segment: int = EVERY
## Every part that can be pressed, by id (see `AlienLab.capture_point`).
var spots: Dictionary = {}

var alien_name: LineEdit
var recipe_name: LineEdit
var kit_seed: SpinBox
var variation: LabSlider
var scroll: ScrollContainer

var _pages: LabChips
var _groups: LabChips
var _headers: Dictionary[String, Control] = {}
var _boxes: Dictionary[String, VBoxContainer] = {}
var _editors: Dictionary[StringName, ValueEditor] = {}
var _segment_editors: Dictionary[StringName, ValueEditor] = {}
var _rules: Dictionary[StringName, RuleRow] = {}
var _every_rules: Dictionary[StringName, RuleRow] = {}
var _position_rules: Dictionary[StringName, RuleRow] = {}
var _segment_chips: LabChips
var _rule_segment_chips: LabChips
var _every_box: VBoxContainer
var _position_box: VBoxContainer
var _own_note: Label
var _design: AlienDesign = AlienDesign.new()
var _breed: AlienBreed = AlienBreed.new()


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	_pages = LabChips.new(["Alien", "Recipe"], Array(PAGES), false, LabTheme.BIG)
	for chip: Button in _pages.buttons:
		chip.custom_minimum_size = Vector2(150, 34)
	_pages.clicked.connect(func(value: Variant, _down: bool) -> void: show_page(value))
	column.add_child(_pages)
	spots["page=alien"] = _pages.buttons[0]
	spots["page=recipe"] = _pages.buttons[1]
	_headers["alien"] = _alien_header()
	_headers["recipe"] = _recipe_header()
	column.add_child(_headers["alien"])
	column.add_child(_headers["recipe"])

	var groups: PackedStringArray = AlienParams.groups()
	_groups = LabChips.new(groups, Array(groups), false, 14)
	_groups.clicked.connect(func(value: Variant, _down: bool) -> void: show_group(value))
	column.add_child(_groups)
	for index: int in groups.size():
		spots["group=%s" % groups[index].to_lower()] = _groups.buttons[index]

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	for title: String in groups:
		for side: String in PAGES:
			var box: VBoxContainer = VBoxContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_theme_constant_override("separation", 9)
			content.add_child(box)
			_boxes[side + title] = box
			if side == "alien":
				_fill_alien_group(box, title)
			else:
				_fill_recipe_group(box, title)
	show_page("alien")
	show_group("Body")


func show_page(which: String) -> void:
	page = which
	_pages.show_value(which)
	for side: String in PAGES:
		_headers[side].visible = side == which
	_show_boxes()


func show_group(title: String) -> void:
	group = title
	_groups.show_value(title)
	_show_boxes()
	scroll.scroll_vertical = 0


## Show an alien in every control.
func show_alien(design: AlienDesign) -> void:
	_design = design
	if not alien_name.has_focus():
		alien_name.text = design.name
	for param_name: StringName in _editors:
		var shown: Variant = design.value(param_name)
		if shown is Array:
			shown = (shown as Array).size()
		_editors[param_name].show_value(shown)
	var list: Array = design.value(&"segments")
	segment = clampi(segment, 0, list.size() - 1)
	for index: int in _segment_chips.buttons.size():
		_segment_chips.buttons[index].visible = index < list.size()
	_segment_chips.show_value(segment)
	for item_name: StringName in _segment_editors:
		_segment_editors[item_name].show_value(list[segment][item_name])
	_segment_editors[&"step"].get_parent().visible = segment > 0
	_segment_editors[&"sink"].get_parent().visible = segment > 0
	show_recipe(_breed)


## Show a recipe in every rule, with the alien's values marked.
func show_recipe(breed: AlienBreed) -> void:
	_breed = breed
	if not recipe_name.has_focus():
		recipe_name.text = breed.name
	variation.show_value(breed.variation)
	for param_name: StringName in _rules:
		var shown: Variant = _design.value(param_name)
		_rules[param_name].show_rule(breed.rule(param_name), true, breed.variation, shown)
	var list: Array = _design.value(&"segments")
	_rule_segment_chips.show_value(rule_segment)
	var owners: PackedStringArray = PackedStringArray()
	for position: int in breed.at.size():
		if not breed.at[position].is_empty():
			owners.append(str(position + 1))
	var many: bool = owners.size() > 1
	_own_note.text = (
		"%s %s %s rules of %s own, which win over these: pick %s to see them"
		% [
			"segments" if many else "segment",
			", ".join(owners),
			"have" if many else "has",
			"their" if many else "its",
			"one" if many else "it",
		]
	)
	_own_note.visible = rule_segment == EVERY and not owners.is_empty()
	_every_box.visible = rule_segment == EVERY
	_position_box.visible = rule_segment != EVERY
	var at: int = maxi(rule_segment, 0)
	for item_name: StringName in _every_rules:
		var alien_value: Variant = list[mini(at, list.size() - 1)][item_name]
		var every: AlienRule = breed.every.get(item_name, AlienRule.anything())
		_every_rules[item_name].show_rule(every, true, breed.variation, alien_value)
		if rule_segment != EVERY:
			var own: bool = breed.at[rule_segment].has(item_name)
			var rule: AlienRule = breed.segment_rule(rule_segment, item_name)
			_position_rules[item_name].show_rule(rule, own, breed.variation, alien_value)


func _show_boxes() -> void:
	for key: String in _boxes:
		_boxes[key].visible = key == page + group


func _alien_header() -> Control:
	var header: VBoxContainer = VBoxContainer.new()
	var naming: HBoxContainer = HBoxContainer.new()
	header.add_child(naming)
	alien_name = LineEdit.new()
	alien_name.placeholder_text = "name this alien"
	alien_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alien_name.text_submitted.connect(func(_text: String) -> void: alien_name.release_focus())
	naming.add_child(alien_name)
	spots["name=alien"] = alien_name
	_button(naming, "save", "save-alien")
	_button(naming, "open", "open-alien")
	var seeds: HBoxContainer = HBoxContainer.new()
	header.add_child(seeds)
	seeds.add_child(LabTheme.label("kit seed", LabTheme.SIZE, LabTheme.MUTED))
	kit_seed = SpinBox.new()
	kit_seed.min_value = 0
	kit_seed.max_value = 9999999
	kit_seed.custom_minimum_size = Vector2(118, 0)
	kit_seed.get_line_edit().text_submitted.connect(_on_seed_typed)
	seeds.add_child(kit_seed)
	spots["kit-seed"] = kit_seed
	_button(seeds, "make", "make-seed", "The kit's own alien of this seed, as the party has it.")
	_button(seeds, "next", "next-seed", "The kit's alien of the next seed (K).")
	_button(seeds, "new dance", "random-dance", "Another dance from the kit, the body kept.")
	return header


func _recipe_header() -> Control:
	var header: VBoxContainer = VBoxContainer.new()
	var naming: HBoxContainer = HBoxContainer.new()
	header.add_child(naming)
	recipe_name = LineEdit.new()
	recipe_name.placeholder_text = "name this recipe"
	recipe_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_name.text_submitted.connect(func(_text: String) -> void: recipe_name.release_focus())
	naming.add_child(recipe_name)
	spots["name=recipe"] = recipe_name
	_button(naming, "save", "save-recipe")
	_button(naming, "open", "open-recipe")
	_button(naming, "new", "new-recipe", "An empty recipe: everything free, which is the kit.")
	var amount: HBoxContainer = HBoxContainer.new()
	header.add_child(amount)
	var amount_label: Label = LabTheme.label("variation", LabTheme.SIZE, LabTheme.MUTED)
	amount_label.tooltip_text = "How far the rules that say little, some or lots may go."
	amount_label.mouse_filter = Control.MOUSE_FILTER_PASS
	amount.add_child(amount_label)
	variation = LabSlider.new()
	variation.text_width = 40.0
	variation.began.connect(func() -> void: rule_began.emit("variation"))
	variation.moved.connect(func() -> void: pressed.emit("variation"))
	amount.add_child(variation)
	spots["variation"] = variation
	var doing: HBoxContainer = HBoxContainer.new()
	header.add_child(doing)
	_button(doing, "like this one", "like", "A recipe around the alien on show: all near it.")
	_button(doing, "centre here", "centre", "Move every rule to the alien on show, kept as it is.")
	_button(doing, "roll  R", "roll", "A new alien from the recipe.")
	_button(doing, "sheet  S", "sheet", "A sheet of them, to pick one from.")
	return header


func _button(row: Container, text: String, action: String, tip: String = "") -> Button:
	var made: Button = LabTheme.button(text)
	made.tooltip_text = tip
	made.pressed.connect(func() -> void: pressed.emit(action))
	row.add_child(made)
	spots["button=" + action] = made
	return made


## A row: the parameter's name, and its control.
func _alien_row(box: VBoxContainer, param: KitParam, prefix: String) -> ValueEditor:
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	var name_label: Label = LabTheme.label(param.label)
	name_label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	name_label.tooltip_text = param.doc
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(name_label)
	var editor: ValueEditor = ValueEditor.new(param, spots, prefix)
	row.add_child(editor)
	return editor


func _fill_alien_group(box: VBoxContainer, title: String) -> void:
	var list: KitParam = null
	for param: KitParam in AlienParams.in_group(title):
		var editor: ValueEditor = _alien_row(box, param, "alien:%s" % param.name)
		editor.began.connect(func() -> void: alien_began.emit(param.label))
		_editors[param.name] = editor
		if param.kind == KitParam.Kind.LIST:
			editor.changed.connect(_on_segment_count)
			list = param
		else:
			editor.changed.connect(
				func(value: Variant) -> void: alien_changing.emit(param.name, value)
			)
	# A segment's own controls come after the rest of the group.
	if list == null:
		return
	box.add_child(_segment_picker(list))
	for item: KitParam in list.items:
		var item_editor: ValueEditor = _alien_row(box, item, "alien:%s" % item.name)
		item_editor.began.connect(func() -> void: alien_began.emit(item.label))
		item_editor.changed.connect(_on_segment_value.bind(item.name))
		_segment_editors[item.name] = item_editor


func _segment_picker(param: KitParam) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_section("segment"))
	var words: PackedStringArray = PackedStringArray()
	var values: Array = []
	for index: int in roundi(param.most):
		words.append(str(index + 1))
		values.append(index)
	_segment_chips = LabChips.new(words, values)
	_segment_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_segment_chips.clicked.connect(_on_segment_picked)
	row.add_child(_segment_chips)
	for index: int in words.size():
		spots["segment=%s" % words[index]] = _segment_chips.buttons[index]
	return row


func _fill_recipe_group(box: VBoxContainer, title: String) -> void:
	var list: KitParam = null
	for param: KitParam in AlienParams.in_group(title):
		var row: RuleRow = RuleRow.new(param, spots, "rule:%s" % param.name, false)
		row.began.connect(func() -> void: rule_began.emit(param.label))
		row.changed.connect(func(rule: AlienRule) -> void: rule_changing.emit(param.name, -2, rule))
		box.add_child(row)
		_rules[param.name] = row
		if param.kind == KitParam.Kind.LIST:
			list = param
	if list == null:
		return
	var picker: HBoxContainer = HBoxContainer.new()
	picker.add_child(_section("segment"))
	var words: PackedStringArray = ["every"]
	var values: Array = [EVERY]
	for index: int in roundi(list.most):
		words.append(str(index + 1))
		values.append(index)
	_rule_segment_chips = LabChips.new(words, values)
	_rule_segment_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_segment_chips.clicked.connect(_on_rule_segment_picked)
	picker.add_child(_rule_segment_chips)
	box.add_child(picker)
	for index: int in words.size():
		spots["rule-segment=%s" % words[index]] = _rule_segment_chips.buttons[index]
	_own_note = LabTheme.label("", LabTheme.SMALL, LabTheme.MUTED)
	_own_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_own_note)
	_every_box = VBoxContainer.new()
	_every_box.add_theme_constant_override("separation", 9)
	box.add_child(_every_box)
	_position_box = VBoxContainer.new()
	_position_box.add_theme_constant_override("separation", 9)
	box.add_child(_position_box)
	for item: KitParam in list.items:
		var every: RuleRow = RuleRow.new(item, spots, "rule:%s" % item.name, false)
		every.began.connect(func() -> void: rule_began.emit(item.label))
		every.changed.connect(
			func(rule: AlienRule) -> void: rule_changing.emit(item.name, EVERY, rule)
		)
		_every_box.add_child(every)
		_every_rules[item.name] = every
		var own: RuleRow = RuleRow.new(item, spots, "rule:at:%s" % item.name, true)
		own.began.connect(func() -> void: rule_began.emit(item.label))
		own.changed.connect(
			func(rule: AlienRule) -> void: rule_changing.emit(item.name, rule_segment, rule)
		)
		_position_box.add_child(own)
		_position_rules[item.name] = own


func _on_seed_typed(_text: String) -> void:
	kit_seed.get_line_edit().release_focus()
	pressed.emit("make-seed")


func _on_segment_picked(value: Variant, _down: bool) -> void:
	segment = value
	show_alien(_design)


func _on_rule_segment_picked(value: Variant, _down: bool) -> void:
	rule_segment = value
	show_recipe(_breed)


func _section(text: String) -> Label:
	var made: Label = LabTheme.label(text, LabTheme.SIZE, LabTheme.ACCENT)
	made.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	return made


## How many segments: more copies the top one, a little narrower; fewer takes
## the top ones away.
func _on_segment_count(count: Variant) -> void:
	var list: Array = (_design.value(&"segments") as Array).duplicate(true)
	while list.size() < int(count):
		var top: Dictionary = (list[-1] as Dictionary).duplicate()
		top[&"step"] = 0.85
		top[&"sink"] = maxf(float(top[&"sink"]), 0.15)
		list.append(top)
	while list.size() > int(count):
		list.pop_back()
	segment = mini(segment, list.size() - 1)
	alien_changing.emit(&"segments", list)


func _on_segment_value(value: Variant, item_name: StringName) -> void:
	var list: Array = (_design.value(&"segments") as Array).duplicate(true)
	list[segment][item_name] = value
	alien_changing.emit(&"segments", list)
