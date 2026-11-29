# Iteration 6: easy instruments and the song's chords, in the studio

Started 2026-11-27, on the user's word, after they rated every proposal on the listening page (84 keep, 4 improve; `auditions/feedback.json`).

## What the user said

> "I feel we should start a new iteration to make the chord progression changes we discussed and build the easy instruments: Chord bar, Lug, Bop Pot and Crank."

> "At the end of this iteration I should be able to ignore the party, go to my composition room, and use this instruments to make a cool house or lofi song. We might need to include the laptop in there for chord progressions?"

> "In a next iteration we'll see how to transfer that from the composition room to the actual party, I don't care about that now, I want to be able to chill in the room and make music with all my instruments"

On the sounds: "I love all the sounds, some of them sound very similar, but that's okay, that's the same experience while a listen presets of ableton, that's good, we will hand a lot of presets to the user, some will be very uniq and rare, other common, it's part of the progression."

On the Chord Bar's design (rated "improve"): "I absolutely love, basically perfect, i would like to see the keyboard notes so even for someone with deep music theory knowledge using it having fun can say, oh yea that's the chord that's exactly what it's sounding".

How we got to the chords, in the user's words (the whole thread is in `docs/vision.md`, "Where the easy instruments get their chords"):
- "maybe the chord progression is something you can always easily define or inject into this easy instruments, so you can quickly say, use this progression or use the song progression, or use this random progression I want to make right now"
- "a similar button and UX in all this instruments that says: Chord Progession."
- "if the chord progression is of the SONG, maybe it should not be in the keys instrument, the more global thing is the laptop I belive, feels it should be there."
- "I don't like the DICE" (rolling a random progression).

And from earlier the same morning: cartridges and the rack are set aside for now. "Making songs just with instruments and arranging in the laptop feels way more fun and natural in this stage."

## The goal, and the test

The user walks into the studio and stays there. Using only the instruments in it, they make a loop that sounds like a real house or lo-fi track: drums, a bass line, chords and a melody or arpeggio, over a chord progression they chose. The party is ignored: nothing in this iteration needs to reach it.

They judge it by playing. We judge it before handing over by making a house loop and a lo-fi loop in the studio ourselves, with nothing but the instruments' controls, and putting them on the listening page (package H).

## Decisions taken for this iteration (the user may overturn any)

1. **The song has a chord progression, and it lives on a laptop in the studio.** A progression is one chord per bar, as long as the song's loop (one to four bars). The chords are those of the song's key (the seven built on its notes); playing anything else stays possible on the keyboard. It is saved with the song.
2. **Every chord has one colour, the same everywhere.** Chord 1 is the same colour on the laptop, on every instrument's strip, on the Chord Bar's button and on any screen. Players can read and remember a progression without names; names are printed small for those who want them.
3. **Every easy instrument that plays notes has the same part, labelled CHORD PROGRESSION.** It is the same part on each (built once, like the cartridge slot): a block per bar in the chords' colours, the playing one lit, and one switch, **SONG** (the default: the laptop's progression) or **OWN** (chords of its own). Tapping a block steps it through the chords; on SONG that changes the song's progression, the same as doing it at the laptop. The player can always see which chords an instrument is following. The Bop Pot plays drums and has no chords, so it does not carry it.
4. **What an easy instrument writes follows its chords.** The Lug remembers "the root of the chord on beat one", not "the note A"; when the progression it follows changes, what it plays changes with it. That is the point of the progression being on the laptop: change bar 2 from F to Dm there and the bass, the chords and the arpeggio all go with it. This is saved with the song. When the keyboard or the drum machine edits such a track by hand, the notes are kept as plain notes and the instrument shows that it no longer follows; nothing is ever lost without the player doing it.
5. **No dice for chords.** Progressions are chosen by hand. The laptop offers a handful of named starting progressions per style (lo-fi, house), as presets to pick from, like the sounds.
6. **Tracks.** The engine has eleven tracks and this iteration adds none. In the studio the Chord Bar plays the keys, the Lug the bass, the Crank the lead, and the Bop Pot the drums, beside the studio's keyboard (all three synth parts) and drum machine, which play the same tracks. The pairs are meant: start a beat on the pot and change a hit on the drum machine; write a bass on the Lug and bend a note on the keyboard.
7. **Cartridges are left out.** The new instruments have no cartridge slot. The shelf, the crate and the old instruments' slots stay as they are.
8. **Arranging is not in this iteration.** The result is a loop of up to four bars. Arranging loops into a song with sections on the laptop is the natural next step, after the user has made loops with these.

### I. One song list, and the song shared by both rooms

Added 2026-11-27 from the user, after package H's loops could only be heard on the listening page. Territory: the song list and the picker, `Sandbox.next_song` (N), how the party's and the studio's song players share a song (`src/music/`, `src/studio/studio_sound.gd`, `src/studio/studio.gd`, `src/main.gd`), a folder of demo songs, tests.

The user's words:

> "this is how i want to setup because it's actually what i want in the game, yes always add the songs to the possible songs to play at the party and change it with `N`, also implement a simple way to pick a song from the list so you don't have to cycle every time, at any point i should be able to load one of the examples songs from the list."

> "when I change a song like that, both the party AND the studio load that song and play in sync, or it should give the feeling both are playing at the same time, in reallity we are only really playing where the user is, we are not playing 2 songs and 1 is not hearable that would be stupid and unperformant."

> "So the user loads a song from the list, both the party and the studio got them. But the studio can always defer, so you can come in the studio, hear that song, and pause it and be in silent, or you can change it a bit or start a new song from scratch, and when you go go the party you keep hearing the song as it was first loaded, you follow me?"

> "the list will grow with the factory songs too"

- [x] **One list of songs**: the shipped songs (`songs/`), the demo songs (package H's two loops first, in a folder of their own that the song factory will fill later, `docs/song-factory.md`), and the player's own. A demo song keeps everything the instruments need to show it (its progression, its parts), so loaded in the studio the laptop, the Lug, the Bop Pot, the Chord Bar and the Crank show their state.
- [x] **N** loads the next song of the list, and **a simple picker** opens from anywhere (on foot, at any instrument; a key, a short list, arrows or the mouse and Enter) to load any song of it directly. Physical first where it does not get in the way; this is a sandbox tool, like the other sandbox keys.
- [x] **A loaded song goes to both rooms**, in sync: walking between the party and the studio, the same song carries on where it is, as if both rooms were playing it.
- [x] **Only the room the player is in plays.** No engine renders a song nobody hears: the other room keeps the song's place by its clock, so coming back it is where it would have been. Measure what an engine costs; and decide, with the numbers, what the party seen through the studio's window does meanwhile (it reacts to its music: lights, the crowd's dancing), and what is heard of the party through the glass. Report the choice: the user's principle is that only where the player is plays.
- [x] **The studio can go its own way**: pause there (silence in the studio), change the song a little, or start a new song from scratch; the party keeps the song as it was loaded. Loading a song from the list again gives both rooms the new one.
- [x] Carrying the studio's own song to the party is not in this package (a later iteration).

#### As built by package I

One list of songs, loaded from anywhere into both rooms; one song in both rooms on one engine until the studio changes it; and only the room the player can hear plays.

> **Changed by iteration 7's package H** (`docs/specs/11-song-structure.md`, "As built by package H"): the list, N and the booth load into the party only, and the studio's song is only what the player builds there (empty and stopped at the start, on the party's clock); the party is heard in the studio through the glass, and under headphones at its instruments, so the party's engine no longer rests while the player is in there. `SongPlayer.share` and `own` below are still there, but nothing in the game calls them.

**The list** (`SongList`, `src/music/song_list.gd`), read again from the folders every time it is asked, so a song is on it the moment its file is written:

1. **With the game**: every file in `songs/`, by file name.
2. **The song factory's**: every folder `factory/categories/<category>/songs/<song>/` holding a game song file `song.json`, read as it is (nothing copied), with `about.json` (`{"title", "category", "verdict", "made"}`). By category (the folder's name), then by `made`, then by title. A song with `"verdict": "thrown"` is left out; one still `"waiting"` is marked NEW; a folder with no `about.json` is listed under its folder's name ("late-night" is "Late night") as new; one with no `song.json` yet is skipped. Loaded, the song is called by its title (the factory's files are often called "Empty", the studio's empty song's name).
3. **Yours**: the player's saved songs (`user://songs/`), by file name.

**How a song is added**: write its folder, `factory/categories/<category>/songs/<song>/song.json` (a song as the game saves it: `SongPlayer.save_song`, or `chords-save` in `dev/chords.tscn`) and `about.json`. Nothing in the game changes. **H's two loops** live there now, as the first category, `factory/categories/studio-loops/songs/` (`house-loop`, `lofi-loop`, and `lofi-loop-tape`, the lo-fi loop with the shipped lo-fi song's tape and filter that the page has as its A side), each with its presses (`presses.json`) and `"verdict": "kept"` (the user kept both on the page). The batch in `auditions/` keeps its own copies for the page. A separate demo folder would have been a second shape for the same thing; the factory's shape is the one songs will keep arriving in.

**Loading a song.** Every song loaded into the party is the studio's too (`Studio` answers `Music.song_loaded` with `music.share(Music)`): from the list (N, the picker), or at the booth (whose LOAD now lists the same songs, a factory song tagged with its category, `HOUSE NEW` while waiting). `Main.play_song(entry)` loads an entry into the party, starting the loop if it was stopped, from the song's top.

