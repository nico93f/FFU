//! Renders the engine offline and checks properties of the audio itself.

use std::f32::consts::TAU;
use std::sync::Arc;

use groovebox_core::params::{BASS, HAT, KEYS, KICK, LEAD, SNARE, track_default};
use groovebox_core::{
    Controls, Curve, Engine, GlobalParam, MAX_STEPS, NOTES_PER_STEP, Note, STEPS_PER_BEAT, STRIPS,
    TRACK_TABLE, TRACKS, VOICES, side_of, strip_param,
};

const STEPS: usize = 16;

/// Renders from a fresh engine and returns the left channel.
fn render(controls: &Arc<Controls>, sample_rate: f32, frames: usize) -> Vec<f32> {
    let mut engine = Engine::new(sample_rate, Arc::clone(controls));
    left(&render_more(&mut engine, frames))
}

fn render_more(engine: &mut Engine, frames: usize) -> Vec<[f32; 2]> {
    let mut out = vec![[0.0; 2]; frames];
    engine.render(&mut out);
    out
}

fn left(frames: &[[f32; 2]]) -> Vec<f32> {
    frames.iter().map(|frame| frame[0]).collect()
}

fn hit(velocity: u8) -> [Note; 1] {
    [Note::new(60, velocity, 1)]
}

/// Sets a track parameter by name, and fails the test on a misspelt one.
fn set(controls: &Controls, track: usize, name: &str, value: f32) {
    assert!(
        controls.set_track_param_named(track, name, value),
        "{} has no parameter {name}",
        TRACK_TABLE[track].id
    );
}

/// A plain sound for measuring: one sine straight through, on at once, held
/// at full level and gone almost as soon as it is let go.
fn make_plain(controls: &Controls, track: usize) {
    for (name, value) in [
        ("level", 0.5),
        ("echo", 0.0),
        ("reverb", 0.0),
        ("duck", 0.0),
        ("vel_amp", 0.0),
        ("osc1_shape", 0.0),
        ("osc1_level", 1.0),
        ("osc2_level", 0.0),
        ("osc2_detune", 0.0),
        ("fm", 0.0),
        ("cutoff", 18_000.0),
        ("resonance", 0.0),
        ("filter_env", 0.0),
        ("filter_key", 0.0),
        ("attack", 0.001),
        ("decay", 0.5),
        ("sustain", 1.0),
        ("release", 0.005),
        ("vel_tone", 0.0),
        ("noise", 0.0),
        ("lfo_sync", 0.0),
        ("lfo_pitch", 0.0),
        ("lfo_filter", 0.0),
        ("lfo_amp", 0.0),
        ("lfo_pan", 0.0),
        ("tine", 0.0),
        ("spread", 0.0),
        ("chorus", 0.0),
    ] {
        set(controls, track, name, value);
    }
}

/// Hat on every beat and nothing else. The hat is the shortest sound, so
/// there is exact silence between hits to find their starts by.
fn hat_only(bpm: f32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in (0..STEPS).step_by(STEPS_PER_BEAT) {
        controls.set_step_notes(HAT, step, &hit(127));
    }
    controls.set_tempo(bpm);
    controls.set_playing(true);
    controls
}

/// The same lead note on every step, with nothing to colour it but the
/// master filter.
fn lead_only(cutoff_hz: f32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..STEPS {
        controls.set_step_notes(LEAD, step, &[Note::new(57, 127, 1)]);
    }
    controls.set_global(GlobalParam::Cutoff, cutoff_hz);
    set(&controls, LEAD, "echo", 0.0);
    controls.set_playing(true);
    controls
}

/// Every track busy, at 120 BPM, one bar long.
fn full_pattern() -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    for step in 0..STEPS {
        if step % 4 == 0 {
            controls.set_step_notes(KICK, step, &hit(127));
        }
        if step % 8 == 4 {
            controls.set_step_notes(SNARE, step, &hit(110));
        }
        if step % 2 == 1 {
            controls.set_step_notes(HAT, step, &hit(90));
        }
        if step % 3 == 0 {
            controls.set_step_notes(BASS, step, &[Note::new(33 + (step % 5) as u8, 120, 2)]);
        }
        if step % 8 == 0 {
            let chord = [48, 55, 60, 64].map(|pitch| Note::new(pitch, 100, 6));
            controls.set_step_notes(KEYS, step, &chord);
        }
        if step % 5 != 4 {
            controls.set_step_notes(LEAD, step, &[Note::new(57 + (step * 7 % 12) as u8, 127, 1)]);
        }
    }
    controls.set_playing(true);
    controls
}

/// Indices where sound starts after a stretch of exact silence.
fn onsets(samples: &[f32]) -> Vec<usize> {
    const QUIET_RUN: usize = 64;
    let mut found = Vec::new();
    let mut quiet = QUIET_RUN;
    for (index, sample) in samples.iter().enumerate() {
        if *sample == 0.0 {
            quiet += 1;
        } else {
            if quiet >= QUIET_RUN {
                found.push(index);
            }
            quiet = 0;
        }
    }
    found
}

/// Share of the signal's energy above `above_hz`, from a plain DFT.
fn high_frequency_share(samples: &[f32], sample_rate: f32, above_hz: f32) -> f32 {
    let n = samples.len();
    // A Hann window, so a loud low note cut off at the window's edges does
    // not smear into the high bins and pass for treble.
    let samples: Vec<f32> = samples
        .iter()
        .enumerate()
        .map(|(index, sample)| sample * (0.5 - 0.5 * (TAU * index as f32 / n as f32).cos()))
        .collect();
    let mut low = 0.0;
    let mut high = 0.0;
    for bin in 1..n / 2 {
        let (mut re, mut im) = (0.0_f32, 0.0_f32);
        for (index, sample) in samples.iter().enumerate() {
            let angle = TAU * (bin * index % n) as f32 / n as f32;
            re += sample * angle.cos();
            im -= sample * angle.sin();
        }
        let energy = re * re + im * im;
        if bin as f32 * sample_rate / n as f32 >= above_hz {
            high += energy;
        } else {
            low += energy;
        }
    }
    high / (high + low)
}

/// How strongly one frequency is present in a signal.
fn tone_level(samples: &[f32], sample_rate: f32, hz: f32) -> f32 {
    let (mut re, mut im) = (0.0_f32, 0.0_f32);
    for (index, sample) in samples.iter().enumerate() {
        let angle = TAU * hz * index as f32 / sample_rate;
        re += sample * angle.cos();
        im += sample * angle.sin();
    }
    (re * re + im * im).sqrt() * 2.0 / samples.len() as f32
}

fn note_hz(pitch: u8) -> f32 {
    440.0 * 2.0_f32.powf((f32::from(pitch) - 69.0) / 12.0)
}

fn rms(samples: &[f32]) -> f32 {
    (samples.iter().map(|sample| sample * sample).sum::<f32>() / samples.len() as f32).sqrt()
}

fn peak(samples: &[f32]) -> f32 {
    samples
        .iter()
        .map(|sample| sample.abs())
        .fold(0.0, f32::max)
}

fn largest_difference(a: &[f32], b: &[f32]) -> f32 {
    assert_eq!(a.len(), b.len());
    a.iter()
        .zip(b)
        .map(|(a, b)| (a - b).abs())
        .fold(0.0, f32::max)
}

/// Renders one frame at a time and returns the frame on which a track's last
/// voice went silent.
fn voices_end(controls: &Arc<Controls>, track: usize, sample_rate: f32, limit: usize) -> usize {
    let mut engine = Engine::new(sample_rate, Arc::clone(controls));
    let mut frame = [[0.0; 2]; 1];
    let mut sounding = false;
    for index in 0..limit {
        engine.render(&mut frame);
        let voices = controls.snapshot().voices[track];
        if voices > 0 {
            sounding = true;
        } else if sounding {
            return index;
        }
    }
    panic!(
        "the note never {}",
        if sounding { "ended" } else { "started" }
    );
}

// --- timing ---

fn assert_hits_land_on_the_beat(sample_rate: f32, bpm: f32) {
    let samples_per_step = f64::from(sample_rate) * 60.0 / f64::from(bpm) / 4.0;
    let bars = 2;
    let frames = (samples_per_step * (STEPS * bars) as f64) as usize;

    let found = onsets(&render(&hat_only(bpm), sample_rate, frames));

    // A step starts on the first sample at or after its exact position.
    let expected: Vec<usize> = (0..STEPS * bars)
        .step_by(STEPS_PER_BEAT)
        .map(|step| (step as f64 * samples_per_step).ceil() as usize)
        .collect();
    assert_eq!(found, expected, "{bpm} BPM at {sample_rate} Hz");
}

#[test]
fn hits_land_on_the_exact_sample_when_a_step_is_a_whole_number_of_samples() {
    assert_hits_land_on_the_beat(48_000.0, 120.0);
}

#[test]
fn hits_land_on_the_exact_sample_when_a_step_is_a_fraction_of_a_sample() {
    // 6819.587... samples per step: the error must not pile up.
    assert_hits_land_on_the_beat(44_100.0, 97.0);
}

