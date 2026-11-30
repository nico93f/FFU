class_name SynthSections
extends RefCounted
## A synth track's knobs grouped as a synthesizer groups them (iteration 15,
## package D): the two oscillators, what colours them (FM, the tine, noise,
## the glide), the wavetable, the filter and its envelope, the amp's
## envelope, the wavetable's envelope, the two LFOs, the effects, the
## output. The SHAPE page of the big screen lays them out (`ShapeLayout`),
## each with a picture of what its knobs do; the eight knobs of the panel
## page through the same sections (`panel_pages`), so the small screen and
## the big one say the same.
##
## Every knob the engine describes for a synth track is in a section or on
## the panel's last page (the mix: the pan, the duck, the swing, the offset,
## the mute, which a sound leaves to the song); one the engine adds and
## nobody placed goes there too.
##
## Iteration 16, package A: the filter's type and slope joined the filter
## (its type also a row of buttons over its curve), DRIVE is a section of
## its own beside it, and the track's volume went into EFFECTS, OUT (the
## second row had no room left for a section more).
##
## Package B (modulation that moves): every envelope has a delay and a hold,
## and the four envelopes (the amp's, the filter's, the second and the
## wavetable's) share one box on the SHAPE page by tabs, as the three LFOs
## (the first, with its trigger, phase, delay and fade; the second; the
## wavetable's) share another; the filter has its accent; MODULATION is the
## matrix (`ShapeRoutes`): its sources as jacks, its four routes.
##
## Package C (the oscillators): OSC 1 has a PITCH and a FINE of its own, and
## its UNISON, DETUNE and WIDTH (the wavetable's, which now stack any of its
## waves: a supersaw from a saw); OSC 2 has its own (`osc2_unison`...) and a
## TABLE of its own; SUB is a section (LEVEL, OCTAVE, WAVE, and SINE SQUARE
## over its picture). The three share a box by tabs, as the envelopes do.
## The wavetable has KEY TRACK and SNAP.

## What a picture of a section shows (`SynthPictures`).
enum Picture { NONE, WAVE, MIX, TABLE, CURVE, ENVELOPE, LFO, METER, DRIVE, ROUTES, SUB }

