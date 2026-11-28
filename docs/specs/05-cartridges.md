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

- [x] Each track has its own pattern length (1 to 4 bars), looping from the top of the song. The song's length is the longest. `Music` sets it per track; setting the old song-wide length sets every track, so the instruments' `LENGTH` keeps working as it does.
- [x] A track can be handed its next pattern and its next sound (notes and every parameter) to take over exactly on a given bar line, to the sample. The rack and pouring use this; `Music` offers it.
- [x] An engine can follow another's clock: same tempo, same place in the bar, never drifting. This is for a cartridge heard over the loop before it is plugged in. Two or three engines playing at once must cost little; measure it.
- [x] `tools/render.sh` can render a song whose parts change on bar lines (a list of sections), so a song made from cartridges can be heard offline.
- [x] The binding's API, the game-side interface and "As built" written down; tests in Rust and through `Music`.

#### As built by package A

The reference for E (cartridges as objects, the preview over your head) and F (the rack). It adds to the iteration 2 spec's "Binding API" and "The game-side interface" and the iteration 3 spec's "As built by package A", which still hold. Every old song renders byte for byte as before (all nine shipped songs, a kit with a fill and the held effect, a filter sweep, a song at 44.1 kHz and 97 BPM, and a song with D's slowdown, tape stop, rewind and gate pressed, compared with `main`'s renderer after B and D). Nobody has heard any of it.

**Own lengths.** Each track has a pattern length of its own, 1 to 64 steps. It plays the song's step modulo its length, so it loops from the top of the song: a one-bar drum loop plays four times under a four-bar chord progression. The song is as long as its longest track: `Music.song.length` is that, `Music.step` (and `bar`) count through it, and the song comes back to its top after it.

- `Music.set_track_length(track, steps, repeat = false)`: one track; with `repeat`, a longer pattern is filled by repeating what it had. `Music.set_length(steps, repeat = false)` and `set_param("length", ...)` set every track, so the instruments' `LENGTH` does what it did.
- `Music.track_step(track)` and `track_bar(track)`: where a track is in its own loop, as heard (`step` modulo its length).
- `Track.length`; `Song.length` is the longest track's, and assigning it sets every track (as code building a song expects); `Song.set_track_length(index, steps)` for a song not playing; `Song.update_length()` after changing a track another way. `Track.take(other)` and `Track.copy()`.
- `Music.put_note` refuses a step past the track's own length (it used to check the song's).
- **A song that becomes shorter keeps its place in the bar.** When the longest track shrinks below the step playing, the song goes on at that step modulo its new length (bar 3, step 9 becomes bar 1, step 9), instead of jumping to step 0 as it used to.
- Files: a track entry may have `"length": 16`, written only when it differs from the song's (the top-level `length` is the longest). Old files load as before. The Rust reader checks a note against its own track's length.
- In the engine a track's length is 0 until something sets it, meaning "as long as the song's `length` parameter": that is what keeps old songs and every older caller of the engine as they were. `Music` always gives each track its length.

**Handing over on a bar line.** A handover is a set of tracks, each replaced whole (notes, length and every parameter), and some song parameters (`tempo`, `swing`, or any other but `length`), that take over together exactly on a bar line. It is what pouring a cartridge on the beat and a rack moving on to its next section are.

`Music.hand_over(source: Song, tracks: Array[int], at_bar = Music.NEXT_BAR, settings = PackedStringArray(), restart = false) -> int`

