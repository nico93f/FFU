# Iteration 4: characters, and how it feels to move

Written 2026-11-26 from the user's words, after they played iteration 3 and arrived at an idea for the whole game (see `docs/vision.md`).

## Goal

The 3D half of the game gets its people and its feel: a goofy player character who is absurdly good with instruments, a room full of randomised aliens built from the same kit, and walking, camera and animation with real juice.

The user: "Our focus now is 3D camera, walk around, animations, characters, NPCs, etc."

## What the user said

- The hands at the instruments are the best thing in the game so far: "I LOVE, I ABSOLUTELY LOVE the look and feel of the funny hands moving fast to the notes or the knobs, it's funny af, i love the wackiness of it." Whatever changes, that must survive: hands that fly to where they are needed, fast and a bit silly.
- **Big Walk is the north star** (House House, 2026) "for camera, movement, animations, feel, juice I want for the 3D part of the game. How to interact with NPCs, with the world, etc. We will give it our own style but for now when something is not well defined or clear on how to move, animate, juice up, etc anything related with how to move, interact or feel in the 3D space, first thing we need to ask is: How Big Walk does it?"
- "Big Walk is a crazy good example of what i want for character design and NPC design with basic shapes that can be all code. And it's so powerful when done correctly."
- The player: "this humanoid looking goofy character, that's amazing at handling instruments, because their fingers can extend any length, it can have up to 5 fingers in each hand, and pop fingers when needed, and when its 10 fingers are not enough it can use its feet with the same rule up to 5 fingers. So it can control every knob pad, make super complex chords in all kind of wacky funny ways."
- The aliens: "the same kind of wacky creature like our player, but all kinds of crazy shapes, amount of eyes, colors, animations, etc." "Since is all code we randomize aspects of the NPCs in all kind of ways and we don't even know what we can find, we just set the limits of the random range and get wacky results that surprise even us."
- Where it is going: "imagine the last level in the game, a huge arena like those crazy raves... full of lights, effects, and aliens of all kinds of colors, shapes, sizes, etc dancing to the music... Let's make the foundation of that."
- What stays as it is: "The environment will change a lot too but for now let's keep the same room and lighting, we will play with that later, not now." "For now the instruments are perfect": no changes to what the instruments do, apart from the hands and the red button below.

## The reference: Big Walk

`docs/reference/big-walk.md` is being written alongside this iteration: what its characters are made of, how they move, how the camera behaves, how you interact. Read it if it is there. If it is not, or it does not answer your question, look it up (reviews, previews, developer interviews and talks) before inventing something, and add what you learn to that file.

What is known at the time of writing: its characters are "colourful, segmented humanoids", described as bulbous bodies on noodly legs with stretchy arms, big round eyes and a squishy nose that wiggles when the player speaks; the hands are central, and nearly everything is done by reaching with them.

It is a reference for feel and for how much character a few plain shapes can carry. Do not copy its designs: ours are our own shapes, proportions and colours.

## Rules for this iteration

