# The alien lab

Asked for by the user on 2026-11-26, to be built alongside the end of iteration 4. A tool for the user, not part of the game: a place to make aliens by hand and to make generators of aliens.

## What the user said

"The alien sandbox, a place where I can make all kinds of aliens playing with all the parameters, and build recipes for funny guys, like special ranges to get semi random results that follow a recipe so I can generate a bunch of 'tiny guys with long arms', 'gigantic guys with 1 eye', whatever. This first iteration will have everything I need to build aliens with all the parameters they currently have. When we focus on the alien models and animations this sandbox or lab needs to grow with it to support all the new stuff and changes, and I can constantly come here and make aliens, and make recipes like: I like this one, let's make a generator that makes things similar to this with tiny variations, and I can define those variations."

## Words

The user says "recipe" for a generator: a set of ranges that gives a kind of alien ("tiny guys with long arms"). The kit's code already uses `CreatureRecipe` for one single creature. In the lab's interface, use the user's words: an **alien** is one creature, a **recipe** is a generator. In code, choose names that cannot be confused and write down which is which.

## What it has to do

- [x] **Make an alien by hand.** One alien on show, and a control for every parameter the kit has today: body segments and their shapes and sizes, legs, arms, eyes and their layout, extras, colours, how it carries itself. Changing a control changes the alien at once.
- [x] **See it alive.** Turn it around, look close and from afar, and see it stand, walk, and dance to music (a song playing, with a choice of dance or a random one), since that is how it will be seen in the game.
- [x] **Recipes: generators with ranges.** For each parameter a recipe says what is allowed: one fixed value, a range between two values, or a set of choices. "Tiny guys with long arms" is a recipe where height is small, arm length is large and everything else is left wide open.
- [x] **Roll.** From a recipe, make a new random alien, and a whole sheet of them at once (a dozen or more side by side) to see what the recipe really produces. Pick one from the sheet to look at it alone or keep it.
- [x] **"I like this one."** From any alien, make a recipe that produces things similar to it: every parameter close to this alien's value. The user defines the variations: one overall amount, and per parameter (lock this, vary that a little, leave that one completely free).
- [x] **Keep them.** Save and load recipes and single aliens as named files in the repository (plain text, like songs and patches), so they can be used by the game later and survive changes to the kit: a file written today must still load when the kit has gained parameters (the new ones fall back to defaults).
- [x] **Grow with the kit.** The lab's controls are built from the kit's own description of its parameters, not written by hand one by one. When someone adds a parameter to the kit, it must show up in the lab, in recipes and in files with no extra work, or with one obvious line.
- [x] **Use them.** One call makes an alien from a named recipe and a seed, for the game to use. Hooking recipes into the party's crowd comes after, once the room package has landed.

## How it is used

A scene of its own that the user opens with one command. Plain controls are right here (sliders, pickers, lists): this is a workshop tool for the user, not gear in the game. It must be comfortable to sit in for an hour: readable, no hunting for a parameter, undo for the last change, and a way back to "what the kit would have made" for a seed.

## Status

Built (see "As built"), on its own branch, waiting for the user to sit in it. Nobody has used it by hand yet.

## As built

The lab is `src/lab/` (its scene `src/lab/lab.tscn`), the kit's description of itself and the recipes are new files in `src/creature/` (and `src/crowd/dance_params.gd`), the saved things are in `aliens/`, and the command is `tools/lab.sh`.

### Words

| In the lab | In code | What it is |
|---|---|---|
| an alien | `AlienDesign` | One creature: every parameter by name (body and dance) and a seed. |
| a recipe | `AlienBreed` | A generator: a rule (`AlienRule`) for each parameter, and an overall variation. |
| | `CreatureRecipe` | The kit's own older word: one creature's body as a `Creature` builds it. `design.recipe()` makes one. |
| | `DanceStyle` | One alien's dance. `design.style()` makes one. |
| | `KitParam`, `KitParams` | One parameter described, and a described list. |
| | `CreatureParams`, `DanceParams`, `AlienParams` | The descriptions: the body's, the dance's, both. |

### Opening it

`tools/lab.sh` (for the user: a window with sound). It starts on a random alien of the kit's own maker, the song stopped, standing, in studio light. `tools/lab.sh --lab-seed=42` starts on the kit's alien 42, `--lab-recipe=giants-with-one-eye` with that recipe open. The window can be any size: the panel keeps its width and the stage takes the rest.

