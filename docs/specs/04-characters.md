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

- [ ] A kit for building a creature from data, in a new `src/creature/`: a recipe (body segments and their shapes and sizes, how many legs and how long, arms, how many eyes and where, extras such as noses, antennae, tails, colours) and a node that builds itself from a recipe out of primitives.
- [ ] Procedural animation shared by every creature: noodle limbs that bend and stretch, a walk driven by speed and turning (feet that step, a body that bobs and leans), idling that is never still, eyes that look at things and blink, squash and stretch on landing and stopping.
- [ ] Random recipes from a seed and a set of ranges. The ranges are data in one place, easy for the user to widen or narrow.
- [ ] A line-up scene for looking at them (`dev/`): a row or grid of creatures from consecutive seeds, standing and walking on the spot, for `tools/shot.sh`. This is how the user and agents browse what the ranges produce.
- [ ] The player is one fixed recipe: a goofy humanoid, two legs, two long arms, our own design. It replaces `PlayerBody`.
- [ ] Walking and the camera get the Big Walk question asked of them: acceleration, turning, how the body leans and the legs keep up, what the camera does when you start, stop, turn and jump. Controls stay as they are (see `Controls`).
- [ ] Sitting at the booth and standing at an instrument still work; the body is still hidden while focused on an instrument.

### B. Fingers at the instruments, and the red button

- [x] The hands in the focused view (`GearHands`) become the player's real hands: stretchy arms, and fingers that pop out when needed and stretch any length to the part they are working. One finger for every part the player is pressing, holding or turning at that moment, whatever it is pressed with (pointer, computer keys, a chord, a roll). Up to five on each hand.
- [x] When ten are not enough, the feet come up from under the instrument and join in, up to five toes each, by the same rule.
- [x] Keep what the user loves: the hands still fly to where they are needed, fast and funny. Fingers add to that, they do not calm it down.
- [x] Fingers pop in and out with some life (a stretch, an overshoot, a wobble when they let go), and never hide the pad or key they are on more than the hands do today.
- [x] The red button clears the instrument it is on, not the song: on the drum machine the notes of all eight drum tracks, on the keyboard the notes of its three tracks. Sounds, kit, tempo, key and length stay. Still two presses. Starting a whole new song stays at the booth for now (the user means to give it to a new piece of gear later, a laptop with the big picture of the song).

### C. Aliens

After A, on its kit.

- [ ] The guests in the room (`Dancer`) become aliens from random recipes: different every time the game starts, with a way to fix the seed for tests and screenshots.
- [ ] They dance to the music, each in its own way taken from its seed (what it moves, how big, on which part of the beat), and they still carry the glow that follows the keys.
- [ ] They notice the player in small ways: eyes follow, a step aside when walked into. No talking, no dialogue, no personalities yet.
- [ ] The foundation for a huge crowd: measure how many the room can hold (frame time with 30, 100 and 300 aliens, hidden window, same machine) and write down the numbers and what would have to change for thousands.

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

## Status

- [x] B. Fingers at the instruments, and the red button (2026-11-26). See "As built by package B". Verified by tests that hold real parts with real mouse and key events and count digits, and by screenshots of every state on both instruments. Nobody has played it by hand: how it moves was judged from single frames, never in motion.
