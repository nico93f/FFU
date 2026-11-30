class_name Tunables
extends RefCounted
## Every number that can be tuned while the game runs, from the tuning file
## (desk mode: `--tune`, `Tuner`, docs/desk-mode.md). THE LIST TO EDIT to
## make another class's numbers tunable is `groups()`: a line for the class.
##
## A group is one class's numbers, under its name in the file (`[Gaze]`):
## - `numbers(Class, about)`: its UPPER_CASE `static var`s. A number is made
##   tunable by turning its `const` into a `static var` where it stands, its
##   comment kept, inside `# gdlint: disable=class-variable-name` and
##   `# gdlint: enable=...` (the linter wants upper case for constants only;
##   add `class-definitions-order` when constants that stay constants are
##   among them). The code reads them where it always did, so a change shows
##   the next time it is read. `.remaking()`: what they change is decided
##   when the crowd is made (where the guests stand), or copied then (the far
##   guests' sizes), so a change makes the crowd again, from the same seed.
## - `made(Class, about, moves)`: the numbers of objects made with `new()`,
##   for a class whose objects are made again and again (`DanceRanges`, one
##   for every dance drawn): its script variables that hold numbers, ranges
##   or lists of them, given by its `_init`, which calls `Tuning.fill(self)`.
##   `moves` names its lists that are bags, which may grow and shrink: each
##   with the enum whose values it holds (written in the file as names and
##   how many times: `PLAIN 11, GOOD 6`), or `{}` for a bag of numbers. A
##   change makes the crowd again.
## - `show_lights(about)`: the level's show lights (`ShowLight`, as
##   `ClubShow` reads them every frame), by name: how bright each is at rest
##   and on a hit, how its beams swing and how big their cones are.
##
## A number's default is what the code (or the level) has, read the first
## time the list is made, before anything is tuned. A number the file does
## not mention is its default: without the file, or without `--tune`, the
## game is exactly as the code says.
##
## From code (a panel of sliders, the god mode): `groups()` (each `Group`'s
## `section`, `about`, `names`, `defaults`, `moves`, `remakes`), `value`,
## `set_value` (a `Report`: what changed, what was wrong, whether to make the
## crowd again, `Tuner.remake_crowd`), `reset_number`, `range_of` (a
## slider's range), `tuned` and `reset`. The file, when it is saved again,
## sets every number as it says.

enum Kind { NUMBERS, MADE, SHOW }

## The fields of a show light the file sets, by its kind: those `ClubShow`
## reads every frame.
const SHOW_FIELDS: Dictionary = {
	ShowLight.Kind.BEAMS: [&"rest", &"hit", &"swing", &"cone", &"wide", &"long"],
	ShowLight.Kind.FAN: [&"rest", &"hit", &"swing", &"cone", &"wide", &"long"],
	ShowLight.Kind.WASH: [&"rest", &"hit"],
	ShowLight.Kind.BLINDER: [&"rest", &"hit", &"fades"],
	ShowLight.Kind.EDGE: [&"rest", &"hit"],
	ShowLight.Kind.FOLLOW: [&"rest", &"reach"],
}
const SHOW_SECTION: String = "show"
const SHOW_NOTES: PackedStringArray = [
	"# A light's rest is how bright it is at rest, its hit how much brighter at the",
	"# top of what it follows (a part of the song, or its flash); swing is how far",
	"# its beams swing out, cone how bright the cones of its beams are, wide and",
	"# long how wide a cone is at its far end and how long (metres); fades is how",
	"# fast a flash fades (a second's share), reach how wide the pool of the light",
	"# on you is (metres).",
]
## A number that is baked into another when it is liked (`diff_text` says
## so): the tests are written against the constant.
const BAKED_INTO: Dictionary = {&"Player.WALK_PACE": "WALK_SPEED"}
## How long a change is written in the note before it is cut short; a value
## longer than `LONG_VALUE` has its default on a line of its own in the file.
const SAID_MOST: int = 70
const LONG_VALUE: int = 30
## A slider's range for a number whose own default does not say it well
## (`range_of`), by `Section.NAME`.
const RANGES: Dictionary = {
	"Gaze.GLANCE_AGAIN": Vector2(0.0, 120.0),
	"Player.WALK_PACE": Vector2(0.5, 15.0),
	"CameraRig.FOLLOW_PITCH": Vector2(-1.2, 0.35),
	"Grabber.TURN": Vector2(-TAU, TAU),
}

