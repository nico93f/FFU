//! Reading song, patch and kit files, and loading them into [`Controls`].
//!
//! The engine itself never touches files or text: this module is for the
//! offline renderer and the tests. The game has its own reader for the same
//! formats. See `docs/specs/02-notes-and-lofi.md` for the song and patch
//! formats and `docs/specs/03-gear-in-the-world.md` for what iteration 3
//! added to them, and for kits.
//!
//! Reading is strict: an unknown parameter, a value outside its range or a
//! note that does not fit is an error, with the place it was found, so a typo
//! in a shipped file is caught instead of quietly ignored.
//!
//! A song file of format 2 is a song of sections (see
//! `docs/specs/11-song-structure.md`): the tracks at its top have the sound
//! only, and each section its own patterns, length in bars, mutes and
//! changes over time; an arrangement says the order they play in. Format 1
//! is a song of one loop, which may also list the renderer's own
//! "sections" (parts changed on bar lines, as a cartridge does).

use crate::arrangement::{
    BEAT_WORDS, CHANGES, Change, ENTRIES, SECTION_BARS, SECTIONS, SILENCE, Target,
};
use crate::controls::{
    Controls, MAX_NUDGE, MAX_REPEAT, MAX_STEPS, NOTES_PER_STEP, Note, SONG_LENGTH, STEPS_PER_BAR,
    STEPS_PER_BEAT,
};
use crate::handover::HandoverId;
use crate::params::{
    DRUM_TRACKS, GlobalParam, Kind, ParamSpec, SET, TRACK_TABLE, TRACKS, mix, track_index,
};

/// The `format` number of a song of one loop.
pub const FORMAT: u32 = 1;
/// The `format` number of a song of sections.
pub const FORMAT_SECTIONS: u32 = 2;

/// A value read from a JSON text.
#[derive(Clone, Debug, PartialEq)]
pub enum Json {
    Null,
    Bool(bool),
    Number(f64),
    String(String),
    Array(Vec<Json>),
    /// Members in the order they were written.
    Object(Vec<(String, Json)>),
}

impl Json {
    pub fn parse(text: &str) -> Result<Json, String> {
        let mut parser = Parser {
            bytes: text.as_bytes(),
            at: 0,
        };
        let value = parser.value()?;
        parser.skip_space();
        if parser.at < parser.bytes.len() {
            return Err(parser.error("unexpected text after the end"));
        }
        Ok(value)
    }

    fn get(&self, key: &str) -> Option<&Json> {
        match self {
            Json::Object(members) => members
                .iter()
                .find(|(name, _)| name == key)
                .map(|(_, value)| value),
            _ => None,
        }
    }

    fn number(&self) -> Option<f64> {
        match self {
            Json::Number(value) => Some(*value),
            _ => None,
        }
    }

    fn text(&self) -> Option<&str> {
        match self {
            Json::String(value) => Some(value),
            _ => None,
        }
    }
}

struct Parser<'a> {
    bytes: &'a [u8],
    at: usize,
}

impl Parser<'_> {
    fn error(&self, message: &str) -> String {
        let before = &self.bytes[..self.at.min(self.bytes.len())];
        let line = before.iter().filter(|byte| **byte == b'\n').count() + 1;
        let column = before
            .iter()
            .rev()
            .take_while(|byte| **byte != b'\n')
            .count()
            + 1;
        format!("line {line}, column {column}: {message}")
    }

    fn skip_space(&mut self) {
        while matches!(self.bytes.get(self.at), Some(b' ' | b'\t' | b'\n' | b'\r')) {
            self.at += 1;
        }
    }

    fn expect(&mut self, byte: u8) -> Result<(), String> {
        self.skip_space();
        if self.bytes.get(self.at) == Some(&byte) {
            self.at += 1;
            Ok(())
        } else {
            Err(self.error(&format!("expected '{}'", byte as char)))
        }
    }

    fn word(&mut self, word: &str, value: Json) -> Result<Json, String> {
        if self.bytes[self.at..].starts_with(word.as_bytes()) {
            self.at += word.len();
            Ok(value)
        } else {
            Err(self.error("unexpected text"))
        }
    }

    fn value(&mut self) -> Result<Json, String> {
        self.skip_space();
        match self.bytes.get(self.at) {
            None => Err(self.error("unexpected end")),
            Some(b'{') => self.object(),
            Some(b'[') => self.array(),
            Some(b'"') => self.string().map(Json::String),
            Some(b't') => self.word("true", Json::Bool(true)),
            Some(b'f') => self.word("false", Json::Bool(false)),
            Some(b'n') => self.word("null", Json::Null),
            Some(_) => self.number(),
        }
    }

    fn object(&mut self) -> Result<Json, String> {
        self.expect(b'{')?;
        let mut members = Vec::new();
        self.skip_space();
        if self.bytes.get(self.at) == Some(&b'}') {
            self.at += 1;
            return Ok(Json::Object(members));
        }
        loop {
            self.skip_space();
            let key = self.string()?;
            self.expect(b':')?;
            members.push((key, self.value()?));
            self.skip_space();
            match self.bytes.get(self.at) {
                Some(b',') => self.at += 1,
                Some(b'}') => {
                    self.at += 1;
                    return Ok(Json::Object(members));
                }
                _ => return Err(self.error("expected ',' or '}'")),
            }
        }
    }

    fn array(&mut self) -> Result<Json, String> {
        self.expect(b'[')?;
        let mut items = Vec::new();
        self.skip_space();
        if self.bytes.get(self.at) == Some(&b']') {
            self.at += 1;
            return Ok(Json::Array(items));
        }
        loop {
            items.push(self.value()?);
            self.skip_space();
            match self.bytes.get(self.at) {
                Some(b',') => self.at += 1,
                Some(b']') => {
                    self.at += 1;
                    return Ok(Json::Array(items));
                }
                _ => return Err(self.error("expected ',' or ']'")),
            }
        }
    }

    fn string(&mut self) -> Result<String, String> {
        if self.bytes.get(self.at) != Some(&b'"') {
            return Err(self.error("expected a string"));
        }
        self.at += 1;
        let mut out = Vec::new();
        loop {
            let Some(&byte) = self.bytes.get(self.at) else {
                return Err(self.error("the string never ends"));
            };
            self.at += 1;
            match byte {
                b'"' => break,
                b'\\' => {
                    let Some(&escape) = self.bytes.get(self.at) else {
                        return Err(self.error("the string never ends"));
                    };
                    self.at += 1;
                    match escape {
                        b'"' | b'\\' | b'/' => out.push(escape),
                        b'n' => out.push(b'\n'),
                        b't' => out.push(b'\t'),
                        b'r' => out.push(b'\r'),
                        b'b' => out.push(8),
                        b'f' => out.push(12),
                        b'u' => {
                            let code = self.hex4()?;
                            let letter = char::from_u32(code)
                                .ok_or_else(|| self.error("unsupported \\u escape"))?;
                            out.extend_from_slice(letter.encode_utf8(&mut [0; 4]).as_bytes());
                        }
                        _ => return Err(self.error("unknown escape")),
                    }
                }
                _ => out.push(byte),
            }
        }
        String::from_utf8(out).map_err(|_| self.error("the string is not valid UTF-8"))
    }

    fn hex4(&mut self) -> Result<u32, String> {
        let digits = self
            .bytes
            .get(self.at..self.at + 4)
            .and_then(|digits| std::str::from_utf8(digits).ok())
            .and_then(|digits| u32::from_str_radix(digits, 16).ok())
            .ok_or_else(|| self.error("expected four hex digits"))?;
        self.at += 4;
        Ok(digits)
    }

    fn number(&mut self) -> Result<Json, String> {
        let start = self.at;
        while matches!(
            self.bytes.get(self.at),
            Some(b'0'..=b'9' | b'-' | b'+' | b'.' | b'e' | b'E')
        ) {
            self.at += 1;
        }
        std::str::from_utf8(&self.bytes[start..self.at])
            .ok()
            .and_then(|text| text.parse::<f64>().ok())
            .filter(|value| value.is_finite())
            .map(Json::Number)
            .ok_or_else(|| {
                self.at = start;
                self.error("expected a value")
            })
    }
}

