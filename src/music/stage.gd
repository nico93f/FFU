class_name Stage
extends RefCounted
## The stage's instruments, as the party's song player knows them
## (iteration 7, package J): two sides, each with a drum machine, a bass, a
## keys and a lead keyboard, a second drum machine and a second keyboard,
## every one its own track (a drum machine's eight drums are one) with a
## strip in the engine: a fader, a mute, a filter and two sends
## (`drums1_fader`...). `Main` tells it which instruments there are
## (`set_up`); package K's DAW on the party's laptop works them through
## `SongPlayer` (`stage_tracks`, `set_stage_level`...), which hands the work
## to this.
##
## A stage track is named by its strip (`drums1`, `keys3`): the right side
## plays the first set of tracks and the third set's drums and keys, the
## left the second and the fourth's (see `Track.set_index`).
##
## Mute and solo are kept here and given to the engine as each strip's
## mute: a strip is silent while it is muted, or while another track of its
## side is soloed and it is not.

## A strip at rest: as the song has it.
const REST: Dictionary[String, float] = {
	"fader": 1.0, "mute": 0.0, "filter": 0.0, "echo": 0.0, "space": 0.0
}
## A send by its name for the DAW, and the strip's parameter it is.
const SENDS: Dictionary[StringName, String] = {&"echo": "echo", &"space": "space"}


## One instrument of the stage.
class Entry:
	## Its strip's name (`drums1`), which is its id.
	var id: StringName
	## `Track.LEFT` or `Track.RIGHT`.
	var side: int
	## `drums`, `bass`, `keys`, `lead`, or `synth` for the second keyboard,
	## which takes any synth part.
	var kind: StringName
	## As the DAW shows it: "DRUMS", "DRUMS 2", "BASS", "KEYS", "LEAD",
	## "SYNTH".
	var name: String
	## The instrument, and what the tools call it (`Instrument.gear_name`).
	var gear: Node3D
	var gear_name: String
	## Its slot for cartridges, or null.
	var slot: GearSlot
	## The engine's tracks it plays, and its strip's index.
	var tracks: Array[int] = []
	var strip: int = -1


## The song player it is the stage of.
var music: SongPlayer
## The instruments, left side first, then right; each side in the order
## `Main` gave.
var entries: Array[Entry] = []

## Who set it up: only they take it down (between two tests the old game
## and the new one are both there for a frame).
var _owner: Object = null
var _muted: Dictionary[StringName, bool] = {}
var _soloed: Dictionary[StringName, bool] = {}


func _init(player: SongPlayer) -> void:
	music = player


## The stage's instruments are these, from now on, set up by `by`. Every
## strip is put back to rest, and the right side is heard.
func set_up(made: Array[Entry], by: Object) -> void:
	_rest()
	_owner = by
	entries.clear()
	for side: int in [Track.LEFT, Track.RIGHT]:
		for entry: Entry in made:
			if entry.side == side:
				entries.append(entry)
	for each: Entry in entries:
		if each.slot == null:
			continue
		for changed: Signal in [each.slot.went_in, each.slot.came_out, each.slot.poured]:
			if not changed.is_connected(_slot_changed):
				changed.connect(_slot_changed)
	music.stage_changed.emit()


## Taken down by whoever set it up (their game leaves the tree): no stage,
## every strip at rest, the right side heard.
func take_down(by: Object) -> void:
	if by != _owner:
		return
	_rest()
	_owner = null
	entries.clear()
	music.stage_changed.emit()


## The instrument with that id, or null.
func entry(id: StringName) -> Entry:
	for each: Entry in entries:
		if each.id == id:
			return each
	return null


## The instrument that plays a track, or null.
func entry_of(track: int) -> Entry:
	for each: Entry in entries:
		if track in each.tracks:
			return each
	return null


## Every instrument as the DAW wants it (see `SongPlayer.stage_tracks`).
func describe() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for each: Entry in entries:
		var docked: CartridgeThing = each.slot.docked if each.slot != null else null
		var holds: Cartridge = docked.cartridge if docked != null else null
		(
			found
			. append(
				{
					"id": each.id,
					"side": each.side,
					"kind": each.kind,
					"name": each.name,
					"gear": each.gear_name,
					"has_cartridge": docked != null,
					"cartridge": holds.name if holds != null else "",
				}
			)
		)
	return found


