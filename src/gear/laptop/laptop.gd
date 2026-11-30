class_name Laptop
extends Instrument
## The laptop at the stage: the party's effects desk, and a DAW for the
## stage. Its number row is eleven whole-song effects, each held for as long
## as its key is down: bass only, highs only, the master filter, a crusher,
## the glitch, a gate, an echo, a freeze, a slowdown, a tape stop and a
## spin-back. Pressed with the pointer or with the same keys of the computer
## keyboard (1 to 9, 0, minus), any number at once.
##
## Two views. The glance: the camera stands behind the player and looks over
## the laptop at the whole party, which is the point: every effect has a
## picture in the room as well as a sound; the screen is small at the bottom.
## The DAW (Tab, or a click on the screen): the camera moves in until the
## laptop's screen nearly fills the picture, and the screen is worked with the
## pointer (`DawPage`): MIX, a strip for every track of both sides of the
## stage; FX, the effects as big pads; and always the side heard and SWITCH.
## Tab or Esc goes back to the glance. Its keys work in both views: Space
## switches sides, M and S mute and solo the chosen strip, left and right
## choose it, up and down move its fader, F the other tab.
##
## What is held lives in the `Deck` (`main.deck`), which also takes the keys
## on foot; the stage is reached through `desk` (`StageDesk`). The object and
## its lights are `LaptopBody`, the screen `LaptopScreen`.
##
## Docs: "As built by package D" in docs/specs/05-cartridges.md, and "As
## built by package K" in docs/specs/11-song-structure.md.

const NAME: String = "laptop"
## How far the camera is from the screen in the DAW view, in metres, and its
## lens: the screen nearly fills a picture of 16 by 9 (86 % of it). The
## camera is raised along the screen by `DAW_RAISED`, so that the screen sits
## a little low in the picture, under the line of hints at the top.
const DAW_DISTANCE: float = 0.86
const DAW_LENS: float = 40.0
const DAW_RAISED: float = 0.03
## Where the hands wait in the DAW view: this far out to either side of the
## screen's middle, this high over the keys.
const SCREEN_HANDS: Vector2 = Vector2(0.72, 0.1)
## The kinds of the DAW's spots that are a strip's (`DawPage`), named by its
## track on the line under the hint.
const STRIP_KINDS: Array[StringName] = [
	&"strip", &"fader", &"mute", &"solo", &"filter", &"echo", &"space"
]

## The effects desk this laptop plays. Whoever makes it says.
var deck: Deck = null
## The stage: its tracks, the side heard, SWITCH.
var desk: StageDesk
var body: LaptopBody
var screen: LaptopScreen
## The DAW on the screen.
var page: DawPage
## Whether the camera is in at the screen (the DAW) rather than over the
## laptop at the party (the glance).
var daw: bool = false

## The keys of the computer keyboard that are down, by action.
var _typed: Dictionary[StringName, bool] = {}
var _glance_view: View
var _daw_view: View
var _keys_hands: GearHands
var _screen_hands: GearHands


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
	_glance_view = View.new(Vector3(0.0, 2.45, 1.35), Vector3(0.0, -1.2, -6.5), 68.0, 0.0)
	# Square on to the screen, near enough that it nearly fills the picture.
	var middle: Vector3 = LaptopBody.screen_middle()
	var facing: Vector3 = LaptopBody.screen_facing()
	var raised: Vector3 = middle + facing.cross(Vector3.RIGHT) * DAW_RAISED
	_daw_view = View.new(raised + facing * DAW_DISTANCE, raised - facing * 0.02, DAW_LENS, 1.0)
	close_view = _glance_view
	room_view = _glance_view
	desk = StageDesk.new()
	add_child(desk)
	page = DawPage.new(self)
	screen = LaptopScreen.new(self)
	body = LaptopBody.new(self, screen)
	add_child(body)
	_keys_hands = GearHands.new(Vector3(-0.32, top, near), Vector3(0.32, top, near))
	var beside: Vector3 = middle + Vector3(SCREEN_HANDS.x, 0.0, 0.0)
	beside.y = top + SCREEN_HANDS.y
	_screen_hands = GearHands.new(beside * Vector3(-1.0, 1.0, 1.0), beside, 0.0)
	for pair: GearHands in [_keys_hands, _screen_hands]:
		pair.visible = false
		add_child(pair)
	hands = _keys_hands


func _ready() -> void:
	# (Entering the tree switched it on.)
	_screen_hands.set_process(false)


func _process(_delta: float) -> void:
	page.update()


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the effects, mix the stage"


func hint() -> String:
	if daw:
		return (
			"click  mix, mute, solo, effects      left right  a track   M  mute   S  solo"
			+ "   up down  level      F  mix / fx      Space  switch      Tab  the party"
			+ "      Esc  back"
		)
	return (
		"hold 1-9  0  -  an effect      Space  switch sides      M  mute   S  solo"
		+ "      Tab  the screen      Esc  leave"
	)


## The effects held right now, by anything.
func held() -> Array[StringName]:
	return deck.held() if deck != null else []


## The key of an effect, by its id.
func key(effect: StringName) -> GearButton:
	return part(String(effect)) as GearButton


