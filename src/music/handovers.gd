class_name Handovers
extends RefCounted
## The handovers `Music` has on their way: what each brings, written into the
## engine's spare copy, and which have been heard taking over. Only `Music`
## uses this; the game calls `Music.hand_over`. See "As built by package A"
## in docs/specs/05-cartridges.md.

## The track parameter that silences a track: `Music` decides it, from the
## track's own mute and from solo.
const MUTE: String = "mute"


## One handover on its way.
class Flight:
	var id: int
	var tracks: Array[int] = []
	## What each of `tracks` becomes.
	var copies: Array[Track] = []
	## Song-wide values it sets, by name: `tempo`, `swing`, `kit` (a label)
	## or another parameter of the song.
	var settings: Dictionary[String, Variant] = {}
	## Where it took over, once it has: the bar, counted from the start, or
	## -1 if the loop was stopped; and the section of the song it came into.
	var bar: int = -1
	var section: int = 0


var _stream: GrooveboxStream
var _flights: Array[Flight] = []


func _init(stream: GrooveboxStream) -> void:
	_stream = stream


## Starts one. Null if the engine has no room.
func begin() -> Flight:
	var id: int = _stream.begin_handover()
	if id < 0:
		return null
	var flight: Flight = Flight.new()
	flight.id = id
	return flight


## Puts a track in it as `copy` has it, whole: its notes, length and
## parameters (each one it does not set at the engine's default), and with
## `heard` false, muted. False if the track is on its way in another one.
func add_track(flight: Flight, track: int, copy: Track, heard: bool) -> bool:
	if not _stream.handover_track(flight.id, track, copy.length):
		return false
	for param: String in copy.params:
		if param != MUTE:
			_stream.handover_param(flight.id, track, param, copy.params[param])
	_stream.handover_param(flight.id, track, MUTE, 0.0 if heard else 1.0)
	var last: int = -1
	for note: Note in copy.notes:
		if note.step == last:
			continue
		last = note.step
		var fields: Array[PackedInt32Array] = Handovers.note_fields(copy.notes_at(last))
		_stream.handover_step(
			flight.id, track, last, fields[0], fields[1], fields[2], fields[3], fields[4], fields[5]
		)
	flight.tracks.append(track)
	flight.copies.append(copy)
	return true


## A song parameter it sets on the bar line too. False if another handover
## on its way sets it.
func add_global(flight: Flight, param: String, value: float) -> bool:
	if not _stream.handover_global(flight.id, param, value):
		return false
	flight.settings[param] = value
	return true


## Sends it on its way: into the section playing on its bar line, or
## `section` if it lands at once. See `Music.hand_over`.
func queue(flight: Flight, at_bar: int, restart: bool, section: int = 0) -> void:
	_stream.queue_handover_in(flight.id, at_bar, restart, section)
	_flights.append(flight)


## Gives up one that could not be finished writing.
func drop(flight: Flight) -> void:
	_stream.cancel_handover(flight.id)


## Calls one off, if it has not started taking over.
func cancel(id: int) -> bool:
	if not _stream.cancel_handover(id):
		return false
	for flight: Flight in _flights:
		if flight.id == id:
			_flights.erase(flight)
			break
	return true


## Whether any is on its way: not heard taking over yet.
func waiting() -> bool:
	return not _flights.is_empty()


## Whether a track is on its way in one.
func holds(track: int) -> bool:
	for flight: Flight in _flights:
		if track in flight.tracks:
			return true
	return false


## Forgets them all: the engine's reset has called them off.
func forget() -> void:
	_flights.clear()


## The ones that have taken over and been heard doing it: by the time the
## output rendered up to `heard_frames` is heard (the report `Music` is
## publishing). They are finished in the engine, so that edits go to what
## they brought, and forgotten here; `Music` puts them into its song.
func heard(heard_frames: int) -> Array[Flight]:
	var done: Array[Flight] = []
	for flight: Flight in _flights.duplicate():
		var state: Dictionary = _stream.handover_state(flight.id)
		match state["state"]:
			"landed":
				if heard_frames >= state["frame"]:
					flight.bar = state["bar"]
					flight.section = state["section"]
					_stream.finish_handover(flight.id)
					_flights.erase(flight)
					done.append(flight)
			"gone":
				_flights.erase(flight)
	return done


## Notes as the engine takes them: pitches, velocities, lengths, chances,
## nudges and repeats, side by side.
static func note_fields(notes: Array[Note]) -> Array[PackedInt32Array]:
	# Filled here: a packed array taken out of an Array is a copy.
	var pitches: PackedInt32Array = PackedInt32Array()
	var velocities: PackedInt32Array = PackedInt32Array()
	var lengths: PackedInt32Array = PackedInt32Array()
	var chances: PackedInt32Array = PackedInt32Array()
	var nudges: PackedInt32Array = PackedInt32Array()
	var repeats: PackedInt32Array = PackedInt32Array()
	for note: Note in notes:
		pitches.append(note.pitch)
		velocities.append(note.velocity)
		lengths.append(note.length)
		chances.append(note.chance)
		nudges.append(note.nudge)
		repeats.append(note.repeat)
	return [pitches, velocities, lengths, chances, nudges, repeats]
