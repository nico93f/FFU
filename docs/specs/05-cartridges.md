# Iteration 5: cartridges (using the things found in the wild)

**Draft.** Notes from a brainstorm with the user on 2026-11-26. Not started: it begins when iteration 4 is done and the user is playtesting it, and the user has said to go ahead then. Work packages are still to be written; the open points at the end are to be decided and flagged, not asked.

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
