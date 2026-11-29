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

Package B (the user's playtests of 2026-11-29) changed four of these for the recipes that ship: 3 and 4 (a recipe's steps are now done in a row and exactly as the book asks, with nothing locked; taste comes after the loop is built, as a list of things to try), 8 (no reactions to drifting: a press that is not the step's is said once, plainly, and nothing is put aside) and 6 (the words are plain instructions and facts for now; the user writes the real ones). Rule 2 holds more than before: nothing but the song moves a recipe on. See "B" below and "As built by package B".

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

### B. By the book, then yours (after the user's first playtest, 2026-11-29)

Built in four quick passes at the desk, the user playing each. What they said at each turn, and what came of it, in order. "As built by package B", at the end of this file, is what stands.

**1. Package A played.** The user got lost at the bass:

> "When I opened the bass instrument. I forgot what i was doing and start pression 1 2 3 2 1 4 etc and listening and the tutorial moved on to the next step assuming it was a taste call and not i just wast pu shing buttons, and know i was not sure what was the right groove for house, and the tutorial was already talking about Chord Bar."

> "The fix seems obvious to me: When the tutorial suggested something you need to do exactly that, you can't push any other button or turn any other know, everything is greyed and blocked, once you did what you need to do according to the tutorial it forces you to hear 1 or 2 bars of that and then release you and you are free to mess with the instrument in whenever why you want, if it's a small change the sidekick could go like "huh that's itneresting, that might work just fine, music is all about trying new things" , and if you do something completely different it goes like "oh okay, you want to make your own stuff huh, you are ruled by rules I like it", things like that you know? reactions depending what the player does"

Earlier in the same playtest, on the chords written at the laptop before anything played them: "i press `Y` but nothing plays ... I can't hear the chords" (the lead reordered the recipe: the keys first, then the progression, then "try other roads"); and an idea: "we could add something like a `S` and `M` button to all instrument as a general rule and we cna say something like, "Solo the instrument to really hear what's doing", or "Mute the instrument to hear how it's the song without it"".

And, the same playtest, at the Lug again:

> "I started messing with the LUG knob to make the bass rubber or growl etc and it feels like it understand all those changes like taste in the chords and oither instruments and the tutorial keep progressing in steps but i was just at the lug messing with the bass sound. We need a better loop of, do this, okay now tune it if you like it, or mess around whatever, okay exploration done now to the next step or isntrument you know"

(The cause, in package A's follower: every turn of a knob was a "stray" for the step on the table, two strays put that step aside and brought up the next, and it went on step after step; a taste step counted a change left alone for three seconds as done.)

**2. Three beats a step, tried and dropped.** The first pass built the user's fix as said: "do it" (only the parts the step asks for work, everything else dimmed and dead), "hear it" (held to listen for two bars), "it is yours" (free, two reactions by how far the song went from what the step wrote, F2 for the next step, F4 to put the step back). The user played it:

> "hmm I don't really like the new tutorial, it doesn't feel good or fun to use, the F2 to continue thing is awful but in general my idea too, the blocking grey stuff idk..."

> "or maybe the tutorial should be respected more, build the initial loop and leave it running exactly as the book said, and then encourage the player to give it taste, add stuff, remove, try different sounds, etc.."

So the lock, the dimming, the forced listening and the key to go on are gone, and a recipe has two parts: **by the book** (every step in a row, flowing by itself, each done only when exactly what the book asked is in the song; a press that is not the step's changes nothing in the recipe), then a turn, then **make it yours** (no steps: a list of things to try, any order, none required).

**3. Plain words.** On every line the sidekick said:

> "let's make the text much much simpler, it has this awful AI generic writing style, I prefer a very basic just instruction text, and in a next stage I'll go one by one and give my take and my humour, and my jokes ... I can just give you a text file like, the tutorial should be exactly as this"

So every line is a plain instruction or a plain fact, with no voice, no jokes and no praise variants; the user writes the real lines later, from a text file of each recipe's words (`tools/guide_text.py`).

**4. But keep the facts.**

> "yea we should keep facts and cool things like that that you know way more than me, also I can retrofit facts into jokes or story telling, so add all those music theory facts, we can later conver them to FACTS and the player if interested can go and read the actual music theory behind that"

So every step's why is one true, concrete fact, and every step and every thing to try carries a longer note of the theory behind it (`more`), kept as data and not shown yet.

**MUTE and SOLO**, the user's idea from the first playtest, confirmed the same day ("yes add the S and M buttons too"), were built beside the first pass and stayed as built.

- [x] **By the book:** the steps in a row, each done by itself when exactly what the book asked is in the song (OFFBEAT, not any bass; these four pads, not any kick), with no lock, no dimming, no key to go on and no timer; nothing is ever put aside; a press that is not the step's is said once a step ("Not this step.") and undoes nothing.
- [x] **The turn:** when the last step lands the loop stands as the book wrote it, and the sidekick says so.
- [x] **Make it yours:** a list of things to try in the box, each ticked the first time it is done, with its fact; the loop can be put back as built (F4); nothing ends it but putting the sidekick away.
- [x] Every line plain, a fact a step, a longer note of theory kept as data; a recipe's words out as a text file and back.
- [x] The house recipe and the boom bap one rewritten for it, and both played from the first step to the last with real presses.
- [x] MUTE and SOLO on every instrument, the same pair everywhere: in the studio the part the instrument plays, on the stage its strip. Two of the things to try.

Not in it: the sidekick's real lines (the user's, from the text files); the facts shown anywhere in the game (the `more` notes are data only); a recipe that ends, or a second loop built on the first.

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

## As built by package B

Where this differs from "As built by package A" above, this is what stands. Package A's way of following (steps in any order, taste steps, drifting) is still in the code for a recipe that wants it (`"strict": false`); neither shipped recipe does.

### In short

A recipe has two parts. **By the book:** the sidekick asks for one thing, the player does exactly that, the game sees it at once, says so in a plain line and asks the next thing; and so on to the last step, with no key pressed and nothing locked. A step is done only when exactly what the book asked is in the song, so the loop that stands at the end is the book's. Pressing something else changes nothing in the recipe: the step stays on the table, the rings stay on what is asked, and once a step the box says "Not this step.". **Then the turn:** "The loop is built. Now change anything you like." **Then it is the player's:** the box becomes a short list of things to try (swing, the bass's sound, the chord's colour, other chords, a drum hit, the Crank's shape, SOLO, MUTE), each ticked the first time it is done and answered with one fact. F4 puts the loop back as it was built. Nothing ends it but putting the sidekick away. Every instrument has a MUTE and a SOLO button beside its red one.

### What was added, changed and taken out

| Class | What |
|---|---|
| `Guide` | `strict`, and `tries`: the things to try (`Guide.Try`: `id`, `label`, `fact`, `more`, `watch` or `did`, `at`) |
| `GuideStep` | `settle`, `more`. The pointer's `keys` and the three beats' fields are gone |
| `SongFacts` | five exact facts, and the reading `colour:<track>` |
| `GuideFollower` | the strict way of following: `yours`, `tried_marks`, `snapshot`, `turned`, `tried`, `strayed`, `was_put_back`, `did`, `put_back`, `handed`, `skip` |
| `GuideSnapshot` | new: the song as it stood at the turn, and putting it back |
| `GuideTalk`, `GuideLines` | the turn, a thing tried, "Not this step.", the list; every usual line plain |
| `GuideVoice`, `SidekickVoice`, `SidekickBox` | `offer` (the list), `show_list`, `listed`, `right_edge` |
| `Guides` | F4, the gear's deeds (`_watch_gear`), the god mode panel's entries, `--guide-part=2` |
| `GearMix` (`src/gear/`) | new: the MUTE and SOLO pair. `Instrument.mix` |

Taken out with the three beats: the lock (`GearLock`, the gate in `Instrument`), the dim sheet (`GuideDim`), the listening count, the two reactions and their measure of "how far".

### The format: what B added

Still format 1. A recipe:

| Field | What it is |
|---|---|
| `strict` | `true`: by the book, then yours (below). Left out or `false`: package A's way. |
| `tries` | A strict recipe's things to try once its loop is built, in the order they are listed. |
| `lines.hold_on` | Said once a step when something is changed that the step is not about. |
| `lines.turn` | Said when the last step lands: every line of it, in order. |
| `lines.yours` | The line over the list of things to try (shown on foot). |
| `lines.put_back` | Said when the loop is put back as built. |

A step:

| Field | What it is |
|---|---|
| `settle` | Seconds the song has to be left alone, with the step's facts holding, before it is done: 0.3 if left out (a knob still being turned); 0.8 for the Crank, which writes a beat at a time while its key is held. |
| `more` | The theory behind the step at more length: three to six plain sentences. Data only: not shown in the game yet. |

A thing to try:

| Field | What it is |
|---|---|
| `id`, `label` | Its name in the recipe; the few words the list shows (34 letters: a column of the box). |
| `fact` | One plain fact, said the first time it is done (130 letters: two rows). |
| `more` | The theory at more length, as a step's. |
| `watch` | Readings of the song: one of them changing is it (`swing`, `sound:bass`, `colour:keys`, `chords`, `notes:kick`...). |
| `did` | Or something the studio's gear says: `solo` or `mute` (an instrument's pair going on), `crank` (the Crank's SHAPE or RATE moved). One of `watch` and `did`. |
| `at` | The gear it is done at, if not anywhere: at an instrument the list shows only what can be done there. |

`Guide.problems` knows all of it (a thing to try with neither `watch` nor `did`, an unknown deed, gear the studio has not, things to try in a recipe that is not strict).

### The exact facts

| Fact | Arguments | It holds when |
|---|---|---|
| `note_at` | `tracks`, `steps` | on each of those steps of the pattern (0 to 63: 31 is pad 16 of bar 2), one of the tracks has a note |
| `chords_are` | `chords` | the chords are exactly these degrees |
| `groove_is` | `track`, `groove` | the track plays that groove of the Lug's (`LugGrooves.which`: HOLD, BOUNCE, WALK, OFFBEAT) |
| `rhythm_is` | `track`, `rhythm` | the track's part has its hits where that rhythm of the Chord Bar's has them (HOLD, PULSE, STABS, LAZY TWO, ROLL) |
| `patch_is` | `track`, `patch` | the track has the sound of that name |

The older facts are as loose or as exact as their arguments: the shipped steps name one track where package A named two (a clap, not "a clap or a snare") and the tempo they mean (120 to 128, the range the step's fact gives). A rhythm is where the hits fall, whoever wrote them: the Chord Bar's STABS and the Lug's OFFBEAT are on the same steps, and `rhythm_is` says so.

The reading `colour:<track>` is the colour of the chords a track's part plays (`ChordPart.colour`), 0 for a track that follows none: another rhythm or other chords do not move it.

### Following a strict recipe

- **By the book.** The step on the table is the first one open. Every open step is read each time the song changes. The one on the table is done once its facts hold and the song has been left alone for its `settle` (said as `nailed`); a later one whose facts hold is done at once, ahead of its turn (`already`: "Bass: already done."). Done stays done. Nothing is put aside, and no timer, key or stray ever moves a step: a knob turned twenty times at the Lug while another step is open leaves every step where it was.
- **A press that is not the step's.** A change to the song that touches nothing the step on the table is about and gets no step anywhere is told once a step (`strayed`, the line `hold_on`), not in the first second and a half after the step came up. Fumbling on the step's own row, or getting somewhere on a later step, is not it. Nothing is undone: what was pressed stays in the song, and so is part of the loop as built.
- **The turn.** When no step is open the recipe turns (`turned`, `yours`): the song is kept as it stands (`snapshot`, a copy), the lines of `turn` are said, and the list comes up. It does not end (`is_over()` stays false, `finished` is never told).
- **Yours.** A thing to try is ticked the first time one of its readings changes, or its deed is done (`Guides._watch_gear` tells the follower: `did`). Each once. A new song in the studio starts the recipe over from its first step, the list with it.
- **Back as built** (`put_back`, F4): the key and the chords at once, every track of the first set (notes, the part it follows, sound, length) with the tempo and the swing by one handover on the next bar line (at once while the loop is stopped). The parts that followed the chords follow them again. This is the one place the guide writes the song, and it goes through the song player. Nothing is ticked by it: from the asking until the handover has landed and its change has been read, changes tick nothing (`Guides` passes `handed_over` on: `handed`).
- **Skipping** (`skip`): the step on the table left as it is, the next one up. For a step whose check cannot come true; not shown in the box.

### The conversation

| Moment | When | Words (usual) |
|---|---|---|
| `nailed` | a step done: the step's own line | "Done." |
| `already` | a later step done ahead of its turn | "{step}: already done." |
| `hold_on` | once a step: something else was changed | "Not this step." |
| `turn` | the last step landed | "The loop is built. Now change anything you like." |
| a thing tried | its `fact`; of several in a row only the last still waits | |
| `put_back` | F4 | "The loop is back as built." |
| `nudge` | 45 s of nothing on a step, once | "The rings show where to press." |

A line stays as long as package A's did, then the next instruction follows by itself. F2 reads on past a line being said and does nothing else.

### The box

- **A step:** as package A's (the title row, the instruction, the fact, the rings), with "F3  put away" or where to go in the small print.
- **The list:** the title "MAKE IT YOURS" with how many are done ("2/8"), "F4  back as built", and the things to try, a small ring each that fills green when done. On foot all of them in two columns under the line "Things to try, in any order:". **At an instrument only what can be done there** (a thing's `at`), with no line over it: two rows at most, so the box is no higher than a step's, which was placed to cover nothing the hands are on. At the drum machine: swing, a drum hit, SOLO, MUTE; at the laptop: other chords.
- **Beside the god mode panel:** on foot, with the panel up at the right, the box keeps to the left of it (`SidekickBox.right_edge`).

### MUTE and SOLO (`GearMix`)

Two small buttons beside every instrument's red button, lit while on, pressed with the pointer (no key is free on every instrument). `Instrument.add_part` makes the pair when the red button is put on, so an instrument needs no line of its own; the studio's laptop, which plays no part, has none. Where the pair goes from the red button is `GearMix.places_for`: one over the other at its right (the drum machines, the Chord Bar), at its left (the Crank, the Lug), side by side over it (the Bop Pot, whose wing is narrow), and past the KNOBS pager on the keyboards (the only free spot near it).

- **In the studio** they mute and solo, in the studio's own song (`SongPlayer.set_mute`, `set_solo`), the part the instrument plays: the Lug the bass, the Chord Bar the keys, the Crank the lead, the keyboard the track it is on, the drum machine and the Bop Pot the eight drums as one (their pairs show the same). A drum machine's own M and S for one voice are another thing: one drum let back in and the instrument is no longer muted.
- **On the stage** they are the instrument's strip (`Music.set_stage_mute`, `set_stage_solo`), so the laptop's DAW and the buttons say the same and each can undo the other. The song's own mutes are not touched.

### Controls

| Key or action | Where | What |
|---|---|---|
| F2 (`guide_ok`) | anywhere | read on past what the sidekick is saying. Nothing else: it never moves a recipe on. |
| F3 (`guide_away`) | anywhere | the sidekick away; again: back, where it was |
| F4 (`guide_back`) | anywhere, once the loop is built | the loop back as built |
| Shift+F2 | anywhere | skip the step on the table (hidden) |
| the god mode panel, MUSIC, "Guided recipe" | on foot | `guide.recipe` (follow one by name, or none), `guide.away`, `guide.skip`, `guide.back` |
| `--guide=house-loop --guide-part=2` | command line | start at the turn, every step skipped, the song empty: for looking at the list |

### The two recipes

**House loop** (`guides/house-loop.json`), eleven steps: play; KICK pads 1, 5, 9, 13; the tempo to about 124 (120 to 128); CLAP pads 5 and 13; OPEN HAT pads 3, 7, 11, 15; LENGTH then BAR 2; BAR 2 and CLAP pad 16; the Chord Bar's STAB and LAZY TWO; the laptop's TOP FOUR (i, VI, iv, VII in minor); the Lug's OFFBEAT; the Crank with REC for a lap of the chords. Eight things to try: swing, the Lug's big knob, the chord's colour, other chords (U I O P), a drum hit added or removed, the Crank's SHAPE or RATE, SOLO an instrument, MUTE an instrument. Played through by `tests/test_the_house_guide.gd` it leaves the same loop as package A's: four bars at 124 in C minor.

**Boom bap beat** (`guides/boom-bap-beat.json`, its book now "Boom Bap in Four Steps"): the tempo to about 90 (85 to 95); KICK pads 1 and 11; SNARE pads 5 and 13; HAT on every second pad. Four things to try: swing, a drum hit, SOLO, MUTE.

### The words, and where each lives

Every line is plain: an instruction ("KICK row (bottom): pads 1, 5, 9, 13."), one fact ("A kick on every beat is called four on the floor."), what is now there ("Kick on every beat."). The user writes the real ones.

In `guides/<recipe>.json`: `lines.hello`, `lines.hold_on`, `lines.turn`, `lines.yours`, `lines.put_back`; a step's `title`, `say` (68 letters), `why` (84), `nailed`, `nudge`, `more`; a thing to try's `label` (34), `fact` (130), `more`. The usual words for a moment a recipe has no line for: `GuideLines.DEFAULTS` in `src/guide/guide_lines.gd`. Three strings in code: `SidekickVoice.YOURS_TITLE`, `KEYS_YOURS`, `KEYS_STEP`.

**`tools/guide_text.py dump house-loop`** writes `guides/house-loop.txt`: the recipe's lines, then a block a step (`title`, `say`, `why`, `done`, `hint`, `more`) and a block a thing to try (`label`, `fact`, `more`). **`tools/guide_text.py load house-loop`** reads it back into the JSON: a line left empty stays as it was, a dash takes a line away, ` | ` between words makes several lines. It writes words only (no step can be added or moved there) and stops, changing nothing, at a heading or a label it does not know. Both recipes' text files are in the repository beside them.

### The facts in the words

Checked against this game's code and corrected where needed:

- **LENGTH, then BAR 2:** a pattern made longer whose new stretch is empty is filled by repeating what it had (`BarPager`, `SongPlayer.set_track_length` with `repeat`): bar 2 is a copy of bar 1, as the step says.
- **The Lug's OFFBEAT** plays the root of the bar's chord on steps 3, 7, 11 and 15 of 16 (`LugGrooves.HITS`), each two steps long: every off-beat, between the kicks on 1, 5, 9, 13. The step's words say exactly that now.
- **Swing** in the engine delays every second sixteenth (`engine.rs`, `swing_delay`: odd steps), by up to a third of a step at full swing, "the last triplet of the pair". The words said "often given as a percentage, where 50% means no swing", which is another convention than this game's knob (0% is even): changed to what the knob does.
- **TOP FOUR** is degrees 0, 5, 3, 6 in minor (`ChordBook`): i, VI, iv, VII.

Not verified by anything but general knowledge (music theory and history, written with "usually" and "often" where it is a convention): house's tempo range and that it grew out of disco; that four on the floor is the basic rhythm of disco, house and techno; hip hop "usually slower", drum and bass "usually around 160 to 180"; boom bap "associated with East Coast hip hop of the late 1980s and the 1990s", "usually around 85 to 95 BPM", its name imitating kick and snare; the backbeat "in most rock, pop, funk and dance music"; the open hat on the off-beat as "one of the most recognisable sounds of house"; chord stabs "often" in house; roman numerals for chords; minor keys "common in house" and "usually heard as darker"; sidechain compression as the other common tool for kick and bass; arpeggiators; timbre, oscillators and filters; seventh and ninth chords "common in jazz, soul and deep house"; syncopation; fills; solo and mute in arranging. And one thing about this game's gear that was not checked: that the Chord Bar's LAZY TWO leaves the space the keys' step speaks of (its hits were not read).

### Decisions the user might overturn

- **A later step done early ticks itself**, said as "{step}: already done." (the lead left it to this package: it did not look confusing in the tests; nobody has tried it by hand).
- **"Not this step." once a step**, and not for a change that gets somewhere on a later step.
- **What was pressed off-recipe stays in the song**, so it is part of the loop as built.
- **A thing tried is answered with its one fact** (the lead allowed "Tried." or nothing). An empty `fact` says nothing.
- **At an instrument the list shows only what is done there.** The other ways to keep the box off the instruments were a smaller list of everything or moving the box.
- **SOLO and MUTE in the list mean the new pair**, not the drum machine's M and S for one voice; and the Crank's item ticks when SHAPE or RATE moves, before anything is cranked.
- **The tempo step takes 120 to 128**, the range its fact gives (122 to 126 was a few pixels of the knob's travel).
- **A strict recipe never ends**: opened again it is where it was, list and ticks. A new song in the studio (the laptop's red button, twice) starts it over.
- **Package A's loose way is kept** in the code, unused by the shipped recipes.
- **`"strict"`** still names the mode in the file, though it locks nothing.
- **The pair's places**, and that the keyboards' is not right beside the red button.
- **F4 puts the whole song back**, not only what was changed last.
- **F4 from outside the studio** lands when the studio's song is heard again (it rests while the player is out in the hall).

### Tests

- `tests/test_the_house_guide.gd`: the book taken and opened, the eleven steps with real presses in order with no "Not this step." and no key, the turn, each of the eight things ticking for what its label says and for nothing else, F4 twice (in between: it ticks nothing; at the end: the bass, the keys and the lead still follow the chords, proved by changing a chord); a knob turned twenty times at the Lug, then grooves 1, 2, 3, 2, 1 and 4, moving no step; the recipe left, picked up, started over.
- `tests/test_the_sidekick.gd`: the books; a step done as asked; the user's three kicks and snares (said once, nothing put aside, nothing undone); the boom bap recipe from its book to its list, the drum machine's own M and S not counting, F4, F3; the box's place and the list's contents and height at each of the seven instruments; the marker; F2 a dozen times moving nothing; the god mode panel (the box clear of it, F2, F3, F4 with it up, its four entries); the silent party's tempo; the shady club.
- `tests/test_guide_follower.gd`: the shipped files (clean, strict, the budgets of every line and label, a fact and a note for every step and thing); the strict way on songs in code (landing after the settle, a longer settle, nothing put aside, the one stray a step, a later step early, the turn, the ticks, a new song, skipping); the conversation; package A's loose way as before.
- `tests/test_song_facts.gd`: the five exact facts and the colour reading. `tests/test_mute_and_solo.gd`: the pair on every instrument (in the picture, under the pointer, by the red button), the studio's parts, the stage's strips and the DAW. `tests/test_guide_text.gd`: the script run for real on copies of both recipes: out and back unchanged, words changed in the text ending up in the recipe, a wrong text changing nothing.

### The clip

`.shots/clips/guided-house.mp4` (70 s; its command is in `src/guide/CLAUDE.md`, its presses `dev/guide_clip.input`): the house recipe at the drum machine from "press play" through the eleven steps, each landing by itself with its line, the instruments changed between steps as E in front of each would; the turn at the Crank; then the Crank's shape, the Lug's knob, SOLO on and off, the swing, and F4 at the drum machine.

### Edits outside the package's territory

- `src/gear/instrument.gd`: the variable `mix`, one line where the red button is put on and two where a press is handed on. `src/gear/gear_mix.gd` is new. No instrument's own file was touched.
- `src/core/controls.gd`: one action, `guide_back` (F4).
- `tools/guide_text.py` (new), and a line in `tools/CLAUDE.md`; `dev/guide_clip.input` rewritten.
- Nothing in `src/god/`, `src/main.gd`, `src/ui/` or `src/props/`: the god mode panel's entries are the guide's own (`Guides.god_entries`), and the box finds the panel through the game (`Guides._panel_edge`). The panel's own list of sections (`GodMode.CONTENTS`) does not name "Guided recipe", so it comes last on the MUSIC page.
- The instructions: `src/guide/CLAUDE.md` rewritten; `src/gear/CLAUDE.md` (the pair: what exists, layout, a gotcha); `src/core/`, `tools/` and `dev/` a line each.

### What it costs

`tools/shot.sh --frames 900 res://dev/guide_cost.tscn`, as package A measured it (the house recipe open at the drum machine, the loop running, the song changed six times a second), on a machine shared with other agents: following and talking 0.12 ms a frame (0.06 before; the same machine was not as loaded then, and by the book only the exact facts are new there), finding where to point 0.06 ms, drawing the box 0.11 ms: about 0.3 ms in all, as before. Reading the song once, all eleven steps' facts and every reading, 0.24 ms, in a frame in which the song changed; the dearest frame of following seen was 0.56 ms. Once the loop is built the studio's seven instruments are asked each frame whether their MUTE or SOLO is on and the Crank where its levers stand (`Guides._watch_gear`): not measured apart, a few hundredths of a millisecond by its size. The pair itself is two buttons an instrument, lit once a frame.

### What nobody has verified

Nobody has played this form of it by hand. The user played the three beats and package A; the two parts, the plain words, the list and the pair's final places were seen only in tests, stills and a clip's frames. Whether the flow feels right at the speed of a hand (a step's line stays about two seconds before the next instruction), whether "Not this step." helps or nags, whether the list at an instrument is missed when it shows three things of eight, whether the pair is found at a glance on the keyboards and the Bop Pot, and whether every fact reads true to somebody who knows the music: the user's to say.
