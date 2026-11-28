class_name StageDesk
extends Node
## The party laptop's way to the stage: every track of both sides, its level,
## mute, solo, filter and sends, the side heard and its SWITCH. The one place
## the laptop's DAW (`DawPage`, `LaptopScreen`) touches the stage, so that
## nothing else needs to know how the stage is built.
##
## It asks `Music` (package J's stage: `stage_tracks`, `set_stage_level`...)
## wherever `Music` has the call. Where it has not (before J), it stands in
## with twelve tracks of its own, six a side, the right side heard, whose
## meters follow the party's song, and writes down every call it was given
## in `calls`, so that the screen and the tests work either way.
##
## Tracks are named by the `"id"` the stage gives them, passed back as given.
## The stage has no getters for a track's filter and sends: what was last set
## here is what they show (unless `Music` has `stage_filter`, `stage_send`).

## The side heard changed (from the stage, or the stand-in's bar line).
signal side_switched(side: int)
## What the stage holds changed: a cartridge in or out, a track's settings.
signal changed

const LEFT: int = 0
const RIGHT: int = 1
const SIDES: Array[String] = ["LEFT", "RIGHT"]
const ECHO: StringName = &"echo"
const SPACE: StringName = &"space"
## Where a level starts, and where a double click puts it back.
const LEVEL: float = 1.0
## The stand-in's stage: a side's instruments, by kind and name.
const STAND_IN: Array[Array] = [
	["drums", "DRUMS"],
	["bass", "BASS"],
	["keys", "KEYS"],
	["lead", "LEAD"],
	["drums", "DRUMS 2"],
	["keys", "KEYS 2"],
]
## The party's track a kind's meter follows in the stand-in.
const HEARD_BY: Dictionary[String, StringName] = {
	"drums": &"kick", "bass": &"bass", "keys": &"keys", "lead": &"lead"
}

## What the stand-in was asked, in order: "set_stage_level right_bass 0.50".
## Empty while the stage is `Music`'s.
var calls: PackedStringArray = PackedStringArray()

var _tracks: Array[Dictionary] = []
var _levels: Dictionary = {}
var _mutes: Dictionary = {}
var _solos: Dictionary = {}
var _filters: Dictionary = {}
var _sends: Dictionary = {}
var _side: int = RIGHT
var _waiting: bool = false
var _last_phase: float = 0.0


func _ready() -> void:
	if Music.has_signal(&"side_switched"):
		Music.connect(&"side_switched", _on_side_switched)
	if Music.has_signal(&"stage_changed"):
		Music.connect(&"stage_changed", _on_stage_changed)
	set_process(not real())
	if not real():
		for side: int in 2:
			for made: Array in STAND_IN:
				var called: String = String(made[1]).to_lower().replace(" ", "_")
				var track: Dictionary = {
					"id": StringName("%s_%s" % [SIDES[side].to_lower(), called]),
					"side": side,
					"kind": made[0],
					"name": made[1],
					"gear": "",
					"has_cartridge": false,
					"cartridge": "",
				}
				_tracks.append(track)


## The stand-in's switch lands on the bar line.
func _process(_delta: float) -> void:
	var phase: float = Music.bar_phase
	if _waiting and (phase < _last_phase - 0.5 or not Music.playing):
		_waiting = false
		_side = 1 - _side
		side_switched.emit(_side)
	_last_phase = phase


## Whether the stage is `Music`'s (package J), not the stand-in.
func real() -> bool:
	return Music.has_method(&"stage_tracks")


## Every track of the stage, the left side's first: `{"id", "side" (0 left,
## 1 right), "kind", "name", "gear", "has_cartridge", "cartridge"}`.
func tracks() -> Array[Dictionary]:
	if real():
		var given: Array = Music.call(&"stage_tracks")
		var typed: Array[Dictionary] = []
		for entry: Variant in given:
			if entry is Dictionary:
				typed.append(entry)
		return typed
	return _tracks


func level(id: Variant) -> float:
	return _ask(&"stage_level", id, _levels.get(id, LEVEL))


