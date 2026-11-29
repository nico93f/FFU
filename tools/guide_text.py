#!/usr/bin/env python3
"""A guided recipe's words as one plain text file, and back.

    tools/guide_text.py dump house-loop     writes guides/house-loop.txt
    tools/guide_text.py load house-loop     reads it back into guides/house-loop.json

(A folder after the name is where the two files are, if not guides/: the
game's test of this script works in one of its own.)

The text file has every line the sidekick says in that recipe and nothing
else: edit the words there, keep the labels in front of the colons and the
[step ...] and [try ...] headings as they are, then load it. What a block
leaves out, or leaves empty, is left as it is in the JSON (to take a line
away, write a single dash after the colon). Steps and things to try are
found by the id in their heading; new ones cannot be added here.

Where the words live in the JSON:
    lines.hello      said when the recipe is opened
    lines.hold_on    part 1: something else than the step asks was changed
    lines.turn       the last step is done (several lines: use " | " between)
    lines.yours      part 2: the line over the list of things to try
    lines.put_back   F4: the loop is put back as built
    steps[].title    the step's name, in the box's top row
    steps[].say      what to do (one row: at most 68 letters)
    steps[].why      one plain fact (one row: at most 84 letters)
    steps[].nailed   said when the step is done ("done" in the text file)
    steps[].nudge    said after 45 s of nothing ("hint" in the text file)
    steps[].more     the theory at more length; not shown in the game yet
    tries[].label    part 2: a thing to try, as listed (about 34 letters)
    tries[].fact     said the first time it is done
    tries[].more     the theory at more length; not shown in the game yet
The usual words for a moment a recipe has no line for are in
src/guide/guide_lines.gd, DEFAULTS.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "guides"
LINES = ["hello", "hold_on", "turn", "yours", "put_back"]
# The label in the text file, and the field it is in the JSON.
STEP = [("title", "title"), ("say", "say"), ("why", "why"), ("done", "nailed"), ("hint", "nudge"), ("more", "more")]
TRY = [("label", "label"), ("fact", "fact"), ("more", "more")]
LISTS = {"nailed", "nudge"}
JOIN = " | "


def lay_out(value, depth=0, room=96):
    """JSON as the recipes are written: whatever fits on a line stays on one."""
    flat = json.dumps(value, ensure_ascii=False)
    if not isinstance(value, (dict, list)) or len(flat) <= room - 2 * depth:
        return flat
    pad, inner = "  " * depth, "  " * (depth + 1)
    if isinstance(value, dict):
        rows = [
            f"{inner}{json.dumps(key)}: {lay_out(item, depth + 1, room - len(key) - 4)}"
            for key, item in value.items()
        ]
        return "{\n" + ",\n".join(rows) + f"\n{pad}}}"
    rows = [inner + lay_out(item, depth + 1, room) for item in value]
    return "[\n" + ",\n".join(rows) + f"\n{pad}]"


def text_of(value):
    if isinstance(value, list):
        return JOIN.join(str(line) for line in value)
    return "" if value is None else str(value)


def dump(name):
    recipe = json.loads((ROOT / f"{name}.json").read_text())
    out = [f"# {recipe.get('title', name)}", "# Edit the words after the colons. Then: tools/guide_text.py load " + name, ""]
    for kind in LINES:
        out.append(f"{kind}: {text_of(recipe.get('lines', {}).get(kind, ''))}")
    for step in recipe.get("steps", []):
        out += ["", f"[step {step['id']}]"]
        out += [f"{label}: {text_of(step.get(field, ''))}" for label, field in STEP]
    for each in recipe.get("tries", []):
        out += ["", f"[try {each['id']}]"]
        out += [f"{label}: {text_of(each.get(field, ''))}" for label, field in TRY]
    path = ROOT / f"{name}.txt"
    path.write_text("\n".join(out) + "\n")
    print(f"wrote {path}")


def load(name):
    path = ROOT / f"{name}.json"
    recipe = json.loads(path.read_text())
    steps = {step["id"]: step for step in recipe.get("steps", [])}
    tries = {each["id"]: each for each in recipe.get("tries", [])}
    block, fields, changed = recipe.setdefault("lines", {}), None, 0
    for number, raw in enumerate((ROOT / f"{name}.txt").read_text().splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("[") and line.endswith("]"):
            kind, _, ident = line[1:-1].partition(" ")
            found = (steps if kind == "step" else tries).get(ident.strip())
            if kind not in ("step", "try") or found is None:
                sys.exit(f"{name}.txt line {number}: there is no {line}")
            block, fields = found, dict(STEP if kind == "step" else TRY)
            continue
        label, colon, words = line.partition(":")
        label, words = label.strip(), words.strip()
        field = label if fields is None else fields.get(label)
        if not colon or field is None or (fields is None and label not in LINES):
            sys.exit(f"{name}.txt line {number}: no such label: {label}")
        if not words:
            continue
        as_list = fields is None or field in LISTS
        if words == "-":
            new = [] if as_list else ""
        else:
            new = [part.strip() for part in words.split(JOIN.strip())] if as_list else words
        if block.get(field, [] if as_list else "") != new:
            block[field] = new
            changed += 1
    path.write_text(lay_out(recipe) + "\n")
    print(f"{changed} lines changed in {path}")


if __name__ == "__main__":
    if len(sys.argv) not in (3, 4) or sys.argv[1] not in ("dump", "load"):
        sys.exit(__doc__)
    if len(sys.argv) == 4:
        ROOT = Path(sys.argv[3])
    if not (ROOT / f"{sys.argv[2]}.json").exists():
        sys.exit(f"there is no recipe {ROOT / sys.argv[2]}.json")
    (dump if sys.argv[1] == "dump" else load)(sys.argv[2])
