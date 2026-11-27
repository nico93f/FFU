# The song factory

Songs made by playing the game's own instruments. The plan, the user's words and how it runs are in `docs/song-factory.md`.

It grows its own knowledge, a folder per category: `categories/<category>/`, where a category is anything a song can be asked to be like (a genre, a mood, a band's style, one song). In each:

- `knowledge.md`: how to make songs in this category with this game (research in our own words, what worked, what the user liked), how mature it is at the top;
- `feedback.md`: the user's reactions, word for word and dated;
- `walls.md`: what the game lacked or made awkward, for the game's lead;
- `songs/<song>/`: each song tried, with its plan, presses, notes, the game song file `song.json` and `about.json` (`{"title", "category", "verdict": "waiting" | "kept" | "thrown", "made"}`). Kept ones are the category's library. The game's list of songs reads these folders: a song can be loaded in the game the moment it is made.

An agent reads the folder before making a song, adds what it learns (unless the category is mature: about ten kept songs), and leaves the next agent an easier time. Songs are heard on the listening page (`auditions/<date>-factory-.../`). A kept song joins the game's list of songs.

The factory never changes the game's code: what it lacks goes into `walls.md`.

## Full songs (iteration 7)

Every song in the game's list but Empty and Starter is to become a full song of sections (`docs/specs/11-song-structure.md`). Each one's plan is `structure.md` in its folder, written by package F0 before anything is pressed; package F presses them. The shipped genre songs (`songs/*.json`) have a folder each in their category, `songs/<name>-full/`, holding the plan and an `about.json` that says which song it extends; it holds no `song.json` until the full song is made, so the game's list skips it until then. Every category's `knowledge.md` has a section on how songs in it are structured, with the one-press FROM A LOOP version for the laptop.

### Reading a structure.md

- **Bars** are counted from 1 inside a section, and the arrangement's table also gives where each section starts in the song (bar and time). **Steps** are counted from 0 inside a bar: 0 is the one, 4 two, 8 three, 12 four; a note is `step pitch (length in steps)`, velocity 100 unless it says. Middle C is C4.
- **Material**: *loop* means the section is a copy of the loop's patterns and chords, changed only by mutes and changes over time; *new* means something must be pressed into that section (a pattern, a progression, a line), described under "New material".
- **Muted** means the section's mutes for that track in those bars (the patterns stay). A track not named plays.
- **Changes over time** are the laptop's effects and knobs, set at a bar or beat, or swept in a straight line from a value at the start of the first bar named to another at the end of the last. LOWS, HIGHS, FILTER, ECHO, FREEZE and SLOW are the laptop's effects (`lows`, `highs`, `cutoff`, `throw`, `freeze`, `slow`); a track's knob is named with its track (the keys' CUTOFF); `echo_feedback`, `reverb_level` and the tape's knobs are the master's. Held means on from that point to the end of what is named, then let go.
- **Follows** in a plan's list of tracks means the track is a part written against the chords (by the Lug, the Chord Bar or the Crank) and plays a section's own chords by itself; **by hand** means plain notes, which stay as written whatever the chords.
- Where the plan needs what the game may not have after iteration 7, it says so and the category's `walls.md` has it, under iteration 7.