#[test]
fn a_new_tempo_counts_from_the_next_step() {
    const RATE: f32 = 48_000.0;
    let controls = hat_only(120.0);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // Into step 4 at 6000 samples a step. Step 5 is already due at 30000.
    let mut heard = left(&render_more(&mut engine, 27_000));
    controls.set_tempo(60.0);
    heard.extend(left(&render_more(&mut engine, 100_000)));
    // From step 5 on a step is 12000 samples: step 8 comes three of those
    // after 30000, and step 12 four more after that.
    assert_eq!(onsets(&heard), [0, 24_000, 66_000, 114_000]);
}

/// A very short hat on every sixteenth, so every step can be found.
fn assert_swung_hits_land_exactly(sample_rate: f32, bpm: f32, swing: f32, length: usize) {
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.02);
    for step in 0..length {
        controls.set_step_notes(HAT, step, &hit(127));
    }
    controls.set_tempo(bpm);
    controls.set_global(GlobalParam::Swing, swing);
    controls.set_global(GlobalParam::Length, length as f32);
    controls.set_playing(true);

    let samples_per_step = f64::from(sample_rate) * 60.0 / f64::from(bpm) / 4.0;
    // Twice round the pattern, to see that the loop point is exact too.
    let steps = length * 2;
    let frames = (samples_per_step * steps as f64) as usize;
    let found = onsets(&render(&controls, sample_rate, frames));

    // Every second sixteenth is late by up to a third of a step.
    let stored = f64::from(controls.global(GlobalParam::Swing));
    let expected: Vec<usize> = (0..steps)
        .map(|step| {
            let late = if step % 2 == 1 { stored / 3.0 } else { 0.0 };
            ((step as f64 + late) * samples_per_step).ceil() as usize
        })
        .collect();
    assert_eq!(
        found, expected,
        "swing {swing}, {bpm} BPM at {sample_rate} Hz"
    );
}

#[test]
fn every_sixteenth_lands_on_the_exact_sample_without_swing() {
    assert_swung_hits_land_exactly(48_000.0, 120.0, 0.0, 16);
    assert_swung_hits_land_exactly(44_100.0, 97.0, 0.0, 32);
}

#[test]
fn swing_delays_every_second_sixteenth_by_an_exact_amount() {
    // Full swing at 120 BPM and 48 kHz: 6000 samples per step, so the off
    // steps are exactly 2000 samples late, on the triplet.
    assert_swung_hits_land_exactly(48_000.0, 120.0, 1.0, 16);
    assert_swung_hits_land_exactly(48_000.0, 120.0, 0.5, 16);
    // Fractions everywhere, over four bars.
    assert_swung_hits_land_exactly(44_100.0, 78.0, 0.35, 64);
}

#[test]
fn a_note_lasts_exactly_its_length_in_steps() {
    const RATE: f32 = 48_000.0;
    // 120 BPM: 6000 samples per step.
    let end_of = |step: usize, length: u8, swing: f32| {
        let controls = Arc::new(Controls::new());
        make_plain(&controls, LEAD);
        controls.set_global(GlobalParam::Swing, swing);
        controls.set_global(GlobalParam::Length, 64.0);
        controls.set_step_notes(LEAD, step, &[Note::new(69, 100, length)]);
        controls.set_playing(true);
        voices_end(&controls, LEAD, RATE, 200_000)
    };

    // The voice outlives the note by its release, the same every time.
    let one = end_of(0, 1, 0.0);
    let release = one - 6_000;
    assert!(release > 0 && release < 600, "release took {release}");
    assert_eq!(end_of(0, 4, 0.0), 4 * 6_000 + release);
    assert_eq!(end_of(0, 16, 0.0), 16 * 6_000 + release);
    assert_eq!(end_of(3, 2, 0.0), 5 * 6_000 + release);

    // With full swing the odd steps are 2000 samples late, and a note's end
    // swings like a note's start: it ends where the step it ends on begins.
    assert_eq!(end_of(0, 1, 1.0), 6_000 + 2_000 + release);
    assert_eq!(end_of(0, 2, 1.0), 12_000 + release);
    assert_eq!(end_of(1, 1, 1.0), 12_000 + release);
    assert_eq!(end_of(1, 2, 1.0), 18_000 + 2_000 + release);
}

/// Times a sine crosses zero going up, per second, over a stretch.
fn rising_crossings_hz(samples: &[f32], sample_rate: f32) -> f32 {
    let rising = samples
        .windows(2)
        .filter(|pair| pair[0] < 0.0 && pair[1] >= 0.0)
        .count();
    rising as f32 * sample_rate / samples.len() as f32
}

#[test]
fn with_glide_a_tied_note_slides_from_the_one_before() {
    const RATE: f32 = 48_000.0;
    // 120 BPM: 6000 samples per step. A4 held over the start of A5.
    let line = |glide: f32, first_length: u8| {
        let controls = Arc::new(Controls::new());
        make_plain(&controls, LEAD);
        set(&controls, LEAD, "glide", glide);
        controls.set_step_notes(LEAD, 0, &[Note::new(69, 100, first_length)]);
        controls.set_step_notes(LEAD, 2, &[Note::new(81, 100, 6)]);
        controls.set_playing(true);
        render(&controls, RATE, 80_000)
    };
    let at = |sound: &[f32], from: usize, frames: usize| {
        rising_crossings_hz(&sound[from..from + frames], RATE)
    };
    let starts = 12_000;

    // Tied, it starts where the first note was and gets most of the way
    // there in the glide time, a fifth of a second.
    let tied = line(0.2, 3);
    let leaving = at(&tied, starts, 960);
    assert!(
        (420.0..520.0).contains(&leaving),
        "it leaves from A4: {leaving} Hz"
    );
    let middle = at(&tied, starts + 3_000, 960);
    assert!((600.0..800.0).contains(&middle), "half way up: {middle} Hz");
    let there = at(&tied, starts + 12_000, 2_400);
    assert!(
        (860.0..900.0).contains(&there),
        "and arrives at A5: {there} Hz"
    );

    // Not tied, or with no glide, the new note is where it should be at once.
    for sound in [line(0.2, 2), line(0.0, 3)] {
        let at_once = at(&sound, starts + 240, 960);
        assert!(
            (840.0..920.0).contains(&at_once),
            "A5 at once: {at_once} Hz"
        );
    }

    // The notes of a chord never slide into each other.
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    set(&controls, LEAD, "glide", 0.5);
    controls.set_step_notes(LEAD, 0, &[Note::new(69, 100, 4), Note::new(76, 100, 4)]);
    controls.set_playing(true);
    let chord = render(&controls, RATE, 12_000);
    let low = tone_level(&chord[2_000..12_000], RATE, note_hz(69));
    let high = tone_level(&chord[2_000..12_000], RATE, note_hz(76));
    assert!(
        low > 0.1 && high > 0.1,
        "both notes of the chord sound: {low} {high}"
    );
}

#[test]
fn a_held_note_sounds_for_its_whole_length() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, BASS);
    controls.set_step_notes(BASS, 0, &[Note::new(45, 100, 8)]);
    controls.set_playing(true);
    let samples = render(&controls, RATE, 16 * 6_000);

    // Held through steps 0 to 7, and gone a step later. Exact silence comes
    // a little after that: the synth's rumble filter has to settle.
    for step in 0..8 {
        let window = &samples[step * 6_000 + 500..(step + 1) * 6_000];
        assert!(
            rms(window) > 0.2,
            "step {step} should be held: {}",
            rms(window)
        );
    }
    assert!(peak(&samples[9 * 6_000..]) < 1.0e-3);
    assert!(
        samples[12 * 6_000..15 * 6_000]
            .iter()
            .all(|sample| *sample == 0.0)
    );
}

#[test]
fn a_pattern_can_be_one_two_or_four_bars() {
    const RATE: f32 = 48_000.0;
    for length in [16, 32, 64] {
        let controls = Arc::new(Controls::new());
        controls.set_global(GlobalParam::Length, length as f32);
        // One hit on the pattern's last step and one on its first.
        controls.set_step_notes(HAT, 0, &hit(127));
        controls.set_step_notes(HAT, length - 4, &hit(127));
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let found = onsets(&left(&render_more(&mut engine, (length + 2) * 6_000)));
        assert_eq!(found, [0, (length - 4) * 6_000, length * 6_000]);
        // Two steps into the second time round.
        assert_eq!(controls.snapshot().step, Some(1), "length {length}");

        // The bar follows the step.
        render_more(&mut engine, (length - 3) * 6_000);
        assert_eq!(controls.snapshot().step, Some(length - 2));
        assert_eq!(controls.snapshot().bar, (length - 2) / 16);
    }
}

// --- polyphony ---