func set_level(id: Variant, value: float) -> void:
	_levels[id] = clampf(value, 0.0, 1.0)
	_tell(&"set_stage_level", [id, _levels[id]])


func muted(id: Variant) -> bool:
	return _ask(&"stage_muted", id, _mutes.get(id, false))


func set_mute(id: Variant, on: bool) -> void:
	_mutes[id] = on
	_tell(&"set_stage_mute", [id, on])


func soloed(id: Variant) -> bool:
	return _ask(&"stage_soloed", id, _solos.get(id, false))


func set_solo(id: Variant, on: bool) -> void:
	_solos[id] = on
	_tell(&"set_stage_solo", [id, on])


## -1 a low-pass shut, 0 nothing, 1 a high-pass open.
func filter(id: Variant) -> float:
	return _ask(&"stage_filter", id, _filters.get(id, 0.0))


func set_filter(id: Variant, amount: float) -> void:
	_filters[id] = clampf(amount, -1.0, 1.0)
	_tell(&"set_stage_filter", [id, _filters[id]])


## `which` is `ECHO` or `SPACE`, 0 to 1.
func send(id: Variant, which: StringName) -> float:
	var key: String = "%s/%s" % [id, which]
	if real() and Music.has_method(&"stage_send"):
		return Music.call(&"stage_send", id, which)
	return _sends.get(key, 0.0)


func set_send(id: Variant, which: StringName, amount: float) -> void:
	_sends["%s/%s" % [id, which]] = clampf(amount, 0.0, 1.0)
	_tell(&"set_stage_send", [id, which, _sends["%s/%s" % [id, which]]])


## How loud the track is just now, 0 to 1, for a meter.
func meter(id: Variant) -> float:
	if real() and Music.has_method(&"stage_meter"):
		return Music.call(&"stage_meter", id)
	var track: Dictionary = _track(id)
	if track.is_empty() or int(track["side"]) != _side or muted(id):
		return 0.0
	if not soloed(id) and _side_has_solo():
		return 0.0
	var heard: StringName = HEARD_BY.get(String(track["kind"]), &"")
	var loud: float = Music.level(heard) if heard != &"" else 0.0
	return loud * level(id) * level(id)


func side_heard() -> int:
	return _ask(&"side_heard", null, _side)


## Switch to the other side on the next bar line, or at once.
func switch_side(at_once: bool = false) -> void:
	if real() and Music.has_method(&"switch_side"):
		Music.call(&"switch_side", at_once)
		return
	calls.append("switch_side %s" % at_once)
	if at_once or not Music.playing:
		_waiting = false
		_side = 1 - _side
		side_switched.emit(_side)
	else:
		# Again before it lands calls it off.
		_waiting = not _waiting
		_last_phase = Music.bar_phase


## A switch is on its way to the next bar line.
func switch_waiting() -> bool:
	return _ask(&"switch_waiting", null, _waiting)


# --- inside ---


## `Music`'s answer if it has the call, or the stand-in's.
func _ask(call: StringName, id: Variant, otherwise: Variant) -> Variant:
	if not real() or not Music.has_method(call):
		return otherwise
	return Music.call(call) if id == null else Music.call(call, id)


## Tell `Music`, or write it down.
func _tell(call: StringName, arguments: Array) -> void:
	if real() and Music.has_method(call):
		Music.callv(call, arguments)
		return
	var said: PackedStringArray = PackedStringArray([String(call)])
	for argument: Variant in arguments:
		said.append("%.2f" % argument if argument is float else str(argument))
	calls.append(" ".join(said))
	changed.emit()


func _track(id: Variant) -> Dictionary:
	for track: Dictionary in _tracks:
		if track["id"] == id:
			return track
	return {}


func _side_has_solo() -> bool:
	for track: Dictionary in _tracks:
		if int(track["side"]) == _side and _solos.get(track["id"], false):
			return true
	return false


func _on_side_switched(side: int) -> void:
	side_switched.emit(side)


func _on_stage_changed() -> void:
	changed.emit()
