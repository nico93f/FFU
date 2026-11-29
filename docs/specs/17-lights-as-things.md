# Iteration 13: lights as things

Queued by the user on 2026-11-28 ("Yeah, go on, do it. Do it when it's ready"), started the same night when performance (iteration 9, package F) and the level kit (iteration 10) had landed. The first prototype of "running the party as the loop" (`docs/vision.md`).

## Goal

The hall starts with a default light show, and the rest of the lights are things: the player takes one from a store not far from the stage, carries it through the party, installs it somewhere, and it joins the show with a rhythm of its own. Each light installed should feel like adding a part to the loop: the party looks better with every one, in time with the song.

## What the user said (2026-11-28)

> "Probably managing lights would be another part of the game mechanics: You make the music, keep the party interesting, put aliens in the start places, you go to somehwere to adjust lights, add more lights, more neon, throw confetti whatever, that's part of the game loop and the core mechanics."

> "putting new lights should feel like putting more things in the current loop, a light that fires every 4 bars a big red line, dancing colorful lights with the hats, whatever, if has to feel like you are making the song and the party better at the same time"

> "the first prototype of this would be just that, start with a default lighting show, and be able to take phisical stuff, grab them and move around the place installing lights and making the party look better with each one. The tention will become, making lighting, making music, serving people, water, someone trip in a cable and a light is not working anymore ... I don't want to compromise to anything yet. But we are finding a direction. We need to prototype it while playtesting for taste and fun."

> "FOr this prototype we should priorize fun. So new layout, places to put lights, lights in a deposit not so far, cartridges and studio closer to the stage ... for my playground i want to be able to do things fast."

> "Our player is a strong dude it can carry lights and aliens like nothing."

About the hall's light: "I don't want to be so dark I can barely see". About the music: "music has to be the core, all other accessories".

## Rules

1. **Physical first:** a light is a thing with weight that is grabbed, carried overhead, dropped, thrown and knocked about like any other; installing is carrying it to a place and letting go, as a cartridge is slammed into a slot. No menu.
2. **In time:** a light installed joins the show on a bar line, as a cartridge pours, and what it does follows the song (a part, or every so many bars). It must read as "I added that" within a bar or two.
3. **The show is still a list of data** (`ClubShow.lights`, `ShowLight`): an installed light is an entry in it, a light taken down is gone from it.
4. **Places for lights are pieces of the level kit** (sockets, and the store), so the user places them in levels they build; the game's own levels get some.
5. **Nothing lost:** everything today's show has can still be had (every light installed is at least today's look), and the house lights are as they were.
6. **Inside the budget** (package F): the main thread at most 12 ms with 400 guests; every kind of light says what it costs, and the number of sockets a level may have follows from that.
7. **Nothing of a game around it yet:** no scoring, no meter, no lights failing, no tasks. A toy to find the fun with.

## Packages

### A. The prototype

- [x] Lights as things: a handful of kinds that look like what they do (a moving spot, a wash, a strobe or blinder, a bar that fires "a big red line" every four bars, something that dances with the hats, a mirror ball or the agent's own), each with a rhythm of its own that can be told from looking at it, built by code in the game's look.
- [x] Sockets: a kind of level piece (on the floor on a stand, on a wall, on a truss, under the ceiling), and installing: carried there and let go (or thrown up at one out of reach), caught, lit on the next bar line; taken down again by hand.
- [x] The store: a kind of level piece, a rack or cage of lights "not so far" from the stage; the playground, the shady club and the starter get sockets and a store.
- [x] The default show and what is in the store: the hall starts with less than today's show, the rest waits in the store; a way to start with everything installed (today's look), for comparing and for the tests.
- [x] What each light costs, against the budget; the sockets a level may have.
- [x] A clip: the store, a light carried through the crowd and installed, the show growing light by light with the song.

See "As built by package A" below.

### Later (not started)

- B. The player pushes harder through the crowd ("sometimes is hard to pass through aliens, we need to push hardred and make space when we walk around"): a matter of feel, best done with the user at the desk with live tuning (the player's push and the guests' stepping aside are tunable numbers now).
- C. Cartridges found physically ("it should be phisical as taking the lights ... actually finding some cartridge somewhere and using it idk, the current shell is still a great fallback"): crates or piles to rummage through; the agent researches games that do it.
- The user's own quick playground layout, built by them with the kit.

