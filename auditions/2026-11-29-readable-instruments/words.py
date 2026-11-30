"""Every word of the pictures and of designs.md, in one place."""

from __future__ import annotations

import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

SYNTH_TODAY = (
    "SYNTH 2 focused, at 1280 by 720. The camera looks down at an angle: the top row leans away and shrinks, "
    "the cartridge slot is cut off, and the small lettering (TWICE, MUTE, KNOBS, OCTAVE) is 7 to 10 pixels tall."
)

SYNTH_FULL_ITEMS = [
    ("THE INFO STRIP", "Along the top of every instrument. The pointer is on CUTOFF: its name, its value, one line of what it does, a picture of its effect, and how to work it."),
    ("SECTIONS", "Every group of parts sits on a plate with its name on a strip of its colour: SOUND, KNOBS, PLAYING THE KEYS, LOOP. The colour is the same on the big screen."),
    ("A STRIP OVER EVERY KNOB", "Its name and its value, lit. No letter on the face under 10 pixels tall at 1280 by 720, where today's smallest are 6. The paged knobs say their page in the plate's name: KNOBS: FILTER, PAGE 1 OF 11."),
    ("THE FACE SWITCH", "SIMPLE or FULL, always at the top right."),
    ("THE SAME PLACES ON EVERY INSTRUMENT", "The cartridge at the top left, the loop at the bottom left (PLAY, REC, LENGTH, the bars), this track's MUTE, SOLO and WIPE at the bottom right. Learn one, know them all."),
    ("THE BIG SCREEN", "NOTES, SOUNDS and SHAPE as three real buttons, each with its key on a green cap, where today they are a line of small print on the screen."),
]

SYNTH_SIMPLE_IDEA = (
    "The same synthesizer with the switch on SIMPLE: what a beginner needs to play, pick a sound, shape it a little and loop it, "
    "each part half as big again. Nothing on it is new: every part is a part of the full face."
)

SYNTH_SIMPLE_ITEMS = [
    ("THE INFO STRIP", "The pointer is on BRIGHT. It says what BRIGHT is called on the full face: the filter's CUTOFF. A beginner learns the real names as they go."),
    ("SIMPLE", "One press and the face is full again: the parts that were hidden fold back in where they always are."),
    ("SIX KNOBS", "BRIGHT, FADE IN, TAIL, GRIT, ECHO, SPACE: the six a sound is most often shaped with, in plain words, each in its section's colour, its real name under it."),
    ("THE SOUND", "Its name, big, and BACK and NEXT through the sounds (all of them are on the big screen's SOUNDS page)."),
    ("THE BIG SCREEN", "NOTES to draw notes on the piano roll, SOUNDS to pick one, SHAPE for the six knobs with their pictures."),
    ("THE LOOP", "PLAY, REC, LENGTH and the eight bars in one row. Put away on SIMPLE: the steps, the knobs' pages, CHORD, VELOCITY, HOLD, CHANCE, CLEAR and OCTAVE."),
]


DRUMS_TODAY = (
    "The studio's drum machine focused, at 1280 by 720. The grid reads. The knobs at the top right lean away so steeply that "
    "KIT, TEMPO, SWING, ROLL and FILL LEN are 6 or 7 pixels tall and the knobs themselves crescents, THE VOICE hides behind the slot's WRITE, and MUTE and SOLO are cut off at the edge."
)

DRUMS_FULL_ITEMS = [
    ("THE INFO STRIP", "The pointer is on the clap's fifth step: what is there (a hit, at 100), what a click and a drag do, and that row's hits as a picture."),
    ("THE FACE SWITCH", "At the top right, as on the synthesizer."),
    ("THE DRUM", "The eight knobs of the drum chosen, each with its strip; the plate says which drum and which page. Beside it THE WHOLE KIT (KIT, TEMPO, SWING) and PLAYING LIVE (ROLL and FILL, with their speed and length)."),
    ("THE BEAT", "Eight rows: each drum's name big on its pad with its key on a cap, M and S, sixteen steps in four beats."),
    ("THE PADS SHOW, AND HOW HARD", "VELOCITY, CHANCE, REPEAT and NUDGE (keys 1 to 4), GHOST and ACCENT: plates of their own beside the grid."),
    ("THE LOOP", "PLAY, REC and LENGTH where they are on the synthesizer. Beside it which bar the pads show, FOLLOW and CLEAR; at the right this track's MUTE, SOLO and WIPE."),
]

