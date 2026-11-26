class_name LabChips
extends HFlowContainer
## A row of buttons for choosing among a few things with one click: one of
## them (`multi` false: what the alien is), or any number of them (`multi`
## true: what a recipe allows). Rows wrap when they are long.

## One click on a button, with its value and whether it is now down.
signal clicked(value: Variant, down: bool)

var values: Array = []
var multi: bool = false
var buttons: Array[Button] = []
## Never wrap: as wide as all the buttons side by side (in a bar).
var one_line: bool = false


func _init(words: PackedStringArray, of: Array, many: bool = false, size: int = 14) -> void:
	values = of.duplicate()
	multi = many
	for index: int in words.size():
		var chip: Button = LabTheme.button(words[index], true, size)
		chip.custom_minimum_size = Vector2(28, 26)
		chip.theme_type_variation = LabTheme.CHIP
		chip.pressed.connect(_on_pressed.bind(index))
		add_child(chip)
		buttons.append(chip)


func _ready() -> void:
	if one_line:
		_fit.call_deferred()


## Show which is chosen, without telling anyone.
func show_value(value: Variant) -> void:
	for index: int in values.size():
		buttons[index].set_pressed_no_signal(KitParam.among([value], values[index]))


## Show which are allowed, without telling anyone.
func show_values(chosen: Array) -> void:
	for index: int in values.size():
		buttons[index].set_pressed_no_signal(KitParam.among(chosen, values[index]))


## The values whose buttons are down.
func picked() -> Array:
	var found: Array = []
	for index: int in values.size():
		if buttons[index].button_pressed:
			found.append(values[index])
	return found


func button_for(value: Variant) -> Button:
	for index: int in values.size():
		if KitParam.among([value], values[index]):
			return buttons[index]
	return null


## The button with this word on it.
func button_called(word: String) -> Button:
	for chip: Button in buttons:
		if chip.text == word:
			return chip
	return null


func _fit() -> void:
	var wide: float = 0.0
	for chip: Button in buttons:
		wide += chip.get_combined_minimum_size().x
	wide += get_theme_constant("h_separation") * maxi(buttons.size() - 1, 0)
	custom_minimum_size.x = wide


func _on_pressed(index: int) -> void:
	if not multi:
		show_value(values[index])
	clicked.emit(values[index], buttons[index].button_pressed)
