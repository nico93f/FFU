class_name DawPage
extends RefCounted
## The party laptop's DAW: what is where on its screen and what pressing it
## does. The screen is a touchscreen: every control is a `ScreenSpot` put on
## the rectangle the picture draws it in (`spots`), so the pointer works it
## where it is seen and a finger goes there. `LaptopScreen` draws it.
##
## Two tabs and a column that is always there:
## - MIX: a strip for every track of the stage, the left side's on the left:
##   its name and cartridge, a meter and fader, M and S, FILTER (left a
##   low-pass, right a high-pass), ECHO and SPACE sends. The side heard is lit.
## - FX: the laptop's eleven effects as big pads, held while pressed.
## - The SWITCH column: the side heard, the next, SWITCH (on the next bar
##   line) and AT ONCE, and an effect fired into the switch: held from the
##   press until the switch lands.
##
## Ids, for tests and `tools/shot.sh` (`tap=laptop/mute:3`): `tab:mix`,
## `tab:fx`, `back`, `strip:I`, `fader:I`, `mute:I`, `solo:I`, `filter:I`,
## `echo:I`, `space:I` (I the track, 0 to 11, in `StageDesk.tracks()`
## order), `fx:EFFECT` (`fx:glitch`), `switch`, `switch_now`, `into:EFFECT`
## (`into:none`), and in the glance `screen`, the whole picture.
##
## Everything it does to the stage goes through the laptop's `StageDesk`.

const WIDTH: float = 1280.0
const HEIGHT: float = 720.0
const MIX: int = 0
const FX: int = 1
const TABS: Array[String] = ["mix", "fx"]
## The holder of the effect fired into a switch, in the `Deck`.
const INTO: StringName = &"into_switch"
## The effects that may be fired into a switch, after none.
const INTO_EFFECTS: Array[StringName] = [
	&"", &"glitch", &"echo", &"filter", &"gate", &"lows", &"highs", &"crush"
]

const HEADER: Rect2 = Rect2(0.0, 0.0, WIDTH, 60.0)
const AREA: Rect2 = Rect2(12.0, 72.0, 976.0, 636.0)
const COLUMN: Rect2 = Rect2(1000.0, 72.0, 268.0, 636.0)
const SIDE_GAP: float = 16.0
## A strip, from the top of the area: the side's name, then each control.
const SIDE_ROW: float = 30.0
const NAME_TALL: float = 66.0
const FADER_TALL: float = 290.0
const BUTTON_TALL: float = 44.0
const KNOB_TALL: float = 50.0
const GAP: float = 8.0
## What a pixel dragged and a click of the wheel move, on the screen.
const FADER_PER_PIXEL: float = 1.0 / 280.0
const KNOB_PER_PIXEL: float = 1.0 / 160.0
const FADER_PER_CLICK: float = 0.04
const KNOB_PER_CLICK: float = 0.08
const FINE: float = 0.25
const LEVEL_KEY_STEP: float = 0.05

## The tab shown.
var tab: int = MIX
## The strip the keys work on (M, S, up and down), by index.
var chosen: int = 0
## The effect fired into the next switch, or none (`&""`).
var into: StringName = &""
## The stage's tracks, read once a frame (`update`).
var tracks: Array[Dictionary] = []
## Where each control is on the picture, by id, for the view shown.
var spots: Dictionary[String, Rect2] = {}
## The node on the screen that the spots lie on (`LaptopBody` makes it).
var surface: Node3D

var _laptop: Laptop
var _spots: Dictionary[String, ScreenSpot] = {}
var _laid_for: Array = []
## The effect held into the switch, and until when (msec) if the switch was
## at once.
var _into_held: StringName = &""
var _into_until: int = -1


func _init(laptop: Laptop) -> void:
	_laptop = laptop


## Once a frame: the tracks, the layout if it changed, the effect fired into
## the switch let go once it has landed.
func update() -> void:
	tracks = _laptop.desk.tracks()
	chosen = clampi(chosen, 0, maxi(tracks.size() - 1, 0))
	var wanted: Array = [_laptop.daw, tab, _sides()]
	if wanted != _laid_for:
		_laid_for = wanted
		_lay_out()
	if _into_held != &"":
		var over: bool = not _laptop.desk.switch_waiting()
		if _into_until >= 0:
			over = Time.get_ticks_msec() >= _into_until
		if over:
			_let_go_into()


