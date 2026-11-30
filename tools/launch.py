#!/usr/bin/env python3
"""FOR A PERSON, NOT AN AGENT: a small menu in the terminal for starting the
game (or the alien lab) with any of its options, then playing it.

    tools/launch.py              the menu; Enter on PLAY starts the game, and
                                 when the game closes you are back in the menu
    tools/launch.py --print      print the command the saved settings give,
                                 and start nothing (what an agent may run)
    tools/launch.py --self-test  check that the lists and commands build

It starts this checkout's `tools/play.sh` or `tools/lab.sh` (run the copy in
`.claude/worktrees/play` to play the safe copy). The settings are kept in
`.shots/launch.json` here. The item and finish lists are read from
`src/creature/item.gd`, the recipes and aliens from `aliens/`, and the
songs the party can start with from `songs/` and `factory/` (the same list
the game's picker, the ` key, shows). The party starts silent unless a song
is chosen (`--song=res://...`, which the game reads). The guided recipes are
read from `guides/` by the titles on their books; one chosen starts the game
in the studio with the sidekick walking you through it (`--guide=NAME`).
The levels are read
from `levels/` (the game's own) and `my_levels/` (yours, drawn with the level
kit: docs/level-kit.md); the game starts in the playground unless one is
chosen (`--level=NAME`). The studios from `levels/studios/` and
`my_levels/studios/`: the level opens onto the one its studio piece names
unless one is chosen (`--studio=NAME`).

Keys: Up and Down choose a line, Left and Right change it, Enter types a
number or text (or starts, on PLAY), R resets the line, P plays from
anywhere, Q quits.
"""

import curses
import json
import re
import shlex
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAVED = ROOT / ".shots" / "launch.json"
ITEM_FILE = ROOT / "src" / "creature" / "item.gd"


def enum_names(source: str, name: str) -> list[str]:
    """The names of a GDScript enum, lower case, without NONE."""
    match = re.search(r"enum\s+" + name + r"\s*\{(.*?)\}", source, re.S)
    if not match:
        return []
    names = []
    for line in match.group(1).splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        word = re.match(r"([A-Z_]+)\s*(=\s*\d+)?\s*,?$", line)
        if word and word.group(1) != "NONE":
            names.append(word.group(1).lower())
    return names


def read_songs() -> dict[str, str]:
    """The songs of the list by title, each its path for the game: the
    shipped ones, then the song factory's (but thrown ones)."""
    found: dict[str, str] = {}
    for path in sorted((ROOT / "songs").glob("*.json")):
        try:
            title = json.loads(path.read_text()).get("name", path.stem)
        except (OSError, ValueError):
            continue
        found[str(title)] = "res://" + str(path.relative_to(ROOT))
    for about in sorted((ROOT / "factory" / "categories").glob("*/songs/*/about.json")):
        song = about.parent / "song.json"
        try:
            info = json.loads(about.read_text())
        except (OSError, ValueError):
            continue
        if not song.exists() or info.get("verdict") == "thrown":
            continue
        title = str(info.get("title", about.parent.name))
        if title in found:
            title = f"{title} ({info.get('category', 'factory')})"
        found[title] = "res://" + str(song.relative_to(ROOT))
    return found


def read_levels() -> dict[str, str]:
    """The levels the game can start in, by what the menu calls each (its
    title, and its file's name), each its name for `--level=`: the game's own
    in levels/, then yours in my_levels/ (which win when two are called the
    same, as in the game)."""
    found: dict[str, str] = {}
    for folder in ("levels", "my_levels"):
        for path in sorted((ROOT / folder).glob("*.json")):
            try:
                title = json.loads(path.read_text()).get("name", path.stem)
            except (OSError, ValueError):
                continue
            mine = " (yours)" if folder == "my_levels" else ""
            found[f"{title}: {path.stem}{mine}"] = path.stem
    return found


def read_studios() -> dict[str, str]:
    """The studios the level can open onto, by what the menu calls each (its
    title, and its file's name), each its name for `--studio=`: the game's
    own in levels/studios/ (today's first), then yours in my_levels/studios/
    (which win when two are called the same, as in the game)."""
    found: dict[str, str] = {}
    for folder in ("levels", "my_levels"):
        paths = sorted((ROOT / folder / "studios").glob("*.json"), key=lambda p: (p.stem != "studio", p.stem))
        for path in paths:
            try:
                title = json.loads(path.read_text()).get("name", path.stem)
            except (OSError, ValueError):
                continue
            mine = " (yours)" if folder == "my_levels" else ""
            found[f"{title}: {path.stem}{mine}"] = path.stem
    return found


