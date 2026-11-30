class_name ParamDial
extends Dial
## An encoder turning one engine parameter, of the whole song or of a track.
## Built from the engine's own description of the parameter, so it knows the
## range, the curve and the unit without anyone writing them down here.

## The engine's name for the parameter.
var name: String
## The track it belongs to, or `SongPlayer.GLOBAL`.
var track: int
## The song player whose parameter it turns: `Music` unless another is given.
var music: SongPlayer

var _info: Dictionary
## What is left of a drag that has not added up to a whole step yet.
var _carry: float = 0.0


func _init(info: Dictionary, of_track: int, plays: SongPlayer = null) -> void:
	music = plays if plays != null else Music
	_info = info
	name = info["name"]
	label = info["label"]
	group = info["group"]
	track = of_track


## The value as a display should show it: "saw", "1.20 kHz", "350 ms", "35%".
static func format(info: Dictionary, value: float) -> String:
	var named: String = Param.choice(info, value)
	if not named.is_empty():
		return named
	var stepped: bool = info["curve"] == "step"
	var signed: bool = info["min"] < 0.0
	var shown: String = ""
	match info["unit"]:
		"Hz":
			shown = _hertz(value)
		"s":
			shown = _seconds(value)
		"BPM":
			shown = ("%d BPM" if is_equal_approx(value, roundf(value)) else "%.1f BPM") % value
		"":
			if stepped:
				shown = "%d" % value
			elif info["max"] <= 1.0 and info["min"] >= -1.0:
				var percent: int = roundi(value * 100.0)
				shown = ("%+d%%" if signed and percent != 0 else "%d%%") % percent
			else:
				shown = "%.2f" % value
		_:
			var number: String = ("%+d" if signed else "%d") % value
			if not stepped:
				number = ("%+.1f" if signed else "%.1f") % value
			shown = "%s %s" % [number, info["unit"]]
	return shown


static func _hertz(value: float) -> String:
	if value >= 10000.0:
		return "%.1f kHz" % (value / 1000.0)
	if value >= 1000.0:
		return "%.2f kHz" % (value / 1000.0)
	return ("%d Hz" if value >= 100.0 else "%.1f Hz") % value


static func _seconds(value: float) -> String:
	if value >= 1.0:
		return "%.2f s" % value
	return ("%d ms" if value >= 0.01 else "%.1f ms") % (value * 1000.0)


## Where the knob is heard now: in a hand, moved by the section playing (its
## lane, a recording), or the song's own (`SongPlayer.knob_value`), so that
## the ring and the value follow a knob that moves by itself.
func value() -> float:
	return music.knob_value(name, track)


## A drag holds the knob, or lets go of it (`SongPlayer.hold_knob`): what a
## hand recorded on it is written as it comes up.
func grab(on: bool) -> void:
	music.hold_knob(name, track, on)


func moving() -> int:
	return music.knob_state(name, track)


func position() -> float:
	return Param.position(_info, value())


func text() -> String:
	return format(_info, value())


func turn(travel: float) -> void:
	if not _whole():
		_store(Param.value(_info, position() + travel))
		return
	# A stepped parameter moves by whole values, or a small turn would round
	# back to where it was.
	_carry += travel * (float(_info["max"]) - float(_info["min"]))
	var steps: int = int(_carry)
	if steps != 0:
		_carry -= steps
		_store(roundf(value()) + steps)


func click(notches: int, fine: bool = false) -> void:
	if _info["curve"] == "step":
		_store(value() + notches)
	elif _whole():
		# The tempo clicks through whole beats per minute.
		_store((value() if fine else roundf(value())) + notches * (0.1 if fine else 1.0))
	else:
		super(notches, fine)


func reset() -> void:
	_store(_info["default"])


## Whether a drag should land on whole numbers: a stepped parameter, and the
## tempo, which nobody wants at 78.37.
func _whole() -> bool:
	return _info["curve"] == "step" or _info["unit"] == "BPM"


## Turned by hand: while the song plays the hand has the knob, and records it
## with its track's REC on (`SongPlayer.turn_knob`).
func _store(new_value: float) -> void:
	music.turn_knob(name, new_value, track)