## The id of the track at an index, or null.
func id_of(index: int) -> Variant:
	return tracks[index]["id"] if index >= 0 and index < tracks.size() else null


## The rectangle of a track's whole strip, and of the side it is on.
func strip_rect(index: int) -> Rect2:
	var side: int = int(tracks[index]["side"])
	var along: int = 0
	var count: int = 0
	for other: int in tracks.size():
		if int(tracks[other]["side"]) == side:
			if other < index:
				along += 1
			count += 1
	var group: Rect2 = side_rect(side)
	var wide: float = group.size.x / maxi(count, 6)
	var top: float = group.position.y + SIDE_ROW
	return Rect2(group.position.x + along * wide + 3.0, top, wide - 6.0, group.end.y - top - 4.0)


static func side_rect(side: int) -> Rect2:
	var wide: float = (AREA.size.x - SIDE_GAP) / 2.0
	return Rect2(AREA.position.x + side * (wide + SIDE_GAP), AREA.position.y, wide, AREA.size.y)


## A control of a strip: `name`, `fader`, `mute`, `solo`, `filter`, `echo`,
## `space`.
func control_rect(index: int, control: String) -> Rect2:
	var strip: Rect2 = strip_rect(index)
	var x: float = strip.position.x
	var wide: float = strip.size.x
	var fader_top: float = strip.position.y + NAME_TALL + GAP
	var buttons: float = fader_top + FADER_TALL + GAP
	var knob: float = buttons + BUTTON_TALL + GAP
	var half: float = (wide - 4.0) / 2.0
	var rects: Dictionary[String, Rect2] = {
		"name": Rect2(strip.position, Vector2(wide, NAME_TALL)),
		"fader": Rect2(x, fader_top, wide, FADER_TALL),
		"mute": Rect2(x, buttons, half, BUTTON_TALL),
		"solo": Rect2(x + half + 4.0, buttons, half, BUTTON_TALL),
		"filter": Rect2(x, knob, wide, KNOB_TALL),
		"echo": Rect2(x, knob + KNOB_TALL + GAP, wide, KNOB_TALL),
		"space": Rect2(x, knob + (KNOB_TALL + GAP) * 2.0, wide, KNOB_TALL),
	}
	return rects.get(control, Rect2())


## An effect's pad on the FX tab: four a row.
static func pad_rect(index: int) -> Rect2:
	var wide: float = (AREA.size.x - 3.0 * 12.0) / 4.0
	var tall: float = (AREA.size.y - 2.0 * 12.0) / 3.0
	var at: Vector2 = (
		AREA.position + Vector2((index % 4) * (wide + 12.0), (index / 4) * (tall + 12.0))
	)
	return Rect2(at, Vector2(wide, tall))


## The SWITCH column's parts: `heard`, `next`, `switch`, `now`, `into`
## (the words over the chips).
static func column_rect(part: String) -> Rect2:
	var x: float = COLUMN.position.x
	var wide: float = COLUMN.size.x
	match part:
		"heard":
			return Rect2(x, COLUMN.position.y, wide, 120.0)
		"next":
			return Rect2(x, COLUMN.position.y + 124.0, wide, 40.0)
		"switch":
			return Rect2(x, COLUMN.position.y + 170.0, wide, 160.0)
		"now":
			return Rect2(x, COLUMN.position.y + 338.0, wide, 44.0)
		"into":
			return Rect2(x, COLUMN.position.y + 390.0, wide, 26.0)
	return Rect2()


## A chip of what is fired into the switch: two a row.
static func chip_rect(index: int) -> Rect2:
	var wide: float = (COLUMN.size.x - 8.0) / 2.0
	var top: float = column_rect("into").end.y + 4.0
	return Rect2(
		COLUMN.position.x + (index % 2) * (wide + 8.0), top + (index / 2) * 54.0, wide, 46.0
	)


static func tab_rect(index: int) -> Rect2:
	return Rect2(16.0 + index * 148.0, 8.0, 140.0, 44.0)


