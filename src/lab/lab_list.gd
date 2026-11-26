class_name LabList
extends PanelContainer
## A list to choose one thing from, over the stage: the saved aliens, the
## recipes, the songs. One click chooses; Escape or "close" puts it away.

signal chosen(value: String)

var spots: Dictionary

var _title: Label
var _entries: VBoxContainer
var _ids: PackedStringArray = PackedStringArray()


func _init(where: Dictionary) -> void:
	spots = where
	var frame: StyleBoxFlat = LabTheme.box(LabTheme.PANEL, LabTheme.LINE, 8, 12)
	frame.set_content_margin_all(14)
	add_theme_stylebox_override("panel", frame)
	visible = false
	custom_minimum_size = Vector2(360, 0)
	var column: VBoxContainer = VBoxContainer.new()
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	_title = LabTheme.label("", LabTheme.BIG)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var close: Button = LabTheme.button("close")
	close.pressed.connect(func() -> void: visible = false)
	top.add_child(close)
	spots["list-close"] = close
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_entries)


## Show the list: `entries` are [words shown, what choosing it gives].
func open(title: String, entries: Array[PackedStringArray]) -> void:
	_title.text = title
	for id: String in _ids:
		spots.erase(id)
	_ids.clear()
	for child: Node in _entries.get_children():
		child.free()
	if entries.is_empty():
		_entries.add_child(LabTheme.label("nothing yet", LabTheme.SIZE, LabTheme.MUTED))
	for entry: PackedStringArray in entries:
		var choice: Button = LabTheme.button(entry[0])
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choice.pressed.connect(_choose.bind(entry[1]))
		_entries.add_child(choice)
		var id: String = "list=%s" % entry[0].to_lower()
		spots[id] = choice
		_ids.append(id)
	visible = true


func _choose(value: String) -> void:
	visible = false
	chosen.emit(value)