#[test]
fn a_step_plays_up_to_six_notes_at_once() {
    const RATE: f32 = 48_000.0;
    let pitches = [48, 52, 55, 59, 62, 66];
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    // Quiet enough that six notes together stay clear of the soft ceiling.
    set(&controls, KEYS, "level", 0.1);
    let chord: Vec<Note> = pitches
        .iter()
        .map(|pitch| Note::new(*pitch, 100, 8))
        .collect();
    assert_eq!(chord.len(), NOTES_PER_STEP);
    controls.set_step_notes(KEYS, 0, &chord);
    controls.set_playing(true);

    let samples = render(&controls, RATE, 24_000);
    assert_eq!(controls.snapshot().voices[KEYS], 6);
    // Every note of the chord is in the sound, and a note that is not in the
    // chord is not.
    let window = &samples[4_800..24_000];
    for pitch in pitches {
        let level = tone_level(window, RATE, note_hz(pitch));
        assert!(level > 0.07, "note {pitch} should sound: {level}");
    }
    let absent = tone_level(window, RATE, note_hz(57));
    assert!(absent < 0.005, "note 57 is not in the chord: {absent}");
}

#[test]
fn drum_tracks_play_one_hit_per_step() {
    const RATE: f32 = 48_000.0;
    let with = |notes: &[Note]| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(KICK, 0, notes);
        controls.set_playing(true);
        let samples = render(&controls, RATE, 6_000);
        (samples, controls.snapshot().voices[KICK])
    };
    let (one, voices) = with(&hit(100));
    // Its first note's pitch is its tune (iteration 16, package D): at 60,
    // the drum as its knobs have it.
    let (many, _) = with(&[
        Note::new(60, 100, 9),
        Note::new(99, 100, 9),
        Note::new(5, 100, 3),
    ]);
    assert_eq!(voices, 1);
    assert!(one == many, "a drum ignores length and extra notes");
    let (tuned, _) = with(&[Note::new(72, 100, 1)]);
    assert!(one != tuned, "and plays its first note's tune");
}

#[test]
fn more_notes_than_voices_steal_the_oldest_and_keep_the_newest() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    set(&controls, LEAD, "level", 0.05);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));

    // Hold four more keys than there are voices, one after another.
    let pitches: Vec<u8> = (0..VOICES as u8 + 4).map(|index| 40 + index * 2).collect();
    for pitch in &pitches {
        assert!(controls.note_on(LEAD, *pitch, 100));
        render_more(&mut engine, 480);
    }
    assert_eq!(controls.snapshot().voices[LEAD] as usize, VOICES);
    assert_eq!(controls.snapshot().notes[LEAD], pitches.last().copied());

    let samples = left(&render_more(&mut engine, 9_600));
    let newest = tone_level(&samples, RATE, note_hz(*pitches.last().unwrap()));
    let stolen = tone_level(&samples, RATE, note_hz(pitches[0]));
    assert!(newest > 0.03, "the newest note should sound: {newest}");
    assert!(stolen < newest / 20.0, "the oldest was stolen: {stolen}");

    // Letting go of a stolen note changes nothing; letting go of a sounding
    // one frees its voice.
    controls.note_off(LEAD, pitches[0]);
    render_more(&mut engine, 4_800);
    assert_eq!(controls.snapshot().voices[LEAD] as usize, VOICES);
    controls.note_off(LEAD, *pitches.last().unwrap());
    render_more(&mut engine, 4_800);
    assert_eq!(controls.snapshot().voices[LEAD] as usize, VOICES - 1);
    controls.all_notes_off();
    render_more(&mut engine, 24_000);
    assert_eq!(controls.snapshot().voices[LEAD], 0);
    assert!(
        render_more(&mut engine, 4_800)
            .iter()
            .all(|frame| *frame == [0.0, 0.0])
    );
}

#[test]
fn playing_a_sounding_pitch_again_reuses_its_voice() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    set(&controls, KEYS, "release", 2.0);
    for step in 0..8 {
        controls.set_step_notes(KEYS, step, &[Note::new(60, 100, 1)]);
    }
    controls.set_playing(true);
    let samples = render(&controls, RATE, 8 * 6_000);
    assert_eq!(controls.snapshot().voices[KEYS], 1);
    // No clicks: the level never jumps between two samples by more than a
    // 261 Hz sine at this level can move.
    let steepest = samples
        .windows(2)
        .map(|pair| (pair[1] - pair[0]).abs())
        .fold(0.0, f32::max);
    assert!(steepest < 0.05, "retriggering clicked: {steepest}");
}

#[test]
fn a_plucked_sound_frees_its_voice_even_while_the_note_is_held() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    set(&controls, LEAD, "sustain", 0.0);
    set(&controls, LEAD, "decay", 0.1);
    controls.set_step_notes(LEAD, 0, &[Note::new(69, 100, 16)]);
    controls.set_playing(true);
    let end = voices_end(&controls, LEAD, RATE, 48_000);
    // 0.1 s to fall 60 dB, a third more to reach silence.
    assert!(
        (4_800..9_600).contains(&end),
        "the pluck rang for {end} samples"
    );
}

// --- velocity ---

#[test]
fn velocity_sets_how_loud_a_hit_is() {
    const RATE: f32 = 48_000.0;
    let loudness = |track: usize, velocity: u8, vel_amp: f32| {
        let controls = Arc::new(Controls::new());
        // The track's side of the stage is heard.
        controls.set_global(GlobalParam::Side, side_of(track) as f32);
        set(&controls, track, "vel_amp", vel_amp);
        controls.set_step_notes(track, 0, &[Note::new(45, velocity, 2)]);
        controls.set_playing(true);
        rms(&render(&controls, RATE, 6_000))
    };
    for (track, info) in TRACK_TABLE.iter().enumerate() {
        let id = info.id;
        let (soft, medium, hard) = (
            loudness(track, 30, 1.0),
            loudness(track, 80, 1.0),
            loudness(track, 127, 1.0),
        );
        assert!(soft > 0.0, "{id}: the softest hit still sounds");
        assert!(
            soft < medium * 0.5 && medium < hard * 0.7,
            "{id}: {soft} {medium} {hard}"
        );
        // With velocity switched off every hit is as loud as the hardest.
        let flat = loudness(track, 30, 0.0);
        let tolerance = if info.kind.is_synth() { 0.35 } else { 1.0e-6 };
        assert!(
            (flat - hard).abs() <= hard * tolerance,
            "{id}: {flat} vs {hard}"
        );
    }
}

#[test]
fn velocity_makes_the_keys_brighter() {
    const RATE: f32 = 48_000.0;
    let brightness = |velocity: u8| {
        let controls = Arc::new(Controls::new());
        set(&controls, KEYS, "vel_tone", 1.0);
        set(&controls, KEYS, "reverb", 0.0);
        controls.set_step_notes(KEYS, 0, &[Note::new(57, velocity, 4)]);
        controls.set_playing(true);
        let samples = render(&controls, RATE, 2_448);
        high_frequency_share(&samples[400..], RATE, 600.0)
    };
    let (soft, hard) = (brightness(40), brightness(127));
    assert!(
        hard > soft * 4.0,
        "a hard note should be brighter: {soft} -> {hard}"
    );
}

// --- chance ---

/// A hat on every beat of a four-bar pattern, each with the same chance.
fn chancy_hats(chance: u8, seed: u32) -> Arc<Controls> {
    let controls = Arc::new(Controls::new());
    controls.set_global(GlobalParam::Length, 64.0);
    for step in (0..64).step_by(4) {
        controls.set_step_notes(HAT, step, &[Note::new(60, 127, 1).with_chance(chance)]);
    }
    controls.set_seed(seed);
    controls.set_playing(true);
    controls
}

#[test]
fn a_note_with_full_chance_always_plays() {
    // 25 times round a four-bar pattern at a low rate: 400 beats.
    const RATE: f32 = 8_000.0;
    let beats = 400;
    let hits = onsets(&render(&chancy_hats(100, 7), RATE, beats * 4_000));
    assert_eq!(hits.len(), beats);
}

#[test]
fn a_note_with_a_low_chance_plays_about_that_share_of_the_time() {
    const RATE: f32 = 8_000.0;
    let beats = 800;
    for (chance, seed) in [(30, 1), (30, 2), (75, 3), (5, 4)] {
        let hits = onsets(&render(&chancy_hats(chance, seed), RATE, beats * 4_000)).len();
        let share = hits as f32 / beats as f32;
        let wanted = f32::from(chance) / 100.0;
        assert!(
            (share - wanted).abs() < 0.05,
            "chance {chance} with seed {seed} played {share} of the time"
        );
        // And on the beat when it does.
        for hit in onsets(&render(&chancy_hats(chance, seed), RATE, 64 * 1_000)) {
            assert_eq!(hit % 4_000, 0);
        }
    }
}

