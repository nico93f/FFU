# Desk mode: tuning the game while it runs

For when you are at the desk and want to change how something feels and see it at once: how often a guest glances at you, how big the great dancers move, how dark the bodies go in the club, how fast you walk. No restart, no waiting.

## Start the game with tuning on

```
tools/play.sh --tune
```

or, in `tools/launch.py`, set **Live tuning** to `on` (or pick the preset "At the desk: live tuning" with Tab).

In the bottom right corner you see a small line, `TUNING  F5 read tuning.ini again  F6 crowd again  0 tuned`. That is how you know it is on. Without `--tune` the game never looks at the file: tests, screenshots, clips and benchmarks never do either.

## The file

It is `tuning.ini`, in the project's folder (next to `project.godot`). The first time you start with `--tune` and there is none, the game writes it for you: every number that can be tuned, at its default, with the explanation from the code above it. Git ignores it, so it is yours.

It looks like this:

```ini
[Gaze]
# How long a glance holds, and how long before the next may come, seconds.
GLANCE_FOR = 0.3, 1                     # default 0.3, 1
GLANCE_AGAIN = 20, 45                   # default 20, 45

[Player]
WALK_PACE = 4.2                         # default 4.2
```

- `[Gaze]` is a group: the numbers of one part of the game (here, where the guests look).
- `NAME = value`: change the value, save the file. Within a second the game uses it and the corner says what changed: `Gaze GLANCE_AGAIN 20, 45 -> 2, 5`.
- Two numbers (`0.3, 1`) are usually a range: the least and the most. Four numbers are four of something (the comment above says what).
- Lists of moves are written as names and how many times each is in the bag: `skills = PLAIN 11, GOOD 6, GREAT 3`. Write `GREAT 1` and everybody is a great dancer.
- `# default ...` at the end of a line is what the code has. To go back to it, write it again, or delete the line: a number the file does not mention is its default. Delete the whole file and everything is back to normal.
- A typo is never a crash. A line the game cannot use shows in orange in the corner (and in the terminal) with its line number and why: `line 12: Gaze has no number called GLANCE_RATTE`, `line 14: Gaze GLANCE_FOR wants two numbers, and fast is not a number`. The rest of the file is used.

## The keys

| Key | What it does |
| --- | --- |
| F5 | Read the file again now (it is read by itself when you save, a few times a second). |
| F6 | Make the crowd again: the same guests, from the same seed, with the numbers as they are now. |
| F1 | Hide everything drawn over the game, the tuning corner too (and show it again). |

## What there is to turn

| Group | What it is | Numbers |
| --- | --- | --- |
| `Gaze` | Where a guest's eyes go: glances at you (how often, how long), a look after a bump, friends, the stand, the lights, the stars | 52 |
| `DanceStyle` | How big, how crisp and how far each kind of dancer moves (plain, good, great, star) | 3 lists |
| `DanceRanges` | What a random dance is drawn from: who listens to what, the share of plain, good and great dancers, the bags of moves, sizes | 43 |
| `GuestFloor` | Where the guests stand: the front rows, rings of friends, the crowds round the star platforms, the lobby's groups, how far a packed guest steps aside | 26 |
| `StarSpots` | Catching a guest you throw onto a star spot (the aim, the pull), and the stars | 19 |
| `ClubLook` | The dark club: how much light is left on bodies, things, the floor, the neon and the ceiling strips, and how the show warms up with the music (the dimmer itself is on `[` and `]`) | 25 |
| `show` | The show's lights by name: `edge` is the edge of light on bodies, `movers` the moving spots, `fan` the beams from the truss, `washes`, `blinders`, `follow` (the light on you) | 21 |
| `Grabber` | Your hands: reach, the lift over your head, throwing and kicking | 30 |
| `Player` | Walking, jumping, pushing, being knocked along, floating | 24 |
| `CameraRig` | The camera behind you: how far, how high, how it follows | 24 |

`tools/tune.sh list` prints every one of them with its default.

### Some need the crowd made again

Most numbers are used the moment they change. A few only matter when the crowd is made: where the guests stand (`GuestFloor`), how their dances are drawn (`DanceRanges`), and the dancers' sizes (`DanceStyle`: the ones near you would change at once, the far ones keep what they had). Saving a change to one of those makes the crowd again by itself, and the corner says `THE CROWD WAS MADE AGAIN (the same guests)`. It is the same guests from the same seed, standing and dancing by the new numbers; anybody you had thrown, made a star or dropped in is back where they started.

## The same numbers as sliders

Every number of the file is also a slider in the god mode panel: **Tab** while playing, then the **TUNE** page (or `/` and part of a name: `/glance`). You need no `--tune` for that. Each group is folded away until you click its heading; the small tick on a slider's track is the code's default, a changed number is marked orange, and Backspace (or a right click) puts it back. The numbers that need the crowd made again make it again when you let go of the slider.

- With `--tune` on as well, the file and the sliders set the same numbers and the last one to speak wins: a slider holds until you save the file again (or press F5).
- **KEEP** (top of the TUNE page) writes every number that is not its default to `tuning.ini` (your old file is kept as `tuning.ini.bak`). That is how something found with a slider gets to an agent: KEEP, then "When you like it" below.
- Without `--tune` the numbers go back to the code's when you close the game, unless you KEEP them.

## When you like it

Tell the agent you are working with. It runs

```
tools/tune.sh diff
```

which prints what your file changes, file by file, written the way the code writes it:

```
src/crowd/gaze.gd  [Gaze]
  GLANCE_AGAIN: Vector2(20.0, 45.0) -> Vector2(2.0, 5.0)
src/player/player.gd  [Player]
  WALK_PACE: 4.2 -> 6.0   (bake it into WALK_SPEED)
```

and puts those into the code as the new defaults (the show's lights go into the level's file, `levels/playground.json`). Then you can delete the lines from your file, or start a fresh one with `tools/tune.sh new` (your old one is kept as `tuning.ini.bak`).

## For agents

- `tools/quick.sh`: the "does it still start" check after a quick change, in about ten seconds: formats and lints what changed, loads every script and scene, starts the game headless for three seconds. No tests: the full `tools/check.sh` still comes before a merge.
- A number becomes tunable by turning its `const` into a `static var` where it stands (see `Tunables` in `src/core/tunables.gd`, the list of groups); `src/core/CLAUDE.md` has the details.
