#!/usr/bin/env python3
"""What a song of sections holds, section by section: its bars, which tracks
have notes (and how many), the mutes as runs of bars (counted from 1), the
changes over time, and the arrangement with where each entry starts.

    auditions/2026-11-28-full-house-techno/inspect_song.py .shots/full-house-techno/house-full.json
"""

import json
import sys


def runs(bars: list[int]) -> str:
    found: list[list[int]] = []
    for bar in sorted(bars):
        if found and bar == found[-1][1] + 1:
            found[-1][1] = bar
        else:
            found.append([bar, bar])
    return " ".join(f"{a + 1}" if a == b else f"{a + 1}-{b + 1}" for a, b in found)


def main(path: str) -> None:
    song = json.loads(open(path).read())
    tempo = song["tempo"]
    print(f"{song['name']}: format {song.get('format', 1)}, {tempo} BPM, key {song.get('key')}")
    sections = {section["name"]: section for section in song.get("sections", [])}
    for section in song.get("sections", []):
        notes = {track["id"]: len(track.get("notes", [])) for track in section["tracks"] if track.get("notes")}
        print(f"\n{section['name']} ({section.get('bars', 0)} bars, progression {section.get('progression')})")
        print("   notes:", ", ".join(f"{name} {count}" for name, count in notes.items()))
        for name, bars in section.get("mutes", {}).items():
            print(f"   muted {name}: {runs(bars)}")
        for change in section.get("changes", []):
            where = f"bar {change['bar'] + 1}"
            if "bars" in change:
                print(f"   {change['param']}: {change['from']:.3g} to {change['to']:.3g} from {where} over {change['bars']}")
            else:
                print(f"   {change['param']}: {change['value']:.3g} at {where}")
    at = 0
    print()
    for name in song.get("arrangement", []):
        bars = sections[name].get("bars", 4) or 4
        seconds = at * 4 * 60 / tempo
        print(f"  {name:12s} bars {at + 1:3d}-{at + bars:3d}  at {int(seconds // 60)}:{seconds % 60:05.2f}")
        at += bars
    seconds = at * 4 * 60 / tempo
    print(f"  {at} bars, {int(seconds // 60)}:{seconds % 60:05.2f}")


if __name__ == "__main__":
    main(sys.argv[1])