/// One note of a song file: `[step, pitch, velocity, length]`, and then, each
/// only if the ones before it are there: the chance in percent, the nudge in
/// hundredths of a step (negative is early), and how many times the note is
/// hit inside its step.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SongNote {
    pub step: usize,
    pub note: Note,
}

#[derive(Clone, Debug, PartialEq)]
pub struct SongTrack {
    /// Index of the track in the engine.
    pub track: usize,
    /// The name of the patch the sound came from. Only a label.
    pub patch: String,
    /// Parameter indices for the track's kind, and their values.
    pub params: Vec<(usize, f32)>,
    pub notes: Vec<SongNote>,
    /// The track's own pattern length in steps, if it has one: a track
    /// entry's optional `"length"`. Without one, it is as long as the song.
    pub length: Option<usize>,
}

impl SongTrack {
    fn empty(track: usize) -> Self {
        Self {
            track,
            patch: String::new(),
            params: Vec::new(),
            notes: Vec::new(),
            length: None,
        }
    }
}

/// A song file, checked against the engine's tracks and parameters.
#[derive(Clone, Debug, PartialEq)]
pub struct Song {
    pub name: String,
    pub tempo: f32,
    pub swing: f32,
    /// Pattern length in steps: of every track that has no length of its
    /// own.
    pub length: usize,
    pub params: Vec<(GlobalParam, f32)>,
    pub tracks: Vec<SongTrack>,
    /// What the song plays one after the other, if it says (`"sections"` in
    /// a song of format 1). The game reads the tracks above and leaves these
    /// to the renderer.
    pub sections: Vec<Section>,
    /// A song of sections (format 2): its sections and their order. Its
    /// `tracks` then have the sound only.
    pub structure: Option<Structure>,
}

/// The sections of a song of format 2, and the order they play in.
#[derive(Clone, Debug, PartialEq)]
pub struct Structure {
    pub sections: Vec<SongSection>,
    /// Indices into `sections`.
    pub arrangement: Vec<usize>,
}

/// One section of a song of sections.
///
/// ```json
/// {"name": "BUILD", "bars": 8, "length": 64, "progression": [0, 5, 3, 4],
///  "tracks": [{"id": "kick", "length": 16, "notes": [[0, 60, 120, 1]]}],
///  "mutes": {"kick": [0, 1, 2, 3]},
///  "changes": [
///    {"param": "cutoff", "from": 300, "to": 18000, "bar": 0, "bars": 8},
///    {"param": "throw", "value": 1, "bar": 7.75},
///    {"track": "keys", "param": "level", "value": 0.2, "bar": 4}]}
/// ```
///
/// Bars count from 0 at the top of the section and may be fractions (7.75
/// is the last beat of the eighth bar). `bars` is how long it plays (0 or
/// left out: as long as its loop); `length` is what its tracks are long
/// unless they say. The progression and a track's `part` are the game's
/// (its notes are written out already): read past here.
///
/// Since iteration 14's package C a section may also have:
///
/// ```json
/// {"only": {"cymbal": "first", "snare": "last 8"},
///  "beats": {"kick": [31]},
///  "silent": [63]}
/// ```
///
/// `only`: a track that plays only on the section's first bar, or its last,
/// or the first (last) of every so many bars, counted from the section's
/// top (from its end); the other bars are muted. `beats`: the beats a track
/// is muted on, from 0 at the section's top (31 is the last beat of the
/// eighth bar). `silent`: the beats the whole song is silent on.
#[derive(Clone, Debug, PartialEq)]
pub struct SongSection {
    pub name: String,
    pub bars: usize,
    pub length: usize,
    pub tracks: Vec<SongTrack>,
    /// (track, a bit for each bar it is muted on): its `mutes` and what its
    /// `only` says, together.
    pub mutes: Vec<(usize, u64)>,
    /// (track or [`SILENCE`], a bit for each beat it is muted on).
    pub beats: Vec<(usize, [u64; BEAT_WORDS])>,
    pub changes: Vec<Change>,
}

/// The bars of a section `bars` long that a track playing only on its
/// `first` (or last) bar, of every `every` bars (0: of the section), is
/// muted on. The game's `Section.only_mutes` is the same.
pub fn only_mutes(bars: usize, first: bool, every: usize) -> u64 {
    let mut mask = 0_u64;
    for bar in 0..bars.min(SECTION_BARS) {
        let from = if first { bar } else { bars - 1 - bar };
        let plays = if every == 0 {
            from == 0
        } else {
            from % every == 0
        };
        if !plays {
            mask |= 1 << bar;
        }
    }
    mask
}

impl SongSection {
    /// How long its loop is, in steps: its longest pattern.
    pub fn looped(&self) -> usize {
        self.tracks
            .iter()
            .filter_map(|track| track.length)
            .fold(self.length, usize::max)
    }

    /// How long it plays, in steps.
    pub fn steps(&self) -> usize {
        if self.bars > 0 {
            self.bars * STEPS_PER_BAR
        } else {
            self.looped()
        }
    }
}

impl Structure {
    /// Where each entry of the arrangement starts, in bars from the song's
    /// top, and the song's length (the last).
    pub fn starts(&self) -> Vec<f64> {
        let mut starts = vec![0.0];
        for &section in &self.arrangement {
            let steps = self.sections[section].steps() as f64;
            starts.push(starts.last().copied().unwrap_or(0.0) + steps / STEPS_PER_BAR as f64);
        }
        starts
    }
}

/// A stretch of a song that plays for some bars, and what changes on the
/// bar line it starts on: some tracks replaced whole (notes, length and
/// every parameter, as a cartridge does), the tempo, the swing, other song
/// parameters. The rest plays on as it was.
///
/// ```json
/// {"bars": 4, "restart": true, "tempo": 124, "swing": 0.1,
///  "params": {"cutoff": 4000},
///  "tracks": [{"id": "kick", "length": 16, "params": {...}, "notes": [...]}],
///  "from": "house.json", "take": ["drums", "bass", "tempo", "swing"]}
/// ```
///
/// Everything but `bars` may be left out. A track entry is read like one in
/// the song's own `tracks`, parameters it does not list being the engine's
/// defaults. `from` names another song file, beside this one, to take whole
/// tracks from as `take` lists them: track ids, `"drums"` for the eight drum
/// tracks, `"synths"` for the three others, and `"tempo"` and `"swing"`.
/// `restart` (true unless it says false) starts the song again from its top
/// on the section's bar line, so that every track starts its own loop there.
#[derive(Clone, Debug, PartialEq)]
pub struct Section {
    pub bars: usize,
    pub restart: bool,
    pub tempo: Option<f32>,
    pub swing: Option<f32>,
    pub params: Vec<(GlobalParam, f32)>,
    pub tracks: Vec<SongTrack>,
    /// The song file named by `from`, as written, and what to take from it.
    /// [`Section::take_from`] does that.
    pub from: Option<String>,
    pub take: Vec<Take>,
}

/// One thing a section takes from another song file.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Take {
    Track(usize),
    Tempo,
    Swing,
}

/// A parameter value from a file: it must be a number inside the range.
fn param_value(spec: &ParamSpec, value: &Json, what: &str) -> Result<f32, String> {
    let name = spec.name;
    let number = value
        .number()
        .ok_or_else(|| format!("{what}: {name} is not a number"))? as f32;
    if spec.clamp(number) != number {
        return Err(format!(
            "{what}: {name} is {number}, outside {} to {}{}",
            spec.min,
            spec.max,
            if spec.choices.is_empty() && spec.curve != crate::params::Curve::Stepped {
                ""
            } else {
                " in whole steps"
            }
        ));
    }
    Ok(number)
}

fn members<'a>(value: Option<&'a Json>, what: &str) -> Result<&'a [(String, Json)], String> {
    match value {
        None => Ok(&[]),
        Some(Json::Object(members)) => Ok(members),
        Some(_) => Err(format!("{what} must be an object")),
    }
}

fn track_params(kind: Kind, value: Option<&Json>, what: &str) -> Result<Vec<(usize, f32)>, String> {
    let mut params = Vec::new();
    for (name, value) in members(value, &format!("{what}: params"))? {
        let index = kind.param_index(name).ok_or_else(|| {
            format!(
                "{what}: a {} track has no parameter \"{name}\"",
                kind.name()
            )
        })?;
        params.push((index, param_value(&kind.specs()[index], value, what)?));
    }
    Ok(params)
}

