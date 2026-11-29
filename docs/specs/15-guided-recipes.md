# Iteration 11: guided recipes

Started 2026-11-28, on the user's word, beside iteration 10 (the level kit) and iteration 9's package F (performance).

## Goal

The game walks the player through making music, a step at a time, and notices by itself when each step is done. A first prototype: a house loop made in the studio from nothing, guided by plain floating text. It is what tutorials will be made of, and a feature of its own that the game can reuse, from a small loop to a full song.

This is package R3 of the draft `docs/specs/10-recipes-and-replay.md` ("Following a recipe"), taken first and on its own: R1 (a song kept as the presses that make it) and R2 (the character making it by itself) are not part of it.

## What the user said (2026-11-28)

> "Hey, I think there is another thing we can work in parallel. And it's kind of the tutorial, but it's more than the tutorial. We can call it like a guided recipe or something like that. It's what tutorials are gonna be made of, but also it's a good feature on itself, and we can reuse it for different things in the gameplay, from making small loops to full songs using all the features. So for a first iteration, a prototype, I should have something like guided recipe where I can make, for example, a house song, and it works on this idea of the psychic. We don't have to design the psychic at all right now. Everything can be like floaty windows or something, floating text, whatever, and later will be implemented through the psychic as an actual character that moves around, have personality and all. But for now, it's just simple text saying, okay, house have 4 on the floor, so take the drum track and put a kick in each beat and add a new bar and so on, so on, and guide you through making the full loop inside your studio. You don't have to leave the party to make the full loop, and then we'll find some mechanic to take the entire loop and plug it into the stage. Or we can keep the cartridge one by one. That's also funny. But anyway, that's something else that I think will start as a prototype and can be easily converted into an actual mechanic."

("The psychic" is read as the sidekick of `docs/vision.md`, "A wacky sidekick": the message was dictated. To confirm with the user.)

Said before, and still the idea behind it (`docs/vision.md`, "The song factory" and "Learning from famous songs"):

> "if it follows every step 1 by 1 perfectly it ends up with the exact same song, if he imporovise and express itself, then it end up with a very similar song, structure, etc but with a different sound and that's ammazing feature right there, that's actual gameplay"

> "like a house song usually does this here, and this here, and use this progression, and make leads liek that, so you can follow the tutorial and make a song, or do it your own way while the tutorial explain concepts"

About who it is for (the note "Full steam release"): the user makes music but calls themselves a noob at theory, and wants that to be the test: if the game teaches them, it teaches anybody.

Later the same day, while package A was being built, the user raised the bar twice.

On the guide itself (a real dialogue with the sidekick that reacts, instead of plain floating text):

> "You know what? We are playing safe. We can do much better. Let's make the actual Sidekick guide implementation with a really nice UI. Let's get rid of all the stupid floating ugly text, and let's make some actual UI. So for now, just make this implementation so we can have a floating dialogue with something like an avatar of the Sidekick. Right now it can be like an empty circle where we will put his face or wherever, and a block of text, and say, for example, make a 4 on the floors, or put a kick on 1, 2, 3, and 4, and then let's say you do that exactly and say, nice, now let's do the hats. And you do that exactly and it says, nice, let's do. But if you drift and make your own thing, like you put only 3 [kicks] and start placing a snare, it should react and say, okay, I guess you want to make your own version. That's cool. That's what music is about. And yeah, basically a nice UI, UX like that, that we can use to teach the player how the game works and how to make different genres of music. So we can make this as a file or something. We can make more of it. And we can start with a house, for example. That is pretty straightforward as the prototype and proof of concept."

On how a recipe starts (a book taken from a shelf):

> "and it should be triggered by something, like you go to the shelf and take a book that's called How to Make House Music, and I don't know, you use it, and that triggers the tutorial, and you can follow."

## Rules

