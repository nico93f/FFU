class_name LabTheme
extends RefCounted
## The look of the alien lab's controls: a plain dark workshop theme, large
## enough to read for an hour. Everything here is a tool, not the game's
## style.

const BACK: Color = Color(0.105, 0.11, 0.135)
const PANEL: Color = Color(0.14, 0.148, 0.178)
const RAISED: Color = Color(0.2, 0.21, 0.25)
const HOVER: Color = Color(0.26, 0.275, 0.325)
const LINE: Color = Color(0.32, 0.335, 0.39)
const TEXT: Color = Color(0.92, 0.93, 0.95)
const MUTED: Color = Color(0.62, 0.65, 0.71)
const FAINT: Color = Color(0.42, 0.44, 0.5)
## What is chosen, and what the kit usually makes.
const ACCENT: Color = Color(0.98, 0.66, 0.28)
const ACCENT_TEXT: Color = Color(0.12, 0.08, 0.03)
const USUAL: Color = Color(0.38, 0.47, 0.56)
## The alien's own value, marked on a recipe's ranges.
const MARK: Color = Color(0.45, 0.86, 0.95)
const CHIP: StringName = &"ChipButton"
const SIZE: int = 15
const SMALL: int = 13
const BIG: int = 18


static func make() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = SIZE
	for type: String in ["Label", "Button", "LineEdit", "SpinBox", "TooltipLabel"]:
		theme.set_color("font_color", type, TEXT)
	theme.set_color("font_hover_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", ACCENT_TEXT)
	theme.set_color("font_hover_pressed_color", "Button", ACCENT_TEXT)
	theme.set_color("font_focus_color", "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", FAINT)
	theme.set_stylebox("normal", "Button", box(RAISED))
	theme.set_stylebox("hover", "Button", box(HOVER))
	theme.set_stylebox("pressed", "Button", box(ACCENT))
	theme.set_stylebox("hover_pressed", "Button", box(ACCENT.lightened(0.12)))
	theme.set_stylebox("disabled", "Button", box(PANEL))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	# Chips: the small buttons of a choice, narrower.
	theme.set_type_variation(CHIP, "Button")
	theme.set_stylebox("normal", CHIP, box(RAISED, Color.TRANSPARENT, 5, 3))
	theme.set_stylebox("hover", CHIP, box(HOVER, Color.TRANSPARENT, 5, 3))
	theme.set_stylebox("pressed", CHIP, box(ACCENT, Color.TRANSPARENT, 5, 3))
	theme.set_stylebox("hover_pressed", CHIP, box(ACCENT.lightened(0.12), Color.TRANSPARENT, 5, 3))
	theme.set_stylebox("disabled", CHIP, box(PANEL, Color.TRANSPARENT, 5, 3))
	theme.set_stylebox("normal", "LineEdit", box(BACK, LINE))
	theme.set_stylebox("focus", "LineEdit", box(BACK, ACCENT))
	theme.set_stylebox("read_only", "LineEdit", box(PANEL))
	theme.set_color("caret_color", "LineEdit", ACCENT)
	theme.set_color("selection_color", "LineEdit", ACCENT.darkened(0.4))
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, Color.TRANSPARENT, 0))
	theme.set_stylebox("panel", "TooltipPanel", box(BACK, LINE))
	theme.set_stylebox("scroll", "VScrollBar", box(BACK, Color.TRANSPARENT, 3, 2))
	theme.set_stylebox("grabber", "VScrollBar", box(LINE, Color.TRANSPARENT, 3, 3))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(HOVER, Color.TRANSPARENT, 3, 3))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(ACCENT, Color.TRANSPARENT, 3, 3))
	theme.set_constant("separation", "HBoxContainer", 6)
	theme.set_constant("separation", "VBoxContainer", 6)
	theme.set_constant("h_separation", "HFlowContainer", 4)
	theme.set_constant("v_separation", "HFlowContainer", 4)
	return theme


## A rounded box in a colour, with an edge if one is given.
static func box(
	fill: Color, edge: Color = Color.TRANSPARENT, radius: int = 5, margin: int = 6
) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.set_corner_radius_all(radius)
	made.content_margin_left = margin + 2
	made.content_margin_right = margin + 2
	made.content_margin_top = clampi(margin - 2, 2, 4)
	made.content_margin_bottom = clampi(margin - 2, 2, 4)
	if edge.a > 0.0:
		made.border_color = edge
		made.set_border_width_all(1)
	return made


## A label in the lab's words.
static func label(text: String, size: int = SIZE, color: Color = TEXT) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	return made


## A button that never takes the keyboard's focus, so the lab's shortcuts
## always work.
static func button(text: String, toggle: bool = false, size: int = SIZE) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.toggle_mode = toggle
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_size_override("font_size", size)
	return made