DRUMS_SIMPLE_IDEA = "The switch on SIMPLE: the beat, and the four knobs a drum is most often changed with, big. The grid stays whole: it is the drum machine."

DRUMS_SIMPLE_ITEMS = [
    ("THE INFO STRIP", "The pointer is on TAIL: how long the kick rings, and what it is called on the full face, DECAY."),
    ("SIMPLE", "One press and the full face is back."),
    ("THE DRUM", "Four knobs: SOUND, LOUD, PITCH and TAIL (on the full face SOUND, LEVEL, TUNE and DECAY)."),
    ("THE WHOLE KIT", "KIT, TEMPO and SWING."),
    ("THE BEAT", "The eight rows, their names bigger, with M and S."),
    ("THE LOOP", "PLAY, REC, LENGTH and the bars. Put away on SIMPLE: the drum's other knobs and pages, the four views of the pads, GHOST and ACCENT, ROLL and FILL, FOLLOW and CLEAR."),
]


SHAPE_TODAY = (
    "SYNTH 2's SHAPE page at 1280 by 720 (the camera already leans in square to the big screen). Every knob of the sound at once: "
    "about 60 knobs in 12 sections, not in the order the sound goes through them, the knobs' names about 7 pixels tall and their values smaller (FM FADES, TINE PITCH, VEL TO LEVEL)."
)

SHAPE_FULL_ITEMS = [
    ("THE INFO LINE", "Over the page, as on every face: the knob's name, its value, what it does, and how to work it. The page has a line today; it gets the words of what the knob does."),
    ("THE SOUND'S PATH", "Every section a tile, top to bottom in the order the sound goes through them: MAKE THE SOUND, SHAPE IT, MOVE IT, FINISH IT. Each says what its section does now (SAW, LOW 520 Hz, OFF) and is lit while it does something. Up and Down walk along it."),
    ("TWO SECTIONS OPEN, LARGE", "A click on a tile opens it with the one that moves it (the filter with its envelope, an oscillator with the other): knobs twice today's size, each with its strip, the picture big. Iteration 16's modulation would add its tile under MOVE IT."),
    ("THE FACE SWITCH", "On the screen's row too: SIMPLE shows the six knobs of the simple face (below)."),
]

SHAPE_SIMPLE_ITEMS = [
    ("SIX TILES", "BRIGHT, FADE IN, TAIL, GRIT, ECHO, SPACE: the simple face's six knobs, each with the picture of what it does and its real name on its strip. The pointer is on TAIL: the envelope's last stage lights up."),
]


LUG_TODAY = (
    "The Lug focused, at 1280 by 720: half the picture is floor, the face leans away, and its small lettering is a few pixels tall "
    "(CHORD PROGRESSION, A HOME, E NEXT, KICK, TWICE)."
)

LUG_IDEA = (
    "Package F's face for the Lug, as you approved it (a screen of SYNTH 1's notes, INTO SYNTH 1 and its lamps, the grooves, "
    "TAKE BACK), set out by the same rules as the real instruments. An easy machine has one face: no switch."
)

