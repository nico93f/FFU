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

## What a picture of a section shows (`SynthPictures`).
enum Picture { NONE, WAVE, MIX, TABLE, CURVE, ENVELOPE, LFO, METER, DRIVE }

## The sections: id, title, its knobs (in order: along the rows of its
## grid), its picture, and the knob its picture steps when clicked (or "").
const SECTIONS: Array[Array] = [
	["osc1", "OSC 1", ["osc1_shape", "osc1_level"], Picture.WAVE, "osc1_shape"],
	[
		"osc2",
		"OSC 2",
		["osc2_shape", "osc2_level", "osc2_semi", "osc2_detune"],
		Picture.WAVE,
		"osc2_shape"
	],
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
			"wave_unison",
			"wave_detune",
			"wave_width",
			"wave_vel",
			"wave_env",
			"wave_lfo"
		],
		Picture.TABLE,
		"wave_table",
	],
	[
		"filter",
		"FILTER",
		["cutoff", "resonance", "filter_type", "filter_env", "filter_key", "filter_slope"],
		Picture.CURVE,
		""
	],
	["drive", "DRIVE", ["drive", "drive_shape", "drive_place"], Picture.DRIVE, ""],
	[
		"filter_env",
		"FILTER ENVELOPE",
		["filter_attack", "filter_decay", "filter_sustain", "filter_release"],
		Picture.ENVELOPE,
		"",
	],
	[
		"amp",
		"AMP ENVELOPE",
		["attack", "decay", "sustain", "release", "vel_amp", "vel_tone"],
		Picture.ENVELOPE,
		"",
	],
	[
		"wave_env",
		"WAVE ENVELOPE",
		["wave_attack", "wave_decay", "wave_sustain", "wave_release"],
		Picture.ENVELOPE,
		"",
	],
	[
		"lfo",
		"LFO",
		["lfo_shape", "lfo_rate", "lfo_sync", "lfo_amp", "lfo_pitch", "lfo_filter", "lfo_pan"],
		Picture.LFO,
		"lfo_shape",
	],
	[
		"wave_lfo",
		"WAVE LFO",
		["wave_lfo_shape", "wave_lfo_rate", "wave_lfo_sync"],
		Picture.LFO,
		"wave_lfo_shape"
	],
	[
		"fx",
		"EFFECTS, OUT",
		["spread", "chorus", "chorus_rate", "echo", "reverb", "level"],
		Picture.METER,
		""
	],
]
## The panel's pages, by the sections each holds (eight knobs at most), and
## after them the mix. The filter first, the knobs a synthesizer's player
## reaches for most (its cutoff under the first knob).
const PANEL_PAGES: Array[Array] = [
	["filter"],
	["filter_env", "drive"],
	["amp"],
	["osc1", "osc2"],
	["colour"],
	["wave"],
	["wave_env", "wave_lfo"],
	["lfo"],
	["fx"],
]
## A section whose picture has a row of buttons along its top, one for each
## value of a stepped knob, by the section's id: the knob, and how many
## values it has (the engine's choices; a test holds them to it).
const CHOOSERS: Dictionary[String, Array] = {
	"filter": ["filter_type", 5],
	"drive": ["drive_shape", 3],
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
	"colour": Color(0.78, 0.62, 1.0),
	"wave": Color(0.35, 1.0, 0.85),
	"filter": Color(1.0, 0.62, 0.3),
	"drive": Color(1.0, 0.4, 0.36),
	"filter_env": Color(1.0, 0.82, 0.38),
	"amp": Color(0.58, 1.0, 0.5),
	"wave_env": Color(0.42, 0.95, 0.68),
	"lfo": Color(1.0, 0.52, 0.76),
	"wave_lfo": Color(0.95, 0.58, 0.95),
	"fx": Color(0.58, 0.78, 1.0),
}
## What each knob is called here: plain words, for whoever has used a synth
## (the engine's own labels are shorter: "F attack", "Vel>Amp").
const LABELS: Dictionary[String, String] = {
	"osc1_shape": "WAVE",
	"osc1_level": "LEVEL",
	"osc2_shape": "WAVE",
	"osc2_level": "LEVEL",
	"osc2_semi": "PITCH",
	"osc2_detune": "DETUNE",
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
	"cutoff": "CUTOFF",
	"resonance": "RESONANCE",
	"filter_env": "ENVELOPE",
	"filter_key": "KEY TRACK",
	"filter_type": "TYPE",
	"filter_slope": "SLOPE",
	"drive": "DRIVE",
	"drive_shape": "SHAPE",
	"drive_place": "WHERE",
	"filter_attack": "ATTACK",
	"filter_decay": "DECAY",
	"filter_sustain": "SUSTAIN",
	"filter_release": "RELEASE",
	"attack": "ATTACK",
	"decay": "DECAY",
	"sustain": "SUSTAIN",
	"release": "RELEASE",
	"vel_amp": "VEL TO LEVEL",
	"vel_tone": "VEL TO TONE",
	"wave_attack": "ATTACK",
	"wave_decay": "DECAY",
	"wave_sustain": "SUSTAIN",
	"wave_release": "RELEASE",
	"lfo_shape": "WAVE",
	"lfo_rate": "RATE",
	"lfo_sync": "SYNC",
	"lfo_amp": "TO LEVEL",
	"lfo_pitch": "TO PITCH",
	"lfo_filter": "TO FILTER",
	"lfo_pan": "TO PAN",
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
## sections, and the mix with whatever is left.
static func panel_pages(params: Array, track: int, plays: SongPlayer) -> Array[DialBank.Page]:
	var by_name: Dictionary[String, Dictionary] = {}
	for info: Dictionary in params:
		by_name[info["name"]] = info
	var placed: Dictionary[String, bool] = {}
	var pages: Array[DialBank.Page] = []
	for held: Array in PANEL_PAGES:
		var page: DialBank.Page = DialBank.Page.new()
		var titles: PackedStringArray = PackedStringArray()
		for id: String in held:
			var each: Array = section(id)
			titles.append(each[1])
			for param: String in each[2]:
				page.dials.append(_dial(by_name[param], track, plays))
				placed[param] = true
		page.title = "/".join(titles)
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
