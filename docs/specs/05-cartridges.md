# Iteration 5: cartridges (using the things found in the wild)

Started 2026-11-26 on the user's word ("yea good to start"), while iteration 4 waits for their playtest. The brainstorm notes come first, as they were written; the work packages, and what was decided to write them, are at the end ("Work packages"). The open points are decided by whoever builds them and reported, not asked.

## The idea, in the user's words

Whatever the game outside the party becomes, "you come back to the party with stuff to use: MIDI patterns you can plug in an instrument and get a nice sound, maybe a drum loop or a sick bass line, you might come back with some instrument, a sick bass with a NES sound, a crazy lead synth, a cool arpeggio to plug in the keys, whatever: tools." "This stuff is dead easy, anyone that has no idea of music theory can use it."

"Some players would have huge libraries of presets and things they can plug in to make their party music, and they will need to explore the world and get nice premade stuff to plug in, and real DJs and producers can open the game and make the sickest song just by using the instruments from level 1, because they can build all that for real, the sound design, the midi, the inputs, the effects, everything."

Design it for a player who knows music, like the user. The sidekick that helps players who do not is left out.

## Decided by the user

- **A found thing is a cartridge: a real object in the world** that you carry and plug into an instrument. "Everything is a real world object thing."
- **It pours in.** "You put the cartridge, every knob, setting, note, pattern, bar whatever is overridden by the cartridge when you put it in the instrument." After that the instrument is simply in that state: you play it and change it as always, and you can take the cartridge out again and put it away.
- **A cartridge is written once.** "Once you write it, that cartridge is that forever." Found cartridges come already written.
- **Empty cartridges are infinite.** Plug an empty one into an instrument and save: it now holds what the instrument was doing, and "that cartridge is yours forever".
- **You name them.** "Sick funky bass line", "INSANE SAW BASS AND SUB BASS DROP".
- **A library** where you store and organise them, and grow your collection.
- **A cartridge holds what its instrument can hold** (answered 2026-11-26): "knob values, and 1 to 4 or 6 bars or whatever an instrument can hold. The cartridge will store what the instrument can do". Instruments will grow more complex ("imagine our own Serum version with wavetables, a sick hardware and screen with the waves dancing like in Serum"), and their cartridges grow with them. So a cartridge belongs to a kind of instrument.
- **Instruments make loops, the laptop makes the song.** "In the instrument you can build loops of a few bars. Then you need to go to the laptop and build the song from those patterns." The laptop is not part of this iteration unless the user says so.
- This is what joins the two kinds of player: the deep instruments stay deep, and a cartridge makes them idiot-proof for someone with no theory.

The user's walk-through: you find a drum and bass drum pattern and a chord progression in the wild. You plug them into the drum machine and the keyboard, and it already sounds great. You take the cartridges out and store them in your collection. You take two empty cartridges, plug them in, change the patterns a bit, save, name the new ones "My sick drum & bass pattern", and store those too.

## What this iteration must deliver (the user, 2026-11-26, last word before it starts)

"I'll judge that iteration by how good it feels to use cartridges, and I want to build a small simple song with the rack and apply some effects and look at the party vibing to the song I made."

- **Cartridges that feel good to use**, as objects (see below).
- **Real content.** "Create a few nice cartridges that could be in the final game, some nice basslines, some nice drum patterns, leads, chord progressions, etc, if you need to upgrade the engine a bit to do it, do it. Let's keep only 2 main genres for cartridges for now: chill lofi, and house/deep house so we can test the feature properly by building a few nice songs."
- **The rack, enough to build a small simple song** from cartridges.
- **The laptop: whole-song effects in real time, while you see the party.** "We will need the laptop gear for the full song real time effects, right now only usable from the groovebox and take the full screen, you want to see the full party while applying effects, so a small laptop you can press some keys and get some crazy effects on the sound and the party at the same time, I love the glitchy shader we have now, we need more of those." So the laptop is the effects desk: a small object, a view of the whole room, keys that each fire an effect on the sound and a matching one on the picture. More effects of both kinds are wanted (earlier the user named slowdowns, only bass frequencies, only high frequencies).

So the rack and the laptop are part of this iteration, in a first simple form, not a later one.

## The rack, and duplicating instruments (the user, later the same day)

- **You can always duplicate an instrument.** "Is a power this character has, you can instantiate another instrument of the same kind in a funny way, so you can just add more and more keyboards (or drum machines or synths or whatever) which at the end of the day are just patterns and tracks without real limit... you can always listen to them alone or together with a different instrument."
- **The song is cartridges in a rack.** "To create a song you have to actually store everything as cartridges and plug them somewhere, and then you can arrange them, so when the song is playing you see the cartridges lighting up in some kind of rack where the whole song is composed with actual objects you can look at how it highlights what's playing and the whole song is just playing patterns on top of the other at different moments."
- **Live on top.** "You can always play any instrument on top like playing live, or making FX over the whole song like slowdowns, only bass frequencies, only high frequencies, you know typical live set DJ style."