def read_guides() -> dict[str, str]:
    """The guided recipes the game can start straight into, by the title on
    each one's book, each its name for `--guide=`: the files in guides/, in
    the order their books stand on the stand."""
    found: list[tuple[int, str, str]] = []
    for path in sorted((ROOT / "guides").glob("*.json")):
        try:
            data = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        title = str(data.get("book", data.get("title", path.stem)))
        found.append((int(data.get("order", 0)), title, path.stem))
    return {title: name for _order, title, name in sorted(found)}


def read_lists() -> dict:
    source = ITEM_FILE.read_text() if ITEM_FILE.exists() else ""
    def stems(folder: str) -> list[str]:
        return sorted(p.stem for p in (ROOT / "aliens" / folder).glob("*.json"))
    return {
        "items": enum_names(source, "Kind"),
        "finishes": enum_names(source, "Finish"),
        "recipes": stems("recipes"),
        "singles": stems("singles"),
        "songs": read_songs(),
        "levels": read_levels(),
        "studios": read_studios(),
        "guides": read_guides(),
    }


LISTS = read_lists()
ANY = "any"
NOTHING = "nothing"
SILENCE = "silence"
# The level the game starts in unless told (`Level.DEFAULT` in the game).
PLAYGROUND = "the playground"
# No guided recipe at the start: its books are on the stand in the studio.
NO_GUIDE = "none"
# The studio the level's own studio piece names, unless another is chosen
# (`--studio=NAME`, `StudioSwap` in the game).
LEVELS_OWN = "the level's own"
# The hall's dimmer (`ClubLook` in the game): what the menu calls each level,
# and the option that gives it. The first is the game's own default.
LIGHTS = {
    "the party's own": "",
    "darkest": "--lights=0",
    "10%": "--lights=0.1",
    "20%": "--lights=0.2",
    "40%": "--lights=0.4",
    "50%": "--lights=0.5",
    "70%": "--lights=0.7",
    "house lights": "--house-lights",
}
# The lights that are things (`Lights.ALL_OPTION` in the game).
HUNG_SOME = "the party's own"
HUNG_ALL = "every light"
# Desk mode's live tuning (`Tuner` in the game, docs/desk-mode.md).
TUNE_OFF = "off"
TUNE_ON = "on: tuning.ini"
# The god mode panel (`GodMode` in the game): Tab opens it while playing;
# what the menu calls starting with it up, and the option that does.
GOD = {
    "shut (Tab opens it)": "",
    "open": "--god=open",
    "open on its glitches": "--god=open:GLITCH",
    "open on the tuned numbers": "--god=open:TUNE",
}


# --- the lines of the menu --------------------------------------------------
# Each is (key, label, kind, choices or default, help). Kinds: "choice" steps
# through its choices, "number" and "text" are typed, "wear" is an item and a
# finish.

def lines() -> list[tuple]:
    items, finishes = LISTS["items"], LISTS["finishes"]
    return [
        ("scene", "Start", "choice", ["the game", "the alien lab"],
         "the party and the studio, or the workshop for making aliens"),
        ("level", "Level", "choice", [PLAYGROUND] + [k for k, v in LISTS["levels"].items() if v != "playground"],
         "the place: the game's own, or one drawn with the level kit (docs/level-kit.md)"),
        ("studio", "Studio", "choice", [LEVELS_OWN] + list(LISTS["studios"]),
         "the studio behind the hall's wall: the one the level names, or another (the god mode panel swaps it while playing)"),
        ("guide", "Guided recipe", "choice", [NO_GUIDE] + list(LISTS["guides"]),
         "start in the studio with the sidekick walking you through one (or take its book from the stand there)"),
        ("song", "The party starts", "choice", [SILENCE] + list(LISTS["songs"]),
         "silence: it waits for the first cartridge; or a song of the list, for showing people"),
        ("aliens", "Aliens", "number", 40,
         "how many guests; past 48 the far ones are drawn by the graphics card"),
        ("seed", "Alien seed", "number", None,
         "empty: new aliens each time; a number brings the same crowd back"),
        ("lights", "The hall's lights", "choice", list(LIGHTS),
         "the dimmer: the dark club up to the house lights ([ and ] change it while playing)"),
        ("hung", "Lights hung", "choice", [HUNG_SOME, HUNG_ALL],
         "the party's own: a few, the rest wait in the store for you to hang; or every light hung from the start"),
        ("tune", "Live tuning", "choice", [TUNE_OFF, TUNE_ON],
         "on: the numbers in tuning.ini are the game's, changed while it runs (docs/desk-mode.md)"),
        ("god", "God mode panel", "choice", list(GOD),
         "a switch, a button or a slider for everything the playground can do: Tab while playing"),
        ("items", "Cosmetics", "choice", ["normal", "everybody", "nobody"],
         "normal: the party's own odds (most are dressed)"),
        ("item_kind", "Only this item", "choice", [ANY] + items,
         "whatever is worn is this"),
        ("item_finish", "Only this finish", "choice", [ANY] + finishes,
         "whatever is worn is finished like this (rare ones: glowing, neon, lights)"),
        ("wear1", "You wear", "wear", None, "item and finish: Left/Right the item, Enter the finish"),
        ("wear2", "  and", "wear", None, ""),
        ("wear3", "  and", "wear", None, ""),
        ("lab_seed", "Lab: start on seed", "number", None, "the alien lab opens on the kit's alien of that seed"),
        ("lab_recipe", "Lab: open recipe", "choice", [NOTHING] + LISTS["recipes"], "a recipe from aliens/recipes/"),
        ("lab_alien", "Lab: open alien", "choice", [NOTHING] + LISTS["singles"], "a saved alien from aliens/singles/"),
        ("extra", "Extra options", "text", "", "anything else, passed to the game as typed"),
        ("play", "PLAY", "action", None, ""),
    ]


