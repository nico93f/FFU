class_name MasterBook
extends RefCounted
## The master's starting points (iteration 14, package A): a genre's master
## in one press, then the knobs. Each is the master of the game's own song
## of that genre (`songs/<genre>.json`, the "genre's master" the song factory
## put on its labelled takes), so a loop made in the studio sounds as the
## shipped song does through its desk. Where the factory added to a song's
## master for its takes, that is kept too (`FACTORY`); where a song's master
## is only a room, which a studio loop barely hears, the game adds the tape's
## glue (`ADDED`).
##
## A starting point sets every knob of the master but the volume (`KNOBS`):
## what it does not name goes to the engine's own default, which is what a
## new song has (PLAIN). The volume is left to the player, as the factory
## left it out of its takes.
##
## Data only; `MasterBox` presses them through the song player it plays.

## Every knob of the master a starting point sets, in the engine's names and
## in the order the box has them: the filter, the echo, the reverb, the tape.
const KNOBS: Array[String] = [
	"cutoff",
	"resonance",
	"echo_time",
	"echo_feedback",
	"reverb_time",
	"reverb_damp",
	"reverb_level",
	"tape_wow",
	"tape_flutter",
	"tape_drive",
	"tape_hiss",
	"tape_crackle",
]
## The master's last knob, which no starting point turns.
const VOLUME: String = "volume"
## How far from a starting point a master may be, all its knobs' distances
## on their travel added up, and still be said to come from it (`nearest`).
const NEAR: float = 1.0
## The starting point that is the engine's own master: a new song's.
const PLAIN: StringName = &"plain"
## The ids, in the order of the buttons: PLAIN, then the genres in the order
## the studio laptop's GENRE offers them (`SongShapes.GENRES`).
const IDS: Array[StringName] = [
	PLAIN,
	SongShapes.LOFI,
	SongShapes.BOOM_BAP,
	SongShapes.DUB,
	SongShapes.HOUSE,
	SongShapes.TECHNO,
	SongShapes.SYNTHWAVE,
	SongShapes.DRUM_AND_BASS,
]
## The song each genre's master is read from, by hand (a test holds them
## against the files).
const SONGS: Dictionary[StringName, String] = {
	SongShapes.LOFI: "res://songs/lofi.json",
	SongShapes.BOOM_BAP: "res://songs/boom-bap.json",
	SongShapes.DUB: "res://songs/dub.json",
	SongShapes.HOUSE: "res://songs/house.json",
	SongShapes.TECHNO: "res://songs/techno.json",
	SongShapes.SYNTHWAVE: "res://songs/synthwave.json",
	SongShapes.DRUM_AND_BASS: "res://songs/drum-and-bass.json",
}
## What the song factory put over a song's master for its takes, kept here:
## a little crackle on boom bap (`auditions/2026-11-27-factory-lofi-boombap-dub`),
## and techno's long dark room with the echo piling up, the "dub master" of
## Third shift (`auditions/2026-11-27-factory-house-techno`).
const FACTORY: Dictionary[StringName, Dictionary] = {
	SongShapes.BOOM_BAP: {"tape_crackle": 0.2},
	SongShapes.TECHNO: {"echo_feedback": 0.62, "reverb_time": 3.2, "reverb_damp": 0.7},
}
## What the game adds over those (iteration 14, package A): the songs of
## house, techno, synthwave and drum and bass have a master that is only a
## room, which a loop made in the studio barely hears (its tracks send
## little to the room; measured, no loudness and no peak moved). Each gets
## the tape's drive, the glue a finished record has (`tape.rs`: loud peaks
## rounded off, quiet ones brought up, the level kept), and techno's and
## synthwave's rooms more of their level; synthwave a cassette's warble.
const ADDED: Dictionary[StringName, Dictionary] = {
	SongShapes.HOUSE: {"tape_drive": 0.2},
	SongShapes.TECHNO: {"tape_drive": 0.3, "reverb_level": 0.8},
	SongShapes.SYNTHWAVE:
	{"tape_drive": 0.12, "tape_wow": 0.08, "tape_flutter": 0.12, "reverb_level": 0.85},
	SongShapes.DRUM_AND_BASS: {"tape_drive": 0.25},
}
## Each starting point's master, as the song file, the factory and the game
## have it (`FACTORY`, `ADDED`): only what differs from the engine's
## defaults.
const VALUES: Dictionary[StringName, Dictionary] = {
	PLAIN: {},
	SongShapes.LOFI:
	{
		"cutoff": 6500.0,
		"resonance": 0.1,
		"reverb_time": 1.6,
		"reverb_damp": 0.6,
		"reverb_level": 0.7,
		"echo_time": 3.0,
		"echo_feedback": 0.35,
		"tape_wow": 0.35,
		"tape_flutter": 0.2,
		"tape_drive": 0.3,
		"tape_hiss": 0.3,
		"tape_crackle": 0.3,
	},
	SongShapes.BOOM_BAP:
	{
		"cutoff": 9000.0,
		"reverb_time": 1.2,
		"reverb_damp": 0.6,
		"reverb_level": 0.6,
		"echo_time": 3.0,
		"echo_feedback": 0.3,
		"tape_drive": 0.25,
		"tape_crackle": 0.2,
	},
	SongShapes.DUB:
	{
		"cutoff": 8000.0,
		"reverb_time": 2.8,
		"reverb_damp": 0.6,
		"reverb_level": 0.7,
		"echo_time": 3.0,
		"echo_feedback": 0.55,
		"tape_wow": 0.2,
		"tape_drive": 0.3,
		"tape_hiss": 0.15,
		"tape_crackle": 0.1,
	},
	SongShapes.HOUSE:
	{
		"reverb_time": 1.4,
		"reverb_damp": 0.5,
		"reverb_level": 0.6,
		"echo_time": 3.0,
		"echo_feedback": 0.4,
		"tape_drive": 0.2,
	},
	SongShapes.TECHNO:
	{
		"reverb_time": 3.2,
		"reverb_damp": 0.7,
		"reverb_level": 0.8,
		"echo_time": 3.0,
		"echo_feedback": 0.62,
		"tape_drive": 0.3,
	},
	SongShapes.SYNTHWAVE:
	{
		"reverb_time": 2.6,
		"reverb_damp": 0.4,
		"reverb_level": 0.85,
		"echo_time": 3.0,
		"echo_feedback": 0.4,
		"tape_wow": 0.08,
		"tape_flutter": 0.12,
		"tape_drive": 0.12,
	},
	SongShapes.DRUM_AND_BASS:
	{
		"reverb_time": 2.4,
		"reverb_damp": 0.5,
		"reverb_level": 0.6,
		"echo_time": 3.0,
		"echo_feedback": 0.45,
		"tape_drive": 0.25,
	},
}
## What each says in a line: the god mode panel, the box's readout.
const ABOUTS: Dictionary[StringName, String] = {
	PLAIN: "A new song's master: the engine's own, no tape.",
	SongShapes.LOFI: "Worn, wobbly tape, the top off at 6.5 kHz.",
	SongShapes.BOOM_BAP: "A sampler's grit and crackle, the top at 9 kHz.",
	SongShapes.DUB: "A long room, piling echoes, tape, the top at 8 kHz.",
	SongShapes.HOUSE: "A short room, a few echoes, a little tape glue.",
	SongShapes.TECHNO: "A long dark room, piling echoes, driven tape.",
	SongShapes.SYNTHWAVE: "A big bright room and a cassette's warble.",
	SongShapes.DRUM_AND_BASS: "A wide room behind the breaks, driven tape.",
}