An agent looks with `tools/shot.sh res://src/lab/lab.tscn`, with `--arg lab-seed=N`, `lab-recipe=NAME`, `lab-alien=NAME`, `lab-page=recipe`, `lab-group=eyes`, `lab-view=walk|dance`, `lab-light=party`, `lab-sheet`, `lab-like`, `lab-song=NAME`, `lab-turn=DEGREES`, and drives it with `--input` by the ids listed at the top of `src/lab/lab.gd` (`tap=alien:legs=4`, `tap=alien:leg_length@0.8`, `tap=rule:arm_length=lots`, `tap=button=roll`, `key=S`, `tap=sheet:4`, `look=200x0`, `wheel=view*3`). Dancing needs `--realtime`.

### The screen

- **Left, the panel**, two pages: **Alien** (a control for every parameter of the alien on show) and **Recipe** (a rule for every parameter). Both are in the same eleven groups, two rows of buttons: Body, Legs, Arms, Eyes, Face, Extras, Colours, Manner (how it carries itself: bounce, floppy, pace, swagger, twitchy), Groove, Dance moves, Accent. Hover a parameter's name for a line about it.
- **Right, the stage**: the alien on a lit platform, with a pole marked every half metre behind it, and its name, seed, height and dance written underneath. Drag (either button) to turn round it, wheel to come close or go far.
- **Over the stage**: stand, walk (on the spot), dance; studio or party light; the song (a list of `songs/`) and play or stop; undo, redo, frame (back to the usual view).

### The alien's page

- At the top: its name, **save** and **open** (a list of the saved aliens); **kit seed** with **make** (the kit's own alien of that seed: the one the party has for it), **next** (the next seed) and **new dance** (another dance from the kit, the body kept).
- A number is a slider. The band behind it is where the kit's maker usually puts it; the number and its unit are written beside it (`x hips` means against the hips' width: sizes are given as the maker gives them, against other parts).
- A choice, a whole number with few values, or on and off, is a row of buttons: one click.
- A colour is a swatch and three sliders: hue (a rainbow), saturation ("colour") and brightness ("light").
- **Body**: how many segments (1 to 5; more copies the top one a little narrower, fewer takes the top ones away), the hips' width, then **segment** buttons for which segment is shown, and that segment's shape, width (against the one under it; not for the bottom one), height and depth (against its width), taper, how far it sinks in (not for the bottom one), colour and trousers.

Every change shows on the stage at once (the alien is rebuilt, at most once a frame).

### The recipe's page