fn global_params(value: Option<&Json>, what: &str) -> Result<Vec<(GlobalParam, f32)>, String> {
    let mut params = Vec::new();
    for (name, value) in members(value, what)? {
        let param = GlobalParam::from_name(name)
            .ok_or_else(|| format!("{what}: there is no global parameter \"{name}\""))?;
        params.push((param, param_value(param.spec(), value, what)?));
    }
    Ok(params)
}

fn whole(
    value: &Json,
    range: std::ops::RangeInclusive<usize>,
    what: &str,
) -> Result<usize, String> {
    value
        .number()
        .filter(|number| number.fract() == 0.0 && *number >= 0.0)
        .map(|number| number as usize)
        .filter(|number| range.contains(number))
        .ok_or_else(|| {
            format!(
                "{what} must be a whole number from {} to {}",
                range.start(),
                range.end()
            )
        })
}

impl Song {
    pub fn parse(text: &str) -> Result<Song, String> {
        let json = Json::parse(text)?;
        if !matches!(json, Json::Object(_)) {
            return Err("a song file is a JSON object".into());
        }
        let format = json.get("format").and_then(Json::number);
        let structured = format == Some(f64::from(FORMAT_SECTIONS));
        if format != Some(f64::from(FORMAT)) && !structured {
            return Err(format!(
                "\"format\" must be {FORMAT} (a song of one loop) or {FORMAT_SECTIONS} (a song of sections)"
            ));
        }
        let name = json
            .get("name")
            .and_then(Json::text)
            .unwrap_or("")
            .to_string();

        let top = |param: GlobalParam| -> Result<f32, String> {
            match json.get(param.spec().name) {
                None => Ok(param.spec().default),
                Some(value) => param_value(param.spec(), value, "song"),
            }
        };
        let tempo = top(GlobalParam::Tempo)?;
        let swing = top(GlobalParam::Swing)?;
        let length = top(GlobalParam::Length)? as usize;

        let params = global_params(json.get("params"), "params")?;
        let tracks = Self::tracks(json.get("tracks"), length, "")?;
        if structured {
            if let Some(track) = tracks.iter().find(|track| !track.notes.is_empty()) {
                return Err(format!(
                    "{}: a song of sections has its notes in its sections",
                    TRACK_TABLE[track.track].id
                ));
            }
            let structure = Structure::parse(&json)?;
            return Ok(Song {
                name,
                tempo,
                swing,
                length: structure.sections[0].length,
                params,
                tracks,
                sections: Vec::new(),
                structure: Some(structure),
            });
        }
        let sections = match json.get("sections") {
            None => Vec::new(),
            Some(Json::Array(items)) => items
                .iter()
                .enumerate()
                .map(|(index, item)| Section::parse(item, length, index + 1))
                .collect::<Result<_, _>>()?,
            Some(_) => return Err("\"sections\" must be an array".into()),
        };
        Ok(Song {
            name,
            tempo,
            swing,
            length,
            params,
            tracks,
            sections,
            structure: None,
        })
    }

    /// The entries of a `"tracks"` array: of the song, or of a section
    /// (`within` says which, for messages).
    fn tracks(value: Option<&Json>, length: usize, within: &str) -> Result<Vec<SongTrack>, String> {
        let mut tracks: Vec<SongTrack> = Vec::new();
        let listed = match value {
            None => &[][..],
            Some(Json::Array(items)) => items,
            Some(_) => return Err(format!("{within}\"tracks\" must be an array")),
        };
        for item in listed {
            let id = item
                .get("id")
                .and_then(Json::text)
                .ok_or_else(|| format!("{within}every track needs an \"id\""))?;
            let track =
                track_index(id).ok_or_else(|| format!("{within}there is no track \"{id}\""))?;
            if tracks.iter().any(|other| other.track == track) {
                return Err(format!("{within}track \"{id}\" is listed twice"));
            }
            let what = format!("{within}{id}");
            let kind = TRACK_TABLE[track].kind;
            let patch = item
                .get("patch")
                .and_then(Json::text)
                .unwrap_or("")
                .to_string();
            let params = track_params(kind, item.get("params"), &what)?;
            let own = match item.get("length") {
                None => None,
                Some(value) => Some(whole(value, 1..=MAX_STEPS, &format!("{what}: length"))?),
            };
            let notes = Self::notes(item.get("notes"), &what, kind, own.unwrap_or(length))?;
            tracks.push(SongTrack {
                track,
                patch,
                params,
                notes,
                length: own,
            });
        }
        Ok(tracks)
    }

    fn notes(
        value: Option<&Json>,
        id: &str,
        kind: Kind,
        length: usize,
    ) -> Result<Vec<SongNote>, String> {
        let items = match value {
            None => &[][..],
            Some(Json::Array(items)) => items,
            Some(_) => return Err(format!("{id}: \"notes\" must be an array")),
        };
        let mut notes: Vec<SongNote> = Vec::new();
        let mut per_step = [0_usize; MAX_STEPS];
        for (index, item) in items.iter().enumerate() {
            let what = format!("{id}: note {}", index + 1);
            let fields = match item {
                Json::Array(fields) if (4..=7).contains(&fields.len()) => fields,
                _ => {
                    return Err(format!(
                        "{what} must be [step, pitch, velocity, length] with up to three \
                         more numbers: chance, nudge, repeat"
                    ));
                }
            };
            let step = whole(&fields[0], 0..=length - 1, &format!("{what}: step"))?;
            let pitch = whole(&fields[1], 0..=127, &format!("{what}: pitch"))?;
            let velocity = whole(&fields[2], 1..=127, &format!("{what}: velocity"))?;
            let held = whole(&fields[3], 1..=MAX_STEPS, &format!("{what}: length"))?;
            let chance = match fields.get(4) {
                Some(chance) => whole(chance, 1..=100, &format!("{what}: chance"))?,
                None => 100,
            };
            let most = f64::from(MAX_NUDGE);
            let nudge = match fields.get(5) {
                Some(nudge) => nudge
                    .number()
                    .filter(|number| number.fract() == 0.0 && number.abs() <= most)
                    .ok_or_else(|| {
                        format!("{what}: nudge must be a whole number from -{most} to {most}")
                    })?,
                None => 0.0,
            };
            let repeat = match fields.get(6) {
                Some(repeat) => whole(repeat, 1..=MAX_REPEAT as usize, &format!("{what}: repeat"))?,
                None => 1,
            };
            per_step[step] += 1;
            let room = if kind.is_synth() { NOTES_PER_STEP } else { 1 };
            if per_step[step] > room {
                return Err(format!(
                    "{id}: step {step} has more than {room} note{}",
                    if room == 1 { "" } else { "s" }
                ));
            }
            notes.push(SongNote {
                step,
                note: Note::new(pitch as u8, velocity as u8, held as u8)
                    .with_chance(chance as u8)
                    .with_nudge(nudge as i8)
                    .with_repeat(repeat as u8),
            });
        }
        Ok(notes)
    }

    /// How many bars the song is, rounded up: its longest track, or for a
    /// song of sections all of them.
    pub fn bars(&self) -> usize {
        if let Some(structure) = &self.structure {
            return structure.starts().last().copied().unwrap_or(0.0).ceil() as usize;
        }
        let longest = self
            .tracks
            .iter()
            .filter_map(|track| track.length)
            .fold(self.length, usize::max);
        longest.div_ceil(crate::controls::STEPS_PER_BAR)
    }