## In at the screen, the DAW, or back out over the laptop at the party.
func show_daw(on: bool) -> void:
	if on == daw:
		return
	daw = on
	# What the pointer was on is not there any more.
	release()
	_hover(null)
	close_view = _daw_view if daw else _glance_view
	var other: GearHands = _screen_hands if daw else _keys_hands
	hands.lift_all()
	hands.appear(false)
	hands = other
	hands.appear(focused)
	page.update()
	_point_camera()


## A double click puts a fader or a knob of the screen back.
func press(pressed: GearPart, double_click: bool = false) -> void:
	super(pressed, double_click)
	if double_click:
		page.reset(pressed)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if page.press(pressed):
		return
	if deck != null:
		deck.hold(pressed.kind, POINTER)


func _release(released: GearPart) -> void:
	if released is ScreenSpot:
		page.release(released)
	elif deck != null:
		deck.let_go(released.kind, POINTER)


## For the line under the hint (iteration 17, package A): an effect by its
## name, a strip's control by its track and where it stands, the rest of the
## screen by what it does.
func _names(on: GearPart) -> String:
	var words: String = ""
	var what: String = on.id.get_slice(":", 1)
	if not on is ScreenSpot:
		if Deck.IDS.has(on.kind):
			words = "%s  held while pressed" % Deck.label_of(on.kind)
	elif on.kind in STRIP_KINDS:
		words = _strip_names(on)
	else:
		match on.kind:
			&"screen":
				words = "THE SCREEN  click: the stage's mixer, Tab"
			&"back":
				words = "BACK TO THE PARTY  Tab"
			&"tab":
				words = "%s  the tab" % what.to_upper()
			&"switch":
				words = "SWITCH SIDES  on the next bar line"
			&"switch_now":
				words = "SWITCH SIDES  at once"
			&"fx":
				words = "%s  held while pressed" % Deck.label_of(StringName(what))
			&"into":
				var effect: String = (
					"nothing" if what == "none" else Deck.label_of(StringName(what))
				)
				words = "INTO THE SWITCH  %s" % effect
	return words if not words.is_empty() else super(on)


## A strip's control on the screen by its track and where it stands.
func _strip_names(on: GearPart) -> String:
	if on.index < 0 or on.index >= page.tracks.size():
		return ""
	var id: Variant = page.id_of(on.index)
	var track: String = str(page.tracks[on.index].get("name", "")).to_upper()
	var words: String = ""
	match on.kind:
		&"strip":
			words = track
		&"fader":
			words = "%s LEVEL  %d%%" % [track, roundi(desk.level(id) * 100.0)]
		&"mute":
			words = "%s MUTE  %s" % [track, "on" if desk.muted(id) else "off"]
		&"solo":
			words = "%s SOLO  %s" % [track, "on" if desk.soloed(id) else "off"]
		&"filter":
			var amount: float = desk.filter(id)
			var shape: String = "low-pass" if amount < 0.0 else "high-pass"
			words = "%s FILTER  %s %d%%" % [track, shape, roundi(absf(amount) * 100.0)]
			if absf(amount) < 0.01:
				words = "%s FILTER  open" % track
		&"echo", &"space":
			var send: int = roundi(desk.send(id, on.kind) * 100.0)
			words = "%s %s  %d%%" % [track, String(on.kind).to_upper(), send]
	return words


## The pointer slides from key to key, holding each in turn, and from pad to
## pad on the screen.
func _slides(from: GearPart, onto: GearPart) -> bool:
	if from is ScreenSpot or onto is ScreenSpot:
		return page.slides(from, onto)
	return true


func _drag(held_part: GearPart, by: Vector2, fine: bool) -> bool:
	return page.drag(held_part, by, fine)


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if not page.wheel(over, notches, fine):
		super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	if event.is_action_pressed(Controls.GEAR_VIEW):
		show_daw(not daw)
		return true
	if daw and event.is_action_pressed(Controls.CANCEL):
		show_daw(false)
		return true
	for index: int in Controls.DECK.size():
		var action: StringName = Controls.DECK[index]
		if not event.is_action(action):
			continue
		var effect: StringName = Deck.IDS[index]
		if event.is_action_pressed(action) and not _typed.has(action):
			_typed[action] = true
			if deck != null:
				deck.hold(effect, action)
			# A finger on its pad, if the screen shows them, or on its key.
			var under: GearPart = page.pad(effect) if daw else null
			hold(action, [under if under != null else part(String(effect))])
		elif event.is_action_released(action):
			_typed.erase(action)
			if deck != null:
				deck.let_go(effect, action)
			let_go(action)
		return true
	var typed: InputEventKey = event as InputEventKey
	if typed == null or typed.ctrl_pressed or typed.alt_pressed or typed.meta_pressed:
		return false
	return page.key(typed)


func _focus_changed() -> void:
	if focused:
		return
	# Leaving lets go of everything the laptop was holding, and the next time
	# starts at the glance.
	for action: StringName in _typed:
		let_go(action)
		if deck != null:
			deck.let_go_of(action)
	_typed.clear()
	if deck != null:
		deck.let_go_of(POINTER)
	page.let_go()
	show_daw(false)