## The sections: id, title, its knobs (in order: along the rows of its
## grid), its picture, and the knob its picture steps when clicked (or "").
const SECTIONS: Array[Array] = [
	[
		"osc1",
		"OSC 1",
		[
			"osc1_shape",
			"osc1_level",
			"osc1_semi",
			"osc1_detune",
			"wave_unison",
			"wave_detune",
			"wave_width"
		],
		Picture.WAVE,
		"osc1_shape"
	],
	[
		"osc2",
		"OSC 2",
		[
			"osc2_shape",
			"osc2_level",
			"osc2_semi",
			"osc2_detune",
			"osc2_unison",
			"osc2_unison_detune",
			"osc2_unison_width",
			"osc2_table"
		],
		Picture.WAVE,
		"osc2_shape"
	],
	["sub", "SUB", ["sub_level", "sub_octave", "sub_shape"], Picture.SUB, "sub_shape"],
	[
		"colour",
		"FM, TINE, NOISE",
		["fm", "fm_env", "fm_decay", "glide", "tine", "tine_semi", "tine_decay", "noise"],
		Picture.MIX,
		"",
	],
	[
		"wave",
		"WAVETABLE",
		[
			"wave_table",
			"wave_position",
			"wave_vel",
			"wave_env",
			"wave_lfo",
			"wave_key",
			"wave_snap"
		],
		Picture.TABLE,
		"wave_table",
	],
	[
		"filter",
		"FILTER",
		[
			"cutoff",
			"resonance",
			"filter_type",
			"filter_slope",
			"filter_env",
			"filter_key",
			"accent",
			"accent_from"
		],
		Picture.CURVE,
		""
	],
	["drive", "DRIVE", ["drive", "drive_shape", "drive_place"], Picture.DRIVE, ""],
	[
		"amp",
		"AMP ENVELOPE",
		["amp_delay", "attack", "amp_hold", "decay", "sustain", "release", "vel_amp", "vel_tone"],
		Picture.ENVELOPE,
		"",
	],
	[
		"filter_env",
		"FILTER ENVELOPE",
		[
			"filter_delay",
			"filter_attack",
			"filter_hold",
			"filter_decay",
			"filter_sustain",
			"filter_release",
			"filter_vel"
		],
		Picture.ENVELOPE,
		"",
	],
	[
		"env2",
		"ENVELOPE 2",
		["env2_delay", "env2_attack", "env2_hold", "env2_decay", "env2_sustain", "env2_release"],
		Picture.ENVELOPE,
		"",
	],
	[
		"wave_env",
		"WAVE ENVELOPE",
		["wave_delay", "wave_attack", "wave_hold", "wave_decay", "wave_sustain", "wave_release"],
		Picture.ENVELOPE,
		"",
	],
	[
		"lfo",
		"LFO 1",
		[
			"lfo_shape",
			"lfo_rate",
			"lfo_sync",
			"lfo_trigger",
			"lfo_phase",
			"lfo_delay",
			"lfo_fade",
			"lfo_pitch",
			"lfo_filter",
			"lfo_amp",
			"lfo_pan"
		],
		Picture.LFO,
		"lfo_shape",
	],
	[
		"lfo2",
		"LFO 2",
		[
			"lfo2_shape",
			"lfo2_rate",
			"lfo2_sync",
			"lfo2_trigger",
			"lfo2_phase",
			"lfo2_delay",
			"lfo2_fade"
		],
		Picture.LFO,
		"lfo2_shape",
	],
	[
		"wave_lfo",
		"WAVE LFO",
		["wave_lfo_shape", "wave_lfo_rate", "wave_lfo_sync"],
		Picture.LFO,
		"wave_lfo_shape"
	],
	[
		"mod",
		"MODULATION",
		[
			"mod1_source",
			"mod1_target",
			"mod1_amount",
			"mod2_source",
			"mod2_target",
			"mod2_amount",
			"mod3_source",
			"mod3_target",
			"mod3_amount",
			"mod4_source",
			"mod4_target",
			"mod4_amount"
		],
		Picture.ROUTES,
		""
	],
	[
		"fx",
		"EFFECTS, OUT",
		["spread", "chorus", "chorus_rate", "echo", "reverb", "level"],
		Picture.METER,
		""
	],
]
## Sections that share one box on the SHAPE page, one shown at a time by the
## tabs along its top (the first shown to begin with), by the box's id.
const TABS: Dictionary[String, Array] = {
	"oscs": ["osc1", "osc2", "sub"],
	"envelopes": ["amp", "filter_env", "env2", "wave_env"],
	"lfos": ["lfo", "lfo2", "wave_lfo"],
}
## What each section's tab says.
const TAB_WORDS: Dictionary[String, String] = {
	"osc1": "OSC 1",
	"osc2": "OSC 2",
	"sub": "SUB",
	"amp": "AMP",
	"filter_env": "FILTER",
	"env2": "ENV 2",
	"wave_env": "WAVE",
	"lfo": "LFO 1",
	"lfo2": "LFO 2",
	"wave_lfo": "WAVE LFO",
}
## The panel's pages, by the sections each holds (eight knobs at most, or
## cut into pages as `PANEL_CUTS` says), and after them the mix. The filter
## first, the knobs a synthesizer's player reaches for most (its cutoff
## under the first knob).
const PANEL_PAGES: Array[Array] = [
	["filter"],
	["filter_env"],
	["amp"],
	["drive"],
	["osc1"],
	["osc2"],
	["sub"],
	["colour"],
	["wave"],
	["wave_env"],
	["wave_lfo"],
	["lfo"],
	["lfo2"],
	["env2"],
	["mod"],
	["fx"],
]
## A section of more than eight knobs, on the panel: how many a page, and
## each page's title.
const PANEL_CUTS: Dictionary[String, Array] = {
	"lfo": [7, ["LFO 1", "LFO 1 TO"]],
	"mod": [6, ["MODULATION 1 2", "MODULATION 3 4"]],
}
## A section whose picture has a row of buttons along its top, one for each
## value of a stepped knob, by the section's id: the knob, and how many
## values it has (the engine's choices; a test holds them to it).
const CHOOSERS: Dictionary[String, Array] = {
	"filter": ["filter_type", 5],
	"drive": ["drive_shape", 3],
	"lfo": ["lfo_trigger", 2],
	"lfo2": ["lfo2_trigger", 2],
	"sub": ["sub_shape", 2],
}
## The matrix (iteration 16, package B): its sources as the engine names
## them (`mod1_source`'s choices, "off" first), each one's word on its jack
## and its colour, the route's noodle and ring in it.
const SOURCE_WORDS: Array[String] = [
	"OFF", "LFO 1", "LFO 2", "ENV 2", "F ENV", "VEL", "KEY", "RANDOM"
]
const SOURCE_TINTS: Array[Color] = [
	Color(0.5, 0.52, 0.58),
	Color(1.0, 0.52, 0.76),
	Color(0.72, 0.58, 1.0),
	Color(0.55, 1.0, 0.82),
	Color(1.0, 0.82, 0.38),
	Color(0.45, 0.85, 1.0),
	Color(0.7, 1.0, 0.45),
	Color(0.95, 0.95, 0.95),
]
## Whether a source goes both ways (-1 to 1: the LFOs, the key, the random)
## or one (0 to 1: the envelopes, the velocity).
const SOURCE_BOTH_WAYS: Array[bool] = [false, true, true, false, false, false, true, true]
## Its targets (`mod1_target`'s choices), each one's word, and the spot of
## the SHAPE page a route to it is drawn to and made by dropping a jack on
## (a knob, or a picture where it has none).
const TARGET_WORDS: Array[String] = [
	"PITCH",
	"OSC 2 PITCH",
	"CUTOFF",
	"RESONANCE",
	"LEVEL",
	"PAN",
	"WAVE POS",
	"LFO 1 DEPTH",
	"OSC 1 PITCH",
	"SUB LEVEL",
	"UNI DETUNE",
]
const TARGET_SPOTS: Array[String] = [
	"pic:osc1",
	"param:osc2_semi",
	"param:cutoff",
	"param:resonance",
	"param:level",
	"param:spread",
	"param:wave_position",
	"pic:lfo",
	"param:osc1_semi",
	"param:sub_level",
	"param:wave_detune",
]
## Other spots a jack may be dropped on, and the target each stands for.
const MORE_DROPS: Dictionary[String, int] = {
	"param:osc2_detune": 1,
	"param:osc1_shape": 0,
	"param:osc1_level": 4,
	"param:lfo_pitch": 7,
	"param:lfo_filter": 7,
	"param:lfo_amp": 7,
	"param:lfo_pan": 7,
	"param:osc1_detune": 8,
	"param:osc2_unison_detune": 10,
	"pic:sub": 9,
}
## The vowel filter's value of `filter_type`, and the vowels its cutoff's
## knob goes through, evenly along its travel (`voice_filter.rs`).
const VOWEL_FILTER: int = 4
const VOWELS: Array[String] = ["A", "E", "I", "O", "U"]
const MIX_TITLE: String = "MIX"
## Each section's colour, on the SHAPE page and on the panel's knobs.
const TINTS: Dictionary[String, Color] = {
	"osc1": Color(0.4, 0.85, 1.0),
	"osc2": Color(0.5, 0.72, 1.0),
	"sub": Color(0.42, 0.62, 1.0),
	"colour": Color(0.78, 0.62, 1.0),
	"wave": Color(0.35, 1.0, 0.85),
	"filter": Color(1.0, 0.62, 0.3),
	"drive": Color(1.0, 0.4, 0.36),
	"filter_env": Color(1.0, 0.82, 0.38),
	"amp": Color(0.58, 1.0, 0.5),
	"env2": Color(0.55, 1.0, 0.82),
	"wave_env": Color(0.42, 0.95, 0.68),
	"lfo": Color(1.0, 0.52, 0.76),
	"lfo2": Color(0.72, 0.58, 1.0),
	"wave_lfo": Color(0.95, 0.58, 0.95),
	"mod": Color(0.86, 0.86, 0.95),
	"fx": Color(0.58, 0.78, 1.0),
}
## What each knob is called here: plain words, for whoever has used a synth
## (the engine's own labels are shorter: "F attack", "Vel>Amp").
const LABELS: Dictionary[String, String] = {
	"osc1_shape": "WAVE",
	"osc1_level": "LEVEL",
	"osc1_semi": "PITCH",
	"osc1_detune": "FINE",
	"osc2_shape": "WAVE",
	"osc2_level": "LEVEL",
	"osc2_semi": "PITCH",
	"osc2_detune": "FINE",
	"osc2_unison": "UNISON",
	"osc2_unison_detune": "DETUNE",
	"osc2_unison_width": "WIDTH",
	"osc2_table": "TABLE",
	"sub_level": "LEVEL",
	"sub_octave": "OCTAVE",
	"sub_shape": "WAVE",
	"fm": "FM",
	"fm_env": "FM FADES",
	"fm_decay": "FM DECAY",
	"glide": "GLIDE",
	"tine": "TINE",
	"tine_semi": "TINE PITCH",
	"tine_decay": "TINE DECAY",
	"noise": "NOISE",
	"wave_table": "TABLE",
	"wave_position": "POSITION",
	"wave_unison": "UNISON",
	"wave_detune": "DETUNE",
	"wave_width": "WIDTH",
	"wave_vel": "VELOCITY",
	"wave_env": "ENVELOPE",
	"wave_lfo": "LFO",
	"wave_key": "KEY TRACK",
	"wave_snap": "SNAP",
	"cutoff": "CUTOFF",
	"resonance": "RESONANCE",
	"filter_env": "ENVELOPE",
	"filter_key": "KEY TRACK",
	"filter_type": "TYPE",
	"filter_slope": "SLOPE",
	"accent": "ACCENT",
	"accent_from": "ACCENT AT",
	"drive": "DRIVE",
	"drive_shape": "SHAPE",
	"drive_place": "WHERE",
	"filter_delay": "DELAY",
	"filter_attack": "ATTACK",
	"filter_hold": "HOLD",
	"filter_decay": "DECAY",
	"filter_sustain": "SUSTAIN",
	"filter_release": "RELEASE",
	"filter_vel": "VEL TO ENV",
	"amp_delay": "DELAY",
	"attack": "ATTACK",
	"amp_hold": "HOLD",
	"decay": "DECAY",
	"sustain": "SUSTAIN",
	"release": "RELEASE",
	"vel_amp": "VEL TO LEVEL",
	"vel_tone": "VEL TO TONE",
	"env2_delay": "DELAY",
	"env2_attack": "ATTACK",
	"env2_hold": "HOLD",
	"env2_decay": "DECAY",
	"env2_sustain": "SUSTAIN",
	"env2_release": "RELEASE",
	"wave_delay": "DELAY",
	"wave_attack": "ATTACK",
	"wave_hold": "HOLD",
	"wave_decay": "DECAY",
	"wave_sustain": "SUSTAIN",
	"wave_release": "RELEASE",
	"lfo_shape": "WAVE",
	"lfo_rate": "RATE",
	"lfo_sync": "SYNC",
	"lfo_trigger": "TRIGGER",
	"lfo_phase": "PHASE",
	"lfo_delay": "DELAY",
	"lfo_fade": "FADE IN",
	"lfo_amp": "TO LEVEL",
	"lfo_pitch": "TO PITCH",
	"lfo_filter": "TO FILTER",
	"lfo_pan": "TO PAN",
	"lfo2_shape": "WAVE",
	"lfo2_rate": "RATE",
	"lfo2_sync": "SYNC",
	"lfo2_trigger": "TRIGGER",
	"lfo2_phase": "PHASE",
	"lfo2_delay": "DELAY",
	"lfo2_fade": "FADE IN",
	"mod1_source": "FROM",
	"mod1_target": "TO",
	"mod1_amount": "AMOUNT",
	"mod2_source": "FROM",
	"mod2_target": "TO",
	"mod2_amount": "AMOUNT",
	"mod3_source": "FROM",
	"mod3_target": "TO",
	"mod3_amount": "AMOUNT",
	"mod4_source": "FROM",
	"mod4_target": "TO",
	"mod4_amount": "AMOUNT",
	"wave_lfo_shape": "WAVE",
	"wave_lfo_rate": "RATE",
	"wave_lfo_sync": "SYNC",
	"spread": "SPREAD",
	"chorus": "CHORUS",
	"chorus_rate": "CHORUS RATE",
	"echo": "ECHO",
	"reverb": "REVERB",
	"level": "VOLUME",
}


