class_name Laptop
extends Instrument
## The laptop: the effects desk on the DJ stand. Its number row is eleven
## whole-song effects, each held for as long as its key is down: bass only,
## highs only, the master filter, a crusher, the glitch, a gate, an echo, a
## freeze, a slowdown, a tape stop and a spin-back. Pressed with the pointer
## or with the same keys of the computer keyboard (1 to 9, 0, minus), any
## number at once.
##
## Focused on it, the camera stands behind the player and looks over the
## laptop at the whole party, which is the point: every effect has a
## picture in the room as well as a sound. Tab looks down at the keys and the
## screen instead.
##
## What is held lives in the `Deck` (`main.deck`), which also takes the keys
## on foot; this is the object, its keys and what pressing them does. The
## object and its lights are `LaptopBody`, the screen `LaptopScreen`.
##
## Docs: "As built by package D" in docs/specs/05-cartridges.md.

const NAME: String = "laptop"

## The effects desk this laptop plays. Whoever makes it says.
var deck: Deck = null
var body: LaptopBody
var screen: LaptopScreen

## The keys of the computer keyboard that are down, by action.
var _typed: Dictionary[StringName, bool] = {}


func _init() -> void:
	super()
	gear_name = NAME
	reach = 2.3
	var top: float = LaptopBody.TOP
	var near: float = LaptopBody.BASE_Z + LaptopBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.5)
	exit_at = Vector3(0.0, 0.0, near + 1.05)
	# Over the player's head, looking past the laptop at the party: the keys
	# and the hands along the bottom of the picture, the crowd above them.
	close_view = View.new(Vector3(0.0, 2.45, 1.35), Vector3(0.0, -1.2, -6.5), 68.0, 0.0)
	# Tab: down at the keys and the screen.
	room_view = View.new(Vector3(0.0, top + 0.82, 0.78), Vector3(0.0, top + 0.02, -0.16), 50.0, 0.4)
	screen = LaptopScreen.new(self)
	body = LaptopBody.new(self, screen)
	add_child(body)
	hands = GearHands.new(Vector3(-0.32, top, near), Vector3(0.32, top, near))
	hands.visible = false
	add_child(hands)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the effects"


func hint() -> String:
	var back: String = "Tab  look at the keys"
	if looking_at_room:
		back = "Tab  look at the party"
	return "hold 1-9  0  -  an effect, as many as you like      %s      Esc  leave" % back


## The effects held right now, by anything.
func held() -> Array[StringName]:
	return deck.held() if deck != null else []


## The key of an effect, by its id.
func key(effect: StringName) -> GearButton:
	return part(String(effect)) as GearButton


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if deck != null:
		deck.hold(pressed.kind, POINTER)


func _release(released: GearPart) -> void:
	if deck != null:
		deck.let_go(released.kind, POINTER)


## The pointer slides from key to key, holding each in turn.
func _slides(_from: GearPart, _onto: GearPart) -> bool:
	return true


func _key(event: InputEvent) -> bool:
	for index: int in Controls.DECK.size():
		var action: StringName = Controls.DECK[index]
		if not event.is_action(action):
			continue
		var effect: StringName = Deck.IDS[index]
		if event.is_action_pressed(action) and not _typed.has(action):
			_typed[action] = true
			if deck != null:
				deck.hold(effect, action)
			hold(action, [part(String(effect))])
		elif event.is_action_released(action):
			_typed.erase(action)
			if deck != null:
				deck.let_go(effect, action)
			let_go(action)
		return true
	return false


func _focus_changed() -> void:
	if focused:
		return
	# Leaving lets go of everything the laptop was holding.
	for action: StringName in _typed:
		let_go(action)
		if deck != null:
			deck.let_go_of(action)
	_typed.clear()
	if deck != null:
		deck.let_go_of(POINTER)
