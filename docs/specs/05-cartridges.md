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

- [ ] A cartridge is a file: what it is for (the drum machine, or a synth part: bass, keys, lead), its name, its author ("found" or the player), and everything that instrument holds: notes, its length in bars, every knob, its patch or kit, and for drums the tempo and swing. Notes are kept as steps of the scale from the key's root, so a found pattern fits the song it is poured into; a chord progression keeps its voicings.
- [ ] Pouring: a cartridge into an instrument's tracks, through `Music`, and every setting it holds replaces the instrument's. Capturing: an instrument's tracks into a new cartridge. Kept in one place, so that pointing it at the studio's song later is a one-line change.
- [ ] Found cartridges ship in `cartridges/`, made by `tools/make_cartridges.py` the way `make_songs.py` makes songs; the player's go to `user://cartridges/`.
- [ ] The content: chill lo-fi and house / deep house only. For each genre, several drum patterns, bass lines, chord progressions with rich voicings, leads, arpeggios, written to sound good together. The user: "a few nice cartridges that could be in the final game". Upgrade the sounds if they need it. Judged by renders (`tools/render.sh`): for each genre, a song made only of cartridges, and renders of each cartridge alone and together with others.
- [ ] Random finds: a function that picks found cartridges to drop in the room, so that what comes out plays well together.

### C. The studio

- [ ] A room next to the party, with a big window onto the dance floor and a door. The crowd and the lights are seen through the glass. Calm and warm in there, a place to sit and compose: its look is new, and the party room's look stays as it is.
- [ ] Its own song, heard only inside. The party is not heard in there, and the studio is not heard outside; going through the door, one sound gives way to the other (a muffled party that grows as the door opens, as when you leave a club's back room).
- [ ] A drum machine and a keyboard in the studio, playing the studio's song. The instruments take the song they play from where they stand, not from `Music` alone.
- [ ] A place for the shelf of cartridges (E builds the shelf) and for an empty table or two.
- [ ] The camera, the walk and the physics work in a small room and through the door: things can be carried in and out.
- [ ] What it costs: the frame with both rooms, the second engine.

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

## Status

- 2026-11-26: packages A, B, C and D started in parallel, each in its own worktree on its own branch. E and F wait for them.
