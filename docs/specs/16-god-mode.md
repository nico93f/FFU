# Iteration 12: the god mode panel

Asked for by the user on 2026-11-28. Queued: it starts when the desk tools (live tuning: a registry of the numbers tuned by taste) are merged, because the panel shows those too.

## Goal

One proper panel for playing god in the playground, in place of lines of floating text with keys: switches, buttons and sliders for everything the sandbox can do, with a nice feel, like a mod menu. Anything new the game learns to do gets a line in it.

## What the user said (2026-11-28)

> "we need to level up our game with the god mode console. It's just floating text with keys and what they do, we need a proper god mode panel, you know like some GTA mod to turn on and off feature, mess with game core stuff through some nice UX, toggle things on, pop things, turn on gravity, etc you follow?"

And, the same message, about a happy accident (the game stuttering while the lead ran tests on the same machine):

> "Someting funny happen, when you made that change while i was playing, the game got buggy, the animatiosn felt a bit broken, everything moved, like actually bugged, and it was fun af, because the world is so wacky and being in an alien party with hundreds of wacky aliens dancing to an hyptonic EDM song is funny as hell. And it fits the world so well, because it could be like "alien drugs" that glitch and bug everything, we can use it with FX, with just something funny to happen once in a while or something you can turn on and off, idk, in the god mode obviously will be switches, but for the actual game will be included somehow in the progression as something."

What it looked like, asked by the lead:

> "Right the audio kept playing perfectly, but the world got buggy, yea aliens start dancing weird, maybe with just a few frames like 2 o 3, felt like those fast flash animation smiling friends style, and then the whole world moved top and bottom leaving actual blank screen with the game as a weird block of 100 px width, like actually buggy stuff, but the music playing and the game kinda still working and recovering, it was fun as hell"

So two different things, both to try on purpose: **the bodies animated on a few frames** (poses held and snapped, like cheap fast Flash animation, while the music, the camera and the player stay smooth), and **the picture itself breaking** (the whole image sliding up and down, squeezed into a narrow block with blank screen round it, then recovering), like a TV losing its hold. The music is never touched.

Earlier (the note "Full steam release"): "I use my god dj playground to have fun with the mechanics". And about game modes later: "other game modes would let you just make music ... other a full madness of a place".

## Rules

1. **Everything in the panel is an entry in one registry**: a name, a group, what it is (a switch, a button, a slider, a choice), how to read it and how to set it. A feature adds itself with a few lines; the panel is built from the list. The keys that exist keep working and are shown beside their entries.
2. **The game goes on while it is open** (the music, the crowd, the player): it is a mod menu over a live party, not a pause screen. Opened and closed with one key from anywhere on foot; worked with the mouse, and with the keyboard alone.
3. **It is the playground's, not the game's**: nothing in it is a decision about the real game's progression. But it is built as real UI in the game's look, because a "sandbox mode" for players may grow out of it.
4. **Nothing it can do may leave the game broken**: every switch can be switched back, and one entry puts everything back as it was.
5. **Tests, screenshot runs and clips are unchanged** unless they open it.

## Packages

### A. The panel

- [x] The registry, and the panel built from it: groups, switches, buttons, sliders, choices, a search or quick filter if it earns its place, what each key is.
- [x] Everything the sandbox does today, as entries: things (which kind, how many), guests (drop one in, how many in the room, the seed, knock everybody over), cartridges, gravity, the lift-off, the hall's lights (the dimmer as a slider, house lights), the next song and the list, the stage's side, the laptop's effects as holds and as latches, put everything back, hide the UI, the level (which one, load it).
- [x] New toys that are cheap once there is a panel (the agent proposes and builds a handful): make the guest in front of the player a star, everybody a great dancer, giant or tiny guests, time slower or faster, the frame rate counter and what the room costs. (Giant and tiny guests were left out: see "Not built".)
- [x] The numbers tuned by taste (the desk tools' registry), as sliders in their groups, with "back to default".
- [x] **Glitch the world, as experiments to react to**: switches that try to make on purpose what the user saw by accident, each on its own switch with a strength slider: the bodies danced on a few frames (poses held for a few frames and snapped, near and far aliens alike, the rate a slider: "smiling friends style"); the picture losing its hold (the whole image sliding up and down, squeezed to a narrow block with blank screen round it, coming and going by itself, recovering); and one or two of the agent's own (bodies lagging and snapping, each alien's dance clock drifting). A "trip" button that runs a few of them for some bars and lets the world recover. Nobody knows yet which is the fun one: the user picks. The picture's break respects `PostFx.steady` (not while working an instrument) and is another full-screen pass done the way `DeckFx` is.
- [x] The floating hint lines slimmed to what the hands can do and the panel's key.