static var _groups: Array = []
## The value each number was last given (`apply`), by `Section.NAME`.
static var _applied: Dictionary = {}


## One class's numbers, written in the file under `section`.
class Group:
	extends RefCounted
	var section: String
	## A `Kind`.
	var kind: int
	var code: GDScript
	## What they are, in a line, for the file.
	var about: String
	## A change to one makes the crowd again.
	var remakes: bool = false
	## The lists that are bags (`made`): the enum each holds, or {}.
	var moves: Dictionary = {}
	## Its numbers in the order the code has them, and each one's default.
	var names: Array[StringName] = []
	var defaults: Dictionary = {}
	## Where they are written, for whoever bakes them in.
	var file: String = ""

	func _init(called: String, of_kind: int, of: GDScript, says: String) -> void:
		section = called
		kind = of_kind
		code = of
		about = says
		file = of.resource_path.trim_prefix("res://")

	## A change to one of them makes the crowd again.
	func remaking() -> Group:
		remakes = true
		return self


## What applying the file did, for the note on the screen.
class Report:
	extends RefCounted
	## Each number that changed: "Gaze GLANCE_RATE 1.5 -> 3".
	var changed: PackedStringArray = PackedStringArray()
	## Each line that was not used, and why: "line 12: ...".
	var problems: PackedStringArray = PackedStringArray()
	## Whether something changed that needs the crowd made again.
	var remake: bool = false
	## How many numbers are not their defaults now.
	var tuned: int = 0


