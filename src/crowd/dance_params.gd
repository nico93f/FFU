class_name DanceParams
extends RefCounted
## The description of every parameter of a dance (`DanceStyle`), as
## `CreatureParams` is of a body: what the alien lab shows, what a recipe
## for aliens can make rules about and what an alien's file keeps. A new
## move needs nothing here (it is a name in an enum, and the lab lists it);
## a new field of `DanceStyle` needs one line.
##
## Some fields are given as the maker makes them rather than as they are
## kept: the arms' speed against the body's (`arms_pace`), and whether the
## moves land on the "and" (`offbeat`) rather than how late they are. The
## rest follows from those, as in `DanceStyle.random`: the head keeps the
## body's time, a clap is always on two and four. A robot's poses are not a
## parameter: they come with the seed.
##
## The maker (`DanceStyle.random`) is not built from this and gives what it
## always gave.

## Entries of `DanceRanges` that no parameter stands for, and why.
const NOT_PARAMETERS: Dictionary[String, String] = {
	"late": "how late each ear's listeners move: it follows from the ear",
}

static var _described: KitParams = null
static var _late: Array[float] = []


## Every parameter of the dance, in the order they are shown and written.
static func all() -> Array[KitParam]:
	return described().params


static func find(name: StringName) -> KitParam:
	return described().find(name)


static func described() -> KitParams:
	if _described == null:
		_described = _describe()
	return _described


## Every parameter's value on a style, by name.
static func read(style: DanceStyle) -> Dictionary:
	var values: Dictionary = {}
	for param: KitParam in all():
		values[param.name] = param.read(style)
	return values


## A style with these values; a parameter missing from them takes its
## default. A robot's poses are the seed's.
static func write(values: Dictionary, from_seed: int = 0) -> DanceStyle:
	var style: DanceStyle = DanceStyle.new()
	style.seed = from_seed
	style.poses = DanceStyle.random(from_seed).poses
	for param: KitParam in all():
		param.write(style, param.tidy(values.get(param.name, param.default)))
	return style


static func _describe() -> KitParams:
	var dance: KitParams = KitParams.new(DanceRanges.new(), KitParam.Part.DANCE)
	dance.group("Groove")
	dance.pick(
		&"ear",
		"listens to",
		DanceClock.Ear,
		"ears",
		"The part of the song it follows: it dances harder while that part plays."
	)
	dance.number(&"lazy", "lazy", 0.0, 1.0, "", "lazy", "How much is left while its part rests.")
	dance.number(&"punch", "punch", 0.0, 1.5, "", "punch", "How much a loud hit adds.")
	dance.pick(&"groove", "groove", DanceStyle.Groove, "grooves", "What the body does.")
	dance.choose(
		&"groove_beats",
		"every",
		[0.5, 1.0, 2.0, 4.0],
		["half beat", "beat", "2 beats", "4 beats"],
		"beats",
		"How long one go of its moves takes."
	)
	dance.switch(&"offbeat", "on the and", "offbeat_chance", "Half a go late: on the offbeat.").via(
		func(s: DanceStyle) -> bool: return s.groove_late > _late_for(s.ear) + 0.001, _write_offbeat
	)
	dance.number(&"groove_size", "size", 0.2, 2.0, "", "groove_size", "1 is the usual.")
	dance.number(&"crouch", "crouch", 0.0, 1.0, "", "crouch", "How low it carries itself.")

	dance.group("Dance moves")
	dance.pick(&"arm_move", "arms", DanceStyle.Arms, "arm_moves", "What the arms do, if any.").via(
		func(s: DanceStyle) -> int: return s.arms, func(s: DanceStyle, v: int) -> void: s.arms = v
	)
	(
		dance
		. choose(
			&"arms_pace",
			"arm speed",
			[0.5, 1.0, 2.0],
			["double", "same", "half"],
			"arm_half_chance, arm_double_chance",
			"Against the body's moves. A clap is always on two and four."
		)
		. via(_read_arms_pace, _write_arms_pace)
	)
	dance.number(&"arms_size", "arm reach", 0.3, 1.8, "", "arm_size", "Against the arm's length.")
	dance.pick(&"hand", "leading hand", {"LEFT": 0, "RIGHT": 1}, "", "For moves with one hand.")
	dance.pick(&"head_move", "head", DanceStyle.Head, "head_moves").via(
		func(s: DanceStyle) -> int: return s.head, func(s: DanceStyle, v: int) -> void: s.head = v
	)
	dance.number(&"head_size", "head size", 0.2, 2.0, "", "head_size")
	dance.number(&"sing", "sings", 0.0, 1.5, "", "sing, sing_chance", "How wide the mouth opens.")

	dance.group("Accent")
	var accent: KitParam = dance.pick(&"accent_move", "accent", DanceStyle.Accent, "accents")
	accent.doc = "One big thing, now and then."
	accent.via(
		func(s: DanceStyle) -> int: return s.accent,
		func(s: DanceStyle, v: int) -> void: s.accent = v
	)
	dance.whole(&"accent_bars", "every bars", 1, 8, "accent_bars", "Every how many bars.")
	dance.choose(
		&"accent_beat",
		"on beat",
		[0, 1, 2, 3],
		["1", "2", "3", "4"],
		"accent_beats",
		"Which beat of the bar."
	)
	dance.number(
		&"accent_size", "accent size", 0.2, 2.0, "", "accent_size", "For a jump, how high."
	)
	dance.choose(&"way", "turns", [1.0, -1.0], ["left", "right"], "", "Which way it goes round.")
	dance.defaults_from(DanceStyle.new())
	return dance


## How late the listeners of an ear move: on the beat, or (the snare's) on
## two and four.
static func _late_for(ear: int) -> float:
	if _late.is_empty():
		_late = DanceRanges.new().late
	return _late[ear] if ear >= 0 and ear < _late.size() else 0.0


## On the beat or on the "and"; the head and the arms keep the body's time.
static func _write_offbeat(style: DanceStyle, on: bool) -> void:
	style.groove_late = _late_for(style.ear) + (style.groove_beats * 0.5 if on else 0.0)
	style.head_beats = style.groove_beats
	style.head_late = style.groove_late
	style.arms_late = style.groove_late


static func _read_arms_pace(style: DanceStyle) -> float:
	var ratio: float = style.arms_beats / maxf(style.groove_beats, 0.001)
	var nearest: float = 1.0
	for pace: float in [0.5, 1.0, 2.0]:
		if absf(log(ratio / pace)) < absf(log(ratio / nearest)):
			nearest = pace
	return nearest


static func _write_arms_pace(style: DanceStyle, pace: float) -> void:
	style.arms_beats = style.groove_beats * pace
	style.arms_late = style.groove_late
	if style.arms == DanceStyle.Arms.CLAP:
		style.arms_beats = 2.0
		style.arms_late = 1.0
