class_name StudioSound
extends Node
## What is heard where: the party's song and the studio's each play on an
## audio bus of their own, and this sets how loud each bus is, and how
## muffled, for wherever the player is.
##
## In the party only the party is heard: the studio's walls and glass let
## nothing of it out, and its door as far as it is open. In the studio the
## party is heard as much as the fader by its door lets in (iteration 15,
## package S: `PartyFader`, `hear`'s `let_in`), anywhere in the room, at an
## instrument or not: at the bottom none of it, at the top as loud and as
## clear as in the hall, and between only quieter. The door swinging open
## lets it in on top of that, louder and clearer the more it opens and the
## nearer the player is to it, muffled through a door barely open
## (`IN_MUFFLED`). (From iteration 7's package H until then the glass let
## it through quiet and muffled, and at an instrument it was heard low and
## clear, as on headphones.) Nothing here touches the engines: it is
## Godot's buses, their volume and a low-pass on each.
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
## studio's rests out in the party with its door shut; the party's in the
## studio with the fader shut and the door too, but only while nothing
## leans on its clock (`hear`'s `clock_used`): the studio's song plays on the
## party's clock, so the party's engine runs while that plays, and while the
## player is at any piece of gear, where PLAY is pressed (it wakes at once
## when they get there, before a press can reach the studio's song).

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
## How far down the low-pass of the party is in the studio with only the
## door letting it in, barely open and far from it (the lobby's wall's,
## as the glass's was before the fader).
const IN_MUFFLED: float = WALL_MUFFLED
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
## them (`lobby.y`, as `through` here is for the studio's); how much of the
## party the fader by the studio's door lets in (`let_in`, a share of full:
## `PartyFader.share`); and whether anything leans on the party's clock
## (`clock_used`: the studio's song plays, or the player is at gear), which
## keeps its engine going though nobody hears it.
func hear(
	inside: float,
	open: float,
	from_door: float,
	delta: float,
	lobby: Vector2 = Vector2.ZERO,
	let_in: float = 0.0,
	clock_used: bool = true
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
	# In the studio: as much of the party as the fader lets in, clear, and on
	# top of it what the door lets in, muffled the less it does. One low-pass
	# for both: open while the fader's share is the louder, and while the door
	# lets nothing in (so the fader going up from shut is never a filter
	# opening, only the party getting louder).
	var let: float = clampf(let_in, 0.0, 1.0)
	var by_door: float = (1.0 - let) * leak
	var in_here: float = let + by_door
	var door_clear: float = IN_MUFFLED * pow(CLEAR / IN_MUFFLED, clampf(through, 0.0, 1.0))
	var clear_part: float = 1.0 if by_door < SILENT else clampf(let / by_door, 0.0, 1.0)
	var in_clear: float = _blend(door_clear, CLEAR, clear_part)
	var party_wanted: float = lerpf(out_here, in_here, inside)
	var studio_wanted: float = lerpf(leak, 1.0, inside)
	party_share = lerpf(party_share, party_wanted, follow)
	studio_share = lerpf(studio_share, studio_wanted, follow)
	party_cutoff = _towards(party_cutoff, _blend(out_clear, in_clear, inside), follow)
	studio_cutoff = _towards(studio_cutoff, _blend(muffled, CLEAR, inside), follow)
	_apply()
	_rest(party_wanted, studio_wanted, delta, clock_used)


## Only the song that can be heard plays: the other's engine rests once its
## room has been out of hearing a moment, and wakes the moment it is not.
## The party's never rests while its clock is used (`clock_used`), and wakes
## at once when it is: in this frame, before the next press (PLAY at an
## instrument) can reach a studio song that would find no clock to follow.
func _rest(party_wanted: float, studio_wanted: float, delta: float, clock_used: bool) -> void:
	var party_quiet: bool = party_wanted < SILENT and party_share < SILENT and not clock_used
	_party_unheard = _party_unheard + delta if party_quiet else 0.0
	var studio_quiet: bool = studio_wanted < SILENT and studio_share < SILENT
	_studio_unheard = _studio_unheard + delta if studio_quiet else 0.0
	party.unheard = _party_unheard > REST_AFTER
	studio.unheard = _studio_unheard > REST_AFTER
	if clock_used and party.resting:
		party.resting = false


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
