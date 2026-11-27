class_name StudioSound
extends Node
## What is heard where: the party's song and the studio's each play on an
## audio bus of their own, and this sets how loud each bus is, and how
## muffled, for wherever the player is.
##
## In the party only the party is heard; in the studio only the studio. The
## walls and the glass let nothing through. The door lets the other room in
## as far as it is open: from inside, the party muffled and quiet behind it,
## coming in as it swings open and loud as you step through; from outside,
## the studio as faintly. Nothing here touches the engines: it is Godot's
## buses, their volume and a low-pass on each.
##
## A bus that is not to be heard at all is muted, so that it is exact
## silence. Whatever the room is told when it leaves the tree, the party's
## bus is put back as it was (Master, untouched).

const PARTY_BUS: StringName = &"Party"
const STUDIO_BUS: StringName = &"Studio"
## Every one of these in the tree: the old game and a new one can be there
## together for a frame, and the one that leaves must not undo the other.
const GROUP: StringName = &"studio_sounds"
## How loud the other room comes through the open door, standing in the
## doorway (as a share of full), and how fast that falls away with the
## distance from the doorway: half at `FALL_OFF` metres.
const THROUGH_DOOR: float = 0.75
const FALL_OFF: float = 1.3
## The low-pass of a room heard through the door: this far down with the
## door barely open and far away, up to this with it wide open close by.
const MUFFLED: float = 280.0
const CLEAR: float = 20000.0
## Below this share of full a bus is muted.
const SILENT: float = 0.0006
## How fast what is heard follows where the player is, per second: quick,
## so a door swinging shut is heard shutting.
const FOLLOW: float = 30.0

## The two songs.
var party: SongPlayer
var studio: SongPlayer
## How loud each is right now (a share of full), and how open its low-pass.
var party_share: float = 1.0
var studio_share: float = 0.0
var party_cutoff: float = CLEAR
var studio_cutoff: float = CLEAR

var _party_filter: AudioEffectLowPassFilter
var _studio_filter: AudioEffectLowPassFilter


func _init(party_song: SongPlayer, studio_song: SongPlayer) -> void:
	party = party_song
	studio = studio_song


func _ready() -> void:
	add_to_group(GROUP)
	_party_filter = _make_bus(PARTY_BUS)
	_studio_filter = _make_bus(STUDIO_BUS)
	party.bus = PARTY_BUS
	studio.bus = STUDIO_BUS
	_apply()


func _exit_tree() -> void:
	if get_tree().get_nodes_in_group(GROUP).size() > 1:
		return
	party.bus = &"Master"
	party_share = 1.0
	party_cutoff = CLEAR
	studio_share = 0.0
	_apply()


## Where the player is: `inside` 0 in the party to 1 in the studio (between
## while they are in the doorway), how far open the door is (0 to 1), and
## how far from the doorway they are, in metres.
func hear(inside: float, open: float, from_door: float, delta: float) -> void:
	var through: float = open / (1.0 + pow(from_door / FALL_OFF, 2.0))
	var leak: float = through * THROUGH_DOOR
	var muffled: float = MUFFLED * pow(CLEAR / MUFFLED, clampf(through, 0.0, 1.0))
	var follow: float = 1.0 - exp(-FOLLOW * delta)
	party_share = lerpf(party_share, lerpf(1.0, leak, inside), follow)
	studio_share = lerpf(studio_share, lerpf(leak, 1.0, inside), follow)
	party_cutoff = _towards(party_cutoff, _blend(CLEAR, muffled, inside), follow)
	studio_cutoff = _towards(studio_cutoff, _blend(muffled, CLEAR, inside), follow)
	_apply()


func _apply() -> void:
	_set_bus(PARTY_BUS, _party_filter, party_share, party_cutoff)
	_set_bus(STUDIO_BUS, _studio_filter, studio_share, studio_cutoff)


func _set_bus(
	bus_name: StringName, filter: AudioEffectLowPassFilter, share: float, cutoff: float
) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	var silent: bool = share < SILENT
	AudioServer.set_bus_mute(bus, silent)
	AudioServer.set_bus_volume_db(bus, 0.0 if share >= 0.999 else linear_to_db(maxf(share, SILENT)))
	var muffling: bool = cutoff < CLEAR * 0.95 and not silent
	if filter != null:
		filter.cutoff_hz = cutoff
	AudioServer.set_bus_effect_enabled(bus, 0, muffling)


## A bus of that name going to Master, with a low-pass on it (switched off),
## made if there is none yet. Returns its low-pass.
func _make_bus(bus_name: StringName) -> AudioEffectLowPassFilter:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, bus_name)
		AudioServer.set_bus_send(bus, &"Master")
	var filter: AudioEffectLowPassFilter = null
	if AudioServer.get_bus_effect_count(bus) > 0:
		filter = AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
	if filter == null:
		filter = AudioEffectLowPassFilter.new()
		filter.db = AudioEffectFilter.FILTER_24DB
		filter.resonance = 0.4
		AudioServer.add_bus_effect(bus, filter, 0)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	return filter


## A frequency between two others, evenly to the ear (on a log scale).
static func _blend(from: float, to: float, part: float) -> float:
	return exp(lerpf(log(from), log(to), clampf(part, 0.0, 1.0)))


static func _towards(from: float, to: float, part: float) -> float:
	return _blend(from, to, part)