- At the top: its name, **save**, **open** (a list of the recipes), **new** (an empty recipe, which is the kit); **variation** (0 to 1: how far "near" rules go); **like this one**, **centre here**, **roll**, **sheet**.
- Each parameter has a row of buttons for its rule, and the rule under them:
  - **free**: whatever the kit's maker makes (a parameter a recipe does not mention is free);
  - **lock**: one value, with a control like the alien's;
  - **little**, **some**, **lots**: near a value, by the variation times 0.4, 1 or 2.5. What that works out to is drawn as a range that cannot be dragged, with the alien on show marked on it in blue. A number stays within that share of the kit's usual range either side; a colour within a share of the hue wheel, saturation and brightness; a choice or on/off is kept most of the time and otherwise is another (the note says how often);
  - **range**: two handles (the alien's value marked), or for a colour a middle colour and how far hue, saturation and brightness may go from it;
  - **pick**: any of the buttons that are down (choices, whole numbers, how many segments).

  A new rule starts at the alien on show: a lock at its value, near it, a range around it, a pick of it.
- **Body**: the rule for how many segments, the hips, then **segment** buttons: **every** (rules for every segment) and 1 to 5 (a segment counted from the hips, which can have rules of its own; **as every** goes back to the rule for every segment). A note says which segments have rules of their own.
- **like this one** makes a new recipe around the alien on show: every parameter near (some) its value, each segment near its own, at the variation the slider shows. Then lock, free, a little or lots, one by one.
- **centre here** moves every rule to the alien on show and keeps its kind: a lock stays a lock at the new value, near stays near by as much, free stays free, a range or a pick becomes near (some). For "I like this one better" after a sheet, without losing the choices made.
- **roll** (R) puts a new alien from the recipe on the stage, from a new seed (written under it and kept with it).
- **sheet** (S) shows sixteen of them on four steps, like a class photo, spaced for the biggest, each with its seed and height on the step under it (the sheet is scaled to fit, so the heights say who is a giant); pointing at one rings it and writes its seed, height and dance underneath. Click one to look at it alone (it becomes the alien on show; S brings the same sheet back). R with the sheet showing rolls a new sheet. A change to the recipe while the sheet shows re-rolls the same seeds at once, so you see what the change did to those sixteen.

### Shortcuts

When no text box has the keyboard (click the stage to leave one):

| Key | |
|---|---|
| R | Roll an alien from the recipe; with the sheet showing, a new sheet |
| S | The sheet, or back from it |
| Ctrl+Z | Undo (a slider's whole drag is one step) |
| Ctrl+Shift+Z, Ctrl+Y | Redo |
| D | Dance, or stand (dancing starts the song) |
| W | Walk on the spot, or stand |
| Space | Start or stop the song |
| L | Party light, or studio light |
| K | The kit's alien of the next seed |
| F | The usual view |
| Tab | The other page |
| Ctrl+S | Save the alien or the recipe, whichever page is showing |
| Escape | Close a list, or the sheet |

### How a recipe makes an alien

`breed.roll(seed)`: the kit's maker makes its alien of that seed, then every parameter with a rule takes a value by its rule instead. So what a recipe leaves free is exactly what the kit would have made, with the kit's tastes (mostly two eyes, a tail now and then), and an empty recipe is the kit. Each parameter has dice of its own, from the seed and its name, so changing the rule for the arms changes nothing else about the aliens a seed gives (tested). After the rules, two things are mended: a free second colour, accent or eye white turns round the wheel as far as the colour it goes with (the skin, or the accent) was turned by its rule, so the colours still go together; and free eyes are made smaller (and closer, if that is free too) when the rules have crowded the face, as the maker does. A segment the maker did not make (a rule asked for more) is made as the kit would make one.

A recipe can say: one value; a range between two numbers; near a value by little, some or lots of the variation; a set of choices (for choices, whole numbers and how many segments); for a colour, near one, or within so far of one in hue, saturation and brightness. For the segments: how many, then rules for every segment, and rules of its own for any position from the hips.

It cannot say: weights (in a pick each choice comes up as often as any other), a chance ("a tail one time in three": a range from 0 gives a tail nearly always), anything that depends on another parameter ("big heads on short ones"), rules by role ("the head") rather than by position from the hips, or an overall size ("tiny" is narrow hips, short legs and low segments, as in the starter recipes).

### Dances

Covered like the body: `DanceParams` describes every field of `DanceStyle`, and recipes and files have them. Two are given as the maker makes them: `arms_pace` (the arms at double, the same or half the body's speed) and `offbeat` (on the "and"); the rest follows as in `DanceStyle.random` (the head keeps the body's time, a clap is always on two and four). A robot's poses are not a parameter: they come with the seed. Three names differ from the fields, because the body has fields of the same names: `arm_move` (`arms`), `head_move` (`head`), `accent_move` (`accent`).

### The starter recipes

In `aliens/recipes/`, each looked at in sheets of sixteen:

- **Tiny guys with long arms**: one or two segments on narrow hips, short legs, two or four arms of 0.9 to 1.5 m with big hands, which splay out on the floor.
- **Giants with one eye**: hips 0.85 to 1.15 m, long thick legs, two or three segments, one big eye; heavy, stomping or rocking every two or four beats.
- **Low crawlers with many legs**: six or eight short legs splayed wide, flat deep bodies, no arms, two to six eyes, in a row or on stalks.
- **Tall thin stalk eyes**: three or four tall narrow segments on long thin legs, two or three eyes on long stalks, a swagger.
- **Round bouncy ones**: balls only, one or two short legs, stubby arms or none, very springy and floppy; bounce, hop or pump, with jumps and spins.
- **Glowing ravers**: pink to purple, glowing, headphones on; listen to the hats or the kick, roof or wave or shake, bang or nod, sing along. Best in party light.

### Files

Plain JSON by parameter name, read with `FileAccess`. Numbers to five places, colours as `"#rrggbb"`, the kit's enums by name.

An alien, `aliens/singles/<name>.json`:

```json
{
	"kind": "alien",
	"name": "Blue stomper",
	"seed": 4242,
	"body": {
		"segments": [
			{"shape": "BALL", "step": 1.0, "tall": 0.64, "deep": 0.78, "taper": 0.43, "sink": 0.2, "paint": "SKIN", "split": 0.4},
			{"shape": "BALL", "step": 0.9, "tall": 1.1, "deep": 0.9, "taper": 0.0, "sink": 0.2, "paint": "SKIN", "split": 0.0}
		],
		"hips": 0.85,
		"legs": 2,
		"skin": "#7fe6e0"
	},
	"dance": {"ear": "SNARE", "groove": "ROCK", "groove_beats": 1.0}
}
```

(A saved one has every parameter; these are a few.) A recipe, `aliens/recipes/<name>.json`, has only the rules that are not free:

```json
{
	"kind": "recipe",
	"name": "Tiny guys with long arms",
	"variation": 0.25,
	"rules": {
		"segments": {"choices": [1, 2]},
		"hips": {"range": [0.2, 0.3]},
		"eyes": {"fixed": 1},
		"arm_length": {"near": 1.2, "spread": "lots"},
		"skin": {"range": "#ff40c0", "hue": 0.25, "saturation": 0.1, "brightness": 0.05},
		"accent": {"near": "#ffcc00", "spread": "little"},
		"groove": {"choices": ["BOUNCE", "HOP"]}
	},
	"every segment": {"tall": {"range": [0.8, 1.3]}},
	"segment": [{}, {"shape": {"fixed": "BALL"}}]
}
```

`"segment"` holds the rules of each position from the hips (the first entry is the hips). A file from an older kit loads: a parameter it does not name takes its default (what `CreatureRecipe.new()` or `DanceStyle.new()` has), a name the kit does not know is skipped, a value outside the limits is held inside them, and each of those is said in a printed line starting `aliens:` and in the loaded thing's `warnings` (the lab shows the first few). A recipe that names a parameter the kit has lost just loses that rule.

### How to add a parameter to the kit

1. The field on `CreatureRecipe` (or `DanceStyle`), with its default, and the build (`CreatureBuild`) or the animation reading it.
2. One line in `CreatureParams._describe()` (or `DanceParams._describe()`), in its group:

   ```gdscript
   shape.number(&"wobble", "wobble", 0.0, 2.0, "", "", "How much it wobbles.")
   ```

   The builders are `number`, `whole`, `pick` (an enum, written by name), `choose` (a few numbers, with words), `colour`, `switch`. Add `.via(read, write)` when the parameter is not the field as it is (a size against the hips). The default is read off `CreatureRecipe.new()`; the limits are what the lab's slider spans and what files are held inside. If the maker draws it, name its `CreatureRanges` entry in the line: the band on the slider and the test that the description and the maker agree come from that.
3. Nothing else: the lab has a control and a rule for it, recipes can rule it, files keep it, and old files load with its default. Two tests try every parameter at its limits (`test_every_parameter_goes_through_a_recipe_and_a_file_and_comes_back`, `test_every_parameter_at_its_limits_builds_a_creature_that_moves`).

A new value of an enum (a new nose, a new dance move) needs nothing: the lab's buttons are built from the enum.

### The maker, and seeds

`CreatureMaker` and `DanceStyle.random` were not made data-driven: they draw sizes against each other and fit eyes in an order that a description cannot follow without changing what seeds give. They are exactly as they were, and the description sits beside them. `tests/data/kit_seeds.txt` was recorded (and committed on its own) before any change: an md5 of `to_dict()` of the body and the dance for seeds 0 to 399 and five large ones. `test_the_kit_makes_from_every_seed_what_it_made_before_the_lab` compares them every run. Another test holds the description and the maker to agreeing: every entry of `CreatureRanges` and `DanceRanges` is named by a parameter (or listed in `NOT_PARAMETERS` with why: only the dance's `late`), the maker's ranges and bags are inside the parameters' limits, and what the maker makes for 300 seeds is inside them. And each of 300 seeds read through the description and written back is the same creature and dance.

### For the game

```gdscript
var design: AlienDesign = AlienFiles.make("tiny-guys-with-long-arms", 42)
var body: Creature = Creature.new(design.recipe())
body.add_motion(Dance.new(design.style(), body.recipe))
```

`AlienFiles.make(recipe_name, seed)` reads the recipe once and keeps it (`AlienFiles.forget()` reads again); the same name and seed give the same alien; a recipe that is not there gives the kit's alien of that seed and says so. A party guest is an `Alien`, which today takes only a seed; to fill the crowd from recipes, `Alien._init` needs to take a design as well (see "Lines for other files"). `AlienFiles.listing(dir)`, `open_alien`, `open_recipe`, `save_alien` and `save_recipe` are the rest.

### Tests

`tests/test_alien_kit.gd`: the seeds are unchanged; the description and the maker agree; seeds read back are the same; every parameter goes through a recipe and a file and comes back; every parameter at its limits builds a creature that moves and dances; a recipe's rolls keep to its rules for 300 seeds and repeat; an empty recipe is the kit, and one rule changes only its own; "like this one" with no variation gives that alien, with variation stays near it and keeps what is locked; centring keeps each rule's kind; an older file loads; aliens and recipes survive their files; the starter recipes open cleanly and roll aliens that keep to them and stand. `tests/test_the_lab.gd`: the lab has a control and a rule for every parameter; its real controls (mouse events and keys on parts found by id) change the alien; undo and redo; a recipe is made, rolled, picked from a sheet and made around an alien; both are saved and opened by name.

### Lines for other files

Not written here, because another package owns these files:

- `CLAUDE.md`, under Commands: "`tools/lab.sh` — for the user only: the alien lab (making aliens, and recipes for them) in a window with sound. An agent looks at it with `tools/shot.sh res://src/lab/lab.tscn`; its `--arg`s and ids are in `docs/specs/06-alien-lab.md`, "As built"."
- `CLAUDE.md`, under Layout: "`lab/` — the alien lab: `AlienLab` (the scene's script), `LabPanel`, `LabStage`, `LabAlien`, `ValueEditor`, `RuleRow`, `LabSlider`, `LabChips`, `LabHistory`, `LabList`, `LabTheme`."; under `creature/`: "`KitParam`, `KitParams`, `CreatureParams` (the kit's description of every parameter: one line there for a new one), `DanceParams` (in `crowd/`), `AlienParams`, `AlienDesign` (one alien), `AlienBreed` and `AlienRule` (a recipe for aliens), `AlienFiles`"; and a top-level entry: "`aliens/` — saved aliens (`singles/`) and recipes for aliens (`recipes/`), JSON by parameter name."
- `CLAUDE.md`, under Gotchas: "In the alien lab an alien is `AlienDesign` and a recipe is `AlienBreed`; `CreatureRecipe` is the kit's older word for one body. Do not call a generator a recipe in code." and "A field added to `CreatureRecipe` or `DanceStyle` changes `to_dict()`, and so the fingerprints in `tests/data/kit_seeds.txt`: record them again on purpose, and say so."
- `src/crowd/alien.gd` (not forbidden, left alone to keep the merge clean): `func _init(from_seed: int, design: AlienDesign = null)`, with `super(design.recipe() if design != null else CreatureMaker.random(from_seed))` and `style = design.style() if design != null else DanceStyle.random(from_seed)`, so that the crowd can be filled from recipes.

### Decisions the user may overturn

All first guesses.

- **The words**: "alien" and "recipe" in the lab; `AlienDesign` and `AlienBreed` in code.
- **Free means the kit's maker**, with its tastes and chances, not "anything inside the limits".
- **Sizes against other parts** (legs against the hips, eyes against the head), as the maker has them, not in metres. Making the hips wider keeps the proportions; a leg's thickness in metres is not shown.
- **Variation**: 0.25 to start; little, some and lots are 0.4, 1 and 2.5 times it; a near number is measured against the kit's usual range; a near choice changes about one time in seven at "some".
- **Segment rules by position from the hips**, plus rules for every segment; not by role.
- **Limits wider than the maker's** (up to eight legs and eight eyes, five segments, five antennae), so the lab can go past what the party shows.
- **The sheet**: sixteen, on four steps, read like a page; clicking one shows it alone.
- **The lab opens on a random kit alien, quiet and standing**; dancing starts the song.
- **Files**: `aliens/singles/` and `aliens/recipes/`; numbers to five places; colours as `#rrggbb`, which loses up to half a 255th of each channel.
- **Saving over a file of the same name** without asking.
- **No shortcuts for the groups**, and the wheel scrolls the panel rather than turning the slider under the pointer.

### What is not covered

- Weights and chances in recipes, rules that depend on other parameters, an overall size (see above).
- The lab remembers nothing between sessions (the last alien, the last recipe, the camera).
- Recipes are not in the party yet: the crowd is still the kit's (see "For the game").
- No typing of a number into a slider: a slider is as fine as the pointer.
- Undo does not cover the camera, the light, the song or the page.
- Near and ranged colours vary in HSV, so a near-black or near-white colour varies little in hue.

### What nobody has verified

Nobody has used the lab by hand. Everything was judged from screenshots taken a few frames apart in a hidden window, and from tests that press its controls with synthetic events: whether the sliders feel right under a real mouse, whether dragging to turn the camera is comfortable, whether the panel is pleasant for an hour, whether the starter recipes are funny, and whether a dancing alien looks right against the sound (nobody has heard it) are the user's to judge. The party light was seen in stills only.
