# `src/props/`: things lying about, the hands, the sandbox

Loaded when you work under `src/props/`, after the root `CLAUDE.md` (where things come from a pool, never `Thing.new`) and `src/CLAUDE.md`. The physics that things share with the player and the guests is told here.

## Layout

  - `props/` — things lying about that can be grabbed. `Thing` (a rigid body: two nodes, everything else shared with its kind), `ThingKind` (what one sort of thing looks like, is made of and weighs; built from parts), `ThingKinds` (the eight there are; a new thing is one function there), `ThingMesh` (a kind's look as one mesh, with the one material every thing shares), `ThingPool` (where things come from and go back to), `Grabber` (the player's hands on them: reach, lift, carry, let go; every timing is a constant at its top), `Sandbox` (what lies about at the start, clear of the guests, and the T, G, L, N and H keys; since iteration 12 each of them, and what has no key (which thing drops and how many, a rain of things, how many guests, other guests, everybody knocked over, the lift-off's length, the dimmer as a slider), is an entry of the god mode panel: `Sandbox.god_entries`). `props/shaders/`. See "As built by package D" in the iteration 4 spec.

## Commands

  - `tools/shot.sh res://dev/things.tscn` shows one of every thing that can be grabbed. With `--arg things-stage=side --arg things-kind=keg` it is the real player on a tiled floor with that thing in front of them and a camera that stays put, for frame sheets of a grab or a throw (`things-far`, `things-aim`, `things-wall`, `things-gravity`); `--arg things-heap=200 --arg things-measure` writes what a heap costs to `.shots/things_measure.txt`. See the top of `dev/things.gd`.

## Gotchas

- 3D physics is Jolt (`project.godot`). Gravity belongs to the world and can be turned down: whatever falls reads it every physics frame (`get_gravity()`, as `Player` does, times a feel factor) and never has a constant of its own.
- Every thing shares one material, and every thing of a kind one mesh: a single thing cannot be tinted or reshaped. The colour of a part is in the mesh (`ThingKind.box(..., color)`).
- A body that is moved every frame keeps everything that touches it awake, even when it is moved by nothing. That is why the player's body is left alone while they stand still on the floor with empty hands (`Player._resting`). Anything else that is kinematic (a held thing, a guest one day) has to mind the same, or a heap around it never sleeps.
- While a thing is held, its collision shapes are on the player's own body (`Grabber._attach_shapes`), which is what keeps it out of walls. Anything that asks what the player collides with gets those too.
- `Thing.loose` (every thing that can be grabbed) is shared by everything in the process. Between two tests the old game and the new one exist together for a frame, so a `Grabber` may be remembering a thing that has been freed: it checks with `_valid`, which takes a `Variant` because a freed object may not be passed as a `Thing`.
- The physics solver runs with more steps than Jolt's default and a higher sleep threshold (`project.godot`, `[physics]`). With the defaults a heap with a heavy thing on a light one jitters and never sleeps.
- At rest a body can lie a little into what it lies on: Jolt pushes nothing out by less than its penetration slop (`physics/jolt_physics_3d/simulation/penetration_slop`, 0.02 m, the default), so as not to jitter. A pizza box flat on the floor after the lift-off slept 0.5 to 3 mm into it, a run in fifteen, which failed a test that asked for none: a test of where something rests allows the slop, read from the settings (`tests/test_the_room.gd`).
- Nothing spins faster than 24 radians a second (`project.godot`, Jolt's `max_angular_velocity`, half its default), and the party's floor is solid 3 m down (`PartyRoom.GROUND_DEPTH`). A light thing that lands fast (a cone dropped from four metres, after a lift-off) was spun up to 45 radians a second by the floor, turned into it further in one physics step than continuous collision follows (it follows straight lines only), and was pushed out of the floor's nearer side: the bottom of a floor as thin as a wall. It fell out of the world, about one lift-off test in twelve. A spin the game gives on purpose is 14 at most (a pizza box, thrown hard). A new floor that things can land on fast needs the same depth.
- On foot F and R are the hands, T, Y, C, G, L, N, H, Q and Z the sandbox and the number row the laptop's effects (`Deck`), but only on foot: seated at the booth or at an instrument the same keys are notes, voices and effects, and `Grabber` and `Sandbox` ignore them while `player.seated`. Tab on foot is the god mode panel (`src/god/CLAUDE.md`); the keys above work while it is up.
- The hint line no longer lists the sandbox's keys (iteration 12): `Sandbox.hint()` is gone, and what it said (the gravity, how long the lift-off still lasts, why no guest drops in here, where the dimmer is) is what the panel's entries say: a test reads `main.god.says(&"gravity")`, `says(&"liftoff")`, `says(&"guests.drop")`, `says(&"lights")`.
- T drops what the panel chose (`sandbox.thing_kind`, `thing_count`: a random thing and one, unless it did), and `Sandbox` processes only while it rains (`set_raining`).

## Elsewhere

- `Grabber`'s timings are static variables, tunable live: `src/core/CLAUDE.md`.
- A body at rest is not told about gravity, and `Gravity` writes to the physics space only while its level changes: `src/core/CLAUDE.md`.
- Putting the player somewhere in one frame: `src/player/CLAUDE.md`.
- The guests' bodies are things too (`AlienBody`, `Thing.loose`): `src/crowd/CLAUDE.md`.
- `Grabber.prefer`, which the rack uses: `src/gear/rack/CLAUDE.md`.
- The hands (`grab`, `let_go`) and the sandbox's keys in a screenshot run: `tools/CLAUDE.md`.
- The lights are things too (iteration 13), with a pool of their own; one hung in a socket or lying in the store is frozen though it is in `Thing.loose` (a hung one has no collision layers either), whatever the player throws is followed for a moment in case it is a light on its way to a socket or something that knocks one out, and H puts them back without `Sandbox` knowing: `src/lights/CLAUDE.md`.
- The plugs at the ends of the studio's cables are things too (iteration 15, package E: `PlugThing`, a pool of their own); one in a jack is frozen with no collision layers though it is in `Thing.loose`, and is reached for last (`Thing.reach_cost`, which `Grabber._nearest` adds to a thing's score: a cartridge in a slot beside it is taken first); what leaves the hands is followed into a jack, and H puts the loose ones back without `Sandbox` knowing: `src/gear/cable/CLAUDE.md`, `src/studio/CLAUDE.md`.
- The books of the guided recipes are things too, with a pool of their own; one standing on its stand is frozen though it is in `Thing.loose`, E with one in the hands opens it, and H puts them back without `Sandbox` knowing: `src/guide/CLAUDE.md`.