    /// Loads the song into `controls`: tempo, swing, length, every parameter
    /// the file sets, and every track's notes and length. Tracks and
    /// parameters the file does not mention are left as they are, so use
    /// fresh `Controls` to get the engine's defaults for them. Sections are
    /// not handed over: see [`Section::hand_over`].
    pub fn apply(&self, controls: &Controls) {
        controls.set_global(GlobalParam::Tempo, self.tempo);
        controls.set_global(GlobalParam::Swing, self.swing);
        controls.set_global(GlobalParam::Length, self.length as f32);
        for (param, value) in &self.params {
            controls.set_global(*param, *value);
        }
        for track in 0..TRACKS {
            controls.clear_track(track);
        }
        if let Some(structure) = &self.structure {
            for track in &self.tracks {
                for (param, value) in &track.params {
                    controls.set_track_param(track.track, *param, *value);
                }
            }
            structure.apply(controls);
            return;
        }
        for track in &self.tracks {
            for (param, value) in &track.params {
                controls.set_track_param(track.track, *param, *value);
            }
            controls.set_track_length(track.track, track.length.unwrap_or(SONG_LENGTH));
            for step in 0..MAX_STEPS {
                controls.set_step_notes(track.track, step, &track.notes_at(step));
            }
        }
    }

    /// How many notes a track has, in every section.
    pub fn note_count(&self, track: usize) -> usize {
        let count = |tracks: &[SongTrack]| {
            tracks
                .iter()
                .filter(|entry| entry.track == track)
                .map(|entry| entry.notes.len())
                .sum::<usize>()
        };
        match &self.structure {
            Some(structure) => structure
                .sections
                .iter()
                .map(|section| count(&section.tracks))
                .sum(),
            None => count(&self.tracks),
        }
    }
}

impl Structure {
    fn parse(json: &Json) -> Result<Structure, String> {
        let items = match json.get("sections") {
            Some(Json::Array(items)) if !items.is_empty() => items,
            _ => return Err("a song of sections lists one or more \"sections\"".into()),
        };
        if items.len() > SECTIONS {
            return Err(format!("a song has at most {SECTIONS} sections"));
        }
        let sections = items
            .iter()
            .enumerate()
            .map(|(index, item)| SongSection::parse(item, index + 1))
            .collect::<Result<Vec<_>, _>>()?;
        for (index, section) in sections.iter().enumerate() {
            if sections[..index]
                .iter()
                .any(|other| other.name == section.name)
            {
                return Err(format!("two sections are called \"{}\"", section.name));
            }
        }
        let arrangement = match json.get("arrangement") {
            None => (0..sections.len()).collect(),
            Some(Json::Array(entries)) if !entries.is_empty() => entries
                .iter()
                .enumerate()
                .map(|(index, entry)| {
                    let what = format!("arrangement: entry {}", index + 1);
                    match entry {
                        Json::String(name) => sections
                            .iter()
                            .position(|section| &section.name == name)
                            .ok_or_else(|| format!("{what}: there is no section \"{name}\"")),
                        _ => whole(entry, 0..=sections.len() - 1, &what),
                    }
                })
                .collect::<Result<Vec<_>, _>>()?,
            Some(_) => {
                return Err("\"arrangement\" lists the sections, by name or number".into());
            }
        };
        if arrangement.len() > ENTRIES {
            return Err(format!("an arrangement has at most {ENTRIES} entries"));
        }
        Ok(Structure {
            sections,
            arrangement,
        })
    }

    /// Loads every section into `controls`, and the arrangement.
    pub fn apply(&self, controls: &Controls) {
        for (index, section) in self.sections.iter().enumerate() {
            for track in 0..TRACKS {
                controls.clear_section_track(index, track);
                controls.set_section_length(index, track, section.length);
                controls.set_bar_mutes(index, track, 0);
            }
            for entry in &section.tracks {
                let length = entry.length.unwrap_or(section.length);
                controls.set_section_length(index, entry.track, length);
                for step in 0..MAX_STEPS {
                    let notes = entry.notes_at(step);
                    if !notes.is_empty() {
                        controls.set_section_notes(index, entry.track, step, &notes);
                    }
                }
            }
            controls.set_section_bars(index, section.bars);
            for &(track, bars) in &section.mutes {
                controls.set_bar_mutes(index, track, bars);
            }
            for track in 0..=SILENCE {
                controls.set_beat_mutes(index, track, [0; BEAT_WORDS]);
            }
            for &(track, beats) in &section.beats {
                controls.set_beat_mutes(index, track, beats);
            }
            controls.set_changes(index, &section.changes);
        }
        controls.set_arrangement(&self.arrangement);
    }
}

impl SongSection {
    fn parse(item: &Json, number: usize) -> Result<SongSection, String> {
        if !matches!(item, Json::Object(_)) {
            return Err(format!("section {number} must be an object"));
        }
        let name = match item.get("name") {
            None => format!("SECTION {number}"),
            Some(Json::String(name)) if !name.is_empty() => name.clone(),
            Some(_) => return Err(format!("section {number}: name must be a word")),
        };
        let what = format!("section {name}");
        let bars = match item.get("bars") {
            None => 0,
            Some(value) => whole(value, 0..=SECTION_BARS, &format!("{what}: bars"))?,
        };
        let length = match item.get("length") {
            None => STEPS_PER_BAR,
            Some(value) => whole(value, 1..=MAX_STEPS, &format!("{what}: length"))?,
        };
        let tracks = Song::tracks(item.get("tracks"), length, &format!("{what}: "))?;
        if let Some(track) = tracks.iter().find(|track| !track.params.is_empty()) {
            return Err(format!(
                "{what}: {}: a section's tracks have no sound of their own (it is the song's)",
                TRACK_TABLE[track.track].id
            ));
        }
        let mut section = SongSection {
            name,
            bars,
            length,
            tracks,
            mutes: Vec::new(),
            beats: Vec::new(),
            changes: Vec::new(),
        };
        let span_bars = section.steps().div_ceil(STEPS_PER_BAR);
        for (id, bars) in members(item.get("mutes"), &format!("{what}: mutes"))? {
            let track = track_index(id)
                .ok_or_else(|| format!("{what}: mutes: there is no track \"{id}\""))?;
            let listed = match bars {
                Json::Array(listed) => listed,
                _ => return Err(format!("{what}: mutes: {id} lists bars")),
            };
            let mut mask = 0_u64;
            for bar in listed {
                let bar = whole(
                    bar,
                    0..=span_bars - 1,
                    &format!("{what}: mutes: {id}: a bar"),
                )?;
                mask |= 1 << bar;
            }
            section.mutes.push((track, mask));
        }
        for (id, rule) in members(item.get("only"), &format!("{what}: only"))? {
            let track = track_index(id)
                .ok_or_else(|| format!("{what}: only: there is no track \"{id}\""))?;
            let mask = Self::only(rule, span_bars).ok_or_else(|| {
                format!("{what}: only: {id} is \"first\" or \"last\", and a number")
            })?;
            match section.mutes.iter_mut().find(|(muted, _)| *muted == track) {
                Some((_, bars)) => *bars |= mask,
                None => section.mutes.push((track, mask)),
            }
        }
        let span_beats = (section.steps() / STEPS_PER_BEAT).max(1);
        let beats_of = |listed: &Json, what: &str| -> Result<[u64; BEAT_WORDS], String> {
            let Json::Array(listed) = listed else {
                return Err(format!("{what} lists beats"));
            };
            let mut words = [0_u64; BEAT_WORDS];
            for beat in listed {
                let beat = whole(beat, 0..=span_beats - 1, &format!("{what}: a beat"))?;
                words[beat / 64] |= 1 << (beat % 64);
            }
            Ok(words)
        };
        for (id, listed) in members(item.get("beats"), &format!("{what}: beats"))? {
            let track = track_index(id)
                .ok_or_else(|| format!("{what}: beats: there is no track \"{id}\""))?;
            section
                .beats
                .push((track, beats_of(listed, &format!("{what}: beats: {id}"))?));
        }
        if let Some(listed) = item.get("silent") {
            section
                .beats
                .push((SILENCE, beats_of(listed, &format!("{what}: silent"))?));
        }
        let listed = match item.get("changes") {
            None => &[][..],
            Some(Json::Array(listed)) => listed,
            Some(_) => return Err(format!("{what}: changes must be a list")),
        };
        if listed.len() > CHANGES {
            return Err(format!("{what}: a section has at most {CHANGES} changes"));
        }
        for (index, change) in listed.iter().enumerate() {
            let change = Self::change(change, &format!("{what}: change {}", index + 1), span_bars)?;
            section.changes.push(change);
        }
        Ok(section)
    }