Not in it: glitches as part of the game's progression, or as effects of the laptop (the FX rework, parked: `docs/vision.md`).

## As built by package A

Built 2026-11-28 to 29, at night, unattended. Nobody has used it by hand or seen it move: everything below was checked by tests through the real game, by stills and by the frame sheets of two clips. The code is `src/god/` (`src/god/CLAUDE.md` is its guide for agents).

### How it works

| Key | What it does |
| --- | --- |
| Tab | Opens the panel, on foot, from anywhere; closes it. At an instrument Tab is the instrument's and the panel stays shut. |
| Esc | Closes it (first gives up a search, if one is typed). |
| Up, Down | The row above, the row below (round at the ends). Home, End. |
| Left, Right | Change the row: a switch off and on, a slider a step (Shift: ten steps), a choice the option before and after; on a section's heading, fold it away and unfold it. |
| Enter | Press: a button does its thing, a switch flips, a choice moves on, a heading folds. |
| Backspace | The row back to its default; on a heading, its whole section. (A right click does the same.) |
| Comma, full stop (shown as `<  >`), Page Up, Page Down | The page before, the next page. |
| Slash | Find: type part of a name (words in any order: `glance again`), Enter to go to what was found, Esc to give up. Every page is searched, the tuned numbers too. |
| The pointer | A click on a row flips its switch or presses its button; a press on a slider's track drags it; a choice's arrows step it; the HOLD pad of an effect holds it while the button is down; the wheel scrolls; a click on a tab turns the page; a click on a heading folds it. |

While it is up the game goes on. WASD walks, a drag with the right button turns the camera, F and R are the hands, and every key of the sandbox (T, Y, C, G, L, N, H, X, the brackets, Q, Z, the number row) still works: the panel takes only the keys in the table. The pointer is free for it and comes back to looking about when it closes. It stands at the right-hand side, 408 pixels wide of 1280, as high as its page needs (never fewer than eight rows, a long page scrolls), so the party is in the other two thirds of the picture. It is drawn on the HUD: F1 hides it with the rest, and the laptop's effects and the glitches distort the party under it, never the panel. Focusing on an instrument closes it.

On foot the hint line is one line now: what the hands can do, and `TAB  god mode`. Everything the three lines of keys used to say is in the panel, each key in a chip beside its entry, and what they reported (the gravity, how long the lift-off still lasts, why no guest drops in here, where the dimmer is) is what the entries say.

### The registry: how anything gets into the panel

Everything in the panel is an entry of one list, `GodBook` (`main.god.book`): pages, sections on a page, entries in a section. An entry (`GodEntry`) is a name, what it is (a switch, a button, a slider, a choice, or a line of words), and functions to read it and to set it. The panel is drawn from the list and knows nothing else.

**A feature adds itself.** Its node joins the group `GodBook.GROUP` and has a function `god_entries(book)`. Nothing else is touched: not `Main`, not the panel. This is the laptop's effects, whole (`src/gear/laptop/deck.gd`):