## THE LIST: every group the tuning file can set, in the file's order.
static func groups() -> Array:
	if _groups.is_empty():
		_groups = [
			numbers(
				Gaze,
				(
					"Where a guest's eyes go: glances at you (how often, how long), a"
					+ " look after a bump, its friends, the stand, the lights, the stars."
				)
			),
			(
				numbers(
					DanceStyle,
					(
						"How big, how crisp and how far each skill dances, as lists by"
						+ " skill: plain, good, great, star."
					)
				)
				. remaking()
			),
			made(
				DanceRanges,
				(
					"What a random dance is drawn from (who listens to what, the shares"
					+ " of plain, good and great dancers, the bags of moves, sizes)."
				),
				{
					&"ears": DanceClock.Ear,
					&"skills": DanceStyle.Skill,
					&"good_moves": {},
					&"great_moves": {},
					&"good_change": {},
					&"great_change": {},
					&"plain_grooves": DanceStyle.Groove,
					&"cool_grooves": DanceStyle.Groove,
					&"plain_arm_moves": DanceStyle.Arms,
					&"cool_arm_moves": DanceStyle.Arms,
					&"plain_head_moves": DanceStyle.Head,
					&"cool_head_moves": DanceStyle.Head,
					&"plain_accents": DanceStyle.Accent,
					&"cool_accents": DanceStyle.Accent,
					&"accent_bars": {},
					&"accent_beats": {},
					&"star_grooves": DanceStyle.Groove,
					&"star_arm_moves": DanceStyle.Arms,
					&"star_head_moves": DanceStyle.Head,
					&"star_accents": DanceStyle.Accent,
					&"star_change": {},
					&"star_accent_bars": {},
					&"calm_grooves": DanceStyle.Groove,
					&"calm_arm_moves": DanceStyle.Arms,
					&"calm_head_moves": DanceStyle.Head,
				}
			),
			(
				numbers(
					GuestFloor,
					(
						"Where the guests stand: the front rows, rings of friends, the"
						+ " crowds round the star platforms, the lobby's groups, how far"
						+ " a packed guest steps aside."
					)
				)
				. remaking()
			),
			numbers(
				StarSpots,
				"Catching a guest you throw or drop onto a star spot (the aim, the pull), and the stars."
			),
			numbers(
				NearAndFar,
				(
					"How many guests dance as themselves in the darkest club (the rest are"
					+ " danced by the card; at the house lights 48, between by the dimmer)."
				)
			),
			numbers(
				FarCrowd,
				(
					"How far off the card draws a guest in full in the darkest club"
					+ " (metres; further as the lights come up, rough beyond)."
				)
			),
			numbers(
				StageRest,
				(
					"The stage's instruments: seen from further than FULL_WITHIN (metres)"
					+ " they are run a frame in SLOW_EVERY; a screen nobody plays is drawn"
					+ " a frame in SCREEN_EVERY (1: every frame); those further than"
					+ " MIRROR_WITHIN from the player go with the music cheaply."
				)
			),
			numbers(
				ClubLook,
				(
					"The dark club: what is left of the light on bodies, things, the"
					+ " floor, the neon and the ceiling strips, and the show's heat."
					+ " (The dimmer itself is on the [ and ] keys.)"
				)
			),
			show_lights(
				(
					"The show's lights, by name, as the level has them (its"
					+ " show_light pieces): the edge of light on bodies is `edge`."
				)
			),
			numbers(
				LightRig,
				(
					"The lights that are things, once they hang: how strong each kind is at"
					+ " rest and on a hit of its part, how its beams swing and how big they"
					+ " are, every how many bars a blinder and a laser fire."
				)
			),
			numbers(
				Lights,
				(
					"Hanging a light: how near a socket a light let go of goes in, the cone"
					+ " a throw is aimed in and how far it reaches, the flight, the catch;"
					+ " knocking one out; its lens in the store and in the hands."
				)
			),
			numbers(
				LightSocket,
				(
					"A socket: the snap and the swing of a catch, the least wait before the"
					+ " bar line it lights on, its ring, the lens of the light in it."
				)
			),
			numbers(Grabber, "The hands: reach, the lift over the head, throwing and kicking."),
			numbers(Player, "Walking, jumping, pushing, being knocked along, floating."),
			numbers(CameraRig, "The camera behind you: how far, how high, how it follows."),
			numbers(
				GearFace,
				(
					"The camera square on to an instrument's face: its lens, the room kept round"
					+ " the face (shares of the picture), how much nearer a section is moved in on."
				)
			),
			numbers(FaceDim, "How dark the room round an instrument's face goes, and how fast."),
		]
	return _groups


## A group of a class's UPPER_CASE static variables.
static func numbers(of: GDScript, about: String) -> Group:
	var group: Group = Group.new(String(of.get_global_name()), Kind.NUMBERS, of, about)
	for name: StringName in declared(of, true):
		group.names.append(name)
		group.defaults[name] = Tuning.copied(of.get(name))
	return group


## A group of the numbers an object of a class is made with, and its bags.
static func made(of: GDScript, about: String, moves: Dictionary) -> Group:
	var group: Group = Group.new(String(of.get_global_name()), Kind.MADE, of, about)
	group.moves = moves
	group.remakes = true
	var kept: Dictionary = Tuning.given
	Tuning.given = {}
	var fresh: Object = of.new()
	Tuning.given = kept
	for name: StringName in declared(of, false):
		var value: Variant = fresh.get(name)
		if moves.has(name) or _is_number(value):
			group.names.append(name)
			group.defaults[name] = Tuning.copied(value)
	return group


## The group of the level's show lights.
static func show_lights(about: String) -> Group:
	var group: Group = Group.new(SHOW_SECTION, Kind.SHOW, ShowLight, about)
	group.file = "the level's show_light pieces (levels/)"
	for light: ShowLight in _lights():
		for field: StringName in SHOW_FIELDS.get(light.kind, []):
			var name: StringName = StringName("%s.%s" % [light.name, field])
			group.names.append(name)
			group.defaults[name] = light.get(field)
	return group