## The section by its id, as [id, title, knobs, picture, stepped], or [].
static func section(id: String) -> Array:
	for each: Array in SECTIONS:
		if each[0] == id:
			return each
	return []


## The section a knob is in, by its id, or "".
static func section_of(param: String) -> String:
	for each: Array in SECTIONS:
		if param in each[2]:
			return each[0]
	return ""


## The box of the SHAPE page a section is drawn in: a tabbed box's id
## (`TABS`), or the section's own.
static func box_of(section_id: String) -> String:
	for box: String in TABS:
		if section_id in TABS[box]:
			return box
	return section_id


## The target of the matrix a jack dropped on this spot of the SHAPE page
## stands for (`param:cutoff`, `pic:osc1`), or -1 for none.
static func drop_target(spot: String) -> int:
	var found: int = TARGET_SPOTS.find(spot)
	return found if found >= 0 else MORE_DROPS.get(spot, -1)


## A route's knob by its slot (0 to 3) and what it is (`source`, `target`,
## `amount`): `mod1_source` ...
static func route_param(slot: int, what: String) -> String:
	return "mod%d_%s" % [slot + 1, what]


## A route's amount as what it does to its target, in the target's units
## (the engine's spans, `describe()["mod_spans"]`): "+3.0 OCT", "-12 ST",
## "+40%".
static func amount_words(music: SongPlayer, target: int, amount: float) -> String:
	var described: Dictionary = music.describe()
	var spans: PackedFloat32Array = described.get("mod_spans", PackedFloat32Array())
	var units: PackedStringArray = described.get("mod_units", PackedStringArray())
	if target < 0 or target >= spans.size():
		return "%+d%%" % roundi(amount * 100.0)
	var reach: float = amount * spans[target]
	match units[target]:
		"st":
			return "%+.1f ST" % reach
		"oct":
			return "%+.1f OCT" % reach
		"ct":
			return "%+d CT" % roundi(reach)
	return "%+d%%" % roundi(reach * 100.0)