LUG_ITEMS = [
    ("THE INFO STRIP", "As on every instrument. The pointer is on BOUNCE: what a click sends, and where."),
    ("PLUGGED INTO", "At the top right, where a real instrument has its face switch: INTO SYNTH 1 with its SEND light, and the three lamps, the cable leaving from it."),
    ("SYNTH 1'S NOTES", "Package F's screen, on a plate of its own: the bass line under the song's chords, the note moved by hand in orange, the dashed box of what the next groove writes."),
    ("GROOVE", "Four cards, each showing the rhythm it sends; the knob for SYNTH 1's sound beside them, its five words big; the chord's notes under them."),
    ("THE SAME PLACES", "PLAY and SYNTH 1's REC at the bottom left, MUTE, SOLO and WIPE at the bottom right, as on the synthesizer and the drum machine."),
    ("TAKE BACK", "Your answer to package F's second choice: puts back what the last write replaced. With OCTAVE and PUMP, on a plate called MORE."),
]


USER_WORDS = (
    "“Complex instruments have a lot of knobs and it's not very clear what each of them does ... We need to make the interface of the "
    "instruments much easier to see, to understand and to use, even for real pros ... Or maybe we need like a simplified version and a full "
    "version that you can easily toggle.”"
)

COVER_BLOCKS = [
    ("SQUARE ON", "Sit at an instrument and the camera looks straight at its face, which fills the screen: nothing leans away, nothing of the neighbours. A click on a section's name moves in on it."),
    ("LABELS THAT READ", "Every group of parts on a plate with its name; every knob with a lit strip of its name and value; no letter under 10 pixels tall at 1280 by 720; the same things in the same places on every instrument."),
    ("THE POINTER SAYS IT", "The part under the pointer lights up, and a strip along the top says its name, its value, what it does in one line, with a picture of its effect."),
    ("SIMPLE AND FULL", "A switch on every real instrument. SIMPLE is the full face's most used parts, big, in plain words with their real names under them. FULL is everything, readable."),
]

COVER_CHOICES = [
    ("A", "One SIMPLE / FULL switch for the whole game, or one on each instrument.", "10"),
    ("B", "The pointer's words on the instrument, or on a tag by the pointer.", "11"),
    ("C", "A simple knob is one real knob, or a macro that turns several.", "12"),
]

COVER_PAGES = "02 the camera. 03 and 04 the synthesizer. 05 its SHAPE page. 06 and 07 the drum machine. 08 the Lug. 09 what the pointer shows. 10 to 12 the choices."

CAMERA_TODAY_SYNTH = (
    "SYNTH 2 at your 3440 by 1440. The face is a trapezoid, its top row leaning away; SYNTH 1's PLAY, REC and CLEAR are in the picture at the left; "
    "the cartridge slot is cut off at the top."
)

CAMERA_TODAY_DRUMS = "The drum machine at 3440 by 1440: a third of the picture is floor, and the knobs at the top right lean away so far that their names are smudges."

CAMERA_ITEMS = [
    ("SQUARE ON", "The camera looks straight at the instrument's face, along the line square to it, so every label is the same size and none leans away: as Keep Talking and Nobody Explodes frames a module, and Flight Simulator its instrument views."),
    ("THE FACE FILLS THE SCREEN", "The face and nothing else, edge to edge, whatever the screen's shape: it fits the height on your 3440 by 1440, the width on a 1280 by 720. A long lens from further back keeps the far edge as big as the near one."),
    ("ZOOM ON A SECTION", "A click on a section's name and the camera moves in square on that section, as it leans in to the big screen today: the knobs three times as big. The name again, or Esc, goes back to the whole face. Tab still looks up at the room."),
    ("NOTHING IN FRONT", "The player's hands are gone from the instruments (package A), so nothing covers the keys or the pads."),
]

POINTER_IDEA = "Package A makes the pointer the only hand. This is what it shows, on every part of every instrument, in the studio and on the stage."

POINTER_ITEMS = [
    ("THE PART LIGHTS UP", "A white ring round it, as Flight Simulator lights the control the mouse is on."),
    ("ITS OWN STRIP BRIGHTENS", "Its name and value, right where the eye is."),
    ("NAME AND VALUE", "In its units, and in a word where one helps: 520 Hz, DARK; LAZY 12; 1/16."),
    ("ONE LINE OF WHAT IT DOES", "Plain words, written once for every part and every knob the engine has, like Ableton's Info View."),
    ("A PICTURE OF ITS EFFECT", "The filter's curve with the cutoff marked, the envelope with its stage lit, a row's hits: drawn by the code that draws the SHAPE page."),
    ("HOW TO WORK IT", "In green: the gestures, and its key."),
]