## The names a script declares, in its order: its UPPER_CASE static
## variables (`statics`), or its variables.
static func declared(of: GDScript, statics: bool) -> Array[StringName]:
	var found: Array[StringName] = []
	var pattern: RegEx = RegEx.create_from_string(
		"^static var ([A-Z][A-Z0-9_]*)\\b" if statics else "^var ([a-z][a-z0-9_]*)\\b"
	)
	for line: String in of.source_code.split("\n"):
		var hit: RegExMatch = pattern.search(line)
		if hit != null:
			found.append(StringName(hit.get_string(1)))
	return found


## Every number as the file says (`text`, the whole file): set where the
## code reads it, given to what is made from now on, or set on the show's
## lights. A number the file does not mention, or gets wrong, is its
## default. What changed since the last time, and what was not used, is
## in the report.
static func apply(text: String) -> Report:
	var report: Report = Report.new()
	var wanted: Dictionary = _read(text, report.problems)
	for group: Group in groups():
		for name: StringName in group.names:
			_give(group, name, wanted.get(_key(group, name), group.defaults[name]), report)
	_hand_out()
	report.tuned = tuned()
	return report


## --- From code (a panel of sliders): the same numbers, one at a time. ---


## The group written under `section` (any case), or null.
static func group_called(section: String) -> Group:
	for group: Group in groups():
		if group.section.to_lower() == section.to_lower():
			return group
	return null


## What a number is now (its default if nothing tuned it), or null if there
## is no such number.
static func value(section: String, name: String) -> Variant:
	var group: Group = group_called(section)
	var found: StringName = _name_in(group, name) if group != null else &""
	if found == &"":
		return null
	return Tuning.copied(_applied.get(_key(group, found), group.defaults[found]))


## Gives one number a value at once, as the file would (a value of the
## default's kind, or one the file's way of writing it reads as that: a
## float for a whole number, an untyped list for a typed one). What changed
## and what could not be done are in the report; `report.remake` asks the
## caller to make the crowd again (`Tuner.remake_crowd`). A later change to
## the tuning file sets every number as the file says again.
static func set_value(section: String, name: String, to: Variant) -> Report:
	var report: Report = Report.new()
	var group: Group = group_called(section)
	var found: StringName = _name_in(group, name) if group != null else &""
	if found == &"":
		report.problems.append("there is no number %s %s" % [section, name])
		return report
	var moves: Dictionary = group.moves.get(found, {})
	var read: Array = Tuning.read(
		Tuning.written(to, moves), group.defaults[found], moves, group.moves.has(found)
	)
	if not read[0]:
		report.problems.append("%s %s %s" % [group.section, found, read[1]])
		return report
	_give(group, found, read[1], report)
	_hand_out()
	report.tuned = tuned()
	return report


## One number back to its default.
static func reset_number(section: String, name: String) -> Report:
	var group: Group = group_called(section)
	var found: StringName = _name_in(group, name) if group != null else &""
	if found == &"":
		var report: Report = Report.new()
		report.problems.append("there is no number %s %s" % [section, name])
		return report
	return set_value(group.section, found, group.defaults[found])