PRESETS = [
    ("Plain party", {}),
    ("At the desk: live tuning", {"tune": TUNE_ON}),
    ("Play god: the panel open, Neon coast playing", {"god": "open", "song": "Neon coast"}),
    ("Glitch the world", {"god": "open on its glitches", "song": "Neon coast"}),
    ("Show it off: Neon coast", {"song": "Neon coast"}),
    ("The shady club", {"level": "The shady club: shady_club"}),
    ("A bedroom studio, the panel open", {"studio": "A bedroom: bedroom", "god": "open"}),
    ("A mansion's studio", {"studio": "A mansion's studio: mansion"}),
    ("Learn house: the sidekick's first recipe", {"guide": "How to Make House Music"}),
    ("Disco: everyone in lights", {"items": "everybody", "item_finish": "lights"}),
    ("Neon crowns", {"items": "everybody", "item_kind": "crown", "item_finish": "neon"}),
    ("House lights: the end of the night", {"lights": "house lights"}),
    ("Darkest club", {"lights": "darkest"}),
    ("Every light hung", {"hung": HUNG_ALL}),
    ("Big rave (300)", {"aliens": 300}),
    ("Huge rave (1000)", {"aliens": 1000}),
    ("Crown me", {"wear1": "crown:glowing", "wear2": "shades:neon"}),
    ("Nobody dressed", {"items": "nobody"}),
]


def defaults() -> dict:
    found = {}
    for key, _label, kind, choices, _help in lines():
        if kind == "choice":
            found[key] = choices[0]
        elif kind in ("number", "text"):
            found[key] = choices
        elif kind == "wear":
            found[key] = None
    return found


def load() -> dict:
    settings = defaults()
    try:
        saved = json.loads(SAVED.read_text())
        for key in settings:
            if key in saved:
                settings[key] = saved[key]
    except (OSError, ValueError):
        pass
    return settings


def save(settings: dict) -> None:
    try:
        SAVED.parent.mkdir(parents=True, exist_ok=True)
        SAVED.write_text(json.dumps(settings, indent=2))
    except OSError:
        pass