    /// The bars a rule of `only` mutes in a section `bars` long: "first",
    /// "last", "first 8", "last 16"... `None` if it is not one.
    fn only(rule: &Json, bars: usize) -> Option<u64> {
        let text = rule.text()?;
        let mut words = text.split_whitespace();
        let first = match words.next()? {
            "first" => true,
            "last" => false,
            _ => return None,
        };
        let every = match words.next() {
            None => 0,
            Some(number) => number.parse::<usize>().ok().filter(|every| *every > 0)?,
        };
        if words.next().is_some() {
            return None;
        }
        Some(only_mutes(bars, first, every))
    }

    fn change(item: &Json, what: &str, span_bars: usize) -> Result<Change, String> {
        let param = item
            .get("param")
            .and_then(Json::text)
            .ok_or_else(|| format!("{what} needs a \"param\""))?;
        let named = match item.get("track") {
            None => param.to_string(),
            Some(Json::String(track)) => format!("{track}.{param}"),
            Some(_) => return Err(format!("{what}: track must be a track's id")),
        };
        let target = Target::named(&named).ok_or_else(|| {
            format!("{what}: {named} is not a parameter that can change over time")
        })?;
        let spec = target.spec();
        let number = |field: &str| -> Result<Option<f64>, String> {
            match item.get(field) {
                None => Ok(None),
                Some(value) => value
                    .number()
                    .filter(|number| number.is_finite())
                    .map(Some)
                    .ok_or_else(|| format!("{what}: {field} must be a number")),
            }
        };
        let value = |field: &str| -> Result<Option<f32>, String> {
            match item.get(field) {
                None => Ok(None),
                Some(value) => param_value(spec, value, what).map(Some),
            }
        };
        let bar = number("bar")?.unwrap_or(0.0);
        if bar < 0.0 || bar >= span_bars as f64 {
            return Err(format!("{what}: bar {bar} is outside the section"));
        }
        let at = (bar * STEPS_PER_BAR as f64) as f32;
        match (
            value("value")?,
            value("from")?,
            value("to")?,
            number("bars")?,
        ) {
            (Some(value), None, None, None) => Ok(Change::set(target, at, value)),
            (None, Some(from), Some(to), Some(bars)) if bars > 0.0 => Ok(Change::sweep(
                target,
                at,
                (bars * STEPS_PER_BAR as f64) as f32,
                from,
                to,
            )),
            _ => Err(format!(
                "{what}: a change has a \"value\", or sweeps \"from\" \"to\" over \"bars\""
            )),
        }
    }
}

impl SongTrack {
    /// The notes that start on a step, in the order they were written.
    pub fn notes_at(&self, step: usize) -> Vec<Note> {
        self.notes
            .iter()
            .filter(|note| note.step == step)
            .map(|note| note.note)
            .collect()
    }
}

impl Section {
    fn parse(item: &Json, length: usize, number: usize) -> Result<Section, String> {
        let what = format!("section {number}");
        if !matches!(item, Json::Object(_)) {
            return Err(format!("{what} must be an object"));
        }
        let bars = whole(
            item.get("bars").unwrap_or(&Json::Null),
            1..=10_000,
            &format!("{what}: bars"),
        )?;
        let restart = match item.get("restart") {
            None => true,
            Some(Json::Bool(restart)) => *restart,
            Some(_) => return Err(format!("{what}: restart must be true or false")),
        };
        let top = |param: GlobalParam| -> Result<Option<f32>, String> {
            item.get(param.spec().name)
                .map(|value| param_value(param.spec(), value, &what))
                .transpose()
        };
        let tempo = top(GlobalParam::Tempo)?;
        let swing = top(GlobalParam::Swing)?;
        let params = global_params(item.get("params"), &format!("{what}: params"))?;
        if params
            .iter()
            .any(|(param, _)| *param == GlobalParam::Length)
        {
            return Err(format!(
                "{what}: a section hands its tracks their lengths, not the song's"
            ));
        }
        let tracks = Song::tracks(item.get("tracks"), length, &format!("{what}: "))?;
        let from = match item.get("from") {
            None => None,
            Some(Json::String(path)) => Some(path.clone()),
            Some(_) => return Err(format!("{what}: from must be the name of a song file")),
        };
        let mut take = Vec::new();
        let listed = match item.get("take") {
            None => &[][..],
            Some(Json::Array(items)) => items,
            Some(_) => return Err(format!("{what}: take must be a list")),
        };
        for name in listed {
            let name = name
                .text()
                .ok_or_else(|| format!("{what}: take lists names"))?;
            match name {
                "tempo" => take.push(Take::Tempo),
                "swing" => take.push(Take::Swing),
                "drums" => take.extend((0..DRUM_TRACKS).map(Take::Track)),
                "synths" => take.extend((DRUM_TRACKS..SET).map(Take::Track)),
                id => take
                    .push(Take::Track(track_index(id).ok_or_else(|| {
                        format!("{what}: take: there is no track \"{id}\"")
                    })?)),
            }
        }
        if take.is_empty() != from.is_none() {
            return Err(format!("{what}: from and take go together"));
        }
        Ok(Section {
            bars,
            restart,
            tempo,
            swing,
            params,
            tracks,
            from,
            take,
        })
    }

    /// Takes what `take` lists from `other`, the song file `from` names:
    /// each track whole, at that song's length where it has none of its
    /// own, and its tempo and swing.
    pub fn take_from(&mut self, other: &Song) -> Result<(), String> {
        for take in &self.take {
            match *take {
                Take::Tempo => self.tempo = Some(other.tempo),
                Take::Swing => self.swing = Some(other.swing),
                Take::Track(track) => {
                    if self.tracks.iter().any(|entry| entry.track == track) {
                        return Err(format!(
                            "{} is both taken and written out",
                            TRACK_TABLE[track].id
                        ));
                    }
                    let mut entry = other
                        .tracks
                        .iter()
                        .find(|entry| entry.track == track)
                        .cloned()
                        .unwrap_or_else(|| SongTrack::empty(track));
                    entry.length = Some(entry.length.unwrap_or(other.length));
                    self.tracks.push(entry);
                }
            }
        }
        self.take.clear();
        self.from = None;
        Ok(())
    }

    /// Hands the section to `controls`, to take over on bar `bar` (counted
    /// from the transport's start): its tracks whole, and the song's
    /// parameters it sets. A track marked in `silent` keeps no level, as the
    /// renderer's `--solo` and `--mute` and its numbers for each track alone
    /// need. Fails if the engine has no room, or a track or parameter is in
    /// a handover that has not been finished.
    pub fn hand_over(
        &self,
        controls: &Controls,
        bar: u64,
        silent: &[bool; TRACKS],
    ) -> Result<HandoverId, String> {
        let id = controls
            .begin_handover()
            .ok_or("too many handovers on their way at once")?;
        let refused = |what: &str| {
            controls.cancel_handover(id);
            Err(format!("a handover could not take {what}"))
        };
        for entry in &self.tracks {
            let track = entry.track;
            if !controls.handover_track(id, track, entry.length.unwrap_or(SONG_LENGTH)) {
                return refused(TRACK_TABLE[track].id);
            }
            for (param, value) in &entry.params {
                controls.handover_param(id, track, *param, *value);
            }
            if silent[track] {
                controls.handover_param(id, track, mix::LEVEL, 0.0);
            }
            for step in 0..MAX_STEPS {
                let notes = entry.notes_at(step);
                if !notes.is_empty() {
                    controls.handover_step(id, track, step, &notes);
                }
            }
        }
        let globals = self
            .tempo
            .map(|tempo| (GlobalParam::Tempo, tempo))
            .into_iter()
            .chain(self.swing.map(|swing| (GlobalParam::Swing, swing)))
            .chain(self.params.iter().copied());
        for (param, value) in globals {
            if !controls.handover_global(id, param, value) {
                return refused(param.spec().name);
            }
        }
        controls.queue_handover(id, Some(bar), self.restart);
        Ok(id)
    }
}

/// A patch file: a named set of parameter values for one kind of track.
#[derive(Clone, Debug, PartialEq)]
pub struct Patch {
    pub name: String,
    pub kind: Kind,
    /// Parameter indices for the kind, and their values.
    pub params: Vec<(usize, f32)>,
}

