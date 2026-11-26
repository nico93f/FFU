class_name RuleRow
extends VBoxContainer
## One parameter's rule in a recipe, as the lab shows it: the parameter's
## name, a row of buttons for the kind of rule, and the rule itself under
## them.
##
## - free: whatever the kit makes;
## - lock: one value (a control like the alien's);
## - little, some, lots: near a value by the recipe's variation (what that
##   works out to is shown as a range that cannot be dragged, with the
##   alien's own value marked);
## - range: between two values (two handles), or for a colour within so far
##   of one in hue, saturation and brightness;
## - pick: any of the buttons that are down.
##
## At one segment's position there is also "as every": no rule of its own,
## the rule for every segment.
##
## Its parts are in `spots` by id: `rule:NAME=lots` (the kind of rule),
## `rule:NAME:lock`, `rule:NAME:range`, `rule:NAME:pick=ball`,
## `rule:NAME:reach:hue`.

## A change has begun (keep what was there for undo), and the rule now (null
## at a segment's position: as every segment).
signal began
signal changed(rule: AlienRule)

const AS_EVERY: String = "as every"

var param: KitParam
var spots: Dictionary

var _counted: KitParam
var _inherit: bool
var _modes: LabChips
var _lock: ValueEditor
var _span: LabSlider = null
var _pick: LabChips = null
var _middle: ValueEditor = null
var _reach: Array[LabSlider] = []
var _note: Label
var _rule: AlienRule = AlienRule.anything()
var _own: bool = true
var _variation: float = AlienBreed.VARIATION
var _alien: Variant = null