## What the button says: "LO-FI", "PLAIN".
static func label(id: StringName) -> String:
	return "PLAIN" if id == PLAIN else SongShapes.LABELS.get(id, String(id).to_upper())


## Every knob of a starting point, by the engine's name: its own value, or
## the engine's default from `music`'s description.
static func values_of(id: StringName, music: SongPlayer) -> Dictionary[String, float]:
	var own: Dictionary = VALUES.get(id, {})
	var out: Dictionary[String, float] = {}
	for knob: String in KNOBS:
		var info: Dictionary = music.param_info(knob)
		if info.is_empty():
			continue
		out[knob] = float(own.get(knob, info["default"]))
	return out


## The starting point the song's master is now, exactly, or `&""` if the
## knobs were turned off every one of them.
static func find(music: SongPlayer) -> StringName:
	for id: StringName in IDS:
		if matches(id, music):
			return id
	return &""


## The starting point the song's master is nearest, knob by knob (how far
## each stands from it on its knob's travel, added up), or `&""` if none is
## within `NEAR`: what a master turned since came from, as far as can be told.
static func nearest(music: SongPlayer) -> StringName:
	var best: StringName = &""
	var best_by: float = NEAR
	for id: StringName in IDS:
		var wanted: Dictionary[String, float] = values_of(id, music)
		var by: float = 0.0
		for knob: String in wanted:
			var info: Dictionary = music.param_info(knob)
			by += absf(
				Param.position(info, music.get_param(knob)) - Param.position(info, wanted[knob])
			)
		if by < best_by:
			best = id
			best_by = by
	return best


## Whether the song's master is that starting point, knob for knob (the
## volume aside).
static func matches(id: StringName, music: SongPlayer) -> bool:
	var wanted: Dictionary[String, float] = values_of(id, music)
	for knob: String in wanted:
		if not is_equal_approx(music.get_param(knob), wanted[knob]):
			return false
	return true