def command(settings: dict) -> list[str]:
    """The command the settings give."""
    lab = settings["scene"] == "the alien lab"
    run = [str(ROOT / "tools" / ("lab.sh" if lab else "play.sh"))]
    if lab:
        if settings.get("lab_seed") not in (None, ""):
            run.append(f"--lab-seed={settings['lab_seed']}")
        if settings.get("lab_recipe") not in (None, NOTHING):
            run.append(f"--lab-recipe={settings['lab_recipe']}")
        if settings.get("lab_alien") not in (None, NOTHING):
            run.append(f"--lab-alien={settings['lab_alien']}")
    else:
        level = LISTS["levels"].get(settings.get("level") or "")
        if level:
            run.append(f"--level={level}")
        studio = LISTS["studios"].get(settings.get("studio") or "")
        if studio:
            run.append(f"--studio={studio}")
        guide = LISTS["guides"].get(settings.get("guide") or "")
        if guide:
            run.append(f"--guide={guide}")
        song = LISTS["songs"].get(settings.get("song") or "")
        if song:
            run.append(f"--song={song}")
        if settings.get("aliens") not in (None, "", 40):
            run.append(f"--aliens={settings['aliens']}")
        if settings.get("seed") not in (None, ""):
            run.append(f"--alien-seed={settings['seed']}")
        lights = LIGHTS.get(settings.get("lights") or "")
        if lights:
            run.append(lights)
        if settings.get("hung") == HUNG_ALL:
            run.append("--all-lights")
        if settings.get("tune") == TUNE_ON:
            run.append("--tune")
        god = GOD.get(settings.get("god") or "")
        if god:
            run.append(god)
        worn =[w for w in (settings.get(k) for k in ("wear1", "wear2", "wear3")) if w]
        if worn:
            run.append("--player-wear=" + ",".join(worn))
    # Cosmetics apply in both: the lab's aliens and the party's guests.
    if settings.get("items") == "everybody":
        run.append("--items=all")
    elif settings.get("items") == "nobody":
        run.append("--items=none")
    if settings.get("item_kind") not in (None, ANY):
        run.append(f"--item-kind={settings['item_kind']}")
    if settings.get("item_finish") not in (None, ANY):
        run.append(f"--item-finish={settings['item_finish']}")
    if settings.get("extra"):
        run += shlex.split(settings["extra"])
    return run


# --- the menu ----------------------------------------------------------------

def shown(settings: dict, key: str, kind: str) -> str:
    value = settings.get(key)
    if kind == "wear":
        return value if value else "nothing"
    if value in (None, ""):
        return "(empty)"
    return str(value)


def step_choice(choices: list, value, by: int):
    index = choices.index(value) if value in choices else 0
    return choices[(index + by) % len(choices)]


def step_wear(value, by: int):
    items = [NOTHING] + LISTS["items"]
    item, _, finish = (value or NOTHING).partition(":")
    item = step_choice(items, item, by)
    if item == NOTHING:
        return None
    return f"{item}:{finish or 'solid'}"


def ask(screen, row: int, prompt: str, current: str) -> str | None:
    """Type a value on a line; Esc keeps the old one."""
    curses.curs_set(1)
    text = current
    while True:
        screen.move(row, 0)
        screen.clrtoeol()
        screen.addstr(row, 2, f"{prompt}: {text}", curses.A_BOLD)
        key = screen.get_wch()
        if key in ("\n", "\r", curses.KEY_ENTER):
            curses.curs_set(0)
            return text
        if key == "\x1b":
            curses.curs_set(0)
            return None
        if key in (curses.KEY_BACKSPACE, "\x7f", "\b"):
            text = text[:-1]
        elif isinstance(key, str) and key.isprintable():
            text += key


def play(screen, settings: dict) -> None:
    save(settings)
    run = command(settings)
    curses.endwin()
    print("\n$ " + " ".join(shlex.quote(part) for part in run) + "\n", flush=True)
    try:
        subprocess.run(run, cwd=ROOT)
    except KeyboardInterrupt:
        pass
    except OSError as error:
        print(f"could not start it: {error}")
        input("Enter to go back to the menu ")
    screen.refresh()


