# Iteration 7: song structure, and full songs

Started 2026-11-27 on the user's word, while they do their first deep playtest of the game.

## What the user said

> "Make the song structure build setup, where you can arrange, tracks and build full complex songs, either from simple rearrange of existing patterns into a song of 2 mins by muting and adding effects every few bars or by actually making 4 or 5 distinctive song sections with different chord progressions, leads, build up, etc."

> "Then extend each song in the list using the factory project, in my next playthrough all songs should be 2 min up to 6 or 8 minutes as a real song with real song structure"

> "That's insanely powerful already with the patterns we can build, just this tiny addition makes actual songs possible and not just 4 bar loops, this will feel like a party for real"

Before this, on where arranging lives: "Making songs just with instruments and arranging in the laptop feels way more fun and natural in this stage" (`docs/vision.md`). Every genre agent of the song factory hit the same wall: "nothing changes over time in a loop, four bars at most and no sections" (`factory/categories/*/walls.md`).

## The goal, and the test

In the user's next playthrough every song in the list (but Empty and Starter) is a real song of 2 to 8 minutes with a real structure, and they can make one themselves: by rearranging a loop's patterns into a two-minute song with mutes and effects every few bars, or by making four or five distinct sections with their own chords, leads and build-ups.

## Decisions (the user may overturn any)

