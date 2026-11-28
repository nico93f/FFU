# Iteration 10: the level kit

Started 2026-11-28, on the user's word, after iteration 9's first five packages.

## Goal

The user builds party places themselves, by hand, in Godot's editor, with tools made for this game; agents make the tools and the pieces they ask for. The game loads a place as plain data. It starts small and is built to grow: more kinds of things to place, and one day an editor for players.

## What the user said (2026-11-28)

- "I want to learn to model and design levels like this in godot myself with the actual GUI so I don't an agent even for making a party place as I want so I can play experiment and have fun myself designing a place like the ones I went or from reference of the internet of nice rave places etc. what you think about at. Mostly design the layout place some items maybe some basic 3d modeling with simple shapes that matches the game look etc"
- "Oooh dude I love the idea of a map builder with all kind of custom tools we can make on the go so it's specialized for this game and I can ask agent to build assents and stuff and I can actually build the world omg this is a great idea"
- "The level kit can grow so much also. I will definitely think about it as a polish tool for users, for regular players to create their own levels. We don't have to start, we don't have to do it super polished from the start, but it has to had a really nice foundation for it. And also, we can make it grow so much. For example, placing aliens in places, making zones where certain aliens can move around. We can place a star stands. We can design the stage, the instruments, the bar, the NPCs, dialogues. So many things. Cutscenes, whatever. So we need to do it in a way we can finish that eventually. But for starter, just having something I can use to design my own places, that will be amazing."
- About the playground the first level will be: "FOr this prototype we should priorize fun. So new layout, places to put lights, lights in a deposit not so far, cartridges and studio closer to the stage. Later other levels might have places very fall apart, maybe you need a vehicle in between, whatever, for my playground i want to be able to do things fast."
- Where the game is going (the venues a kit has to serve): "shady small club -> normal club -> better club -> vip club -> club in the moon", and the last stage "a big party with aliens of all planets waiting for the end of the universe at the end of the last song."

## Rules (the foundation)

1. **A level is plain data the shipped game loads.** Not code, and not something that can carry a script: so players' levels can one day be shared safely, and an editor inside the game can write the same data. Godot's editor with our tools is the first way to author it.
2. **Every kind of thing in a level is a small registered piece** (a floor, a wall, a ramp, a platform, a star spot, a guest zone, a light socket...) with its own description of what it holds. A new kind (an alien placed by hand, a zone where certain aliens roam, a bar, an NPC, a dialogue, a cutscene camera) is added without touching old levels.
3. **A format version from the first day,** and old levels brought up to date when they are opened.
4. **The game asks the level, never constants.** How high the floor is anywhere, where guests may stand and how packed, where the stage's gear goes, the star spots, where the player comes in, what lifts off in the low-gravity moment, what the camera must not pass: all from the level.
5. **The user's level files are the user's.** Agents never edit them. Levels agents make (the playground as it is today, samples) live apart.
6. **The look stays the game's:** pieces are built by code, or from the kit's simple shapes, in the game's materials. All art is code.
7. **Nothing lost:** today's playground, rebuilt as a level with the kit, plays as it does now (the tests, the cost, the pictures).

## Packages

### A. The foundation, and the first tools

- [ ] The level as data: the format (versioned), the registry of kinds, loading it in the game (`--level=`, a launcher line), saving it.
- [ ] The game reads the level (rule 4) for the hall at least: floors, walls, ramps, platforms, the stand, the stage's places, guest zones (packed, loose, round a platform, keep clear), star spots, the show's lights, where the player comes in, the things lying about. The studio and the lobby as whole rooms placed in a level (where, facing which way) if that can be done soundly in this package; if not, they stay where they are and the report says what it takes.
- [ ] Today's playground as a level, loaded by default, playing as it does now.
- [ ] Authoring in Godot's editor: the kit's pieces as nodes to place and size, a shelf of them, helpers drawn in the editor (where guests will stand and how packed, the way from the studio to the stand, what is missing or wrong), a way to walk the level being edited, and saving to the data.
- [ ] A second, small, different place made with the kit by the agent (a shady little club), as proof that the game does not assume the playground.
- [ ] A how-to for the user, for this project (`docs/level-kit.md`): from opening the editor to walking their own room, and how to ask an agent for a new piece or tool.

Later packages (not started): lights as things on the kit's sockets (iteration 9's queue), more kinds, the user's own playground layout (theirs to build).