CHOICES = {
    "A": {
        "sub": "ONE SWITCH FOR THE GAME, OR ONE ON EACH INSTRUMENT",
        "intro": "Where SIMPLE and FULL are chosen.",
        "ways": [
            ("ONE FOR THE WHOLE GAME", "Set once; every instrument looks the same way; easy to explain in a tutorial.", "A menu, not a thing in the room. A drummer who wants the drum machine full and the synthesizers simple cannot have it."),
            ("ONE ON EACH INSTRUMENT", "A real switch on the hardware, in the same place on each. You grow one instrument at a time (the drum machine full the day you know it), and each remembers its face.", "One more part on every face. A new player meets each instrument on SIMPLE and turns each one up."),
        ],
        "pick": 2,
        "why": "One on each instrument. A new game starts them all on SIMPLE; in your playground one god mode switch turns every one FULL.",
    },
    "B": {
        "sub": "THE POINTER'S WORDS ON THE INSTRUMENT, OR ON A TAG BY THE POINTER",
        "intro": "Where the name, the value and the line of what a part does are read. Either way the part lights up and its own strip shows its value.",
        "ways": [
            ("ON THE INSTRUMENT", "It stays hardware: a strip in the same place on every instrument, like the screens over the knobs of Push and Maschine. It never covers a part, and its picture can be big.", "The eye goes from the part to the top edge for the line of what it does. Every instrument needs room for the strip."),
            ("A TAG BY THE POINTER", "The words are where the eye already is. It works the same on anything the pointer is on, in the studio and on the stage.", "A card floating over the hardware, like a desktop app's tooltip. It covers the parts beside the one pointed at and moves with every move of the mouse."),
        ],
        "pick": 1,
        "why": "On the instrument. You called a flat panel over the room “a desktop app”; the value is at the part anyway, on its strip.",
    },
    "C": {
        "sub": "A SIMPLE KNOB: ONE REAL KNOB, OR A MACRO",
        "intro": "What turning BRIGHT on the simple face does to the sound, seen on the full face.",
        "ways": [
            ("ONE REAL KNOB", "What you turn is what changes: BRIGHT is the filter's CUTOFF, and on FULL it is that knob, lit. The simple face teaches the full one, and nothing moves behind your back.", "One knob does one thing: BRIGHT turned all the way can whistle or go dull, as a real filter does."),
            ("A MACRO", "One knob can sound good over all its travel: BRIGHT opens the cutoff, tames the resonance and adds a little drive, as Arturia's Analog Lab does with four knobs.", "On FULL three knobs move by themselves. Each sound needs its macros set by hand. And it is what the easy machines already are: the Lug's knob is a macro."),
        ],
        "pick": 1,
        "why": "One real knob. The easy machines are where macros live; the synthesizer's simple face is the real thing, fewer and bigger.",
    },
}