impl Patch {
    pub fn parse(text: &str) -> Result<Patch, String> {
        let json = Json::parse(text)?;
        let name = json
            .get("name")
            .and_then(Json::text)
            .filter(|name| !name.is_empty())
            .ok_or("a patch needs a \"name\"")?
            .to_string();
        let kind = json
            .get("for")
            .and_then(Json::text)
            .and_then(Kind::from_name)
            .ok_or_else(|| {
                let kinds: Vec<&str> = Kind::ALL.iter().map(|kind| kind.name()).collect();
                format!("\"for\" must be one of: {}", kinds.join(", "))
            })?;
        let params = track_params(kind, json.get("params"), &name)?;
        Ok(Patch { name, kind, params })
    }

    /// Copies the patch's values onto a track. Fails if the track is of
    /// another kind.
    pub fn apply(&self, controls: &Controls, track: usize) -> Result<(), String> {
        let info = TRACK_TABLE
            .get(track)
            .ok_or_else(|| format!("there is no track {track}"))?;
        if info.kind != self.kind {
            return Err(format!(
                "\"{}\" is a {} patch and {} is a {} track",
                self.name,
                self.kind.name(),
                info.id,
                info.kind.name()
            ));
        }
        for (param, value) in &self.params {
            controls.set_track_param(track, *param, *value);
        }
        Ok(())
    }
}

/// A kit file: a named choice of patch for each drum track, by the patch's
/// name. `{"name": "Dusty", "patches": {"kick": "Dusty kick", ...}}`.
#[derive(Clone, Debug, PartialEq)]
pub struct Kit {
    pub name: String,
    /// The index of a drum track, and the name of the patch it gets. A
    /// patch is looked up among those for the track's kind.
    pub patches: Vec<(usize, String)>,
}

impl Kit {
    pub fn parse(text: &str) -> Result<Kit, String> {
        let json = Json::parse(text)?;
        let name = json
            .get("name")
            .and_then(Json::text)
            .filter(|name| !name.is_empty())
            .ok_or("a kit needs a \"name\"")?
            .to_string();
        let mut patches: Vec<(usize, String)> = Vec::new();
        for (id, patch) in members(json.get("patches"), &format!("{name}: patches"))? {
            let track = track_index(id)
                .filter(|track| !TRACK_TABLE[*track].kind.is_synth())
                .ok_or_else(|| format!("{name}: there is no drum track \"{id}\""))?;
            if patches.iter().any(|(other, _)| *other == track) {
                return Err(format!("{name}: \"{id}\" is listed twice"));
            }
            let patch = patch
                .text()
                .filter(|patch| !patch.is_empty())
                .ok_or_else(|| format!("{name}: the patch for \"{id}\" must be a name"))?;
            patches.push((track, patch.to_string()));
        }
        if patches.is_empty() {
            return Err(format!("{name}: a kit needs \"patches\""));
        }
        Ok(Kit { name, patches })
    }

