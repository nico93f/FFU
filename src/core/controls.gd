extends Node
## Autoload. Defines every input action in code, so the bindings live in one
## reviewable place instead of in project.godot.

const MOVE_FORWARD: StringName = &"move_forward"
const MOVE_BACK: StringName = &"move_back"
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const JUMP: StringName = &"jump"
const INTERACT: StringName = &"interact"
const CANCEL: StringName = &"cancel"
const PLAY_TOGGLE: StringName = &"play_toggle"
const FX_HOLD: StringName = &"fx_hold"
const TRACK_PREV: StringName = &"track_prev"
const TRACK_NEXT: StringName = &"track_next"
const FILTER_DOWN: StringName = &"filter_down"
const FILTER_UP: StringName = &"filter_up"


func _enter_tree() -> void:
	_bind(MOVE_FORWARD, [KEY_W, KEY_UP])
	_bind(MOVE_BACK, [KEY_S, KEY_DOWN])
	_bind(MOVE_LEFT, [KEY_A, KEY_LEFT])
	_bind(MOVE_RIGHT, [KEY_D, KEY_RIGHT])
	_bind(JUMP, [KEY_SPACE])
	_bind(INTERACT, [KEY_E])
	_bind(CANCEL, [KEY_ESCAPE])
	_bind(PLAY_TOGGLE, [KEY_SPACE])
	_bind(FX_HOLD, [KEY_F])
	_bind(TRACK_PREV, [KEY_Q])
	_bind(TRACK_NEXT, [KEY_TAB])
	_bind(FILTER_DOWN, [KEY_Z])
	_bind(FILTER_UP, [KEY_X])


func _bind(action: StringName, keys: Array[Key]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key: Key in keys:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