#[test]
fn chance_works_on_synth_notes_too() {
    const RATE: f32 = 8_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    for step in (0..16).step_by(4) {
        let always = Note::new(57, 100, 1);
        let sometimes = Note::new(69, 100, 1).with_chance(40);
        controls.set_step_notes(LEAD, step, &[always, sometimes]);
    }
    controls.set_playing(true);
    let samples = render(&controls, RATE, 200 * 4_000);
    let (mut low, mut high) = (0, 0);
    for beat in samples.chunks(4_000) {
        low += usize::from(tone_level(&beat[..1_000], RATE, note_hz(57)) > 0.1);
        high += usize::from(tone_level(&beat[..1_000], RATE, note_hz(69)) > 0.1);
    }
    assert_eq!(low, 200, "the sure note plays every time");
    assert!(
        (60..100).contains(&high),
        "the 40 % note played {high} times in 200"
    );
}

#[test]
fn the_same_seed_plays_the_same_song() {
    const RATE: f32 = 8_000.0;
    let frames = 64 * 1_000 * 3;
    let first = render(&chancy_hats(50, 42), RATE, frames);
    assert!(first == render(&chancy_hats(50, 42), RATE, frames));
    assert!(first != render(&chancy_hats(50, 43), RATE, frames));

    // Starting again starts the dice again: the same hits play. (The noise
    // inside each hit carries on from where it was, so the samples differ.)
    let controls = chancy_hats(50, 42);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 12_345);
    controls.set_playing(false);
    render_more(&mut engine, 8_000);
    controls.set_playing(true);
    let again = left(&render_more(&mut engine, frames));
    assert!(onsets(&first).len() > 10);
    assert_eq!(onsets(&first), onsets(&again));
}

// --- parameters ---

#[test]
fn parameters_are_clamped_to_the_range_they_are_described_with() {
    let controls = Controls::new();
    for param in GlobalParam::ALL {
        let spec = param.spec();
        assert_eq!(controls.global(*param), spec.default, "{}", spec.name);
        controls.set_global(*param, f32::MAX);
        assert_eq!(controls.global(*param), spec.max, "{}", spec.name);
        controls.set_global(*param, f32::MIN);
        assert_eq!(controls.global(*param), spec.min, "{}", spec.name);
        controls.set_global(*param, f32::NAN);
        assert_eq!(
            controls.global(*param),
            spec.min,
            "{}: NaN is ignored",
            spec.name
        );
    }
    for (track, info) in TRACK_TABLE.iter().enumerate() {
        let specs = info.kind.specs();
        for (index, spec) in specs.iter().enumerate() {
            let what = format!("{}.{}", info.id, spec.name);
            assert_eq!(
                controls.track_param(track, index),
                Some(track_default(track, index))
            );
            assert_eq!(
                controls.track_param_named(track, spec.name),
                controls.track_param(track, index)
            );
            assert!(controls.set_track_param(track, index, f32::INFINITY));
            assert_eq!(
                controls.track_param(track, index),
                Some(track_default(track, index))
            );
            assert!(controls.set_track_param(track, index, 1.0e9));
            assert_eq!(controls.track_param(track, index), Some(spec.max), "{what}");
            assert!(controls.set_track_param_named(track, spec.name, -1.0e9));
            assert_eq!(controls.track_param(track, index), Some(spec.min), "{what}");
            if spec.curve == Curve::Stepped {
                controls.set_track_param(track, index, spec.min + 0.6);
                assert_eq!(
                    controls.track_param(track, index),
                    Some(spec.min + 1.0),
                    "{what}"
                );
            }
        }
        assert!(!controls.set_track_param(track, specs.len(), 0.5));
        assert_eq!(controls.track_param(track, specs.len()), None);
        assert!(!controls.set_track_param_named(track, "no_such_knob", 0.5));
        assert_eq!(controls.track_param_named(track, "no_such_knob"), None);
    }
    assert!(!controls.set_track_param(TRACKS, 0, 0.5));
    assert_eq!(GlobalParam::from_name("no_such_knob"), None);
    controls.set_global(GlobalParam::Length, 31.6);
    assert_eq!(controls.global(GlobalParam::Length), 32.0);
}

#[test]
fn every_track_sounds_with_its_default_parameters() {
    const RATE: f32 = 48_000.0;
    for (track, info) in TRACK_TABLE.iter().enumerate() {
        let controls = Arc::new(Controls::new());
        controls.set_global(GlobalParam::Side, side_of(track) as f32);
        controls.set_step_notes(track, 0, &[Note::new(48, 100, 4)]);
        controls.set_playing(true);
        let samples = render(&controls, RATE, 12_000);
        let level = rms(&samples);
        assert!(level > 0.005, "{} is too quiet: {level}", info.id);
        assert!(samples[0] != 0.0, "{} should start at once", info.id);
    }
}

#[test]
fn a_track_can_be_panned() {
    const RATE: f32 = 48_000.0;
    let sides = |pan: f32| {
        let controls = Arc::new(Controls::new());
        set(&controls, SNARE, "pan", pan);
        controls.set_step_notes(SNARE, 0, &hit(127));
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        let frames = render_more(&mut engine, 6_000);
        let right: Vec<f32> = frames.iter().map(|frame| frame[1]).collect();
        (rms(&left(&frames)), rms(&right))
    };
    let (left_side, right_side) = sides(0.0);
    assert_eq!(left_side, right_side, "centred");
    let (left_side, right_side) = sides(-1.0);
    assert!(
        left_side > 0.01 && right_side == 0.0,
        "hard left: {left_side} {right_side}"
    );
    let (left_side, right_side) = sides(0.5);
    assert!(
        right_side > left_side * 1.5 && left_side > 0.0,
        "half right: {left_side} {right_side}"
    );
}

// --- the mix and its effects ---

#[test]
fn closing_the_filter_removes_high_frequencies() {
    const RATE: f32 = 48_000.0;
    // Skip the first notes so the analysed window is steady playing.
    const SKIP: usize = 24_000;
    const WINDOW: usize = 2_048;
    let share = |cutoff_hz: f32| {
        let samples = render(&lead_only(cutoff_hz), RATE, SKIP + WINDOW);
        assert!(samples[SKIP..].iter().any(|sample| sample.abs() > 0.005));
        high_frequency_share(&samples[SKIP..], RATE, 2_000.0)
    };

    let open = share(18_000.0);
    let closed = share(300.0);

    assert!(
        open > 0.02,
        "an open filter should let highs through: {open}"
    );
    assert!(
        closed < open / 50.0,
        "closing the filter should cut highs: open {open}, closed {closed}"
    );
}

/// A busy pattern with every part of the engine switched on.
fn everything_on() -> Arc<Controls> {
    let controls = full_pattern();
    controls.set_tempo(133.0);
    controls.set_global(GlobalParam::Swing, 0.4);
    controls.set_global(GlobalParam::TapeWow, 0.6);
    controls.set_global(GlobalParam::TapeFlutter, 0.5);
    controls.set_global(GlobalParam::TapeDrive, 0.4);
    controls.set_global(GlobalParam::TapeHiss, 0.5);
    controls.set_global(GlobalParam::TapeCrackle, 0.8);
    controls.set_global(GlobalParam::Cutoff, 7_000.0);
    for track in 0..TRACKS {
        set(&controls, track, "reverb", 0.3);
        set(&controls, track, "echo", 0.2);
        set(&controls, track, "pan", track as f32 / 5.0 - 0.5);
    }
    set(&controls, KICK, "click", 0.5);
    set(&controls, HAT, "metal", 0.5);
    set(&controls, BASS, "lfo_sync", 7.0);
    set(&controls, BASS, "lfo_filter", 2.0);
    set(&controls, KEYS, "lfo_rate", 5.0);
    set(&controls, KEYS, "lfo_pan", 0.8);
    set(&controls, KEYS, "lfo_amp", 0.4);
    set(&controls, LEAD, "lfo_shape", 4.0);
    set(&controls, LEAD, "lfo_pitch", 0.3);
    set(&controls, LEAD, "noise", 0.2);
    set(&controls, LEAD, "chorus", 0.7);
    set(&controls, KEYS, "tine", 0.5);
    set(&controls, KEYS, "tine_semi", 43.0);
    set(&controls, KEYS, "spread", 0.8);
    set(&controls, KEYS, "chorus", 0.4);
    set(&controls, KEYS, "chorus_rate", 2.0);
    controls.set_step_notes(HAT, 2, &[Note::new(60, 100, 1).with_chance(50)]);
    controls
}

#[test]
fn output_does_not_depend_on_block_size() {
    const RATE: f32 = 44_100.0;
    const FRAMES: usize = 60_000;

    let controls = everything_on();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let whole = render_more(&mut engine, FRAMES);

    let controls = everything_on();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut chopped = vec![[0.0; 2]; FRAMES];
    let mut rest = chopped.as_mut_slice();
    for size in [1, 7, 64, 441, 512, 1_000].into_iter().cycle() {
        if rest.is_empty() {
            break;
        }
        let (block, tail) = rest.split_at_mut(size.min(rest.len()));
        engine.render(block);
        rest = tail;
    }

    assert!(whole.iter().any(|frame| frame[0].abs() > 0.1));
    assert!(
        whole.iter().any(|frame| frame[0] != frame[1]),
        "it should be in stereo"
    );
    assert!(whole == chopped, "block size changed the output");
}

