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
## Since iteration 8 the studio's door opens onto the lobby, which has no
## music of its own: there the party is heard through the arch and the glass
## to the hall, quieter and muffled (`LOBBY_SHARE`, `LOBBY_CUTOFF`), and
## clearer on the last steps through the arch (`hear`'s `lobby`, from
## `PartyRoom.muffled`). From inside the studio, the party comes in through
## its door from beyond the lobby, so quieter still.
##
## A bus that is not to be heard at all is muted, so that it is exact
## silence. Whatever the room is told when it leaves the tree, the party's
## bus is put back as it was (Master, untouched).
##
## Only where somebody listens does an engine play (iteration 6, package I):
## a song player whose bus has been silent for `REST_AFTER` rests (its
## engine is not rendered; see `SongPlayer.resting`), and wakes the moment
## its room can be heard again, the song where it would have been. While the
## studio plays the party's song (`SongPlayer.share`) there is one song and
## one engine, the party's, heard in both rooms as it is: full and clear in
## the studio too, and the door changes nothing.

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
## How loud the party is in the lobby, as a share of full, and how far its
## low-pass is down there.
const LOBBY_SHARE: float = 0.4
const LOBBY_CUTOFF: float = 420.0
## Below this share of full a bus is muted.
const SILENT: float = 0.0006
## How fast what is heard follows where the player is, per second: quick,
## so a door swinging shut is heard shutting.
const FOLLOW: float = 30.0
## How long a room has to be out of hearing before its engine rests, in
## seconds: longer than a door's last swings past shut.
const REST_AFTER: float = 0.4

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
## How long each room has been out of hearing, in seconds.
var _party_unheard: float = 0.0
var _studio_unheard: float = 0.0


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
	# The party's song outlives the room: it plays wherever there is no
	# studio to share it with.
	party.resting = false
	party.bus = &"Master"
	party_share = 1.0
	party_cutoff = CLEAR
	studio_share = 0.0
	_apply()


## Where the player is: `inside` 0 out of the studio to 1 in it (between
## while they are in the doorway), how far open the door is (0 to 1), how far
## from the doorway they are, in metres, and how far into the lobby they are
## (`lobby`: 0 in the hall to 1 in the lobby, `PartyRoom.muffled`).
func hear(inside: float, open: float, from_door: float, delta: float, lobby: float = 0.0) -> void:
	var through: float = open / (1.0 + pow(from_door / FALL_OFF, 2.0))
	var leak: float = through * THROUGH_DOOR
	var muffled: float = MUFFLED * pow(CLEAR / MUFFLED, clampf(through, 0.0, 1.0))
	var follow: float = 1.0 - exp(-FOLLOW * delta)
	# Out of the studio: the party all there in the hall, quiet and muffled
	# in the lobby.
	var out_here: float = lerpf(1.0, LOBBY_SHARE, lobby)
	var out_clear: float = _blend(CLEAR, LOBBY_CUTOFF, lobby)
	# The party's song, shared with the studio, is the studio's song too.
	var one_song: bool = studio.shares == party
	var party_wanted: float = (
		lerpf(out_here, 1.0, inside) if one_song else lerpf(out_here, leak * LOBBY_SHARE, inside)
	)
	var studio_wanted: float = lerpf(leak, 1.0, inside)
	party_share = lerpf(party_share, party_wanted, follow)
	studio_share = lerpf(studio_share, studio_wanted, follow)
	var party_clear: float = (
		_blend(out_clear, CLEAR, inside)
		if one_song
		else _blend(out_clear, minf(muffled, LOBBY_CUTOFF * 2.0), inside)
	)
	party_cutoff = _towards(party_cutoff, party_clear, follow)
	studio_cutoff = _towards(studio_cutoff, _blend(muffled, CLEAR, inside), follow)
	_apply()
	_rest(party_wanted, studio_wanted, one_song, delta)


## Only the song that can be heard plays: the other's engine rests once its
## room has been out of hearing a moment, and wakes the moment it is not.
## The party's never rests while the studio plays it, and the studio's rests
## all the while it does.
func _rest(party_wanted: float, studio_wanted: float, one_song: bool, delta: float) -> void:
	var party_quiet: bool = party_wanted < SILENT and party_share < SILENT
	_party_unheard = _party_unheard + delta if party_quiet and not one_song else 0.0
	var studio_quiet: bool = studio_wanted < SILENT and studio_share < SILENT
	_studio_unheard = _studio_unheard + delta if studio_quiet else 0.0
	party.resting = _party_unheard > REST_AFTER
	if studio.shares == null:
		studio.resting = _studio_unheard > REST_AFTER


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