static func back_rect() -> Rect2:
	return Rect2(WIDTH - 180.0, 8.0, 168.0, 44.0)


static func into_id(effect: StringName) -> String:
	return "into:%s" % ("none" if effect == &"" else String(effect))


## What a spot of the screen does when pressed. False if it is not one.
func press(part: GearPart) -> bool:
	if not part is ScreenSpot:
		return false
	var desk: StageDesk = _laptop.desk
	var what: String = part.id.get_slice(":", 1)
	match part.kind:
		&"screen":
			_laptop.show_daw(true)
		&"back":
			_laptop.show_daw(false)
		&"tab":
			tab = maxi(TABS.find(what), 0)
		&"strip", &"fader", &"filter", &"echo", &"space":
			chosen = part.index
		&"mute":
			chosen = part.index
			desk.set_mute(id_of(part.index), not desk.muted(id_of(part.index)))
		&"solo":
			chosen = part.index
			desk.set_solo(id_of(part.index), not desk.soloed(id_of(part.index)))
		&"fx":
			if _laptop.deck != null:
				_laptop.deck.hold(StringName(what), Instrument.POINTER)
		&"switch":
			switch(false)
		&"switch_now":
			switch(true)
		&"into":
			into = &"" if what == "none" else StringName(what)
	return true


func release(part: GearPart) -> void:
	if part is ScreenSpot and part.kind == &"fx" and _laptop.deck != null:
		_laptop.deck.let_go(StringName(part.id.get_slice(":", 1)), Instrument.POINTER)


## The pointer slides from pad to pad of the FX tab.
func slides(from: GearPart, onto: GearPart) -> bool:
	return from is ScreenSpot and onto is ScreenSpot and from.kind == &"fx" and onto.kind == &"fx"


## Dragging a fader (up is louder) or a knob (right or up is more).
func drag(part: GearPart, by: Vector2, fine: bool) -> bool:
	if not part is ScreenSpot:
		return false
	var scale: float = FINE if fine else 1.0
	if part.kind == &"fader":
		return _move(part, -by.y * FADER_PER_PIXEL * scale)
	return _move(part, (by.x - by.y) * KNOB_PER_PIXEL * scale)


func wheel(part: GearPart, notches: int, fine: bool) -> bool:
	if not part is ScreenSpot:
		return false
	var scale: float = notches * (FINE if fine else 1.0)
	var step: float = FADER_PER_CLICK if part.kind == &"fader" else KNOB_PER_CLICK
	return _move(part, step * scale)


## A double click puts a fader or a knob back.
func reset(part: GearPart) -> void:
	var desk: StageDesk = _laptop.desk
	var id: Variant = id_of(part.index)
	match part.kind:
		&"fader":
			desk.set_level(id, StageDesk.LEVEL)
		&"filter":
			desk.set_filter(id, 0.0)
		&"echo", &"space":
			desk.set_send(id, part.kind, 0.0)


## SWITCH: the other side on the next bar line (or at once), with the
## effect chosen held into it.
func switch(at_once: bool) -> void:
	_let_go_into()
	_laptop.desk.switch_side(at_once)
	if into == &"" or _laptop.deck == null:
		return
	var waits: bool = _laptop.desk.switch_waiting()
	if at_once or waits:
		_into_held = into
		_into_until = -1
		if not waits:
			# At once: a beat of it, over the change.
			_into_until = Time.get_ticks_msec() + int(60000.0 / maxf(Music.song.tempo, 20.0))
		_laptop.deck.hold(_into_held, INTO)