#[test]
fn snapshot_follows_the_transport() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    assert_eq!(controls.snapshot().step, None);
    assert_eq!(controls.snapshot().notes, [None; TRACKS]);

    // 120 BPM at 48 kHz is 6000 samples per step: stop half way into step 5.
    let frames = 6_000 * 5 + 3_000;
    render_more(&mut engine, frames - 512);
    // Levels are held until read: look now, so that the next look tells of
    // the last block alone.
    let earlier = controls.snapshot();
    assert!(earlier.levels[KICK] > 0.8, "the kick's hits were held");
    render_more(&mut engine, 512);

    let snapshot = controls.snapshot();
    assert!(snapshot.playing);
    assert_eq!(snapshot.step, Some(5));
    assert_eq!(snapshot.bar, 0);
    assert!((snapshot.beat_phase - 0.375).abs() < 1.0e-4);
    assert_eq!(snapshot.frames_rendered, frames as u64);
    assert_eq!(snapshot.block_frames, 512);
    assert!(
        snapshot.peak > 0.05 && snapshot.peak <= 1.0,
        "peak {}",
        snapshot.peak
    );
    // The kick last hit on step 4 and is still ringing out.
    let kick = snapshot.levels[KICK];
    assert!(kick > 0.0 && kick < 0.5, "kick level {kick}");
    assert_eq!(snapshot.voices[KICK], 1);
    // The keys hold a four-note chord from step 0 for six steps.
    assert_eq!(snapshot.voices[KEYS], 4);
    assert_eq!(snapshot.notes[KEYS], Some(64));
    // The lead played on step 5: 57 + 5 * 7 % 12.
    assert_eq!(snapshot.notes[LEAD], Some(68));
    assert_eq!(snapshot.notes[BASS], Some(36));
    assert!(snapshot.levels[LEAD] > 0.01);

    controls.set_playing(false);
    render_more(&mut engine, frames);
    assert_eq!(controls.snapshot().step, None);
    assert!(!controls.snapshot().playing);
}

#[test]
fn a_short_hit_is_reported_however_many_blocks_go_by_before_anyone_looks() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "decay", 0.02);
    make_plain(&controls, LEAD);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let mut block = [[0.0; 2]; 512];
    let mut blocks = |count: usize| {
        for _ in 0..count {
            engine.render(&mut block);
        }
    };
    blocks(4);
    assert_eq!(controls.snapshot().levels, [0.0; TRACKS]);
    assert_eq!(controls.snapshot().peak, 0.0);

    // A hat that is over within three blocks, then a host that mixes another
    // forty before the game reads the state, as a slow frame would.
    controls.note_on(HAT, 60, 127);
    controls.play_note(LEAD, 69, 100, 1);
    blocks(1);
    blocks(40);
    let hat_level = controls.track_param_named(HAT, "level").unwrap();
    let first = controls.snapshot();
    assert_eq!(first.voices[HAT], 0, "the hat itself is long over");
    assert!(
        first.levels[HAT] > hat_level * 0.9,
        "the hit must still be reported: {}",
        first.levels[HAT]
    );
    assert!(
        first.levels[LEAD] > 0.4,
        "and the note: {}",
        first.levels[LEAD]
    );
    assert!(first.peak > 0.1, "and the output peak: {}", first.peak);
    assert_eq!(
        first.levels[KICK], 0.0,
        "a track that did not play stays at zero"
    );

    // Reported once: the next look, with or without new blocks, is silent.
    let second = controls.snapshot();
    assert_eq!(second.levels, [0.0; TRACKS]);
    assert_eq!(second.peak, 0.0);
    blocks(3);
    assert_eq!(controls.snapshot().levels, [0.0; TRACKS]);

    // A sound that is still going is not cleared by being looked at: with
    // no new block in between, the last block's level stands.
    controls.note_on(LEAD, 69, 100);
    blocks(8);
    let held = controls.snapshot().levels[LEAD];
    assert!(held > 0.4);
    assert_eq!(controls.snapshot().levels[LEAD], held);
    assert_eq!(controls.snapshot().levels[LEAD], held);
}

#[test]
fn beat_phase_runs_evenly_through_swung_steps() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    controls.set_global(GlobalParam::Swing, 1.0);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    // 500 samples at a time through two beats: the phase climbs steadily and
    // wraps once, though step 1 starts 2000 samples late.
    let mut wanted = 0.0_f32;
    for block in 1..=96 {
        render_more(&mut engine, 500);
        wanted = (block as f32 * 500.0 / 24_000.0).fract();
        let phase = controls.snapshot().beat_phase;
        assert!(
            (phase - wanted).abs() < 1.0e-4,
            "block {block}: {phase}, wanted {wanted}"
        );
        let step = controls.snapshot().step.unwrap();
        let position = block * 500;
        let expected = if position > 6_000 + 2_000 {
            (position - 1) / 6_000
        } else {
            0
        };
        if (position - 1) % 6_000 >= 2_000 {
            assert_eq!(step, expected, "at {position}");
        }
    }
    assert!(wanted < 0.01);
}

#[test]
fn stopped_engine_is_silent_and_restarts_from_step_zero() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    controls.set_playing(false);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let silence = render_more(&mut engine, 10_000);
    assert!(silence.iter().all(|frame| *frame == [0.0, 0.0]));

    controls.set_playing(true);
    let sound = render_more(&mut engine, 10_000);
    assert!(
        sound[0][0] != 0.0,
        "the first step should sound immediately"
    );

    // A stop and a start between two blocks still starts again from the top.
    controls.set_playing(false);
    controls.set_playing(true);
    render_more(&mut engine, 100);
    assert_eq!(controls.snapshot().step, Some(0));
    assert!(controls.snapshot().beat_phase < 0.01);
}

#[test]
fn stopping_lets_go_of_held_notes() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    controls.set_step_notes(KEYS, 0, &[Note::new(60, 100, 16), Note::new(64, 100, 16)]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 12_000);
    assert_eq!(controls.snapshot().voices[KEYS], 2);
    controls.set_playing(false);
    render_more(&mut engine, 24_000);
    assert_eq!(controls.snapshot().voices[KEYS], 0);
    assert!(
        render_more(&mut engine, 2_400)
            .iter()
            .all(|frame| *frame == [0.0, 0.0])
    );
}

#[test]
fn a_live_note_sounds_until_its_key_comes_up_even_while_stopped() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));

    assert!(controls.note_on(LEAD, 69, 100));
    let held = left(&render_more(&mut engine, 48_000));
    assert!(rms(&held[24_000..]) > 0.2, "a held key keeps sounding");
    assert_eq!(controls.snapshot().notes[LEAD], Some(69));
    assert_eq!(controls.snapshot().voices[LEAD], 1);
    assert_eq!(
        controls.snapshot().step,
        None,
        "the transport is not running"
    );

    assert!(controls.note_off(LEAD, 69));
    let after = left(&render_more(&mut engine, 24_000 + 4_800));
    assert_eq!(controls.snapshot().voices[LEAD], 0);
    assert!(after[24_000..].iter().all(|sample| *sample == 0.0));

    // Drums are hit by a key going down and ignore it coming up.
    assert!(controls.note_on(SNARE, 60, 127));
    assert!(controls.note_off(SNARE, 60));
    assert!(rms(&left(&render_more(&mut engine, 2_400))) > 0.01);
}

#[test]
fn a_live_note_does_not_end_when_the_pattern_plays_the_same_pitch() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    controls.set_step_notes(LEAD, 2, &[Note::new(72, 100, 1)]);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.note_on(LEAD, 60, 100);
    // Past the pattern's own note and its end.
    render_more(&mut engine, 6 * 6_000);
    assert_eq!(
        controls.snapshot().voices[LEAD],
        1,
        "the held key is still down"
    );
    controls.set_playing(false);
    render_more(&mut engine, 6_000);
    assert_eq!(
        controls.snapshot().voices[LEAD],
        1,
        "stopping does not lift it"
    );
    controls.note_off(LEAD, 60);
    render_more(&mut engine, 6_000);
    assert_eq!(controls.snapshot().voices[LEAD], 0);
}

#[test]
fn a_played_note_lets_go_by_itself() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    assert!(controls.play_note(LEAD, 69, 100, 2));
    // Two steps at 120 BPM are 12000 samples; the slow clock ticks every 8.
    let end = voices_end(&controls, LEAD, RATE, 48_000);
    assert!((12_000..12_600).contains(&end), "it rang for {end} samples");

    // A default pluck fades away with nothing retriggering it.
    let controls = Arc::new(Controls::new());
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    controls.play_note(LEAD, 69, 127, 1);
    let first = left(&render_more(&mut engine, 4_800));
    assert!(
        rms(&first) > 0.01,
        "a played note should sound: {}",
        rms(&first)
    );
    let later = left(&render_more(&mut engine, 96_000 * 4));
    let tail = rms(&later[later.len() - 4_800..]);
    assert!(tail < 1.0e-4, "it should have faded out: {tail}");
}