1. **A guided recipe is plain data**, like a level: a list of steps in a file, no code in it. A new recipe is a new file. The sidekick, tutorials and anything in the gameplay that asks the player for music ("give me a four on the floor") read the same data later.
2. **A step is done when the song says so**, never when the player presses "next". Each step names what must be true of the song ("a kick on every beat", "the drums are two bars long", "a bass note on the root of every chord"), and the game reads the studio's song to see it. Those checks are small named facts about the music, kept in one place: the groove meter (`docs/groove-meter.md`) is designed on the same kind of facts and should be able to use them later. The meter itself is not built here.
3. **Structure and taste** (the draft's words): a structure step is checked, loosely (what makes it house); a taste step is the player's ("now change the bass until you like it") and is done when they say so or have changed something. Following every step exactly gives a good loop; doing it their own way must still get through.
4. **The player is never locked.** Any instrument can be played at any time, steps can be done out of order or with another instrument that makes the same thing true (the Bop Pot or the drum machine), and the recipe can be left and picked up.
5. **Who speaks is a separate thing from what is said.** The recipe gives lines ("say this", "point at that"); today the sidekick's dialogue box shows them (an avatar that is an empty circle for now, its name, a block of text typed out like speech), a marker floats over the instrument to go to, and rings sit on the parts to press. Later the sidekick as a character in the room, with a face and a walk, says the same lines. Nothing of the character's looks or personality is designed here, beyond the vision's one line: it knows everything about music and cannot feel it.
8. **It is a conversation, not a checklist** (the user, the same day). The sidekick reacts to what the player does: praise when a step is done just as asked, a line that notices when it came true another way, and, when the player leaves a step unfinished for their own thing, "okay, I guess you want to make your own version. That's cool. That's what music is about": said once, warmly, never a correction, never a fail. Then it goes along: it offers the next idea, and still enjoys a step that comes true later. Every line is data in the recipe's file, with usual ones for what a recipe leaves out.
9. **A recipe is started by a thing in the world** (the user, the same day): a book on a stand in the studio, one for every recipe file, taken with the hands and opened.
6. **Every step says why**, in a line, in plain words for somebody who knows no theory. The words are the product: short, friendly, a little funny, never a lecture.
7. **The instruments are left as they are.** The guide reads the song and points at things; it changes no instrument's behaviour.

## Packages

### A. The prototype: a house loop in the studio

- [x] The recipe as data (a format with a version), the named facts it checks, and the thing that follows one: which step the player is on, what is done, what comes next.
- [x] The sidekick's dialogue (it replaced the floating panel on the user's word): an avatar, a name, the step and its why typed out, a clear moment when a step lands, how far along the recipe is; and where to go (a marker over the instrument, and rings on the exact parts to press, drawn without changing the instrument).
- [x] The sidekick reacts (added on the user's word): done just as asked, done another way, done ahead of its turn, drifted off, come round after all, a nudge after a long silence, welcome back; each a line in the recipe's data with usual ones to fall back on.
- [x] A way to start, leave and pick up a recipe: its book on the stand in the studio (the user's word), a key to put it away and bring it back, and the command line and the launcher.
- [x] "House loop": from an empty studio song to a full loop (drums, bass, chords, a lead), with the studio's own instruments, the steps and their words written for a music noob.
- [x] A second, very small recipe (a single beat, in another genre), to show a recipe is only a file.
- [x] Proof it can be finished: the house recipe played through from start to end with real presses on the instruments, in a test and in a clip; the loop it leaves rendered and looked at.

Not in it: the sidekick as a character; taking the finished loop to the stage (the user thinking aloud: plug the whole loop in, or keep carrying cartridges one by one; an idea, `docs/vision.md`); recording presses and the character making a song by itself (the draft's R1 and R2); rewards, scoring, the party meter.

### B. Do it, hear it, then it is yours (after the user's first playtest, 2026-11-29)

The user played package A and got lost at the bass:

> "When I opened the bass instrument. I forgot what i was doing and start pression 1 2 3 2 1 4 etc and listening and the tutorial moved on to the next step assuming it was a taste call and not i just wast pu shing buttons, and know i was not sure what was the right groove for house, and the tutorial was already talking about Chord Bar."

> "The fix seems obvious to me: When the tutorial suggested something you need to do exactly that, you can't push any other button or turn any other know, everything is greyed and blocked, once you did what you need to do according to the tutorial it forces you to hear 1 or 2 bars of that and then release you and you are free to mess with the instrument in whenever why you want, if it's a small change the sidekick could go like "huh that's itneresting, that might work just fine, music is all about trying new things" , and if you do something completely different it goes like "oh okay, you want to make your own stuff huh, you are ruled by rules I like it", things like that you know? reactions depending what the player does"

Earlier in the same playtest, on the chords written at the laptop before anything played them: "i press `Y` but nothing plays ... I can't hear the chords" (the lead reordered the recipe: the keys first, then the progression, then "try other roads"); and an idea: "we could add something like a `S` and `M` button to all instrument as a general rule and we cna say something like, "Solo the instrument to really hear what's doing", or "Mute the instrument to hear how it's the song without it"".

This replaces rule 4 ("the player is never locked") for a recipe that teaches: a step now has three beats.

- [ ] **Do it:** while a step asks for something, only what it asks for can be pressed or turned on the instruments; everything else is dimmed and does nothing (walking, looking, play and stop, leaving the instrument and putting the sidekick away stay free). The step is done when exactly what was asked is there.
- [ ] **Hear it:** then the player is held for a bar or two to listen, and the sidekick says what they are hearing.
- [ ] **It is yours:** then the instrument is free, and the sidekick reacts to how far the player goes from what the recipe wrote: a small change ("huh, that's interesting, that might work just fine"), something completely different ("oh okay, you want to make your own stuff"), and nothing at all. The next step comes when the player says so, never by a timer; and the recipe's own version of the step can be put back.
- [ ] The house recipe and the boom bap one rewritten for it; the steps of taste folded into "it is yours" where they were only that.
- [ ] MUTE and SOLO on every instrument, the same button pair everywhere, and the sidekick's tips that use them. Confirmed by the user the same day ("yes add the S and M buttons too"), after their idea: "we could add something like a `S` and `M` button to all instrument as a general rule and we cna say something like, "Solo the instrument to really hear what's doing", or "Mute the instrument to hear how it's the song without it"". In a recipe they are never locked.

## As built by package A

### In short

In the studio, in front of the table with the crate, stands a book stand with a sign, HOW TO, and on it a book for every recipe there is: "How to Make House Music" (fat, pink) and "Boom Bap in Five Steps" (thin, orange). Take one with F, open it with E: it leaves the hands, swings open over the player's head with light coming off its pages, the sidekick's dialogue box comes up ("Hi. I'm your sidekick. I know all of music and can't feel any of it. You do the feeling."), and the book shuts and flies back to its place. From then on the box says what to do next and why, a marker bobs over the instrument to go to, and at that instrument rings sit on the very parts to press. The game reads the studio's song and ticks a step the moment the song holds what it asks, whichever instrument made it so; the sidekick says something about how it went, and the next step comes up. Leave a step unfinished for your own thing and it says so once, kindly, puts that step aside and goes along.

### The names

In code a guided recipe is a **`Guide`** (the word "recipe" already means an alien's recipe, `AlienBreed`, and the song factory's recipes of presses), its files are in **`guides/`**, the code is `src/guide/`, and the game's node is `main.guides` (`Guides`). The player is told "recipe" and "book". The sidekick has no name yet: the box says SIDEKICK (`SidekickBox.speaker`).

| Class (`src/guide/`) | What it is |
|---|---|
| `Guide`, `GuideStep` | A recipe and one of its steps, as data read from a file; what is wrong with a file (`problems`) |
| `SongFacts` | The named checks, the readings of a song, what a fact is about, what is spare |
| `GuideLines` | The kinds of line the sidekick has, and the usual words for each |
| `GuideFollower` | Which step is on the table, what is done or put aside, how each step came true, drifting, the nudge |
| `GuideTalk` | What is said about it, in what order and for how long |
| `GuideVoice` | Who says it: the interface. `SidekickVoice` is today's (the box, the marker, the rings) |
| `SidekickBox`, `GuideMarker` | The dialogue box (and the rings) drawn over the game; the marker in the room |
| `GuideBooks`, `GuideBook`, `BookKinds`, `BookPool`, `BookStand`, `OpenBook` | The books as things, their looks, their pool, the stand, and the moment a book opens |
| `Guides` | The hook-up: `main.guides`. Keys, the command line, the silent party's tempo |

### The format (version 1)

A recipe is `guides/<id>.json`: plain data, no code. `Guide.library()` reads every file there, so a new file is a new recipe and a new book on the stand, with no other change. `Guide.problems` lists everything wrong with a file (an unknown field, fact, argument, track, gear or kind of line; a step with no way to be done), and a test reads every shipped file and wants none.

```json
{
  "format": 1,
  "title": "House loop",
  "book": "How to Make House Music",
  "genre": "house",
  "about": "From an empty song to a house loop: a beat, a bass, chords and a tune on top.",
  "order": 1,
  "lines": {
    "hello": ["Hi. I'm your sidekick. I know all of music and can't feel any of it. You do the feeling."],
    "done": ["A beat, a bass, chords, a tune: that's a house loop. You made it. I only read it out."]
  },
  "steps": [
    {
      "id": "kick",
      "title": "Four on the floor",
      "say": "Bottom row, KICK: light up pads 1, 5, 9 and 13.",
      "why": "A kick on every beat is the heartbeat of house. Feet lock onto it.",
      "nailed": ["Four on the floor. Technically that's house already."],
      "own_way": ["Four on the floor, your way. The floor doesn't mind."],
      "nudge": ["See the rings on the bottom row? The first pad of each group of four."],
      "at": "drums",
      "point": [
        {"gear": "drums", "hits": {"track": "kick", "steps": [0, 4, 8, 12]}},
        {"gear": "pot", "parts": ["style:1"]}
      ],
      "facts": [{"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}]
    },
    {
      "id": "swing",
      "kind": "taste",
      "title": "A little swing",
      "say": "Try the SWING knob, beside TEMPO. Stop where it feels right.",
      "why": "Swing drags the off-beats late, so the beat shuffles. How much is taste.",
      "at": "drums",
      "point": [{"gear": "drums", "parts": ["swing"]}],
      "watch": ["swing"]
    }
  ]
}
```

| Field | What it is |
|---|---|
| `format` | 1. Another number is a problem. |
| `title`, `book` | What the recipe is called, and what is printed on its book (the title, if left out). |
| `genre` | A word; it colours the book's cover (`BookKinds.COVERS`). |
| `about`, `order` | A line on what the player ends up with; where its book stands, lowest first. |
| `lines` | The sidekick's own words in this recipe for any kind of moment (below); each one line or a list of them. What is left out is said in the usual words (`GuideLines.DEFAULTS`). |
| `steps` | In order. |

A step:

| Field | What it is |
|---|---|
| `id` | Its name in its recipe (unique there). |
| `kind` | `structure` (the default: done when the song says so) or `taste` (the player's). |
| `title`, `say`, `why` | A few words; what to do and where; one line of why. A test holds `say` to 68 letters and `why` to 84: a row each in the box. |
| `nailed`, `own_way`, `nudge` | The sidekick's words for this step: done just as asked, done another way, a hint after a long silence. Optional. |
| `at` | The studio's gear to go to, by its name in `Studio`: `drums`, `pot`, `laptop`, `lug`, `chord_bar`, `crank`, `keyboard`. The marker floats over it. |
| `point` | What to ring, for each piece of gear the player may be at: `parts` (ids of its parts, numbered in order) and, for a drum machine, `hits` (a track and steps: the pads that still lack a hit are ringed; steps under 16 are wanted in every bar, 16 and up are steps of the pattern, so 31 is pad 16 of bar 2). |
| `facts` | Structure: every one of them has to hold. |
| `watch` | Taste: readings of the song (below); the step is done once one of them has changed and then been left alone for 3 s, or when the player says so (F2), or when they move on to other things. |

### The facts (`SongFacts`)

A fact is written `{"fact": NAME, ...}`. Tracks are named by id (`kick`, `open_hat`, `bass`...; `drums` is the eight drums), steps are steps of a bar (0 to 15: 0 is beat one, 4 beat two, 2 the "and" of one). A track shorter than the others goes round under them as it does in the song. Each fact answers how far along it is, 0 to 1 (three kicks of four: 0.75), which the box shows as a line that grows.

| Fact | Arguments | It holds when |
|---|---|---|
| `playing` | | the loop is running |
| `tempo_between` | `min`, `max` | the tempo is in that range |
| `param_between` | `param`, `min`, `max`, (`track`) | a knob of the song (`swing`, `tempo`, a parameter) or of a track (`duck` of the bass) is in that range |
| `scale_is` | `scales` | the song's scale is one of them |
| `hits_on` | `tracks`, `steps` | on each of those steps of every bar, one of the tracks has a note (a clap or a snare on two and four) |
| `loop_bars` | `tracks`, `at_least` | what those tracks play is at least so many bars long |
| `bars_vary` | `tracks` | a later bar is not a copy of the first, and still has at least half of its hits |
| `chords_change` | (`bars`, `different`) | the chords are at least so many bars (2) with at least so many different ones (2) |
| `plays_every_bar` | `tracks` | the tracks start a note in every bar of the loop |
| `roots_under_chords` | `tracks` | in every bar the tracks play the root of that bar's chord |
| `chords_every_bar` | `tracks`, (`notes`) | in every bar the tracks play at least so many different notes (3) |
| `notes_at_least` | `tracks`, `count`, (`different`) | the tracks have that many notes, of at least so many pitches |

Beside them: `SongFacts.spare(song, fact)` (how many notes there are beyond what a fact asks for: a fifth kick), `SongFacts.about(fact)` (what it is about, as readings), and the **readings**, numbers that change when one side of the song does: `tempo`, `swing`, `key`, `chords`, and of a track `notes:bass`, `sound:bass` (every knob but its place in the mix), `level:bass` (level, pan, mute, sends), `length:bass`. A taste step watches readings; the follower compares all of them before and after a change to see what the change was about.

**To add a fact:** a function in `SongFacts` that takes the song, the fact's arguments and whether the loop plays, and returns 0 to 1; and one line in `SongFacts._register()` (its name, what it asks, the arguments it needs and may take). Recipes can name it at once, `problems()` checks its arguments, and `tests/test_song_facts.gd` is where its test goes. If it is about something other than its tracks' notes, a line in `SongFacts.about`. The groove meter (`docs/groove-meter.md`) can ask the same facts: they read a `Song` and nothing else.

**To write a recipe:** copy `guides/boom-bap-beat.json`, change its words and facts, and run `tools/test.sh --only guide_follower` (it reads every recipe and says what is wrong, and holds the lines to the box's width). Its book is on the stand the next time the game starts, and `--guide=<file name>` starts in it.

### Following (`GuideFollower`)

- The step on the table is the first one still open. Every open step is read each time the song changes (`SongPlayer.revision`, looked at once a frame), so a step is done whichever instrument made it true, and whether or not it was its turn.
- **Done stays done.** Taking the fourth kick away again un-ticks nothing: experimenting is never punished. A new song in the studio (the laptop's red button, twice) starts the recipe over; what the new song already holds is ticked at once, without praise.
- How a step came true (`How`): `NAILED` (it was on the table, nothing more than was asked on the tracks it names, and at the step's own instrument), `OWN_WAY` (more than was asked, or at another instrument), `ALREADY` (before its turn), `CAME_ROUND` (after having been put aside), `TASTE` (a taste step left alone after a change), `SAID_SO` (the player said so, or moved on).
- **Drift.** A change to the song is sorted by the readings it touched. If it touched what the step on the table is about (its tracks' notes, the tempo for a tempo step), the player is on the step, right or wrong. If it touched something else it is a *stray* when the step on the table is partly done, or when it was progress on no step at all (doing a later step first is not drifting). Strays are counted in gestures: a pad pressed is one each, a knob dragged is one however long it takes. Two strays with the step partly done (four with it not begun) and the step is put aside (`Mark.ASIDE`), `drifted` is told, and the next open step comes up. Progress on the step forgets the strays, and nothing counts for a moment after a step comes up. A step put aside is still read: if it comes true later, it is enjoyed. The recipe ends when no step is open; with steps put aside it ends "your way".
- A taste step left for other things (two strays) is simply kept as it is.
- After 45 s in which nothing changed, once a step: `stuck`.

The numbers, at the top of `guide_follower.gd`: `DRIFT_STRAYS` 2, `DRIFT_STRAYS_COLD` 4, `DRIFT_GRACE` 1.5 s, `GESTURE_GAP` 0.6 s, `TASTE_SETTLE` 3 s, `NUDGE_AFTER` 45 s.

### The conversation (`GuideTalk`, `GuideLines`)

| Moment (the kind of line) | When it is said | Said as |
|---|---|---|
| `hello` | the recipe is opened for the first time | plain |
| `nailed` | a step done just as asked: the step's own line, or a usual one | praise (green, a tick in the avatar, a ring bursting from it) |
| `own_way` | a step done with more than was asked, or at another instrument | your way (blue, a wave) |
| `already` | a later step came true before its turn | praise |
| `came_round` | a step put aside came true after all | praise |
| `several` | more than one step came true at once (the Bop Pot's HOUSE) | praise |
| `drifted` | the first time a step is put aside: "Okay, I guess you want to make your own version. That's cool. That's what music is about." | drift (amber, a wave) |
| `drifted_again` | a later time, and only if 45 s have gone by since the last such line (`GuideTalk.DRIFT_QUIET`); otherwise nothing is said and it just goes along | drift |
| `taste`, `said_so` | a taste step settled; the player said F2, or moved on | your way |
| `nudge` | 45 s of nothing on a step, once: the step's own hint, or a usual one | hint (yellow, a question mark) |
| `back` | the recipe is picked up again | plain |
| `fresh` | the studio's song was started again, empty | plain |
| `done`, `done_own` | the last step; with steps put aside | goodbye (pink) |

A line about what happened is said first and stays 1.1 s and 0.03 s a letter once it is typed out (75 letters a second), then the step on the table follows; F2 reads on at once. At most two lines wait: praise that has been overtaken by the next thing is dropped, never read out late. A drift said in the same breath as a step coming true drops that step's praise. Lines of a kind are gone through in turn, so the same one is not said twice running. `{step}` in a line is the step's title, `{count}` how many steps came true.

### The voice: the box, the marker, the rings

- **The box** (`SidekickBox`, drawn in code in the game's flat look): a round avatar (an empty circle that breathes, swells with every letter it says, sends rings out while it speaks, and shows a tick, a wave or a question mark for the moment), SIDEKICK, the step's number and title ("2/15  FOUR ON THE FLOOR"), the keys (or, while the player is somewhere else, where the step is done: "AT THE DRUM MACHINE", in the marker's colour), a mark for every step of the recipe (filled green: done; a hollow amber ring: put aside; a white ring that fills: on the table), then what to do (bright) and why (softer), typed out; and along the bottom edge a line that grows with the step (three kicks of four: three quarters).
- **Where it sits** (`SidekickVoice.PLACES`), so that it covers nothing the hands are on: at the bottom on foot; under the hints at the Bop Pot, the Lug, the Chord Bar, the Crank and the keyboard (where the top of the picture is floor, or at the keyboard its screen's header); at the top right at the drum machine, over its cartridge slot and clear of its screen and knobs; and narrow, at the left, at the laptop, whose screen fills the top.
- **The marker** (`GuideMarker`): a glowing cone and ring bobbing 2 m over the instrument the step is at, gone while the player is at that instrument.
- **The rings**: on the parts of the step's pointer for the instrument the player is at (`Instrument.point_of(id)`, asked every frame), numbered when they go in order; on a drum machine, on the pads of the bar on show that still lack their hit, so they go out one by one as the kicks go in.

A character later is another `GuideVoice` (`open`, `speak(text, mood)`, `brief(step, number, total)`, `show_marks`, `is_speaking`, `hurry`, `close`): no recipe changes.

### The books

- **The stand** (`BookStand`) is a child of the studio at `Studio.BOOKS_AT` (2.75, 0, 18.75 in the studio's own space, in front of the table with the crate, its covers to the door), so it goes wherever a level puts the studio. Two ledges of four: eight recipes; a ninth is left off with a warning.
- **A book** (`GuideBook`) is a thing from a pool of its own (`BookPool`), grabbed, carried, dropped, thrown like any other. At home it is frozen in place, so nothing knocks it off.
- **Opening it**: E (the interact key) with the book in the hands, wherever the player is. `GuideBooks` hears the key before `Main` does, so it opens the book rather than focusing on the gear nearby. The moment is 2 s (`OpenBook`): up over the head, cover to the camera, open with light off its pages, shut, home.
- Opening the book of the recipe being followed closes it (the hint says "E  close the book"). Opening another book changes recipe. Opening one that was put away picks it up where it was (while the game runs: nothing is kept between runs, as the studio's song is not).
- H puts every book back on the stand (and keeps the player's progress).

### Controls

| Key or action | Where | What |
|---|---|---|
| F, at the stand | on foot | take a book (`grab`) |
| E with a book in the hands | on foot | open it: its recipe starts, is picked up, or (the one being followed) is put away |
| F3 (`guide_away`) | anywhere | put the recipe away; again: bring it back |
| F1 (`hide_ui`, the game's) | anywhere | everything drawn over the picture hidden and shown again: the box is the HUD's child, and the marker in the room goes with it; the recipe goes on |
| F2 (`guide_ok`) | anywhere | while the sidekick is saying something: read on. On a taste step: "sounds good", it is done. After the last line: close. |
| H | on foot | books back on the stand |
| `--guide=house-loop` | command line | the game starts in the studio with that recipe open; the launcher's "Guided recipe" line |

### The two recipes

**House loop** (`guides/house-loop.json`, 15 steps, 4 of them taste): play; four on the floor; the tempo to about 124; claps on two and four; open hats between the kicks; swing (taste); a second bar; a small change in it; four chords (the laptop's TOP FOUR); the bass (the Lug's OFFBEAT); its sound (taste); chords that jab (the Chord Bar's STAB and LAZY TWO); their colour (taste); a tune (the Crank, with REC); its shape (taste). The drums are done by hand on the drum machine, as in the user's own example; the Bop Pot's HOUSE makes five of the steps true at once, which counts. Played through by `tests/test_the_house_guide.gd` with real presses, it leaves a loop of four bars at 124 in C minor: rendered (`tools/render.sh --song .shots/tests/guide/house-loop.json`), to the ear the kick -34.6 dBA, clap -33.6, open hat -39.8, bass -35.7, keys -35.7, lead -29.7 (the Crank's music box comes in 5 dB over the rest), the mix -26.8 dBA with a peak of 0.78: nothing clips, nothing that should sound is silent. With the Chord Bar's own first sound (Dusty keys) the keys were 10 dB over everything, which is why the step asks for STAB.

**Boom bap beat** (`guides/boom-bap-beat.json`, 5 steps): slow down to about 90; kick on one and late before four; snare on two and four; hats on every other pad; swing (taste).

### The silent party takes the studio's tempo

The studio's song plays on the party's clock, at the party's tempo (iteration 7, package H), and the party plays from the start: silently, at the empty song's 100. So a tempo set in the studio is not heard, and a recipe that says "house is about 124" would tick the step and change nothing in the ears. While a recipe is followed, a party with nothing in it yet (one loop, every track empty) is given the studio's tempo (`Guides._keep_time`); a party with music in it keeps its own, as before, and with no recipe open nothing changes. It is the one thing the guide writes, and it writes it to the party, never to the studio's song.

### What it costs

Measured with `tools/shot.sh --frames 900 res://dev/guide_cost.tscn` (the house recipe open at the drum machine, the loop running, a ring on a pad, and the song changed six times a second), on a machine shared with two other agents (load about 7):

| What | A frame |
|---|---|
| Following and talking (`Guides._process`: the follower's look, the conversation, the tempo), with the song read six times a second | 0.06 ms |
| Finding where to point (`SidekickVoice`: the marker, the rings' places through the camera) | 0.04 ms |
| Drawing the box and the rings (the script's side; every other frame while it only breathes) | 0.19 ms |
| **All of it** | **about 0.3 ms** |
| Reading the song once (every reading of it and all fifteen steps' facts) | 0.32 ms, only in a frame in which the song changed; the dearest frame of following seen was 0.67 ms |

The song is read only when it has changed (`SongPlayer.revision`); a frame in which nothing changed compares three values. Most of the cost is the box drawing itself (rounded plates and smooth arcs, drawn anew): if it ever matters, it can be drawn into a texture and only the avatar redrawn. With no recipe open its nodes' `_process` return at once. Under a load of 35 the same run gave about 0.5 ms.

### Decisions the user might overturn

- **Done stays done**, and a new song starts the recipe over.
- **Drifting puts the step aside and moves on** to the next open one, rather than waiting on the step for ever; the recipe can so end with steps never done ("your way").
- **Two strays** with the step partly done (the user's example: three kicks, then the second snare); four when the step was not begun. A snare on two and four is also the backbeat step coming true: the drift is said, the backbeat is ticked without its own line.
- **Another instrument counts as "your own way"**, not as "nailed" (the Bop Pot instead of the grid, PLAY pressed at the Lug).
- **The drift line in full once a recipe**; later drifts get a short line at most every 45 s.
- **A taste step is done by leaving it alone for 3 s after a change**, by F2, or by moving on.
- **The book is opened with E while held, anywhere**, goes back to the stand by itself, and the same book closes the recipe. F3 puts the sidekick away and brings it back without walking to the stand.
- **F2 and F3**: every letter, digit and bracket is taken at one instrument or another. (It was F1 until `main` gave F1 to hiding the whole HUD.)
- **The book stand's place**, its sign (HOW TO), the books' looks and titles.
- **The house recipe's choices**: the drums by hand; tempo third, so that it is heard changing over the kicks; TOP FOUR, OFFBEAT, STAB with LAZY TWO, the Crank with REC; ranges (tempo 118 to 130, a tune of 8 notes).
- **The silent party takes the studio's tempo while a recipe is followed** (above). It would make sense always, not only with a recipe open: that is the game's rule to change (package H's), not the guide's.
- **`--guide=` puts the player inside the studio's door.**
- **Nothing is kept between runs** of the game.
- **No sound for a step landing**: the moment is seen (the tick, the ring, the colour), not heard.

### Edits outside the package's territory

- `src/main.gd`: `guides` made at the end of `_ready` (six lines), and `guides.hint_for(...)` round the hands' hint.
- `src/core/controls.gd`: two actions, `guide_ok` (F2) and `guide_away` (F3).
- `src/studio/studio.gd`: two constants, `BOOKS_AT` and `BOOKS_TURN`. No behaviour.
- `tools/launch.py`: the "Guided recipe" line, a preset, its self-test.
- New in `dev/`: `guide_cost.gd` and `.tscn` (the measurement), `guide_clip.input` (the clip's presses).
- The instructions (after their split into a file an area): `src/guide/CLAUDE.md` is new and holds this area's what exists, layout, commands and gotchas; the root `CLAUDE.md` has a line for `src/guide/` and one for `guides/` in its Layout and one in its index; `tools/CLAUDE.md` an entry for `--arg guide=` and the sidekick's keys and a pointer; `src/studio/CLAUDE.md` the book stand's place, the gotcha about the studio's tempo and a pointer; `dev/`, `src/props/`, `src/core/`, `src/ui/` and `tests/` a one-line pointer each.
- Nothing in `src/props/`, `src/gear/`, `src/room/`, `src/crowd/`, `src/music/` or `audio/`. The books' put-back hears the sandbox's H key itself rather than being called by `Sandbox`.

### The book stand as a piece of a level (not done)

Today the stand is the studio's, at a constant in the studio's own space, so it is wherever a level puts the studio (tested in the shady club). To make it a piece a level places: a kind `book_stand` in `src/level/kinds/` (a place and a turn, a sketch, a check that it stands inside the studio or names the room it is in), a fact in `LevelFacts` (`book_stands`, or a named place like the gear's), `Guides._ready` asking the level for it instead of `Studio.BOOKS_AT` (falling back to the studio's), and the shelf scene from `tools/level.sh kit`. A level could then leave it out, or stand one in the lobby.

### What nobody has verified

Nobody has played it by hand or heard it. Seen only in stills, a clip's frames and tests: whether the box reads well in motion (the typing, the pulse, the burst), whether the lines are funny or grating the tenth time, whether two strays is the right moment to speak, whether 3 s is the right pause for a taste step, whether the rings are easy to see over lit pads, and whether the book's moment feels like opening a book. The loop was judged by numbers and a spectrogram: whether it sounds like house is the user's to say. The steps at the keyboard were not looked at with a recipe step that points there (none does yet).