```gdscript
func _ready() -> void:
	add_to_group(GodBook.GROUP)

func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("The laptop's effects")
	for index: int in IDS.size():
		var effect: StringName = IDS[index]
		(
			book
			. switch(
				StringName("fx.%s" % effect),
				LABELS[index].capitalize(),
				is_latched.bind(effect),
				latch.bind(effect)
			)
			. keyed(keys_of(effect))
			. held(_hold_from_panel.bind(effect))
			. back_to(false)
			. when(_why_not_latch.bind(effect))
			. said(ABOUTS[index])
		)
```

`book.page` and `book.section` say where what follows goes (naming one again goes back to it, so several features share a page). Then `book.switch(id, label, read, write)`, `book.button(id, label, act)`, `book.slider(id, label, lowest, highest, read, write)`, `book.choice(id, label, options, read, write)`, `book.info(id, label, read)`. What is chained after says more: `keyed("T")` or `on_action(Controls.NEW_THING)` (the key shown beside it; the key itself stays the feature's own), `said(...)` (a line shown under the list while the row is chosen), `shown(function)` (its value as words: "30%", "3 of 40", "come down (5 bars left)"), `when(function)` (why it cannot be used now, or ""), `held(function)` (a HOLD pad), `called("DROP")` (a button's word), `stepped(1.0)`, `back_to(value)` (its default), `stays()` (never put back), `apart()` (put back by its own maker when "all as it was" is pressed), `after(function)` (called once a change is over: for what is too heavy for every step of a drag), `pin()` (at the foot of every page), `under()` (set in under the entry above). The id is how tests and tools press it.

The pages stand in the order of `GodMode.CONTENTS` (THINGS, GUESTS, WORLD, MUSIC, GLITCH, TUNE, each with its sections); a page or a section that is not in that table comes after the others, so a new feature needs no line there either. `tests/test_god_mode.gd` has a feature of its own (a node with one entry of each kind on a page of its own) to prove it.

### Every entry

Keys in brackets. Ids in code font: `tap=god/ID` in a screenshot run, `main.god.press(&"ID")` in a test.