## A section's colour by its id (a dial's `group` on the panel), or for
## any other group of knobs the colour the panel always gave it.
static func tint_of(group: String) -> Color:
	return TINTS.get(group, Gear.group_tint(group))


## What a knob is called on the SHAPE page and the panel.
static func label_of(param: String, fallback: String = "") -> String:
	return LABELS.get(param, fallback if not fallback.is_empty() else param.to_upper())


## The vowel the vowel filter says at a travel of the cutoff's knob (0 to
## 1): a letter at a vowel, two around halfway between two ("A E").
static func vowel_of(travel: float) -> String:
	var along: float = clampf(travel, 0.0, 1.0) * (VOWELS.size() - 1)
	var near: int = roundi(along)
	if absf(along - near) < 0.2:
		return VOWELS[near]
	var low: int = floori(along)
	return "%s %s" % [VOWELS[low], VOWELS[mini(low + 1, VOWELS.size() - 1)]]


## What a knob is called and what it says, as the SHAPE page shows it: on
## the vowel filter (`vowel`) the cutoff is the VOWEL and says which, and
## the slope says it has none.
static func words_of(dial: ParamDial, vowel: bool) -> Array[String]:
	if vowel and dial.name == "cutoff":
		return ["VOWEL", vowel_of(dial.position())]
	if vowel and dial.name == "filter_slope":
		return [dial.label, "NONE"]
	return [dial.label, dial.text()]