- **N** goes to the song after the one loaded from the list last (or after the one the party plays, by name), round and round, from anywhere on foot, the studio included.
- **The list over the game** (`SongPicker`, in the HUD): the key left of 1 (`` ` ``, `Controls.SONG_LIST`, physical `KEY_QUOTELEFT`), from anywhere: on foot, seated at the booth, at any instrument (none of them, the sandbox or the laptop's number row uses it). Twelve rows at a time under the group headings (WITH THE GAME, each category, YOURS), each with its tempo and key, the party's song tagged PLAYING and the factory's waiting ones NEW. Up and Down (Page Up, Page Down, Home, End, the wheel, the pointer) choose; Enter or a click loads into both rooms; Esc, the same key or a click outside closes. While it shows it takes every key and click: nothing behind it plays, walks or drops things (it lets go of any action the key is bound to, for what polls them), and the hint plate is hidden. After a song is loaded a line says so for 2.5 s ("NOW PLAYING  HOUSE LOOP  IN THE PARTY AND THE STUDIO"), after N too. On foot the hints say `` `  pick a song ``.
- For `tools/shot.sh`: `key=QuoteLeft` opens it, `key=Down`, `key=Enter`; `tap=songs/row:3` clicks the fourth song of the whole list (from 0, headings not counted), `hover=songs/row:3` points at it. `--input 30:key=QuoteLeft,50:key=Down,70:key=Enter`.

**One song in both rooms, on one engine** (`SongPlayer.share`, `own`, `shares`). Shared, the studio's song player holds a copy of the party's song (for its instruments to show), but its engine rests: the party's engine plays the song for both rooms, heard in the studio as the studio's own sound, full and clear (`StudioSound`: the party's bus at full everywhere while `studio.shares == Music`, the door changing nothing). What the studio's player publishes (step, bar, beat, levels, voices, whether it plays) is the party's, and notes played by hand on the studio's instruments (a key, a pad, a chord, the Crank's lane, the pot's fill) sound on the party's engine. So walking through the door nothing happens to the music at all: the same engine plays on, never restarting or joining anything. The party's song changed meanwhile (the booth, the rack) is taken again by the studio when the player is in it or in the doorway, at most four times a second.

**The studio goes its own way** on the first change made in it: any edit (a note, a knob, a sound, the chords, the key, the tempo, a part written), its transport (pausing there is silence in the studio; the party plays on), a song loaded into it (the laptop's red button: an empty song), a handover (a cartridge poured). Then `own()`: its engine wakes, joins the party's engine where it is (following its clock for one block), then plays alone, so the change is heard in step with what was playing, and the synth notes that would be sounding there are struck so that a held chord is not missing until the next bar (below). Whatever it held on the party's engine (a lane, the fill) comes over. From then on the two rooms are two songs: the party's as it was loaded, the studio's its own. Loading a song from the list (N, the picker, the booth) gives both rooms the new song again. **The studio's laptop says whose song it is**: a pill at the right of its screen's bottom line, THE PARTY'S SONG in pink or THE STUDIO'S OWN SONG in green, with the song's name (`screen.whose()`). The studio starts with the song the game booted with as its own, stopped (below); the first song loaded shares.

**Only the room the player can hear plays** (`SongPlayer.resting`). `StudioSound` rests a player whose bus has been silent for 0.4 s (`REST_AFTER`, longer than the door's last swings past shut): its `AudioStreamPlayer` is paused, so Godot does not mix it and its engine renders nothing at all. It wakes the moment its room can be heard again (the door starting to open). The party never rests while the studio shares its song; the studio's rests all the while it does. When the studio leaves the tree the party wakes.

- **While it rests** a player publishes **the song as data** (`SongRest`): its place by the wall clock at the song's tempo, from where the engine last said it was, step by step (`step_started` too), and each track's level, last note and voices worked out from the notes of each step that goes by (a hit jumps by its velocity and dies away at a rate for its drum, a synth note holds while it lasts). So the party seen through the studio's glass while the studio plays its own song keeps dancing and flashing in time with its song: the crowd's beat, the lights on the kick and the snare, the floor on the bass, the lift-off waiting for a kick. It costs about 9 µs of script a frame. What the engine would report and no notes say (the filter's sweep, the held effect, the laptop's effects) stands as it was: they are not held from the studio anyway.
- **Waking**, the engine is moved on to where the song would be by now: a new `skip` in the engine (`Controls::skip(frames)`, the binding's `skip`, below), by the time it rested less what it mixed while going quiet, then the synth notes that would be sounding there are struck for what is left of them (`_chase`), since an engine taken up mid-song plays only what is yet to begin. Tested: woken, the party's first report is within four steps of where its song was when it began to rest plus the time gone by (it is within one, unloaded), and its chord, held over every bar, is heard at once, not from the next bar line.
- **What is heard of the party through the glass**: nothing, as package C decided (silent means silent); through the open door, the party, muffled, its engine woken as the door starts to open. Shared, there is nothing to hear through the glass that is not already heard.

**What an engine costs**, so the choice rests on numbers: the offline renderer (the same code the audio thread runs), 48 kHz, best of three rounds, load 2 to 7:

| Song | Time to render | Audio | A core's share | A 512-frame block (10.7 ms) |
|---|---|---|---|---|
| House loop (factory) | 1911 ms | 61.9 s | 3.1 % | 0.33 ms |
| Lo-fi loop | 3080 ms | 96.0 s | 3.2 % | 0.34 ms |
| Lo-fi loop, with tape | 3286 ms | 96.0 s | 3.4 % | 0.37 ms |
| The shipped lo-fi song | 2851 ms | 98.5 s | 2.9 % | 0.31 ms |
| The empty song, playing | 1075 ms | 76.8 s | 1.4 % | 0.15 ms |
| An engine resting | | | 0 | 0 |

Before this package two engines played all the time (the studio's empty, stopped song cost 1.4 % of a core while nobody was in there). Now one does, wherever the player is and whatever the songs, except in the doorway with the door open, where both rooms are heard. **The choice for the window**: the party's engine does not keep playing for it. Shared, it does not need to (it is the engine heard in the studio); with the studio's own song, the party behind the glass follows its song as data, which looks alive (still frames a quarter of a second apart show the crowd's poses, the equaliser bars and the floor's colours moving) for 9 µs a frame against 3 % of a core.

**In the engine**: `Controls::skip(frames)` moves a transport that plays alone on by that many frames of output at the song's own speed, unheard: at its next block it lets go of what sounded, reads every step yet to begin at the new place (the first at once), and carries the song's step on by as many steps as went by, round its loop; whoever follows it joins afresh. It does nothing to a transport that is stopped or follows another (where its leader is); one starting on that block starts from the top and then moves on. No allocation (the allocation test asks for skips). Tests: `audio/core/tests/skip.rs` (an engine that skips hits on the very samples one that played all along does, at 97 BPM and 44.1 kHz with skips of a sample, of blocks and not, and of more than a loop with a track of its own length; stopped and starting; a follower rejoining its skipping leader on the new grid).

**Studio instruments reading a factory song back**: loaded from the list, H's two loops show on every instrument in the studio as H made them (tested, `test_a_song_of_the_factory_shows_on_every_instrument_in_the_studio`): the laptop's chords (Am9 Fmaj9 Dm9 G9, TOP FOUR; Gm9 C9 Fmaj9 Dm9, SUNDAY MORNING in F), the Lug's groove (OFFBEAT; BOUNCE an octave down), its sound on the knob's path (0.4 between ROUND and PLUCK), PUMP; the Bop Pot's style, each blob's BUSY and feel (HOUSE with BOOM at 4 and the rest at 3, BOUNCY; LO-FI at 3, LAZY); the Chord Bar's rhythm, colour and strum (LAZY TWO, LUSH; HOLD, strum 40); the Crank's sound family (GLASS; MUSIC BOX), its take following the chords; every CHORD PROGRESSION part. Nothing needed fixing. What does not read back, because it is the instrument's and not the song's: the Crank's SHAPE, RATE and RANGE (the recorded take plays by itself and its drum shows it; the levers stay where they were), the pot's NOW / BAR and the laptop's NOW / BAR switches, the Chord Bar's SOUND buttons when the keys play a sound that is not one of its six (the house loop's keys were changed on the studio keyboard to Chord memory, warmer).

**Code.** `src/music/song_list.gd` (`SongList`), `src/music/song_rest.gd` (`SongRest`), `src/ui/song_picker.gd` (`SongPicker`); in `SongPlayer` (`music.gd`): `share`, `own`, `shares`, `shared_changed`, `revision`, `shared_revision`, `resting`, and the private `_live` (where notes played by hand sound), `_rest_engine`, `_wake`, `_chase`, `_publish_from`, `_publish_resting`; `lead` answers for the player whose song it shares; `_stop` stops a paused player too. `StudioSound`: the shared song heard in both rooms, and who rests (`REST_AFTER`, `_rest`). `Studio`: `plays_party_song()`, and the party's song taken (`_take_the_party_song`, `RETAKE_EVERY`). `Main`: `songs`, `picker`, `play_song`, the hint plate hidden under the list. `Sandbox`: `songs` is the `SongList`, `play_song` and `say` are `Main`'s; `music_at` and `music_here` are gone (N no longer loads into the room the player is in, it loads into both). `Controls.SONG_LIST`. `SongShelf`: lists the `SongList`. `StudioLaptopScreen`: whose song (`whose()`). The engine: `controls.rs` (`skip`, `take_skip`), `engine.rs` (`skip_ahead`, and the block that takes a skip), `audio/godot/src/lib.rs` (`skip`).

**Tests.** `tests/test_one_song.gd`, six through the real game with a fixed crowd: the list's order, groups, NEW, thrown and half-written folders, titles, and the real studio loops; N and the list (keys, Enter, a click, Esc, nobody walking and no thing dropped while it shows, at the studio keyboard with its keys not reaching it) loading into both rooms; walking in and out on a shared song with the song never going back, the studio showing the party's place all the way and its engine rendering nothing; with the studio's own song, the party resting behind the shut door (its song going on as data, its kick still there), waking as the door opens where its song would be with its chord at once, having rendered nothing meanwhile, then the studio resting out in the party and waking where its own song (a beat a minute faster) would be; the studio stopped, a song loaded from the list in there, a chord typed, the red button, the party's song unchanged throughout and the laptop saying whose; and the factory songs read back (above). Changed: `test_the_studio.gd` (N loads both rooms; the party's crusher checked as held, since nobody hears the party in there), `test_together.gd` (the list's folders), `test_panel.gd` (the booth lists the factory's songs).

**Decisions the user might overturn.**
- **Shared means one engine, the party's, heard in the studio as its own**: clear in the studio, the door making no difference, rather than two engines in step each heard behind the other's walls.
- **Any change in the studio, and its PLAY, makes the song the studio's own**, at once; solo and mute too (they are song changes), and the Crank's first turn on an empty lead (it dresses the lead in the music box's sound); notes played by hand, the Crank's arpeggio and the fill do not.
- **Every song loaded into the party is the studio's too**, the booth's LOAD and NEW included, not only N and the list.
- **The studio starts with the boot song as its own, stopped** (the user's word, below): the sharing begins with the first song loaded.
- **The party behind the glass follows its song as data** while the studio plays its own, not its engine.
- **Loading from the list starts the party's loop** if it was stopped.
- **The key**: `` ` `` (left of 1), shown as a backquote; on a keyboard whose key there prints something else it is still that key.
- **N goes round the whole list**: the shipped songs, the factory's (kept and waiting), the player's own.
- **H's loops as the factory's first category**, `studio-loops`, all three files kept, the tape take included.
- **The picker's look**: twelve rows, headings, tempo and key, PLAYING and NEW tags, a line over the game after a load.

**The limits.**
- A rack playing in the party stalls while the party rests (its handovers wait for an engine that is not mixed) and lands what was waiting when it wakes; a rack is set aside for now.
- The song as data is a likeness: chance, nudges, swing, the fill and the filter are not in it. The beat is exact to the clock, not to the samples.
- A party's laptop effect held while the player is in a studio of its own song is not reported (nobody can hold one from there).
- A skip lands within a mix block or so; on a machine too busy to mix audio in time every engine falls behind the wall clock, and a woken one is put where the clock says.
- A cartridge previewed over the head while the studio shares the song follows the party's clock; when the studio goes its own way at another tempo it keeps the party's until the player next goes through the door.
- The hint line names the key on foot only; at an instrument it shows the instrument's own keys.

**Two defaults, from the user's playtest** ("quick default changes: default song Neon coast, also the studio music is paused by default so you enter for the first time is silent"):
- **The game boots into Neon coast** (`Music.DEFAULT_SONG`: `factory/categories/synthwave/songs/neon-coast/song.json`, read in place and called by its title, `SongList.song_at`), or, if that file is missing, into the shipped techno song (`SongPlayer.FALLBACK_SONG`, `songs/techno.json`): not the lo-fi song, because, in the user's words, "lofi is not a good fallback, i'm changing it exactly because is chill i prefer to boot up to a nice hard party music".
- **The studio is paused at the start**: it holds a copy of the party's song as it was when the studio was made (in the game, Neon coast) as its own, stopped, so walking in the first time is silent whatever the party plays; the studio's laptop shows it as THE STUDIO'S OWN SONG, and PLAY there starts it. Loading a song from the list shares it with both rooms as before. A stopped studio renders nothing: its player rests while its transport is stopped and its sound has been under -80 dB for half a second (`SongPlayer.rests_when_still`, `STILL_PEAK`, `STILL_AFTER`), and a note played by hand (a key, a pad, a chord heard while stopped, a roll, the fill, the Crank's lane) or PLAY wakes it first. Resting is now decided by the player itself each frame: while it shares another's song, while nobody can hear it (`unheard`, which `StudioSound` sets), or while still. Tested (`test_the_studio_waits_silent_with_the_song_the_game_started_with`): the boot song in the studio as its own and stopped, the walk in silent with not a frame rendered, PLAY starting it and heard, stopped again and resting again, a chord previewed while stopped waking it. `test_music.gd`'s first test checks Neon coast instead of the lo-fi song, and a second one the fallback. Three tests had leaned on the studio starting with the empty song: the studio laptop's (its tempo, 100) now loads the empty song into the studio first; the studio's own first test now checks that it starts with the party's song, stopped, as its own; and the Bop Pot's first groove in an empty song brought the feel the pot had read from the song before (Neon coast, straight), so the pot now takes its style's own feel when a song with empty drums comes in (`PotWriter._recognise`), a fresh start.

**What nobody has verified.** Nobody has heard any of it: whether the shared song sounds the same walking through the door (it is the same engine, so it should), whether a woken room comes in without a stumble (the chased notes re-attack), whether the studio taking over at the first change is heard as a seam, whether the party behind the glass looks right moving to its song as data. Nobody has opened the list with a real keyboard or mouse. The factory's genre agents' songs were not there to try: the list was tested on folders made by the test and on H's loops.

## For every package

- Read `CLAUDE.md`, `docs/vision.md`, this file, and the "As built" sections named in your package. The instrument designs are in `auditions/2026-11-27-instruments/` (`designs.md`, the `*.sheet.svg` faceplates, the phrase songs under `songs/`): they are the starting point, and the user loved them. Where this file and a design disagree, this file wins (no slots, SONG and OWN instead of a design's own FOLLOW, no dice).
- Standing rules: never play sound; never open a visible window or pass `--visible`; never run `tools/play.sh` or `tools/lab.sh` (the user works on this machine); leave `.claude/worktrees/` alone apart from your own; all art is code; no GPL code; nothing taken from other products but ideas; never write into the user's save folder (`~/.local/share/godot/app_userdata/f-project/`).
- Physical first: real parts you press, turn and slap, the hands going to them, as on the keyboard and the drum machine. For how anything moves or feels, ask how Big Walk would do it (`docs/reference/big-walk.md` if it exists). Funny and alive beats correct.
- Everything that plays or edits goes through the studio's song player (`instrument.music`), never `Music` by name.
- The party room and its lighting are not touched.
- Look at your own screenshots critically and iterate several rounds. Render what your instrument makes (`tools/render.sh`) and read the pictures: nobody can hear it but the user, so the numbers and spectrograms are how you check it sounds right.
- Measure what your instrument costs with the camera in the studio, and write the numbers in your "As built" section.
- **Done means:** tests through the real game; `tools/check.sh` passing (paste its tail); your best ten screenshots copied to the scratchpad folder named in your brief; this file's boxes ticked and an "As built by package X" section (how it works, its ids for `tools/shot.sh`, its keys); `CLAUDE.md` updated (commands, layout, gotchas) in small edits, in the `CLAUDE.md` of the area it concerns (the root only for what holds everywhere); one Status entry in `docs/roadmap.md`. Commit on your branch when the checks pass.
- **Report back:** how it works and its controls; every decision the user might overturn; each edit outside your territory; what you could not verify; screenshot paths; the tail of `tools/check.sh`.

## Packages

Order: A, B and C start at once. D, E, F and G start when B is merged. H comes last.

### A. The sounds go into the game

The user kept 84 of 88 proposals and wants presets, many of them. Territory: `patches/`, `kits/`, `auditions/`, `tools/make_songs.py` and `tools/make_cartridges.py` if they need it, the tests of patches and kits.

- [x] Every kept sound and kit from `auditions/2026-11-27-sounds/` and `auditions/2026-11-27-wavetables/` becomes a game patch or kit, named as on the page, so the keyboards' SOUND buttons and the drum machine's kit knob offer them in both rooms. Where a proposal replaces a game sound ("replaces" in its batch), the user's "keep" means take it, but keep the old one under another name unless it is the same sound.
- [x] Fix the ride: the user's note on `brush-kit` ("sound pretty awful specially the ride") and `lofi-ride` ("same as brushes, i think it's the ride sounds awful"). Make a ride that sounds like a real brushed or lo-fi ride, show it on the listening page beside the old one (a small new batch, `.now.mp3` against the old), and use it in the game.
- [x] `hum-pad` ("sounds pretty much the same as drift pad"): the user said similar is fine; move it a little further from `drift-pad` so both are worth having.
- [x] Order the lists so that browsing them is pleasant: by kind of sound (basses together, pads together), common ones first. Patches may carry a word for how rare they are if that is cheap; nothing uses it yet.
- [x] The shipped songs and cartridges sound as they did unless a sound they use was meant to change.

#### As built by package A

**What went in.** Every proposal the user kept is a game patch or kit now, and so is everything sent back to be improved, made again: 98 new patches (69 synth sounds, 36 from the first batch and 33 wavetable ones; 29 drum sounds, from the kept kits and the new rides batch) and six new kits. The game has 149 patches (90 synth, 59 drums) and 12 kits; the keyboards' SOUND buttons, the drum machine's SOUND and KIT knobs and the flat groovebox offer them all, in both rooms, as they read the folders.

- **Names are the page's** (the name in each proposal's patch file): "Thumb upright", "Kalimba, again", "Chord memory, warmer", "Deep kick, lighter", "Chip lead, duty flip". Nothing that was in the game was renamed, so every song and cartridge still finds the sound it names.
- **A proposal that replaces a game sound** comes in beside it under its own name, and the old one stays under its own (the "other name" of the spec). Where two kept proposals replace the same sound (Mellow bass by Thumb upright and Warm wave bass; Sub bass, Deep stab, House organ, Warm pad, Short pluck and Dub bell likewise) both are in. The new one is *used* where a kit names the old: the **Deep** kit has Deep kick, lighter and House ride (the first batch's "Deep, lighter" kit is that, so it is not a kit of its own) and the old Deep kit is kept as **Deep, heavy**; **Dusty** and **Tape** ride the new Lo-fi ride instead of Dusty ride. Songs and cartridges carry their own values, so a replaced synth sound is not swapped in them (see below).
- **New kits**: Vinyl (with the new Lo-fi ride instead of the first try), Brushes (made again, below), Warehouse, Hand percussion (as heard: Deep kick and Ride), Chip, and Deep, heavy.
- The first batch's synth patches were made before the wavetable: in the game they list its fifteen `wave_*` knobs at their defaults (the same sound), as every synth patch must. The old batch scripts accept their own names being the game's now (`ADOPTED` in their `make.py`).

**The rides.** The cymbal the engine had could not make a ride: six square waves through one band with one decay. Read as numbers, the first tries were a buzz that never changed while it faded: the same partials standing 25 to 40 dB over their neighbourhood at 30 ms and at 600 ms, the spectrum's centre at 4 to 4.5 kHz from the strike to the end, every band falling 20 dB in the same 0.75 to 0.95 s, and no attack at all (as loud in the first millisecond as 50 ms later). A real ride has a stick's tick, a ping of partials that ring, a wash that loses its highs first and a centre that falls. So **the cymbal track has six more knobs** (`drums::Cymbal`, `CymbalParam`); at their rest values it is the old cymbal to the bit (a Rust test compares the two sample for sample, and every shipped song and the old cymbals rendered byte for byte as before):

| Knob | Range (rest) | What it does |
|---|---|---|
| `ping` | 0 to 1 (0) | The ring of the struck metal: eighteen partials that do not line up (two quiet ones low for the hum, a dense cluster round the ping), each beating a few hertz against a twin, the higher ones dying sooner. Struck at once; a hit while they ring adds to them. |
| `ping_pitch` | 300 to 8000 Hz (3000) | Where the cluster sits: a bell low, a ride's ping high. |
| `ping_decay` | 0.1 to 10 s (3) | How long the main partial rings, to fall 60 dB. |
| `tick` | 0 to 1 (0) | The stick: a few milliseconds of noise round 4 kHz on the front. |
| `swell` | 0 to 0.25 s (0) | The wash blooms over this long after the strike (from where it was, so a hit while it rings never dips), and the tick is spread over as long: a brush. |
| `darken` | 0 to 1 (0) | The wash loses its highs as it fades: its cut falls with its level, an octave by -20 dB at full. |

The two rides (patches in `auditions/2026-11-27-rides/`, copied into `patches/cymbal/`):

- **Lo-fi ride**: a ride off an old record, under the lo-fi master's 6.5 kHz. A ping round 2.8 kHz, the stick's tick (the first millisecond 8 dB over what follows), a short wash that darkens (above 10 kHz it falls 40 dB in 1.1 s, 600 Hz to 1.5 kHz in 1.6 s), its centre falling from 4.5 to 3.1 kHz. In the Dusty, Tape and Vinyl kits.
- **Jazz ride**: struck with a brush, for the Brushes kit. Darker and washier, a softer, lower ping (2.6 kHz), a soft strike that blooms (from -35 dB in the first millisecond to -32 at 60 ms, with a dip of 5 dB between), three seconds of wash.

Each was rendered and read over five rounds (a hit alone, through a script of each band's decay, the spectral peaks and how far they stand out, and the spectrum's centre over time, kept in the session's scratchpad, not the repository; and the batch's phrases, as numbers and spectrograms): the first ping had a handful of partials whose two lowest rang on at 1.1 and 1.7 kHz as a bell for four seconds (moved down to a quiet hum at 0.17 and 0.29 of the ping, the cluster made denser), the darkening was too strong (the centre ended at 1.3 kHz), the tick too weak to see, the swell left a dip after it on a stick, and the new rides were 6 to 10 dB louder to the ear than the old (now within 1 dB of what they are heard against).

**The brushes**, around the new ride: the first try's bass drum was the loudest thing in the kit, nearly all of it under 250 Hz (now about half as loud, a little higher, with less click: felt more than heard); the swish is softer and darker and runs on into the next one, so swishes on the eighths blur into a sweep (the snare generator has no slow attack, so it cannot sweep in); the slap is brighter, three bursts; the hat's foot can be heard. The kit and its first try are within 0.4 dB to the ear.

**Hum pad.** Both pads were wide, soft, three detuned copies, as bright, moving slowly with the song. The drift pad stays so; the hum pad is now one voice humming close up: one copy (two beat against each other like a tremolo), a touch of chorus, nearly in the middle (left and right correlate 0.89 above 300 Hz, against the drift pad's 0.55), darker (8 % of its energy over 1 kHz against 19 %), a singer's vibrato (0.13 semitone at 5.2 Hz), the vowel opening and closing every bar instead of every two, less reverb. Same table, same level to the ear as its first try.

**The batch** `auditions/2026-11-27-rides/` ("Made again: the rides, the brushes, the hum pad"), made by its `make.py` in the first batch's way (`tools/audition.sh --render 2026-11-27-rides`): Lo-fi ride (A: Dusty ride, the game's until now, and the first try), Jazz ride with brushes (A: the first try's ride over the same new brushes), Brushes (A: the first try's kit), Hum pad (A: its first try, then Drift pad). The ride phrases play the ride alone for two bars first.

**How the lists are ordered.** Every shipped patch and kit file says what sort of sound it is and how rare (`"group"`, `"rarity"`: common, uncommon, rare). `Patch.library` and `Kit.library` list the shipped ones by group, in the order of `Patch.GROUPS` (bass, keys, organ, chords, pad, pluck, mallet, lead, then the drums' sorts: kick, snare, rim, brush, clap, hat, open hat, shaker, tom, hand drum, wood, ride, crash) and `Kit.GROUPS` (lofi, house, beats, chip), the common ones first in each, then by name; the player's own come after, by name, as before. Common is an everyday sound, uncommon one with character, rare a wild one (the wobbles, the chip sounds, the hoover, the theremin, the alien pad and choir); a replacing sound is as common as what it replaces. Nothing else reads the rarity yet. Synth sounds: 27 basses, 10 keys, 5 organs, 6 chords, 9 pads, 9 plucks, 11 mallets and bells, 13 leads.

**Songs and cartridges.** `tools/make_songs.py` and `tools/make_cartridges.py` were run again. Songs: every synth track lists the fifteen `wave_*` knobs at their defaults and every cymbal track the six new knobs at rest, and the lo-fi and dub songs' cymbal (which plays nothing) is the Lo-fi ride, as the Dusty kit's is; all nine render byte for byte as before (eight bars and the tail), except the lo-fi song's held fill, which lands on the new ride. Cartridges: the ten drum cartridges list the six cymbal knobs; the four from the Deep kit have the lighter kick and House ride (Ride the night plays the ride), the five lo-fi ones the Lo-fi ride (Coffee shop ride plays it). Those changes are meant: the user kept the lighter low end and House ride, and called the lo-fi ride awful. Synth cartridges are unchanged.

**What it costs.** The ping is 36 resonators on one voice, worked out only while it rings, and the darkening a filter worked out again every 32 samples. Eight bars of the lo-fi ride's phrase and its tail (24.6 s, the ride ringing all through) rendered in 458 ms against 405 ms on Dusty ride, best of five, alternating, on a busy machine (load 6 to 9): about 2 ms a second of sound, 0.2 % of a core, what one synth voice costs. A cymbal patch with the new knobs at rest costs what it did. The 98 new patch files are 98 KB.

**Edits outside the territory.** The engine: `audio/core/src/params.rs` (`CymbalParam`, the cymbal kind's table), `drums.rs` (`Cymbal` and two unit tests), `engine.rs` (the cymbal track plays a `Cymbal`), `lib.rs` (the export), `audio/core/tests/drums.rs` (three tests of the ride). The game: `src/music/patch.gd` and `src/music/kit.gd` (group and rarity read, written and shelved), `tests/test_music_drums.gd` (the brush kit loads, pings and is heard), `tests/test_song.gd` (the lists are shelved, the kept sounds are there). `songs/` and `cartridges/` made again. In the old batches only the name check of their `make.py`. Docs: this section, a line in the iteration 2 spec, `CLAUDE.md`, `docs/roadmap.md`.

**Decisions the user might overturn.** Changing the engine for the ride (the brief kept it to patches; with the old cymbal a ride could not be made, see above); the six knobs and their names; the partials, made up, not measured from a cymbal; that the cymbal alone gets them, not the hats. Names as on the page, ", again" and all, and nothing renamed. Old sounds kept beside the ones that replace them, both "common"; both replacements kept where two replace one sound. Replacing sounds used in the kits but not swapped into songs or synth cartridges. The Deep kit taking House ride as well as the lighter kick, and the old Deep kit kept as "Deep, heavy"; Hand percussion kept as heard. The groups, their order, and every rarity. The brush kit's other four sounds made again though only the ride was named. The hum pad as one voice. The batch dated 2026-11-27 like the others (it is listed third), its ride phrases with the ride alone first, and A going through three takes on two of them.

**What nobody has verified.** Nobody has heard any of it: whether the new rides sound like rides (a stick and a brush on metal), whether the ping's beating reads as shimmer or as a wobble, whether the brushes sound like brushes, whether the hum pad now stands apart from the drift pad. The page with the new batch was checked with `--check`, not opened.

### B. The song's chords, and the CHORD PROGRESSION part

The foundation the other packages build on. Territory: `src/music/` (the song's progression, the chords, what an instrument writes against them), a new reusable part in `src/gear/`, the studio's layout in `src/studio/studio.gd`, tests.

- [x] The song's progression as data: a chord per bar (a degree of the song's key; colour or extensions, if any, as you see fit), saved in the song file and read back, set and read through the song player (`Music`'s interface style: a setter that tells the world, a signal when it changes). Changing the song's key moves the chords with it.
- [x] The chords' colours, one per degree, in one place every piece of gear reads. Chord names for those who want them (with the right letters for the key: Dm7, not "ii7"), the notes of each chord, and good voicings (the notes move as little as possible from the last chord, the root low under them).
- [x] Parts written against a progression: what an easy instrument plays stored as roles of the chord (the root, the third, the fifth, an octave up, a note leading into the next chord...), turned into the track's real notes for the chords it follows, and written again when those chords change. Saved with the song. When a track is edited by hand (the keyboard, the drum machine, the booth), it becomes plain notes, and whoever shows the part says so. Decide where this lives and how an instrument uses it; the Chord Bar, the Lug and the Crank (D, E, F) all will.
- [x] The CHORD PROGRESSION part (a `GearPart` or a few, like `GearSlot`): a block per bar in the chords' colours with the playing one lit, the SONG / OWN switch, tapping a block to step through the chords, the chord's name small on its block. Ids for `tools/shot.sh` under the instrument's name (`lug/progression:2`...). It must read well in the focused view and from across the studio.
- [x] The studio's layout for what is coming: places for the laptop and the four instruments, each with room for the player to stand at it and for the camera. The studio may grow (it sits behind the party's +Z wall); the window onto the party, the door, the sofa and what is already in there keep working. Package C builds the Bop Pot at a place of its own choosing; move it to yours when you merge, or tell the lead where it goes.
- [x] A test instrument or a dev scene is enough to show the part working; the real instruments come in D to G.

### C. The Bop Pot

The design: `auditions/2026-11-27-instruments/designs.md`, "3. BOP POT". It plays the studio's eight drum tracks and needs nothing from B. Territory: `src/gear/pot/` (or a name you choose), its tests, its grooves as data (written by a script in `tools/`, like the found cartridges), one constant in `src/studio/studio.gd` for where it stands.

- [x] The pot, the four blobs (BOOM, TAK, TSS, SHAKE: slapped in and out, squashing and wobbling back), BUSY 1 to 5, FEEL, STYLE (LO-FI and HOUSE first; BOOM BAP and BREAKS if they come out as good), KIT, the FILL mushroom, the ring of lights showing the bar and where each blob plays, PLAY.
- [x] Every groove written by hand, five per style, each one something a drummer would play (the user is a drummer). A change lands on the next bar line, never in the middle. (Since the user's feedback on the first build: at once by default, and on the bar line with the pot's switch on BAR.)
- [x] It and the studio's drum machine are a pair: whatever the pot makes, the drum machine shows hit by hit, and a hit changed there is kept (the pot then shows that the beat is its own).
- [x] No cartridge slot.

#### As built by package C

**What it is.** The Bop Pot stands at its place in the studio's back row (`Studio.POT_AT`, right of the laptop's place, behind the drum machine it pairs with), called `pot` by the tools. A round glossy pot of pink candy, its rim 0.85 m up on a stubby plum foot; inside, on a dark floor, four jelly domes round a cream BUSY knob, and up the sloping inside wall five rings of lights. Two wings stand out from its sides: FEEL (STRAIGHT, BOUNCY, LAZY), the NOW and BAR switch and PLAY on the left; STYLE (LO-FI, HOUSE, BOOM BAP, BREAKS), KIT with the kit's name, and the red WIPE DRUMS on the right. The FILL mushroom, spotted, stands on a tongue of candy out of the near rim. 1.7 m across with its wings and 1.35 m deep with its mushroom, so that it fits its place (`Studio.PLACE`) and leaves the way between the places as B left it. It plays the studio's eight drum tracks through `instrument.music`.

**Playing it.**

| Part (id) | Pointer | Keys | What it does |
|---|---|---|---|
| BOOM, TAK, TSS, SHAKE (`blob:0` to `blob:3`) | click | A, S, D, F | A slap: the blob's drums go out (muted) or come back in, at once, heard. A blob with nothing to play is given its groove at its BUSY instead (at once, or on the next bar line: see the switch). Stopped, a blob that comes in is heard once, as a drum is when hit. BOOM is the kick, TAK the snare and the clap, TSS the closed hat, the open hat and the cymbal, SHAKE the percussion and the tom. |
| a blob held | drag up or down on it (a step every 36 px), or the wheel over it | hold its key and press 1 to 5 | Only that blob's BUSY changes, and it is brought in. |
| BUSY (`busy`) | drag, wheel | 1 to 5 | Every blob's BUSY (with a blob held, that blob's). The knob shows the held blob's BUSY, or its own. |
| FEEL (`feel:0` to `feel:2`) | click | Z steps it | STRAIGHT, BOUNCY (swung) or LAZY (swung, the snare and the clap a hair late). |
| STYLE (`style:0` to `style:3`) | click | X steps it | Which book of grooves BUSY turns through; every blob is written again from it, on the style's kit. |
| KIT (`kit`) | click: the next; wheel: either way | C | Every kit there is (`Kit.library()`, A's new ones included); its name is printed under the button. |
| NOW, BAR (`lands:0`, `lands:1`), captioned CHANGES on the left wing | click | B flips it | When a change is heard: NOW (the default) or on the next bar line. Kept while the game runs. |
| PLAY (`play`) | click | Space | Starts and stops the studio's loop. Started with every drum empty, the pot writes its groove first. |
| FILL mushroom (`fill`) | hold | hold Enter | The engine's fill, while held. |
| WIPE DRUMS (`wipe`) | twice | 0 twice | Every drum hit goes (the hint line asks first: the pot has no screen). |
| | | Tab, right mouse, E or Esc | Look up over the pot at the room and the party; look around; leave. |

**When a change is heard: the NOW and BAR switch.** Everything that changes a groove, the feel, the kit or a style is heard when the switch on the left wing says (`PotWriter.at_once`). **NOW**, the default (the user's word after the first build: "i prefer to pretty much all those things the feel, the style, the busy to take effect inmidiadently, but i can see why people would prefer otherwise, maybe it's a switch in the instrument"): at once. The notes are written into the drum tracks where they play, a step at a time and each step whole (a step that keeps a hit never plays empty), so the new groove is picked up at the same place in the bar, as a drum machine jumps to another pattern in time, and heard from the next step the engine has not read yet (it reads a step ahead: a hit due within a step is heard the next time round). The kit, the swing, the late snare and a tempo go in at once the same way (`apply_kit`, `set_param`). The blobs it brings jump at once. **BAR**: on the next bar line, never in the middle (`hand_over`, all eight drum tracks at once); while the loop is stopped it lands at once. A change asked for while another is on its way calls that one off and goes in its place; if that one is already landing (the last step before the bar line), the new one goes on the bar line after. While a change waits the blobs it touches breathe and their lights blink; when it lands they jump. Switched to NOW while a change waits, the change comes in at once. Either way the mutes are the player's: a change never touches one, whatever was slapped meanwhile.

**The hands.** A blob (and the mushroom) is slapped with the whole hand: the palm comes down flat on it and the fingers fan out over it, flattened, and the other hand takes a second blob (`GearPart.flat`, seen to by `GearHands`). The dome goes flat at once (no bounce: Big Walk's snap) and, let go, comes back up on a loose spring, past where it rests and back a few times in half a second (`PotBlob`). Every blob also jiggles with its own sound as it plays. A fingertip turns BUSY.

**The lights.** Each blob glows in its main drum's colour while it is in, flaring with its hits, and is greyed while it is out. The rings, from the inside out: BOOM, TAK, TSS and SHAKE, sixteen lenses each, one a step of the bar their loop is in, lit as hard as the hit there and flashing as the bar passes it; the outer ring is the bar going round like a clock, and a soft light sweeps round behind the step that plays. Five lights at the foot of each blob are its BUSY; all white, breathing, while its beat is its own (OWN), and the lettering under the knob then says OWN instead of BUSY. The candy glows a little with the kick.

**The pair with the drum machine.** The pot keeps no beat of its own: what each blob plays is read from the song (`PotWriter.heard`): one of the book's grooves at a BUSY, nothing (EMPTY), or something else (OWN). So whatever the pot writes, the studio's drum machine shows hit by hit, and a hit changed there is kept: the pot shows that blob as OWN, bar after bar, until BUSY is turned (or the style changed) and the pot writes again. A song loaded into the studio is read the same way: the style whose grooves its drums play, and the feel nearest its swing.

**The first groove.** Written into drums that are all empty (turning BUSY, PLAY, a slap), a groove brings its style's kit and feel, and, while nothing but drums is in the song, the style's tempo (lo-fi 84, house 122, boom bap 90, breaks 100). A style chosen brings its kit, and its tempo on the same condition. Otherwise the tempo is left alone.

**The grooves** are written by hand in `tools/make_grooves.py` (`grooves/<style>.json`, read by `GrooveBook`; edited there, not by hand): five a style, two bars a drum, the second bar where the drummer says something. The backbeat never moves at any BUSY, so that blobs at different BUSYs still play together, and every BUSY has more hits than the one before (the script and a test both check). The closed hat is never on an open hat's step (it would choke it).

| Style (kit, tempo) | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| LO-FI (Dusty, 84, swung 0.45) | Head nod: kick on one and the and of three, snare on two and four, eighths | Lean back: the kick pushes the last sixteenth of two, picks up the top of every second bar; a shaker on the offbeats | Ghost notes: snare ghosts that come and go, a hat tick, an open hat breathing out | Sixteenths: hat and shaker roll sixteenths, kick and snare talk more | Dusty break: doubled kicks, a drag, a soft clap under the backbeat, open hats, a hat triplet, a tom lick into the top |
| HOUSE (Club, 122, 0.25) | Four on the floor: kick, clap on two and four, open hat on every offbeat | Pedal: a closed hat on the beat cutting each open one short, a shaker on the eighths | Shuffle: shaker sixteenths, the hat ticking the last sixteenth of each beat, a ghost clap | Jack: a rim answering the clap, the kick skipping into the second bar, a tom | Peak: closed hats between the open ones, a snare climbing into the top, toms with the shaker |
| BOOM BAP (Punchy, 90, 0.32) | Boom bap: boom, bap, boom boom, bap | Neck snap: hat on the offbeats, a bongo answering on the and of four | Ghost in the crate: ghost snares, an open hat, the bongo talking | In the pocket: sixteenth hats, a clap on the backbeat, ghosts | Crate digger: doubled kicks, open hats, a tom roll down into the top |
| BREAKS (Break, 100, straight) | Breakbeat: kick on one and the and of one, the and of three | Two step: the kick doubles, a ghost, a conga | Ghost break: ghosts round the backbeat, an open hat | Amen: the break everybody knows (its snare: two, the last sixteenth of two, the and of three, four, its last sixteenth) | Funky drummer: sixteenth hats, ghosts between, a clap, the kick stepping on the and of two |

Rendered with `tools/make_grooves.py --stats` (each BUSY alone, four bars, its kit and default feel; the whole to the ear, dBA):

| Style | BUSY 1 | 2 | 3 | 4 | 5 | Peak at 5 |
|---|---|---|---|---|---|---|
| LO-FI | -33.1 | -32.3 | -32.1 | -32.0 | -30.6 | 0.60 |
| HOUSE | -31.0 | -31.0 | -30.9 | -30.3 | -29.2 | 0.77 (0.81 at 4) |
| BOOM BAP | -31.8 | -31.5 | -31.0 | -30.1 | -29.8 | 0.61 |
| BREAKS | -33.7 | -33.2 | -32.6 | -31.0 | -31.4 | 0.76 |

So BUSY makes a beat busier, not much louder (2 to 3 dB from 1 to 5), and nothing clips. Within a beat the snare or clap sits 0 to 2 dB under the kick to the ear, the hats 7 to 13 dB under, the shaker or conga 8 to 16 dB under and the open hats, a hit or two a bar, lower still averaged over the bar. The lo-fi shaker and open hats were a step softer at first (-54 dBA): raised; the boom bap and breaks congas a step louder: lowered.

`--render` writes and renders previews (each style BUSY 1 to 5, FEEL at BUSY 3, the blobs at different BUSYs together) into `.shots/grooves/` and `.shots/audio/grooves/`.

**Code.** `src/gear/pot/`: `BopPot` (the instrument: parts, pointer, keys), `PotWriter` (what it does to the song: writing, handing over, mutes, reading the song back), `GrooveBook` (a style's grooves as data, and matching a track against them), `PotBody` (the object), `PotBlob` (a jelly dome; the mushroom too), `PotKnob` (BUSY), `PotLights`, and `shaders/` (`jelly`, `rings`, `pot_floor`). Tests: `tests/test_the_bop_pot.gd` (twelve, through the real game with real mouse and key events on parts by id: walking up and focusing, BUSY heard at once on NOW (the shaker heard before the bar line, the bar going on where it was), on BAR landing on a bar line after the turn and the drum machine's pads lit for the same hits, the switch (lit, by click and by B, kept after leaving, a waiting change brought in by switching to NOW), slaps out and in with the squash, the hand flat on the blob and the wobble, a mute kept through a landing on BAR, a blob held and turned by key, by drag and by the wheel, two blobs turned in one bar on BAR, OWN after a hit put on the drum machine and kept until BUSY is turned, feel, style and kit at once on NOW and a style on BAR, PLAY on an empty pot and the fill, the first groove's kit, tempo and feel, the red button, and the books as data).

**For `tools/shot.sh`.** From the door: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_left+,159:move_left-,161:move_forward+,235:move_forward-,250:interact` (round the sofa on its right and along behind it; the pot is in reach from there and puts the player behind it). Or `res://dev/rave.tscn --arg rave-place=4.5,0,23.0,0 --input 20:interact`. Then `key=3`, `key=Space`, `tap=pot/blob:0` (a slap), `tap=pot/blob:0+` and `tap=pot/blob:0-` (held), `wheel=pot/blob:2*-2`, `wheel=pot/busy*1`, `key=A+,key=5,key=A-` (only BOOM to 5), `tap=pot/style:1`, `tap=pot/feel:2`, `tap=pot/kit`, `tap=pot/lands:1` or `key=B` (BAR), `key=Enter+` (the fill), `key=Tab`. Music-driven pictures need `--realtime`; on BAR a change lands on the next bar line (2.9 s at 84 BPM). `--arg rave-pot=hidden` in `dev/rave.tscn` does not draw the pot (for measuring), and `rave-measure` writes what its lights cost.

**What it costs**, measured with `dev/rave.tscn --arg rave-measure` (hidden window, 1280 by 720, crowd seed 3), on a machine busy with other agents (load 3 to 9), before the move to its place in the back row: standing behind it in the studio with its groove playing at BUSY 5 and the whole party seen through the glass, 8.3 and 8.9 ms a frame with the pot drawn and 8.4 and 8.9 ms with it hidden (`rave-pot=hidden`), alternating: under the noise. It adds about 100 draw calls (of about 2000 there): its candy is one mesh, the wings' faces another, the rings and the floor one each, and only what is big enough casts a shadow (its own lamp has shadows, as every instrument's does, for the hands). Its lights cost 0.08 to 0.09 ms of script a frame (what each ring shows is read again only when the song or the bar changes; before that it was 0.2 to 0.4 ms). Focused on it, 6.8 ms a frame and 362 draw calls. While nobody looks at the studio it rests with the studio's other instruments (`Studio._rest_unless_seen`). It adds no engine: it only writes notes and hands them over.

**Decisions the user might overturn.**
- **Changes are heard at once by default (NOW)**, the new groove picked up where the bar is; BAR, on the switch, waits for the next bar line. This overturns the design's "it changes on the next bar line, never in the middle", on the user's word; BAR keeps it for whoever wants it. The switch is not saved with the song or between runs of the game.
- **A slap is a mute, and is at once**, on NOW and on BAR. A mute is heard the moment the hand comes down, and the drum machine's mute pads show it.
- **FEEL sets the song's swing**, not the drums' alone, so that a bass or an arpeggio played with the pot grooves with it; LAZY puts the snare and the clap late (0.1 step in lo-fi, 0.08 in house, 0.07 in boom bap, 0.06 in breaks) through their `offset`, which the pot owns while it writes the feel.
- **BOUNCY and LAZY swing the same**; LAZY only adds the late snare.
- **The first groove brings tempo, kit and feel; a style brings its kit** (and its tempo while the song has nothing but drums).
- **Grooves are two bars**, and the drums become two bars long (or stay as long as they are, if longer: the two bars repeat).
- **KIT steps through every kit**, not four buttons: A's new kits made a fixed row too short.
- **No cymbal in any groove**: the kits disagree about what the cymbal is (a ride in Dusty and Deep, a crash in Club and Break), and a crash every bar is no groove. The percussion is whatever the kit has (a shaker in most, a conga in Punchy and Break).
- **Leaving puts the player in front of the pot**, on the way behind the sofa: in the back row the floor behind an instrument is a dead end (B's places leave 0.5 m between neighbours; the player is 0.64 m wide).
- **The wings** carry FEEL and PLAY on the left and STYLE, KIT and the red button on the right, as on the sheet; the mushroom is in front, between the hands.
- **The hint line asks before wiping** (the pot has no screen).
- Its keys: A S D F for the blobs (where the drum machine's voice keys start), 1 to 5 for BUSY, Z X C for feel, style and kit, Space, Enter, 0 as on the drum machine.

**Edits outside `src/gear/pot/`.** `GearPart`: one variable, `flat` (slapped with a flat hand). `GearHands`: a hand on a part that is `flat` lands on it with its palm, flatter and wider, its fingers fanned out over it, and takes no other part meanwhile (a slap wants a hand of its own); five constants, `Limb.slap`, `_slapped`, and a few lines in `_choose_limb`, `_move`, `_move_digit`, `_place_knuckles`, `_draw_palm`, `_draw_digit`. Nothing changes for a part that is not flat (the fingers' tests pass as before). `Studio`: the pot made in `_ready` at `POT_AT`, turned by `BACK_ROW_TURN`, named `POT_NAME`, and added to `_rest_unless_seen`. `Main`: `studio.pot` in `gear`. `dev/rave.gd`: `rave-pot=hidden` and the pot's lights in `rave-measure`. `tests/test_chord_progression.gd` (B's): the place check ignores the pot standing on its own place, and the walk to the back row checks the pot is in reach from the way behind the sofa instead of walking through it. New: `tools/make_grooves.py`, `grooves/`.

**The limits.** The pot has no screen: what it is doing is read from its lights and the hint line. A drag on a blob with the mouse is its only way to hold a blob and turn BUSY with the mouse alone (one pointer). Recognition is exact: a groove with one velocity changed on the drum machine is OWN. Edits made on the drum machine to the drums' sounds between a pot change and its landing (less than a bar, and the player is at the pot) are replaced by the landing, as any handover does. The pot's state (style, BUSY of each blob) is not saved with the song: it is read back from the notes. Each blob's five lights are on its side away from the knob: TSS's are beyond its dome, small from where the player looks.

**What nobody has verified.** Nobody has heard a groove, a fill on them or a feel: they are written by a drummer's reasoning and checked by renders (levels, peaks, where the hits fall) and by tests that compare notes. Whether the grooves make a drummer nod, whether each BUSY is a real step up to the ear, whether the swings and the late snare are the right amounts, whether a slap is a joy (the squash and the wobble were judged from frame sheets) and whether the pot is too big or too pink in the room are the user's to say.

### D. The studio's laptop: the song's progression

Starts when B is merged. Territory: the laptop in the studio (in `src/gear/laptop/` beside the party's, sharing its look), its tests.

- [x] A laptop in the studio that plays the studio's song (it is not the party's effects desk; whether it also has effects is your call, and not needed). On its screen, big: the song's progression in the chords' colours, the playing bar lit, the chord names, and the notes of each chord on a small keyboard.
- [x] Making and changing the progression there, by hand: tapping or typing a bar's chord, the progression's length (one to four bars, with the song's loop), and a handful of named starting progressions for lo-fi and for house, chosen by hand (the N5 phrases have some: "Two cups", "Top four").
- [x] Whatever the studio lacks today to start and shape a song from there: its key, its tempo, starting again empty, play and stop. Check what the studio's instruments already offer before adding.
- [x] Changing the progression on the laptop moves everything that follows it (B's parts), on the next bar line or at once, as sounds best; say which.

### E. The Chord Bar

Starts when B is merged. The design: "1. CHORD BAR". It plays the studio's keys. Territory: `src/gear/chord_bar/`, its tests.

- [x] Seven fat chord buttons in the chords' colours (each with its word for how it feels, its name small), COLOUR, RHYTHM, the STRUM strip, HIGH / LOW, PLAY, REC, the CHORD PROGRESSION part (B).
- [x] The user's note: show the notes of the chord playing on a small keyboard, "so even for someone with deep music theory knowledge... can say, oh yea that's the chord".
- [x] Pressing a button plays that chord. With REC on, on SONG, what is pressed in a bar becomes that bar's chord in the song's progression (so the Chord Bar is the friendly way to write it, and the laptop shows the same); on OWN, it becomes the Chord Bar's own.
- [x] Its rhythms written as notes against B's parts, so they follow the chords.

### F. The Lug

Starts when B is merged. The design: "2. LUG". It plays the studio's bass. Territory: `src/gear/lug/`, its tests.

- [x] THE KNOB (SUB, ROUND, PLUCK, RUBBER, GROWL: about fifteen engine knobs along one path that sounds good everywhere, a helping wheel in the game), the eight note pads (the chord's notes, HOME brightest, and two leading into the next chord), GROOVE (HOLD, BOUNCE, WALK, OFFBEAT), PUMP, OCTAVE, the strip screen, PLAY, REC, the CHORD PROGRESSION part (B).
- [x] The hand round the dinner-plate knob, the arm winding up like a rubber band.
- [x] What it writes follows its chords (B).

### G. The Crank

Starts when B is merged. The design: "10. CRANK". It plays the studio's lead. Territory: `src/gear/crank/`, its tests.

- [x] The crank (turn it and the arpeggio plays on the song's grid; stop and it stops on the next step), the pin drum under glass, SHAPE (UP, DOWN, UP-DOWN, BOUNCE, DICE as the design has it (a new order of the notes each bar, not of the chords), PINS), RATE, RANGE, GATE, SWING, SOUND, PLAY, REC, the CHORD PROGRESSION part (B) in place of the design's FOLLOW and CHORD pads.
- [x] How the arpeggio is played (written into the pattern as notes against B's parts, or an arpeggiator in the engine, exact to the sample): your call, measured and reported. The design notes that a live arpeggio played by the game is only as exact as an audio block.

### H. The proof: two loops made in the studio

Last, when everything above is merged. Territory: a new batch in `auditions/`, a script, its screenshots.

- [x] Make a house loop and a lo-fi loop in the studio with nothing but the instruments' controls (scripted with `tools/shot.sh --input`, or a test that presses real parts): the progression on the laptop or the Chord Bar, a beat on the Bop Pot, a bass on the Lug, an arpeggio on the Crank, a sound or two from A. Render them and put them on the listening page with a short note of what was pressed, so the user hears what the instruments make before playing them.
- [x] Write down every place where making them was awkward, slow or impossible: that list is for the user and the next iteration.

#### As built by package H

Two loops made in the studio with nothing but its instruments, pressed in the real game, on the listening page as `auditions/2026-11-27-studio-loops/` ("Made in the studio: a house loop and a lo-fi loop"). Every note, sound and level in them was put there by a press; nothing in the songs was set by hand.

**How.** A session is a list of moments (`sessions.py` in the batch: wait, then what): walking up to a piece of the studio's gear, and entries of `tools/shot.sh --input` (a part by its id, a key, the wheel, a drag). `session.py` plays one in a hidden window in real time (`res://dev/chords.tscn` with no bench) and writes the studio's song when it ends (`chords-save`); `make.py --play` plays both and keeps the songs in the batch's `songs/`, and `make.py` writes `batch.json` with each recipe from the same lines. The walk between instruments is skipped (`chords-go=FRAME:NAME` in `dev/chords.gd`, new: `Main.focus` on the studio's gear by its variable's name), as `E` in front of it would: walking it was tried and is quick (below). For the demos the user wants later, every press is also kept as data, `presses/<name>.json` (when, at which instrument, a part by id or a key, a tap, held, let go, the wheel), with the `tools/shot.sh` command that plays it (`presses/<name>.input.txt`).

**The house loop** (A minor, 124, four bars; 40 presses and 7 walks, half a minute scripted):

1. Bop Pot: HOUSE (it brings the Club kit, 122 and BOUNCY), BUSY 3 for every blob (Shuffle), BOOM held with 4 (the kick skips into the second bar), PLAY.
2. Laptop: TOP FOUR (Y), KEY - three times (from C minor to A minor: Am F Dm G), FASTER twice (124).
3. Lug: OFFBEAT, the knob six notches towards GROWL (between ROUND and PLUCK); PUMP was on already.
4. Chord Bar: STAB, LAZY TWO, COLOUR up one (LUSH: Am9 Fmaj9 Dm9 G9, rootless over a low root).
5. Crank: GLASS twice (Glass pluck), UP-DOWN, 1/16, RANGE 1, REC, turned for five bars, REC off.
6. Studio keyboard, the mix: on KEYS, SOUND back twice (Chord memory, warmer); LEVEL of BASS up 7 notches, KEYS up 2, LEAD down 4; PAN of KEYS 4 left, LEAD 5 right.
7. Drum machine, the mix: HAT's LEVEL up 9 notches, OPEN HAT's up 7.

**The lo-fi loop** (F major, 80, four bars; 59 presses, 9 of them pins, and 6 walks):

1. Bop Pot: BUSY 3 (LO-FI, where it starts: Ghost notes), FEEL LAZY, KIT three times (Vinyl), PLAY.
2. Laptop: SUNDAY MORNING (Q), KEY + five times (C major to F major: Gm C F Dm), SLOWER four times (80).
3. Lug: BOUNCE, the knob four notches towards SUB, OCTAVE down.
4. Chord Bar: FELT, HOLD, COLOUR up one (LUSH), a slow swipe along the STRUM strip (0.9 s: a strum of 10 to 40 hundredths of a step across each chord).
5. Crank: MUSIC BOX three times (Kalimba, again), UP at 1/4 on RANGE 2, then PINS: the four pins of UP out and five in, a falling tune of chord notes on the one, the last sixteenth of beat one, the and of two, the and of three and beat four (`pin:4:0`, `pin:3:3`, `pin:2:6`, `pin:1:10`, `pin:2:12`: the octave, the seventh, the fifth, the third, the fifth: G5 F5 D5 Bb4 D5 over Gm7), RATE 1/8 (two steps a note), REC, turned for five bars, REC off.
6. Studio keyboard, the mix: on KEYS, SOUND on three times (Suitcase Rhodes), LEVEL down 3, PAN 4 left; BASS's LEVEL up 4; LEAD's PAN 5 right.

The page has the lo-fi loop a second time (A) with the shipped lo-fi song's tape and filter on the master, which the studio cannot set (below): the same song file with the master's knobs added, within 0.1 dB to the ear.

**How they were judged.** Rendered after every round and read against the shipped house and lo-fi songs, as numbers (each track's level to the ear, the bands) and spectrograms; five rounds for house, four for lo-fi. What changed:

- House, first round: the Crank's Glass bell at 1/16 was **-23.5 dBA, ten decibels over everything else** (kick -33.8, keys -34.9, bass -37.5). Then the Chord Bar's STABS and the Lug's OFFBEAT were found on the very same steps (the four "and"s): LAZY TWO instead. Soft pluck was dull (cutoff 380 Hz): Glass pluck. The mix went to the studio keyboard and the drum machine. The Deep kit (A's lighter low end, which the user kept) was tried: its kick sat 3 dB under the clap with no room to raise it (its level 0.9 of 1), so the loop keeps Club.
- Lo-fi, first round: the bass was **4.9 dB over the kick to the ear with nothing under 60 Hz**: in F major the Lug's roots sit from F2 up and BOUNCE's octaves reach D4 (OCTAVE down: 48 % of it under 60 Hz). LAZY TWO left the bar empty from step 12 (dark columns in the spectrogram): HOLD. Suitcase Rhodes came in 3.7 dB hotter than Felt keys: down 3 notches. The Crank's first climbs (UP 1/8 over two octaves) were replaced by pins.

| To the ear, dBA | Kick | Snare / clap | Hats | Bass | Keys | Lead | Mix (peak) |
|---|---|---|---|---|---|---|---|
| House loop | -33.7 | -34.5 | -44.7, -43.0 | -35.9 | -36.1 | -35.5 | -28.6 (0.83) |
| Shipped house song | -33.8 | -34.8 | -48.3, -45.2 | -35.8 | -35.4 | -34.4 | -28.0 (0.77) |
| Lo-fi loop | -37.2 | -36.7 | -45.9 | -36.2 | -32.2 | -34.4 | -28.4 (0.86) |
| Shipped lo-fi song | -35.8 | -36.3 | -42.9 | -35.9 | -31.0 | -32.6 | -27.4 (0.67) |

Nothing clips; both loops are balanced as the shipped songs are. Both are dark, as the shipped songs are: kick and bass carry 94 to 96 % of the energy, under 1 % is above 1 kHz.

**Awkward, slow or impossible**, the most important first:

1. **What is made cannot be kept.** The studio has no save, no load and no name for its song (the booth's SAVE is in the party and saves the party's song). Quit the game and the loop is gone. *Impossible.*
2. **The studio has no master.** Tape (wow, flutter, drive, hiss, crackle), the master filter, the reverb's time and damping, the echo's time and repeats and the volume are set only on the booth's flat panel, for the party's song. The lo-fi sound of this game (the shipped lo-fi song's tape and 6.5 kHz filter) cannot be made in the studio; the A take on the page is what it would add. *Impossible.*
3. **No mixer on the easy instruments.** None of the four has a level or a pan, and their sounds come in at their own levels, which differed by ten decibels in a loop (the Glass bell, above). Balancing took the front row: the studio keyboard (a TRACK, then the first two knobs of its first page, LEVEL and PAN) and the drum machine (a voice, then its second knob). Nothing shows how loud each part is against the others. The Lug's knob sets the bass's level as it moves along its path, so turning it after mixing undoes the mix: mix last. *Slow, and easy to undo.*
4. **Every bar is the same but for its chord.** Each easy instrument writes one bar played on each chord (the pot two bars): no fill into the top (the pot's FILL is held live and never written), no turnaround in the bass, no answer in the tune. Varying a bar means REC on the Crank while changing its shape, the Lug's pads with REC, or the drum machine and keyboard by hand; none was done here. The loops are right and static.
5. **The Chord Bar's six sounds leave out the keys the user kept** (Suitcase Rhodes, Felt piano, Wurly, Deep Rhodes, Piano house, Chord memory, warmer, Silk pad, Dusk pad...). They are reached only from the studio keyboard's SOUND < >, a step at a time through 90 synth sounds (Felt keys to Suitcase Rhodes three steps, Deep stab to Chord memory, warmer two back). *Slow.*
6. **The Crank's drum shows part of a bar.** Pins are put in where the drum stands: the bar's first step sits at the comb on the far top, at a grazing angle, and its last three are under the drum, out of sight; reaching them means turning the crank to bring them round. Pins and holes are a few pixels across in the focused view, and the left hand at rest covers the RATE lever and a block of the CHORD PROGRESSION part. *Fiddly.* (The tools' id for a pin by the comb clicked the step before; fixed, below.)
7. **Recording the Crank is holding it for the whole loop**, and a bit: five bars is 15 s at 80. Pins set by hand play only while it turns, so a tune pinned on the drum is also kept by turning through the loop with REC on. *Slow.*
8. **The Lug sits high in E, F and F#.** The key's own note is put between G1 and F#2, so in F major the home root is F2 and the rest climb to E3 (with BOUNCE's octave up to D4): no sub, and loud to the ear, until OCTAVE down.
9. **STABS and OFFBEAT clash.** Both play the four "and"s, so the chords and the bass hit together and leave the rest of each beat empty. Nothing on either says so.
10. **A quick swipe does not strum.** A 0.3 s swipe along the strip wrote 2 to 8 hundredths of a step across the chord (not heard); 0.9 s gave 10 to 40. The screen says the strum in words only.
11. **Small ones.** A named progression keeps the song's root, so Top four in the new song is C minor, not the A minor of its table (three KEY - presses). KIT on the pot steps through twelve kits one at a time. The Vinyl kit's hats cannot go up (0.9 of 1): -46 dBA against -43 in the shipped lo-fi song. Everything is dark (above), and nothing in the studio brightens a mix but each sound's own filter on the keyboard's pages.

**What went well.** One key on the laptop (Q or Y) and a few KEY presses gave the bass, the chords and the arpeggio their notes in the right key at once, and a chord changed there moved all three. Every change was heard at once and no instrument undid another's work. The pot's first groove brought its style's kit, tempo and feel. Walking between instruments is quick: leaving puts the player on the walkway, half a second from the Lug to the Chord Bar and E, a second and a half from the Chord Bar round the sofa to the studio keyboard (tried with `rave-trace`). Each loop is a few minutes' work for a person who knows what to press.

**A fix.** `Crank.point_of("pin:ROW:STEP")` aimed at a pin's tip, while a press is tested against the drum's shell, 4 mm over its surface: by the comb the ray met the shell beyond the tip and the click went to the step before. It aims at the shell now (`Crank.PIN_SHELL`, shared by both). Only the tools' ids changed; the pointer's own clicks did not.

**Timing the presses in bars and beats** (for demos played back later). The sessions were timed in frames at 60 a second, in real time; nothing in them waits for the music except the crank. A player of them would keep the order and anchor what happens while the loop plays to the studio song's clock (`music.bar_count`, `music.step`): presses before PLAY a beat apart, after PLAY each on the beat after the one before (a walk up to an instrument a bar), REC on a beat before a bar line, the crank held from that bar line for the loop's length and one bar more, REC off on the bar after. Frames would then not matter, at any tempo or frame rate.

**Edits outside the territory.** `dev/chords.gd` (`chords-go`), `src/gear/crank/crank.gd` (the fix), this section and the boxes, a Status entry in `docs/roadmap.md`, two lines in `CLAUDE.md`.

**What nobody has verified.** Nobody has heard either loop. Whether they sound like house and lo-fi, whether the Glass pluck arpeggio is too busy over four bars, whether the pinned kalimba tune is a tune, and how much the tape take adds, are the user's to say. Nobody has made a loop by hand with a mouse: the presses were scripted, so how long finding each part takes a person is guessed, not measured.

## As built by package B

The song's chords, the parts written against them, the CHORD PROGRESSION part, and room in the studio for what comes next. Everything here plays through the song player it is given (`instrument.music`), never `Music` by name.

### In short, for D to G

```gdscript
# The song's progression: a chord a bar, as degrees of the key (0 is chord 1).
music.set_progression(Progression.new([1, 4, 0, 5]))   # ii V I vi: Dm G C Am in C major
music.set_chord(2, 3)                                  # bar 3 becomes chord 4
music.chord(-1, Chord.WARM).name()                     # the chord heard now: "G7"
music.chords_changed                                    # the progression or the key changed

# The Lug: the root on beat one, the fifth on the and of two, over the song's chords.
var part := ChordPart.new()            # SONG: follows the song's progression
part.low = 36                          # its roots sit from C2 up to B2
part.add(0, ChordPart.ROOT, 110, 3)    # step 0: the root, velocity 110, three steps long
part.add(6, ChordPart.FIFTH, 96, 2)    # step 6 (the and of two): the fifth
music.set_part(music.song.track_index(&"bass"), part)
# The bass now plays D2 A2 | G2 D3 | C2 G2 | A2 E3, and whatever the chords become.

# The CHORD PROGRESSION part on the instrument: blocks, SONG/OWN, found by id.
var strip := GearProgression.new(track)
strip.attach(self, deck, Vector3(0.0, 0.0, -0.2), 0.25)   # tools: tap=lug/progression:2
```

### Where it is

| | |
|---|---|
| `src/music/progression.gd` | `Progression`: a chord a bar, one to four bars, as degrees of the key |
| `src/music/chord.gd` | `Chord`: one of the key's seven chords in a colour: its name, notes, colour on the gear, and voicing |
| `src/music/chord_part.gd` | `ChordPart`: what an easy instrument plays, as roles of the chords |
| `src/music/song_key.gd` | gained `harmony_intervals`, `spelled`, `spell`: the key's letters |
| `src/music/song.gd`, `track.gd` | `Song.progression`, `Track.chord_part`, both in the song file |
| `src/music/music.gd` | `SongPlayer`: `set_progression`, `set_chord`, `chord_bar`, `chord`, `set_part`, `chord_part`, `follows`, `nearest_step`, the signals `chords_changed` and `part_changed` |
| `src/gear/gear_progression.gd` | `GearProgression`: the CHORD PROGRESSION part |
| `src/gear/instrument.gd` | `progressions`, and presses and the wheel handed to them first |
| `src/studio/studio.gd` | the room 3.4 m deeper, and the places of iteration 6's gear |
| `dev/chord_bench.gd`, `dev/chords.gd`, `dev/chords.tscn` | a test bench with two parts on it, standing in the studio |
| `tests/test_chords.gd`, `test_music_chords.gd`, `test_chord_progression.gd` | the data, through `Music`, and the part pressed with real mouse events in the game |

### The song's progression

`Song.progression` is a `Progression`: `chords`, one degree a bar (0 to 6; the player sees chord 1 to chord 7), one to four bars. It loops from the top of the song like a track: the chord on a bar of the song is `progression.at(bar)`. A song without one (every song file before this) has one bar of chord 1, which is not written to the file; otherwise the file has `"progression": [1, 4, 0, 5]` at its top. The Rust reader ignores it.

Degrees, not chords: change the key and every chord moves with it (chord 2 is Dm in C major and Bdim in A minor). A pentatonic key takes its chords from the scale it is cut from (major or minor), so every key has seven. The chords are the key's own, as decided; anything else stays possible on the keyboard.

- `music.set_progression(chords: Progression)`: the whole of it. `music.set_chord(bar, degree)`: one bar; a bar past the end makes it longer, repeating it (`Progression.with_chord`).
- `music.chord_bar()`: which bar of the progression is heard now (the song's bar round its length). `music.chord(at_bar = -1, colour = Chord.PLAIN) -> Chord`: a chord of it, by default the one heard.
- `music.set_key` changes the chords too (they are degrees), and says so.
- Signal `chords_changed`: the progression or the key changed, or a new song was loaded. Every part that follows has been written again by then.
- `Progression`: `size()`, `at(bar)`, `with_chord(bar, degree)`, `resized(bars)`, `copy()`, `same_as()`, `is_plain()`, `to_array()`, `Progression.read(json_value)`.

The length of the progression and the song's loop are separate: a part that follows the progression is written as long as the longer of the two (below), so the song grows with it. D decides what its length control does to the song.

### Chords: names, notes, colours, voicings

`Chord.new(key, degree, colour)`. A colour is how full the chord is, the Chord Bar's COLOUR: `Chord.PLAIN` (three notes), `WARM` (a seventh), `LUSH` (a ninth, with no root in the hands: the bass has it), `FLOATY` (no third: sus2, or sus4 where the second would grind, or stacked fourths on chord 7). `LUSH` leaves out a ninth that would be a half step over the root (chords 3 and 7 of a major key are Em7 and Bm7b5, as the Chord Bar's design has them).

- `name()`: "Dm7", "Bbmaj9", "F#m7b5", "B7sus4", "Am(maj7)", "Caug", "E#dim" (F sharp major has an E sharp). The letters are the key's own: `SongKey.spelled()` spells the key with one letter a degree and its key signature's sharps or flats (D flat major, not C sharp; E flat minor, not D sharp; F sharp major, not G flat), `SongKey.spell(pitch)` any note in it. Also `suffix()`, `root_name()`.
- `number()` 1 to 7, `color()`, `Chord.color_of(degree)`, `mood()` (the Chord Bar's words by degree: HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE; they fit a major key, E chooses for minor).
- Notes: `note_names()` (["D", "F", "A", "C"]), `tones()` (pitch classes), `intervals()` (semitones over the root), `pitches(low)` (for a small keyboard), `root_pitch(low)`, `step(n)` (semitones to the key's note n steps over the root), `upper()` (what the hands play over the bass).
- `voiced(previous, low, high) -> PackedInt32Array`: the chord's upper notes voiced the way a keyboard player leads them, within `low` to `high`: every inversion as a close stack, and for four notes the drop-2 spread too. The one chosen moves its notes the least from `previous` (each voice to where it has least to go, the top voice counted twice because it is the one heard), keeps away from seconds below the low limits keyboard players keep to (a half step under G3, a whole step under E3), and does not wander off the middle. With nothing before it, the one nearest the middle. `Chord.movement(from, to)` is that measure. Tested: ii V I vi in C with sevenths moves 2 to 4 semitones a change; falling fifths drift a close voicing down, so once a loop it climbs back (about 8); round the loop twice it plays the same voicings.

**The colours** (`Chord.COLORS`, the one place every piece of gear reads): 1 gold, 2 aqua, 3 lavender, 4 green, 5 orange-red, 6 blue, 7 magenta. Bright chords warm, soft ones cool; every pair at least 39 degrees apart in hue (a test holds them over 30), so that they are told apart lit on dark gear, under the studio's warm lamps and from a step away. They are the Chord Bar design's colours, which the user loved, with two changes: chord 2 is aqua instead of the design's peach, and chord 1 is a little yellower and chord 5 a little redder, because peach, gold and orange were three warm colours within 30 degrees of each other and ran together under warm light.

The flat drawing every screen can share: `GearProgression.draw_blocks(canvas, rect, progression, key, playing_bar, colour, bars, followed)` (the blocks as on the part, the bar heard framed) and `GearProgression.draw_keys(canvas, rect, pitches, tint, low, high)` (a small keyboard with the chord's notes lit: the user's wish for the Chord Bar). The dev bench's screen uses both.

### Parts written against the chords: `ChordPart`

What an easy instrument writes is a `ChordPart`: hits as roles of the chord instead of pitches. A synth track carries one (`Track.chord_part`); while it follows, the track's notes are written from it for the chords it follows, and written again whenever they change.

- **What it follows**: `source` is `ChordPart.SONG` (the song's progression, the default) or `OWN` (`own`, a `Progression` of its own). `part.go_own(song.progression)` switches to OWN starting from the song's chords, so nothing is heard to change until a chord is.
- **Its pattern**: `bars` (1 to 4) and `hits`, each a step of the pattern, a role, and the rest of a note: velocity, length, chance, nudge, repeats. `add(step, role, velocity, length, chance, nudge, repeat)` (replaces the same role on the same step), `remove(step, role)`, `hits_at(step)`, `clear()`.
- **Roles**: a number of scale steps over the chord's root: `ROOT` 0, `SECOND` 1, `THIRD` 2, `FOURTH` 3, `FIFTH` 4, `SIXTH` 5, `SEVENTH` 6, `OCTAVE` 7, `NINTH` 8, and on up (`FIFTH + OCTAVE`) or down (`ROOT - OCTAVE`), three octaves either way. The root is placed at `low` or the first pitch above it, so roots stay in a register an octave wide wherever the chords go. `BELOW_NEXT`: a half step under the next bar's root (or, where that half step is where the bass already is, the key's note over it). `ABOVE_NEXT`: the key's note over the next root. `ChordPart.voice(k)`: the k-th note from the bottom of the chord voiced in the part's `colour` within `voicing` (a `Vector2i` of pitches), each bar led from the bar before and the first from the last, round the loop; a voice the chord does not have plays nothing.
- **What it writes**: `render(song) -> Array[Note]`; `bars_over(chords)`: the track is as long as the longer of the pattern and the chords (a one-bar groove over four chords is four bars, a bar on each chord), at most four bars. Each bar's hits are played over that bar's chord; the last bar's next chord is the first's.
- **Through the song player**: `music.set_part(track, part, follow = true)` keeps a copy and writes the notes at once (and the track's length); without `follow` it is kept and nothing is written. `music.chord_part(track)` (the song's own: read it, change a `copy()` and give it back), `music.follows(track)`, signal `part_changed(track)`. Drums cannot follow chords.
- **When a rewrite is heard: at once.** The notes are rewritten the moment the chords change, each step handed to the engine by itself (there is no moment when the track is empty). A bar further on is heard changed when it comes round; the bar that is playing changes for the rest of the bar, while notes it already started ring on to their end. Why at once and not on the bar line: tapping a block should be heard now, like every other edit in this game (a hit on the drum machine, a step on the keyboard), and the bar line would take a handover per part, which the rack and the slots also use (one at a time per track). An instrument that wants a change to land on the bar line (D, for the laptop) can call `set_progression` just before it: at `step_started` of the bar's last step is about right (the engine reads a step ahead).
- **A hand edit makes it plain**: `put_note`, `remove_note`, a length set by hand (`set_length`, `set_track_length`, `set_param("length")`), and recording and rolls (which go through `put_note`) on a following track leave its notes as they are and set `following` false (`part_changed`). The chords changing then leaves the track alone, and the part is kept, so the instrument can show what it was and write it again if the player asks: `music.set_part(track, music.chord_part(track))`. Sound, mute and solo are not notes and change nothing. The red button (`clear_tracks`) takes the part away with the notes, and so does a cartridge poured in (the track is the cartridge's): `Track.clear()` drops it, `Track.take()` copies it.
- **So an easy instrument writes only through `set_part`**, never `put_note`, or its own writing makes it plain. To record hits in time (the Lug's pads with REC), `music.nearest_step(track)` is the step a note played now belongs on (as recording rounds it, swing allowed for; -1 while stopped). Write it into the part once that step has been heard (`step_started`), or the pattern plays it again on top of the hand, and sound the hand's note meanwhile with `preview_note`, which is never recorded.
- **Saved with the song**: a track entry has `"part": {...}` (`to_data()`: source, colour, low, voicing, bars, own, the hits as `[step, role, velocity, length, chance, nudge, repeat]`, and `"following": false` once plain). Its notes are written as well, so the Rust renderer, a song opened somewhere that knows nothing of parts, and every old instrument play them as they are. Loading does not write them again: the file's notes are what plays until the chords next change.
- **Into a cartridge, one day** (the user may want slots on the easy instruments after all): a `ChordPart` holds no pitch and no key, only roles, degrees and a register, so it is data a cartridge can carry and pour anywhere, where it follows that song's chords. How: `Cartridge.Part` gains a `chord_part` dictionary (`ChordPart.to_data()`), written by `CartridgeSlot.capture` when the track follows; `CartridgeSlot._stage` and `pour` put it on the track (`ChordPart.from_data`) and write its notes against the song it is poured into (`render(source)`) instead of fitting the cartridge's notes to the key; the captured plain notes stay in the cartridge too, for instruments and songs that know nothing of parts. An OWN part brings its own chords, as degrees, so they fit the new key as well. None of this is built.

More examples, for the instruments to come:

```gdscript
# The Chord Bar, WARM on LAZY TWO with a strum: the root low under the voices.
var chords := ChordPart.new()
chords.colour = Chord.WARM
chords.low = 40                         # the bass root from E2
chords.voicing = Vector2i(52, 76)       # the hands from E3 to E5 (HIGH / LOW moves this)
for at in [0, 6]:
	chords.add(at, ChordPart.ROOT, 84, 3)
	for k in ChordPart.VOICES:          # a voice the chord lacks plays nothing
		chords.add(at, ChordPart.voice(k), 78 - 2 * k, 3, 100, 6 * k)   # nudged: the strum

# The Crank, UP 1/8 over two octaves of a seventh chord.
var arp := ChordPart.new()
arp.low = 64
var up := [ChordPart.ROOT, ChordPart.THIRD, ChordPart.FIFTH, ChordPart.SEVENTH]
for i in 8:
	arp.add(i * 2, up[i % 4] + ChordPart.OCTAVE * (i / 4), 90 if i % 4 == 0 else 74, 2)

# A bar that walks into the next chord (the Lug's WALK).
walk.add(0, ChordPart.ROOT, 110, 3); walk.add(4, ChordPart.OCTAVE, 90, 3)
walk.add(8, ChordPart.FIFTH, 96, 3); walk.add(12, ChordPart.BELOW_NEXT, 92, 3)
```

Rendered through the dev bench (ii V I vi in C, then i VI iv v in A minor), the parts came out as meant: the bass D A D F# | G D G B | C G C G# | A E A C# (the half steps leading into each next root; in A minor the G# into the A), the sevenths F A C D, F G B D, G B C E, G A C E (one or two notes moving a change), and the arpeggio climbing from each chord's root. `tools/render.sh` of it showed each bar's arpeggio starting from a new root and the loop coming round after four bars.

### The CHORD PROGRESSION part: `GearProgression`

The same part on every easy instrument that plays notes, built once like the slot. On a dark plinth under the caption CHORD PROGRESSION: four blocks, a bar each, each in its chord's colour with the chord's number big and its name small (white letters edged in dark, readable on every colour). The block of the bar heard stands up a few millimetres in full colour, framed in white and pulsing with the beat; the others are a deep shade of their colour. A block past the progression's end is grey with a plus. Beside them the switch, a rocker reading SONG over OWN, tipped down on the one chosen, which is lit (SONG warm white, OWN in the track's colour), with CHORDS FROM over it.

- **A tap on a block** steps that bar to the next chord (1, 2 ... 7, 1); with Shift, back; the wheel either way. On SONG that is `set_progression` (the song's chords, and everything that follows them); on OWN, the part's own chords. A tap on a block with a plus makes the progression that long, repeating it, and changes no chord. While the loop is stopped the new chord is heard on the track for a moment (its root on the bass, voiced on the others), as the drum machine lets a hit be heard.
- **The switch** flips SONG and OWN. OWN starts from the song's chords.
- **Not following** (the notes were written by hand, or the track has notes and no part): the blocks go grey and the caption says NOTES BY HAND, in amber. If the part is there, CHORDS FROM becomes FOLLOW and the switch blinks: pressing it writes the part again over the chords, dropping the hand's changes (the player's choice). On a track with notes by hand and no part, the switch makes a part that holds SONG or OWN and leaves the notes alone.
- **Ids**: `progression:0` to `progression:3` and `progression_source`, under the instrument's name for the tools (`tap=lug/progression:2`, `wheel=lug/progression:0*2`, `tap=lug/progression_source`). `GearProgression.new(track, prefix)` gives an instrument with two of them other ids.
- **On an instrument**: `GearProgression.new(track)` (or -1: the song's progression only, no switch, for the laptop), then `strip.attach(instrument, onto, at, lean)`. It takes the instrument's song player, its parts become the instrument's (`part(id)`, `point_of(id)`), and the instrument hands it every press and turn of the wheel on them before its own `_press` and `_wheel` (`Instrument.progressions`). `show_track(index)` for an instrument that switches tracks; `colour` (`Chord.WARM`...) for how the names are written (the Chord Bar sets its COLOUR here). `size()` is 0.49 × 0.13 m with the switch (0.37 m across without); for a bigger instrument scale the node (`strip.scale = Vector3.ONE * 1.3`). It reads everything from the song player and keeps nothing of its own.
- **For tests**: `says(index)` ("2 Dm7", "+"), `caption()`, `glow(index)`, `playing_bar()` (-1 stopped), `source()`, `chords()`, `following()`, `press(part, backwards)`, `step_block(bar, by)`, `flip()`.
- **Readable**: in the focused view the numbers and names read at a glance; from a neighbour's place (2.5 m) the colours and the bar heard read, the names do not. The parts face their players, so from the sofa and the door they are seen from behind: what reads from across the room is each instrument's own business (the Chord Bar's design has its progression as lights on its back).

### The studio's places

The studio is 3.4 m deeper (`Studio.DEPTH` 10.4: the back wall at z 23.8), and behind the sofa there is a row of five places, all facing the glass like the keyboard and the drum machine, so whoever plays them looks out over the room at the party. A place is where the instrument's origin goes (on the floor, in its middle); it may take `Studio.PLACE` (1.7 m across, 1.0 m deep) round it, and its player stands within `Studio.STAND` (1 m) of its near edge, with the camera above and behind them before the back wall (0.5 m spare behind the player's place).

| | Constant | Origin | Tools' name |
|---|---|---|---|
| The Lug | `Studio.LUG_AT` | (-4.5, 0, 21.8) | `lug` |
| The Chord Bar | `Studio.CHORD_BAR_AT` | (-2.3, 0, 21.8) | `chord_bar` |
| The laptop | `Studio.LAPTOP_AT` | (0, 0, 21.8) | `studio_laptop` |
| The Crank | `Studio.CRANK_AT` | (2.3, 0, 21.8) | `crank` |
| The Bop Pot | `Studio.POT_AT` | (4.5, 0, 21.8) | `pot` |

All are turned by `Studio.BACK_ROW_TURN` (0); the tools' names are constants too (`Studio.LUG_NAME`...). The keys' and the bass's instruments are on the left, the keyboard's side; the pot is on the right, behind the drum machine, its pair; the laptop that holds the chords is in the middle. Package C's pot goes to `POT_AT` at merge. An instrument put at a place should rest with the studio's others while nobody looks at the studio (`Studio._rest_unless_seen` lists the keyboard, the drum machine and the monitors today), its CHORD PROGRESSION part with it. Nothing else moved: the front row, the shelf, the sofa (and the sofa's scripted walk), the tables and the crate; the beams, the cloth on the +X wall and the room's air reach the new back wall. From the door the way is round either side of the sofa (x -2.5 or 4.0) and along behind it (z 20.8); the crate's table stands in that walkway behind the sofa's right end, with a metre to spare. Tested: nothing solid on any place or where its player stands, room for the camera, and the way walked from the door to every player's place on both sides.

### The dev bench

`res://dev/chords.tscn`: the game with a bench at the laptop's place (`dev/chord_bench.gd`, called `bench` by the tools): the song's progression as the laptop will have it (`bench/song:0` to `song:3`, a part with no track), the part as an easy instrument has it for the track chosen with BASS, KEYS and LEAD (`bench/progression:N`, `bench/progression_source`), PARTS (a part on each synth track: the Lug's example with an octave and a lead-in, held voiced sevenths with a strum, an arpeggio up two octaves; and a quiet beat), KEY (the next of six keys), PLAY, and a screen drawing the progression flat with the chord heard and its notes on a small keyboard. Its arguments are at the top of `dev/chords.gd`: `chords-progression=1,4,0,5`, `chords-key=9,minor`, `chords-parts`, `chords-play`, `chords-focus=FRAME`, `chords-track=keys`, `chords-hand=FRAME`, `chords-view=plan|row|across|sofa|beside`, `chords-places`, `chords-strips=N`, `chords-bench=none`, `chords-save=FRAME:PATH`, `chords-measure=FROM:FRAMES`.

```
tools/shot.sh --realtime --frames 240 --arg chords-progression=1,4,0,5 --arg chords-parts \
  --arg chords-play --arg chords-focus=20 --input 120:tap=bench/progression:1 res://dev/chords.tscn
```

### What it costs

Measured in the studio with `dev/chords.tscn` (hidden window, 1280 by 720, the camera in front of the sofa looking at the back row, `chords-view=row`, the studio's song playing three parts and a beat), alternating, three rounds, on a machine busy with other agents' checks (load 7 to 20, so whole frames vary by more than the part costs):

| | Frame (best round) | Draw calls | Nodes |
|---|---|---|---|
| The studio, no bench | 4.6 ms | 125 | 4114 |
| With the bench (two parts, a screen, a table, a shadowed lamp) | 6.0 ms | 226 | 4071 |
| The bench and 4 more parts (as on the four easy instruments) | 6.2 ms | 323 | 4182 |
| The bench and 24 more parts | 8.5 ms | 611 | 4822 |

- **A part costs 16 draw calls and 32 nodes**, and its script about 7 µs a frame (timed alone, `chords-time`: it lights four blocks and sets a material only when what it shows changed, the bar heard and the beat's pulse on that one block; its lettering is written only when the chords, the key or the part change). From the frames, at most about 0.07 ms a part; four of them are within the noise. Most of the bench's own cost is its shadowed lamp and its screen, not its parts.
- **Writing parts again** when the chords change: 1.7 ms for three parts of four bars (a keys part of four voices twice a bar, an arpeggio of eight notes a bar, a bass), on a tap, never every frame.
- Nothing in the engine changed: what follows chords is plain notes there.

### Decisions the user might overturn

- **Degrees of the key only**, as decided: no borrowed chords and no secondary dominants (the N5 "Two cups" changes, with their E7 and C13, cannot be written as a progression; they still can on the keyboard).
- **Chord colours**: the design's, with chord 2 aqua instead of peach, and gold and orange pushed apart.
- **Rewrites are heard at once**, not on the bar line.
- **Any hand edit makes the whole part plain**, a length set on the keyboard included (the studio keyboard's LENGTH sets all three synth tracks). The way back is the switch's FOLLOW, which drops the hand's changes.
- **The red button and a cartridge take the part away**; sound, mute and solo keep it.
- **A part is as long as the longer of its pattern and its chords**, so a one-bar groove over four chords makes the song four bars long.
- **Roots sit in a fixed octave** from the part's `low` (a bass from A1 plays D2 G2 C2 A1 over ii V I vi), not led like the voices.
- **A block past the end lengthens the progression**, repeating it; nothing on the part shortens it (the laptop's job).
- **Tapping steps through the chords** (seven taps round); Shift steps back.
- **A chord is heard when its block is tapped only while the loop is stopped.**
- **The back row**: five places behind the sofa, facing the glass, the room 3.4 m deeper. The other way round (the instruments in front of the sofa, the sofa at the back, as in a control room) would let the sofa see their faces, but it moves the sofa and its walk, crowds the shelf and splits the five with the aisle to the sofa.

### Edits outside package B's territory

- `src/gear/instrument.gd`: a variable `progressions`, a few lines in `press()` and `_mouse_button()` that hand a press or the wheel to a CHORD PROGRESSION part first, and four lines of its doc comment. No new function (it has the linter's 20).

### The limits

- One progression for the whole song (one per rack section is still open).
- A role is always a note of the key, but for the half step under the next root: no blue notes.
- Voicing is a search over close and drop-2 stacks: no wider open voicings, no shells, no doubled notes.
- Roots do not lead: a bass whose `low` is near a chord's root jumps an octave between neighbouring chords.
- `nearest_step` gives the step; holding a recorded hit until its step has been heard is the instrument's to do.
- A handed-over track keeps the part it came with, its notes as handed over until the chords next change.

### What nobody has verified

Nobody has heard any of it: the bass lines, voicings and arpeggios were checked as notes, by reasoning and by a spectrogram. Whether the colours are the right ones for the user, whether stepping through seven chords by tapping is pleasant or tedious, whether a change heard at once in the middle of a bar sounds like a mistake, and whether the back row is a good place to compose in are the user's to say.

## As built by package D

The studio's laptop: where the song's chords are made, and where a song is started and shaped. It stands at `Studio.LAPTOP_AT`, in the middle of the back row behind the sofa, facing the glass, and plays the studio's song (`main.studio.music`, through `instrument.music`). It is not the party's effects desk and has no effects; it shares the party laptop's look (shell, keys, the strip of light along its front, a table and a lamp).

### Where it is, and how to get there

| | |
|---|---|
| `src/gear/laptop/studio_laptop.gd` | `StudioLaptop` (`main.studio.laptop`): the instrument, what every part and key does |
| `src/gear/laptop/studio_laptop_body.gd` | `StudioLaptopBody`: the table, the laptop, its parts and lights, the progression on the back of the lid |
| `src/gear/laptop/studio_laptop_screen.gd` | `StudioLaptopScreen`: the screen |
| `src/gear/laptop/chord_book.gd` | `ChordBook`: the ten named starting progressions, as data |
| `tests/test_the_studio_laptop.gd` | nine tests through the game |

- **On foot, from the door**: round the left of the sofa, along behind it, through the gap between the laptop's place and the Chord Bar's, and along behind the laptop: `tools/shot.sh --input 5:look=1122x0,10:move_forward+,95:move_forward-,97:move_right+,134:move_right-,136:move_forward+,198:move_forward-,200:move_left+,219:move_left-,221:move_forward+,249:move_forward-,251:move_left+,268:move_left-,285:interact` focuses on it (reach 2.3 m from its middle; the player stands 0.5 m behind its near edge). Placed: `res://dev/rave.tscn` with `--arg rave-place=0,0,22.8,0 --input 20:interact`.
- **In the chords dev scene** (`res://dev/chords.tscn`): `--arg chords-laptop=FRAME` focuses on it at that frame (and puts no bench up: with the bench, the laptop is taken out, the bench standing in its place as before); `chords-laptop=none` takes it out, for measuring; `chords-parts` now works with no bench. `tools/shot.sh --realtime --frames 150 --arg chords-progression=1,4,0,5 --arg chords-parts --arg chords-play --arg chords-laptop=20 res://dev/chords.tscn` is the laptop with three parts following ii V I vi.
- **Focused** the camera is over the player's head and looks down at the keys and the screen, held steady. **Tab** looks up over the lid and the sofa, out through the glass at the party.

### The laptop

On its keyboard, from the screen towards the player (ids for the tools, `tap=studio_laptop/chord:4`; the computer's key; what it does):

| Part | Id | Key | Does |
|---|---|---|---|
| The song's CHORD PROGRESSION (B's part, no track, 1.3 times as big) | `bar:0` to `bar:3` | Left, Right | A click chooses the bar the next chord goes into (a white mark under it; a block with a plus is a new bar). The wheel steps its chord, as on every instrument. While stopped, its chord is heard. |
| KEY -, KEY + | `root:-1`, `root:1` | Z, X | The song's root a semitone down or up (the scale stays; the chords, being degrees, move with it). The wheel too. |
| SCALE | `scale` | C | The next of the game's nine scales; with Shift, the one before. |
| BARS -, BARS + | `bars:-1`, `bars:1` | minus, equals | The progression a bar shorter or longer, one to four. |
| The red button (WIPE SONG) | `wipe` | 0 | Twice: a new, empty song (`songs/empty.json`: no notes, one bar of chord 1, C major, 100 BPM, the empty song's sounds). Anything else in between stands it down; the screen asks START AGAIN, EMPTY? |
| The seven chords | `chord:0` to `chord:6` | 1 to 7 | Blocks of the same kind as the part's, each in its chord's colour with its number and its name (in the keys' colour, below), the one heard framed in white. A press puts that chord into the chosen bar and moves the mark on. While stopped, it is heard. |
| Ten named progressions | `preset:0` to `preset:9` | Q to P | Five lo-fi (Q to T, warm keys) and five house (Y to P, cool keys); the one the song has now is lit, one waiting for the bar line blinks. |
| NOW / BAR (a rocker like the part's SONG / OWN, NAMED ONES LAND) | `land` | B | Whether a named progression chosen while the loop plays lands at once (NOW, as it starts) or on the next bar line (BAR). Flipped back to NOW, one that waits lands at once. |
| SLOWER, FASTER | `tempo:-1`, `tempo:1` | comma, full stop | A beat a minute; the keys repeat while held. |
| PLAY (the space bar) | `play` | Space | Starts and stops the studio's loop. |
| The trackpad, TEMPO | `pad` | | Drag it (right or up is faster, 0.2 BPM a pixel, a quarter with Shift), turn the wheel over it (a beat a minute a notch), or tap it in time: three taps or more set the tempo to theirs (the last four counted; two seconds apart starts again). |

Only Esc leaves (E is a named progression). The keys are held as long as they are down, each with a finger on its part (`Instrument.hold`); clicks are the pointer's, as on every instrument.

**Typing a progression.** The mark starts on bar 1. A chord key puts its chord there and the mark moves to the next bar; past the last bar it goes on to a new one (a block with a plus), and after bar 4 back to bar 1. So, from an empty song, typing 2 5 1 6 writes ii V I vi as four bars, and 6 4 writes two; to change bar 3, click it and type. Choosing a bar never changes it. Picking colours: one click on a bar, one on a colour.

**The length.** BARS - cuts the last bar; BARS + gives back what was cut, if the bars before it are unchanged (as a pattern's notes come back when it is made longer again), and otherwise carries on the progression's own repeat: two chords become ABAB, not ABAA; three become ABCA. A chord typed into a new bar past the end repeats from the top (`with_chord`), as B's part does.

**The song's loop follows the chords.** The progression and the song's loop are separate (B), and the song is as long as its longest track, so a four-bar progression in an empty song would never get past bar 1. So whenever the chords change, from the laptop or anywhere (`chords_changed`), the laptop gives the synth tracks that have nothing on them (no notes, no part) the progression's length. Tracks with notes, parts and the drums are left alone: a one-bar beat loops under four chords, as designed in iteration 5. If every synth track has notes of its own and is shorter, the screen says so in amber (`4 BARS  LOOP 1`).

**The named progressions** (`ChordBook`). Each is chords as degrees and the scale it is written for; choosing one gives the song both and leaves its root alone (a minor progression in the empty song is in C minor). Every chord is one of the key's seven.

| Key | Name | Style | Scale | Degrees | Numerals | In C (A for minor and dorian) |
|---|---|---|---|---|---|---|
| Q | Sunday morning | lo-fi | major | 1 4 0 5 | ii V I vi | Dm G C Am (the N5 Chord Bar phrase) |
| W | Two cups | lo-fi | major | 3 2 5 4 | IV iii vi V | F Em Am G |
| E | Late train | lo-fi | major | 3 4 2 5 | IV V iii vi | F G Em Am |
| R | Coffee rings | lo-fi | major | 0 5 1 4 | I vi ii V | C Am Dm G |
| T | Night bus | lo-fi | minor | 0 3 6 2 | i iv VII III | Am Dm G C |
| Y | Top four | house | minor | 0 5 3 6 | i VI iv VII | Am F Dm G (the N5 Crank phrase) |
| U | Up all night | house | minor | 0 6 5 6 | i VII VI VII | Am G F G |
| I | Deep end | house | minor | 0 3 | i iv | Am Dm (two bars) |
| O | Hands up | house | major | 0 4 5 3 | I V vi IV | C G Am F |
| P | Disco ball | house | dorian | 0 0 3 3 | i i IV IV | Am Am D D |

**"Two cups" as the N5 phrase had it cannot be written**: Fmaj9, E7#9b13, Am9, then Gm9 and C13 sharing bar 4. The E7 is chord 3 made major (the dominant of chord 6, a secondary dominant), Gm9 and C13 are a ii V into chord 4 (chord 5 made minor, chord 1 made dominant), and two chords in a bar do not fit a chord a bar. What the progression can hold is Fmaj7 Em7 Am7 G7, which is the W entry. To write the original it would need chords outside the key (a chord's quality changed, or a borrowed root) and a bar split in two; nothing else on the list needed either.

**Key, scale, tempo, play, a new song.** What the studio had before: PLAY on the keyboard and the drum machine, the tempo on the drum machine's knob, each instrument's red button for its own notes. Nothing set the key (only the booth's flat panel, in the party) or started a new song. The laptop has all of it, the tempo and PLAY again because they belong with the song, in reach of where its chords are made.

**Hearing a chord.** While the loop is stopped, a chord put in or a bar chosen is heard for six steps on the keys track: its root an octave under the keys' part's low note, and the chord voiced over it as the keys would play it (`Chord.voiced`, within the keys' part's voicing, or B's default). While the loop plays nothing extra is played: what follows the chords is heard changing (as B decided for the part).

### When a change is heard

- **A chord typed, a bar's chord stepped, the length, the key: at once**, as B's parts are written again at once. Typing is editing, like a hit on the drum machine; the bar playing changes for the rest of it.
- **A named progression: at once, or on the next bar line with the switch on BAR.** It started on the bar line only (a new set of changes at once is like launching a clip, and landing mid-bar an arpeggio moves under a held chord for the rest of the bar), but the user said of the Bop Pot's grooves, feel and style that they prefer pretty much everything to take effect immediately, "but i can see why people would prefer otherwise, maybe it's a switch in the instrument". So the laptop has the switch, NOW / BAR, starting on NOW, as the pot does. On BAR, while the loop plays, a named progression waits (`waiting`, its key blinking, the screen saying NEXT BAR: TOP FOUR) and is put in when the step two before a bar line (or the loop's end) is heard (`LAND_AHEAD`): the engine reads the pattern a step ahead of what is heard. Pressed again while it waits, it is called off; while stopped it is at once either way. Tested: it lands on step 14 or 15 of a bar. Chords typed, the length and the key are always at once.

### The screen and the back of the lid

**The screen** (1080 by 470, the lid opened a little past upright towards the player): along the top the key (C MAJOR), the tempo, how many bars (and the loop, in amber, if it is shorter), the named progression the song has (SUNDAY MORNING LO-FI) or the one waiting, and four beat lights. Under it the four bars as big blocks in the chords' colours, the number big and the name under it: the bar heard bright and framed in white, pulsing with the beat, the others a deeper shade, bars past the end an outline with a plus. Under the bar the next chord goes into, a white bar with NEXT CHORD (A NEW BAR past the end). Under each block a small keyboard, C3 to B5, with the chord's notes lit in its colour, and their names under it in the key's letters: voiced the way the keys play them (each chord led from the bar before, round the loop), so the notes shown are the notes heard: Dm7 as F A C D, G7 as F G B D. Along the bottom, what the pointer is on (TOP FOUR  i VI iv VII  MINOR; CHORD 3  Em7  INTO BAR 2), or the named progression's numerals and a line about it. The red button's question over it all when armed. It is drawn again only when something on it changes (the beat's pulse in quarter steps).

**Names in the keys' colour.** The blocks, the chord keys and the screen name the chords as the keys' part plays them: Dm, or Dm7 when the keys' part plays sevenths (the Chord Bar's COLOUR, `ChordPart.colour`), and the notes on the small keyboards are those.

**The back of the lid** shows the song's progression to the room: four lights in the chords' colours, the bar heard bright on the beat, read left to right from the sofa and the door (B left what reads from across the room to each instrument). A glow under the table and the strip along the front are in the colour of the chord heard.

### What it costs

Measured in the studio with `dev/chords.tscn` (hidden window, 1280 by 720, the studio's song playing three parts following ii V I vi and a beat), with and without the laptop (`chords-laptop=none`), alternating, on a machine with other agents' work going on (load 3.4 to 4.9), so whole frames vary by more than the laptop costs:

| | Frame (three rounds) | Draw calls | Nodes |
|---|---|---|---|
| `chords-view=row` (the front of the room, the laptop 4.4 m away, its screen drawn), no laptop | 7.0, 8.1, 8.4 ms | 129 to 134 | about 4000 |
| The same with the laptop | 7.5, 8.2, 8.5 ms | 314 to 346 | about 4180 |
| Focused on the laptop (four rounds) | 8.7, 8.9, 9.3, 9.7 ms | 660 to 710 | |
| Focused on B's bench at the same place, alternating with it | 8.3, 9.5 ms | 297 | |

- **About half a millisecond a frame** from the row (best round against best round; three rounds before the screen was made to draw again only on a change gave 7.7 against 6.3 ms), within the machine's noise either way. Its script does little a frame: it lights parts only when what they show changed (`GearButton.light` and B's blocks skip a repeat; the back of the lid and the screen keep what they showed last).
- **Draw calls**: about 200 more in the room, about 700 focused. Every key is a live part with a material of its own (it lights by itself), about 60 meshes and 70 pieces of lettering, each drawn alone in the depth pre-pass, the colour pass and the shadow maps of the lamps that reach it. The laptop's own lamp's shadow is 90 of the focused ones (34 from the row); the screen's picture none (the count is the same with it blank). Focused, the frames are those of B's bench, which has a fifth of the parts; if they matter later, the printed key letters and captions could become one mesh, as the party laptop's plain keys are.
- **The screen** (1080 by 470) is drawn again only when something it shows changes: the song, the bar heard, the beat's pulse in quarter steps, the pointer, the red button. Voicing the four chords for its small keyboards is worked out only when the chords, the key or the keys' part change.
- **Resting**: nothing of it is processed or drawn on its screen while nobody looks at the studio (`Studio._rest_unless_seen`, tested).

### Decisions the user might overturn

- **A click on a bar chooses it; the chords are put in from the seven keys.** On the instruments a tap on a block steps its chord (B); on the laptop that would change a bar while choosing it, so the laptop's blocks only choose, and the wheel steps them as everywhere. The laptop is where the progression is written; an instrument's part is where it is glanced at and nudged.
- **The mark moves on after a chord, into new bars**: typing makes the progression as long as what was typed.
- **Named progressions set the scale and keep the root**; they never set the tempo or anything else. They land at once unless the NOW / BAR switch says BAR; the switch is for them only (chords typed, the length and the key always land at once), and it is not saved with the song.
- **Ten named progressions, their names and choice**, among them a dorian one, Two cups cut down to the key, and Top four as the N5 Crank phrase had it (i VI iv VII; the N5 Chord Bar house phrase used i VI III VII and is not on the list).
- **The red button is a whole new song** (the empty song file), not only the chords.
- **SCALE steps through all nine scales**, not only major and minor; Shift goes back.
- **Tempo by keys, the wheel, dragging the trackpad and tapping it**: tap tempo is new in the game.
- **Empty synth tracks follow the progression's length**, whoever changed it; tracks with notes and the drums never.
- **The names follow the keys' part's colour**, not a colour of the laptop's own.
- **The back of the lid** shows the progression to the room.
- **The progression's part is B's, 1.3 times as big, leaning towards the player** so that its caption shows over its blocks.

### Edits outside package D's territory

- `src/studio/studio.gd`: `var laptop`, four lines in `_ready` that make it, the laptop in the list `_rest_unless_seen` rests (and an `is_instance_valid` there, so that a dev scene can take an instrument out).
- `src/main.gd`: `studio.laptop` in the list of gear.
- `dev/chords.gd`: `chords-laptop=FRAME|none`, the laptop taken out while the bench stands in its place, `chords-parts` with no bench. `dev/chord_bench.gd`: `write_parts` as a static `write_parts_on(music)` too.
- `tests/test_chord_progression.gd`: the walk to the back row goes through the gap beside each place (straight in, it walked into the laptop's table), and a place's floor is clear but for the gear standing there. Both are written for every place, so the instruments of C, E, F and G pass them as long as they keep to their places and leave the gaps between them open (0.6 m between places; the laptop's table takes 1.44 m of its 1.7).
- Nothing in `src/music/`, `Instrument` or `GearProgression` (but see the fix below).

**Fixed after the merge** (found by the song factory): the seven chord keys kept the names of the key they were built in (C Dm Em F G Am Bdim in F minor and G dorian), because they were renamed only when the keys' part changed; they are renamed now on every `chords_changed` (KEY, SCALE, a named progression's scale, a new song). And a key was called by its root's sharp name (A# major) while its chords were spelled with flats (Bb, Eb): `SongKey.label()` now names the root as the key spells it (`root_name()`: Bb major, Db major, F# major) everywhere the key is shown, the booth's root readout included, and `upper_label()` (Bb MAJOR) is what the laptop's and the Chord Bar's screens print, so that the flat is not shouted into a B. Tested through the game (KEY and SCALE by keys and clicks, a named progression, a new song: every chord key's name); `test_panel.gd` now expects "Db major" where it expected "C# major".

### What nobody has verified

Nobody has played or heard it. Whether typing chords into bars with the mark moving on feels like picking colours or like data entry; whether the keyboard is too full (seven chords, ten names, eight small keys, a pad); whether a named progression landing on the bar line feels right or slow; whether the ten progressions sound like lo-fi and house over the instruments to come (they are textbook changes, chosen by reasoning); whether the chord heard while stopped (six steps on the keys) is long enough; whether tap tempo on a trackpad is fun or fiddly. The lid's lights were seen from the sofa and the door in screenshots only.

## As built by package F

The Lug, at `Studio.LUG_AT` (the back row's left end, facing the glass), plays the studio's bass. Everything it writes is a `ChordPart` given through `set_part`, so it follows the chords: the song's (the laptop's) or its own, on its CHORD PROGRESSION part. It has no cartridge slot.

### In short

| Control | Part id | Key | What it does |
|---|---|---|---|
| THE KNOB | `knob` | drag, wheel, `[` `]` | From SUB through ROUND, PLUCK and RUBBER to GROWL: 56 of the engine's knobs set, 17 of them moving, along one path (`LugPath`, below). Dragged up or to the right is towards GROWL, 250 pixels the whole way (Shift fine); a notch of the wheel a fortieth, `[` `]` a twentieth. Heard at once. The track's sound is then called "Lug, pluck" (the nearest word). |
| GROOVE | `groove:0` to `groove:3` | `1` to `4` | HOLD, BOUNCE, WALK, OFFBEAT: a bar written over the chords, played on each chord of the loop (`LugGrooves`). Pressing one writes it at once, follows the chords from then on, and drops the pads' changes and any hand edits (the player's choice). A bass without a sound of the knob's gets the knob's. |
| Note pads | `pad:0` to `pad:7` | `A` `S` `D` `F` `G` `H` `J` `K` | The chord's notes, low to high: the root (HOME, brightest), third, fifth, seventh, the root an octave up (HOME), the third over it, and in amber two that lead into the next chord (a half step under its root, the key's note over it). Each says its note (D, F, F#...) for the chord heard now. A tap sounds the note over the chord of the step it falls on (`preview_note`: never recorded by the song player). |
| REC | `record` | `R` | The studio's record (`music.recording`, as on every instrument). With it on and the loop running, a tapped pad is written into the bass on the nearest step, in place of what was there (its length and weight kept; a tap of two steps on an empty step), in that bar only, once that step has been heard. The groove then shows YOUR OWN; it still follows the chords. Over notes written by hand the pads write nothing. |
| PUMP | `pump` | `P` | The bass ducks under the kick: the engine's `duck` at 0.6, or 0. The KICK light beside it shows the kick; with PUMP on the whole box dips and springs back on every kick. |
| OCTAVE | `octave:-1`, `octave:1` | `Z` `X` | The bass's register an octave down or up (-1 to 1), written again at once. |
| PLAY | `play` | `Space` | The studio's song. |
| The red button | `wipe` | `0`, twice | The bass goes, and its part with it. |
| CHORD PROGRESSION | `progression:0` to `progression:3`, `progression_source` | | B's part (blocks, SONG / OWN). |

Reaching it: in `res://dev/rave.tscn`, `--arg rave-place=-4.5,0,22.8,0 --input 20:interact` stands the player at it and focuses on it; then `tap=lug/groove:1`, `tap=lug/play`, `tap=lug/knob+` and `wheel=lug/knob*8` (a hand round the knob, the arm winding as it turns) and `tap=lug/knob-`, `key=J`, `key=BracketRight`. A drag of the knob needs a mouse movement with a distance, which `move=` does not send: in screenshot runs turn it with the wheel or `[` `]`. Walking: from behind the sofa, round the side of the Lug nearer the middle of the room (x about -3.3), to z 22.6, then left; `E` focuses. In `res://dev/chords.tscn`, `--arg chords-lug=play` has it playing BOUNCE with PUMP from the start, `--arg chords-view=lug` (beside its player) and `lug_back` (from the sofa's side) look at it, `--arg chords-lug=none` takes it out (for measuring).

Everything on the Lug is heard at once: a groove, the knob, the octave, PUMP and the chord blocks change what plays now, not on the next bar line (the user's leaning, after the Bop Pot). The one wait is a recorded pad, which is written once its own step has been heard, so that the pattern does not play it again on top of the hand.

### The grooves

- **HOLD**: the root, fifteen steps long.
- **BOUNCE**: the root, the octave on the "a" of one, the root, the fifth on three, the octave, the root, and a half step under the next chord's root on the last eighth (the line N5's render was heard with, and kept).
- **WALK**: quarter notes, root, octave, fifth, and a half step under the next root.
- **OFFBEAT**: the root on every "and", between the kicks.

Each is one bar (`ChordPart.bars` 1), so over four chords the track is four bars, a bar on each. A groove is recognised by its hits (`LugGrooves.which`): the screen says which, or YOUR OWN once a pad has changed it, or NO GROOVE.

### Where the bass sits

The key puts it: the roots go from the key's own note (its tonic) placed between G1 and F#2, up an octave (`LugGrooves.low_for`): C2 to B2 in C major, A1 to G#2 in A minor, G1 to F#2 in G major, so the home chord always has the lowest root, and the others climb from it. OCTAVE moves that by an octave. When the key changes the part's register moves with it (`chords_changed`). N5's phrases put their roots the same way.

### The knob's path

`LugPath`: the five sounds are anchors at 0, 0.25, 0.5, 0.75 and 1; between two, each moving knob goes straight, the exponential ones (cutoff, the envelope times) on their curve; the level is set per anchor in decibels, also straight between. The one choice that changes on the way (the second oscillator, a sine and then a saw) changes at RUBBER, where the second oscillator is silent and does nothing to the first (no FM there), so it is never heard. N5's path, as heard on the page, had three such changes in the middle of sounds (a sine becoming a saw at 0.125, the second oscillator dropping an octave at 0.375, a sine becoming a square at 0.625), each a jump in brightness or loudness between two neighbouring points, and its loudness drifted 5 dB (PLUCK -36.5, GROWL -31.3 dBA): this one keeps N5's five sounds as near as one smooth path allows.

| Knob | SUB | ROUND | PLUCK | RUBBER | GROWL |
|---|---|---|---|---|---|
| `osc1_level` (a saw throughout) | 0.25 | 0.8 | 1.0 | 1.0 | 0.62 |
| `osc2_level` (a sine to RUBBER, then a saw) | 1.0 | 0.55 | 0.6 | 0 | 0.62 |
| `osc2_detune` | 0 | 0 | 0 | 0 | 24 ct |
| `fm` | 0 | 0 | 0 | 0 | 0.7 |
| `cutoff` | 240 | 480 | 170 | 380 | 520 Hz |
| `resonance` | 0.05 | 0.08 | 0.25 | 0.6 | 0.4 |
| `filter_env` | 0.4 | 1.2 | 3.6 | 3.2 | 1.4 oct |
| `filter_decay` | 0.25 | 0.4 | 0.4 | 0.22 | 0.35 s |
| `filter_sustain` | 0 | 0 | 0 | 0 | 0.4 |
| `filter_release` | 0.1 | 0.2 | 0.3 | 0.15 | 0.2 s |
| `attack` | 0.004 | 0.005 | 0.002 | 0.003 | 0.005 s |
| `decay` | 0.4 | 0.8 | 0.55 | 0.35 | 0.5 s |
| `sustain` | 0.9 | 0.75 | 0.15 | 0.35 | 0.9 |
| `release` | 0.1 | 0.15 | 0.15 | 0.1 | 0.12 s |
| `vel_tone` | 0.2 | 0.3 | 0.5 | 0.5 | 0.3 |
| `lfo_filter` (sine, on the eighths) | 0 | 0 | 0 | 0 | 0.45 oct |
| `glide` | 0 | 0 | 0 | 0.05 | 0.03 s |
| level | -4.3 | -7.4 | -4.6 | -6.1 | -10.9 dB |

Every other synth knob is fixed (`LugPath.FIXED`: no wavetable, no noise or tine, no sends, the LFO on the eighths), so a sound chosen before on the keyboard does not linger. `pan`, `duck` (PUMP's), `mute`, `swing` and `offset` are left alone.

Checked by rendering (`tools/render.sh`) a bass line alone at 21 points along the path (BOUNCE over ii V I vi in C at 82, as the game writes it), each from a song file, and reading the numbers and spectrograms; in four rounds:

- **First draft**, N5's anchors on a path with no jumps: smooth, but from -38.8 dBA at SUB to -31.1 at GROWL to the ear. The game's own basses in the same phrase (Sub bass, Round bass, Pluck bass, Reese bass) all measure -34 dBA, so that is the level they are set to.
- **Levels per anchor**, and SUB a little brighter (more saw, cutoff 240) so that it needs less gain to be heard, PLUCK a little longer: every one of the 21 points within 1.7 dB to the ear (-32.5 to -34.2 dBA), the brightness (the spectrum's centre) rising from 95 Hz at SUB through 112 (ROUND) and 122 (PLUCK) to 181 at RUBBER and 186 at GROWL, sub energy (under 60 Hz) falling from 13 % to 8 %. No two neighbouring points more than 0.5 dB or 25 Hz of centre apart. PLUCK is the quietest by average (it dies away), with the highest peaks.
- **In the house phrase** (OFFBEAT in A minor at 122, roots from A1): -35.3 to -38.5 dBA along the path, lower because the roots are, smooth.
- **In context**: N5's two phrases with their beat and keys, the Lug's bass put in. Lo-fi (BOUNCE at the five points, two bars each, roots from C2 as the game puts them): the bass -33.0 dBA against -32.3 for N5's path, as much under 60 Hz (9 % against 8 %), a little less from 250 Hz up (3 % against 8 %: ROUND and PLUCK have the sine at the note itself, not an octave up). House (OFFBEAT at 0.3, WALK at 0.7, PUMP on, roots from A1): -38.2 against -36.4, with more sub (39 % against 12 %) ducking under the kick. Within two decibels of what the user heard and kept.

The path in the game was compared with the bench's: the song a test saved with the knob at 0.62 has all 56 knobs as the bench computes them.

The knob reads its place back from the track's sound when a song is loaded (`LugPath.nearest`, the nearest of a hundred points by the moving knobs), if the sound is called "Lug, ..." and is within 0.02 of the path; another sound (chosen on the keyboard) leaves the ring dim until the knob is turned.

### The hands, and the look

- **A hand round the knob** (`LugHands`, a `GearHands` that knows the knob): the knob is not poked by one finger. While it is held, or for 0.45 s after the wheel or a key turned it, the left hand (the right if the left is busy on pads) comes down over the dish, the palm on top, its five fingers on five points round the rim that turn with the knob, the thumb round the near side. Its noodle arm winds up as the knob turns since it took it: the arm's middle coils round where it would be, 4.5 coils a turn, standing out up to 3.4 cm and bunching thicker. Let go, the arm unwinds on a spring (past straight and back, damped 0.22) and the hand spins with it on its way home; the fingers let go and wobble as everywhere else. The other hand taps the pads.
- **The ring of light** round the knob (the game's knob ring, five times bigger) is lit from SUB to where the knob stands, in the bass's colour, and swells (7 %) and brightens with the bass.
- **The box**: a chunky slab 1.06 by 0.76 m, 0.34 thick, tilted 0.3 rad to the player, its faceplate's middle at 0.98 m, on a fat short post with a round foot; a fat blue rubber bumper round its middle and a thinner lip round the faceplate. The bumper glows in its own blue with every bass note, and LUG glows on the back of the box: from the sofa and the door the Lug pulses with the bass. With PUMP on the box dips 1.6 cm on each kick at its loudest and springs back (a little squash), past where it rests and back.
- **The strip screen** (440 by 110 pixels): the chord heard, big, in its colour, the groove and the octave; the bar of the bass being heard as dashes of light, as high as the notes and as long, joined by a thin line, the one sounding lit, the playhead running; the knob's word big for a moment while it is turned; NOTES BY HAND, or PRESS A GROOVE; the red button's question.
- **The lamp** over it casts shadows (of the hands, the knob, the box); nothing lying flat on the faceplate does (`LugBody.flat_shadows`).

## As built by package E

The Chord Bar, in the studio's back row at `Studio.CHORD_BAR_AT`, playing the studio's keys (`Studio.chord_bar`, `src/gear/chord_bar/`, called `chord_bar` by the tools). Everything goes through the studio's song player.

### How it works

A long low bar on two legs at hip height. On it, from the far edge: B's CHORD PROGRESSION part (at the left), the screen standing up, the SOUND buttons; the COLOUR lever, the seven chord buttons and the HIGH / LOW knob; the STRUM strip under the buttons; the red button, the five RHYTHM buttons, PLAY and REC. On its back, facing the room, the name in the keys' colour and seven lights in the chords' colours: the chords of the progression lit, the one heard bright, the others dark.

- **A chord button** is a fat soft cap the size of a palm in its chord's colour (`Chord.COLORS`), its number big on it, its word under the number (HOME, SOFT, DREAMY, HOPEFUL, TENSE, SAD, STRANGE in a major key; in a minor key HOME, STRANGE, BRIGHT, SAD, DREAMY, HOPEFUL, RISING; another mode takes the word of whichever of the two has the same kind of chord on that degree, `ChordBarStyle.moods`), and the chord's name small on the bar beyond it, in the colour chosen (Dm7, Bbmaj9). Struck, it plays its chord at once: the root low under the hands (in the octave under them) and over it the chord voiced by B's voice leading (`Chord.voiced`) from the chord in the hands before, or from what the loop plays if nothing was struck lately. It sounds while held and at least 0.35 s, rolled as the strum says. The button of the chord the loop is playing has a white rim pulsing with the beat; while stopped, the last one struck has.
- **REC** (`recording`, the Chord Bar's own, not the studio keyboard's): while the loop plays, a chord struck in a bar becomes that bar's chord (struck in the last eighth of a bar, the next bar's: a press a little early still lands on the one), the chords first made as long as the loop if they are shorter; while stopped, the chords struck are bars 1, 2, 3, 4 in order (making the progression longer as they go, never shorter), and round again after four. On SONG that is `set_progression` (the laptop and every instrument following the song see it); on OWN, the part's own chords. The screen says what REC will do and which bar is next.
- **The part.** What the loop plays on the keys is a `ChordPart`, written only through `set_part`, made from the Chord Bar's style (`ChordBarStyle`: rhythm, colour, height, strum) and keeping what the part there followed (SONG or OWN, and its own chords). It is written the first time anything but a chord button is worked (a rhythm, the colour, the height, the strum, PLAY, REC), so that chords struck alone over a loop are only heard. Every change is heard at once (B's rewrite); nothing waits for the bar line. If the keys hold notes by hand (from the studio keyboard), a change of style keeps the hand's notes and only keeps the part, the screen says NOTES BY HAND, and the CHORD PROGRESSION part's FOLLOW writes the Chord Bar's part over them.
- **The rhythms**, a bar over each chord:

| RHYTHM | Key | Hits | Root |
|---|---|---|---|
| HOLD | Z | on the one, the whole bar | yes |
| PULSE | X | every beat, 3 steps long, the one and the three leaning | yes |
| STABS | C | the four ands, a step long | no: house stabs leave the root to the bass |
| LAZY TWO | V | the one (4 steps) and the and of two (6 steps) | yes |
| ROLL | B | rolled a sixteenth a note from the root up (or down), all held to the bar's end | yes |

  The top voice is played out: 2 under the hit's velocity, the inner voices 10 under, the root 8 under.
- **COLOUR**: B's PLAIN, WARM (where it starts), LUSH, FLOATY. Pulled while a chord is held down (on a number key), the chord changes under the hand.
- **HIGH / LOW**: five heights for the voices, LOW 45 to 67, LOWER 50 to 71, MIDDLE 55 to 76 (where it starts), HIGHER 60 to 81, HIGH 65 to 86 (MIDI pitches), the root in the octave under the lowest.
- **The STRUM strip**: the chord in the hands sits on it as points of light where its notes' pitches are (low at the left), each flashing as it sounds, so a struck chord runs along it. Swiped (pressed and dragged along), every note passed sounds; the swipe's speed sets the part's strum: the time it would take to cross the chord's notes, 0.06 s or less no strum, 0.6 s or more the widest (half a step from the first note to the last), the way it went up or down. A tap plucks the notes under it and changes nothing. The strum is written as nudges (0 to 50 hundredths of a step across a hit's notes); a struck chord is rolled the same way live.
- **SOUND**: FELT, DUSTY, VELVET, PAD, STAB, ORGAN: Felt keys, Dusty keys, Velvet keys, Warm pad, Deep stab, House organ (`ChordBar.SOUNDS`). While stopped the new sound is heard on the chord in the hands.
- **The screen** (the user's note): the chord sounding, its name big in its colour, its number and word, its notes by name root first, the key, the rhythm and the strum; across it a keyboard of four octaves from the C under the lowest root, with the very notes sounding lit in the chord's colour, the root marked with a dot, each lit key's name under it and every C's octave on its key, so that the voicing reads at a glance (D3 under A3 C4 D4 F4). The chord sounding is the one struck by hand, for 0.9 s after it is struck and while stopped, otherwise the notes the keys play in the bar heard. A line under it says what REC does, NOTES BY HAND, or whose chords are playing; the red button's question shows when it is armed. It is drawn again only when what it shows changes.
- **The hands**: a chord button is slapped with the whole hand. The instrument holds its middle and four more places on the cap down (`ChordBarPad.spots`), so five fingers fan out over it, and the hand comes down flat on it (`GearPart.palm`, below) and squashes as it lands. The button squashes and bulges under the slap, springs back past where it rests and wobbles, and the whole top gives a few millimetres and wobbles back. A finger rides the COLOUR lever's handle as it springs to its place, and slides along the strip. Two chords held on keys take two hands; three bring a foot up.
- The red button (`0`, twice) takes the keys away, notes and part.

### Ids and keys

| Part | Id | Key |
|---|---|---|
| Chord buttons 1 to 7 | `chord:0` to `chord:6` | `1` to `7`, held while the key is |
| COLOUR's places, PLAIN to FLOATY | `colour:0` to `colour:3` (drag along them) | `Q` `W` |
| RHYTHM | `rhythm:0` to `rhythm:4` | `Z X C V B` |
| HIGH / LOW | `height` (a knob) | `A` `S` |
| STRUM strip, left to right | `strum:0` to `strum:15`: a swipe is `tap=chord_bar/strum:2+`, `move=chord_bar/strum:13`, `tap=chord_bar/strum:13-` | |
| SOUND | `sound:0` to `sound:5` | `[` `]` |
| PLAY, REC | `play`, `record` | `Space`, `R` |
| The red button | `wipe` | `0`, twice |
| CHORD PROGRESSION (B's) | `progression:0` to `progression:3`, `progression_source` | |

`Tab` looks up over it at the room; `E` or `Esc` leaves. The player is put down on the room's side of it: behind the back row they would be shut in between the instruments and the wall (the player is 0.64 m across, the gaps between places 0.5 m).

**Reaching it.** It is played from the walkway behind the sofa: `E` in front of it puts the player at it. In `res://dev/rave.tscn`, `--arg rave-place=-2.3,0,22.9,0 --input 20:interact` stands the player at it and focuses. From the door: `5:look=1122x0,10:move_forward+,95:move_forward-,97:move_right+,134:move_right-,136:move_forward+,196:move_forward-,215:interact` (in past the front row, round the sofa on the left, up to it). With `--realtime`, `--input 20:interact,40:tap=chord_bar/record,50:tap=chord_bar/chord:1,62:tap=chord_bar/chord:4,74:tap=chord_bar/chord:0,86:tap=chord_bar/chord:5,100:tap=chord_bar/record,104:tap=chord_bar/play` records ii V I vi and plays it. For tests: `strike(degree)`, `lift()`, `set_colour`, `set_rhythm`, `set_height`, `set_strum`, `choose_sound`, `shown_chord()`, `shown_pitches()`, `heard_degree()`, `style`, `recording`, `recorded_bar`; `screen.title()`, `notes()`, `status()`; `body.pads[i].depth()`, `glow()`, `rim()`.

## As built by package G

The Crank: a music box with a crank, at `Studio.CRANK_AT`, playing the studio's lead. Turn the crank and the chord of the moment comes out as an arpeggio, on the song's grid; stop and it stops on the next step. How fast it is turned does not change the time.

### How the arpeggio is played: the lead's lane, in the engine

The arpeggio is written by the game, against the chords, as B's parts are: `CrankArp` (SHAPE, RATE, RANGE, GATE, the pins) makes a `ChordPart` of roles (the root, third, fifth and seventh of each octave from the root up), rendered for the chords the Crank's CHORD PROGRESSION part shows (the song's, or the lead's own on OWN). Those notes are played by the engine as **the lead's lane**: a second pattern of the track's own that the engine reads instead of the track's pattern while the lane is held, from the same reading a step ahead, through the same path (swing, the track's offset, nudge, repeats, length). Turning the crank holds the lane; stopping lets go of it.

- **Exact to the sample.** A lane's note lands where the same note in the pattern would: the Rust tests find its onsets on the exact sample, a note nudged 33 hundredths included (`audio/core/tests/lanes.rs`), and the output does not depend on block size (the lane is read where the pattern is). The game only decides, once a frame, whether the lane is held; the engine decides when each note sounds.
- **When it comes in and stops.** The hold is read when the engine reads a step, a step ahead of the music: the arpeggio comes in from the step after the one already read (between one and two steps after the crank gets going; at 100 BPM 150 to 300 ms) and stops on the next step after it slows down (that step was read with the lane, so it plays: "stops on the next step").
- **It plays instead of the lead, not over it.** While the crank turns the lead plays the crank's notes and not its own pattern (a melody written on the keyboard is silent meanwhile, and back when it stops). Nothing is written while it only turns: the lead's notes are never touched.
- **Changes are heard at once**: SHAPE, RATE, RANGE, GATE, pins, a chord changed on the part or the laptop: the lane is rewritten step by step (never empty meanwhile) and heard from the next step the engine reads. Nothing waits for the bar line (which is what the user leans to; see the Bop Pot).
- **Why not notes in the pattern only, or game-timed notes.** Writing the arpeggio into the lead as it turns would replace whatever the lead had, every time anybody turned it; notes played by the game would land within a mix block (about 10 ms) and a frame of the game, unevenly. The lane is exact and leaves the song alone; REC (below) is what writes.
- **What the engine gained**: per track, the lane's notes (64 steps of 6 notes, like the pattern, kept once: not part of a handover), its length (0: the track's own) and a held bit; `Controls::set_lane_notes`, `lane_notes`, `clear_lane`, `set_lane_length`, `lane_length`, `hold_lane`, `is_lane_held`; the binding's `set_lane_notes`, `clear_lane`, `set_lane_length`, `hold_lane`, `is_lane_held`; and `SongPlayer.set_lane(track, notes, steps)`, `hold_lane(track, on)`, `lane_held(track)`. `reset` (loading a song) leaves lanes alone. Seven Rust tests and the allocation test cover it. Nothing about it is the Crank's: any instrument can play a lane.
- **Triplets on a grid of sixteenths.** 1/8T and 1/16T notes are written on the nearest step and nudged off it by the third of a step they are out (+33 or -33 hundredths): 1/8T at steps 0, 1+33, 3-33, 4...; 1/16T two notes on steps 1 and 3 of every beat, one early and one late. A note lands within a hundredth of a step of its triplet place (0.6 ms at 100 BPM). Lengths are whole steps, from the note's own step. The song's swing (and the lead's) moves the odd steps late, triplets on them too, so a triplet rate in a swung song lilts unevenly: left so.
- **A lane is as long as the arpeggio over the chords**, but the engine plays it only as far as the song goes: in a song one bar long (nothing yet follows a four-bar progression) the crank plays the first bar's chord only, as every part's lit block shows. Recording makes the lead as long as the chords, and the song with it.

### REC: keeping what is turned

REC is the studio's song player's record switch (`music.recording`), the same as the keyboard's and the drum machine's. While it is on and the crank turns, every step the crank plays is written into the lead's chord part: what the crank played on that step replaces whatever the part had there, as a tape takes what is played over it (so a bar turned at 1/4 over a bar of 1/16 empties the steps in between). The steps are written a beat at a time (`set_part`, at most every four steps, and when the crank stops or REC goes off), and the step heard first after the crank starts is not written (it was read from the lead's own before the crank came in). The part keeps what it followed (SONG, or OWN and its chords) and takes the crank's register; a lead with notes by hand or none starts a fresh part. After it the lead plays the take by itself, following the chords, crank or not, and the recording can mix shapes bar by bar (turn UP for two bars, BOUNCE for two). The red button (`WIPE LEAD`, twice) takes it away.

### The object

A wooden box with brass corners on four turned legs, a brass nameplate (CRANK, ARP MILL), and on its far half a glass case over the pin drum. On its right, out on a round brass table, the crank: a post with an arm that turns round it and a wooden handle standing up at its end, like a coffee mill's (the design drew a crank on the box's side; one turning flat is round on the screen, so dragging round it is natural, and its sweep is seen from everywhere). A groove in the table shows where the handle goes round.

The drum (`PinDrum`) lies across the box, the lowest note's row at the left: twelve rows (R 3 5 7 in each of three octaves, printed in front of the case, the rows in RANGE polished, the others dull), steps going round it, 48 to a turn. Its top turns away from the player; the pins come over it and pluck a steel comb on the far side, and as each passes the comb it lights in its chord's colour, its tooth flicks and rings, and a star of light flares there. A pin stands for each note, tinted by its bar's chord (`Chord.COLORS`), placed by how far its note is ahead of the comb (the drum is drawn as if the arpeggio went round it again and again, so it never needs rebuilding); pins and teeth are two MultiMeshes. The drum turns with the song while the crank turns (catching up first, as fast as it can, if it stood a while), and settles on a step when it stops. While nobody is at the crank and the lead plays a recording by itself, the drum turns with that and shows its notes; at the crank it shows what turning plays.

On the near half: SHAPE (a brass lever in a slot down the left, a notch a shape), RATE (a lever across the middle), RANGE 1 2 3 and SOUND on the right, the CHORD PROGRESSION part under RATE (in place of the design's FOLLOW and CHORD pads), and along the near edge GATE and SWING (knobs), PLAY and REC, and a cream card in a brass frame that says the sound, the shape, rate and range, a knob's value for a moment, RECORDING or REC: TURN TO RECORD, and the red button's question. The red button is at the far left under the nameplate. No cartridge slot, no LENGTH or BAR (the arpeggio is as long as the chords). The box, its brass and its glass are drawn as one mesh a material.

**The hands.** The right hand takes the handle and goes round with it, the noodle arm stretching out to the table and round (`GearHands` keeps a finger on a held part that moves); let go, the crank runs on a moment and the hand springs home. The left hand flicks the levers, as any finger goes to what is pressed.

### Controls

| Part | Id (`crank/...`) | Key | What it does |
|---|---|---|---|
| Crank | `crank` | hold C | Drag the handle round (the angle follows the pointer round the post, either way), or hold C (about a turn a second), or the wheel over it (each click a push; it runs down by itself). Turned faster than about a quarter turn a second it plays. Turning while the song is stopped starts it. The first turn after a song comes in, on an empty lead with the sound the song came with, puts on the music box. |
| SHAPE | `shape:0` to `shape:5` | Q W | UP, DOWN, UP-DOWN (no note twice at the turns), BOUNCE (the lowest note between every note of the climb: low, high, low, higher), DICE (every note of the range in an order of its own, a new order for every bar of the chords, never the same note twice running; DICE again throws again), PINS. Each bar starts its shape from the beginning, so every chord begins on its root (UP) or its top (DOWN). The wheel over the slot steps it. |
| RATE | `rate:0` to `rate:4` | Z X | 1/4, 1/8, 1/8T, 1/16, 1/16T: 4, 8, 12, 16 or 24 notes a bar. |
| RANGE | `range:1` to `range:3` | 1 2 3 | One, two or three octaves of the chord's root, third, fifth and seventh, from its root (placed from C4 to B4) up. |
| GATE | `gate` | | How long each note is held: from a quarter to twice the time to the next note, in whole steps (at 1/16 one step, or two with GATE high). |
| SWING | `swing` | | The lead's own swing, 0 to 100 % (the engine's 0 to 1, on top of the song's). |
| SOUND | `sound:0` to `sound:3` | [ ] | MUSIC BOX (Music box, Kalimba, ..., the mallets and bells), PLUCK (the plucks), GLASS (Glass bell, Glass pluck, Glass keys, the vibes), SYNTH (the leads). A button gives its first sound, then the next of its own each press (Shift: back); [ ] go through all of them. The button of the family the lead's sound is in is lit. |
| Pins | `drum`, and `pin:ROW:STEP` for the tools | | On PINS (or any shape: a click turns it to PINS), a click on the drum puts a pin in or takes it out: row 0 to the range's last, step 0 to 15 of the bar, played over every chord. PINS starts from the pins of the shape that was playing. The drum shows holes where pins go; it rests on a step so that they line up. |
| PLAY, REC | `play`, `record` | Space, R | The studio's song, and its record switch. |
| WIPE LEAD | `wipe` | 0, twice | Empties the lead, part and notes. |
| CHORD PROGRESSION | `progression:0` to `3`, `progression_source` | | B's part, on the lead: what the crank follows. |
| | | Tab, E or Esc | Look up at the room; leave. |

**To reach it**: `tools/shot.sh --realtime --arg rave-place=2.3,0,22.9,0 --input 20:interact,25:key=C+ res://dev/rave.tscn` stands the player at it, focuses and turns it (`key=C-` lets go); `--arg rave-studio-song=res://.shots/crank/lofi-up-8.json` gives the studio a four-chord song with a recording on the lead (after `res://dev/crank_songs.tscn` has written it). On foot from the door it is round the right of the sofa (x 4), along behind it (z 20.8) and to x 2.3 (`test_the_way_to_the_back_row_on_the_right` in `tests/test_chord_progression.gd` walks it). `res://dev/crank_songs.tscn` writes songs of the Crank's arpeggios (eight takes over lo-fi and house: a bass and held chords following the progression, the shipped songs' drums) to `.shots/crank/` for `tools/render.sh`; `res://dev/chords.tscn` takes `chords-crank=none|turn` for measuring.

### Where it is

| | |
|---|---|
| `src/gear/lug/lug.gd` | `Lug`: what every part does, the keys, recording pads, the knob's sound, reading a song back |
| `src/gear/lug/lug_body.gd` | `LugBody`: the object, where each part is, its lights, the bounce |
| `src/gear/lug/lug_knob.gd` | `LugKnob`: the knob as a part, its ring, its grip points |
| `src/gear/lug/lug_path.gd` | `LugPath`: the knob's path through the engine's knobs |
| `src/gear/lug/lug_grooves.gd` | `LugGrooves`: the four grooves, the pads' roles, the register, recording into a part |
| `src/gear/lug/lug_hands.gd` | `LugHands`: the grip and the arm winding up |
| `src/gear/lug/lug_screen.gd` | `LugScreen`: the strip screen |
| `tests/test_lug.gd` | 14 tests through the real game |

### What it costs

Measured in the studio with `dev/chords.tscn` (hidden window, 1280 by 720, `chords-view=row`: the back row from the front of the room), the studio's song playing the Lug's BOUNCE in both (with `chords-lug=play`, and with the Lug taken out, `chords-lug=none`), three rounds alternating, the machine busy with other agents (load about 3.7):

| | Frame (mean of three, best) | Draw calls | Nodes |
|---|---|---|---|
| The studio without the Lug | 5.6 ms (5.0) | 125 | about 4000 |
| With the Lug | 5.9 ms (5.2) | 185 | about 4170 |

About 60 draw calls and 170 nodes, and about 0.3 ms a frame within the noise. Two rounds of trimming got there: its first build cost 125 draw calls (24 ridges on the knob each a mesh, now one multimesh; and everything on the faceplate drawn again for the lamp's shadow, now only the knob, the box, the bumper, the post and the hands are). What it does every frame is cheap: whether the sound is the knob's and which groove plays are worked out only when the song changes, the pads' names only when the bar, the chords, the key or the register do. Writing the part again (a groove, a pad recorded, a chord block) is B's `set_part` (B measured 1.7 ms for three parts), on a press, never every frame. It rests with the studio's other instruments while nobody looks at the studio.

### Decisions the user might overturn

- **The path** (the table above): its five sounds, the level of each by the A-weighted measure the game's basses use, the second oscillator a sine at the note (not an octave up as in N5's ROUND, so the Lug has more weight under 60 Hz), the reese and the wobble only in the last quarter, the LFO on the eighths. The knob also sets the track's level, so a level set on the keyboard is lost when it is turned.
- **The drag**: up or right towards GROWL, 250 pixels the whole way, not round and round the knob.
- **BOUNCE, WALK and OFFBEAT as N5 wrote them**; HOLD a root of fifteen steps. Grooves are one bar, played on each chord.
- **The pads**: root, third, fifth, seventh, octave, tenth, and the two into the next chord; a seventh on a pad even though the chords are triads; the third over the octave as the sixth pad.
- **Recording replaces** what is on the step and keeps its length and weight (the rhythm from the groove, the notes from the pads), in that bar only; on an empty step it writes a short tap. Pads do not record over notes written by hand. REC is the studio's own (shared with the keyboard and the drum machine).
- **A tap sounds two steps** (an eighth): pads are struck, not held, so a long press does not hold the note.
- **The register from the key** (the tonic between G1 and F#2), moving when the key changes; OCTAVE -1 to 1.
- **PUMP** is a duck of 0.6; the empty studio song starts with the bass ducked (0.4), so PUMP is lit from the start.
- **A groove press makes the bass follow again**, dropping hand edits and the pads' changes, at once.
- **The grip**: the left hand, palm on top; the arm coils rather than twisting (a twist on a plain tube cannot be seen).
- **The bumper glows with the bass** and LUG is on the back; the box is chunkier than the design's picture, on a short fat post.
- **No keys for the knob on the design**: `[` `]` added (the keyboard's SOUND keys).

### Edits outside package F's territory

- `src/studio/studio.gd`: `var lug`, five lines in `_ready` that make it at `LUG_AT`, and the Lug in `_rest_unless_seen`'s list.
- `src/main.gd`: `studio.lug` in the list of gear.
- `tests/test_chord_progression.gd` (B's): a place whose instrument has been built is not checked for an empty floor, and the walk to each player's place goes round the side of the place nearer the middle of the room and then along behind the row, instead of straight through the place. Every package that puts an instrument at its place needs this.
- `dev/chords.gd` (B's): `chords-lug=play|none|noshadow`, and the views `lug` and `lug_back`.
- Nothing in `Instrument`, `GearHands`, `GearProgression` or `src/music/`: B's interface had everything the Lug needed.

### What nobody has verified

Nobody has heard it: the path was checked by numbers and spectrograms only, so whether every point of it sounds good, whether RUBBER squelches and GROWL growls, and whether the Lug sits right under the user's own drums and chords are theirs to say. Nobody has turned the knob with a real mouse: whether 250 pixels is the right travel, whether up-and-right reads as clockwise, and whether a hand that closes round the knob and an arm that winds up are funny or in the way. Whether recording pads over a groove feels like playing, and whether replacing a note in one bar only is what a player expects, are untested by hand.

| `src/gear/chord_bar/chord_bar.gd` | `ChordBar`: what the parts do, chords played by hand, REC, writing the part, the swipe |
| `chord_bar_style.gd` | `ChordBarStyle`: rhythm, colour, height and strum, the `ChordPart` they make (`to_part`) and read back from a part (`read`); the words on the buttons (`moods`) |
| `chord_bar_body.gd` | `ChordBarBody`: the object, its lights, the slap's thump |
| `chord_bar_pad.gd`, `chord_bar_lever.gd`, `chord_bar_strip.gd` | the chord button, the COLOUR lever, the STRUM strip |
| `chord_bar_screen.gd` | `ChordBarScreen`: the chord sounding, on a keyboard |
| `tests/test_the_chord_bar.gd` | 14 tests through the real game, with real mouse and key events on parts found by id |

### What it makes

Rendered from songs it wrote with its own controls (REC and chords 2 5 1 6 in C at 78 on Felt keys, WARM, HOLD, strum 16, then LUSH on LAZY TWO and on ROLL; and 1 6 3 7 in A minor at 122 on Deep stab, WARM STABS, over four on the floor), read as notes and as spectrograms:

- ii V I vi in C, WARM: D3 under A3 C4 D4 F4, G2 under G3 B3 D4 F4, C3 under G3 B3 C4 E4, A2 under G3 A3 C4 E4: two or three semitones of movement a change, the top voice F F E E.
- LUSH, rootless ninths: A3 C4 E4 F4 (Dm9), A3 B3 D4 F4 (G9), G3 B3 D4 E4 (Cmaj9), G3 B3 C4 E4 (Am9), each over its root.
- i VI III VII in A minor as STABS: C4 E4 G4 A4, C4 E4 F4 A4, C4 E4 G4 B4, D4 F4 G4 B4, on the four ands of each bar.
- In the renders the held chords sustain the bar and change on every bar line, and the stabs sit between the kicks; the keys are -32 to -33 dBA to the ear beside a kick at -34 (each sound's own level).

### What it costs

Measured in the studio with `res://dev/chords.tscn` (`chords-view=row`, the back row from in front of the sofa, the studio's song playing, no bench, 600 frames, not in real time), with the Chord Bar and with it hidden (`--arg chords-without=chord_bar`, added for this), alternating:

| | Draw calls | Frame |
|---|---|---|
| The studio, the Chord Bar hidden | 125 to 127 | 6.9 to 7.0 ms |
| With it | 309 to 314 | 6.6 to 7.6 ms |

The machine was busy with other agents (load 3 to 4; later rounds at load 23 gave 11 to 13 ms both ways), so the frame time is within the noise. The Chord Bar is 257 nodes: 83 meshes and 74 pieces of lettering, about 185 draw calls with B's part (16 of them). Its scripts, timed alone: about 0.03 ms a frame for its lights, 0.007 ms for B's part, a few microseconds for the buttons and the lever; the screen's 480 by 180 picture is drawn again only when it changes. It rests with the studio's other instruments while nobody looks (`Studio._rest_unless_seen`), its screen and part with it. If the back row comes to cost too much, the lettering that never changes could be printed into one sheet, which would take most of its draw calls away.

### Decisions the user might overturn

- **SOUND has six buttons**: the design's four (FELT, DUSTY, VELVET, PAD) and two for house (STAB, ORGAN).
- **No LANDS ON, BAR or LENGTH.** A press lands on the bar it is in (or the next, struck in the last eighth); the progression gets longer by REC while stopped and by B's plus blocks; nothing on the Chord Bar shortens it (the laptop's job).
- **REC while stopped writes bars 1, 2, 3, 4 in order** and keeps the bars after the last struck; REC while playing writes the bar heard, the chords made as long as the loop first.
- **The part is written the first time anything but a chord button is worked** (or REC writes), not on focus, so that striking chords over a loop does not change the loop.
- **The words**: the design's for a major key; for a minor key HOME, STRANGE, BRIGHT, SAD, DREAMY, HOPEFUL, RISING.
- **The rhythms' steps and velocities**, ROLL as a sixteenth a note, STABS without the root, the root in the octave under the voices, the top voice played out, WARM and MIDDLE to start with.
- **The strum's mapping**: 0.06 s to 0.6 s to cross the chord's notes is none to the widest; a flick turns it off.
- **The player is put down on the room's side** and reaches it from there.
- **The screen** is drawn at about the size it covers in the view (480 by 180 for 0.72 by 0.27 m), not sharper.
- **The back's lights are mirrored** as seen from behind: chord 1's light is behind chord 1's button.
- **Everything is heard at once**: no NOW / BAR switch (the user's lean, from the Bop Pot's report).

### Edits outside package E's territory

- `src/gear/gear_part.gd`: a variable `palm` (a hand comes down flat on the part).
- `src/gear/gear_hands.gd`: two constants (`PALM_STANDOFF`, `PALM_HOVER`), a function `_flat` and a few lines in `_move` and `_put`: a hand whose fingers are all on such parts comes down flat on them and squashes as it lands. Nothing changes for parts without it.
- `src/studio/studio.gd`: `chord_bar`, made in `_ready`, and in the resting list. `src/main.gd`: `studio.chord_bar` in `gear`.
- `tests/test_chord_progression.gd` (B's): the places' test ignores the gear standing at a place, and the walk to the back row stops in front of an instrument standing at a place and checks it is in reach (it used to walk through the place to where its player stands). Every package that puts an instrument at a place needs this.
- `dev/chords.gd`: `chords-without=NAME`, to measure a piece of the studio's gear.

### What nobody has verified

Nobody has heard it or played it by hand. The voicings were checked as notes and the loops as numbers and spectrograms. Whether the slap feels like one under a real mouse, whether the swipe's speed is a good way to set the strum (a mouse swipe is quick: most will give a narrow strum), whether the words fit the chords, whether 0.35 s is long enough for a clicked chord, and how a chord struck mid-bar with REC on sounds over the old one ringing on (B's rewrite) are the user's to say. The draw calls were measured on a busy machine only.

| `src/gear/crank/crank.gd` | `Crank`: the instrument: the crank's turning, the lane, recording, sounds, keys, the card |
| `src/gear/crank/crank_arp.gd` | `CrankArp`: the arpeggio as data, and its `ChordPart` |
| `src/gear/crank/crank_body.gd` | `CrankBody`: the box, the case, the crank, levers, buttons, knobs, the card, the lamp |
| `src/gear/crank/pin_drum.gd` | `PinDrum`: the drum, its pins, the comb's teeth and sparks |
| `src/gear/crank/crank_look.gd`, `shaders/` | wood, brass, steel, glass, card; the drum, pins, teeth and sparks |
| `audio/core/src/controls.rs`, `engine.rs`, `audio/godot/src/lib.rs` | the lane |
| `src/music/music.gd` | `set_lane`, `hold_lane`, `lane_held` |
| `tests/test_crank.gd`, `audio/core/tests/lanes.rs` | 12 tests through the real game, 7 of the engine |

### What it costs

The engine: a held lane is read instead of the pattern, a few atomic loads a step; nothing measurable. In the studio, measured with `dev/chords.tscn` (`chords-view=row`, the bench taken away, 300 frames, hidden window at 1280 by 720) on a machine busy with other agents (load 4 to 21, so whole frames vary by more than the Crank costs):

| | Frame | Draw calls | Nodes | The Crank's script | The drum's |
|---|---|---|---|---|---|
| The studio, the Crank hidden and resting | 5.9 to 13.0 ms | 125 to 128 | 4095 to 4235 | | |
| The Crank at rest | 5.2 to 12.4 ms | 253 | 4170 | 30 to 68 µs | 17 to 30 µs |
| The Crank turning, playing | 5.7 to 10.8 ms | 271 to 287 | 4128 to 4167 | 31 to 64 µs | 22 to 41 µs |

- **About 128 draw calls**, of which about 47 are lettering (a `Label3D` each), 20 the buttons, 16 the CHORD PROGRESSION part; the box, brass and glass are one mesh a material (merged from about 60), pins and teeth one MultiMesh each. Turning adds the pins in sight and the sparks (15 to 35). The frame times are within the noise of the machine. If the back row's five instruments together make the studio slow, the lettering is where to start: printed into one texture instead of a label each.
- Its script: the crank, the drum's place, laying up to a few dozen pins and ringing the teeth, the lights: tens of microseconds a frame. It rests with the studio's other instruments (`Studio._rest_unless_seen`).

### Decisions the user might overturn

- **The lane**: the crank plays instead of the lead's own notes, not over them, and comes in one to two steps after it starts turning (the engine's reading a step ahead). Turning while stopped starts the song.
- **REC as a tape** that writes over the steps turned, with the song player's REC switch shared with the studio's keyboard and drum machine; a beat at a time.
- **The first turn dresses an empty lead in the music box's sound** (only if the lead still has the sound the song came with).
- **The crank turns flat round a post on a table at the right**, a coffee mill's (the nameplate says ARP MILL), not on the box's side as drawn; the drum lies across the box with the comb on the far side, so time goes away from the player; a glass case over it rather than a glass top.
- **Seventh chords**: four notes an octave (R 3 5 7), roots from C4; RANGE adds octaves upwards. No triads, no octave on top.
- **Each bar starts its shape again**, so every chord begins on its root; BOUNCE as a pedal on the lowest note; DICE an order per bar of the chords (with one chord the same order every bar, until thrown again); PINS one bar for every chord.
- **GATE in whole steps**; **SWING** the lead's own (0 to 100 %); triplets swung with the song.
- **The sounds in each SOUND family**, chosen from the game's library by hand (lists at the top of `crank.gd`).
- **No screen**: a card with two lines. WIPE kept (the design has it), out of the way at the far left. No LENGTH or BAR.
- **The drum at the crank shows what turning plays** (and stands still when not turning, even while a recording plays); away from it, what the lead plays.
- **One finger on the handle**, the palm going round with it, rather than a hand gripping it.

### Edits outside the package's territory

- `src/music/music.gd`: `set_lane`, `hold_lane`, `lane_held` (three functions, about forty lines with their comments).
- `src/gear/gear_hands.gd`: a held part that moves keeps its finger and the hand on it (four lines in `_follow`).
- `src/studio/studio.gd`: `crank`, made in `_ready` at `CRANK_AT`, and in the resting list. `src/main.gd`: `studio.crank` in `gear`.
- `dev/chords.gd`: `chords-crank=none|turn`, and the Crank's own costs in its measure. New: `dev/crank_songs.gd` and `.tscn`.
- Docs: this section, a line in the iteration 2 spec's "Binding API", `CLAUDE.md`, `docs/roadmap.md`.

### What nobody has verified

Nobody has heard it: the arpeggios were checked as notes in tests and by spectrograms of the eight takes (each bar climbing from its chord's root, BOUNCE's pedal, the 1/16T's six notes a beat evenly spaced, the lead sitting at about the mix's loudness to the ear). Nobody has turned it with a real mouse: whether dragging round the post feels like cranking, whether a quarter turn a second is the right threshold, whether the arpeggio coming in a step or two late feels like the mechanism engaging or like lag, and whether the hand on the handle is funny or in the way are the user's to say.