func _init(described: KitParam, where: Dictionary, prefix: String, at_position: bool) -> void:
	param = described
	spots = where
	_counted = AlienRule.counted(described)
	_inherit = at_position
	add_theme_constant_override("separation", 3)
	var top: HBoxContainer = HBoxContainer.new()
	add_child(top)
	var name_label: Label = LabTheme.label(param.label)
	name_label.custom_minimum_size = Vector2(112, 0)
	name_label.tooltip_text = param.doc
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(name_label)
	var modes: PackedStringArray = _modes_for()
	_modes = LabChips.new(modes, Array(modes), false, 13)
	_modes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modes.clicked.connect(_on_mode)
	top.add_child(_modes)
	for index: int in modes.size():
		spots["%s=%s" % [prefix, modes[index]]] = _modes.buttons[index]

	var below: MarginContainer = MarginContainer.new()
	below.add_theme_constant_override("margin_left", 118)
	below.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(below)
	var editors: VBoxContainer = VBoxContainer.new()
	editors.add_theme_constant_override("separation", 3)
	editors.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editors.custom_minimum_size.x = 200
	below.add_child(editors)
	_note = LabTheme.label("", LabTheme.SMALL, LabTheme.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editors.add_child(_note)
	_lock = ValueEditor.new(described, spots, prefix + ":lock")
	_lock.began.connect(began.emit)
	_lock.changed.connect(_on_locked)
	editors.add_child(_lock)
	if _counted.kind == KitParam.Kind.NUMBER or _counted.kind == KitParam.Kind.WHOLE:
		_span = LabSlider.new()
		_span.two = true
		_span.whole = _counted.kind == KitParam.Kind.WHOLE
		_span.least = _counted.least
		_span.most = _counted.most
		_span.band = _counted.usual
		_span.unit = _counted.unit
		_span.text_width = 128.0 if not _counted.unit.is_empty() else 92.0
		_span.began.connect(began.emit)
		_span.moved.connect(_on_span)
		editors.add_child(_span)
		spots[prefix + ":range"] = _span
	if _counted.kind != KitParam.Kind.NUMBER and _counted.kind != KitParam.Kind.COLOUR:
		var values: Array = _counted.choice_values()
		var words: PackedStringArray = PackedStringArray()
		for value: Variant in values:
			words.append(_counted.word_of(value))
		_pick = LabChips.new(words, values, true, 13)
		_pick.clicked.connect(_on_pick)
		editors.add_child(_pick)
		for index: int in values.size():
			spots["%s:pick=%s" % [prefix, words[index]]] = _pick.buttons[index]
	if _counted.kind == KitParam.Kind.COLOUR:
		_middle = ValueEditor.new(described, spots, prefix + ":middle")
		_middle.began.connect(began.emit)
		_middle.changed.connect(_on_middle)
		editors.add_child(_middle)
		for part: int in 3:
			var reach: LabSlider = LabSlider.new()
			reach.custom_minimum_size = Vector2(120, 19)
			reach.most = [0.5, 1.0, 1.0][part]
			reach.text_width = 128.0
			reach.unit = ["hue spread", "colour spread", "light spread"][part]
			reach.began.connect(began.emit)
			reach.moved.connect(_on_reach)
			editors.add_child(reach)
			_reach.append(reach)
			spots["%s:reach:%s" % [prefix, ["hue", "saturation", "brightness"][part]]] = reach


## Show a rule (its own, or `own` false: the one for every segment, shown
## as "as every"), the recipe's variation and the alien's value.
func show_rule(rule: AlienRule, own: bool, variation: float, alien: Variant) -> void:
	_rule = rule.copy()
	_own = own
	_variation = variation
	_alien = (alien as Array).size() if alien is Array else alien
	var mode: String = _mode_of(_rule)
	_modes.show_value(AS_EVERY if _inherit and not own else mode)
	var counted: KitParam = _counted
	_lock.visible = mode == "lock"
	if mode == "lock":
		_lock.show_value(_rule.value)
	var near: bool = mode in ["little", "some", "lots"]
	if _span != null:
		_span.visible = mode == "range" or (near and counted.kind != KitParam.Kind.CHOICE)
		_span.still = near
		var limits: Vector2 = _rule.limits(param, variation)
		if limits != Vector2.INF:
			_span.show_range(limits.x, limits.y)
		_span.mark = float(_alien) if (_alien is float or _alien is int) else NAN
		_span.queue_redraw()
	if _pick != null:
		_pick.visible = mode == "pick"
		_pick.show_values(_rule.choices)
	if _middle != null:
		_middle.visible = mode == "range"
		for reach: LabSlider in _reach:
			reach.visible = mode == "range"
		if mode == "range":
			_middle.show_value(_rule.value)
			for part: int in 3:
				_reach[part].show_value(_rule.reach[part])
	_note.text = _note_for(mode)
	_note.visible = not _note.text.is_empty()
	modulate.a = 0.6 if _inherit and not own else 1.0


func _modes_for() -> PackedStringArray:
	var modes: PackedStringArray = ["free", "lock", "little", "some", "lots"]
	if _counted.kind == KitParam.Kind.NUMBER or _counted.kind == KitParam.Kind.WHOLE:
		modes.append("range")
	elif _counted.kind == KitParam.Kind.COLOUR:
		modes.append("range")
	if _counted.kind == KitParam.Kind.WHOLE or _counted.kind == KitParam.Kind.CHOICE:
		modes.append("pick")
	if _inherit:
		modes.insert(0, AS_EVERY)
	return modes


static func _mode_of(rule: AlienRule) -> String:
	match rule.how:
		AlienRule.How.FIXED:
			return "lock"
		AlienRule.How.NEAR:
			return AlienRule.SPREAD_WORDS[rule.spread]
		AlienRule.How.RANGE:
			return "range"
		AlienRule.How.CHOICES:
			return "pick"
	return "free"


func _note_for(mode: String) -> String:
	if _inherit and not _own:
		return "as for every segment: %s" % _rule.describe(param, _variation)
	if mode == "free":
		return ""
	var kind: KitParam.Kind = _counted.kind
	if mode in ["little", "some", "lots"]:
		var change: float = clampf(
			_variation * AlienRule.SPREADS[_rule.spread] * AlienRule.CHOICE_REACH, 0.0, 1.0
		)
		if kind == KitParam.Kind.CHOICE or kind == KitParam.Kind.SWITCH:
			return (
				"%s, and another one time in %d"
				% [_counted.word_of(_rule.value), maxi(roundi(1.0 / maxf(change, 0.001)), 1)]
			)
		if kind == KitParam.Kind.COLOUR:
			var reach: Vector3 = _rule.colour_reach(_variation)
			return (
				"near %s, spread: hue %.2f, colour %.2f, light %.2f"
				% [_counted.word_of(_rule.value), reach.x, reach.y, reach.z]
			)
		return "near %s" % _counted.word_of(_rule.value)
	return ""


## The value a new rule is about: the one it had, or the alien's.
func _centre() -> Variant:
	if _rule.value != null and _rule.how in [AlienRule.How.FIXED, AlienRule.How.NEAR]:
		return _rule.value
	if _rule.how == AlienRule.How.RANGE and _counted.kind == KitParam.Kind.COLOUR:
		return _rule.value
	return _alien


func _on_mode(mode: Variant, _down: bool) -> void:
	began.emit()
	var centre: Variant = _centre()
	var made: AlienRule = AlienRule.anything()
	match String(mode):
		AS_EVERY:
			changed.emit(null)
			return
		"lock":
			made = AlienRule.fixed(centre)
		"little", "some", "lots":
			made = AlienRule.near(centre, AlienRule.SPREAD_WORDS.find(mode) as AlienRule.Spread)
		"range":
			if _counted.kind == KitParam.Kind.COLOUR:
				made = AlienRule.around_colour(centre, AlienRule.COLOUR_REACH * 0.25)
			else:
				var limits: Vector2 = AlienRule.near(centre).limits(param, maxf(_variation, 0.2))
				made = AlienRule.between(limits.x, limits.y)
		"pick":
			made = AlienRule.among([centre])
	changed.emit(made)


func _on_locked(value: Variant) -> void:
	_rule.value = value
	changed.emit(_rule.copy())


func _on_span() -> void:
	_rule.least = _span.low
	_rule.most = _span.high
	changed.emit(_rule.copy())


func _on_pick(_value: Variant, _down: bool) -> void:
	began.emit()
	_rule.choices = _pick.picked()
	changed.emit(_rule.copy())


func _on_middle(value: Variant) -> void:
	_rule.value = value
	changed.emit(_rule.copy())


func _on_reach() -> void:
	_rule.reach = Vector3(_reach[0].value, _reach[1].value, _reach[2].value)
	changed.emit(_rule.copy())