1. **A song is sections played in order.** A section has a name (INTRO, VERSE, BUILD, DROP, BREAK, OUTRO, or the player's), a length in bars (its patterns, up to four bars, repeat over it), its own patterns for every track, its own chord progression, mutes per track per bar, and changes over time: the laptop's effects and any knob, set or swept at bar and beat positions (a filter opening over eight bars, an echo throw on the last beat, the kick out for a bar). An arrangement can repeat a section.
2. **Two ways to make one, both on the studio's laptop** (an ARRANGE page beside the progression): **from a loop**, one press turns the loop into a full song in a genre's structure made of mutes and effects only (intro with the drums alone, a build that filters up, the drop, a break, the drop again, an outro), which the player then changes; and **by hand**: new sections (a copy of one, or empty), their order, lengths, mutes and effects, each section's chords on the progression page.
3. **The instruments edit the section they are on**: the one playing, or the one chosen on the laptop while stopped. What is changed is kept in that section.
4. **At the party, a song plays through its structure.** The party's laptop shows where the song is (the section, the bar of how many) and can jump to a section (performing). When a song ends the party goes on to the next song of the list, like a DJ set; in the studio a song goes round from the top.
5. **Old songs still load**, as one section that goes round.
6. **Every song in the picker but Empty and Starter becomes a full song**, made by the song factory by pressing the instruments and the laptop, with the structure its category's knowledge says. The loop versions are kept in the songs' folders.
7. **Cartridges are the core mechanic** (the user's playtest the same day, `docs/vision.md`): a cartridge plugged into an instrument while a full song plays takes that instrument's tracks over and keeps them across section changes, the arrangement playing underneath and the cartridge riding on top, until it is pulled out or another goes in; then the track goes back to the arrangement. The rack stays set aside. The rack's sections and the renderer's songs of sections (`tests/data/sections.json`) are prior art to reuse, not to extend.

## For every package

- Read `CLAUDE.md`, `docs/vision.md`, this file, and the "As built" sections it names. The studio's instruments are in `docs/specs/08-easy-instruments.md`; the song list and sharing between rooms in its "As built by package I"; the factory in `docs/song-factory.md`.
- Standing rules: never play sound; never open a visible window or pass `--visible`; never run `tools/play.sh`, `tools/lab.sh` or `tools/launch.py` (only `--print` and `--self-test`); leave `.claude/worktrees/` alone apart from your own; all art is code; no GPL code; never write into `~/.local/share/godot/app_userdata/f-project/`; do not touch the party room's look or lighting.
- **The user is playtesting on this machine**: keep the load modest. One hidden game at a time; the full check at the end as `TEST_JOBS=4 tools/check.sh`. Wait for a background check by running it in the background, never with a `pgrep -f` loop (see the gotcha).
- Physical first; funny and alive beats correct; look at your own screenshots critically; render what you make and read the pictures (you cannot hear).
- **Done means**: tests through the real game; the check passing (paste its tail); screenshots in the scratchpad folder named in your brief; this file's boxes ticked and an "As built by package X" section; `CLAUDE.md` updated in small edits; one Status entry in `docs/roadmap.md`; committed on your branch.
- **Report back**: how it works and its controls; every decision the user might overturn; each edit outside your territory; what you could not verify; screenshot paths; the tail of the check.

## Packages

Order: A and F0 start at once. B and C start when A is merged. F starts when B is merged.

### A. Songs of sections: the model and the engine

Territory: `src/music/` (the song as sections, `Music`'s interface), the engine under `audio/` if playback needs it, the song file format, `tools/render.sh` for whole songs, tests.

- [ ] The song as sections and an arrangement (decision 1), saved in the song file and read back; old songs load as one section.
- [ ] Playing it: each section's patterns, progression and mutes from its first bar, exact to the sample at every boundary, and the changes over time (effects, knobs, mutes per bar) where they are written, in the engine wherever exactness matters. The arrangement goes round or ends (decision 4) as `Music` is told. Decide between handing sections over (as the rack does) and patterns switched inside the engine; measure, and report why.
- [ ] `Music` publishes where the song is (the section, its name and index, the bar in the section and in the song, the song's length in bars and time) and can jump to a section on the next bar line, or at once.
- [ ] Editing: the instruments' edits go to the section they are on (decision 3) through `Music`, with nothing lost when a section ends.
- [ ] `tools/render.sh` renders a whole song, start to end, and prints its sections with their times.
- [ ] Both rooms keep working (package I's sharing: a shared song plays in both; the studio going its own way).

### B. Arranging on the studio's laptop

Starts when A is merged. Territory: the studio laptop (`src/gear/laptop/studio_laptop*.gd` and what it needs), its tests.

- [ ] An ARRANGE page on the studio's laptop: the sections as blocks along the song (name, length, colour by name), the one playing lit, the one chosen for editing marked; add (a copy or empty), remove, move, lengthen, rename from a short list or typed, repeat.
- [ ] For the chosen section: mutes per track per bar (a grid to tap), and changes over time: a laptop effect or a knob set or swept over bars (a short list of the useful ones first: the filter, the echo throw, the gate, a riser), drawn on the same grid.
- [ ] **From a loop**: a button that turns the song's loop into a full song in a structure for its genre (decision 2), made of mutes and effects only, about two minutes, then changed by hand.
- [ ] The progression page edits the chosen section's chords.

### C. Full songs at the party

Starts when A is merged; beside B. Territory: the party's laptop and `Deck` (showing and jumping), the song list's end-of-song behaviour, small changes where the party's instruments meet sections, tests.

- [ ] The party plays a song through its structure; the party's laptop shows the section and the bar of how many, and jumps to a section (keys or parts: its own design, beside its effects).
- [ ] When a song ends the party goes on to the next song of the list (decision 4); the song list shows each song's length.
- [ ] Cartridges plugged in live over a full song (decision 7): they ride over section changes, and pulling one out gives the track back to the arrangement; the instrument and the stand show which tracks a cartridge holds.
- [ ] The crowd knows a drop when one comes (a section named DROP after a BUILD, or a big change): a cheer, jumping, something Big Walk would do, cheap enough for a thousand. Optional if it costs too much; report.

### F0. The factory plans the full songs

Starts at once: research and writing only, no game code, no hidden games. Territory: `factory/categories/*/knowledge.md` (a section on structure) and a plan per song.

- [ ] For each category, how songs in it are structured: the sections, their lengths, what changes between them (which parts drop out or come in, where the build-ups and drops are, how long an intro and an outro last, typical song lengths), in our own words, added to its `knowledge.md`.
- [ ] For every song in the picker but Empty and Starter (the factory's eleven and the shipped genre songs), a plan in its folder (`structure.md`): the sections, in order, with lengths, what each changes, and the target length (2 to 8 minutes, as the genre wants). For the shipped songs, a folder in their category.

### F. The factory makes them full

Starts when B is merged (it presses the ARRANGE page). Territory: the factory's folders, its listening batches, the shipped genre songs if they become full songs.

- [ ] Every song in the picker but Empty and Starter made into a full song by pressing the instruments and the laptop, from its plan: new sections with their own patterns and chords where the plan says, mutes and effects for the rest. The loop version kept.
- [ ] Rendered whole and on the listening page; each song's walls added to its category.
- [ ] In the game's list, each song plays as the full song.