def menu(screen) -> None:
    curses.curs_set(0)
    curses.use_default_colors()
    for pair, colour in ((1, curses.COLOR_CYAN), (2, curses.COLOR_YELLOW), (3, curses.COLOR_GREEN), (4, curses.COLOR_MAGENTA)):
        curses.init_pair(pair, colour, -1)
    settings = load()
    rows = lines()
    at = 0
    preset = 0
    while True:
        screen.erase()
        height, width = screen.getmaxyx()
        screen.addstr(0, 2, "F-PROJECT", curses.color_pair(4) | curses.A_BOLD)
        screen.addstr(0, 13, f"start the game with options   ({ROOT.name if ROOT.name != 'play' else 'the safe play copy'})", curses.A_DIM)
        screen.addstr(1, 2, f"Presets (Tab): {PRESETS[preset][0]}", curses.color_pair(2))
        for index, (key, label, kind, _choices, _help) in enumerate(rows):
            row = 3 + index
            if row >= height - 4:
                break
            chosen = index == at
            mark = "> " if chosen else "  "
            if kind == "action":
                style = curses.color_pair(3) | curses.A_BOLD | (curses.A_REVERSE if chosen else 0)
                screen.addstr(row + 1, 2, mark + "  PLAY  ", style)
                continue
            lab_line = key.startswith("lab_")
            dim = curses.A_DIM if (lab_line != (settings["scene"] == "the alien lab")) and key not in ("scene", "items", "item_kind", "item_finish", "extra") else 0
            if key in ("song", "level", "guide") and settings["scene"] == "the alien lab":
                dim = curses.A_DIM
            screen.addstr(row, 2, mark + label.ljust(20), (curses.A_BOLD if chosen else 0) | dim)
            value = shown(settings, key, kind)
            arrows = "<  " + value + "  >" if kind in ("choice", "wear") else value
            screen.addstr(row, 25, arrows[: max(0, width - 27)], curses.color_pair(1) | dim | (curses.A_BOLD if chosen else 0))
        key, label, kind, choices, help_text = rows[at]
        run = " ".join(shlex.quote(part) for part in command(settings))
        screen.addstr(height - 4, 2, help_text[: width - 4], curses.A_DIM)
        screen.addstr(height - 3, 2, ("$ " + run)[: width - 4], curses.color_pair(2))
        screen.addstr(height - 1, 2, "Up/Down choose  Left/Right change  Enter type/play  Tab preset  R reset  P play  Q quit"[: width - 4], curses.A_DIM)
        screen.refresh()
        pressed = screen.get_wch()
        if pressed in ("q", "Q"):
            save(settings)
            return
        if pressed == curses.KEY_UP:
            at = (at - 1) % len(rows)
        elif pressed == curses.KEY_DOWN:
            at = (at + 1) % len(rows)
        elif pressed in ("p", "P"):
            play(screen, settings)
        elif pressed == "\t":
            preset = (preset + 1) % len(PRESETS)
            settings = {**load_defaults_keep_scene(settings), **PRESETS[preset][1]}
        elif pressed in ("r", "R") and kind != "action":
            settings[key] = defaults()[key]
        elif pressed in (curses.KEY_LEFT, curses.KEY_RIGHT):
            by = -1 if pressed == curses.KEY_LEFT else 1
            if kind == "choice":
                settings[key] = step_choice(choices, settings[key], by)
            elif kind == "wear":
                settings[key] = step_wear(settings[key], by)
            elif kind == "number":
                current = settings[key] if isinstance(settings[key], int) else (choices or 0)
                step = 10 if key == "aliens" and current >= 50 else 1
                settings[key] = max(0, current + by * step)
        elif pressed in ("\n", "\r", curses.KEY_ENTER):
            if kind == "action":
                play(screen, settings)
            elif kind == "wear":
                if settings[key]:
                    item, _, finish = settings[key].partition(":")
                    settings[key] = f"{item}:{step_choice(LISTS['finishes'], finish, 1)}"
            elif kind in ("number", "text"):
                typed = ask(screen, 3 + at, label, "" if settings[key] is None else str(settings[key]))
                if typed is not None:
                    if kind == "number":
                        settings[key] = int(typed) if typed.strip().isdigit() else None
                    else:
                        settings[key] = typed
        save(settings)


def load_defaults_keep_scene(settings: dict) -> dict:
    fresh = defaults()
    fresh["scene"] = settings.get("scene", fresh["scene"])
    return fresh


