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

use crate::controls::{Controls, MAX_NUDGE, MAX_REPEAT, MAX_STEPS, NOTES_PER_STEP, Note};
use crate::params::{GlobalParam, Kind, ParamSpec, TRACK_TABLE, TRACKS, track_index};

/// The `format` number this reader understands.
pub const FORMAT: u32 = 1;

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
}

/// A song file, checked against the engine's tracks and parameters.
#[derive(Clone, Debug, PartialEq)]
pub struct Song {
    pub name: String,
    pub tempo: f32,
    pub swing: f32,
    /// Pattern length in steps.
    pub length: usize,
    pub params: Vec<(GlobalParam, f32)>,
    pub tracks: Vec<SongTrack>,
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
        if format != Some(f64::from(FORMAT)) {
            return Err(format!("\"format\" must be {FORMAT}"));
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

        let mut params = Vec::new();
        for (name, value) in members(json.get("params"), "params")? {
            let param = GlobalParam::from_name(name)
                .ok_or_else(|| format!("params: there is no global parameter \"{name}\""))?;
            params.push((param, param_value(param.spec(), value, "params")?));
        }

        let mut tracks: Vec<SongTrack> = Vec::new();
        let listed = match json.get("tracks") {
            None => &[][..],
            Some(Json::Array(items)) => items,
            Some(_) => return Err("\"tracks\" must be an array".into()),
        };
        for item in listed {
            let id = item
                .get("id")
                .and_then(Json::text)
                .ok_or("every track needs an \"id\"")?;
            let track = track_index(id).ok_or_else(|| format!("there is no track \"{id}\""))?;
            if tracks.iter().any(|other| other.track == track) {
                return Err(format!("track \"{id}\" is listed twice"));
            }
            let kind = TRACK_TABLE[track].kind;
            let patch = item
                .get("patch")
                .and_then(Json::text)
                .unwrap_or("")
                .to_string();
            let params = track_params(kind, item.get("params"), id)?;
            let notes = Self::notes(item.get("notes"), id, kind, length)?;
            tracks.push(SongTrack {
                track,
                patch,
                params,
                notes,
            });
        }
        Ok(Song {
            name,
            tempo,
            swing,
            length,
            params,
            tracks,
        })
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

    /// How many bars the pattern is, rounded up.
    pub fn bars(&self) -> usize {
        self.length.div_ceil(crate::controls::STEPS_PER_BAR)
    }

    /// Loads the song into `controls`: tempo, swing, length, every parameter
    /// the file sets, and every track's notes. Tracks and parameters the file
    /// does not mention are left as they are, so use fresh `Controls` to get
    /// the engine's defaults for them.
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
        for track in &self.tracks {
            for (param, value) in &track.params {
                controls.set_track_param(track.track, *param, *value);
            }
            for step in 0..MAX_STEPS {
                let notes: Vec<Note> = track
                    .notes
                    .iter()
                    .filter(|note| note.step == step)
                    .map(|note| note.note)
                    .collect();
                controls.set_step_notes(track.track, step, &notes);
            }
        }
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
    use crate::params::{HAT, KEYS, KICK, SynthParam, TOM};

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
        assert!(broken("\"format\": 1", "\"format\": 2").contains("format"));
        assert!(broken("\"tempo\": 78", "\"tempo\": 780").contains("tempo"));
        assert!(broken("\"swing\": 0.35,", "\"swing\": 0.35").contains("line 6"));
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
