class_name SidekickVoice
extends GuideVoice
## The voice of a guided recipe today: the sidekick's dialogue box over the
## game (`SidekickBox`), a marker bobbing in the room over the instrument to
## go to (`GuideMarker`), and rings over the very parts to press while the
## player is at it. It changes nothing on an instrument: it asks where a
## part is on the screen (`Instrument.point_of`) and draws over it.
##
## Whoever makes it says where the box is drawn (`into`), how to find a
## piece of the studio's gear by its name (`find_gear`), and which one the
## player is at (`at_gear`).

## Where the box sits while the player is at each piece of gear, so that it
## covers nothing the hands are on: under the hints where the top of the
## picture is floor, to the right at the drum machine (over its cartridge
## slot), at the side at the laptop (whose screen fills the top). At every
## synthesizer (`synth_1` on, `StudioSynths`) at the top, `AT_SYNTH`.
const PLACES: Dictionary[String, SidekickBox.Place] = {
	"drums": SidekickBox.Place.TOP_RIGHT,
	"pot": SidekickBox.Place.TOP,
	"laptop": SidekickBox.Place.LEFT,
	"lug": SidekickBox.Place.TOP,
	"chord_bar": SidekickBox.Place.TOP,
	"crank": SidekickBox.Place.TOP,
	"master": SidekickBox.Place.TOP,
}
const AT_SYNTH: SidekickBox.Place = SidekickBox.Place.TOP
## What the small print says about the keys.
const KEYS_TASTE: String = "F2  sounds good"
const KEYS_STEP: String = "F3  put away"
## A strict recipe, its loop built: the title over the list of things to
## try, and the small print (the key that puts the loop back as built).
const YOURS_TITLE: String = "MAKE IT YOURS"
const KEYS_YOURS: String = "F4  back as built"
## What each piece of gear is called where the box says where to go (a
## synthesizer by its number: `synth_2` is "synth 2").
const GEAR_NAMES: Dictionary[String, String] = {
	"drums": "the drum machine",
	"pot": "the Bop Pot",
	"laptop": "the laptop",
	"lug": "the Lug",
	"chord_bar": "the Chord Bar",
	"crank": "the Crank",
	"master": "the master",
}

var box: SidekickBox
var marker: GuideMarker
## A function of a gear's name (a variable of `Studio`) that returns it, or
## null.
var find_gear: Callable = Callable()
## A function that returns the name of the gear the player is at, or "".
var at_gear: Callable = Callable()
## A function that returns where something else begins at the right of the
## screen (the god mode panel while it is up), or `INF`: on foot the box
## keeps to the left of it.
var right_taken: Callable = Callable()
## Whether the box is out of the picture for now (the list of songs is up,
## the player sits at the booth's flat panel).
var hidden: bool = false
## What finding where to point took last frame, in millionths of a second,
## smoothed: for measuring.
var cost_usec: float = 0.0

## The step on the table, once it has been put there, and its number.
var _step: GuideStep = null
var _number: int = 0
## Whether the box shows the step (and not a line about something), the
## keys its small print names then, and what stands there instead while the
## player is somewhere else: where the step is done.
var _briefed: bool = false
var _keys: String = ""
var _where: String = ""
var _open: bool = false
## A strict recipe's list of things to try, while the box shows it: its
## line, the things, which are done, and where the player was when it was
## last laid out (it is laid out again as they sit down somewhere else).
var _offered: bool = false
var _offer_say: String = ""
var _tries: Array[Guide.Try] = []
var _tried: PackedByteArray = PackedByteArray()
var _offered_here: String = ""
## The layer the box is drawn on, if it is one (the HUD): hidden, the marker
## in the room is hidden with it.
var _layer: CanvasLayer = null


func _init(into: Node) -> void:
	_layer = into as CanvasLayer
	box = SidekickBox.new()
	into.add_child(box)
	# Under everything else the HUD draws.
	into.move_child(box, 0)
	marker = GuideMarker.new()
	add_child(marker)


func _process(_delta: float) -> void:
	if not _open:
		return
	var started: int = Time.get_ticks_usec()
	var here: String = at_gear.call() if at_gear.is_valid() else ""
	# The second of a kind (`lug_2`) as the first.
	var place: SidekickBox.Place = PLACES.get(GuideStep.first_of(here), SidekickBox.Place.BOTTOM)
	box.place = AT_SYNTH if StudioSynths.index_of(here) >= 0 else place
	box.right_edge = right_taken.call() if right_taken.is_valid() else INF
	if hidden and box.is_open():
		box.close()
	elif not hidden and not box.is_open():
		box.open()
	if _offered and here != _offered_here:
		_show_offer(here)
	_point(here)
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


# --- the voice ---


func open(_guide: Guide) -> void:
	_open = true
	_step = null
	box.open()


func speak(text: String, mood: StringName) -> void:
	_briefed = false
	_offered = false
	box.show_line(text, mood)