    /// Puts the kit's sounds on its tracks. `library` is every patch there
    /// is to choose from; a patch the kit names must be in it, for the kind
    /// of the track it is for.
    pub fn apply(&self, controls: &Controls, library: &[Patch]) -> Result<(), String> {
        for (track, wanted) in &self.patches {
            let kind = TRACK_TABLE[*track].kind;
            let patch = library
                .iter()
                .find(|patch| patch.kind == kind && patch.name == *wanted)
                .ok_or_else(|| {
                    format!(
                        "{}: there is no {} patch \"{wanted}\"",
                        self.name,
                        kind.name()
                    )
                })?;
            patch.apply(controls, *track)?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::params::{HAT, KEYS, KICK, LEAD, SNARE, SynthParam, TOM};

    const SONG: &str = r#"{
        "format": 1,
        "name": "Test \"song\"",
        "tempo": 78,
        "swing": 0.35,
        "length": 64,
        "key": { "root": 0, "scale": "major" },
        "params": { "cutoff": 9000.0, "tape_hiss": 2.5e-1 },
        "tracks": [
            {
                "id": "keys",
                "patch": "Dusty keys",
                "params": { "level": 0.5, "osc1_shape": 0 },
                "notes": [[0, 62, 90, 14], [0, 65, 80, 14, 50], [63, 60, 1, 1]]
            },
            { "id": "kick", "notes": [[0, 36, 127, 1]] },
            {
                "id": "hat",
                "params": { "swing": -0.25, "offset": 0.1, "mute": 1 },
                "notes": [[2, 60, 90, 1, 100, -20], [4, 60, 90, 1, 60, 35, 3]]
            }
        ]
    }"#;

    #[test]
    fn a_song_file_is_read_and_applied() {
        let song = Song::parse(SONG).unwrap();
        assert_eq!(song.name, "Test \"song\"");
        assert_eq!((song.tempo, song.swing, song.length), (78.0, 0.35, 64));
        assert_eq!(song.bars(), 4);
        assert_eq!(
            song.params,
            [(GlobalParam::Cutoff, 9000.0), (GlobalParam::TapeHiss, 0.25)]
        );
        assert_eq!(song.tracks[0].track, KEYS);
        assert_eq!(song.tracks[0].patch, "Dusty keys");
        assert_eq!(song.tracks[0].notes[1].note.chance, 50);
        assert_eq!(song.tracks[0].notes[0].note.chance, 100);

        let controls = Controls::new();
        controls.set_step_notes(KEYS, 5, &[Note::new(1, 1, 1)]);
        song.apply(&controls);
        assert_eq!(controls.tempo(), 78.0);
        assert_eq!(controls.global(GlobalParam::Length), 64.0);
        assert_eq!(controls.global(GlobalParam::TapeHiss), 0.25);
        assert_eq!(controls.track_param_named(KEYS, "level"), Some(0.5));
        assert_eq!(
            controls.track_param(KEYS, SynthParam::Osc1Shape.index()),
            Some(0.0)
        );
        let first = controls.step_notes(KEYS, 0);
        assert_eq!(first[0], Some(Note::new(62, 90, 14)));
        assert_eq!(first[1], Some(Note::new(65, 80, 14).with_chance(50)));
        assert_eq!(first[2], None);
        assert_eq!(controls.step_notes(KEYS, 63)[0], Some(Note::new(60, 1, 1)));
        assert_eq!(
            controls.step_notes(KEYS, 5)[0],
            None,
            "old notes are cleared"
        );
        assert_eq!(controls.step_notes(KICK, 0)[0], Some(Note::new(36, 127, 1)));
        assert_eq!(
            controls.step_notes(HAT, 2)[0],
            Some(Note::new(60, 90, 1).with_nudge(-20))
        );
        assert_eq!(
            controls.step_notes(HAT, 4)[0],
            Some(
                Note::new(60, 90, 1)
                    .with_chance(60)
                    .with_nudge(35)
                    .with_repeat(3)
            )
        );
        assert_eq!(controls.track_param_named(HAT, "swing"), Some(-0.25));
        assert_eq!(controls.track_param_named(HAT, "offset"), Some(0.1));
        assert_eq!(controls.track_param_named(HAT, "mute"), Some(1.0));
    }

    #[test]
    fn mistakes_in_a_song_file_are_errors() {
        let broken = |from: &str, to: &str| {
            assert!(SONG.contains(from), "{from}");
            Song::parse(&SONG.replace(from, to)).unwrap_err()
        };
        assert!(broken("\"cutoff\"", "\"cutof\"").contains("cutof"));
        assert!(broken("9000.0", "90000").contains("outside"));
        assert!(broken("\"osc1_shape\": 0", "\"osc1_shape\": 0.5").contains("osc1_shape"));
        assert!(broken("\"level\"", "\"volume\"").contains("volume"));
        assert!(broken("\"id\": \"keys\"", "\"id\": \"organ\"").contains("organ"));
        assert!(broken("\"id\": \"kick\"", "\"id\": \"keys\"").contains("twice"));
        assert!(broken("[63, 60, 1, 1]", "[64, 60, 1, 1]").contains("step"));
        assert!(broken("[63, 60, 1, 1]", "[63, 128, 1, 1]").contains("pitch"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 0, 1]").contains("velocity"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 0]").contains("length"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 0]").contains("chance"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 101]").contains("chance"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1]").contains("note 3"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, 0, 1, 0]").contains("note 3"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, 51]").contains("nudge"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, -51]").contains("nudge"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, 0.5]").contains("nudge"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, 0, 0]").contains("repeat"));
        assert!(broken("[63, 60, 1, 1]", "[63, 60, 1, 1, 100, 0, 9]").contains("repeat"));
        assert!(broken("\"mute\": 1", "\"mute\": 0.5").contains("mute"));
        assert!(broken("\"offset\": 0.1", "\"offset\": 0.6").contains("offset"));
        assert!(broken("[[0, 36, 127, 1]]", "[[0, 36, 127, 1], [0, 36, 90, 1]]").contains("kick"));
        assert!(broken("\"format\": 1", "\"format\": 3").contains("format"));
        assert!(broken("\"tempo\": 78", "\"tempo\": 780").contains("tempo"));
        assert!(broken("\"swing\": 0.35,", "\"swing\": 0.35").contains("line 6"));
    }

    #[test]
    fn a_track_can_have_a_length_of_its_own() {
        let short = |length: &str| {
            SONG.replace(
                "\"id\": \"kick\", \"notes\"",
                &format!("\"id\": \"kick\", \"length\": {length}, \"notes\""),
            )
        };
        let song = Song::parse(&short("16")).unwrap();
        assert_eq!(song.tracks[1].length, Some(16));
        assert_eq!(song.tracks[0].length, None);
        assert_eq!(song.bars(), 4);
        let controls = Controls::new();
        song.apply(&controls);
        assert_eq!(controls.track_length(KICK), Some(16));
        assert_eq!(controls.track_length(KEYS), Some(SONG_LENGTH));
        // A track longer than the song makes the song longer.
        let longer = Song::parse(
            &SONG
                .replace("\"length\": 64", "\"length\": 16")
                .replace("\"id\": \"keys\",", "\"id\": \"keys\", \"length\": 64,"),
        )
        .unwrap();
        assert_eq!(longer.bars(), 4);
        // Up to eight bars (iteration 15, package A).
        assert_eq!(
            Song::parse(&short("128")).unwrap().tracks[1].length,
            Some(128)
        );
        for bad in ["0", "129", "8.5"] {
            assert!(Song::parse(&short(bad)).unwrap_err().contains("length"));
        }
        // A note must start inside its own track's pattern.
        let late = short("16").replace("[[0, 36, 127, 1]]", "[[16, 36, 127, 1]]");
        assert!(Song::parse(&late).unwrap_err().contains("step"));
    }

    const SECTIONS_SONG: &str = r#"{
        "format": 2,
        "name": "Three parts",
        "tempo": 100,
        "params": {"reverb_level": 0.2},
        "tracks": [{"id": "keys", "patch": "Dusty keys", "params": {"level": 0.4}}],
        "sections": [
            {"name": "INTRO", "bars": 4, "length": 16,
             "tracks": [{"id": "kick", "notes": [[0, 60, 120, 1]]},
                        {"id": "keys", "length": 64, "part": {"anything": 1},
                         "notes": [[0, 57, 90, 16], [48, 60, 90, 16]]}],
             "progression": [0, 5],
             "mutes": {"kick": [0, 1], "keys": [3]},
             "changes": [
                {"param": "cutoff", "from": 300, "to": 18000, "bar": 0, "bars": 4},
                {"param": "throw", "value": 1, "bar": 3.75},
                {"track": "keys", "param": "level", "value": 0.2, "bar": 2}]},
            {"name": "DROP", "length": 32,
             "tracks": [{"id": "snare", "length": 16, "notes": [[4, 60, 100, 1]]}]}
        ],
        "arrangement": ["INTRO", "DROP", 1, "INTRO"]
    }"#;

    #[test]
    fn a_song_of_sections_is_read_and_applied() {
        let song = Song::parse(SECTIONS_SONG).unwrap();
        let structure = song.structure.as_ref().unwrap();
        assert_eq!(structure.arrangement, [0, 1, 1, 0]);
        let [intro, drop] = &structure.sections[..] else {
            unreachable!()
        };
        assert_eq!(
            (intro.name.as_str(), intro.bars, intro.steps()),
            ("INTRO", 4, 64)
        );
        assert_eq!((drop.bars, drop.looped(), drop.steps()), (0, 32, 32));
        assert_eq!(intro.mutes, [(KICK, 0b11), (KEYS, 0b1000)]);
        assert_eq!(intro.changes.len(), 3);
        assert_eq!(intro.changes[1].at, 60.0);
        assert_eq!(intro.changes[0].span, 64.0);
        assert_eq!(structure.starts(), [0.0, 4.0, 6.0, 8.0, 12.0]);
        assert_eq!(song.bars(), 12);
        assert_eq!(song.note_count(KEYS), 2);

        let controls = Controls::new();
        song.apply(&controls);
        assert_eq!(controls.arrangement(), [0, 1, 1, 0]);
        assert_eq!(controls.section_bars(0), 4);
        assert_eq!(controls.section_length(0, KICK), Some(16));
        assert_eq!(controls.section_length(0, KEYS), Some(64));
        assert_eq!(controls.section_length(1, KICK), Some(32));
        assert_eq!(
            controls.section_notes(0, KEYS, 48)[0],
            Some(Note::new(60, 90, 16))
        );
        assert_eq!(
            controls.section_notes(1, SNARE, 4)[0],
            Some(Note::new(60, 100, 1))
        );
        assert_eq!(controls.bar_mutes(0, KICK), 0b11);
        assert_eq!(controls.changes(0).len(), 3);
        assert_eq!(controls.track_param_named(KEYS, "level"), Some(0.4));
        assert_eq!(controls.global(GlobalParam::ReverbLevel), 0.2);
    }

    #[test]
    fn only_some_bars_beats_muted_and_a_beat_of_silence_are_read() {
        let song = SECTIONS_SONG.replace(
            r#""mutes": {"kick": [0, 1], "keys": [3]},"#,
            r#""mutes": {"kick": [0, 1], "keys": [3]},
             "only": {"kick": "last", "snare": "first 2", "hat": "last 2"},
             "beats": {"keys": [2, 15]},
             "silent": [15],"#,
        );
        let song = Song::parse(&song).unwrap();
        let intro = &song.structure.as_ref().unwrap().sections[0];
        // The kick's own mutes and its rule together: only its last bar.
        assert_eq!(
            intro.mutes,
            [
                (KICK, 0b0111),
                (KEYS, 0b1000),
                (SNARE, 0b1010),
                (HAT, 0b0101)
            ]
        );
        assert_eq!(
            intro.beats,
            [
                (KEYS, [1 << 2 | 1 << 15, 0, 0, 0]),
                (SILENCE, [1 << 15, 0, 0, 0])
            ]
        );
        let controls = Controls::new();
        song.apply(&controls);
        assert_eq!(controls.bar_mutes(0, SNARE), 0b1010);
        assert_eq!(controls.beat_mutes(0, SILENCE)[0], 1 << 15);
        // A long section's every 16: the first of each.
        assert_eq!(only_mutes(32, true, 16), !(1 | 1 << 16) & 0xFFFF_FFFF);
        assert_eq!(only_mutes(12, false, 8), !(1 << 11 | 1 << 3) & 0xFFF);
        for wrong in [r#""often""#, r#""first two""#, r#""last 0""#, "3"] {
            let text = SECTIONS_SONG.replace(
                r#""mutes": {"kick": [0, 1], "keys": [3]},"#,
                &format!(r#""only": {{"kick": {wrong}}},"#),
            );
            assert!(Song::parse(&text).unwrap_err().contains("only"), "{wrong}");
        }
        let past = SECTIONS_SONG.replace(
            r#""mutes": {"kick": [0, 1], "keys": [3]},"#,
            r#""silent": [16],"#,
        );
        assert!(Song::parse(&past).unwrap_err().contains("beat"));
    }

    #[test]
    fn mistakes_in_a_song_of_sections_are_errors() {
        let broken = |from: &str, to: &str| {
            assert!(SECTIONS_SONG.contains(from), "{from}");
            Song::parse(&SECTIONS_SONG.replace(from, to)).unwrap_err()
        };
        assert!(broken("\"DROP\", 1", "\"DORP\", 1").contains("DORP"));
        assert!(broken("\"DROP\", 1", "\"DROP\", 2").contains("arrangement"));
        assert!(broken("\"name\": \"DROP\"", "\"name\": \"INTRO\"").contains("two sections"));
        assert!(broken("\"bars\": 4, \"length\"", "\"bars\": 65, \"length\"").contains("bars"));
        assert!(broken("\"kick\": [0, 1]", "\"kick\": [0, 4]").contains("bar"));
        assert!(broken("\"param\": \"throw\"", "\"param\": \"tempo\"").contains("tempo"));
        assert!(broken("\"param\": \"cutoff\"", "\"param\": \"cutof\"").contains("cutof"));
        assert!(broken("\"to\": 18000", "\"to\": 99000").contains("outside"));
        assert!(broken("\"bar\": 3.75", "\"bar\": 4").contains("outside the section"));
        assert!(broken(", \"bar\": 0, \"bars\": 4", ", \"bar\": 0").contains("sweeps"));
        assert!(
            broken("\"patch\": \"Dusty keys\",", "\"notes\": [[0, 60, 90, 1]],")
                .contains("in its sections")
        );
        assert!(
            broken(
                "\"length\": 16, \"notes\": [[4",
                "\"params\": {\"level\": 1}, \"notes\": [[4"
            )
            .contains("no sound of their own")
        );
    }

    #[test]
    fn a_song_can_be_a_list_of_sections() {
        let text = SONG.replace(
            "\"tracks\": [",
            r#""sections": [
                {"bars": 2},
                {"bars": 4, "restart": false, "tempo": 90, "swing": 0.2,
                 "params": {"cutoff": 3000},
                 "tracks": [{"id": "hat", "length": 16, "notes": [[4, 60, 100, 1]]}]},
                {"bars": 1, "from": "other.json", "take": ["drums", "lead", "tempo"]}
            ],
            "tracks": ["#,
        );
        let song = Song::parse(&text).unwrap();
        assert_eq!(song.sections.len(), 3);
        let [first, second, third] = &song.sections[..] else {
            unreachable!()
        };
        assert_eq!((first.bars, first.restart), (2, true));
        assert!(first.tracks.is_empty() && first.tempo.is_none());
        assert_eq!((second.bars, second.restart), (4, false));
        assert_eq!((second.tempo, second.swing), (Some(90.0), Some(0.2)));
        assert_eq!(second.params, [(GlobalParam::Cutoff, 3000.0)]);
        assert_eq!(second.tracks[0].track, HAT);
        assert_eq!(second.tracks[0].length, Some(16));
        assert_eq!(third.from.as_deref(), Some("other.json"));
        // The nine drums, the lead and the tempo.
        assert_eq!(third.take.len(), DRUM_TRACKS + 2);
        assert!(third.take.contains(&Take::Track(LEAD)));

        // Taking from another song: its tracks whole, at its length.
        let other = Song::parse(SONG).unwrap();
        let mut third = third.clone();
        third.take_from(&other).unwrap();
        assert_eq!(third.tempo, Some(78.0));
        assert_eq!(third.tracks.len(), DRUM_TRACKS + 1);
        let kick = third
            .tracks
            .iter()
            .find(|entry| entry.track == KICK)
            .unwrap();
        assert_eq!(kick.length, Some(64));
        assert_eq!(kick.notes.len(), 1);

        // Handed over, it lands on its bar; a track can be in one at a time.
        let controls = Controls::new();
        let id = third.hand_over(&controls, 3, &[false; TRACKS]).unwrap();
        assert_eq!(controls.handover(id), crate::HandoverState::Waiting);
        assert!(third.hand_over(&controls, 4, &[false; TRACKS]).is_err());

        let broken = |from: &str, to: &str| {
            assert!(text.contains(from), "{from}");
            Song::parse(&text.replace(from, to)).unwrap_err()
        };
        assert!(broken("{\"bars\": 2}", "{\"bars\": 0}").contains("bars"));
        assert!(broken("{\"bars\": 2}", "{}").contains("bars"));
        assert!(broken("\"restart\": false", "\"restart\": 0").contains("restart"));
        assert!(broken("\"tempo\": 90", "\"tempo\": 900").contains("tempo"));
        assert!(broken("\"cutoff\": 3000", "\"length\": 32").contains("length"));
        assert!(broken("\"lead\", \"tempo\"", "\"organ\"").contains("organ"));
        assert!(broken(", \"take\": [\"drums\", \"lead\", \"tempo\"]", "").contains("take"));
        assert!(broken("[[4, 60, 100, 1]]", "[[16, 60, 100, 1]]").contains("section 2"));
    }

    #[test]
    fn a_patch_only_fits_its_own_kind_of_track() {
        let patch = Patch::parse(
            r#"{"name": "Soft", "for": "synth", "params": {"cutoff": 800, "attack": 0.02}}"#,
        )
        .unwrap();
        assert_eq!((patch.name.as_str(), patch.kind), ("Soft", Kind::Synth));
        let controls = Controls::new();
        patch.apply(&controls, KEYS).unwrap();
        assert_eq!(controls.track_param_named(KEYS, "cutoff"), Some(800.0));
        assert!(patch.apply(&controls, 0).is_err());
        assert!(
            Patch::parse(r#"{"name": "x", "for": "organ"}"#)
                .unwrap_err()
                .contains("open_hat")
        );
        assert!(Patch::parse(r#"{"name": "x", "for": "hat", "params": {"cutoff": 1}}"#).is_err());
    }

    #[test]
    fn a_kit_puts_a_patch_on_each_drum_it_names() {
        let kit =
            Kit::parse(r#"{"name": "Tiny", "patches": {"kick": "Low kick", "tom": "High tom"}}"#)
                .unwrap();
        assert_eq!(kit.name, "Tiny");
        assert_eq!(
            kit.patches,
            [
                (KICK, "Low kick".to_string()),
                (TOM, "High tom".to_string())
            ]
        );
        let patch = |name: &str, kind: &str, pitch: f32| {
            Patch::parse(&format!(
                r#"{{"name": "{name}", "for": "{kind}", "params": {{"pitch": {pitch}}}}}"#
            ))
            .unwrap()
        };
        // A kick and a tom are made the same way, but a kit only takes a
        // patch of the track's own kind.
        let library = [
            patch("High tom", "kick", 99.0),
            patch("Low kick", "kick", 40.0),
            patch("High tom", "tom", 200.0),
        ];
        let controls = Controls::new();
        kit.apply(&controls, &library).unwrap();
        assert_eq!(controls.track_param_named(KICK, "pitch"), Some(40.0));
        assert_eq!(controls.track_param_named(TOM, "pitch"), Some(200.0));
        assert!(
            kit.apply(&controls, &library[..2])
                .unwrap_err()
                .contains("High tom")
        );

        for bad in [
            r#"{"patches": {"kick": "x"}}"#,
            r#"{"name": "x"}"#,
            r#"{"name": "x", "patches": {"keys": "Warm pad"}}"#,
            r#"{"name": "x", "patches": {"cowbell": "More"}}"#,
            r#"{"name": "x", "patches": {"kick": 3}}"#,
            r#"{"name": "x", "patches": {"kick": "a", "kick": "b"}}"#,
        ] {
            assert!(Kit::parse(bad).is_err(), "{bad} should not parse");
        }
    }

    #[test]
    fn json_values_are_read() {
        let json = Json::parse(r#" {"a": [1, -2.5e1, true, false, null], "b\n": "é\\"} "#).unwrap();
        assert_eq!(
            json.get("a"),
            Some(&Json::Array(vec![
                Json::Number(1.0),
                Json::Number(-25.0),
                Json::Bool(true),
                Json::Bool(false),
                Json::Null
            ]))
        );
        assert_eq!(json.get("b\n").and_then(Json::text), Some("é\\"));
        for bad in [
            "",
            "{",
            "[1,]",
            "{\"a\" 1}",
            "nul",
            "1 2",
            "\"open",
            "{\"a\": 1,}",
        ] {
            assert!(Json::parse(bad).is_err(), "{bad:?} should not parse");
        }
    }
}