TITLES = {
    "01": ("The proposal in one page", "Four ideas, and the three choices for you."),
    "02": ("The camera, square on", "Today at your 3440 by 1440 beside the camera square to the face, the face filling the screen at either shape, and a click on a section's name moving in on it."),
    "03": ("Synthesizer: today and the full face", "SYNTH 2 as it is at 1280 by 720, and its full face square on: sections on plates, a lit strip over every knob, the info strip along the top, the same places on every instrument."),
    "04": ("Synthesizer: the simple face", "The same synthesizer on SIMPLE: the sound, six knobs in plain words with their real names under them, the loop, the keys."),
    "05": ("The SHAPE page", "Today's page of 60 small knobs beside the page by the sound's path (two sections open, large) and its simple six."),
    "06": ("Drum machine: today and the full face", "The drum machine as it is, and its full face square on: the drum's knobs with strips, the kit, playing live, the beat, what the pads show."),
    "07": ("Drum machine: the simple face", "The beat whole and bigger, the drum's four main knobs, the kit, the loop."),
    "08": ("The Lug, one face", "Package F's face for the Lug, as you approved it, set out by the same rules. An easy machine has one face."),
    "09": ("What the pointer shows", "The part lit, its strip, and the info strip: name, value, one line of what it does, a picture of its effect, how to work it. On a knob, a button, a step, a drum's knob and the face switch."),
    "10": ("Choice A: one switch or one each", "One SIMPLE / FULL switch for the whole game, or one on each instrument."),
    "11": ("Choice B: on the instrument or by the pointer", "The pointer's words in a strip on the instrument, or on a tag that follows the pointer."),
    "12": ("Choice C: a real knob or a macro", "A simple face's knob is one real knob, or a macro that turns several."),
}

FIVE_LINES = [
    "Square on: sit at an instrument and the camera looks straight at its face, which fills the screen at any shape; a click on a section's name moves in on it.",
    "Labels that read: every group of parts on a plate with its name in its colour, a lit strip over every knob with its name and value, no letter under 10 pixels tall at 1280 by 720 (today's smallest are 6).",
    "The same things in the same places on every instrument: the info strip along the top, the cartridge top left, the face switch (on an easy machine, what it is plugged into) top right, PLAY, REC and LENGTH bottom left, MUTE, SOLO and WIPE bottom right.",
    "The pointer says it: the part lights up, and the info strip says its name, its value, one line of what it does, a picture of its effect and how to work it.",
    "Simple and full: a switch on every real instrument. SIMPLE is the most used real parts, big, in plain words with their real names under them; FULL is everything, readable. An easy machine has one face.",
]

SMALLER = [
    "**The simple faces' knobs.** The synthesizer's six: BRIGHT (filter cutoff), FADE IN (amp attack), TAIL (amp release), GRIT (drive), ECHO, SPACE (reverb). The drum's four: SOUND, LOUD (level), PITCH (tune), TAIL (decay).",
    "**What SIMPLE puts away.** On the synthesizer: the steps, the knobs' pages, CHORD, VELOCITY, HOLD, CHANCE, CLEAR and OCTAVE. On the drum machine: the drum's other knobs and pages, the four views of the pads, GHOST and ACCENT, ROLL and FILL, FOLLOW and CLEAR. The grid stays whole.",
    "**The plates' names.** SOUND, KNOBS, PLAYING THE KEYS, LOOP, STEPS, THIS TRACK, THE DRUM, THE WHOLE KIT, PLAYING LIVE, THE BEAT, PADS SHOW, HOW HARD, PLUGGED INTO, MORE. The synthesizer's note-length knob is HOLD (it was LENGTH, beside the loop's LENGTH).",
    "**The bars go beside the steps** (they say which bar the steps show); LOOP is PLAY, REC and LENGTH on every instrument.",
    "**The SHAPE page by the sound's path**, two sections open at once. Today's page with every knob in sight could stay as a third view, ALL, for whoever wants it.",
    "**Zoom on a section by a click on its name**, not the wheel (the wheel turns knobs).",
    "**The size floor**: no letter on an instrument under 10 pixels tall at 1280 by 720 (a 14-pixel font; 20 tall on your 3440 by 1440), with the whole face in view. Today's smallest are 6 to 10. The synthesizer's face is the fullest: whether every word of it clears the floor without zooming is measured in the build, and the face is laid out wider (its plates side by side above the keys) until it does.",
    "**A new game starts every instrument on SIMPLE.**",
    "**The stage's keyboards and drum machines change too**: they are the same instruments.",
    "**The info strip takes about a tenth of a face's height.**",
]