#[test]
fn the_kick_pushes_the_bass_down() {
    const RATE: f32 = 48_000.0;
    // A silent kick still ducks, which isolates the effect on the bass.
    let bass_under = |duck: f32| {
        let controls = Arc::new(Controls::new());
        controls.set_step_notes(KICK, 0, &hit(127));
        controls.set_step_notes(BASS, 0, &[Note::new(33, 127, 1)]);
        set(&controls, KICK, "level", 0.0);
        set(&controls, BASS, "duck", duck);
        controls.set_playing(true);
        rms(&render(&controls, RATE, 3_000))
    };

    let free = bass_under(0.0);
    let ducked = bass_under(1.0);

    assert!(free > 0.02, "the bass should be audible: {free}");
    assert!(
        ducked < free * 0.6,
        "ducking should lower the bass: {free} -> {ducked}"
    );
}

#[test]
fn holding_the_effect_loops_the_next_eighth_note_then_drops_back_in() {
    const RATE: f32 = 48_000.0;
    // 120 BPM: a step is 6000 samples, so the loop starts 12000 long.
    const LOOP: usize = 12_000;
    const BEFORE: usize = 48_000;
    const HELD: usize = LOOP * 3;
    const AFTER: usize = 24_000;
    // Stay clear of the faded edges of each pass and of the crossfades.
    const MARGIN: usize = 1_000;

    let untouched = render(&full_pattern(), RATE, BEFORE + HELD + AFTER);

    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let before = left(&render_more(&mut engine, BEFORE));
    controls.set_global(GlobalParam::Fx, 1.0);
    let held = left(&render_more(&mut engine, HELD));
    assert!(
        controls.snapshot().fx > 0.99,
        "the effect should be fully on"
    );
    controls.set_global(GlobalParam::Fx, 0.0);
    let after = left(&render_more(&mut engine, AFTER));
    assert!(
        controls.snapshot().fx < 0.01,
        "the effect should be fully off"
    );

    assert!(
        before == untouched[..BEFORE],
        "nothing changes before the hold"
    );
    // The first eighth note after the press plays through untouched...
    assert!(
        held[..LOOP] == untouched[BEFORE..BEFORE + LOOP],
        "the first pass is the song itself"
    );
    // ...and every pass after that replays it.
    let source = &untouched[BEFORE + MARGIN..BEFORE + LOOP - MARGIN];
    assert!(rms(source) > 0.02);
    for pass in 1..3 {
        let start = pass * LOOP + MARGIN;
        let replay = &held[start..start + LOOP - 2 * MARGIN];
        let off = largest_difference(source, replay);
        assert!(off < 0.02, "pass {pass} strays from the loop by {off}");
    }
    // It is a different sound from what the song would have played there.
    let live = &untouched[BEFORE + LOOP + MARGIN..BEFORE + 2 * LOOP - MARGIN];
    assert!(largest_difference(live, &held[LOOP + MARGIN..2 * LOOP - MARGIN]) > 0.1);

    // The song carried on underneath, so release lands back in time.
    let expected = &untouched[BEFORE + HELD + MARGIN..];
    let off = largest_difference(expected, &after[MARGIN..]);
    assert!(off < 0.02, "after release the song is off by {off}");
}

#[test]
fn held_loop_gets_shorter_the_longer_it_is_held() {
    const RATE: f32 = 48_000.0;
    const LOOP: usize = 12_000;
    let controls = full_pattern();
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 48_000);
    controls.set_global(GlobalParam::Fx, 1.0);
    // Four passes at an eighth note (the first one live), then it halves to
    // a sixteenth.
    render_more(&mut engine, LOOP * 4);
    let halved = left(&render_more(&mut engine, LOOP));

    let (first, second) = halved.split_at(LOOP / 2);
    let off = largest_difference(&first[500..5_500], &second[500..5_500]);
    assert!(
        off < 0.02,
        "the loop should now repeat every sixteenth: {off}"
    );
}

/// One short snare hit played by hand, and the level in the half second
/// after it has ended.
fn snare_tail(setup: impl Fn(&Controls)) -> (f32, Vec<f32>) {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    set(&controls, SNARE, "noise_decay", 0.05);
    set(&controls, SNARE, "body_decay", 0.05);
    setup(&controls);
    controls.note_on(SNARE, 60, 127);
    let samples = render(&controls, RATE, 48_000 * 30);
    (rms(&samples[9_600..33_600]), samples)
}

#[test]
fn the_reverb_leaves_a_tail_that_fades_to_exact_silence() {
    let (dry, samples) = snare_tail(|_| {});
    assert_eq!(dry, 0.0, "without reverb the hit just ends");
    assert!(peak(&samples) > 0.1);

    let (short, samples) = snare_tail(|controls| {
        set(controls, SNARE, "reverb", 0.5);
        controls.set_global(GlobalParam::ReverbTime, 0.5);
    });
    assert!(short > 1.0e-4, "a reverb send should leave a tail: {short}");
    // Not "very quiet": zero, so nothing is left computing on tiny numbers.
    assert!(samples[48_000 * 10..].iter().all(|sample| *sample == 0.0));

    let (long, _) = snare_tail(|controls| {
        set(controls, SNARE, "reverb", 0.5);
        controls.set_global(GlobalParam::ReverbTime, 4.0);
    });
    assert!(
        long > short * 3.0,
        "a longer reverb rings longer: {short} -> {long}"
    );

    let (off, _) = snare_tail(|controls| {
        set(controls, SNARE, "reverb", 0.5);
        controls.set_global(GlobalParam::ReverbLevel, 0.0);
    });
    assert_eq!(off, 0.0, "the reverb level turns it off");
}

#[test]
fn the_reverb_tail_lasts_about_as_long_as_it_says() {
    // Level one reverb time after the hit against the level just after it:
    // about 60 dB down, give or take the room's own unevenness.
    for seconds in [1.0_f32, 2.5] {
        let (_, samples) = snare_tail(|controls| {
            set(controls, SNARE, "reverb", 1.0);
            controls.set_global(GlobalParam::ReverbTime, seconds);
            controls.set_global(GlobalParam::ReverbDamp, 0.0);
        });
        let start = 9_600;
        let end = start + (seconds * 48_000.0) as usize;
        let early = rms(&samples[start..start + 4_800]);
        let late = rms(&samples[end..end + 4_800]);
        let drop = 20.0 * (early / late).log10();
        assert!(
            (45.0..75.0).contains(&drop),
            "{seconds} s reverb fell {drop} dB in {seconds} s"
        );
    }
}

#[test]
fn the_echo_repeats_a_track_in_time() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    set(&controls, HAT, "echo", 1.0);
    controls.set_global(GlobalParam::EchoTime, 4.0);
    controls.set_global(GlobalParam::EchoFeedback, 0.0);
    controls.set_global(GlobalParam::Length, 64.0);
    controls.set_step_notes(HAT, 0, &hit(127));
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let frames = render_more(&mut engine, 60 * 6_000);
    // The left repeat comes four steps later, the right one eight.
    let right: Vec<f32> = frames.iter().map(|frame| frame[1]).collect();
    assert_eq!(onsets(&left(&frames)), [0, 4 * 6_000]);
    assert_eq!(onsets(&right), [0, 8 * 6_000]);
}

#[test]
fn tape_wobble_bends_the_pitch_without_changing_the_level() {
    const RATE: f32 = 48_000.0;
    let held_note = |wow: f32, flutter: f32| {
        let controls = Arc::new(Controls::new());
        make_plain(&controls, LEAD);
        controls.set_global(GlobalParam::TapeWow, wow);
        controls.set_global(GlobalParam::TapeFlutter, flutter);
        controls.set_global(GlobalParam::Length, 64.0);
        controls.set_step_notes(LEAD, 0, &[Note::new(81, 100, 64)]);
        controls.set_playing(true);
        render(&controls, RATE, 96_000)
    };
    // How far the note strays from 880 Hz, from the spacing of its zero
    // crossings over stretches of 50 ms.
    let pitch_range = |samples: &[f32]| {
        let mut pitches = Vec::new();
        for window in samples[4_800..].chunks(2_400) {
            let mut crossings = Vec::new();
            for index in 1..window.len() {
                if window[index - 1] < 0.0 && window[index] >= 0.0 {
                    let part = -window[index - 1] / (window[index] - window[index - 1]);
                    crossings.push(index as f32 - 1.0 + part);
                }
            }
            let cycles = (crossings.len() - 1) as f32;
            pitches.push(cycles * RATE / (crossings[crossings.len() - 1] - crossings[0]));
        }
        let lowest = pitches.iter().copied().fold(f32::MAX, f32::min);
        let highest = pitches.iter().copied().fold(0.0, f32::max);
        (lowest, highest)
    };

    let steady = held_note(0.0, 0.0);
    let (lowest, highest) = pitch_range(&steady);
    assert!(
        (lowest - 880.0).abs() < 0.5 && (highest - 880.0).abs() < 0.5,
        "{lowest} {highest}"
    );

    let warped = held_note(1.0, 0.0);
    let (lowest, highest) = pitch_range(&warped);
    // About 1 % either way at full wow: a fifth of a semitone.
    assert!(lowest < 876.0 && lowest > 865.0, "lowest {lowest}");
    assert!(highest > 884.0 && highest < 895.0, "highest {highest}");
    let (before, after) = (rms(&steady[4_800..]), rms(&warped[4_800..]));
    assert!(
        (before - after).abs() < before * 0.02,
        "level {before} -> {after}"
    );

    let fluttering = held_note(0.0, 1.0);
    let (lowest, highest) = pitch_range(&fluttering);
    assert!(
        highest - lowest > 2.0 && highest - lowest < 12.0,
        "{lowest} {highest}"
    );
}