def self_test() -> int:
    problems = []
    if not LISTS["items"] or not LISTS["finishes"]:
        problems.append(f"no items or finishes read from {ITEM_FILE}")
    for name, change in PRESETS:
        settings = {**defaults(), **change}
        run = command(settings)
        if not run[0].endswith(("play.sh", "lab.sh")):
            problems.append(f"preset {name}: {run}")
        for wear in (change.get("wear1"), change.get("wear2")):
            if wear:
                item, _, finish = wear.partition(":")
                if item not in LISTS["items"] or finish not in LISTS["finishes"]:
                    problems.append(f"preset {name}: unknown {wear}")
        for option in ("item_kind", "item_finish"):
            value = change.get(option)
            if value and value not in LISTS["items"] + LISTS["finishes"]:
                problems.append(f"preset {name}: unknown {value}")
    lab = command({**defaults(), "scene": "the alien lab", "lab_seed": 7})
    if not (lab[0].endswith("lab.sh") and "--lab-seed=7" in lab):
        problems.append(f"the lab's command: {lab}")
    # The party starts silent unless a song is chosen; every song is a file.
    silent = command(defaults())
    if any(part.startswith("--song=") for part in silent):
        problems.append(f"silence by default: {silent}")
    if not LISTS["songs"]:
        problems.append("no songs read from songs/ and factory/")
    for title, path in LISTS["songs"].items():
        if not (ROOT / path.removeprefix("res://")).exists():
            problems.append(f"song {title}: no file {path}")
    if LISTS["songs"]:
        title = next(iter(LISTS["songs"]))
        chosen = command({**defaults(), "song": title})
        if f"--song={LISTS['songs'][title]}" not in chosen:
            problems.append(f"a song chosen: {chosen}")
    # The level: the game's own unless chosen; every level is a file.
    if any(part.startswith("--level=") for part in silent):
        problems.append(f"the playground by default: {silent}")
    if "playground" not in LISTS["levels"].values():
        problems.append("no playground read from levels/")
    for label, name in LISTS["levels"].items():
        if not any((ROOT / folder / f"{name}.json").exists() for folder in ("levels", "my_levels")):
            problems.append(f"level {label}: no file {name}.json")
    club = command({**defaults(), "level": "The shady club: shady_club"})
    if "--level=shady_club" not in club:
        problems.append(f"the shady club chosen: {club}")
    # The studio: the level's own unless chosen; every studio is a file.
    if any(part.startswith("--studio=") for part in silent):
        problems.append(f"the level's own studio by default: {silent}")
    for wanted in ("studio", "bedroom", "back_room", "mansion"):
        if wanted not in LISTS["studios"].values():
            problems.append(f"no {wanted} read from levels/studios/")
    for label, name in LISTS["studios"].items():
        if not any((ROOT / folder / "studios" / f"{name}.json").exists() for folder in ("levels", "my_levels")):
            problems.append(f"studio {label}: no file {name}.json")
        if f"--studio={name}" not in command({**defaults(), "studio": label}):
            problems.append(f"the studio {label} chosen")
    for name, change in PRESETS:
        if "studio" in change and change["studio"] not in LISTS["studios"]:
            problems.append(f"preset {name}: no studio {change['studio']}")
    # Guided recipes: none unless chosen; every one is a file, by its book's title.
    if any(part.startswith("--guide=") for part in silent):
        problems.append(f"no guided recipe by default: {silent}")
    if "house-loop" not in LISTS["guides"].values():
        problems.append("no house loop read from guides/")
    for title, name in LISTS["guides"].items():
        guided = command({**defaults(), "guide": title})
        if f"--guide={name}" not in guided:
            problems.append(f"the recipe {title} chosen: {guided}")
    # The hall's dimmer: the game's own unless chosen, the house lights by name.
    if any(part.startswith(("--lights", "--house-lights")) for part in silent):
        problems.append(f"the party's own lights by default: {silent}")
    house = command({**defaults(), "lights": "house lights"})
    if "--house-lights" not in house:
        problems.append(f"the house lights chosen: {house}")
    dark = command({**defaults(), "lights": "darkest"})
    if "--lights=0" not in dark:
        problems.append(f"the darkest chosen: {dark}")
    # The lights that are things: the party's own few unless every one is chosen.
    if "--all-lights" in silent:
        problems.append(f"the party's own lights hung by default: {silent}")
    if "--all-lights" not in command({**defaults(), "hung": HUNG_ALL}):
        problems.append("every light hung chosen")
    # Live tuning: off unless chosen.
    if "--tune" in silent:
        problems.append(f"no tuning by default: {silent}")
    if "--tune" not in command({**defaults(), "tune": TUNE_ON}):
        problems.append("live tuning chosen")
    # The god mode panel: shut unless chosen.
    if any(part.startswith("--god") for part in silent):
        problems.append(f"the god mode panel shut by default: {silent}")
    if "--god=open:GLITCH" not in command({**defaults(), "god": "open on its glitches"}):
        problems.append("the god mode panel open on its glitches chosen")
    for problem in problems:
        print("launch:", problem)
    print(f"launch: {len(LISTS['items'])} items, {len(LISTS['finishes'])} finishes, "
          f"{len(LISTS['recipes'])} recipes, {len(LISTS['singles'])} aliens, "
          f"{len(LISTS['songs'])} songs, {len(LISTS['guides'])} guided recipes; "
          + ("ok" if not problems else f"{len(problems)} problems"))
    return 1 if problems else 0


if __name__ == "__main__":
    if "--self-test" in sys.argv:
        sys.exit(self_test())
    if "--print" in sys.argv:
        print(" ".join(shlex.quote(part) for part in command(load())))
        sys.exit(0)
    if not sys.stdin.isatty():
        print("tools/launch.py is a menu for a terminal; --print shows the command")
        sys.exit(2)
    curses.wrapper(menu)