LOOKED_AT = [
    "**Ableton Push 3 and Native Instruments' Maschine**: a screen over every row of knobs names them, page by page. Taken: a lit strip over every knob, the page in the plate's name.",
    "**Elektron (Digitakt, Digitone, Analog Rytm)**: the screen lays the parameters out where the knobs are, so a place on screen is a knob. Taken: the strip right over its knob.",
    "**Polyend Play+**: a big label under each knob for its main job, a small one for its second; the top of the screen shows the value being turned. Taken: the name big, the value with it.",
    "**Teenage Engineering OP-1**: each encoder's colour is the colour of what it changes on the screen. Taken: a section's colour the same on the face and on the big screen.",
    "**Ableton Live's Info View**: point at anything and a box says its name and what it does. Taken: the info strip, a line for every part.",
    "**Arturia**: Analog Lab's four macros over a full instrument you can open; its plugins' bar with the name and value of what is under the mouse; an ADVANCED panel that folds out of a classic face. Taken: SIMPLE and FULL, and choice C.",
    "**Korg opsix**: the main parameters on one page, every operator's on deeper ones. Taken: SIMPLE as a subset of the real parts.",
    "**Serum and Vital**: the sound in a few tabs (oscillators, effects, modulation), every part with a picture that moves as its knobs turn. Taken: the SHAPE page in the order the sound goes, each section with its picture.",
    "**Microsoft Flight Simulator**: dense real cockpits worked with a mouse: the control under the pointer outlined, a tooltip with its name and value (and a separate one for a description), views that frame one panel. Taken: square on, the part lit, the info strip.",
    "**Keep Talking and Nobody Explodes**: pick a module of the bomb and the view moves in on it. Taken: zoom on a section.",
    "**Electronauts** (VR; its makers call it “incredibly interface heavy”, and say it had to be simple): orbs to drum on, lava-lamp sliders, big buttons. **Fuser**: one colour per kind of part (drums, bass, lead, vocals). Taken: plates in their colours, bigger parts on SIMPLE.",
]

BUILD = [
    "**C. The camera square on** (small to medium). Each instrument says where its face is (a rectangle in its own space) and where its sections are; the camera fits the face to the screen's shape with a narrow lens; a click on a section's name moves in, Esc back out. Every instrument, the stage's too. Hard: the synthesizer's face is two planes (the panel and the keys: the camera squares to the panel); fitting 21:9 and 16:9; the tests aim at parts by their ids, so they should not care.",
    "**D. What the pointer shows** (medium). The info strip on every instrument; a line of plain words for every part and every engine knob (about 200, in one table you can rewrite); values in units and words; the pictures reused from the SHAPE page.",
    "**E. The faces re-laid** (large). The synthesizer and the drum machine as plates with strips, the same places everywhere, the size floor; the easy machines take the rules as package F's build lands. Hard: the bodies are built by code from many parts; the stage's instruments are the same classes; the strips are small screens, so drawn as one texture a face, not one a knob, to keep the screen budget.",
    "**F. SIMPLE and FULL** (medium). The switch, which parts each face keeps, the rest folding away and the simple parts growing (animated), remembered per instrument; god mode entries.",
    "**G. The SHAPE page by the sound's path** (medium). After iteration 16's package B, whose modulation becomes a tile under MOVE IT.",
]

BUILD_ORDER = (
    "My recommendation: C first, alone: it fixes the labels that cannot be read at certain angles without touching a face. Then D. Then E and F together, one instrument at a time, the synthesizer first. G last. "
    "All of it after package A (the hands off) and alongside iteration 15's F and iteration 16's B, which touch the same faces and the SHAPE page. Each ends with a clip for your phone."
)

MAKE = (
    "`make.py` draws every picture (SVG and PNG) and writes this file and `batch.json`; edit `kit.py`, `faces.py`, `screens.py`, `pictures.py`, `pages.py` and `words.py`, not the outputs. "
    "`make.py --today` first crops the screenshots of today into `today/`, from runs of `tools/shot.sh --realtime --out .shots/r-design/NAME --arg alien-seed=3 --arg rave-hud=hidden "
    "--arg rave-studio-song=res://factory/categories/studio-loops/songs/house-loop/loop.json ... res://dev/rave.tscn` kept in the worktree's `.shots/r-design/`:"
)

