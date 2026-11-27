#!/usr/bin/env python3
"""What a full song holds, section by section: its bars, chords, the notes
of each track, the mutes and the changes. For checking that what was pressed
landed where it should (and nowhere else).

    auditions/2026-11-28-full-lofi-boombap-dub/inspect_song.py .shots/full-lofi-boombap-dub/lofi-late-train.json
"""

import json
import sys

NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def name(value: int) -> str:
    return f"{NAMES[value % 12]}{value // 12 - 1}"


def main() -> None:
    song = json.loads(open(sys.argv[1]).read())
    print(song["name"], song["tempo"], song["key"], "format", song.get("format"))
    print("sound:", {t["id"]: (t.get("patch"), round(t.get("params", {}).get("level", -1), 3)) for t in song["tracks"]})
    print("arrangement:", song.get("arrangement"))
    for section in song["sections"]:
        print(f"== {section['name']} bars {section.get('bars')} length {section.get('length')} "
              f"progression {section.get('progression')}")
        for track in section["tracks"]:
            notes = track.get("notes", [])
            if not notes:
                continue
            melodic = track["id"] in ("bass", "keys", "lead")
            short = [f"{n[0] // 16 + 1}.{n[0] % 16}" + (f":{name(n[1])}" if melodic else "") + f"v{n[2]}"
                     for n in notes[:12]]
            more = f" (+{len(notes) - 12})" if len(notes) > 12 else ""
            part = " part" if track.get("part") else ""
            print(f"   {track['id']:9} {len(notes):3} notes len {track.get('length')}{part}: {' '.join(short)}{more}")
        if section.get("mutes"):
            print("   mutes:", {k: [b + 1 for b in v] for k, v in section["mutes"].items()})
        for change in section.get("changes", []):
            print("   change:", change)


if __name__ == "__main__":
    main()
