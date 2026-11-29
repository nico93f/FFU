# `src/lights/`: lights as things

Loaded when you work under `src/lights/`, after the root `CLAUDE.md` and `src/CLAUDE.md`. The show the lights join (`ClubShow`, `ShowLight`, the dimmer) is in `src/room/CLAUDE.md`; the two kinds of level piece (`light_socket`, `light_store`) are in `src/level/kinds/`; things, pools and the hands in `src/props/CLAUDE.md`. The spec is `docs/specs/17-lights-as-things.md`: "As built by package A" has every kind, the sockets, the store, the numbers and what each light costs.

## What exists

**Lights as things** (iteration 13, package A): most of the hall's lights are **things** (`LightThing`, six kinds: a moving head, a par can, a blinder, a red laser, a disco fan, a mirror ball) that wait in **the store** (a rack of shelves by the stage, the level's `light_store` piece) and are hung in **sockets** (the level's `light_socket` pieces: on a stand, a wall, under a truss, under the ceiling). The player takes one (F), carries it overhead, and lets go of it beside a socket in reach (R) or throws it at one out of reach (hold R, looking at it): it flies there, snaps in, charges up, and **on the next bar line it is lit**: an entry in the hall's show (`ClubShow.lights`) that follows its part of the song. A light is taken down by hand (F, in reach), knocked down by anything thrown at it, or bumped out by another light sent to its socket. The hall starts with a default show (the sockets whose `starts` is on) and the rest of the lights in the store; `--all-lights` starts with every light hung. It is `main.lights` (`Lights`).

What each kind does (`LightRig`): moving head, a beam going round the way its socket looks, as bright as the lead; par can, a wash of colour on the kick; blinder, a warm flash on the first kick of every fourth bar; red laser, one fat red line right across the hall for the last bar of every four, sweeping, with every body's edge red meanwhile; disco fan, four thin beams of four colours in a new figure on every hat; mirror ball, dots over the floor and the crowd going round with the bars, as bright as the keys.

## Layout

- `lights/` — `LightKind` (one kind as data: its thing, its lens, where a socket holds it, where its light comes out), `LightKinds` (the six there are, each a function that builds it from parts; **adding a kind** is written at its top), `LightRig` (what each does once it hangs: its `ShowLight`, and every number of it, tunable), `LightThing` (a `Thing` with a lens that glows, a home in the store, the socket it hangs in), `LightPool` (a pool of its own), `LightSocket` (the place a light hangs: the catch, the jolt, the wait for the bar line, lighting it, turning the lamp the way its light looks, its ring), `Lights` (`main.lights`: the stock, following what leaves the hands, the aim and the flight, knocking out, H, `install_all`, `take_all_down`), `shaders/lens.gdshader` (the one paint of every lens and every socket's ring).
- `src/level/kinds/light_socket.gd`, `light_store.gd` — the two pieces (`LightSocketPiece`: its form, height, tilt, the kind it `suits`, whether it `starts` lit, and the budget its `_check` holds a level to; `LightStorePiece`: the rack, as wide as the level has sockets, `home_of`).
- `dev/rave_lights.gd` — `dev/rave.tscn`'s cues for them.
- Tests: `tests/test_lights_as_things.gd` (through the real game, with real `grab` and `let_go`), and `tests/test_club_lights.gd` (the show, with every light hung).

## Commands

`tools/shot.sh` and `tools/clip.sh` with `res://dev/rave.tscn` (the rest of its arguments are in `tools/CLAUDE.md`):

- `--arg all-lights` (the game's own `--all-lights`): every light hung from the start. `--arg rave-lights=none` takes every light down (the default show's too), `--arg rave-lights=laser` (or `mover*4`) hangs only the lights of one kind, each in a socket meant for it: a kind alone, for a picture or for measuring.
- `--arg "rave-light=300:laser:left laser"`: at frame 300 a laser is hung in the socket called `left laser`, as if it had just been caught, and comes on at the next bar line (`:now` after it: at once; `-` for the kind: the one the socket is meant for). `--arg "rave-unlight=600:left laser"` knocks it out. The playground's sockets: `front beam 1` to `4`, `back beam 1` to `4`, `left wash`, `right wash`, `mirror ball`, `truss left fan`, `truss left beam`, `truss blinder`, `truss right beam`, `truss right fan`, `left laser`, `right laser`, `left wall fan`, `right wall fan`, `back blinder`, `left star stand`, `right star stand`, `left corner stand`, `right corner stand`.
- `--arg rave-place=store` stands the player in front of the store, facing it (`--input 20:grab` takes the light in front of them); `--arg "rave-place=socket left corner stand"` a step behind a socket, looking the way it looks; `--arg rave-hand-light=mover` hangs a moving head in front of the player's chest to be grabbed. `--arg rave-view=store` and `rave-view=lights` are the level's views of the store and of the whole rig from the back of the hall.
- From the store to the truss, with the real keys: `--arg rave-place=store --input 20:grab,60:look=1122x-120,150:let_go+,185:let_go-` (take a light, turn round and look up at the truss, wind up, throw: it flies into `truss left fan`).

## Gotchas

- A light is caught by a socket only just after it has left the player's hands (`Lights` hears the `Grabber`'s `released`, as the slots and the star spots do): one lying about, or knocked against a socket, does not go in. A test lets go of it with the real `let_go` action beside a socket, or puts it in with `socket.insert(thing)` (which waits for the bar line like a catch) or `socket.insert(thing, true)` (lit at once).
- It is lit on the next bar line that comes at least `LightSocket.LEAST_WAIT` after the catch (at once if the song is stopped): a test waits for the socket's `lit` signal (or `state == LIT`), never for a time. `club.find(socket.called)` is its entry from then on, and null before.
- A throw is aimed with the camera that follows the player (`main.rig.camera`, whatever other camera is looking on): the socket nearest the middle of the picture, across counting in full and up and down for half (`Lights.AIM_UP`: the camera cannot look further up than 0.35 rad). A test turns `rig.yaw` and `rig.pitch` and waits for the camera to catch up with a player who was put somewhere else (`_look_at` in the test), and asks `lights.target`.
- A hung light is a frozen body with no collision layers (nothing bumps into a lamp on its bracket) that stays in `Thing.loose`, so the hands take it like anything in reach; a light lying in the store is frozen too (`is_home()`), as the recipe books are on their stand. Whatever loops over loose things skips the frozen ones already.
- What knocks a hung light out is found by following what the player threw (for `Lights.WATCH_FOR` seconds), not by the physics engine: junk that drifts into a lamp in the low-gravity moment does nothing.
- One light a socket, and a socket's entry in the show is named after the socket (`socket.called`, the piece's name in the level): two lights never share a name. The entry is made when the light comes on and is gone the moment it comes out; `ClubShow.add` and `remove` change the list by one without making the other lamps again.
- Every socket has a light of its own, of the kind it `suits` (`Lights.stock`): the store's stock follows from the level's sockets, and the store is as wide as they need. A socket whose light is not hung at the start needs a store to wait in: a level with sockets and no store has those lights nowhere (parked), and its check says so.
- H lays every light that is not hung back in the store, the one in the hands too, and leaves hung ones hung (`Lights` hears the sandbox's key itself; `Sandbox` knows nothing of lights).
- The lights' kinds are built lying on the floor looking along -Z with a plate at their back (`LightKind.tail`): a socket holds a light by that plate and turns the whole lamp the way its light looks (`ShowLight.looks`, which `ClubShow` writes every frame). A mirror ball `hangs`: its tail is its top.
- Lenses and rings share one material with instance parameters (`LightThing.paint()`), unshaded: they glow whatever the dimmer. A light's body is drawn with the things' one material like any junk.
- `LightRig`'s numbers are tunable (`[LightRig]`); the lights that hang take them again every half second (`Lights.DRESS_EVERY`), so a change shows without hanging them again. A mirror ball's reach is the exception (its dots are laid out when it is hung).
- The budget (`LightSocketPiece.MOST`, `MOST_MOVING`, `MOST_LAMPS`, `MOST_BALLS`) is what the piece's check holds a level to; the numbers behind it are in the spec, "The cost".

## Elsewhere

- The show's kinds of light (`ShowLight.Kind`), the dimmer, what the room follows: `src/room/CLAUDE.md`.
- Adding a kind of level piece, `tools/level.sh tidy` and `kit`: `src/level/CLAUDE.md`.
- `Grabber` (reach, `released`, `forget`), `ThingPool`: `src/props/CLAUDE.md`.
