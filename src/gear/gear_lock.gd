class_name GearLock
extends RefCounted
## What may be pressed on an instrument while something holds it to that
## (`Instrument.lock`): a guided recipe's step, which lets only the parts it
## asks for work. Everything else on the instrument does nothing meanwhile:
## the pointer, the wheel and the keys are stopped in `Instrument`, at the
## one place each comes in.
##
## Never stopped: PLAY, the instrument's MUTE and SOLO, the view (Tab),
## leaving (Esc, the interact key), the function keys.

## What to do with a key: give it to the instrument, stop it here, or leave
## it for whoever comes after (leaving, the function keys).
enum Verdict { PASS, SWALLOW, LEAVE_ALONE }

## Parts that always work, by id.
const FREE_PARTS: PackedStringArray = ["play", "all_mute", "all_solo"]

## The ids of the parts that work.
var parts: PackedStringArray = PackedStringArray()
## The keys that work, as physical keycodes.
var keys: PackedInt32Array = PackedInt32Array()


func allows(part: GearPart) -> bool:
	return part != null and (part.id in parts or part.id in FREE_PARTS)


## What to do with a key or an action.
func verdict(event: InputEvent) -> Verdict:
	if event.is_action(Controls.CANCEL) or event.is_action(Controls.INTERACT):
		return Verdict.LEAVE_ALONE
	if event.is_action(Controls.PLAY_TOGGLE) or event.is_action(Controls.GEAR_VIEW):
		return Verdict.PASS
	var pressed: InputEventKey = event as InputEventKey
	var code: int = pressed.physical_keycode if pressed != null else KEY_NONE
	var function_key: bool = code >= KEY_F1 and code <= KEY_F12
	if function_key or code in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
		return Verdict.LEAVE_ALONE
	# A key coming up is always let through: nothing stays held down.
	if not event.is_pressed() or (pressed != null and code in keys):
		return Verdict.PASS
	return Verdict.SWALLOW
