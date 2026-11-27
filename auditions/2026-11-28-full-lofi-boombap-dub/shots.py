#!/usr/bin/env python3
"""Pictures of the studio laptop's ARRANGE page with full songs playing: each
song loaded from the game's list (it plays in the party and the studio), the
laptop's ARRANGE page, a block chosen and played from (FROM HERE), and a
picture every few seconds as the playhead runs. Into `.shots/full-lofi-boombap-dub/arrange/`.

    auditions/2026-11-28-full-lofi-boombap-dub/shots.py
"""

import json
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
from play import frames_of  # noqa: E402
from studio import Session, song_list  # noqa: E402

OUT = ROOT / ".shots" / "full-lofi-boombap-dub" / "arrange"
# A song, the block to play from, and how many pictures after.
SONGS = [("Late train", 3), ("Dub, full", 5), ("House loop", 5)]


def main() -> None:
    s = Session()
    files = dict(song_list())
    for title, block in SONGS:
        s.load(title, files[title])
        # The model of the page: as many blocks as the full song has.
        arrangement = json.loads((ROOT / files[title]).read_text())["arrangement"]
        s.song.entries = [0] * len(arrangement)
        s.song.chosen = 0
        s.laptop("arrange")
        s.pause(0.8)
        s.shot()
        s.choose(block)
        s.key("Enter", 0.2)
        for _ in range(3):
            s.shot(2.5)
    inputs, goes, shots, last = frames_of(s.moments())
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    line = [
        str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(OUT),
        "--frames", ",".join(str(frame) for frame in shots),
        "--input", ",".join(inputs),
        "--arg", "chords-bench=none",
        "--arg", "chords-go=" + ",".join(goes),
        "--arg", "alien-seed=3",
        "res://dev/chords.tscn",
    ]
    print(f"{len(inputs)} presses, {s.seconds():.0f} s", flush=True)
    done = subprocess.run(line, cwd=ROOT, capture_output=True, text=True)
    sys.stdout.write(done.stdout[-3000:])
    sys.stderr.write(done.stderr[-3000:])


if __name__ == "__main__":
    main()