SHOTS = [
    "SYNTH 2: `--frames 150,240 --arg rave-place=-1.72,0,15.98,0 --input 20:interact,60:key=Space` (frame 240)",
    "its SHAPE page: `--frames 200 --arg rave-place=-1.72,0,15.98,0 --input 20:interact,50:key=Space,70:key=I,150:hover=studio_synth_2/param:cutoff`",
    "the drum machine: `--frames 200 --arg rave-place=3.1,0,18.4,0 --input 20:interact,50:key=Space`",
    "the Lug: `--frames 200 --arg rave-place=-4.5,0,22.8,0 --input 20:interact,50:key=Space,80:tap=lug/groove:1`",
    "SYNTH 2 and the drum machine at 3440 by 1440: the same with `--arg shot-size=3440x1440` (`synth-wide`, `drums-wide`)",
]


def _on(s: str) -> str:
    """A sentence carried on after a colon: its first word in lower case,
    unless that word is a name in capitals."""
    first = s.split(" ", 1)[0]
    if first.isupper() and len(first) > 1:
        return s
    return s[0].lower() + s[1:]


def write_designs(pages) -> None:
    lines = [
        "# Instruments anyone can read: a design pass",
        "",
        "Iteration 17's package B. Pictures for you to react to on your phone before anything is built. Look at them in order, 01 to 12. Nothing here is decided.",
        "",
        "Your words this answers: " + USER_WORDS,
        "",
        "## The proposal in five lines",
        "",
    ]
    lines += [f"{i}. {s}" for i, s in enumerate(FIVE_LINES, 1)]
    lines += ["", "## The pictures", ""]
    for stem, _ in pages:
        title, about = TITLES[stem[:2]]
        lines.append(f"- `{stem}.png`: **{title}.** {about}")
    lines += ["", "## Three choices for you", ""]
    for letter, c in CHOICES.items():
        lines.append(f"**{letter}. {c['sub'].capitalize()}.** {c['intro']}")
        lines.append("")
        for i, (way, good, costs) in enumerate(c["ways"], 1):
            mark = " (my pick)" if i == c["pick"] else ""
            lines.append(f"{i}. **{way.capitalize()}**{mark}. Good: {_on(good)} Costs: {_on(costs)}")
        lines += ["", f"My pick: {c['why']}", ""]
    lines += ["## Smaller calls you might overturn", ""]
    lines += [f"- {s}" for s in SMALLER]
    lines += ["", "## What the build would be", ""]
    lines += [f"- {s}" for s in BUILD]
    lines += ["", BUILD_ORDER, "", "## What we looked at", ""]
    lines += [f"- {s}" for s in LOOKED_AT]
    lines += ["", "## How the pictures are made", "", MAKE, ""]
    lines += [f"- {s}" for s in SHOTS]
    with open(os.path.join(HERE, "designs.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def write_batch(pages) -> None:
    items = []
    for stem, _ in pages:
        title, about = TITLES[stem[:2]]
        items.append(
            {
                "id": stem[3:],
                "kind": "instrument",
                "title": title,
                "about": about,
                "audio": [],
                "pictures": [f"{stem}.png"],
                "source": "make.py",
                "replaces": None,
                "tags": ["readable-instruments", "design"],
            }
        )
    batch = {
        "title": "Instruments anyone can read",
        "made_by": "iteration 17, package B's design pass (an agent)",
        "date": "2026-11-29",
        "about": "The camera square on, labels that read, what the pointer shows, and a simple and a full face: the synthesizer, its SHAPE page, the drum machine and the Lug, each today beside the proposal, and three choices. Pictures only; the words are in designs.md.",
        "items": items,
    }
    with open(os.path.join(HERE, "batch.json"), "w", encoding="utf-8") as f:
        f.write(json.dumps(batch, indent=2, ensure_ascii=False) + "\n")