## A sensible range for a slider of a number (for each of a vector's
## parts): its entry in `RANGES` if it has one; 0 to 1 for a chance or a
## share; else 0 to three times its default (at least 0 to 1), or as far
## either side of 0 for one below 0. Zero for a bag of moves, which is no
## slider.
static func range_of(section: String, name: String) -> Vector2:
	var group: Group = group_called(section)
	var found: StringName = _name_in(group, name) if group != null else &""
	if found == &"" or not group.moves.get(found, {}).is_empty():
		return Vector2.ZERO
	var key: String = _key(group, found)
	if RANGES.has(key):
		return RANGES[key]
	var lower: String = String(found).to_lower()
	if lower.contains("chance") or lower.contains("share") or lower.contains("_to_"):
		return Vector2(0.0, 1.0)
	var biggest: float = 0.0
	var below: bool = false
	var default: Variant = group.defaults[found]
	for part: Variant in _numbers_of(default):
		biggest = maxf(biggest, absf(part))
		below = below or part < 0.0
	var top: float = maxf(biggest * 3.0, 1.0)
	if default is int or (default is Array and (default as Array).get_typed_builtin() == TYPE_INT):
		top = maxf(ceilf(biggest * 3.0), 4.0)
	return Vector2(-top if below else 0.0, top)


## How many numbers are not their defaults now.
static func tuned() -> int:
	var count: int = 0
	for group: Group in groups():
		for name: StringName in group.names:
			var key: String = _key(group, name)
			var bag: bool = group.moves.has(name)
			if _applied.has(key) and not Tuning.same(_applied[key], group.defaults[name], bag):
				count += 1
	return count


## A number given a value: where the code reads it, or on the show's
## lights; a number of what is made is handed out by `_hand_out`. What
## changed goes into the report.
static func _give(group: Group, name: StringName, value: Variant, report: Report) -> void:
	var key: String = _key(group, name)
	var bag: bool = group.moves.has(name)
	var default: Variant = group.defaults[name]
	if Tuning.same(value, default, bag):
		value = default
	var before: Variant = _applied.get(key, default)
	if not Tuning.same(value, before, bag):
		report.changed.append(_change(group, name, before, value))
		report.remake = report.remake or group.remakes
	_applied[key] = Tuning.copied(value)
	match group.kind:
		Kind.NUMBERS:
			if not Tuning.same(group.code.get(name), value):
				group.code.set(name, Tuning.copied(value))
		Kind.SHOW:
			_light_up(name, value)


## What is made from now on is given the numbers of its class that are not
## their defaults (`Tuning.given`, read by `Tuning.fill`).
static func _hand_out() -> void:
	var given: Dictionary = {}
	for group: Group in groups():
		if group.kind != Kind.MADE:
			continue
		for name: StringName in group.names:
			var key: String = _key(group, name)
			if not _applied.has(key) or _applied[key] == group.defaults[name]:
				continue
			var path: String = group.code.resource_path
			if not given.has(path):
				given[path] = {}
			given[path][name] = Tuning.copied(_applied[key])
	Tuning.given = given


static func _numbers_of(value: Variant) -> Array:
	if value is float or value is int:
		return [value]
	if Tuning.is_list(value):
		return Array(value)
	match typeof(value):
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [value[0], value[1]]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [value[0], value[1], value[2]]
	return [value[0], value[1], value[2], value[3]]


## Every number back to its default, and nothing given to what is made.
static func reset() -> void:
	apply("")
	_applied.clear()


## The tuning file with every number at its default, each with what it is
## (the comment the code has above it) and its default beside it.
static func fresh_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	(
		lines
		. append_array(
			[
				"# f-project's tuning file (docs/desk-mode.md). Read by the game only when it",
				"# is started with --tune (tools/play.sh --tune); never by tests, screenshot",
				"# runs, clips or a shipped game. Not kept by git.",
				"#",
				"# Change a number and save: the game takes it at once and says so in the",
				"# bottom right corner. F5 reads the file again, F6 makes the crowd again.",
				"# Delete a line (or the whole file) and that number is its default again.",
				"# A number is written as the code has it: 1.5, or several (a range, a",
				"# list) as 0.3, 1.0. Lists of moves are names and how many: PLAIN 11, GOOD 6.",
				"# tools/tune.sh diff says what differs from the defaults, by file.",
			]
		)
	)
	for group: Group in groups():
		lines.append("")
		lines.append("")
		lines.append("[%s]" % group.section)
		for said: String in _wrapped(group.about):
			lines.append("# " + said)
		lines.append("# (%s)" % group.file)
		if group.remakes:
			lines.append(
				"# A change here makes the crowd again: the same guests, from the same seed."
			)
		var notes: Dictionary = _notes(group)
		for name: StringName in group.names:
			var said: PackedStringArray = notes.get(name, PackedStringArray())
			if not said.is_empty():
				lines.append("")
			lines.append_array(said)
			var value: String = Tuning.written(group.defaults[name], group.moves.get(name, {}))
			if value.length() > LONG_VALUE:
				lines.append("# default: " + value)
				lines.append("%s = %s" % [name, value])
			else:
				lines.append(_padded("%s = %s" % [name, value], "# default " + value))
	return "\n".join(lines) + "\n"


