class_name StudioSound
extends Node
## What is heard where: the party's song and the studio's each play on an
## audio bus of their own, and this sets how loud each bus is, and how
## muffled, for wherever the player is.
##
## In the party only the party is heard: the studio's walls and glass let
## nothing of it out, and its door as far as it is open. In the studio
## (iteration 7, package H) the party is always there under the studio's own
## song: walking about, through the glass, quiet and muffled
## (`THROUGH_GLASS`, `GLASS_MUFFLED`, as the lobby hears it through its
## wall), and louder and clearer as the door swings open; at one of the
## studio's instruments, as on headphones, low and clear (`HEADPHONES`), with
## the studio's own song loud over it. Nothing here touches the engines: it
## is Godot's buses, their volume and a low-pass on each.
##
## Since iteration 8 the party has a lobby too, a room off the hall with no
## music of its own and a swing door like the studio's: there the party is
## heard through the wall, quiet and muffled (`THROUGH_WALL`, `WALL_MUFFLED`),
## and through the door as the studio hears it through its own, louder and
## clearer as the door opens and the nearer to it, all of it through the
## doorway (`hear`'s `lobby`, from `PartyRoom.lobby_at`).
##
## A bus that is not to be heard at all is muted, so that it is exact
## silence. Whatever the room is told when it leaves the tree, the party's
## bus is put back as it was (Master, untouched).
##
## Only where somebody listens does an engine play (iteration 6, package I):
## a song player whose bus has been silent for `REST_AFTER` rests (its
## engine is not rendered; see `SongPlayer.resting`), and wakes the moment
## its room can be heard again, the song where it would have been. The
## party's is heard everywhere now, the studio included, so only the
## studio's rests: out in the party with its door shut.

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
## How much of the party comes into the lobby through its wall with the door
## shut, as a share of full, and how far down its low-pass is then.
const THROUGH_WALL: float = 0.12
const WALL_MUFFLED: float = 200.0
## The same for the party heard in the studio through its glass, the door
## shut.
const THROUGH_GLASS: float = THROUGH_WALL
const GLASS_MUFFLED: float = WALL_MUFFLED
## How much of the party is heard at one of the studio's instruments, under
## the studio's own song at full: as on headphones, low (about -14 dB) and
## clear, so that what is played there is heard well over it.
const HEADPHONES: float = 0.2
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
	party.unheard = false
	party.resting = false
	party.bus = &"Master"
	party_share = 1.0
	party_cutoff = CLEAR
	studio_share = 0.0
	_apply()


## Where the player is: `inside` 0 out of the studio to 1 in it (between
## while they are in the doorway), how far open the door is (0 to 1), how far
## from the doorway they are, in metres; for the lobby
## (`PartyRoom.lobby_at`), how far into it they are (`lobby.x`, 0 in the hall
## to 1 in the lobby) and how much of the party comes through its door to
## them (`lobby.y`, as `through` here is for the studio's); and whether they
## are at one of the studio's instruments (`phones`: the headphones on).
func hear(
	inside: float,
	open: float,
	from_door: float,
	delta: float,
	lobby: Vector2 = Vector2.ZERO,
	phones: bool = false
) -> void:
	var through: float = open / (1.0 + pow(from_door / FALL_OFF, 2.0))
	var leak: float = through * THROUGH_DOOR
	var muffled: float = MUFFLED * pow(CLEAR / MUFFLED, clampf(through, 0.0, 1.0))
	var follow: float = 1.0 - exp(-FOLLOW * delta)
	# Out of the studio: the party all there in the hall; in the lobby,
	# through its wall, and through its door as far as that lets it in.
	var lobby_leak: float = THROUGH_WALL + (1.0 - THROUGH_WALL) * THROUGH_DOOR * lobby.y
	var lobby_muffled: float = WALL_MUFFLED * pow(CLEAR / WALL_MUFFLED, clampf(lobby.y, 0.0, 1.0))
	var out_here: float = lerpf(1.0, lobby_leak, lobby.x)
	var out_clear: float = _blend(CLEAR, lobby_muffled, lobby.x)
	# In the studio: the party through the glass, and through the door as
	# far as that lets it in; at an instrument, the headphones.
	var in_here: float = THROUGH_GLASS + (1.0 - THROUGH_GLASS) * leak
	var in_clear: float = GLASS_MUFFLED * pow(CLEAR / GLASS_MUFFLED, clampf(through, 0.0, 1.0))
	if phones:
		in_here = HEADPHONES
		in_clear = CLEAR
	var party_wanted: float = lerpf(out_here, in_here, inside)
	var studio_wanted: float = lerpf(leak, 1.0, inside)
	party_share = lerpf(party_share, party_wanted, follow)
	studio_share = lerpf(studio_share, studio_wanted, follow)
	party_cutoff = _towards(party_cutoff, _blend(out_clear, in_clear, inside), follow)
	studio_cutoff = _towards(studio_cutoff, _blend(muffled, CLEAR, inside), follow)
	_apply()
	_rest(party_wanted, studio_wanted, delta)


## Only the song that can be heard plays: the other's engine rests once its
## room has been out of hearing a moment, and wakes the moment it is not.
func _rest(party_wanted: float, studio_wanted: float, delta: float) -> void:
	var party_quiet: bool = party_wanted < SILENT and party_share < SILENT
	_party_unheard = _party_unheard + delta if party_quiet else 0.0
	var studio_quiet: bool = studio_wanted < SILENT and studio_share < SILENT
	_studio_unheard = _studio_unheard + delta if studio_quiet else 0.0
	party.unheard = _party_unheard > REST_AFTER
	studio.unheard = _studio_unheard > REST_AFTER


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
