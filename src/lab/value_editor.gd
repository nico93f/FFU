class_name ValueEditor
extends HBoxContainer
## A control for one value of one parameter, built from its description: a
## slider for a number, a row of buttons for a choice, a whole number with
## few values, or on and off, and for a colour a swatch with sliders for hue,
## saturation and brightness. The alien's controls are these, and so is the
## value of a recipe's locked rule.
##
## Every part that can be pressed is put in `spots` by an id made from
## `prefix`: the slider itself (`prefix`), a button by its word
## (`prefix=ball`), a colour's sliders (`prefix:hue`).

## A change has begun (keep what was there for undo), and the value now.
signal began
signal changed(value: Variant)

const HUES: PackedColorArray = [
	Color(1, 0, 0),
	Color(1, 1, 0),
	Color(0, 1, 0),
	Color(0, 1, 1),
	Color(0, 0, 1),
	Color(1, 0, 1),
	Color(1, 0, 0),
]
## Whole numbers with this many values or fewer are buttons.
const MOST_CHIPS: int = 9

var param: KitParam
var slider: LabSlider = null
var chips: LabChips = null
var swatch: ColorRect = null
var colour_sliders: Array[LabSlider] = []

var _hsv: Vector3 = Vector3(0.0, 0.0, 1.0)


func _init(described: KitParam, spots: Dictionary, prefix: String) -> void:
	param = AlienRule.counted(described)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var few: bool = param.most - param.least < MOST_CHIPS
	if param.kind == KitParam.Kind.NUMBER:
		slider = _slider(param.least, param.most)
		slider.band = param.usual
		slider.unit = param.unit
		slider.text_width = 92.0
		spots[prefix] = slider
	elif param.kind == KitParam.Kind.COLOUR:
		_build_colour(spots, prefix)
	elif param.kind == KitParam.Kind.WHOLE and not few:
		slider = _slider(param.least, param.most)
		slider.whole = true
		spots[prefix] = slider
	else:
		_build_chips(spots, prefix)


## Show a value without telling anyone.
func show_value(value: Variant) -> void:
	if slider != null:
		slider.show_value(float(value))
	elif chips != null:
		chips.show_value(value)
	elif swatch != null:
		var colour: Color = value
		if not Color.from_hsv(_hsv.x, _hsv.y, _hsv.z).is_equal_approx(colour):
			_hsv = Vector3(colour.h, colour.s, colour.v)
		_show_colour()


## Mark another value on the slider (the alien's, on a recipe's).
func show_mark(value: Variant) -> void:
	if slider != null:
		slider.mark = float(value) if value != null else NAN
		slider.queue_redraw()


func _slider(from: float, to: float) -> LabSlider:
	var made: LabSlider = LabSlider.new()
	made.least = from
	made.most = to
	made.began.connect(began.emit)
	made.moved.connect(func() -> void: changed.emit(param.tidy(made.value)))
	add_child(made)
	return made


func _build_chips(spots: Dictionary, prefix: String) -> void:
	var values: Array = param.choice_values()
	var words: PackedStringArray = PackedStringArray()
	for value: Variant in values:
		words.append(param.word_of(value))
	chips = LabChips.new(words, values)
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.clicked.connect(_on_chip)
	add_child(chips)
	spots[prefix] = chips
	for index: int in values.size():
		spots["%s=%s" % [prefix, words[index]]] = chips.buttons[index]


func _on_chip(value: Variant, _down: bool) -> void:
	began.emit()
	changed.emit(value)


func _build_colour(spots: Dictionary, prefix: String) -> void:
	swatch = ColorRect.new()
	swatch.custom_minimum_size = Vector2(34, 58)
	add_child(swatch)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(stack)
	for part: int in 3:
		var made: LabSlider = LabSlider.new()
		made.custom_minimum_size = Vector2(120, 19)
		made.text_width = 74.0
		made.unit = ["hue", "colour", "light"][part]
		made.began.connect(began.emit)
		made.moved.connect(_on_colour_moved.bind(part))
		stack.add_child(made)
		colour_sliders.append(made)
		spots["%s:%s" % [prefix, ["hue", "saturation", "brightness"][part]]] = made
	spots[prefix] = swatch
	colour_sliders[0].gradient = HUES


func _on_colour_moved(part: int) -> void:
	_hsv[part] = colour_sliders[part].value
	_show_colour()
	changed.emit(Color.from_hsv(_hsv.x, _hsv.y, _hsv.z))


func _show_colour() -> void:
	swatch.color = Color.from_hsv(_hsv.x, _hsv.y, _hsv.z)
	for part: int in 3:
		colour_sliders[part].show_value(_hsv[part])
	var pure: Color = Color.from_hsv(_hsv.x, 1.0, maxf(_hsv.z, 0.2))
	colour_sliders[1].gradient = [Color.from_hsv(0.0, 0.0, maxf(_hsv.z, 0.2)), pure]
	colour_sliders[2].gradient = [Color.BLACK, Color.from_hsv(_hsv.x, _hsv.y, 1.0)]
	for made: LabSlider in colour_sliders:
		made.queue_redraw()