## What the file (`text`) sets that differs from the code's defaults, by
## file and name, as the code writes the values; then what it could not use.
static func diff_text(text: String) -> String:
	var problems: PackedStringArray = PackedStringArray()
	var wanted: Dictionary = _read(text, problems)
	var lines: PackedStringArray = PackedStringArray()
	for group: Group in groups():
		var changed: PackedStringArray = PackedStringArray()
		for name: StringName in group.names:
			var key: String = _key(group, name)
			var moves: Dictionary = group.moves.get(name, {})
			if (
				not wanted.has(key)
				or Tuning.same(wanted[key], group.defaults[name], group.moves.has(name))
			):
				continue
			var line: String = (
				"  %s: %s -> %s"
				% [name, Tuning.code(group.defaults[name], moves), Tuning.code(wanted[key], moves)]
			)
			if BAKED_INTO.has(StringName(key)):
				line += "   (bake it into %s)" % BAKED_INTO[StringName(key)]
			changed.append(line)
		if not changed.is_empty():
			lines.append("%s  [%s]" % [group.file, group.section])
			lines.append_array(changed)
	if lines.is_empty():
		lines.append("every number in the file is its default")
	if not problems.is_empty():
		lines.append("")
		lines.append("not used:")
		for problem: String in problems:
			lines.append("  " + problem)
	return "\n".join(lines)


## Every number the file sets right, by `Section.NAME`; what it gets wrong
## goes into `problems`.
static func _read(text: String, problems: PackedStringArray) -> Dictionary:
	var wanted: Dictionary = {}
	for entry: Dictionary in Tuning.entries(text, problems):
		var line: int = entry["line"]
		var section: String = entry["section"]
		var group: Group = group_called(section)
		# `Player.PUSH = 300` under another group's heading is Player's.
		var dotted: String = entry["name"]
		var before_dot: Group = (
			group_called(dotted.get_slice(".", 0)) if dotted.contains(".") else null
		)
		if before_dot != null and (group == null or _name_in(group, dotted) == &""):
			group = before_dot
			entry["name"] = dotted.substr(dotted.find(".") + 1)
		if group == null:
			if section.is_empty():
				problems.append("line %d: %s is under no [group]" % [line, entry["name"]])
			else:
				problems.append(
					"line %d: there is no group [%s] (there are %s)" % [line, section, _sections()]
				)
			continue
		var name: StringName = _name_in(group, entry["name"])
		if name == &"":
			problems.append(
				"line %d: %s has no number called %s" % [line, group.section, entry["name"]]
			)
			continue
		var read: Array = Tuning.read(
			entry["text"], group.defaults[name], group.moves.get(name, {}), group.moves.has(name)
		)
		if not read[0]:
			problems.append("line %d: %s %s %s" % [line, group.section, name, read[1]])
			continue
		wanted[_key(group, name)] = read[1]
	return wanted


static func _key(group: Group, name: StringName) -> String:
	return "%s.%s" % [group.section, name]


static func _name_in(group: Group, called: String) -> StringName:
	for name: StringName in group.names:
		if String(name).to_lower() == called.to_lower():
			return name
	return &""


static func _sections() -> String:
	var names: PackedStringArray = PackedStringArray()
	for group: Group in groups():
		names.append(group.section)
	return ", ".join(names)