## As built by package A

Built in the night of 2026-11-28 to 29 on the branch `worktree-agent-a84b3f969dab5bf52`, on main at `ad0a73a`, and merged with main twice since (the god mode panel, iteration 12; the guided recipes' package B). Judged from stills, clip sheets and tests: nobody has carried a light by hand or seen any of it move in a window (see "What nobody has verified").

### What the user sees

The hall starts with a small show: two beams over the front of the floor, two washes of colour on the kick, the edge of light on everybody. Against the hall's left wall beside the stand is a rack with a sign, LIGHTS, and 21 lamps lying on its shelves with their lenses glowing: pink moving heads, cyan par cans, blinders with four round lamps, long red lasers, bars with four heads in four colours, a mirror ball. All over the hall small rings glow where a light can hang: under the ceiling, under the stand's truss, on the side walls, on four stands by the dance floor.

Take a lamp (F). It goes overhead like anything, its lens blinking with its part of the song and a short beam of its own poking into the haze; every empty ring starts to breathe with the beat. Carry it into the crowd, look at a ring (it turns bright), hold R and let go: the lamp flies up into the socket, snaps in with a jolt and swings on its joint, its lens charges up through the bar, and **on the next bar line it comes on** with a burst: a flash of white along the way it looks, its ring flying open, and its first hit at full. From then on it plays its part. Beside a stand a tap of R is enough: the lamp is tossed up into it.

Hung lights come down again: F takes one off a stand; anything thrown at one that is out of reach (look at it, hold R) knocks it out, and it falls on whoever is under it; another light thrown at a taken socket takes its place and knocks the old one out. H lays every light that is not hung back in the store.

### Controls

| What | How |
|---|---|
| Take a light | F, in front of the store (or wherever one lies) |
| Hang it by hand | R beside a socket in reach (a stand: within 2.6 m across, no more than 3.4 m over the feet): it is tossed in |
| Hang it out of reach | look at the socket (its ring turns bright and big), hold R and let go: it flies there, from up to 13 m |
| Take one down | F at one in reach (a stand) |
| Knock one down | throw anything at it: look at it and hold R (a chair, a guest); a light thrown at a taken socket takes its place |
| Put the loose ones back | H: every light that is not hung goes back to the store; hung ones stay |
| Every light at once | the god mode panel (Tab), WORLD, "Lights to hang": HANG and DOWN; or from the start, `--all-lights` (the launcher's "Lights hung: every light"; from code `main.lights.install_all()`, and `take_all_down()` for none) |
| A light, here, now | the same section: "Give me a light" and which kind; it drops in front of the player out of the store |
| How strong a kind is | the same section: a slider a kind (the same numbers as the TUNE page's `LightRig`) |

The hint for the hands says it when it applies: `R  hang it up` beside a socket in reach, `hold R  throw it into the socket` while a socket is aimed at.

### The kinds

Six, each a `LightKind` (`src/lights/light_kinds.gd`) and an entry of the show once it hangs (`src/lights/light_rig.gd`, which has every number):

| Light | Looks like | In the show | Its rhythm | Lamps |
|---|---|---|---|---|
| moving head (`mover`, 6 kg) | a fat barrel between two arms, a pink ring | a spot going round the way its socket looks, with its cone in the haze and a pool of light where it lands | as bright as the lead; round once in two bars, out and back over four; the show's two colours in turn | one real lamp, moving |
| par can (`wash`, 4 kg) | a short wide can with four flaps, a cyan ring | a soft light of colour over everything round it (8.5 m from a stand, 15 m from the ceiling) | swells on every kick | one real lamp |
| blinder (`blinder`, 7 kg) | a flat box with four round warm lamps | a wide warm white flash the way its socket looks, 26 m; a truss's row of lamps flashes with it | the first kick of every fourth bar, and a section starting | one real lamp, lit for a moment |
| red laser (`laser`, 5 kg) | a long barrel with red rings on a box | one fat red line right across the hall, sweeping from one side to the other, and every body's edge of light red meanwhile | on for the whole of the last bar of every four (the bar before the blinders), the other way each time; only with music | none: two cones |
| disco fan (`dancer`, 5 kg) | a bar with four small heads, four colours | four thin beams, each a colour of its own | jumps to a new figure on every hit of the hat (six figures: open, crossed, left, right, zigzag, up), and as bright as the hat | none: four cones |
| mirror ball (`ball`, 8 kg) | a mirror ball with its motor on top | dots of light over the floor and everybody on it, as far as 12 m round it, and nine thin rays | the dots go round once in eight bars; as bright as the keys | none: a decal and nine cones |

A real lamp lights what it shines on; cones are drawn in the haze and light nothing (`ClubBeams`); the mirror ball's dots are a `Decal`, light laid over whatever is under it. No lamp has a shadow.

In the hands and in the air a light's lens blinks with the same part (`Lights._blink`), and it throws a 2.4 m beam of its own; in the store it glows low (`Lights.STORE_GLOW`).

**Adding a kind** (written at the top of `light_kinds.gd`): a function that builds its look from parts, lying on the floor looking along -Z with a plate at its back (where a socket holds it) and its lens as discs; its id in `LightKinds.IDS`, in `LightSocketPiece.LIGHTS` and the piece's `@export_enum`; and what it does in `LightRig.sort` and `dress` (one of the show's kinds, or a new one in `ClubShow`).

### Sockets

A `light_socket` piece of the level (`src/level/kinds/light_socket.gd`): its place on the floor under where the light hangs, `height`, the way it is turned (the way the light looks), `tilt` (degrees down from level), `form` (`stand`, a pole on the floor with a solid pole and a circle of 0.55 m no guest stands in; `wall`, an arm 0.6 m out from the wall behind it; `truss`, a clamp; `ceiling`, a rod down from the ceiling), `suits` (the kind it is meant for) and `starts` (lit at the start). In the game each is a `LightSocket` (`piece.socket`, `main.lights.sockets`): `called` (the piece's name, and the name of its light in the show), `state` (`EMPTY`, `CATCHING`, `WAITING`, `LIT`), `docked`, `entry`, the signals `caught`, `lit`, `emptied`, and `catch`, `insert(thing, at_once)`, `let_out`, `knock_out(push)`, `light_now`.

How a light gets there (`Lights`, which hears the `Grabber`'s `released`):

- **Let go of** (a tap of R, or put down from the chest): the nearest empty socket within `DROP_REACH` (2.6 m across the floor) and no higher than `HAND_HIGH` (3.4 m) over the player's feet.
- **Thrown** (R held): the socket nearest the middle of the picture, within `AIM_CONE` (0.4 rad; up and down count for half, `AIM_UP`, because the camera looks no further up than 0.35 rad and lights hang high) and `THROW_REACH` (13 m) of the hands; a taken socket counts 0.15 rad further off. Otherwise the socket beside the player, if there is one.
- Its throw is made a throw that gets there in `distance / FLIGHT_PACE` seconds (12 m/s; between 0.3 and 1.2 s), and it is kept on its way every physics frame (`STEER`); within `CATCH_REACH` (0.5 m) it is caught. One that has not arrived half a second after its time is a thing again. A light thrown at nothing that happens to pass within 0.5 m of an empty socket is caught too.
- Caught, it eases into the socket in `SNAP_TIME` (0.12 s), swings (`WOBBLE` 0.45 rad, dying over about a second), and waits for the first bar line that comes at least `LEAST_WAIT` (0.3 s) later (at once, if the song is stopped). Then `LightRig.entry` makes its `ShowLight`, `ClubShow.add` puts it in the list and `fire` gives it its first hit.
- Something that is no light, thrown: it goes for a hung light within `KNOCK_CONE` (0.14 rad) of the picture's middle, the same way, and knocks it out (`knock_out`); thrown at nothing, it still knocks out a hung light it flies into (`KNOCK_REACH`).

While a light hangs, the lamp itself is turned every frame the way its light looks (`ShowLight.looks`), held by its back plate; it is out of the physics world (not processed), and still a thing in `Thing.loose`, so the hands take it if it is in reach.

### The store

A `light_store` piece (`src/level/kinds/light_store.gd`): a rack of four shelves, 1 m deep and 2.62 m high, with a place 0.95 m wide for the light of every socket of the level (so 25 sockets make it seven lights, 6.8 m, wide), like by like, lenses outwards, a strip of the room's neon along each shelf and a sign. It is solid (one block), and guests keep off it and out of the 1.9 m in front of it (0.9 m of its own, `FRONT_ROOM`, and the metre they keep off anything; no more, so that in the playground it takes nothing from the packed floor, whose guests stand where they stood before). A light lying there is frozen (`is_home()`), as the recipe books are on their stand. The tools' place `store` is in front of it.

**H** (`Lights.put_back`, which hears the sandbox's key itself): every light that is not hung goes back to its place there, the one in the hands too. Hung ones stay, as cartridges stay in the stage's slots.

### The game's levels

**The playground** (`levels/playground.json`): the store against the hall's -X wall beside the stand's left end (at x -19.5, z -13.5, facing the hall: 7 m from the left ramp's foot, beside the packed floor's corner), and 25 sockets:

| Where | Sockets (and what each is meant for) |
|---|---|
| Under the ceiling, where the moving spots hung (8.25 m) | `front beam 1` to `4` (z -8.5) and `back beam 1` to `4` (z 4.5), at x ±4.33 and ±13: moving heads. **`front beam 2` and `3` start lit.** |
| Under the ceiling, lower (7 m) | `left wash`, `right wash` at (±8, -3.5): par cans. **Both start lit.** `mirror ball` at (0, -3.5), 7.6 m. |
| Under the stand's truss (5.6 m, looking out over the crowd) | `truss left fan` and `truss right fan` (x ±8): disco fans; `truss left beam`, `truss right beam` (x ±4, tipped 35 degrees): moving heads; `truss blinder` (middle, tipped 21 degrees, where the blinders' light came from). |
| On the side walls | `left laser`, `right laser` (z -6, 5.2 m, looking across the hall, 4 degrees down): the two red lines cross. `left wall fan`, `right wall fan` (z 3, 4.6 m): disco fans. |
| Over the studio's window | `back blinder` (5.5 m, looking at the stand): a second blinder, from behind the crowd. |
| Stands on the floor (2.4 m: by hand) | `left star stand`, `right star stand` at (±10.5, 3.5), looking at the hall's two star platforms: par cans. `left corner stand`, `right corner stand` at (±15, 7.5), looking up over the crowd at the stage: moving heads. |

**The shady club** and **the starter** keep their own fixed rig (`show_light` pieces) and get a store on their -X wall and six sockets each, none lit at the start: a mirror ball under the ceiling, a blinder and two disco fans on the wall behind the stage, a laser on the +X wall, a stand with a par can by the door.

### The default show, and every light hung

The decision the user will feel most. **At the start:** the level's own rig, which is only what is no thing (the edge of light on every body, on the kick; the light on the player), and four lights hung: two moving heads over the front of the floor (the lead) and two par cans (the kick). The hall is as light as before on bodies (the edge and the washes are what lit them), and has two beams where it had sixteen. **The other 21 wait in the store.** With every socket filled the hall has twelve moving heads (eight where they hung before, two from the truss, two from the floor), four par cans, two blinders, four disco fans (sixteen beams on the hat where the truss's fan had eight), two lasers and a mirror ball: everything the show of iteration 9's package E had, at the same places, and the lasers, the ball, the hopping fans, the second blinder and six more lamps on top.

`--all-lights` starts the game so (and `main.lights.install_all()` hangs them at any time: the entry for the god mode panel). It is not the old show to the number: the moving heads are twelve entries of one lamp each, not one of eight, with their own phases; the hat's beams hop on hits instead of opening and closing with the bars; the two colours go from socket to socket. The old kinds are all still in `ClubShow` (`BEAMS` with a count, `FAN`, `WASH`, `BLINDER`), and a level that says them as `show_light` pieces gets them as before: the shady club and the starter do.

### The cost

Measured inside one run, so that a busy machine does not hide it (`dev/light_cost.gd`, `--arg rave-light-cost=90:3`: for each kind, 90 frames with no light hung and 90 with only that kind hung, three times over, the means compared), 400 guests, crowd seed 3, the house song, the default dimmer, 1280 by 720. Milliseconds a frame more with the lights than without; the runs differ by about 0.2 ms between them, so the small ones are "under 0.1":

| Hung | Lights | The frame | Of it the renderer on the processor | On the card |
|---|---|---|---|---|
| every one | 25 | +1.5 to +1.9 | +0.9 to +1.3 | +0.6 to +1.0 |
| moving heads | 12 | +0.9 to +1.1 (0.08 each) | +0.5 to +0.9 | under 0.1 |
| par cans | 4 | +0.2 to +0.7 (0.05 to 0.17 each) | +0.1 to +0.4 | +0.2 to +0.5 |
| blinders | 2 | under 0.2 | under 0.1 | under 0.1 (they are lit a third of a second in sixteen beats) |
| red lasers | 2 | under 0.3 | about 0.1 | under 0.1 |
| disco fans | 4 | +0.1 to +0.3 | +0.1 to +0.2 | none |
| mirror ball | 1 | under 0.3 | under 0.1 | about 0.1 |

Five runs from the dance floor, none on a quiet machine: other agents' test suites ran all night (the load went from 3 to 17 within single runs), which is why they are ranges; the frame without any light hung was 12 to 16 ms in the quiet stretches. The renderer's own timing of itself (the two columns on the right) moved least and is what to trust. `tools/bench.sh --calm 3.5 --counts 400 --views stand,floor --rounds 2 --budget 400:12,1000:14 --song res://songs/house.json --with all-lights --each-off hung` (every light hung, and a run with all of them taken down) got one pair of runs in on a calm machine before the load came back and stayed for the ten minutes it was left waiting: **on the stand, 12.46 ms a frame with every light hung and 11.78 ms with none**, 0.7 ms between them. It never finished, so it printed no worst twentieth and no verdict against the budget; an earlier round of it under load had 16.6 against 13.7 ms on the stand and noise on the floor. Not measured: 3440 by 1440 (the card's share will be more there: the par cans' light and the ball's dots are worked out a pixel), and 1000 guests (the lights do not grow with the crowd, as package E's did not). The default show (two moving heads, two par cans) is about 0.3 to 0.5 ms by these numbers. **To be measured again on a quiet machine before anything is concluded from tenths**: the two commands are in `src/lights/CLAUDE.md`.

**The budget.** Iteration 9's package F proposed 12 ms for the party with 400 guests under a 16.7 ms frame, which keeps 4.7 ms for lights and effects; its show of sixteen lights cost 1.1 to 1.3 ms. A lamp that moves is what costs (0.08 ms each: the renderer works out again what it lights every time it turns; since this package a moving head's lamp is turned every second frame and its cone every frame, `ClubLook.LAMPS_TURN_EVERY`, which took a quarter off), then a lamp that reaches far (a par can under the ceiling), then nothing much: cones and the decal are next to free. So a level has room for (`LightSocketPiece`, held by its `_check`, in the editor too):

- **28 sockets** in all (`MOST`),
- of them **12 meant for moving heads** (`MOST_MOVING`: about 1 ms),
- **20 for lamps** in all, moving heads, par cans and blinders (`MOST_LAMPS`: about 1.6 ms),
- **2 for mirror balls** (`MOST_BALLS`: their dots are laid over everything under them, twice over where two overlap).

That is about 2 ms with every socket filled at the worst mix, under half of what the budget keeps. The playground uses 25, 12, 18 and 1. The check goes by what a socket is meant for; a player who hangs moving heads in every socket of a level made of fans is over it, and nothing stops them.

### Tunable numbers

`Tunables.groups()` has three groups more (desk mode's `tuning.ini`, and the god mode's sliders): `[LightRig]` (every kind's strength at rest and on a hit, how its beams swing, how long and wide they are, every how many bars a blinder and a laser fire and on which), `[Lights]` (the hands' reach for a drop, the aim's cone and reach, the flight, the catch, knocking out, the lens in the store and in the hands, the beam of a light in the hands) and `[LightSocket]` (the snap, the swing, the least wait before the bar line, the ring, the lens of a hung light, the burst). `ClubLook` gained `LAMPS_TURN_EVERY`, `LINE_TINT` and `LINE_EDGE` (how red everybody's edge is while a laser is on). The lights that hang take `LightRig`'s numbers again every half second.

### Decisions the user might overturn

- **Which lights start hung** (two moving heads, two par cans). Fewer would make the first light a bigger moment and the start darker; the washes are what light the crowd on the kick, so they stayed.
- **Throwing from 13 m.** It makes hanging fast ("for my playground i want to be able to do things fast") and takes the walk out of all but the far lights; 6 m would mean carrying every lamp under its socket. `Lights.THROW_REACH`.
- **Aiming by looking.** The socket nearest the middle of the picture is the one; its ring says so. There is no crosshair.
- **A light is knocked down by throwing something at it**, and a socket out of reach has no other way down (no pull, no ladder). It is funny on paper; whether it is findable without being told is open.
- **Any light fits any socket.** A mirror ball on a wall arm hangs under it and its dots reach only as far as the wall; a laser under the ceiling draws its line down the hall. Nothing says no.
- **The laser is the last bar of every four**, a whole bar of red sweeping line before the blinders' bar, kick or no kick, and only when music plays. "Every 4 bars a big red line" could also be a flash on the one.
- **Two blinders** in the full show, one of them behind the crowd: every fourth bar the whole hall is lit warm white for a third of a second. It is what a blinder is; it may be too much.
- **The mirror ball follows the keys**, which a song may not have: it is at a third of its brightness then. The snare and the bass drive no light that is a thing (they have the neon and the floor's colour).
- **H leaves hung lights hung.** Taking them all down is `take_all_down()`, which nothing in the game calls yet.
- **The store is one rack on the wall by the stage's left end**, 6.8 m wide. Lights in a cage, a van at a door, a store on the stand: all one piece of the level kit to move or redraw.
- **Nothing on the screen says "look at a ring and hold R"** until a socket is aimed at (then the hint for the hands changes, and the ring is bright). Somebody who never looks up with a light in the hands is not told.
- **The rings glow all the time**, low: 25 small rings in the dark hall, there to be found. They could show only while a light is in the hands.

### Edits outside `src/lights/`, the two level kinds and the room's show

- `src/main.gd`: `var lights: Lights`, made after the cartridges (`Lights.new(player, room)`), and the hint for the hands goes through `lights.hint_for` as it goes through the cartridges' (7 lines).
- The god mode panel (iteration 12, merged while this was built): `Lights` joins `GodBook.GROUP` and adds the section "Lights to hang" to the WORLD page itself (`lights.hang`, `lights.down`, `lights.give`, `lights.kind`, `lights.strength.mover` ... `.ball`); nothing in `src/god/` was changed but a line of its `CLAUDE.md`.
- `src/crowd/near_and_far.gd`, `look_at_some`: a guest out of the picture counts as two and a half times as far as it stands, and that was so even for one standing beside the player; now the sixteen nearest the player (`Crowd.BODIES`: how far the sixteenth stands is worked out once each time the whole crowd has been looked at) count as far as they stand, in the picture or not (a dozen lines). The store and the stands moved the spots of the hall's looser guests (their dice fall differently once a spot is refused), and with the new crowd `test_the_far_crowd.gd`'s "the sixteen nearest the player are built in the darkest club" failed at the door: a guest beside the player, out of the picture, was among them, drawn by the card, with no body to bump into. Package F promised those sixteen; the code now keeps the promise whatever the crowd. (Counting every guest by its distance from the player, the first fix tried, kept it too, but put more of the guests behind the player near and fewer of those in front, and `test_glances.gd`'s share of eyes on the stand fell to its line: taken back.)
- `src/level/level_facts.gd` (the sockets and the stores among the facts; what guests keep off round a store), `src/level/level_kinds.gd` (two lines in the table).
- `src/core/tunables.gd` (three groups), `tools/launch.py` (the line "Lights hung", a preset, its self-test).
- `dev/rave.gd` (the cues' arguments), `dev/rave_lights.gd`, `dev/light_cost.gd`, `dev/rave_bench.gd` (`rave-off=hung`, `hung-mover`...), `dev/light_run.input`.
- `src/room/club_look.gd`: the numbers of the lights that became things are `LightRig`'s now (`MOVERS`, `MOVER_*`, `WASH*`, `CONE_*`, `TRUSS_BEAMS`... are gone from it).
- Tests: `tests/test_lights_as_things.gd` (new), `tests/test_club_lights.gd` (starts with every light hung, and finds lights by their sockets' names), `tests/test_levels.gd` (the playground's facts, the shady club's 48 pieces).
- `src/props/sandbox.gd` was not touched: H is heard by `Lights` itself.

### Tests

`tests/test_lights_as_things.gd`, eight, through the real game with the real `grab`, `let_go` and `put_back` actions: a light taken off the store's shelf, carried to a stand, let go of, caught, lit on the bar line (waiting for `lit`; the bar's phase then is under a third), one more entry in the show under the socket's name, following its part; a light thrown at the truss's socket from 10 m with the camera turned to it, caught and lit, and a second one thrown there taking its place; a light taken off a stand by hand and one knocked out from under the truss by a thrown chair, which falls; H; the default show (four hung, 21 at home in the store) and every light hung (25 lit, the kinds each socket is meant for, more lamps and beams than at the start, the lead, the kick, the hat, the keys and the bars all followed, the laser on the last bar of four and out in between, everybody's edge red meanwhile, the blinder on the first, the ball's dots) and all down again; a level with no sockets and no store (and one with sockets and no store saying so); what the two pieces say is wrong (outside the hall, too low, in the ceiling, a kind there is not, one socket and one moving head too many, an empty store), that they are drawn in the editor, and that a socket's data comes back the same; and the god mode panel's entries (every light hung and down, a laser given, a kind's strength set and read back on the TUNE page and by the lights that hang, no entries in a level with no sockets). The hints for the hands are read in the first two. `tests/test_club_lights.gd`'s five run with every light hung.

### Clips and pictures

In this worktree, under `.shots/` (not in git):

- `clips/light-run.mp4` (14.5 s; sheet `light-run.sheet.png`): the whole loop with the house song and the full crowd: the mirror ball taken off the store's shelf, carried into the crowd, the camera turned up to its socket, the throw, the catch, the bar line, the dots over the floor and a turn of the camera to look at them. Made with `dev/light_run.input` (the command is in `src/lights/CLAUDE.md`).
- `clips/show-grows.mp4` (61 s; sheet `show-grows.sheet.png`): the hall from the back, starting with the default show; a light is hung every two bars for the first of each kind (the mirror ball, a laser, a fan, the blinder, a par can on a stand, a moving head), then one a bar until all 25 hang. (Recorded before the two merges with main, which changed nothing of the lights; the others after the first.)
- `clips/lights-all.mp4` (16 s): every light hung, from the same place.
- `clips/kind-mover.mp4`, `kind-wash.mp4`, `kind-blinder.mp4`, `kind-laser.mp4`, `kind-dancer.mp4`, `kind-ball.mp4` (9 s each, with their sheets): each kind alone, in every socket meant for it, nothing else hung: what each does and when.
- `lights/default-30/`, `lights/all-dimmer-0/`, `all-dimmer-30/`, `all-dimmer-100/`: the default show, and every light hung at the darkest, the default and the house lights; `lights/store/`: the store; `lights/truss-close/`, `stand-close/`: lights hanging under the truss and on a stand; `lights/kind-mover/`: the moving heads alone; `lights/throw/`: a light in flight from the store to the truss; `lights/god/`: the panel's section; `lights/sketch/`: the playground as the editor draws it, with its sockets and its store.

### What nobody has verified

Everything about how it feels. Nobody has carried a light with the keys, aimed with the mouse, or watched a throw: the flight, the snap, the swing, the charging lens and the burst were seen in stills a few frames apart and in clip sheets a second apart. Whether the lights sit on the beat was not heard and not seen moving: the laser's bar and the blinder's kick are tested by numbers, the fans' hops on the hat are not tested at all beyond "brighter with it" (they are counted from the hat's level rising, which was never checked against a busy hat line). Whether the six kinds can be told apart from across the hall was judged from sheets. Whether aiming by the picture's middle picks the socket the player means, with 25 of them, is unknown: the tests aim straight at one. Whether a blinder behind the crowd is a thrill or a nuisance, whether the rings are findable or clutter, and whether the store is in a good place, are the user's to say. The editor's side of the two pieces was run headless (`tools/level.sh kit`, and a test that sketches them): nobody has dragged one in Godot's editor.