- `source` is a song that is not playing (`Music.song.copy()` with the cartridge poured into it, say). Each of its `tracks` is taken whole: notes, length, patch label and every parameter (one it does not set goes back to the engine's default, as when a song loads). `settings` names song-wide values to take from it too: `tempo`, `swing`, `kit` (the label) or a parameter of the song by name. Returns an id, or -1 with a warning.
- **Bars are counted from the start of the loop**, never going back at the loop point: `Music.bar_count` is that count as heard (0 in the first bar), and `at_bar` takes it. `Music.NEXT_BAR` (-1) is the first bar line the engine has not reached. The rack (F) knows where its sections start and asks for their bars; a slot (E) asks for the next bar line.
- **Too late lands a bar later.** The engine reads one step ahead of what is heard, the bar line's step with the rest. A handover that reaches it after it has read that step, or that names a bar gone by, lands on the next bar line. In time as heard, that means asking at least one step plus the output delay (and a frame) before the bar line: at 120 BPM about 150 to 200 ms. Ask a bar ahead and it is never late.
- **While stopped**, and on the block where the loop starts or stops, it lands at once, whatever bar it named. So a rack can fill its first section before play.
- **Exactly on the bar line**, in two moments. Notes and lengths: when the engine reads the bar line's step, so that new notes that are early (nudged, or a rushed track) are early. The sound (every parameter) and the song parameters, the tempo among them: on the sample of the bar line itself. Notes of the old part that sound after the bar line (late, lazy) take the new sound; early notes of the new part take the old one. A tempo in a handover changes there: the bar line is where it was going to be, and every step after it is at the new tempo.
- **The old part lets go on the bar line.** Its notes held over the bar line end there.
- **A new part comes in where the song is.** A four-bar part handed over on the song's third bar starts on its own third bar: everything stays in phase. `restart` starts the song again from its top on that bar line instead, so every track (handed over or not) starts its loop there: what a rack's section is.
- **One handover at a time per track** (and per song parameter): a second one is refused (-1, warning) until the first has been heard taking over. `Music.is_handing_over(track)` says so. `Music.cancel_hand_over(id) -> bool` calls one off until the engine starts landing it (a step before its bar line). Eight can be on their way at once. `Music.load_song` forgets them all.
- **`Music.song` changes when it is heard**, not before: until then it is what plays, and the instruments show it. Then `song` has what the handover brought, the signal `handed_over(id, bar)` fires (`bar` counted like `bar_count`, -1 if it landed while stopped), and `song_changed`. A rack lights what plays from that signal.
- **Edits made meanwhile**: until the bar line they are heard as usual (notes until the engine reads the bar line's step, parameters until the bar line itself), and then replaced, as pouring replaces everything. An edit made between the engine landing it and `handed_over` (about a step) goes to the model of what was playing and is lost with it. Solo and mute are pushed again when it is heard, so a solo changed meanwhile is right a frame later.
- `Music.set_kit_label(label)`: the kit's label, for whatever sets the drums' sounds itself (`CartridgeSlot` does).

How it works, for whoever has to change it: everything a handover can replace is kept twice in the engine's controls (notes, lengths, every track and song parameter). The game writes a handover into the spare half; the engine switches its half on the bar line; the game switches the half it edits when it has heard the landing (`finish_handover`). So an edit can never land in what just took over. Writing a handover changes nothing that is heard and allocates nothing on the audio thread; landing is a few stores.

**One engine following another's clock.** A second `GrooveboxStream` on a bus of its own plays at the first one's tempo, on its steps and bar lines and at the same place in the bar, starting and stopping with it on the same frame, without drifting: tested to the sample for three minutes at a step length that is a fraction of a sample, with the follower mixed before and after its leader, through tempo changes, restarts and stops.

- `Music.lead(stream: GrooveboxStream) -> bool`: makes `stream` follow `Music`'s clock. Start the stream's `AudioStreamPlayer` first, on its own bus; call `lead` again whenever that player has been stopped or paused (the two are lined up by the frames each has mixed, read with the audio server locked). The follower plays only while its own sequencer is started too (`stream.set_playing(true)`). `stream.follow(null)` lets it play on its own again, from where it is, at its own tempo.
- A follower keeps its own notes, sounds and swing. Its tempo and its transport are its leader's; its own tempo, and the tempo and restart of its own handovers, are ignored while it follows. Its song step is the leader's count of steps since the leader's song last started from the top, modulo its own song length, so a preview of a four-bar cartridge under a one-bar loop goes through its four bars, in phase with the leader's bar lines.
- **Following a song player** (since C, `Music` is the party's `SongPlayer` and the studio has another, `Studio.music`): `player.follow(leader: SongPlayer) -> bool` makes `player`'s song play to `leader`'s clock (`leader.lead(player's stream)` underneath), `player.follow(null)` lets it go, `player.is_following()`. For a raw stream, `leader.lead(stream)`.
- **What E calls for a cartridge heard over your head**: a song player of its own, on a quiet bus of its own, that follows the song where the player is:

  ```gdscript
  var preview := SongPlayer.new()
  preview.first_song = "res://songs/empty.json"
  preview.playing = false
  preview.bus = &"Preview"            # a bus of its own, turned down
  add_child(preview)                  # its sound starts
  CartridgeSlot.new(preview).pour(cartridge)
  preview.follow(studio.music_at(player.global_position))   # Music, or the studio's
  preview.set_playing(true)           # joins the leader where it is, at once
  # each time the player goes through the door:
  preview.follow(studio.music_at(player.global_position))
  # put down: preview.queue_free() (its playback goes with it)
  ```

  It plays nothing while the song it follows is stopped. `music_at` is C's (`Studio.music_at(point)`, and `Sandbox.music_at`). Tested: `test_a_song_player_follows_another`.
- Exactness has limits. A tempo knob turned on the leader is exact for a follower that hears of it before the step it takes effect on (always when the follower is mixed after its leader, as Godot does for a stream started after it); otherwise the follower adopts it within a block, and only notes off the grid in that block (a few milliseconds) can be a few samples out. A restart handover queued less than a block before its bar line's step is read can reach a follower a step late. A leader that was already playing when it is first followed is joined a block later.
- In Godot the most recently started player is mixed first; either order works.

**With the laptop's effects (package D).** D's slowdown and tape stop run the whole engine slower (`speed.rs`): the engine makes fewer of its own samples than frames of output, and musical time is its own samples.

- **Handovers and own lengths stay exact in the song's time.** Slowed, a handover lands on its bar line of the song (tested at half speed: queued for bar 2, it landed on step 32). While the tape is stopped the song's time stands still: a handover waiting for its bar line waits, and lands on it once the tape runs again (tested). `HandoverState::Landed { frame }`, and with it the moment `Music` hears the landing, is in frames of output, scaled within the block.
- **The rewind** is a spin-back of what was just heard on the master bus; the engine runs on underneath it, unheard, so a handover whose bar line comes during the spin-back lands there. When the rewind is let go the laptop starts the song again from the top (a stop and a start in one frame): like any start, that lands at once whatever is still waiting, before the top of the song. So a cartridge slammed in during a rewind is in when the tune drops. A rack (F) whose next section is waiting would find it landing on the drop instead of its first section: it should call that section off, or hand over its first section, before the laptop restarts the song; the cleanest is for the restart to go through something F can hear first (today it is `Music.set_playing(false)` then `(true)` from `src/gear/laptop/deck.gd`).
- **A follower follows a slowed leader's clock, not its pitch.** The leader says how many of its samples it makes per frame of output, and a follower moves through the leader's song at that rate: it plays on the leader's slowed steps (its steps and offbeats stay where the leader's song puts them; tested in both mixing orders, within one step all along and to 1 % of a beat where the speed holds steady), but its sounds keep their own pitch and length. A stopped leader stops the follower's song too; what was sounding rings on. During the leader's rewind the follower plays on, and joins the leader afresh when the song restarts. While the leader's speed is changing, a follower is a few samples out each block and is put right at the next. A follower's own slowdown, if it is given one, slows only itself.

**`tools/render.sh`.** A song file may list `"sections"`, each played for some `bars`, one after the other; the song's own tracks are where it starts. A section changes, on its bar line, some tracks (written out, or taken whole from another song file with `from` and `take`: track ids, `drums`, `synths`, `tempo`, `swing`), the `tempo`, the `swing` and other song parameters, and starts the song from the top unless it says `"restart": false`. Its form is in `tools/render.sh --help` and `audio/core/src/song.rs`; the game reads such a file as its starting tracks and ignores the sections. `tests/data/sections.json` is an example: four bars of keys and hats, then a kick, a snare and a two-bar bass, then the drums of `feel.json` with a two-bar lead, then a slower breakdown. The renderer says when each section comes in. `--engines N` renders N engines at once, the others following the first and playing the same song (sections included), times them, and says whether they came out the same sample for sample (they do, either way round: `--follower-first`).

**Binding** (`GrooveboxStream`, only `Music` uses it): `set_track_length(track, steps)` (0 for the song's length), `get_track_length(track)`; `begin_handover() -> int`, `handover_track(id, track, length)`, `handover_step(id, track, step, ...)` (the arrays of `set_step_notes`), `handover_param(id, track, name, value)`, `handover_global(id, name, value)`, `queue_handover(id, bar, restart)` (bar -1 for the next bar line), `handover_state(id) -> {state, count, bar, frame}` (state `filling`, `waiting`, `landing`, `landed`, `gone`), `finish_handover(id)`, `cancel_handover(id)`; `follow(leader_or_null)`, `is_following()`. `get_state()` has `count` (the step counted from the start, -1 while stopped) and `following`; `describe()` has `handovers` (8) and `clocks` (32, for the whole process). The engine's side is `Controls::begin_handover` and its neighbours, and `Controls::follow`, documented in `audio/core/src/controls.rs`.

**Tests.** Rust: `audio/core/tests/handover.rs` (own lengths; landing to the sample; the sound changing on the bar-line sample; late, stopped, tempo, early notes, held notes, restart, cancel, reset while landing, edits meanwhile; output the same however it is chopped; slowed and stopped by D's effects), `follow.rs` (minutes without drift both ways round, start and stop, tempo, restart, own pattern, alone again, a lost leader, a slowed leader), the allocation test with a follower and handovers landing throughout, the renderer playing `sections.json` the same every time and with three engines. GDScript: `tests/test_music_handover.gd` through the real `Music` (own lengths, a handover heard on its bar line and the song following, stopped, busy, cancelled, forgotten, a stream led by `Music`, a song player following `Music`), `test_song.gd` (a track's own length in files).

**What it costs.** The engine with nothing queued costs what it did, give or take 1 to 2 % (as much as one run differs from the next on this busy machine); a handover of every track on every bar costs nothing that can be measured; engines add up one for one. The offline renderer, fastest of five interleaved runs, 64 bars each, on this machine while other agents were busy (so a few per cent is noise):

| | Audio | `main`'s engine | This engine | Share of one core |
|---|---|---|---|---|
| Lo-fi, nothing queued | 196.9 s | 5398 ms | 5339 ms | 2.7 % |
| House, nothing queued | 123.9 s | 3044 ms | 3097 ms | 2.5 % |
| Techno, nothing queued | 116.4 s | 2618 ms | 2614 ms | 2.2 % |
| House, every track handed over on every bar (64 handovers) | 123.9 s | | 3097 ms | 2.5 % |
| Lo-fi, one engine (`--engines 1`) | 196.9 s | | 5431 ms | 2.8 % |
| Lo-fi, two engines, one following | 196.9 s | | 10784 ms | 5.5 % (2.7 % each) |
| Lo-fi, three engines, two following | 196.9 s | | 16095 ms | 8.2 % (2.7 % each) |
| After merging D (its effects at rest), lo-fi | 196.9 s | 5554 ms | 5609 ms | 2.8 % |
| After merging D, house | 123.9 s | 3142 ms | 3214 ms | 2.6 % |
| After merging D, house with a handover every bar | 123.9 s | | 3212 ms | 2.6 % |
| After merging D, lo-fi, three engines | 196.9 s | | 16789 ms | 8.5 % (2.8 % each) |

So in the game a 512-frame block (10.7 ms of sound) costs about 0.3 ms of the audio thread per engine: three engines together about 0.9 ms. A follower costs what any engine costs; following itself is a dozen atomic loads a block. Handing every track of the house song over, the same content every bar, renders byte for byte the same as never handing over.

**Package B's stand-ins are switched.** `CartridgeSlot` now sets the poured tracks' own length (the eight drums together) and writes a cartridge's notes once; capturing takes the tracks' length. Two of B's tests that counted the stand-in's repeated copies now check own lengths.

**Not verified.** Nobody has heard a handover, a section, a follower or a song of mixed lengths. The follower through Godot was checked to within a few frames (the master bus has no exact silences), and to the sample in Rust. Nothing was tried on a real audio device, where blocks may differ in size from player to player (the follower assumes equal blocks). E and F have not used any of it yet; the preview recipe above was tried only as far as the test goes.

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
- **The length** (since package A's merge): a pour makes the tracks it pours into the cartridge's length (the eight drums together) and writes its notes once; they loop on their own, and a longer one makes the song longer. A capture takes the tracks' length. (Until then it was a stand-in that wrote a short cartridge over and over to fill the song.)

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

**For the merge.** With A (done when A merged `main`): the three length functions use the tracks' own length, and the kit's label goes through `Music.set_kit_label`; the rack's pour on a bar line is A's handover (`Music.hand_over`), this pour is at once. With C: `CartridgeSlot.music` is typed by `preload("res://src/music/music.gd")`; if the player class moves, that one line follows it. `Music` has no call for the kit's label, so the slot sets `music.song.kit` itself (a label, like `Song.name`); a `Music` call for it would be cleaner.

**Not verified.** Nobody has heard a cartridge, a new sound or the glide. Whether the grooves feel right, whether the voicings are as lush as they are on paper, and whether the house low end is too heavy were judged by reasoning, numbers and pictures only.

### C. The studio

- [x] A room next to the party, with a big window onto the dance floor and a door. The crowd and the lights are seen through the glass. Calm and warm in there, a place to sit and compose: its look is new, and the party room's look stays as it is.
- [x] Its own song, heard only inside. The party is not heard in there, and the studio is not heard outside; going through the door, one sound gives way to the other (a muffled party that grows as the door opens, as when you leave a club's back room).
- [x] A drum machine and a keyboard in the studio, playing the studio's song. The instruments take the song they play from where they stand, not from `Music` alone.
- [x] A place for the shelf of cartridges (E builds the shelf) and for an empty table or two.
- [x] The camera, the walk and the physics work in a small room and through the door: things can be carried in and out.
- [x] What it costs: the frame with both rooms, the second engine.

### D. The laptop: whole-song effects on the sound and the party

- [x] A small laptop on the DJ stand. Focused on it, the camera shows the whole party.
- [x] Keys on the laptop (and the computer's keys) each fire an effect, held: a slowdown, bass only, highs only, the glitch that exists, and as many more as are good (a tape stop, a freeze or wash, a crusher, an echo throw, a gate...). Each sounds good going in and coming out, in time.
- [x] Each effect has its own picture, on the screen and in the party: "I love the glitchy shader we have now, we need more of those." Where it fits, the party itself takes part (the crowd in slow motion with the slowdown).
- [x] It works on foot too, in a first form, as the sandbox's Q does for the glitch.
- [x] What each effect costs, sound and picture.

See "As built by package D" below.

### E. Cartridges as objects (after A, B and C)

- [x] A cartridge is a thing in the room that you carry the Big Walk way and slam into a slot on its instrument: shape for its kind, colour for where it goes. In, it pours; out, it goes back to being a thing.
- [x] Over your head it quietly plays what it is, in time with the loop where you are (the party's or the studio's), so you hear it before plugging it in.
- [x] Empty cartridges are infinite (a box of them somewhere). An empty one in a slot saves what the instrument is doing, once. You name it, at the hardware.
- [x] The library: a shelf in the studio, as real objects with physics, where cartridges are stored and organised.
- [x] The party gets a keyboard for each synth part, and each instrument's `LENGTH` sets its own length.
- [x] A sandbox key drops random found cartridges into the room.

See "As built by package E" below.

### F. The rack (after E)

- [x] On the DJ stand, a rack of slots: a row for each instrument of the party, and columns that are the sections of the song. Cartridges go in as objects.
- [x] Playing, it pours each section into the instruments on the bar line, and lights what is playing.
- [x] Enough to build a small simple song from cartridges, then play on top and fire the laptop's effects, and watch the party.

See "As built by package F" below.

### G. Focusing on the shelf (the user's first try of E, 2026-11-27; alongside F)

"We need a focus on the shelf similar to instrument, otherwise is pretty much impossible to grab things from top or bottom, also, we should be able to preview the sounds without putting them in the instrument, maybe just hovering with the mouse or something."

- [x] Walk up to the shelf and focus on it as on an instrument: a close view of it and the pointer on the cartridges, every board in reach, the top and the bottom.
- [x] Hovering a cartridge plays it, without putting it in an instrument, and shows what it is.
- [x] Clicking one takes it into the hands; one in the hands can be put back on the shelf from there.

Territory: G has `src/cartridges/` and the shelf's place in `src/studio/`; F has the rack. The user's remark is about the shelf; whether the rack needs the same is F's to judge.

See "As built by package G" below.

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

Steady. In the studio the party's music does nothing to the whole screen: no blur or dark edges from its filter, no glitch or colour split from its effect, no kick in the lens or the bloom. `PostFx.away` (0 in the party, 1 when the camera is in the studio, smoothed as it passes the door) scales all of that: in `PostFx`, in the room's air (`Atmosphere`: glow and colour grading; the fog is the party's air and stays out there), in the camera's lens, and in the moving lights' dimming over an instrument (they only dim over one in the party). The party's fog does not come in (a `FogVolume` that takes it away), and the studio's surfaces take a warm ambient light of their own instead of the party's violet. Through the glass the party is exactly as it is. The studio's own song moves only its own things: the instruments' lights, and the monitors' cones with its kick. The laptop's pictures (`DeckFx`, package D) are multiplied by `1.0 - PostFx.away` too; any new full-screen effect of the party's should be.

### The keys, lift-off and physics in there

- **N loads into the song of where you are**: in the studio, the next template into the studio's song. **The laptop's effects stay out**: since package D, Q, Z and the number row hold the laptop's whole-song effects (`Deck`), which are the party's; in the studio they hold nothing (`deck.out_of_reach` is `studio.contains`, and the hint line says `the laptop's effects are the party's: not in here`), and an effect held from the laptop shows no picture in there (`DeckFx` is multiplied by `1.0 - PostFx.away` like the rest).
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

Measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, crowd seed 3, 900 frames, the party's lo-fi song playing), main as it was before the studio (`43d1eb8`) and this branch (with package B, before package D's laptop was merged) run alternately, twice each, with other agents' tests running on the machine:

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
- **N acts where you are**; Y, Q, Z and the number row (the laptop's effects) do nothing in the studio.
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

## As built by package D

The laptop is the effects desk on the DJ stand: eleven whole-song effects, each held for as long as its key is down, any number at once, each with a sound and a picture of its own, and the party taking part where it fits. Played from the laptop, or on foot from the number row.

### Where it is

- **The laptop** stands at the front of the section beyond the top of the right-hand ramp (`PartyRoom.LAPTOP_POSITION`, (9.3, 1.3, -6.8)), behind the rail, turned to look across the whole room at the middle of the dance floor (`LAPTOP_TURN`). The section beyond the left-hand ramp is left for the rack. Walking from the door: up the right-hand ramp and stop at its top, where it is in reach (`CLAUDE.md` has the `--input` walk).
- **The object** (`LaptopBody`): a small wooden table, and on it a laptop 1.08 m wide (the instruments' scale, a little smaller than the keyboard) with its lid folded far back, so that it hides as little of the room as it can. Its number row is the effects: eleven keys, each lit in its effect's colour with the name on it and the number of the computer key printed in front of it; the rest of the keyboard is plain keys that do nothing (one mesh). The screen on the lid says what is held. A lamp hangs over it, it glows in the colour of the strongest effect going, and a strip along its front lights with it.
- **Focused on it** the camera stands over the player's head behind the laptop and looks past it at the party: the dance floor and the crowd fill the picture, the booth and the drum machine at its side, the keys and the hands along the bottom. The picture is not held steady (`View.steady` 0), so every effect is seen whole, the lens breathes with the kick as in the room. Tab looks down at the keys and the screen instead, and back.
- **The screen** (`LaptopScreen`): the names of what is held, big, in their colours, pulsing on the beat (or `HOLD A KEY`); the tempo as it is heard (half of it while slowed, `STOPPED`) and four beat lights; the song's tracks as bars behind the names; a tile for every effect in key order, its key, its name, lit while held, with a bar for how far it has taken over the sound.

### The effects

| Key | On the key | Engine parameter | The sound | In and out | The picture (`DeckFx`) | The party |
|---|---|---|---|---|---|---|
| 1 | LOWS | `lows` (0 to 1) | Bass only: a 24 dB an octave low-pass sweeps from 20 kHz down to 180 Hz, and the rest is made 3.5 dB louder | sweeps in over two steps, out over one | dark, heavy and soft, gone blood red, the edges closing in, thumping with the kick | |
| 2 | HIGHS | `highs` (0 to 1) | Highs only: a 24 dB an octave high-pass sweeps up to 1.2 kHz, 4.6 dB louder | two steps in, one out | only the edges are left: a blueprint, thin dark lines on washed-out white, finely lined | |
| 3 | FILTER | `cutoff` | The master filter closes to 220 Hz, as the sandbox's Z always did | 0.25 s closed, 0.4 s open again to where it was | the room's own: fog, blur, dark | the crowd sinks |
| 4 | CRUSH | `crush` (0 to 1) | Every sample held up to 14 times and four bits left | one step in, half out | big pixels (12 at 720 lines), five steps of each colour, dithered: an old console | |
| 5 | GLITCH | `fx` | The held stutter that was always there | | the glitch that was always there | hands up |
| 6 | GATE | `gate` | The music chopped into sixteenths in a pattern (`x.xx x.xx x.x. xxxx`), each open step letting 60% of itself through, 1 ms in and 3 ms out | on and off on a sixteenth | while it is shut the lights are cut: only what glows is left | |
| 7 | ECHO | `throw` | An echo throw: what plays while it is held is thrown into a ping-pong echo a dotted eighth apart (feedback 0.62), each repeat losing its lows (280 Hz) and highs (5 kHz); the music goes on, and the repeats ring on after it is let go | the send opens and shuts in 4 ms | copies of the picture ping-pong out of it, teal and pink, fainter each time, moving out together until the next repeat | |
| 8 | FREEZE | `freeze` | A beat of the music is taken into a cloud (a feedback network of eight delay lines) that does not fade while it is held; the music fades out under it in two steps | let go, the music is back on the next beat line and the cloud fades over 2.4 s | iced over: pale and blue, frost growing in from the corners like a window | everybody holds still where they are, and dances on, in time, when it is let go |
| 9 | SLOW | `slow` (0 to 1) | The whole song slows down like a tape, pitch and tempo together, to half speed (an octave down) | an S-curve over two beats in, one out | syrup: purple, the picture dripping, sagging and waving | the crowd dances in slow motion and the moving lights slow, by themselves: the song's own beat slows |
| 0 | STOP | `stop` | The tape stops: the speed falls to nothing in a beat (and the sound fades with it below a third of speed), and while it is held there is silence; let go, it gets going again in half a beat, from where it stopped | | the picture shuts down like an old television: squeezed to a bright line, then to a dot | everybody stops dead (the beat stops), and goes on |
| - | REWIND | `rewind` | A spin-back: the record is grabbed and flung backwards, what was just played (up to a second and a half of it) screams back past at up to 3.2 times speed, slowing to a stop in 1.1 s; then nothing while it is held | let go, the song drops in again from the top, on the one | the room swirls backwards round the middle as fast as it spins, with tape lines rolling up it; stopped, a paused tape, grey and snowy | the crowd dances backwards with the spin, then holds |

Everything can be held at once without blowing up (tested). Held together, bass only and highs only leave nothing: that is what they are.

### How it works

- **The `Deck`** (`src/gear/laptop/deck.gd`, `main.deck`) is the one place that knows what is held and by whom (`hold(effect, who)`, `let_go`, `held()`): the laptop's pointer, its keys, the number row on foot, and Q and Z, which moved there from the sandbox. Each effect is on while anybody holds it, and `Music` is told only of changes: `Music.set_param(name, 1)` and back to 0. The glitch is `fx` as before; the filter is the closing and opening the sandbox did (its constants are now `Deck.FILTER_CLOSED`, `FILTER_CLOSE`, `FILTER_OPEN`); letting go of the spin-back stops and starts the song (`Music.set_playing(false)` then `true`). A song loaded while something is held gets it again. Leaving the laptop lets go of whatever it held.
- **The engine** shapes every going in and out, so the timing is to the sample: the effects on the master bus are in `audio/core/src/deck.rs` (`Deck`, after the held stutter and before the master filter), the slowdown and the stop in `audio/core/src/speed.rs`. Each new parameter is in the `perform` group of `params.rs`, so it is played and never saved with a song, and the booth's encoders reach them too (two pages, `PERFORM A` and `B`). The ones that switch (`gate`, `throw`, `freeze`, `rewind`, `stop`) are on at 0.5 and above; `lows`, `highs`, `crush` and `slow` go as far as they are turned.
- **The slowdown and the stop change the speed of the whole engine.** `Engine::render` asks `Speed` whether the output can be handed through as it is (always, with neither asked for: then nothing at all is done differently). If not, the engine renders fewer frames than are asked for (`render_block`) and they are spread over the output by a four-point curve; the plain and the resampled sound are cross-faded over 5 ms on the way in and out, while the speed is still all but normal. So the sequencer, the synths, the echoes and the reverb all slow together, and so does the beat the engine reports: the crowd and the lights slow down and stop with the sound without being told. Stopped, the engine renders nothing (the song waits exactly where it was), and what it reports as rendered is still the frames of output, so `Music`'s timing is unchanged.
- **The gate, the freeze and the spin-back keep time** by the place in the song the engine hands the deck with every sample (`Engine::place`): the sixteenth line for the gate, the next beat line for letting the music back in.
- **What is heard** is reported back: `Music.deck(name)` is what the engine says each is doing right now, as heard (held back by the output delay like the rest), 0 to 1: `slow`, `stop`, `speed` (1 normal, 0 stopped), `lows`, `highs`, `crush`, `gate` and `gate_open`, `throw` and `echo` (how loud its repeats are), `freeze`, `rewind` and `spin`. Underneath it is `get_state()["deck"]`, named by `describe()["deck"]` (`DECK_VALUES` in `deck.rs`). `Deck.amount(effect)` turns those into one amount per key, the glitch and the filter included.
- **The pictures** are one full-screen pass of their own over the room's (`src/room/deck_fx.gd`, `shaders/deck.gdshader`, layer 2, a `BackBufferCopy` before it so it sees the room's pass), hidden and free while nothing is going. Everything it shows comes from `Music.deck`, so a picture comes and goes with its sound, rings on with the echo and stops with the tape. Its own clock slows and stops with the speed. It respects `PostFx.steady` (over another instrument it only colours the picture).
- **The crowd** reads it all through `DanceClock`, which reads `Music` only: the freeze holds its beat, the spin-back runs it backwards (`DanceClock.SPUN_BACK`), and let go it is back in time with the song at once.
- **On foot**, the number row holds the same effects as at the laptop (`Controls.DECK`, actions `deck_lows` to `deck_rewind`), and Q and Z still the glitch and the filter; read as held keys, so letting go anywhere lets go; nothing while seated. The hints gained a fourth line, `hold  1 lows  2 highs  3 filter  4 crush  5 glitch  6 gate  7 echo  8 freeze  9 slow  0 stop  - rewind`.
- **The renderer** holds any global parameter over a stretch of bars: `tools/render.sh --press slow=2:4 --press gate=3:4` (bars count from 1 and may be fractions).

### The laptop's ids and keys

Its parts are its keys, by effect: `lows`, `highs`, `filter`, `crush`, `glitch`, `gate`, `echo`, `freeze`, `slow`, `stop`, `rewind` (`tap=laptop/slow+` holds the slowdown in a screenshot run, `tap=laptop/slow-` lets go). Held with the pointer, a key is down while the button is; sliding the pointer along the row holds each key in turn.

| Key | Does |
|---|---|
| `1` to `9`, `0`, `-` | Hold an effect, as above. Any number at once. |
| Tab | Look down at the keys and the screen, and back at the party |
| `E` or Esc | Leave (letting go of everything the laptop held) |
| Right mouse button | Look around |

### What it costs

The engine, rendered offline (`tools/render.sh`, 64 bars with the effect held the whole time, the fastest of three, on this machine while three other agents ran their tests): on the empty song, where the tracks cost next to nothing, so the effect's own cost shows, and on the house song.

| Held | Empty song (153.6 s of audio) | Share of one core | House song (123.9 s, one run) |
|---|---|---|---|
| nothing | 2014 ms | 1.31% | 3135 ms |
| lows | 2087 ms | 1.36% | 3186 ms |
| highs | 2117 ms | 1.38% | 3236 ms |
| crush | 2003 ms | 1.30% | 3582 ms (noise) |
| gate | 2104 ms | 1.37% | 3209 ms |
| throw (echo) | 2070 ms | 1.35% | 3206 ms |
| freeze | 2203 ms | 1.43% | 3289 ms |
| rewind | 2029 ms | 1.32% | 3092 ms |
| slow (half speed) | 1130 ms | 0.74% | 1657 ms |
| stop, a bar of it | 2023 ms | 1.32% | 3102 ms |
| everything (with the glitch) | 1455 ms | 0.95% | 1998 ms |

- Each effect costs at most about a tenth of a percent of one core (the freeze, the dearest, about 1.2 ms per second of sound); the differences are close to the noise of a busy machine. Slowed to half speed the engine has half as many frames to make, so it costs half. Off, an effect costs a comparison a sample (the spin-back also keeps the last four seconds, one store a sample).
- Memory, allocated when the engine is made: the spin-back's four seconds of stereo (1.5 MB at 48 kHz), the echo's two 2.4 s lines (0.9 MB), the cloud's eight lines (0.1 MB), the speed's chunk of 1024 frames.

The pictures, measured with `dev/rave.tscn` (hidden window, 1280 by 720, the lo-fi song, crowd seed 3, from the laptop's own view with `rave-place` and `rave-measure`, the effect held from the start with `rave-set`; the last six seconds of 900 frames, a frame each):

| Held | Frame |
|---|---|
| nothing | 5.3 to 5.5 ms |
| lows, highs, crush | 5.4 to 5.7 ms |
| gate, echo, freeze | 5.0 to 5.4 ms |
| rewind, slow, stop | 5.2 to 5.8 ms |
| everything | 5.3 to 5.4 ms |

- The pass costs less than the frame-to-frame noise of a busy machine (a few tenths of a millisecond at most); it is switched off entirely while nothing is going. The laptop itself (a table, a laptop, eleven keys, one mesh for the other keys, a screen drawn every frame, a lamp and two small lights) adds nothing that shows.

### Decisions package D made

All first guesses, made to have something to try; each is the user's to overturn.

- **Eleven effects, on the number row**, at the laptop and on foot alike, so there is one map to learn: tone on the left hand (lows, highs, filter, crush, glitch), time on the right (gate, echo, freeze, slow, stop), the spin-back out at the end. Q and Z still do the glitch and the filter on foot.
- **The camera** is over the player's head behind the laptop, looking at the dance floor; the laptop takes the bottom quarter of the picture so the keys and the hands are seen. Tab is the other way round from the instruments: down at the keys.
- **The slowdown goes to half speed** (an octave down), over two beats, and comes back over one. It is the engine running slower, not an effect on the output, so the crowd and the lights slow with it; the song falls behind the clock on the wall and does not catch up.
- **The tape stop pauses the song**: let go, it goes on from where it stopped, not from where it would have been.
- **Letting go of the spin-back starts the song again from the top**, as a DJ drops a tune again after a rewind (the rack, when it comes, starts its first section). Inside the engine alone, the music is let back in on the next beat line.
- **The echo leaves the music playing** and throws it into the echo (a dub throw), rather than an echo out that takes the music away; its repeats are thinned so they do not muddy the bass.
- **The freeze holds one beat** (a frozen cloud), rather than a wash that keeps soaking up the music; the music fades out under it.
- **Bass only and highs only are sweeps** you hear move (two steps in), not instant kills, and both are made louder so taking half the music away does not just sound quieter.
- **The gate's pattern** is fixed, and its picture never goes fully black (what glows stays lit), to stay away from a hard strobe.
- **The pictures**: syrup for the slowdown, an old television for the stop, a swirl and tape lines for the spin-back, dark red for the lows, a blueprint for the highs, an old console for the crusher, the lights cut for the gate, ghosts for the echo, ice for the freeze.

### Limits

- Recording notes while the song is slowed or stopped lands them on the wrong steps: `Music` turns seconds into steps by the song's tempo, not the engine's speed.
- When package A makes one engine follow another's clock, a follower of a slowed or stopped party follows its slowed clock but not its pitch.
- The gate's pattern, the echo's time and the slowdown's depth are constants in `deck.rs` and `speed.rs`, not knobs.
- The spin-back plays back what the master bus heard before the deck (so not the deck's own effects).

### What nobody has verified

Nobody has heard any of it or seen any of it move. The sounds were judged from spectrograms, waveforms and numbers (`tools/render.sh --press`), the pictures from still frames a second or two apart, the crowd's slow motion, freeze and spin-back from tests that read its clock. Whether each effect is a joy to hold, whether the timings feel musical (the sweeps, the half-speed slowdown, the stop's brake, the spin), whether the echo and the freeze are loud enough against the music, whether the gate's picture flickers too much, whether the camera over the laptop shows enough of the party, and whether the spin-back starting the song again is wanted: all the user's to say.

## As built by package E

Cartridges as things in the room: the slot on every instrument (the part F builds on), slamming in, pouring on the bar line, the one held up over the head playing, empties that are written and named, the library shelf in the studio, a keyboard for each part in the party, each instrument's own length, and a sandbox key for random finds. The new code is `src/cartridges/` (`Cartridges`, `CartridgeThing`, `CartridgeKinds`, `CartridgePool`, `CartridgeLabels`, `CartridgePreview`, `CartridgeShelf`, `BlankBox`) and `src/gear/gear_slot.gd` (`GearSlot`). Tests: `tests/test_slamming_cartridges.gd`. Nobody has played or heard any of it.

### How it plays

| | |
|---|---|
| **The shelf** | In the studio, against the wall at -X (`Studio.SHELF`). Every found cartridge (B's 37) and every one of the player's stands on it, label out, at the start: a board for each kind (the drum machine's at the bottom, then bass, keys, lead), lo-fi on the left half and house on the right as you face it, a sign along each board's edge; the player's own on the top ("YOURS"), more on the floor in front when the top is full. Real boards: put a cartridge down on it, knock them off, throw them. |
| **F** at a cartridge | Grab it, as anything else: it whips overhead (Big Walk's lift). The hint names it: `F  grab Sunday morning Rhodes`. |
| **Held overhead** | Silent, since the polish round after iteration 7 (the user, after playing: "I hate the feature that makes the cartridges play when it's on top of your head while holding, that's dumb, holding a cartrdriges doesnt affect the song playing"). It used to play, quietly, in time with the loop of where you are. Only the shelf's pointer is heard now (G). |
| **R near an instrument** | Dropped, put down, thrown or kicked: if it comes within 1.3 m of an instrument's slot (`GearSlot.REACH`) it is pulled in and slammed home (0.11 s, faster and faster), the instrument jumps with a flash in its colour and its screen says the name and `drops in on the one`; on the next bar line it pours (every note, knob, the sound, the length; for drums the tempo, swing and kit too) and the screen says `IN`. With the loop stopped it goes in at once. A slot that is full has its old cartridge knocked out, up and over the player's side, by the new one. Near a slot that would take it, the hint says `R  drop it in`. |
| **A wrong one** | Pulled to the lip, stopped, and spat back the way it came with a red flash and the instrument shaking its head. No message. A slot beckons (its mouth breathes) when what you carry would go in. |
| **F at a cartridge in a slot** | Takes it out (it is a thing in the room like the rest). The instrument keeps what it was poured. |
| **The crate of empties** | On the studio's back table (`Studio.TABLES[1]`): four grey empty cartridges standing in a crate that says `EMPTY CARTRIDGES   TAKE ONE`. Take one and another drops in 0.7 s later; it never runs out. |
| **An empty one in a slot** | Pours nothing; the screen says `EMPTY CARTRIDGE  play something, then press WRITE`, the mouth glows white and the WRITE button beside it blinks. Focus on the instrument (E), play and change it as always, press **WRITE**: what the instrument holds is captured into the cartridge, once and for ever, saved as a file of the player's at once, and the grey shell becomes the instrument's colour with a crooked yellow sticker. |
| **Naming** | Right after WRITE, the computer keyboard types: letters (Shift for capitals), digits, spaces, punctuation, Backspace to rub out, **Enter** to keep it (Esc too, without leaving). Nothing plays meanwhile. The name shows on the screen and, letter by letter, in pen on the cartridge's sticker. Nothing typed: it keeps the name it was written under, `My drums 1`. Leaving, pressing another part or pulling the cartridge out also keeps what was typed. WRITE again on a written cartridge does nothing. |
| **C** on foot | Four random found cartridges of one genre that play together (a drum loop, a bass line, chords, a lead: B's `CartridgeFinds`) drop from above in front of the player. Sixteen at most lie about; the oldest go. |
| **H** | Also puts every cartridge back on the shelf where it belongs (the player's new ones among them), empties the slots (the instruments keep what they were poured), fills the crate, and takes away what C dropped. |

The hints' second line is now `T  new thing      Y  new alien      C  cartridges      G  gravity: normal      L  lift off`.

### A cartridge as a thing

- **`CartridgeThing`** (`extends Thing`): `cartridge` (B's data; null for an empty one), `slot` (the `GearSlot` it is in), `home` (its place on the shelf), `dropped` (by C), `flying` (seconds since it left the hands while a slot may catch it), `refused_by`. `is_blank()`, `hold_cartridge(c)` (what writing does: it changes kind where it is), `title()`, `called()` (what the hints call it). Made only by `CartridgePool` (`take_cartridge(cartridge, place)`), a `ThingPool` of its own with a cap of 600, so the junk's cap of 60 never takes a cartridge of the collection away.
- **`CartridgeKinds`**: the `ThingKind` of a lane and a look (`for_cartridge(c)`, `named(lane, look)`). Shape for the kind: a synth part's is tall and narrow, 0.24 × 0.29 × 0.06 m, with grip ridges; a drum machine's wide and squat, 0.32 × 0.24 × 0.065, its top part narrower like an old console's. Colour for where it goes: the shell is its lane's colour in the song (`Song.layout()`: the kick's red for the drums, the bass's blue, the keys' teal, the lead's violet). The look: found ones a printed white label with a band of the shell's colour, the player's a crooked yellow sticker, empties grey with a blank label (one shape, synth-sized, that fits every slot). 0.5 kg, one box to collide, gold contacts on the back. Nine kinds in all, one mesh each, the one material every thing has.
- **The name** (`CartridgeLabels`): every cartridge of a kind shares one mesh and one material, so the name is lettering (`Label3D`) lent to the cartridges near the player, the way the crowd lends bodies: `LENT` (36) labels, to the written cartridges within `NEAR` (4.2 m) of the player, nearest first, and always to the one in the hands. A lent label is a child of the cartridge, so it moves with it for nothing; who has one is looked at again every 0.15 s. Two lines: the name, wrapped to the label (in pen on the player's), and `BASS   LO-FI   4 BARS` under it.

### The slot (`GearSlot`), for F

A `Node3D`: a dark pod with a mouth on top lit in the colour of what it takes (warm white for several kinds), and on a flat in front of the mouth a WRITE button when an instrument puts it there. Its origin is the middle of the mouth, its +Y out of it, its +Z towards the player: a cartridge stands in it upright, sunk `SINK` (7.5 cm), its label to +Z.

```gdscript
var slot: GearSlot = GearSlot.new([Cartridge.BASS])      # the kinds it takes; [] is every kind
slot.takes_blanks = true          # whether an empty one goes in (default)
slot.music = Music                # pours into / writes from this; null: it only holds
slot.into = func() -> int: ...    # the synth track a synth cartridge pours into (default: its own kind's)
slot.writes_as = func() -> StringName: ...   # what an empty one is written as (default: the one kind it takes)
slot.reach = 0.3                  # how near a cartridge must come to be caught (default 1.3 m)
slot.host = some_node             # what jumps with the clunk (an instrument's body)
add_child(slot)                   # it joins the group GearSlot.GROUP
```

- **Signals**: `went_in(thing)` (slammed home, before any pouring), `came_out(thing)` (grabbed out, knocked out, ejected, or `let_out`), `refused(thing)` (spat out), `poured(cartridge, bar)` (what went in took over the song as heard: `bar` counted like `SongPlayer.bar_count`, -1 if the loop was stopped), `written(cartridge)`.
- **State**: `docked` (the `CartridgeThing` in it, or null), `pending` (the handover on its way, or -1), `is_pouring()`, `beckoning` (set by `Cartridges`), `naming` and `typed`, `went_in_at`, `poured_at`, `refused_at` (msec, for whatever lights itself by them).
- **Calls**: `accepts(thing)`, `mouth()`, `can_catch(thing)`, `catch(thing)` (pull it in, or to the lip and spit it out), `insert(thing)` (in at once, no flight: for laying things out and tests), `let_out(thing)` (it was taken out), `eject()` (out, up and away), `write()` (an empty one in it captures `music`, saved to `Cartridge.save_dir`, named "My bass 3" until named; null if there is nothing to write), `rename(title)`, `start_naming()`, `type_key(event)`, `finish_naming()`, `draw(canvas, rect, big, small)` (for a screen: the name being typed, or a moment's banner), and `GearSlot.best_for(thing, slots)`, `GearSlot.rename_cartridge(cartridge, title)`, `GearSlot.first_name(kind)`.
- **Pouring** is `CartridgeSlot.pour_on_bar(cartridge, into, at_bar)` (new in B's class): it stages a copy of the song with the cartridge poured in (`CartridgeSlot.staged`, exactly what `pour` would leave, tested) and hands its tracks over with A's `hand_over` at the next bar line, the drums with `tempo`, `swing`, `fill_length`, `roll_rate` and the kit's label. While stopped A's handover lands at once. A second cartridge slammed into the same slot before the first has landed calls the first off (`cancel_hand_over`) or, if it is landing already, waits for it and goes in on the bar after. A cartridge pulled out before its bar line still lands: the instrument read it when it went in.
- **For a rack**: give each slot `music = null`, a small `reach` (the slots are close together; a cartridge goes to the nearest slot that would catch it), and listen to `went_in` and `came_out`; pour yourself with `CartridgeSlot.pour_on_bar(cartridge, -1, bar)` on the bars of your sections. Several slots in a row need no more than this: `Cartridges` finds every slot in the game by its group.
- **On an instrument**: `instrument.add_slot(slot, onto, at, jumps, lean)` puts it there with a WRITE button (`write`, the id the tools use: `tap=drums/write`), points it at the instrument's song player and makes the instrument jump with it. `Instrument` then sends every key to the slot first while a name is typed (`GearSlot.type_key`), finishes naming on leaving or on any other press, and calls `_cartridge_in(thing)` on the instrument when something goes in (the studio's keyboard turns to the cartridge's part there). The screen draws `slot.draw(...)` over itself (both instruments' screens do).

**Catching** is not the slot's to watch for. `Cartridges` hears the grabber's `released` (every way but tossing over the shoulder) and follows that cartridge for `FLIGHT` (2.5 s, or until it sleeps); every physics frame it offers it to `GearSlot.best_for` among the game's slots, and the nearest that would catch it does. So a cartridge dropped, put down, thrown or kicked near a slot goes in, and one lying about, or knocked against a slot by something else, does not. On the grabber's `grabbed` it tells the slot (`let_out`).

### Where the slots are

- **Keyboard**: behind the far edge of the panel at its left end (over the TRACK buttons), raised a little and leaning 0.5 rad towards the player (`KeyboardBody.SLOT_AT`, `SLOT_LEAN`), so that in the close view the cartridge stands up at the top left with its label to the camera and WRITE in front of it; on foot it sticks up from the back of the instrument, seen from the crowd too.
- **Drum machine**: on the table behind the faceplate, over the voice knobs (`DrumBody.SLOT_AT`, `SLOT_LEAN`).
- A keyboard's slot takes its own part's cartridges (the party's three) or any synth part's (the studio's, which turns to that part); the drum machine's takes drum cartridges. All take empties.

### Writing and naming

`slot.write()` is `CartridgeSlot.capture(kind, "My bass 3", Cartridge.PLAYER)` of the instrument's song player, saved at once with `Cartridge.save_file(Cartridge.free_path(title, Cartridge.save_dir))`; the thing then changes kind (`Thing.change_kind`, new: a thing can become another kind where it is). Naming writes the file again under the new name and removes the old one (`GearSlot.rename_cartridge`). Typing: the slot takes the key's `unicode`, or for a key event without one (a test's, a screenshot run's `key=M`) the letter, digit or space of the key, lowercase unless Shift is held. `Cartridge.save_dir` (new: a static, `USER_DIR` unless a test points it elsewhere) is where the player's cartridges are written and read from; the tests use `res://.shots/tests/my_cartridges` and put it back, and a screenshot run or a headless game that does not say otherwise writes to `res://.shots/cartridges` (`Cartridges.LOOKING_DIR`), never into the player's folder.

### The preview over the head

Taken out in the polish round after iteration 7 (see the table above): `CartridgePreview` plays only `pointed`, the shelf's (G), and what follows describes how it plays that. `held_up()` is gone, and with it the shelf's playing the one in its hands and the taken one playing on as it goes over the head.

`CartridgePreview` (`cartridges.preview`) watches the grabber: a written cartridge in the hands, over the head (carrying or winding up a throw), plays. It is A's recipe: a `SongPlayer` of its own, `songs/empty.json`, stopped, on a bus `Preview` (made once, into Master, at -7 dB, `CartridgePreview.VOLUME_DB`), the song's key set to the leader's and the cartridge poured in at once (B's `pour`), then `follow(leader)` and `set_playing(true)`. The leader is `main.music_at(player)`: the party's song, or the studio's. Each frame: through the door it follows the other one (and pours again if the key differs); a stopped leader makes it play alone (`follow(null)`, at the leader's tempo, or a drum cartridge's own), and it follows again when the leader starts. Lowered or let go of, the player is freed (`queue_free`; its playback goes with it). One at a time: only one thing is ever in the hands.

### The party's keyboards

`SynthKeyboard.new(plays, part)` plays one part (`fixed_part`): its TRACK buttons are one, `PART`, lit in its colour; the number keys do not switch it; its red button is `WIPE BASS` (its own track only); its prompt is `E  play the bass keyboard`. With no part it is as before (the studio's: all three, and the red button wipes all three). `playable_tracks()` is what it can play.

| | Origin | The player stands | Tools call it |
|---|---|---|---|
| Keys keyboard (front row, as before) | (-3.8, 1.3, -8.0) | (-3.8, 1.3, -8.8) | `keyboard` |
| Bass keyboard (second row, behind the drum machine) | (5.8, 1.3, -10.6) | (5.8, 1.3, -11.4) | `bass_keyboard` |
| Lead keyboard (second row, behind the keys) | (-5.8, 1.3, -10.6) | (-5.8, 1.3, -11.4) | `lead_keyboard` |

The outer places of the second row package F kept, each reached from the top of the ramp on its side; the inner two and the left section beyond the ramp top (for F's rack) stay free. The chair and the cone that stood behind the gear moved to (3.0, -12.1) and (-3.0, -12.3). **A keyboard is in reach only from the side its keys are on** (`SynthKeyboard.in_range`, `FAR_SIDE`): without that, the second row's keyboards were nearer than the front row's gear at the end of the walks to it. `main.keyboard`, `main.bass_keyboard`, `main.lead_keyboard`.

### Each instrument's own length

`BarPager.tracks` (a function returning the instrument's track indices: the drum machine's eight, a keyboard's one) makes `LENGTH` set those tracks' length only (`SongPlayer.set_track_length`, with the same rule for repeating into empty bars) and makes the pages, the bar buttons, the step lights, the playhead and the screens show the instrument's own loop: `pager.length()`, `bars()`, `step()` (the song's step modulo its length), `playing_bar()`. The song is as long as its longest track.

### Edits outside the new files

- `src/props/thing.gd`: `change_kind(kind)` (what `_init` did, callable again) and `called()` (what the hints call it). `src/props/grabber.gd`: the hint uses `called()`. `src/props/thing_pool.gd`: `_make(kind)` for a pool of something more than `Thing`, and its loops skip frozen things (held, or put away in a slot) rather than held ones.
- `src/music/cartridge_slot.gd`: `pour_on_bar`, `staged`, `tracks_for`. `src/music/cartridge.gd`: `save_dir`.
- `src/gear/instrument.gd`: `add_slot`, the WRITE press, keys to the slot while naming, `_cartridge_in` (it has exactly the linter's 20 public functions now). `src/gear/bar_pager.gd`: own lengths. `src/gear/keyboard/` and `src/gear/drums/`: the slot, the part, own lengths in the lights and screens, the naming hint.
- `src/main.gd`: the three keyboards, `cartridges`, and the hands' hint through `cartridges.hint_for`. `src/gear/gear_screen.gd`: a screen is drawn again only within 9 m of the camera (see "What it costs"). `src/room/party_room.gd`: `BASS_KEYBOARD_POSITION`, `LEAD_KEYBOARD_POSITION`. `src/props/sandbox.gd`: C, putting the cartridges back, the hint, the chair and cone moved. `src/core/controls.gd`: `new_cartridges` (C). `dev/rave.gd`: `rave-hand`, `rave-slot`, `rave-finds`, `rave-cartridges` and a line about cartridges in `rave-measure`.
- Tests changed for own lengths and the locked party keyboard: `test_wipe_and_length.gd`, `test_synth_keyboard.gd`.

### What it costs

Measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, the lo-fi song, crowd seed 3, 900 frames, the last second), runs alternated with `main` as it was before this package (`1eaefb0`, the same engine), two rounds, on this machine while other agents worked:

| | Frame | Draw calls | Nodes |
|---|---|---|---|
| `main`, the player at the door | 5.2 to 5.3 ms | 951 | 2847 |
| This branch at first, at the door | 7.3 to 7.7 ms | 1484 | 3689 |
| of which the two new keyboards (the same without them) | 1.7 to 1.9 ms (5.6 to 5.8) | 502 | 652 |
| of which the six slots | 0.2 to 0.4 ms | 60 | |
| of which the cartridges (42 at rest, in the studio) | nothing that shows (7.4 to 7.7 without any) | | 84 |
| **This branch, at the door** (instruments' screens drawn only within 9 m) | **4.8 to 5.2 ms** | 1216 to 1249 | 3689 |
| `main`, in the studio facing the bare wall | 5.6 ms | 626 | 2841 |
| **This branch, in front of the shelf** (42 cartridges, 36 labels lent) | **5.0 to 5.1 ms** | 598 | 3791 |
| Before the screens' change, in front of the shelf: with labels / without labels / no cartridges at all | 7.5 to 7.8 / 7.45 to 7.7 / 7.5 to 7.6 ms | 833 / 761 / 756 | |
| The same, with 100 more cartridges on the floor in front of it, asleep | 8.0 to 8.25 ms | 857 | 3991 |

- **A keyboard costs about 0.8 ms a frame wherever it stands**: half lighting its parts from the song, half drawing its screen into a picture. Two more of them were 1.8 ms. So an instrument's screen (`GearScreen`) is now drawn again only while the camera is within 9 m of it (it keeps its last picture, which nobody can read from further off anyway), and every party instrument's screen rests while the player walks the room: the game is now as cheap as before this package at the door, and cheaper in the studio, with two keyboards more. The lights were left as they are (they are what is seen of the stand from the dance floor).
- **A cartridge at rest costs nothing that can be measured**: it sleeps, has no script, and a label is lent only near the player. 100 more at rest in view cost about 0.5 ms (24 more draw calls; the rest is nodes and culling).
- **The labels**: 36 lent cost about 0.1 ms and 72 draw calls (a name and a line under it, two `Label3D`s each).
- **The preview**: making its song player is 3.4 to 3.6 ms, once, as the cartridge goes up (a frame's hitch). Its engine, timed with the offline renderer on the song it plays (Sunday morning Rhodes on an empty song, 64 bars at 78 BPM): 4.42 s for 196.9 s of audio, 2.2 % of one core, against 1.35 % for the same engine with nothing in it. It is freed when the cartridge comes down, so it costs nothing otherwise. The frame did not change with it playing (within the noise of a busy machine).

### Decisions package E made

All first guesses, each the user's to overturn.

- **Dropping near is slamming in.** Any way of letting go (drop, put down, throw, kick) within 1.3 m of a slot that takes it puts it in, pulled the last of the way. Big Walk puts a lantern back on its stand when you use it while aiming at the stand; this is the same idea with the let-go button, and a throw from across the room that passes close enough is caught. Tossing over the shoulder (sitting down with full hands) never goes in.
- **A full slot takes the new one**, knocking the old one out, up and towards the player.
- **A wrong one is spat back** the way it came; the slot does not take it again until it has been in the player's hands.
- **Pouring on the next bar line**, at once while stopped, and **a cartridge pulled out before its bar line still lands**.
- **Empties are one grey kind that fits every slot**, and become the instrument's kind and colour when written. Found and the player's are told apart by the label: printed white with a band of colour, or a crooked yellow sticker written in blue pen.
- **The slot on the instruments**: behind the far edge, at the top left of the keyboard and over the voice knobs of the drum machine, leaning towards the player, WRITE in front of the mouth. It is the one place on each instrument that the close view still shows and that is in reach on foot; the cartridge's label is near the top of the close view (partly under the line of hints).
- **Naming on the computer keyboard**, right after WRITE, at the instrument, the letters typing instead of playing until Enter; Esc keeps the name too and does not leave. The name starts as "My bass 3". The file is written when WRITE is pressed and again under the name.
- **The crate of empties is in the studio only** (the back table); empties are carried out to the party like anything else. No more than 16 lie about.
- **The preview** is 7 dB under the music, plays alone where the song is stopped (the studio at the start), and does not duck the part it would replace.
- **The party's keyboards**: bass behind the drum machine and lead behind the keys, at the outer places of the second row, reached up the ramp on their side; the keys keyboard stays where it was. Each is in reach only from its keys' side. **The studio's keyboard keeps all three parts** and turns to the part of a cartridge put into it; its red button still wipes all three. A party keyboard's red button wipes its own part.
- **Writing in the studio's keyboard** captures the part it is on.
- **C** for the random finds (on foot nothing else had it), four at a time, sixteen lying about at most.
- **H puts the cartridges back too**, the player's new ones on the shelf with the rest, and takes the finds away.
- **The shelf**: four boards by kind, two halves by genre, the player's own on the top. 1.52 m high, so a cartridge held overhead clears it and can be dropped on it.
- **Instrument screens rest beyond 9 m** (see "What it costs"): a change to every instrument, made because the two new keyboards cost 1.8 ms a frame.

### The limits

- **Sizes**: a synth cartridge is 24 cm wide, a drum one 32: big enough to read over the head, small enough for the shelf. Over the head, the hands cover the bottom of the label, and the line under the name.
- **The close view** shows the cartridge in a slot near its top edge, part of it under the line of hints; its name is on the screen while it goes in.
- **Labels are only for the nearest 36** within 4.2 m: a long shelf seen from its end has some blank labels until the player is near.
- **One genre per half of a board**: a third genre would split each board in three; a big collection of the player's goes on the top and then the floor in front, unsorted beyond kind and name.
- **The preview plays the cartridge on an empty song**: the instrument it would go into keeps playing its own part under it, and a drum cartridge previewed over the party plays at the party's tempo, not its own.
- **Physical edge cases**: a cartridge knocked off the shelf lies where it falls until put back (H, or by hand); a cartridge standing on the shelf can be knocked over by another being put down next to it.
- **A song loaded over it** (N, the booth's LOAD) replaces what was poured, and the cartridge stays in the slot though the instrument no longer plays it; whatever was still on its way is forgotten.

### What nobody has verified

Nobody has played or heard any of it. Whether the slam feels like a slam (the pull, the jump of the instrument, the flash), whether dropping near a slot is too eager or not eager enough (1.3 m), whether a part dropping in on the one sounds clean, whether the preview is loud enough over the party (-7 dB) and whether it sits in time by ear, whether the shelf reads as a library from across the studio, whether the labels are big enough, whether typing a name at the instrument is natural, and whether the walk from the shelf to the party's gear is too long with a cartridge over the head: all judged from frame sheets, tests and numbers. The mouse has not clicked WRITE: tests and screenshot runs press it. The second-row keyboards were only reached by scripted walks.

## As built by package F

The rack: a cabinet on the DJ stand where the song is built from cartridges, section by section, and played by pouring each section into the party's instruments on its bar line. The code is `src/gear/rack/` (`Rack`, `RackSong`, `RackTransport`, `RackSlot`, `RackBody`, `RackHold`, `rack_light.gdshader`), and one new call in `CartridgeSlot` (`pour_together`). Tests: `tests/test_the_rack.gd` (16, through the real game). Nobody has played or heard any of it.

### Where it stands, and what it looks like

- **Against the back wall of the outer section beyond the left-hand ramp**, facing the room (`PartyRoom.RACK_POSITION`, (-8.9, 1.3, -12.47), turned 0): its left end at that section's outer rail, its back just in front of the equalizer wall, its right end at x -6.85, clear of the way up the ramp to the lead keyboard. It is 4.1 m wide, 2.9 m tall with its marquee (4.2 m over the dance floor) and 0.38 m deep. The player stands in front of it, the party behind them.
- **The cabinet**: four shelves, one for each of the party's instruments, from the bottom: drums (the kick's red), bass (blue), keys (teal), lead (violet), the instrument's name lit on the wing at the left of each. Eight slots across each shelf, one for each section, section 1 on the left. Every slot is E's `GearSlot` (`RackSlot`), but drawn by the rack: a black mouth with a lit lip, and behind where the cartridge stands a backlit plate in its row's colour, so a cartridge in it stands against a glow. Under each slot a small STOP. Over the shelves a header for each section: its number (a button), a strip with one light for each of its bars (the playhead), and five small buttons for its length (1, 2, 4, 8, 16 bars). On top a **marquee**: a big numbered light for each section, which fills from the bottom as that section plays, so that the whole room can see where the song is. On the wing, a big green PLAY and an amber LOOP. On the floor in front of the wing, a green pedal.
- **Lit from the song** (all from `Music`): the section playing is a band of gold (its number, its marquee light filling, its bar strip running, its silent slots faintly gold), and its cartridges' plates pulse with their parts' levels (`Music.level`; the drums with the loudest of the eight); an empty slot that carries on what came before it shows a fainter run of its row's colour that moves on while the song plays, and the cartridge heard from an earlier section glows too; a stop is a lit red STOP, brighter in the section playing; the next section blinks on the beat before it lands; a slot flashes white as a cartridge slams in, and red when a STOP is pressed under a cartridge; the slot something would go into breathes white, with the cartridge ghostly in it. Sections after the last one with anything in them are dark.
- Cheap: the cabinet is one mesh with vertex colours, every light one multimesh (`rack_light.gdshader`), every button one `GearPadField`; the slots light nothing themselves. Small lettering (STOP, the length numbers) is not drawn from further than 7 m.

### How it plays

| Where | What | Does |
|---|---|---|
| On foot | carry a cartridge to it | The slot of its own row in the section it is held over beckons, and the cartridge shows in it, ghostly; the hint says `R  drop it in` |
| | R (drop, put down, throw) | It is slammed into that slot (E's pull and clunk), even from over the head into the bottom row. A full slot's cartridge is knocked out. The rack takes no empty cartridges |
| | F | Takes out the cartridge in the rack nearest where the middle of the picture meets it, among those beside the player (look up for the lead, down for the drums); the hands' outline shows which |
| | jump on the pedal | Starts the song, or stops it |
| | E | Work the rack (focus). A cartridge in the hands comes along into the rack's hands |
| Working the rack | click a cartridge | Into the hands (low in the middle of the picture, between them, its name on it) |
| | click a section (any slot of it) | The cartridge in the hands goes into its own row there, flying in; one already there comes into the hands instead. Hovering shows where it would go |
| | PLAY, or Space | Starts the song from section 1 (on the next bar line if the party's song is playing, at once if not), or stops it |
| | a section's number, or 1 to 8 | Goes to that section on the next bar line (it blinks until then); with the song stopped, starts it there |
| | LOOP, or L | The section playing goes round instead of moving on |
| | a section's 1 2 4 8 16 | How many bars it is |
| | STOP under a slot | The part stops there (silent from that section on); again, it carries on. Not under a cartridge (the slot flashes red) |
| | Tab | Looks at the party, over the stand; Tab again, back |
| | E or Esc | Leaves; a cartridge in the rack's hands is over the player's head again |

The tools call it `rack`: `tap=rack/play`, `tap=rack/loop`, `tap=rack/section:2` (section 3), `tap=rack/bars:2:4` (section 3 four bars long), `tap=rack/stop:1:3` (the bass's STOP in section 4: rows are 0 drums, 1 bass, 2 keys, 3 lead), `tap=rack/slot:3:6` (the lead's slot in section 7; with a cartridge in the hands any slot of a section puts it into its own row there), `hover=rack/slot:3:6`. The walk from the door up the left-hand ramp to its middle, focusing on it: `5:move_forward+,71:move_left+,221:move_left-,366:move_forward-,368:move_left+,392:move_left-,410:interact`; moving left for longer or shorter stands the player in front of another section. `dev/rave.tscn` gained `rave-rack=demo` (the rack holds the demo song below), `rave-rack=play` (and plays it; `play:3` from section 4), `rave-rack=none`, `rave-rack-song=PATH` (writes its song as a song of sections) and two views, `rave-view=rack` and `rave-view=rackfloor` (from the front of the dance floor).

### What a section plays: empty slots carry on

What a row plays in a section is what is written there (`RackSong.written`): the cartridge in its slot; or, if the slot is empty, whatever that row played in the section before, carried on; or silence, if its STOP is set, or if nothing came before it. **Carrying on never wraps**: at the top of the song a row with nothing in section 1 is silent. **The song is as long as its last section with anything in it** (a cartridge or a stop); after it, the rack goes back to section 1. A wholly empty section in between carries everything on for its bars.

So a drum loop put in section 1 plays until a section with other drums or a drums STOP, and its light runs on along its shelf. The price of one object per slot: a part that has stopped comes back only with another cartridge (a different one, or a copy written from an empty one at the instrument). A button for "this part again" was left out on purpose: it is a shortcut, and physical comes first.

### How it plays them (`RackTransport`)

- **By pouring**, as decided: a section's parts are handed over to the party's instruments together in one handover (`CartridgeSlot.pour_together`, A's `hand_over`), exactly on the bar line it begins on, and every section **starts the song's loops from their top** there (`restart`), as the renderer's sections do. Each instrument then shows what plays and can be played on top.
- **Moving on** (at the end of a section, to the next): only the rows whose part changes are handed over. A row that carries on is left alone, so **what the player did to it (notes played, knobs turned) goes on** until the rack gives that instrument something else. Going round from the last section to section 1 is moving on too: a cartridge in section 1 that is still playing at the end is not poured again.
- **Launching a section** (PLAY starts section 1, a section's button that one): every row as written there, poured afresh, so what was played on top is gone. On the next bar line if the song plays; at once if it is stopped, which starts it.
- **A change to the section playing** (a cartridge slammed in or out of it, or into an earlier section that carries on into it; a STOP pressed): that row on the next bar line, without starting anything again. In the last bar or so of a section it is left to the next section's bar line (if the next section carries that row on, it comes in there).
- **The next section's handover is asked for at the start of the section's last bar**: a bar ahead, never late. One of the rack's handovers is on its way at a time; if what it brings changes (a cartridge into the next section, a stop, a length), it is called off and asked again while at least a quarter of a bar is left, and otherwise what changed comes in on the bar line after.
- **Bars are the song's own time** (`Music.bar_count`), so the laptop's slowdown slows the sections and the tape stop holds them (tested: slowed, the next section lands on its bar line; stopped, nothing moves).
- **The spin-back**: letting go of it starts the song again from the top. The rack hears it first (`Deck.restarting`, new) and plays **the section it was in again from its top**: what was on its way to the next section is called off, so nothing drops in on the drop by accident. (If it was already landing, a step before its bar line, the next section drops in instead.) Tested: the next section then lands its own length after the drop.
- **Stopped from anywhere else** (the booth, an instrument's play button): the rack stops arranging. **Another song** (N, the booth's LOAD): the rack lets go, the new song plays, the cartridges stay in the rack, and PLAY takes the song over again.
- **An instrument's own slot meanwhile**: a cartridge slammed into an instrument whose track the rack has on its way (the next section) now waits until that has landed and then goes in on the next bar line (before, its pour was refused and it stayed in the slot without pouring); it lasts until the rack gives that instrument something else.
- **Stopping** (PLAY again, Space, the pedal) stops the song; the instruments keep what was last poured. **An empty rack does not play** (PLAY flashes red).

### Keeping it

The rack remembers what is in it between games: each slot's cartridge (its file), the stops and the lengths, in `user://rack.json` (`Rack.save_path`), written whenever any of it changes and read when the game starts (the cartridges are taken off the shelf into their slots). It is empty the first time. Screenshot runs and headless games neither read nor write it (`save_path` is empty there); the test that checks it uses `res://.shots/tests/rack.json`. **H (put everything back) leaves the rack alone** (`GearSlot.keeps`): its cartridges stay, and the shelf does not get copies of them; the instruments' own slots are emptied as before.

### Hearing it

`Rack.sections_text()` (and `--arg rave-rack-song=PATH` in `dev/rave.tscn`) writes the rack's song as a song of sections for `tools/render.sh`, staged by the same `CartridgeSlot.staged_together` that playing it uses: the party's song for everything else (as in the game, the lo-fi one's master section and tape), every row in section 1, then what changes on each bar line, once through and section 1 again.

**The demo** (`Rack.fill_demo`, `--arg rave-rack=demo`), from house's found cartridges: section 1, 4 bars, Minimal tick; 2, 4 bars, Organ donor comes in; 3, 8 bars, Four to the floor, Midnight pads and Marimba steps (everything); 4, 4 bars, a breakdown (drums and bass stopped, the keys and lead carry on); 5, 8 bars, a drop with Garage skip, Offbeat sub and Chord memory stabs. Rendered (28 bars and section 1 again, 63.5 s): peak 0.70, -28.4 dBA by ear, the tempo stepping 118, 122, 124 with the drum cartridges. Every section came in on its bar line; in the spectrogram and the waveform each part comes in and goes exactly there, the kick keeps its spacing across every edge, the bass and drums stop on the breakdown's bar line, and going round cuts the keys and lead on section 1's. A render with every section one bar long showed the same up close: no gap, no doubled or cut hit, nothing that looks like a click.

### What it costs

Measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, the lo-fi song, crowd seed 3, 900 frames, the last second), `main` as it was before this package (`a050b85`) and this branch run alternately, three rounds, with the rack empty, full and playing (`rave-rack=play`), and taken away (`rave-rack=none`); at the door, and standing in front of the rack (`rave-place=-8.9,1.3,-11.3,0`). Another agent was running tests on the machine all along: the whole frame swung by 2 ms between identical runs, more than anything the rack does, so what the rack costs is read from its own numbers.

| | Draw calls | Nodes | The rack's lights (script, a frame) |
|---|---|---|---|
| `main`, at the door | 1249 | 3687 | |
| This branch, at the door, the rack empty or full and playing | 1274 to 1278 | 3950 | 0.07 to 0.08 ms |
| `main`, where the rack stands (facing the equalizer wall) | 346 | 3681 | |
| This branch, standing at the rack, empty | 415 | 3944 | 0.19 to 0.20 ms |
| The same, full and playing (32 cartridges, their names lent) | 432 | 3968 | 0.19 ms |
| Before the lights were made cheaper (below), anywhere | | | 0.24 to 0.39 ms |

The whole frame, for the record: at the door `main` 8.3 to 10.0 ms and this branch 7.1 to 10.0 ms; standing at the rack `main` 5.0 to 5.7 ms and this branch 4.6 to 7.4 ms. Within the noise.

- **The rack costs about 25 draw calls from across the room** (the cabinet, the lights and the buttons are three meshes; the lettering that is drawn from afar, the row names and the section numbers, is the rest) **and about 70 to 90 up close** (the small lettering, the cartridges and their names), and 263 nodes, most of them its 32 slots and its buttons as parts.
- **Its lights are worked out in script every frame while the camera is within 12 m and turned towards it** (0.2 ms), and every third frame otherwise (0.07 ms a frame): from across the room a pulse at twenty a second is enough. Before that, every frame wherever the player was, it was 0.24 to 0.39 ms. The 32 slots do nothing every frame themselves.
- **The engine**: a section is one handover on its bar line, which costs nothing measurable (package A: a handover of every track on every bar renders as fast as none). What the transport works out every frame (four rows' plans) was not timed on its own.

### Decisions package F made

All first guesses, each the user's to overturn.

- **Where**: against the back wall of the left-hand section, facing the room, rather than a desk facing the crowd: four rows of eight cartridges (the drum ones 32 cm wide) need 4 m across, which only fits along the back; and a wall of lit slots reads as the song from the stand and, with its marquee, from the dance floor. The price: working it, the player has their back to the party; Tab turns round.
- **Drums at the bottom, lead on top**, like the shelf. Section 1 on the left.
- **Empty slots carry on, stops silence** (the lead's suggestion, kept): Ableton's session view with stop buttons only where you put them. Carrying never wraps round.
- **Every section starts the song's loops from their top**; moving on keeps what was played on top of a part that carries on; launching a section (PLAY, its button) pours it afresh.
- **Sections are 8 bars** to begin with; 1, 2, 4, 8 or 16.
- **Which slot**: the row is the cartridge's (it knows where it goes). On foot the section is the one it is held over, and taking one out is by looking at it; working the rack, the pointer reaches every slot and is the easy way (after the user found the shelf's top and bottom hard to reach on foot).
- **The pedal**: jumping on it starts and stops the song; walking over it does nothing.
- **PLAY stops the song too** (a transport, not a pause of the arrangement); LOOP holds a section.
- **The spin-back plays the section it was in again from its top**, not section 1: a rewind replays the moment, and PLAY is there for the top.
- **N or LOAD lets the rack go** rather than the rack taking the new song over at once.
- **H leaves the rack alone**, and **the rack is kept** in `user://rack.json`.
- **The number keys at the rack go to sections**, so the laptop's effects are not on them while working it: they are on foot, a step away, and at the laptop.

### The limits

- **One rack, the party's**, four rows: the party's four instruments. Not the studio's song.
- **Eight sections**, 1 to 16 bars each.
- **A part that stops comes back only with another cartridge** (see above).
- **A drum cartridge brings its tempo**, so sections can step from one tempo to another on their bar line, not ramped.
- **What the player plays on top lasts only while the part carries on**; it is not written into anything (an empty cartridge written at the instrument keeps it).
- **A change asked for late**, less than a quarter of a bar before one of the rack's handovers already on its way, comes in a bar later. An instrument's own slot whose track the rack has on its way waits for it, and can make the rack's next change for that track a bar late.
- **On foot**, the player's own body can hide from the camera the slot a cartridge is going into (the ghost is there, behind them).
- **The view from the rack** shows the rack; the party is Tab, or the laptop.

### What nobody has verified

Nobody has played or heard any of it. Whether building a song in it is fun, whether the slam into a rack slot and the zip from over the head into the bottom row feel right, whether the lights read as the song from the stand and from the dance floor while it plays, whether eight bars is a good first length, whether the marquee is too much, whether the tempo steps between drum cartridges sound fine, whether a section coming in on its bar line sounds clean by ear, whether the spin-back replaying the section is what a DJ wants, and whether anyone finds the pedal: all judged from tests, frame sheets, renders and numbers. The mouse has not clicked the rack: tests and screenshot runs press it.

## As built by package G

Looking through the shelf as gear, from the user's first try of E. New: `src/cartridges/shelf_focus.gd` (`ShelfFocus`, `main.cartridges.browser`) and `src/cartridges/cartridge_pointer.gd` (`CartridgePointer`); changed: `CartridgePreview`, `Cartridges`, `CartridgeShelf`, `CartridgeLabels`. Tests: `tests/test_the_shelf.gd`. Nobody has played or heard any of it.

### How it plays

| | |
|---|---|
| **Walk up to the shelf** | Anywhere along it, within 1.7 m of its front: the prompt says `E  look through the cartridges` (with a cartridge in the hands, `E  put it back on the shelf`). |
| **E** | The player stands still in front of its middle and is not drawn; the camera glides to a head's height 2.5 m out, a little to the right of the middle, looking down a little: the whole shelf, all five boards end to end, every name readable. |
| **The pointer on a cartridge** | It tips out at once, towards you: out past the front edge, up, a third bigger, turned to face you, lit up, with the yellow edge of what a grab would take, its name large on its label. The hint line names it and says what it is: `Sunday morning Rhodes   KEYS   LO-FI   4 BARS`. |
| **Resting on it** | After 0.16 s it plays (the hint adds `playing`), in time with the studio's song if that is playing, alone from its top if it is stopped; and while it plays it dances: a hop on every beat that lands on the beat, leaning one way and then the other, flashing brighter on its own hits. |
| **Moving on** | It goes back into its place and stops at once; the next one tips out, and plays after its own 0.16 s. Sweeping along a row leaves a wave of them going back, and starts none. |
| **Click** | Taken (decided when the button comes up, on what it went down on). The player is back on their feet in front of it, the camera glides back behind them, and their arms shoot out and whip it up over the head, the real grab (`Grabber.reach_for`): from the bottom board and from the top alike. It plays on, without a break, as the one held up. (Since the polish round after iteration 7 it stops as the shelf is left: a cartridge in the hands is silent.) |
| **E with a cartridge in the hands** | It stays in the hands, held up at the bottom of the picture by two ball hands (Big Walk's first person), silent (it played while nothing was pointed at, until the polish round after iteration 7); where it goes is outlined on the shelf, glowing. Pointing at others plays them, to compare. |
| **Click with one in the hands** | Anywhere: it flies to its place, out in front of it and then in, and stands there asleep like the rest. The player goes on looking. |
| **E or Esc** | Leave. With one still in the hands, it goes back up over the head. |
| **Right mouse button** | Look around, as at gear. |

On foot, F still grabs from the shelf as before.

### Ids and the walk

`shelf/cart:B:I` is the cartridge standing (or lying) on board B, the I-th from the left as the player faces the shelf, from 0: board 0 is the drums at the bottom, 1 bass, 2 keys, 3 lead, 4 the player's own on top. `shelf/home` is where the one in the hands goes. `hover=shelf/cart:2:0`, `tap=shelf/cart:0:2`, `tap=shelf/home`. Tests ask `browser.point_of(id)` and `browser.thing_of(id)`. From the door: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_right+,160:move_right-,180:interact` (in `CLAUDE.md`).

### How it works

- **`ShelfFocus`** is a `Focusable` in `Main`'s list. Its node stands at the point of the shelf's front nearest the player and follows them along it, so `Main` finds it by distance like other gear and the player glances at it. It is in reach from 1.7 m out and 0.4 m past either end. It emits `done` when a cartridge is taken, and `Main` leaves it.
- **`CartridgePointer`**, meant for the rack too: give it `candidates` (a function returning the cartridges it may choose from), `camera` and `preview`; call `point(screen)` on every mouse move, `under(screen)` for a click, `heard()` for what to play (`CartridgePreview.pointed`), `let_go_of(thing)` before taking one, `put_away()` on leaving. It picks by ray against each cartridge's own box, grown by 2.5 cm so the gaps between them are not gaps, and looks again every frame (the camera glides, a cartridge may be taken). What tips out is a double (the cartridge's mesh, a brighter copy of the one material every thing shares, the outline shader, a `CartridgeLabels.Tag`), while the cartridge itself is hidden and never moved: they sleep, and one moved among its neighbours would knock them. Four doubles, reused.
- **`CartridgePreview`** plays `pointed` (until the polish round after iteration 7, the one held up overhead first). While `keep` is on (looking through the shelf) its song player stays between one cartridge and the next: the empty song is loaded into it again and the next one poured in, instead of making a new player. It plays at -7 dB under a song that plays (as E) and at -1 dB alone.
- **Keeping what is held**: `Focusable.takes_from_hands(held)` (false by default; package F added the same, and the merge kept one) lets gear take what the player carries instead of it being tossed over the shoulder; the shelf keeps cartridges. It takes one out of the grabber's hands with `Grabber.forget` (still frozen, on no physics layer) and holds it in front of the camera; leaving, `Grabber.reach_for(thing, true)` puts it back over the head.
- **Where one goes back**: its own place (`CartridgeThing.home`) if nothing stands there, else the first free place on the top board from the left, which becomes its place. It is let go of there and put to sleep with the rest (`Cartridges.settle`).
- **Labels**: `CartridgeLabels.LENT` is 56 (was 36), so the whole shelf seen at once has every name, and the one in the shelf's hands counts as held.

### What it costs

Measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, the party's lo-fi song playing, crowd seed 3, 900 frames, the last second; three of the player's own cartridges on the top board), alternated with `main` as it was (`80d78dd`, run from a copy of it), two rounds, on this machine while other agents worked:

| | Frame | Draw calls |
|---|---|---|
| `main`, on foot in front of the shelf (`rave-place=-4.7,0,17.7,90`) | 4.97 / 5.21 ms | 398 |
| This branch, the same | 5.05 / 5.16 ms | 406 |
| `main`, a camera where the shelf's view is (`rave-camera`) | 5.19 / 5.12 ms | 225 |
| This branch, looking through the shelf | 5.02 ms | 225 |
| The same, a cartridge pointed at, playing and dancing | 5.06 / 5.05 ms | 227 |

- **Nothing that shows in the frame.** On foot the shelf focus only follows the player along the shelf; four more labels are lent there (40 instead of 36), eight draw calls. Looking through it, the pointer tests a ray against some forty boxes a frame and moves one double; the frame is that of any camera looking at the shelf.
- **The preview**: the first cartridge pointed at makes the song player, 3.4 to 3.7 ms once (a frame's hitch, as E's); each next one is poured into the same player, 1.9 ms. Its engine costs what E measured (about 2 % of a core while it plays) and is freed when the player leaves the shelf with nothing in the hands.

### Decisions package G made

All first guesses, each the user's to overturn.

- **The whole shelf in one view**, fixed, not a view that slides along it: every cartridge is one pointer move away, which is what flicking through needs. At 1280 by 720 the names on the labels are about 9 pixels high and readable; the line under each name is not, except on the one pointed at, which grows, and in the hint line. A head's height and a little from the side, so it reads as standing in the studio, not as a menu.
- **The one pointed at tips out at once and plays after 0.16 s** of rest, and stops at once when the pointer leaves it. It shows itself by coming out, bigger, lit, edged in yellow, and dancing while it plays; the hint line has its name, kind, genre (or `YOURS`) and bars.
- **Loudness**: 7 dB under the studio's song when that plays, as the overhead preview; **-1 dB alone**, about as loud as the part would be in a song, because alone it is all there is to hear. This also changes E's overhead preview where the song is stopped (it was -7 dB there too).
- **A click takes it into the hands and leaves the shelf**, the player standing in front of it: the body's own grab does the taking (no `GearHands` at the shelf: their fingers are made for parts on a table, and at a wall of cartridges they would hang in the picture). The cartridge goes on playing into the hands.
- **Putting back is a click anywhere**, and it goes where it belongs, not where the pointer is: a library stays in order. A cartridge without a place (a new one of the player's, an empty one) goes on the top board. With one in the hands a click on another cartridge puts the held one back; it does not swap them.
- **The one in the hands is held at the bottom of the picture by two ball hands**, as Big Walk shows a held thing in first person, and plays when nothing else is pointed at.
- **No focus on the crate of empties**: F at the crate is easy enough, the crate being on a table.

### The limits

- Only what stands or lies on a board can be pointed at: the player's own that overflow onto the floor in front of the shelf, and anything knocked off it, are taken with F as before.
- A full top board leaves a cartridge without a place in the hands: the click does nothing, and nothing says why.
- The ids are by place, so taking one moves the ones after it on that board down by one.
- The one in the hands covers the middle of the bottom board a little.
- A window narrower than 16:9 cuts off the ends of the shelf; a wider one shows more wall.
- The pointer only: no keys walk along the shelf.

### What nobody has verified

Nobody has looked through it by hand or heard it. Whether the tipping out and the dance are funny in motion (seen in stills only), whether 0.16 s is quick enough to feel immediate and slow enough not to chatter when sweeping, whether -1 dB alone and -7 dB under the song are right, whether the names are readable on the user's screen, whether the camera's glide in and out is comfortable, and whether a click taking you out of the view is welcome or abrupt: judged from screenshots, tests and numbers.

## Status

- 2026-11-26: packages A, B, C and D started in parallel, each in its own worktree on its own branch. E and F wait for them.
- 2026-11-26: package D done on its branch: the laptop and its whole-song effects. See "As built by package D".
- 2026-11-26: package C done (the studio: a quiet room behind the wall the player comes in by, with its own song, a swing door, a drum machine and a keyboard that play its song, and sound and picture by place). See "As built by package C".
- 2026-11-26: package A done on its branch, with `main` (packages B, C and D) merged in: own lengths, handovers on a bar line, an engine following another's clock, sections in the renderer. See "As built by package A". Nobody has heard any of it.
- 2026-11-26: A, B, C and D merged on `main` (`1eaefb0`). The full check after the merge failed once in `test_music_handover.gd` (passes alone); fixed in `99f9ffa` (a hat's fading tail was counted as a hit). Package E started in its own worktree.
- 2026-11-26: package E done on its branch: cartridges as things in the room, the slot on every instrument, slamming in and pouring on the bar line, the preview over the head, empties written and named, the library shelf, a keyboard for each part in the party, each instrument's own length, and C for random finds. See "As built by package E". Nobody has played or heard any of it.
- 2026-11-26: E merged on `main` (`b0a5a2a`); the full check passes (223 tests). Package F (the rack) started in its own worktree.
- 2026-11-27: package F done on its branch: the rack, against the back wall behind the left-hand ramp's section. Four shelves (drums, bass, keys, lead) of eight sections; cartridges go in as objects, on foot in front of a section or with the pointer while working it; playing, each section is poured into the party's instruments on its bar line, an empty slot carries on what came before (with what was played on top), a STOP silences a part, and the song goes round. Lit from the song, with a marquee of the sections for the room; kept in `user://rack.json`; H leaves it alone; its song renders as sections. See "As built by package F". Nobody has played or heard it.
- 2026-11-27: package G done on its branch (the user's feedback on E): looking through the shelf as gear, hovering a cartridge to hear it, a click to take it, one brought back put where it belongs. See "As built by package G". Nobody has played or heard it.
- 2026-11-27: F and G merged on `main` (`8ab0201`); the full check passes (243 tests). The merge kept one hook for gear that takes what the player carries, `Focusable.takes_from_hands` (F's name; G had added the same as `keeps`). Iteration 5 is complete and waits for the user's playtest.