## What a value of a chooser's knob is called on its button: the first word
## of the engine's name for it ("low pass" is LOW).
static func choice_word(info: Dictionary, value: int) -> String:
	return Param.choice(info, value).get_slice(" ", 0).to_upper()


## Whether a track's knobs are a synth's: every knob of the sections there.
static func fits(params: Array) -> bool:
	var names: Dictionary[String, bool] = {}
	for info: Dictionary in params:
		names[info["name"]] = true
	for each: Array in SECTIONS:
		for param: String in each[2]:
			if not names.has(param):
				return false
	return true


## The panel's pages for a synth track (`params`, the engine's description
## of its knobs): a page for each of `PANEL_PAGES`, named after its
## sections (or several, as `PANEL_CUTS` cuts a long one), and the mix with
## whatever is left.
static func panel_pages(params: Array, track: int, plays: SongPlayer) -> Array[DialBank.Page]:
	var by_name: Dictionary[String, Dictionary] = {}
	for info: Dictionary in params:
		by_name[info["name"]] = info
	var placed: Dictionary[String, bool] = {}
	var pages: Array[DialBank.Page] = []
	for held: Array in PANEL_PAGES:
		var dials: Array[Dial] = []
		var titles: PackedStringArray = PackedStringArray()
		for id: String in held:
			var each: Array = section(id)
			titles.append(each[1])
			for param: String in each[2]:
				dials.append(_dial(by_name[param], track, plays))
				placed[param] = true
		var cut: Array = PANEL_CUTS.get(held[0], [DialBank.SLOTS, ["/".join(titles)]])
		for at: int in range(0, dials.size(), int(cut[0])):
			var page: DialBank.Page = DialBank.Page.new()
			page.title = cut[1][mini(at / int(cut[0]), cut[1].size() - 1)]
			page.dials.assign(dials.slice(at, at + int(cut[0])))
			pages.append(page)
	var mix: DialBank.Page = DialBank.Page.new()
	mix.title = MIX_TITLE
	for info: Dictionary in params:
		if not placed.has(info["name"]):
			if mix.dials.size() == DialBank.SLOTS:
				pages.append(mix)
				mix = DialBank.Page.new()
				mix.title = MIX_TITLE
			mix.dials.append(_dial(info, track, plays))
	if not mix.dials.is_empty():
		pages.append(mix)
	return pages


## A knob's dial, called as the SHAPE page calls it, in its section's tint.
static func dial_for(info: Dictionary, track: int, plays: SongPlayer) -> ParamDial:
	return _dial(info, track, plays)


static func _dial(info: Dictionary, track: int, plays: SongPlayer) -> ParamDial:
	var dial: ParamDial = ParamDial.new(info, track, plays)
	dial.label = label_of(dial.name, dial.label)
	var home: String = section_of(dial.name)
	dial.group = home if not home.is_empty() else dial.group
	return dial