**THINGS**
- Things: Drop things [T] (`things.drop`); Which (`things.kind`: any, or one of the eight kinds); How many at once (`things.count`, 1 to 12); It rains things (`things.rain`: a thing every 0.14 s from under the hall's ceiling, within 8 m of the player; no more than 60 lie about, the oldest goes). T drops what the panel chose.
- Cartridges: Found cartridges [C] (`cartridges.drop`).

**GUESTS**
- The crowd: Drop a guest in [Y] (`guests.drop`, says "3 of 40", and why not in the studio or the lobby); Guests in the room (`guests.count`, 0 to 1000 in tens: the crowd is made again from its seed when the slider is let go of); Other guests (`guests.seed`: as many from another seed, says the seed); Knock everybody over (`guests.knock`: the hundred or so nearest, as many as there are bodies to lend); Send the extras away (`guests.home`: the dropped-in ones leave, everybody back on their spot).
- Tricks (new toys): Make the one in front a star (`guests.star`); Everybody dances (`guests.dancers`: as they come, all plain, all good, all great); The old stare (`guests.stare`).

**WORLD**
- Gravity: Gravity [G] (`gravity`: normal, low, nearly none; the lift-off's while one is going); Lift off [L] (`liftoff`, says "come down (5 bars left)"); For how many bars (`liftoff.bars`, 2 to 32).
- The hall's light: The dimmer [[ ]] (`lights`, 0 to 100%); House lights (`lights.house`: all the way up, and back to where it was).
- Time (a new toy): The world's speed (`world.speed`, 10% to 300%).
- The screen: Hide everything over the picture [F1] (`hide_ui`).
- What it costs (new toys): What a frame costs (`bench`: a line over the frame rate); and the four tricks of iteration 9's package F, each to switch off and on: Far guests drawn only in the picture (`cost.cull`), Far guests drawn rough far off (`cost.rough`), Fewer guests near in the dark (`cost.near`), Unplayed screens drawn by turns (`cost.screens`).
- The place: Level (`level`: the game's levels and the user's own); Go there (`level.load`).

**MUSIC**
- The song: Pick a song [`] (`song.list`: closes the panel and opens the list); The stage's side heard [X] (`stage.side`: on the next bar line, as X); Next song [N] (`song.next`).
- The laptop's effects: Lows [1], Highs [2], Filter [3 Z], Crush [4], Glitch [5 Q], Gate [6], Echo [7], Freeze [8], Slow [9], Stop [0], Rewind [-] (`fx.lows` to `fx.rewind`): the switch latches the effect until it is switched off, the HOLD pad beside it holds it while the pointer's button is down, and the number row holds them as before. A latched tape stop keeps the song stopped and a latched spin-back keeps it spun back until switched off; switching the spin-back off drops the song in from its top, as letting go of its key does. Not from the studio, where the party's effects are out of reach (the rows say so).

**GLITCH**: see "The glitches" below. The trip: Trip (`glitch.trip`), For how many bars (`glitch.trip.bars`). Glitches: `glitch.frames`, `glitch.lost`, `glitch.lag`, `glitch.drops`, each with its slider (`.strength`).

**TUNE**: see "The tuned numbers" below.

**Pinned at the foot of every page:** Put everything back [H] (`put_back`) and All as it was (`god.all_back`).

### The toys

- **Make the one in front a star.** The guest nearest in front of the player (within 4.5 m; whoever is nearest, if nobody is ahead) becomes the star of the star spot nearest the player, as if thrown there (`StarSpots.put`): it stands on the platform and shows off, and whoever was the star there is bumped off. It stays a star as any star does (H keeps it; a throw or a knock takes it off).
- **Everybody dances**: all plain, all good or all great dancers, or as they come. It sets the bag of skills a random dance is drawn from (`DanceRanges.skills`, the tuned number) and makes the crowd again from its seed, so it is the same guests on the same spots with other dances; stars and dropped-in guests are lost, as with any remake.
- **The old stare** (a joke): every guest near the player looks at them at once and goes on looking, as the guests did before iteration 9 taught them glances. Seven of `Gaze`'s numbers while it is on, put back as they were, and whoever is staring looks away at once. Only the near guests have eyes that go anywhere, so it is the ones round the player (within 3.6 m).
- **The world's speed**: slow motion and fast forward for everything but the song (`Engine.time_scale`: the audio does not follow it). The bodies keep the song's beat on springs that are slow or quick; the player, the things and the camera are slow or quick; the lights and the lift-off follow the song as ever.
- **What a frame costs**: `16.4 ms (worst 21)   scripts 5.9  physics 0.5   crowd 1.5   near 34  far 366   bodies 16   draws 2830`, a few times a second, beside the frame rate.
- **The four tricks** of the performance package, to see what each saves (with the bench line) and what it looks like without.

### The glitches

Each is a switch with a slider for how hard. The music is never touched by any of them: they give the bodies another beat than the song's, or distort the finished picture, or hold frames back. Each is fully off when switched off (a test checks the dances' clock is the song's again to the beat and the picture's pass is hidden).

- **Bodies on a few frames** (`glitch.frames`; the user's first description: "dancing weird, maybe with just a few frames like 2 o 3 ... smiling friends style"). The guests hold a pose and snap to the next, while the music, the camera, the player, the lights and what is worn stay smooth. The one place every dance reads the song's place (`DanceClock`) gives the bodies a beat that moves on only so many times a second; between, a near guest holds its whole pose (where it stands still moves: it slides as one piece), and as the beat moves on its springs take a tenth of a second in three steps at once, so it lands all but in the new pose (the near bodies do so over three frames, by turns, so that no frame pays for all of them); the far crowd's dance on the graphics card is given a step of zero while the beat is held and run three times as it moves on, so near and far snap together. The slider is **poses a second**, 12 at its mildest to 2.5 at its hardest; it starts at 6.8 (a pose for nine frames at 60).
- **The picture loses its hold** (`glitch.lost`; "the whole world moved top and bottom leaving actual blank screen with the game as a weird block of 100 px width"). A full-screen pass over everything but the HUD (`GlitchFx`, done as `DeckFx` is), in fits that come by themselves, each beginning on a beat and lasting 0.5 to 1.5 s: the whole picture **rolls** up or down through the screen one to three times with a black bar between one frame and the next, like a television without vertical hold; or it is a **block**, squeezed to between 7.5% and 20% of the screen's width (96 to 256 pixels of 1280) and half to all of its height on a blank screen, jumping up and down nine times a second, and springs back with a little overshoot; or **both**; or only a **twitch** (a tenth or two of a second: torn rows, the colours apart). The slider is **how often**: a fit every 5 s or so at its mildest (twitches mostly), every 0.7 s at its hardest (the big ones mostly); it starts at 50%. Hidden and free between fits. Out while the camera holds the picture steady over an instrument, and in the studio unless the switch is flipped in there.
- **Lag and snap** (`glitch.lag`; the agent's own). The guests dance at 55% of the song's speed, fall behind it, and when they are as far behind as the slider says they snap to where they should be: a crowd on a bad connection. The slider is **how far behind**, half a beat to four beats; it starts at 2.2. It is one number of the dances' clock, so near and far alike.
- **Dropped frames, for real** (`glitch.drops`; the agent's own, and the accident itself). In fits of 0.5 to 1.8 s, every frame of the whole game is held back, so everything is on a few frames: the camera, the player, the lights, the bodies (whose springs then only half catch up, which is what the user saw). The music plays on untouched, as it did. The slider is **how slow**, from about 16 frames a second in a fit to about 4; it starts at about 7; the fits come every 5 s at its mildest and every 0.8 s at its hardest. It cannot be shown in a clip (a movie's time is fixed) and does nothing headless: nobody but the user can see this one at all.
- **The trip** (`glitch.trip`). A few of them for some bars of the song (8 unless its slider says, 2 to 16), building up: the bodies go on a few frames from the first beat (mild, harder to the end), lag and snap joins a fifth of the way in, the picture starts losing its hold at 38%, dropped frames join for the last quarter, and going into the last bar the picture is made to go whatever the dice say. Then everything it added is gone at once and the blinders on the truss flash: the world recovers. The switch is on while it lasts and says how many bars are left; switched off, it ends at once. A glitch that was switched on by itself stays on through it and after.

Numbers, all constants at the top of `src/god/glitches.gd` and `src/god/glitch_fx.gd`: `POSES` (12, 2.5), `LAG_BEATS` (0.5, 4), `LAG_DRAG` 0.45, `DROP_MSEC` (45, 240), `DROP_FOR` (0.5, 1.8), `DROP_EVERY` (0.8, 5), `TRIP_PLAN`, `AT_FIRST` (0.55, 0.5, 0.5, 0.45); `EVERY` (5, 0.7), `LASTS` (0.5, 1.5), `BLOCK_WIDE` (0.075, 0.2), `BLOCK_TALL` (0.5, 1), `JUMPS` 9, `TURNS` 3, `BAR` 0.08.

Not built, of the candidates: each alien's clock drifting apart (every dance reads one clock, and the far crowd's is one number for all on the card: a clock per alien would be a change to the card's layout).

### The tuned numbers

The TUNE page is `Tunables`' list as it stands: a section for each of its thirteen groups (Gaze, DanceStyle, DanceRanges, GuestFloor, StarSpots, NearAndFar, FarCrowd, StageRest, ClubLook, show, Grabber, Player, CameraRig), folded away until opened, and a slider for each of its 272 numbers (one for each part of a range or a list: "Glance for 1", "Glance for 2"), with the code's own words for the number shown under the list. A slider's range is `Tunables.range_of`. The code's default is ticked on every track; a number that is not its default is marked, its section and the page say how many are, and Backspace (or a right click) puts one back, on a heading its whole section. A bag of moves is no slider: it is shown as the tuning file writes it. A number that needs the crowd made again (where the guests stand, how a dance is drawn) makes it again once the slider is let go of, not on the way. A group added to `Tunables.groups()` is a section here with no other change.

At its top: how many numbers are not their defaults, Make the crowd again (`tune.crowd`), Keep them (`tune.keep`) and All numbers back to default (`tune.reset`).

**The sliders and the tuning file.** The sliders need no `--tune`: they work in any game. With `--tune`, the file and the sliders set the same numbers and the last one to speak wins: a slider holds until the file is saved again (or F5), and then every number is as the file says; the file is only read when it changes, so it never fights a slider that is being dragged. "Back to default" is the code's default either way. **Keep them** writes every number that is not its default to `tuning.ini` (an old one kept as `tuning.ini.bak`), so what was found with sliders is baked into the code the same way as what was found by editing the file: `tools/tune.sh diff`. Without `--tune` the numbers go back to the code's when the game closes (KEEP first to keep them, then start with `--tune` to have them again).

### All as it was, and put everything back

"All as it was" puts every switch, slider and choice of the panel back to what it was when the game started (the glitches and toys off, the effects let go of, gravity, the dimmer, the world's speed, what T drops, the number of guests; the numbers its sliders tuned as the game started with them, which is the tuning file's say with `--tune` and the code's without; the crowd is made again if a number that needs it was changed), and then does what H does (things, guests and cartridges where they started, the dropped-in guests gone). It does not undo what cannot be undone: the song that plays, the stage's side, the level, a guest made a star (H keeps stars, by iteration 9's design).

### Another level, in the running game

"Go there" builds the game again in the level chosen: a new game from the same scene takes the old one's place and the old one is freed, the way the tests make and free games all day. `Music` is not part of a game, so **the party's song plays on** through the change. What is new: the guests (another random crowd), what lay about, the studio's song (the workbench is not kept: that is the cost), the stage's cartridges (their notes go on playing: they are the party's song), and everything the panel had switched; the numbers tuned by sliders are kept. The panel is up again on the page it was on. It takes as long as building the game does at its start (not timed; the crowd alone is half a second). The user's own levels (`my_levels/`) are in the choice; they are only read.

### Decisions, each easy to overturn

- **Tab** is the key. (F4 would be the other candidate; Tab is under the left hand beside WASD.)
- The pointer is free while the panel is up and **the camera turns on a drag with the right button**; a click on the party does nothing. (The other way: a click on the party takes the pointer back for looking and the panel is worked by the keys alone until Tab.)
- The panel is on the **right**, and as high as its page; the song's box (bottom left) and the hint (top) stay clear.
- **T drops what the panel chose** (kind and number), not always one random thing.
- **Arrow keys are the panel's** while it is up (they are also "walk" in this game): WASD walks.
- The effects' switches **latch**; holding is the HOLD pad or the number row. A latched Stop or Rewind keeps the song stopped until switched off.
- "All as it was" **also puts everything back** (H), and leaves the song, the side, the level and the stars.
- The trip's shape and length, every glitch's range, and what each starts at.
- Giant and tiny guests were not built (below).

### Not built

- **Giant and tiny guests.** A near guest is nodes and could be scaled, but the far ones are drawn by the card from numbers read off each body once, and the physics bodies are fitted to the body's own size: it would be a change to how a body is made (a size in the creature kit), not a switch. Worth a package if wanted.
- **Each alien's clock drifting** (above).
- A pause, settings for a shipped game: not this panel's job.

### What it costs

Measured with `tools/bench.sh --counts 400 --song res://songs/house.json --rounds 3` (400 guests, the house song, 1280 by 720, the middle of three rounds), on the machine the other agents were working on, one configuration after another (not side by side: the numbers within a table can be compared, a tenth of a millisecond is not a finding).

| What | From the door: a frame (its worst twentieth) | From the dance floor | The crowd's script (door / floor) |
| --- | --- | --- | --- |
| The panel shut | 12.32 ms (13.54) | 15.18 ms (16.46); 14.19 (15.60) in an earlier run | 1.47 / 2.85 ms |
| The panel up (on THINGS) | 12.46 ms (13.69) | 14.32 ms (15.68) | 1.47 / 2.69 ms |
| Bodies on a few frames | 9.79 ms (12.14) | 11.06 ms (13.06) | 0.82 / 1.10 ms |
| The picture loses its hold, as often as it goes | 13.33 ms (14.64) | 14.27 ms (15.59) | 1.56 / 2.73 ms |
| Those two and lag and snap at once | 11.38 ms (13.36) | 12.47 ms (15.38) | 0.89 / 1.20 ms |

- **Shut, it costs nothing to speak of**: the panel, the god mode, the glitches and their picture do not process at all (a test asserts each), and the book is a list of functions made once as the game starts (the TUNE page's 400 entries only when it is first looked at). What every frame gained is six numbers copied in the dances' clock and one comparison for each body run. It could not be measured against `main` side by side (the agent is kept to its own worktree); the shut row above is within the noise of package F's own numbers.
- **Up**: its script takes 0.12 ms a frame while it stands still on its longest page, WORLD (it looks at the rows in sight for what changed; `rave-measure` writes this) and it is drawn again only when something it shows changes (about 1.3 ms for that one frame: a hover, a switch, a number moving); 62 draw calls more. A slider being dragged draws it every frame.
- **Bodies on a few frames is cheaper than no glitch** (a body is worked out a few times a second, not sixty): the crowd's script falls from 2.85 to 1.10 ms on the floor. The frame the beat moves on in is no dearer than usual: the near bodies snap over three frames by turns with three steps of their springs each (all of them in one frame with every step they had missed would have held that frame back, by some 15 ms as reckoned from what a body costs: the average was measured, the spike never was).
- **The picture's pass** is hidden between fits; in a fit it is one copy of the screen and one cheap pass (within the noise here: the card's time 3.60 against 3.45 ms from the door).
- **Lag and snap** is one number. **Dropped frames** costs what it is asked to waste.

### Edits outside `src/god/`

- `src/props/sandbox.gd`: its entries; what T drops (`thing_kind`, `thing_count`, `drop_things`), the rain, `populate`, `new_faces`, `knock_everybody`, `moment_bars`; `hint()` gone.
- `src/gear/laptop/deck.gd`: its entries, `latch`, `is_latched`, `keys_of`, `why_not`; `hint()` gone.
- `src/main.gd`: makes `god`; the hint is one line; the pointer is not taken while the panel is up; entries for the list of songs and the stage's side.
- `src/ui/hud.gd`: F1 as an entry. `src/core/controls.gd`: `GOD_MODE` on Tab.
- `src/crowd/dance_clock.gd`: `hold`, `behind`, `song_beat`, `steps`, `pose_step`, `pose_steps`: what the bodies are given is the song's own place unless a glitch says otherwise. `src/crowd/alien.gd`: `_advance_on_steps` (a near body holds its pose while the beat is held). `src/crowd/far_crowd.gd`: the dance's step and how many times it is run come from the clock while the beat is held (six lines).
- `src/music/music.gd`: one line: in a clip the song's clock is the frame's own length whatever `Engine.time_scale` is (so the world's speed can be recorded in step).
- `dev/rave.gd`: `rave-god=FRAME:ID`, and finding the game again after a level was loaded. `tools/launch.py`: a "God mode panel" line (shut, open, open on its glitches, open on the tuned numbers) and two presets.
- Tests that read the hint line for the sandbox's keys now read the panel's entries (`main.god.says(id)`), each checking as much as before or more: `test_one_song`, `test_club_lights`, `test_slamming_cartridges`, `test_things`, `test_the_studio`, `test_together`, `test_the_room`, `test_the_laptop`.
- `tests/test_headphones.gd`, not this package's: its second test (a found cartridge changed in the studio and saved) poured the cartridge into the studio's keyboard two frames after the game was made, with the player still out in the hall. Out there the studio's engine rests once it has been out of hearing for 0.4 s of game time, which one long frame is as the game boots on a busy machine, and a cartridge on its way into an engine that rests lands only when the player comes in: the test then waited five seconds for nothing. Run first in a fresh game, eight at a time, it failed 11 times of 24 on the code before this package and 8 of 24 with it; it failed the whole check twice. The test now stands the player in the studio first and waits until the studio's song is in hearing (0 of 24). The game is as it was: whether a pour into a studio nobody hears should wake its engine is a question for whoever owns the slots.

### The clips

Both with the house song and the full crowd, the player on the dance floor (`.shots/clips/`):

```
tools/clip.sh --name god-panel-tour --seconds 27 --from 0.25 --song res://songs/house.json --arg alien-seed=3 --arg rave-place=floor --input "40:god_mode,80:tap=god/things.count:at:0.1+,88:move=god/things.count:at:0.3,96:move=god/things.count:at:0.5,104:tap=god/things.count:at:0.5-,140:tap=god/things.drop,220:tap=god/things.rain,400:tap=god/things.rain,430:tap=god/tab:GUESTS,470:tap=god/guests.star,600:tap=god/guests.knock,780:tap=god/tab:WORLD,820:tap=god/lights:at:0.3+,830:move=god/lights:at:0.6,840:move=god/lights:at:0.95,880:move=god/lights:at:0.5,890:move=god/lights:at:0.1,900:tap=god/lights:at:0.1-,950:tap=god/lights.house,1010:tap=god/lights.house,1040:tap=god/tab:MUSIC,1080:tap=god/fx.crush,1180:tap=god/fx.crush,1200:tap=god/fx.freeze:hold+,1280:tap=god/fx.freeze:hold-,1310:tap=god/tab:WORLD,1350:tap=god/liftoff,1570:tap=god/god.all_back" res://dev/rave.tscn

tools/clip.sh --name god-glitches --seconds 26 --from 0.25 --clean --song res://songs/house.json --arg alien-seed=3 --arg rave-place=floor --arg rave-god=60:glitch.frames --arg rave-god=360:glitch.frames --arg rave-god=420:glitch.lost.strength=1 --arg rave-god=421:glitch.lost --arg rave-god=720:glitch.lost --arg rave-god=760:glitch.lag --arg rave-god=1000:glitch.lag --arg rave-god=1020:glitch.trip.bars=4 --arg rave-god=1021:glitch.trip res://dev/rave.tscn
```

The sound of the second is the song's to the last digit: the same 26 seconds recorded with no glitch at all (`--name god-no-glitch`, the same line without the `rave-god` arguments) have the same peak (-8.201937 dBFS), the same RMS (-18.700693 dBFS) and the same loudness (-18.6 LUFS), while the picture changes less from frame to frame (7.09 of 255 against 9.22: poses held, blank screen).

The first: the panel opened, six things dropped, a rain of things, the guest in front made a star, everybody knocked over, the dimmer dragged up and down, the house lights, the crusher latched, the freeze held, a lift-off, all as it was. The second, the picture clean: bodies on a few frames (1 to 6 s), the picture losing its hold (7 to 12 s), lag and snap (12.5 to 16.5 s), then a trip of four bars and the recovery (17 to 25 s). The pointer is not drawn in a clip: rows react with no arrow on them.

### What was only seen in stills

Everything that moves. The panel's slide-in, the switch's knob, the press glow and the refused shake were never seen moving; the bodies on a few frames were checked as sixteen consecutive frames of the clip (nine alike, then a new pose) and by a test counting the places of a hand; lag and snap by its numbers only; the lost hold as stills of its fits. The dropped frames cannot be recorded and were never seen at all. Whether any of it is funny is the user's to say.