## The keys of the computer keyboard the page takes: Space (SWITCH, with
## Shift at once), M and S (the chosen strip's mute and solo), left and right
## (choose a strip), up and down (its fader), F (the other tab).
func key(event: InputEventKey) -> bool:
	var code: Key = event.physical_keycode
	if not code in [KEY_SPACE, KEY_M, KEY_S, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_F]:
		return false
	if not event.pressed:
		_laptop.let_go(code)
		return true
	var repeats: bool = code in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
	if event.echo and not repeats:
		return true
	var desk: StageDesk = _laptop.desk
	var id: Variant = id_of(chosen)
	var touched: String = ""
	match code:
		KEY_SPACE:
			switch(event.shift_pressed or _laptop.shift)
			touched = "switch_now" if event.shift_pressed or _laptop.shift else "switch"
		KEY_M:
			if id != null:
				desk.set_mute(id, not desk.muted(id))
			touched = "mute:%d" % chosen
		KEY_S:
			if id != null:
				desk.set_solo(id, not desk.soloed(id))
			touched = "solo:%d" % chosen
		KEY_LEFT, KEY_RIGHT:
			chosen = posmod(chosen + (1 if code == KEY_RIGHT else -1), maxi(tracks.size(), 1))
			touched = "strip:%d" % chosen
		KEY_UP, KEY_DOWN:
			if id != null:
				var by: float = LEVEL_KEY_STEP * (1.0 if code == KEY_UP else -1.0)
				desk.set_level(id, desk.level(id) + by)
			touched = "fader:%d" % chosen
		KEY_F:
			tab = FX if tab == MIX else MIX
	var spot: ScreenSpot = _spots.get(touched)
	if spot != null and spot.is_visible_in_tree():
		_laptop.hold(code, [spot])
	return true


## The spot standing for an effect on the FX tab, if it is shown.
func pad(effect: StringName) -> GearPart:
	var spot: ScreenSpot = _spots.get("fx:%s" % effect)
	return spot if spot != null and spot.is_visible_in_tree() else null


## Let go of whatever the page holds (leaving the laptop).
func let_go() -> void:
	_let_go_into()


# --- inside ---


func _move(part: GearPart, by: float) -> bool:
	var desk: StageDesk = _laptop.desk
	var id: Variant = id_of(part.index)
	if id == null:
		return false
	chosen = part.index
	match part.kind:
		&"fader":
			desk.set_level(id, desk.level(id) + by)
		&"filter":
			var was: float = desk.filter(id)
			var made: float = clampf(was + by, -1.0, 1.0)
			# Through the middle it stops at nothing, once.
			if signf(was) != signf(made) and was != 0.0:
				made = 0.0
			desk.set_filter(id, made)
		&"echo", &"space":
			desk.set_send(id, part.kind, desk.send(id, part.kind) + by)
		_:
			return false
	return true


func _let_go_into() -> void:
	if _into_held != &"" and _laptop.deck != null:
		_laptop.deck.let_go(_into_held, INTO)
	_into_held = &""
	_into_until = -1


## Which side each track is on: the layout changes with it.
func _sides() -> PackedInt32Array:
	var sides: PackedInt32Array = PackedInt32Array()
	for track: Dictionary in tracks:
		sides.append(int(track["side"]))
	return sides


## The spots where the layout says, for the view shown; the others hidden.
func _lay_out() -> void:
	spots.clear()
	if not _laptop.daw:
		spots["screen"] = Rect2(0.0, 0.0, WIDTH, HEIGHT)
	else:
		_lay_out_daw()
	var pixels: Vector2 = Vector2(WIDTH, HEIGHT)
	for id: String in _spots:
		if not spots.has(id):
			_spots[id].visible = false
	for id: String in spots:
		var spot: ScreenSpot = _spots.get(id)
		if spot == null:
			spot = ScreenSpot.new(id)
			_laptop.add_part(spot, surface, Vector3.ZERO)
			_spots[id] = spot
		spot.place(spots[id], pixels, LaptopBody.SCREEN_SIZE)
		spot.visible = true


func _lay_out_daw() -> void:
	for index: int in TABS.size():
		spots["tab:%s" % TABS[index]] = tab_rect(index)
	spots["back"] = back_rect()
	spots["switch"] = column_rect("switch")
	spots["switch_now"] = column_rect("now")
	for index: int in INTO_EFFECTS.size():
		spots[into_id(INTO_EFFECTS[index])] = chip_rect(index)
	if tab == FX:
		for index: int in Deck.IDS.size():
			spots["fx:%s" % Deck.IDS[index]] = pad_rect(index)
		return
	for index: int in tracks.size():
		spots["strip:%d" % index] = control_rect(index, "name")
		for control: String in ["fader", "mute", "solo", "filter", "echo", "space"]:
			spots["%s:%d" % [control, index]] = control_rect(index, control)