- All of it is code: primitive meshes (`Shapes`), shaders, procedural animation. No models, textures or animation files.
- The room and its lighting stay as they are. Do not restyle them. What reacts to what in the room stays too ("keys → the crowd's glow" becomes the aliens' glow).
- The instruments keep every control, id, key and behaviour. The existing tests of them must pass untouched, apart from the red button.
- Animation is procedural and alive: squash and stretch, overshoot, secondary motion, limbs that lag and catch up. Nothing may move like a robot. But nothing may get in the way either: walking stays responsive, and at an instrument the pads must stay readable.
- Music-driven motion reads `Music` only (see "The music contract" in `CLAUDE.md`).
- Randomness comes from a seed, so a creature can be made again exactly: for tests, for screenshots, and later for an enemy that must look the same every time it is met.

## Packages

### A. The creature kit, and the player

- [x] A kit for building a creature from data, in a new `src/creature/`: a recipe (body segments and their shapes and sizes, how many legs and how long, arms, how many eyes and where, extras such as noses, antennae, tails, colours) and a node that builds itself from a recipe out of primitives.
- [x] Procedural animation shared by every creature: noodle limbs that bend and stretch, a walk driven by speed and turning (feet that step, a body that bobs and leans), idling that is never still, eyes that look at things and blink, squash and stretch on landing and stopping.
- [x] Random recipes from a seed and a set of ranges. The ranges are data in one place, easy for the user to widen or narrow.
- [x] A line-up scene for looking at them (`dev/`): a row or grid of creatures from consecutive seeds, standing and walking on the spot, for `tools/shot.sh`. This is how the user and agents browse what the ranges produce.
- [x] The player is one fixed recipe: a goofy humanoid, two legs, two long arms, our own design. It replaces `PlayerBody`.
- [x] Walking and the camera get the Big Walk question asked of them: acceleration, turning, how the body leans and the legs keep up, what the camera does when you start, stop, turn and jump. Controls stay as they are (see `Controls`).
- [x] Sitting at the booth and standing at an instrument still work; the body is still hidden while focused on an instrument.

### B. Fingers at the instruments, and the red button

- [x] The hands in the focused view (`GearHands`) become the player's real hands: stretchy arms, and fingers that pop out when needed and stretch any length to the part they are working. One finger for every part the player is pressing, holding or turning at that moment, whatever it is pressed with (pointer, computer keys, a chord, a roll). Up to five on each hand.
- [x] When ten are not enough, the feet come up from under the instrument and join in, up to five toes each, by the same rule.
- [x] Keep what the user loves: the hands still fly to where they are needed, fast and funny. Fingers add to that, they do not calm it down.
- [x] Fingers pop in and out with some life (a stretch, an overshoot, a wobble when they let go), and never hide the pad or key they are on more than the hands do today.
- [x] The red button clears the instrument it is on, not the song: on the drum machine the notes of all eight drum tracks, on the keyboard the notes of its three tracks. Sounds, kit, tempo, key and length stay. Still two presses. Starting a whole new song stays at the booth for now (the user means to give it to a new piece of gear later, a laptop with the big picture of the song).

### C. Aliens

After A, on its kit.

- [x] The guests in the room (`Dancer`) become aliens from random recipes: different every time the game starts, with a way to fix the seed for tests and screenshots.
- [x] They dance to the music, each in its own way taken from its seed (what it moves, how big, on which part of the beat), and they still carry the glow that follows the keys.
- [x] They notice the player in small ways: eyes follow, a step aside when walked into. No talking, no dialogue, no personalities yet.
- [x] The foundation for a huge crowd: measure how many the room can hold (frame time with 30, 100 and 300 aliens, hidden window, same machine) and write down the numbers and what would have to change for thousands.

### D. Grabbing, and things to grab

After A, on its player. Added 2026-11-26 from the user's second message:

> "The way characters in big walk grab object is so fucking funny on itself that you grabbing things from the world is a great feature because it's instantly funny. How they put it above its head with rapid movements, it just fucking works. I want that. Put a few things in the world like a disco ball, a plastic chair, random stuff, and let me grab them like that and release it somewhere. Also we need real physics for those objects because dropping them and having a real world feeling of throwing an object with that size and that weight could have some hilarious moment, specially if the NPCs and rest of the world also collide in a realistic way."

- [ ] Things in the room to grab, all built from primitives, each a real rigid body with a believable size, weight, friction and bounce: a disco ball, a plastic chair, and a handful of other party junk of clearly different sizes and weights. They collide with the room, with each other and with the player.
- [ ] Grabbing the Big Walk way: both noodle arms shoot out to the thing, snatch it and whip it up over the head with rapid movement, and it is carried there. Find out exactly how Big Walk does it (the reach, the snatch, how the held thing wobbles, how walking changes) before deciding anything.
- [ ] Letting go: put it down, drop it, or throw it, and the throw must feel like that size and that weight (a chair tumbles and clatters, a disco ball thuds and rolls, something light floats off). Heavy things should show in the body carrying them.
- [ ] Gravity is one thing for the whole world, and can change: anything that falls reads the world's gravity every physics frame, never a constant of its own, so that lowering it makes the player, the things (and later the aliens) float together. A sandbox control turns it down to low and to almost nothing and back, smoothly.
- [ ] Sandbox controls (keys shown in the hints): make another random thing appear, change gravity, put everything back. The room is the user's playground for trying these mechanics; it is not a level.
- [ ] Cost: resting things must sleep; measure the frame time with 50 and 200 things in the room and write the numbers down.

### E. Everything together

After C and D.

> "Real physics simulation would be insane, I picture a half time with a low gravity effect and everybody, the player, the aliens, the objects fly around like in 0 gravity for a minute, in sync with the music."

- [ ] Aliens are part of the physical world: a thrown chair knocks one back or over and it gets up again, they push and are pushed, they shove things that roll into them.
- [ ] The low-gravity moment: on a sandbox control, everybody and everything lifts off and drifts, moving with the music (pulses on the kick, a slow turn with the bar), and comes down again. How a song asks for it (a half-time section) comes later, when songs have sections; build it so that is one call.
- [ ] Whether an alien can be grabbed and carried like any other thing: try it if it is cheap, because it would be funny.

## The crowd of thousands

The far goal is a rave with thousands of aliens, effects, lights and things lying around, so nothing here may assume a small room.

- A creature must be cheap when nobody is close: few nodes, few draw calls, animation that can run in a shader or be skipped at a distance.
- A full physical body for each of thousands is not affordable. The plan to keep open: aliens are cheap dancers by default and become physical only when something happens to them (hit, grabbed, floating near the player).
- The user wants "all those textbook performance tricks, like pools, make the physical objects only when needed, reuse stuff": things and creatures come from pools and are reused instead of made and freed, meshes and materials are shared between instances, and whatever is far away or not looked at does less work.
- Each package measures what it adds and writes the numbers in this spec. Nobody optimises blind, and nobody builds the thousand-alien version yet.

## As built by package A

The kit is `src/creature/`, the player is `src/player/`, the line-up is `dev/lineup.tscn`.

### How a creature is put together

A `CreatureRecipe` is plain data, and a `Creature` (a `Node3D`) builds itself from one and never changes it. The creature stands on its origin and faces -Z.

- **The body** is a stack of `Segment`s, the hips first and the head last. Each is one of four shapes (`BALL`, `PILL`, `BOX`, `DRUM`) stretched to a size, with a `taper` (a tapered ball is an egg or a pear, a tapered drum a cone), how far it sinks into the one under it, and optionally its lower part in the second colour (trousers).
- **Legs**: how many, how long, how thick, how bent standing, how wide the stance, knees forwards or sideways, the size of a foot. **Arms**: how many (pairs), length, thickness, hand size, which segment they grow from and how high.
- **The face** is on the last segment: how many eyes and their layout (`ROW`, `STACK`, `RING`, `STALKS`), size, how far they stand out, pupil size, sleepy lids, how wall-eyed; a mouth, a nose (`BUTTON`, `CONE`, `TRUNK`), ears (`HORNS`, `BALLS`).
- **Extras**: antennae with a bobble, a tail, headphones with a dangling lead.
- **Colours**: skin, a second colour, an accent, the eyes' white and dark, and `glow` (how much it shines by itself, so it reads in a dark room).
- **How it carries itself**: `bounce`, `floppy`, `pace`, `swagger`, `twitchy`. These scale the shared animation; they are not a dance.

Everything is drawn with four shared meshes and three shared shader materials (`shaders/creature_blob`, `creature_noodle`, `creature_eye`); what differs between parts (colour, taper, how a noodle bends, where an eye looks, how far its lids are shut) is a per-instance shader parameter. A noodle is one straight tube that its shader bends into an arc between two points (`CreatureParts.bend`): bowed when the ends are nearer than its length, stretched and thinned when they are further. An eye is one ball: the pupil, the highlight and the lids (in the skin colour) are drawn by its shader.

`recipe.to_dict()` and `CreatureRecipe.from_dict()` turn a recipe into plain values and back (`var_to_str` writes it as text), for something that must look the same even after the ranges have changed.

### A creature from a seed, and the ranges

```gdscript
var alien: Creature = Creature.new(CreatureMaker.random(42))
add_child(alien)
```

The same seed gives the same creature. What can come out is decided by **`src/creature/creature_ranges.gd`**, and that is the one file to edit: every entry is either a range (`Vector2(least, most)`) or a bag (`[1, 2, 2, 3]`, where a value written more often comes up more often). Most sizes are given against another part (a leg's thickness against the hips' width). `CreatureMaker.random(seed, ranges)` takes a `CreatureRanges` of your own for a different population; `ranges.problems(recipe)` says what in a recipe is outside them.

### The animation every creature shares

Move and turn the node however you like and the creature works the rest out from how its origin moved: feet are planted in the world and step, on a walk clock, to where they will be needed (they never slide; a foot left out of place is moved back when the creature stands still); the hips dip on every footfall and shift over the standing foot; the body leans into speeding up, braking and turning on a spring, and the top of the stack follows late; hands follow their targets on springs in the world, so they are left behind and catch up; antennae, tails and the like swing against the body. Standing, it breathes, shifts its weight, looks around and blinks.

What its owner may tell it:

| | |
|---|---|
| `airborne` | Off the floor. The legs tuck up, and after about half a second in the air start to run on nothing, slower and slower; arms rise; landing squashes by how fast it came down. |
| `seated`, `seat_height` | Sitting: the hips rest at that height and the legs dangle (or reach the floor in front, if they are long enough). |
| `treadmill` | A velocity in its own space: it walks on the spot as if moving at it. |
| `watch(point)`, `look_around()` | Look at a point in the world with the head and the eyes, or go back to looking about. |
| `reach(hand, point)`, `release(hand)` | See "Driving the hands". |
| `add_motion(motion)`, `remove_motion(motion)` | See "Layering motion". |
| `set_glow(value)` | How brightly it shines by itself (the recipe's `glow` is where it starts). |
| `self_driven` | True: it animates itself every frame. False: call `advance(delta)` yourself, as `Player` does from its physics frame. |
| `update_every` | Animate only every so many frames (2 halves the cost). |
| `settle()` | Forget all motion and stand at rest: after putting it somewhere. Moving it more than two metres in a frame does this by itself. |

Readable: `velocity`, `speed`, `walk` (0 to 1), `turn_rate`, `hand_position(i)`, `foot_position(i)`, `foot_lifted(i)`, `shoulder(i)`, `crown()`, `arm_count()`, `leg_count()`, `recipe`.

### Layering motion (for the aliens' dances)

A dance is a `CreatureMotion`: extend it, override `apply(pose, creature, delta)`, and add to the `CreaturePose` it is handed. The pose starts empty every frame; the creature then moves towards the result on its own springs, so whatever a motion asks for arrives with lag, overshoot and wobble for free, and walking, breathing and looking carry on underneath.

```gdscript
class_name Bounce
extends CreatureMotion

func apply(pose: CreaturePose, creature: Creature, _delta: float) -> void:
	var down: float = sin(Music.beat_phase * TAU) * amount
	pose.hips.y -= 0.05 * down      # the hips
	pose.roll += 0.1 * down         # lean to its right
	pose.hands[0].y += 0.4          # a hand in the air
	pose.feet[1].y += 0.1 * maxf(down, 0.0)  # tap a foot
```

A motion shared by creatures of all shapes checks `pose.hands.size()` and `pose.feet.size()` before it writes to them. The pose has: `hips` (an offset), `pitch`, `roll`, `twist`, `squash`, the head's `nod`, `turn`, `tilt`, an offset for each hand (`hands`), a place for each hand to go instead (`reach(hand, point, pull)`), an offset for each foot (`feet`), `lids` and `mouth`. All in the creature's own space. `BeatBob` (`src/creature/beat_bob.gd`) is the smallest example, and is what the player does when the music plays. A motion must not keep the creature (the creature keeps the motion); one motion with no state of its own can be shared by many creatures.

### Driving the hands (for grabbing)

`creature.reach(hand, point)` sends that hand (0 the left, 1 the right) to a point in the world and holds it there; the arm stretches as far as it must, with no limit. It gets there in about a tenth of a second and does not overshoot, as Big Walk's arms do. Call it again whenever the point moves (every physics frame for a thing being carried). `creature.release(hand)` (or `release()` for all) lets it go: the hand recoils up and out, then settles into its swing. `is_reaching(hand)` and `hand_position(hand)` say where things are. The rest of the body carries on: it walks, leans and jumps with its hands held where they were told. A motion can do the same softly with `pose.reach(hand, point_in_its_own_space, pull)`, which is how the hands come to rest on the groovebox at the booth.

### The line-up

```
tools/shot.sh res://dev/lineup.tscn
tools/shot.sh --realtime --frames 120 --arg lineup-seed=200 --arg lineup-count=40 res://dev/lineup.tscn
tools/shot.sh --arg lineup-player --arg lineup-walk=all res://dev/lineup.tscn
tools/shot.sh --realtime --arg lineup-stage=side --input 30:move_right+,90:move_right-,120:jump --frames 40,60,125 res://dev/lineup.tscn
```

A grid of creatures from consecutive seeds, each with its seed under it, every other row walking on the spot, in plain light. `--arg name=value` is new in `tools/shot.sh` and hands the scene `--name=value`. The line-up reads `lineup-seed`, `lineup-count`, `lineup-columns`, `lineup-walk=none|rows|all`, `lineup-turn=DEGREES`, `lineup-close`, `lineup-sit`, `lineup-player` (the player from the front, the side and the back), `lineup-stage=side|front|back` (the real `Player` on a tiled floor with a camera beside it, driven by `--input`: how it starts, stops, turns and jumps), `lineup-gravity=0.2` (the stage's gravity against normal) and `lineup-measure` (writes frame time, draw calls and nodes to `.shots/lineup_measure.txt`). The defaults are constants at the top of `dev/lineup.gd`.

### What a creature costs

Measured in the line-up on this machine, hidden window, 1280 by 720, one shadowed sun, half of them walking:

| Creatures | Frame | Draw calls | Nodes |
|---|---|---|---|
| 1 | 0.5 ms | 21 | 32 |
| 30 | 2.2 ms | 100 | 732 |
| 100 | 4.7 ms | 256 | 2361 |
| 300 | 16.7 ms | 647 | 7209 |

- A creature is about 23 nodes, 20 of them drawn (from 300 random ones; the player is 22), and about 8,000 triangles before shadows.
- Its animation is about 35 microseconds of GDScript a frame: 10.5 ms for 300. **That is the limit today**, not the drawing: parts that share a mesh and a material are drawn together, so 300 creatures are about 650 draw calls.
- Every part uses per-instance shader parameters, and the engine has a fixed buffer for those: `rendering/limits/global_shader_variables/buffer_size` in `project.godot`, raised to 262144 (about 16,000 parts, 800 creatures). With the default the 300th creature's parts fail to draw and the engine prints errors.

For thousands, in the order I would try: (1) animate far creatures less often (`update_every`, or `self_driven = false` and a manager that calls `advance` on a budget) and not at all off screen; (2) simpler meshes at a distance, and no shadows from small parts; (3) for the far crowd, no nodes at all: one `MultiMesh` per mesh with the recipe's sizes and colours as instance data and the dance done in the vertex shader from a beat phase, keeping real `Creature`s only near the player. The recipe is plain data so that both can be built from the same one. None of this is built.

### The player

`PlayerBody` (`src/player/player_body.gd`) is a `Creature` from one hand-written recipe, `PlayerBody.design()`: an orange pear in blue shorts on short bandy legs with big pale shoes, a wide head with two close-set eyes that stand up out of it, headphones with a lead that swings, and two long noodle arms with big hands that hang to its ankles. No nose, no mouth. `PlayerBody.SKIN` is still the colour the hands at the instruments use.

`Player` steers plainly (the velocity goes straight to where the keys point: 4.2 m/s, up to speed in about 0.2 s, a short slide to a stop) and the body does the comedy: it lunges into a start with its arms left behind, rears back and throws its arms forward on a stop, leans into a turn, and its arms stream out behind at a run. A steady walk is calm, as in Big Walk: nearly upright, a small bob.

- **Jump**: at once, no wind-up. Counts if pressed up to 0.12 s before landing or 0.1 s after walking off an edge; letting go early cuts it short. The body stretches on the way up, tucks its legs, its arms trail and then fly up, and it squashes on landing.
- **Gravity is the world's**: `Player` reads `get_gravity()` every physics frame and multiplies it by `GRAVITY_FEEL` (2.25, which gives the old snappy jump at normal gravity). Turn the world's gravity down and the jump goes floaty by itself; walking does not change. At a quarter of normal gravity a jump is four times as high and long (tested). At zero gravity a jump never comes down: something else has to bring the player back.
- **Physics is Jolt** (`physics/3d/physics_engine` in `project.godot`). Nothing misbehaved: the capsule on the floor, walls, the booth's seat and the instruments' standing spots all work as before, and every existing test passes on it. The room has no stairs or edges to try.
- **At the booth** the body sits on the stool with its legs dangling and its hands on the groovebox, tapping on alternate steps. **At an instrument** it is hidden, as before.
- **Near a piece of gear** the player looks at it (`Main` calls `body.watch`).

### The camera

Still third person, still the mouse. On foot (`CameraRig`, `Mode.FOLLOW`): it turns with the mouse at once (it used to lag), sits 3 m behind the player (it was 4.6) and follows a little late, so they pull ahead setting off and it catches up when they stop; it hardly rises with a jump, so the jump is seen, and dips on landing; the lens opens 3 degrees at full speed. It stays in front of the room's walls but no longer pulls in for guests or gear in the way (a physics layer, `CameraRig.BLOCKS_VIEW`, that only the room's shell is on). The seated views, the glide between views and `PostFx.steady` are unchanged.

### Decisions package A made

All first guesses, none locked.

- **The player's look**: orange (kept from the placeholder, and from the hands), shorts, headphones, no nose and no mouth, eyes close together. Two segments, not Big Walk's three balls, and no snout.
- **Bouncier than Big Walk at the moments, calm in between.** Big Walk's body is deadpan and only its limbs snap. Ours squashes, leans and flails when it starts, stops, turns, jumps and lands, and walks calmly in between. Every amount is a constant at the top of `src/creature/creature.gd` (`LEAN_ACCEL`, `LEAN_TURN`, `FOOTFALL`, `WADDLE`, the springs).
- **Arms stream behind at a run** instead of swinging by the sides or pumping at the chest.
- **Walking speed 4.2 m/s**, about twice Big Walk's walk: the room is big and the instruments are far apart.
- **No run button, no crouch**: the controls stayed as they were.
- **The camera does not turn by itself** to get behind the player; the mouse owns it.
- **The camera is nearer** (3 m), to see the character. Big Walk's footage suggests nearer still.
- **The camera ignores guests and gear.** It used to jump in front of anything between it and the player, which with a crowd would be constant. Now a guest can stand between the camera and the player and hide them.
- **The player glances at gear in reach.**
- **Aliens' ranges** are wide on purpose: one to six legs, one to six eyes, up to four body segments, 30 cm to over 2 m tall.
- **`PlayerBody` kept its name** so that `player.body` and `PlayerBody.SKIN` keep working for the instruments.

### What nobody has verified

Nobody has steered it by hand. Whether walking feels responsive, whether the camera's lag and nearness are pleasant with a real mouse, whether the body's wobble is funny or tiring after ten minutes: all judged from still frames a few frames apart. The low-gravity jump has been seen in stills and tested for height and length only.

## As built by package B

Fingers at the instruments, and the red button. Code: `src/gear/gear_hands.gd` (`GearHands`), `src/gear/gear_noodles.gd` (`GearNoodles`), the holds in `src/gear/instrument.gd`, `src/gear/wipe_button.gd`. Tests: `tests/test_the_fingers.gd`, `tests/test_wipe_and_length.gd`. The red button is written up where it always was, in iteration 3's spec under "Starting again, and the pattern's length".

### What you see

Two hands wait at the near edge of the instrument on noodle arms, each a paw with five nubs. Whatever goes down gets a finger: it pops out of the nearer hand and stretches as far as it takes, while the hand flies towards the middle of what its fingers are on and stops short of it. A chord from the chord helper is a finger on every key of it. Up to five fingers a hand. Past ten things held, the feet come up from under the near edge on noodle legs, one on each side of the hands, and their toes take the rest, up to five a foot. Twenty is all there is: anything more that is held gets no digit.

### How the hands learn what is down

There is one place that knows: the instrument's holds. Whatever presses a part says so with `Instrument.hold(what, parts)` and `let_go(what)`, under a name of its own (`Instrument.POINTER`, a key's code, an action). `held_parts()` is every part that is down right now, each once. `GearHands` asks for it every frame and is told nothing else. A hold also sets `GearPart.held`, so a button worked from the computer keyboard goes down like one under the pointer.

- The pointer's hold is made by `Instrument.press` and `release`: every part, knobs being turned included.
- The keyboard holds every key a press stands for in `SynthKeyboard._key_down` (the pointer and the letters both go through it, playing live or writing a step): one key, or every key of the chord.
- The drum machine holds a voice's pad for a letter (`_play_from_typing`), and `FILL`, a view's button, `ACCENT` and `GHOST` while Enter, a number key, Shift and Ctrl are down (`_hold_while`). A roll is a held voice like any other.
- A touch shorter than a frame is still seen: `hold` tells the hands (`GearHands.touched`), and a digit stays on its part for at least `SHOW` (0.11 s) however soon it is let go.
- `Instrument.poke(part)` is a touch with nothing held: the wheel over a knob or a pad, and a key that stands for a button (Space sends a finger to `PLAY`, `Z` to `OCTAVE -`; each instrument's `KEY_PARTS` and `_part_for` say which).

**A new instrument** gets fingers by doing two things: make `hands = GearHands.new(left_rest, right_rest)` as before, and call `hold` and `let_go` wherever its keys press parts (the pointer is done for it). Optionally `poke` the button a shortcut key stands for.

### Who takes what

Decided when a part goes down, and kept until it comes up: a finger never swaps parts because another came or went (`GearHands._follow`).

- **Which hand** (`_choose_limb`): the cheapest. A busy hand pays the distance from the middle of what it is on, and three times that past `COMFORT` (0.17 m), so a far part brings the other hand over; an idle hand pays three quarters of the distance from where it waits; reaching past the other hand costs `CROSSING` (0.4 m) more. So a triad is one hand, a ninth chord is usually three fingers of one and two of the other, the left hand takes the left, and hands only cross when one is full.
- **Feet** only when both hands are full, by the same rule. A foot works from outside its own hand (`FOOT_BESIDE`), so the row at the near edge reads foot, hand, hand, foot.
- **Which finger** (`_choose_digits`): the parts that went down together are handed to spare digits in order from the left, in whichever way crosses no finger that is already out and keeps each near its own side of the hand. One finger alone is the pointing one.
- A part pressed again while its finger is still about gets the same finger back, with a hop.

### How it moves

Tuned to what the coordinator measured from Big Walk's footage: arms snap, and the only spring is in the letting go.

- **Out is a snap.** A fingertip closes four fifths of the distance in about two frames (`POP_RATE`), the hand a little slower (`REACH_RATE`) so the finger is there first, and neither bounces on arrival. The palm does nothing meanwhile.
- **Letting go is the life.** The finger lifts off the part and its middle is kicked sideways into a wobble (`LET_GO`, `KICK`), then it snaps home, past where it belongs, and settles (`SNAP_SPEED`, `SNAP_DAMPING`); the palm jolts as it lands (`JOLT`). A hand stays where it last worked for `LINGER` (0.4 s), then is flung back to where it waits, past it, and settles (`RETURN_SPEED`, `RETURN_DAMPING`), its arm wobbling after it.
- **Waiting is not dead.** Hands nod on the beat, one on it and one off, and drum their fingers once a beat; with the loop stopped they breathe and drum now and then.
- **Stretch.** A digit thins as it stretches and fattens when short (`FULL_LENGTH`, `THINNEST`, `FATTEST`); an arm at rest is a bowed arc and a straight rod when it reaches far.
- **Not in the way.** A working hand keeps `STANDOFF` back from the middle of its parts and hovers `HOVER` over them, as the old mitten did, but never further back than the near edge, where it would be out of the picture (`HAND_EDGE`). Arms are thinner than the old forearm (21 mm against 30) and fingers thinner than the old pointing finger (10.5 mm against 15).

### The look, in one place

Everything about how hands and feet look is a named constant at the top of `GearHands`, to be pointed at the player's own look once package A is merged: `SKIN`, `SHOE`, `SKIN_GLOW`, `SKIN_ROUGHNESS`, the sizes `PALM`, `FOOT`, `ARM_RADIUS`, `LEG_RADIUS`, `FINGER_RADIUS`, `TOE_RADIUS`, `TIP_SWELL`, `KNUCKLE_SPREAD`, `TOE_SPREAD`, `NUB`, `DIGITS`, and where the limbs come from, `SHOULDER`, `HIP`, `FOOT_REST`. `SKIN` and `SHOE` are copies of the old `PlayerBody` colours; nothing here refers to the player's body.

Arms, legs, fingers and toes are all `GearNoodles`: a curve through three points drawn as short cylinders with a ball at each joint, every cylinder one mesh and every ball another (`MultiMesh`), so twenty digits are two draw calls. Palms and feet are four flattened balls. The whole thing costs about 0.4 ms a frame with all twenty digits out (headless, `GearHands.cost_usec`), and far less with a few.

### Holding more than ten things

It can really happen, on both instruments. The keyboard does not cap what is held (the engine sounds twelve voices a track, but every key held is down): eleven letters, or three letters with `9TH` on. The drum machine has eight voices, `FILL` (Enter), a view (a number key), `ACCENT` (Shift) and `GHOST` (Ctrl): twelve, before the pointer. A computer keyboard that reports only six keys at once will need the chord helper to get there.

To see the feet in a screenshot run: at the keyboard, `tap=keyboard/chord:5` and then `key=A+`, `key=F+`, `key=K+`; at the drum machine, `key=A+` to `key=K+` and `key=Enter+`, `key=2+`, `key=Shift+`.

### Decisions package B made

All first guesses.

- **Snap out, spring back**, as above, in place of the brief's "a stretch and an overshoot" on the way out.
- **Shift, Ctrl, Enter and a held number key are fingers on `ACCENT`, `GHOST`, `FILL` and the view's button**, and those buttons go down with them.
- **A shortcut key sends a finger to its button.** It is only a touch: nothing is held.
- **A wide chord is shared between the hands** rather than five fingers of one.
- **Fingers keep their parts**: no re-fingering when more is pressed, so two chords pressed one after the other can interleave and cross.
- **The feet are dark shoes with bare toes**, and keep to the outside of the hands.
- **The red button**: `WIPE DRUMS` and `WIPE SYNTHS`, the id `wipe`, the question names what goes. On the keyboard it empties all three synth tracks, not only the one being played. Nothing else is let go of: the bar on the pads, the page of knobs and a step being written stay.
- **`Music.clear_tracks`** is one `song_changed` but still one engine call a track: a single engine update would need a change to the binding, and eight calls in one frame land within a mix block or two of each other.

Not built: the hands' own shadows or lights tuned, a thumb that looks like one, fingers that avoid each other, feet on the pedals of anything, the same hands at the booth's flat panel.
## As built by package C

The guests are `src/crowd/`: `Alien` (one guest), `Crowd` (all of them, and what makes many cheap), and the dancing: `DanceStyle`, `DanceRanges`, `Dance`, `DanceClock`. `Dancer` is gone. The room only says where they may stand (`PartyRoom._invite_guests`). `dev/rave.tscn` is the game with cameras and a stopwatch, for looking at them.

### An alien, and the seed

An `Alien` is a `Creature` from `CreatureMaker.random(seed)` with a dance from `DanceStyle.random(seed)`: one seed gives the body and the dance, so an alien seen once can be made again whole (`Alien.new(seed)`). The `Crowd` draws each alien's seed, its spot and which way it faces from the crowd's own seed.

- **In the game** the crowd's seed is different every time it starts, and is printed: `aliens: seed 493817 (--alien-seed=493817 brings these back)`.
- **On the command line**: `--alien-seed=N` fixes the seed, `--aliens=N` the number (11, as before), and `--alien-cast=16,80,239` puts the aliens with those seeds of their own in the crowd in place of its first few: a favourite from the line-up, in the room. For an agent, `tools/shot.sh --arg alien-seed=7`; for the user, `tools/play.sh -- --alien-seed=7`.
- **In code**: `crowd.populate(count, seed)` (the room's crowd is `PartyRoom.crowd`) and `crowd.find(alien_seed)`.
- Up to 14 stand on the dance floor, at least 1.25 m apart, with the lane to the booth free, as the old guests did. More than that get the whole room, apart from circles around the booth, the two instruments and the spot the player comes in at, and stand closer together the more they are. Just under half face the booth, give or take; the rest face anywhere, so that whoever walks in at the door sees faces and not only backs (`Crowd.FACE_STAGE`).

### How a dance is made

A `DanceStyle` is plain data, one of each of these, drawn from the bags and ranges in **`src/crowd/dance_ranges.gd`** (the file to edit; it works like `creature_ranges.gd`):

| | |
|---|---|
| **Ear** | Which part of the song it follows: `KICK`, `SNARE` (with clap and tom), `HAT` (with open hat, percussion and cymbal), `BASS`, `KEYS`, `LEAD`. It decides how fast the alien moves (hat listeners twice a beat, key listeners every other beat or slower, snare listeners on beats two and four) and how hard: while its part is playing the alien dances in full, and after six beats without it it coasts on a third to two thirds of its dance (`lazy`). Mute the bass and the bass listeners calm down; bring it back and they wake up. A loud hit of its part makes that move bigger (`punch`). |
| **Groove** | What the body does every go: `BOUNCE`, `SWAY` (with a foot tap), `ROCK`, `TWIST`, `STOMP` (one foot after another: six legs make a ripple), `PUMP` (squash and stretch), `HULA`, `HOP`. With `groove_beats` (how many beats a go takes), `groove_late` (on the beat, or so long after it), `groove_size` and `crouch`. |
| **Arms** | `HANG`, `PUMP`, `SWITCH`, `ROOF`, `WAVE`, `POINT`, `ROBOT` (snaps between stiff poses), `CLAP` (always on two and four), `ROLL`, `FLAP`, `FOLLOW` (a hand goes up and down with the notes of its ear), `LASSO`, `SHAKE` (with every hit of its ear). At the body's speed, or half, or double. Aliens without arms do without. |
| **Head** | `STILL`, `NOD`, `BANG`, `TILT`, `LOOK`; and `sing`, how wide the mouth opens with its ear. |
| **Accent** | One big thing every one, two or four bars, on a beat of the bar: `JUMP` (it lands on the beat), `SPIN` (a jump with a whole turn in it), `DROP` (a deep squat for a beat), `FREEZE` (arms flung out, still for a beat), `TURN` (a quarter turn, and back the next time), `SHIMMY`, `STRETCH`, or `NONE`. |

`style.describe()` says it in words ("kick: stomp, wave, nod, drop every 2 bars"), and the line-up writes that under each alien.

A `Dance` is the `CreatureMotion` that dances a style. Everything in it is a function of the beat, never of frames: a move is a shape over one go, read at the song's place in it. Most shapes are a hit (1 on the beat, then fading: `Dance._hit`) or a side that flips every go, and the creature's own springs turn those into a snap with overshoot. The dance asks 0.07 s early (`Dance.AHEAD`), about what the springs take, so that a move lands on the beat and not after it. A go is never shorter than 0.3 s (`Dance.QUICKEST`): in a fast song the quick dancers go at half speed instead of blurring. Jumps and turns move the alien itself, which a motion cannot: the dance sets `leap` and `turn` and `Alien.update` acts on them (a jump is the node going up with `airborne` set, so the kit's tucked legs and landing squash come for free).

On top of its own style, for everybody: they sink and dance smaller as the master filter closes, throw their hands up and shake while the effect is held, and wind down over half a second when the loop stops. Stopped, an alien looks at the booth for a moment, then stands about, looks around, shifts to another foot's width of floor every few seconds and turns a little; when the music starts it goes back to its spot and picks its dance up again.

All of it reads `DanceClock.now()`, which reads `Music` once a frame for the whole crowd: the beat, counted in beats since the music started (so a two or four bar phrase works on a one bar pattern), the tempo, and for each ear its level, its level with a tail, whether it has played lately, and its pitch.

### How to add a move

1. A name in the enum in `src/crowd/dance_style.gd` (`Groove`, `Arms`, `Head` or `Accent`), with a line saying what it is.
2. A branch in `Dance._groove`, `_arms`, `_head` or `_accent` in `src/crowd/dance.gd`. It has the song's place in the go (`phase`, 0 to 1; `count`, which go this is; `pulse`, the hit) and adds to the `CreaturePose`: `pose.hips`, `pitch`, `roll`, `twist`, `squash`, `nod`, `turn`, `tilt`, `feet[leg]`, and for a hand `_put(pose, creature, hand, where, pull)`, with `where` given against the arm's length from the shoulder as for a right arm (`Vector3(0.3, 1.1, -0.1)` is up, a little out and forward). Sizes come from the body (`_room`, how far the hips can drop; `_wide`; `_lift`), so that a move fits a thing 30 cm tall and one of 2 m.
3. The name in its bag in `src/crowd/dance_ranges.gd`, as often as it should come up.

Then look at it (`tools/shot.sh --realtime --arg lineup-dance --arg lineup-count=8 res://dev/lineup.tscn`); `test_every_dance_poses_every_body` runs every move on 120 bodies.

### How they notice the player

- Within 3.6 m an alien looks at the player with its head and its eyes (`Creature.watch`), and goes back to looking about when they leave.
- Nearer than about 0.6 m from its edge, it steps aside: out of the player's path rather than along it ahead of them, fast (3 m/s), up to 1.2 m, on feet that really step. 0.7 s after the player has gone it walks back to its spot.
- An alien has no physics body of its own. The crowd owns a pool of 16 (`AnimatableBody3D` pillars) and lends them to the aliens nearest the player; with 16 aliens or fewer everybody has one, always, so the room is as solid as it was with the old guests. A body follows its alien when it steps aside. Aliens are not rigid bodies and do not react to being hit: that is package E.
- The crowd finds the player by itself (a `Player` beside the room in the tree), so `Main` did not change.

### The camera and guests in the way

Package A's camera no longer pulls in front of guests, so a guest could hide the player, and with a crowd that is all the time. It needed something. Now an alien that stands between the camera and the player turns see-through: its shaders leave out a pattern of pixels (`fade`, a shader parameter on each part; `Crowd.SEE_THROUGH`, 0.28, is how much of it stays), eased in and out over a fifth of a second. It counts as in the way when the line from the camera to the player passes within 0.3 m of it and below the top of its head. An alien right in front of the lens fades too, wherever the player is, because from there it fills the picture: fully from 0.4 m, not at all from 1.3 m (`Crowd.FILLS_THE_PICTURE`). Nothing moves and the camera is not touched.

### What the kit gained

- `Creature.fine` (false leaves out the eyes' looking and blinking and the antennae, tails and the like, and lets it take steps of up to 1/15 s), `watching`, `arm_side(hand)`, `leg_side(leg)`.
- A creature standing where it stood on settled feet skips its leg work. It changes nothing that is seen; the player standing still gets it too.
- The shaders: `shine` (a part's share of the shader global `crowd_glow`, which is declared in `project.godot`; the player's share is 0), `fade` (see-through), and `facets` (a box's edges are picked out and it darkens a little towards the bottom, so that it reads as a box in the dark room; the player has no boxes).
- Random creatures: many eyes on a small face are moved together, and a column of them is laid out as a row, before any gets smaller than 0.075 of the head's width (`eye_least` in `creature_ranges.gd`: below that an eye is a dot and a column of them a zip), and eyes under 0.1 never have sleepy lids (`lid_least`: on a small eye the lid is all there is to see). This changes what a few seeds look like; all the others are as they were. I looked through seeds 1 to 320 in the line-up and these were the only plainly broken ones. A giant eye for a head, bodies of four different shapes, things with no arms and six legs: kept.
- The line-up: `lineup-dance` (aliens dancing, their style written under them), `lineup-seeds=3,41,7`, `lineup-stop=FRAME`, `lineup-play=FRAME`.

### What a crowd costs, before and after

Measured in the real room on this machine (hidden window, 1280 by 720, the lo-fi song, the player standing at the door so that the camera sees the whole room): `tools/shot.sh --frames 420 --arg aliens=300 --arg rave-measure res://dev/rave.tscn`, then read `.shots/rave_measure.txt`. "Before" is the same with `--arg alien-plain`: every alien run in full every frame. That is tricks 1 and 2 below switched off; 3 to 5 cannot be switched off, so a crowd written the plain way would have cost more than "before" does (the first version here took 66 microseconds of script an alien where "before" takes about 58). Two other agents were working on the machine at the time and the same run varied by up to a third from one time to the next; where two numbers are given they are the best and the worst of three or four runs.

| Aliens | Frame before | Frame after | Crowd's script before | after | Run a frame |
|---|---|---|---|---|---|
| 0 | 2.5 ms | 2.5 ms | | | |
| 11 | 3.5 ms | 3.1 ms | 0.6 ms | 0.4 ms | 8 |
| 30 | 4.4 ms | 3.7 ms | 1.4 ms | 0.8 ms | 17 |
| 100 | 8.9 to 9.9 ms | 6.3 to 9.0 ms | 4.7 to 5.1 ms | 2.5 to 3.2 ms | 53 |
| 300 | 27 to 34 ms | 13.5 to 18 ms | 17 to 20 ms | 7.3 to 8.6 ms | 136 |

So 300 dancing aliens went from about 30 frames a second to between 55 and 75, and 100 are comfortable. The room is small: with 300 in it, a good third of them are near enough to the camera to be run every frame. In a hall where most of the crowd is far away the saving is bigger. What an alien costs, and where:

- **Script, 55 to 65 microseconds each time it is run**: the kit's animation about 45, the dance about 10 (4 with only a groove, up to 11 with arms, head and accent), the alien's own bookkeeping about 3. Inside the kit's part nothing stands out: legs 14, arms 9, body 7, extras 6, head 3. There is no hot spot left to fix; it is twenty-odd parts posed one by one from GDScript.
- **Engine, about 35 microseconds each time it is run**: the renderer taking in twenty parts that moved (their transforms and shader parameters). This goes down with the script, because a part that was not moved costs nothing.
- **Drawing is cheap in calls and not in triangles**: draw calls go from 557 with no aliens to 780 with 11 and 816 with 300 (parts share four meshes and three materials), but 300 aliens are 1.85 million triangles, about 6,000 each.
- **Building** an alien takes 0.3 ms and freeing one 0.09 ms (300: 90 ms and 26 ms), so a pool of whole aliens would save nothing that shows yet.

What was done, all in `Crowd` unless said:

1. **Run less often what is far or unseen.** Within 7 m of the camera (and anything within 3 m of it, seen or not, and whoever is near the player): every frame, in full. To 14 m: every 0.03 s. Beyond: every 0.047 s. Outside the picture: every 0.24 s. Those three go without eyes and extras (`Creature.fine`). The constants are `NEAR`, `MIDDLE`, `ALWAYS` and the three that end in `_EVERY`. 48 aliens are looked at again each frame to decide this, so it is never a loop of that work over everybody.
2. **A budget.** No more than 90 are run in a frame apart from the near ones (`MOST_A_FRAME`); the rest take turns. A bigger crowd gets choppier at the back, not slower at the front.
3. **Shared work.** The song is read once a frame for everybody (`DanceClock`), and the glow that follows the keys is one shader global set once a frame instead of a parameter on each of 6,000 parts.
4. **Physics only where needed.** 16 pooled bodies, lent to the aliens nearest the player.
5. **Nothing is moved that did not move.** An alien on its spot does not set its node's position (that alone was 8 microseconds, because moving a node tells every part of it), and a creature on settled feet skips its leg work.

Not done, because the numbers did not ask for it: a pool of whole aliens (building one is 0.3 ms) and hiding eyes at a distance (drawing was not the limit).

### What thousands would take

At 300, with every trick above, the crowd still costs 7 to 9 ms of script and about 5 ms of engine a frame for 136 runs. A thousand in view would be around 450 runs a frame: 40 ms. More of the same will not get there, because the cost is in what an alien is: twenty nodes posed one at a time from a script. In the order I would do it:

1. **The far crowd without nodes.** One `MultiMesh` for each of the four blob meshes, the noodle and the eye, holding every part of every far alien: where the part is at rest against its alien, its colour, and a few numbers of its alien's dance in the instance's custom data. The vertex shader moves them: it reads the beat from shader globals and works out the groove for the alien the part belongs to. A drop, a sway, a twist and a squash are each a line of `Dance._groove`, and those are already closed formulas of the beat with no memory. No script runs for a far alien at all; what it costs is the graphics card's.
2. **What the kit has to change for that.**
   - `CreatureBuild` makes nodes directly. It has to make a list of parts first (which mesh, where on which segment, which colours, which limb), from which either nodes or multimesh instances are made. The recipe is already plain data, so nothing above it changes.
   - The beat has to be in the shaders: globals, as `crowd_glow` is today, for the beat and for the levels of the six ears. `DanceClock` is where they would be set.
   - A groove has to exist twice, in GDScript for near aliens and in a shader for far ones, from the same `DanceStyle`. Arms would be simpler far away (a hand between two poses by the hit). An accent that moves the whole alien (a jump, a spin) is a height and a turn of its root, which a shader can do. There are no springs there: far aliens would be exactly on the beat with no overshoot, which from that far is what is wanted.
   - Meshes for a distance. A ball is 400 triangles whatever its size on the screen; with a ball of a hundred a far alien is about 1,000 triangles and not 6,000.
3. **Real `Alien`s only near the camera**, a hundred or so, made as the camera comes close and freed behind it (building one is 0.3 ms, so a few a frame is nothing; this is where a pool of them would start to pay). An alien's seed, spot and facing are already all it takes to make it.
4. **The crowd's own loops.** Looking at 48 aliens a frame is fine for a few hundred and too slow for thousands: the player has walked past before an alien is looked at again. It needs a grid over the floor, so that "who is near the player" and "who is in the picture" are lookups. The same grid would lend bodies to the aliens near a thrown chair, which package E needs anyway.

### Decisions package C made

All first guesses, none locked.

- **A new folder, `src/crowd/`**, and not `src/room/`: the aliens and their dances are for every level, and the party room is a test room.
- **Every alien has one groove, one arm move, one head move and one accent**, not a mix: a few clear moves read better than everything wiggling at once. The variety is in the combinations (about 4,000 before sizes, speeds and ears).
- **Aliens follow parts of the song and coast when their part is silent.** The room is calmer with a bare kick than with a full song, on purpose.
- **Aliens are wilder than Big Walk's deadpan bodies**: they squash, drop flat, jump half a metre and spin. Their limbs still snap to poses on the beat.
- **A jump lands on the beat; a held accent (a drop, a freeze) starts on it.**
- **The whole crowd reacts to the filter (they sink) and to the held effect (hands up, shaking).** Nothing yet for the fill.
- **When the music stops they look at the booth.**
- **Stepping aside is quick and sideways**, and they do not turn to face the player: only the head and the eyes follow.
- **See-through guests, not a camera that dodges them.** At 0.28 they are still plainly there.
- **Where they stand changes with the seed too**, on the same floor with the same lane as before; just under half face the booth, the rest anywhere.
- **Their bodies are pillars from a pool, on the default physics layer**, as `Dancer`'s were. With a crowd bigger than 16, package D's things will bump into the aliens near the player and pass through the ones far from them.
- **The crowd's glow is added to each alien's own** (about 0.3, plus up to 1.1 with the keys), as the old guests' was.
- **Aliens far away are animated 20 to 30 times a second**, which may show as choppier motion at the back of a full room. `NEAR` and `MIDDLE` in `Crowd` are the knobs.
- **Small eyes**: see "What the kit gained".

### What nobody has verified

Nobody has seen an alien move. Every judgment here comes from still frames and frame sheets. That moves land on the beat is tested by numbers (the pose asked for is biggest just after a beat; a jump leaves the floor and comes down inside its bar) and has not been watched against the sound, which nobody has heard either. Whether 0.07 s ahead is right for the springs, whether the dances are funny or tiring after ten minutes, whether the see-through pattern is pleasant in motion, whether a step aside reads as polite or as fleeing, and whether 20 updates a second at the back of a big crowd shows: all the user's to judge. The crowd of 300 was measured and looked at in stills, not walked through.

## Status

- 2026-11-26: package A done (the creature kit, the line-up, the player, walking and the camera). See "As built by package A".
- [x] B. Fingers at the instruments, and the red button (2026-11-26). See "As built by package B". Verified by tests that hold real parts with real mouse and key events and count digits, and by screenshots of every state on both instruments. Nobody has played it by hand: how it moves was judged from single frames, never in motion.

- 2026-11-26: package C done (the guests are aliens that dance, notice the player and stay cheap in a crowd). See "As built by package C".