static func _change(group: Group, name: StringName, before: Variant, after: Variant) -> String:
	var moves: Dictionary = group.moves.get(name, {})
	var said: String = (
		"%s %s %s -> %s"
		% [group.section, name, Tuning.written(before, moves), Tuning.written(after, moves)]
	)
	return said if said.length() <= SAID_MOST else said.substr(0, SAID_MOST - 3) + "..."


static func _is_number(value: Variant) -> bool:
	match typeof(value):
		TYPE_FLOAT, TYPE_INT, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4:
			return true
		TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			return true
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			return true
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			return true
		TYPE_ARRAY:
			var typed: int = (value as Array).get_typed_builtin()
			return typed == TYPE_FLOAT or typed == TYPE_INT
	return false


## The level's show lights: the room's, once it is made.
static func _lights() -> Array:
	return PartyRoom.level_facts().show


static func _light_up(name: StringName, value: Variant) -> void:
	var called: StringName = StringName(String(name).get_slice(".", 0))
	var field: StringName = StringName(String(name).get_slice(".", 1))
	for light: ShowLight in _lights():
		if light.name == called and not Tuning.same(light.get(field), value):
			light.set(field, value)


## The comment lines the code has above each of a group's numbers (only the
## first of those a comment is for gets it), and the headings between them.
static func _notes(group: Group) -> Dictionary:
	if group.kind == Kind.SHOW:
		return _show_notes(group)
	var notes: Dictionary = {}
	var block: PackedStringArray = PackedStringArray()
	var used: bool = false
	var heading: String = ""
	var declaring: RegEx = RegEx.create_from_string(
		"^(?:static var|const|var) ([A-Za-z_][A-Za-z0-9_]*)\\b"
	)
	for raw: String in group.code.source_code.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("##"):
			if used:
				block = PackedStringArray()
				used = false
			block.append(("# " + line.trim_prefix("##").strip_edges()).strip_edges())
			continue
		if line.begins_with("# ---"):
			heading = line
			block = PackedStringArray()
			continue
		if line.begins_with("# gdlint"):
			continue
		var hit: RegExMatch = declaring.search(raw)
		if hit == null:
			if line.is_empty() or not raw.begins_with("\t"):
				block = PackedStringArray()
				used = false
			continue
		var name: StringName = StringName(hit.get_string(1))
		if group.names.has(name):
			var out: PackedStringArray = PackedStringArray()
			if not heading.is_empty():
				out.append(heading)
				heading = ""
			if not used:
				out.append_array(block)
			notes[name] = out
		used = true
	return notes


## The show's notes: what its fields are, once, and a line naming each
## light.
static func _show_notes(_group: Group) -> Dictionary:
	var notes: Dictionary = {}
	for light: ShowLight in _lights():
		var fields: Array = SHOW_FIELDS.get(light.kind, [])
		if fields.is_empty():
			continue
		var first: StringName = StringName("%s.%s" % [light.name, fields[0]])
		var out: PackedStringArray = PackedStringArray()
		if notes.is_empty():
			out.append_array(SHOW_NOTES)
		var follows: String = " following %s" % light.follows if light.follows != &"" else ""
		var every: String = " every %d bars" % light.every_bars if light.every_bars > 0 else ""
		out.append(
			(
				"# %s: %s%s%s"
				% [light.name, ShowLight.Kind.keys()[light.kind].to_lower(), follows, every]
			)
		)
		notes[first] = out
	return notes


static func _wrapped(text: String) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var line: String = ""
	for word: String in text.split(" ", false):
		if not line.is_empty() and line.length() + word.length() + 1 > 76:
			lines.append(line)
			line = ""
		line = word if line.is_empty() else line + " " + word
	if not line.is_empty():
		lines.append(line)
	return lines


static func _padded(text: String, comment: String) -> String:
	return "%s%s%s" % [text, " ".repeat(maxi(2, 40 - text.length())), comment]