func brief(step: GuideStep, number: int, total: int) -> void:
	_offered = false
	_step = step
	_number = number
	_briefed = true
	_keys = KEYS_TASTE if step.is_taste() else KEYS_STEP
	_where = ""
	var title: String = "%d/%d   %s" % [number, total, step.title.to_upper()]
	box.show_brief(title, step.say, step.why, _keys)


func offer(say: String, tries: Array[Guide.Try], done: PackedByteArray) -> void:
	_step = null
	_briefed = false
	_keys = KEYS_YOURS
	_offered = true
	_offer_say = say
	_tries = tries
	_tried = done
	_show_offer(at_gear.call() if at_gear.is_valid() else "")


## The list of things to try, as it is shown where the player is: on foot
## all of it under its line; at an instrument only what can be done there,
## and no line, so that the box stays as small as a step's and covers
## nothing the hands are on. The title counts how many have been done.
func _show_offer(here: String) -> void:
	_offered_here = here
	var labels: PackedStringArray = PackedStringArray()
	var done: PackedByteArray = PackedByteArray()
	var tried: int = 0
	for index: int in _tries.size():
		var ticked: bool = index < _tried.size() and _tried[index] != 0
		tried += 1 if ticked else 0
		if _tries[index].is_at(here):
			labels.append(_tries[index].label)
			done.append(1 if ticked else 0)
	var title: String = "%s   %d/%d" % [YOURS_TITLE, tried, _tries.size()]
	box.show_list(title, _offer_say if here.is_empty() else "", labels, done, _keys)


func show_marks(marks: PackedInt32Array, current: int, progress: float) -> void:
	box.set_marks(marks, current, progress)
	# The step that was on the table is done with: nothing of it to point at.
	if current + 1 != _number:
		_step = null


func is_speaking() -> bool:
	return box.is_typing()


func hurry() -> void:
	box.finish_typing()


func close() -> void:
	_open = false
	_step = null
	_offered = false
	box.close()
	box.set_rings(PackedVector2Array(), false)
	marker.aim(null)


# --- where to go, what to press ---


## The marker over the gear to go to, unless the player is at it; and rings
## over the parts to press on the gear they are at.
func _point(here: String) -> void:
	var gear: Node3D = null
	if _step != null and not _step.at.is_empty() and find_gear.is_valid():
		gear = find_gear.call(_step.at)
	var there: bool = _step != null and (here == _step.at or _step.pointer_for(here) != null)
	# With everything over the picture hidden (F1, `Hud`), the marker goes too.
	var unseen: bool = hidden or (_layer != null and not _layer.visible)
	marker.aim(null if there or unseen else gear)
	# Away from where the step is done, the small print says where that is,
	# in the marker's colour, in place of the keys.
	var where: String = ""
	if gear != null and not there:
		var called: String = GEAR_NAMES.get(_step.at, _step.at.replace("_", " "))
		where = "AT %s" % called.to_upper()
	if _briefed and _step != null and where != _where:
		_where = where
		box.set_keys(_keys if where.is_empty() else where)
	var rings: PackedVector2Array = PackedVector2Array()
	var numbered: bool = false
	var pointer: GuideStep.Pointer = _step.pointer_for(here) if _step != null else null
	var at: Instrument = (find_gear.call(here) as Instrument) if pointer != null else null
	if at != null and at.focused and not at.looking_at_room and not hidden:
		# Parts of a structure step are pressed in order; a taste step's, as liked.
		numbered = not pointer.parts.is_empty() and not _step.is_taste()
		for id: String in pointer.parts:
			var on_screen: Vector2 = at.point_of(id)
			if on_screen != Vector2.INF:
				rings.append(on_screen)
		for id: String in pad_ids(at as DrumMachine, pointer):
			var on_screen: Vector2 = at.point_of(id)
			if on_screen != Vector2.INF:
				rings.append(on_screen)
	box.set_rings(rings, numbered)


## The pads of a drum machine that still want a hit, of the bar its pads
## show, as the ids of its parts (`step:ROW:PAD`).
func pad_ids(drums: DrumMachine, pointer: GuideStep.Pointer) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if drums == null or pointer == null or pointer.hit_steps.is_empty():
		return found
	var song: Song = drums.music.song
	var track: int = song.track_index(pointer.hit_track)
	var row: int = drums.tracks().find(track)
	if row < 0:
		return found
	var first: int = drums.pager.first_step()
	# Steps of a bar are wanted in every bar; steps further on, in theirs.
	var every_bar: bool = true
	for step: int in pointer.hit_steps:
		every_bar = every_bar and step < Song.STEPS_PER_BAR
	for step: int in pointer.hit_steps:
		var pad: int = step if every_bar else step - first
		var at_step: int = first + pad
		if pad < 0 or pad >= Song.STEPS_PER_BAR or at_step >= song.tracks[track].length:
			continue
		if song.tracks[track].has_note(at_step):
			continue
		found.append("step:%d:%d" % [row, pad])
	return found
