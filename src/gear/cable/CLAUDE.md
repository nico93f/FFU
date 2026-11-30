# `src/gear/cable/`: the cables from the easy machines into the real instruments

Loaded when you work under `src/gear/cable/`, after `src/gear/CLAUDE.md`. The studio's set of them (which machine, which jack, the hands, H, the god mode entry) is `StudioCables` in `src/studio/`. The spec is `docs/specs/19-real-instruments-easy-inputs.md`, "As built by package E".

## What exists

Iteration 15's package E: **a real cable from each easy machine into the real instrument it writes into**. It comes out of the machine at a sign on its far edge (`CableOut`: INTO SYNTH 1, lit in that instrument's colour, a SEND lamp; printed on its back too, for the room), lies on the floor as a rope (`CableRope`, drawn by `CableLook` and `shaders/cable.gdshader`), and ends in a plug (`PlugThing`, a thing like any other, flagged with the machine's name) that sits in a jack on a synthesizer or the drum machine (`CableJack`: FROM LUG on a sign over it, a ring of light round the socket). `GearCable` ties them together and is the one place that tells the machine's plug where it goes (`GearPlug.plug_into`, `pull_out`). A light runs down the cable from the machine to the jack every time the machine writes (`GearPlug.wrote`).

## Layout

- `GearCable` (a `MeshInstance3D`, `top_level`): `machine`, `plug` (its `GearPlug`), `out` (`CableOut`), `called` (LUG), `kind` (`CableJack.Kind`), `usual` and `jack`, `thing` (the `PlugThing`), `rope`; `lay(to, pool)` once, `relay()` (laid along the floor again to where its plug is), `plug_in(jack)` (one already there is `knock_out`ed), `pull_out()`, `is_home()`, `running()` (lights on their way). Past `rope.most` it pulls: the plug out of the hands (`yanked`), a loose one back.
- `CableRope`: `COUNT` points, Verlet with gravity, `ROUNDS` of distances and (every other one) the room and the player's body, grip on the floor, held at both ends with a straight stub out of each; `length` from `natural` up to `most` (stretched as pulled, slack given back slowly; `thickness()` thinner as it stretches); `strain` past `most`; asleep when still (`asleep`, `wake()`), woken by an end moving or the player's body moving into it.
- `CableRoom`: the furniture as boxes and upright cylinders gathered once from the static bodies under the nodes given (`gather`), on a floor grid of half a metre; `push_out(point, radius)`, `inside(point)`; the floor's height.
- `CableLook`: the one mesh every cable is drawn with (rings that only say how far along and where round), and a cable's own `ShaderMaterial`; `show(paint, rope)` hands the shader the points and a side vector at each (carried along so it does not twist).
- `CablePlate`: the sign at either end (a word over a name, lit rim, lamp; `say`, `flash`, `refuse`, `says()`); `CableOut` (the machine's end), `CableJack` (the instrument's: `kind` SYNTH or DRUMS, `docked`, `calling`, `mouth()`, `out()`, `takes(cable)`, `arrive()`, `refuse()`).
- `PlugThing` (a `Thing`: `cable`, `jack`, `tail()`, `seated(mouth, out)`, `plug_kind()`), `PlugPool` (a pool of its own).

## Gotchas

- A plug in a jack is a frozen thing with no collision layers that stays in `Thing.loose` (as a hung light does): the hands take it like anything in reach (F: "unplug"), and nothing knocks it out but another plug sent to its jack.
- The cable is drawn on the graphics card from uniform arrays of its points (`world_vertex_coords`): `CableRope.COUNT` and the shader's `COUNT` must be the same number, and the mesh instance's `custom_aabb` is the rope's box (set as it moves), or the cable is culled while in view.
- The cables' physics runs after the player's (`process_physics_priority` 10): the plug in the hands is placed by the `Grabber` in the player's physics frame, and the rope's end follows it in the same frame.
- The room is gathered once, on the cables' first physics frame (`StudioCables`), from the static bodies under the studio and the library of cartridges: something solid made later is not known to them, a moving body (`AnimatableBody3D`: the door's leaf) never is, and nor are things (a cable lies under a chair). A shape that is neither a box nor a cylinder stands in as the box round it.
- A rope sleeps once still; a test that wants the cables at rest waits for `rope.asleep` on each (`test_each_easy_machine_starts_cabled_into_its_usual_instrument`).
- The player's body pushes a cable only from a knee's height up (`CableRope.KNEE`): lower, the cable passes under their feet (they tread on it).
- A plug teleported far (`player.stand` with it in the hands) stretches the rope to the end in one frame; only the straight distance between its ends past `most` pulls it out of the hands.