#[test]
fn tape_drive_rounds_off_the_loud_parts() {
    const RATE: f32 = 48_000.0;
    let crest = |drive: f32| {
        let controls = full_pattern();
        controls.set_global(GlobalParam::TapeDrive, drive);
        let samples = render(&controls, RATE, 96_000);
        (peak(&samples), rms(&samples))
    };
    let (clean_peak, clean_rms) = crest(0.0);
    let (driven_peak, driven_rms) = crest(1.0);
    assert!(
        driven_peak < clean_peak * 0.85,
        "peak {clean_peak} -> {driven_peak}"
    );
    assert!(
        driven_peak / driven_rms < clean_peak / clean_rms * 0.8,
        "the difference between loud and quiet should shrink"
    );
}

#[test]
fn tape_noise_is_there_even_when_nothing_plays_and_goes_when_turned_off() {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    assert!(
        render_more(&mut engine, 4_800)
            .iter()
            .all(|frame| *frame == [0.0, 0.0])
    );

    controls.set_global(GlobalParam::TapeHiss, 1.0);
    let hiss = render_more(&mut engine, 48_000);
    let level = rms(&left(&hiss[24_000..]));
    assert!(level > 0.003 && level < 0.03, "hiss level {level}");
    assert!(
        hiss.iter().any(|frame| frame[0] != frame[1]),
        "hiss is in stereo"
    );

    controls.set_global(GlobalParam::TapeHiss, 0.0);
    controls.set_global(GlobalParam::TapeCrackle, 1.0);
    let crackle = left(&render_more(&mut engine, 96_000)[48_000..]);
    let pops = peak(&crackle);
    assert!(pops > 0.02 && pops < 0.5, "crackle peak {pops}");
    // Pops, not a steady noise: mostly silence.
    let quiet = crackle.iter().filter(|sample| sample.abs() < 0.001).count();
    assert!(
        quiet > crackle.len() / 2,
        "{quiet} quiet samples of {}",
        crackle.len()
    );

    controls.set_global(GlobalParam::TapeCrackle, 0.0);
    let after = render_more(&mut engine, 48_000);
    assert!(
        after[24_000..].iter().all(|frame| *frame == [0.0, 0.0]),
        "exact silence again"
    );
}

// --- the LFO ---

#[test]
fn an_lfo_locked_to_the_song_chops_the_note_in_time() {
    // A step that is not a whole number of samples: 6819.58...
    const RATE: f32 = 44_100.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, LEAD);
    set(&controls, LEAD, "lfo_shape", 3.0); // square
    set(&controls, LEAD, "lfo_sync", 7.0); // one cycle per eighth note
    set(&controls, LEAD, "lfo_amp", 1.0);
    controls.set_step_notes(LEAD, 0, &[Note::new(69, 100, 16)]);
    controls.set_tempo(97.0);
    controls.set_playing(true);
    let per_step = f64::from(RATE) * 60.0 / 97.0 / 4.0;
    let samples = render(&controls, RATE, (per_step * 16.0) as usize);
    // Loud on every even sixteenth, silent on every odd one.
    for step in 0..16 {
        let from = (step as f64 * per_step) as usize + 600;
        let to = ((step + 1) as f64 * per_step) as usize - 600;
        let level = rms(&samples[from..to]);
        if step % 2 == 0 {
            assert!(level > 0.2, "step {step} should be loud: {level}");
        } else {
            assert!(level < 0.005, "step {step} should be chopped out: {level}");
        }
    }
}

#[test]
fn a_free_lfo_moves_pitch_filter_and_pan() {
    const RATE: f32 = 48_000.0;
    let with = |name: &str, amount: f32| {
        let controls = Arc::new(Controls::new());
        make_plain(&controls, KEYS);
        set(&controls, KEYS, "osc1_shape", 2.0);
        set(&controls, KEYS, "cutoff", 800.0);
        set(&controls, KEYS, "lfo_rate", 4.0);
        set(&controls, KEYS, name, amount);
        controls.set_step_notes(KEYS, 0, &[Note::new(57, 100, 16)]);
        controls.set_playing(true);
        let mut engine = Engine::new(RATE, Arc::clone(&controls));
        render_more(&mut engine, 48_000)
    };
    let still = with("lfo_pitch", 0.0);
    assert!(still.iter().all(|frame| frame[0] == frame[1]));

    let vibrato = with("lfo_pitch", 1.0);
    assert!(largest_difference(&left(&still), &left(&vibrato)) > 0.1);

    // The filter opens and closes four times a second: the brightness of
    // eighth-of-a-second stretches goes up and down.
    let wah = left(&with("lfo_filter", 2.0));
    let brightness: Vec<f32> = wah[..42_000]
        .chunks(6_000)
        .map(|window| high_frequency_share(&window[..1_024], RATE, 1_500.0))
        .collect();
    let brightest = brightness.iter().copied().fold(0.0, f32::max);
    let dullest = brightness.iter().copied().fold(1.0, f32::min);
    assert!(brightest > dullest * 5.0, "{brightness:?}");

    // Panning moves the sound from side to side: each side takes the lead
    // in turn.
    let panned = with("lfo_pan", 1.0);
    let mut leads = [0, 0];
    for window in panned.chunks(3_000) {
        let right: Vec<f32> = window.iter().map(|frame| frame[1]).collect();
        let (left_level, right_level) = (rms(&left(window)), rms(&right));
        if left_level > right_level * 2.0 {
            leads[0] += 1;
        } else if right_level > left_level * 2.0 {
            leads[1] += 1;
        }
    }
    assert!(leads[0] >= 3 && leads[1] >= 3, "{leads:?}");
}

// --- the struck partial and stereo width ---

#[test]
fn the_tine_rings_above_the_note_and_dies_away_first() {
    const RATE: f32 = 48_000.0;
    let note = |tine: f32, velocity: u8| {
        let controls = Arc::new(Controls::new());
        make_plain(&controls, KEYS);
        set(&controls, KEYS, "vel_tone", 1.0);
        set(&controls, KEYS, "tine", tine);
        set(&controls, KEYS, "tine_semi", 36.0);
        set(&controls, KEYS, "tine_decay", 0.3);
        controls.set_step_notes(KEYS, 0, &[Note::new(57, velocity, 16)]);
        controls.set_playing(true);
        render(&controls, RATE, 48_000)
    };
    // Three octaves above A3 (220 Hz) is 1760 Hz.
    let partial =
        |samples: &[f32], from: usize| tone_level(&samples[from..from + 4_800], RATE, 1_760.0);
    let body = |samples: &[f32], from: usize| tone_level(&samples[from..from + 4_800], RATE, 220.0);

    let plain = note(0.0, 127);
    assert!(partial(&plain, 480) < 1.0e-3, "no tine, no partial");

    let struck = note(0.5, 127);
    let (early, late) = (partial(&struck, 480), partial(&struck, 28_800));
    assert!(early > 0.02, "the tine should ring at first: {early}");
    assert!(
        late < early / 50.0,
        "and be gone while the note holds: {early} -> {late}"
    );
    let held = body(&struck, 28_800);
    assert!(held > 0.2, "the note itself is still there: {held}");
    assert!(
        (held - body(&plain, 28_800)).abs() < 0.01,
        "and unchanged by it"
    );

    // Like the rest of the voice, it is brighter when struck harder.
    let soft = partial(&note(0.5, 50), 480);
    assert!(
        soft < early * 0.6,
        "a soft note has less of it: {soft} vs {early}"
    );

    // A note too high for its tine to fit under the sample rate's limit
    // plays without it rather than with a wrong one.
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    set(&controls, KEYS, "tine", 1.0);
    set(&controls, KEYS, "tine_semi", 60.0);
    controls.set_step_notes(KEYS, 0, &[Note::new(96, 100, 4)]);
    controls.set_playing(true);
    let high = render(&controls, RATE, 9_600);
    set(&controls, KEYS, "tine", 0.0);
    assert!(high == render(&controls, RATE, 9_600));
}

