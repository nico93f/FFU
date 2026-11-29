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
## slot), at the side at the laptop (whose screen fills the top).
const PLACES: Dictionary[String, SidekickBox.Place] = {
	"drums": SidekickBox.Place.TOP_RIGHT,
	"keyboard": SidekickBox.Place.TOP,
	"pot": SidekickBox.Place.TOP,
	"laptop": SidekickBox.Place.LEFT,
	"lug": SidekickBox.Place.TOP,
	"chord_bar": SidekickBox.Place.TOP,
	"crank": SidekickBox.Place.TOP,
}
## What the small print says about the keys.
const KEYS_TASTE: String = "F2  sounds good"
const KEYS_STEP: String = "F3  put away"
## A strict recipe says which beat the step is in: the small print, and
## under "it is yours" how to go on.
const KEYS_DO: String = "DO THIS"
const KEYS_HEAR: String = "LISTEN..."
const KEYS_YOURS: String = "YOURS    F2 next    F4 put back"
const YOURS_WHY: String = "F2 when you're done exploring. F4 puts it back the way I wrote it."
## What each piece of gear is called where the box says where to go.
const GEAR_NAMES: Dictionary[String, String] = {
	"drums": "the drum machine",
	"keyboard": "the keyboard",
	"pot": "the Bop Pot",
	"laptop": "the laptop",
	"lug": "the Lug",
	"chord_bar": "the Chord Bar",
	"crank": "the Crank",
}

var box: SidekickBox
var marker: GuideMarker
## The sheet that dims a locked instrument but for the parts that work.
var dim: GuideDim
## Whether the recipe followed is a strict one (`Guide.strict`).
var strict: bool = false
## A function of a gear's name (a variable of `Studio`) that returns it, or
## null.
var find_gear: Callable = Callable()
## A function that returns the name of the gear the player is at, or "".
var at_gear: Callable = Callable()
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
## The layer the box is drawn on, if it is one (the HUD): hidden, the marker
## in the room is hidden with it.
var _layer: CanvasLayer = null


func _init(into: Node) -> void:
	_layer = into as CanvasLayer
	box = SidekickBox.new()
	into.add_child(box)
	# Under everything else the HUD draws.
	into.move_child(box, 0)
	dim = GuideDim.new()
	into.add_child(dim)
	into.move_child(dim, 0)
	marker = GuideMarker.new()
	add_child(marker)


func _process(_delta: float) -> void:
	if not _open:
		return
	var started: int = Time.get_ticks_usec()
	var here: String = at_gear.call() if at_gear.is_valid() else ""
	box.place = PLACES.get(here, SidekickBox.Place.BOTTOM)
	if hidden and box.is_open():
		box.close()
	elif not hidden and not box.is_open():
		box.open()
	_point(here)
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


# --- the voice ---


func open(guide: Guide) -> void:
	_open = true
	_step = null
	strict = guide != null and guide.strict
	box.open()


func speak(text: String, mood: StringName) -> void:
	_briefed = false
	box.show_line(text, mood)


func brief(step: GuideStep, number: int, total: int) -> void:
	_step = step
	_number = number
	_briefed = true
	_keys = KEYS_TASTE if step.is_taste() else KEYS_STEP
	_where = ""
	var title: String = "%d/%d   %s" % [number, total, step.title.to_upper()]
	if not strict:
		box.show_brief(title, step.say, step.why, _keys)
		return
	# A strict recipe: the box says whose turn it is.
	match beat:
		GuideFollower.Beat.HEAR:
			_keys = _listening(step)
			box.show_brief(title, heard_line, step.why, _keys, PRAISE)
		GuideFollower.Beat.YOURS:
			_keys = KEYS_YOURS
			box.show_brief(title, yours_line, YOURS_WHY, _keys, OWN)
		_:
			_keys = KEYS_DO
			box.show_brief(title, step.say, step.why, _keys)


## The small print while the player is held to listen: which bar of how many.
func _listening(step: GuideStep) -> String:
	if heard < 0:
		return KEYS_HEAR
	return "%s  BAR %d OF %d" % [KEYS_HEAR, mini(heard + 1, step.hear), step.hear]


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
	box.close()
	box.set_rings(PackedVector2Array(), false)
	dim.show_spots(false)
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
	var doing: bool = not strict or beat == GuideFollower.Beat.DO
	if gear != null and not there and doing:
		where = "AT %s" % String(GEAR_NAMES.get(_step.at, "")).to_upper()
	if _briefed and _step != null and where != _where:
		_where = where
		box.set_keys(_keys if where.is_empty() else where)
	# Listening: the small print counts the bars.
	if _briefed and _step != null and strict and beat == GuideFollower.Beat.HEAR:
		if _listening(_step) != _keys:
			_keys = _listening(_step)
			box.set_keys(_keys)
	var rings: PackedVector2Array = PackedVector2Array()
	var numbered: bool = false
	var pointer: GuideStep.Pointer = _step.pointer_for(here) if _step != null and doing else null
	var seated: Instrument = null
	if not here.is_empty() and find_gear.is_valid():
		seated = find_gear.call(here) as Instrument
	var at: Instrument = seated if pointer != null else null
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
	_dim(seated, unseen)


## A locked instrument is dimmed but for the parts that work.
func _dim(at: Instrument, unseen: bool) -> void:
	if at == null or at.lock == null or not at.focused or at.looking_at_room or unseen:
		dim.show_spots(false)
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var spots: PackedVector3Array = PackedVector3Array()
	var ids: PackedStringArray = at.lock.parts.duplicate()
	ids.append_array(GearLock.FREE_PARTS)
	for id: String in ids:
		var part: GearPart = at.part(id)
		var middle: Vector2 = at.point_of(id)
		if part == null or middle == Vector2.INF or camera == null or not part.is_visible_in_tree():
			continue
		# As wide as the part looks from here.
		var reach: float = 12.0
		for corner: int in 8:
			var point: Vector3 = part.global_transform * part.hit.get_endpoint(corner)
			reach = maxf(reach, camera.unproject_position(point).distance_to(middle))
		spots.append(Vector3(middle.x, middle.y, reach * 1.15 + 6.0))
	dim.show_spots(true, spots)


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
