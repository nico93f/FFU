# Iteration 14: from a loop to a song

Started 2026-11-29, the first iteration of the music focus (`docs/vision.md`, "Making music is the one focus"). Run unattended: the user is away from the desk and follows on their phone (clips, audio files).

## The goal

Make a loop in the studio and turn it, on the studio's laptop, into a song of about three minutes that builds, breaks and drops, and sounds finished. The tools for songs mostly exist (songs of sections, the ARRANGE page, FROM A LOOP: `docs/specs/11-song-structure.md`), and what the factory met pressing whole songs is written down genre by genre (`factory/categories/*/walls.md`, the "Iteration 7, package F" part of each). This iteration takes the walls that every genre hit and that do not touch how the instruments write notes: the studio has no master, nothing but five effects on the whole mix can move over a section, and arranging costs dozens of taps for things a producer says once.

## What the user said

The focus (2026-11-29): "I want to make better sounds, better instruments, and while doing that, we can make better tutorials ... so I can listen to the better songs, but also I can create them, not like now that it's just loops, but also like full songs with arrangements and all."

On the effects, the same day: "I'm not really sure if I like how the sound effects in the song, the automated ones, also make visual effects in the room. I'm thinking on completely splitting that, so if you have automation or effects or anything in the song and it's just playing, nothing in the world should really change. But if you go to the laptop and press a button and run any of the effects, then the world changes. You know what I mean? So we should take that into account."

On the instruments, the same day (being talked through, iteration 15): "the instruments as they are pretty much a shit show. The kind of real instrument like the drum machine and the keyboards are great because you can do anything like a real musician. And I still like the idea of having easy instruments, but ... We have the conflict between handmade chords and leads and the ones that follow the progression." And: "Some of the songs in the current list are awesome ... making music with cartridge, it's also fun. And I haven't really tested much of the making music with real instruments besides the drum machine. So that loop's still open to really important changes."

## Rules

- **Nothing here changes how an instrument writes notes, which track it writes, or how parts follow chords.** That is iteration 15, being talked through with the user. Package D waits for it.
- **A song's automation is sound only.** What a section's changes do (sweeps, sets, lanes) is heard and never seen; the world reacts to an effect a hand presses live on the laptop (or on foot). New lanes follow this from the start; package B cuts the five existing ones off from the picture.
- Physical first: a control is a real part of an instrument, pressed or turned with the pointer and the fingers, like every other part.
- Helping wheels belong to the game, never the engine (the root `CLAUDE.md`).
- Every package ends with something the user can hear on their phone: a clip (`tools/clip.sh`) and MP3s of renders (`tools/render.sh`) of before and after, named plainly, with the paths in the report.

## Packages

In this order, one at a time. D waits for iteration 15's talk; E for D and for the instruments' answer.

### A. A master for the studio, and its levels

- [ ] The studio's song gets a master the player reaches in the studio: at least the filter, the echo (time, repeats, level), the reverb (size, darkness, level), tape or character where the engine has it, and the volume. Where it lives (a page of the studio's laptop beside CHORDS and ARRANGE, or real knobs on the laptop's body, or a small box of its own) is the agent's call, physical first; report it.
- [ ] A starting point per genre in one press (the masters the factory used for its labelled takes: lo-fi, house, dub, techno...), then the knobs. Saved with the song, and loaded with it.
- [ ] Held chords on the studio's keys sit about 10 dB over the mix, and the Crank's lead about 5 dB hot (found while building the first recipe, `docs/specs/15-guided-recipes.md`): bring them to the mix, measured.
- [ ] The studio's own tempo is heard at the silent start: while the party is silent the studio plays its own tempo, as it does while a recipe is followed (`Guides._keep_time`), made the game's rule. The lead's decision, for the user to overturn.

### B. Any knob into the arrangement, and automation that only sounds

- [ ] ARRANGE's lanes reach a track's own knobs (at least its level, cutoff, resonance, the echo and reverb sends), and the master's echo and reverb (A's), drawn and changed as the five are. The engine plays such changes already (package A of iteration 7); this is the page.
- [ ] The world reads only what a hand presses: the room's pictures of the effects (`DeckFx`, the filter's fog and darkness, the held effect's glitch) follow the laptop's effects held live, not a song's changes playing them.

### C. Arranging without the chores

- [ ] "Only the first bar" and "only the last bar" for a track in a section (the crash on a block's top, a fill every 8 or 16 bars) said once, not as mutes on every other repeat.
- [ ] A mute of a beat (the beat of silence before the drop), not only of a bar.
- [ ] A riser (a noise sweep up over the build's last bars), as a lane or a sound of its own.

### D. One track at a time (after iteration 15's talk)

- [ ] The keyboard's red button empties the track being played, not all three. LENGTH sets the track being played. Both touch the conflict between the instruments: held until it is decided.

### E. A recipe: make it a song

- [ ] A guided recipe (`guides/`) that takes the house loop of "How to Make House Music" and arranges it into a whole song on the studio's laptop: by the book, then yours. Plain instruction text; the user writes the voice.

### F. Two songs, remade

- [ ] The factory remakes two of its full songs with what this iteration added (the studio's master, a track's knobs moving, the first and last bars, a beat of silence, a riser), pressed in the game as before, and puts them on the listening page beside the old ones; the MP3s go to the user's phone.

### G. Proposed: the composition loop's gaps (waiting for the user's read of `docs/instruments.md`)

From the user's "composition loop" (loops on the instruments, sections on the laptop: `docs/instruments.md`); not started until they have read it and answered questions 5 and 6 there.

- [ ] Every real instrument's screen names the section whose loop it writes into.
- [ ] Loops up to 8 bars, each track its own length.
- [ ] A per-track "take from" on ARRANGE: this track's loop copied from another section.

## For every package

Read the root `CLAUDE.md`, the `CLAUDE.md` of every area touched (`src/music/`, `src/gear/`, `src/gear/laptop/`, `src/studio/`, `audio/` if the engine is touched, `tests/`, `tools/`), this spec, and "As built by package B" in `docs/specs/11-song-structure.md`. Never play sound, never open a visible window or pass `--visible`, never run `tools/play.sh`, leave `.claude/worktrees/` alone (above all `play/`), never write in `my_levels/`, all art is code, no GPL. One plain command per shell call. Tests through the real game; `tools/check.sh` passing; an "As built by package X" section here; gotchas in their area's `CLAUDE.md`; a Status line in `docs/roadmap.md`.

## Status

- 2026-11-29: written; package A started (unattended, Opus).
