"""The lo-fi loop made a full song: FROM A LOOP on the studio laptop's ARRANGE
page, as it comes (the plan, `structure.md`, is lo-fi's one-press version).
Played by `auditions/2026-11-28-full-lofi-boombap-dub/play.py studio-loops/lofi-loop`."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "auditions" / "2026-11-28-full-lofi-boombap-dub"))
from studio import Session  # noqa: E402


def session() -> Session:
    s = Session()
    s.load("Lo-fi loop", "factory/categories/studio-loops/songs/lofi-loop/song.json")
    s.go("laptop")
    s.stop_here()
    s.shot()
    s.laptop("arrange")
    s.shot()
    s.key("L", 0.3)
    s.pause(0.5)
    s.shot()
    return s
