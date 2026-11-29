# Iteration 12: the god mode panel

Asked for by the user on 2026-11-28. Queued: it starts when the desk tools (live tuning: a registry of the numbers tuned by taste) are merged, because the panel shows those too.

## Goal

One proper panel for playing god in the playground, in place of lines of floating text with keys: switches, buttons and sliders for everything the sandbox can do, with a nice feel, like a mod menu. Anything new the game learns to do gets a line in it.

## What the user said (2026-11-28)

> "we need to level up our game with the god mode console. It's just floating text with keys and what they do, we need a proper god mode panel, you know like some GTA mod to turn on and off feature, mess with game core stuff through some nice UX, toggle things on, pop things, turn on gravity, etc you follow?"

And, the same message, about a happy accident (the game stuttering while the lead ran tests on the same machine):

> "Someting funny happen, when you made that change while i was playing, the game got buggy, the animatiosn felt a bit broken, everything moved, like actually bugged, and it was fun af, because the world is so wacky and being in an alien party with hundreds of wacky aliens dancing to an hyptonic EDM song is funny as hell. And it fits the world so well, because it could be like "alien drugs" that glitch and bug everything, we can use it with FX, with just something funny to happen once in a while or something you can turn on and off, idk, in the god mode obviously will be switches, but for the actual game will be included somehow in the progression as something."

What it looked like, asked by the lead:

> "Right the audio kept playing perfectly, but the world got buggy, yea aliens start dancing weird, maybe with just a few frames like 2 o 3, felt like those fast flash animation smiling friends style, and then the whole world moved top and bottom leaving actual blank screen with the game as a weird block of 100 px width, like actually buggy stuff, but the music playing and the game kinda still working and recovering, it was fun as hell"

So two different things, both to try on purpose: **the bodies animated on a few frames** (poses held and snapped, like cheap fast Flash animation, while the music, the camera and the player stay smooth), and **the picture itself breaking** (the whole image sliding up and down, squeezed into a narrow block with blank screen round it, then recovering), like a TV losing its hold. The music is never touched.

Earlier (the note "Full steam release"): "I use my god dj playground to have fun with the mechanics". And about game modes later: "other game modes would let you just make music ... other a full madness of a place".

## Rules

1. **Everything in the panel is an entry in one registry**: a name, a group, what it is (a switch, a button, a slider, a choice), how to read it and how to set it. A feature adds itself with a few lines; the panel is built from the list. The keys that exist keep working and are shown beside their entries.
2. **The game goes on while it is open** (the music, the crowd, the player): it is a mod menu over a live party, not a pause screen. Opened and closed with one key from anywhere on foot; worked with the mouse, and with the keyboard alone.
3. **It is the playground's, not the game's**: nothing in it is a decision about the real game's progression. But it is built as real UI in the game's look, because a "sandbox mode" for players may grow out of it.
4. **Nothing it can do may leave the game broken**: every switch can be switched back, and one entry puts everything back as it was.
5. **Tests, screenshot runs and clips are unchanged** unless they open it.

## Packages

### A. The panel

- [ ] The registry, and the panel built from it: groups, switches, buttons, sliders, choices, a search or quick filter if it earns its place, what each key is.
- [ ] Everything the sandbox does today, as entries: things (which kind, how many), guests (drop one in, how many in the room, the seed, knock everybody over), cartridges, gravity, the lift-off, the hall's lights (the dimmer as a slider, house lights), the next song and the list, the stage's side, the laptop's effects as holds and as latches, put everything back, hide the UI, the level (which one, load it).
- [ ] New toys that are cheap once there is a panel (the agent proposes and builds a handful): make the guest in front of the player a star, everybody a great dancer, giant or tiny guests, time slower or faster, the frame rate counter and what the room costs.
- [ ] The numbers tuned by taste (the desk tools' registry), as sliders in their groups, with "back to default".
- [ ] **Glitch the world, as experiments to react to**: switches that try to make on purpose what the user saw by accident, each on its own switch with a strength slider: the bodies danced on a few frames (poses held for a few frames and snapped, near and far aliens alike, the rate a slider: "smiling friends style"); the picture losing its hold (the whole image sliding up and down, squeezed to a narrow block with blank screen round it, coming and going by itself, recovering); and one or two of the agent's own (bodies lagging and snapping, each alien's dance clock drifting). A "trip" button that runs a few of them for some bars and lets the world recover. Nobody knows yet which is the fun one: the user picks. The picture's break respects `PostFx.steady` (not while working an instrument) and is another full-screen pass done the way `DeckFx` is.
- [ ] The floating hint lines slimmed to what the hands can do and the panel's key.

Not in it: glitches as part of the game's progression, or as effects of the laptop (the FX rework, parked: `docs/vision.md`).