func set_level(id: StringName, level: float) -> void:
	_put(id, "fader", clampf(level, 0.0, 1.0))


func level(id: StringName) -> float:
	return _read(id, "fader")


func set_mute(id: StringName, on: bool) -> void:
	if entry(id) == null:
		return
	_muted[id] = on
	_push_mutes()


func is_muted(id: StringName) -> bool:
	return _muted.get(id, false)


## Solo within its side: while any track of a side is soloed, the others of
## that side are silent. The other side is not touched.
func set_solo(id: StringName, on: bool) -> void:
	if entry(id) == null:
		return
	_soloed[id] = on
	_push_mutes()


func is_soloed(id: StringName) -> bool:
	return _soloed.get(id, false)


## -1 a low-pass closed, 0 nothing, 1 a high-pass open.
func set_filter(id: StringName, amount: float) -> void:
	_put(id, "filter", clampf(amount, -1.0, 1.0))


func filter(id: StringName) -> float:
	return _read(id, "filter")


## `send` is `echo` or `space` (the reverb), 0 to 1.
func set_send(id: StringName, send: StringName, amount: float) -> void:
	if SENDS.has(send):
		_put(id, SENDS[send], clampf(amount, 0.0, 1.0))


func send(id: StringName, which: StringName) -> float:
	return _read(id, SENDS[which]) if SENDS.has(which) else 0.0


## How loud it plays now, 0 to 1 on a scale of decibels (-48 dB to full),
## whether its side is heard or not: for meters.
func meter(id: StringName) -> float:
	var each: Entry = entry(id)
	if each == null:
		return 0.0
	var loudest: float = 0.0
	for track: int in each.tracks:
		loudest = maxf(loudest, music.track_loudness(track))
	if loudest <= 0.0:
		return 0.0
	return clampf((linear_to_db(loudest) + 48.0) / 48.0, 0.0, 1.0)


## Whether none of the stage's drum machines has a note, or one on its way:
## a drum cartridge then brings its tempo and swing (it sets the time).
func drums_silent() -> bool:
	for each: Entry in entries:
		if each.kind != Cartridge.DRUMS:
			continue
		if each.slot != null and each.slot.is_pouring():
			return false
		for track: int in each.tracks:
			if not music.song.tracks[track].is_empty():
				return false
	return true


# --- inside ---


func _put(id: StringName, which: String, value: float) -> void:
	var each: Entry = entry(id)
	if each == null:
		return
	music.set_param("%s_%s" % [each.id, which], value)
	music.stage_changed.emit()


func _read(id: StringName, which: String) -> float:
	var each: Entry = entry(id)
	if each == null:
		return 0.0
	return music.get_param("%s_%s" % [each.id, which])


## Each strip's mute in the engine: muted, or silenced by a solo on its side.
func _push_mutes() -> void:
	var soloing: Dictionary[int, bool] = {}
	for each: Entry in entries:
		if is_soloed(each.id):
			soloing[each.side] = true
	for each: Entry in entries:
		var silent: bool = is_muted(each.id) or (soloing.has(each.side) and not is_soloed(each.id))
		var name: String = "%s_mute" % each.id
		if (music.get_param(name) >= 0.5) != silent:
			music.set_param(name, 1.0 if silent else 0.0)
	music.stage_changed.emit()


## Every strip of the engine's back to rest, the right side heard at once.
func _rest() -> void:
	_muted.clear()
	_soloed.clear()
	for strip: String in Song.strips():
		for which: String in REST:
			var name: String = "%s_%s" % [strip, which]
			if music.get_param(name) != REST[which]:
				music.set_param(name, REST[which])
	music.set_param("side_lands", 1.0)
	music.set_param("side", Track.RIGHT)


## A cartridge went in, came out or poured (whatever the signal brings).
func _slot_changed(_what: Variant = null, _bar: Variant = null) -> void:
	music.stage_changed.emit()