- **Several of each instrument lie around the room**, instead of the player spawning them (the user's later thought: "maybe just having a few keyboards and a few drum machines laying around, and a few of every instrument is even better than magically spawning instruments").
- **Physical first, shortcuts later.** "We will need shortcuts for a lot of things, but I don't care about that now, I want to play with the wackiness of doing everything hard and physical and real world interactions and then replace only what's not fun, what's fun about that wacky way of building music stays." So do not add menus or shortcuts to save the player steps in a first pass.
- **Go-ahead:** "I think we have a good shared vision, you are good to run the first iteration of this when the time comes (while I playtest the characters) so you can give me a good enough iteration to iterate later with real feedback." Open points below are to be decided by whoever builds it and reported, not asked.

What this asks of the engine, which today has exactly eleven tracks and one pattern each: tracks without a fixed count, patterns that change on the bar, and whole-song effects (the master filter exists; a slowdown does not). The rack is where the song is arranged; the laptop is the effects desk (see above).

Not settled: how a rack shows time; what you hear from an instrument while the rack is playing the same part.

## Agreed in the brainstorm ("agree with pretty much all, that would be a great first iteration to grow from")

- You carry a cartridge the Big Walk way and slam it into a slot on the instrument.
- Lift it over your head and it quietly plays what it is, in time with the loop, so you hear it before plugging it in.
- You can read it by looking: shape for the kind of thing, colour for where it goes.
- It knows where it goes. No menus.
- The collection is physical: objects in the room, with real physics.
- With no outside world yet, a sandbox control drops random found cartridges into the room.
- Random finds must sound good together: patterns follow the song's key (stored as steps of the scale), and bass lines and arpeggios follow the chords. With pouring, that fitting happens at the moment of plugging in; afterwards they are plain notes.

## Open

- **The keyboard holds three parts today** (bass, keys, lead). If a cartridge is the whole instrument, plugging a bass line into it replaces the chords too. Proposed: one instrument, one part. The same keyboard object stands in the room three times, one for each track, so a bass cartridge goes into the bass keyboard. That also matches "infinite gear" and later instruments such as a wavetable synth.
- **Cartridges as the laptop's building blocks** (an idea, for when the laptop is designed): a section of the song is which cartridge is in which instrument.
- **Tempo and swing.** Proposed: they travel with a drum machine cartridge, because those knobs are on the drum machine.
- **The arpeggio:** a fixed pattern, or a tool that arpeggiates whatever chord is playing.
- **Effects as cartridges** (the user's "bosses give you sick fx"): where they plug in.
- What the library is as an object, and how typing a name works at a piece of hardware.
- The content itself: who writes the first found cartridges (chord progressions with rich voicings, bass lines, drum loops, sounds), and how they are judged, since agents cannot hear.

## The studio (the user, 2026-11-26, when the iteration started)

"We might need a way to hear the cartridge without hearing the party music, maybe where the shelf with cartridges is, is a silent room I can use to listen all this presets and sounds and lines, maybe I even have a few instruments there to play them, modify them, save new ones, etc, and I can leave the silent room and go to the party and actually put it in a instrument and make it sound in the party or put it in the rack, the silent room could be a place where I can see the party through a glass, like a recording studio where I can chill and compose, and prepare things to bring to the party you know?"

So the library of cartridges lives in a studio: a quiet room next to the party with a window onto it, its own instruments and its own song, where you listen, change and save; and you carry what you made out through the door to the party.

## Work packages

### Decided to write them (the lead, 2026-11-26; each is the user's to overturn)

- **One instrument, one part, in the party.** The party gets a keyboard for each synth track (bass, keys, lead) next to the drum machine, which is exactly the engine's eleven tracks. Several instruments of the same kind playing together (two drum machines) needs the engine to grow tracks, and waits for the next round: it is not needed to build a small song from cartridges.
- **Two songs at once: the party's and the studio's.** Each has its own engine, tempo and transport. The party keeps playing (the crowd keeps dancing behind the glass) while the studio plays something else; you hear only the one you are in. `Music` stays the party's.
- **Each instrument has its own length.** A one-bar drum loop and a four-bar chord progression play together, each looping its own bars from the top of the song. Without this, plugging in a one-bar cartridge would cut the song to one bar.
- **Tempo and swing travel with a drum machine cartridge**, because those knobs are on the drum machine.
- **An arpeggio is a pattern of notes** for now (content); a tool that arpeggiates whatever chord plays is later.
- **Effects as cartridges** wait: the laptop has its effects on keys this time.
- **The rack plays a song by pouring.** At the start of each section it pours that section's cartridges into the party's instruments exactly on the bar line, so an instrument always shows what is playing and you can play on top; what you change lasts until the rack moves on.

### Order

Four packages first, in parallel, each in its own worktree: **A** (engine), **B** (cartridges as data, and the content), **C** (the studio), **D** (the laptop). Then **E** (cartridges as objects), which stands on A, B and C. Then **F** (the rack), on E.

Territory, so parallel packages do not collide. A owns `audio/core/src/engine.rs` (the sequencer), `audio/godot/`, and `src/music/music.gd`, `song.gd`, `track.gd`. B owns new files in `src/music/`, `cartridges/`, `tools/make_cartridges.py`, and the synth and drum voices (`synth.rs`, `drums.rs`) and `patches/`, `kits/` if the content needs better sounds. C owns `src/studio/` (new), the move of the instruments from `Music` to a player of their own in `src/gear/`, and the smallest possible change to `src/room/` for a door and a window; it keeps its edits to `music.gd` few and lists them. D owns `src/gear/laptop/` (new), the master effects in the engine (a new file beside `fx.rs`, a line each in `params.rs` and in the mix), and new full-screen effects. Everyone keeps edits to `CLAUDE.md`, this spec and the roadmap small and lists them.

### A. The engine: own lengths, changing on the bar, following another clock

- [ ] Each track has its own pattern length (1 to 4 bars), looping from the top of the song. The song's length is the longest. `Music` sets it per track; setting the old song-wide length sets every track, so the instruments' `LENGTH` keeps working as it does.
- [ ] A track can be handed its next pattern and its next sound (notes and every parameter) to take over exactly on a given bar line, to the sample. The rack and pouring use this; `Music` offers it.
- [ ] An engine can follow another's clock: same tempo, same place in the bar, never drifting. This is for a cartridge heard over the loop before it is plugged in. Two or three engines playing at once must cost little; measure it.
- [ ] `tools/render.sh` can render a song whose parts change on bar lines (a list of sections), so a song made from cartridges can be heard offline.
- [ ] The binding's API, the game-side interface and "As built" written down; tests in Rust and through `Music`.

### B. Cartridges as data, and the first ones

- [x] A cartridge is a file: what it is for (the drum machine, or a synth part: bass, keys, lead), its name, its author ("found" or the player), and everything that instrument holds: notes, its length in bars, every knob, its patch or kit, and for drums the tempo and swing. Notes are kept as steps of the scale from the key's root, so a found pattern fits the song it is poured into; a chord progression keeps its voicings.
- [x] Pouring: a cartridge into an instrument's tracks, through `Music`, and every setting it holds replaces the instrument's. Capturing: an instrument's tracks into a new cartridge. Kept in one place, so that pointing it at the studio's song later is a one-line change.
- [x] Found cartridges ship in `cartridges/`, made by `tools/make_cartridges.py` the way `make_songs.py` makes songs; the player's go to `user://cartridges/`.
- [x] The content: chill lo-fi and house / deep house only. For each genre, several drum patterns, bass lines, chord progressions with rich voicings, leads, arpeggios, written to sound good together. The user: "a few nice cartridges that could be in the final game". Upgrade the sounds if they need it. Judged by renders (`tools/render.sh`): for each genre, a song made only of cartridges, and renders of each cartridge alone and together with others.
- [x] Random finds: a function that picks found cartridges to drop in the room, so that what comes out plays well together.

#### As built by package B

Cartridges as data, the 37 found ones, the sounds they needed and one engine feature (a glide). Nothing in the room yet: package E makes them objects. Nobody has heard any of it.

**The file.** JSON, one per cartridge, written once (no format for changing one). Found ones are in `cartridges/<genre>/<kind>-<name>.json`, the player's go flat into `user://cartridges/`.

```json
{
  "format": 1,
  "for": "bass",
  "name": "Walking home bass",
  "author": "found",
  "genre": "lofi",
  "bars": 4,
  "key": {"root": 0, "scale": "major"},
  "changes": "ii9 | V13 | Imaj9 | vi9",
  "tracks": {
    "bass": {
      "patch": "Mellow bass",
      "params": {"level": 0.3, "pan": 0, "...": "every parameter of the track"},
      "notes": [[0, 1, 2, 0, 104, 5], [7, 1, 2, 0, 64, 1, 80], [12, 5, 1, 0, 84, 2], [14, 4, 1, 1, 80, 2]]
    }
  }
}
```

- `for` is `drums`, `bass`, `keys` or `lead`. `author` is `found` or the player (`player` until E asks for a name). `genre` is a free tag (`lofi`, `house`). `bars` is 1 to 4.
- `tracks` holds every track of the instrument by id: the eight drums for a drum cartridge, its own track for a synth part. Each has its sound's name (`patch`, a label) and **every parameter** of the track by name, the mix and feel ones too (level, pan, sends, duck, vel_amp, mute, swing, offset), in the engine's order.
- A drum hit is `[step, velocity]`, a melodic note `[step, degree, octave, offset, velocity, length]`; both go on with chance, nudge and repeat as far as the last that is not its default, as in song files. In the example, D2 on the one, a ghost D2 with a chance of 80, A1, and G sharp 1 (degree 4, G, plus one: the chromatic step into the G13).
- A drum cartridge also has `kit` (a label) and `params`: the song's knobs that are on the drum machine, `tempo`, `swing`, `fill_length`, `roll_rate`.
- A melodic cartridge also has `key`, the key it was written in, and `changes`, the chords it was written over (below).

**Steps of the scale.** A melodic note is a `degree` of the cartridge's scale (0 is the root), the `octave` of the scale's root it counts from (octave 4 starts on the root between C4 and B4; in A minor, A1 is degree 0 of octave 1 and G2 degree 6 of octave 1), and an `offset` in semitones for a note outside the scale: the degree is the scale note at or below the pitch, so the offset is 0 in the key and 1 or 2 outside it (a blue note, a chromatic approach). Reading is lenient: a degree past the scale counts on into the next octave, an offset may be negative.

**Fitting into a key** (`Cartridge.shift_to`). A cartridge is moved whole, never re-voiced: every interval of every chord stays as written, out-of-key notes included. It moves so that its notes become the song's notes:

- the same scale moves root to root (A minor into C minor: up 3);
- another mode of the same notes does not move (A minor into C major, D dorian into A minor: not at all);
- any other key: to the mode of the song's notes it was written in (A minor into E dorian: up 2, to B minor, whose notes are E dorian's; into A major: down 3, to F sharp minor);
- harmonic minor counts as minor and a pentatonic as the scale it comes from, so a few notes can fall outside the highlighted key there; nothing is forced.

It goes the shorter way, 5 down to 6 up, so a bass stays in the bass. Decided this way, and the user's to overturn, because remapping degrees into another mode changes chord qualities (the ii9 of C major in C minor is a half-diminished chord with a flat ninth), while moving whole keeps what the writer voiced and still lands every note in the song's key. The cost: a minor progression poured into a major song plays as its relative minor (vi, not i). The stored degrees make the other rule possible later.

**How a bass line knows its chords.** Each genre is written in one key over named progressions, and every melodic cartridge says in `changes` which one (in degrees of its key, a bar at a time). Random finds give the bass, the chords and the lead the same changes; pouring does not care. A part with empty changes (the Dub bell) fits over anything in its genre.

| Genre | Key | Changes | Chords |
|---|---|---|---|
| lofi | C major | `ii9 \| V13 \| Imaj9 \| vi9` ("Sunday") | Dm9, G13, Cmaj9, Am9 |
| lofi | C major | `IVmaj9 \| III7 \| vi9 \| v9 I13` ("Two cups") | Fmaj9, E7#9b13, Am9, Gm9 C13 |
| house | A minor | `i9 \| VImaj9` ("Deep two", 2 bars) | Am9, Fmaj9 |
| house | A minor | `i9 \| VImaj9 \| iv9 \| VII6/9` ("Top four") | Am9, Fmaj9, Dm9, G6/9 |

The house progressions share their first two bars and were chosen so that a bass line for one sits under the other (a D under Am9 is Dm11, an F under G6/9 is Fmaj13#11, and the other way round Dm9/A and Fmaj9/G): within house any bass goes with any chords, more or less. The two lo-fi progressions do not mix (G under E7 clashes), so in lo-fi the changes matter. The lo-fi key and progression are those of the game's boot song, so lo-fi cartridges fit what is already playing.

**Pouring and capturing** (`CartridgeSlot`). Every call to `Music` for cartridges is in `src/music/cartridge_slot.gd`, through its `music`: `CartridgeSlot.new()` is the party's, `CartridgeSlot.new(other_player)` another song's.

- `pour(cartridge, into = -1) -> bool`: into the eight drums, or the synth track of the cartridge's kind (or the synth track `into`: an arpeggio can go into the keys). The tracks' old notes go; every parameter is set (the sound as a patch, so the track takes its name, then pan, duck, mute, swing and offset), a parameter the cartridge does not list back to the track's default; a drum cartridge sets tempo, swing, fill length, roll rate and the song's kit label. Notes are fitted to the song's key. Nothing else changes. False, changing nothing, if it does not go there. `warnings` lists parameters the engine does not have.
- `capture(kind, title, author = "player", genre = "", from = -1) -> Cartridge`: the drums (with the song's knobs and kit label) or one synth track, in the song's key (which it records), out-of-key notes as offsets. A pour then a capture gives the same cartridge back.
- **The length, a stand-in until each track has its own** (package A): a cartridge shorter than the song is written over and over to fill it, one longer makes the song longer (repeating what the other tracks had), which plays as tracks of their own length would; a capture takes the fewest whole bars that repeat through the song. It is three small functions at the bottom of `cartridge_slot.gd` (`_make_room`, `_starts`, `_loop_bars`), commented with what each becomes.

**The classes.** `Cartridge` (`src/music/cartridge.gd`) is data: `name`, `kind`, `author`, `genre`, `bars`, `key`, `changes`, `kit`, `song_params`, `parts` (a `Cartridge.Part` per track id: `patch`, `params`, `notes` as `Note`s with real pitches in the cartridge's key), `path`, `warnings`; `fitted(id, song_key)`, `shift_to(from, to)`, `as_degree(pitch, key)`, `from_degree(...)`, `steps()`, `is_drums()`, `copy()`, `same_as(other)`; files: `load_file`, `save_file`, `from_json`, `to_json` (lenient reading, warnings as `Song` does); `library(dirs = [FOUND_DIR, USER_DIR])` reads every file in those folders and the folders in them **every time it is called** (keep the list); `found()`; `free_path(title, dir = USER_DIR)` for a new file of the player's. `CartridgeFinds.pick(from, count, rng, genre = "")` (`src/music/cartridge_finds.gd`) is the random finds: one genre (chosen at random, weighted by how many it has, unless given), one set of changes for the melodic parts, the kinds in turn (drums, bass, keys, lead, and round again), no cartridge twice while others of its kind are left.

**The engine: a glide.** One synth parameter, `glide` (osc group, 0 to 1 s, default 0), in `synth.rs`: a note that starts while another is still held, at another pitch, takes over that note's voice and slides to its own pitch, without a new attack (a legato line, as on a mono synth: tie a note into the next in the pattern to slide). Notes that start together never slide, so a chord with glide up plays as a chord. Two cartridges use it (Two cups bass, Rubber band bass) and the Breathy flute patch has a little. Tested in `audio/core/tests/offline.rs`. Every synth patch and song lists it (0); the songs changed by that line only.

**New sounds.** Synth: Mellow bass (a saw under a triangle, kept low, a soft pluck of harmonics), Felt keys (a darker electric piano with a stereo tremolo), Kalimba, Late vibes (a vibraphone with its motor tremolo), Breathy flute, Organ bass (an M1-like organ bass: a sine and its octave bending it into odd harmonics, a drawbar click), Deep stab (two saws, closing filter, chorus), Velvet keys (a brighter electric piano), House organ, Marimba, Dub bell. Drums: Tape kick, Brushed snare, Tape hat; Deep kick, Deep clap, Crisp hat, Ride. Kits: **Tape** (lo-fi, darker than Dusty) and **Deep** (house: Deep kick, Rim, Deep clap, Crisp hat, Tight open hat, Punchy tom, Shaker, Ride).

**The cartridges.** Lo-fi, 72 to 88 BPM, swung:

| Kind | Name | Bars | What it is |
|---|---|---|---|
| drums | Dusty Sunday breaks | 2 | 82 BPM, swing 0.55. Boom bap: a kick that skips, a lazy snare (offset), hats leaning on the beats with ghosts that come and go, an open hat into the turnaround |
| drums | Rainy sidestick | 2 | 74, 0.6. A rim on the backbeat, a shaker shuffling under it, the kick only where it must be |
| drums | Late bus home | 4 | 86, 0.45, Tape kit. Busier kicks, ghost snares, a clap under the snare, hat ratchets, a drag into the turnaround |
| drums | Coffee shop ride | 2 | 78, 0.6. Jazz on a record: a ride whose skip notes sit on the triplet, cross-stick on 2 and 4, hat foot, feathered kick |
| drums | Tape loop no. 1 | 1 | 88, 0.5, Tape kit. One plain bar to build on |
| keys | Sunday morning Rhodes | 4 | Sunday. Rootless voicings round middle C, voice-led, every chord pushed an eighth early, ghost restrikes left to chance, strummed |
| keys | Rainy window | 4 | Sunday. Five-note voicings stacked in fourths, rolled slowly, left to ring on Felt keys |
| keys | Lazy Charleston comp | 4 | Sunday. Short stabs in a Charleston, upper-structure voicings, a bouncier contrast |
| keys | Two cups of tea | 4 | Two cups. The top note held on G through Fmaj9, E7#9b13 and Am9, then Gm9 to C13 moving one note |
| keys | Velvet two cups pad | 4 | Two cups. The same changes as a slow pad |
| bass | Walking home bass | 4 | Sunday. Roots, a ghost before beat 3, a chromatic or leading-tone step into every chord |
| bass | Deep sigh | 4 | Sunday. Few notes, held, room between them |
| bass | Two cups bass | 4 | Two cups. Funky: octave pops, the third of E7, ties that slide (glide) into G and C |
| bass | Two cups, low and slow | 4 | Two cups. Long low roots for under a busy top |
| lead | Kalimba drops | 4 | Sunday. The chords picked out in eighths, a few notes left to chance |
| lead | Sleepy flute | 4 | Sunday. A tune up to the ninth and down to the seventh that falls onto the next chord's third, sliding on two ties |
| lead | Two cups on the vibes | 4 | Two cups. The chords broken up on a vibraphone |
| lead | Little two cups tune | 4 | Two cups. A slow tune sitting on the sharp ninth over the E, its flat ninth falling into Am9 |

House, 118 to 124 BPM:

| Kind | Name | Bars | What it is |
|---|---|---|---|
| drums | Four to the floor | 1 | 122, Club kit. Kick on every beat, claps on 2 and 4, open hat on every offbeat ringing to the next beat, shaker sixteenths |
| drums | Deep shuffle | 2 | 120, swing 0.25, Deep kit. A rim on the backbeat and off it, a conga answering, shuffled hats |
| drums | Garage skip | 2 | 124, swing 0.15. A kick that skips at the end, a ghost clap, eighth hats with a sixteenth before each clap |
| drums | Ride the night | 4 | 123. The ride on the offbeats, clap on 2 and 4, a snare roll climbing into the top |
| drums | Minimal tick | 1 | 118. A soft kick, a rim off the beat with an echo, offbeat ticks |
| keys | Chord memory stabs | 2 | Deep two. Deep stab off the beat, left to echo |
| keys | Midnight pads | 2 | Deep two. Held, the top note falling from B to A |
| keys | Night drive Rhodes | 4 | Top four. Velvet keys round the kick, voiced so only a note or two moves |
| keys | Offbeat organ | 4 | Top four. The organ on every offbeat |
| keys | Filter sweep memory | 4 | Top four. Stabs in threes against the four, the filter opening and closing over four bars (a synced LFO) |
| bass | Organ donor | 2 | Deep two. An organ bass that never sits still: root, octave, a run to the next chord |
| bass | Offbeat sub | 2 | Deep two. On every offbeat, ducked hard by the kick |
| bass | Rubber band bass | 4 | Top four. Octave pops and ties that slide (glide), a chromatic step back to A |
| bass | Deep gallop | 4 | Top four. Galloping pairs on the offbeats, on the organ bass |
| bass | Sunday sub | 4 | Top four. Long round roots with a step into each next one |
| lead | Marimba steps | 2 | Deep two. Dotted eighths, three against the kick's four |
| lead | Dub bell | 4 | Any. A few minor pentatonic bell notes, left to echo |
| lead | Night bus arp | 4 | Top four. Sixteenths over each chord in a six-step cycle against the sixteen |
| lead | Top four hook | 4 | Top four. The same rhythm each bar, climbing through the chords |

**Judged by renders.** `tools/make_cartridges.py` also writes preview songs made only of cartridges to `.shots/cartridges/` (each a drum loop, a bass, chords and a lead in the genre's key, with the master section of the shipped song of that genre; between them every cartridge is heard; `house-cross-1` and `-2` put a Deep two bass under Top four chords). `tools/make_cartridges.py --render` renders them. The renderer's per-track numbers are each cartridge alone. Balanced to the shipped songs: master peak 0.61 to 0.81, about -27 to -30 dBA by ear; by ear the kick and snare or clap lead, keys and lead about 3 dB under, hats 8 to 12 dB under. The low end of the house previews is half or more below 60 Hz (the kick and the sub), as deep house is; whether that is too much needs ears. The lo-fi basses read quiet by ear because A-weighting discounts a bass in the low octave; they carry about as much energy as the kick.

| | lofi-1 | lofi-2 | lofi-3 | lofi-4 | lofi-5 | house-1 | house-2 | house-3 | house-4 | house-5 |
|---|---|---|---|---|---|---|---|---|---|---|
| Peak | 0.667 | 0.667 | 0.686 | 0.614 | 0.685 | 0.807 | 0.742 | 0.780 | 0.710 | 0.722 |
| By ear, dBA | -27.1 | -27.5 | -27.2 | -27.9 | -28.3 | -28.2 | -28.2 | -27.9 | -28.6 | -30.2 |

**For the merge.** With A: replace the three length functions in `cartridge_slot.gd` with the tracks' own length (a drum cartridge sets the eight drum tracks' length together); the rack's pour on a bar line is A's handover, this pour is at once. With C: `CartridgeSlot.music` is typed by `preload("res://src/music/music.gd")`; if the player class moves, that one line follows it. `Music` has no call for the kit's label, so the slot sets `music.song.kit` itself (a label, like `Song.name`); a `Music` call for it would be cleaner.

**Not verified.** Nobody has heard a cartridge, a new sound or the glide. Whether the grooves feel right, whether the voicings are as lush as they are on paper, and whether the house low end is too heavy were judged by reasoning, numbers and pictures only.

### C. The studio

- [x] A room next to the party, with a big window onto the dance floor and a door. The crowd and the lights are seen through the glass. Calm and warm in there, a place to sit and compose: its look is new, and the party room's look stays as it is.
- [x] Its own song, heard only inside. The party is not heard in there, and the studio is not heard outside; going through the door, one sound gives way to the other (a muffled party that grows as the door opens, as when you leave a club's back room).
- [x] A drum machine and a keyboard in the studio, playing the studio's song. The instruments take the song they play from where they stand, not from `Music` alone.
- [x] A place for the shelf of cartridges (E builds the shelf) and for an empty table or two.
- [x] The camera, the walk and the physics work in a small room and through the door: things can be carried in and out.
- [x] What it costs: the frame with both rooms, the second engine.

### D. The laptop: whole-song effects on the sound and the party

- [ ] A small laptop on the DJ stand. Focused on it, the camera shows the whole party.
- [ ] Keys on the laptop (and the computer's keys) each fire an effect, held: a slowdown, bass only, highs only, the glitch that exists, and as many more as are good (a tape stop, a freeze or wash, a crusher, an echo throw, a gate...). Each sounds good going in and coming out, in time.
- [ ] Each effect has its own picture, on the screen and in the party: "I love the glitchy shader we have now, we need more of those." Where it fits, the party itself takes part (the crowd in slow motion with the slowdown).
- [ ] It works on foot too, in a first form, as the sandbox's Q does for the glitch.
- [ ] What each effect costs, sound and picture.

### E. Cartridges as objects (after A, B and C)

- [ ] A cartridge is a thing in the room that you carry the Big Walk way and slam into a slot on its instrument: shape for its kind, colour for where it goes. In, it pours; out, it goes back to being a thing.
- [ ] Over your head it quietly plays what it is, in time with the loop where you are (the party's or the studio's), so you hear it before plugging it in.
- [ ] Empty cartridges are infinite (a box of them somewhere). An empty one in a slot saves what the instrument is doing, once. You name it, at the hardware.
- [ ] The library: a shelf in the studio, as real objects with physics, where cartridges are stored and organised.
- [ ] The party gets a keyboard for each synth part, and each instrument's `LENGTH` sets its own length.
- [ ] A sandbox key drops random found cartridges into the room.

### F. The rack (after E)

- [ ] On the DJ stand, a rack of slots: a row for each instrument of the party, and columns that are the sections of the song. Cartridges go in as objects.
- [ ] Playing, it pours each section into the instruments on the bar line, and lights what is playing.
- [ ] Enough to build a small simple song from cartridges, then play on top and fire the laptop's effects, and watch the party.

## As built by package C

The studio is `src/studio/` (`Studio`, `StudioDoor`, `StudioSound`, `StudioSofa`, `StudioMonitor`, `StudioLook`, and `shaders/planks.gdshader`), a second `SongPlayer`, and the instruments pointed at a song player instead of the autoload. Tests: `tests/test_the_studio.gd`. For looking at it: `dev/rave.tscn` gained `rave-view=studio` (out through the glass from behind the sofa) and `rave-view=window` (the studio's front from the party).

### Where it is

Behind the party's +Z wall, the one the player has at their back when they come in: the door is in the middle of that wall, 2.5 m behind where the player starts, inside the way in from the door that the guests already leave free. So nothing about the crowd changed, and no scripted walk crosses it. (One test backed into that wall from the door to see that a carried thing stays out of it; it now backs into the wall beside the studio, `tests/test_things.gd`.) The studio's front is the party's wall (`PartyRoom.STUDIO_FRONT`, the part of the wall the studio builds); from the party it looks like the rest of the wall with two long windows and a glass-panelled door in it, warm light behind them.

All in the party room's space (the studio is a child of the game at the origin):

| | Where |
|---|---|
| The room inside | x -6 to 6, z 13.4 to 20.4, 3.4 m high; walls 0.4 thick |
| The door | its hinge at (-0.83, 0, 13.2), a leaf 1.64 m long and 2.78 high; the doorway x -0.85 to 0.85, 2.85 high |
| The windows | either side of the door, x 1.3 to 5.6 out from the middle, from 0.7 to 2.85 over the floor |
| The keyboard | origin (-2.9, 0, 15.2), facing the glass (turn 0); the player stands at about z 16.0 |
| The drum machine | origin (2.9, 0, 15.2), likewise |
| The sofa | (0, 0, 19.2), facing the glass |
| Kept for the shelf of cartridges (E) | the wall at x -6, from z 15.6 to 19.8 (`Studio.SHELF`): its back to that wall, its front towards +X, its player at about x -4.6. The wall is bare, and a warm lamp washes it. |
| Two empty tables | (5.15, 0, 17.6), 0.8 × 1.8 m, along the +X wall; (2.75, 0, 19.9), 1.4 × 0.7 m, against the back wall (`Studio.TABLES`). Tops at 0.76 m. |
| Monitors | on stands at (±4.7, 0, 14.1), turned towards the sofa |

### Two songs at once: `SongPlayer`

`Music` is now an instance of a class, `SongPlayer` (`class_name` in `src/music/music.gd`), and stays the autoload and the party's song. The studio has a second one, `studio.music` (`Studio.music`), with its own `GrooveboxStream`, song, tempo and transport, on its own audio bus. Everything documented for `Music` (the iteration 2 and 3 specs) works the same on it: `studio.music.put_note(...)`, `.set_playing(...)`, `.level(&"kick")`, `.song`, `.song_loaded`.

- **It starts with `songs/empty.json`, stopped**: no notes, the Punchy kit and the template's patches, 100 BPM. A place to listen to one thing at a time.
- **It keeps playing when you leave**, if it was: the loop goes on behind the door (heard through it while it is open), and is where you left it when you come back. The party's song likewise keeps playing while you are in the studio: the crowd dances on behind the glass.
- **Quitting stops every player.** `Music.shut_down()` stops the others in the tree too (they are in the group `SongPlayer.PLAYERS`), so the tools' one `await Music.shut_down()` still covers everything; only the autoload answers the window's close button.
- **Which song is heard where**: `main.music_at(point)` (and `studio.music_at(point)`) is the studio's inside the studio and `Music` anywhere else. `studio.contains(point)` says whether a point is in the studio. E's cartridge over the head asks `music_at` for the loop to play in time with, and a player of its own for that should play on the bus of the place (`StudioSound.PARTY_BUS` or `STUDIO_BUS`, through `bus`), so that the walls and the door treat it as that room's sound.

The edits to `music.gd`, all of them (it is now exactly 1000 lines, the linter's limit): `class_name SongPlayer` and two lines of the doc comment under it; the constant `PLAYERS`; two variables, `first_song` (the song it opens on, `DEFAULT_SONG` unless set before it enters the tree) and `bus` (with a setter that moves its `AudioStreamPlayer`); in `_ready`, `_player.bus = bus`, `add_to_group(PLAYERS)` and `open_song(first_song)` for `open_song(DEFAULT_SONG)`; in `_notification`, `and get_parent() == get_tree().root` (only the autoload quits the game); and `shut_down` rewritten to stop every player in the group (a new `_stop()`, the old body of it) and wait for all their playbacks in the one coroutine. (Awaiting each player's own `shut_down` instead hangs for ever when one of them is freed meanwhile, as the test runner frees the last game in the frame it shuts down.)

### How an instrument is pointed at a song

An instrument plays the song player it is made with: `SynthKeyboard.new(studio.music)`, `DrumMachine.new(studio.music)`; with no argument, `Music`. It is `instrument.music`, fixed for the instrument's life, and everything it and its parts read, light themselves by, play and change goes through it: the bodies, lights, screens, writers, pagers, knob pages and dials, the hands' groove, the red button. The shared encoders take one too (`ParamDial.new(info, track, plays)`, `DialBank.build(params, track, plays)`, `LiveKeys.new(plays)`; `Music` when none is given), so the booth's flat groovebox is unchanged and stays the party's. The gear-only helpers (`BarPager`, `StepWriter`, `BeatWriter`, `KnobPages`, `DrumKnobs`) are made with it and have no default. A new instrument: take `plays` in `_init`, pass it to `super(plays)`, and read `music` wherever it read `Music`.

Cartridges pour into the studio the same way: `CartridgeSlot.new(main.studio.music)` (package B's slot types its player by `preload("res://src/music/music.gd")`, which is `SongPlayer`, so nothing in it changed). Tested: a found drum loop and bass line poured into the studio's song, the party's untouched, the studio's drum machine showing them.

The studio's instruments are `studio.keyboard` and `studio.drums`, called `studio_keyboard` and `studio_drums` by the tools (`tap=studio_drums/step:1:4`, `wheel=studio_keyboard/knob:0*2`). Facing the glass, their Tab view looks up over them through the window at the party.

### The door

A light door on one hinge that swings both ways and closes by itself, like a restaurant kitchen's (`StudioDoor`). Nothing opens it but walking into it: the player's body, what they carry, and anything loose and awake push the leaf out of their way (worked out from where they are, each physics frame, so it never stops anyone), and behind them it swings shut on a spring, past closed and back once or twice, and settles. It opens just past square (92 degrees) either way; swung out into the party its edge stays inside the guests' free way in. The leaf is a kinematic body: things and guests bounce off it and are knocked by it, the player is not stopped by it, and the follow camera stays on the player's side of it (`CameraRig.BLOCKS_VIEW`). A brass strip marks the threshold, and the party's low neon strip along that wall now stops either side of the doorway.

`door.angle` (radians, above 0 into the studio), `door.swing`, `door.open()` (0 shut to 1 square).

### Sound by place

`StudioSound`: the party plays on an audio bus `Party` and the studio on `Studio`, both into `Master`, each with a low-pass (off unless needed). Every frame it sets how loud each is and how muffled, from where the player is (`studio.inside(point)`: 0 in the party, 1 in the studio, smoothly across the doorway), how far open the door is, and how far the player is from the doorway:

- In the party: the party at full, untouched (0 dB, no filter: bit for bit as before); the studio muted.
- In the studio with the door shut: the studio at full; the party muted. The walls and the glass let nothing through.
- The door open: the other room comes through it, as loud as `open / (1 + (distance / 1.3 m)²)` times 0.75 and low-passed from 280 Hz (barely open, far off) up to 20 kHz (wide open, in the doorway). So from the sofa, an open door lets a quiet, dull party in; at the door it rushes in; stepping through, one gives way to the other.
- A bus that should not be heard is muted, so it is exact silence. When the studio leaves the tree the party goes back to `Master`.

Nothing in the engine changed. The engines report levels as before: `Music.level()` is the party's whatever the player hears, so the crowd keeps dancing.

### The picture in there

Steady. In the studio the party's music does nothing to the whole screen: no blur or dark edges from its filter, no glitch or colour split from its effect, no kick in the lens or the bloom. `PostFx.away` (0 in the party, 1 when the camera is in the studio, smoothed as it passes the door) scales all of that: in `PostFx`, in the room's air (`Atmosphere`: glow and colour grading; the fog is the party's air and stays out there), in the camera's lens, and in the moving lights' dimming over an instrument (they only dim over one in the party). The party's fog does not come in (a `FogVolume` that takes it away), and the studio's surfaces take a warm ambient light of their own instead of the party's violet. Through the glass the party is exactly as it is. The studio's own song moves only its own things: the instruments' lights, and the monitors' cones with its kick. D's new full-screen effects should be multiplied by `1.0 - PostFx.away` too.

### The keys, lift-off and physics in there

- **N, Q and Z play the song of where you are**: in the studio, N loads the next template into the studio's song, Q holds its effect and Z closes its filter. A held key keeps to the song it went down in.
- **Y drops nobody into the studio**; the hints say `Y  no aliens in here`.
- **The low-gravity moment is the party's.** `Liftoff.lifts(point)` is whether a point is in the room's air; the things (`ThingPool`) and the player only float there. The studio keeps the weight the world had before the moment (an `Area3D` that overrides gravity in it, following the world's otherwise, G's low gravity included), so the cartridges on E's shelf will not float off. Walking out through the door during the moment, the player floats up once they are in the party; floating back in, they come down. From the studio you watch the party lift off behind the glass.
- **T** drops a thing in front of the player, in the studio too. **H** puts everything back where it started (in the party).
- Things are carried in and out over the head (the doorway is 2.85 m high) and thrown at the door bounce off it or swing it.
- **Guests never come in**: nobody's spot is in the studio or within the door's swing (tested with 120 guests and three seeds; the room's own tests cover the 40). One knocked through an open door would walk home in a straight line through the wall, as they walk home through anything.

### The camera

The studio's walls, ceiling, glass and door are all on `CameraRig.BLOCKS_VIEW`, so in the small room the camera comes in close behind the player instead of going into a wall or out past the glass, and comes back out gently. Tested from six places in the room, four ways each and looking down steeply, and with the player's back to the glass. Going through the door it follows through the doorway; once the door swings shut behind the player it is on their side of it.

### The sofa

`StudioSofa`, a `Focusable`: `E  sit on the sofa`, and the player sits facing the glass, the camera behind and over them looking out at the party through the window. `E` gets up.

### Getting there (scripted walks)

From the door, turn round and walk straight in: `5:look=1122x0,10:move_forward+,95:move_forward-`. Then `97:move_right+,140:move_right-,160:interact` focuses on the keyboard, `97:move_left+,140:move_left-,160:interact` on the drum machine; or `5:look=1122x0,10:move_forward+,110:move_forward-,130:interact` sits on the sofa. (The camera faces into the studio, so right is towards -X.) These are in `CLAUDE.md`.

### What it costs

Measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, crowd seed 3, 900 frames, the party's lo-fi song playing), main as it was before the studio (`43d1eb8`) and this branch run alternately, twice each, with other agents' tests running on the machine:

| | Frame | Draw calls | Nodes |
|---|---|---|---|
| Main, the player at the door (no studio) | 3.9 to 4.0 ms | 808 | 1815 |
| With the studio, the player at the door (the studio behind them) | 4.3 to 4.4 ms | 809 | 2766 |
| In the studio, looking out through the glass (`rave-place=0,0,17.5,0`) | 6.4 to 6.5 ms | 1680 | 2760 |
| The same, the studio's song playing too (`rave-studio-song=res://songs/house.json`) | 6.4 ms (one run 8.8, a busy machine) | 1685 | 2760 |

- **The studio costs about 0.4 ms of frame while it is not looked at.** Its two instruments rest then (`Studio._rest_unless_seen`: no lights updated, screens not drawn) whenever the camera is outside and not turned towards the studio within 16 m; awake they cost more than a millisecond (5.7 ms at the door before they rested). The rest of the 0.4 ms is its 950 nodes, the door and the buses.
- **In the studio the frame is 6.4 ms**: the whole party seen through the glass, and the studio on top, with three more shadowed lamps (one over the sofa, and each instrument's own) and two instrument screens drawn. 155 a second.
- **The second engine**, timed with the offline renderer (the same code that runs on the audio thread): an empty song, as the studio starts, 1.7 % of one core; a full song playing (lo-fi) 3.1 %, house 2.9 %. So the studio's engine adds 1.7 % of a core while it is idle and about 3 % while it plays. Nothing about the party's engine changed.

### Decisions package C made

All first guesses, none locked.

- **Behind the wall the player comes in by**, at floor level, with the door in the middle: the guests already keep that way free, so the crowd did not change, and the view from the glass is the whole party face on, the DJ stand lit at the far end. The other places looked at: behind the DJ stand (closest to the gear, but the equalizer wall covers the whole back wall, so the glass would look through its bars) and along a side wall (a profile of the crowd, but the guests stand along the walls, so the crowd's plan would have changed). The price is the walk: the instruments in the party are the whole room away.
- **12 × 7 m, 3.4 high**: room for two instruments, a sofa, the shelf and two tables, and for the follow camera.
- **A swinging door both ways, pushed open by the body**, not a door that opens by itself or with a key. Big Walk has doors and buttons but nothing written says how they move; this is the physical first guess.
- **The studio's song starts empty and stopped**, and **keeps playing when you leave**.
- **Silent means silent**: with the door shut nothing of the party comes through, not even the kick (a faint thump would be one number, `StudioSound`).
- **The picture is steady in the studio**, not following its own song.
- **Lift-off stays in the party**; the studio keeps its weight.
- **N, Q, Z act where you are**; Y does nothing in the studio.
- **A sofa to sit on**, as a piece of gear: sitting is looking out.
- **Its look**: warm wood floor, plaster walls, cloth panels in rust, mustard, olive and teal, warm hanging lamps, a floor lamp, plants, a rug. The studio's surfaces take their own warm ambient light (a reflection probe would do that for everything in the room, but it leaves textures behind at exit, which the tools count as an error).

### The limits

- **One studio, fixed.** Its instruments are made for its song; an instrument cannot be carried from one room to the other and change song.
- The ambient light is warm only on the studio's own surfaces: the instruments, the player and things carried in still take the party's violet in their shadows.
- The door is pushed by the player and by awake things only; a thing lying asleep where it swings is knocked by it.
- A guest thrown through an open door walks home through the wall.
- The instruments' glow lights (unshadowed, as in the party) spill a little onto the party's floor just outside the windows, through the wall as much as through the glass.
- `music_at` is by place, not by what the player is focused on.
- The studio's instruments rest while the camera is outside and not turned towards the studio from within 16 m: seen from further off through the glass, their lights stand still.
- `music.gd` is now exactly at the linter's limit of 1000 lines.

### What nobody has verified

Nobody has walked into it or heard it. Whether the door swinging is funny or annoying, whether the party dropping away behind it feels like leaving a club's back room (the curve is a guess: nobody has heard it), whether the studio is a place one wants to sit in, whether the window is big enough, whether the walk to the party's gear is too long: all judged from frame sheets, bus numbers in tests and the user's description.

## Status

- 2026-11-26: packages A, B, C and D started in parallel, each in its own worktree on its own branch. E and F wait for them.
- 2026-11-26: package C done (the studio: a quiet room behind the wall the player comes in by, with its own song, a swing door, a drum machine and a keyboard that play its song, and sound and picture by place). See "As built by package C".