/// A chord on the keys, with a plain sound, for looking at left and right.
fn chord_sides(setup: impl Fn(&Controls), pitches: &[u8]) -> (Vec<f32>, Vec<f32>) {
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    setup(&controls);
    let chord: Vec<Note> = pitches
        .iter()
        .map(|pitch| Note::new(*pitch, 100, 16))
        .collect();
    controls.set_step_notes(KEYS, 0, &chord);
    controls.set_playing(true);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let frames = render_more(&mut engine, 48_000);
    (left(&frames), frames.iter().map(|frame| frame[1]).collect())
}

/// How alike two signals are: 1 the same, 0 unrelated.
fn alike(a: &[f32], b: &[f32]) -> f32 {
    let dot: f32 = a.iter().zip(b).map(|(a, b)| a * b).sum();
    dot / (rms(a) * rms(b) * a.len() as f32)
}

#[test]
fn spread_places_the_notes_of_a_chord_apart() {
    const RATE: f32 = 48_000.0;
    let chord = [48, 55, 60, 64];
    let (left_side, right_side) = chord_sides(|_| {}, &chord);
    assert!(
        left_side == right_side,
        "without spread a chord is in the middle"
    );

    let (left_side, right_side) =
        chord_sides(|controls| set(controls, KEYS, "spread", 1.0), &chord);
    let likeness = alike(&left_side[4_800..], &right_side[4_800..]);
    assert!(
        likeness < 0.6,
        "a spread chord differs from side to side: {likeness}"
    );
    // The first note stays in the middle, the second goes left, the third
    // right.
    let level = |side: &[f32], pitch: u8| tone_level(&side[4_800..], RATE, note_hz(pitch));
    let middle = (level(&left_side, 48), level(&right_side, 48));
    assert!((middle.0 - middle.1).abs() < middle.0 * 0.1, "{middle:?}");
    assert!(level(&left_side, 55) > level(&right_side, 55) * 10.0);
    assert!(level(&right_side, 60) > level(&left_side, 60) * 10.0);
    // Nothing is lost: the two sides together are as loud as before.
    let (plain, _) = chord_sides(|_| {}, &chord);
    let power = |side: &[f32]| rms(&side[4_800..]).powi(2);
    let ratio = (power(&left_side) + power(&right_side)) / (2.0 * power(&plain));
    assert!((0.7..1.3).contains(&ratio), "loudness changed by {ratio}");

    // A line of single notes is not thrown to one side.
    let (left_side, right_side) = chord_sides(|controls| set(controls, KEYS, "spread", 1.0), &[60]);
    assert!(left_side == right_side);
}

#[test]
fn chorus_widens_a_single_note_and_is_exact_when_off() {
    // A saw: a pure sine can cancel against its own delayed copy.
    let (plain_left, plain_right) =
        chord_sides(|controls| set(controls, KEYS, "osc1_shape", 2.0), &[57]);
    assert!(plain_left == plain_right);

    let chorused = |amount: f32| {
        chord_sides(
            |controls| {
                set(controls, KEYS, "osc1_shape", 2.0);
                set(controls, KEYS, "chorus", amount);
                set(controls, KEYS, "chorus_rate", 1.5);
            },
            &[57],
        )
    };
    let (left_side, right_side) = chorused(1.0);
    let likeness = alike(&left_side[9_600..], &right_side[9_600..]);
    assert!(
        likeness < 0.95,
        "chorus should differ from side to side: {likeness}"
    );
    let (before, after) = (rms(&plain_left[9_600..]), rms(&left_side[9_600..]));
    assert!(
        (after / before - 1.0).abs() < 0.35,
        "level {before} -> {after}"
    );

    // Turned up and then off again, the sound is the plain one once more,
    // sample for sample.
    const RATE: f32 = 48_000.0;
    let controls = Arc::new(Controls::new());
    make_plain(&controls, KEYS);
    set(&controls, KEYS, "chorus", 1.0);
    controls.note_on(KEYS, 57, 100);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 24_000);
    set(&controls, KEYS, "chorus", 0.0);
    render_more(&mut engine, 48_000);
    let after = render_more(&mut engine, 4_800);
    assert!(after.iter().all(|frame| frame[0] == frame[1]));
    assert!(peak(&left(&after)) > 0.2);
}

// --- robustness ---

#[test]
fn output_stays_finite_and_in_range_with_everything_turned_up() {
    const RATE: f32 = 44_100.0;
    for extreme in ["max", "min"] {
        let controls = full_pattern();
        for param in GlobalParam::ALL {
            let spec = param.spec();
            controls.set_global(*param, if extreme == "max" { spec.max } else { spec.min });
        }
        for (track, info) in TRACK_TABLE.iter().enumerate() {
            for (index, spec) in info.kind.specs().iter().enumerate() {
                let value = if extreme == "max" { spec.max } else { spec.min };
                controls.set_track_param(track, index, value);
            }
        }
        controls.set_global(GlobalParam::Length, 16.0);
        controls.set_global(GlobalParam::Fx, 0.0);
        controls.set_tempo(120.0);
        // The laptop's effects at their extremes stop the tape or take the
        // music away, by design: they have their own test of everything
        // held at once (tests/deck.rs).
        for param in [
            GlobalParam::Lows,
            GlobalParam::Highs,
            GlobalParam::Crush,
            GlobalParam::Gate,
            GlobalParam::Throw,
            GlobalParam::Freeze,
            GlobalParam::Rewind,
            GlobalParam::Slow,
            GlobalParam::Stop,
        ] {
            controls.set_global(param, 0.0);
        }
        // So do the stage mixer's faders and mutes; its filters and sends
        // stay where the extreme puts them.
        for strip in 0..STRIPS.len() {
            controls.set_global(GlobalParam::ALL[strip_param(strip, 0)], 1.0);
            controls.set_global(GlobalParam::ALL[strip_param(strip, 1)], 0.0);
        }
        // And the right side of the stage is heard, which the full pattern
        // plays.
        controls.set_global(GlobalParam::Side, 1.0);
        if extreme == "min" {
            // Everything at its minimum is silence; bring the faders up to
            // hear the rest of the minimums.
            controls.set_global(GlobalParam::Volume, 1.0);
            for track in 0..TRACKS {
                set(&controls, track, "level", 1.0);
            }
        }
        let mut engine = Engine::new(RATE, Arc::clone(&controls));

        // Sweep the filter and jab the effect while everything is extreme.
        let mut loudest = 0.0_f32;
        for block in 0..400 {
            let sweep = (block as f32 / 40.0).sin() * 0.5 + 0.5;
            controls.set_global(GlobalParam::Cutoff, 60.0 * 300.0_f32.powf(sweep));
            controls.set_global(GlobalParam::Fx, if block % 50 > 35 { 1.0 } else { 0.0 });
            if block % 20 == 0 {
                controls.note_on(LEAD, 30 + (block % 60) as u8, 127);
            }
            for frame in render_more(&mut engine, 512) {
                for sample in frame {
                    assert!(
                        sample.is_finite(),
                        "{extreme}: block {block} produced {sample}"
                    );
                    loudest = loudest.max(sample.abs());
                }
            }
        }
        assert!(loudest <= 1.0, "{extreme}: peak {loudest}");
        assert!(loudest > 0.05, "{extreme}: it should make sound: {loudest}");
    }
}

#[test]
fn a_song_fades_to_exact_silence_after_it_stops() {
    const RATE: f32 = 48_000.0;
    let controls = full_pattern();
    controls.set_global(GlobalParam::TapeWow, 0.5);
    controls.set_global(GlobalParam::TapeDrive, 0.5);
    for track in 0..TRACKS {
        set(&controls, track, "reverb", 0.4);
        set(&controls, track, "echo", 0.4);
    }
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    render_more(&mut engine, 96_000);
    controls.set_playing(false);
    // Echoes and reverb ring out, and then there is nothing at all.
    let tail = render_more(&mut engine, 48_000 * 40);
    assert!(tail[..24_000].iter().any(|frame| frame[0] != 0.0));
    assert!(tail[48_000 * 39..].iter().all(|frame| *frame == [0.0, 0.0]));
}

#[test]
fn a_pattern_edit_is_heard_the_next_time_round() {
    const RATE: f32 = 48_000.0;
    let controls = hat_only(120.0);
    // Short enough to leave silence between hits two steps apart.
    set(&controls, HAT, "decay", 0.02);
    let mut engine = Engine::new(RATE, Arc::clone(&controls));
    let first = onsets(&left(&render_more(&mut engine, 16 * 6_000)));
    assert_eq!(first.len(), 4);
    controls.set_step_notes(HAT, 4, &[]);
    controls.set_step_notes(HAT, 6, &hit(127));
    controls.clear_track(KICK);
    let second = onsets(&left(&render_more(&mut engine, 16 * 6_000)));
    assert_eq!(second, [0, 6 * 6_000, 8 * 6_000, 12 * 6_000]);
    controls.clear_track(HAT);
    assert!(
        render_more(&mut engine, MAX_STEPS * 6_000)[6_000..]
            .iter()
            .all(|frame| frame[0] == 0.0)
    );
}
